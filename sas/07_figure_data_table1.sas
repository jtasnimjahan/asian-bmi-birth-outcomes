/******************************************************************************
*** 07_figure_data_table1.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Data for Figure 2 (unadjusted risk curves across BMI with
***           pointwise 95% CIs, and observed risk in 1-unit bins) and
***           Table 1 (characteristics with standardized differences).
*** Produces: fig2_curves.csv, fig2_observed.csv, table1.csv, fig1_flow.csv
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */
libname fig "&outdir";

/* keep the full log for this run */
proc printto log="&outdir/07_figure_data_table1.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

%let outs6 = gdm htn_disorder primary_cs ptb sga lga;
/* knots: 5th, 27.5th, 50th, 72.5th and 95th BMI percentiles, all records
   (printed in the log of 03_risk_matched_bmi.sas) */
%include "&codedir/_knots.sas";
%getknots(ana.analytic_sga)   /* same knots as 03, from the data */


/*--------------------------------------------------------------------------
  Part A. Risk curves
--------------------------------------------------------------------------*/
data v / view=v;
  set ana.analytic_sga(keep=asian raceeth bmi &outs6);
  length pop $8;
  bmi10 = round(bmi*10);
  if asian = 1 then pop = 'Asian'; else pop = 'NonAsian';
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc means data=v noprint nway;
  class pop bmi10;
  var &outs6;
  output out=agg(drop=_type_) n= sum= / autoname;
run;

/* 1st and 99th BMI percentiles per population, from the counts */
proc sql;
  create table tot as select pop, sum(_freq_) as tot from agg group by pop;
quit;

data pct(keep=pop lo10 hi10);
  merge agg(keep=pop bmi10 _freq_) tot;
  by pop;
  retain cum lo10 hi10;
  if first.pop then do; cum = 0; lo10 = .; hi10 = .; end;
  cum + _freq_;
  if lo10 = . and cum >= 0.01*tot then lo10 = bmi10;
  if hi10 = . and cum >= 0.99*tot then hi10 = bmi10;
  if last.pop then output;
run;

title "BMI range plotted (1st to 99th percentile)";
proc print data=pct noobs; run;
title;

data long(keep=outcome pop bmi bmi10 n events grid);
  set agg;
  length outcome $12;
  array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N sga_N lga_N;
  array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum sga_Sum lga_Sum;
  bmi = bmi10/10; grid = 0;
  do i = 1 to 6;
    outcome = scan("&outs6", i, ' ');
    n = nn{i}; events = ss{i};
    if n > 0 then output;
  end;
run;

/* grid rows (no response) are scored but not used in the fit */
data gridrows(keep=outcome pop bmi n events grid);
  set pct;
  length outcome $12;
  grid = 1; n = .; events = .;
  do i = 1 to 6;
    outcome = scan("&outs6", i, ' ');
    do b10 = lo10 to hi10;
      bmi = b10/10; output;
    end;
  end;
run;

data both;
  set long gridrows;
  array t{5} _temporary_ (&k1 &k2 &k3 &k4 &k5);
  array s{4} s1-s4;
  s1 = bmi;
  do j = 1 to 3;
    s{j+1} = ( max(bmi-t{j},0)**3
             - max(bmi-t{4},0)**3 * (t{5}-t{j}) / (t{5}-t{4})
             + max(bmi-t{5},0)**3 * (t{4}-t{j}) / (t{5}-t{4}) ) / (t{5}-t{1})**2;
  end;
  drop j;
run;

proc sort data=both; by outcome pop; run;

proc logistic data=both noprint;
  by outcome pop;
  model events/n = s1-s4;
  output out=pr(where=(grid = 1) keep=outcome pop bmi grid risk lo hi)
         p=risk lower=lo upper=hi;
run;

data fig.fig2_curves(keep=outcome pop bmi risk lo hi);
  set pr;
  risk = 100*risk; lo = 100*lo; hi = 100*hi;
run;

/* observed risk in 1-unit BMI bins, within the plotted range */
proc sql;
  create table fig.fig2_observed as
  select l.outcome, l.pop, floor(l.bmi10/10) + 0.5 as bmi_mid,
         sum(l.n) as n, 100*sum(l.events)/sum(l.n) as risk
  from long as l, pct as p
  where l.pop = p.pop and l.bmi10 between p.lo10 and p.hi10
  group by 1, 2, 3
  having sum(l.n) >= 1000
  order by l.outcome, l.pop, bmi_mid;
quit;

proc export data=fig.fig2_curves   outfile="&outdir/fig2_curves.csv"   dbms=csv replace; run;
proc export data=fig.fig2_observed outfile="&outdir/fig2_observed.csv" dbms=csv replace; run;

