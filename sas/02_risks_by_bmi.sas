/******************************************************************************
*** 02_risks_by_bmi.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Unadjusted absolute risks by identical BMI categories for Asian,
***           non-Asian and non-Hispanic White mothers; Asian BMI 23-<25 vs
***           the comparators at the same BMI and at 25-<30 (RD and RR).
*** Produces: Table 2 (risks by BMI category and contrasts)
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */

/* keep the full log for this run */
proc printto log="&outdir/02_risks_by_bmi.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

data rs;
  set ana.analytic_sga(keep=asian raceeth bmi htn_disorder gdm primary_cs ptb sga lga);
  length bmicat $12 pop $9;
  if      bmi < 18.5 then bmicat = '1 <18.5';
  else if bmi < 23.0 then bmicat = '2 18.5-<23';
  else if bmi < 25.0 then bmicat = '3 23-<25';
  else if bmi < 27.5 then bmicat = '4 25-<27.5';
  else if bmi < 30.0 then bmicat = '5 27.5-<30';
  else                    bmicat = '6 >=30';
  if asian = 1 then pop = 'Asian'; else pop = 'NonAsian';
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc means data=rs noprint nway;
  class pop bmicat;
  var htn_disorder gdm primary_cs ptb sga lga;
  output out=cnt6 n= sum= / autoname;
run;

data risk6(keep=pop bmicat outcome n events risk lo hi);
  set cnt6;
  length outcome $12;
  array nn{6} htn_disorder_N gdm_N primary_cs_N ptb_N sga_N lga_N;
  array ss{6} htn_disorder_Sum gdm_Sum primary_cs_Sum ptb_Sum sga_Sum lga_Sum;
  do i = 1 to 6;
    outcome = scan('htn_disorder gdm primary_cs ptb sga lga', i, ' ');
    n = nn{i}; events = ss{i}; p = events / n;
    risk = 100*p;
    lo = 100*(p - 1.959964*sqrt(p*(1-p)/n));
    hi = 100*(p + 1.959964*sqrt(p*(1-p)/n));
    output;
  end;
run;
proc sort data=risk6; by outcome pop bmicat; run;

title "Unadjusted risk (%) by population and BMI category (identical categories)";
proc print data=risk6 noobs;
  by outcome;
  var pop bmicat n events risk lo hi;
  format n events comma12. risk lo hi 6.2;
run;

/* Asian 23-<25 vs comparators at the same BMI and at 25-<30 */
data comp;
  set risk6;
  where pop in ('NonAsian','White') and bmicat in ('3 23-<25','4 25-<27.5','5 27.5-<30');
run;

/* comparator 25-<30 = pooled 25-<27.5 and 27.5-<30 */
proc sql;
  create table comp2 as
  select outcome, pop, '3 23-<25' as level length=9, events, n from comp where bmicat='3 23-<25'
  union all
  select outcome, pop, '25-<30', sum(events), sum(n) from comp
    where bmicat in ('4 25-<27.5','5 27.5-<30') group by outcome, pop;

  create table contr6 as
  select a.outcome, b.pop as comparator, b.level as comp_bmi,
         a.events as x1, a.n as n1, b.events as x2, b.n as n2
  from risk6(where=(pop='Asian' and bmicat='3 23-<25')) as a, comp2 as b
  where a.outcome = b.outcome
  order by a.outcome, b.pop, b.level;
quit;

data contr6;
  set contr6;
  p1 = x1/n1; p2 = x2/n2; z = 1.959964;
  rd    = 100*(p1 - p2);
  se_rd = sqrt(p1*(1-p1)/n1 + p2*(1-p2)/n2);
  rd_lo = rd - 100*z*se_rd;  rd_hi = rd + 100*z*se_rd;
  rr    = p1/p2;
  se_lr = sqrt((1-p1)/x1 + (1-p2)/x2);
  rr_lo = exp(log(rr) - z*se_lr);  rr_hi = exp(log(rr) + z*se_lr);
run;

title "Asian BMI 23-<25 vs comparators at the same BMI and at 25-<30: RD (pp) and RR";
proc print data=contr6 noobs;
  var outcome comparator comp_bmi rd rd_lo rd_hi rr rr_lo rr_hi;
  format rd rd_lo rd_hi 6.2 rr rr_lo rr_hi 6.2;
run;
title;

/* exports for tables and checks */
proc export data=risk6 outfile="&outdir/risks_by_bmi.csv" dbms=csv replace; run;
proc export data=contr6 outfile="&outdir/risk_contrasts.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
