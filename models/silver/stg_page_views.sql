-- models/silver/stg_page_views.sql
{{
  config(
    materialized         = 'incremental',
    unique_key           = 'view_sk',
    incremental_strategy = 'merge'
  )
}}

with source as (
    select
        _raw_payload:view_id::number            as view_id,
        _raw_payload:recipe_id::number          as recipe_id,
        _raw_payload:user_id::number            as user_id,
        _raw_payload:session_id::varchar        as session_id,
        _raw_payload:referrer_url::varchar      as referrer_url,
        _raw_payload:device_type::varchar       as device_type,
        upper(_raw_payload:country_code::varchar) as country_code,
        _raw_payload:viewed_at::timestamp_ntz   as viewed_at,
        _ingested_at
    from {{ ref('raw_page_views') }}
    {% if is_incremental() %}
      where _ingested_at > (select max(_ingested_at) from {{ this }})
    {% endif %}
)

select
    {{ dbt_utils.generate_surrogate_key(['view_id']) }}     as view_sk,
    view_id,
    recipe_id,
    user_id,
    session_id,
    lower(device_type)                                      as device_type,
    country_code,
    case
        when referrer_url ilike '%google%'    then 'organic_search'
        when referrer_url ilike '%bing%'      then 'organic_search'
        when referrer_url ilike '%pinterest%' then 'social'
        when referrer_url ilike '%instagram%' then 'social'
        when referrer_url ilike '%facebook%'  then 'social'
        when referrer_url = 'direct'          then 'direct'
        else 'referral'
    end                                                     as referrer_category,
    viewed_at,
    viewed_at::date                                         as view_date,
    _ingested_at                                            as _valid_from,
    current_timestamp()                                     as _updated_at
from source
where view_id   is not null
  and recipe_id is not null
  and viewed_at is not null
