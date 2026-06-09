# Utilisation de l'image officielle Microsoft optimisée pour le développement Python
FROM mcr.microsoft.com/devcontainers/python:3.13

# Désactiver les interactions bloquantes lors des installations système
ENV DEBIAN_FRONTEND=noninteractive

# Installation des utilitaires système de base
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Variables d'environnement pour Apache Airflow
# On désactive les exemples par défaut d'Airflow pour avoir une interface propre
ENV AIRFLOW_HOME=/workspaces/nf26_smartteam
ENV AIRFLOW__CORE__LOAD_EXAMPLES=False
ENV PYTHONPATH=/workspaces/nf26_smartteam

# Installation d'Apache Airflow
# Bonne pratique : utiliser un fichier de "contraintes" pour éviter les conflits de dépendances
ARG AIRFLOW_VERSION=3.2.2
ARG PYTHON_VERSION=3.13
ARG CONSTRAINT_URL="https://raw.githubusercontent.com/apache/airflow/constraints-${AIRFLOW_VERSION}/constraints-${PYTHON_VERSION}.txt"

RUN pip install --no-cache-dir "apache-airflow==${AIRFLOW_VERSION}" --constraint "${CONSTRAINT_URL}"

# Installation des dépendances Python du projet
COPY requirements.txt /tmp/requirements.txt
RUN pip install -r /tmp/requirements.txt

# Pour qu'il l'installe dans l'environnement de développement de l'utilisateur vscode, sinon serait dans "root" et l'extension ne le trouverait pas par défaut
USER vscode

# Installation de dbt
# Pas obligatoire car on peut le faire depuis l'extension, mais pour qu'il soit installé par défaut dans l'environnement de développement
RUN curl -fsSL https://public.cdn.getdbt.com/fs/install/install.sh | /bin/bash -s -- --update