-- All metrics come from macros/metrics.sql. Definitions: docs/metrics.md
-- Additive columns (counts and sums) let BI tools re-aggregate rates correctly: DIVIDE(SUM, SUM).
select
    cast(date_trunc('month', purchased_at) as date) as month_start,
    strftime(purchased_at, '%Y-%m') as year_month,
    count(*) as orders,
    count(*) filter (where is_cancelled_or_unavailable) as cancelled_orders,
    count(*) filter (where is_delivered_valid) as delivered_valid_orders,
    count(*) filter (where is_on_time) as on_time_orders,
    sum(case when not is_cancelled_or_unavailable then items_freight else 0 end) as freight_sum,
    sum(case when not is_cancelled_or_unavailable then items_gross_value else 0 end) as gross_value_sum,
    sum(review_score) as review_score_sum,
    count(review_score) as reviews,
    {{ metric_cancellation_rate() }} as cancellation_rate,
    {{ metric_net_revenue() }} as net_revenue,
    {{ metric_freight_share() }} as freight_share,
    {{ metric_on_time_rate() }} as on_time_rate,
    {{ metric_avg_review_score() }} as avg_review_score
from {{ ref('fct_orders') }}
group by 1, 2
order by 1