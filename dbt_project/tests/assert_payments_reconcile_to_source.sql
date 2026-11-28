-- Reconciliation: payment totals in int_orders equal the silver payments table.
select a.total as int_total, b.total as src_total
from (select sum(payment_total) as total from {{ ref('int_orders') }}) a,
     (select sum(payment_value) as total from {{ ref('stg_order_payments') }}) b
where a.total <> b.total