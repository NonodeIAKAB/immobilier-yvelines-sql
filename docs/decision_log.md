# Journal des décisions

Chaque choix structurant, avec ce qui a été écarté et pourquoi.

## D-000 Données ligne à ligne non publiées

**Contexte.** Les DVF décrivent des ventes réelles (adresses, parcelles, prix). Les conditions de
réutilisation interdisent que la réutilisation permette l'indexation des données par les moteurs
de recherche externes.

**Décision.** Le dépôt ne contient que le code SQL, la documentation et des résultats agrégés
(par commune, par période). Les fichiers téléchargés (`data/raw/`) et la base DuckDB (`*.duckdb`)
sont exclus par le `.gitignore`. Toute l'analyse se reconstruit en téléchargeant les fichiers
publics puis en exécutant les scripts `sql/` dans l'ordre.

## D-001 Ventes portant plusieurs natures

**Constat.** 3 ventes sur 117 635 portent deux natures différentes sur leurs lignes
(somme des ventes par nature = 117 638, contre 117 635 ventes distinctes).

**Décision.** Une seule nature par vente, la plus forte selon cette priorité :
Vente en l'état futur d'achèvement > Vente > Vente terrain à bâtir.
Une ligne VEFA signale un bien neuf ; le terrain à bâtir est un accessoire d'une vente classique.

**Limite.** Pour la vente 2024-963457, la ligne qui porte le logement (maison) est étiquetée
« Vente » : la règle « nature de la ligne du logement » aurait conclu à de l'ancien.
Impact négligeable (1 vente).

**Cas futurs couverts par la règle.** VEFA + Vente terrain à bâtir → VEFA.
Toute combinaison des trois natures est résolue par l'ordre de priorité, sans intervention.

**Contrôle.** Après application : Vente 105 276, VEFA 11 331, Echange 387, Adjudication 314,
Vente terrain à bâtir 281, Expropriation 46. Total 117 635 : chaque vente n'a plus qu'une nature.

## D-002 Périmètre de l'analyse des prix

Une vente n'entre dans l'analyse des prix que si elle respecte toutes ces règles :

| Règle | Contenu | Pourquoi |
|---|---|---|
| R1 | Nature « Vente » ou « Vente en l'état futur d'achèvement » (priorité D-001) | Seules ces natures ont un prix de marché |
| R2 | Aucune ligne de nature Échange, Adjudication ou Expropriation | Un prix « contaminé » fausse les médianes |
| R3 | Un seul logement (une maison ou un appartement), avec ou sans dépendances | Le prix d'une vente de plusieurs logements ne se répartit pas : pas de prix au m² fiable. Exclut aussi les ventes en bloc |
| R4 | Prix au m² entre 500 et 20 000 € (bornes validées, voir D-006) | Écarte les prix symboliques et les erreurs de saisie |
| R5 | Surface habitable renseignée | Pas de prix au m² sans surface |

Dans les données, la nature « Échange » s'écrit `Echange` (sans accent) : le code SQL utilise
l'orthographe exacte des données.

**Application.** Chaque vente reçoit le premier motif qu'elle enfreint, dans l'ordre
R1, R2, R3, R5, R4 (R5 avant R4 : sans surface, pas de prix au m²). Les motifs ne se chevauchent
pas : l'entonnoir s'additionne exactement (`sql/03_ventes_motif.sql`).

**R2, règle de sécurité.** Elle n'exclut aucune vente aujourd'hui : les 747 ventes hors marché
ont toutes une nature retenue hors marché et sont arrêtées par R1. Elle protège contre une
future vente mêlant une ligne « Vente » et une ligne « Echange ».

**Exemple qui a motivé R2 et R3.** La vente 2025-1025902 : 1 293 lignes, 721 appartements,
555 dépendances, nature « Echange », montant déclaré 1 895 €. Dans un échange, le montant est
en général la soulte (la compensation entre les deux parties), pas la valeur des biens.

## D-003 Locaux répétés par nature de sol

