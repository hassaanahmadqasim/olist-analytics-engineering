{{ config(severity='warn') }}
-- Olist limitation: for some orders, payments differ from items + freight (vouchers, rounding).
-- Tolerance is set in dbt_project.yml (recon_tolerance).
select order_id, items_gross_value, payment_total,
       round(payment_total - items_gross_value, 2) as diff
from {{ ref('int_orders') }}
where has_items and has_payments
  and abs(payment_total - items_gross_value) > {{ var('recon_tolerance') }}