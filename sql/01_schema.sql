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