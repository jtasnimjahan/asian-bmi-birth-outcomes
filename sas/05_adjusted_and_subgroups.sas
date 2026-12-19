/******************************************************************************
*** 05_adjusted_and_subgroups.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : (1) included vs excluded (missing BMI) records; (2) adjusted
***           standardized risks (marginal standardization to the Asian
***           covariate distribution, delta-method CIs) and BMI x population
***           interaction tests, with and without marital status;
***           (3) alternative Asian definition including Hispanic and
***           multiracial Asian mothers; (4) Asian subgroups.
*** Produces: eTables: missing-BMI comparison, adjusted risks, interaction tests,
***           alternative definition, subgroups
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */

/* keep the full log for this run */
proc printto log="&outdir/05_adjusted_and_subgroups.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;
%let outs6 = gdm htn_disorder primary_cs ptb sga lga;

/* MRACE31 codes that include Asian, alone or in combination
   (User Guide, MRACE31, positions 105-106) */
/* Corrected December 2026: code 23 (AIAN, NHOPI and White) contains no
   Asian race and was removed; code 24 (AIAN, Asian and NHOPI) was added.
   Codes checked against the 2016-2023 User Guides (identical in all years). */
%let asiancodes = 4,8,11,13,14,17,19,20,22,24,25,26,27,29,30,31;


/*==========================================================================
  Part 1. Missing BMI: excluded vs included (singletons, valid age,
          race/ethnicity and nativity)
==========================================================================*/
data mb / view=mb;
  set ana.allyears(keep=restatus dplural mager mracehisp mbstate_rec bmi bmi_r meduc
                        pay_rec lbo_rec rf_ghype rf_ehype rf_phype rf_pdiab rf_gdiab
                        oegest_comb rdmeth_rec year);
  where restatus in (1,2,3) and dplural = 1 and 12 <= mager <= 50
        and mracehisp in (1,2,3,4,5,6,7) and mbstate_rec in (1,2);
  length pop $8;
  pop     = ifc(mracehisp = 4, 'Asian', 'NonAsian');
  missbmi = not (13.0 <= bmi <= 69.9 and bmi_r ne 9);

  age_lt25 = (mager < 25);
  age_ge35 = (mager >= 35);
  foreign  = (mbstate_rec = 2);
  if 1 <= meduc  <= 8 then bachelor = (meduc >= 6);
  if 1 <= pay_rec <= 4 then medicaid = (pay_rec = 1);
  if 1 <= lbo_rec <= 8 then nullip   = (lbo_rec = 1);

  /* new-onset hypertensive disorders; requires confirmed absence of chronic
     hypertension (as in 01) */
  if upcase(rf_phype) ne 'N' then htn_disorder = .;
  else if upcase(rf_ghype) = 'Y' or upcase(rf_ehype) = 'Y' then htn_disorder = 1;
  else if upcase(rf_ghype) = 'N' and upcase(rf_ehype) = 'N' then htn_disorder = 0;
  if upcase(rf_pdiab) = 'N' then do;   /* confirmed absence, as in 01 */
    if upcase(rf_gdiab) = 'Y' then gdm = 1;
    else if upcase(rf_gdiab) = 'N' then gdm = 0;
  end;
  if rdmeth_rec in (1,3) then primary_cs = (rdmeth_rec = 3);
  if oegest_comb not in (., 99) then ptb = (oegest_comb < 37);
run;

proc means data=mb noprint nway;
  class pop missbmi;
  var age_lt25 age_ge35 foreign bachelor medicaid nullip
      htn_disorder gdm primary_cs ptb;
  output out=mbs(drop=_type_ rename=(_freq_=records)) mean=;
run;

data mbs;
  set mbs;
  array v{*} age_lt25 age_ge35 foreign bachelor medicaid nullip
             htn_disorder gdm primary_cs ptb;
  do i = 1 to dim(v); v{i} = 100*v{i}; end;
  drop i;
run;

title "Part 1. Records with missing vs valid BMI (%), by population";
title2 "missbmi = 1: excluded for missing/implausible BMI";
proc print data=mbs noobs;
  format records comma12. age_lt25--ptb 6.2;
run;

proc means data=mb noprint nway;
  class pop year;
  var missbmi;
  output out=mby(drop=_type_ rename=(_freq_=records)) mean=pct_missing;
