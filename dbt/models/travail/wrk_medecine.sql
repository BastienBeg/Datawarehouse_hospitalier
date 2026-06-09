-- wrk_medecine.sql : Couche WRK : Nettoyage et typage depuis STG.MEDICAMENT
--
-- Source    : STG.PUBLIC.MEDICAMENT (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_medecine (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--   - On filtre les lignes où MEDC_ID est NULL (pas de PK = inutilisable)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    -- PK : Identifiant du médicament, cast VARCHAR -> INTEGER

    MD5_NUMBER_LOWER64(concat(coalesce(CD_MEDICAMENT, 'this_used_to_be_null'), coalesce(CATG_MEDICAMENT, 'this_used_to_be_null'), coalesce(MARQUE_FABRI, 'this_used_to_be_null'))) AS MEDC_ID,
    
    -- Code du médicament (déjà VARCHAR, on trim les espaces)
    TRIM(CD_MEDICAMENT) AS MEDC_CD,

    -- Nom du médicament (déjà VARCHAR, on trim les espaces)
    TRIM(NOM_MEDICAMENT) AS MEDC_NAME,

    -- Conditionnement du médicament (déjà VARCHAR, on trim les espaces)
    TRIM(CONDIT_MEDICAMENT) AS MEDC_COND,

    -- Catégorie de médicament (déjà VARCHAR, on trim les espaces)
    TRIM(CATG_MEDICAMENT) AS MEDC_CATG,
    
    -- Marque du fabricant du médicament (déjà VARCHAR, on trim les espaces)
    TRIM(MARQUE_FABRI) AS MANF_BRND

FROM {{ source('stg', 'MEDICAMENT') }}

WHERE
    -- On élimine les lignes sans numéro de chambre (PK manquante)
    MEDC_ID IS NOT NULL
    AND TRIM(MEDC_ID) != ''
    -- Toutes les colonnes sont obligatoires:
    -- on élimine les lignes où CD_MEDICAMENT, NOM_MEDICAMENT, CONDIT_MEDICAMENT, CATG_MEDICAMENT ou MARQUE_FABRI sont nulles/vides
    AND CD_MEDICAMENT IS NOT NULL
    AND TRIM(CD_MEDICAMENT) != ''
    AND NOM_MEDICAMENT IS NOT NULL
    AND TRIM(NOM_MEDICAMENT) != ''
    AND CONDIT_MEDICAMENT IS NOT NULL
    AND TRIM(CONDIT_MEDICAMENT) != ''
    AND CATG_MEDICAMENT IS NOT NULL
    AND TRIM(CATG_MEDICAMENT) != ''
    AND MARQUE_FABRI IS NOT NULL
    AND TRIM(MARQUE_FABRI) != ''