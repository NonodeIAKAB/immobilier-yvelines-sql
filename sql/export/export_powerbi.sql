-- =====================================================================================
-- Export pour Power BI : ventes une par une (les médianes doivent être recalculées
-- à chaque filtre) et liste des communes.
-- Les fichiers produits contiennent des données ligne à ligne : ils restent en local
-- et sont exclus de Git (D-000).
-- Prérequis : le dossier export/ existe à la racine du projet (mkdir export).
-- Usage : duckdb dvf.duckdb, puis .read sql/export/export_powerbi.sql
-- Dépend de : ventes (02), ventes_motif (03).
-- =====================================================================================

-- Table de faits : 1 ligne = 1 vente, toutes les ventes (le motif permet de filtrer
-- sur 'retenue' et de reconstruire l'entonnoir dans le rapport). 117 635 lignes attendues.
COPY (
    SELECT id_mutation,
           date_vente,
           code_commune,
           motif,
           type_bien,
           etat,
           surface_habitable,
           prix,
           prix_m2
    FROM ventes_motif
) TO 'export/ventes.parquet' (FORMAT parquet);

-- Dimension communes : 1 ligne = 1 commune. 259 lignes attendues.
COPY (
    SELECT code_commune,
           MIN(nom_commune) AS nom_commune
    FROM ventes
    GROUP BY code_commune
    ORDER BY code_commune
) TO 'export/communes.parquet' (FORMAT parquet);
