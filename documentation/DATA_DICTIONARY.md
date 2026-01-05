# ============================================================================
# DATA DICTIONARY - PHASE 1
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Purpose: Complete documentation of all variables in processed datasets
# Date: January 2026
# ============================================================================

## USGS TRANSFORMED DATASET
**File**: `data/processed/usgs_transformed.csv`  
**Source**: United States Geological Survey Earthquake Hazards Program  
**Time Period**: 2000-2024  
**Total Records**: ~8,786 global earthquakes (after cleaning)

### Variable Definitions:

| Variable | Data Type | Description | Example Values | Notes |
|----------|-----------|-------------|----------------|-------|
| `time` | datetime | Date and time of earthquake occurrence | 2024-01-15 08:30:45 | UTC timezone |
| `latitude` | numeric | Geographic latitude of epicenter | -33.456 | Decimal degrees, range: -90 to 90 |
| `longitude` | numeric | Geographic longitude of epicenter | 179.234 | Decimal degrees, range: -180 to 180 |
| `depth` | numeric | Depth of earthquake hypocenter | 10.5 | Kilometers below surface |
| `mag` | numeric | **Standardized** Moment Magnitude (Mw) | 5.8 | Standardized from various scales |
| `mag_original` | numeric | Original magnitude value | 5.7 | Before standardization |
| `magType_original` | character | Original magnitude scale type | ml, mw, mb, md | Richter, Moment, Body wave, Duration |
| `place` | character | Location description | "10km NE of Tokyo, Japan" | Human-readable location |
| `year` | integer | Year of occurrence | 2024 | Extracted from datetime |
| `severity` | factor | Earthquake severity category | Minor, Moderate, Major, Catastrophic | Based on standardized magnitude |
| `decade` | integer | Decade grouping | 2020 | For temporal trend analysis |
| `depth_category` | character | Depth classification | Shallow, Intermediate, Deep | Shallow: <70km, Intermediate: 70-300km, Deep: >300km |
| `mag_bin` | factor | Magnitude range bin | "6.0-6.9" | For grouped analysis |

### Severity Categories (USGS Data):
- **Minor**: Magnitude < 6.0 (Light to moderate earthquakes)
- **Moderate**: Magnitude 6.0-6.9 (Strong earthquakes, potential for damage)
- **Major**: Magnitude 7.0-7.9 (Major earthquakes, serious damage)
- **Catastrophic**: Magnitude ≥ 8.0 (Great earthquakes, devastating potential)

---

## EM-DAT TRANSFORMED DATASET
**File**: `data/processed/emdat_transformed.csv`  
**Source**: Centre for Research on the Epidemiology of Disasters (EM-DAT)  
**Time Period**: 2000-2024  
**Total Records**: ~807 disaster events with recorded damage costs

### Variable Definitions:

| Variable | Data Type | Description | Example Values | Notes |
|----------|-----------|-------------|----------------|-------|
| `year` | integer | Year of disaster occurrence | 2024 | Calendar year |
| `country` | character | Country where disaster occurred | "Japan", "Chile" | ISO country names |
| `location` | character | Specific location within country | "Kobe region" | Sub-national location |
| `magnitude` | numeric | Earthquake magnitude | 7.2 | Moment magnitude (Mw) |
| `total_damage_usd` | numeric | Total economic damage in USD | 5000000000 | Converted from thousands |
| `total_deaths` | integer | Total number of deaths | 150 | Direct disaster-related deaths |
| `total_affected` | integer | Total people affected | 50000 | Injured, homeless, or requiring assistance |
| `disaster_type` | character | Type of disaster | "Earthquake" | Primary disaster classification |
| `disaster_subtype` | character | Disaster subtype | "Ground movement" | Secondary classification |
| `severity` | factor | Earthquake severity category | Minor, Moderate, Major, Catastrophic | Same as USGS classification |
| `decade` | integer | Decade grouping | 2020 | For temporal trend analysis |
| `cost_per_magnitude` | numeric | Damage cost divided by magnitude | 694444444 | Analytical metric: USD per magnitude unit |
| `damage_per_affected` | numeric | Average damage cost per affected person | 100000 | USD per person, NA if total_affected is 0 |
| `log_damage` | numeric | Log10 transformation of damage | 9.70 | For statistical modeling (handles skewness) |
| `damage_category` | factor | Economic damage classification | Low, Moderate, High, Catastrophic | Based on total damage in USD |

### Damage Categories (EM-DAT Data):
- **Low (<$1M)**: Total damage less than $1 million
- **Moderate ($1M-$100M)**: Total damage between $1 million and $100 million
- **High ($100M-$1B)**: Total damage between $100 million and $1 billion
- **Catastrophic (>$1B)**: Total damage exceeding $1 billion

