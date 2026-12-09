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

**Entonnoir après correction.** R4 : 885 → 481 ventes ; retenue : 87 117 → 87 521 (+ 404 : 267 maisons,
137 appartements), soit 74,4 % des 117 635 ventes. Total inchangé (`sql/analyses/entonnoir_et_bornes_r4.sql`).

## D-007 Indicateur de prix : la médiane, pas la moyenne

**Constat.** La distribution des prix au m² est asymétrique : un plancher, mais une longue traîne
de biens d'exception et d'erreurs de surface résiduelles. Sur les 87 521 ventes retenues :

| | Moyenne | Médiane | Écart |
|---|---|---|---|
| Maisons | 4 471 €/m² | 3 908 €/m² | + 14,4 % |
| Appartements | 4 418 €/m² | 4 113 €/m² | + 7,4 % |

La moyenne inverse le classement : elle présente les maisons comme plus chères au m²
que les appartements, alors que la médiane montre l'inverse.

**Décision.** Tous les prix au m² du projet sont des médianes (`PERCENTILE_CONT(0.5)`),
l'indicateur utilisé par les Notaires de France et l'INSEE. La médiane décrit le bien typique
et dépend peu des seuils de nettoyage (− 0,3 % entre les deux bornes testées, voir D-006).
Requête : `sql/analyses/mediane_vs_moyenne.sql`.

## D-008 Neuf et ancien analysés séparément

**Constat.** Le neuf (VEFA) et l'ancien sont deux marchés, et la part du neuf a fortement varié :

| Appartements | Avant (2021-2022) | Après (2024-2025) |
|---|---|---|
| Part du neuf | 12,0 % | 4,1 % |
| Prix au m² médian, neuf | 4 937 € | 4 847 € (− 1,8 %) |
| Prix au m² médian, ancien | 4 063 € | 3 920 € (− 3,5 %) |

Le neuf est environ 22 % plus cher au m². Une médiane qui mélange neuf et ancien baisse mécaniquement
quand la part du neuf diminue : elle mesure le changement du panier de biens vendus, pas l'évolution
des prix. Pour les maisons, le neuf pèse moins de 1 % des ventes.

**Décision.** Neuf et ancien ne sont jamais mélangés : tous les calculs de prix sont faits par
type de bien et par état (`GROUP BY` et `PARTITION BY type_bien, etat`). Le neuf, peu présent
dans chaque commune, est analysé surtout au niveau du département.

**Volumes de transactions.** Comptés sur les ventes retenues et sur celles exclues par R4 ou R5 :
ces règles écartent un prix inexploitable, pas une transaction.

**Volumes du neuf.** Ventes d'appartements neufs − 78 % entre les deux périodes. Le prix médian
départemental du neuf (− 1,8 %) n'est pas interprétable : il compare des programmes différents,
situés dans des communes différentes (effet de composition géographique). Au seuil de 30 ventes
par période, seules 5 communes permettent une comparaison, toutes en alerte de surface (D-012).
L'hypothèse d'un ajustement des promoteurs par les volumes plutôt que par les prix n'est pas démontrée.
Requête : `sql/analyses/effets_de_composition.sql` (partie 1).

## D-009 Effet de taille et fiabilité des médianes communales

**Constat.** La Queue-les-Yvelines (maisons anciennes, 38 ventes par période) affiche + 21,6 % de prix
au m². Mais la surface médiane des maisons vendues passe de 117 à 99 m² (− 15 %), et une petite maison
coûte plus cher au m². Ordre de grandeur du prix d'une maison entière : environ + 3 %.
Requête : `sql/analyses/effets_de_composition.sql` (partie 2).

**Décision.** Le seuil de 30 ventes par période est conservé (D-010). Le classement communal ajoute
deux alertes :
- `alerte_surface` : vrai si la surface médiane varie de plus de 10 % (`variation_surface_pct`),
  à la hausse ou à la baisse : la variation du prix au m² est alors en partie un effet de taille ;
- `fiabilite` : « faible » si l'une des deux périodes compte moins de 50 ventes.

Requête : `sql/analyses/classement_communes.sql`.

Les communes ne sont pas supprimées : le lecteur voit le classement complet et sait quelles lignes
lire avec prudence.

## D-010 Seuil de 30 ventes par période pour les médianes communales

**Question.** Peut-on comparer des communes qui n'ont que quelques ventes ? Et le seuil doit-il porter
sur le total ou sur chaque période ?

