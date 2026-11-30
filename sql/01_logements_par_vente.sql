-- =====================================================================================
-- Logements et surface habitable de chaque vente.
-- Grain : 1 ligne = 1 vente qui comporte au moins un local.
-- Les locaux sont d'abord dédoublonnés : chaque local est répété autant de fois
-- que la parcelle compte de natures de sol (voir D-003).
-- Contrôle : vente 2023-1063102 → 1 maison, 0 appartement, a_dependance = 1, 55 m².
-- Dépend de : dvf_brut (00).
-- =====================================================================================

CREATE OR REPLACE VIEW logements_par_vente AS
WITH locaux AS (
    -- un local = une combinaison unique (vente, parcelle, type, surface, pièces, lot)
    SELECT DISTINCT id_mutation,
                    id_parcelle,
                    type_local,
                    surface_reelle_bati,
                    nombre_pieces_principales,
                    lot1_numero
    FROM dvf_brut
    WHERE type_local IS NOT NULL
)
SELECT id_mutation,
       SUM(CASE WHEN type_local = 'Maison'      THEN 1 ELSE 0 END) AS nb_maisons,
       SUM(CASE WHEN type_local = 'Appartement' THEN 1 ELSE 0 END) AS nb_appartements,
       MAX(CASE WHEN type_local = 'Dépendance'  THEN 1 ELSE 0 END) AS a_dependance,   -- présence, pas nombre (D-003)
       SUM(CASE WHEN type_local IN ('Maison', 'Appartement')
                THEN surface_reelle_bati ELSE 0 END)               AS surface_habitable
FROM locaux
GROUP BY id_mutation;
