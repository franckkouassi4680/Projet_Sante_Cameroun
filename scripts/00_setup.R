# ==============================================================================
# 00_setup.R
# Installation et chargement des packages necessaires a l'ensemble du projet
# ==============================================================================

if (length(getOption("repos")) == 0 || identical(getOption("repos")[["CRAN"]], "@CRAN@")) {
  options(repos = c(CRAN = "https://cloud.r-project.org"))
}

packages <- c(
  "tidyverse",   # dplyr, ggplot2, tidyr, readr, stringr, purrr...
  "lubridate",   # gestion des dates
  "janitor",     # nettoyage noms de colonnes / doublons
  "scales",      # formatage des axes et labels (%, devises...)
  "shiny",       # dashboard interactif
  "bslib",       # theme Bootstrap 5 moderne pour Shiny
  "bsicons",     # icones Bootstrap pour le dashboard
  "plotly",      # graphiques interactifs
  "DT",          # tableaux interactifs
  "shinyWidgets", # widgets UI additionnels (filtres modernes)
  "rmarkdown",   # generation du rapport
  "knitr",       # moteur de rendu du rapport
  "rsconnect"    # deploiement du dashboard (Posit Cloud / Connect / shinyapps.io)
)

installed <- rownames(installed.packages())
a_installer <- setdiff(packages, installed)

if (length(a_installer) > 0) {
  install.packages(a_installer, dependencies = TRUE)
}

invisible(lapply(packages, function(p) suppressPackageStartupMessages(library(p, character.only = TRUE))))

message("Tous les packages sont installes et charges avec succes.")
