# ============================================================================
# PHASE 1: DATA CLEANING SCRIPT
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Clean, standardize, and validate earthquake data
# Input: Raw USGS CSV and EM-DAT Excel files
# Output: Cleaned datasets, cleaning statistics report
# ============================================================================

# Load Required Libraries
library(dplyr)
library(lubridate)
library(readr)
library(readxl)

cat("\n========================================\n")
cat("PHASE 1: DATA CLEANING - STARTING\n")
cat("========================================\n\n")

# ============================================================================
# 1. LOAD RAW DATA
# ============================================================================
cat("Step 1: Loading raw datasets...\n")

usgs_raw <- read_csv("data/raw/query.csv", show_col_types = FALSE)
emdat_raw <- read_excel("data/raw/public_emdat_custom_request_2025-10-11_ebf32ad1-bee4-4cc7-a016-0446eb154396.xlsx")

cat("✓ USGS raw data loaded:", nrow(usgs_raw), "records\n")
cat("✓ EM-DAT raw data loaded:", nrow(emdat_raw), "records\n")

# ============================================================================
# 2. MAGNITUDE SCALE STANDARDIZATION FUNCTION
# ============================================================================
# Convert different magnitude scales to Moment Magnitude (Mw)
# Conversion formulas based on seismological standards

standardize_magnitude <- function(mag, magType) {
  # Initialize with original magnitude
  standardized <- mag
  
  # Convert based on magnitude type
  if(!is.na(magType)) {
    if(magType == "ml" || magType == "ML") {
      # Local magnitude (Richter) to Moment magnitude
      standardized <- ifelse(mag < 6.0, mag, 0.67 * mag + 2.07)
    } else if(magType == "md" || magType == "MD") {
      # Duration magnitude to Moment magnitude
      standardized <- 0.67 * mag + 2.07
    } else if(magType == "mb" || magType == "Mb") {
      # Body wave magnitude to Moment magnitude
      standardized <- 0.85 * mag + 1.03
    }
    # Mw, mw, mww, mwr are already moment magnitudes
  }
  
  return(standardized)
}

# ============================================================================
# 3. USGS DATA CLEANING
# ============================================================================
cat("\nStep 2: Cleaning USGS Earthquake Data...\n")
cat("  Initial records:", nrow(usgs_raw), "\n")

# Track cleaning steps
usgs_before_stats <- nrow(usgs_raw)
usgs_missing_mag <- sum(is.na(usgs_raw$mag))
usgs_invalid_mag <- sum(usgs_raw$mag <= 0, na.rm = TRUE)

# Clean USGS data
usgs_clean <- usgs_raw %>%
  # Select essential columns
  select(time, latitude, longitude, depth, mag, magType, place) %>%
  # Standardize datetime and extract year
  mutate(
    time = as_datetime(time),
    year = year(time),
    # Standardize magnitude to Mw
    mag_standardized = mapply(standardize_magnitude, mag, magType),
    # Keep original for reference
    mag_original = mag,
    magType_original = magType
  ) %>%
  # Filter valid records
  filter(
    !is.na(mag_standardized),
    mag_standardized > 0,
    !is.na(latitude),
    !is.na(longitude),
    !is.na(time)
  ) %>%
  # Rename standardized magnitude to mag for consistency
  select(-mag) %>%
  rename(mag = mag_standardized)

usgs_after_stats <- nrow(usgs_clean)
usgs_removed <- usgs_before_stats - usgs_after_stats

cat("  ✓ Cleaned records:", usgs_after_stats, "\n")
cat("  ✓ Records removed:", usgs_removed, 
    "(", round(usgs_removed/usgs_before_stats*100, 2), "%)\n")
cat("  ✓ Magnitude range:", round(min(usgs_clean$mag), 2), "to", 
    round(max(usgs_clean$mag), 2), "\n")
cat("  ✓ Time period:", min(usgs_clean$year), "to", max(usgs_clean$year), "\n")

# ============================================================================
# 4. EM-DAT DATA CLEANING
# ============================================================================
cat("\nStep 3: Cleaning EM-DAT Damage Data...\n")
cat("  Initial records:", nrow(emdat_raw), "\n")

# Track cleaning steps
emdat_before_stats <- nrow(emdat_raw)
emdat_missing_damage <- sum(is.na(emdat_raw$`Total Damage ('000 US$)`))
emdat_missing_mag <- sum(is.na(emdat_raw$Magnitude))

