"""Export gold + data-quality tables for Power BI (Parquet by default).
Run after a full `dbt build` (needs dbt_project/target/run_results.json from `dbt build`)."""
import argparse
import json
import sys

import duckdb

from config import ROOT, WAREHOUSE_PATH

OUT = ROOT / "powerbi" / "data"
TARGET = ROOT / "dbt_project" / "target"

GOLD = [
    "dim_date", "dim_customers", "dim_products", "dim_sellers",
    "fct_orders", "fct_order_items", "fct_payments", "fct_reviews",
    "mart_kpis_monthly", "mart_delivery_delay_vs_review", "mart_revenue_by_state_category",
]

ROW_FLOW_SQL = """
with b as (
    select 'orders' as t, count(*) as n from bronze.orders
    union all select 'order_items', count(*) from bronze.order_items
    union all select 'order_payments', count(*) from bronze.order_payments
    union all select 'order_reviews', count(*) from bronze.order_reviews),
q as (
    select source_table as t, count(*) as n,
           count(*) filter (where source_type = 'injected') as inj
    from quarantine.quarantine_rows group by 1),
s as (
    select 'orders' as t, count(*) as n from silver.stg_orders
    union all select 'order_items', count(*) from silver.stg_order_items
    union all select 'order_payments', count(*) from silver.stg_order_payments
    union all select 'order_reviews', count(*) from silver.stg_order_reviews)
select b.t as source_table,
       b.n as bronze_rows,
       coalesce(q.n, 0) as quarantined_rows,
       coalesce(q.inj, 0) as quarantined_injected,
       s.n as silver_rows,
       b.n - coalesce(q.n, 0) - s.n as superseded_versions
from b left join q on q.t = b.t join s on s.t = b.t
order by 1
"""

BATCH_LOG_SQL = r"""
with o as (select batch_id, count(*) as orders, max(ingested_at) as ingested_at
           from bronze.orders group by 1),
i as (select batch_id, count(*) as order_items from bronze.order_items group by 1),
p as (select batch_id, count(*) as order_payments from bronze.order_payments group by 1),
r as (select batch_id, count(*) as order_reviews from bronze.order_reviews group by 1),
m as (select batch_id,
             count(*) filter (where kind = 'late_update') as injected_late_updates,
             count(*) filter (where kind = 'bad_row') as injected_bad_rows
      from bronze.injected_manifest group by 1)
select o.batch_id,
       try_cast(regexp_extract(o.batch_id, '(\d{4}-\d{2}-\d{2})', 1) as date) as batch_week_start,
       o.ingested_at,
       o.orders,
       coalesce(i.order_items, 0) as order_items,
       coalesce(p.order_payments, 0) as order_payments,
       coalesce(r.order_reviews, 0) as order_reviews,
       coalesce(m.injected_late_updates, 0) as injected_late_updates,
       coalesce(m.injected_bad_rows, 0) as injected_bad_rows
from o
left join i on i.batch_id = o.batch_id
left join p on p.batch_id = o.batch_id
left join r on r.batch_id = o.batch_id
left join m on m.batch_id = o.batch_id
order by o.batch_id
"""


def layer_of(name):
    if name.startswith(("stg_", "int_")):
        return "silver"
    if name.startswith(("dim_", "fct_", "mart_")):
        return "gold"
    if name.startswith("quarantine"):
        return "quarantine"
    return "other"


def write(con, name, sql, fmt):
    path = OUT / f"{name}.{fmt}"
    opts = "(FORMAT PARQUET)" if fmt == "parquet" else "(HEADER, DELIMITER ',')"
    con.execute(f"COPY ({sql}) TO '{path.as_posix()}' {opts}")
    n = con.execute(f"SELECT count(*) FROM ({sql})").fetchall()[0][0]
    print(f"{name:34}{n:>10,} rows {path.stat().st_size / 1024:>9,.0f} KB")


def test_results_rows():
    rr_path, mf_path = TARGET / "run_results.json", TARGET / "manifest.json"
    if not rr_path.exists() or not mf_path.exists():
        sys.exit("Missing run_results.json / manifest.json. Run `dbt build` in dbt_project first.")
    rr = json.loads(rr_path.read_text(encoding="utf-8"))
    mf = json.loads(mf_path.read_text(encoding="utf-8"))
    which = (rr.get("args") or {}).get("which")
    if which and which != "build":
        sys.exit(f"run_results.json is from `dbt {which}`, not `dbt build`. Run `dbt build` first.")
    run_at = rr["metadata"]["generated_at"]

    rows = []
    for r in rr["results"]:
        node = mf["nodes"].get(r["unique_id"])
        if node is None:
            continue
        kind = node["resource_type"]
        if kind not in ("test", "model"):
            continue
        name = node["name"]
        test_type = column = severity = model = None
        if kind == "test":
            meta = node.get("test_metadata") or {}
            test_type = meta.get("name", "singular")
            column = node.get("column_name")
            severity = ((node.get("config") or {}).get("severity") or "error").lower()
            attached = node.get("attached_node")
            deps = (node.get("depends_on") or {}).get("nodes", [])
            if attached:
                model = attached.split(".")[-1]
            else:
                models = [d for d in deps if d.startswith("model.")]
                model = (models or deps or [None])[0]
                model = model.split(".")[-1] if model else None
        else:
            model = name
        rows.append((
            run_at, kind, name, test_type, model, column, severity, r["status"],
            r.get("failures"), round(r.get("execution_time") or 0, 3), layer_of(model or ""),
        ))
    return rows


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--format", choices=["parquet", "csv"], default="parquet")
    fmt = parser.parse_args().format

    OUT.mkdir(parents=True, exist_ok=True)
    for old in list(OUT.glob("*.parquet")) + list(OUT.glob("*.csv")):
        old.unlink()

    con = duckdb.connect(str(WAREHOUSE_PATH), read_only=True)
    for t in GOLD:
        write(con, t, f"select * from gold.{t}", fmt)
    write(con, "dq_quarantine", "select * exclude (raw_record) from quarantine.quarantine_rows", fmt)
    write(con, "dq_row_flow", ROW_FLOW_SQL, fmt)
    write(con, "dq_batch_log", BATCH_LOG_SQL, fmt)
    con.close()

    mem = duckdb.connect()
    mem.execute("""CREATE TABLE dq_test_results (
        run_at VARCHAR, resource_type VARCHAR, name VARCHAR, test_type VARCHAR,
        model_name VARCHAR, column_name VARCHAR, severity VARCHAR, status VARCHAR,
        failures BIGINT, execution_seconds DOUBLE, layer VARCHAR)""")
    mem.executemany("INSERT INTO dq_test_results VALUES (?,?,?,?,?,?,?,?,?,?,?)", test_results_rows())
    mem.execute("ALTER TABLE dq_test_results ALTER run_at TYPE TIMESTAMP USING try_cast(run_at AS TIMESTAMP)")
    write(mem, "dq_test_results", "select * from dq_test_results", fmt)
    print(f"\nExported to {OUT}")


if __name__ == "__main__":
    main()