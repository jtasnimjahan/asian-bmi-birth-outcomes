# Changelog

Changes since release `v1.0` (code for the November 2026 submission) that affect previously reported estimates. Values before and after are as printed by the SAS scripts.

## Unreleased

- `docs/nvss_coding_verification.md`: notes that the 2020 User Guide lists Tennessee as not reporting eclampsia, whereas the 2020 file's reporting flag and CDC WONDER show Tennessee reporting in 2020; the flag (South Carolina 2016–2021, Tennessee 2016–2019) is the source used. Documentation only; no code or results changed.

## v3.0.1 (December 2026)

Documentation and code-comment corrections to v3.0. No analysis code, statistical method, dataset, estimate or output changed; v3.0 and all earlier releases are unchanged.

- `docs/v2.1_vs_v3.0_all_estimates.csv` is now in the repository (exception added to `.gitignore`).
- Check headings in `01`, `04` and `09` no longer quote expected values from v2.1; the printed output shows the values.
- `docs/v3_audit_report.md` rewritten as a formal audit record with the release status; unsupported statements removed from this changelog and the documentation; eclampsia non-reporting among non-Asian records at risk corrected to 2.3%.
- Supplementary tables consolidated from 14 to 8 (with panels) and numbered by order of first citation in the manuscript; eFigure 1 unchanged. The CSV-to-table map in `README.md`, the eFigure legend in `docs/figure_legends.md` and comments in `r/figures.R` use the new numbers. Previous to new: 1→1; 9→2A, 6→2B–C; 2→3A, 3→3B; 13→4A, 14→4B–C; 4→5A, 11→5B; 8→6; 5→7; 12→8A–C, 10→8D, 7→8E.

## v3.0 (December 2026)

Full rerun restricted to births to US residents, with revised outcome denominators, added robustness and validation analyses, and hard validation checks. All outputs were written to new folders; v1.0, v2.0 and v2.1 code, datasets and outputs are unchanged. Every v2.1 and v3.0 estimate is compared in `docs/v2.1_vs_v3.0_all_estimates.csv` (1,617 matched comparisons and 16 relabelled Table 1 rows), and the audit is in `docs/v3_audit_report.md`.

### Population (`01`)

- **Residence:** RESTATUS (position 104, identical in all eight User Guides) is now read. Births to foreign residents (RESTATUS 4; 68,505 records) are excluded first, as in NCHS residence-based tabulations. They are kept in `ana.foreign_sga` (62,025 after the same exclusions) for an all-births sensitivity analysis.
- Counts, v2.1 to v3.0: analytic sample 28,024,153 to 27,962,128 birth records; Asian 1,758,116 to 1,756,026; non-Asian 26,266,037 to 26,206,102; White 14,486,078 to 14,480,665. Figure 1 has a new first exclusion box, and the sample is described as birth records throughout.

### Outcome definitions (`01`, `05`, `06`)

- **Hypertensive disorder:** now new-onset (gestational hypertension, preeclampsia or eclampsia) among births with chronic hypertension confirmed absent (RF_PHYPE = N). The v2.1 definition (all mothers) is kept as a sensitivity analysis (`08`, version E). In these data, no record with chronic hypertension also had gestational hypertension or preeclampsia recorded, but 4,681 had eclampsia recorded, so the exclusion removed mainly non-cases and a small number of eclampsia cases.
  - Asian denominator 1,757,124 to 1,731,966; Asian risk 5.03% to 5.09%; non-Asian 8.23% to 8.42%.
  - Asian BMI 23–<25 vs non-Asian: RR 0.779 to 0.777 at the same BMI; 0.588 to 0.583 vs BMI 25–<30.
  - Specificity rose by up to 0.8 points, sensitivity changed by at most 0.017 points, and the largest risk-matched BMI change was 0.32 kg/m² (vs White mothers at BMI 30: 33.06 to 32.74).
