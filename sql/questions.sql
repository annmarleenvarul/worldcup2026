-- Which teams belong to Group A?
SELECT team_name
FROM team
WHERE team_group = 'A';

-- Which matches ended in a draw?
SELECT match_id, match_date, stadium_name, city
FROM football_match
WHERE team1_f_score = team2_f_score
AND NOT EXISTS (
    SELECT 1
    FROM extraresults
    WHERE extraresults.match_id = football_match.match_id
);

-- How many goals did each team score during the tournament? 
SELECT team_name,
    SUM(CASE WHEN team_number = 1 THEN COALESCE(team1_et_score, team1_f_score)
             ELSE COALESCE(team2_et_score, team2_f_score) END) AS total_goals
FROM football_match
LEFT JOIN plays_in USING(match_id)
LEFT JOIN extraresults USING(match_id)
GROUP BY team_name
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
FROM worldcup.football_match AS m
LEFT JOIN worldcup.extraresults AS e
    ON e.match_id = m.match_id
GROUP BY m.stadium_name, m.city
ORDER BY avg_goals DESC
FETCH FIRST 1 ROW WITH TIES;

-- Which players scored more goals than the average among players who scored at least one goal?
WITH goals_count AS (
    SELECT player_id, COUNT(goal_num) AS goal_count
    FROM goal
    GROUP BY player_id
)
SELECT player_name, goal_count, team_name 
FROM goals_count
LEFT JOIN player USING(player_id)
WHERE goal_count > (SELECT AVG(goal_count) FROM goals_count)
ORDER BY goal_count DESC;

-- Which teams scored more goals in the second half than in the first half?
WITH team_scores AS (
    SELECT team_name, 
        SUM(CASE 
            WHEN team_number = 1 THEN team1_h_score 
            ELSE team2_h_score 
        END) AS half_score,
        SUM(CASE 
            WHEN team_number = 1 THEN team1_f_score
            ELSE team2_f_score
        END) AS full_score
    FROM football_match
    LEFT JOIN plays_in USING(match_id)
    GROUP BY team_name
)
SELECT team_name,
    half_score AS first_half,
    full_score - half_score AS second_half
FROM team_scores
WHERE full_score - half_score > half_score;

-- Which teams conceded the most goals during the tournament?
SELECT team_name, 
    SUM(CASE
    WHEN team_number = 1
        THEN COALESCE(team2_et_score, team2_f_score)
    ELSE COALESCE(team1_et_score, team1_f_score)
END)
AS goals_conceded
FROM football_match
LEFT JOIN plays_in USING(match_id)
LEFT JOIN extraresults USING(match_id)
GROUP BY team_name
ORDER BY goals_conceded DESC
FETCH FIRST 1 ROW WITH TIES;
