-- Proof: every late-arriving update ends up as the final (delivered) state in silver.
select m.injection_id, o.order_id, o.order_status, o.delivered_at
from {{ source('bronze', 'injected_manifest') }} m
left join {{ ref('stg_orders') }} o
    on o.order_id = split_part(split_part(m.key_detail, ';', 1), '=', 2)
where m.kind = 'late_update'
  and (o.order_id is null or o.order_status <> 'delivered' or o.delivered_at is null)