/******************************************************************************
*** 04_classification_auc.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Classification performance of BMI >=23 and >=25 (sensitivity,
***           specificity, PPV, NPV, share flagged) by population; paired
***           within-Asian and independent cross-population differences with
***           multinomial bootstrap CIs; extra cases and non-cases flagged per
***           1,000 records; AUC of the spline model with DeLong CIs.
*** Produces: Table 4, Figure 3 values, AUC table
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */

/* keep the full log for this run */
proc printto log="&outdir/04_classification_auc.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;
%let outs  = gdm htn_disorder primary_cs ptb lga;
%let nboot = 2000;

/* knots: 5th, 27.5th, 50th, 72.5th and 95th BMI percentiles, all records
   (printed in the log of 03_risk_matched_bmi.sas) */
%include "&codedir/_knots.sas";
%getknots(ana.analytic_sga)   /* same knots as 03, from the data */


/*--------------------------------------------------------------------------
  Part 1. Counts by population and BMI
--------------------------------------------------------------------------*/
data v / view=v;
  set ana.analytic_sga(keep=asian raceeth bmi &outs);
  length pop $8;
  bmi10 = round(bmi*10);
  if asian = 1 then pop = 'Asian'; else pop = 'NonAsian';
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc means data=v noprint nway;
  class pop bmi10;
  var &outs;
  output out=agg(drop=_type_ _freq_) n= sum= / autoname;
run;

data long(keep=outcome pop bmi10 bmi n events);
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


/*--------------------------------------------------------------------------
  Part 2. Cells: a = cases, d = non-cases; 1 = <23, 2 = 23-<25, 3 = >=25
--------------------------------------------------------------------------*/
proc sql;
  create table cells as
  select outcome, pop,
         sum(events      * (bmi10 < 230))               as a1,
         sum(events      * (bmi10 between 230 and 249)) as a2,
         sum(events      * (bmi10 >= 250))              as a3,
         sum((n-events)  * (bmi10 < 230))               as d1,
         sum((n-events)  * (bmi10 between 230 and 249)) as d2,
         sum((n-events)  * (bmi10 >= 250))              as d3
  from long
  group by outcome, pop
  order by outcome, pop;
quit;

title "Check: cells (Asian GDM a2 should be 42,895; a2+d2 = 311,612)";
proc print data=cells noobs; format a1--d3 comma12.; run;
title;


