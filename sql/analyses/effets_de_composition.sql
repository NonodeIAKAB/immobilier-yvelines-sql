-- =====================================================================================
-- Effets de composition : pourquoi une médiane peut bouger sans que les prix bougent.
-- Source : vue ventes_motif, ventes retenues uniquement.
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 1. Part du neuf et prix neuf / ancien, par type de bien et par période (voir D-008).
--    Résultat (appartements) : part du neuf 12,0 % avant, 4,1 % après ;
--    neuf 4 937 → 4 847 €/m² (− 1,8 %), ancien 4 063 → 3 920 €/m² (− 3,5 %).
--    100.0 et non 100 : évite une division entière sur les autres moteurs SQL.
-- -------------------------------------------------------------------------------------
SELECT type_bien,
       periode,
       COUNT(*)                                                              AS nb_ventes,
       COUNT(*) FILTER (WHERE etat = 'Neuf')                                 AS nb_neuf,
       ROUND(100.0 * COUNT(*) FILTER (WHERE etat = 'Neuf') / COUNT(*), 1)    AS part_neuf_pct,
       ROUND(MEDIAN(prix_m2) FILTER (WHERE etat = 'Neuf'))                   AS prix_m2_neuf,
       ROUND(MEDIAN(prix_m2) FILTER (WHERE etat = 'Ancien'))                 AS prix_m2_ancien
FROM ventes_motif
WHERE motif = 'retenue'
GROUP BY type_bien, periode
ORDER BY type_bien, periode DESC;


-- -------------------------------------------------------------------------------------
-- 2. Effet de taille : La Queue-les-Yvelines, maisons, + 21,6 % de prix au m² (voir D-009).
--    Résultat : surface médiane 117 → 99 m² (− 15 %) ; une petite maison coûte plus cher au m².
--    ORDER BY periode DESC : « avant » s'affiche avant « après ».
-- -------------------------------------------------------------------------------------
SELECT periode,
       etat,
       COUNT(*)                                                       AS nb_ventes,
       ROUND(MEDIAN(surface_habitable))                               AS surface_mediane,
       ROUND(PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY prix_m2))   AS prix_m2_p25,
       ROUND(MEDIAN(prix_m2))                                         AS prix_m2_median,
       ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY prix_m2))   AS prix_m2_p75
FROM ventes_motif
WHERE motif = 'retenue'
  AND nom_commune = 'La Queue-les-Yvelines'
  AND type_bien = 'Maison'
  AND periode <> 'transition'
GROUP BY periode, etat
ORDER BY periode DESC, etat;
