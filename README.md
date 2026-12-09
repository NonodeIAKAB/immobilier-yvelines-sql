# Immobilier dans les Yvelines : qui a tenu sa valeur après la hausse des taux ?

Je vis dans les Yvelines, et je vois des programmes neufs sortir de terre partout. Pourtant,
on entend que l'immobilier s'est effondré depuis la hausse des taux. J'ai voulu vérifier
avec les données des notaires : qu'est-ce qui a vraiment baissé, et où ?

> **English summary.** SQL analysis (DuckDB) and Power BI report on 117,635 real-estate transactions
> in the Yvelines département (France, 2021-2025, open data "DVF"). Question: which properties and towns
> held their value after the 2022-2023 interest-rate hike? Key findings: resale flats held up better
> than houses (−3.5 % vs −5.4 % per m²); new-build sales collapsed by 90 %; the most expensive towns fell
> the most; within the same town, a new flat costs about 29 % more than a resale one once purchase fees
> are included. The repository documents every data-cleaning and reporting decision (19 logged decisions,
> each backed by a reproducible query) and the traps of this dataset (prices repeated across rows,
> duplicated premises, mix effects, small samples).

**Question métier.** Dans les Yvelines, quels biens et quelles communes ont le mieux tenu leur
valeur depuis la hausse des taux de crédit ? Le neuf ou l'ancien ? Les appartements ou les maisons ?

**Outils.** SQL (DuckDB) pour le nettoyage et l'analyse, Power BI (DAX, format PBIP) pour le rapport
interactif, Git. Tous les chiffres du rapport sont recalculés à partir des ventes et rapprochés du SQL.

> **À lire avant les résultats : ce que l'analyse couvre, et ce qu'elle ne couvre pas.**
> - **Une vente = un logement.** Les ventes de plusieurs logements sont exclues (D-005), dont les
>   **programmes neufs vendus en bloc** à des bailleurs ou à des investisseurs : environ 13 % des
>   logements neufs vendus avant la hausse des taux, 19 % après. Les ventes en bloc ont elles aussi
>   chuté (467 logements, puis 154) : la baisse du neuf n'est pas un simple report vers les
>   investisseurs (D-013).
> - **Les maisons construites par des particuliers** sur leur propre terrain ne figurent pas dans
>   le neuf : les DVF enregistrent la vente du terrain, pas la construction.
> - **L'évolution du prix du neuf n'est pas mesurée commune par commune** : une médiane exige au
>   moins 30 ventes dans chaque période (D-010), et seules 5 communes atteignent ce seuil pour le neuf.
>   Les volumes, eux, sont des comptages exacts et couvrent toutes les communes. Le rapport Power BI
>   compare en revanche le **niveau** du neuf et de l'ancien sur une même période, commune par commune,
>   en signalant les comparaisons fragiles (D-017).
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

## Le rapport Power BI

Le SQL répond à une question fermée : qu'est-ce qui a baissé, et où. Le rapport répond aux
questions qu'un acquéreur se pose ensuite, en partant des mêmes ventes nettoyées :
**dans quelle commune acheter avec mon budget ? Le marché a-t-il fini de baisser ?
Neuf ou ancien ?**

Quatre pages, avec les mêmes boutons Ancien / Neuf et Appartement / Maison.

**Vue d'ensemble.** Une carte des 259 communes, colorée par rapport au prix médian du département
(100 = médiane des Yvelines), les indicateurs des 12 derniers mois et l'évolution depuis 2021.
Un clic sur une commune met toute la page à son échelle. Le texte « À retenir » est écrit par une
mesure DAX et change avec la sélection.

![Vue d'ensemble](docs/captures/vue_ensemble.png)

**Communes.** L'utilisateur indique son budget et la surface qu'il cherche. La carte montre les
communes accessibles, le tableau les classe : d'abord les plus chères encore dans le budget,
puis celles qui le dépassent le moins. Les communes de moins de 30 ventes restent dans la liste,
grisées.

![Communes](docs/captures/communes.png)

**Neuf ou ancien ?** Le surcoût du neuf, calculé dans chaque commune puis résumé par la médiane,
frais d'acquisition inclus. Chaque barre indique si la comparaison est fiable.

![Neuf ou ancien](docs/captures/neuf_ou_ancien.png)

**Fiche commune.** Accessible par clic droit sur une commune, depuis n'importe quelle page :
indicateurs, rang parmi les communes, évolution comparée au département, et un tableau des quatre
marchés de la commune (appartements et maisons, ancien et neuf).

![Fiche commune](docs/captures/fiche_commune.png)

### Ce que le rapport ajoute à l'analyse SQL

**Le marché s'est ajusté par les volumes, pas par les prix.** Appartements anciens, 2025 :
3 938 €/m², soit − 5,5 % depuis 2022, alors que le nombre de ventes a reculé de 23,8 %.
En 2025, les ventes repartent (+ 17,6 % sur un an) sans hausse marquée des prix (+ 1,3 %).

**À commune égale, le neuf coûte bien plus cher qu'il n'y paraît.** Les médianes du département
donnent + 23,6 % pour un appartement neuf. Commune par commune, l'écart médian est de + 35,7 %.
Le neuf se vend surtout là où l'ancien est moins cher que la moyenne, et la moyenne départementale
le cache. Frais d'acquisition inclus (7,5 % dans l'ancien, 2,5 % dans le neuf), il reste + 29,4 %.
Sur les 13 communes où la comparaison est fiable, l'écart va de + 11 % à + 52 %.

**Les prix du neuf ont peu bougé.** De 2022 à 2025, le prix médian des appartements neufs varie
de − 0,8 %, celui de l'ancien de − 5,5 % : l'écart s'est creusé.

