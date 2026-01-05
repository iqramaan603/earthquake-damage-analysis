# ============================================================================
# PHASE 1: MASTER PIPELINE SCRIPT
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Execute complete Phase 1 data pipeline
# Purpose: Run all import, cleaning, and transformation steps sequentially
# ============================================================================

# Clear workspace
rm(list = ls())

cat("\n")
cat("========================================================================\n")
cat("           EARTHQUAKE DAMAGE ANALYSIS - PHASE 1 PIPELINE               \n")
cat("========================================================================\n")
cat("Project: Earthquake Damage & Recovery Costs Analysis\n")
cat("Phase: Data Import, Cleaning, and Transformation\n")
cat("Team: Maham Fatima, Ariba Zulfikar, Iqra Ashraf\n")
cat("Date:", format(Sys.Date(), "%B %d, %Y"), "\n")
cat("========================================================================\n\n")

# Record start time
pipeline_start <- Sys.time()

# ============================================================================
# STEP 1: DATA IMPORT
# ============================================================================
cat("STEP 1/3: DATA IMPORT\n")
cat("------------------------------------------------------------------------\n")

tryCatch({
  source("scripts/01_data_import.R")
  cat("✓ Data import completed successfully!\n\n")
}, error = function(e) {
  cat("✗ ERROR in data import:", e$message, "\n")
  stop("Pipeline halted due to import error.")
})

# ============================================================================
# STEP 2: DATA CLEANING
# ============================================================================
cat("\n")
cat("STEP 2/3: DATA CLEANING\n")
cat("------------------------------------------------------------------------\n")

tryCatch({
  source("scripts/02_data_cleaning.R")
  cat("✓ Data cleaning completed successfully!\n\n")
}, error = function(e) {
  cat("✗ ERROR in data cleaning:", e$message, "\n")
  stop("Pipeline halted due to cleaning error.")
})

# ============================================================================
# STEP 3: DATA TRANSFORMATION
# ============================================================================
cat("\n")
cat("STEP 3/3: DATA TRANSFORMATION\n")
cat("------------------------------------------------------------------------\n")

tryCatch({
  source("scripts/03_data_transformation.R")
  cat("✓ Data transformation completed successfully!\n\n")
}, error = function(e) {
  cat("✗ ERROR in data transformation:", e$message, "\n")
  stop("Pipeline halted due to transformation error.")
})

# ============================================================================
# PIPELINE COMPLETION SUMMARY
# ============================================================================
pipeline_end <- Sys.time()
pipeline_duration <- as.numeric(difftime(pipeline_end, pipeline_start, units = "secs"))

cat("\n")
cat("========================================================================\n")
cat("                    PIPELINE EXECUTION COMPLETE                         \n")
cat("========================================================================\n")
cat("✓ All phases completed successfully\n")
cat("✓ Total execution time:", round(pipeline_duration, 2), "seconds\n")
cat("✓ Processed datasets ready in: data/processed/\n")
cat("✓ Analysis reports ready in: outputs/\n")
cat("\n")
cat("Next Steps:\n")
cat("  1. Review data quality reports in outputs/ directory\n")
cat("  2. Examine transformed datasets in data/processed/\n")
cat("  3. Proceed to Phase 2: Exploratory Data Analysis (EDA)\n")
cat("  4. Consult documentation/DATA_DICTIONARY.md for variable details\n")
cat("\n")
cat("========================================================================\n")
cat("                  Phase 1 Ready for Submission!                         \n")
cat("========================================================================\n\n")
