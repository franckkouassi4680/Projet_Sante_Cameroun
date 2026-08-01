# ==============================================================================
# 06_stats_descriptives.R
# ETAPE 7 : STATISTIQUES DESCRIPTIVES
# Objectif : resumer les donnees (moyenne, mediane, variance, distribution)
# pour comprendre les tendances generales avant le dashboard et le rapport.
# ==============================================================================

source("scripts/00_setup.R")

donnees <- readRDS("data/clean/sante_cameroun_analyse.rds")
dir.create("data/synthese", showWarnings = FALSE)

# ------------------------------------------------------------------------------
# 1. Statistiques descriptives - variables numeriques
# ------------------------------------------------------------------------------

stats_numeriques <- function(x) {
  x <- x[!is.na(x)]
  tibble(
    n         = length(x),
    moyenne   = round(mean(x), 2),
    mediane   = round(median(x), 2),
    ecart_type = round(sd(x), 2),
    variance  = round(var(x), 2),
    min       = round(min(x), 2),
    q1        = round(quantile(x, 0.25), 2),
    q3        = round(quantile(x, 0.75), 2),
    max       = round(max(x), 2),
    asymetrie = round(mean((x - mean(x))^3) / sd(x)^3, 2)  # skewness simple
  )
}

resume_age  <- stats_numeriques(donnees$patient_age)
resume_cout <- stats_numeriques(donnees$treatment_cost)

resume_numerique <- bind_rows(
  mutate(resume_age,  variable = "Age du patient (annees)", .before = 1),
  mutate(resume_cout, variable = "Cout du traitement",       .before = 1)
)

cat("\n================= STATISTIQUES DESCRIPTIVES : VARIABLES NUMERIQUES =================\n")
print(resume_numerique)

write_csv(resume_numerique, "data/synthese/stats_variables_numeriques.csv")

# ------------------------------------------------------------------------------
# 2. Distribution des variables categorielles cles
# ------------------------------------------------------------------------------

distribution_categorielle <- function(data, var) {
  data %>%
    count({{ var }}, name = "n") %>%
    mutate(part_pct = round(100 * n / sum(n), 1)) %>%
    arrange(desc(n))
}

cat("\n================= DISTRIBUTION : region =================\n")
print(distribution_categorielle(donnees, region))

cat("\n================= DISTRIBUTION : genre =================\n")
print(distribution_categorielle(donnees, gender))

cat("\n================= DISTRIBUTION : type de consultation =================\n")
print(distribution_categorielle(donnees, consultation_type))

cat("\n================= DISTRIBUTION : disponibilite medicament =================\n")
print(distribution_categorielle(donnees, medication_available))

cat("\n================= DISTRIBUTION : statut d'assurance =================\n")
print(distribution_categorielle(donnees, insurance_status))

# ------------------------------------------------------------------------------
# 3. Tendance centrale par groupe : cout moyen par type de consultation
# ------------------------------------------------------------------------------

cout_par_type <- donnees %>%
  filter(!is.na(treatment_cost)) %>%
  group_by(consultation_type) %>%
  summarise(
    moyenne = round(mean(treatment_cost), 2),
    mediane = round(median(treatment_cost), 2),
    ecart_type = round(sd(treatment_cost), 2),
    n = n(),
    .groups = "drop"
  ) %>%
  arrange(desc(moyenne))

cat("\n================= COUT PAR TYPE DE CONSULTATION =================\n")
print(cout_par_type)

write_csv(cout_par_type, "data/synthese/stats_cout_par_type_consultation.csv")

# ------------------------------------------------------------------------------
# 4. Test d'association : diagnostic vs region (le profil epidemiologique
#    differe-t-il significativement d'une region a l'autre ?)
# ------------------------------------------------------------------------------

table_diag_region <- donnees %>%
  filter(diagnosis != "Non renseigné") %>%
  count(region, diagnosis) %>%
  pivot_wider(names_from = diagnosis, values_from = n, values_fill = 0) %>%
  column_to_rownames("region")

test_chi2 <- chisq.test(as.matrix(table_diag_region))

cat("\n================= TEST DU KHI-DEUX : diagnostic ~ region =================\n")
cat(sprintf("Statistique X-squared = %.1f | ddl = %d | p-value = %s\n",
            test_chi2$statistic, test_chi2$parameter,
            format.pval(test_chi2$p.value, digits = 3)))
cat(if (test_chi2$p.value < 0.05) {
  "-> Association statistiquement significative : le profil de diagnostics varie selon la region.\n"
} else {
  "-> Pas d'association significative detectee entre region et diagnostic.\n"
})

message("Statistiques descriptives terminees -> data/synthese/")
