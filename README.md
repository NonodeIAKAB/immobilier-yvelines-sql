# Immobilier dans les Yvelines : qui a tenu sa valeur après la hausse des taux ?

Je vis dans les Yvelines, et je vois des programmes neufs sortir de terre partout. Pourtant,
on entend que l'immobilier s'est effondré depuis la hausse des taux. J'ai voulu vérifier
avec les données des notaires : qu'est-ce qui a vraiment baissé, et où ?

> **English summary.** SQL analysis (DuckDB) of 117,635 real-estate transactions in the Yvelines
> département (France, 2021-2025, open data "DVF"). Question: which properties and towns held
> their value after the 2022-2023 interest-rate hike? Key findings: resale flats held up better
> than houses (−3.5 % vs −5.4 % per m²); new-build sales collapsed by 90 % (their price trend cannot be
> measured reliably); the most expensive towns fell the most. The repository documents every data-cleaning
> decision (14 logged decisions, each backed by a reproducible query) and the traps of this dataset
> (prices repeated across rows, duplicated premises, mix effects, small samples).
> The cleaned data feeds a separate Power BI project: [immobilier-yvelines-powerbi](https://github.com/NonodeIAKAB/immobilier-yvelines-powerbi).

**Question métier.** Dans les Yvelines, quels biens et quelles communes ont le mieux tenu leur
valeur depuis la hausse des taux de crédit ? Le neuf ou l'ancien ? Les appartements ou les maisons ?

**Outils.** SQL (DuckDB), Git. Toute l'analyse est en SQL, du fichier brut au résultat.

**Projet lié.** Les ventes nettoyées ici alimentent un dashboard Power BI destiné aux acquéreurs :
[immobilier-yvelines-powerbi](https://github.com/NonodeIAKAB/immobilier-yvelines-powerbi).

> **À lire avant les résultats : ce que l'analyse couvre, et ce qu'elle ne couvre pas.**
> - **Une vente = un logement.** Les ventes de plusieurs logements sont exclues (D-005), dont les
>   **programmes neufs vendus en bloc** à des bailleurs ou à des investisseurs : environ 13 % des
>   logements neufs vendus avant la hausse des taux, 19 % après. Les ventes en bloc ont elles aussi
>   chuté (467 logements, puis 154) : la baisse du neuf n'est pas un simple report vers les
>   investisseurs (D-013).
> - **Les maisons construites par des particuliers** sur leur propre terrain ne figurent pas dans
>   le neuf : les DVF enregistrent la vente du terrain, pas la construction.
> - **Les prix du neuf ne sont pas comparés commune par commune** : une médiane exige au moins
>   30 ventes dans chaque période (D-010), et seules 5 communes atteignent ce seuil pour le neuf.
>   Les volumes, eux, sont des comptages exacts et couvrent toutes les communes.
> - Une VEFA est signée **avant** la construction : les chantiers visibles aujourd'hui ont souvent
>   été vendus un à deux ans plus tôt.

---

## Résultats clés

Comparaison des prix médians au m² entre **2021-2022** (avant la hausse des taux) et **2024-2025**
(après). 2023, année de transition, est exclue de la comparaison.

**1. Les appartements anciens ont mieux résisté que les maisons anciennes.**

| Ancien | Avant | Après | Variation |
|---|---|---|---|
| Appartements | 4 063 €/m² | 3 920 €/m² | **− 3,5 %** |
| Maisons | 3 976 €/m² | 3 760 €/m² | **− 5,4 %** |

**2. Les ventes de neuf se sont effondrées ; leur prix n'est pas mesurable de façon fiable.**
Il se vend **dix fois moins** d'appartements neufs (VEFA) en 2025 qu'en 2021 (163 ventes contre
1 611). Leur prix médian départemental bouge peu (4 937 → 4 847 €/m²), mais il compare des
programmes différents, situés dans des communes différentes : seules 5 communes comptent au moins
30 ventes neuves dans chaque période, et toutes changent fortement de taille de logement.
Ce chiffre ne permet donc pas de conclure que le neuf a tenu ses prix.

**3. Le marché de l'ancien a touché son point bas en 2024, puis il est reparti.**

| Nombre de ventes d'appartements (indice 100 en 2021) | 2021 | 2022 | 2023 | 2024 | 2025 |
|---|---|---|---|---|---|
| Ancien | 100 | 97 | 73 | **63** | 74 |
| Neuf | 100 | 83 | 59 | 30 | **10** |

**4. Le haut de gamme a décroché.** Les communes réparties en quatre groupes selon leur prix avant
la hausse des taux : le quart le plus cher baisse nettement plus que les autres (appartements
− 6,3 % contre − 3,7 % pour le quart le moins cher ; maisons − 7,6 % contre − 5,4 %).

**5. Classement des communes.** En tête, **Verneuil-sur-Seine** (appartements anciens, + 9,0 %,
plus de 200 ventes par période, surface des biens vendus inchangée). Plus fortes baisses :
Louveciennes, Conflans-Sainte-Honorine, Croissy-sur-Seine (appartements) ; Bougival,
Carrières-sur-Seine, Le Chesnay-Rocquencourt (maisons). Classement complet, avec ses alertes de
fiabilité : [`resultats/classement_communes.csv`](resultats/classement_communes.csv).

---

## Ce que je pensais, et ce que les données ont dit

Trois fois, j'ai cru tenir un résultat. Trois fois, une requête de plus m'a fait changer d'avis.

**Les communes pas chères auraient mieux résisté.** En voyant Verneuil-sur-Seine en tête du
classement (+ 9 %, avec des prix autour de 2 750 €/m²), j'ai pensé à un report des acheteurs
vers les communes abordables. Puis j'ai regardé le bas du classement : Mantes-la-Jolie, encore
moins chère, fait partie des plus fortes baisses. Un exemple ne prouve rien. J'ai donc découpé
toutes les communes en quatre groupes de prix (`NTILE`) : ce n'est pas le bas de gamme qui a
tenu, c'est le haut de gamme qui a décroché.

**Le neuf aurait tenu ses prix.** Au niveau du département, le prix médian du neuf ne baisse
que de 1,8 %. L'histoire était tentante : les promoteurs vendent moins, mais ne bradent pas.
Sauf que je vois des chantiers partout dans ma commune, et qu'elle n'apparaissait nulle part
dans l'analyse du neuf. En creusant, seules 5 communes ont assez de ventes neuves pour comparer
avant et après, et dans les 5, la taille des logements vendus change complètement. Le chiffre
départemental compare des programmes différents, à des endroits différents. J'ai retiré cette
conclusion.

**La construction se serait reportée vers les investisseurs.** Je me suis dit que les
programmes vendus en bloc à des bailleurs, exclus de mon périmètre, expliquaient peut-être
la chute. Je les ai comptés : environ 13 % des logements neufs avant la hausse des taux,
19 % après, et ils ont chuté eux aussi (467 logements, puis 154). Pas de report, donc.

Ce que j'en retiens : un résultat qui raconte une belle histoire mérite une requête de
vérification de plus, pas de moins.

---

## Les données

[Demandes de valeurs foncières géolocalisées](https://www.data.gouv.fr/fr/datasets/demandes-de-valeurs-foncieres-geolocalisees/)
(DVF, DGFiP / Etalab) : toutes les ventes immobilières enregistrées par les notaires.
Périmètre : département des Yvelines (78), 2021 à 2025, **294 371 lignes, 117 635 ventes**.

**Les données ne sont pas publiées dans ce dépôt.** Les conditions de réutilisation des DVF
interdisent leur indexation par les moteurs de recherche. Le dépôt contient le code, la documentation
et des résultats agrégés par commune ; l'analyse se reconstruit à partir des fichiers publics
(voir [Reproduire l'analyse](#reproduire-lanalyse)).

---

## Les pièges des DVF, et comment ils sont traités

Les DVF ne se lisent pas « une ligne = une vente ». Chaque piège ci-dessous fausse les résultats
sans provoquer d'erreur ; chacun est documenté dans le [journal des décisions](docs/decision_log.md).

| Piège | Effet si on l'ignore | Traitement |
|---|---|---|
| Une vente occupe plusieurs lignes, et son prix est répété sur chacune | Un `SUM` surestime le montant des ventes d'un facteur 4 à 5 | Une ligne par vente avant tout calcul (D-004) |
| Chaque local est répété autant de fois que la parcelle a de natures de sol | Surface doublée, prix au m² divisé par deux | Dédoublonnage des locaux (D-003) |
| Échanges, ventes en bloc, terrains, parkings vendus seuls | Prix sans rapport avec le marché d'un logement | Entonnoir de 5 règles, 117 635 → 87 521 ventes (D-002, D-005) |
| Prix au m² aberrants (jusqu'à 3,8 M€/m²) | Médianes faussées | Bornes 500 à 20 000 €/m², validées par percentiles et test de sensibilité (D-006) |
| Moyenne tirée par les biens d'exception | La moyenne inverse le classement maisons / appartements | Médiane partout (D-007) |
| Part du neuf divisée par trois après la hausse des taux | La médiane d'ensemble baisse sans que les prix aient bougé | Neuf et ancien toujours séparés (D-008) |
| Biens vendus plus petits d'une période à l'autre | + 21,6 % de prix au m² pour une maison à prix quasi stable | Alerte quand la surface médiane varie de plus de 10 % (D-009) |
| Communes avec quelques ventes seulement | Variations de − 81 % à + 196 % dues au hasard | Seuil de 30 ventes par période, justifié par les données (D-010) |

---

## Pipeline

```mermaid
flowchart TB
    A[Fichiers DVF<br/>294 371 lignes] --> B[dvf_brut]
    B --> C[logements_par_vente<br/>locaux dédoublonnés]
    B --> D[ventes<br/>1 ligne par vente<br/>117 635]
    C --> D
    D --> E[ventes_motif<br/>règles R1 à R5]
    E --> F[87 521 ventes retenues]
    F --> G[Analyses<br/>prix, volumes, communes]
```

| Règle | Ventes exclues |
|---|---|
| R1 Nature hors marché (échange, adjudication, terrain à bâtir…) | 1 028 |
| R2 Ligne hors marché mêlée à une vente (règle de sécurité, D-002) | 0 |
| R3 Pas exactement un logement (terrains, parkings, immeubles) | 28 603 |
| R5 Surface absente | 2 |
| R4 Prix au m² aberrant | 481 |
| **Ventes retenues** | **87 521 (74,4 %)** |

---

## Structure du dépôt

```
sql/
├── 00_dvf_brut.sql                 vue sur les fichiers bruts
├── 01_logements_par_vente.sql      dédoublonnage des locaux
├── 02_ventes.sql                   une ligne par vente, période, prix au m²
├── 03_ventes_motif.sql             règles d'exclusion R1 à R5
└── analyses/
    ├── evolution_prix_m2.sql       prix par année, neuf / ancien
    ├── evolution_volumes.sql       volumes et indice base 100
    ├── classement_communes.sql     classement avec alertes de fiabilité
    ├── variation_par_niveau_de_prix.sql   décrochage du haut de gamme
    └── ...                         une requête de vérification par décision
├── export/
│   └── export_powerbi.sql          ventes et communes en Parquet, pour le projet Power BI
└── controle/
    └── controle_noms_communes.sql  un nom par code INSEE dans l'export
docs/
└── decision_log.md                 14 décisions, chacune prouvée par une requête
resultats/
└── classement_communes.csv         classement complet (agrégé par commune)
```

---

## Ce que ce projet montre en SQL

- **Modélisation** : changement de grain maîtrisé (ligne brute → local → vente → commune),
  contrôles de cohérence à chaque étape.
- **CTE en étages** : chaque étage fait une seule chose et documente son grain.
- **Agrégats conditionnels** : `COUNT(*) FILTER (WHERE …)`, `SUM(CASE WHEN …)`.
- **Statistiques** : `PERCENTILE_CONT` (médiane, quartiles, percentiles), seuils justifiés par
  des tests de sensibilité.
- **Fonctions de fenêtre** : `LAG`, `FIRST_VALUE` (indice base 100), `RANK`, `NTILE`.
- **Portabilité** : SQL standard ; les tolérances propres à DuckDB (alias dans `HAVING`,
  virgules finales) sont évitées.

---

## Reproduire l'analyse

Prérequis : [DuckDB](https://duckdb.org/) (CLI, version 1.x).

**1. Télécharger les données** (PowerShell, depuis la racine du projet) :

```powershell
New-Item -ItemType Directory -Force data/raw
foreach ($annee in 2021..2025) {
    Invoke-WebRequest "https://files.data.gouv.fr/geo-dvf/latest/csv/$annee/departements/78.csv.gz" `
        -OutFile "data/raw/dvf_${annee}_78.csv.gz"
}
```

**2. Construire les vues**, depuis la racine du projet :

```
duckdb dvf.duckdb
.read sql/00_dvf_brut.sql
.read sql/01_logements_par_vente.sql
.read sql/02_ventes.sql
.read sql/03_ventes_motif.sql
```

**3. Lancer une analyse**, par exemple : `.read sql/analyses/classement_communes.sql`.
Chaque fichier indique dans son en-tête le résultat attendu, pour vérifier la reproduction.

**4. Préparer les données du dashboard** (optionnel) : créer le dossier `export/` à la racine,
puis `.read sql/export/export_powerbi.sql`. Les deux fichiers Parquet produits restent en local (D-000).

Les fichiers `geo-dvf/latest` sont mis à jour par Etalab : des chiffres légèrement différents
peuvent apparaître après une mise à jour. Résultats de ce dépôt : fichiers téléchargés en
novembre 2026.

---

## Limites

- **Prix nominaux** : non corrigés de l'inflation, la baisse en euros constants est plus forte.
- **Une commune = une voix** dans les comparaisons entre communes, quel que soit son nombre de ventes.
- **Le neuf** : seuls ses volumes sont interprétables. Son prix ne l'est ni par commune
  ni au niveau du département (programmes différents d'une période à l'autre).
- **Pas d'accès aux caractéristiques fines** (étage, état, DPE) : une partie des écarts entre
  communes peut venir de biens différents, malgré les alertes de surface.
- **Piste non traitée** : l'effet d'un parking ou d'une dépendance sur le prix. Les DVF signalent
  la présence d'une dépendance (`a_dependance`) sans dire s'il s'agit d'un parking, d'une cave
  ou d'un garage.

---

## Et ensuite

Si je reprends ce projet, je commencerai par ma question de départ restée sans réponse :
un parking ou une dépendance fait-il tenir la valeur d'un bien ? Ensuite, je corrigerais
les prix de l'inflation, et je regarderais les volumes du neuf commune par commune, sans seuil,
pour voir enfin apparaître les chantiers de ma commune.

---

## La suite : un dashboard pour les acquéreurs

Cette analyse répond à une question fermée. Les questions qu'un acquéreur se pose ensuite
(dans quelle commune acheter avec mon budget, le marché a-t-il fini de baisser, neuf ou ancien)
sont traitées dans un projet Power BI à part, construit sur les mêmes ventes nettoyées :
[immobilier-yvelines-powerbi](https://github.com/NonodeIAKAB/immobilier-yvelines-powerbi).

---

**Auteur** : Arnaud Kamguia, Data Analyst · [LinkedIn](https://www.linkedin.com/in/a-kamguia/)
