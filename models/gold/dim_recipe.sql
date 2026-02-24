-- models/gold/dim_recipe.sql
{{
  config(materialized='table')
}}

select
    r.recipe_sk,
    r.recipe_id,
    r.title,
    r.slug,
    r.cuisine_type,
    r.difficulty,
    r.total_time_min,
    r.prep_time_min,
    r.cook_time_min,
    r.servings,
    r.status,
    c.name                          as category_name,
    c.slug                          as category_slug,
    u.full_name                     as author_name,
    u.username                      as author_username,
    year(r.published_at)            as published_year,
    month(r.published_at)           as published_month,
    r.published_at,
    r._valid_from,
    r._valid_to,
    r._is_current
from {{ ref('stg_recipes') }}    r
left join {{ ref('stg_categories') }} c on r.category_id = c.category_id
left join {{ ref('stg_users') }}      u on r.author_id   = u.user_id and u._is_current = true
