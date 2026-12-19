/******************************************************************************
*** 01_build_analytic_file.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Read the NVSS natality public-use files, 2016-2023, pool them
***           (ana.allyears), apply exclusions and derive the outcomes:
***           GDM, hypertensive disorder, primary cesarean, preterm birth,
***           and SGA/LGA from the Aris et al. 2019 US birthweight
***           reference (sex-specific LMS, 22-42 weeks).
*** Produces: ana.allyears, ana.analytic_pooled, ana.analytic_sga;
***           Figure 1 counts; data checks.
*** Run time: about 30-60 minutes
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */
%if not %symexist(rawdir) %then %do; %let rawdir = /path/to/nvss/files; %end;
%let raw = &rawdir;                   /* folder with the raw NVSS .txt files */

%include "&codedir/_assert.sas";      /* hard validation checks */

/* keep the full log for this run */
proc printto log="&outdir/01_build_analytic_file.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

/* NVSS public-use file names, as downloaded from CDC */
%let f2016 = &raw./Nat2016PublicUS.c20170517.r20190620.txt;
%let f2017 = &raw./Nat2017PublicUS.c20180516.r20180808.txt;
%let f2018 = &raw./Nat2018PublicUS.c20190509.r20190717.txt;
%let f2019 = &raw./Nat2019PublicUS.c20200506.r20200915.txt;
%let f2020 = &raw./Nat2020PublicUS.c20210506.r20210812.txt;
%let f2021 = &raw./Nat2021US.txt;
%let f2022 = &raw./Nat2022PublicUS.c20230504.r20230822.txt;
%let f2023 = &raw./Nat2023PublicUS.c20240509.r20240724.txt;


/*============================================================================
  1. READ AND POOL 2016-2023
============================================================================*/

%macro readnat(yr, filepath);
  data yr&yr;
    infile "&filepath" lrecl=2000 missover;
    input
      @75   mager        2.    /* maternal age                          */
      @79   mager9       1.    /* age recode 9                          */
      @84   mbstate_rec  1.    /* nativity: 1 US, 2 foreign, 3 unknown  */
      @104  restatus     1.    /* residence: 1-3 US resident, 4 foreign */
      @105  mrace31      2.    /* race recode 31                        */
      @107  mrace6       1.    /* race recode 6                         */
      @108  mrace15      2.    /* race recode 15 (04 = Asian Indian)    */
      @117  mracehisp    1.    /* race/Hispanic origin                  */
      @120  dmar         1.    /* marital status                        */
      @124  meduc        1.    /* education                             */
      @179  lbo_rec      1.    /* live birth order recode               */
      @227  precare5     1.    /* trimester prenatal care began         */
      @269  cig_rec     $1.    /* smoking Y/N/U                         */
      @283  bmi          4.    /* prepregnancy BMI                      */
      @287  bmi_r        1.    /* BMI recode (9 = unknown)              */
      @313  rf_pdiab    $1.    /* pre-pregnancy diabetes                */
      @314  rf_gdiab    $1.    /* gestational diabetes                  */
      @315  rf_phype    $1.    /* pre-pregnancy hypertension            */
      @316  rf_ghype    $1.    /* gestational hypertension              */
      @317  rf_ehype    $1.    /* eclampsia                             */
      @319  f_rf_pdiab   1.    /* prepregnancy diabetes reporting flag  */
      @320  f_rf_gdiab   1.    /* GDM reporting flag, 1 = reports       */
      @321  f_rf_phyper  1.    /* chronic hypertension reporting flag   */
      @322  f_rf_ghyper  1.    /* gestational hypertension flag         */
      @323  f_rf_eclamp  1.    /* eclampsia flag (not all states <2022) */
      @407  rdmeth_rec   1.    /* delivery method recode                */
      @436  pay_rec      1.    /* payment source                        */
      @454  dplural      1.    /* plurality                             */
      @475  sex         $1.    /* infant sex                            */
      @499  oegest_comb  2.    /* obstetric estimate of gestation       */
      @504  dbwt         4.    /* birthweight, grams                    */
    ;
    year = &yr;
  run;

  proc sql noprint; select count(*) into :nyr trimmed from yr&yr; quit;
  %put NOTE: Year &yr -- &nyr records read.;

  proc append base=ana.allyears data=yr&yr force; run;
  proc datasets lib=work nolist; delete yr&yr; quit;
