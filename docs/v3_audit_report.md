# v3.0 resident-only rerun: final methodological and reproducibility audit

Date: 19 December 2026. Scope: every v3.0 SAS log and output, the v2.1 vs v3.0 comparison of every estimate, outcome definitions and denominators, the robustness and validation analyses, figure-to-table consistency, and the manuscript's reference list. Nothing has been merged or released.

*Revised 19 December 2026 after independent review: corrected row counts, largest changes, the HTN sensitivity explanation, adjusted vs unadjusted concordance, two overstatements, and the description of how eclampsia non-reporting enters the primary outcome.*

## 1. Verdict

The v3.0 results are sound, and they support the same conclusions as v2.1. The resident-only restriction removed 68,505 records (0.23%) and changed no estimate meaningfully. The only changes larger than rounding come from the new hypertension definition, which excludes chronic hypertension from the denominator. Across all matched comparisons, the largest changes are: relative risk 0.01; sensitivity 0.096 percentage points (Japanese mothers, LGA, BMI ≥25); AUC 0.007 (a proportion, on the 0 to 1 scale); risk-matched BMI 0.32 kg/m² (HTN vs White mothers at BMI 30, 33.06 to 32.74). Sensitivities, specificities, PPVs and shares flagged are reported in percent; AUC is a proportion. No finding requires a change to the study design or its interpretation.

## 2. What was verified

**SAS logs (all 14).** 0 warnings and 0 uninitialized variables. All 325 model fits converged (GCONV criterion met), with no separation, singularity or quasi-complete warnings. There are no character or numeric conversion notes, no MERGE notes and no invalid-data notes. The only 2 errors are in the 10 log: a PROC DATASETS cleanup statement with invalid syntax. That statement ran after the results were written and affected no output, and it is corrected in the code.

**Hard validation checks (17 passed, 0 failed):**
- 01: record counts at each step, RESTATUS codes, every exclusion step removing records.
- 07: Figure 1 reconciliation.
- 10: classification cells identical to 04 (20 rows, total absolute difference 0); both risk-matched reruns complete (24 rows each).
- 12: DeLong unit tests; development knots equal to the primary knots; full-sample AUC equal to 04 (maximum difference 4.7×10⁻¹¹).

**Outcome definitions** (code reviewed against the NVSS User Guides; field positions identical in all 8 guides):
- GDM: among records with prepregnancy diabetes confirmed absent (N).
- New-onset hypertensive disorder: gestational hypertension, preeclampsia or eclampsia, among records with chronic hypertension confirmed absent (N).
- Primary cesarean: RDMETH_REC 3 vs 1.
- Preterm birth: obstetric estimate <37 weeks.
- SGA and LGA: Aris 2017 US reference, sex-specific LMS for 22–42 weeks (all 42 rows match the published tables); |z|>5 set to missing.

The HTN definition change works mainly through the non-cases. Mothers with chronic hypertension are never coded with gestational hypertension or preeclampsia, but some have eclampsia recorded (4,681 records in the v3 audit), and under the v2.1 definition these counted as cases. Excluding chronic hypertension therefore removed many non-cases and a small number of eclampsia cases. Residence excluded a few more of both. Asian HTN cases fell from 88,355 (v2.1) to 88,145 (v3.0) and non-Asian from 2,159,378 to 2,152,248. Sensitivity changed by at most 0.017 percentage points, while specificity, PPV and the share flagged moved by up to 0.8 points.

