-- Fan-out guard: int_orders must have exactly as many rows as stg_orders.
select a.n as int_orders_rows, b.n as stg_orders_rows
from (select count(*) as n from {{ ref('int_orders') }}) a,
     (select count(*) as n from {{ ref('stg_orders') }}) b
where a.n <> b.n