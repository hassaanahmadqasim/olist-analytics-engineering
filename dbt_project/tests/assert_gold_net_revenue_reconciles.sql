-- Reconciliation: net revenue in both facts equals item price of non-cancelled in-scope orders.
select a.total as orders_fact, c.total as items_fact, b.total as src_total
from (select sum(net_revenue) as total from {{ ref('fct_orders') }}) a,
     (select sum(net_revenue) as total from {{ ref('fct_order_items') }}) c,
     (select sum(i.price) as total
      from {{ ref('stg_order_items') }} i
      join {{ ref('stg_orders') }} o on o.order_id = i.order_id
      where o.is_in_scope and o.order_status not in ('canceled', 'unavailable')) b
where a.total <> b.total or c.total <> b.total