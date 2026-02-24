-- models/bronze/raw_recipes.sql
{{
  config(
    materialized  = 'incremental',
    unique_key    = '_raw_id',
    incremental_strategy = 'append'
  )
}}

with source as (
    select * from {{ ref('raw_recipes') }}
),

bronze as (
    select
        {{ dbt_utils.generate_surrogate_key(['recipe_id', 'updated_at']) }} as _raw_id,
        recipe_id                       as _src_recipe_id,
        to_variant(object_construct(
            'recipe_id',      recipe_id,
            'author_id',      author_id,
            'category_id',    category_id,
            'title',          title,
            'slug',           slug,
            'description',    description,
            'prep_time_min',  prep_time_min,
            'cook_time_min',  cook_time_min,
            'servings',       servings,
            'difficulty',     difficulty,
            'cuisine_type',   cuisine_type,
            'status',         status,
            'published_at',   published_at,
            'created_at',     created_at,
            'updated_at',     updated_at
        ))                              as _raw_payload,
        current_timestamp()             as _ingested_at,
        'seeds/raw_recipes'             as _source_file,
        'batch_' || to_char(current_date, 'YYYYMMDD') as _batch_id,
        'INSERT'                        as _change_type
    from source
)

select * from bronze

{% if is_incremental() %}
  where _src_recipe_id not in (select _src_recipe_id from {{ this }})
{% endif %}
