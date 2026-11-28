select
    i.customer_state,
    p.product_category,
    count(distinct i.order_id) as orders,
    count(*) as items,
    sum(i.net_revenue) as net_revenue,
    sum(i.freight_value) as freight_value
from {{ ref('fct_order_items') }} i
join {{ ref('dim_products') }} p on p.product_key = i.product_key
group by 1, 2