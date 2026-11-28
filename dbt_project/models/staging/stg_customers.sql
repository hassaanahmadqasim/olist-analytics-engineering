with deduped as (
    select * from {{ source('bronze', 'customers') }}
    where nullif(trim(customer_id), '') is not null
    qualify row_number() over (
        partition by customer_id order by batch_id desc, ingested_at desc
    ) = 1
)

select
    customer_id,
    customer_unique_id,
    lpad(trim(customer_zip_code_prefix), 5, '0') as zip_code_prefix,
    lower(trim(customer_city)) as city,
    upper(trim(customer_state)) as state,
    batch_id as _batch_id,
    ingested_at as _ingested_at
from deduped