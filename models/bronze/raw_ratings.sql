-- models/bronze/raw_ratings.sql
{{
  config(materialized='incremental', unique_key='_raw_id', incremental_strategy='append')
}}

with source as (select * from {{ ref('raw_ratings') }}),
bronze as (
    select
        {{ dbt_utils.generate_surrogate_key(['rating_id', 'created_at']) }} as _raw_id,
        rating_id               as _src_rating_id,
        to_variant(object_construct(
            'rating_id',    rating_id,
            'recipe_id',    recipe_id,
            'user_id',      user_id,
            'score',        score,
            'review_text',  review_text,
            'created_at',   created_at
        ))                      as _raw_payload,
        current_timestamp()     as _ingested_at,
        'seeds/raw_ratings'     as _source_file,
        'batch_' || to_char(current_date, 'YYYYMMDD') as _batch_id
    from source
)
select * from bronze
{% if is_incremental() %}
  where _src_rating_id not in (select _src_rating_id from {{ this }})
{% endif %}
