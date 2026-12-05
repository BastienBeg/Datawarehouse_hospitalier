-- Variante DuckDB (mode local) de ../create_stg.sql
-- Différences avec la version Snowflake : pas de USE, BYTEINT -> TINYINT, INTEGER -> HUGEINT
-- (INTEGER vaut NUMBER(38,0) sous Snowflake), CURRENT_TIMESTAMP sans parenthèses,
-- schéma 'public' en minuscules et pas de clés étrangères (DuckDB les applique, Snowflake non).

-- Utilisation de la base STG et du schéma PUBLIC

-- On met tous les types en varchar indéfinis + nullable pour assurer l'ingestion des données

-- Creation de la table staging pour le fichier CHAMBRE
DROP TABLE IF EXISTS STG.public.CHAMBRE;
CREATE TABLE STG.public.CHAMBRE (
    NO_CHAMBRE      VARCHAR,
    NOM_CHAMBRE     VARCHAR,
    NO_ETAGE        VARCHAR,
    NOM_BATIMENT    VARCHAR,
    TYPE_CHAMBRE    VARCHAR,
    PRIX_JOUR       VARCHAR,
    DT_CREATION     VARCHAR
);

-- Creation de la table staging pour le fichier TRAITEMENT
DROP TABLE IF EXISTS STG.public.TRAITEMENT;
CREATE TABLE STG.public.TRAITEMENT (
    ID_TRAITEMENT          VARCHAR,
    CD_MEDICAMENT          VARCHAR,
    CATG_MEDICAMENT        VARCHAR,
    MARQUE_FABRI           VARCHAR,
    QTE_MEDICAMENT         VARCHAR,
    DSC_POSOLOGIE          VARCHAR,
    ID_CONSULT             VARCHAR,
    TS_CREATION_TRAITEMENT VARCHAR
);

-- Creation de la table staging pour le fichier PERSONNEL
DROP TABLE IF EXISTS STG.public.PERSONNEL;
CREATE TABLE STG.public.PERSONNEL (
    ID_PERSONNEL          VARCHAR,
    NOM_PERSONNEL         VARCHAR,
    PRENOM_PERSONNEL      VARCHAR,
    FONCTION_PERSONNEL    VARCHAR,
    TS_DEBUT_ACTIVITE     VARCHAR,
    TS_FIN_ACTIVITE       VARCHAR,
    RAISON_FIN_ACTIVITE   VARCHAR,
    TS_CREATION_PERSONNEL VARCHAR,
    TS_MAJ_PERSONNEL      VARCHAR,
    CD_STATUT_PERSONNEL   VARCHAR
);

-- Creation de la table staging pour le fichier PATIENT
DROP TABLE IF EXISTS STG.public.PATIENT;
CREATE TABLE STG.public.PATIENT (
    ID_PATIENT          VARCHAR,
    NOM_PATIENT         VARCHAR,
    PRENOM_PATIENT      VARCHAR,
    DT_NAISS            VARCHAR,
    VILLE_NAISS         VARCHAR,
    PAYS_NAISS          VARCHAR,
    NUM_SECU            VARCHAR,
    IND_PAYS_NUM_TELP   VARCHAR,
    NUM_TELEPHONE       VARCHAR,
    NUM_VOIE            VARCHAR,
    DSC_VOIE            VARCHAR,
    CMPL_VOIE           VARCHAR,
    CD_POSTAL           VARCHAR,
    VILLE               VARCHAR,
    PAYS                VARCHAR,
    TS_CREATION_PATIENT VARCHAR,
    TS_MAJ_PATIENT      VARCHAR
);

-- Creation de la table staging pour le fichier CONSULTATION
DROP TABLE IF EXISTS STG.public.CONSULTATION;
CREATE TABLE STG.public.CONSULTATION (
    ID_CONSULT       VARCHAR,
    ID_PERSONNEL     VARCHAR,
    ID_PATIENT       VARCHAR,
    TS_DEBUT_CONSULT VARCHAR,
    TS_FIN_CONSULT   VARCHAR,
    POIDS_PATIENT    VARCHAR,
    TEMP_PATIENT     VARCHAR,
    UNIT_TEMP        VARCHAR,
    TENSION_PATIENT  VARCHAR,
    DSC_PATHO        VARCHAR,
    INDIC_DIABETE    VARCHAR,
    ID_TRAITEMENT    VARCHAR,
    INDIC_HOSPI      VARCHAR
);


-- ************************************************************
-- Problème de match entre les fichiers sources et le document de spécification :
-- - Les colonnes ID_CONSULT et NO_CHAMBRE données dans les spec sont nommées ID_CONSULT_HOSPI
--   et NO_CHAMBRE_HOSPI dans les fichiers sources
-- On s'adapte pour l'instant en modifiant les tables de staging
-- ************************************************************
-- Creation de la table staging pour le fichier HOSPITALISATION
DROP TABLE IF EXISTS STG.public.HOSPITALISATION;
CREATE TABLE STG.public.HOSPITALISATION (
    ID_HOSPI              VARCHAR,
    ID_CONSULT_HOSPI      VARCHAR,
    NO_CHAMBRE_HOSPI      VARCHAR,
    TS_DEBUT_HOSPI        VARCHAR,
    TS_FIN_HOSPI          VARCHAR,
    COUT_HOSPI            VARCHAR,
    ID_PERSONNEL_RESP     VARCHAR
);

-- Creation de la table staging pour le fichier MEDICAMENT
DROP TABLE IF EXISTS STG.public.MEDICAMENT;
CREATE TABLE STG.public.MEDICAMENT (
    CD_MEDICAMENT     VARCHAR,
    NOM_MEDICAMENT    VARCHAR,
    CONDIT_MEDICAMENT VARCHAR,
    CATG_MEDICAMENT   VARCHAR,
    MARQUE_FABRI      VARCHAR
);
