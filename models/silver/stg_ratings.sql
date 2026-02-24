-- models/silver/stg_ratings.sql
{{
  config(
    materialized         = 'incremental',
    unique_key           = 'rating_sk',
    incremental_strategy = 'merge'
  )
}}

with source as (
    select
        _raw_payload:rating_id::number      as rating_id,
        _raw_payload:recipe_id::number      as recipe_id,
        _raw_payload:user_id::number        as user_id,
        _raw_payload:score::number          as score,
        _raw_payload:review_text::varchar   as review_text,
        _raw_payload:created_at::timestamp_ntz as created_at,
        _ingested_at
    from {{ ref('raw_ratings') }}
    {% if is_incremental() %}
      where _ingested_at > (select max(_ingested_at) from {{ this }})
    {% endif %}
)

select
    {{ dbt_utils.generate_surrogate_key(['rating_id']) }}   as rating_sk,
    rating_id,
    recipe_id,
    user_id,
    case when score between 1 and 5 then score else null end as score,
    nullif(trim(review_text), '')                           as review_text,
    created_at,
    _ingested_at                                            as _valid_from,
    current_timestamp()                                     as _updated_at
from source
where rating_id is not null
  and recipe_id is not null
