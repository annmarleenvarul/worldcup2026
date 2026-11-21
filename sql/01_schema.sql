-- SELECT current_database(), current_user;

CREATE SCHEMA worldcup;
SET search_path TO worldcup, public;
CREATE TABLE team (
    team_id text PRIMARY KEY,
    name    text NOT NULL,
    group   text NOT NULL CHECK (group IN ('A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L'))
);

CREATE TABLE player (
    player_id text PRIMARY KEY,
    name text NOT NULL,
    position text NOT NULL CHECK (position IN ('GK', 'DF', 'MF', 'FW')),
    jersey_num integer NOT NULL CHECK (jersey_num > 0),
    date_of_birth date,
    team_id text REFERENCES team (team_id)
);

CREATE TABLE stadium (
    stadium_id text PRIMARY KEY,
    name text NOT NULL,
    city text NOT NULL,
    capacity integer NOT NULL
);

CREATE TABLE match (
    match_id text PRIMARY KEY,
    date date NOT NULL,
    team1_h_score integer NOT NULL CHECK (team1_h_score >= 0),
    team2_h_score integer NOT NULL CHECK (team2_h_score >= 0),
    team1_f_score integer NOT NULL CHECK (team1_f_score >= 0),
    team2_f_score integer NOT NULL CHECK (team2_f_score >= 0),
    round text NOT NULL,
    stadium_id text REFERENCES stadium (stadium_id)
);

CREATE TABLE extraresults (
    match_id text PRIMARY KEY REFERENCES match (match_id),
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
  team_id INTEGER REFERENCES team(team_id),
  match_id INTEGER REFERENCES match(match_id),
  PRIMARY KEY (team_id, match_id)
);
CREATE TABLE card (
  card_num INTEGER,
  match_id INTEGER REFERENCES match(match_id),
  card_type TEXT NOT NULL,
  minute TEXT NOT NULL,
  player_id INTEGER NOT NULL REFERENCES player(player_id),
  PRIMARY KEY (match_id, card_num)
);
CREATE TABLE goal (
  goal_num INTEGER,
  match_id INTEGER REFERENCES match(match_id),
  minute TEXT NOT NULL,
  type TEXT NOT NULL,
  player_id INTEGER NOT NULL REFERENCES player(player_id),
  PRIMARY KEY (match_id, goal_num)
);