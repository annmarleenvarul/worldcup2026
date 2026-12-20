-- SELECT current_database(), current_user;

CREATE SCHEMA worldcup;
SET search_path TO worldcup, public;
CREATE TABLE team (
    team_name    text PRIMARY KEY,
    team_group   text NOT NULL CHECK (team_group IN ('A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L'))
);

CREATE TABLE player (
    player_id serial PRIMARY KEY,
    player_name text NOT NULL,
    player_position text NOT NULL CHECK (player_position IN ('GK', 'DF', 'MF', 'FW')),
    jersey_num integer NOT NULL CHECK (jersey_num > 0),
    date_of_birth date,
    team_name text NOT NULL REFERENCES team (team_name),
    UNIQUE (team_name, jersey_num)
);

CREATE TABLE stadium (
    stadium_name text NOT NULL,
    city text NOT NULL,
    capacity integer,
    PRIMARY KEY (stadium_name, city)
);

CREATE TABLE football_match (
    match_id serial PRIMARY KEY,
    match_date date NOT NULL,
    team1_h_score integer NOT NULL CHECK (team1_h_score >= 0),
    team2_h_score integer NOT NULL CHECK (team2_h_score >= 0),
    team1_f_score integer NOT NULL CHECK (team1_f_score >= 0),
    team2_f_score integer NOT NULL CHECK (team2_f_score >= 0),
    match_round text NOT NULL,
    stadium_name text NOT NULL,
    city text NOT NULL,
    FOREIGN KEY (stadium_name, city) REFERENCES stadium (stadium_name, city)
);

CREATE TABLE extraresults (
    match_id integer PRIMARY KEY REFERENCES football_match (match_id),
    team1_et_score integer NOT NULL CHECK (team1_et_score >= 0),
    team2_et_score integer NOT NULL CHECK (team2_et_score >= 0),
    team1_p_score integer CHECK (team1_p_score >= 0),
    team2_p_score integer CHECK (team2_p_score >= 0),
    CHECK (
        (team1_p_score IS NULL AND team2_p_score IS NULL)
        OR
        (team1_p_score IS NOT NULL AND team2_p_score IS NOT NULL)
    )
);

CREATE TABLE plays_in (
  team_name text REFERENCES team(team_name),
  match_id integer REFERENCES football_match(match_id),
  team_number integer NOT NULL CHECK (team_number IN (1, 2)),
  PRIMARY KEY (team_name, match_id),
  UNIQUE (match_id, team_number)
);

CREATE TABLE goal (
  goal_num INTEGER,
  match_id integer REFERENCES football_match(match_id),
  goal_minute TEXT NOT NULL,
  goal_type TEXT NOT NULL,
  player_id integer NOT NULL REFERENCES player(player_id),
  PRIMARY KEY (match_id, goal_num)
);

-- DROP SCHEMA IF EXISTS worldcup CASCADE;

-- TRUNCATE TABLE
--     worldcup.goal,
--     worldcup.extraresults,
--     worldcup.plays_in,
--     worldcup.football_match,
--     worldcup.player,
--     worldcup.stadium,
--     worldcup.team
-- RESTART IDENTITY CASCADE;


-- TESTS
BEGIN TRANSACTION;
INSERT INTO team (team_name, team_group)
VALUES ('Test Team', 'Z');
ROLLBACK;

BEGIN TRANSACTION;
INSERT INTO player (player_name, player_position, jersey_num, team_name)
VALUES ('Test Player', 'FW', 99, 'Nonexistent Team');
ROLLBACK;


BEGIN TRANSACTION;
INSERT INTO player (player_name, player_position, jersey_num, team_name)
SELECT 'Test Player', player_position, jersey_num, team_name
FROM player
LIMIT 1;
ROLLBACK;

BEGIN TRANSACTION;
INSERT INTO team (team_name, team_group)
VALUES ('Test Team', NULL);
ROLLBACK;

