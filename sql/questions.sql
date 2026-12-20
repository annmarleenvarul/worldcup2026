SET search_path TO worldcup, public;

-- A view showing goals scored and conceded by each team in each match (including extra-time goals)
CREATE VIEW team_match_scores AS
SELECT match_id, team_name,
    CASE WHEN team_number = 1
        THEN COALESCE(team1_et_score, team1_f_score)
        ELSE COALESCE(team2_et_score, team2_f_score)
    END AS goals_scored,
    CASE WHEN team_number = 1
        THEN COALESCE(team2_et_score, team2_f_score)
        ELSE COALESCE(team1_et_score, team1_f_score)
    END AS goals_conceded,
    CASE WHEN team_number = 1
        THEN team1_h_score
        ELSE team2_h_score
    END AS first_half,
    CASE WHEN team_number = 1
        THEN team1_f_score - team1_h_score
        ELSE team2_f_score - team2_h_score
    END AS second_half
FROM football_match
JOIN plays_in USING(match_id)
LEFT JOIN extraresults USING(match_id);


-- Which teams belong to Group A?
SELECT team_name
FROM team
WHERE team_group = 'A';

-- Which matches ended in a draw?
EXPLAIN ANALYZE
SELECT match_id, match_date, stadium_name, city
FROM football_match as f
WHERE team1_f_score = team2_f_score
AND NOT EXISTS (
    SELECT 1
    FROM extraresults as e
    WHERE f.match_id = e.match_id
);

EXPLAIN ANALYZE
SELECT f.match_id, match_date, stadium_name, city
FROM football_match AS f
LEFT JOIN extraresults AS e
    ON f.match_id = e.match_id
WHERE f.team1_f_score = f.team2_f_score
AND e.match_id IS NULL;


-- Which teams scored at least 10 goals during the tournament?
SELECT team_name, SUM(goals_scored) AS total_goals
FROM team_match_scores
GROUP BY team_name
HAVING SUM(goals_scored) >= 10
ORDER BY total_goals DESC;

-- How many matches did each team win, lose, and draw?
WITH match_results AS (
    SELECT m.match_id, 
        CASE WHEN COALESCE(team1_p_score, team1_et_score, team1_f_score) > COALESCE(team2_p_score, team2_et_score, team2_f_score) THEN 'win'
            WHEN COALESCE(team1_p_score, team1_et_score, team1_f_score) < COALESCE(team2_p_score, team2_et_score, team2_f_score) THEN 'lose'
            ELSE 'draw'
        END AS result_team1
    FROM football_match AS m
    LEFT JOIN extraresults AS e USING(match_id)
)
SELECT p.team_name, 
    SUM(CASE 
        WHEN p.team_number = 1 AND mr.result_team1 = 'win'
          OR p.team_number = 2 AND mr.result_team1 = 'lose'
        THEN 1 ELSE 0 
    END) AS wins,

    SUM(CASE 
        WHEN p.team_number = 1 AND mr.result_team1 = 'lose'
          OR p.team_number = 2 AND mr.result_team1 = 'win'
        THEN 1 ELSE 0 
    END) AS losses,

    SUM(CASE 
        WHEN mr.result_team1 = 'draw'
        THEN 1 ELSE 0 
    END) AS draws

FROM match_results AS mr
LEFT JOIN plays_in AS p USING(match_id)
GROUP BY p.team_name;


-- Which stadium had the highest average number of goals per match?
SELECT m.stadium_name, m.city,
       AVG(COALESCE(e.team1_et_score, m.team1_f_score)
         + COALESCE(e.team2_et_score, m.team2_f_score))
         AS avg_goals
FROM football_match AS m
LEFT JOIN extraresults AS e
    ON e.match_id = m.match_id
GROUP BY m.stadium_name, m.city
ORDER BY avg_goals DESC
FETCH FIRST 1 ROW WITH TIES;

-- Which players scored more goals than the average among players who scored at least one goal?
WITH goals_count AS (
    SELECT player_id, COUNT(*) AS goal_count
    FROM goal
    WHERE goal_type <> 'owngoal'
    GROUP BY player_id
)
SELECT player_name, goal_count, team_name 
FROM goals_count
JOIN player USING(player_id)
WHERE goal_count > (SELECT AVG(goal_count) FROM goals_count)
ORDER BY goal_count DESC;

-- Which teams scored more goals in the second half than in the first half?
SELECT team_name,
    SUM(first_half) AS first_half,
    SUM(second_half) AS second_half
FROM team_match_scores
GROUP BY team_name
HAVING SUM(second_half) > SUM(first_half);

-- How do teams rank by the total number of goals conceded during the tournament?
SELECT team_name,
    SUM(goals_conceded) AS total_conceded,
    RANK() OVER (ORDER BY SUM(goals_conceded) DESC) AS rank
FROM team_match_scores
GROUP BY team_name


 