run;
data mby; set mby; pct_missing = 100*pct_missing; run;

title "Part 1. Missing BMI (%) by population and year";
proc print data=mby noobs; format records comma12. pct_missing 6.2; run;
title;


/*==========================================================================
  Part 2. Adjusted standardized risks and interaction tests
  Model : logistic, pop x BMI category (5 levels) + age, parity,
          education, payer, nativity, smoking, marital status, year
  Target: covariate distribution of all Asian mothers
  CIs   : delta method
  Data  : complete cases on covariates, grouped by covariate pattern
          (events/trials gives the same estimates as record-level)
==========================================================================*/
data adj / view=adj;
  set ana.analytic_sga(keep=asian raceeth bmi mager lbo_rec meduc pay_rec
                            mbstate_rec smoke dmar year &outs6);
  length pop3 $8;
  if asian = 1 then pop3 = 'Asian';
  else if raceeth = 'NHWhite' then pop3 = 'White';
  else pop3 = 'Other';

  /* 1 <18.5, 2 18.5-<23, 3 23-<25, 4 25-<30, 5 >=30 */
  bmi5 = 1 + (bmi >= 18.5) + (bmi >= 23) + (bmi >= 25) + (bmi >= 30);

  agec = (mager >= 20) + (mager >= 25) + (mager >= 30) + (mager >= 35) + (mager >= 40);
  if lbo_rec in (1,2) then par = lbo_rec;
  else if 3 <= lbo_rec <= 8 then par = 3;
  if meduc in (1,2) then edu = 1;
  else if meduc = 3 then edu = 2;
  else if meduc in (4,5) then edu = 3;
  else if meduc = 6 then edu = 4;
  else if meduc in (7,8) then edu = 5;
  if 1 <= pay_rec <= 4 then pay = pay_rec;
  nat = mbstate_rec;
  if dmar = 1 then mar = 1; else if dmar = 2 then mar = 2; else mar = 3;  /* 3 = not reported */

  cc = (nmiss(par, edu, pay, smoke) = 0);
run;

title "Part 2. Complete cases on covariates (%)";
proc means data=adj n mean maxdec=4;
  class pop3;
  var cc;
run;
title;

proc means data=adj(where=(cc=1)) noprint nway;
  class pop3 bmi5 agec par edu pay nat smoke mar year;
  var &outs6;
  output out=aggc(drop=_type_ _freq_) n= sum= / autoname;
run;

data longc(keep=outcome pop3 bmi5 agec par edu pay nat smoke mar year n ev);
  set aggc;
  length outcome $12;
  array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N sga_N lga_N;
  array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum sga_Sum lga_Sum;
  do i = 1 to 6;
    outcome = scan("&outs6", i, ' ');
    n = nn{i}; ev = ss{i};
    if n > 0 then output;
  end;
run;

%let cls = pop(ref='Comp') bmi5(ref='3') agec(ref='2') par(ref='1') edu(ref='2')
           pay(ref='2') nat(ref='1') smoke(ref='0') mar(ref='1') year(ref=first);
%let cov = agec par edu pay nat smoke mar year;

%let sfx = ;   /* suffix for result datasets: blank = main adjusted model */
proc datasets lib=work nolist; delete adjres lrres adjres_nomar lrres_nomar; quit;

