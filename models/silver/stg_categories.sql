-- models/silver/stg_categories.sql
{{
  config(materialized='table')
}}

select
    {{ dbt_utils.generate_surrogate_key(['category_id']) }}     as category_sk,
    category_id,
    initcap(trim(name))         as name,
    slug,
    parent_id                   as parent_category_id,
    nullif(trim(description), '') as description,
    current_timestamp()         as _updated_at
from {{ ref('raw_categories') }}
where category_id is not null
