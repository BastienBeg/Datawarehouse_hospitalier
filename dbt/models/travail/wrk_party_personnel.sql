-- wrk_party_personnel.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.PERSONNEL
--
-- Source    : STG.PUBLIC.PERSONNEL (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_party_personnel (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

{{ macro_surrogate_key(this.name)}}

SELECT
    --PK: PART_ID integer
    {{macro_surrogate_key("PART_ID", ["ID_PERSONNEL", "FONCTION_PERSONNEL"], "R_PART" )}} AS PART_ID,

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