title "Check: curve risk at BMI 25 (compare: NonAsian HTN about 6.5, GDM about 4.8)";
proc print data=fig.fig2_curves noobs;
  where bmi = 25;
  format risk lo hi 6.2;
run;
title;


/*--------------------------------------------------------------------------
  Part B. Table 1
--------------------------------------------------------------------------*/
data t1 / view=t1;
  set ana.analytic_sga(keep=asian raceeth bmi mager mbstate_rec meduc pay_rec
                            lbo_rec smoke dmar precare5 year &outs6);
  length pop $8 c_bmi c_age c_nat c_edu c_pay c_par c_smk c_mar c_pnc c_year $32;

  if      bmi < 18.5 then c_bmi = '1 <18.5';
  else if bmi < 23.0 then c_bmi = '2 18.5-22.9';
  else if bmi < 25.0 then c_bmi = '3 23.0-24.9';
  else if bmi < 27.5 then c_bmi = '4 25.0-27.4';
  else if bmi < 30.0 then c_bmi = '5 27.5-29.9';
  else                    c_bmi = '6 >=30.0';

  if      mager < 20 then c_age = '1 <20';
  else if mager < 25 then c_age = '2 20-24';
  else if mager < 30 then c_age = '3 25-29';
  else if mager < 35 then c_age = '4 30-34';
  else if mager < 40 then c_age = '5 35-39';
  else                    c_age = '6 >=40';

  c_nat = ifc(mbstate_rec = 1, '1 US-born', '2 Foreign-born');

  select;
    when (meduc in (1,2)) c_edu = '1 Less than high school';
    when (meduc = 3)      c_edu = '2 High school';
    when (meduc in (4,5)) c_edu = '3 Some college/associate';
    when (meduc = 6)      c_edu = '4 Bachelor';
    when (meduc in (7,8)) c_edu = '5 Graduate';
    otherwise             c_edu = '9 Unknown';
  end;

  select (pay_rec);
    when (1) c_pay = '1 Medicaid';
    when (2) c_pay = '2 Private insurance';
    when (3) c_pay = '3 Self-pay';
    when (4) c_pay = '4 Other';
    otherwise c_pay = '9 Unknown';
  end;

  if      lbo_rec = 1 then c_par = '1 First birth';
  else if lbo_rec = 2 then c_par = '2 Second birth';
  else if 3 <= lbo_rec <= 8 then c_par = '3 Third or higher';
  else c_par = '9 Unknown';

  if      smoke = 1 then c_smk = '1 Yes';
  else if smoke = 0 then c_smk = '2 No';
  else c_smk = '9 Unknown';

  if      dmar = 1 then c_mar = '1 Married';
  else if dmar = 2 then c_mar = '2 Unmarried';
  else c_mar = '9 Not reported';

  select (precare5);
    when (1) c_pnc = '1 First trimester';
    when (2) c_pnc = '2 Second trimester';
    when (3) c_pnc = '3 Third trimester';
    when (4) c_pnc = '4 No prenatal care';
    otherwise c_pnc = '9 Unknown';
  end;

  c_year = put(year, 4.);

  if asian = 1 then pop = 'Asian'; else pop = 'NonAsian';
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc datasets lib=work nolist; delete t1long; quit;

%let ord = 0;
%macro cat(var=, label=);
  %let ord = %eval(&ord + 1);
  proc freq data=t1 noprint;
    tables pop*&var / outpct out=_f(keep=pop &var count pct_row);
  run;
  data _f(keep=ord variable level pop count pct);
    length variable $40 level $40;
    set _f;
    ord = &ord; variable = "&label"; level = &var; pct = pct_row;
  run;
  proc append base=t1long data=_f force; run;
%mend cat;

%cat(var=c_bmi,  label=Prepregnancy BMI (kg/m2));
%cat(var=c_age,  label=Maternal age (years));
%cat(var=c_nat,  label=Nativity);
%cat(var=c_edu,  label=Education);
%cat(var=c_pay,  label=Payment source);
%cat(var=c_par,  label=Live birth order);
%cat(var=c_smk,  label=Smoking during pregnancy);
%cat(var=c_mar,  label=Marital status);
%cat(var=c_pnc,  label=Prenatal care began);
%cat(var=c_year, label=Birth year);