### Comment le rapport est construit

- **Modèle en étoile** : les ventes une par une (une médiane ne s'additionne pas, il faut la
  recalculer à chaque filtre), une table des communes et une table de dates en DAX (D-015).
- **Une soixantaine de mesures DAX**, rangées par dossier. Les règles du SQL y sont reprises : neuf et ancien jamais
  mélangés (la mesure de prix renvoie un résultat vide sinon), seuils de fiabilité calculés sur la
  même période que l'indicateur (D-016).
- **Textes dynamiques** : titres, « À retenir » et notes de méthode sont des mesures. Elles testent
  d'abord ce qui rendrait la conclusion fausse (aucune vente, moins de 30 ventes, comparaison
  indicative) et n'écrivent la conclusion qu'en dernier.
- **Contrôle** : une page cachée et `sql/controle/` rapprochent les chiffres du rapport de ceux
  de DuckDB.
- **Format PBIP** : le rapport et le modèle sont des fichiers texte (TMDL, JSON) versionnés dans Git.
  Les données importées (`cache.abf`) et l'export Parquet n'en sortent pas (D-000).

Un bug trouvé en route : le nom des communes était pris avec `MIN(nom_commune)`. Une seule ligne
sur plus de 2 000 suffisait à afficher Maisons-Laffitte sous le nom de sa voisine. Le classement
avait un rang manquant, c'est ce qui l'a révélé (D-014).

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
├── analyses/
│   ├── evolution_prix_m2.sql       prix par année, neuf / ancien
│   ├── evolution_volumes.sql       volumes et indice base 100
│   ├── classement_communes.sql     classement avec alertes de fiabilité
│   ├── variation_par_niveau_de_prix.sql   décrochage du haut de gamme
│   └── ...                         une requête de vérification par décision
├── export/
│   └── export_powerbi.sql          ventes et communes au format Parquet pour Power BI
└── controle/                       rapprochement des chiffres du rapport avec le SQL
powerbi/
├── immobilier_yvelines.pbip        rapport Power BI (format projet, fichiers texte)
├── theme/                          thème du rapport
└── geo/communes_78.json            contours des communes (TopoJSON)
docs/
├── decision_log.md                 19 décisions, chacune justifiée par une requête ou un contrôle
└── captures/                       captures du rapport
resultats/
└── classement_communes.csv         classement complet (agrégé par commune)
```

---

## Ce que ce projet montre

- **Modélisation** : changement de grain maîtrisé (ligne brute → local → vente → commune),
  contrôles de cohérence à chaque étape.
- **CTE en étages** : chaque étage fait une seule chose et documente son grain.
- **Agrégats conditionnels** : `COUNT(*) FILTER (WHERE …)`, `SUM(CASE WHEN …)`.
- **Statistiques** : `PERCENTILE_CONT` (médiane, quartiles, percentiles), seuils justifiés par
  des tests de sensibilité.
- **Fonctions de fenêtre** : `LAG`, `FIRST_VALUE` (indice base 100), `RANK`, `NTILE`.
- **Portabilité** : SQL standard ; les tolérances propres à DuckDB (alias dans `HAVING`,
  virgules finales) sont évitées.
- **DAX** : `CALCULATE` et changement de contexte, fenêtres glissantes (`DATESBETWEEN`, `EDATE`),
  `MEDIANX`, `RANKX` sur toutes les communes, gestion des valeurs vides, textes générés.
- **Conception de rapport** : paramètres de simulation, page d'extraction, interactions réglées
  visuel par visuel, segments synchronisés, fiabilité affichée à côté de chaque chiffre.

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

**4. Ouvrir le rapport Power BI.** Créer le dossier `export/` à la racine, puis dans DuckDB :
`.read sql/export/export_powerbi.sql`. Ouvrir `powerbi/immobilier_yvelines.pbip` dans Power BI Desktop,
puis **Transformer les données** › paramètre `DossierDonnees` : indiquer le chemin du dossier `export/`
(avec la barre oblique finale), et **Actualiser**.

Les fichiers `geo-dvf/latest` sont mis à jour par Etalab : des chiffres légèrement différents
peuvent apparaître après une mise à jour. Résultats de ce dépôt : fichiers téléchargés en
novembre 2026.

---

## Limites

- **Prix nominaux** : non corrigés de l'inflation, la baisse en euros constants est plus forte.
- **Une commune = une voix** dans les comparaisons entre communes, quel que soit son nombre de ventes.
- **Le neuf** : l'évolution de son prix n'est interprétable ni par commune ni au niveau du
  département (programmes différents d'une période à l'autre). Seuls ses volumes, et l'écart avec
  l'ancien sur une même période, le sont.
- **Pas d'accès aux caractéristiques fines** (étage, état, DPE) : une partie des écarts entre
  communes peut venir de biens différents, malgré les alertes de surface.
- **Frais d'acquisition** : taux moyens (7,5 % dans l'ancien, 2,5 % dans le neuf). Le montant réel
  dépend du prix, du département et de la situation de l'acheteur (les primo-accédants sont exonérés
  de la hausse des droits de mutation de 2025).
- **Prix pour votre surface** : la médiane toutes surfaces confondues est optimiste pour les petites
  surfaces et prudente pour les grandes, le prix au m² baissant avec la taille du logement.
- **Maisons neuves** : presque absentes des DVF (19 ventes en 24 mois). Seules y figurent les maisons
  vendues sur plan par un promoteur ; une maison construite par son propriétaire n'apparaît que
  comme l'achat d'un terrain.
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

**Auteur** : Arnaud Kamguia, Data Analyst · [LinkedIn](https://www.linkedin.com/in/a-kamguia/)
