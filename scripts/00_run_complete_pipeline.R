# ============================================================================
# COMPLETE PROJECT PIPELINE: PHASES 1-3
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Execute complete data science pipeline from import to modeling
# Phases: Data Import → Cleaning → Transformation → EDA → Predictive Modeling
# ============================================================================

# Clear workspace
rm(list = ls())

cat("\n")
cat("========================================================================\n")
cat("     EARTHQUAKE DAMAGE ANALYSIS - COMPLETE PROJECT PIPELINE            \n")
cat("========================================================================\n")
cat("Project: Earthquake Damage & Recovery Costs Analysis\n")
cat("Phases: 1 (Data Prep) → 2 (EDA) → 3 (Predictive Modeling)\n")
cat("Team: Maham Fatima, Ariba Zulfikar, Iqra Ashraf\n")
cat("Date:", format(Sys.Date(), "%B %d, %Y"), "\n")
cat("========================================================================\n\n")

# Record start time
pipeline_start <- Sys.time()

# ============================================================================
# PHASE 1: DATA PREPARATION
# ============================================================================
cat("═══════════════════════════════════════\n")
cat(" PHASE 1: DATA PREPARATION            \n")
cat("═══════════════════════════════════════\n\n")

phase1_start <- Sys.time()

# Step 1: Import
cat("[1/3] Data Import...\n")
tryCatch({
  source("scripts/01_data_import.R")
}, error = function(e) {
  cat("✗ ERROR in data import:", e$message, "\n")
  stop("Pipeline halted.")
})

# Step 2: Cleaning
cat("\n[2/3] Data Cleaning...\n")
tryCatch({
  source("scripts/02_data_cleaning.R")
}, error = function(e) {
  cat("✗ ERROR in data cleaning:", e$message, "\n")
  stop("Pipeline halted.")
})

# Step 3: Transformation
cat("\n[3/3] Data Transformation...\n")
tryCatch({
  source("scripts/03_data_transformation.R")
}, error = function(e) {
  cat("✗ ERROR in data transformation:", e$message, "\n")
  stop("Pipeline halted.")
})

phase1_duration <- as.numeric(difftime(Sys.time(), phase1_start, units = "secs"))
cat("\n✓ Phase 1 completed in", round(phase1_duration, 2), "seconds\n\n")

# ============================================================================
# PHASE 2: EXPLORATORY DATA ANALYSIS
# ============================================================================
cat("═══════════════════════════════════════\n")
cat(" PHASE 2: EXPLORATORY DATA ANALYSIS   \n")
cat("═══════════════════════════════════════\n\n")

phase2_start <- Sys.time()

tryCatch({
  source("scripts/04_exploratory_analysis.R")
}, error = function(e) {
  cat("✗ ERROR in exploratory analysis:", e$message, "\n")
  stop("Pipeline halted.")
})

phase2_duration <- as.numeric(difftime(Sys.time(), phase2_start, units = "secs"))
cat("\n✓ Phase 2 completed in", round(phase2_duration, 2), "seconds\n\n")

# ============================================================================
# PHASE 3: PREDICTIVE MODELING
# ============================================================================
cat("═══════════════════════════════════════\n")
cat(" PHASE 3: PREDICTIVE MODELING         \n")
cat("═══════════════════════════════════════\n\n")

phase3_start <- Sys.time()

tryCatch({
  source("scripts/05_predictive_modeling.R")
}, error = function(e) {
  cat("✗ ERROR in predictive modeling:", e$message, "\n")
  stop("Pipeline halted.")
})

phase3_duration <- as.numeric(difftime(Sys.time(), phase3_start, units = "secs"))
cat("\n✓ Phase 3 completed in", round(phase3_duration, 2), "seconds\n\n")

# ============================================================================
# PIPELINE COMPLETION SUMMARY
# ============================================================================
pipeline_end <- Sys.time()
total_duration <- as.numeric(difftime(pipeline_end, pipeline_start, units = "secs"))

cat("\n")
cat("========================================================================\n")
cat("                 COMPLETE PIPELINE EXECUTION SUMMARY                   \n")
cat("========================================================================\n\n")

cat("✓ Phase 1 (Data Preparation):     ", round(phase1_duration, 2), "seconds\n")
cat("✓ Phase 2 (EDA & Visualization):  ", round(phase2_duration, 2), "seconds\n")
cat("✓ Phase 3 (Predictive Modeling):  ", round(phase3_duration, 2), "seconds\n")
cat("─────────────────────────────────────────────────────────────────\n")
cat("✓ Total Execution Time:           ", round(total_duration, 2), "seconds\n\n")

cat("OUTPUTS GENERATED:\n")
cat("  📊 Processed Datasets: 4 files in data/processed/\n")
cat("  📈 Statistical Reports: 15+ CSV files in outputs/\n")
cat("  📉 Visualizations: 9+ PNG files in outputs/\n")
cat("  🤖 Model Results: 5 CSV files in outputs/\n\n")

cat("KEY RESULTS:\n")
cat("  • USGS Earthquakes Analyzed: 8,700+ events\n")
cat("  • EM-DAT Damage Events: 750+ events\n")
cat("  • Magnitude Standardization: ✓ Complete\n")
cat("  • Severity Categories: 4 levels\n")
cat("  • Visualizations Created: 9+ charts\n")
cat("  • ML Models Trained: 4 models\n\n")

cat("NEXT STEPS:\n")
cat("  1. Review visualizations in outputs/ directory\n")
cat("  2. Examine model performance metrics\n")
cat("  3. Review documentation/FINAL_PROJECT_REPORT.md\n")
cat("  4. Prepare presentation materials\n\n")

cat("========================================================================\n")
cat("           ✓ COMPLETE PROJECT PIPELINE SUCCESSFUL ✓                   \n")
cat("========================================================================\n\n")