**Denominators.** Table 1 at-risk counts agree with the classification cell totals. The new script 13 writes the separate counts of ineligible records, records of unknown eligibility, records with the outcome not reported and records that cannot be classified. It also checks that every record falls in exactly one category, and that the at-risk count equals the number of records with a non-missing outcome. **STEP3 result (19 December 2026):** both internal checks passed (0 disagreements; all 27,962,128 records accounted for under every outcome). For every outcome the at-risk counts equal the Table 1 denominators for Asian, non-Asian and White births (e.g. GDM Asian 241,563 + 1,493,641 = 1,735,204; HTN Asian 88,145 + 1,643,821 = 1,731,966). The eligibility categories match the 01 checks: chronic hypertension 656,567; |z|>5 16,866. HTN cases (Asian 88,145; non-Asian 2,152,248) equal the classification cell totals. Births with prepregnancy diabetes and chronic hypertension both not reported number 24,477 (Asian 992), the same records for both outcomes. Among records at risk of the hypertensive outcome, eclampsia was not reported for 0.5–1.3% of Asian and 1.6–3.9% of non-Asian records a year in 2016–2021, and 0% from 2022.

**Figure-to-table consistency.**
- Figure 1 counts are drawn from fig1_flow.csv and asserted in both SAS and R.
- The Figure 2 matches (26.8, 19.1, 24.8, 31.4; no match for GDM and SGA) equal risk_matched_bmi.csv for the non-Asian comparator at BMI 25.
- Figure 3 and the subgroup eFigure read classification.csv and asian_subgroups.csv directly.

**References.** The 25 PubMed-indexed references were checked against PubMed for authors, year, volume, pages and DOI, and all match. None is retracted. WHO 2004, USPSTF 2021 and Dietz 2015 carry published corrections, which do not affect the points cited. Harrell (a book) and the NCHS User Guides are not in PubMed. Two formatting fixes are listed in section 7.

## 3. v2.1 vs v3.0: every estimate

`v2.1_vs_v3.0_all_estimates.csv` has 1,633 rows: 1,617 matched v2.1 vs v3.0 comparisons (v2.1 value and CI, v3.0 value and CI, difference, CI overlap) and 16 unmatched rows. The unmatched rows are 8 Table 1 rows per version whose labels changed ("caesarean" to "cesarean"; "Hypertensive disorder" to "New-onset hypertensive disorder"), so their values appear in the file without a partner.

The 95% CIs of v2.1 and v3.0 fail to overlap for 44 estimates. All 44 involve the hypertensive outcome, and the cause is the new definition, not residence:
- HTN risk by BMI category rises by 0.03–0.77 percentage points, because chronic hypertension (non-cases) is removed from the denominator. For example, non-Asian at BMI ≥30 goes from 12.94% to 13.62%.
- HTN specificity rises by 0.4–0.8 points, PPV by 0.1–0.4 points and the share flagged falls by 0.4–0.7 points.
- Non-Asian and White HTN AUC rise by 0.007.

With CIs this narrow, non-overlap reflects precision, not a substantive change.

Key estimates (non-Asian comparator):

