# Utilisation de l'image officielle Microsoft optimisée pour le développement Python
FROM mcr.microsoft.com/devcontainers/python:3.10

# Désactiver les interactions bloquantes lors des installations système
ENV DEBIAN_FRONTEND=noninteractive

# Installation des utilitaires système de base
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Basculer sur l'utilisateur 'vscode' pour ne pas utiliser 'root' (meilleure sécurité)
USER vscode

# Ajouter le dossier d'installation pip au PATH
ENV PATH="/home/vscode/.local/bin:${PATH}"

# Variables d'environnement pour Apache Airflow
# On désactive les exemples par défaut d'Airflow pour avoir une interface propre
ENV AIRFLOW_HOME=/home/vscode/airflow
ENV AIRFLOW__CORE__LOAD_EXAMPLES=False

# Installation d'Apache Airflow
# Bonne pratique : utiliser un fichier de "contraintes" pour éviter les conflits de dépendances
ARG AIRFLOW_VERSION=2.9.1
ARG PYTHON_VERSION=3.10
ARG CONSTRAINT_URL="https://raw.githubusercontent.com/apache/airflow/constraints-${AIRFLOW_VERSION}/constraints-${PYTHON_VERSION}.txt"

RUN pip install --user --no-cache-dir "apache-airflow==${AIRFLOW_VERSION}" --constraint "${CONSTRAINT_URL}"

# Installation de dbt
# Installer "dbt-snowflake" installera automatiquement "dbt-core"
RUN pip install --user --no-cache-dir dbt-snowflake