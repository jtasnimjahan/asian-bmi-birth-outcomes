# NVSS coding verification, 2016–2023

The field positions, lengths and codes read in `sas/01_build_analytic_file.sas` were checked against the record layout in each year's NCHS *User Guide to the Natality Public Use File* (2016, 2017, 2018, 2019, 2020, 2021, 2022 and 2023), using the PDFs from the NCHS Vital Statistics Online Data Portal. The layout text for each field was extracted from all eight guides and compared year by year (December 2026).

## Field positions

All 26 fields read by `01` have the same position and length in all eight years, and these match the `input` statement.

| Field | Position | Length | Field | Position | Length |
|---|---|---|---|---|---|
| MAGER | 75–76 | 2 | RF_PDIAB | 313 | 1 |
| MAGER9 | 79 | 1 | RF_GDIAB | 314 | 1 |
| MBSTATE_REC | 84 | 1 | RF_PHYPE | 315 | 1 |
| MRACE31 | 105–106 | 2 | RF_GHYPE | 316 | 1 |
| MRACE6 | 107 | 1 * | RF_EHYPE | 317 | 1 |
| MRACE15 | 108–109 | 2 | F_RF_GDIAB | 320 | 1 |
| MRACEHISP | 117 | 1 | RDMETH_REC | 407 | 1 |
| DMAR | 120 | 1 | PAY_REC | 436 | 1 |
| MEDUC | 124 | 1 | DPLURAL | 454 | 1 |
| LBO_REC | 179 | 1 | SEX | 475 | 1 |
| PRECARE5 | 227 | 1 | OEGEST_COMB | 499–500 | 2 |
| CIG_REC | 269 | 1 | DBWT | 504–507 | 4 |
| BMI | 283–286 | 4 | BMI_R | 287 | 1 |

\* The 2016–2022 guides print length 2 for MRACE6, which would overlap MRACE15 at 108. The 2023 guide prints 1. MRACE6 is read as length 1.

## Codes used in the analysis

Code lists were identical in all eight years for every field below, except where noted.

| Item | Guide codes | Use in `01` |
|---|---|---|
| Singleton | DPLURAL 1 = single (top category 5+ in 2016–2019, 4+ from 2020) | `dplural = 1` |
| Prepregnancy BMI | 13.0–69.9; 99.9 unknown | `13.0 <= bmi <= 69.9 and bmi_r ne 9` |
| Race/Hispanic origin | MRACEHISP 1–6 non-Hispanic groups, 4 = non-Hispanic Asian only, 7 Hispanic, 8 unknown (only the explanatory note changed in 2020) | Asian = 4; 8 excluded |
| Nativity | MBSTATE_REC 1 US, 2 outside US, 3 unknown | 3 excluded |
| Gestational diabetes | RF_GDIAB Y/N/U; RF_PDIAB Y/N/U | Y = 1, N = 0, U = missing; missing if RF_PDIAB = Y |
| Hypertensive disorder | RF_GHYPE, RF_EHYPE (eclampsia) Y/N/U | 1 if either Y; 0 if both N; else missing |
| Primary caesarean | RDMETH_REC 1 vaginal (no previous CS), 2 VBAC, 3 primary CS, 4 repeat CS, 5–6 previous CS unknown, 9 not stated | Among codes 1 and 3: 3 = case. Others missing |
| Preterm birth | OEGEST_COMB 17–47 weeks; 99 not stated | `< 37`; 99 missing |
| SGA / LGA | DBWT 0227–8165 g, 9999 not stated; SEX M/F | 9999 missing; Aris 2019 LMS by sex and week |
| Marital status | DMAR 1 married, 2 unmarried | "Not reported" category (see below) |

## Alternative Asian definition (MRACE31)

The MRACE31 code list is word-for-word identical in all eight guides. The codes that include Asian race, alone or in combination, are:

**4, 8, 11, 13, 14, 17, 19, 20, 22, 24, 25, 26, 27, 29, 30, 31**

The earlier list in `05_adjusted_and_subgroups.sas` had code 23 (AIAN, NHOPI and White, no Asian race) in place of code 24 (AIAN, Asian and NHOPI). This is corrected. See `CHANGELOG.md`.

## Reporting notes

- **Revised certificate:** starting in 2016, all states and the District of Columbia report on the 2003 revised certificate (2016 guide), so BMI and the risk-factor items are available nationally for every year studied.
- **Gestational diabetes:** the reporting flag F_RF_GDIAB (0 non-reporting, 1 reporting) is tabulated by year in `01` as a check.
- **Marital status:** from 2017, NCHS does not release record-level marital status for births occurring in or to residents of California because of state statutory restrictions (2017 guide onward). These records are kept as "not reported" in the adjusted models, with a sensitivity model that omits marital status (`05`, Part 2b).
- **BMI_R:** every guide prints the obesity I range as "35.0–34.9" (meaning 30.0–34.9). The analysis uses continuous BMI, so this does not affect it.
