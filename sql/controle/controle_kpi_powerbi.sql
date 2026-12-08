-- Contrôle des KPI de la page « Vue d'ensemble » (Ancien + Appartement, tout le département)
-- Résultat au 08/12/2026 : 2022 = 10 637 / 4 167 € ; 2024 = 6 896 / 3 889 € ; 2025 = 8 110 / 3 938 €
-- Power BI : 8 110 ventes, 3 938 €, +1,3 % sur un an, -5,5 % vs 2022, ventes +17,6 % : concordant.

SELECT
    YEAR(date_vente)  AS annee_vente,
    COUNT(*)          AS nb_ventes,
    MEDIAN(prix_m2)   AS prix_median_m2
FROM ventes_motif
WHERE motif = 'retenue'
  AND etat = 'Ancien'
  AND type_bien = 'Appartement'
  AND YEAR(date_vente) IN (2022, 2024, 2025)
GROUP BY YEAR(date_vente)
ORDER BY annee_vente;