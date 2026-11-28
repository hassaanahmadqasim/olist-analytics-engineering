with deduped as (
    select * from {{ source('bronze', 'sellers') }}
    where nullif(trim(seller_id), '') is not null
    qualify row_number() over (
        partition by seller_id order by batch_id desc, ingested_at desc
    ) = 1
)

select
    seller_id,
    lpad(trim(seller_zip_code_prefix), 5, '0') as zip_code_prefix,
    lower(trim(seller_city)) as city,
    upper(trim(seller_state)) as state,
    batch_id as _batch_id,
    ingested_at as _ingested_at
from deduped