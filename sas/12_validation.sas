/******************************************************************************
*** 12_validation.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
***
*** Purpose : Internal and temporal validation of the parts of the analysis
***           that are fitted or chosen from the data. Fixed cut-offs (23, 25)
***           are not fitted, so they are only checked for stability over time.
***           Two splits, each with a development and a validation part:
***             RANDOM    50/50 random split of birth records (seed below)
***             TEMPORAL  development 2016-2021, validation 2022-2023
***           In each split, everything is fitted or chosen in the development
***           part only and applied unchanged to the validation part:
***             1. Spline risk model of BMI (5 knots at the 5th, 27.5th, 50th,
***                72.5th and 95th percentiles of development BMI), fitted
***                separately in Asian and non-Asian mothers: AUC in
***                development (apparent) and validation; calibration in
***                validation (calibration-in-the-large, calibration slope,
***                observed vs predicted risk by tenth of predicted risk).
***             2. GDM matched cut-offs (as in 09): the Asian cut-off from 18.0
***                to 26.0 whose sensitivity (or share flagged) is closest to
***                the non-Asian value at 25, chosen in development; its
***                sensitivity and share flagged in validation, against the
***                non-Asian cut-off of 25 in validation.
***             3. Fixed cut-offs 23 and 25: sensitivity, specificity and share
***                flagged in each part (stability over time).
***           AUC with DeLong 95% CI computed on grouped data (same method as
***           04_classification_auc.sas). Check: a FULL "split" fits the model
***           in all records; its AUCs must equal those of 04 (auc.csv), and
***           the DeLong module is tested on examples with known AUC; the run
***           stops if either check fails.
*** Requires: 04_classification_auc.sas run first (same output folder).
***           This is internal validation within NVSS, not external validation.
*** Input   : ana.analytic_sga (from 01)
*** Produces: validation_auc_calibration.csv, validation_calibration_deciles.csv,
***           validation_gdm_cutoffs.csv, validation_fixed_cutoffs.csv,
***           12_validation.log
*** Software: SAS 9.4M5 or later (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";
%include "&codedir/_assert.sas";

proc printto log="&outdir/12_validation.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

/* start from an empty WORK library (data sets and views only; compiled
   macros are kept), so nothing left by an earlier script in the same session
   can collide with, or be mistaken for, this script's own work files */
proc datasets lib=work kill nolist memtype=(data view); quit;


%let outs = gdm htn_disorder primary_cs ptb lga;
%let seed = 20261219;

/*--------------------------------------------------------------------------
  1. Grouped counts by split, part, population, outcome and BMI (0.1 units)
--------------------------------------------------------------------------*/
data v / view=v;
  set ana.analytic_sga(keep=asian bmi year &outs);
  length split $8 part $3 pop $8;
  if _n_ = 1 then call streaminit(&seed);
  bmi10 = round(bmi*10);
  pop = ifc(asian = 1, 'Asian', 'NonAsian');
  u = rand('uniform');
  split = 'RANDOM';   part = ifc(u < 0.5, 'DEV', 'VAL');        output;
  split = 'TEMPORAL'; part = ifc(year <= 2021, 'DEV', 'VAL');   output;
  split = 'FULL';     part = 'DEV';                              output;  /* check vs 04 */
  drop u;
run;

proc means data=v noprint nway;
  class split part pop bmi10;
  var &outs;
  output out=agg(drop=_type_) n= sum= / autoname;
run;

data cnt(keep=split part pop outcome bmi10 bmi n events);
  set agg;
  length outcome $12;
  array nn{5} gdm_N htn_disorder_N primary_cs_N ptb_N lga_N;
  array ss{5} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum lga_Sum;
  bmi = bmi10/10;
  do i = 1 to 5;
    outcome = scan("&outs", i, ' ');
    n = nn{i}; events = ss{i};
    if n > 0 then output;
  end;
run;

title "Check: records by split and part (RANDOM about 50/50; TEMPORAL 2016-2021 vs 2022-2023)";
proc sql;
  select split, part, pop, sum(n) as n format=comma12. from cnt
  where outcome = 'ptb' group by split, part, pop;
quit;
title;

/* development knots, per split (all development records, both populations) */
proc means data=agg noprint nway;
  where part = 'DEV';
  class split bmi10;
  var _freq_;
  output out=dk(drop=_type_ _freq_) sum=nrec;
run;
proc univariate data=dk noprint;
  by split;
  freq nrec;
  var bmi10;
  output out=knots pctlpts=5 27.5 50 72.5 95 pctlpre=k;
