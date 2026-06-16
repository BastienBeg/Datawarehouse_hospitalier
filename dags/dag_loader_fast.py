from scripts.ingest_data import ingest_data
from scripts.utils import SFConnector
from airflow.sdk import DAG, task
from airflow.providers.standard.operators.bash import BashOperator
from datetime import datetime, timedelta
from pathlib import Path
import os
import dotenv

dotenv.load_dotenv(override=True)

"""
Lancement rapide en commande CLI :
airflow dags backfill dag_loader_fast \
  --start-date 2026-04-30 \
  --end-date 2026-05-12
"""

# Chemin du projet : configurable via PROJECT_DIR (défaut = dev container)
PROJECT_DIR = Path(os.getenv("PROJECT_DIR", "/workspaces/nf26_smartteam"))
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
    # Déclenché manuellement uniquement (ou via backfill dans le CLI avec la commande en haut)
    schedule=None,
    catchup=False,
    max_active_runs=1,
) as dag:

    @task(task_id="ingest_stg")
    def ingest_data_task(data_interval_start: datetime = None, ds: str = None):
        """Lit les fichiers sources du jour J-1 et les insère dans STG."""
        # inputs_dir = Path(os.getenv("INPUTS_DIR") or "./Inputs_Projets_NF26_AI07/Data Hospital/")
        inputs_dir = PROJECT_DIR / "Inputs_Projets_NF26_AI07" / "Data Hospital"
        previous_day = data_interval_start - timedelta(days=1)
        day_folder = inputs_dir / \
            f"BDD_HOSPITAL_{previous_day.strftime('%Y%m%d')}"

        if day_folder.is_dir():
            with SFConnector() as connector:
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
