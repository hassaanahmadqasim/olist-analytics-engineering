"""Create a small, deterministic, referentially consistent sample of Olist for CI (data/sample)."""
import duckdb

from config import RAW_DIR, ROOT, SOURCES

SAMPLE_DIR = ROOT / "data" / "sample"
N_ORDERS = 2500
GEO_POINTS_PER_PREFIX = 5
OPTS = "header=true, all_varchar=true, quote='\"', escape='\"'"
FILES = {table: file for file, table in SOURCES.items()}


def main() -> None:
    SAMPLE_DIR.mkdir(parents=True, exist_ok=True)
    for old in SAMPLE_DIR.glob("*.csv"):
        old.unlink()

    con = duckdb.connect()
    for table, file in FILES.items():
        path = (RAW_DIR / file).as_posix()
        con.execute(f"CREATE VIEW raw_{table} AS SELECT * FROM read_csv('{path}', {OPTS})")

    q = {
        "orders": f"SELECT * FROM raw_orders ORDER BY md5(order_id) LIMIT {N_ORDERS}",
    }
    con.execute(f"CREATE TABLE s_orders AS {q['orders']}")
    for t in ("order_items", "order_payments", "order_reviews"):
        con.execute(f"CREATE TABLE s_{t} AS SELECT * FROM raw_{t} "
                    "WHERE order_id IN (SELECT order_id FROM s_orders)")
    con.execute("CREATE TABLE s_customers AS SELECT * FROM raw_customers "
                "WHERE customer_id IN (SELECT customer_id FROM s_orders)")
    con.execute("CREATE TABLE s_products AS SELECT * FROM raw_products "
                "WHERE product_id IN (SELECT product_id FROM s_order_items)")
    con.execute("CREATE TABLE s_sellers AS SELECT * FROM raw_sellers "
                "WHERE seller_id IN (SELECT seller_id FROM s_order_items)")
    con.execute(f"""
        CREATE TABLE s_geolocation AS
        SELECT * FROM raw_geolocation
        WHERE geolocation_zip_code_prefix IN (
            SELECT customer_zip_code_prefix FROM s_customers
            UNION SELECT seller_zip_code_prefix FROM s_sellers)
        QUALIFY row_number() OVER (
            PARTITION BY geolocation_zip_code_prefix
            ORDER BY geolocation_lat, geolocation_lng) <= {GEO_POINTS_PER_PREFIX}""")
    con.execute("CREATE TABLE s_product_category_translation AS "
                "SELECT * FROM raw_product_category_translation")

    total = 0
    for table, file in FILES.items():
        out = SAMPLE_DIR / file
        con.execute(f"COPY s_{table} TO '{out.as_posix()}' (HEADER, DELIMITER ',')")
        n = con.execute(f"SELECT count(*) FROM s_{table}").fetchall()[0][0]
        kb = out.stat().st_size / 1024
        total += kb
        print(f"{table:32}{n:>8,} rows {kb:>9,.0f} KB")
    print(f"\nTotal: {total / 1024:.1f} MB in {SAMPLE_DIR}")


if __name__ == "__main__":
    main()