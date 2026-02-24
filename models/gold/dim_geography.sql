-- models/gold/dim_geography.sql
{{
  config(materialized='table')
}}

-- Derived from page_view country codes; extend with a full ISO lookup table later
with countries as (
    select distinct
        coalesce(country_code, 'UNKNOWN')   as country_code
    from {{ ref('stg_page_views') }}
    union
    select distinct upper(left(country, 2))
    from {{ ref('stg_users') }}
    where country is not null
),

enriched as (
    select
        country_code,
        case country_code
            when 'US' then 'United States'
            when 'GB' then 'United Kingdom'
            when 'AU' then 'Australia'
            when 'IN' then 'India'
            when 'ES' then 'Spain'
            when 'IT' then 'Italy'
            when 'CA' then 'Canada'
            when 'DE' then 'Germany'
            when 'FR' then 'France'
            else 'Other'
        end                                 as country_name,
        case country_code
            when 'US' then 'Americas'
            when 'CA' then 'Americas'
            when 'GB' then 'Europe'
            when 'DE' then 'Europe'
            when 'ES' then 'Europe'
            when 'IT' then 'Europe'
            when 'FR' then 'Europe'
            when 'AU' then 'Asia Pacific'
            when 'IN' then 'Asia Pacific'
            else 'Other'
        end                                 as region,
        case country_code
            when 'US' then 'North America'
            when 'CA' then 'North America'
            when 'GB' then 'Europe'
            when 'DE' then 'Europe'
            when 'ES' then 'Europe'
            when 'IT' then 'Europe'
            when 'FR' then 'Europe'
            when 'AU' then 'Oceania'
            when 'IN' then 'Asia'
            else 'Unknown'
        end                                 as continent
    from countries
)

select
    {{ dbt_utils.generate_surrogate_key(['country_code']) }} as geo_sk,
    country_code,
    country_name,
    region,
    continent
from enriched
