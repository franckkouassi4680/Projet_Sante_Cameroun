# 🏥 Analyse des consultations de santé — Cameroun

![R](https://img.shields.io/badge/R-4.6-276DC3?logo=r&logoColor=white)
![Shiny](https://img.shields.io/badge/Shiny-dashboard-0F766E?logo=rstudio&logoColor=white)
![bslib](https://img.shields.io/badge/UI-bslib%20%2F%20Bootstrap%205-2563EB)
![Status](https://img.shields.io/badge/status-completed-059669)

Pipeline complet d'analyse de données en R — **du fichier brut au dashboard
interactif** — appliqué à un jeu de données simulé de consultations dans des
centres de santé répartis sur les 10 régions du Cameroun.

Le projet suit le workflow standard d'un data analyst : **import → exploration
→ nettoyage → transformation → analyse business → visualisation → statistiques
descriptives → dashboard → reporting → recommandations.**

![Vue d'ensemble du dashboard](screenshots/01_vue_ensemble.png)

## Sommaire

- [Contexte](#contexte)
- [Qualité des données brutes](#qualité-des-données-brutes)
- [Méthodologie](#méthodologie)
- [Résultats clés](#résultats-clés)
- [Dashboard](#dashboard)
- [Stack technique](#stack-technique)
- [Structure du projet](#structure-du-projet)
- [Installation et exécution](#installation-et-exécution)
- [Déploiement (Posit Cloud / Connect / shinyapps.io)](#déploiement-posit-cloud--connect--shinyappsio)
- [Rapport et recommandations](#rapport-et-recommandations)

## Contexte

Une organisation de santé publique collabore avec le ministère de la santé du
Cameroun. Les centres de santé collectent des données de consultations, mais
— comme souvent en entreprise — **les données brutes sont sales** : valeurs
manquantes, doublons, fautes de frappe, catégories incohérentes, formats de
date mixtes et valeurs aberrantes.

Ce projet transforme ces données brutes en connaissances exploitables :
`dirty data → clean data → business insights`, avec à la clé un dashboard
interactif destiné à des décideurs non techniques.

## Qualité des données brutes

Jeu de données : **10 300 consultations**, 12 variables (région, district,
centre, âge, genre, diagnostic, coût du traitement, disponibilité des
médicaments, type de consultation, statut d'assurance...).

| Problème détecté | Ampleur | Traitement appliqué |
|---|---|---|
| Doublons | 296 lignes strictement dupliquées + 4 doublons logiques | Suppression, conservation de la 1ʳᵉ occurrence |
| Région manquante / incohérente | 518 valeurs manquantes + variantes (`LITTORAL`, `sud ouest`, `Ctr`...) | Reconstruction fiable à partir du district (1 district = 1 région) |
| Genre incohérent | `Male/male/M/Masculin`, `Female/female/F/Feminin` | Standardisation en `Homme` / `Femme` |
| Dates au format mixte | Mélange `AAAA-MM-JJ` et `JJ/MM/AAAA` | Détection automatique du format et conversion en type `Date` |
| Âges invalides | Valeurs négatives (`-5`) ou impossibles (`140`, `222` ans) | Invalidées (`NA`), jamais imputées arbitrairement |
| Coûts invalides | Valeurs négatives (`-100`) et sentinelles extrêmes (`9999`, `50000`) | Invalidées (`NA`), jamais imputées arbitrairement |
| Diagnostic / assurance manquants | 800 et 520 valeurs manquantes | Recodés en catégorie explicite `Non renseigné` |

**Résultat :** 10 300 → **10 000 consultations fiables** (97,1 % de
conservation), documenté dans `data/clean/rapport_nettoyage.md`.

## Méthodologie

Pipeline reproductible en 6 scripts R (`scripts/`), orchestré par
`scripts/run_all.R` :

| Étape | Script | Rôle |
|---|---|---|
| 1–2 | `01_import_exploration.R` | Import + audit systématique de chaque colonne |
| 3 | `02_nettoyage.R` | Correction documentée de chaque anomalie |
| 4 | `03_transformation.R` | Variables dérivées : tranche d'âge, saison, catégories de coût... |
| 5 | `04_analyse_business.R` | Réponses chiffrées à 10 questions métier |
| 6 | `05_visualisation.R` | 8 graphiques `ggplot2` exportés dans `figures/` |
| 7 | `06_stats_descriptives.R` | Statistiques descriptives + test du Khi-deux |
| 8 | `dashboard/app.R` | Dashboard Shiny interactif |
| 9–10 | `rapport/rapport_final.Rmd` | Rapport HTML : synthèse + recommandations |

## Résultats clés

- **10 000** consultations analysées sur **10 régions** et plus de 250 centres de santé
- **Adamaoua** concentre le plus de consultations (1 068, 10,7 %)
- **Anémie** est le diagnostic le plus fréquent (1 121 cas, 11,8 %)
- **18,0 %** des consultations sont marquées par une rupture de stock de médicaments — la région **Est** est la plus touchée (20,1 %)
- **61,6 %** des patients n'ont aucune couverture d'assurance santé
- Le paludisme est **1,9× plus fréquent en saison des pluies** (690 cas) qu'en saison sèche (363 cas), confirmant la saisonnalité attendue
- Un test du Khi-deux (diagnostic × région, p = 0,101) **ne montre pas** de différence statistiquement significative du profil épidémiologique entre régions : les mêmes pathologies dominent partout, ce qui plaide pour un socle de prévention national commun plutôt que 10 stratégies régionales distinctes

Le détail complet (10 questions métier, tables de synthèse) est dans
`data/synthese/` et dans le [rapport final](rapport/rapport_final.html).

## Dashboard

Dashboard Shiny professionnel avec une charte graphique inspirée du domaine
de la santé (sarcelle/bleu clinique, blanc, alertes en corail), construit
avec `bslib` (Bootstrap 5), `plotly` et `DT`. Filtres persistants (période,
région, genre, type de consultation, statut d'assurance) appliqués à tous les
onglets.

<table>
<tr>
<td width="50%">

**Analyse régionale**
![Analyse régionale](screenshots/02_analyse_regionale.png)

</td>
<td width="50%">

**Diagnostics & épidémiologie**
![Diagnostics](screenshots/03_diagnostics.png)

</td>
</tr>
<tr>
<td width="50%">

**Ressources & Assurance**
![Ressources et assurance](screenshots/04_ressources_assurance.png)

</td>
<td width="50%">

**Données filtrables et exportables**
![Données](screenshots/05_donnees.png)

</td>
</tr>
</table>

## Stack technique

- **R** 4.6 — `tidyverse`, `lubridate`, `janitor`, `scales`
- **Shiny** + **bslib** (Bootstrap 5) pour le dashboard
- **plotly** pour les graphiques interactifs, **DT** pour les tableaux
- **shinyWidgets** pour les filtres
- **rmarkdown** / **knitr** pour le rapport HTML
- **rsconnect** pour le déploiement cloud

## Structure du projet

```
PROJET_R/
├── data/
│   ├── raw/sante_cameroun_raw.csv          # données brutes (10 300 lignes, "sales")
│   ├── clean/                              # données nettoyées + transformées
│   └── synthese/                           # tables de réponses aux questions métier
├── scripts/                                # pipeline R (00 à 06 + run_all.R)
├── figures/                                # 8 graphiques exportés (.png)
├── dashboard/
│   ├── app.R                               # dashboard Shiny
│   ├── www/styles.css                      # charte graphique santé
│   ├── data/clean/...rds                   # copie des données bundlée pour le déploiement
│   └── manifest.json                       # manifeste de déploiement (Posit Cloud/Connect)
├── rapport/
│   ├── rapport_final.Rmd                   # rapport source
│   └── rapport_final.html                  # rapport généré
├── screenshots/                            # captures d'écran utilisées dans ce README
└── README.md
```

## Installation et exécution

Prérequis : [R](https://cran.r-project.org/) ≥ 4.3 (idéalement avec
[RStudio](https://posit.co/download/rstudio-desktop/)).

```r
# 1. Depuis la racine du projet : installe les packages et exécute tout le pipeline
source("scripts/run_all.R")

# 2. Lance le dashboard interactif
shiny::runApp("dashboard")

# 3. (Optionnel) Génère le rapport HTML
rmarkdown::render("rapport/rapport_final.Rmd")
```

## Déploiement (Posit Cloud / Connect / shinyapps.io)

Le dossier `dashboard/` est autonome : il embarque ses propres données
(`dashboard/data/clean/`) et son CSS (`dashboard/www/`), donc il peut être
déployé tel quel, indépendamment du reste du dépôt.

Un `dashboard/manifest.json` est déjà généré (via `rsconnect::writeManifest()`)
et liste les 85 dépendances R capturées. Pour déployer :

**Depuis Posit Cloud** — créer un projet à partir de ce dépôt GitHub (ou
importer le dossier `dashboard/`), ouvrir `app.R`, puis cliquer sur
**Publish**. Le `manifest.json` accélère la résolution des dépendances.

**Depuis R (shinyapps.io ou Posit Connect)** :

```r
install.packages("rsconnect")
rsconnect::setAccountInfo(name = "<compte>", token = "<token>", secret = "<secret>")
rsconnect::deployApp("dashboard")
```

Pour régénérer le manifeste après une modification de `app.R` :

```r
rsconnect::writeManifest("dashboard")
```

## Rapport et recommandations

Le [rapport complet](rapport/rapport_final.html) (HTML, à ouvrir dans un
navigateur) détaille les 10 questions métier, les statistiques descriptives,
et 5 recommandations actionnables pour le ministère : sécurisation de
l'approvisionnement en médicaments dans les régions à fort taux de rupture,
anticipation saisonnière du paludisme, renforcement de la couverture
d'assurance, socle de prévention national commun, et amélioration de la
collecte de données à la source.
