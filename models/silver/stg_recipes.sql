-- models/silver/stg_recipes.sql
{{
  config(
    materialized         = 'incremental',
    unique_key           = 'recipe_sk',
    incremental_strategy = 'merge',
    merge_update_columns = ['title','status','cuisine_type','difficulty','_valid_to','_is_current','_updated_at']
  )
}}

with source as (
    select
        _src_recipe_id,
        _raw_payload:recipe_id::number          as recipe_id,
        _raw_payload:author_id::number          as author_id,
        _raw_payload:category_id::number        as category_id,
        _raw_payload:title::varchar             as title,
        _raw_payload:slug::varchar              as slug,
        _raw_payload:description::varchar       as description,
        _raw_payload:prep_time_min::number      as prep_time_min,
        _raw_payload:cook_time_min::number      as cook_time_min,
        _raw_payload:servings::number           as servings,
        lower(_raw_payload:difficulty::varchar) as difficulty,
        initcap(_raw_payload:cuisine_type::varchar) as cuisine_type,
        lower(_raw_payload:status::varchar)     as status,
        _raw_payload:published_at::timestamp_ntz as published_at,
        _raw_payload:created_at::timestamp_ntz  as created_at,
        _raw_payload:updated_at::timestamp_ntz  as updated_at,
        _ingested_at
    from {{ ref('raw_recipes') }}

    {% if is_incremental() %}
      where _ingested_at > (select max(_ingested_at) from {{ this }})
    {% endif %}
),

cleaned as (
    select
        {{ dbt_utils.generate_surrogate_key(['recipe_id', 'updated_at']) }} as recipe_sk,
        recipe_id,
        author_id,
        category_id,
        trim(title)                                         as title,
        slug,
        description,
        coalesce(prep_time_min, 0)                          as prep_time_min,
        coalesce(cook_time_min, 0)                          as cook_time_min,
        coalesce(prep_time_min, 0) + coalesce(cook_time_min, 0) as total_time_min,
        coalesce(servings, 1)                               as servings,
        case
            when difficulty in ('easy','medium','hard') then difficulty
            else 'unknown'
        end                                                 as difficulty,
        cuisine_type,
        case
            when status in ('published','draft','archived') then status
            else 'draft'
        end                                                 as status,
        published_at,
        created_at,
        updated_at,
        -- SCD2
        _ingested_at                                        as _valid_from,
        cast('9999-12-31' as timestamp_ntz)                 as _valid_to,
        true                                                as _is_current,
        current_timestamp()                                 as _updated_at
    from source
    where recipe_id is not null
      and title is not null
)

select * from cleaned
