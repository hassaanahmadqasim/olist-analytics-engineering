# Olist Analytics Engineering Pipeline

[![CI](https://github.com/hassaanahmadqasim/olist-analytics-engineering/actions/workflows/ci.yml/badge.svg)](https://github.com/hassaanahmadqasim/olist-analytics-engineering/actions/workflows/ci.yml)

An analytics engineering project on the Olist Brazilian E-Commerce dataset (Kaggle, 2016-2018). Python loads the data into DuckDB, dbt builds a bronze / silver / gold medallion with data quality tests, GitHub Actions runs everything on every push, and Power BI reports on both the business and the pipeline itself.

Stack: Python, DuckDB, dbt-duckdb, GitHub Actions, GitHub Pages, Power BI.

**Live dbt docs and lineage:** https://hassaanahmadqasim.github.io/olist-analytics-engineering/

## What the data says

Scope: orders from Jan 2017 to Aug 2018 (99,092 orders). Metrics are defined once in dbt ([docs/metrics.md](docs/metrics.md)).

- **Net revenue is 13.45M BRL.** Item price only, freight excluded, cancelled and unavailable orders excluded. It is not refund-adjusted, because Olist has no refunds.
- **Late delivery is the clearest driver of bad reviews.** Average review score by delivery outcome:

  | Delivery outcome | Avg review score |
  |---|---|
  | On time or early | 4.29 |
  | Late 1-3 days | 3.29 |
  | Late 4-7 days | 2.10 |
  | Late 8+ days | 1.70 |

- **93.2% of delivered orders arrive on time**, and only 1.2% of orders are cancelled. Delivery is mostly fine; the late tail is what costs reviews.
- **Revenue is concentrated.** São Paulo (SP) alone brings in over a third of net revenue (about 5.1M BRL), well ahead of RJ and MG.

**Data limitation:** only 3.1% of customers ordered more than once (counted by `customer_unique_id`). Retention and cohort analysis would not be reliable on this data, so this project does not attempt it.

## Power BI report

Two pages, built on Parquet exports of the gold marts and the pipeline's own quality tables.

**Page 1: Business insights**

![Business insights](docs/powerbi_page1_business_insights.png)

**Page 2: Data quality and pipeline health**

![Data quality and pipeline health](docs/powerbi_page2_data_quality.png)

The report file is [powerbi/olist_report.pbix](powerbi/olist_report.pbix). Power BI has no native DuckDB connector, so `ingestion/export_for_powerbi.py` writes Parquet files that the report reads.

## Architecture

```mermaid
flowchart LR
    A[Olist CSVs<br/>9 files] --> B[make_batches.py<br/>weekly batches]
    B --> C[inject_issues.py<br/>late updates + bad rows]
    C --> D[(DuckDB<br/>bronze)]
    D --> E[dbt silver<br/>stg_ and int_]
    E --> F[dbt gold<br/>star schema + marts]
    E --> Q[quarantine<br/>rejected rows]
    F --> G[Parquet export]
    G --> H[Power BI<br/>2 pages]
    F --> I[dbt docs<br/>GitHub Pages]
```

| Layer | What it holds | Rules |
|---|---|---|
| Bronze | Raw data as text, plus `ingested_at`, `source_name`, `batch_id` | Append only. Never mutated. |
| Silver | Typed, deduplicated staging and intermediate models | One row per business key. Latest batch wins. Rejected rows are filtered out. |
| Quarantine | Every rejected row with its reason and source table | Reject rules live in one shared macro, so silver and quarantine cannot disagree. |
| Gold | `dim_customers`, `dim_products`, `dim_sellers`, `dim_date`, `fct_orders`, `fct_order_items`, `fct_payments`, `fct_reviews`, plus three marts for BI | Star schema. Metrics defined once in `macros/metrics.sql`. |

## Simulation (read this)

Olist is a static snapshot, not a live system. The pipeline simulates incremental loads:

- Orders are sliced into a baseline batch (purchased before 2017-01-01) and weekly batches by purchase date.
- 300 delivered orders arrive first in a stale state (shipped, no delivery date). The correct row is re-delivered two batches later. The latest batch wins.
- 25 bad rows are injected: null `order_id`, invalid status, negative price, negative payment, invalid review score. All are listed in `injected_manifest.csv`.
- Stale states and bad rows are synthetic. Olist has no refunds or payment failures.
- The random seed is fixed (`SEED=42`), so every run injects the same rows.

## Data traps found and how the pipeline handles them

| # | Trap | Handling | Proof |
|---|---|---|---|
| 1 | **Join fan-out.** Items, payments and reviews have many rows per order. A plain join inflates revenue. | Each is pre-aggregated to one row per order in `int_` models before joining. | `fct_orders` is unique on `order_id`. Gold revenue reconciles to source within a set tolerance. |
| 2 | **Geolocation.** About 1M rows for roughly 19k zip prefixes. | Aggregated to one row per prefix using the median latitude and longitude, filtered to a Brazil bounding box. | Warn test lists customers and sellers with no geolocation (286). |
| 3 | **Missing product categories.** Some products have no category or no English translation. | Left join to the translation table, NULL mapped to `unknown`. | Warn test counts products with no category (623). |
| 4 | **Partial months.** The data has a thin start (2016) and a thin end (Sep 2018). | Trimmed to Jan 2017 - Aug 2018 through one documented `is_in_scope` flag. | Scope dates are dbt vars, not hard-coded in models. |
| 5 | **Null delivery dates.** Cancelled and unavailable orders never get delivered. | They are excluded from delivery metrics. | Test: delivered orders must have a delivery timestamp (8 organic exceptions, warn). Test: no delivery metrics for cancelled orders. |
| 6 | **Customer identity.** `customer_id` changes per order. | Customer grain is `customer_unique_id`. | Repeat rate (3.1%) is shown once as a limitation, not as a headline. |

### Data quality results (full run)

`dbt build`: 131 nodes, **127 pass, 4 warn, 0 error**.

The 4 warnings are real defects in the Olist data, kept visible on purpose:

- 8 delivered orders have no delivery timestamp.
- 623 products have no category.
- 286 customers and sellers have no geolocation.
- 249 orders where payments differ from items plus freight.

The injected defects are separate and fully accounted for: 25 bad rows are routed to quarantine (negative amount 10, invalid score 5, invalid status 5, null order id 5), and error-severity tests prove none reach silver. The 300 stale late-arriving rows are resolved by latest-batch-wins and tested.

## CI

Every push runs the full pipeline on a committed 2,500-order sample of Olist (`data/sample`): batch slicing, injection, bronze load, bronze verification, `dbt build` with all tests, Parquet export, and dbt docs generation. A second job deploys the docs to GitHub Pages. The full dataset is not committed (size and licence) and is run locally.

CI docs are built from the sample, so their counts differ from the full run shown above.

## Run it locally

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
# download the 9 Olist CSVs from Kaggle into data/raw
python ingestion/make_batches.py
python ingestion/inject_issues.py
python ingestion/load_all.py
python ingestion/verify_bronze.py
# then dbt build, as in .github/workflows/ci.yml
python ingestion/export_for_powerbi.py
```

`.github/workflows/ci.yml` has the exact dbt commands.

## Trade-offs and honest limits

- **Simulated incrementality.** The batches, late updates and bad rows are synthetic. They exist to test the pipeline's logic, not to claim real production behaviour.
- **No refunds.** Net revenue is not refund-adjusted. Cancellation, low review scores and delivery delay are the proxies for bad outcomes.
- **Bronze is all text.** Typing happens in silver. This keeps bronze faithful to the source, at the cost of casting in dbt.
- **Full refresh, not incremental models.** Data is small enough to rebuild each run. This keeps the logic simple and easy to test.
- **CI runs on a sample.** Fast and reproducible, but numbers on the live docs do not match the full run.
- **Power BI imports Parquet.** There is no live DuckDB connection, so the report is a snapshot of the last export.
- **No predictive models.** Churn, retention and review-score prediction are left out on purpose: 3.1% repeat buyers and review leakage make them unreliable.

## What I would change for production

- **Warehouse:** move DuckDB to Snowflake or BigQuery. dbt models would need only small adapter changes.
- **Ingestion:** replace the CSV loader with an incremental extract from the source system, with the same bronze metadata columns.
- **Incremental models:** switch large facts to incremental materialisation with a merge on the business key.
- **Orchestration:** run dbt from an orchestrator (Airflow, Dagster or dbt Cloud) on a schedule, instead of on push.
- **Alerting:** send failed tests and warn-count spikes to Slack or email. Add source freshness checks.
- **Observability:** keep the pipeline-health page, but feed it from run history, not one build.
- **BI:** connect Power BI directly to the warehouse (DirectQuery or scheduled import), with a shared semantic model.

## Data and licence

Olist Brazilian E-Commerce dataset (Kaggle), CC BY-NC-SA 4.0. Raw data is not committed.
