-- models/bronze/raw_users.sql
-- Bronze Layer: Raw ingestion of Users from SQL Server via seeds/ADF
-- Append-only, no transformations, full audit metadata

{{
  config(
    materialized  = 'incremental',
    unique_key    = '_raw_id',
    incremental_strategy = 'append'
  )
}}

with source as (
    select * from {{ ref('raw_users') }}   -- seed / or replace with source() when ADF lands files
),

bronze as (
    select
        {{ dbt_utils.generate_surrogate_key(['user_id', 'created_at']) }} as _raw_id,
        user_id                         as _src_user_id,
        to_variant(object_construct(
            'user_id',       user_id,
            'username',      username,
            'email',         email,
            'password_hash', password_hash,
            'full_name',     full_name,
            'role',          role,
            'country',       country,
            'created_at',    created_at,
            'is_active',     is_active
        ))                              as _raw_payload,
        current_timestamp()             as _ingested_at,
        'seeds/raw_users'               as _source_file,
        'batch_' || to_char(current_date, 'YYYYMMDD') as _batch_id,
        'INSERT'                        as _change_type
    from source
)

select * from bronze

{% if is_incremental() %}
  where _src_user_id not in (select _src_user_id from {{ this }})
{% endif %}
