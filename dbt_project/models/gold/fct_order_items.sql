-- Grain: one row per order item (in scope only). Needed for revenue by category and seller.
select
    i.order_item_key,
    i.order_id,
    i.order_item_id,
    o.customer_unique_id as customer_key,
    i.product_id as product_key,
    i.seller_id as seller_key,
    cast(strftime(o.purchased_at, '%Y%m%d') as integer) as purchase_date_key,
    o.order_status,
    o.customer_state,
    o.is_cancelled_or_unavailable,
    i.price,
    i.freight_value,
    i.price + i.freight_value as item_gross_value,
    case when o.is_cancelled_or_unavailable then 0 else i.price end as net_revenue
from {{ ref('stg_order_items') }} i
join {{ ref('int_orders') }} o on o.order_id = i.order_id
where o.is_in_scope