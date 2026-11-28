-- One row per order. Left joins to pre-aggregated one-row-per-order tables only.
-- Business flags and metric columns are defined here once; gold reuses them.
with orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select
        customer_id,
        customer_unique_id,
        state as customer_state,
        zip_code_prefix as customer_zip_code_prefix
    from {{ ref('stg_customers') }}
),

items as (select * from {{ ref('int_order_items_agg') }}),
payments as (select * from {{ ref('int_order_payments_agg') }}),
reviews as (select * from {{ ref('int_order_reviews_latest') }}),

joined as (
    select
        o.order_id,
        o.customer_id,
        c.customer_unique_id,
        c.customer_state,
        c.customer_zip_code_prefix,
        o.order_status,
        o.purchased_at,
        o.approved_at,
        o.shipped_at,
        o.delivered_at,
        o.estimated_delivery_at,
        o.is_in_scope,
        o.is_delivery_timestamp_missing,

        (i.order_id is not null) as has_items,
        coalesce(i.n_items, 0) as n_items,
        coalesce(i.n_distinct_products, 0) as n_distinct_products,
        coalesce(i.n_distinct_sellers, 0) as n_distinct_sellers,
        coalesce(i.items_price, 0) as items_price,
        coalesce(i.items_freight, 0) as items_freight,

        (p.order_id is not null) as has_payments,
        coalesce(p.n_payment_rows, 0) as n_payment_rows,
        coalesce(p.payment_total, 0) as payment_total,
        coalesce(p.voucher_value, 0) as voucher_value,
        p.max_installments,
        p.primary_payment_type,

        (r.order_id is not null) as has_review,
        r.review_score,
        coalesce(r.n_reviews_for_order, 0) as n_reviews_for_order
    from orders o
    left join customers c on c.customer_id = o.customer_id
    left join items i on i.order_id = o.order_id
    left join payments p on p.order_id = o.order_id
    left join reviews r on r.order_id = o.order_id
)

select
    *,
    items_price + items_freight as items_gross_value,
    (order_status in ('canceled', 'unavailable')) as is_cancelled_or_unavailable,

    -- Net revenue: item price (excl. freight) on orders that are not canceled/unavailable.
    -- Olist has no refunds, so this is NOT refund-adjusted.
    case when order_status in ('canceled', 'unavailable') then 0 else items_price end as net_revenue,

    -- Delivery metrics apply only to delivered orders that have a delivery timestamp.
    (order_status = 'delivered' and delivered_at is not null) as is_delivered_valid,
    case when order_status = 'delivered' and delivered_at is not null
         then date_diff('day', cast(purchased_at as date), cast(delivered_at as date)) end as delivery_days,
    case when order_status = 'delivered' and delivered_at is not null
         then date_diff('day', cast(estimated_delivery_at as date), cast(delivered_at as date)) end as delivery_delay_days,
    case when order_status = 'delivered' and delivered_at is not null
         then cast(delivered_at as date) <= cast(estimated_delivery_at as date) end as is_on_time
from joined