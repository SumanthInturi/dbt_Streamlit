-- models/silver/stg_comments.sql
{{
  config(
    materialized         = 'incremental',
    unique_key           = 'comment_sk',
    incremental_strategy = 'merge'
  )
}}

with source as (
    select
        _raw_payload:comment_id::number         as comment_id,
        _raw_payload:recipe_id::number          as recipe_id,
        _raw_payload:user_id::number            as user_id,
        _raw_payload:parent_comment_id::number  as parent_comment_id,
        _raw_payload:body::varchar              as body,
        _raw_payload:is_approved::boolean       as is_approved,
        _raw_payload:created_at::timestamp_ntz  as created_at,
        _ingested_at
    from {{ ref('raw_comments') }}
    {% if is_incremental() %}
      where _ingested_at > (select max(_ingested_at) from {{ this }})
    {% endif %}
)

select
    {{ dbt_utils.generate_surrogate_key(['comment_id']) }}  as comment_sk,
    comment_id,
    recipe_id,
    user_id,
    parent_comment_id,
    trim(body)                                              as body,
    length(trim(body))                                      as body_char_count,
    coalesce(is_approved, false)                            as is_approved,
    created_at,
    _ingested_at                                            as _valid_from,
    current_timestamp()                                     as _updated_at
from source
where comment_id is not null
  and recipe_id  is not null
  and body       is not null
