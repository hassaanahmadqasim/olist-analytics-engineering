# Metric definitions

All metrics are defined once in `dbt_project/macros/metrics.sql` and used by the marts.
Scope: orders purchased Jan 2017 - Aug 2018 (`is_in_scope`).

| Metric | Definition | Notes |
|---|---|---|
| Net revenue | Sum of item price (excl. freight) on orders that are not `canceled` or `unavailable` | Olist has no refunds, so this is not refund-adjusted. Based on items, not payments |
| Cancellation rate | Orders with status `canceled` or `unavailable` / all orders | Proxy for failed orders |
| On-time delivery rate | Delivered orders with delivery date <= estimated date / delivered orders with a delivery date | Estimates are generous: avg delivery is ~12 days before the estimate |
| Delivery delay | Delivery date - estimated date, in days (negative = early) | Delivered orders with a timestamp only |
| Freight share | Freight / (item price + freight) on non-cancelled orders | |
| Avg review score | Mean of the latest review score per order | One review per order |
| Low-score rate | Share of reviews with score <= 2 | Proxy for dissatisfaction |

## Known limits
- Customer = `customer_unique_id`. About 3% of customers order twice, so repeat/retention metrics are not reliable.
- 249 orders have payments that differ from items + freight by more than 1 BRL (vouchers, rounding). Revenue uses items.
- 8 delivered orders have no delivery timestamp. They are excluded from delivery metrics.