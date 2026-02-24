-- models/gold/dim_user.sql
{{
  config(materialized='table')
}}

select
    u.user_sk,
    u.user_id,
    u.username,
    u.full_name,
    u.role,
    u.country,
    u.is_active,
    year(u.created_at)              as member_since_year,
    u.created_at                    as member_since_date,
    datediff('day', u.created_at, current_date()) as days_since_joined,
    u._valid_from,
    u._valid_to,
    u._is_current
from {{ ref('stg_users') }} u
