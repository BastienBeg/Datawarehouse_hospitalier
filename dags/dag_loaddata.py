# Import d'Airflow
from scripts.ingest_data import ingest_data
from scripts.connectors import get_connector
from airflow.sdk import DAG, task
from airflow.providers.standard.operators.bash import BashOperator
from datetime import datetime, timedelta
import os
import dotenv
from pathlib import Path

from cosmos import DbtTaskGroup, ProjectConfig, ProfileConfig, ExecutionConfig, RenderConfig
from cosmos.constants import ExecutionMode, TestBehavior

dotenv.load_dotenv(override=True)

# pour utiliser Airflow > une commande par console
# airflow dag-processor
# airflow scheduler
# airflow api-server

# Ajout de la config pour fonctionner hors dev container si besoin
# Chemin du projet : configurable via la variable d'environnement PROJECT_DIR
# Par défaut : chemin du dev container

PROJECT_DIR = Path(os.getenv("PROJECT_DIR", "/workspaces/nf26_smartteam"))

DWH_MODE = (os.getenv("DWH_MODE") or "local").strip().lower()

# Mode local (DuckDB) : chemin absolu des fichiers .duckdb, car dbt ne tourne pas depuis la racine du projet
os.environ["DUCKDB_DIR"] = str(PROJECT_DIR / (os.getenv("DUCKDB_DIR") or "warehouse"))
DBT_PROFILES = f"--profiles-dir {PROJECT_DIR}/dbt"
DBT_DIR = PROJECT_DIR / "dbt"

# Configuration Cosmos

# Indique à Cosmos où se trouve le projet dbt et le fichier profiles.yml
# profiles.yml lit ses credentials depuis les variables d'environnement du container
profile_config = ProfileConfig(
    profile_name="default",
    # "local" (DuckDB, défaut) ou "snowflake" : même variable que dans dbt/profiles.yml
    target_name=os.getenv("DBT_TARGET", "local"),
    profiles_yml_filepath=DBT_DIR / "profiles.yml",
)

# Cosmos exécute dbt en mode LOCAL : appels directs à l'exécutable dbt
# (équivalent aux bashOperators qu'on avait avant)
execution_config = ExecutionConfig(
    execution_mode=ExecutionMode.LOCAL,
    dbt_executable_path="dbt",
)

DOC = """
## Pipeline quotidienne : Ingestion STG + Transformations dbt

Architecture du DAG :
- Ingestion des fichiers sources du jour J-1 dans STG (via scripts/ingest_data.py)
  Avec la lecture des fichiers BDD_HOSPITAL_YYYYMMDD/ (J-1) et insertion dans STG.
- Pipeline dbt avec Cosmos avec des groupes de tâches pour WRK et SOC et une tâche
  Airflow par modèle dbt (run + test).

L'ordre d'execution est gérer par Cosmos qui parse le projet dbt et construit le graphe de dépendance.

Variables d'environnement :
- INPUTS_DIR : dossier racine des fichiers sources (défaut : ./data/)
- PROJECT_DIR : racine du projet (défaut : /workspaces/nf26_smartteam)
"""

with DAG(
    dag_id="dag_loader",
    description="Ingestion STG quotidienne + transformations dbt (WRK vers SOC)",
    doc_md=DOC,  # On spécifie la doc du DAG pour l'afficher dans l'UI Airflow
    tags=["nf26", "ingestion", "dbt", "quotidien"],
    start_date=datetime(2026, 4, 29),
    end_date=datetime(2026, 5, 12),
    schedule="@daily",
    catchup=False,
    # On empêche les runs parallèles qui peuvent créer des conflits.
    max_active_runs=1,
    # On limite le nombre de tâches pour eviter la surcharge de connexion.
    # En local, DuckDB n'accepte qu'un seul écrivain à la fois : une seule tâche (donc un seul process dbt) à la fois.
    max_active_tasks=1 if DWH_MODE == "local" else 4,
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
            # print(f"Dossier absent : {day_folder}. Aucune ingestion effectuée.")
            raise ValueError(
                f"Dossier absent : {day_folder}. Aucune ingestion effectuée.")

    # Cosmos génère automatiquement une tâche Airflow par modèle dbt.
    # TestBehavior.AFTER_EACH : les tests de chaque modèle s'exécutent juste après lui.
    # Si un test échoue -> les modèles dépendants ne s'exécutent pas.
    dbt_pipeline = DbtTaskGroup(
        group_id="dbt_pipeline",
        project_config=ProjectConfig(
            dbt_project_path=str(DBT_DIR),
        ),
        profile_config=profile_config,
        execution_config=execution_config,
        render_config=RenderConfig(
            test_behavior=TestBehavior.AFTER_EACH,
        ),
        operator_args={
            "retries": 1,                # 1 retry automatique en cas de timeout Snowflake
            "retry_delay": timedelta(seconds=30),
        },
    )

    # Dépendance : STG -> dbt_pipeline (tous les modèles WRK + SOC avec leurs tests)
    ingest_data_task() >> dbt_pipeline
