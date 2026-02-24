-- models/bronze/raw_ingredients.sql
{{
  config(materialized='incremental', unique_key='_raw_id', incremental_strategy='append')
}}

with source as (select * from {{ ref('raw_ingredients') }}),
bronze as (
    select
        {{ dbt_utils.generate_surrogate_key(['ingredient_id']) }} as _raw_id,
        ingredient_id           as _src_ingredient_id,
        to_variant(object_construct(
            'ingredient_id', ingredient_id,
            'name',          name,
            'category',      category,
            'is_allergen',   is_allergen,
            'allergen_type', allergen_type
        ))                      as _raw_payload,
        current_timestamp()     as _ingested_at,
        'seeds/raw_ingredients' as _source_file,
        'batch_' || to_char(current_date, 'YYYYMMDD') as _batch_id
    from source
)
select * from bronze
{% if is_incremental() %}
  where _src_ingredient_id not in (select _src_ingredient_id from {{ this }})
{% endif %}
