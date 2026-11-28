-- Reconciliation: gold payments equal silver payments for in-scope orders.
select a.total as payments_fact, c.total as orders_fact, b.total as src_total
from (select sum(payment_value) as total from {{ ref('fct_payments') }}) a,
     (select sum(payment_total) as total from {{ ref('fct_orders') }}) c,
     (select sum(p.payment_value) as total
      from {{ ref('stg_order_payments') }} p
      join {{ ref('stg_orders') }} o on o.order_id = p.order_id
      where o.is_in_scope) b
where a.total <> b.total or c.total <> b.total