import unicodedata
import psycopg2
import json
from dotenv import load_dotenv
import os

load_dotenv()

# PostgreSQL connection details
DB_HOST = os.getenv("DB_HOST")
DB_PORT = os.getenv("DB_PORT")
DB_NAME = os.getenv("DB_NAME")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")

# Connect to PostgreSQL
conn = psycopg2.connect(
    host=DB_HOST,
    port=DB_PORT,
    dbname=DB_NAME,
    user=DB_USER,
    password=DB_PASSWORD
)

# Loop through the JSON data and insert each record into the PostgreSQL table
def insert_teams(teams):
    with conn.cursor() as cursor:
        for item in teams:
            # Replace the keys below with the keys in your JSON data
            team_name = item['name']
            team_group = item['group']

            # Insert the record into the PostgreSQL table
            cursor.execute("""
                INSERT INTO worldcup.team (team_name, team_group) VALUES (%s, %s)
                """, (team_name, team_group))
    conn.commit()

def insert_players(players):
    with conn.cursor() as cursor:
        for item in players:
            team_name = team_name_mapping.get(item['name'], item['name'])
            for player in item['players']:
                player_name = normalize_name(player['name'])
                player_position = player['pos']
                jersey_num = player['number']
                date_of_birth = player.get('date_of_birth')  # Use .get() to handle missing keys

                cursor.execute("""
                    INSERT INTO worldcup.player (player_name, player_position, jersey_num, date_of_birth, team_name) 
                    VALUES (%s, %s, %s, %s, %s)
                    """, (player_name, player_position, jersey_num, date_of_birth, team_name))
    conn.commit()

def insert_stadiums(stadiums):
    with conn.cursor() as cursor:
        for item in stadiums:
            stadium_name = item['name']
            city = normalize_city(item['city'])
            capacity = item.get('capacity')  # Use .get() to handle missing keys
            cursor.execute("""
                INSERT INTO worldcup.stadium (stadium_name, city, capacity) VALUES (%s, %s, %s)
                """, (stadium_name, city, capacity))
    conn.commit()

def insert_matches(matches):
    for item in matches:
        try:
            # MATCHES TABLE
            with conn.cursor() as cursor:
                match_date = item['date']
                team1_h_score = item['score']['ht'][0]
                team2_h_score = item['score']['ht'][1]
                team1_f_score = item['score']['ft'][0]
                team2_f_score = item['score']['ft'][1]
                match_round = item['round'] # !!!! tglt voiks veel eraldada need omavahel !!!!
                city = normalize_city(item['ground'].split(', ', 1)[1])
                stadium_name = stadium_by_city[city]
                cursor.execute("""
                    INSERT INTO worldcup.football_match(match_date, team1_h_score, team2_h_score, team1_f_score, team2_f_score, match_round, stadium_name, city)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                    RETURNING match_id
                    """, (match_date, team1_h_score, team2_h_score, team1_f_score, team2_f_score, match_round, stadium_name, city
                ))

                match_id_current = cursor.fetchone()[0]

                # PLAYS_IN TABLE
                match_id = match_id_current
                team1_name = team_name_mapping.get(item['team1'], item['team1'])
                team2_name = team_name_mapping.get(item['team2'], item['team2'])
                cursor.execute("""
                    INSERT INTO worldcup.plays_in (team_name, match_id, team_number) VALUES (%s, %s, %s)
                    """, (team1_name, match_id, 1))
                cursor.execute("""
                    INSERT INTO worldcup.plays_in (team_name, match_id, team_number) VALUES (%s, %s, %s)
                    """, (team2_name, match_id, 2))

                
                # GOALS TABLE
                match_id = match_id_current
                goals = item.get('goals1', []) + item.get('goals2', [])
                # Sort goals chronologically
                goals.sort(key=lambda goal: tuple(int(x) for x in goal['minute'].split('+')))
                for goal_num, goal in enumerate(goals, start=1):
                    goal_minute = goal['minute']
                    goal_type = 'owngoal' if goal.get('owngoal') else 'regular'
                    player_name = normalize_name(goal['name'])

                    # Find the player from either team
                    cursor.execute("""
                        SELECT player_id
                        FROM worldcup.player
                        WHERE player_name = %s
                        AND team_name IN (%s, %s)
                    """, (player_name, team1_name, team2_name))

                    results = cursor.fetchall()

                    if len(results) != 1:
                        raise ValueError(
                            f"Player not uniquely found: {player_name} "
                            f"({team1_name} vs {team2_name})"
                        )

                    player_id = results[0][0]

                    cursor.execute("""
                        INSERT INTO worldcup.goal (goal_num, match_id, goal_minute, goal_type, player_id)
                        VALUES (%s, %s, %s, %s, %s)
                    """, (goal_num, match_id, goal_minute, goal_type, player_id))


                # EXTRA RESULTS TABLE
                match_id = match_id_current
                et = item['score'].get('et')
                p = item['score'].get('p')
                if et is not None:
                    team1_et_score = et[0]
                    team2_et_score = et[1]
                    team1_p_score = p[0] if p is not None else None
                    team2_p_score = p[1] if p is not None else None

                    cursor.execute("""INSERT INTO worldcup.extraresults (match_id, team1_et_score, team2_et_score, team1_p_score, team2_p_score)
                        VALUES (%s, %s, %s, %s, %s)""", (
                        match_id, team1_et_score, team2_et_score,
                        team1_p_score, team2_p_score
                    ))
            # commit the transaction after inserting all related records for the match
            conn.commit()

        except Exception as e:
            conn.rollback()  # Rollback the transaction in case of error
            print(f"Error inserting match data: {e}")
            raise





