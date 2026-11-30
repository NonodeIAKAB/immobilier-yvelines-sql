-- Évolution annuelle du prix médian au m², par type de bien et par état (neuf / ancien).
-- Périmètre : ventes retenues uniquement (motif = 'retenue', voir D-002 et D-006).
-- Neuf et ancien ne sont jamais mélangés (voir D-008).
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Résultat : 20 lignes (2 types de bien x 2 états x 5 années, 2021 à 2025).
-- Contrôle : la somme de nb_ventes doit valoir le nombre de ventes retenues (87 521).
-- Fiabilité : mêmes seuils que D-009 et D-010 (moins de 30 ventes : insuffisante, 30 à 49 : faible).
--   Les maisons neuves (4 à 46 ventes par an) ne sont pas interprétables année par année.
-- Écriture en SQL standard (pas d'alias latéral propre à DuckDB) : un étage par calcul.

WITH medianes AS (
    -- Grain : 1 ligne = 1 type de bien x 1 état x 1 année
    SELECT type_bien,
           etat,
           annee,
           COUNT(*)                                                    AS nb_ventes,
           ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2)) AS prix_m2_median
    FROM ventes_motif
    WHERE motif = 'retenue'
    GROUP BY type_bien, etat, annee
),
avec_annee_prec AS (
    -- Grain : inchangé ; chaque ligne récupère la médiane de l'année précédente de la même série
    -- (PARTITION BY type_bien, etat : on ne compare jamais une maison à un appartement,
    --  ni le neuf à l'ancien)
    SELECT type_bien,
           etat,
           annee,
           nb_ventes,
           prix_m2_median,
           LAG(prix_m2_median) OVER (PARTITION BY type_bien, etat ORDER BY annee) AS prix_m2_annee_prec
    FROM medianes
)
-- Grain : inchangé ; variation en % (NULL pour 2021 : pas d'année précédente) et alerte de fiabilité
SELECT type_bien,
       etat,
       annee,
       nb_ventes,
       prix_m2_median,
       prix_m2_annee_prec,
       ROUND((prix_m2_median / prix_m2_annee_prec - 1) * 100, 1) AS variation_pct,
       CASE
           WHEN nb_ventes < 30 THEN 'insuffisante'
           WHEN nb_ventes < 50 THEN 'faible'
           ELSE 'correcte'
       END                                                        AS fiabilite
FROM avec_annee_prec
ORDER BY type_bien, etat, annee;
