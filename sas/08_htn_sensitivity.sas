/******************************************************************************
*** 08_htn_sensitivity.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
***
*** Purpose : Sensitivity analysis for hypertensive disorders. Eclampsia was
***           not reported by all states before 2022 (2016: SC and TN missing;
***           2021: SC missing; all states from 2022, per NVSS User Guides).
***           Re-estimates the main HTN results under three versions:
***             A  Main definition, 2016-2023 (should reproduce Table 2/3)
***             B  Main definition, 2022-2023 only (all states report eclampsia)
***             C  Gestational hypertension only (no eclampsia), 2016-2023
*** Output  : htn_sensitivity_contrasts.csv, htn_sensitivity_classification.csv
*** Uses    : ana.analytic_sga from 01_build_analytic_file.sas
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";

proc printto log="&outdir/08_htn_sensitivity.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

/*--------------------------------------------------------------------------
  1. Analysis file: one row per record per version
--------------------------------------------------------------------------*/
data h / view=h;
  set ana.analytic_sga(keep=asian raceeth bmi year htn_disorder rf_ghype);
  length version $40 pop $8 bmicat $8;
  if      bmi < 23 then bmicat = '1 <23';
  else if bmi < 25 then bmicat = '2 23-<25';
  else if bmi < 30 then bmicat = '3 25-<30';
  else                  bmicat = '4 >=30';

  /* C: gestational hypertension alone */
  if      upcase(rf_ghype) = 'Y' then ghtn = 1;
  else if upcase(rf_ghype) = 'N' then ghtn = 0;
  else ghtn = .;

  do p = 1 to 2;
    if p = 1 then pop = ifc(asian = 1, 'Asian', 'NonAsian');
    else do;
      if raceeth ne 'NHWhite' then continue;
      pop = 'White';
    end;

    version = 'A Main, 2016-2023';            y = htn_disorder; if y ne . then output;
    if year >= 2022 then do;
      version = 'B Main, 2022-2023';          y = htn_disorder; if y ne . then output;
    end;
    version = 'C Gestational HTN only, 2016-2023'; y = ghtn;   if y ne . then output;
  end;
  keep version pop bmicat y;
run;

proc means data=h noprint nway;
  class version pop bmicat;
  var y;
  output out=cnt(drop=_type_ _freq_) n=n sum=events;
run;

/*--------------------------------------------------------------------------
  2. Asian 23-<25 vs comparator at 23-<25 and at 25-<30 (RD, RR)
--------------------------------------------------------------------------*/
proc sql;
  create table contr as
  select a.version, b.pop as comparator, b.bmicat as comp_bmi,
         a.events as x1, a.n as n1, b.events as x2, b.n as n2
  from cnt(where=(pop='Asian' and bmicat='2 23-<25')) as a,
       cnt(where=(pop ne 'Asian' and bmicat in ('2 23-<25','3 25-<30'))) as b
  where a.version = b.version
  order by a.version, b.pop, b.bmicat;
quit;

data contr;
  set contr;
  z = 1.959964;
  p1 = x1/n1; p2 = x2/n2;
  risk_asian = 100*p1; risk_comp = 100*p2;
  rd    = 100*(p1 - p2);
  se_rd = sqrt(p1*(1-p1)/n1 + p2*(1-p2)/n2);
  rd_lo = rd - 100*z*se_rd;  rd_hi = rd + 100*z*se_rd;
  rr    = p1/p2;
  se_lr = sqrt((1-p1)/x1 + (1-p2)/x2);
  rr_lo = exp(log(rr) - z*se_lr);  rr_hi = exp(log(rr) + z*se_lr);
  drop z se_rd se_lr p1 p2;
run;

title "HTN sensitivity: Asian BMI 23-<25 vs comparators (risk %, RD in points, RR)";
proc print data=contr noobs;
  var version comparator comp_bmi n1 risk_asian n2 risk_comp rd rd_lo rd_hi rr rr_lo rr_hi;
  format risk_asian risk_comp rd rd_lo rd_hi 6.2 rr rr_lo rr_hi 6.2 n1 n2 comma12.;
run;
title;

/*--------------------------------------------------------------------------
  3. Classification at cut-offs 23 and 25 (sensitivity, specificity,
     PPV, NPV, share flagged), Wald CIs for sensitivity
--------------------------------------------------------------------------*/
data cls;
  set cnt;
  length cutoff $4;
  do c = 23, 25;
    cutoff = cats('>=', c);
    flag = (c = 23 and bmicat ne '1 <23') or
           (c = 25 and bmicat in ('3 25-<30','4 >=30'));
    tp = flag*events;       fp = flag*(n - events);
    fn = (1-flag)*events;   tn = (1-flag)*(n - events);
    output;
  end;
  keep version pop cutoff tp fp fn tn;
run;

proc means data=cls noprint nway;
  class version pop cutoff;
  var tp fp fn tn;
  output out=cls2(drop=_type_ _freq_) sum=;
run;

data cls2;
  set cls2;
  z = 1.959964;
  sens = tp/(tp+fn);  spec = tn/(tn+fp);
  ppv  = tp/(tp+fp);  npv  = tn/(tn+fn);
  flagged = (tp+fp)/(tp+fp+fn+tn);
  sens_lo = 100*(sens - z*sqrt(sens*(1-sens)/(tp+fn)));
  sens_hi = 100*(sens + z*sqrt(sens*(1-sens)/(tp+fn)));
  array a{*} sens spec ppv npv flagged;
  do i = 1 to dim(a); a{i} = 100*a{i}; end;
  drop z i;
run;

title "HTN sensitivity: classification performance (%)";
proc print data=cls2 noobs;
  var version pop cutoff sens sens_lo sens_hi spec ppv npv flagged;
  format sens sens_lo sens_hi spec ppv npv flagged 6.2;
run;
title;

/*--------------------------------------------------------------------------
  4. Check: version A should match risk_contrasts.csv and classification.csv
     (Asian 23-<25 HTN 4.66%; RR vs non-Asian 23-<25 0.78; vs 25-<30 0.59;
      Asian sensitivity at >=23 72.33%)
--------------------------------------------------------------------------*/
proc export data=contr outfile="&outdir/htn_sensitivity_contrasts.csv"      dbms=csv replace; run;
proc export data=cls2  outfile="&outdir/htn_sensitivity_classification.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
