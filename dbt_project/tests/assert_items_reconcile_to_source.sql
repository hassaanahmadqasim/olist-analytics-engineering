-- Reconciliation: item price and freight in int_orders equal the silver items table.
select a.price as int_price, b.price as src_price,
       a.freight as int_freight, b.freight as src_freight
from (select sum(items_price) as price, sum(items_freight) as freight from {{ ref('int_orders') }}) a,
     (select sum(price) as price, sum(freight_value) as freight from {{ ref('stg_order_items') }}) b
where a.price <> b.price or a.freight <> b.freight