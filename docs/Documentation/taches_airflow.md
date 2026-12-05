# Exécution de tâches dans Airflow

Pour lancer un DAG sur Airflow : `Dags` > `<dag à lancer>` > `Déclencher`.

Deux modes d'exécutions sont intégrés dans Airflow : **exécution unique** et **rattrapage**. Comme son nom l'indique, le rattrapage permet de rattraper l'exécution d'un ou plusieurs jours. Dans le cas de ce projet, il faut exécuter le rattrapage de `dag_loader` du 30/04/2026 au 11/05/2026 : chaque exécution ingère le dossier de la veille, ce qui couvre les données du 29/04/2026 au 10/05/2026.

> **Important** :
> Le dag doit être activé pour que la tâche s'exécute.


