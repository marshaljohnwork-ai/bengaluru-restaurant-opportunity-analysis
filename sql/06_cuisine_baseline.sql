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
)
SELECT s.locality, s.primary_cuisine, s.all_restaurants, s.reliable_restaurants,
       ROUND(s.median_rating, 2)  AS median_rating,
       ROUND(b.cuisine_median, 2) AS cuisine_citywide_median,
       ROUND(s.median_rating - b.cuisine_median, 2) AS vs_cuisine_baseline
FROM locality_cuisine_stats s
JOIN cuisine_baseline b ON b.primary_cuisine = s.primary_cuisine
WHERE (s.locality, s.primary_cuisine) IN (
    ('Whitefield','Continental'), ('Indiranagar','Continental'), ('New BEL Road','Cafe'),
    ('Banashankari','Cafe'), ('Jayanagar','Cafe'), ('HSR','Continental'),
    ('Marathahalli','Continental'), ('Jeevan Bhima Nagar','North Indian'),
    ('Residency Road','North Indian'), ('Frazer Town','Bakery'), ('Malleshwaram','South Indian'))
ORDER BY vs_cuisine_baseline DESC;