USE zomato;

CREATE OR REPLACE VIEW locality_cuisine_stats AS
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
)
SELECT m.locality, m.primary_cuisine, t.all_restaurants, m.reliable_restaurants,
       m.median_rating, m.median_votes
FROM medians m
JOIN totals t ON t.locality = m.locality AND t.primary_cuisine = m.primary_cuisine;

SELECT COUNT(*) FROM zomato.locality_cuisine_stats;