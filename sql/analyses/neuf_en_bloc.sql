-- =====================================================================================
-- Ventes de neuf en bloc exclues par R3 (voir D-005 et D-013).
-- Question : la chute des ventes de neuf aux particuliers n'est-elle qu'un report vers
--   les ventes en bloc (bailleurs, investisseurs) ?
-- Périmètre : VEFA exclues par R3 parce qu'elles comportent plusieurs logements.
-- Source : vue ventes_motif (sql/03_ventes_motif.sql).
-- Grain du résultat : 1 ligne = 1 période.
-- Résultat : avant 31 ventes / 467 logements ; transition 13 / 173 ; après 16 / 154.
-- ORDER BY periode DESC : « transition », puis « avant », puis « après » (ordre alphabétique inverse).
-- =====================================================================================

SELECT periode,
       COUNT(*)                          AS nb_ventes_vefa_en_bloc,
       SUM(nb_appartements + nb_maisons) AS nb_logements
FROM ventes_motif
WHERE motif = 'R3 pas exactement un logement'
  AND etat = 'Neuf'
  AND nb_appartements + nb_maisons > 1
GROUP BY periode
ORDER BY periode DESC;
