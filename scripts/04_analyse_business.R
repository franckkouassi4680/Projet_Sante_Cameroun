# ==============================================================================
# 04_analyse_business.R
# ETAPE 5 : ANALYSE BUSINESS
# Objectif : repondre a des questions metier concretes pour le ministere de
# la sante. Chaque tableau de synthese est exporte dans data/synthese/ pour
# etre reutilise par le rapport (etape 9) et le dashboard (etape 8).
# ==============================================================================

source("scripts/00_setup.R")

donnees <- readRDS("data/clean/sante_cameroun_analyse.rds")

dir.create("data/synthese", showWarnings = FALSE)

# ------------------------------------------------------------------------------
# Q1. Volume de consultations par region
# ------------------------------------------------------------------------------
q1_consultations_region <- donnees %>%
  count(region, name = "nb_consultations") %>%
  arrange(desc(nb_consultations)) %>%
  mutate(part_pct = round(100 * nb_consultations / sum(nb_consultations), 1))

write_csv(q1_consultations_region, "data/synthese/q1_consultations_par_region.csv")

# ------------------------------------------------------------------------------
# Q2. Diagnostics les plus frequents (global + par region)
# ------------------------------------------------------------------------------
q2_diagnostics_global <- donnees %>%
  filter(diagnosis != "Non renseigné") %>%
  count(diagnosis, name = "nb_cas") %>%
  arrange(desc(nb_cas)) %>%
  mutate(part_pct = round(100 * nb_cas / sum(nb_cas), 1))

q2_diagnostics_region <- donnees %>%
  filter(diagnosis != "Non renseigné") %>%
  count(region, diagnosis, name = "nb_cas") %>%
  group_by(region) %>%
  slice_max(nb_cas, n = 3) %>%
  ungroup() %>%
  arrange(region, desc(nb_cas))

write_csv(q2_diagnostics_global, "data/synthese/q2_diagnostics_global.csv")
write_csv(q2_diagnostics_region, "data/synthese/q2_diagnostics_top3_par_region.csv")

# ------------------------------------------------------------------------------
# Q3. Cout du traitement : par region, par diagnostic, par type de consultation
# ------------------------------------------------------------------------------
q3_cout_region <- donnees %>%
  filter(!is.na(treatment_cost)) %>%
  group_by(region) %>%
  summarise(
    cout_moyen   = round(mean(treatment_cost), 2),
    cout_median  = round(median(treatment_cost), 2),
    cout_total   = round(sum(treatment_cost), 0),
    n            = n(),
    .groups = "drop"
  ) %>%
  arrange(desc(cout_total))

q3_cout_diagnostic <- donnees %>%
  filter(!is.na(treatment_cost), diagnosis != "Non renseigné") %>%
  group_by(diagnosis) %>%
  summarise(cout_moyen = round(mean(treatment_cost), 2), n = n(), .groups = "drop") %>%
  arrange(desc(cout_moyen))

write_csv(q3_cout_region, "data/synthese/q3_cout_par_region.csv")
write_csv(q3_cout_diagnostic, "data/synthese/q3_cout_par_diagnostic.csv")

# ------------------------------------------------------------------------------
# Q4. Ruptures de stock (medication_available == "Stockout")
# ------------------------------------------------------------------------------
q4_stockout_region <- donnees %>%
  group_by(region) %>%
  summarise(
    n_total     = n(),
    n_stockout  = sum(est_rupture_stock),
    taux_stockout_pct = round(100 * n_stockout / n_total, 1),
    .groups = "drop"
  ) %>%
  arrange(desc(taux_stockout_pct))

q4_stockout_centre <- donnees %>%
  group_by(facility_name, region) %>%
  summarise(
    n_total    = n(),
    n_stockout = sum(est_rupture_stock),
    taux_stockout_pct = round(100 * n_stockout / n_total, 1),
    .groups = "drop"
  ) %>%
  filter(n_total >= 20) %>%
  arrange(desc(taux_stockout_pct))

write_csv(q4_stockout_region, "data/synthese/q4_stockout_par_region.csv")
write_csv(q4_stockout_centre, "data/synthese/q4_stockout_par_centre.csv")

# ------------------------------------------------------------------------------
# Q5. Couverture d'assurance et impact sur le cout
# ------------------------------------------------------------------------------
q5_assurance <- donnees %>%
  group_by(insurance_status) %>%
  summarise(
    n = n(),
    part_pct = round(100 * n() / nrow(donnees), 1),
    cout_moyen = round(mean(treatment_cost, na.rm = TRUE), 2),
    .groups = "drop"
  )