/* categorical rows: % within population, SMD Asian vs NonAsian */
proc sql;
  create table t1cat as
  select a.ord, a.variable, a.level,
         a.count as n_asian,    a.pct as pct_asian,
         b.count as n_nonasian, b.pct as pct_nonasian,
         c.count as n_white,    c.pct as pct_white,
         (a.pct/100 - b.pct/100) /
           sqrt(((a.pct/100)*(1-a.pct/100) + (b.pct/100)*(1-b.pct/100))/2) as smd
  from t1long(where=(pop='Asian')) as a
       left join t1long(where=(pop='NonAsian')) as b
         on a.variable = b.variable and a.level = b.level
       left join t1long(where=(pop='White')) as c
         on a.variable = c.variable and a.level = c.level
  order by a.ord, a.level;
quit;

/* continuous rows and outcomes */
proc means data=t1 noprint nway;
  class pop;
  var bmi mager &outs6;
  output out=_m(drop=_type_ _freq_) mean= std= n= / autoname;
run;

%macro rn(s);
  %do i = 1 %to 8;
    %let v = %scan(bmi mager &outs6, &i);
    &v._Mean=&v._Mean_&s &v._StdDev=&v._StdDev_&s &v._N=&v._N_&s
  %end;
%mend rn;

data t1cont(keep=ord variable level n_asian pct_asian n_nonasian pct_nonasian
                 n_white pct_white sd_asian sd_nonasian sd_white smd);
  length variable $40 level $40;
  merge _m(where=(pop='Asian')    rename=(%rn(a)))
        _m(where=(pop='NonAsian') rename=(%rn(b)))
        _m(where=(pop='White')    rename=(%rn(c)));
  array lab{8} $40 _temporary_ ('Prepregnancy BMI (kg/m2)' 'Maternal age (years)'
                                'Gestational diabetes' 'New-onset hypertensive disorder'
                                'Primary cesarean (no prior cesarean)'
                                'Preterm birth (<37 weeks)' 'Small for gestational age'
                                'Large for gestational age');
  array ma{8} bmi_Mean_a mager_Mean_a gdm_Mean_a htn_disorder_Mean_a primary_cs_Mean_a ptb_Mean_a sga_Mean_a lga_Mean_a;
  array mb{8} bmi_Mean_b mager_Mean_b gdm_Mean_b htn_disorder_Mean_b primary_cs_Mean_b ptb_Mean_b sga_Mean_b lga_Mean_b;
  array mc{8} bmi_Mean_c mager_Mean_c gdm_Mean_c htn_disorder_Mean_c primary_cs_Mean_c ptb_Mean_c sga_Mean_c lga_Mean_c;
  array sa{8} bmi_StdDev_a mager_StdDev_a gdm_StdDev_a htn_disorder_StdDev_a primary_cs_StdDev_a ptb_StdDev_a sga_StdDev_a lga_StdDev_a;
  array sb{8} bmi_StdDev_b mager_StdDev_b gdm_StdDev_b htn_disorder_StdDev_b primary_cs_StdDev_b ptb_StdDev_b sga_StdDev_b lga_StdDev_b;
  array sc{8} bmi_StdDev_c mager_StdDev_c gdm_StdDev_c htn_disorder_StdDev_c primary_cs_StdDev_c ptb_StdDev_c sga_StdDev_c lga_StdDev_c;
  array na{8} bmi_N_a mager_N_a gdm_N_a htn_disorder_N_a primary_cs_N_a ptb_N_a sga_N_a lga_N_a;
  array nb{8} bmi_N_b mager_N_b gdm_N_b htn_disorder_N_b primary_cs_N_b ptb_N_b sga_N_b lga_N_b;
  array nc{8} bmi_N_c mager_N_c gdm_N_c htn_disorder_N_c primary_cs_N_c ptb_N_c sga_N_c lga_N_c;
  do i = 1 to 8;
    variable = lab{i};
    n_asian = na{i}; n_nonasian = nb{i}; n_white = nc{i};
    smd = (ma{i} - mb{i}) / sqrt((sa{i}**2 + sb{i}**2)/2);
    if i <= 2 then do;
      ord = 0; level = 'Mean (SD)';
      pct_asian = ma{i}; pct_nonasian = mb{i}; pct_white = mc{i};
      sd_asian = sa{i};  sd_nonasian = sb{i};  sd_white = sc{i};
    end;
    else do;
      ord = 99; level = '% (among records at risk)';
      pct_asian = 100*ma{i}; pct_nonasian = 100*mb{i}; pct_white = 100*mc{i};
      call missing(sd_asian, sd_nonasian, sd_white);
    end;
    output;
  end;
run;

data fig.table1;
  set t1cont(where=(ord = 0)) t1cat t1cont(where=(ord = 99));
run;

