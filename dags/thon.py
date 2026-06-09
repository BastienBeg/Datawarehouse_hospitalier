# Import d'Airflow
from airflow.sdk import DAG, task
from airflow.providers.standard.operators.bash import BashOperator
from datetime import datetime

# pour utiliser Airflow > une commande par console
# airflow dag-processor
# airflow scheduler
# airflow api-server

with DAG(dag_id="main", start_date=datetime(2026, 4, 29), end_date=datetime(2026, 5, 10), schedule="0 0 * * *") as dag:
    hello = BashOperator(task_id="hello", bash_command="echo hello")

    @task()
    def airflow():
        print("airflow")

    # Set dependencies between tasks
    hello >> airflow()