%macro adj(outcome=, comp=);

  data d;
    set longc(where=(outcome = "&outcome"
              %if &comp = White %then and pop3 in ('Asian','White');));
    length pop $5;
    pop = ifc(pop3 = 'Asian', 'Asian', 'Comp');
  run;

  /* full and reduced models, adjusted and unadjusted */
  proc logistic data=d outest=est_f covout noprint;
    class &cls / param=ref;
    model ev/n = pop|bmi5 &cov;
  run;
  proc logistic data=d outest=est_r noprint;
    class &cls / param=ref;
    model ev/n = pop bmi5 &cov;
  run;
  proc logistic data=d outest=est_uf noprint;
    class pop(ref='Comp') bmi5(ref='3') / param=ref;
    model ev/n = pop|bmi5;
  run;
  proc logistic data=d outest=est_ur noprint;
    class pop(ref='Comp') bmi5(ref='3') / param=ref;
    model ev/n = pop bmi5;
  run;

  proc sql noprint;
    select _LNLIKE_ format=24.6 into :llf  trimmed from est_f where _TYPE_ = 'PARMS';
    select _LNLIKE_ format=24.6 into :llr  trimmed from est_r;
    select _LNLIKE_ format=24.6 into :lluf trimmed from est_uf;
    select _LNLIKE_ format=24.6 into :llur trimmed from est_ur;
  quit;

  data _lr;
    length outcome $12 comp $8 model $10;
    outcome = "&outcome"; comp = "&comp"; df = 4;
    model = 'Unadjusted'; chisq = 2*(&lluf - &llur); p = sdf('chisq', chisq, df); output;
    model = 'Adjusted';   chisq = 2*(&llf  - &llr);  p = sdf('chisq', chisq, df); output;
  run;
  proc append base=lrres&sfx data=_lr force; run;

  /* standardization target: covariate patterns of Asian mothers */
  proc sql;
    create table tgt as
    select agec, par, edu, pay, nat, smoke, mar, year, sum(n) as w
    from d where pop = 'Asian'
    group by agec, par, edu, pay, nat, smoke, mar, year;
  quit;

  data scen;
    set tgt;
    length pop $5;
    ev = 0; n = 1;
    s = 1; pop = 'Asian'; bmi5 = 3; output;   /* Asian at 23-<25      */
    s = 2; pop = 'Comp';  bmi5 = 3; output;   /* comparator 23-<25    */
    s = 3; pop = 'Comp';  bmi5 = 4; output;   /* comparator 25-<30    */
  run;

  /* design matrix for the scenarios, coded exactly as in the fit */
  data u; set d scen; run;
  proc logistic data=u outdesign=des outdesignonly noprint;
    class &cls / param=ref;
    model ev/n = pop|bmi5 &cov;
  run;
  proc sql noprint; select count(*) into :nd trimmed from d; quit;
  data desS;
    merge des(firstobs=%eval(&nd + 1)) scen(keep=s w);
  run;

  proc iml;
    use est_f;
      read all var _num_ where(_TYPE_ = 'PARMS') into b[colname=cn];
      read all var _num_ where(_TYPE_ = 'COV')   into V;
    close est_f;
    keep = loc(upcase(cn) ^= '_LNLIKE_');
    b = b[, keep]; V = V[keep, keep]; pn = cn[keep];

    use desS;
      read all var pn into X;
      read all var {s w} into SW;
    close desS;

    R = j(3, 1, .); G = j(3, ncol(b), .);
    do k = 1 to 3;
      idx = loc(SW[,1] = k);
      Xk = X[idx,]; wk = SW[idx, 2];
      p  = logistic(Xk * b`);
      R[k]  = sum(wk # p) / sum(wk);
      G[k,] = ((wk # p # (1-p))` * Xk) / sum(wk);
    end;

    z = 1.959964;
    outcome = "xxxxxxxxxxxx"; comp = "xxxxxxxx"; contrast = "xxxxxxxxxxxxxxxxxxxxxxxx";
    risk_asian = 0; risk_comp = 0; rd = 0; rd_lo = 0; rd_hi = 0; rr = 0; rr_lo = 0; rr_hi = 0;
    create _a var {outcome comp contrast risk_asian risk_comp rd rd_lo rd_hi rr rr_lo rr_hi};
    lab = {"Comparator 23-<25", "Comparator 25-<30"};
    outcome = "&outcome"; comp = "&comp";
    do k = 2 to 3;
      contrast   = lab[k-1];
      risk_asian = 100*R[1]; risk_comp = 100*R[k];
      gd = G[1,] - G[k,];          se = sqrt(gd * V * gd`);
      rd = 100*(R[1] - R[k]);      rd_lo = rd - 100*z*se;  rd_hi = rd + 100*z*se;
      gl = G[1,]/R[1] - G[k,]/R[k]; sl = sqrt(gl * V * gl`);
      rr = R[1]/R[k];              rr_lo = rr*exp(-z*sl);  rr_hi = rr*exp(z*sl);
      append;
    end;
    close _a;
  quit;

  proc append base=adjres&sfx data=_a force; run;

%mend adj;

