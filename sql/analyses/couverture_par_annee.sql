-- =====================================================================================
-- Couverture temporelle des données et volume du marché
-- Source : vue dvf_brut (sql/00_dvf_brut.sql)
-- Grain de dvf_brut : 1 ligne = 1 local x 1 nature de sol d'une vente (voir D-003).
--   → une vente occupe en moyenne 2,5 lignes, et son prix est répété sur chacune.
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 1. Couverture par année
--    Vérifie que chaque fichier couvre l'année entière (voir D-004).
--    Résultat : 2021 couvre bien janvier-décembre, contrairement à l'étiquette
--    « 2nd semestre » de la page de téléchargement.
-- -------------------------------------------------------------------------------------
SELECT EXTRACT(YEAR FROM date_mutation) AS annee,
       MIN(date_mutation)               AS premiere_vente,
       MAX(date_mutation)               AS derniere_vente,
       COUNT(DISTINCT id_mutation)      AS nb_ventes
FROM dvf_brut
GROUP BY EXTRACT(YEAR FROM date_mutation)
ORDER BY annee;


-- -------------------------------------------------------------------------------------
-- 2. CONTRE-EXEMPLE : montant des ventes calculé sur les lignes brutes. NE PAS UTILISER.
--    nb_ventes est juste (COUNT DISTINCT ignore les doublons),
--    mais total_ventes est FAUX : le prix d'une vente est répété sur chacune de ses lignes,
--    donc SUM(valeur_fonciere) le compte plusieurs fois.
--    Exemple : 2021 T1 → 10,1 milliards € au lieu de 2,1 milliards € (× 4,8).
-- -------------------------------------------------------------------------------------
SELECT EXTRACT(YEAR FROM date_mutation)    AS annee,
       EXTRACT(QUARTER FROM date_mutation) AS trimestre,
       COUNT(DISTINCT id_mutation)         AS nb_ventes,
       ROUND(SUM(valeur_fonciere), 0)      AS total_ventes_faux
FROM dvf_brut
GROUP BY EXTRACT(YEAR FROM date_mutation),
         EXTRACT(QUARTER FROM date_mutation)
ORDER BY annee, trimestre;


-- -------------------------------------------------------------------------------------
-- 3. VERSION JUSTE : on ramène d'abord les données à une ligne par vente, puis on additionne.
--    Contrôle : nb_ventes doit être identique à la requête 2.
--    Limite : ce total inclut encore échanges, ventes en bloc et terrains nus
--    (exclus ensuite par les règles R1 à R5, voir D-002).
-- -------------------------------------------------------------------------------------
WITH ventes AS (
    -- étape 1 : une ligne par vente, avec un seul prix
    SELECT id_mutation,
           MIN(date_mutation)   AS date_vente,
           MAX(valeur_fonciere) AS prix
    FROM dvf_brut
    GROUP BY id_mutation
)
-- étape 2 : par année et trimestre, à partir des ventes
SELECT EXTRACT(YEAR FROM date_vente)    AS annee,
       EXTRACT(QUARTER FROM date_vente) AS trimestre,
       COUNT(*)                         AS nb_ventes,
       ROUND(SUM(prix), 0)              AS total_ventes
FROM ventes
GROUP BY EXTRACT(YEAR FROM date_vente),
         EXTRACT(QUARTER FROM date_vente)
ORDER BY annee, trimestre;
