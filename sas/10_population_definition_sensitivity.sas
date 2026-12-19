/******************************************************************************
*** 10_population_definition_sensitivity.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
***
*** Purpose : Sensitivity analyses of population and outcome definitions,
***           for all six outcomes. Each version re-estimates
***             - risk in Asian mothers at BMI 23-<25 vs the comparator at the
***               same BMI and at 25-<30 (risk difference, risk ratio), and
***             - classification at cut-offs of 23 and 25 (sensitivity,
***               specificity, PPV, NPV, share flagged).
***           Versions:
***             P  Primary: US residents, comparator = all other mothers
***                (reproduces Tables 2 and 3)
***             R  All births: US residents plus births to foreign residents
***                (RESTATUS 4), same exclusions
***             S  Stricter comparator: other mothers reporting no Asian race
***                (excludes Hispanic Asian and multiracial Asian mothers)
***             Z  SGA and LGA without the |z| > 5 plausibility rule
***                (other outcomes as in P)
***           Risk-matched BMI (03_risk_matched_bmi.sas, rerun unchanged) is
***           also re-estimated for versions R and S.
***           Check: the 2x2 classification counts of version P, built here
***           with a data step and PROC MEANS, must equal exactly those built
***           independently by 04_classification_auc.sas with PROC SQL
***           (classification_cells.csv); the run stops if they differ.
*** Requires: 04_classification_auc.sas run first (same output folder).
*** Input   : ana.analytic_sga, ana.foreign_sga (from 01)
*** Produces: sens_contrasts.csv, sens_classification.csv,
***           risk_matched_bmi_allbirths.csv, risk_matched_bmi_noasiancomp.csv,
***           10_population_definition_sensitivity.log
*** Software: SAS 9.4M5 or later
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";
%include "&codedir/_assert.sas";

proc printto log="&outdir/10_population_definition_sensitivity.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

/* start from an empty WORK library (data sets and views only; compiled
   macros are kept), so nothing left by an earlier script in the same session
   can collide with, or be mistaken for, this script's own work files */
proc datasets lib=work kill nolist memtype=(data view); quit;


%let outs = gdm htn_disorder primary_cs ptb sga lga;

/*--------------------------------------------------------------------------
  1. One row per record, version and outcome (records with the outcome
     missing are not at risk and are dropped for that outcome)
--------------------------------------------------------------------------*/
data s10_long / view=s10_long;
  set ana.analytic_sga(in=inres keep=asian anyasian bmi &outs sga_all lga_all)
      ana.foreign_sga (in=infor keep=asian anyasian bmi &outs sga_all lga_all);
  length version $32 pop $8 outcome $12 bmicat $8;
  if      bmi < 23 then bmicat = '1 <23';
  else if bmi < 25 then bmicat = '2 23-<25';
  else if bmi < 30 then bmicat = '3 25-<30';
  else                  bmicat = '4 >=30';
  pop = ifc(asian = 1, 'Asian', 'NonAsian');
  array oo{6} &outs;
  do i = 1 to 6;
    outcome = scan("&outs", i, ' ');
    y = oo{i};
    if y = . then continue;
    /* R: all births */
    version = 'R All births'; output;
    if inres then do;
      version = 'P Primary'; output;
      if asian = 1 or anyasian = 0 then do;
        version = 'S No-Asian-race comparator'; output;
      end;
    end;
  end;
  /* Z: unrestricted SGA and LGA, US residents */
  if inres then do;
    version = 'Z SGA/LGA without |z|>5 rule';
    if sga_all ne . then do; outcome = 'sga'; y = sga_all; output; end;
    if lga_all ne . then do; outcome = 'lga'; y = lga_all; output; end;
  end;
  keep version pop outcome bmicat y;
run;

proc means data=s10_long noprint nway;
  class version outcome pop bmicat;
  var y;
  output out=s10_cnt(drop=_type_ _freq_) n=n sum=events;
run;

title "Check: records by version and population (outcome = gdm)";
proc sql;
  select version, pop, sum(n) as n format=comma12.
  from s10_cnt where outcome = 'gdm' or (substr(version, 1, 1) = 'Z' and outcome = 'sga')
  group by version, pop;
quit;
title;

/*--------------------------------------------------------------------------
  2. Asian 23-<25 vs comparator at 23-<25 and 25-<30
--------------------------------------------------------------------------*/
proc sql;
  create table s10_contr as
  select a.version, a.outcome, b.bmicat as comp_bmi,
         a.events as x1, a.n as n1, b.events as x2, b.n as n2
  from s10_cnt(where=(pop='Asian' and bmicat='2 23-<25')) as a,
       s10_cnt(where=(pop='NonAsian' and bmicat in ('2 23-<25','3 25-<30'))) as b
  where a.version = b.version and a.outcome = b.outcome
  order by a.outcome, a.version, b.bmicat;
quit;

data s10_contr;
  set s10_contr;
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

