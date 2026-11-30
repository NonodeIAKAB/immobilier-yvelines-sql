-- =====================================================================================
-- Pourquoi la médiane et pas la moyenne (voir D-007).
-- Source : vue ventes_motif, ventes retenues uniquement.
-- Résultat : maisons 4 471 (moyenne) contre 3 908 (médiane), + 14,4 % ;
--            appartements 4 418 contre 4 113, + 7,4 %.
--            La moyenne inverse le classement maisons / appartements.
-- =====================================================================================

SELECT type_bien,
       ROUND(AVG(prix_m2))                                         AS prix_m2_moyen,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2)) AS prix_m2_median
FROM ventes_motif
WHERE motif = 'retenue'
GROUP BY type_bien
ORDER BY type_bien;
