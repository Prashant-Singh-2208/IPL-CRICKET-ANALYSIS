select * from matches
-- 1. Win percentage per team 
WITH all_matches AS (
    SELECT team1 AS team, match_winner FROM matches
    UNION ALL
    SELECT team2 AS team, match_winner FROM matches
)
SELECT team,
       COUNT(*) AS total_matches,
       SUM(CASE WHEN match_winner = team THEN 1 ELSE 0 END) AS wins,
       ROUND(
           SUM(CASE WHEN match_winner = team THEN 1 ELSE 0 END) * 100.0
           / NULLIF(COUNT(*), 0),
           2
       ) AS win_pct
FROM all_matches
WHERE team IS NOT NULL
GROUP BY team
ORDER BY win_pct DESC;

-- 2. Does winning the toss help?
SELECT toss_decision,
       COUNT(*) AS total_matches,
       SUM(CASE WHEN toss_winner = match_winner THEN 1 ELSE 0 END) AS toss_and_match_wins,
       ROUND(
           SUM(CASE WHEN toss_winner = match_winner THEN 1 ELSE 0 END) * 100.0
           / NULLIF(COUNT(*), 0),
           2
       ) AS win_pct
FROM matches
WHERE match_result = 'completed'
  AND toss_winner IS NOT NULL
  AND match_winner IS NOT NULL
GROUP BY toss_decision
ORDER BY win_pct DESC;

-- 3. Venues with highest first innings scores
SELECT venue,
       MAX(first_ings_score) AS highest,
       ROUND(AVG(first_ings_score)::numeric, 2) AS average
FROM matches
WHERE match_result = 'completed'
GROUP BY venue
ORDER BY highest DESC;

-- 4. Batting first vs chasing (explicit outcomes, normalized casing)
WITH classified AS (
    SELECT CASE
               WHEN LOWER(toss_decision) = 'bat' AND toss_winner = match_winner THEN 'Batting first won'
               WHEN LOWER(toss_decision) = 'bowl' AND toss_winner <> match_winner THEN 'Batting first won'
               WHEN match_winner IS NOT NULL AND match_winner <> '' THEN 'Chasing won'
               ELSE 'No result / Tie'
           END AS match_outcome
    FROM matches
    WHERE match_result = 'completed'
)
SELECT match_outcome,
       COUNT(*) AS matches,
       ROUND(COUNT(*) * 100.0 / NULLIF(SUM(COUNT(*)) OVER (), 0), 2) AS pct
FROM classified
GROUP BY match_outcome
ORDER BY matches DESC;

-- 5. Most Player of the Match awards
SELECT player_of_the_match,
       COUNT(*) AS pom
FROM matches
WHERE player_of_the_match IS NOT NULL
  AND player_of_the_match <> ''
GROUP BY player_of_the_match
ORDER BY pom DESC
LIMIT 10;

-- 6. Super over wins
SELECT match_winner,
       COUNT(*) AS super_over_wins
FROM matches
WHERE super_over_match = 'Yes'
  AND match_winner IS NOT NULL
GROUP BY match_winner
ORDER BY super_over_wins DESC;

-- 7. Top scorers summary
SELECT top_scorer,
       COUNT(*) AS times_top_scorer,
       ROUND(AVG(highscore)::numeric, 2) AS avg_hs,
       MAX(highscore) AS best_score,
       MIN(highscore) AS lowest_score
FROM matches
WHERE top_scorer IS NOT NULL
  AND match_result = 'completed'
GROUP BY top_scorer
ORDER BY best_score DESC;