| Outcome | Estimate | v2.1 (95% CI) | v3.0 (95% CI) | Change |
|---|---|---|---|---|
| GDM | RR vs non-Asian at 25-<30 | 2.13 (2.11–2.15) | 2.13 (2.11–2.15) | -0.00 |
| GDM | RR vs non-Asian at 23-<25 | 3.20 (3.17–3.23) | 3.20 (3.16–3.23) | -0.00 |
| HTN (new-onset) | RR vs non-Asian at 25-<30 | 0.59 (0.58–0.60) | 0.58 (0.57–0.59) | -0.01 |
| HTN (new-onset) | RR vs non-Asian at 23-<25 | 0.78 (0.77–0.79) | 0.78 (0.76–0.79) | -0.00 |
| LGA | RR vs non-Asian at 25-<30 | 0.51 (0.50–0.52) | 0.51 (0.50–0.52) | -0.00 |
| LGA | RR vs non-Asian at 23-<25 | 0.63 (0.62–0.63) | 0.62 (0.62–0.63) | -0.00 |
| Primary CS | RR vs non-Asian at 25-<30 | 1.13 (1.13–1.14) | 1.13 (1.13–1.14) | +0.00 |
| Primary CS | RR vs non-Asian at 23-<25 | 1.29 (1.28–1.30) | 1.29 (1.28–1.30) | +0.00 |
| PTB | RR vs non-Asian at 25-<30 | 0.91 (0.90–0.92) | 0.91 (0.89–0.92) | -0.00 |
| PTB | RR vs non-Asian at 23-<25 | 0.99 (0.97–1.00) | 0.98 (0.97–1.00) | -0.00 |
| SGA | RR vs non-Asian at 25-<30 | 1.56 (1.55–1.57) | 1.56 (1.55–1.57) | +0.00 |
| SGA | RR vs non-Asian at 23-<25 | 1.41 (1.40–1.42) | 1.41 (1.40–1.42) | +0.00 |
| GDM | Sensitivity, Asian BMI ≥23 (%) | 66.97 (66.78–67.16) | 66.98 (66.79–67.17) | +0.01 |
| GDM | Sensitivity, NonAsian BMI ≥25 (%) | 78.21 (78.15–78.27) | 78.22 (78.16–78.29) | +0.01 |
| HTN (new-onset) | Sensitivity, Asian BMI ≥23 (%) | 72.33 (72.04–72.64) | 72.33 (72.04–72.64) | -0.00 |
| HTN (new-onset) | Sensitivity, NonAsian BMI ≥25 (%) | 73.88 (73.82–73.94) | 73.87 (73.82–73.93) | -0.01 |
| LGA | Sensitivity, Asian BMI ≥23 (%) | 69.07 (68.79–69.35) | 69.12 (68.84–69.40) | +0.05 |
| LGA | Sensitivity, NonAsian BMI ≥25 (%) | 70.04 (69.99–70.09) | 70.07 (70.02–70.12) | +0.02 |
| Primary CS | Sensitivity, Asian BMI ≥23 (%) | 57.08 (56.90–57.24) | 57.08 (56.91–57.25) | +0.01 |
| Primary CS | Sensitivity, NonAsian BMI ≥25 (%) | 65.02 (64.97–65.07) | 65.05 (65.00–65.09) | +0.03 |
| PTB | Sensitivity, Asian BMI ≥23 (%) | 59.54 (59.27–59.81) | 59.55 (59.27–59.82) | +0.00 |
| PTB | Sensitivity, NonAsian BMI ≥25 (%) | 61.54 (61.47–61.60) | 61.55 (61.48–61.62) | +0.01 |
| GDM | AUC, Asian | 0.62 (0.62–0.62) | 0.62 (0.62–0.62) | +0.00 |
| GDM | AUC, NonAsian | 0.67 (0.67–0.67) | 0.67 (0.67–0.67) | -0.00 |
| HTN (new-onset) | AUC, Asian | 0.65 (0.65–0.65) | 0.65 (0.65–0.66) | +0.00 |
| HTN (new-onset) | AUC, NonAsian | 0.63 (0.63–0.63) | 0.64 (0.64–0.64) | +0.01 |
| LGA | AUC, Asian | 0.63 (0.62–0.63) | 0.63 (0.62–0.63) | +0.00 |
| LGA | AUC, NonAsian | 0.60 (0.60–0.60) | 0.60 (0.60–0.60) | -0.00 |
| Primary CS | AUC, Asian | 0.56 (0.55–0.56) | 0.56 (0.55–0.56) | +0.00 |
| Primary CS | AUC, NonAsian | 0.59 (0.59–0.59) | 0.59 (0.59–0.59) | +0.00 |
| PTB | AUC, Asian | 0.55 (0.55–0.55) | 0.55 (0.55–0.55) | +0.00 |
| PTB | AUC, NonAsian | 0.55 (0.55–0.55) | 0.55 (0.55–0.55) | -0.00 |
| GDM | Risk-matched Asian BMI, non-Asian at 25 | no match | no match |  |
| GDM | Risk-matched Asian BMI, non-Asian at 30 | 19.23 (19.12–19.33) | 19.24 (19.13–19.34) | +0.01 |
| HTN (new-onset) | Risk-matched Asian BMI, non-Asian at 25 | 26.82 (26.70–26.93) | 26.81 (26.70–26.92) | -0.00 |
| HTN (new-onset) | Risk-matched Asian BMI, non-Asian at 30 | 31.22 (31.05–31.39) | 31.06 (30.90–31.22) | -0.15 |
| LGA | Risk-matched Asian BMI, non-Asian at 25 | 31.42 (31.21–31.64) | 31.44 (31.23–31.67) | +0.03 |
| LGA | Risk-matched Asian BMI, non-Asian at 30 | 36.25 (35.87–36.64) | 36.31 (35.92–36.71) | +0.06 |
| Primary CS | Risk-matched Asian BMI, non-Asian at 25 | 19.07 (18.93–19.21) | 19.07 (18.93–19.21) | -0.01 |
| Primary CS | Risk-matched Asian BMI, non-Asian at 30 | 23.49 (23.37–23.61) | 23.49 (23.37–23.61) | -0.00 |
| PTB | Risk-matched Asian BMI, non-Asian at 25 | 24.80 (24.65–24.96) | 24.82 (24.68–24.98) | +0.02 |
| PTB | Risk-matched Asian BMI, non-Asian at 30 | 27.94 (27.72–28.16) | 27.96 (27.74–28.18) | +0.02 |
| SGA | Risk-matched Asian BMI, non-Asian at 25 | no match | no match |  |
| SGA | Risk-matched Asian BMI, non-Asian at 30 | no match | no match |  |


