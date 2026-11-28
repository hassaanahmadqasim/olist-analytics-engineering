-- One row per order. Olist has several payment rows per order (installments, vouchers).
select
    order_id,
    count(*) as n_payment_rows,
    sum(payment_value) as payment_total,
    coalesce(sum(payment_value) filter (where payment_type = 'voucher'), 0) as voucher_value,
    max(payment_installments) as max_installments,
    arg_max(payment_type, payment_value) as primary_payment_type
from {{ ref('stg_order_payments') }}
group by order_id