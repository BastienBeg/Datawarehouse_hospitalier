# Import d'Airflow
from airflow.sdk import DAG, task
from airflow.providers.standard.operators.bash import BashOperator
from datetime import datetime

# pour utiliser Airflow > une commande par console
# airflow dag-processor
# airflow scheduler
# airflow api-server
from scripts.utils import SFConnector
from scripts.install_sid import install_sid

with DAG(dag_id="dag_sid", start_date=datetime(2026, 4, 29), schedule="@once") as dag:
    log = BashOperator(task_id="log", bash_command="echo 'Install SID'")

    @task()
    def install_sid_task():
        connector = SFConnector()
        install_sid(connector)

    # Set dependencies between tasks
    log >> install_sid_task()
