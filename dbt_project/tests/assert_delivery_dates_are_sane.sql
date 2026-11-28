{{ config(severity='warn') }}
-- Delivered before purchase = bad timestamp. Excluded from delivery metrics if it occurs.
select order_id, purchased_at, delivered_at, delivery_days
from {{ ref('int_orders') }}
where is_delivered_valid and delivery_days < 0