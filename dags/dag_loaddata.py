# Import d'Airflow
from scripts.ingest_data import ingest_data
from scripts.utils import SFConnector
from airflow.sdk import DAG, task
from airflow.providers.standard.operators.bash import BashOperator
from datetime import datetime, timedelta
import os
import dotenv
from pathlib import Path

dotenv.load_dotenv(override=True)

# pour utiliser Airflow > une commande par console
# airflow dag-processor
# airflow scheduler
# airflow api-server

# Ajout de la config pour fonctionner hors dev container si besoin
# Chemin du projet : configurable via la variable d'environnement PROJECT_DIR
# Par défaut : chemin du dev container

PROJECT_DIR = Path(os.getenv("PROJECT_DIR", "/workspaces/nf26_smartteam"))
DBT_PROFILES = f"--profiles-dir {PROJECT_DIR}/dbt"

DOC = """
## Pipeline quotidienne : Ingestion STG + Transformations dbt

Ce DAG possède 5 étapes : 
1. ingest_stg : Lecture des fichiers BDD_HOSPITAL_YYYYMMDD/ (J-1) et insertion dans les tables STG.*
2. dbt_run_wrk : Transformations WRK : nettoyage, typage, calcul des surrogate keys (tables recréées)
3. dbt_test_wrk : Tests de qualité sur la couche WRK (not_null, unique, accepted_values)
4. dbt_run_soc : Transformations SOC : MERGE incrémental vers les tables historisées
5. dbt_test_soc : Tests de qualité sur la couche SOC (not_null, unique, relationships)

Variables d'environnement :
- INPUTS_DIR : dossier racine des fichiers sources (défaut : ./Inputs_Projets_NF26_AI07/Data Hospital/)
- PROJECT_DIR : racine du projet (défaut : /workspaces/nf26_smartteam)
"""

with DAG(
    dag_id="dag_loader",
    description="Ingestion STG quotidienne + transformations dbt (WRK vers SOC)",
    doc_md=DOC, # On spécifie la doc du DAG pour l'afficher dans l'UI Airflow
    tags=["nf26", "ingestion", "dbt", "quotidien"],
    start_date=datetime(2026, 4, 30),
    schedule="@daily",
    catchup=False,
    max_active_runs=1, # On empêche les runs parallèles qui peuvent créer des conflits.
) as dag:

    @task(task_id="ingest_stg")
    def ingest_data_task(data_interval_start: datetime = None, ds: str = None):
        """Lit les fichiers sources du jour J-1 et les insère dans STG."""
        inputs_dir = PROJECT_DIR / "Inputs_Projets_NF26_AI07" / "Data Hospital"
        # inputs_dir = Path(os.getenv("INPUTS_DIR") or "./Inputs_Projets_NF26_AI07/Data Hospital/")
        previous_day = data_interval_start - timedelta(days=1)
        day_folder = inputs_dir / f"BDD_HOSPITAL_{previous_day.strftime('%Y%m%d')}"

        if day_folder.is_dir():
            with SFConnector() as connector:
                ingest_data(connector, day_folder)
        else:
            print(f"Dossier absent : {day_folder}. Aucune ingestion effectuée.")

    dbt_run_wrk = BashOperator(
        task_id="dbt_run_wrk",
        bash_command=f"cd {PROJECT_DIR} && dbt run --select travail {DBT_PROFILES}",
    )

    dbt_test_wrk = BashOperator(
        task_id="dbt_test_wrk",
        bash_command=f"cd {PROJECT_DIR} && dbt test --select travail {DBT_PROFILES}",
    )

    dbt_run_soc = BashOperator(
        task_id="dbt_run_soc",
        bash_command=f"cd {PROJECT_DIR} && dbt run --select socle {DBT_PROFILES}",
    )

    dbt_test_soc = BashOperator(
        task_id="dbt_test_soc",
        bash_command=f"cd {PROJECT_DIR} && dbt test --select socle {DBT_PROFILES}",
    )

    # Dépendances : STG -> WRK (run + test) -> SOC (run + test)
    ingest_data_task() >> dbt_run_wrk >> dbt_test_wrk >> dbt_run_soc >> dbt_test_soc
