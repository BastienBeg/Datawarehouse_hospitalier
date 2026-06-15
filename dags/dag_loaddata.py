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

with DAG(dag_id="dag_loader", start_date=datetime(2026, 4, 30), end_date=datetime(2026, 5, 11), catchup=False, schedule="@daily") as dag:
    log = BashOperator(
        task_id="log", bash_command="echo 'Load Data from Files'")
    
    @task()
    def ingest_data_task(data_interval_start: datetime, ds: str = None):
        inputs_dir = Path(os.getenv("INPUTS_DIR")
                          or "./Inputs_Projets_NF26_AI07/Data Hospital/")
        previous_day = data_interval_start - timedelta(days=1)
        day_folder = inputs_dir / \
            f"BDD_HOSPITAL_{previous_day.strftime("%Y%m%d")}"

        if day_folder.is_dir():
        
            connector = SFConnector()
            ingest_data(connector, day_folder)

    dbt_transform = BashOperator(
        # not run where it should be
        task_id="dbt_run", 
        bash_command="dbt run", 
        cwd=Path(__file__).parent.parent   # Par défaut 
    )

    # Set dependencies between tasks
    log >> ingest_data_task() >> dbt_transform