%mend readnat;

proc datasets lib=ana nolist; delete allyears; quit;

%readnat(2016, &f2016);
%readnat(2017, &f2017);
%readnat(2018, &f2018);
%readnat(2019, &f2019);
%readnat(2020, &f2020);
%readnat(2021, &f2021);
%readnat(2022, &f2022);
%readnat(2023, &f2023);

title "Record counts by year";
proc sql;
  select year, count(*) as n format=comma12.
  from ana.allyears group by year order by year;
quit;
title;


/*============================================================================
  2. EXCLUSIONS
============================================================================*/

/* Residence (v3.0): primary population is births to US residents (RESTATUS
   1-3: resident, intrastate or interstate nonresident). Births to foreign
   residents (RESTATUS 4) go through the same exclusions and are kept in
   ana.foreign_sga for the all-births sensitivity analysis. Nativity is a
   separate variable: foreign-born US residents stay in the primary sample. */
title "Check: RESTATUS codes (only 1-4 expected; any other code is an error)";
proc freq data=ana.allyears; tables year*restatus / norow nocol nopercent missing; run;
title;
proc sql noprint;
  select count(*), sum(restatus not in (1,2,3,4)), sum(restatus = 4)
    into :n_all trimmed, :n_badres trimmed, :n_foreign trimmed
  from ana.allyears;
quit;
%assert(&n_badres eq 0, RESTATUS has only codes 1-4 (unexpected codes: &n_badres))
%assert(&n_all eq 29950846, all birth records is 29950846 (found &n_all))
%assert(&n_foreign eq 68505, births to foreign residents is 68505 (found &n_foreign))

data step0 foreign0;
  set ana.allyears;
  if restatus in (1,2,3) then output step0;
  else output foreign0;
run;

/* foreign residents: same exclusions, in one step */
data foreign_pooled;
  set foreign0;
  if dplural = 1 and 13.0 <= bmi <= 69.9 and bmi_r ne 9
     and 12 <= mager <= 50 and mracehisp in (1,2,3,4,5,6,7)
     and mbstate_rec in (1,2);
run;

data step1;
  set step0;
  if dplural = 1;
run;

data step2;
  set step1;
  if 13.0 <= bmi <= 69.9 and bmi_r ne 9;
run;

data analytic_pooled;
  set step2;
  if 12 <= mager <= 50;
  if mracehisp in (1,2,3,4,5,6,7);
  if mbstate_rec in (1,2);
run;

proc sql;
  title "Exclusion flow (expect 29,950,846 / 29,882,341 US residents / ... / 27,962,128 analytic)";
  select "All records"            as step length=30, count(*) as n format=comma12. from ana.allyears
  union all select "US residents",            count(*) from step0
  union all select "Singletons",              count(*) from step1
  union all select "Valid BMI",               count(*) from step2
  union all select "Valid age/race/nativity", count(*) from analytic_pooled
  union all select "Foreign residents, same exclusions (sensitivity)", count(*) from foreign_pooled;
quit;
title;

proc sql noprint;
  select count(*) into :n_res     trimmed from step0;
  select count(*) into :n_single  trimmed from step1;
  select count(*) into :n_bmi     trimmed from step2;
  select count(*), sum(mracehisp = 4), sum(mracehisp ne 4)
    into :n_ana trimmed, :n_asian trimmed, :n_nonasian trimmed from analytic_pooled;
  select count(*) into :n_forana  trimmed from foreign_pooled;
quit;
%assert(&n_res eq 29882341, US-resident records is 29882341 (found &n_res))
%assert(&n_ana eq 27962128, resident analytic sample is 27962128 (found &n_ana))
%assert(&n_asian eq 1756026 and &n_nonasian eq 26206102,
        Asian is 1756026 and non-Asian is 26206102 (found &n_asian and &n_nonasian))