/*--------------------------------------------------------------------------
  Part 3. Classification performance with bootstrap CIs
--------------------------------------------------------------------------*/
proc iml;
  call randseed(20261215);
  R = &nboot;

  /* metrics (%) for threshold t: sens spec ppv npv flagged */
  start met(C, t);
    a = C[,1:3]; d = C[,4:6];
    if t = 23 then do;
      TP = a[,2]+a[,3]; FN = a[,1]; FP = d[,2]+d[,3]; TN = d[,1];
    end;
    else do;
      TP = a[,3]; FN = a[,1]+a[,2]; FP = d[,3]; TN = d[,1]+d[,2];
    end;
    N = C[,+];
    return( 100 # ( TP/(TP+FN) || TN/(TN+FP) || TP/(TP+FP) || TN/(TN+FN) || (TP+FP)/N ) );
  finish;

  /* moving the Asian cut-off from 25 to 23, per 1,000 records */
  start p1000(C);
    N = C[,+];
    return( 1000#(C[,2]+C[,5])/N || 1000#C[,2]/N || 1000#C[,5]/N || C[,5]/C[,2] );
  finish;

  start ci(X);
    call qntl(q, X, {0.025 0.975});
    return( q` );
  finish;

  use cells;
    read all var {outcome} into oc;
    read all var {pop}     into pp;
    read all var {a1 a2 a3 d1 d2 d3} into CC;
  close cells;

  m5 = {"Sensitivity","Specificity","PPV","NPV","Flagged (%)"};
  m4 = {"Extra records flagged per 1,000",
        "Extra cases flagged per 1,000",
        "Extra non-cases flagged per 1,000",
        "Non-cases flagged per extra case"};

  /* output template (lengths set here) */
  tbl     = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  outcome = "xxxxxxxxxxxx";
  grp     = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  metric  = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  est = 0; lo = 0; hi = 0;
  create cls var {tbl outcome grp metric est lo hi};

  outs = unique(oc);
  do i = 1 to ncol(outs);
    o = outs[i];
    cA = CC[loc(oc = o & pp = "Asian"),];
    cN = CC[loc(oc = o & pp = "NonAsian"),];
    cW = CC[loc(oc = o & pp = "White"),];
    BA = randmultinomial(R, sum(cA), cA/sum(cA));
    BN = randmultinomial(R, sum(cN), cN/sum(cN));
    BW = randmultinomial(R, sum(cW), cW/sum(cW));

    /* Table 1: each population at each cut-off */
    do j = 1 to 3;
      if j = 1 then do; c = cA; B = BA; nm = "Asian";    end;
      else if j = 2 then do; c = cN; B = BN; nm = "NonAsian"; end;
      else do; c = cW; B = BW; nm = "White"; end;
      do t = 23 to 25 by 2;
        if t = 23 then lab = " BMI >=23"; else lab = " BMI >=25";
        q = ci(met(B, t));
        tbl = repeat("1 Performance", 5, 1); outcome = repeat(o, 5, 1);
        grp = repeat(strip(nm) + lab, 5, 1); metric = m5;
        est = met(c, t)`; lo = q[,1]; hi = q[,2];
        append;
      end;
    end;

    /* Table 2: within-Asian, >=23 minus >=25 (paired) */
    q = ci(met(BA, 23) - met(BA, 25));
    tbl = repeat("2 Within-Asian 23 vs 25", 5, 1); outcome = repeat(o, 5, 1);
    grp = repeat("Asian >=23 minus Asian >=25", 5, 1); metric = m5;
    est = (met(cA, 23) - met(cA, 25))`; lo = q[,1]; hi = q[,2];
    append;

    q = ci(p1000(BA));
    tbl = repeat("2 Within-Asian 23 vs 25", 4, 1); outcome = repeat(o, 4, 1);
    grp = repeat("Asian: cut-off 25 -> 23", 4, 1); metric = m4;
    est = p1000(cA)`; lo = q[,1]; hi = q[,2];
    append;

    /* Table 3: cross-population (independent) */
    do j = 2 to 3;
      if j = 2 then do; c = cN; B = BN; nm = "NonAsian"; end;
      else do; c = cW; B = BW; nm = "White"; end;
      do t = 23 to 25 by 2;
        if t = 23 then lab = "Asian >=23 minus "; else lab = "Asian >=25 minus ";
        q = ci(met(BA, t) - met(B, 25));
        tbl = repeat("3 Cross-population", 5, 1); outcome = repeat(o, 5, 1);
        grp = repeat(lab + strip(nm) + " >=25", 5, 1); metric = m5;
        est = (met(cA, t) - met(c, 25))`; lo = q[,1]; hi = q[,2];
        append;
      end;
    end;
  end;
  close cls;
quit;

proc sort data=cls; by tbl outcome; run;   /* stable sort keeps row order */

title "Classification performance of BMI cut-offs (95% CI, &nboot multinomial bootstrap draws)";
proc print data=cls noobs;
  by tbl outcome;
  var grp metric est lo hi;
  format est lo hi 8.2;
run;
title;


/*--------------------------------------------------------------------------
  Part 4. AUC of the spline model with DeLong CIs (grouped data)
--------------------------------------------------------------------------*/
data long2;
  set long;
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

proc sort data=long2; by outcome pop; run;

/* events/trials on grouped data gives the same MLE as record-level */
proc logistic data=long2 noprint;
  by outcome pop;
  model events/n = s1-s4;
  output out=pred p=phat;
run;

proc sql;
  create table rocg as
  select outcome, pop, phat, sum(events) as a, sum(n-events) as b
  from pred
  group by outcome, pop, phat
  order by outcome, pop, phat;
quit;

proc iml;
  use rocg;
    read all var {outcome} into oc;
    read all var {pop}     into pp;
    read all var {a b}     into AB;
  close rocg;

  /* DeLong AUC and SE from counts sorted by ascending predicted risk */
  start delong(a, b, auc, se);
    Na = sum(a); Nb = sum(b);
    v10 = (cusum(b) - b + 0.5#b) / Nb;          /* per case level     */
    v01 = (Na - cusum(a) + 0.5#a) / Na;         /* per non-case level */
    auc = sum(a#v10) / Na;
    s10 = sum(a#(v10-auc)##2) / (Na-1);
    s01 = sum(b#(v01-auc)##2) / (Nb-1);
    se  = sqrt(s10/Na + s01/Nb);
  finish;

  outcome = "xxxxxxxxxxxx";
  grp     = "xxxxxxxxxxxxxxxxxxxxxxxx";
  auc = 0; lo = 0; hi = 0;
  create aucs var {outcome grp auc lo hi};

  z = 1.959964;
  outs = unique(oc);
  pops = {"Asian" "NonAsian" "White"};
  do i = 1 to ncol(outs);
    o = outs[i];
    A = j(1,3,.); S = j(1,3,.);
    do k = 1 to 3;
      r = loc(oc = o & pp = pops[k]);
      run delong(AB[r,1], AB[r,2], a0, s0);
      A[k] = a0; S[k] = s0;
      outcome = o; grp = pops[k];
      auc = a0; lo = a0 - z#s0; hi = a0 + z#s0;
      append;
    end;
    do k = 2 to 3;
      d = A[1] - A[k]; sd = sqrt(S[1]##2 + S[k]##2);
      outcome = o; grp = "Asian minus " + pops[k];
      auc = d; lo = d - z#sd; hi = d + z#sd;
      append;
    end;
  end;
  close aucs;
quit;

title "AUC of BMI (restricted cubic spline, 5 knots) with DeLong 95% CI";
proc print data=aucs noobs;
  by outcome notsorted;
  var grp auc lo hi;
  format auc lo hi 7.3;
run;
title;

/* exports for Table 4, Figure 3 and the AUC table */
proc export data=cells outfile="&outdir/classification_cells.csv" dbms=csv replace; run;
proc export data=cls outfile="&outdir/classification.csv" dbms=csv replace; run;
proc export data=aucs outfile="&outdir/auc.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
