# NF26_SmartTeem

## Structure du projet

```
nf26_smartteem
├── .devcontainer/
    ├── devcontainer.json
├── dbt/
    ├── ... 
├── sql_sources/
    ├── ...
├── ...
├── Dockerfile
└── README.md
```

## Conteneur de développement

### Concept du conteneur

Un conteneur s'apparente à une machine virtuelle. Cependant, contrairement à une machine virtuelle qui a besoin d'un système d'exploitation entier, un conteneur n'a besoin que de ce qui est **strictement** nécessaire pour faire tourner une application. En effet, le conteneur utilise le système d'exploitation de la machine hôte. 

Autrement dit, il serait tout à fait possible d'avoir une application qui tourne sur le noyau brut de linux (sans distribution, pas d'Ubuntu, Debian ou autre) du moment qu'elle dispose de tout ce dont elle a besoin pour tourner.

Cela veut aussi dire qu'il faut nécessairement un système d'exploitation Linux ou MacOS pour pouvoir faire tourner des conteneurs Linux et qu'il n'est pas possible de faire tourner des conteneurs Linux sur Windows. Or, Linux étant beaucoup plus léger et configurable que Windows, il est beaucoup plus performant pour le développement et le déploiement d'applications que Windows. La question est donc la suivante : comment peut-on profiter de la versatilité de Linux depuis une machine Windows ?

Pour répondre à ce besoin, **Microsoft** a développé **WSL** (Windows Subsystem For Linux). Comme son nom l'indique, c'est un sous-système Linux tournant en parallèle au système Windows. De plus, il est possible d'intéragir avec les fichiers Windows depuis WSL et vice-versa.

Pour lancer des conteneurs, il faut disposer d'une interface permettant aux conteneurs d'intéragir avec le système d'exploitation, l'une des plus connues est **Docker Engine**. Grâce à WSL, il est possible pour Docker de lancer des conteneurs au travers de WSL, ce qui permet donc de lancer des conteneurs sur une machine Windows.

Il est important de noter que chaque conteneur n'a pas conscience des autres conteneurs qui peuvent tourner en parallèle. Pour un conteneur, il est le seul processus qui tourne sur la machine. Cette isolation est assurée par le moteur de conteneurisation : l'isolation n'est pas faite physiquement comme une machine virtuelle, mais est faite depuis le noyau Linux (Kernel).

### Image

Une image permet de créer un ou plusieurs conteneurs. Un exemple d'image pourrait être une image Python. Une image est constituée de couches, chaque couche définissant de nouveaux fichiers à ajouter, à modifier, à exécuter, etc. On peut comparer ce système de couches à un projet Git, chaque commit (couche) modifie au fur et à mesure la composition du projet (image).

Si nous reprenons l'exemple de l'image Python, on pourrait commencer par installer une distribution Debian, la mettre à jour, installer des outils ou un autre terminal, installer Python, installer certains packages avec pip etc. jusqu'à obtenir notre image Python personnalisée. On pourrait aussi créer d'aitres images basées sur d'autres distributions comme Ubuntu, ou basée sur une autre version de Python etc. Pour différencier les images, on utilise des **tags**. Par exemple, l'image `python:3.13` (== `python:3.13-trixie`) est une image Debian 13 (trixie) avec Python 3.13 tandis que l'image `python:3.14-alpine3.22` installe une image Alpine 3.22 avec Python 3.14.

Un avantage non négligeable de ce système est qu'il est possible de **cacher** les couches. Ce caching permet deux choses : 
- Pas besoin de relancer la construction des couches qui n'ont pas changé lorsque l'on reconstruit l'image. Cela accélère donc la construction de l'image.
- Les couches construites peuvent être utilisées par d'autres images ce qui réduit l'espace pris par les images.

### Dockerfile

Le `Dockerfile` est la recette qui permet de créer l'image. Il comporte une suite d'étapes qui seront lancées les unes à la suite des autres. Le Dockerfile commence typiquement par l'instruction `FROM` qui spécifie l'image sur laquelle on va se baser pour créer notre conteneur.

Si nous reprenons l'exemple de l'image Python, nous pourrions faire `FROM debian:trixie` pour partir sur une distribution Debian et faire `RUN apt-get update && apt-get install -y python3` qui va installer Python.

### Dev Container

Un conteneur est utile pour le déploiement d'applications, mais aussi pour leur développement. En effet, comme un conteneur est entièrement personnalisable et contient uniquement les outils nécessaires, il devient facile de créer des environnement de développement virtuels contenant les outils de développement (comme Python, Node, etc.) qui seront en plus facilement réplicable sur d'autres machines.

