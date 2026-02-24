-- models/gold/fact_ratings.sql
{{
  config(materialized='table')
}}

select
    {{ dbt_utils.generate_surrogate_key(['rt.rating_sk']) }} as rating_fact_sk,
    dr.recipe_sk,
    du.user_sk,
    to_number(to_char(rt.created_at::date, 'YYYYMMDD'))     as date_sk,
    rt.score,
    case when rt.review_text is not null then true else false end as has_review_text,
    length(coalesce(rt.review_text, ''))                    as review_text_length,
    current_timestamp()                                      as _loaded_at
from {{ ref('stg_ratings') }}      rt
left join {{ ref('stg_recipes') }} sr on rt.recipe_id = sr.recipe_id and sr._is_current = true
left join {{ ref('dim_recipe') }}  dr on sr.recipe_sk = dr.recipe_sk
left join {{ ref('stg_users') }}   su on rt.user_id   = su.user_id   and su._is_current = true
left join {{ ref('dim_user') }}    du on su.user_sk   = du.user_sk
