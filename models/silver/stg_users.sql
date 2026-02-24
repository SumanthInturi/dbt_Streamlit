-- models/silver/stg_users.sql
-- Silver Layer: Typed, validated, SCD Type 2 for Users

{{
  config(
    materialized         = 'incremental',
    unique_key           = 'user_sk',
    incremental_strategy = 'merge',
    merge_update_columns = ['username','full_name','role','country','is_active','_valid_to','_is_current','_updated_at']
  )
}}

with source as (
    -- Parse from bronze VARIANT payload
    select
        _src_user_id,
        _raw_payload:user_id::number        as user_id,
        _raw_payload:username::varchar      as username,
        _raw_payload:email::varchar         as email,
        _raw_payload:full_name::varchar     as full_name,
        upper(trim(_raw_payload:role::varchar)) as role,
        initcap(_raw_payload:country::varchar)  as country,
        _raw_payload:created_at::timestamp_ntz  as created_at,
        _raw_payload:is_active::boolean     as is_active,
        _ingested_at
    from {{ ref('raw_users') }}            -- bronze model

    {% if is_incremental() %}
      where _ingested_at > (select max(_ingested_at) from {{ this }})
    {% endif %}
),

deduplicated as (
    -- Keep the latest record per user
    select *,
        row_number() over (partition by user_id order by _ingested_at desc) as rn
    from source
),

cleaned as (
    select
        {{ dbt_utils.generate_surrogate_key(['user_id', 'created_at']) }} as user_sk,
        user_id,
        coalesce(username, 'unknown_' || user_id::varchar)  as username,
        lower(trim(email))                                  as email,
        coalesce(full_name, username)                       as full_name,
        case
            when role in ('AUTHOR','READER','ADMIN') then role
            else 'READER'
        end                                                 as role,
        coalesce(country, 'Unknown')                        as country,
        coalesce(is_active, true)                           as is_active,
        coalesce(created_at, _ingested_at)                  as created_at,
        -- SCD2 columns
        _ingested_at                                        as _valid_from,
        cast('9999-12-31' as timestamp_ntz)                 as _valid_to,
        true                                                as _is_current,
        current_timestamp()                                 as _updated_at
    from deduplicated
    where rn = 1
      and email is not null          -- basic quality gate
      and user_id is not null
)

select * from cleaned
