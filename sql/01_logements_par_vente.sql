-- Une ligne par vente : nombre de logements, présence de dépendances, surface habitable.
-- Grain : 1 ligne = 1 vente (id_mutation).
-- Piège corrigé : chaque local est répété autant de fois que la parcelle a de natures de sol
-- (voir D-003). On dédoublonne les locaux avant de compter et d'additionner.

CREATE OR REPLACE VIEW logements_par_vente AS
WITH locaux AS (
    -- une ligne par local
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
       MAX(CASE WHEN type_local = 'Dépendance'  THEN 1 ELSE 0 END) AS a_dependance,
       SUM(CASE WHEN type_local IN ('Maison', 'Appartement') THEN surface_reelle_bati ELSE 0 END) AS surface_habitable
FROM locaux
GROUP BY id_mutation;