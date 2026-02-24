-- models/bronze/raw_page_views.sql
{{
  config(materialized='incremental', unique_key='_raw_id', incremental_strategy='append')
}}

with source as (select * from {{ ref('raw_page_views') }}),
bronze as (
    select
        {{ dbt_utils.generate_surrogate_key(['view_id', 'viewed_at']) }} as _raw_id,
        view_id                 as _src_view_id,
        to_variant(object_construct(
            'view_id',      view_id,
            'recipe_id',    recipe_id,
            'user_id',      user_id,
            'session_id',   session_id,
            'ip_address',   ip_address,
            'referrer_url', referrer_url,
            'device_type',  device_type,
            'country_code', country_code,
            'viewed_at',    viewed_at
        ))                      as _raw_payload,
        current_timestamp()     as _ingested_at,
        'seeds/raw_page_views'  as _source_file,
        'batch_' || to_char(current_date, 'YYYYMMDD') as _batch_id
    from source
)
select * from bronze
{% if is_incremental() %}
  where _src_view_id not in (select _src_view_id from {{ this }})
{% endif %}
