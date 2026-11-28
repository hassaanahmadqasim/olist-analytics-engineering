# Olist Analytics Engineering Pipeline

![CI](https://github.com/hassaanahmadqasim/olist-analytics-engineering/actions/workflows/ci.yml/badge.svg)

Work in progress.

Data: Olist Brazilian E-Commerce (Kaggle), CC BY-NC-SA 4.0. Raw data is not committed.
## Simulation (read this)

Olist is a static snapshot, not a live system. The pipeline simulates incremental loads:

- Orders are sliced into a baseline batch (purchased before 2017-01-01) and weekly batches by purchase date.
- 300 delivered orders arrive first in a stale state (`shipped`, no delivery date). The correct row is re-delivered two batches later. The latest batch wins.
- 25 bad rows are injected: null order_id, invalid status, negative price, negative payment, invalid review score. All are listed in `injected_manifest.csv`.
- Stale states and bad rows are synthetic. Olist has no refunds or payment failures.

## CI

Every push runs the full pipeline on a committed 2,500-order sample of Olist (data/sample): batch slicing, injection, bronze load, reconciliation, then dbt build with all tests. The full dataset is not committed (size and licence) and is run locally.

## dbt docs and lineage

https://hassaanahmadqasim.github.io/olist-analytics-engineering/

Deployed by CI on every push to main. Built from the CI sample data, so counts differ from the full run.