write_csv(q5_assurance, "data/synthese/q5_assurance.csv")

# ------------------------------------------------------------------------------
# Q6. Profil demographique : diagnostics dominants par tranche d'age
# ------------------------------------------------------------------------------
q6_diagnostic_age <- donnees %>%
  filter(diagnosis != "Non renseigné", tranche_age != "Non renseigné") %>%
  count(tranche_age, diagnosis, name = "nb_cas") %>%
  group_by(tranche_age) %>%
  slice_max(nb_cas, n = 1) %>%
  ungroup()

q6_genre <- donnees %>%
  count(gender, name = "n") %>%
  mutate(part_pct = round(100 * n / sum(n), 1))

write_csv(q6_diagnostic_age, "data/synthese/q6_diagnostic_dominant_par_age.csv")
write_csv(q6_genre, "data/synthese/q6_repartition_genre.csv")

# ------------------------------------------------------------------------------
# Q7. Evolution mensuelle des consultations et saisonnalite du paludisme
# ------------------------------------------------------------------------------
q7_evolution_mensuelle <- donnees %>%
  count(annee, mois_num, mois, name = "nb_consultations") %>%
  arrange(annee, mois_num)

q7_paludisme_saison <- donnees %>%
  filter(diagnosis == "Paludisme") %>%
  count(saison, name = "nb_cas_paludisme")

write_csv(q7_evolution_mensuelle, "data/synthese/q7_evolution_mensuelle.csv")
write_csv(q7_paludisme_saison, "data/synthese/q7_paludisme_par_saison.csv")

# ------------------------------------------------------------------------------
# Q8. Repartition des types de consultation
# ------------------------------------------------------------------------------
q8_type_consultation <- donnees %>%
  count(consultation_type, name = "n") %>%
  mutate(part_pct = round(100 * n / sum(n), 1)) %>%
  arrange(desc(n))

write_csv(q8_type_consultation, "data/synthese/q8_type_consultation.csv")

# ------------------------------------------------------------------------------
# Q9. Centres de sante : classement par volume d'activite
# ------------------------------------------------------------------------------
q9_top_centres <- donnees %>%
  count(facility_name, region, name = "nb_consultations") %>%
  arrange(desc(nb_consultations)) %>%
  slice_head(n = 10)

write_csv(q9_top_centres, "data/synthese/q9_top10_centres.csv")

# ------------------------------------------------------------------------------
# Q10. Poids budgetaire estime par region (cout total)
# ------------------------------------------------------------------------------
q10_budget_region <- q3_cout_region %>%
  mutate(part_budget_pct = round(100 * cout_total / sum(cout_total), 1)) %>%
  select(region, cout_total, part_budget_pct) %>%
  arrange(desc(cout_total))

write_csv(q10_budget_region, "data/synthese/q10_budget_par_region.csv")

# ------------------------------------------------------------------------------
# Synthese console
# ------------------------------------------------------------------------------
cat("\n================= REPONSES AUX QUESTIONS METIER =================\n\n")

cat("Q1. Region avec le plus de consultations :",
    as.character(q1_consultations_region$region[1]),
    sprintf("(%s consultations, %.1f%%)\n", q1_consultations_region$nb_consultations[1],
            q1_consultations_region$part_pct[1]))

cat("Q2. Diagnostic le plus frequent :",
    q2_diagnostics_global$diagnosis[1],
    sprintf("(%s cas, %.1f%%)\n", q2_diagnostics_global$nb_cas[1], q2_diagnostics_global$part_pct[1]))

cat("Q3. Region avec le cout moyen le plus eleve :",
    as.character(q3_cout_region$region[which.max(q3_cout_region$cout_moyen)]), "\n")

cat("Q4. Region la plus touchee par les ruptures de stock :",
    as.character(q4_stockout_region$region[1]),
    sprintf("(%.1f%% des consultations)\n", q4_stockout_region$taux_stockout_pct[1]))

cat("Q5. Part de patients non assures :",
    sprintf("%.1f%%\n", q5_assurance$part_pct[q5_assurance$insurance_status == "Uninsured"]))

cat("Q7. Paludisme - repartition par saison :\n")
print(q7_paludisme_saison)

cat("\nToutes les tables de synthese ont ete exportees dans data/synthese/\n")

message("Analyse business terminee.")
