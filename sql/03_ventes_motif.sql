-- =====================================================================================
-- Motif d'exclusion de chaque vente (règles R1 à R5, voir D-002).
-- Grain : 1 ligne = 1 vente. 117 635 lignes : aucune vente n'est retirée ici.
-- Chaque vente reçoit le PREMIER motif qu'elle enfreint, dans l'ordre des WHEN :
-- les motifs ne se chevauchent pas, et l'entonnoir s'additionne exactement.
-- Les ventes analysées sont celles dont le motif vaut 'retenue'.
-- Dépend de : ventes (02).
-- =====================================================================================

CREATE OR REPLACE VIEW ventes_motif AS
SELECT *,
       CASE
           WHEN nature_retenue NOT IN ('Vente', 'Vente en l''état futur d''achèvement')
               THEN 'R1 nature hors périmètre'
           WHEN a_nature_hors_marche = 1
               THEN 'R2 nature hors marché'                -- règle de sécurité : 0 vente aujourd'hui
           WHEN nb_maisons + nb_appartements <> 1
               THEN 'R3 pas exactement un logement'
           WHEN surface_habitable IS NULL OR surface_habitable = 0
               THEN 'R5 surface absente'                   -- avant R4 : sans surface, pas de prix au m²
           WHEN prix_m2 < 500 OR prix_m2 > 20000
               THEN 'R4 prix au m² aberrant'               -- bornes validées sur les données, voir D-006
           ELSE 'retenue'
       END AS motif,
       -- type de bien, renseigné seulement pour les ventes d'un seul logement
       CASE
           WHEN nb_maisons = 1 AND nb_appartements = 0 THEN 'Maison'
           WHEN nb_appartements = 1 AND nb_maisons = 0 THEN 'Appartement'
       END AS type_bien,
       -- neuf (vente sur plan) ou ancien
       CASE
           WHEN nature_retenue = 'Vente en l''état futur d''achèvement' THEN 'Neuf'
           ELSE 'Ancien'
       END AS etat
FROM ventes;