def normalize_name(name):
    name = name.replace("ı", "i").replace("İ", "I")
    name = name.replace("ø", "o").replace("Ø", "O")
    name = unicodedata.normalize("NFKD", name)
    name = "".join(c for c in name if not unicodedata.combining(c))
    name = name.replace("-", "")
    name = " ".join(name.title().split())
    return player_name_mapping.get(name, name)

def normalize_city(city):
    city = city.split('(')[0].strip()
    city_mapping = { "New Jersey": "New York/New Jersey"}
    return city_mapping.get(city, city)

#for names that are written diffently in the data
# full : squad
player_name_mapping = {
    "Mahmoud Abunada": "Mahmud Abunada",
    "Mohammad Mohebbi": "Mohammad Mohebi",
    'Mostafa Zico' : 'Mostafa Ziko',
    'Maxi Araujo': "Maximiliano Araujo",
    'Mousa Altamari' : "Musa Altaamari",
    'Diney Borges' : 'Diney',
    'Neymar Jr' : 'Neymar',
}

# for team names that are written differently in the data
# full : teams
# or
# squad : teams
team_name_mapping = {
    "Bosnia and Herzegovina": "Bosnia & Herzegovina",
    "Korea Republic": "South Korea",
    "Czechia": "Czech Republic",
    "United States": "USA",
    "United States of America": "USA",
    "Türkiye": "Turkey",
    "Turkiye": "Turkey",
    "Cote d'Ivoire": "Ivory Coast",
    "Côte d'Ivoire": "Ivory Coast",
    "IR Iran": "Iran",
    "Cabo Verde": "Cape Verde",
    "Congo DR": "DR Congo",
}

# Read the JSON data from the file
with open('data/worldcup.teams.json') as f:
    teams = json.load(f)
    insert_teams(teams)

with open('data/worldcup.squads.json') as f:
    players = json.load(f)
    insert_players(players)

with open('data/worldcup.stadiums.json') as f:
    data = json.load(f)
    insert_stadiums(data['stadiums'])
    stadium_by_city = {normalize_city(stadium['city']): stadium['name'] for stadium in data['stadiums']}

    
with open('data/worldcup-full.json') as f:
    data = json.load(f)
    insert_matches(data['matches'])

conn.close()