-- models/bronze/raw_comments.sql
{{
  config(materialized='incremental', unique_key='_raw_id', incremental_strategy='append')
}}

with source as (select * from {{ ref('raw_comments') }}),
bronze as (
    select
        {{ dbt_utils.generate_surrogate_key(['comment_id', 'created_at']) }} as _raw_id,
        comment_id              as _src_comment_id,
        to_variant(object_construct(
            'comment_id',        comment_id,
            'recipe_id',         recipe_id,
            'user_id',           user_id,
            'parent_comment_id', parent_comment_id,
            'body',              body,
            'is_approved',       is_approved,
            'created_at',        created_at
        ))                      as _raw_payload,
        current_timestamp()     as _ingested_at,
        'seeds/raw_comments'    as _source_file,
        'batch_' || to_char(current_date, 'YYYYMMDD') as _batch_id
    from source
)
select * from bronze
{% if is_incremental() %}
  where _src_comment_id not in (select _src_comment_id from {{ this }})
{% endif %}