%adj(outcome=gdm,          comp=NonAsian);
%adj(outcome=htn_disorder, comp=NonAsian);
%adj(outcome=primary_cs,   comp=NonAsian);
%adj(outcome=ptb,          comp=NonAsian);
%adj(outcome=sga,          comp=NonAsian);
%adj(outcome=lga,          comp=NonAsian);
%adj(outcome=gdm,          comp=White);
%adj(outcome=htn_disorder, comp=White);
%adj(outcome=primary_cs,   comp=White);
%adj(outcome=ptb,          comp=White);
%adj(outcome=sga,          comp=White);
%adj(outcome=lga,          comp=White);

title "Part 2. Adjusted standardized risks (%): Asian BMI 23-<25 vs comparator";
title2 "Standardized to the covariate distribution of Asian mothers; delta-method 95% CI";
proc print data=adjres noobs;
  format risk_asian risk_comp rd rd_lo rd_hi 7.2 rr rr_lo rr_hi 6.2;
run;

title "Part 2. BMI category x population interaction (likelihood ratio test, 4 df)";
proc print data=lrres noobs;
  format chisq 12.1 p pvalue6.4;
run;
title;

/* Part 2b. Same models without marital status (marital status was not
   reported by some jurisdictions from 2017 onward) */
%let cls = pop(ref='Comp') bmi5(ref='3') agec(ref='2') par(ref='1') edu(ref='2')
           pay(ref='2') nat(ref='1') smoke(ref='0') year(ref=first);
%let cov = agec par edu pay nat smoke year;
%let sfx = _nomar;

%adj(outcome=gdm,          comp=NonAsian);
%adj(outcome=htn_disorder, comp=NonAsian);
%adj(outcome=primary_cs,   comp=NonAsian);
%adj(outcome=ptb,          comp=NonAsian);
%adj(outcome=sga,          comp=NonAsian);
%adj(outcome=lga,          comp=NonAsian);
%adj(outcome=gdm,          comp=White);
%adj(outcome=htn_disorder, comp=White);
%adj(outcome=primary_cs,   comp=White);
%adj(outcome=ptb,          comp=White);
%adj(outcome=sga,          comp=White);
%adj(outcome=lga,          comp=White);

title "Part 2b. Adjusted standardized risks without marital status (%)";
proc print data=adjres_nomar noobs;
  format risk_asian risk_comp rd rd_lo rd_hi 7.2 rr rr_lo rr_hi 6.2;
run;
title;


/*==========================================================================
  Summary macro for Parts 3 and 4
  For each group: risk at BMI 23-<25 and 25-<30, sensitivity and % flagged
  at >=23 and >=25; RR vs the group named NonAsian (same BMI and 25-<30)
==========================================================================*/
%macro summ(in=, label=, out=);

  proc means data=&in noprint nway;
    class grp band;
    var &outs6;
    output out=_c n= sum= / autoname;
  run;

  data _l(keep=grp band outcome n ev);
    set _c;
    length outcome $12;
    array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N sga_N lga_N;
    array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum sga_Sum lga_Sum;
    do i = 1 to 6;
      outcome = scan("&outs6", i, ' ');
      n = nn{i}; ev = ss{i};
      output;
    end;
  run;

  proc sql;
    create table _w as
    select grp, outcome, sum(n) as records, sum(ev) as cases,
           sum(n*(band=2))  as n2,  sum(ev*(band=2))  as e2,
           sum(n*(band=3))  as n3,  sum(ev*(band=3))  as e3,
           sum(n*(band>=2)) as nf23, sum(ev*(band>=2)) as ef23,
           sum(n*(band>=3)) as nf25, sum(ev*(band>=3)) as ef25
    from _l
    group by grp, outcome;

    create table _s as
    select a.outcome, a.grp, a.records,
           100*a.e2/a.n2      as risk_23_25,
           100*a.e3/a.n3      as risk_25_30,
           100*a.ef23/a.cases as sens23,
           100*a.ef25/a.cases as sens25,
           100*a.nf23/a.records as flag23,
           100*a.nf25/a.records as flag25,
           (a.e2/a.n2)/(b.e2/b.n2) as rr_same,
           sqrt(1/a.e2 - 1/a.n2 + 1/b.e2 - 1/b.n2) as se1,
           (a.e2/a.n2)/(b.e3/b.n3) as rr_2530,
           sqrt(1/a.e2 - 1/a.n2 + 1/b.e3 - 1/b.n3) as se2
    from _w as a, _w(where=(grp = 'NonAsian')) as b
    where a.outcome = b.outcome
    order by a.outcome, a.grp;
  quit;

  data _s;
    set _s;
    if grp = 'NonAsian' then call missing(rr_same, rr_2530, se1, se2,
                                          rr_same_lo, rr_same_hi, rr_2530_lo, rr_2530_hi);
    else do;   /* reference group has no ratio; avoids "missing values generated" notes */
      rr_same_lo = rr_same*exp(-1.959964*se1); rr_same_hi = rr_same*exp(1.959964*se1);
      rr_2530_lo = rr_2530*exp(-1.959964*se2); rr_2530_hi = rr_2530*exp(1.959964*se2);
    end;
    drop se1 se2;
  run;

  title "&label";
  title2 "Risk (%) at 23-<25 and 25-<30; sensitivity and % flagged at >=23 and >=25;";
  title3 "RR of group at 23-<25 vs NonAsian at 23-<25 (rr_same) and at 25-<30 (rr_2530)";
  proc print data=_s noobs;
    by outcome;
    var grp records risk_23_25 risk_25_30 sens23 sens25 flag23 flag25
        rr_same rr_same_lo rr_same_hi rr_2530 rr_2530_lo rr_2530_hi;
    format records comma12. risk_23_25--flag25 6.2 rr_same--rr_2530_hi 6.2;
  run;
  title;

  data &out; set _s; run;

