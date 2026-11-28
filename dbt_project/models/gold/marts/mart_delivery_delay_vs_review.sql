-- Delivery delay (vs estimated date) against review score. Delivered orders with a review only.
select
    case
        when delivery_delay_days <= 0 then '1. on time or early'
        when delivery_delay_days <= 3 then '2. late 1-3 days'
        when delivery_delay_days <= 7 then '3. late 4-7 days'
        else '4. late 8+ days'
    end as delay_bucket,
    count(*) as orders,
    {{ metric_avg_review_score() }} as avg_review_score,
    avg(case when review_score <= 2 then 1.0 else 0.0 end) as low_score_rate
from {{ ref('fct_orders') }}
where is_delivered_valid and review_score is not null
group by 1
order by 1