with products as (
    select * from {{ source('bronze', 'products') }}
    where nullif(trim(product_id), '') is not null
    qualify row_number() over (
        partition by product_id order by batch_id desc, ingested_at desc
    ) = 1
),

translation as (
    select * from {{ ref('stg_product_category_translation') }}
)

select
    p.product_id,
    nullif(trim(p.product_category_name), '') as product_category_pt,
    -- Trap 3: null or untranslated category -> 'unknown' (warn test counts them)
    coalesce(t.product_category_name_english, 'unknown') as product_category,
    try_cast(p.product_name_lenght as integer) as product_name_length,
    try_cast(p.product_description_lenght as integer) as product_description_length,
    try_cast(p.product_photos_qty as integer) as product_photos_qty,
    try_cast(p.product_weight_g as integer) as weight_g,
    try_cast(p.product_length_cm as integer) as length_cm,
    try_cast(p.product_height_cm as integer) as height_cm,
    try_cast(p.product_width_cm as integer) as width_cm,
    p.batch_id as _batch_id,
    p.ingested_at as _ingested_at
from products p
left join translation t
    on nullif(trim(p.product_category_name), '') = t.product_category_name