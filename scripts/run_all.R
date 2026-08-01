# ==============================================================================
# run_all.R
# Execute l'integralite du pipeline dans l'ordre, du fichier brut aux tableaux
# de synthese exploites par le dashboard et le rapport.
#
# A executer avec le repertoire de travail = racine du projet (PROJET_R),
# par exemple en ouvrant PROJET_R.Rproj dans RStudio puis :
#   source("scripts/run_all.R")
# ==============================================================================

etapes <- c(
  "scripts/01_import_exploration.R",
  "scripts/02_nettoyage.R",
  "scripts/03_transformation.R",
  "scripts/04_analyse_business.R",
  "scripts/05_visualisation.R",
  "scripts/06_stats_descriptives.R"
)

for (etape in etapes) {
  cat("\n\n#######################################################\n")
  cat("### Execution :", etape, "\n")
  cat("#######################################################\n")
  source(etape)
}

cat("\n\nPipeline complet execute avec succes.\n")
cat("-> Donnees propres      : data/clean/sante_cameroun_analyse.csv\n")
cat("-> Tables de synthese   : data/synthese/\n")
cat("-> Graphiques           : figures/\n")
cat("-> Pour lancer le dashboard : shiny::runApp('dashboard')\n")
