-- Contrôle d'unicité des noms de communes dans l'export Power BI
-- Attendu : 0 ligne (un nom par code INSEE, un code par nom)
-- Historique : 9 doublons avec MIN(nom_commune), 0 avec MODE(nom_commune) (09/12/2026)
SELECT nom_commune, COUNT(*) AS nb_codes
FROM 'export/communes.parquet'
GROUP BY nom_commune
HAVING COUNT(*) > 1;