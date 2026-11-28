-- Reconciliation: gold item price and freight equal silver items for in-scope orders.
select a.price as items_fact_price, c.price as orders_fact_price, b.price as src_price,
       a.freight as items_fact_freight, b.freight as src_freight
from (select sum(price) as price, sum(freight_value) as freight from {{ ref('fct_order_items') }}) a,
     (select sum(items_price) as price from {{ ref('fct_orders') }}) c,
     (select sum(i.price) as price, sum(i.freight_value) as freight
      from {{ ref('stg_order_items') }} i
      join {{ ref('stg_orders') }} o on o.order_id = i.order_id
      where o.is_in_scope) b
where a.price <> b.price or c.price <> b.price or a.freight <> b.freight