**Test.** Variation du prix au m² médian (ancien, avant / après) pour tous les couples commune x type
de bien, sans seuil, regroupés selon le nombre de ventes de la période la moins fournie
(`sql/analyses/seuil_fiabilite.sql`) :

| Ventes (période la plus faible) | Lignes | P10 | P90 | Largeur P10-P90 | Extrêmes |
|---|---|---|---|---|---|
| moins de 10 | 113 | − 21,9 % | + 23,7 % | 45,6 pts | − 80,9 % / + 195,6 % |
| 10 à 29 | 116 | − 13,7 % | + 12,1 % | 25,8 pts | − 22,9 % / + 23,9 % |
| 30 à 49 | 46 | − 12,0 % | + 4,4 % | 16,4 pts | − 22,2 % / + 21,6 % |
| 50 et plus | 133 | − 10,2 % | − 0,7 % | 9,5 pts | − 16,7 % / + 9,0 % |

Moins il y a de ventes, plus la médiane varie par hasard : sans seuil, les premières et les dernières
places d'un classement reviennent aux plus petits échantillons, pas aux marchés les plus extrêmes.

**Décision.** Au moins 30 ventes dans chaque période (et non au total : la variation est aussi
fragile que la plus faible des deux médianes, et les volumes ont chuté après la hausse des taux).
Entre 30 et 49 ventes, la ligne est conservée avec l'alerte « fiabilité faible » (D-009).

## D-011 Chute des volumes : l'ancien repart, le neuf s'effondre encore

**Constat.** Nombre de ventes d'appartements, indice base 100 en 2021
(périmètre D-008 : ventes retenues + R4 + R5, `sql/analyses/evolution_volumes.sql`) :

| Appartements | 2021 | 2022 | 2023 | 2024 | 2025 |
|---|---|---|---|---|---|
| Ancien | 100 | 96,9 | 73,1 | 62,9 | 73,8 |
| Neuf (VEFA) | 100 | 82,9 | 59,2 | 30,0 | 10,1 |

**Vérification.** Le fichier 2025 couvre bien toute l'année (du 2025-01-02 au 2025-12-31) et l'ancien
est régulier d'un trimestre à l'autre (de 1 847 à 2 219 ventes). La chute du neuf n'est pas un artefact
de publication : elle se poursuit pendant l'année (56, 55, 31 puis 21 ventes par trimestre ;
`sql/analyses/couverture_2025.sql`).

**Lecture.** L'acte de VEFA est signé au lancement des travaux, souvent un à deux ans après la réservation :
l'effondrement des réservations de 2023-2024 se lit dans les actes de 2024-2025. L'ancien a atteint
son point bas en 2024 (− 37 %) et repart en 2025 (+ 17 % sur un an).

**Conséquence pour l'analyse.** Les médianes de prix du neuf en 2025 reposent sur 163 ventes
d'appartements et 4 ventes de maisons : on ne les interprète qu'au niveau du département,
et pas pour les maisons (D-010).

## D-012 Communes : quelles ont le mieux tenu leur valeur ? (ancien)

**Classement** (`sql/analyses/classement_communes.sql`, 184 lignes : 64 communes pour les appartements
anciens, 115 pour les maisons anciennes, 5 pour les appartements neufs, aucune pour les maisons neuves).

**Résultat solide en tête.** Verneuil-sur-Seine, appartements anciens : + 9,0 % de prix au m²,
plus de 200 ventes dans chaque période, surface médiane identique (65 m²). Ni petit échantillon,
ni effet de taille.

**Plus fortes baisses.** Appartements anciens : Louveciennes − 15,7 % (alerte surface),
Conflans-Sainte-Honorine − 11,7 %, Croissy-sur-Seine − 11,4 %, Mantes-la-Jolie − 11,0 %.
Maisons anciennes : Bougival − 22,2 % (fiabilité faible), Carrières-sur-Seine − 16,7 %,
Le Chesnay-Rocquencourt − 16,6 %.

**Le neuf ne se compare pas commune par commune.** Les 5 lignes neuves ont toutes l'alerte surface
(de − 22 % à + 36 %) : on compare des programmes différents, pas l'évolution des prix (D-008).

**Le haut de gamme a décroché** (`sql/analyses/variation_par_niveau_de_prix.sql`). Communes réparties
en quartiles de prix avant la hausse des taux (`NTILE(4)`), variation médiane par quartile :