%mend summ;


/*==========================================================================
  Part 3. Alternative Asian definition (any Asian race mention)
==========================================================================*/
title "Part 3 check: MRACE31 among non-Hispanic multiracial mothers (verify Asian codes)";
proc freq data=ana.analytic_sga(where=(mracehisp = 6));
  tables mrace31 / nocum;
run;
title;

data alt / view=alt;
  set ana.analytic_sga(keep=mracehisp mrace31 bmi &outs6);
  length grp $20;
  band = 1 + (bmi >= 23) + (bmi >= 25) + (bmi >= 30);   /* 1 <23, 2 23-<25, 3 25-<30, 4 >=30 */
  if mrace31 in (&asiancodes) then do;
    if mracehisp = 4 then grp = 'Asian NH single';
    else if mracehisp = 7 then grp = 'Asian Hispanic';
    else grp = 'Asian NH multiracial';
    output;
    grp = 'Asian any'; output;
  end;
  else do; grp = 'NonAsian'; output; end;
run;

%summ(in=alt, label=Part 3. Alternative Asian definition (comparator = no Asian race mention), out=altdef);


/*==========================================================================
  Part 4. Asian subgroups (non-Hispanic single-race Asian, MRACE15)
==========================================================================*/
data sub / view=sub;
  set ana.analytic_sga(keep=asian mrace15 bmi &outs6);
  length grp $20;
  band = 1 + (bmi >= 23) + (bmi >= 25) + (bmi >= 30);
  if asian = 1 then do;
    select (mrace15);
      when (4)  grp = 'Asian Indian';
      when (5)  grp = 'Chinese';
      when (6)  grp = 'Filipino';
      when (7)  grp = 'Japanese';
      when (8)  grp = 'Korean';
      when (9)  grp = 'Vietnamese';
      when (10) grp = 'Other Asian';
      otherwise grp = 'Asian, unspecified';
    end;
    output;
    grp = 'Asian all'; output;
  end;
  else do; grp = 'NonAsian'; output; end;
run;

%summ(in=sub, label=Part 4. Asian subgroups (comparator = all non-Asian mothers), out=subgroups);

/* exports for eTables and the subgroup eFigure */
proc export data=mbs outfile="&outdir/missing_bmi_included_excluded.csv" dbms=csv replace; run;
proc export data=mby outfile="&outdir/missing_bmi_by_year.csv" dbms=csv replace; run;
proc export data=adjres outfile="&outdir/adjusted_risks.csv" dbms=csv replace; run;
proc export data=lrres outfile="&outdir/interaction_tests.csv" dbms=csv replace; run;
proc export data=adjres_nomar outfile="&outdir/adjusted_risks_no_marital.csv" dbms=csv replace; run;
proc export data=lrres_nomar outfile="&outdir/interaction_tests_no_marital.csv" dbms=csv replace; run;
proc export data=altdef outfile="&outdir/alternative_asian_definition.csv" dbms=csv replace; run;
proc export data=subgroups outfile="&outdir/asian_subgroups.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
