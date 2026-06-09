-- wrk_consultation.sql : Couche WRK : Nettoyage et typage depuis STG.CONSULTATION
--
-- Source    : STG.PUBLIC.CONSULTATION (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_consultation (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    
    -- Identifiant de la consultation (conversion en int)
    CAST(ID_CONSULT AS INTEGER) AS CONS_ID,
    
    -- Identifiant du patient (conversion en int)
    CAST(ID_PATIENT AS INTEGER) AS ID_PATIENT,
    
    -- Identifiant du personnel (conversion en int)
    CAST(ID_PERSONNEL AS INTEGER) AS ID_PERSONNEL,

    -- Date heure de début de la consultation (On converti en timestamp)
    CAST(TS_DEBUT_CONSULT AS TIMESTAMP) AS CONS_STRT_DTTM,
    
    -- Date heure de fin de la consultation (On converti en timestamp)
    CAST(TS_FIN_CONSULT AS TIMESTAMP) AS CONS_END_DTTM,

    -- Poids du patient (conversion en int)
    CAST(POIDS_PATIENT AS INTEGER) AS PATN_WEGH,
    
    -- Température du patient (conversion en int)
    CAST(TEMP_PATIENT AS INTEGER) AS PATN_TEMP,

    -- Unité de température (déjà VARCHAR, on trim les espaces)
    TRIM(UNIT_TEMP) AS TEMP_UNIT,

    -- Tension du patient (conversion en int)
    CAST(TENSION_PATIENT AS INTEGER) AS BLD_PRSS,
    
    -- Description de la pathologie (déjà VARCHAR, on trim les espaces)
    TRIM(DSC_PATHO) AS PATH_DSC,

    -- Positif au diabète ? (Si 'True' on met 1 sinon 0)
    {% if INDIC_DIABETE == "True" %}
    CAST(1 AS INTEGER) AS DIBT_IND,
    {% else %}
    CAST(0 AS INTEGER) AS DIBT_IND,
    {% endif %}

    -- Tension du patient (conversion en int)
    CAST(ID_TRAITEMENT AS INTEGER) AS TRET_ID,

    -- Consultation entrainant une hospitalisation ? (Si 'True' on met 1 sinon 0)
    {% if INDIC_HOSPI == "True" %}
    CAST(1 AS INTEGER) AS HOSP_IND,
    {% else %}
    CAST(0 AS INTEGER) AS HOSP_IND,
    {% endif %}

FROM {{ source('stg', 'CONSULTATION') }}

WHERE
    ID_CONSULT IS NOT NULL
    AND TRIM(ID_CONSULT) != ''
    -- POIDS_PATIENT, TS_FIN_CONSULT, TS_DEBUT_CONSULT sont obligatoires:
    -- on élimine les lignes où POIDS_PATIENT, TS_FIN_CONSULT, TS_DEBUT_CONSULT sont nulles/vides
    AND POIDS_PATIENT IS NOT NULL
    AND TRIM(POIDS_PATIENT) != ''
    AND TS_FIN_CONSULT IS NOT NULL
    AND TRIM(TS_FIN_CONSULT) != ''
    AND TS_DEBUT_CONSULT IS NOT NULL
    AND TRIM(TS_DEBUT_CONSULT) != ''