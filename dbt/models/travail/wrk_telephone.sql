-- wrk_telephone.sql : Couche WRK : Nettoyage et typage depuis STG.PATIENT
--
-- Source    : STG.PUBLIC.PATIENT (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_telephone (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    
    -- Indentifiant du patient (On converti en integer)
    CAST(ID_PATIENT AS INTEGER) AS ID_PATIENT,
    
    -- Indicatif du pays (déjà VARCHAR, on trim les espaces)
    TRIM(IND_PAYS_NUM_TELP) AS CNTR_IND,

    -- Numéro de téléphone de l'individu (déjà VARCHAR, on trim les espaces)
    TRIM(NUM_TELEPHONE) AS TELP_NUM,

    -- Date heure de début de validité (On converti en timestamp)
    CAST(TS_CREATION_PATIENT AS TIMESTAMP) AS STRT_VALD_DTTM,

    -- Date heure de fin de validité (On converti en timestamp)
    CAST(TS_MAJ_PATIENT AS TIMESTAMP) AS END_VALD_DTTM,
    
FROM {{ source('stg', 'PATIENT') }}

WHERE
    ID_PATIENT IS NOT NULL
    AND TRIM(ID_PATIENT) != ''
    -- Toutes les colonnes sont obligatoires (sauf IND_PAYS_NUM_TELP):
    -- on élimine les lignes où NUM_TELEPHONE, TS_CREATION_PATIENT ou TS_MAJ_PATIENT sont nulles/vides
    AND NUM_TELEPHONE IS NOT NULL
    AND TRIM(NUM_TELEPHONE) != ''
    AND TS_CREATION_PATIENT IS NOT NULL
    AND TRIM(TS_CREATION_PATIENT) != ''
    AND TS_MAJ_PATIENT IS NOT NULL
    AND TRIM(TS_MAJ_PATIENT) != ''