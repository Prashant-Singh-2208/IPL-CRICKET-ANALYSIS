-- 1. Dismissal types
SELECT wicket_type,
       COUNT(*) AS dismissals,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct
FROM deliveries
WHERE wicket_type <> ''
GROUP BY wicket_type
ORDER BY dismissals DESC;

-- 2. Top 10 run scorers 
SELECT striker,
       SUM(runs_of_bat) AS runs,
       COUNT(*) AS balls_faced,
       ROUND(SUM(runs_of_bat) * 100.0 / COUNT(*), 2) AS strike_rate
FROM deliveries
WHERE COALESCE(wide, 0) = 0
GROUP BY striker
ORDER BY runs DESC
LIMIT 10;

-- 3. Most catches
SELECT fielder, COUNT(*) AS catches
FROM deliveries
WHERE wicket_type = 'caught' AND fielder <> ''
GROUP BY fielder
ORDER BY catches DESC
LIMIT 10;

-- 4-6. Economy by phase 
WITH balls AS (
    SELECT bowler, runs_of_bat + extras AS runs, wide,
           FLOOR("over"::numeric) AS over_no
    FROM deliveries
),
phased AS (
    SELECT 'All overs' AS phase, * FROM balls
    UNION ALL
    SELECT 'Powerplay', * FROM balls WHERE over_no BETWEEN 0 AND 5
    UNION ALL
    SELECT 'Death', * FROM balls WHERE over_no BETWEEN 15 AND 19
),
economy AS (
    SELECT phase, bowler,
           COUNT(*) FILTER (WHERE COALESCE(wide, 0) = 0) AS legal_balls,
           ROUND(SUM(runs) * 6.0
                 / NULLIF(COUNT(*) FILTER (WHERE COALESCE(wide, 0) = 0), 0), 2) AS economy
    FROM phased
    GROUP BY phase, bowler
    HAVING COUNT(*) FILTER (WHERE COALESCE(wide, 0) = 0) >= 60
),
ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY phase ORDER BY economy) AS rn
    FROM economy
)
SELECT phase, bowler, legal_balls, economy
FROM ranked
WHERE rn <= 10
ORDER BY phase, rn;

-- 7-8. Best strike rates by phase 
WITH phased AS (
    SELECT striker, runs_of_bat,
           CASE
             WHEN FLOOR("over"::numeric) BETWEEN 0 AND 5 THEN 'Powerplay'
             WHEN FLOOR("over"::numeric) BETWEEN 15 AND 19 THEN 'Death'
           END AS phase
    FROM deliveries
    WHERE COALESCE(wide, 0) = 0
),
ranked AS (
    SELECT phase, striker,
           SUM(runs_of_bat) AS runs,
           COUNT(*) AS balls_faced,
           ROUND(SUM(runs_of_bat) * 100.0 / COUNT(*), 2) AS strike_rate,
           ROW_NUMBER() OVER (PARTITION BY phase
               ORDER BY SUM(runs_of_bat) * 1.0 / COUNT(*) DESC) AS rn
    FROM phased
    WHERE phase IS NOT NULL
    GROUP BY phase, striker
    HAVING COUNT(*) >= 50
)
SELECT phase, striker, runs, balls_faced, strike_rate
FROM ranked
WHERE rn <= 10
ORDER BY phase, rn;
