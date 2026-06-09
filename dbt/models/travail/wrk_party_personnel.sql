-- wrk_party_personnel.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.PERSONNEL
--
-- Source    : STG.PUBLIC.PERSONNEL (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_party_personnel (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    --PK: PART_ID integer
    MD5_NUMBER_LOWER64(concat(coalesce(FONCTION_PERSONNEL, 'this_used_to_be_null'), coalesce(ID_PERSONNEL, 'this_used_to_be_null'))) AS PART_ID,

    --FK: SRC_ID integer
    CAST(ID_PERSONNEL AS INTEGER) AS SRC_ID,

    --SRC_TYPE varchar(50)
    CAST(FONCTION_PERSONNEL AS VARCHAR(50)) AS SRC_TYPE,

FROM {{ source('stg', 'PERSONNEL') }}

WHERE
    -- On élimine les lignes sans ID_PERSONNEL (PK manquante)
    ID_PERSONNEL IS NOT NULL
    AND TRIM(ID_PERSONNEL) != ''
    AND FONCTION_PERSONNEL IS NOT NULL
    AND TRIM(FONCTION_PERSONNEL) != ''