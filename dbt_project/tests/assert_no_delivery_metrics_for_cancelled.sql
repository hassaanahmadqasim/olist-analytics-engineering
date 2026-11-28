-- Trap 5: cancelled/unavailable orders must never carry delivery metrics.
select order_id, order_status, delivery_days, is_on_time
from {{ ref('fct_orders') }}
where is_cancelled_or_unavailable
  and (delivery_days is not null or is_on_time is not null or delivery_delay_days is not null)