%assert(&n_forana eq 62025, foreign-resident records after the same exclusions is 62025 (found &n_forana))
%assert(&n_res - &n_single > 0 and &n_single - &n_bmi > 0 and &n_bmi - &n_ana > 0,
        every exclusion step removes records)

/* one file for the derivations; split again by residence at the end */
data analytic_pooled;
  set analytic_pooled foreign_pooled;
  resident = (restatus in (1,2,3));
run;

proc datasets lib=work nolist; delete step0 foreign0 step1 step2 foreign_pooled; quit;


/*============================================================================
  3. DERIVED VARIABLES
============================================================================*/

data ana.analytic_pooled;
  set analytic_pooled;

  /* Maternal age (ref 25-29) */
  length agecat $5;
  if      mager < 20  then agecat = '<20';
  else if mager <= 24 then agecat = '20-24';
  else if mager <= 29 then agecat = '25-29';
  else if mager <= 34 then agecat = '30-34';
  else if mager <= 39 then agecat = '35-39';
  else                     agecat = '>=40';

  /* Standard WHO BMI categories */
  length bmi_std $7;
  if      bmi < 18.5 then bmi_std = 'under';
  else if bmi < 25.0 then bmi_std = 'normal';
  else if bmi < 30.0 then bmi_std = 'over';
  else if bmi < 35.0 then bmi_std = 'obese1';
  else if bmi < 40.0 then bmi_std = 'obese2';
  else                    bmi_std = 'obese3';

  /* Race/ethnicity */
  length raceeth $8;
  select (mracehisp);
    when (1) raceeth = 'NHWhite';
    when (2) raceeth = 'NHBlack';
    when (3) raceeth = 'NHAIAN';
    when (4) raceeth = 'NHAsian';
    when (5) raceeth = 'NHNHOPI';
    when (7) raceeth = 'Hispanic';
    otherwise raceeth = 'Other';
  end;
  asian = (raceeth = 'NHAsian');

  /* any Asian race reported (MRACE31; list verified in all 8 User Guides),
     for the stricter comparator that excludes all Asian ancestry */
  anyasian = (mrace31 in (4,8,11,13,14,17,19,20,22,24,25,26,27,29,30,31));

  /* Nativity */
  length nativity $11;
  if      mbstate_rec = 1 then nativity = 'USborn';
  else if mbstate_rec = 2 then nativity = 'Foreignborn';

  /* Preterm birth (obstetric estimate) */
  if oegest_comb in (.,99) then ptb = .;
  else ptb = (oegest_comb < 37);

  /* Low birthweight */
  if dbwt in (.,9999) then lbw = .;
  else lbw = (dbwt < 2500);

  /* Any cesarean */
  if      rdmeth_rec in (3,4) then cesarean = 1;
  else if rdmeth_rec in (1,2) then cesarean = 0;
  else cesarean = .;

  /* Primary caesarean among women without a prior cesarean */
  if rdmeth_rec in (1,3) then primary_cs = (rdmeth_rec = 3);
  else primary_cs = .;

  /* Hypertensive disorders, v2 definition (kept for sensitivity analysis):
     gestational hypertension (incl. preeclampsia) or eclampsia, all mothers */
  if upcase(rf_ghype) = 'Y' or upcase(rf_ehype) = 'Y' then htn_any = 1;
  else if upcase(rf_ghype) = 'N' and upcase(rf_ehype) = 'N' then htn_any = 0;
  else htn_any = .;

  /* Primary (v3.0): new-onset hypertensive disorders of pregnancy among
     mothers without chronic hypertension. On the certificate a mother with
     prepregnancy (chronic) hypertension is never also coded gestational
     hypertension, so she is not at risk of the outcome as recorded and is
     excluded from this denominator (as pre-existing diabetes is for GDM).
     Superimposed preeclampsia cannot be identified. */
  /* eligibility requires confirmed absence of chronic hypertension (N);
     Y or unknown is not eligible */
  if upcase(rf_phype) = 'N' then htn_disorder = htn_any;
  else htn_disorder = .;
  chronic_htn = (upcase(rf_phype) = 'Y');

  /* eclampsia reported by the jurisdiction (flag 1); in non-reporting areas
     RF_EHYPE is coded N, which is not confirmed absence. The primary
     outcome above treats N as absent whatever the flag (eclampsia not also
     coded as gestational hypertension/preeclampsia would be missed there);
     08 version C restricts to reporting areas (ecl_reporting = 1) */
  ecl_reporting = (f_rf_eclamp = 1);

  /* Gestational diabetes: eligibility requires confirmed absence of
     prepregnancy diabetes (N); Y or unknown is not eligible */
  if      upcase(rf_pdiab) ne 'N' then gdm = .;
  else if upcase(rf_gdiab) = 'Y' then gdm = 1;
  else if upcase(rf_gdiab) = 'N' then gdm = 0;
  else gdm = .;

  /* Smoking */
  if      upcase(cig_rec) = 'Y' then smoke = 1;
  else if upcase(cig_rec) = 'N' then smoke = 0;
  else smoke = .;
