# Does a BMI cut-off of 23 kg/m² identify higher-risk Asian mothers? Risk and classification performance for maternal and perinatal outcomes in a US population-based cross-sectional study, 2016–2023

Analytic code for:

> Tasnim Jahan J, Afrose S. *Does a BMI cut-off of 23 kg/m² identify higher-risk Asian mothers? Risk and classification performance for maternal and perinatal outcomes in a US population-based cross-sectional study, 2016–2023.* Manuscript in preparation.

The study uses US birth records to compare Asian and non-Asian mothers at identical prepregnancy BMI categories. It estimates absolute risks of gestational diabetes, hypertensive disorders of pregnancy, primary cesarean delivery, preterm birth, and small and large for gestational age; the BMI at which Asian risk matches the comparator's risk at BMI 25 and 30; and the classification performance of BMI cut-offs of 23 and 25 kg/m².

**Manuscript status:** Revised manuscript in preparation. Earlier code is preserved as releases [`v1.0`](https://github.com/jtasnimjahan/asian-bmi-birth-outcomes/releases/tag/v1.0) (November 2026 submission), `v2.0` and `v2.1`. Release `v3.0` (December 2026) restricts the analysis to births to US residents and adds the robustness, validation and denominator scripts; `v3.0.1` corrects documentation and code comments only, with no change to the analysis or estimates (see `CHANGELOG.md`).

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
| 0 | `sas/00_run_all.sas` | Sets the paths once, runs 01–13 in order and searches every log for errors and warnings |
| 1 | `sas/01_build_analytic_file.sas` | Reads and pools the 2016–2023 files; restricts to US residents (foreign residents kept in a separate file for sensitivity analysis); applies exclusions; derives outcomes (including SGA/LGA) with hard count checks; audits reporting flags |
| 2 | `sas/02_risks_by_bmi.sas` | Unadjusted risks in identical BMI categories; Asian 23–<25 vs comparators at the same BMI and at 25–<30 |
| 3 | `sas/03_risk_matched_bmi.sas` | Risk-matched BMI: all intersections within the common supported BMI range, with simulation-based 95% CIs |
| 4 | `sas/04_classification_auc.sas` | Sensitivity, specificity, PPV, NPV and share flagged at BMI ≥23 and ≥25; within-Asian and cross-population differences; per 1,000 records; AUC |
| 5 | `sas/05_adjusted_and_subgroups.sas` | Included vs excluded records; adjusted standardized risks and interaction tests (with and without marital status); alternative Asian definition; Asian subgroups |
| 6 | `sas/06_missing_data_sensitivity.sas` | Scenario-based sensitivity analysis for missing BMI; covariate missingness |
| 7 | `sas/07_figure_data_table1.sas` | Data for Figure 2 and Table 1 (CSV) |
| 8 | `sas/08_htn_sensitivity.sas` | Hypertensive disorders: 2022–2023 only; eclampsia-reporting areas only; gestational hypertension only; and the v2.1 definition (chronic hypertension kept) |
| 9 | `sas/09_gdm_matched_sensitivity.sas` | Gestational diabetes: Asian cut-offs 18.0–26.0 matched to the non-Asian cut-off of 25 on sensitivity or share flagged, with bootstrap CIs |
| 10 | `sas/10_population_definition_sensitivity.sas` | All births (foreign residents included), a comparator excluding any Asian race, and SGA/LGA without the \|z\|>5 rule; reruns `03` for the first two; checks that its classification cells equal `04` |
| 11 | `sas/11_spline_robustness.sas` | Risk-matched BMI with 3, 4, 5 and 6 knots, a 0.01 grid and 10,000 joint draws; all intersections and their frequency across draws |
| 12 | `sas/12_validation.sas` | Random (50/50) and temporal (2016–2021 vs 2022–2023) development and validation: AUC (DeLong), calibration slope and intercept, calibration deciles, GDM matched cut-offs chosen in development |
| 13 | `sas/13_outcome_denominators.sas` | Reporting only: for each outcome and population, records at risk, not eligible, of unknown eligibility, with the outcome not reported or not classifiable; eclampsia reporting among records at risk |
| 14 | `r/figures.R` | Figure 1 (flow of birth records), Figures 2 and 3 and eFigure 1 (Asian subgroups) |

Scripts 02–13 read `ana.analytic_sga` (US residents), which `01` creates; `10` also reads `ana.foreign_sga`. Shared macros: `_assert.sas` (hard validation checks: a failed check writes `ERROR: VALIDATION FAILED` and stops the run) and `_knots.sas` (spline knots computed from the data). Each script writes its complete log (`<script>.log`) and its results as CSV files to the output folder. `r/figures.R` draws every figure from those CSV files, with no values typed in. The Figure 1 counts are checked for reconciliation in `07` and again in `figures.R`, which stops if they do not add up:

| CSV | Written by | Used for |
|---|---|---|
| `risks_by_bmi.csv`, `risk_contrasts.csv` | `02` | Table 2, eTable 3 |
| `risk_matched_bmi.csv` | `03` | Table 2, Figure 2, eTable 3B |
| `classification.csv`, `classification_cells.csv`, `auc.csv` | `04` | Table 3, Figure 3, eTable 5A |
| `adjusted_risks*.csv`, `interaction_tests*.csv` | `05` | eTable 7 |
| `missing_bmi_included_excluded.csv`, `missing_bmi_by_year.csv` | `05` | eTable 2B |
| `asian_subgroups.csv` | `05` | eTable 6, eFigure 1 |
| `alternative_asian_definition.csv` | `05` | eTable 8E |
| `missing_bmi_scenarios.csv` | `06` | eTable 2C |
| `covariate_missingness.csv`, `marital_not_reported_by_year.csv` | `06` | eTable 2A |
| `fig2_curves.csv`, `fig2_observed.csv`, `table1.csv`, `fig1_flow.csv` | `07` | Figures 1 and 2, Table 1 |
| `htn_sensitivity_contrasts.csv`, `htn_sensitivity_classification.csv` | `08` | eTable 8D |
| `gdm_cutoff_grid.csv`, `gdm_matched_cutoffs.csv` | `09` | eTable 5B |
| `sens_contrasts.csv`, `sens_classification.csv`, `risk_matched_bmi_allbirths.csv`, `risk_matched_bmi_noasiancomp.csv` | `10` | eTable 8A–C |
| `spline_robustness.csv`, `spline_stability.csv` | `11` | eTable 4A |
| `validation_auc_calibration.csv`, `validation_calibration_deciles.csv`, `validation_gdm_cutoffs.csv`, `validation_fixed_cutoffs.csv` | `12` | eTable 4B–C |
| `outcome_denominators.csv`, `eclampsia_reporting.csv` | `13` | eTable 1 |

Changes that affect previously reported estimates are listed in `CHANGELOG.md`. The v3.0 audit, including a comparison of every v2.1 and v3.0 estimate, is in `docs/v3_audit_report.md` and `docs/v2.1_vs_v3.0_all_estimates.csv`. Supplementary table and figure numbers follow the order of first citation in the manuscript (December 2026 draft).

## Methods in brief

- **Populations:** singleton births to US residents (RESTATUS 1–3; foreign residents excluded first, and included in a sensitivity analysis). Births to non-Hispanic single-race Asian mothers vs births to all other mothers (non-Asian); non-Hispanic White mothers as a sensitivity comparator, and a comparator excluding any Asian race. A sensitivity analysis also counts Hispanic and multiracial mothers with any Asian race (MRACE31). Unit of analysis: birth records (repeated births to the same mother cannot be linked).
- **Coding:** field positions and codes checked against the User Guide for every year, 2016–2023 (see `docs/nvss_coding_verification.md`).
- **Outcomes:** gestational diabetes among births without prepregnancy diabetes (confirmed N); new-onset hypertensive disorder (gestational hypertension, preeclampsia or eclampsia) among births without chronic hypertension (confirmed N); primary cesarean among births without a prior cesarean; preterm birth (<37 weeks); SGA and LGA (Aris 2017 US reference; implausible birthweight for gestation, \|z\|>5, set to missing). Each outcome has its own denominator (`13`).
- **Primary analysis (unadjusted):** absolute risks with Wald 95% CIs in identical BMI categories; risk differences and risk ratios.
- **Risk-matched BMI:** restricted cubic splines (5 knots at the 5th, 27.5th, 50th, 72.5th and 95th percentiles, computed from the data) fitted separately by population; every intersection with the comparator's risk at BMI 25 and 30 is reported, searched within the BMI range supported by both populations (larger 1st to smaller 99th percentile); 95% CIs from 2,000 joint draws of both models' coefficients, with the share of draws with no or multiple intersections.
- **Classification performance:** CIs from 2,000 multinomial bootstrap draws of the cell counts (paired for within-Asian comparisons); AUC of the spline model with DeLong CIs computed on grouped data.
- **Secondary adjusted analysis:** logistic models with a population × BMI category interaction, marginally standardized to the covariate distribution of Asian mothers, delta-method CIs.
- **Missing data:** scenario-based reassignment of records with missing or implausible BMI (pre-specified thresholds for a material change); marital status, not reported by some jurisdictions from 2017, kept as a "not reported" category, with a model omitting it.
- **Hypertensive disorders:** eclampsia was not reported for residents of some states before 2022 (South Carolina and Tennessee 2016–2019, South Carolina 2020–2021), so the analyses were repeated for 2022–2023, in reporting areas only, for gestational hypertension only, and with the v2.1 definition.
- **Robustness and validation:** knots (3–6), grid (0.01) and 10,000 draws for the risk-matched BMI; random and temporal development and validation of the spline models, with thresholds chosen in development only.
- **Matched cut-offs for gestational diabetes:** Asian cut-offs from 18.0 to 26.0 (0.1 steps) closest to the non-Asian cut-off of 25 in sensitivity or in share flagged, with 2,000 multinomial bootstrap draws.

## License

MIT. See `LICENSE`.

## Contact

Jabin Tasnim Jahan, Department of Epidemiology and Biostatistics, University at Albany, State University of New York. jtasnimjahan@albany.edu · ORCID 0009-0009-9831-2830
