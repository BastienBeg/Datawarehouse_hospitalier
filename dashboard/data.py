"""Accès aux données du socle (SOC) pour le dashboard.

Le moteur est choisi comme dans le reste du projet avec DWH_MODE :
    - "local"     : fichiers DuckDB du dossier DUCKDB_DIR (par défaut ./warehouse), ouverts en lecture seule
    - "snowflake" : mêmes variables DBT_SNOWFLAKE_* que dbt et l'ingestion

Les requêtes sont du SQL standard et ne font que lire des tables du socle.
Tous les calculs (âges, durées, proportions) sont faits ensuite avec pandas, ce qui évite
les différences de fonctions de dates entre DuckDB et Snowflake.
"""

import os
from pathlib import Path

import pandas as pd

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATABASES = ("STG", "WRK", "SOC", "TCH")

QUERIES = {
    "consultations": """
        SELECT CONS_ID, STFF_ID, PATN_ID, CONS_STRT_DTTM, PATH_DSC
        FROM SOC.PUBLIC.O_CONS
    """,
    "patients": """
        SELECT PART_ID, BIRT_DT
        FROM SOC.PUBLIC.O_INDV
    """,
    "personnel": """
        SELECT s.PART_ID, p.SRC_TYP AS SPECIALITE
        FROM SOC.PUBLIC.O_STFF s
        JOIN SOC.PUBLIC.R_PART p ON p.PART_ID = s.PART_ID
    """,
    "hospitalisations": """
        SELECT HOSP_ID, CONS_ID, ROOM_NUM, HOSP_STRT_DTTM, HOSP_END_DTTM
        FROM SOC.PUBLIC.O_HOSP
    """,
    "traitements": """
        SELECT t.CONS_ID, t.MEDC_QTY, m.MEDC_NAME
        FROM SOC.PUBLIC.O_TRET t
        JOIN SOC.PUBLIC.R_MEDC m ON m.MEDC_ID = t.MEDC_ID
    """,
    "chambres": """
        SELECT ROOM_NUM
        FROM SOC.PUBLIC.R_ROOM
    """,
}


def mode() -> str:
    return (os.getenv("DWH_MODE") or "local").strip().lower()


def _duckdb_frames() -> dict[str, pd.DataFrame]:
    import duckdb

    data_dir = Path(os.getenv("DUCKDB_DIR") or "./warehouse")
    if not data_dir.is_absolute():
        data_dir = PROJECT_ROOT.joinpath(data_dir)
    if not data_dir.joinpath("soc.duckdb").exists():
        raise FileNotFoundError(
            f"Aucune base trouvée dans {data_dir}. Lancez d'abord la pipeline depuis Airflow."
        )

    connection = duckdb.connect()
    try:
        for db in DATABASES:
            db_file = data_dir.joinpath(f"{db.lower()}.duckdb")
            if db_file.exists():
                connection.execute(f"ATTACH '{db_file}' AS {db} (READ_ONLY)")
        return {name: connection.execute(sql).df() for name, sql in QUERIES.items()}
    finally:
        connection.close()


def _snowflake_frames() -> dict[str, pd.DataFrame]:
    import snowflake.connector

    connection = snowflake.connector.connect(
        user=os.getenv("DBT_SNOWFLAKE_USER"),
        password=os.getenv("DBT_SNOWFLAKE_PASSWORD"),
        account=os.getenv("DBT_SNOWFLAKE_ACCOUNT"),
        warehouse=os.getenv("DBT_SNOWFLAKE_WAREHOUSE"),
        role=os.getenv("DBT_SNOWFLAKE_ROLE"),
    )
    try:
        frames = {}
        for name, sql in QUERIES.items():
            cursor = connection.cursor()
            cursor.execute(sql)
            columns = [c[0] for c in cursor.description]
            frames[name] = pd.DataFrame(cursor.fetchall(), columns=columns)
            cursor.close()
        return frames
    finally:
        connection.close()


def load_frames() -> dict[str, pd.DataFrame]:
    """Lit les tables du socle et renvoie des DataFrames aux colonnes en minuscules."""
    frames = _snowflake_frames() if mode() == "snowflake" else _duckdb_frames()
    for df in frames.values():
        df.columns = [c.lower() for c in df.columns]
    for name, col in (("consultations", "cons_strt_dttm"), ("hospitalisations", "hosp_strt_dttm"),
                      ("hospitalisations", "hosp_end_dttm"), ("patients", "birt_dt")):
        frames[name][col] = pd.to_datetime(frames[name][col])
    return frames
