select
    product_id as product_key,
    product_category,
    product_category_pt,
    (product_category = 'unknown') as is_category_unknown,
    product_name_length,
    product_description_length,
    product_photos_qty,
    weight_g,
    length_cm,
    height_cm,
    width_cm
from {{ ref('stg_products') }}