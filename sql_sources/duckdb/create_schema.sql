-- Variante DuckDB (mode local) de ../create_schema.sql
-- Les 4 bases sont des fichiers .duckdb attachés par DuckDBConnector (voir scripts/connectors.py).
-- Il ne reste donc qu'à créer le schéma public dans chacune.

CREATE SCHEMA IF NOT EXISTS STG.public;
CREATE SCHEMA IF NOT EXISTS WRK.public;
CREATE SCHEMA IF NOT EXISTS SOC.public;
CREATE SCHEMA IF NOT EXISTS TCH.public;
