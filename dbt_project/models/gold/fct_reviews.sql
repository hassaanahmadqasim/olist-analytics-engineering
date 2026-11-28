-- Grain: one row per order (latest answered review). Delivery context joined from fct_orders.
select
    r.order_id,
    r.review_id,
    o.customer_key,
    o.purchase_date_key,
    o.order_status,
    r.review_score,
    (r.review_score <= 2) as is_low_score,
    r.review_created_at,
    r.review_answered_at,
    date_diff('hour', r.review_created_at, r.review_answered_at) as response_hours,
    r.n_reviews_for_order,
    o.is_delivered_valid,
    o.delivery_delay_days,
    o.is_on_time
from {{ ref('int_order_reviews_latest') }} r
join {{ ref('fct_orders') }} o on o.order_id = r.order_id