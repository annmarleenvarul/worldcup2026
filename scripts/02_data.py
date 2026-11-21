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
            fifa_code = item['fifa_code']
            team_name = item['name']
            team_group = item['group']

            # Insert the record into the PostgreSQL table
            cursor.execute("""
                INSERT INTO worldcup.team (fifa_code, team_name, team_group) VALUES (%s, %s, %s)
                """, (fifa_code, team_name, team_group))
    conn.commit()

# def insert_stadiums(stadiums):
#     ...


# Read the JSON data from the file
with open('data/worldcup.teams.json') as f:
    teams = json.load(f)
    insert_teams(teams)

# with open('data/worldcup.stadiums.json') as f:
#     stadiums = json.load(f)
#     insert_stadiums(stadiums)


conn.close()