**Dev Containers** est une extension pour VS Code qui permet de faciliter la création de conteneurs de développement. Un **dev container** va automatiquement monter le dossier du projet dans le conteneur, ce qui permet de modifier le projet depuis le conteneur et d'utiliser les outils de développement du conteneur. Ainsi, il devient facile de développer sans avoir à se préoccuper de l'installation des dépendances etc.

Un dev container est défini avec un fichier `.devcontainer.json`. Ce fichier définit la configuration du conteneur. Dedans, on peut y définir l'image ou le Dockerfile à utiliser pour construire l'image, l'utilisateur qui sera utilisé dans le conteneur, les extensions qui seront installées dans VS Code (VS Code se connecte au conteneur en installant un serveur VS Code, il faut donc installer les extensions dans ce serveur), des commandes à exécuter après la création du conteneur ou au démarrage, etc.

### Dépendances dans le conteneur

L'image est une image Debian avec Python 3.13 de Microsoft (optimisée pour les dev containers), on y installe Apache Airflows et DBT Fusion Engine.

Dans `devcontainer.json`, on installe l'extension DBT et l'extension Python.

## DBT 

### Concept

**DBT** (Data Build Tool) est un outil qui permet de s'occuper de la partie "**Transformation**" des pipelines de données. DBT **ne manipule pas directement la donnée**, il se contente de créer toutes les requêtes SQL qu'il enverra au serveur de base de données (Snowflake, Databricks, PostgreSQL, etc.). La donnée brute est donc déjà sauvegardée dans le serveur de base de données et les transformations à effectuer se font directement sur le serveur.

DBT est optimisé pour des base de données comme Snowflake ou Databricks. Dans ces bases de données orientées Cloud, la puissance de calcul et le stockage sont **indépendants**. Il est donc possible d'allouer de la puissance de calcul à volonté sur une période plus ou moins longue selon les besoins, ce qui est particulièrement adapté pour DBT qui délègue le calcul à ces systèmes. Il marche aussi pour des bases de données comme PostgreSQL mais est moins pertinent dans des architectures dont la puissance de calcul n'est pas découplée du stockage.

DBT est donc fondamentalement orienté **ELT** plutôt que **ETL** (voir https://www.getdbt.com/blog/extract-load-transform) parce qu'on effectue les transformations au même endroit que les données brutes : la donnée ne transite pas.

### Fonctionnalités

Premièrement, DBT permet de **découpler** les transformations. En plus d'éviter d'avoir d'énormes requêtes SQL, on peut récupérer les données de différentes étapes de transformation (par exemple l'étape de **staging**) sans avoir à tout calculer. DBT réalise un DAG (Directed Acyclic Graph) pour déterminer ce qui doit être calculé pour passer à l'étape suivante et dans quel ordre.

Ce découplage est particulièrement pertinent pour la collaboration dans **Git** car il est facile de tracker l'évolution des modèles. En plus de cela, DBT inclut la possibilité de faire des **tests** sur les données issues d'une requête pour facilement déterminer si le résultat correspond bien à ce que l'on souhaite avant de passer à l'étape suivante.

DBT permet aussi de facilement définir comment **matérialiser** la donnée. Après une transformation, on dispose de plusieurs choix. On peut sauvegarder la donnée dans une table (qui sera supprimée et recrée à chaque fois qu'on lance), créer une vue (`View`) qui sera recalculée à chaque fois, la conserver en mémoire pour une autre étape ou incrémenter une table déjà existante (pour les grosse bases de données).

Finalement, il permet de facilement faire de l'historisation au travers des **Snapshots**. Les Snapshots sont une copie de la table brute mais incluent en plus des attributs qui retracent les modifications apportées à des lignes (voir https://docs.getdbt.com/docs/build/snapshots?version=2.0&name=Fusion). Ainsi, il est possible de savoir précisemment quels attributs ont été modifiés (un numéro de téléphone ou une adresse par exemple), quand et quelle était leur ancienne valeur.


## Exécution du projet
### 1. Création du fichier .env
Créez le fichier .env à partir du modèle .env.example .
Remplissez les champs vides

### 2. Ajoutez les données et nettoyez le dossier
Ajoutez le dossier "Inputs_Projets_NF26_AI07" dans le dossier racine du projet et nettoyez si besoin (retirez les ZoneIdentifier si transfert de windows vers WSL)

### 2. Utilisation des devcontainers
Ré-ouvrez le projet dans le DevContainer (cela va créer automatiquement les dockers associés).
Airflow est lancé automatiquement grâce aux docker-compose

### 3. Accédez à Airflow
localhost:8080

Airflow permet de lancer les DAG en backfill.
Le lancement automatique est désactivé (catchup False)