title "Asian BMI 23-<25 vs comparator (risk %, RD in points, RR, Wald 95% CI)";
proc print data=s10_contr noobs;
  by outcome;
  var version comp_bmi n1 risk_asian n2 risk_comp rd rd_lo rd_hi rr rr_lo rr_hi;
  format risk_asian risk_comp rd rd_lo rd_hi rr rr_lo rr_hi 7.2 n1 n2 comma12.;
run;
title;

/*--------------------------------------------------------------------------
  3. Classification at cut-offs 23 and 25 (Wald CI for sensitivity)
--------------------------------------------------------------------------*/
data s10_cls;
  set s10_cnt;
  length cutoff $4;
  do c = 23, 25;
    cutoff = cats('>=', c);
    flag = (c = 23 and bmicat ne '1 <23') or
           (c = 25 and bmicat in ('3 25-<30','4 >=30'));
    tp = flag*events;       fp = flag*(n - events);
    fn = (1-flag)*events;   tn = (1-flag)*(n - events);
    output;
  end;
  keep version outcome pop cutoff tp fp fn tn;
run;

proc means data=s10_cls noprint nway;
  class version outcome pop cutoff;
  var tp fp fn tn;
  output out=s10_cls2(drop=_type_ _freq_) sum=;
run;

data s10_cls2;
  set s10_cls2;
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

proc sort data=s10_cls2; by outcome version pop cutoff; run;

title "Classification performance (%) by version";
proc print data=s10_cls2 noobs;
  by outcome;
  var version pop cutoff sens sens_lo sens_hi spec ppv npv flagged;
  format sens sens_lo sens_hi spec ppv npv flagged 7.2;
run;
title;

/*--------------------------------------------------------------------------
  4. Independent check against 04: exact agreement of the 2x2 counts
     (version P, five outcomes in 04, Asian and non-Asian)
--------------------------------------------------------------------------*/
proc import datafile="&outdir/classification_cells.csv" out=s10_cells04 dbms=csv replace;
  guessingrows=max;
run;
data s10_exp04(keep=outcome pop cutoff tp04 fp04 fn04 tn04);
  set s10_cells04;
  where pop in ('Asian','NonAsian');
  length cutoff $4;
  cutoff = '>=23'; tp04 = a2 + a3; fn04 = a1;      fp04 = d2 + d3; tn04 = d1;      output;
  cutoff = '>=25'; tp04 = a3;      fn04 = a1 + a2; fp04 = d3;      tn04 = d1 + d2; output;
run;
proc sql noprint;
  create table s10_cmp04 as
  select e.outcome, e.pop, e.cutoff, e.tp04, c.tp, e.fp04, c.fp, e.fn04, c.fn, e.tn04, c.tn,
         abs(e.tp04-c.tp) + abs(e.fp04-c.fp) + abs(e.fn04-c.fn) + abs(e.tn04-c.tn) as absdiff
  from s10_exp04 as e left join s10_cls2(where=(version='P Primary')) as c
       on e.outcome = c.outcome and e.pop = c.pop and e.cutoff = c.cutoff;
  select count(*), sum(absdiff), nmiss(absdiff) into :n_cmp trimmed, :sum_diff trimmed, :n_miss trimmed
  from s10_cmp04;
quit;
title "Check: 2x2 counts here (data step) vs 04 (PROC SQL); absdiff must be 0 in every row";
proc print data=s10_cmp04 noobs; format tp04--tn comma12.; run;
title;
%assert(&n_cmp eq 20 and &n_miss eq 0 and &sum_diff eq 0,
        classification counts agree exactly with 04 (20 rows; total absolute difference &sum_diff))

proc export data=s10_contr outfile="&outdir/sens_contrasts.csv"      dbms=csv replace; run;
proc export data=s10_cls2  outfile="&outdir/sens_classification.csv" dbms=csv replace; run;

/*--------------------------------------------------------------------------
  5. Risk-matched BMI for versions R and S: 03 rerun unchanged on the
     alternative population (its own log and CSV, tagged)
--------------------------------------------------------------------------*/
data allbirths / view=allbirths;
  set ana.analytic_sga ana.foreign_sga;
run;

/* 03 uses its own work file names; nothing of 10's may share them */
proc datasets lib=work nolist; delete long / memtype=(data view); quit;

%let rmb_in = work.allbirths; %let rmb_comp = 1;            %let rmb_tag = _allbirths;
%include "&codedir/03_risk_matched_bmi.sas";
proc sql noprint; select count(*) into :n_rmb_all trimmed from rmb; quit;
proc datasets lib=work nolist; delete rmb long / memtype=(data view); quit;   /* no stale results */
%let rmb_in = ana.analytic_sga; %let rmb_comp = anyasian eq 0; %let rmb_tag = _noasiancomp;
%include "&codedir/03_risk_matched_bmi.sas";
proc sql noprint; select count(*) into :n_rmb_strict trimmed from rmb; quit;
%symdel rmb_in rmb_comp rmb_tag;

proc printto log="&outdir/10_population_definition_sensitivity.log"; run;   /* append */
%assert(&n_rmb_all ge 24 and &n_rmb_strict ge 24,
        risk-matched BMI reruns produced results (all births &n_rmb_all and stricter comparator &n_rmb_strict rows; at least 24 expected))
%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
