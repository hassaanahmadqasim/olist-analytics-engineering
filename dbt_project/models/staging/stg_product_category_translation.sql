select
    trim(product_category_name) as product_category_name,
    trim(product_category_name_english) as product_category_name_english,
    batch_id as _batch_id,
    ingested_at as _ingested_at
from {{ source('bronze', 'product_category_translation') }}
where nullif(trim(product_category_name), '') is not null
qualify row_number() over (
    partition by trim(product_category_name) order by batch_id desc, ingested_at desc
) = 1