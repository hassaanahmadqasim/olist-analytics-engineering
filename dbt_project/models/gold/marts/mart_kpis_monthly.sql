-- All metrics come from macros/metrics.sql. Definitions: docs/metrics.md
select
    cast(date_trunc('month', purchased_at) as date) as month_start,
    strftime(purchased_at, '%Y-%m') as year_month,
    count(*) as orders,
    count(*) filter (where is_cancelled_or_unavailable) as cancelled_orders,
    {{ metric_cancellation_rate() }} as cancellation_rate,
    {{ metric_net_revenue() }} as net_revenue,
    {{ metric_freight_share() }} as freight_share,
    {{ metric_on_time_rate() }} as on_time_rate,
    {{ metric_avg_review_score() }} as avg_review_score
from {{ ref('fct_orders') }}
group by 1, 2
order by 1