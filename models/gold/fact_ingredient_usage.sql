-- models/gold/fact_ingredient_usage.sql
{{
  config(materialized='table')
}}

select
    {{ dbt_utils.generate_surrogate_key(['ri.recipe_sk','ri.ingredient_sk']) }} as usage_sk,
    ri.recipe_sk,
    ri.ingredient_sk,
    to_number(to_char(sr.published_at::date, 'YYYYMMDD'))   as date_sk,
    sr.published_at::date                                    as published_date,
    ri.quantity,
    ri.unit,
    ri.preparation_note,
    di.category                                              as ingredient_category,
    di.is_allergen,
    current_timestamp()                                      as _loaded_at
from {{ ref('stg_recipe_ingredients') }} ri
left join {{ ref('stg_recipes') }}   sr on ri.recipe_sk     = sr.recipe_sk
left join {{ ref('dim_ingredient') }} di on ri.ingredient_sk = di.ingredient_sk
