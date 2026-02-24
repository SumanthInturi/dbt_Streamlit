-- models/gold/fact_recipe_performance.sql
-- Aggregated daily recipe performance: views, ratings, comments, bookmarks
{{
  config(
    materialized  = 'incremental',
    unique_key    = 'perf_sk',
    incremental_strategy = 'merge'
  )
}}

with views as (
    select
        recipe_id,
        view_date,
        count(*)                        as total_views,
        count(distinct session_id)      as unique_sessions,
        count(distinct user_id)         as unique_viewers
    from {{ ref('stg_page_views') }}
    {% if is_incremental() %}
      where view_date >= (select max(snapshot_date) - 1 from {{ this }})
    {% endif %}
    group by 1, 2
),

ratings as (
    select
        recipe_id,
        created_at::date                as rating_date,
        count(*)                        as total_ratings,
        avg(score)                      as avg_rating_score,
        min(score)                      as min_rating,
        max(score)                      as max_rating
    from {{ ref('stg_ratings') }}
    group by 1, 2
),

comments as (
    select
        recipe_id,
        created_at::date                as comment_date,
        count(*)                        as total_comments,
        count(case when parent_comment_id is null then 1 end) as root_comments,
        count(case when parent_comment_id is not null then 1 end) as reply_count
    from {{ ref('stg_comments') }}
    where is_approved = true
    group by 1, 2
),

bookmarks as (
    select
        recipe_id,
        created_at::date                as bookmark_date,
        count(*)                        as total_bookmarks
    from {{ ref('raw_bookmarks') }}
    group by 1, 2
),

spine as (
    select recipe_id, view_date as snapshot_date from views
    union
    select recipe_id, rating_date  from ratings
    union
    select recipe_id, comment_date from comments
    union
    select recipe_id, bookmark_date from bookmarks
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['s.recipe_id', 's.snapshot_date']) }} as perf_sk,
        -- keys
        dr.recipe_sk,
        du.user_sk                                                                  as author_sk,
        to_number(to_char(s.snapshot_date, 'YYYYMMDD'))                             as date_sk,
        s.snapshot_date,
        -- measures
        coalesce(v.total_views, 0)          as total_views,
        coalesce(v.unique_sessions, 0)      as unique_sessions,
        coalesce(v.unique_viewers, 0)       as unique_viewers,
        coalesce(r.total_ratings, 0)        as total_ratings,
        round(coalesce(r.avg_rating_score, 0), 2) as avg_rating_score,
        coalesce(c.total_comments, 0)       as total_comments,
        coalesce(c.reply_count, 0)          as total_replies,
        coalesce(b.total_bookmarks, 0)      as total_bookmarks,
        -- derived engagement rate = (comments + ratings + bookmarks) / views
        case
            when coalesce(v.total_views, 0) = 0 then 0
            else round(
                (coalesce(c.total_comments,0) + coalesce(r.total_ratings,0) + coalesce(b.total_bookmarks,0))
                / v.total_views::float, 4)
        end                                 as engagement_rate,
        current_timestamp()                 as _loaded_at
    from spine s
    left join views     v  on s.recipe_id = v.recipe_id and s.snapshot_date = v.view_date
    left join ratings   r  on s.recipe_id = r.recipe_id and s.snapshot_date = r.rating_date
    left join comments  c  on s.recipe_id = c.recipe_id and s.snapshot_date = c.comment_date
    left join bookmarks b  on s.recipe_id = b.recipe_id and s.snapshot_date = b.bookmark_date
    left join {{ ref('stg_recipes') }} sr on s.recipe_id = sr.recipe_id and sr._is_current = true
    left join {{ ref('dim_recipe') }}  dr on sr.recipe_sk = dr.recipe_sk
    left join {{ ref('stg_users') }}   su on sr.author_id = su.user_id   and su._is_current = true
    left join {{ ref('dim_user') }}    du on su.user_sk   = du.user_sk
)

select * from final
