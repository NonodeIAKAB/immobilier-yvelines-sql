-- Export des données pour Power BI (aucune donnée ligne à ligne n'est versionnée : D-000)
-- Prérequis : dossier export/ à la racine du dépôt (mkdir export)
-- Usage : duckdb dvf.duckdb  puis  .read sql/export/export_powerbi.sql

-- Ventes : une ligne par vente, avec le motif de rétention (117 635 lignes)
COPY (
    SELECT id_mutation, date_vente, code_commune, motif, type_bien, etat,
           surface_habitable, prix, prix_m2
    FROM ventes_motif
) TO 'export/ventes.parquet' (FORMAT parquet);

-- Communes : un nom par code INSEE (259 lignes)
-- MODE et non MIN : certaines mutations DVF couvrent plusieurs communes, et une
-- même commune peut porter ponctuellement le nom d'une voisine. On retient le
-- nom le plus fréquent pour chaque code (voir décision D-014).
COPY (
    SELECT code_commune, MODE(nom_commune) AS nom_commune
    FROM ventes
    GROUP BY code_commune
    ORDER BY code_commune
) TO 'export/communes.parquet' (FORMAT parquet);