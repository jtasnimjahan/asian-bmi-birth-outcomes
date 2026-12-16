# Changelog

Changes since release `v1.0` (code for the November 2026 submission) that affect previously reported estimates. Values before and after are as printed by the SAS scripts.

## Unreleased (revised analysis, December 2026)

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
