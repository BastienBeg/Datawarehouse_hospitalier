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
        
        user      = os.getenv("DBT_SNOWFLAKE_USER")
        account   = os.getenv("DBT_SNOWFLAKE_ACCOUNT")
        warehouse = os.getenv("DBT_SNOWFLAKE_WAREHOUSE")
        role      = os.getenv("DBT_SNOWFLAKE_ROLE")
        database  = os.getenv("DBT_SNOWFLAKE_DATABASE", "STG")
        schema    = os.getenv("DBT_SNOWFLAKE_SCHEMA", "PUBLIC")
        
        try:
            conn = snowflake.connector.connect(
                user=user,
                password=os.getenv("DBT_SNOWFLAKE_PASSWORD"),
                account=account,
                warehouse=warehouse,
                role=role,
                database=database,
                schema=schema,
            )
            logger.info("Connexion à Snowflake réussie")
        except Exception as e:
            logger.error(f"Erreur de connexion à Snowflake: {e}")
            sys.exit(1)
        
        try:
            cur = conn.cursor()
            cur.execute(f"USE WAREHOUSE {warehouse}")
            logger.info("Warehouse actif : {wh}", wh=warehouse)
            cur.execute(f"USE DATABASE {database}")
            logger.info("Database active : {db}", db=database)
            cur.execute(f"USE SCHEMA {schema}")
            logger.info("Schéma actif : {sc}", sc=schema)
            cur.close()
        except Exception as e:
            logger.error(
                "Impossible d'activer le contexte Snowflake "
                "(warehouse={wh}, database={db}, schema={sc}) : {error}",
                wh=warehouse, db=database, sc=schema, error=e,
            )
            conn.close()
            sys.exit(1)
        
        return conn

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

    def validate_columns(
        self,
        csv_columns: list[str],
        schema_columns: list[str],
        table_name: str,
    ) -> None:
        """Vérifie que les colonnes du CSV correspondent exactement au schéma STG.

        Args:
            csv_columns (list[str])   : colonnes lues dans l'en-tête du fichier CSV/TXT
            schema_columns (list[str]): colonnes attendues selon schemas.json
            table_name (str)          : nom de la table STG

        Raises:
            ValueError: si des colonnes sont manquantes ou inattendues dans le CSV.
        """
        csv_set = {c.upper().strip() for c in csv_columns}
        schema_set = {c.upper().strip() for c in schema_columns}

        missing_in_csv  = schema_set - csv_set # colonnes attendues mais absentes du CSV
        unexpected_in_csv = csv_set - schema_set # colonnes du CSV non prévues dans le schéma

        if missing_in_csv or unexpected_in_csv:
            logger.error(
                "Validation des colonnes échouée pour la table {table}. "
                "Colonnes manquantes dans le CSV : {missing}. "
                "Colonnes inattendues dans le CSV : {unexpected}.",
                table=table_name,
                missing=sorted(missing_in_csv) or "aucune",
                unexpected=sorted(unexpected_in_csv) or "aucune",
            )
            raise ValueError(
                f"Schéma invalide pour la table '{table_name}' :\n"
                f"Colonnes manquantes dans le CSV  : {sorted(missing_in_csv)}\n"
                f"Colonnes inattendues dans le CSV : {sorted(unexpected_in_csv)}"
            )

        logger.debug(
            "Validation des colonnes OK pour la table {table} ({count} colonnes).",
            table=table_name,
            count=len(schema_columns),
        )

    def delete_table(self, full_table_name: str) -> None:
        """Vide complètement une table STG (DELETE FROM).

        Args:
            full_table_name (str): nom de la table (avec schéma) (ex: "STG.PUBLIC.CHAMBRE").

        Raises:
            Exception: propage l'exception Snowflake si le DELETE échoue.
        """
        sql = f"DELETE FROM {full_table_name}"
        try:
            self.cursor.execute(sql)
            logger.info(
                "Table {table} vidée avec succes (DELETE FROM).",
                table=full_table_name,
            )
        except Exception as e:
            logger.error(
                "Echec du DELETE FROM {table} : {error}",
                table=full_table_name,
                error=e,
            )
            raise

    def insert_rows_raw(self, full_table_name: str, insert_sql: str) -> None:
        """Exécute une requête INSERT INTO brute dans la table STG.

        La requête SQL doit être entièrement construite en amont. 

        Args:
            full_table_name (str): nom de la table (pour le logging).
            insert_sql (str) : requête INSERT INTO ... VALUES ... complète.

        Raises:
            Exception: propage l'exception Snowflake si l'INSERT échoue,
                       après avoir loggué l'erreur et effectué un rollback.
        """
        if not insert_sql or not insert_sql.strip():
            logger.warning(
                "Requête INSERT vide pour la table {table}. Aucune donnée insérée.",
                table=full_table_name,
            )
            return

        preview = insert_sql[:120].replace("\n", " ")
        try:
            self.cursor.execute(insert_sql)
            self.connection.commit()
            logger.info(
                "INSERT réussi dans {table}. Aperçu : {preview}...",
                table=full_table_name,
                preview=preview,
            )
        except Exception as e:
            self.connection.rollback()
            logger.error(
                "Échec de l'INSERT dans {table} : {error}. Rollback effectué. "
                "Aperçu de la requête : {preview}...",
                table=full_table_name,
                error=e,
                preview=preview,
            )
            raise

    def close(self) -> None:
        """Ferme explicitement le curseur et la connexion Snowflake.

        Préférer l'appel explicite à `close()` plutôt que de compter sur
        le destructeur, notamment dans les blocs try/finally.
        """
        try:
            self.cursor.close()
            self.connection.close()
            logger.info("Connexion Snowflake fermée proprement.")
        except Exception as e:
            logger.warning(
                "Erreur lors de la fermeture de la connexion Snowflake : {error}",
                error=e,
            )

    def __del__(self):
        self.cursor.close()
        self.connection.close()
        logger.info(f"Connection to Snowflake has been closed.")
