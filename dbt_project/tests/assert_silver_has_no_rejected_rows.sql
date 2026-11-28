-- Proof: nothing that should be rejected reached silver.
select 'stg_orders' as model, order_id as record_key
from {{ ref('stg_orders') }}
where order_id like 'INJ-%' or order_status = 'teleported'
union all
select 'stg_order_items', order_item_key
from {{ ref('stg_order_items') }}
where price < 0 or freight_value < 0
union all
select 'stg_order_payments', payment_key
from {{ ref('stg_order_payments') }}
where payment_value < 0
union all
select 'stg_order_reviews', review_key
from {{ ref('stg_order_reviews') }}
where review_id like 'INJ-%' or review_score not between 1 and 5