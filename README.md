# Does a BMI cut-off of 23 kg/m² identify higher-risk Asian mothers? Risk and classification performance for maternal and perinatal outcomes in a US population-based cross-sectional study, 2016–2023

Analytic code for:

> Tasnim Jahan J, Afrose S. *Does a BMI cut-off of 23 kg/m² identify higher-risk Asian mothers? Risk and classification performance for maternal and perinatal outcomes in a US population-based cross-sectional study, 2016–2023.* Manuscript in preparation.

The study uses US birth records to compare Asian and non-Asian mothers at identical prepregnancy BMI categories. It estimates absolute risks of gestational diabetes, hypertensive disorders of pregnancy, primary caesarean delivery, preterm birth, and small and large for gestational age; the BMI at which Asian risk matches the comparator's risk at BMI 25 and 30; and the classification performance of BMI cut-offs of 23 and 25 kg/m².

**Manuscript status:** Revised manuscript in preparation. The code accompanying the November 2026 submission is preserved as release [`v1.0`](https://github.com/jtasnimjahan/asian-bmi-birth-outcomes/releases/tag/v1.0).

## Data

The data are not included in this repository. They are publicly available from the National Center for Health Statistics:

- **Source:** National Vital Statistics System (NVSS) Natality Public-Use Files
- **Years:** 2016 to 2023 (one file per year)
- **Download:** https://www.cdc.gov/nchs/data_access/vitalstatsonline.htm
- **Documentation:** the NCHS User Guide for each year's Natality Public-Use File (same page)
- **Birthweight reference for SGA and LGA:** Aris IM, et al. Pediatrics 2019 (sex-specific LMS values, 22–42 weeks; entered in `01`)

Download the eight files, then set the four folders at the top of `sas/00_run_all.sas` (raw files, SAS datasets, outputs and this `sas` folder). Each script can also be run on its own after replacing the placeholder paths at its top.

## Software

- SAS 9.4 with SAS/STAT and SAS/IML (data preparation and all analyses)
- R 4.x with ggplot2 (all figures)

## Run order

| Order | Script | What it does |
|---|---|---|
| 0 | `sas/00_run_all.sas` | Sets the paths once, runs 01–09 in order and searches every log for errors and warnings |
| 1 | `sas/01_build_analytic_file.sas` | Reads and pools the 2016–2023 files, applies exclusions, derives outcomes (including SGA/LGA) |
| 2 | `sas/02_risks_by_bmi.sas` | Unadjusted risks in identical BMI categories; Asian 23–<25 vs comparators at the same BMI and at 25–<30 |
| 3 | `sas/03_risk_matched_bmi.sas` | Risk-matched BMI: all intersections within the common supported BMI range, with simulation-based 95% CIs |
| 4 | `sas/04_classification_auc.sas` | Sensitivity, specificity, PPV, NPV and share flagged at BMI ≥23 and ≥25; within-Asian and cross-population differences; per 1,000 records; AUC |
| 5 | `sas/05_adjusted_and_subgroups.sas` | Included vs excluded records; adjusted standardized risks and interaction tests (with and without marital status); alternative Asian definition; Asian subgroups |
| 6 | `sas/06_missing_data_sensitivity.sas` | Scenario-based sensitivity analysis for missing BMI; covariate missingness |
| 7 | `sas/07_figure_data_table1.sas` | Data for Figure 2 and Table 1 (CSV) |
| 8 | `sas/08_htn_sensitivity.sas` | Hypertensive disorders restricted to 2022–2023 (all states report eclampsia) and with eclampsia excluded |
| 9 | `sas/09_gdm_matched_sensitivity.sas` | Gestational diabetes: Asian cut-offs 18.0–26.0 matched to the non-Asian cut-off of 25 on sensitivity or share flagged, with bootstrap CIs |
| 10 | `r/figures.R` | Figure 1 (flow of birth records), Figures 2 and 3 and the subgroup eFigure |

Scripts 02–09 read `ana.analytic_sga`, which `01` creates. Each script writes its complete log (`<script>.log`) and its results as CSV files to the output folder. `r/figures.R` draws every figure from those CSV files, with no values typed in. The Figure 1 counts are checked for reconciliation in `07` and again in `figures.R`, which stops if they do not add up:

| CSV | Written by | Used for |
|---|---|---|
| `risks_by_bmi.csv`, `risk_contrasts.csv` | `02` | Table 2, eTables 2–3 |
| `risk_matched_bmi.csv` | `03` | Table 2, Figure 2 |
| `classification.csv`, `classification_cells.csv`, `auc.csv` | `04` | Table 3, Figure 3, eTable 4 |
| `adjusted_risks*.csv`, `interaction_tests*.csv`, `missing_bmi_*.csv`, `alternative_asian_definition.csv`, `asian_subgroups.csv` | `05` | eTables, subgroup eFigure |
| `missing_bmi_scenarios.csv`, `covariate_missingness.csv`, `marital_not_reported_by_year.csv` | `06` | eTables |
| `fig2_curves.csv`, `fig2_observed.csv`, `table1.csv`, `fig1_flow.csv` | `07` | Figures 1 and 2, Table 1 |
| `htn_sensitivity_contrasts.csv`, `htn_sensitivity_classification.csv` | `08` | eTable 10 |
| `gdm_cutoff_grid.csv`, `gdm_matched_cutoffs.csv` | `09` | eTable 11 |

Changes that affect previously reported estimates are listed in `CHANGELOG.md`.

## Methods in brief

- **Populations:** non-Hispanic single-race Asian mothers vs all other mothers (non-Asian); non-Hispanic White mothers as a sensitivity comparator. A sensitivity analysis also counts Hispanic and multiracial mothers with any Asian race (MRACE31). Unit of analysis: singleton birth records.
- **Coding:** field positions and codes checked against the User Guide for every year, 2016–2023 (see `docs/nvss_coding_verification.md`).
- **Primary analysis (unadjusted):** absolute risks with Wald 95% CIs in identical BMI categories; risk differences and risk ratios.
- **Risk-matched BMI:** restricted cubic splines (5 knots at the 5th, 27.5th, 50th, 72.5th and 95th percentiles) fitted separately by population; every intersection with the comparator's risk at BMI 25 and 30 is reported, searched within the BMI range supported by both populations (larger 1st to smaller 99th percentile); 95% CIs from 2,000 joint draws of both models' coefficients, with the share of draws with no or multiple intersections.
- **Classification performance:** CIs from 2,000 multinomial bootstrap draws of the cell counts (paired for within-Asian comparisons); AUC of the spline model with DeLong CIs computed on grouped data.
- **Secondary adjusted analysis:** logistic models with a population × BMI category interaction, marginally standardized to the covariate distribution of Asian mothers, delta-method CIs.
- **Missing data:** scenario-based reassignment of records with missing or implausible BMI (pre-specified thresholds for a material change); marital status, not reported by some jurisdictions from 2017, kept as a "not reported" category, with a model omitting it.
- **Hypertensive disorders:** eclampsia was not reported by all states before 2022, so the analyses were repeated for 2022–2023 and with eclampsia excluded.
- **Matched cut-offs for gestational diabetes:** Asian cut-offs from 18.0 to 26.0 (0.1 steps) closest to the non-Asian cut-off of 25 in sensitivity or in share flagged, with 2,000 multinomial bootstrap draws.

## License

MIT. See `LICENSE`.

## Contact

Jabin Tasnim Jahan, Department of Epidemiology and Biostatistics, University at Albany, State University of New York. jtasnimjahan@albany.edu · ORCID 0009-0009-9831-2830
