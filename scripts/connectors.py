"""Abstraction du connecteur d'entrepôt : Snowflake (référence) ou DuckDB (mode local).

Le mode est choisi avec la variable d'environnement DWH_MODE :
    - "local"      : DuckDB, sans compte cloud (valeur par défaut)
    - "snowflake"  : SFConnector (scripts/utils.py), inchangé

Les deux connecteurs exposent les mêmes méthodes (voir le Protocol Connector) :
exec_statements, validate_columns, delete_table, insert_rows_raw, close.
"""

import os
from pathlib import Path
from typing import Protocol

from loguru import logger

PROJECT_ROOT = Path(__file__).resolve().parent.parent

# Les 4 bases du SID. En local, chacune est un fichier .duckdb attaché sous le même nom
# pour que STG.public.x, WRK.public.x, etc. se résolvent comme dans Snowflake.
DATABASES = ("STG", "WRK", "SOC", "TCH")


class Connector(Protocol):
    """Interface commune à SFConnector et DuckDBConnector."""

    def exec_statements(self, statements: list[str], label: str) -> None: ...

    def validate_columns(self, csv_columns: list[str], schema_columns: list[str], table_name: str) -> None: ...

    def delete_table(self, full_table_name: str) -> None: ...

    def insert_rows_raw(self, full_table_name: str, insert_sql: str) -> None: ...

    def close(self) -> None: ...


class DuckDBConnector:
    """Équivalent local de SFConnector, basé sur le module duckdb."""

    def __init__(self, data_dir: str | Path | None = None) -> None:
        # Import ici pour ne pas exiger duckdb en mode Snowflake
        import duckdb

        self.data_dir = Path(data_dir or os.getenv("DUCKDB_DIR") or "./warehouse")
        # Un chemin relatif est résolu depuis la racine du projet (et non depuis le dossier courant,
        # qui n'est pas le même sous Airflow)
        if not self.data_dir.is_absolute():
            self.data_dir = PROJECT_ROOT.joinpath(self.data_dir)
        self.data_dir.mkdir(parents=True, exist_ok=True)

        self.connection = duckdb.connect()
        for db in DATABASES:
            db_file = self.data_dir.joinpath(f"{db.lower()}.duckdb")
            self.connection.execute(f"ATTACH '{db_file}' AS {db}")
        logger.info("Connexion DuckDB réussie (bases dans {dir})", dir=self.data_dir)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        """Garantit la fermeture des ressources même si une erreur survient."""
        try:
            self.close()
        except Exception as close_error:
            logger.error(
                "Impossible de fermer proprement les ressources DuckDB dans __exit__ : {err}",
                err=close_error,
            )
            if exc_type is None:
                raise close_error
        return False

    def exec_statements(self, statements: list[str], label: str) -> None:
        """Exécute chaque statement SQL et log le résultat (comme SFConnector)."""
        for i, stmt in enumerate(statements, 1):
            preview = stmt[:80].replace("\n", " ")
            try:
                self.connection.execute(stmt)
                logger.info("  [{label}] stmt {i}/{nb_statements} OK -> {preview}...",
                            label=label, i=i, nb_statements=len(statements), preview=preview)
            except Exception as e:
                logger.warning("  [{label}] stmt {i}/{nb_statements} WARN -> {preview}... | {e}",
                               label=label, i=i, nb_statements=len(statements), preview=preview, e=e)

    def validate_columns(self, csv_columns: list[str], schema_columns: list[str], table_name: str) -> None:
        """Vérifie que les colonnes du CSV correspondent exactement au schéma STG.

        Même logique que SFConnector.validate_columns (recopiée pour ne pas importer
        le connecteur Snowflake en mode local).

        Raises:
            ValueError: si des colonnes sont manquantes ou inattendues dans le CSV.
        """
        csv_set = {c.upper().strip() for c in csv_columns}
        schema_set = {c.upper().strip() for c in schema_columns}

        missing_in_csv = schema_set - csv_set
        unexpected_in_csv = csv_set - schema_set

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
        """Vide complètement une table STG (DELETE FROM)."""
        sql = f"DELETE FROM {full_table_name}"
        try:
            self.connection.execute(sql)
            logger.info("Table {table} vidée avec succes (DELETE FROM).", table=full_table_name)
        except Exception as e:
            logger.error("Echec du DELETE FROM {table} : {error}", table=full_table_name, error=e)
            raise

    def insert_rows_raw(self, full_table_name: str, insert_sql: str) -> None:
        """Exécute une requête INSERT INTO brute (entièrement construite en amont)."""
        if not insert_sql or not insert_sql.strip():
            logger.warning(
                "Requête INSERT vide pour la table {table}. Aucune donnée insérée.",
                table=full_table_name,
            )
            return

        preview = insert_sql[:120].replace("\n", " ")
        try:
            # DuckDB exécute chaque requête dans sa propre transaction (autocommit)
            self.connection.execute(insert_sql)
            logger.info(
                "INSERT réussi dans {table}. Aperçu : {preview}...",
                table=full_table_name,
                preview=preview,
            )
        except Exception as e:
            logger.error(
                "Échec de l'INSERT dans {table} : {error}. Aperçu de la requête : {preview}...",
                table=full_table_name,
                error=e,
                preview=preview,
            )
            raise

    def close(self) -> None:
        """Ferme la connexion DuckDB (libère les fichiers .duckdb pour dbt)."""
        try:
            self.connection.close()
            logger.info("Connexion DuckDB fermée proprement.")
        except Exception as e:
            logger.warning("Erreur lors de la fermeture de la connexion DuckDB : {error}", error=e)


def get_connector():
    """Renvoie le connecteur choisi par DWH_MODE ("local" par défaut, ou "snowflake")."""
    mode = (os.getenv("DWH_MODE") or "local").strip().lower()

    if mode == "local":
        return DuckDBConnector()
    if mode == "snowflake":
        # Import tardif : le module snowflake n'est pas installé en mode local
        from .utils import SFConnector
        return SFConnector()

    raise ValueError(f"DWH_MODE inconnu : '{mode}'. Valeurs possibles : 'local', 'snowflake'.")
