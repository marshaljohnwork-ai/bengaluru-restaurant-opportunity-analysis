USE zomato;

WITH reliable AS (
    SELECT locality, primary_cuisine, rating, num_ratings,
           ROW_NUMBER() OVER (PARTITION BY locality, primary_cuisine ORDER BY rating)      AS rn_rating,
           ROW_NUMBER() OVER (PARTITION BY locality, primary_cuisine ORDER BY num_ratings) AS rn_votes,
           COUNT(*)     OVER (PARTITION BY locality, primary_cuisine)                      AS cnt
    FROM restaurants
    WHERE reliable_rating = 1
),
medians AS (
    SELECT locality, primary_cuisine,
           MAX(cnt) AS reliable_restaurants,
           AVG(CASE WHEN rn_rating BETWEEN cnt/2.0 AND cnt/2.0 + 1 THEN rating      END) AS median_rating,
           AVG(CASE WHEN rn_votes  BETWEEN cnt/2.0 AND cnt/2.0 + 1 THEN num_ratings END) AS median_votes
    FROM reliable
    GROUP BY locality, primary_cuisine
),
totals AS (
    SELECT locality, primary_cuisine, COUNT(*) AS all_restaurants
    FROM restaurants
    GROUP BY locality, primary_cuisine
),
eligible AS (
    SELECT m.locality, m.primary_cuisine, m.reliable_restaurants,
           m.median_rating, m.median_votes, t.all_restaurants
    FROM medians m
    JOIN totals t ON t.locality = m.locality AND t.primary_cuisine = m.primary_cuisine
    WHERE m.reliable_restaurants >= 10
),
scored AS (
    SELECT eligible.*,
           PERCENT_RANK() OVER (ORDER BY median_rating)       AS quality_pct,
           PERCENT_RANK() OVER (ORDER BY median_votes)        AS demand_pct,
           1 - PERCENT_RANK() OVER (ORDER BY all_restaurants) AS low_competition_pct
    FROM eligible
)
SELECT locality, primary_cuisine, all_restaurants, reliable_restaurants,
       ROUND(median_rating, 2) AS median_rating,
       ROUND(median_votes)     AS median_votes,
       ROUND(quality_pct + demand_pct + low_competition_pct, 2) AS opportunity_score
FROM scored
ORDER BY opportunity_score DESC, reliable_restaurants DESC
LIMIT 15;