- **Gestational diabetes:** eligibility now requires prepregnancy diabetes confirmed absent (RF_PDIAB = N). Previously only RF_PDIAB = Y was excluded. Asian GDM denominator 1,737,282 to 1,735,204; risk unchanged at 13.92%.
- **SGA/LGA:** birthweight implausible for gestation (|z| > 5 on the Aris reference; 16,866 records) set to missing. The unrestricted versions are kept (`sga_all`, `lga_all`) and analysed in `10`.
- **Reporting flags** F_RF_PDIAB, F_RF_GDIAB, F_RF_PHYPER, F_RF_GHYPER and F_RF_ECLAMP (positions 319–323) are now read and audited. Among US residents only eclampsia has non-reporting areas: South Carolina and Tennessee 2016–2019, South Carolina 2020–2021 (663,991 records). This corrects the v2.1 statement (SC and TN in 2016, SC in 2021). In the primary analysis, a record with gestational hypertension and eclampsia both coded N counts as a non-case whatever the eclampsia flag, so in non-reporting areas eclampsia not coded as gestational hypertension or preeclampsia would be missed and the composite outcome could be underestimated. Restricting to reporting areas (`08`, version C) gave the same results (RR 0.78 at the same BMI and 0.58 vs BMI 25–<30, as in the primary analysis).

### Effect on previously reported estimates

Changes are small. Across the 1,617 matched comparisons, the largest are: relative risk 0.01; sensitivity 0.096 percentage points; AUC 0.007 (proportion); risk-matched BMI 0.32 kg/m². All 44 estimates whose 95% CIs do not overlap between versions involve the hypertensive outcome, and they reflect the new definition. The conclusions are unchanged.

### New scripts

- **`10_population_definition_sensitivity.sas`:** all births including foreign residents; a comparator excluding any Asian race (MRACE31); SGA/LGA without the |z| > 5 rule; risk-matched BMI rerun for the first two. Includes a check that its classification cells equal `04`.
- **`11_spline_robustness.sas`:** risk-matched BMI with 3, 4, 5 and 6 knots, a 0.01 kg/m² grid and 10,000 joint draws (seed 20261218), reporting up to 4 intersections and their frequency across draws.
- **`12_validation.sas`:** random (50/50, seed 20261219) and temporal (2016–2021 vs 2022–2023) splits. Knots, models and GDM matched cut-offs come from the development sample only. Reports AUC (DeLong), calibration slope and calibration-in-the-large, and calibration deciles.
- **`13_outcome_denominators.sas`:** reporting only. Counts, for each outcome and population, of records at risk, not eligible, of unknown eligibility, with the outcome not reported or not classifiable, with internal consistency checks; and eclampsia reporting among records at risk.
- **`_assert.sas`** (hard validation checks that stop the run) and **`_knots.sas`** (knots computed from the data).

### Changes to existing scripts

- **`08`:** versions are now A primary; B 2022–2023; C eclampsia-reporting areas; D gestational hypertension only; E v2.1 definition. Version C replaces "eclampsia excluded".
- **`03`:** parametrized (input data, comparator condition, output tag) so `10` can rerun it. Knots come from the data via `_knots.sas`.
- **`04`, `07`:** knots come from the data. They equal the values previously typed in (19.1, 22.7, 25.8, 30.2, 40.6), so v2.1 had no inconsistency.
- **`07`:** Figure 1 reconciliation is now hard checks. The flow includes the residence step. Labels read "New-onset hypertensive disorder" and "Primary cesarean".
- **`05`, `06`:** the analyses of missing BMI are restricted to US residents; outcome definitions follow `01`.
- **`00_run_all.sas`:** runs 01–13 and creates the data and output folders.
- **`r/figures.R`:**
  - Figure 1: residence box, and group boxes reading "Births to Asian mothers" and "Births to all other mothers".
  - Figure 2: a caption separating matches at comparator BMI 25 (shown) from BMI 30 (tables), and stating the supported range (17.3–38.4 kg/m²) within which matches were sought.
- **Figure text:** explanatory notes and captions removed from all figure files (Figure 1 denominator note; Figure 2, Figure 3 and subgroup eFigure captions). Their content is in the draft legends, `docs/figure_legends.md`.
- **Spelling:** "cesarean" throughout (US spelling).

### Code review fixes made before the final run

- SAS/IML names are case-insensitive. Clashing names (a/A, d/D, g/G) in `12` were renamed.
- DeLong unit tests use at least 2 cases and 2 non-cases per group and check the standard errors.
- The full-sample rows of `12` are checks only and are not reported.
- PROC DATASETS cleanup in `10` used invalid syntax. The error occurred after the results were written and affected no output; corrected.

## v2.1 (December 2026)

Two sensitivity analyses added during manuscript revision. Neither changes any previously reported estimate; scripts 01–07 are unchanged.

