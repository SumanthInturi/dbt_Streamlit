-- models/gold/fact_page_views.sql
{{
  config(
    materialized         = 'incremental',
    unique_key           = 'view_fact_sk',
    incremental_strategy = 'merge'
  )
}}

select
    {{ dbt_utils.generate_surrogate_key(['pv.view_sk']) }}  as view_fact_sk,
    dr.recipe_sk,
    du.user_sk,
    to_number(to_char(pv.view_date, 'YYYYMMDD'))            as date_sk,
    dg.geo_sk,
    pv.device_type,
    pv.referrer_category,
    pv.session_id,
    pv.viewed_at,
    1                                                        as view_count,
    current_timestamp()                                      as _loaded_at
from {{ ref('stg_page_views') }}   pv
left join {{ ref('stg_recipes') }} sr on pv.recipe_id    = sr.recipe_id and sr._is_current = true
left join {{ ref('dim_recipe') }}  dr on sr.recipe_sk    = dr.recipe_sk
left join {{ ref('stg_users') }}   su on pv.user_id      = su.user_id   and su._is_current = true
left join {{ ref('dim_user') }}    du on su.user_sk       = du.user_sk
left join {{ ref('dim_geography') }} dg on pv.country_code = dg.country_code

{% if is_incremental() %}
  where pv._valid_from > (select max(_loaded_at) from {{ this }})
{% endif %}
