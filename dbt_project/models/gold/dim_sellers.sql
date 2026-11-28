select
    s.seller_id as seller_key,
    s.city,
    s.state,
    s.zip_code_prefix,
    g.latitude,
    g.longitude
from {{ ref('stg_sellers') }} s
left join {{ ref('stg_geolocation') }} g on g.zip_code_prefix = s.zip_code_prefix