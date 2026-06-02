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

# Crée le répertoire /workspaces (en root)
WORKDIR /workspaces

# Installation d'Apache Airflow
# Bonne pratique : utiliser un fichier de "contraintes" pour éviter les conflits de dépendances
ARG AIRFLOW_VERSION=2.9.1
ARG PYTHON_VERSION=3.10
ARG CONSTRAINT_URL="https://raw.githubusercontent.com/apache/airflow/constraints-${AIRFLOW_VERSION}/constraints-${PYTHON_VERSION}.txt"

# Initialisation des variables d'environnement
COPY init_dbt_env.sh ./
COPY profiles.yml ./
COPY .env ./

# Rend init_dbt.sh exécutable
RUN chmod +x ./init_dbt_env.sh

# Crée ~/.dbt et copie profiles.yml
RUN mkdir -p /home/vscode/.dbt && \
    cp profiles.yml /home/vscode/.dbt/profiles.yml

# Basculer sur l'utilisateur 'vscode' pour ne pas utiliser 'root' (meilleure sécurité)
USER vscode

# Exécute init_dbt.sh
RUN ./init_dbt_env.sh

RUN pip install --user --no-cache-dir "apache-airflow==${AIRFLOW_VERSION}" --constraint "${CONSTRAINT_URL}"
# Installation de dbt
# Installer "dbt-snowflake" installera automatiquement "dbt-core"
RUN pip install --user --no-cache-dir dbt-snowflake

# Ajouter le dossier d'installation pip au PATH
ENV PATH="/home/vscode/.local/bin:${PATH}"
ENV AIRFLOW_HOME=/home/vscode/airflow
ENV AIRFLOW__CORE__LOAD_EXAMPLES=False

# Initialise le projet dbt sans interaction
# RUN dbt init nf26_smart_teem_dbt