## 4. Robustness

**Population definition (script 10)**, against the primary analysis:
- All births, including foreign residents: relative risks change by at most 0.002, sensitivities by at most 0.03 points, risk-matched BMI by at most 0.02 kg/m².
- Stricter comparator, excluding 313,781 births to mothers of any Asian race: relative risks change by at most 0.018, sensitivities by at most 0.08 points, risk-matched BMI by at most 0.05 kg/m², and the matched Asian BMI for GDM vs non-Asian BMI 30 goes from 19.24 to 19.19.
- SGA/LGA without the |z|>5 rule: relative risks change by at most 0.002.

**Hypertension definition (script 08):** the Asian vs non-Asian RR at the same BMI (23–24.9) is:

| Version | RR |
|---|---|
| A, primary | 0.78 |
| B, 2022–2023 | 0.79 |
| C, eclampsia-reporting areas only | 0.78 |
| D, gestational hypertension only | 0.77 |
| E, v2.1 definition | 0.78 |

Against non-Asian BMI 25–29.9 the RR is 0.58 to 0.60 in all five versions.

**Spline specification (script 11).**
- A 0.01 grid reproduces the 0.1 grid to within 0.01 kg/m².
- In 10,000 joint draws (seed 20261218), every supported match had a single intersection in at least 99.57% of draws. The one exception is PTB vs White at BMI 25, where 0.43% of draws showed two intersections.
- Across 3, 4, 5 and 6 knots, the number of intersections never changed. The matched BMI ranges were:
  - GDM vs non-Asian BMI 30: 19.04 to 19.30
  - HTN vs non-Asian BMI 25: 26.78 to 27.14; at BMI 30: 30.96 to 31.27
  - Primary cesarean vs non-Asian BMI 25: 18.85 to 19.40; at BMI 30: 23.23 to 23.64
  - PTB vs non-Asian BMI 25: 24.56 to 25.81; at BMI 30: 27.40 to 28.26
  - PTB vs White BMI 25: **18.48 to 22.67**; at BMI 30: 23.62 to 25.77
  - LGA vs non-Asian BMI 25: 30.91 to 32.00; at BMI 30: **36.22 to 37.59**

**Primary cesarean crossing at 19.1 kg/m².** The match lies inside the common supported range (17.3 to 38.4 kg/m²), not at its edge. It is 19.07 (95% CI 18.93 to 19.21) and is supported by every specification: 18.85 to 19.40 across 3 to 6 knots, a single intersection in 100% of the 10,000 draws, and identical in all three population definitions. It coincides with the lowest knot (the 5th BMI percentile of all records), but Asian mothers are concentrated at low BMI, so this region is well populated. The finding is robust. Its meaning is that Asian mothers at about 19 kg/m² already have the primary cesarean risk of non-Asian mothers at 25.

