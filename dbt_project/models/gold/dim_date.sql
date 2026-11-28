with days as (
    select cast(d as date) as date_day
    from generate_series(date '2016-09-01', date '2018-12-31', interval 1 day) as t(d)
)

select
    cast(strftime(date_day, '%Y%m%d') as integer) as date_key,
    date_day,
    year(date_day) as year_num,
    quarter(date_day) as quarter_num,
    month(date_day) as month_num,
    strftime(date_day, '%B') as month_name,
    strftime(date_day, '%Y-%m') as year_month,
    week(date_day) as iso_week,
    strftime(date_day, '%A') as day_name,
    isodow(date_day) in (6, 7) as is_weekend,
    (date_day >= cast('{{ var("start_date") }}' as date)
        and date_day < cast('{{ var("end_date_exclusive") }}' as date)) as is_in_scope_window
from days