| Quartile de prix | Appartements anciens | Maisons anciennes |
|---|---|---|
| 1 (moins cher) | − 3,7 % | − 5,4 % |
| 2 | − 3,7 % | − 4,3 % |
| 3 | − 4,6 % | − 6,4 % |
| 4 (plus cher) | − 6,3 % | − 7,6 % |

Le quart le plus cher baisse nettement plus, mais la pente n'est pas régulière : on parle d'un
décrochage du haut de gamme, pas d'une relation proportionnelle. Écarts de 2 à 3 points sur 16 à
29 communes : une tendance, pas une loi. Chaque commune compte pour une voix, quel que soit
son nombre de ventes.

## D-013 Ventes de neuf en bloc : une part minoritaire, en baisse elle aussi

**Question.** Une partie de la construction neuve est vendue en bloc (un seul acte pour plusieurs
logements) à des bailleurs ou des investisseurs. Ces ventes sont exclues par R3 (D-005). La chute
des ventes de neuf aux particuliers n'est-elle qu'un report vers ces acheteurs ?

**Mesure.** VEFA exclues par R3 parce qu'elles comportent plusieurs logements
(`sql/analyses/neuf_en_bloc.sql`) :

| Période | Ventes en bloc | Logements | Part des logements neufs vendus |
|---|---|---|---|
| Avant (2021-2022) | 31 | 467 | environ 13 % |
| Transition (2023) | 13 | 173 | |
| Après (2024-2025) | 16 | 154 | environ 19 % |

Part calculée par rapport aux logements neufs vendus à l'unité et retenus (3 037 avant,
664 après, appartements et maisons).

**Lecture.** Les ventes en bloc pèsent plus après la hausse des taux, mais elles chutent elles aussi
(− 67 % de logements). La baisse du neuf n'est pas un simple report vers les investisseurs.

**Limite.** Seules les ventes en bloc qualifiées de VEFA et dont les logements sont décrits
sont comptées ici. Les maisons construites par des particuliers sur leur propre terrain
n'apparaissent pas comme du neuf : les DVF enregistrent la vente du terrain, pas la construction.

## D-014 : nom de commune le plus fréquent par code INSEE

**Constat.** La table Communes de l'export Power BI prenait `MIN(nom_commune)` par code.
9 codes sur 259 portaient le nom d'une commune voisine (ex. 78358 Maisons-Laffitte
affichée « Le Mesnil-le-Roi »), à cause d'une seule ligne parasite sur plus de 2 000.

**Cause.** Certaines mutations DVF couvrent plusieurs communes ; une ligne peut porter
le nom d'une voisine. `MIN` retient le premier nom alphabétique, pas le plus fréquent.

**Décision.** `MODE(nom_commune)` : le nom le plus fréquent pour chaque code.

**Contrôle.** `sql/controle/controle_noms_communes.sql` renvoie 0 ligne.
Les indicateurs n'étaient pas faussés (calculés par code) ; seuls les libellés l'étaient.


---

# Rapport Power BI

Les décisions qui suivent concernent le rapport `powerbi/immobilier_yvelines.pbip`. Le rapport
réutilise les règles R1 à R5 (D-002) : il ne calcule rien sur les ventes dont le motif n'est pas
`retenue`, sauf pour compter les ventes écartées dans les notes de méthode.

## D-015 Modèle : les ventes une par une, pas des agrégats

**Constat.** Une médiane ne s'additionne pas : la médiane d'un département n'est pas la moyenne
des médianes de ses communes. Un rapport filtrable par commune, type de bien, état et période
doit recalculer chaque médiane à partir des ventes.

**Décision.** L'export (`sql/export/export_powerbi.sql`) produit deux fichiers Parquet :
les ventes (117 635 lignes, avec leur motif) et les communes (259 lignes). Le modèle est en étoile :
`Ventes` au centre, `Communes` et une table `Dates` calculée en DAX autour. Ces fichiers contiennent
des ventes ligne à ligne : ils restent en local, comme le cache du rapport (D-000).

**Contrôle.** Les indicateurs du rapport sont rapprochés des requêtes SQL :
page cachée « Contrôle SQL » et `sql/controle/controle_kpi_powerbi.sql`
(appartements anciens 2025 : 8 110 ventes, 3 938 €/m², identiques dans les deux outils).

## D-016 Périodes des indicateurs : 12 et 24 mois glissants

**Décision.**
- Vue d'ensemble et fiche commune : les 12 derniers mois de données, comparés aux 12 mois
  précédents et à l'année 2022 (pic des prix). Les données s'arrêtant au 31/12/2025, la fenêtre
  correspond à l'année 2025.
