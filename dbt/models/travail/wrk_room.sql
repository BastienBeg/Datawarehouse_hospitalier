-- wrk_room.sql : Couche WRK : Nettoyage et typage depuis STG.CHAMBRE
--
-- Source    : STG.PUBLIC.CHAMBRE (VARCHAR pour toutes les colonnes)
-- Cible     : WRK.PUBLIC.wrk_room (table recréée à chaque run)
-- Règles    :
--   - Tous les champs VARCHAR sont castés vers leur type cible (INTEGER, DATE...)
--   - On filtre les lignes où NO_CHAMBRE est NULL (pas de PK = inutilisable)
--   - PRIX_JOUR : cast en SMALLINT (montant entier en euros/jour)
--   - DT_CREATION : cast en DATE (format attendu : YYYY-MM-DD)
--
-- Matérialisation (définie dans dbt_project.yml) : TABLE
--   -> Cette table est supprimée et recrée à chaque dbt run

SELECT
    -- PK : numéro de chambre, cast VARCHAR -> INTEGER
    CAST(NO_CHAMBRE   AS INTEGER)     AS ROOM_NUM,

    -- Nom de la chambre (déjà VARCHAR, on trim les espaces)
    TRIM(NOM_CHAMBRE)                 AS ROOM_NAME,

    -- Numéro d'étage, cast VARCHAR -> BYTEINT (petit entier : -128 à 127)
    CAST(NO_ETAGE     AS BYTEINT)     AS FLOR_NUM,

    -- Nom du bâtiment
    TRIM(NOM_BATIMENT)                AS BULD_NAME,

    -- Type de chambre (peut être NULL)
    NULLIF(TRIM(TYPE_CHAMBRE), '')    AS ROOM_TYP,

    -- Prix par jour, cast VARCHAR -> SMALLINT
    CAST(PRIX_JOUR    AS SMALLINT)    AS ROOM_DAY_RATE,

    -- Date de création, cast VARCHAR -> DATE
    CAST(DT_CREATION  AS DATE)        AS CRTN_DT

FROM {{ source('stg', 'CHAMBRE') }}

WHERE
    -- On élimine les lignes sans numéro de chambre (PK manquante)
    NO_CHAMBRE IS NOT NULL
    AND TRIM(NO_CHAMBRE) != ''
    -- Toutes les colonnes sont obligatoires sauf TYPE_CHAMBRE :
    -- on élimine les lignes où NO_ETAGE, NOM_CHAMBRE, NOM_BATIMENT, PRIX_JOUR ou DT_CREATION sont nulles/vides
    AND NO_ETAGE IS NOT NULL
    AND TRIM(NO_ETAGE) != ''
    AND NOM_CHAMBRE IS NOT NULL
    AND TRIM(NOM_CHAMBRE) != ''
    AND NOM_BATIMENT IS NOT NULL
    AND TRIM(NOM_BATIMENT) != ''
    AND PRIX_JOUR IS NOT NULL
    AND TRIM(PRIX_JOUR) != ''
    AND DT_CREATION IS NOT NULL
    AND TRIM(DT_CREATION) != ''