**Development and validation (script 12).**
- Random split: AUC in validation within 0.004 of development; calibration slope 0.98 to 1.01; observed and predicted risks within 0.07 points.
- Temporal split (2016–2021 to 2022–2023): AUC falls by at most 0.014, but observed risks in 2022–2023 exceed predicted for GDM (Asian 15.9% vs 14.1%) and HTN (Asian 6.7% vs 5.0%; non-Asian 10.3% vs 8.1%), with calibration slopes 0.91 to 1.09. More records are also flagged in 2022–2023 (rising BMI).
- GDM matched cut-offs chosen in development transfer to validation. The sensitivity-matched cut-off is 21.6 in both splits; the proportion-matched cut-off is 22.5 (random) and 22.4 (temporal).

## 5. Figure changes

- **Figure 1:** the group boxes read "Births to Asian mothers" and "Births to all other mothers", and the comparator box reads "births to non-Hispanic White mothers". The figure describes birth records throughout.
- **Figure 2:**
  - A caption states that the circles and dotted lines are matches to the non-Asian risk at BMI 25 only, and that matches at BMI 30 are reported in the tables.
  - The caption states that matches were sought only within the common supported range (17.3 to 38.4 kg/m²) and that the curves are drawn within each group's 1st to 99th percentile.
  - The no-match notes read "No match at BMI 25: Asian risk higher throughout", where "throughout" is defined in the caption as within that supported range.

## 6. Remaining methodological weaknesses (for the limitations section)

1. **PTB matching is specification-sensitive against White mothers:** 18.5 to 22.7 kg/m² across knots, because the U-shaped curve flattens near its minimum. PTB vs non-Asian is moderately stable (24.6 to 25.8). PTB matches should be described as imprecise, and no cut-off should rest on them.
2. **The LGA match at non-Asian BMI 30 (36.3) is near the top of the supported range (38.4),** where Asian data are sparse, and it ranges from 36.2 to 37.6 across knots. Report it, but don't interpret it clinically.
3. **Secular trends:** absolute risks, PPV and the share flagged are period-specific (GDM and HTN rose in 2022–2023). Relative comparisons and discrimination are stable.
4. **Eclampsia non-reporting:** SC and TN in 2016–2019, and SC in 2020–2021; 663,991 resident records in all. It differs by population (Asian 0.8%, non-Asian 2.2%). In those areas RF_EHYPE is coded N without being confirmed absence. In the primary analysis, as in all published natality tabulations, a record with gestational hypertension and eclampsia both coded N counts as a non-case whatever the eclampsia flag, so in non-reporting areas eclampsia not coded as gestational hypertension or preeclampsia would be missed and the composite outcome could be underestimated. Restricting to reporting areas (script 08, version C) gave the same results (RR 0.78 at the same BMI and 0.58 vs BMI 25–<30, as in the primary analysis).
5. **Superimposed preeclampsia** cannot be identified, so mothers with chronic hypertension are excluded rather than studied.
6. **Aris reference calibration:** in 2017, the reference's own year, about 10.5 to 11.8% of term births in our analytic sample fall below the 10th percentile and 10.5 to 11% above the 90th, rather than exactly 10%. This shifts absolute SGA and LGA prevalence. Its effect on between-group comparisons was not assessed: it would be unimportant only if the departure were similar in Asian and non-Asian births, and we did not test that.
7. **Birth certificate ascertainment:** GDM and HTN are under-reported, BMI is self-reported, and GDM screening and diagnosis timing are not recorded.
8. **Records are births, not mothers:** repeated births to the same mother cannot be linked in the public-use files, so the CIs treat births as independent. The resulting underestimation of the CIs cannot be quantified from these data.
9. **BMI alone is a weak classifier:** AUC is 0.55 to 0.67 for every outcome and population. The paper should frame BMI cut-offs as one input to risk assessment, not as a screening test.
10. **The primary analyses are unadjusted by design, and adjustment changes some conclusions.** Adjusted RRs moved by at most 0.006 from v2.1, but adjusted and unadjusted results differ within v3.0 (Asian vs non-Asian, at BMI 23–24.9 / against BMI 25–29.9):

    | Outcome | Unadjusted RR | Adjusted RR | Agreement |
    |---|---|---|---|
    | GDM | 3.20 / 2.13 | 2.41 / 1.66 | Same direction, attenuated |
    | HTN (new-onset) | 0.78 / 0.58 | 0.91 / 0.68 | Same direction, attenuated |
    | SGA | 1.41 / 1.56 | 1.66 / 1.85 | Same direction, stronger |
    | LGA | 0.62 / 0.51 | 0.58 / 0.47 | Same direction |
    | Primary cesarean | 1.29 / 1.13 | 1.07 / 0.93 | Attenuated at the same BMI; reverses against 25–29.9 |
    | Preterm birth | 0.98 / 0.91 | 1.20 / 1.14 | Reverses: lower or similar risk unadjusted, higher after adjustment |

    For primary cesarean and preterm birth the unadjusted comparisons are not robust to confounding by maternal age, parity and the other covariates. They describe how BMI performs as a stand-alone marker, not an etiologic difference, and neither outcome should be cited for or against a cut-off of 23. The manuscript already reports the preterm reversal and the same-BMI cesarean attenuation, but not the cesarean reversal against BMI 25–29.9. Without marital status the pattern is the same (cesarean 1.04 / 0.91; preterm 1.17 / 1.11).

