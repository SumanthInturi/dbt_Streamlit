-- models/gold/dim_date.sql
-- Date dimension: 2020-01-01 to 2030-12-31
{{
  config(materialized='table')
}}

with date_spine as (
    {{ dbt_utils.date_spine(
        datepart   = "day",
        start_date = "cast('2020-01-01' as date)",
        end_date   = "cast('2031-01-01' as date)"
    ) }}
),

final as (
    select
        to_number(to_char(date_day, 'YYYYMMDD'))    as date_sk,
        date_day                                     as full_date,
        year(date_day)                               as year,
        quarter(date_day)                            as quarter,
        month(date_day)                              as month,
        monthname(date_day)                          as month_name,
        weekofyear(date_day)                         as week_of_year,
        dayofweek(date_day)                          as day_of_week_num,
        dayname(date_day)                            as day_of_week,
        dayofmonth(date_day)                         as day_of_month,
        dayofyear(date_day)                          as day_of_year,
        case when dayofweek(date_day) in (0, 6) then true else false end as is_weekend,
        false                                        as is_holiday,   -- extend with holiday table
        'Q' || quarter(date_day)::varchar || '-' || year(date_day)::varchar as quarter_label,
        to_char(date_day, 'MON YYYY')                as month_year_label
    from date_spine
)

select * from final
