-- One row per order. Pre-aggregated so joins to orders cannot fan out.
select
    order_id,
    count(*) as n_items,
    count(distinct product_id) as n_distinct_products,
    count(distinct seller_id) as n_distinct_sellers,
    sum(price) as items_price,
    sum(freight_value) as items_freight
from {{ ref('stg_order_items') }}
group by order_id