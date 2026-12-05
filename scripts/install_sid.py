import os
import sys
from loguru import logger
from pathlib import Path

from .log_init import setup_logger
from .connectors import Connector

# Fichiers SQL
# En mode local (DuckDB), on utilise les variantes du sous-dossier sql_sources/duckdb
SQL_DIR = Path(__file__).resolve().parent.parent.joinpath("sql_sources")
if (os.getenv("DWH_MODE") or "local").strip().lower() == "local":
    SQL_DIR = SQL_DIR.joinpath("duckdb")
SQL_CREATE_DATABASES = SQL_DIR.joinpath("create_schema.sql")
SQL_CREATE_TABLES_STG = SQL_DIR.joinpath("create_stg.sql")
SQL_CREATE_TABLES_SOC = SQL_DIR.joinpath("create_soc.sql")
SQL_CREATE_TABLES_TCH = SQL_DIR.joinpath("create_tch.sql")

def read_sql(path: Path) -> list[str]:
    """
    Lit un fichier .sql et retourne la liste des statements (séparés par ;).
    """
    sql = path.read_text(encoding="utf-8")
    statements = [s.strip() for s in sql.split(";") if s.strip()]
    return statements

def install_sid(connector: Connector) -> None:
    """
    Installe le Système d'Information Décisionnel (SID) :
        1. Création des databases et des schémas s'ils n'existent pas
        2. Re-création des tables de la database STG (DROP + CREATE)
        3. Création des tables de la database SOC si elles n'existent pas (jamais écrasées)
        4. Création des tables de la database TCH si elles n'existent pas (jamais écrasées)
        
    Toutes les informations sont loggées dans logs/install/install_YYYYMMDD_hhmmss.log
    """
    
    logger.info("-" * 30)
    logger.info("DÉMARRAGE install_sid.py")
    logger.info("-" * 30)

    try:
        # Création des bases de données et schémas if not exists

        logger.info("--- Étape 1 : Création des bases de données ---")
        stmts = read_sql(SQL_CREATE_DATABASES)
        connector.exec_statements(stmts, "databases")

        # Drop + Create des tables STG (recréées à chaque run)
        logger.info("--- Étape 2 : Tables STG (DROP + CREATE) ---")
        stmts = read_sql(SQL_CREATE_TABLES_STG)
        connector.exec_statements(stmts, "STG")

        # Création des tables soc si elles n'existent pas (jamais écrasées)
        logger.info("--- Étape 3 : Tables SOC (CREATE IF NOT EXISTS) ---")
        stmts = read_sql(SQL_CREATE_TABLES_SOC)
        connector.exec_statements(stmts, "SOC")

        # Création des tables tch si elles n'existent pas (jamais écrasées)
        logger.info("--- Étape 4 : Tables TCH (CREATE IF NOT EXISTS) ---")
        stmts = read_sql(SQL_CREATE_TABLES_TCH)
        connector.exec_statements(stmts, "TCH")

        logger.info("-" * 30)
        logger.info("install_sid.py TERMINÉ AVEC SUCCÈS")
        logger.info("-" * 30)

    except Exception as e:
        logger.error(f"ERREUR CRITIQUE : {e}", exc_info=True)
        logger.info("-" * 30)
        logger.info("install_sid.py TERMINÉ AVEC ERREUR")
        logger.info("-" * 30)
        sys.exit(1)
