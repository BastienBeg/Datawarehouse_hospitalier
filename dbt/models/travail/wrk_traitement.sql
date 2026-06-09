-- wrk_traitement.sql : Couche WRK : Nettoyage et typage depuis STG.TRAITEMENT
--
-- Source    : STG.PUBLIC.TRAITEMENT (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_traitement (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT

    -- Code du médicament (déjà VARCHAR, on trim les espaces)
    TRIM(CD_MEDICAMENT) AS CD_MEDICAMENT,
    
    -- Catégorie de médicament (déjà VARCHAR, on trim les espaces)
    TRIM(CATG_MEDICAMENT) AS CATG_MEDICAMENT,
    
    -- Marque du fabricant du médicament (déjà VARCHAR, on trim les espaces)
    TRIM(MARQUE_FABRI) AS MARQUE_FABRI,

    -- Identifiant du traitement (conversion en int)
    CAST(ID_TRAITEMENT AS INTEGER) AS TRET_ID,

    -- Quantité du médicament (conversion en smallint)
    CAST(QTE_MEDICAMENT AS SMALLINT) AS MEDC_QTY,
    
    -- Description de la posologie (déjà VARCHAR, on trim les espaces)
    TRIM(DSC_POSOLOGIE) AS DOSG_DSC,

    -- Identifiant de la consultation (déjà VARCHAR, on trim les espaces)
    CAST(ID_CONSULT AS INTEGER) AS CONS_ID,

    -- Date heure de création du traitment (On converti en timestamp)
    CAST(TS_CREATION_TRAITEMENT AS TIMESTAMP) AS TRET_CRTN_DTTM,
    
FROM {{ source('stg', 'TRAITEMENT') }}

WHERE
    ID_TRAITEMENT IS NOT NULL
    AND TRIM(ID_TRAITEMENT) != ''
    -- Toutes les colonnes sont obligatoires (sauf MEDC_QTY):
    -- on élimine les lignes où DSC_POSOLOGIE, ID_CONSULT ou TS_CREATION_TRAITEMENT sont nulles/vides
    AND DSC_POSOLOGIE IS NOT NULL
    AND TRIM(DSC_POSOLOGIE) != ''
    AND ID_CONSULT IS NOT NULL
    AND TRIM(ID_CONSULT) != ''
    AND TS_CREATION_TRAITEMENT IS NOT NULL
    AND TRIM(TS_CREATION_TRAITEMENT) != ''