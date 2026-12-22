USE zomato;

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
locality_ranked AS (
    SELECT locality, rating,
           ROW_NUMBER() OVER (PARTITION BY locality ORDER BY rating) AS rn,
           COUNT(*)     OVER (PARTITION BY locality)                 AS cnt
    FROM restaurants
    WHERE reliable_rating = 1
),
locality_baseline AS (
    SELECT locality,
           AVG(CASE WHEN rn BETWEEN cnt/2.0 AND cnt/2.0 + 1 THEN rating END) AS locality_median
    FROM locality_ranked
    GROUP BY locality
)
SELECT s.locality, s.primary_cuisine, s.all_restaurants, s.reliable_restaurants,
       ROUND(s.median_rating, 2)    AS median_rating,
       ROUND(cb.cuisine_median, 2)  AS cuisine_median,
       ROUND(lb.locality_median, 2) AS locality_median,
       ROUND(s.median_rating - cb.cuisine_median, 2)  AS vs_cuisine,
       ROUND(s.median_rating - lb.locality_median, 2) AS vs_locality,
       ROUND(s.median_votes) AS median_votes
FROM locality_cuisine_stats s
JOIN cuisine_baseline  cb ON cb.primary_cuisine = s.primary_cuisine
JOIN locality_baseline lb ON lb.locality = s.locality
WHERE (s.locality, s.primary_cuisine) IN (
    ('Jeevan Bhima Nagar','North Indian'), ('Jayanagar','Cafe'), ('Basavanagudi','North Indian'),
    ('Frazer Town','Bakery'), ('Whitefield','Continental'), ('Malleshwaram','South Indian'))
ORDER BY s.reliable_restaurants DESC;