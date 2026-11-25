-- =====================================================================================
-- Table des ventes : une ligne par vente, toutes les ventes, avec leurs étiquettes.
-- Grain : 1 ligne = 1 vente (id_mutation). 117 635 lignes attendues.
-- Aucune vente n'est retirée ici : les exclusions (règles R1 à R5, voir D-002)
-- sont appliquées dans 03_ventes_analyse.sql, ce qui permet de construire l'entonnoir.
-- Dépend de : dvf_brut (00), logements_par_vente (01).
-- =====================================================================================

CREATE OR REPLACE VIEW ventes AS
WITH ventes_base AS (
    -- une ligne par vente : prix, date, commune, nature retenue (règle de priorité D-001)
    SELECT id_mutation,
           MIN(date_mutation)   AS date_vente,
           MAX(valeur_fonciere) AS prix,          -- prix répété sur chaque ligne : MAX, jamais SUM
           MIN(code_commune)    AS code_commune,
           MIN(nom_commune)     AS nom_commune,
           CASE
               WHEN MAX(CASE WHEN nature_mutation = 'Vente en l''état futur d''achèvement' THEN 1 ELSE 0 END) = 1
                   THEN 'Vente en l''état futur d''achèvement'
               WHEN MAX(CASE WHEN nature_mutation = 'Vente' THEN 1 ELSE 0 END) = 1
                   THEN 'Vente'
               WHEN MAX(CASE WHEN nature_mutation = 'Vente terrain à bâtir' THEN 1 ELSE 0 END) = 1
                   THEN 'Vente terrain à bâtir'
               ELSE MIN(nature_mutation)
           END AS nature_retenue,
           MAX(CASE WHEN nature_mutation IN ('Echange', 'Adjudication', 'Expropriation') THEN 1 ELSE 0 END)
               AS a_nature_hors_marche
    FROM dvf_brut
    GROUP BY id_mutation
),
ventes_logements AS (
    -- LEFT JOIN : les 15 119 ventes sans local (terrains nus, terres agricoles) sont conservées.
    -- Un INNER JOIN les ferait disparaître sans message.
    SELECT v.*,
           COALESCE(l.nb_maisons, 0)      AS nb_maisons,
           COALESCE(l.nb_appartements, 0) AS nb_appartements,
           COALESCE(l.a_dependance, 0)    AS a_dependance,
           l.surface_habitable            -- NULL = aucun local ; 0 = locaux sans logement
    FROM ventes_base AS v
    LEFT JOIN logements_par_vente AS l
           ON v.id_mutation = l.id_mutation
)
SELECT *,
       EXTRACT(YEAR FROM date_vente) AS annee,
       CASE
           WHEN EXTRACT(YEAR FROM date_vente) IN (2021, 2022) THEN 'avant hausse des taux'
           WHEN EXTRACT(YEAR FROM date_vente) = 2023          THEN 'transition'
           ELSE 'après hausse des taux'
       END AS periode,                                                -- voir D-004
       ROUND(prix / NULLIF(surface_habitable, 0), 0) AS prix_m2      -- NULLIF : pas de division par zéro
FROM ventes_logements;
