from scripts.ingest_data import ingest_data
from scripts.connectors import get_connector
from airflow.sdk import DAG, task
from airflow.providers.standard.operators.bash import BashOperator
from datetime import datetime, timedelta
from pathlib import Path
import os
import dotenv

dotenv.load_dotenv(override=True)

"""
Lancement rapide en commande CLI (Airflow 3 : la commande "airflow dags backfill" n'existe plus) :
airflow backfill create --dag-id dag_loader_fast \
  --from-date 2026-04-30 \
  --to-date 2026-05-11
"""

# Chemin du projet : configurable via PROJECT_DIR (défaut = dev container)
PROJECT_DIR = Path(os.getenv("PROJECT_DIR", "/workspaces/nf26_smartteam"))

# Mode local (DuckDB) : chemin absolu des fichiers .duckdb, car dbt ne tourne pas depuis la racine du projet
os.environ["DUCKDB_DIR"] = str(PROJECT_DIR / (os.getenv("DUCKDB_DIR") or "warehouse"))
DBT_DIR = PROJECT_DIR / "dbt"
DBT_PROFILES = f"--profiles-dir {PROJECT_DIR}/dbt"

DOC = """
## Pipeline quotidien RAPIDE : Ingestion STG + dbt run (sans tests)

Version allégée de dag_loader pour les backfills et les runs de dev.
- dbt run : tous les modèles en un seul run 

Variables d'environnement :
- INPUTS_DIR : dossier racine des fichiers sources
- PROJECT_DIR : racine du projet (défaut : /workspaces/nf26_smartteam)
"""

with DAG(
    dag_id="dag_loader_fast",
    description="Ingestion STG + dbt run sans tests (backfill rapide)",
    doc_md=DOC,
    tags=["nf26", "ingestion", "dbt", "fast"],
    start_date=datetime(2026, 4, 30),
    end_date=datetime(2026, 5, 12),
    # Un backfill n'est possible qu'avec une planification (même valeur que dag_loader)
    schedule="@daily",
    catchup=False,
    max_active_runs=1,
) as dag:

    @task(task_id="ingest_stg")
    def ingest_data_task(data_interval_start: datetime = None, ds: str = None):
        """Lit les fichiers sources du jour J-1 et les insère dans STG."""
        inputs_dir = PROJECT_DIR / Path(os.getenv("INPUTS_DIR") or "./data/")
        previous_day = data_interval_start - timedelta(days=1)
        day_folder = inputs_dir / \
            f"BDD_HOSPITAL_{previous_day.strftime('%Y%m%d')}"

        if day_folder.is_dir():
            with get_connector() as connector:
                ingest_data(connector, day_folder)
        else:
            print(
                f"Dossier absent : {day_folder}. Aucune ingestion effectuée.")

    # Un seul appel dbt run
    dbt_run_all = BashOperator(
        task_id="dbt_run",
        bash_command=f"cd {PROJECT_DIR} && dbt run {DBT_PROFILES}",
    )

    ingest_data_task() >> dbt_run_all
