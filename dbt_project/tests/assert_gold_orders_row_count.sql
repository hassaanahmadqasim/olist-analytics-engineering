-- fct_orders must hold exactly the in-scope silver orders.
select a.n as gold_rows, b.n as silver_rows
from (select count(*) as n from {{ ref('fct_orders') }}) a,
     (select count(*) as n from {{ ref('stg_orders') }} where is_in_scope) b
where a.n <> b.n