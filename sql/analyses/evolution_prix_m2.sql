-- Évolution annuelle du prix médian au m², par type de bien.
-- Périmètre : ventes retenues uniquement (motif = 'retenue', voir D-002 et D-006).
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Résultat : 10 lignes (2 types de bien x 5 années, 2021 à 2025).
-- Contrôle : la somme de nb_ventes doit valoir le nombre de ventes retenues (87 521).
-- Écriture en SQL standard (pas d'alias latéral propre à DuckDB) : un étage par calcul.

WITH medianes AS (
    -- Étage 1 : une médiane par type de bien et par année
    SELECT type_bien,
           annee,
           COUNT(*)                                                   AS nb_ventes,
           ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2)) AS prix_m2_median
    FROM ventes_motif
    WHERE motif = 'retenue'
    GROUP BY type_bien, annee
),
avec_annee_prec AS (
    -- Étage 2 : chaque ligne récupère la médiane de l'année précédente, du même type de bien
    -- (PARTITION BY type_bien : on ne compare jamais une maison à un appartement)
    SELECT type_bien,
           annee,
           nb_ventes,
           prix_m2_median,
           LAG(prix_m2_median) OVER (PARTITION BY type_bien ORDER BY annee) AS prix_m2_annee_prec
    FROM medianes
)
-- Étage 3 : variation en %, NULL pour 2021 (pas d'année précédente)
SELECT type_bien,
       annee,
       nb_ventes,
       prix_m2_median,
       prix_m2_annee_prec,
       ROUND((prix_m2_median / prix_m2_annee_prec - 1) * 100, 1) AS variation_pct
FROM avec_annee_prec
ORDER BY type_bien, annee;
