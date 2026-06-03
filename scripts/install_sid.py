"""
Script d'installation du SID (système d'information décisionnel)
Le script :
  1. Crée les bases de données (STG, WRK, SOC, TCH) si elles n'existent pas
  2. Recrée les tables STG et WRK (DROP + CREATE)
  3. Crée les tables SOC et TCH uniquement si elles n'existent pas (jamais écrasées)
  4. Log toutes les actions dans logs/install_YYYYMMDD.log
"""

# Import des packages et config des variables globales

import os
import sys
import dotenv
from loguru import logger
from datetime import datetime
from pathlib import Path

# Charge les variables environnement automatiquement
dotenv.load_dotenv()

import snowflake.connector

SQL_DIR = Path(__file__).resolve().parent.parent / "sql_sources"
SQL_CREATE_DATABASES = SQL_DIR / "create_schema.sql"
SQL_CREATE_TABLES_STG = SQL_DIR / "create_stg.sql"
SQL_CREATE_TABLES_SOC = SQL_DIR / "create_soc.sql"
SQL_CREATE_TABLES_TCH = SQL_DIR / "create_tch.sql"

# Configuration du logging
LOG_DIR = Path(__file__).resolve().parent.parent / "logs"
LOG_DIR.mkdir(exist_ok=True)
LOG_FILE = LOG_DIR / f"install_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"

# On sauvegarde le fichier de log
logger.add(LOG_FILE)

def get_snowflake_conn():
    """
    Établit une connexion à Snowflake avec les variables d'environnement.
    """
    try:
        conn = snowflake.connector.connect(
            user=os.getenv("DBT_SNOWFLAKE_USER"),
            password=os.getenv("DBT_SNOWFLAKE_PASSWORD"),
            account=os.getenv("DBT_SNOWFLAKE_ACCOUNT"),
            warehouse=os.getenv("DBT_SNOWFLAKE_WAREHOUSE"),
            role=os.getenv("DBT_SNOWFLAKE_ROLE"),
        )
        logger.info("Connexion à Snowflake réussie")
        return conn
    except Exception as e:
        logger.error(f"Erreur de connexion à Snowflake: {e}")
        sys.exit(1)

def read_sql(path: Path) -> list[str]:
    """
    Lit un fichier .sql et retourne la liste des statements (séparés par ;).
    """
    sql = path.read_text(encoding="utf-8")
    statements = [s.strip() for s in sql.split(";") if s.strip()]
    return statements


def exec_statements(cursor, statements: list[str], label: str):
    """
    Exécute chaque statement SQL à partir du cursor de connexion à Snowflake et log le résultat.
    """
    for i, stmt in enumerate(statements, 1):
        preview = stmt[:80].replace("\n", " ")
        try:
            cursor.execute(stmt)
            logger.info(f"  [{label}] stmt {i}/{len(statements)} OK → {preview}...")
        except Exception as e:
            logger.warning(f"  [{label}] stmt {i}/{len(statements)} WARN → {preview}... | {e}")

def main():
    logger.info("-" * 30)
    logger.info("DÉMARRAGE install_sid.py")
    logger.info("-" * 30)

    try:
        conn = get_snowflake_conn()
        cur = conn.cursor()
        # Création des bases de données et scémas if not exists

        logger.info("--- Étape 1 : Création des bases de données ---")
        stmts = read_sql(SQL_CREATE_DATABASES)
        exec_statements(cur, stmts, "databases")

        # Drop + Create des tables STG (recréées à chaque run)
        logger.info("--- Étape 2 : Tables STG (DROP + CREATE) ---")
        stmts = read_sql(SQL_CREATE_TABLES_STG)
        exec_statements(cur, stmts, "STG")

        # Création des tables soc si elles n'existent pas (jamais écrasées)
        logger.info("--- Étape 3 : Tables SOC (CREATE IF NOT EXISTS) ---")
        stmts = read_sql(SQL_CREATE_TABLES_SOC)
        exec_statements(cur, stmts, "SOC")

        # Création des tables tch si elles n'existent pas (jamais écrasées)
        logger.info("--- Étape 4 : Tables TCH (CREATE IF NOT EXISTS) ---")
        stmts = read_sql(SQL_CREATE_TABLES_TCH)
        exec_statements(cur, stmts, "TCH")

        cur.close()
        conn.close()
        logger.info("-" * 30)
        logger.info("install_sid.py TERMINÉ AVEC SUCCÈS")
        logger.info(f"Log écrit dans : {LOG_FILE}")
        logger.info("-" * 30)

    except Exception as e:
        logger.error(f"ERREUR CRITIQUE : {e}", exc_info=True)
        logger.info("-" * 30)
        logger.info("install_sid.py TERMINÉ AVEC ERREUR (voir log)")
        logger.info("-" * 30)
        sys.exit(1)

if __name__ == "__main__":
    main()
