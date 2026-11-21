-- SELECT current_database(), current_user;

CREATE SCHEMA worldcup;
SET search_path TO worldcup, public;
CREATE TABLE team (
    team_id text PRIMARY KEY,
    team_name    text NOT NULL,
    team_group   text NOT NULL CHECK (team_group IN ('A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L'))
);

CREATE TABLE player (
    player_id text PRIMARY KEY,
    player_name text NOT NULL,
    player_position text NOT NULL CHECK (player_position IN ('GK', 'DF', 'MF', 'FW')),
    jersey_num integer NOT NULL CHECK (jersey_num > 0),
    date_of_birth date,
    team_id text REFERENCES team (team_id)
);

CREATE TABLE stadium (
    stadium_id text PRIMARY KEY,
    stadium_name text NOT NULL,
    city text NOT NULL,
    capacity integer NOT NULL
);

CREATE TABLE football_match (
    match_id text PRIMARY KEY,
    match_date date NOT NULL,
    team1_h_score integer NOT NULL CHECK (team1_h_score >= 0),
    team2_h_score integer NOT NULL CHECK (team2_h_score >= 0),
    team1_f_score integer NOT NULL CHECK (team1_f_score >= 0),
    team2_f_score integer NOT NULL CHECK (team2_f_score >= 0),
    match_round text NOT NULL,
    stadium_id text REFERENCES stadium (stadium_id)
);

CREATE TABLE extraresults (
    match_id text PRIMARY KEY REFERENCES football_match (match_id),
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
  team_id text REFERENCES team(team_id),
  match_id text REFERENCES football_match(match_id),
  PRIMARY KEY (team_id, match_id)
);

CREATE TABLE football_card (
  card_num INTEGER,
  match_id text REFERENCES football_match(match_id),
  card_type TEXT NOT NULL,
  card_minute TEXT NOT NULL,
  player_id text NOT NULL REFERENCES player(player_id),
  PRIMARY KEY (match_id, card_num)
);

CREATE TABLE goal (
  goal_num INTEGER,
  match_id text REFERENCES football_match(match_id),
  goal_minute TEXT NOT NULL,
  type TEXT NOT NULL,
  player_id text NOT NULL REFERENCES player(player_id),
  PRIMARY KEY (match_id, goal_num)
);

-- DROP SCHEMA IF EXISTS worldcup CASCADE;