- **`08_htn_sensitivity.sas`:** eclampsia was not reported by all states before 2022 (User Guides: South Carolina and Tennessee missing in 2016, South Carolina in 2021). Hypertensive disorder results repeated for 2022–2023 and with eclampsia excluded. Asian BMI 23–<25 vs non-Asian: RR 0.79 at the same BMI and 0.61 vs BMI 25–<30 for 2022–2023, 0.77 and 0.58 with eclampsia excluded (main analysis 0.78 and 0.59). Version A reproduces the main results exactly.
- **`09_gdm_matched_sensitivity.sas`:** gestational diabetes classification for every Asian cut-off from 18.0 to 26.0. The sensitivity-matched cut-off was 21.6 (sensitivity 78.7%, 66.8% flagged; non-Asian at 25: 78.2%, 57.3%); the proportion-matched cut-off was 22.5 (57.7% flagged, sensitivity 71.4%). The grid reproduces the main results at 23 and 25.
- **`00_run_all.sas`** now runs 01–09. Both new logs have no errors or warnings.
- **README:** run order updated; the table numbers in the CSV map now follow the revised manuscript.

## v2.0 (revised analysis, December 2026)

### Risk-matched BMI (`03_risk_matched_bmi.sas`)

Method changes:

- **Search range:** the common supported BMI range of both populations (larger 1st percentile to smaller 99th percentile: 17.3–38.4 kg/m²), not the Asian 1st–99th percentiles (16.6–38.4).
- **Intersections:** all sign changes are reported, with direction, located by linear interpolation. The earlier version took the first grid point where Asian risk reached the reference.
- **Simulation:** 2,000 joint draws of both models' coefficients instead of 1,000. The share of draws with no intersection or with multiple intersections is now reported.
- **Outcomes:** LGA and SGA added. Models are fitted on BMI-grouped counts, which gives the same estimates.

Effect on reported values:

- All previously reported intersections moved by 0.1 kg/m² or less. For example, hypertensive disorder vs non-Asian at BMI 25 went from 26.9 to 26.8.
- Gestational diabetes vs non-Asian at BMI 25 changed from "<16.6" to "no supported intersection: Asian risk above the reference at every BMI from 17.3 to 38.4".

Verification:

- All 18 models converged.
- The log has no errors or warnings.
- The maximum Asian risks for hypertensive disorder and LGA (both 14.03% when rounded) are distinct models' predictions at BMI 38.4: 14.0323% and 14.0304%.

### Alternative Asian definition (`05_adjusted_and_subgroups.sas`, Part 3)

- **Error corrected:** the list of MRACE31 codes that include Asian race had code 23 (AIAN, NHOPI and White), which contains no Asian race, and omitted code 24 (AIAN, Asian and NHOPI). The corrected list is 4, 8, 11, 13, 14, 17, 19, 20, 22, 24, 25, 26, 27, 29, 30, 31. The MRACE31 list is identical in all eight User Guides, 2016–2023 (`docs/nvss_coding_verification.md`).
- **Effect:** limited to the alternative-definition sensitivity analysis (eTable). Among non-Hispanic multiracial mothers, 667 records with code 23 were removed from the "any Asian" group and 209 records with code 24 were added. That is fewer than 0.05% of the about 2.07 million mothers in that group. The primary analysis uses MRACEHISP and is unaffected. Updated values are in `alternative_asian_definition.csv`.

### Reproducibility run (December 2026)

- **Clean run:** `00_run_all.sas` rebuilt the analytic file from the raw files and ran 01–07 with no errors or warnings. Record counts match the User Guides and the earlier exclusion counts.
- **Identical outputs:** `risk_matched_bmi.csv` and `fig2_curves.csv` are byte-for-byte identical to the earlier run. All other reported estimates match the values reported earlier.

### Reproducibility

- **`00_run_all.sas` added:** it sets the paths once, runs every script in order, and checks all logs.
- **Logs and CSV outputs:** every script writes its complete log and its results as CSV files.
- **Figures:** `r/figures.R` reads all plotted values from those CSV files. The earlier version typed in the Figure 2 risk-matched points, the Figure 3 values and the subgroup eFigure values.
- **Figure 2:** now marks the risk-matched BMI for all six outcomes.
- **Figure 1:** the flow counts are written by `07` to `fig1_flow.csv` and drawn in `r/figures.R`. The previous Python script, which had them typed in, is removed, so the project needs only SAS and R. Both `07` and `figures.R` check that each step equals the previous step minus its exclusion, that Asian plus non-Asian equals the analytic sample, and that the counts match `ana.analytic_sga`.
- **Figures 2 and 3, readability:** labels are now placed clear of the curves. Arrows stop short of the points they point to, and White mothers are drawn dashed in Figure 3. No values changed.
