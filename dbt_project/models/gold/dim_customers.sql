-- Trap 6: grain is customer_unique_id (a person), not customer_id (one per order).
with orders as (
    select customer_unique_id, customer_id, purchased_at
    from {{ ref('int_orders') }}
    where is_in_scope
),

agg as (
    select
        customer_unique_id,
        count(*) as n_orders,
        min(purchased_at) as first_order_at,
        max(purchased_at) as last_order_at,
        arg_max(customer_id, purchased_at) as latest_customer_id
    from orders
    group by 1
)

select
    a.customer_unique_id as customer_key,
    c.city,
    c.state,
    c.zip_code_prefix,
    g.latitude,
    g.longitude,
    a.n_orders,
    a.first_order_at,
    a.last_order_at,
    (a.n_orders > 1) as is_repeat_customer
from agg a
join {{ ref('stg_customers') }} c on c.customer_id = a.latest_customer_id
left join {{ ref('stg_geolocation') }} g on g.zip_code_prefix = c.zip_code_prefix