**Constat.** Chaque local d'une vente est répété autant de fois que la parcelle compte de natures
de sol. Exemple : la vente 2023-1063102 (1 maison de 55 m², 2 dépendances, parcelle en « sols »
et « jardins ») occupe 6 lignes. Une somme naïve donne 2 maisons et 110 m², soit un prix au m²
divisé par deux (2 455 € au lieu de 4 909 €).

**Décision.** Dédoublonner les locaux sur (vente, parcelle, type, surface, pièces, numéro de lot)
avant de compter les logements et d'additionner les surfaces (`sql/01_logements_par_vente.sql`).

**Limite.** Deux dépendances sans surface ni lot sont indiscernables : on ne les compte pas,
on note seulement leur présence (`a_dependance`). Suffisant pour la question « avec ou sans dépendance ».

## D-004 Périodes de comparaison

**Constat.** Contrairement à l'étiquette de la page de téléchargement (« 2021, 2nd semestre »),
le fichier départemental 2021 couvre toute l'année : du 2021-01-04 au 2021-12-31, 29 733 ventes,
un volume comparable à 2022 (27 744).

**Décision.** Période « avant la hausse des taux » : 2021-2022. Période « après » : 2024-2025.
2023 est une année de transition, analysée à part. Deux années complètes de chaque côté lissent
les variations d'une année isolée. Le marché est saisonnier (1er trimestre le plus faible,
3e le plus fort) : on compare des années entières, jamais des trimestres de rangs différents.

**Contexte de marché.** Toutes transactions confondues, le nombre de ventes baisse de 35 %
entre 2022 et 2024, puis remonte de 15 % en 2025.

**Piège évité.** Un `SUM(valeur_fonciere)` sur les lignes brutes surestime le montant des ventes
d'un facteur 4 à 5 (2021 T1 : 10,1 milliards € au lieu de 2,1), car le prix est répété sur chaque
ligne d'une vente (`sql/analyses/couverture_par_annee.sql`).

## D-005 Ventes de plusieurs logements : exclues

**Constat.** R3 exclut 28 603 ventes : 14 651 sans aucun local (terrains, terres agricoles),
11 215 de locaux sans logement (parkings, box, caves, commerces vendus seuls)
et 2 737 de plusieurs logements (immeubles, lots d'appartements).
(468 autres ventes sans local sont déjà retirées par R1 : 15 119 au total.)

**Décision.** Les ventes de plusieurs logements restent exclues. Sans prix au m² par logement
fiable, elles ne répondent pas à la question du projet. Elles représentent 2,3 % des ventes.

**Périmètre retenu.** Le marché des particuliers : une maison ou un appartement par vente,
avec ou sans dépendances.

## D-006 Bornes de prix au m² (règle R4)

**Méthode.** Distribution des prix au m² juste avant R4 (ventes « retenue » + ventes R4,
soit 88 002 ventes d'un seul logement avec surface).

| | Appartements | Maisons |
|---|---|---|
| P1 | 1 212 €/m² | 991 €/m² |
| Médiane | 4 106 €/m² | 3 906 €/m² |
| P99 | 10 145 €/m² | 13 198 €/m² |
| Maximum | 225 299 €/m² | 3 829 508 €/m² |

**Borne haute : 20 000 €/m², conservée.** Elle se situe nettement au-dessus du P99 des deux types :
elle n'écarte que des valeurs aberrantes (erreurs de surface, maximum à 3,8 M€/m²).

**Borne basse : abaissée de 1 000 à 500 €/m².** Pour les maisons, la densité de ventes croît
régulièrement de 500 à 1 500 €/m² (45, 67, puis 106 maisons par tranche de 100 €) : rien n'indique
d'erreurs entre 500 et 1 000 €/m² (biens ruraux, maisons à rénover). Sous 500 €/m², les ventes
s'accumulent sur des valeurs absurdes (32 maisons sous 100 €/m²).

**Test de sensibilité.** Médiane des maisons : 3 921 €/m² avec la borne à 1 000,
3 908 €/m² avec la borne à 500 (− 0,3 %, + 267 maisons). Les conclusions ne dépendent pas du seuil.
