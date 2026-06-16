-- On crée les bases pour chaque environnement avec le "IF NOT EXISTS" pour l'idempotence

-- Base de staging (copie brute des fichiers sources)
CREATE DATABASE IF NOT EXISTS STG
    COMMENT = 'Staging / ODS : copie brute des fichiers sources';

-- Base de working (nettoyage + transfo)
CREATE DATABASE IF NOT EXISTS WRK
    COMMENT = 'Travail : nettoyage et contrôle qualité (tables recréées à chaque run)';

-- Base socle (datawarehouse final, jamais recréée, données historisées)
CREATE DATABASE IF NOT EXISTS SOC
    COMMENT = 'Socle : données historisées propres (jamais recréées si elles existent)';

-- Base technique (gestion des exécutions)
CREATE DATABASE IF NOT EXISTS TCH
    COMMENT = 'Technique : tables de suivi des exécutions (T_SUIV_RUN, T_SUIV_TRMT)';

-- Schéma PUBLIC par défaut dans chaque base
CREATE SCHEMA IF NOT EXISTS STG.PUBLIC;
CREATE SCHEMA IF NOT EXISTS WRK.PUBLIC;
CREATE SCHEMA IF NOT EXISTS SOC.PUBLIC;
CREATE SCHEMA IF NOT EXISTS TCH.PUBLIC;