run;
data knots; set knots; array k{*} k:; do i = 1 to dim(k); k{i} = k{i}/10; end; drop i; run;
title "Development-sample knots (kg/m2)";
proc print data=knots noobs; run;
title;

/* FULL split knots must equal the primary knots used in 03 and 04 */
%include "&codedir/_knots.sas";
%getknots(ana.analytic_sga)
proc sql noprint;
  select max(abs(k5-&k1), abs(k27_5-&k2), abs(k50-&k3), abs(k72_5-&k4), abs(k95-&k5))
    into :kdiff trimmed from knots where split = 'FULL';
quit;
%assert(&kdiff < 1e-9, FULL-split knots equal the primary knots (max difference &kdiff))

/* spline basis with each split's own development knots */
data cnt2;
  merge cnt knots;
  by split;
  array t{5} k5 k27_5 k50 k72_5 k95;
  array s{4} s1-s4;
  s1 = bmi;
  do j = 1 to 3;
    s{j+1} = ( max(bmi-t{j},0)**3
             - max(bmi-t{4},0)**3 * (t{5}-t{j}) / (t{5}-t{4})
             + max(bmi-t{5},0)**3 * (t{4}-t{j}) / (t{5}-t{4}) ) / (t{5}-t{1})**2;
  end;
  drop j k5 k27_5 k50 k72_5 k95;
run;
proc sort data=cnt2; by split outcome pop part; run;

/*--------------------------------------------------------------------------
  2. Fit in development, predict in both parts
--------------------------------------------------------------------------*/
proc logistic data=cnt2(where=(part='DEV')) outest=est noprint;
  by split outcome pop;
  model events/n = s1-s4;
run;
data pred;
  merge cnt2 est(keep=split outcome pop intercept s1-s4
                 rename=(intercept=b0 s1=b1 s2=b2 s3=b3 s4=b4));
  by split outcome pop;
  lp = b0 + b1*s1 + b2*s2 + b3*s3 + b4*s4;
  p  = 1/(1+exp(-lp));
  drop b0-b4;
run;
proc sort data=pred; by split outcome pop part; run;

/*--------------------------------------------------------------------------
  3. AUC (grouped data; ties in predicted risk count one half) with
     DeLong 95% CI (as in 04), and calibration in each part
--------------------------------------------------------------------------*/
proc sql;
  create table rocg as
  select split, outcome, pop, part, p, sum(events) as ncase, sum(n-events) as nnon
  from pred
  group by split, outcome, pop, part, p
  order by split, outcome, pop, part, p;
quit;

