# ============================================================================
# PHASE 1: DATA IMPORT SCRIPT
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Import and validate raw data from USGS and EM-DAT databases
# Input: Raw CSV and Excel files
# Output: Import summary, data quality report
# ============================================================================

# Load Required Libraries
library(readr)
library(readxl)
library(dplyr)

cat("\n========================================\n")
cat("PHASE 1: DATA IMPORT - STARTING\n")
cat("========================================\n\n")

# ============================================================================
# 1. IMPORT USGS EARTHQUAKE DATA
# ============================================================================
cat("Step 1: Importing USGS Earthquake Data...\n")

# Import with error handling
tryCatch({
  usgs_raw <- read_csv("data/raw/query.csv", show_col_types = FALSE)
  cat("✓ USGS data successfully imported\n")
  cat("  - Total records:", nrow(usgs_raw), "\n")
  cat("  - Total columns:", ncol(usgs_raw), "\n")
}, error = function(e) {
  stop("ERROR: Failed to import USGS data. ", e$message)
})

# Validate USGS data structure
usgs_required_cols <- c("time", "latitude", "longitude", "mag", "magType")
missing_cols <- setdiff(usgs_required_cols, names(usgs_raw))
if(length(missing_cols) > 0) {
  stop("ERROR: USGS data missing required columns: ", paste(missing_cols, collapse = ", "))
}

# USGS Data Quality Assessment
usgs_quality <- data.frame(
  Variable = names(usgs_raw),
  Total_Records = nrow(usgs_raw),
  Missing_Count = sapply(usgs_raw, function(x) sum(is.na(x))),
  Missing_Percent = round(sapply(usgs_raw, function(x) sum(is.na(x)) / nrow(usgs_raw) * 100), 2),
  Data_Type = sapply(usgs_raw, class)
)
rownames(usgs_quality) <- NULL

cat("\n  USGS Data Quality Summary:\n")
cat("  - Magnitude range:", min(usgs_raw$mag, na.rm = TRUE), "to", max(usgs_raw$mag, na.rm = TRUE), "\n")
cat("  - Missing magnitude values:", sum(is.na(usgs_raw$mag)), 
    "(", round(sum(is.na(usgs_raw$mag))/nrow(usgs_raw)*100, 2), "%)\n")

# ============================================================================
# 2. IMPORT EM-DAT DAMAGE DATA
# ============================================================================
cat("\nStep 2: Importing EM-DAT Disaster Database...\n")

# Import with error handling
tryCatch({
  emdat_raw <- read_excel("data/raw/public_emdat_custom_request_2025-10-11_ebf32ad1-bee4-4cc7-a016-0446eb154396.xlsx")
  cat("✓ EM-DAT data successfully imported\n")
  cat("  - Total records:", nrow(emdat_raw), "\n")
  cat("  - Total columns:", ncol(emdat_raw), "\n")
}, error = function(e) {
  stop("ERROR: Failed to import EM-DAT data. ", e$message)
})

# EM-DAT Data Quality Assessment
emdat_quality <- data.frame(
  Variable = names(emdat_raw),
  Total_Records = nrow(emdat_raw),
  Missing_Count = sapply(emdat_raw, function(x) sum(is.na(x))),
  Missing_Percent = round(sapply(emdat_raw, function(x) sum(is.na(x)) / nrow(emdat_raw) * 100), 2),
  Data_Type = sapply(emdat_raw, class)
)
rownames(emdat_quality) <- NULL

cat("\n  EM-DAT Data Quality Summary:\n")
if("Magnitude" %in% names(emdat_raw)) {
  cat("  - Magnitude range:", min(emdat_raw$Magnitude, na.rm = TRUE), "to", 
      max(emdat_raw$Magnitude, na.rm = TRUE), "\n")
  cat("  - Missing magnitude values:", sum(is.na(emdat_raw$Magnitude)), "\n")
}
if("Total Damage ('000 US$)" %in% names(emdat_raw)) {
  damage_col <- emdat_raw$`Total Damage ('000 US$)`
  cat("  - Records with damage costs:", sum(!is.na(damage_col)), 
      "(", round(sum(!is.na(damage_col))/nrow(emdat_raw)*100, 2), "%)\n")
}

# ============================================================================
# 3. CREATE COMPREHENSIVE IMPORT SUMMARY
# ============================================================================
cat("\nStep 3: Generating Import Summary Report...\n")

# Create detailed import summary
import_summary <- data.frame(
  Dataset = c("USGS Earthquake Catalog", "EM-DAT Disaster Database"),
  Source = c("United States Geological Survey", "Centre for Research on Epidemiology of Disasters"),
  Total_Records = c(nrow(usgs_raw), nrow(emdat_raw)),
  Total_Columns = c(ncol(usgs_raw), ncol(emdat_raw)),
  Complete_Records = c(
    sum(complete.cases(usgs_raw)),
    sum(complete.cases(emdat_raw))
  ),
  Completeness_Percent = round(c(
    sum(complete.cases(usgs_raw)) / nrow(usgs_raw) * 100,
    sum(complete.cases(emdat_raw)) / nrow(emdat_raw) * 100
  ), 2),
  Import_Date = as.character(Sys.Date()),
  Import_Time = format(Sys.time(), "%H:%M:%S")
)

# Save outputs
write_csv(import_summary, "outputs/01_import_summary.csv")
write_csv(usgs_quality, "outputs/01_usgs_data_quality.csv")
write_csv(emdat_quality, "outputs/01_emdat_data_quality.csv")

cat("✓ Import summary saved to: outputs/01_import_summary.csv\n")
cat("✓ USGS quality report saved to: outputs/01_usgs_data_quality.csv\n")
cat("✓ EM-DAT quality report saved to: outputs/01_emdat_data_quality.csv\n")

# ============================================================================
# 4. FINAL VALIDATION & SUMMARY
# ============================================================================
cat("\n========================================\n")
cat("DATA IMPORT VALIDATION SUMMARY\n")
cat("========================================\n")
cat("✓ USGS Records:", nrow(usgs_raw), "\n")
cat("✓ EM-DAT Records:", nrow(emdat_raw), "\n")
cat("✓ Total Records Imported:", nrow(usgs_raw) + nrow(emdat_raw), "\n")
cat("✓ Quality Reports Generated: 2\n")
cat("\n========================================\n")
cat("PHASE 1 - DATA IMPORT: COMPLETED\n")
cat("========================================\n\n")