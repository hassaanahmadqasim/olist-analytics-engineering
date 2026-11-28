{{ config(severity='warn') }}
-- Trap 3: products with no English category. Mapped to 'unknown' in silver.
select product_id, product_category_pt
from {{ ref('stg_products') }}
where product_category = 'unknown'