{% docs __overview__ %}

# Olist Analytics Engineering Pipeline

Medallion pipeline on the Olist Brazilian E-Commerce dataset (2016-2018), built with dbt-duckdb.

**Layers**
- **bronze**: raw CSVs as VARCHAR plus `ingested_at`, `source_name`, `batch_id`. Append-only, never mutated.
- **silver** (`stg_`, `int_`): typed, deduplicated (latest batch wins), one row per business key. Rejected rows are excluded and kept in quarantine.
- **gold**: star schema (`dim_*`, `fct_*`) and marts. Metrics are defined once in `macros/metrics.sql`.
- **quarantine**: rejected rows with reason, raw JSON, and `source_type` (injected or organic).

**Simulation**: Olist is a static snapshot. Weekly batches, late-arriving updates and bad rows are injected by `ingestion/` scripts (seeded, logged in `injected_manifest`). Olist has no refunds or payment failures, so cancelled/unavailable orders, low review scores and late deliveries are used as proxies.

**Data traps handled**: join fan-out, geolocation (1M rows to one row per zip prefix), missing categories, partial months (scope Jan 2017 - Aug 2018), null delivery dates, customer_unique_id vs customer_id.

**This site is built by CI from a 2,500-order sample.** Numbers differ from the full-data run.

{% enddocs %}