run;

proc datasets lib=work nolist; delete analytic_pooled; quit;

title "Check: mean BMI by year (all years about 26-29)";
proc means data=ana.analytic_pooled n mean min max maxdec=2;
  class year;
  var bmi;
run;
title;


/*============================================================================
  4. SGA AND LGA (Aris et al. 2019, sex-specific LMS values, 22-42 weeks)
============================================================================*/

data aris_lms;
  input sex $ ga L M S;
  datalines;
M 22 1.362 494.570 0.142
M 23 1.435 595.591 0.153
M 24 1.509 681.817 0.168
M 25 1.559 777.477 0.183
M 26 1.554 886.921 0.196
M 27 1.484 1008.568 0.206
M 28 1.368 1142.504 0.209
M 29 1.238 1290.461 0.204
M 30 1.124 1465.963 0.196
M 31 1.041 1660.905 0.189
M 32 0.980 1855.855 0.182
M 33 0.934 2081.769 0.173
M 34 0.905 2328.236 0.163
M 35 0.872 2586.847 0.152
M 36 0.712 2840.807 0.144
M 37 0.486 3057.622 0.135
M 38 0.346 3272.907 0.125
M 39 0.355 3461.522 0.117
M 40 0.434 3572.973 0.112
M 41 0.498 3686.785 0.111
M 42 0.593 3797.275 0.116
F 22 0.868 469.074 0.137
F 23 1.061 552.366 0.156
F 24 1.181 633.758 0.180
F 25 1.207 725.641 0.200
F 26 1.174 823.942 0.212
F 27 1.123 937.473 0.216
F 28 1.067 1062.797 0.217
F 29 1.001 1208.956 0.213
F 30 0.916 1375.672 0.205
F 31 0.818 1555.810 0.196
F 32 0.720 1758.998 0.188
F 33 0.659 1978.934 0.177
F 34 0.674 2225.948 0.164
F 35 0.680 2487.121 0.153
F 36 0.546 2731.347 0.147
F 37 0.369 2936.346 0.139
F 38 0.251 3143.923 0.126
F 39 0.232 3324.318 0.117
F 40 0.293 3436.793 0.111
F 41 0.364 3546.078 0.110
F 42 0.477 3623.167 0.118
;
run;

proc sql;
  create table ana.analytic_sga as
  select a.*, r.L, r.M, r.S
  from ana.analytic_pooled as a
       left join aris_lms as r
       on upcase(a.sex) = r.sex and a.oegest_comb = r.ga;
quit;

data ana.analytic_sga ana.foreign_sga;
  set ana.analytic_sga;
  if nmiss(L, M, S) = 0 and dbwt not in (., 9999) then do;
    bw_z = ((dbwt / M)**L - 1) / (L * S);
    /* unrestricted (v2 definition, kept for sensitivity analysis) */
    sga_all = (bw_z < -1.2815516);    /* <10th percentile */
    lga_all = (bw_z >  1.2815516);    /* >90th percentile */
    /* primary (v3.0): birthweight implausible for gestational age when
       |z| > 5; SGA/LGA set to missing for those records */
    z_implaus = (abs(bw_z) > 5);
    if z_implaus then do; sga = .; lga = .; end;
    else do; sga = sga_all; lga = lga_all; end;
  end;
  else do; bw_z = .; sga_all = .; lga_all = .; z_implaus = .; sga = .; lga = .; end;
  drop L M S;
  if resident then output ana.analytic_sga;   /* primary: US residents */
  else output ana.foreign_sga;               /* all-births sensitivity */
