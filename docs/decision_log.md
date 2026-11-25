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

## D-002 Périmètre de l'analyse des prix

Une vente n'entre dans l'analyse des prix que si elle respecte toutes ces règles :

| Règle | Contenu | Pourquoi |
|---|---|---|
| R1 | Nature « Vente » ou « Vente en l'état futur d'achèvement » (priorité D-001) | Seules ces natures ont un prix de marché |
| R2 | Aucune ligne de nature Échange, Adjudication ou Expropriation | Un prix « contaminé » fausse les médianes |
| R3 | Un seul logement (une maison ou un appartement), avec ou sans dépendances | Le prix d'une vente de plusieurs logements ne se répartit pas : pas de prix au m² fiable. Exclut aussi les ventes en bloc |
| R4 | Prix au m² entre 1 000 et 20 000 € (bornes à valider sur les données) | Écarte les prix symboliques et les erreurs de saisie |
| R5 | Surface habitable renseignée | Pas de prix au m² sans surface |

Dans les données, la nature « Échange » s'écrit `Echange` (sans accent) : le code SQL utilise
l'orthographe exacte des données.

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

## À vérifier

- **Couverture de l'année 2021.** La page de téléchargement annonce « DVF 2021 (2nd semestre) »,
  mais le fichier départemental 2021 a une taille comparable à celui de 2022. Vérifier les dates
  minimale et maximale de 2021 avant de fixer la période de référence (2022 seule, ou 2021-2022).

## D-004 Périodes de comparaison

**Constat.** Contrairement à l'étiquette de la page de téléchargement (« 2021, 2nd semestre »),
le fichier départemental 2021 couvre toute l'année : du 2021-01-04 au 2021-12-31, 29 733 ventes,
un volume comparable à 2022 (27 744).

**Décision.** Période « avant la hausse des taux » : 2021-2022. Période « après » : 2024-2025.
2023 est une année de transition, analysée à part. Deux années complètes de chaque côté lissent
les variations d'une année isolée.

**Contexte de marché.** Toutes transactions confondues, le nombre de ventes baisse de 35 %
entre 2022 et 2024, puis remonte de 15 % en 2025.