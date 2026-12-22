-- 09_adjusted_ranking.sql
-- Opportunity ranking that rewards a locality-cuisine pair for beating its cuisine's
-- citywide median rating (instead of raw rating, which favoured cafes and Continental).
-- Requires the view created in 04_create_view.sql.
-- Run once with @min_n = 10 and once with @min_n = 15 (sensitivity check).

USE zomato;
SET @min_n = 10;

WITH cuisine_ranked AS (
    SELECT primary_cuisine, rating,
           ROW_NUMBER() OVER (PARTITION BY primary_cuisine ORDER BY rating) AS rn,
           COUNT(*)     OVER (PARTITION BY primary_cuisine)                 AS cnt
    FROM restaurants
    WHERE reliable_rating = 1
),
cuisine_baseline AS (
    SELECT primary_cuisine,
           AVG(CASE WHEN rn BETWEEN cnt/2.0 AND cnt/2.0 + 1 THEN rating END) AS cuisine_median
    FROM cuisine_ranked
    GROUP BY primary_cuisine
),
combo AS (
    SELECT s.locality, s.primary_cuisine, s.all_restaurants, s.reliable_restaurants,
           s.median_rating, s.median_votes,
           s.median_rating - b.cuisine_median AS vs_baseline
    FROM locality_cuisine_stats s
    JOIN cuisine_baseline b ON b.primary_cuisine = s.primary_cuisine
    WHERE s.reliable_restaurants >= @min_n
),
scored AS (
    SELECT combo.*,
           PERCENT_RANK() OVER (ORDER BY vs_baseline)         AS quality_pct,
           PERCENT_RANK() OVER (ORDER BY median_votes)        AS demand_pct,
           1 - PERCENT_RANK() OVER (ORDER BY all_restaurants) AS low_competition_pct
    FROM combo
)
SELECT locality, primary_cuisine, all_restaurants, reliable_restaurants,
       ROUND(median_rating, 2) AS median_rating,
       ROUND(vs_baseline, 2)   AS vs_cuisine_baseline,
       ROUND(median_votes)     AS median_votes,
       ROUND(quality_pct + demand_pct + low_competition_pct, 2) AS adjusted_score
FROM scored
ORDER BY adjusted_score DESC, reliable_restaurants DESC
LIMIT 15;