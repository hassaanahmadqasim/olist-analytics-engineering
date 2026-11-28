{{ config(severity='warn') }}
-- Customers/sellers whose zip prefix has no usable geolocation point.
select 'customer' as entity, c.customer_id as id, c.zip_code_prefix
from {{ ref('stg_customers') }} c
where not exists (select 1 from {{ ref('stg_geolocation') }} g where g.zip_code_prefix = c.zip_code_prefix)
union all
select 'seller', s.seller_id, s.zip_code_prefix
from {{ ref('stg_sellers') }} s
where not exists (select 1 from {{ ref('stg_geolocation') }} g where g.zip_code_prefix = s.zip_code_prefix)