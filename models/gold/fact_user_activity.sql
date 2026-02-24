-- models/gold/fact_user_activity.sql
-- Daily rollup of all user activity across the platform
{{
  config(materialized='table')
}}

with authored as (
    select author_id as user_id, published_at::date as activity_date, count(*) as cnt
    from {{ ref('stg_recipes') }}
    where _is_current = true and status = 'published'
    group by 1, 2
),
commented as (
    select user_id, created_at::date as activity_date, count(*) as cnt
    from {{ ref('stg_comments') }}
    group by 1, 2
),
rated as (
    select user_id, created_at::date as activity_date, count(*) as cnt
    from {{ ref('stg_ratings') }}
    group by 1, 2
),
bookmarked as (
    select user_id, created_at::date as activity_date, count(*) as cnt
    from {{ ref('raw_bookmarks') }}
    group by 1, 2
),
viewed as (
    select user_id, view_date as activity_date, count(*) as cnt
    from {{ ref('stg_page_views') }}
    where user_id is not null
    group by 1, 2
),
spine as (
    select user_id, activity_date from authored
    union select user_id, activity_date from commented
    union select user_id, activity_date from rated
    union select user_id, activity_date from bookmarked
    union select user_id, activity_date from viewed
)

select
    {{ dbt_utils.generate_surrogate_key(['s.user_id','s.activity_date']) }} as activity_sk,
    du.user_sk,
    to_number(to_char(s.activity_date, 'YYYYMMDD'))         as date_sk,
    s.activity_date,
    coalesce(a.cnt, 0)      as recipes_authored,
    coalesce(c.cnt, 0)      as comments_posted,
    coalesce(r.cnt, 0)      as ratings_given,
    coalesce(b.cnt, 0)      as bookmarks_added,
    coalesce(v.cnt, 0)      as views_generated,
    coalesce(a.cnt,0) + coalesce(c.cnt,0) + coalesce(r.cnt,0) + coalesce(b.cnt,0) as total_activity,
    current_timestamp()     as _loaded_at
from spine s
left join authored    a  on s.user_id = a.user_id   and s.activity_date = a.activity_date
left join commented   c  on s.user_id = c.user_id   and s.activity_date = c.activity_date
left join rated       r  on s.user_id = r.user_id   and s.activity_date = r.activity_date
left join bookmarked  b  on s.user_id = b.user_id   and s.activity_date = b.activity_date
left join viewed      v  on s.user_id = v.user_id   and s.activity_date = v.activity_date
left join {{ ref('stg_users') }} su on s.user_id = su.user_id and su._is_current = true
left join {{ ref('dim_user') }}  du on su.user_sk = du.user_sk
