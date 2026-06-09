-- wrk_staff.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.PERSONNEL
--
-- Source    : STG.PUBLIC.PERSONNEL (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_staff (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    --WORK_STRT_DTTM TIMESTAMP
    CAST(TS_DEBUT_ACTIVITE AS TIMESTAMP) AS WORK_STRT_DTTM,

    --WORK_END_DTTM TIMESTAMP
    CAST(TS_FIN_ACTIVITE AS TIMESTAMP) AS WORK_END_DTTM,

    -- WORK_END_RESN varchat(100)
    CAST(RAISON_FIN_ACTIVITE AS VARCHAR(100)) AS WORK_END_RESN,

     -- variable temporaire de ID_PERSONNEL
    CAST(ID_PERSONNEL AS INTEGER) AS ID_PERSONNEL_TMP,
    CAST(FONCTION_PERSONNEL AS VARCHAR(50)) AS FONCTION_PERSONNEL_TMP

FROM {{ source('stg', 'PERSONNEL') }}

WHERE
    TS_DEBUT_ACTIVITE IS NOT NULL
    AND TRIM(TS_DEBUT_ACTIVITE) != ''
    AND TS_FIN_ACTIVITE IS NOT NULL
    AND TRIM(ID_PERSONNEL) != ''
    AND FONCTION_PERSONNEL IS NOT NULL
    AND TRIM(FONCTION_PERSONNEL) != ''