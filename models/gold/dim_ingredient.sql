-- models/gold/dim_ingredient.sql
{{
  config(materialized='table')
}}

select
    ingredient_sk,
    ingredient_id,
    name,
    category,
    is_allergen,
    coalesce(allergen_type, 'None') as allergen_type
from {{ ref('stg_ingredients') }}
