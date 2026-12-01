-- =====================================================================================
-- Variation du prix au m² selon le niveau de prix de la commune avant la hausse des taux.
-- Question : les communes les plus chères ont-elles plus baissé que les autres ?
--
-- Méthode :
--   1. Prix médian au m² avant / après et variation, par commune (même calcul que
--      classement_communes.sql : seuil de 30 ventes par période, D-010).
--   2. NTILE(4) répartit les communes de chaque type de bien en 4 groupes de taille égale
--      selon leur prix avant (quartile 1 = le quart le moins cher, 4 = le plus cher).
--   3. Variation médiane des communes de chaque quartile.
--
-- Périmètre : ventes retenues (D-002), ancien uniquement. Le neuf ne compte que
--   5 communes : impossible de le découper en quartiles (D-008, D-012).
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Grain du résultat : 1 ligne = 1 type de bien x 1 état x 1 quartile de prix (8 lignes).
-- Contrôle : 16 communes par quartile pour les appartements (64 au total),
--   29 / 29 / 29 / 28 pour les maisons (115 : NTILE répartit le reste sur les premiers groupes).
--
-- Résultat (variation médiane, quartile 1 → 4) :
--   appartements anciens : − 3,7 / − 3,7 / − 4,6 / − 6,3 %
--   maisons anciennes    : − 5,4 / − 4,3 / − 6,4 / − 7,6 %
--   Le quart le plus cher baisse nettement plus, mais la pente n'est pas régulière (D-012).
-- Limite : chaque commune compte pour une voix, quel que soit son nombre de ventes.
-- =====================================================================================

WITH medianes AS (
	-- Grain : 1 ligne = 1 commune x 1 type de bien x 1 état
    SELECT code_commune,
			nom_commune,
			type_bien,
			etat,
            COUNT(*) FILTER(WHERE periode = 'avant hausse des taux') AS nb_ventes_avant,
			COUNT(*) FILTER(WHERE periode = 'après hausse des taux') AS nb_ventes_apres,
            ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY prix_m2) FILTER(WHERE periode = 'avant hausse des taux')) AS prix_m2_avant,
			ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY prix_m2) FILTER(WHERE periode = 'après hausse des taux')) AS prix_m2_apres,
			ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY surface_habitable) FILTER(WHERE periode = 'avant hausse des taux')) AS surface_habitable_avant,
			ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY surface_habitable) FILTER(WHERE periode = 'après hausse des taux')) AS surface_habitable_apres,
			LEAST(COUNT(*) FILTER (WHERE periode = 'avant hausse des taux'),
                 COUNT(*) FILTER (WHERE periode = 'après hausse des taux'))      AS nb_ventes_min
    FROM ventes_motif
    WHERE motif = 'retenue'
    GROUP BY code_commune, nom_commune, type_bien,etat
	HAVING LEAST(COUNT(*) FILTER (WHERE periode = 'avant hausse des taux'),
                 COUNT(*) FILTER (WHERE periode = 'après hausse des taux'))>=30
),
variations AS (
     -- Grain : inchangé ; ajoute la variation du prix au m²
    SELECT code_commune,
			nom_commune,
			type_bien,
			etat,
			nb_ventes_avant,
			nb_ventes_apres,
			prix_m2_avant,
			prix_m2_apres,
			surface_habitable_avant,
			surface_habitable_apres,
			nb_ventes_min,
           ROUND((prix_m2_apres/prix_m2_avant-1)*100,1) AS variation_pct,
		   ROUND((surface_habitable_apres/surface_habitable_avant-1)*100,1) AS variation_surface_pct,
		   CASE
			WHEN nb_ventes_min <50 THEN 'faible'
			ELSE 'correcte'
			END AS fiabilite
		   
    FROM medianes
),
avec_quartile AS(
    -- Grain : inchangé ; ajoute le quartile de prix avant (NTILE, par type de bien et état)
	SELECT code_commune,
			nom_commune,
			type_bien,
			etat,
			nb_ventes_avant,
			nb_ventes_apres,
			prix_m2_avant,
			prix_m2_apres,
			surface_habitable_avant,
			surface_habitable_apres,
			nb_ventes_min,
			variation_pct,
			variation_surface_pct,
			fiabilite,
			NTILE(4) OVER (PARTITION BY type_bien, etat ORDER BY prix_m2_avant) AS quartile_prix
    FROM variations
)
-- Grain : 1 ligne = 1 type de bien x 1 état x 1 quartile (GROUP BY : on résume les communes)
SELECT type_bien,
       etat,
       quartile_prix,
       COUNT(*)                                                         AS nb_communes,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2_avant))         AS prix_m2_avant_median,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY variation_pct), 1)      AS variation_median
FROM avec_quartile
WHERE etat = 'Ancien'
GROUP BY type_bien, etat,quartile_prix
ORDER BY type_bien, quartile_prix;
