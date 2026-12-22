USE zomato;
SET @min_n = 8;     -- run this with 10, then 8, then 15

SELECT locality, primary_cuisine, all_restaurants, reliable_restaurants,
       ROUND(median_rating, 2) AS median_rating,
       ROUND(median_votes)     AS median_votes,
       ROUND(quality_pct + demand_pct + low_competition_pct, 2) AS opportunity_score
FROM (
    SELECT s.*,
           PERCENT_RANK() OVER (ORDER BY median_rating)       AS quality_pct,
           PERCENT_RANK() OVER (ORDER BY median_votes)        AS demand_pct,
           1 - PERCENT_RANK() OVER (ORDER BY all_restaurants) AS low_competition_pct
    FROM locality_cuisine_stats s
    WHERE reliable_restaurants >= @min_n
) x
ORDER BY opportunity_score DESC, reliable_restaurants DESC
LIMIT 15;


