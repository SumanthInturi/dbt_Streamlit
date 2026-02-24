-- models/silver/stg_recipe_ingredients.sql
{{
  config(materialized='incremental', unique_key=['recipe_sk','ingredient_sk'], incremental_strategy='merge')
}}

with ri as (
    select * from {{ ref('raw_recipe_ingredients') }}
),
r_sk as (
    select recipe_id, recipe_sk from {{ ref('stg_recipes') }} where _is_current = true
),
i_sk as (
    select ingredient_id, ingredient_sk from {{ ref('stg_ingredients') }}
)

select
    r_sk.recipe_sk,
    i_sk.ingredient_sk,
    ri.quantity::float          as quantity,
    trim(ri.unit)               as unit,
    nullif(trim(ri.preparation_note), '') as preparation_note,
    ri.sort_order::number       as sort_order,
    current_timestamp()         as _updated_at
from ri
join r_sk on ri.recipe_id     = r_sk.recipe_id
join i_sk on ri.ingredient_id = i_sk.ingredient_id
