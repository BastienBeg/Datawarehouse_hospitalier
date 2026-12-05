# Installation de l'environnement

L'entièreté du projet est dockerisée. Deux fichiers `docker-compose` existent dans le répertoire : un est dédié au projet même avec **Airflow** (`docker-compose.yml`) et l'autre est un **Dev Container** (`docker-compose.workspace.yml`) qui nous permet de travailler sur le projet en même temps. Ces deux conteneurs partagent la même image (Airflow a besoin de tous les outils comme **dbt** pour lancer les tâches).

L'image est une image Debian avec Python 3.13 de Microsoft (optimisée pour les dev containers), on y installe Apache Airflows et DBT Fusion Engine.

Dans `devcontainer.json`, on installe l'extension DBT et l'extension Python.

## Lancer l'environnement

Si l'extension [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) est installée, il suffit juste de réouvrir le projet dans le conteneur : 
<kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd> > Dev Container: Reopen in container.

Le conteneur de airflow sera automatiquement lancé en arrière plan. Il sera donc possible d'y accéder via l'adresse `http://localhost:8080`.

Si vous ne voulez pas lancer le conteneur de développement, vous pouvez exécutez la commande : `docker compose -f docker-compose.yml up`. 

> **Important** : 
> Il est important de noter que le projet n'est jamais installé directement dans l'image. Comme nous sommes principalement sur un environnement de développement, le dossier du projet est monté dans le conteneur au démarrage. Pour changer cela, il faudrait inclure l'instruction `COPY` dans le `Dockerfile` pour copier le projet dans l'image.

## Détails de conception

Le service Airflow lance la commande `airflow standalone`. On aurait pu créer une architecture distribuée comme il est conseillé dans la documentation de Airflow, cependant cela alourdirait grandement l'exécution et complexifierait l'architecture. Pour des raisons de simplicité, un seul conteneur est créé, bien qu'il est en théorie plutôt facile de modifier cela.