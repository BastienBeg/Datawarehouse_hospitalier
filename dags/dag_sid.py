# Import d'Airflow
from airflow.sdk import DAG, task
from datetime import datetime
from scripts.utils import SFConnector
from scripts.install_sid import install_sid
import dotenv

dotenv.load_dotenv(override=True)

# pour utiliser Airflow > une commande par console
# airflow dag-processor
# airflow scheduler
# airflow api-server

DOC = """
## Installation du SID : À déclencher une seule fois

Ce DAG installe la structure complète du Système d'Information Décisionnel dans Snowflake.
Il peut être relancé même après installation. 

Étapes exécutées (dans scripts/install_sid.py) :
1. Création des databases STG, WRK, SOC, TCH (IF NOT EXISTS)
2. Drop + recréation des tables STG.* : tables jetables
3. Création des tables SOC.* (IF NOT EXISTS) : jamais écrasées
4. Création des tables TCH.* (IF NOT EXISTS) : jamais écrasées

Déclenchement : manuel via l'UI Airflow ou airflow dags trigger dag_sid.
"""

with DAG(
    dag_id="dag_sid",
    description="Installation initiale et idempotente du SID dans Snowflake",
    doc_md=DOC,
    tags=["nf26", "installation", "admin"],
    start_date=datetime(2026, 4, 29),
    end_date=datetime(2026, 4, 30),
    schedule="@once",
    catchup=False,
) as dag:

    @task(task_id="install_sid")
    def install_sid_task():
        """Crée les databases et tables Snowflake si elles n'existent pas."""
        with SFConnector() as connector:
            install_sid(connector)

    install_sid_task()
