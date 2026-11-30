-- =====================================================================================
-- Évolution annuelle du nombre de ventes, par type de bien et par état (neuf / ancien).
-- Périmètre : ventes retenues + ventes exclues par R4 ou R5 (prix inexploitable,
--   mais transaction réelle : voir D-008).
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Résultat : 20 lignes (2 types x 2 états x 5 années). Indice base 100 = 2021.
-- Contrôle : la somme de nb_ventes doit valoir 88 004.
-- Pas de colonne de fiabilité : un comptage est exact quel que soit son effectif,
--   contrairement à une médiane (D-010).
-- 100.0 placé AVANT la division : évite une division entière sur les autres moteurs SQL.
-- =====================================================================================

WITH volumes AS (
    -- Grain : 1 ligne = 1 type de bien x 1 état x 1 année
    SELECT type_bien,
           etat,
           annee,
           COUNT(*) AS nb_ventes
    FROM ventes_motif
    WHERE motif IN ('retenue', 'R4 prix au m² aberrant', 'R5 surface absente')
    GROUP BY type_bien, etat, annee
),
avec_annee_prec AS (
    -- Grain : inchangé ; ajoute le volume de l'année précédente et celui de 2021, dans la même série
    SELECT type_bien,
           etat,
           annee,
           nb_ventes,
           LAG(nb_ventes)         OVER (PARTITION BY type_bien, etat ORDER BY annee) AS nb_ventes_annee_prec,
           FIRST_VALUE(nb_ventes) OVER (PARTITION BY type_bien, etat ORDER BY annee) AS nb_ventes_2021
    FROM volumes
)
-- Grain : inchangé ; variation annuelle (NULL en 2021) et indice base 100
SELECT type_bien,
       etat,
       annee,
       nb_ventes,
       nb_ventes_annee_prec,
       nb_ventes_2021,
       ROUND(100.0 * nb_ventes / nb_ventes_annee_prec - 100, 1) AS variation_pct,
       ROUND(100.0 * nb_ventes / nb_ventes_2021, 1)             AS indice_base_100
FROM avec_annee_prec
ORDER BY type_bien, etat, annee;
