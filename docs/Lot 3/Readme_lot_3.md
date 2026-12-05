# Lot 3 : Alimentation du datawarehouse et Orchestration

Ce document décrit l'implémentation du **Lot 3** du projet, axé sur l'alimentation globale du datawarehouse via le projet dbt et l'ordonnancement de l'ensemble des tâches par Airflow.

## Alimentation du datawarehouse (Projet dbt)

En complément des tables de base (Lot 2), le projet **dbt** englobe désormais l'alimentation de tables plus fonctionnelles.

### Modèles développés
Des modèles `.sql` ont été développés pour la création et la gestion de la logique métier des tables de Travail (WRK) et de Socle (SOC). Chaque modèle est accompagné d'un fichier `.yml` décrivant les tests de qualité de données et la documentation associée. 

Chaque table est d'abord traitée dans une couche de travail (WRK) pour assurer la qualité de la donnée (Cast du type, validation des formats) avant d'être historisée et formatée dans la couche finale (SOC) qui sert de Datawarehouse.

### Suivi des traitements
Comme imposé par le cahier des charges :
- Le suivi de traitement est nécessaire pour tous les modèles. (sauf R_PART qui n'a pas d'Excec_ID)
- Les exécutions sont tracées dans un fichier de log. 
- Les exécutions s'appuient sur les macros dbt de suivi telles que `macro_debut_run.sql` et `macro_fin_run.sql` permettant de gérer le suivi des exécutions et d'alimenter les tables TCH.

## Ordonnancement Airflow

L'exécution des différents modules et scripts développés dans les Lots 2 et 3 est orchestrée par Apache Airflow, centralisant et automatisant la chaîne de traitement.

### DAG d'ordonnancement de l'installation (`dag_sid.py`)
Ce DAG, défini dans dag_sid.py, assure la création initiale de la structure.
Il est définie en @once, pour n'être exécutée qu'une fois de manière automatique. 

### DAG d'ingestion et d'alimentation du datawarehouse (`dag_loaddata.py`)
Le DAG principal, défini dans dag_loaddata.py, orchestre le flux quotidien de la donnée.
Le DAG est planifié pour s'exécuter quotidiennement avec le schedule @daily. Il est composé de trois phases principales :
- Phase 1 : Ingestion des fichiers plats dans les tables STG 
- Phase 2 : Alimentation des tables WRK avec tous les tests associés
- Phase 3 : Alimentation des tables SOC avec tous les tests associés

Le graphe d'exécution est construit dynamiquement grace à la bibliothèque Cosmos, qui parse le projet dbt pour générer les dépendances entre les modèles et les tâches Airflow. Chaque modèle dbt devient une tâche Airflow distincte, permettant un suivi précis de l'exécution pour chaque jour.

> **Mode local** : les modèles dbt décrits ici tournent aussi sur DuckDB (cible `local` de `dbt/profiles.yml`), grâce à des macros de compatibilité. Voir le README à la racine.