---

## MAGNITUDE SCALE STANDARDIZATION

### Problem:
Multiple magnitude scales exist (Richter/ML, Moment/Mw, Body wave/Mb, Duration/MD), making direct comparisons difficult.

### Solution:
All magnitudes standardized to **Moment Magnitude (Mw)** using seismological conversion formulas:

| Original Scale | Conversion Formula | Notes |
|----------------|-------------------|-------|
| Mw, mw, mww, mwr | No conversion | Already moment magnitude |
| ML (Richter) | If mag < 6.0: use original; else: Mw = 0.67 × ML + 2.07 | Local magnitude scale |
| MD (Duration) | Mw = 0.67 × MD + 2.07 | Duration magnitude scale |
| Mb (Body wave) | Mw = 0.85 × Mb + 1.03 | Body wave magnitude scale |

**Reference**: USGS seismological standards and international earthquake measurement protocols

---

## DATA QUALITY NOTES

### USGS Dataset:
- **Completeness**: High spatial and temporal coverage globally
- **Missing Data**: Minimal for core variables (time, location, magnitude)
- **Standardization**: All magnitudes converted to Mw for consistency
- **Filtering**: Removed records with missing coordinates or invalid magnitudes

### EM-DAT Dataset:
- **Damage Data Availability**: Only ~9.2% of earthquakes have recorded economic damage
- **Data Source**: Official disaster reports, government agencies, international organizations
- **Limitations**: Economic damage often underreported in developing countries
- **Filtering**: Removed records without valid damage costs or magnitude data

---

## ANALYTICAL METRICS (EM-DAT)

### Cost-Per-Magnitude Ratio:
**Formula**: `total_damage_usd / magnitude`  
**Purpose**: Normalize damage costs by earthquake strength to identify disproportionate impacts  
**Interpretation**: Higher values indicate greater economic vulnerability or infrastructure exposure

### Damage-Per-Affected-Person:
**Formula**: `total_damage_usd / total_affected`  
**Purpose**: Measure average economic impact per person affected  
**Interpretation**: Reflects infrastructure value and economic development level

### Log Damage Transformation:
**Formula**: `log10(total_damage_usd + 1)`  
**Purpose**: Handle right-skewed damage distribution for statistical modeling  
**Interpretation**: Enables linear regression and normalizes variance

---

## USAGE GUIDELINES FOR PHASE 2 & 3

### For Exploratory Data Analysis (Phase 2):
- Use `severity` for categorical analysis and visualization
- Use `decade` for temporal trend analysis
- Use `mag_bin` for grouped frequency distributions
- Use `damage_category` for economic impact classification

### For Predictive Modeling (Phase 3):
- **Target Variable**: `total_damage_usd` or `log_damage`
- **Predictor Variables**: `magnitude`, `depth`, `total_affected`, `cost_per_magnitude`
- **Categorical Features**: `severity`, `damage_category`, `country`, `decade`
- **Consider**: Join USGS and EM-DAT datasets on spatial/temporal proximity for enriched modeling

---

## FILE STRUCTURE

```
earthquake-damage-analysis/
├── data/
│   ├── raw/
│   │   ├── query.csv                          # Original USGS data
│   │   └── public_emdat_...xlsx               # Original EM-DAT data
│   └── processed/
│       ├── usgs_cleaned.csv                   # Cleaned USGS data
│       ├── emdat_cleaned.csv                  # Cleaned EM-DAT data
│       ├── usgs_transformed.csv               # Final USGS dataset (USE THIS)
│       └── emdat_transformed.csv              # Final EM-DAT dataset (USE THIS)
├── outputs/
│   ├── 01_import_summary.csv                  # Import statistics
│   ├── 01_usgs_data_quality.csv               # USGS quality report
│   ├── 01_emdat_data_quality.csv              # EM-DAT quality report
│   ├── 02_cleaning_summary.csv                # Cleaning statistics
│   ├── 03_transformation_summary.csv          # Transformation statistics
│   ├── 03_usgs_severity_distribution.csv      # USGS severity breakdown
│   └── 03_emdat_severity_distribution.csv     # EM-DAT severity breakdown
└── scripts/
    ├── 01_data_import.R                       # Data import with validation
    ├── 02_data_cleaning.R                     # Data cleaning with standardization
    └── 03_data_transformation.R               # Data transformation with metrics
```

---

## CONTACT & REFERENCES

**Project Team**:
- Maham Fatima
- Ariba Zulfikar
- Iqra Ashraf

**Data Sources**:
- USGS Earthquake Hazards Program: https://earthquake.usgs.gov/
- EM-DAT Database: https://www.emdat.be/

**Last Updated**: January 2026