- Pages Communes et Neuf ou ancien : les 24 derniers mois. Sur 12 mois, trop de petites communes
  n'ont aucune vente, et le neuf est trop rare pour une comparaison par commune.

**Fiabilité.** Les seuils de D-009 et D-010 sont repris, calculés sur la même période que
l'indicateur qu'ils accompagnent : au moins 50 ventes « fiable », 30 à 49 « fiabilité faible »,
moins de 30 « indicatif ». Aucune commune n'est retirée : les lignes peu fiables sont grisées
ou signalées.

**Garde D-008 dans le modèle.** La mesure de prix médian renvoie un résultat vide si les ventes
filtrées mélangent neuf et ancien. Les segments Ancien / Neuf sont en sélection unique forcée.

## D-017 Neuf ou ancien : surcoût à commune égale, frais d'acquisition inclus

**Question.** Ce n'est pas la question de D-008 (évolution du neuf entre deux périodes), mais
une comparaison de niveaux sur une même période : dans une commune, combien coûte le neuf par
rapport à l'ancien ?

**Effet de composition.** Sur 24 mois (appartements), les médianes départementales donnent
+ 23,6 % pour le neuf (4 847 contre 3 920 €/m², proche des 22 % de D-008). Mais la médiane des
écarts calculés commune par commune donne + 35,7 % : le neuf se vend surtout dans des communes
où l'ancien est moins cher que la moyenne. Le rapport affiche donc le surcoût médian à commune égale.

**Comparabilité.** Une commune est comparable dès qu'elle compte au moins une vente neuve et une
vente ancienne sur 24 mois, pour n'en exclure aucune. La comparaison est « fiable » à partir de
10 ventes neuves et 30 anciennes. Résultat : 48 communes comparables, dont 13 fiables, avec un
surcoût allant de + 11,0 % à + 52,5 % frais inclus. Les écarts les plus forts (jusqu'à + 176 %)
reposent tous sur des comparaisons indicatives.

**Frais d'acquisition.** Taux moyens retenus : 7,5 % dans l'ancien, 2,5 % dans le neuf
(fourchettes publiées par les notaires : 7 à 8 % et 2 à 3 %). Le relèvement des droits de mutation
dans les Yvelines en 2025 est couvert par la fourchette de l'ancien. Frais inclus, le surcoût médian
passe de + 35,7 % à + 29,4 %. Les taux sont des mesures DAX à part : un seul endroit à modifier.

**Granularité.** Courbe annuelle seulement : environ 80 ventes neuves par trimestre pour tout
le département, quelques-unes par commune.

**Maisons.** Aucune comparaison fiable (19 ventes de maisons neuves en 24 mois) : le texte
dynamique l'annonce explicitement.

## D-018 Budget : prix pour votre surface et classement

**Décision.** Prix pour votre surface = prix médian au m² de la commune sur 24 mois × surface choisie.
Classement : d'abord les communes accessibles, de la plus chère à la moins chère (la meilleure
commune que permet le budget), puis les communes hors budget, du plus petit au plus grand dépassement.

**Limite.** Le prix au m² diminue avec la surface ; la médiane toutes surfaces confondues donne une
estimation optimiste pour les petites surfaces, prudente pour les grandes.

## D-019 Navigation et cohérence entre pages

- Les segments Appartement / Maison sont synchronisés sur les quatre pages : le rapport suit un
  acquéreur qui cherche un type de bien. Le segment Ancien / Neuf n'est pas synchronisé sur la page
  Neuf ou ancien, qui compare justement les deux.
- La fiche commune est une page d'extraction (clic droit sur une commune). Champs d'extraction :
  nom et code de la commune, pour que la carte (code) et les tableaux (nom) y mènent tous.
  « Garder tous les filtres » est désactivé : sinon la matrice par type de bien, volontairement
  indépendante des segments, serait filtrée elle aussi.
- Une seule exception aux segments sur une page, et elle est annoncée dans le titre du visuel.
- Grille commune à toutes les pages : 1920 × 1080, marges de 24 px, 12 px entre les blocs.
- Notes de méthode affichées sur les pages Neuf ou ancien et Fiche commune, où les calculs sont
  les moins intuitifs ; pour les autres pages, la méthode est dans le README.
- Mention sur chaque page : projet personnel, données publiques, sans lien avec le Département
  des Yvelines, dont le rapport reprend les couleurs.
