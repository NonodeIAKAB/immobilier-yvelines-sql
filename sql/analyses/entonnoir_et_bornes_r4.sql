-- =====================================================================================
-- Entonnoir des exclusions (R1 à R5) et validation des bornes de R4.
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Voir D-002 (règles), D-005 (ventes de plusieurs logements), D-006 (bornes de R4).
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 1. Entonnoir : nombre de ventes par motif.
--    Contrôle : le total vaut 117 635. R2 n'apparaît pas : il n'exclut aucune vente
--    (un GROUP BY ne crée pas de groupe vide).
--    Résultat (bornes 500 / 20 000) : R1 1 028, R3 28 603, R4 481, R5 2, retenue 87 521.
-- -------------------------------------------------------------------------------------
SELECT motif,
       COUNT(*) AS nb_ventes
FROM ventes_motif
GROUP BY motif
ORDER BY motif;


-- -------------------------------------------------------------------------------------
-- 2. Détail de R3 : pourquoi une vente n'a pas exactement un logement (voir D-005).
-- -------------------------------------------------------------------------------------
SELECT CASE
           WHEN surface_habitable IS NULL         THEN 'sans aucun local'
           WHEN nb_maisons + nb_appartements = 0  THEN 'locaux sans logement'
           WHEN nb_maisons + nb_appartements > 1  THEN 'plusieurs logements'
           ELSE 'à vérifier'
       END      AS sous_motif,
       COUNT(*) AS nb_ventes
FROM ventes_motif
WHERE motif = 'R3 pas exactement un logement'
GROUP BY sous_motif
ORDER BY nb_ventes DESC;


-- -------------------------------------------------------------------------------------
-- 3. Distribution du prix au m² juste avant R4 (ventes « retenue » + ventes R4),
--    pour choisir les bornes à partir des données (voir D-006).
-- -------------------------------------------------------------------------------------
SELECT type_bien,
       COUNT(*)                                                       AS nb_ventes,
       MIN(prix_m2)                                                   AS minimum,
       ROUND(PERCENTILE_CONT(0.01) WITHIN GROUP (ORDER BY prix_m2))   AS p01,
       ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY prix_m2))   AS mediane,
       ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY prix_m2))   AS p95,
       ROUND(PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY prix_m2))   AS p99,
       MAX(prix_m2)                                                   AS maximum
FROM ventes_motif
WHERE motif IN ('retenue', 'R4 prix au m² aberrant')
GROUP BY type_bien
ORDER BY type_bien;


-- -------------------------------------------------------------------------------------
-- 4. Test de sensibilité : la médiane des maisons selon la borne basse retenue.
--    Résultat : 3 921 €/m² (borne 1 000) contre 3 908 €/m² (borne 500), soit − 0,3 %.
-- -------------------------------------------------------------------------------------
SELECT 'borne basse 1 000'                                            AS scenario,
       COUNT(*)                                                       AS nb_maisons,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2))    AS prix_m2_median
FROM ventes_motif
WHERE motif IN ('retenue', 'R4 prix au m² aberrant')
  AND type_bien = 'Maison'
  AND prix_m2 BETWEEN 1000 AND 20000
UNION ALL
SELECT 'borne basse 500',
       COUNT(*),
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2))
FROM ventes_motif
WHERE motif IN ('retenue', 'R4 prix au m² aberrant')
  AND type_bien = 'Maison'
  AND prix_m2 BETWEEN 500 AND 20000;
