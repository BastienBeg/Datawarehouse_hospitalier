import snowflake.connector
import os
import sys
from loguru import logger
from pathlib import Path
from datetime import datetime


# Configuration du logging
LOG_DIR = Path(__file__).resolve().parent.parent / "logs"
LOG_DIR.mkdir(exist_ok=True)
LOG_FILE = LOG_DIR / f"install_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"


class SFConnector:
    def __init__(self):
        self.connection = self.get_snowflake_conn()
        self.cursor = self.connection.cursor()
        return

    def get_snowflake_conn(self):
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

    def exec_statements(self, statements: list[str], label: str):
        """
        Exécute chaque statement SQL à partir du cursor de connexion à Snowflake et log le résultat.
        """
        for i, stmt in enumerate(statements, 1):
            preview = stmt[:80].replace("\n", " ")
            try:
                self.cursor.execute(stmt)
                logger.info(
                    f"  [{label}] stmt {i}/{len(statements)} OK → {preview}...")
            except Exception as e:
                logger.warning(
                    f"  [{label}] stmt {i}/{len(statements)} WARN → {preview}... | {e}")

    def __del__(self):
        self.cursor.close()
        self.connection.close()
        logger.info(f"Connection to Snowflake has been closed.")
