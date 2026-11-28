-- One row per order. Some orders have several reviews: keep the latest answered one.
select
    order_id,
    review_id,
    review_score,
    review_created_at,
    review_answered_at,
    count(*) over (partition by order_id) as n_reviews_for_order
from {{ ref('stg_order_reviews') }}
qualify row_number() over (
    partition by order_id
    order by review_answered_at desc nulls last, review_created_at desc nulls last, review_id desc
) = 1