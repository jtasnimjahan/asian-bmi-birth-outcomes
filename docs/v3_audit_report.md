# Version 3.0 analysis: methodological and reproducibility audit

**Repository:** jtasnimjahan/asian-bmi-birth-outcomes
**Release:** v3.0, published 19 December 2026 (tag `v3.0`, merge commit `8e3e065`, pull request #2). Releases v1.0, v2.0 and v2.1 are preserved.
**Scope:** all v3.0 SAS logs and outputs; comparison of every v2.1 and v3.0 estimate; outcome definitions and denominators; robustness and validation analyses; consistency of figures and tables; the manuscript reference list; and a clean rerun from the raw files.

## 1. Summary

Version 3.0 restricts the analysis to births to US residents (RESTATUS 1–3), defines hypertensive disorders as new-onset among mothers without chronic hypertension, requires confirmed absence of prepregnancy diabetes for gestational diabetes, and sets small and large for gestational age to missing when birthweight is implausible for gestation. The residence restriction removed 68,505 records (0.23%) and did not change any estimate materially. Changes larger than rounding arise from the revised hypertension definition.

Across 1,617 matched estimates, the largest changes from v2.1 were 0.01 for a risk ratio, 0.096 percentage points for a sensitivity (Japanese mothers, large for gestational age, BMI ≥25), 0.007 for an AUC (on the 0 to 1 scale) and 0.32 kg/m² for a risk-matched BMI (new-onset hypertensive disorder against White mothers at BMI 30, 33.06 to 32.74). Sensitivity, specificity, predictive values and shares flagged are expressed in percent; AUC is a proportion. The audit identified no finding that required a change to the study design. It identified one interpretive point, the disagreement between unadjusted and adjusted results for preterm birth and primary cesarean delivery (section 7, item 10).

## 2. Verification results

### 2.1 Logs and validation checks

All 14 SAS logs of the final run contain 0 errors, 0 warnings and 0 uninitialized variables. All 325 model fits met the convergence criterion (GCONV), with no separation, singularity or quasi-complete separation messages, and no character or numeric conversion, MERGE or invalid-data notes. Nineteen hard validation checks passed:

- Script 01: record counts at each exclusion step, RESTATUS codes limited to 1–4, and every exclusion step removing records.
- Script 07: reconciliation of the Figure 1 counts.
- Script 10: classification cells identical to script 04 (20 rows, total absolute difference 0); both risk-matched reruns complete (24 rows each).
- Script 12: DeLong unit tests; development knots equal to the primary knots; full-sample AUC equal to script 04 (maximum difference 4.7×10⁻¹¹).
- Script 13: every record assigned to exactly one denominator category for every outcome; at-risk counts equal to the number of records with a non-missing outcome.

### 2.2 Outcome definitions

Field positions were identical in all eight NVSS User Guides (2016–2023).

- Gestational diabetes: among records with prepregnancy diabetes recorded as absent (N).
- New-onset hypertensive disorder: gestational hypertension, preeclampsia or eclampsia, among records with chronic hypertension recorded as absent (N).
- Primary cesarean delivery: RDMETH_REC 3 vs 1.
- Preterm birth: obstetric estimate below 37 weeks.
- Small and large for gestational age: Aris 2017 US reference, sex-specific LMS parameters for 22–42 weeks (all 42 rows match the published tables); z beyond ±5 set to missing.

In these data, no record with chronic hypertension also had gestational hypertension or preeclampsia recorded; 4,681 had eclampsia recorded and counted as cases under the v2.1 definition. Excluding chronic hypertension therefore removed mainly non-cases and a small number of eclampsia cases. Hypertensive disorder cases fell from 88,355 to 88,145 among Asian births and from 2,159,378 to 2,152,248 among non-Asian births. Sensitivity changed by at most 0.017 percentage points; specificity, positive predictive value and the share flagged changed by up to 0.8 points.

### 2.3 Denominators

Script 13 tabulates, for each outcome and population, records at risk, not eligible, of unknown eligibility, with the outcome not reported, and not classifiable. All 27,962,128 records are accounted for under every outcome. At-risk counts equal the Table 1 denominators for Asian, non-Asian and White births (for example, gestational diabetes among Asian births: 241,563 cases + 1,493,641 non-cases = 1,735,204). Eligibility categories agree with the script 01 checks (chronic hypertension, 656,567 records; implausible birthweight for gestation, 16,866). Prepregnancy diabetes and chronic hypertension were both not reported for the same 24,477 records (992 Asian). Among records at risk of the hypertensive outcome, eclampsia was not reported for 0.8% of Asian and 2.3% of non-Asian records overall (0.5–1.3% and 1.6–3.9% per year in 2016–2021; none from 2022).

### 2.4 Figures and tables

Figure 1 counts are read from `fig1_flow.csv` and reconciled in both SAS and R. The risk-matched BMIs shown in Figure 2 (26.8, 19.1, 24.8 and 31.4; no match for gestational diabetes or small for gestational age) equal `risk_matched_bmi.csv` for the non-Asian comparator at BMI 25. Figure 3 and the subgroup eFigure are drawn directly from `classification.csv` and `asian_subgroups.csv`.

### 2.5 References

The 25 PubMed-indexed references in the manuscript were checked against PubMed for authors, year, volume, pages and DOI; all match, and none is retracted. Published corrections exist for the WHO 2004 consultation, the USPSTF 2021 statement and Dietz 2015; none affects the point cited. Harrell (a book) and the NCHS User Guides are not indexed in PubMed.

## 3. Comparison of v2.1 and v3.0 estimates

`docs/v2.1_vs_v3.0_all_estimates.csv` contains 1,633 rows: 1,617 matched comparisons (v2.1 estimate and 95% CI, v3.0 estimate and 95% CI, difference and CI overlap) and 16 unmatched rows, which are 8 Table 1 rows per version whose labels changed ("caesarean" to "cesarean"; "Hypertensive disorder" to "New-onset hypertensive disorder").

The 95% CIs of the two versions do not overlap for 44 estimates, all for the hypertensive outcome. Risks by BMI category rose by 0.03–0.77 percentage points (for example, non-Asian births at BMI ≥30, 12.94% to 13.62%), specificity by 0.4–0.8 points and positive predictive value by 0.1–0.4 points; the share flagged fell by 0.4–0.7 points, and the non-Asian and White AUCs rose by 0.007. Given the very narrow CIs, these differences reflect precision rather than substantive change.

Key estimates, non-Asian comparator:

| Outcome | Estimate | v2.1 (95% CI) | v3.0 (95% CI) | Change |
|---|---|---|---|---|
| GDM | RR vs non-Asian at 25–29.9 | 2.13 (2.11–2.15) | 2.13 (2.11–2.15) | 0.00 |
| GDM | RR vs non-Asian at 23–24.9 | 3.20 (3.17–3.23) | 3.20 (3.16–3.23) | 0.00 |
| HTN (new-onset) | RR vs non-Asian at 25–29.9 | 0.59 (0.58–0.60) | 0.58 (0.57–0.59) | -0.01 |
| HTN (new-onset) | RR vs non-Asian at 23–24.9 | 0.78 (0.77–0.79) | 0.78 (0.76–0.79) | 0.00 |
| LGA | RR vs non-Asian at 25–29.9 | 0.51 (0.50–0.52) | 0.51 (0.50–0.52) | 0.00 |
| LGA | RR vs non-Asian at 23–24.9 | 0.63 (0.62–0.63) | 0.62 (0.62–0.63) | 0.00 |
| Primary CS | RR vs non-Asian at 25–29.9 | 1.13 (1.13–1.14) | 1.13 (1.13–1.14) | 0.00 |
| Primary CS | RR vs non-Asian at 23–24.9 | 1.29 (1.28–1.30) | 1.29 (1.28–1.30) | 0.00 |
| PTB | RR vs non-Asian at 25–29.9 | 0.91 (0.90–0.92) | 0.91 (0.89–0.92) | 0.00 |
| PTB | RR vs non-Asian at 23–24.9 | 0.99 (0.97–1.00) | 0.98 (0.97–1.00) | 0.00 |
| SGA | RR vs non-Asian at 25–29.9 | 1.56 (1.55–1.57) | 1.56 (1.55–1.57) | 0.00 |
| SGA | RR vs non-Asian at 23–24.9 | 1.41 (1.40–1.42) | 1.41 (1.40–1.42) | 0.00 |
| GDM | Sensitivity, Asian BMI ≥23 (%) | 66.97 (66.78–67.16) | 66.98 (66.79–67.17) | +0.01 |
| GDM | Sensitivity, non-Asian BMI ≥25 (%) | 78.21 (78.15–78.27) | 78.22 (78.16–78.29) | +0.01 |
| HTN (new-onset) | Sensitivity, Asian BMI ≥23 (%) | 72.33 (72.04–72.64) | 72.33 (72.04–72.64) | 0.00 |
| HTN (new-onset) | Sensitivity, non-Asian BMI ≥25 (%) | 73.88 (73.82–73.94) | 73.87 (73.82–73.93) | -0.01 |
| LGA | Sensitivity, Asian BMI ≥23 (%) | 69.07 (68.79–69.35) | 69.12 (68.84–69.40) | +0.05 |
| LGA | Sensitivity, non-Asian BMI ≥25 (%) | 70.04 (69.99–70.09) | 70.07 (70.02–70.12) | +0.02 |
| Primary CS | Sensitivity, Asian BMI ≥23 (%) | 57.08 (56.90–57.24) | 57.08 (56.91–57.25) | +0.01 |
| Primary CS | Sensitivity, non-Asian BMI ≥25 (%) | 65.02 (64.97–65.07) | 65.05 (65.00–65.09) | +0.03 |
| PTB | Sensitivity, Asian BMI ≥23 (%) | 59.54 (59.27–59.81) | 59.55 (59.27–59.82) | 0.00 |
| PTB | Sensitivity, non-Asian BMI ≥25 (%) | 61.54 (61.47–61.60) | 61.55 (61.48–61.62) | +0.01 |
| GDM | AUC, Asian | 0.62 (0.62–0.62) | 0.62 (0.62–0.62) | 0.00 |
| GDM | AUC, non-Asian | 0.67 (0.67–0.67) | 0.67 (0.67–0.67) | 0.00 |
| HTN (new-onset) | AUC, Asian | 0.65 (0.65–0.65) | 0.65 (0.65–0.66) | 0.00 |
| HTN (new-onset) | AUC, non-Asian | 0.63 (0.63–0.63) | 0.64 (0.64–0.64) | +0.01 |
| LGA | AUC, Asian | 0.63 (0.62–0.63) | 0.63 (0.62–0.63) | 0.00 |
| LGA | AUC, non-Asian | 0.60 (0.60–0.60) | 0.60 (0.60–0.60) | 0.00 |
| Primary CS | AUC, Asian | 0.56 (0.55–0.56) | 0.56 (0.55–0.56) | 0.00 |
| Primary CS | AUC, non-Asian | 0.59 (0.59–0.59) | 0.59 (0.59–0.59) | 0.00 |
| PTB | AUC, Asian | 0.55 (0.55–0.55) | 0.55 (0.55–0.55) | 0.00 |
| PTB | AUC, non-Asian | 0.55 (0.55–0.55) | 0.55 (0.55–0.55) | 0.00 |
| GDM | Risk-matched Asian BMI, non-Asian at 25 | no match | no match |  |
| GDM | Risk-matched Asian BMI, non-Asian at 30 | 19.23 (19.12–19.33) | 19.24 (19.13–19.34) | +0.01 |
| HTN (new-onset) | Risk-matched Asian BMI, non-Asian at 25 | 26.82 (26.70–26.93) | 26.81 (26.70–26.92) | 0.00 |
| HTN (new-onset) | Risk-matched Asian BMI, non-Asian at 30 | 31.22 (31.05–31.39) | 31.06 (30.90–31.22) | -0.15 |
| LGA | Risk-matched Asian BMI, non-Asian at 25 | 31.42 (31.21–31.64) | 31.44 (31.23–31.67) | +0.03 |
| LGA | Risk-matched Asian BMI, non-Asian at 30 | 36.25 (35.87–36.64) | 36.31 (35.92–36.71) | +0.06 |
| Primary CS | Risk-matched Asian BMI, non-Asian at 25 | 19.07 (18.93–19.21) | 19.07 (18.93–19.21) | -0.01 |
| Primary CS | Risk-matched Asian BMI, non-Asian at 30 | 23.49 (23.37–23.61) | 23.49 (23.37–23.61) | 0.00 |
| PTB | Risk-matched Asian BMI, non-Asian at 25 | 24.80 (24.65–24.96) | 24.82 (24.68–24.98) | +0.02 |
| PTB | Risk-matched Asian BMI, non-Asian at 30 | 27.94 (27.72–28.16) | 27.96 (27.74–28.18) | +0.02 |
| SGA | Risk-matched Asian BMI, non-Asian at 25 | no match | no match |  |
| SGA | Risk-matched Asian BMI, non-Asian at 30 | no match | no match |  |


## 4. Robustness and validation

### 4.1 Population definition (script 10)

Compared with the primary analysis:

- Including births to foreign residents changed risk ratios by at most 0.002, sensitivities by at most 0.03 percentage points and risk-matched BMIs by at most 0.02 kg/m².
- Excluding from the comparator the 313,781 births to mothers reporting any Asian race changed risk ratios by at most 0.018, sensitivities by at most 0.08 points and risk-matched BMIs by at most 0.05 kg/m².
- Omitting the birthweight plausibility rule changed risk ratios for small and large for gestational age by at most 0.002.

### 4.2 Hypertension definition (script 08)

Risk ratio for Asian births at BMI 23–24.9 against non-Asian births at the same BMI:

| Version | Risk ratio |
|---|---|
| A. Primary definition, 2016–2023 | 0.78 |
| B. Primary definition, 2022–2023 | 0.79 |
| C. Eclampsia-reporting areas only | 0.78 |
| D. Gestational hypertension without eclampsia | 0.77 |
| E. v2.1 definition (chronic hypertension retained) | 0.78 |

Against non-Asian births at BMI 25–29.9, the risk ratio was 0.58–0.60 in all five versions.

### 4.3 Spline specification (script 11)

- A 0.01 kg/m² search grid reproduced the 0.1 kg/m² grid to within 0.01 kg/m².
- In 10,000 joint draws (seed 20261218), each supported match had a single intersection in at least 99.57% of draws; the exception was preterm birth against White mothers at BMI 25 (0.43% of draws with two intersections).
- With 3, 4, 5 and 6 knots, the number of intersections did not change. Ranges of the matched BMI were: gestational diabetes against non-Asian BMI 30, 19.04–19.30; hypertensive disorder, 26.78–27.14 (BMI 25) and 30.96–31.27 (BMI 30); primary cesarean, 18.85–19.40 and 23.23–23.64; preterm birth, 24.56–25.81 and 27.40–28.26; preterm birth against White mothers, 18.48–22.67 and 23.62–25.77; large for gestational age, 30.91–32.00 and 36.22–37.59.

The primary cesarean match (19.07; 95% CI 18.93–19.21) lies within the common supported BMI range (17.3–38.4 kg/m²). It was consistent across knot specifications (18.85–19.40), showed a single intersection in all 10,000 draws, and was unchanged across the three population definitions. It coincides with the lowest knot (the 5th BMI percentile of all records), a region in which Asian births are numerous. The estimate indicates that Asian mothers at about 19 kg/m² have the unadjusted primary cesarean risk of non-Asian mothers at 25 kg/m².

### 4.4 Development and validation (script 12)

- Random split: validation AUCs were within 0.004 of development AUCs; calibration slopes were 0.98–1.01; observed and predicted risks differed by at most 0.07 percentage points.
- Temporal split (development 2016–2021, validation 2022–2023): AUCs fell by at most 0.014, but observed risks exceeded predicted risks for gestational diabetes (Asian births, 15.9% vs 14.1%) and hypertensive disorders (Asian births, 6.7% vs 5.0%; non-Asian births, 10.3% vs 8.1%); calibration slopes were 0.91–1.09, and each cut-off flagged more births in 2022–2023.
- The sensitivity-matched gestational diabetes cut-off chosen in development was 21.6 in both splits; the proportion-matched cut-off was 22.5 in the random split and 22.4 in the temporal split.

## 5. Reproducibility

Scripts 01 to 13 were rerun on 19 December 2026 (03:07–03:30) from the raw NVSS files into a new, empty folder. All 14 logs contained 0 errors and 0 warnings, and all 19 validation checks passed. Of 37 CSV outputs, 36 were byte-for-byte identical to the original v3.0 run; `outcome_denominators.csv` differed only in two category labels that were no longer truncated, with identical counts. All eight figure files (Figures 1–3 and the subgroup eFigure, in PNG and TIFF) were byte-for-byte identical.

## 6. Figures

Figure 1 shows the residence exclusion as the first step and describes the sample as birth records. Explanatory notes and captions were removed from all figure files; their content is in the draft legends (`docs/figure_legends.md`), which state that the matches shown in Figure 2 refer to the non-Asian risk at BMI 25 only and were sought within the common supported BMI range (17.3–38.4 kg/m²).

## 7. Methodological limitations

1. **Preterm birth matching against White mothers is sensitive to the spline specification** (18.5–22.7 kg/m² across knots), because the curve flattens near its minimum. Against non-Asian mothers it is moderately stable (24.6–25.8). Preterm birth matches are imprecise, and no cut-off should rest on them.
2. **The large-for-gestational-age match against non-Asian BMI 30 (36.3 kg/m²) lies near the upper limit of the supported range (38.4),** where Asian data are sparse, and ranged from 36.2 to 37.6 across knots.
3. **Secular trends.** Gestational diabetes and hypertensive disorders became more common, and more births were flagged, in 2022–2023. Absolute risks, predictive values and shares flagged are therefore period-specific; relative comparisons and discrimination were stable.
4. **Eclampsia non-reporting.** Eclampsia was not reported for residents of South Carolina and Tennessee in 2016–2019 and of South Carolina in 2020–2021 (663,991 resident records; 0.8% of Asian and 2.3% of non-Asian records at risk). In those records RF_EHYPE is coded N without confirming absence. In the primary analysis, a record with gestational hypertension and eclampsia both coded N is a non-case regardless of the reporting flag, so eclampsia not also recorded as gestational hypertension or preeclampsia would be missed in non-reporting areas and the composite outcome could be underestimated there. Restricting to reporting areas gave the same results (risk ratios 0.78 at the same BMI and 0.58 against BMI 25–29.9).
5. **Superimposed preeclampsia** cannot be identified; mothers with chronic hypertension are therefore excluded rather than studied.
6. **Birthweight reference.** In 2017, the reference year, about 10.6–11.8% of term births in the analytic sample fell below the 10th percentile and 10.5–11.1% above the 90th, rather than 10%. This affects absolute prevalence of small and large for gestational age; whether the departure differs between Asian and non-Asian births was not assessed.
7. **Ascertainment.** Birth certificates under-report gestational diabetes and hypertensive disorders, prepregnancy BMI is largely self-reported, and the timing and method of gestational diabetes screening are not recorded.
8. **Unit of analysis.** Repeated births to the same mother cannot be linked in the public-use files, so CIs treat births as independent; the resulting underestimation cannot be quantified from these data.
9. **Discrimination.** AUCs were 0.55–0.67 for every outcome and population; BMI cut-offs are one input to risk assessment, not screening tests.
10. **Unadjusted and adjusted results disagree for two outcomes.** The primary analyses are unadjusted by design. Adjusted risk ratios changed by at most 0.006 from v2.1, but within v3.0 the adjusted and unadjusted comparisons (Asian births at BMI 23–24.9 against non-Asian births at the same BMI / at BMI 25–29.9) were:

    | Outcome | Unadjusted RR | Adjusted RR | Agreement |
    |---|---|---|---|
    | Gestational diabetes | 3.20 / 2.13 | 2.41 / 1.66 | Same direction, attenuated |
    | New-onset hypertensive disorder | 0.78 / 0.58 | 0.91 / 0.67 | Same direction, attenuated |
    | Small for gestational age | 1.41 / 1.56 | 1.66 / 1.85 | Same direction, stronger |
    | Large for gestational age | 0.62 / 0.51 | 0.58 / 0.47 | Same direction |
    | Primary cesarean delivery | 1.29 / 1.13 | 1.07 / 0.93 | Attenuated at the same BMI; reversed against BMI 25–29.9 |
    | Preterm birth | 0.98 / 0.91 | 1.20 / 1.14 | Reversed |

    For primary cesarean delivery and preterm birth, the unadjusted comparisons are not robust to adjustment for maternal age, parity and the other covariates. They describe BMI as a stand-alone marker rather than an etiologic difference, and neither outcome supports or argues against a cut-off of 23. Results without marital status followed the same pattern (primary cesarean 1.04 / 0.90; preterm birth 1.17 / 1.11).

## 8. Implications for the manuscript

The manuscript revision based on v3.0 updates all counts and estimates to v3.0 (analytic sample 27,962,128 birth records; Asian 1,756,026); describes the residence restriction and the unit of analysis; corrects the eclampsia non-reporting periods; defines hypertensive disorders as new-onset; reports the hypertension sensitivity analyses (versions B to E), the spline robustness, the validation results and the outcome denominators; states the limitations in section 7; and does not cite preterm birth or primary cesarean delivery for or against a cut-off of 23. Two reference items remain for the authors: the access date of the NCHS User Guides, and the author list of the STROBE statement (seven authors; listed as the first three followed by "et al.").
