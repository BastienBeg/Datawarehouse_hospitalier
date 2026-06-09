-- wrk_party_patient.sql : Couche WRK : Nettoyage et typage depuis STG.PUBLIC.PATIENT
--
-- Source    : STG.PUBLIC.PATIENT (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_party_patient (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--   - 
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

-- {{ macro_surrogate_key(this.name)}}

SELECT
    --PK: PART_ID integer
    {{macro_surrogate_key("PART_ID", ["ID_PATIENT", CAST('Patient' AS VARCHAR(50))], "R_PART" )}} AS PART_ID,

    --FK: SRC_ID integer
    CAST(ID_PATIENT AS INTEGER) AS SRC_ID,

    --SRC_TYPE varchar(50)
    CAST('Patient' AS VARCHAR(50)) AS SRC_TYPE,

FROM {{ source('stg', 'PATIENT') }}

WHERE
    -- On élimine les lignes sans ID_PATIENT (PK manquante)
    ID_PATIENT IS NOT NULL
    AND TRIM(ID_PATIENT) != ''