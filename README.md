# Immobilier dans les Yvelines : qui a tenu sa valeur après la hausse des taux ?

> **English summary.** SQL analysis (DuckDB) of 117,635 real-estate transactions in the Yvelines
> département (France, 2021-2025, open data "DVF"). Question: which properties and towns held
> their value after the 2022-2023 interest-rate hike? Key findings: resale flats held up better
> than houses (−3.5 % vs −5.4 % per m²); new-build sales collapsed by 90 % (their price trend cannot be
> measured reliably); the most expensive towns fell the most. The repository documents every data-cleaning
> decision (13 logged decisions, each backed by a reproducible query) and the traps of this dataset
> (prices repeated across rows, duplicated premises, mix effects, small samples).

**Question métier.** Dans les Yvelines, quels biens et quelles communes ont le mieux tenu leur
valeur depuis la hausse des taux de crédit ? Le neuf ou l'ancien ? Les appartements ou les maisons ?

**Outils.** SQL (DuckDB), Git. Toute l'analyse est en SQL, du fichier brut au résultat.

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
flowchart LR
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
docs/
└── decision_log.md                 13 décisions, chacune prouvée par une requête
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

Les fichiers `geo-dvf/latest` sont mis à jour par Etalab : des chiffres légèrement différents
peuvent apparaître après une mise à jour. Résultats de ce dépôt : fichiers téléchargés en
novembre 2026.

---

## Limites

- **Prix nominaux** : non corrigés de l'inflation, la baisse en euros constants est plus forte.
- **Une commune = une voix** dans les comparaisons entre communes, quel que soit son nombre de ventes.
- **Le neuf** n'est interprétable qu'au niveau du département : trop peu de ventes par commune.
- **Pas d'accès aux caractéristiques fines** (étage, état, DPE) : une partie des écarts entre
  communes peut venir de biens différents, malgré les alertes de surface.
- **Piste non traitée** : l'effet d'un parking ou d'une dépendance sur le prix. Les DVF signalent
  la présence d'une dépendance (`a_dependance`) sans dire s'il s'agit d'un parking, d'une cave
  ou d'un garage.

---

**Auteur** : Arnaud Kamguia, Data Analyst · [LinkedIn](LIEN_A_COMPLETER)