None of these calls for new analyses. Each is a matter of transparent reporting, and item 10 also bears on interpretation.

## 7. Manuscript items to correct at the revision stage (not yet applied)

- Every count: v2.1 figures (e.g. 28,024,153; Asian 1,758,116) must be replaced by v3.0 (27,962,128; Asian 1,756,026).
- Add the residence restriction to the Methods, Figure 1 and the abstract. Describe the sample as birth records.
- **The eclampsia statement is incorrect.** The draft says it was missing for SC and TN in 2016 and SC in 2021. The v3 flag audit shows SC and TN in 2016–2019 and SC in 2020–2021.
- Limitations: state that in eclampsia non-reporting areas the composite hypertensive outcome treats eclampsia coded N as absent and could be underestimated there, and that restricting to reporting areas gave consistent results.
- HTN definition: change to "new-onset, among births to mothers without chronic hypertension". Replace "with eclampsia excluded" by the reporting-area analysis (C) and the gestational-hypertension-only analysis (D).
- Report the primary cesarean robustness (18.85 to 19.40) and the PTB and LGA cautions above.
- References: the STROBE reference (von Elm 2007) has 7 authors but lists 6 without "et al.". The NCHS reference still reads "Accessed [date]".

## 8. Still to do before approval

1. ~~Run STEP3 and the updated figures.R~~ Done 19 December 2026; denominators reconcile (section 2).
2. ~~Final from-scratch reproducibility run~~ Done 19 December 2026 (03:07–03:30): scripts 01 to 13 run from the raw NVSS files into a new folder. All 14 logs have 0 errors and 0 warnings, and all 19 validation checks passed. Of the 37 CSV outputs, 36 are byte-for-byte identical to the v3 run. The one difference is `outcome_denominators.csv`, where two status labels are no longer truncated ("(22-42 weeks)"); every count is identical. All 8 figure files (Figures 1–3 and the subgroup eFigure, PNG and TIFF) drawn from the two runs are byte-for-byte identical.
3. ~~Update README, CHANGELOG (v3.0 entry) and docs/nvss_coding_verification.md~~ Done.
4. After your approval: manuscript revision, merge, and the v3.0 release.
