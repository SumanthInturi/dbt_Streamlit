-- models/silver/stg_ingredients.sql
{{
  config(materialized='table')
}}

select
    {{ dbt_utils.generate_surrogate_key(['ingredient_id']) }} as ingredient_sk,
    ingredient_id,
    initcap(trim(name))         as name,
    initcap(trim(category))     as category,
    cast(is_allergen as boolean) as is_allergen,
    nullif(trim(allergen_type), '') as allergen_type,
    current_timestamp()         as _updated_at
from {{ ref('raw_ingredients') }}
where ingredient_id is not null
  and name is not null
