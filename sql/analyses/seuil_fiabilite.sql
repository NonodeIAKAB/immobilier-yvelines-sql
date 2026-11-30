-- =====================================================================================
-- Justification du seuil de 30 ventes par période pour les médianes communales (D-010).
-- Variation du prix au m² médian (ancien, avant / après) de chaque couple commune x type,
-- SANS seuil, regroupée selon le nombre de ventes de la période la moins fournie.
-- Résultat : la largeur P10-P90 passe de 45,6 points (moins de 10 ventes)
--            à 9,5 points (50 ventes et plus).
-- =====================================================================================

WITH par_commune AS (
    -- Grain : 1 ligne = 1 commune x 1 type de bien, ancien uniquement, sans seuil
    SELECT code_commune,
           type_bien,
           LEAST(COUNT(*) FILTER (WHERE periode = 'avant hausse des taux'),
                 COUNT(*) FILTER (WHERE periode = 'après hausse des taux'))   AS nb_ventes_min,
           MEDIAN(prix_m2) FILTER (WHERE periode = 'avant hausse des taux')   AS prix_avant,
           MEDIAN(prix_m2) FILTER (WHERE periode = 'après hausse des taux')   AS prix_apres
    FROM ventes_motif
    WHERE motif = 'retenue'
      AND etat = 'Ancien'
    GROUP BY code_commune, type_bien
    -- au moins une vente dans chaque période, sinon la variation est incalculable
    HAVING LEAST(COUNT(*) FILTER (WHERE periode = 'avant hausse des taux'),
                 COUNT(*) FILTER (WHERE periode = 'après hausse des taux')) >= 1
),
avec_tranche AS (
    -- Grain : inchangé ; ajoute la tranche de taille et la variation
    SELECT CASE
               WHEN nb_ventes_min < 10 THEN '1. moins de 10'
               WHEN nb_ventes_min < 30 THEN '2. 10 à 29'
               WHEN nb_ventes_min < 50 THEN '3. 30 à 49'
               ELSE                         '4. 50 et plus'
           END                                   AS tranche,
           100.0 * prix_apres / prix_avant - 100 AS variation_pct
    FROM par_commune
)
-- Grain : 1 ligne par tranche (nb_lignes = couples commune x type de bien)
SELECT tranche,
       COUNT(*)                                                              AS nb_lignes,
       ROUND(MIN(variation_pct), 1)                                          AS variation_min,
       ROUND(PERCENTILE_CONT(0.1) WITHIN GROUP (ORDER BY variation_pct), 1)  AS p10,
       ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY variation_pct), 1)  AS p90,
       ROUND(MAX(variation_pct), 1)                                          AS variation_max
FROM avec_tranche
GROUP BY tranche
ORDER BY tranche;