# Clean EM-DAT data
emdat_clean <- emdat_raw %>%
  # Convert damage costs from thousands to actual USD
  mutate(
    total_damage_usd = `Total Damage ('000 US$)` * 1000,
    year = as.numeric(`Start Year`),
    magnitude = as.numeric(Magnitude)
  ) %>%
  # Filter for valid damage and magnitude data
  filter(
    !is.na(total_damage_usd),
    total_damage_usd > 0,
    !is.na(magnitude),
    magnitude > 0,
    !is.na(year)
  ) %>%
  # Select and rename relevant columns
  select(
    year,
    country = Country,
    location = Location,
    magnitude,
    total_damage_usd,
    total_deaths = `Total Deaths`,
    total_affected = `Total Affected`,
    disaster_type = `Disaster Type`,
    disaster_subtype = `Disaster Subtype`
  )

emdat_after_stats <- nrow(emdat_clean)
emdat_removed <- emdat_before_stats - emdat_after_stats

cat("  ✓ Cleaned records:", emdat_after_stats, "\n")
cat("  ✓ Records removed:", emdat_removed, 
    "(", round(emdat_removed/emdat_before_stats*100, 2), "%)\n")
cat("  ✓ Damage range: $", 
    format(min(emdat_clean$total_damage_usd), big.mark = ",", scientific = FALSE), 
    "to $", 
    format(max(emdat_clean$total_damage_usd), big.mark = ",", scientific = FALSE), "\n")
cat("  ✓ Magnitude range:", round(min(emdat_clean$magnitude), 2), "to", 
    round(max(emdat_clean$magnitude), 2), "\n")

# ============================================================================
# 5. GENERATE CLEANING SUMMARY REPORT
# ============================================================================
cat("\nStep 4: Generating cleaning summary report...\n")

cleaning_summary <- data.frame(
  Dataset = c("USGS Earthquake Catalog", "EM-DAT Disaster Database"),
  Records_Before = c(usgs_before_stats, emdat_before_stats),
  Records_After = c(usgs_after_stats, emdat_after_stats),
  Records_Removed = c(usgs_removed, emdat_removed),
  Removal_Percent = round(c(
    usgs_removed/usgs_before_stats*100,
    emdat_removed/emdat_before_stats*100
  ), 2),
  Cleaning_Date = as.character(Sys.Date())
)

# Save cleaned datasets and summary
write_csv(usgs_clean, "data/processed/usgs_cleaned.csv")
write_csv(emdat_clean, "data/processed/emdat_cleaned.csv")
write_csv(cleaning_summary, "outputs/02_cleaning_summary.csv")

cat("✓ USGS cleaned data saved to: data/processed/usgs_cleaned.csv\n")
cat("✓ EM-DAT cleaned data saved to: data/processed/emdat_cleaned.csv\n")
cat("✓ Cleaning summary saved to: outputs/02_cleaning_summary.csv\n")

# ============================================================================
# 6. DATA VALIDATION CHECKS
# ============================================================================
cat("\nStep 5: Running data validation checks...\n")

validation_checks <- list(
  USGS_no_missing_coords = sum(is.na(usgs_clean$latitude) | is.na(usgs_clean$longitude)) == 0,
  USGS_valid_magnitude_range = all(usgs_clean$mag > 0 & usgs_clean$mag < 10),
  USGS_valid_years = all(usgs_clean$year >= 2000 & usgs_clean$year <= 2024),
  EMDAT_positive_damage = all(emdat_clean$total_damage_usd > 0),
  EMDAT_valid_magnitude_range = all(emdat_clean$magnitude > 0 & emdat_clean$magnitude < 10),
  EMDAT_valid_years = all(emdat_clean$year >= 2000 & emdat_clean$year <= 2024)
)

all_passed <- all(unlist(validation_checks))

for(check_name in names(validation_checks)) {
  status <- ifelse(validation_checks[[check_name]], "✓ PASS", "✗ FAIL")
  cat("  ", status, "-", check_name, "\n")
}

# ============================================================================
# 7. FINAL SUMMARY
# ============================================================================
cat("\n========================================\n")
cat("DATA CLEANING VALIDATION SUMMARY\n")
cat("========================================\n")
cat("✓ USGS Records Cleaned:", usgs_after_stats, "\n")
cat("✓ EM-DAT Records Cleaned:", emdat_after_stats, "\n")
cat("✓ All Validation Checks:", ifelse(all_passed, "PASSED", "FAILED"), "\n")
cat("✓ Magnitude Scales Standardized: YES\n")
cat("✓ Missing Values Removed: YES\n")
cat("\n========================================\n")
cat("PHASE 1 - DATA CLEANING: COMPLETED\n")
cat("========================================\n\n")