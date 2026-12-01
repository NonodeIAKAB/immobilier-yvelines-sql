-- =====================================================================================
-- Classement des communes selon l'évolution du prix médian au m², avant / après la hausse
-- des taux, par type de bien et par état (neuf / ancien).
-- Question : quelles communes ont le mieux tenu leur valeur, et lesquelles ont le plus baissé ?
--
-- Périmètre : ventes retenues uniquement (motif = 'retenue', voir D-002).
--   Périodes comparées : 2021-2022 (avant) et 2024-2025 (après) ; 2023 exclue (D-004).
--   Neuf et ancien ne sont jamais mélangés ni classés ensemble (D-008).
--   Au moins 30 ventes dans CHAQUE période, sinon la ligne est écartée (D-010).
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Grain du résultat : 1 ligne = 1 commune x 1 type de bien x 1 état.
--
-- Colonnes d'alerte (voir D-009) :
--   fiabilite      : 'faible' si la période la moins fournie compte moins de 50 ventes.
--   alerte_surface : vrai si la surface médiane des biens vendus varie de plus de 10 %,
--                    à la hausse ou à la baisse : la variation du prix au m² est alors
--                    en partie un effet de taille (une petite maison coûte plus cher au m²).
-- Classements, calculés séparément pour chaque type de bien et chaque état :
--   rang_maintien  : 1 = meilleur maintien de valeur (variation la plus haute).
--   rang_baisse    : 1 = plus forte baisse (variation la plus basse).
-- RANK() : deux communes à égalité ont le même rang, et le rang suivant est sauté.
-- =====================================================================================
WITH medianes AS (
    -- Grain : 1 ligne = 1 commune x 1 type de bien x 1 état
    -- Calcule, pour chaque période, le nombre de ventes, la médiane du prix au m²
    -- et la médiane de la surface ; ne garde que les groupes d'au moins 30 ventes par période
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
    -- Grain : inchangé (pas de GROUP BY)
    -- Ajoute la variation du prix au m², la variation de la surface et la fiabilité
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
)
-- Grain : inchangé
-- Ajoute l'alerte de surface et les deux classements (PARTITION BY type_bien, etat)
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
            CASE
    WHEN ABS(variation_surface_pct) > 10 THEN TRUE
    ELSE FALSE
END AS alerte_surface,
        RANK() OVER (PARTITION BY type_bien,etat ORDER BY variation_pct DESC) AS rang_maintien,
        RANK() OVER (PARTITION BY type_bien,etat ORDER BY variation_pct ASC) AS rang_baisse
FROM variations
ORDER BY type_bien, etat, rang_maintien;