run;


/*============================================================================
  5. CHECKS
============================================================================*/

title "Check: analytic counts (expect resident 27,962,128 = Asian 1,756,026 + non-Asian 26,206,102; foreign 62,025)";
proc sql;
  select 'Resident (primary)' as file length=30, count(*) as n format=comma12.,
         sum(asian=1) as asian format=comma12., sum(asian=0) as nonasian format=comma12.
    from ana.analytic_sga
  union all
  select 'Foreign residents (sensitivity)', count(*), sum(asian=1), sum(asian=0)
    from ana.foreign_sga;
quit;

/* Reporting flags (1 = item reported by the jurisdiction) against the
   recorded value, residence, year and population. A flag of 0 with a
   recorded Y or N means the value was filled in although the item is not
   reported there; these records are listed and explained in the audit. */
data flagv / view=flagv;
  set ana.allyears(keep=year restatus mracehisp rf_pdiab rf_gdiab rf_phype rf_ghype rf_ehype
                        f_rf_pdiab f_rf_gdiab f_rf_phyper f_rf_ghyper f_rf_eclamp);
  length pop $8 res $9;
  pop = ifc(mracehisp = 4, 'Asian', 'NonAsian');
  res = ifc(restatus = 4, 'Foreign', 'USres');
run;
title "Check: reporting flag x recorded value x residence (all records)";
proc freq data=flagv;
  tables res*f_rf_pdiab*rf_pdiab res*f_rf_gdiab*rf_gdiab res*f_rf_phyper*rf_phype
         res*f_rf_ghyper*rf_ghype res*f_rf_eclamp*rf_ehype / list missing;
run;
title "Check: reporting flag x recorded value by year (US residents)";
proc freq data=flagv(where=(res='USres'));
  tables year*f_rf_gdiab*rf_gdiab year*f_rf_eclamp*rf_ehype year*f_rf_phyper*rf_phype / list missing;
run;
title "Check: reporting flag x recorded value by population (US residents)";
proc freq data=flagv(where=(res='USres'));
  tables pop*f_rf_gdiab*rf_gdiab pop*f_rf_eclamp*rf_ehype pop*f_rf_phyper*rf_phype / list missing;
run;

title "Check: outcome status, primary sample (missing = not eligible or unknown)";
proc freq data=ana.analytic_sga;
  tables chronic_htn htn_any*htn_disorder / missing list;
run;

title "Check: Aris reference in its own year (2017): share <10th and >90th percentile";
title2 "by sex and gestational week (unrestricted; about 10% each expected)";
proc means data=ana.analytic_sga(where=(year=2017 and sga_all ne .)) noprint nway;
  class sex oegest_comb;
  var sga_all lga_all;
  output out=_refchk(drop=_type_) mean=p_sga p_lga n=n;
run;
proc print data=_refchk noobs; format p_sga p_lga percent8.1 n comma10.; run;
title2;

title "Check: records with implausible birthweight for gestational age (|z| > 5)";
proc freq data=ana.analytic_sga;
  where z_implaus = 1;
  tables oegest_comb / nocum;
run;
proc means data=ana.analytic_sga(where=(z_implaus = 1)) n mean min p50 max maxdec=1;
  class sex;
  var oegest_comb dbwt bw_z;
run;

title "Checks: outcomes (GDM about 7-9%, SGA about 10.7%, LGA about 9-10%)";
proc freq data=ana.analytic_sga;
  tables gdm primary_cs htn_disorder htn_any ptb sga lga sga_all lga_all / missing;
run;

title "Check: GDM reporting flag by year (1 = reporting; ideally all 1)";
proc freq data=ana.analytic_sga;
  tables year*f_rf_gdiab / norow nocol nopercent missing;
run;

title "Check: GDM by race/ethnicity";
proc freq data=ana.analytic_sga;
  tables raceeth*gdm / nocol nopercent;
run;
title;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
