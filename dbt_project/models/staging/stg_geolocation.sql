-- Trap 2: ~1M raw rows -> one row per zip prefix.
-- Median coordinates (robust to outliers). Points outside Brazil's bounding box are dropped.
select
    lpad(trim(geolocation_zip_code_prefix), 5, '0') as zip_code_prefix,
    median(cast(geolocation_lat as double)) as latitude,
    median(cast(geolocation_lng as double)) as longitude,
    mode(lower(trim(geolocation_city))) as city,
    mode(upper(trim(geolocation_state))) as state,
    count(*) as n_points
from {{ source('bronze', 'geolocation') }}
where try_cast(geolocation_lat as double) between -34 and 6
  and try_cast(geolocation_lng as double) between -74 and -34
  and nullif(trim(geolocation_zip_code_prefix), '') is not null
group by 1