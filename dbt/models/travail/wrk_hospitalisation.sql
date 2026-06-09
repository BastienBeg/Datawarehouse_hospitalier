-- wrk_hospitalisation.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.hospitalisation
--
-- Source    : STG.PUBLIC.hospitalisation (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_hospitalisation (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    --PK: HOSP_ID integer
    CAST(ID_HOSPI AS INTEGER) AS HOSP_ID,

    --FK: CONS_ID integer
    CAST(ID_CONSULT_hospi AS INTEGER) AS CONS_ID,

    --FK: ROOM_NUM smallint
    CAST(NO_CHAMBRE_hospi AS SMALLINT) AS ROOM_NUM,

    -- HOSP_STRT_DTTM TIMESTAMP
    CAST(TS_DEBUT_HOSPI AS TIMESTAMP) AS HOSP_STRT_DTTM,

    -- HOSP_END_DTTM TIMESTAMP
    CAST(TS_FIN_HOSPI AS TIMESTAMP) AS HOSP_END_DTTM,

    -- HOSP_FINL_RATE integer
    CAST(COUT_HOSPI AS INTEGER) AS HOSP_FINL_RATE,

    --FK: STFF_ID integer
    CAST(ID_PERSONNEL_RESP AS INTEGER) AS STFF_ID,

FROM {{ source('stg', 'HOSPITALISATION') }}

WHERE
    ID_HOSPI IS NOT NULL
    AND TRIM(ID_HOSPI) != ''
    AND ID_CONSULT_hospi IS NOT NULL
    AND TRIM(ID_CONSULT_hospi) != ''
    AND NO_CHAMBRE_hospi IS NOT NULL
    AND TRIM(NO_CHAMBRE_hospi) != ''
    AND TS_DEBUT_HOSPI IS NOT NULL
    AND TRIM(TS_DEBUT_HOSPI) != ''
    AND TS_FIN_HOSPI IS NOT NULL
    AND TRIM(TS_FIN_HOSPI) != ''
    AND COUT_HOSPI IS NOT NULL
    AND TRIM(COUT_HOSPI) != ''
    AND ID_PERSONNEL_RESP IS NOT NULL
    AND TRIM(ID_PERSONNEL_RESP) != ''