proc export data=fig.table1 outfile="&outdir/table1.csv" dbms=csv replace; run;

title "Table 1. Characteristics of Asian, non-Asian and White mothers";
title2 "Value = % within population (Mean for BMI and age; then SD); SMD = Asian vs non-Asian";
proc print data=fig.table1 noobs;
  var variable level n_asian pct_asian sd_asian n_nonasian pct_nonasian sd_nonasian
      n_white pct_white sd_white smd;
  format n_asian n_nonasian n_white comma12. pct_asian pct_nonasian pct_white
         sd_asian sd_nonasian sd_white 6.1 smd 6.2;
run;
title;

/*============================================================================
  Figure 1 data: flow of birth records, with reconciliation checks
  (same exclusion rules as 01_build_analytic_file.sas)
============================================================================*/
data _null_;
  set ana.allyears(keep=restatus dplural bmi bmi_r mager mracehisp mbstate_rec) end=eof;
  n_all + 1;
  if restatus in (1,2,3) then n_res + 1;
  if restatus in (1,2,3) and dplural = 1 then do;
    n_single + 1;
    if 13.0 <= bmi <= 69.9 and bmi_r ne 9 then do;
      n_bmi + 1;
      if 12 <= mager <= 50 and mracehisp in (1,2,3,4,5,6,7)
         and mbstate_rec in (1,2) then do;
        n_analytic + 1;
        if mracehisp = 4 then n_asian + 1;
        else n_nonasian + 1;
        if mracehisp = 1 then n_white + 1;
      end;
    end;
  end;
  if eof then do;
    call symputx('n_all', n_all);       call symputx('n_res', n_res);
    call symputx('n_single', n_single);
    call symputx('n_bmi', n_bmi);       call symputx('n_analytic', n_analytic);
    call symputx('n_asian', n_asian);   call symputx('n_nonasian', n_nonasian);
    call symputx('n_white', n_white);
  end;
run;

proc sql noprint;
  select count(*), sum(asian = 1), sum(asian ne 1), sum(raceeth = 'NHWhite')
    into :n_sga trimmed, :n_sga_asian trimmed, :n_sga_nonasian trimmed, :n_sga_white trimmed
  from ana.analytic_sga;
quit;

data fig.fig1_flow;
  length item $24 label $60;
  item = 'all_records';     label = 'Birth records, 2016-2023';                n = &n_all;      output;
  item = 'excl_foreign';    label = 'Excluded: mother not a US resident';      n = &n_all - &n_res;         output;
  item = 'residents';       label = 'Births to US residents';                  n = &n_res;      output;
  item = 'excl_plural';     label = 'Excluded: plural births';                 n = &n_res - &n_single;      output;
  item = 'singletons';      label = 'Singleton births';                        n = &n_single;   output;
  item = 'excl_bmi';        label = 'Excluded: missing or implausible BMI';    n = &n_single - &n_bmi;      output;
  item = 'valid_bmi';       label = 'Valid prepregnancy BMI';                  n = &n_bmi;      output;
  item = 'excl_other';      label = 'Excluded: missing age, race/ethnicity or nativity'; n = &n_bmi - &n_analytic; output;
  item = 'analytic';        label = 'Analytic sample';                         n = &n_analytic; output;
  item = 'asian';           label = 'Asian mothers (non-Hispanic, single race)'; n = &n_asian;   output;
  item = 'nonasian';        label = 'Non-Asian mothers';                       n = &n_nonasian; output;
  item = 'white';           label = 'Non-Hispanic White mothers';              n = &n_white;    output;
  format n comma12.;
run;

/* Reconciliation: each step equals the previous step minus its exclusion;
   Asian + non-Asian = analytic sample; White is a subset of non-Asian; the
   counts derived from ana.allyears equal those in ana.analytic_sga. */
%include "&codedir/_assert.sas";
%assert(&n_asian + &n_nonasian eq &n_analytic, Figure 1: Asian + non-Asian is analytic sample)
%assert(&n_white le &n_nonasian, Figure 1: White mothers are a subset of non-Asian mothers)
%assert(&n_sga eq &n_analytic and &n_sga_asian eq &n_asian and &n_sga_nonasian eq &n_nonasian
        and &n_sga_white eq &n_white, Figure 1 counts equal those in ANA.ANALYTIC_SGA)
%assert(&n_analytic eq 27962128 and &n_asian eq 1756026, Figure 1 analytic counts are the expected resident-only counts)

title "Figure 1. Flow of birth records (reconciled)";
proc print data=fig.fig1_flow noobs; run;
title;

proc export data=fig.fig1_flow outfile="&outdir/fig1_flow.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
