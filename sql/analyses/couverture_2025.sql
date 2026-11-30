-- =====================================================================================
-- Vérification : le fichier 2025 couvre-t-il toute l'année ? (voir D-011)
-- But : s'assurer que la chute des ventes d'appartements neufs en 2025 (indice 10,1)
--       n'est pas due à un fichier incomplet.
-- Résultat : 4 trimestres, du 2025-01-02 au 2025-12-31 ; ancien régulier (1 847 à 2 219
--            ventes par trimestre) ; neuf en baisse continue (56, 55, 31, 21).
-- =====================================================================================

SELECT etat,
       EXTRACT(QUARTER FROM date_vente) AS trimestre,
       COUNT(*)                         AS nb_ventes,
       MIN(date_vente)                  AS premiere_vente,
       MAX(date_vente)                  AS derniere_vente
FROM ventes_motif
WHERE motif IN ('retenue', 'R4 prix au m² aberrant', 'R5 surface absente')
  AND type_bien = 'Appartement'
  AND annee = 2025
GROUP BY etat, EXTRACT(QUARTER FROM date_vente)
ORDER BY etat, trimestre;
