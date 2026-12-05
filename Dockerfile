# Utilisation de l'image officielle Microsoft optimisée pour le développement Python
# Le digest fige la version exacte de l'image (le tag 3.13 évolue avec le temps), pour que le projet se reconstruise à l'identique.
# Pour mettre à jour : docker buildx imagetools inspect mcr.microsoft.com/devcontainers/python:3.13
FROM mcr.microsoft.com/devcontainers/python:3.13@sha256:5bbf05ac5b550e812a3f7fb3c35c5e99131567f24fdb3e2d29525e5e1c6972a2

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
# Le même fichier de contraintes est réutilisé : pip ne peut pas modifier les versions des dépendances d'Airflow
# en installant celles du projet. Pour changer de version d'Airflow, modifier AIRFLOW_VERSION puis reconstruire l'image.
RUN pip install --no-cache-dir -r /tmp/requirements.txt --constraint "${CONSTRAINT_URL}"