proc iml;
  /* DeLong AUC and SE from case and non-case counts sorted by ascending
     predicted risk (as in 04; arguments are local to the module) */
  start delong(cs, ns, auc, se);
    Nc = sum(cs); Nn = sum(ns);
    v10 = (cusum(ns) - ns + 0.5#ns) / Nn;
    v01 = (Nc - cusum(cs) + 0.5#cs) / Nc;
    auc = sum(cs#v10) / Nc;
    s10 = sum(cs#(v10-auc)##2) / (Nc-1);
    s01 = sum(ns#(v01-auc)##2) / (Nn-1);
    se  = sqrt(s10/Nc + s01/Nn);
  finish;

  /* known examples: perfect separation 1, ties 0.5, reversed 0 */
  /* at least two cases and two non-cases each, so the variance is defined */
  run delong({0,2}, {2,0}, t1, e1);
  run delong({2,2}, {2,2}, t2, e2);
  run delong({2,0}, {0,2}, t3, e3);
  ok = (abs(t1-1) < 1e-12) & (abs(t2-0.5) < 1e-12) & (abs(t3) < 1e-12)
       & (e1 = 0) & (abs(e2 - sqrt(1/24)) < 1e-12) & (e3 = 0);
  call symputx('delong_ok', ok);

  use rocg;
    read all var {split outcome pop part} into GK;
    read all var {ncase nnon} into CN;
    read all var {p} into PH;
  close rocg;
  key = GK[,1] + "|" + GK[,2] + "|" + GK[,3] + "|" + GK[,4];
  ukeys = unique(key);
  split = "xxxxxxxx"; outcome = "xxxxxxxxxxxx"; pop = "xxxxxxxx"; part = "xxx";
  auc = 0; auc_lo = 0; auc_hi = 0; cases = 0; noncases = 0; obs_risk = 0; mean_pred = 0;
  create aucs var {split outcome pop part cases noncases auc auc_lo auc_hi obs_risk mean_pred};
  do i = 1 to ncol(ukeys);
    r = loc(key = ukeys[i]);                 /* already sorted by p (SQL) */
    run delong(CN[r,1], CN[r,2], av, sv);
    split = GK[r[1],1]; outcome = GK[r[1],2]; pop = GK[r[1],3]; part = GK[r[1],4];
    cases = sum(CN[r,1]); noncases = sum(CN[r,2]);
    auc = av; auc_lo = av - 1.959964*sv; auc_hi = av + 1.959964*sv;
    obs_risk = 100*cases/(cases+noncases);
    mean_pred = 100*sum(PH[r] # (CN[r,1]+CN[r,2])) / (cases+noncases);
    append;
  end;
  close aucs;
quit;

%assert(&delong_ok eq 1, DeLong module gives AUC 1 / 0.5 / 0 and SE 0 / 0.204 / 0 on the known examples)

/* FULL fit must reproduce the AUCs of 04 */
proc import datafile="&outdir/auc.csv" out=auc04 dbms=csv replace; guessingrows=max; run;
proc sql noprint;
  create table cmpauc as
  select a.outcome, a.pop, a.auc as auc12, b.auc as auc04, abs(a.auc - b.auc) as diff
  from aucs(where=(split='FULL')) as a left join auc04 as b
       on a.outcome = b.outcome and a.pop = b.grp;
  select count(*), max(diff), nmiss(diff) into :n_auc trimmed, :max_diff trimmed, :miss_auc trimmed
  from cmpauc;
quit;
title "Check: AUC refitted in all records here vs 04 (diff must be about 0)";
proc print data=cmpauc noobs; format auc12 auc04 8.5 diff e10.; run;
title;
%assert(&n_auc eq 10 and &miss_auc eq 0 and &max_diff < 1e-6,
        AUCs from the FULL refit equal those of 04 (max difference &max_diff))

/* calibration slope and calibration-in-the-large, validation part only */
data predv; set pred(where=(part='VAL' and split ne 'FULL')); lp_off = lp; run;
proc logistic data=predv outest=cslope(keep=split outcome pop lp rename=(lp=cal_slope)) noprint;
  by split outcome pop;
  model events/n = lp;
run;
proc logistic data=predv outest=citl(keep=split outcome pop intercept rename=(intercept=cal_intercept)) noprint;
  by split outcome pop;
  model events/n = / offset=lp_off;
run;
proc sort data=aucs; by split outcome pop part; run;
data a_dev(drop=part rename=(auc=auc_dev auc_lo=auc_dev_lo auc_hi=auc_dev_hi
                             cases=cases_dev noncases=noncases_dev
                             obs_risk=obs_dev mean_pred=pred_dev))
     a_val(drop=part rename=(auc=auc_val auc_lo=auc_val_lo auc_hi=auc_val_hi
                             cases=cases_val noncases=noncases_val
                             obs_risk=obs_val mean_pred=pred_val));
  set aucs;
  if part = 'DEV' then output a_dev; else output a_val;
run;
proc sort data=cslope; by split outcome pop; run;
proc sort data=citl;   by split outcome pop; run;
data valid;
  merge a_dev a_val cslope citl;
  by split outcome pop;
  if split ne 'FULL';            /* FULL was only the check against 04 */
run;

title "Spline risk model of BMI: apparent (development) vs validation AUC; calibration in validation";
title2 "(calibration slope 1 and intercept 0 = perfect; intercept is calibration-in-the-large on the logit scale)";
proc print data=valid noobs;
  by split;
  var outcome pop auc_dev auc_val auc_val_lo auc_val_hi obs_val pred_val cal_intercept cal_slope;
  format auc_dev auc_val auc_val_lo auc_val_hi 6.3 obs_val pred_val 6.2 cal_intercept cal_slope 7.3;
run;
title;

/* observed vs predicted risk by tenth of predicted risk, validation part */
proc sql;
  create table predv2 as
  select a.*, b.tot from predv as a,
         (select split, outcome, pop, sum(n) as tot from predv group by split, outcome, pop) as b
  where a.split = b.split and a.outcome = b.outcome and a.pop = b.pop;
quit;
proc sort data=predv2; by split outcome pop p; run;
data dec;
  set predv2;
  by split outcome pop;
  retain cum;
  if first.pop then cum = 0;
  cum + n;
  tenth = min(10, max(1, ceil(10*(cum - n/2)/tot)));
run;
proc means data=dec noprint nway;
  class split outcome pop tenth;
  var events n;
  output out=decs(drop=_type_ _freq_) sum=events n;
run;
proc means data=dec noprint nway;
  class split outcome pop tenth;
  weight n;
  var p;
  output out=decp(drop=_type_ _freq_) mean=mean_pred;
run;
data deciles;
  merge decs decp; by split outcome pop tenth;
  obs = 100*events/n; mean_pred = 100*mean_pred;
run;

/*--------------------------------------------------------------------------
  4. GDM matched cut-offs chosen in development, applied in validation;
     fixed cut-offs 23 and 25 in each part
--------------------------------------------------------------------------*/
proc iml;
  use cnt where(outcome = "gdm");
    read all var {split part pop} into G;
    read all var {bmi10 events n} into M;
  close cnt;
  grid = do(180, 260, 1);
  start perf(b10, a, nn, c);
    f = (b10 >= c);
    tp = sum(a # f); fp = sum((nn - a) # f);
    A_ = sum(a); D_ = sum(nn - a);
    return( 100 * ( tp/A_ || (D_-fp)/D_ || (tp+fp)/(A_+D_) ) );   /* sens, spec, flagged */
  finish;

  split = "xxxxxxxx"; method = "xxxxxxxxxxxxxxxxxxxx"; cutoff = 0;
  dev_asian_sens = 0; dev_asian_flag = 0; dev_ref_sens = 0; dev_ref_flag = 0;
  val_asian_sens = 0; val_asian_flag = 0; val_ref_sens = 0; val_ref_flag = 0;
  create gcut var {split method cutoff dev_asian_sens dev_asian_flag dev_ref_sens dev_ref_flag
                   val_asian_sens val_asian_flag val_ref_sens val_ref_flag};
  splits = {"RANDOM" "TEMPORAL"};
  do si = 1 to 2;
    split = splits[si];
    rAd = loc(G[,1] = split & G[,2] = "DEV" & G[,3] = "Asian");
    rNd = loc(G[,1] = split & G[,2] = "DEV" & G[,3] = "NonAsian");
    rAv = loc(G[,1] = split & G[,2] = "VAL" & G[,3] = "Asian");
    rNv = loc(G[,1] = split & G[,2] = "VAL" & G[,3] = "NonAsian");
    refd = perf(M[rNd,1], M[rNd,2], M[rNd,3], 250);
    refv = perf(M[rNv,1], M[rNv,2], M[rNv,3], 250);
    S = j(ncol(grid), 3, .);
    do gi = 1 to ncol(grid); S[gi,] = perf(M[rAd,1], M[rAd,2], M[rAd,3], grid[gi]); end;
    do mm = 1 to 2;
      if mm = 1 then do; method = "Sensitivity-matched"; d = abs(S[,1] - refd[1]); end;
      else           do; method = "Proportion-matched";  d = abs(S[,3] - refd[3]); end;
      k = loc(d = min(d)); k = k[1];
      cutoff = grid[k]/10;
      dev_asian_sens = S[k,1]; dev_asian_flag = S[k,3];
      dev_ref_sens = refd[1];  dev_ref_flag = refd[3];
      pv = perf(M[rAv,1], M[rAv,2], M[rAv,3], grid[k]);
      val_asian_sens = pv[1]; val_asian_flag = pv[3];
      val_ref_sens = refv[1]; val_ref_flag = refv[3];
      append;
    end;
  end;
  close gcut;
quit;

title "GDM matched cut-offs: chosen in development, applied unchanged in validation";
proc print data=gcut noobs; format dev_: val_: 7.2 cutoff 5.1; run;
title;

data cuts; cutoff = 23; output; cutoff = 25; output; run;
proc sql;
  create table fixd as
  select split, part, outcome, pop, c.cutoff,
         100*sum(events*(bmi10 >= 10*c.cutoff)) / sum(events) as sens format=7.2,
         100*sum((n-events)*(bmi10 < 10*c.cutoff)) / sum(n-events) as spec format=7.2,
         100*sum(n*(bmi10 >= 10*c.cutoff)) / sum(n) as flagged format=7.2
  from cnt, cuts as c
  group by split, part, outcome, pop, c.cutoff
  order by outcome, pop, c.cutoff, split, part;
quit;

title "Fixed cut-offs 23 and 25 in each part (stability check; not fitted)";
proc print data=fixd(where=(split='TEMPORAL')) noobs; run;
data fixd; set fixd(where=(split ne 'FULL')); run;
title;

proc export data=valid   outfile="&outdir/validation_auc_calibration.csv"     dbms=csv replace; run;
proc export data=deciles outfile="&outdir/validation_calibration_deciles.csv" dbms=csv replace; run;
proc export data=gcut    outfile="&outdir/validation_gdm_cutoffs.csv"         dbms=csv replace; run;
proc export data=fixd    outfile="&outdir/validation_fixed_cutoffs.csv"       dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
