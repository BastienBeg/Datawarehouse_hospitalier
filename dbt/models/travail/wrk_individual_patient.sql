-- wrk_individual_patient.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.PATIENT
--
-- Source    : STG.PUBLIC.PATIENT (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_individual_patient (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--   - 
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    -- INDV_NAME varchar(100)
    CAST(NOM_PATIENT AS VARCHAR(100)) AS INDV_NAME,

    -- INDV_FIRS_NAME varchar(100)
    CAST(PRENOM_PATIENT AS VARCHAR(100)) AS INDV_FIRS_NAME,

    -- INDV_STTS_CD varchar(10)
    CAST('ACTIF' AS VARCHAR(10)) AS INDV_STTS_CD,

    -- CRTN_DTTM TIMESTAMP
    CAST(TS_CREATION_PATIENT AS TIMESTAMP) AS CRTN_DTTM,

    -- UPDT_DTTM TIMESTAMP
    CAST(TS_MAJ_PATIENT AS TIMESTAMP) AS UPDT_DTTM,

    -- BIRT_DT DATE
    CAST(DT_NAISS AS DATE) AS BIRT_DT,

    -- BIRT_CITY varchar(100)
    CAST(VILLE_NAISS AS VARCHAR(100)) AS BIRT_CITY,

    -- BIRT_CNTR varchar(100)
    CAST(PAYS_NAISS AS VARCHAR(100)) AS BIRT_CNTR,

    -- SOCL_NUM varchar(15)
    CAST(NUM_SECU AS VARCHAR(15)) AS SOCL_NUM,

    -- variable temporaire de ID_PATIENT
    CAST(ID_PATIENT AS INTEGER) AS ID_PATIENT_TMP

FROM {{ source('stg', 'PATIENT') }}

WHERE
    AND NOM_PATIENT IS NOT NULL
    AND TRIM(NOM_PATIENT) != ''
    AND PRENOM_PATIENT IS NOT NULL
    AND TRIM(PRENOM_PATIENT) != ''
    AND TS_CREATION_PATIENT IS NOT NULL
    AND TRIM(TS_CREATION_PATIENT) != ''
    AND TS_MAJ_PATIENT IS NOT NULL
    AND TRIM(TS_MAJ_PATIENT) != ''
    AND ID_PATIENT IS NOT NULL
    AND TRIM(ID_PATIENT) != ''
