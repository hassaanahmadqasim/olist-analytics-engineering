-- Grain: one row per payment row (in scope orders only).
select
    p.payment_key,
    p.order_id,
    o.customer_key,
    o.purchase_date_key,
    o.order_status,
    o.is_cancelled_or_unavailable,
    p.payment_sequential,
    p.payment_type,
    p.payment_installments,
    p.payment_value
from {{ ref('stg_order_payments') }} p
join {{ ref('fct_orders') }} o on o.order_id = p.order_id