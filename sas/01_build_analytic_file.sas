/******************************************************************************
*** 01_build_analytic_file.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Read the NVSS natality public-use files, 2016-2023, pool them
***           (ana.allyears), apply exclusions and derive the outcomes:
***           GDM, hypertensive disorder, primary caesarean, preterm birth,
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
      @320  f_rf_gdiab   1.    /* GDM reporting flag, 1 = reports       */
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

data step1;
  set ana.allyears;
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
  title "Exclusion flow (expect 29,950,846 / 28,966,905 / 28,308,684 / 28,024,153)";
  select "All records"            as step length=30, count(*) as n format=comma12. from ana.allyears
  union all select "Singletons",              count(*) from step1
  union all select "Valid BMI",               count(*) from step2
  union all select "Valid age/race/nativity", count(*) from analytic_pooled;
quit;
title;

proc datasets lib=work nolist; delete step1 step2; quit;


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

  /* Any caesarean */
  if      rdmeth_rec in (3,4) then cesarean = 1;
  else if rdmeth_rec in (1,2) then cesarean = 0;
  else cesarean = .;

  /* Primary caesarean among women without a prior caesarean */
  if rdmeth_rec in (1,3) then primary_cs = (rdmeth_rec = 3);
  else primary_cs = .;

  /* Hypertensive disorders: gestational hypertension or eclampsia */
  if upcase(rf_ghype) = 'Y' or upcase(rf_ehype) = 'Y' then htn_disorder = 1;
  else if upcase(rf_ghype) = 'N' and upcase(rf_ehype) = 'N' then htn_disorder = 0;
  else htn_disorder = .;

  /* Gestational diabetes; women with pre-existing diabetes not at risk */
  if      upcase(rf_pdiab) = 'Y' then gdm = .;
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

data ana.analytic_sga;
  set ana.analytic_sga;
  if nmiss(L, M, S) = 0 and dbwt not in (., 9999) then do;
    bw_z = ((dbwt / M)**L - 1) / (L * S);
    sga  = (bw_z < -1.2815516);    /* <10th percentile */
    lga  = (bw_z >  1.2815516);    /* >90th percentile */
  end;
  else do; bw_z = .; sga = .; lga = .; end;
  drop L M S;
run;


/*============================================================================
  5. CHECKS
============================================================================*/

title "Checks: outcomes (GDM about 7-9%, SGA about 10.7%, LGA about 9-10%)";
proc freq data=ana.analytic_sga;
  tables gdm primary_cs htn_disorder ptb sga lga / missing;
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
