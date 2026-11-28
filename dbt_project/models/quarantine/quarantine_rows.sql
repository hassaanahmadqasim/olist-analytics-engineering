-- Rejected rows from bronze, using the same reject rules as the stg_ models (macros/dq_rules.sql).
-- source_type = injected when the row is listed in injected_manifest, else organic.
with orders_rej as (
    select
        'orders' as source_table,
        {{ reject_reason_orders() }} as reject_reason,
        case when nullif(trim(order_id), '') is null
             then 'customer_id=' || coalesce(customer_id, '<null>')
             else 'order_id=' || order_id end as record_key,
        batch_id, ingested_at, to_json(s) as raw_record
    from {{ source('bronze', 'orders') }} s
),

items_rej as (
    select
        'order_items' as source_table,
        {{ reject_reason_order_items() }} as reject_reason,
        'order_id=' || coalesce(order_id, '<null>')
            || ';order_item_id=' || coalesce(order_item_id, '<null>') as record_key,
        batch_id, ingested_at, to_json(s) as raw_record
    from {{ source('bronze', 'order_items') }} s
),

payments_rej as (
    select
        'order_payments' as source_table,
        {{ reject_reason_order_payments() }} as reject_reason,
        'order_id=' || coalesce(order_id, '<null>')
            || ';payment_sequential=' || coalesce(payment_sequential, '<null>') as record_key,
        batch_id, ingested_at, to_json(s) as raw_record
    from {{ source('bronze', 'order_payments') }} s
),

reviews_rej as (
    select
        'order_reviews' as source_table,
        {{ reject_reason_order_reviews() }} as reject_reason,
        'review_id=' || coalesce(review_id, '<null>') as record_key,
        batch_id, ingested_at, to_json(s) as raw_record
    from {{ source('bronze', 'order_reviews') }} s
),

unioned as (
    select * from orders_rej where reject_reason is not null
    union all
    select * from items_rej where reject_reason is not null
    union all
    select * from payments_rej where reject_reason is not null
    union all
    select * from reviews_rej where reject_reason is not null
)

select
    u.source_table,
    u.reject_reason,
    u.record_key,
    u.batch_id,
    u.ingested_at,
    case when m.injection_id is not null then 'injected' else 'organic' end as source_type,
    m.injection_id,
    u.raw_record
from unioned u
left join {{ source('bronze', 'injected_manifest') }} m
    on m.kind = 'bad_row'
   and m.table_name = u.source_table
   and m.defect_type = u.reject_reason
   and m.key_detail = u.record_key