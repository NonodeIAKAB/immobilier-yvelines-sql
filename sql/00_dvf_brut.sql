-- =====================================================================================
-- Vue sur les fichiers DVF bruts des Yvelines, 2021 à 2025.
-- Grain : 1 ligne = 1 local x 1 nature de sol d'une vente (voir D-003).
--   → une vente occupe plusieurs lignes, et son prix est répété sur chacune.
-- Source : https://files.data.gouv.fr/geo-dvf/latest/csv/<annee>/departements/78.csv.gz
--   fichiers enregistrés dans data/raw/ (non publiés, voir D-000).
-- À exécuter depuis la racine du projet (chemin relatif data/raw/).
-- =====================================================================================

CREATE OR REPLACE VIEW dvf_brut AS
SELECT *
FROM read_csv('data/raw/dvf_*_78.csv.gz', union_by_name = true);
