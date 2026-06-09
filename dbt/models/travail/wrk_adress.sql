-- wrk_adress.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.PATIENT
--
-- Source    : STG.PUBLIC.PATIENT (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_adress (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    -- STRT_NUM VARCHAR(10)
    CAST(NUM_VOIE AS VARCHAR(10)) AS STRT_NUM,

    -- STRT_DSC VARCHAR(250)
    CAST(DSC_VOIE AS VARCHAR(250)) AS STRT_DSC,

    -- COMP_STRT VARCHAR(250)
    CAST(CMPL_VOIE AS VARCHAR(250)) AS COMP_STRT,

    -- POST_CD VARCHAR(10)
    CAST(CD_POSTAL AS VARCHAR(10)) AS POST_CD,

    -- CITY_NAME VARCHAR(100)
    CAST(VILLE AS VARCHAR(100)) AS CITY_NAME,

    -- CNTR_NAME VARCHAR(100)
    CAST(PAYS AS VARCHAR(100)) AS CNTR_NAME,

    -- STRT_VALD_DTTM TIMESTAMP
    CAST(TS_CREATION_PATIENT AS TIMESTAMP) AS STRT_VALD_DTTM,

    -- END_VALD_DTTM TIMESTAMP
    CAST(TS_MAJ_PATIENT AS TIMESTAMP) AS END_VALD_DTTM,

    -- variable temporaire de ID_PATIENT
    CAST(ID_PATIENT AS INTEGER) AS ID_PATIENT_TMP

FROM {{ source('stg', 'PATIENT') }}

WHERE
    NUM_VOIE IS NOT NULL
    AND TRIM(NUM_VOIE) != ''
    AND DSC_VOIE IS NOT NULL
    AND TRIM(DSC_VOIE) != ''
    AND CD_POSTAL IS NOT NULL
    AND TRIM(CD_POSTAL) != ''
    AND TS_CREATION_PATIENT IS NOT NULL
    AND TRIM(TS_CREATION_PATIENT) != ''
    AND TS_MAJ_PATIENT IS NOT NULL
    AND TRIM(TS_MAJ_PATIENT) != ''
    AND ID_PATIENT IS NOT NULL
    AND TRIM(ID_PATIENT) != ''