/******************************************************************************
*** 03_risk_matched_bmi.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Risk-matched BMI: the Asian BMI at which unadjusted Asian risk
***           (restricted cubic spline, 5 knots) first reaches the
***           comparator's risk at BMI 25 and 30. 95% CIs from 1,000
***           parametric simulations of both curves; search limited to the
***           Asian 1st-99th BMI percentiles (no extrapolation); number of
***           crossings reported.
*** Produces: Table 3 (risk-matched BMI)
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Set this path before running: folder for SAS datasets (from 01) */
libname ana "/path/to/your/data";

/*--------------------------------------------------------------------------
  1. Knots (5, 27.5, 50, 72.5, 95th percentiles of BMI, all records) and
     search range (1st-99th percentile of Asian BMI)
--------------------------------------------------------------------------*/
proc univariate data=ana.analytic_sga noprint;
  var bmi;
  output out=_k pctlpts=5 27.5 50 72.5 95 pctlpre=k;
run;
data _null_;
  set _k;
  call symputx('k1',k5); call symputx('k2',k27_5); call symputx('k3',k50);
  call symputx('k4',k72_5); call symputx('k5',k95);
run;
proc univariate data=ana.analytic_sga noprint;
  where asian = 1;
  var bmi;
  output out=_r pctlpts=1 99 pctlpre=r;
run;
data _null_;
  set _r;
  call symputx('lo', round(r1,0.1)); call symputx('hi', round(r99,0.1));
run;
%put NOTE: knots &k1 &k2 &k3 &k4 &k5 / Asian BMI range &lo to &hi;

/* Restricted cubic spline basis (Harrell), same code for data and grid */
%macro rcs(x);
  s1 = &x;
  array _k{5} _temporary_ (&k1 &k2 &k3 &k4 &k5);
  array _s{2:4} s2-s4;
  do _j = 1 to 3;
    _s{_j+1} = ( max(&x-_k{_j},0)**3
               - max(&x-_k{4},0)**3 * (_k{5}-_k{_j}) / (_k{5}-_k{4})
               + max(&x-_k{5},0)**3 * (_k{4}-_k{_j}) / (_k{5}-_k{4}) )
               / (_k{5}-_k{1})**2;
  end;
  drop _j;
%mend rcs;

data rq / view=rq;
  set ana.analytic_sga(keep=asian raceeth bmi gdm htn_disorder ptb primary_cs);
  %rcs(bmi);
run;

data grid;
  do b = &lo to &hi by 0.1;
    bmi = round(b, 0.1);
    %rcs(bmi);
    output;
  end;
  drop b;
run;

data refpts;
  do bmi = 25, 30;
    %rcs(bmi);
    output;
  end;
run;

/*--------------------------------------------------------------------------
  2. Fit unadjusted spline models and simulate the crossing point
--------------------------------------------------------------------------*/
%macro fit(outcome=, where=, tag=);
  proc logistic data=rq outest=est_&tag covout noprint;
    where &where;
    model &outcome(event='1') = s1-s4;
  run;
%mend fit;

%macro req(outcome=, comp=, compwhere=);
  %fit(outcome=&outcome, where=asian=1,      tag=a);
  %fit(outcome=&outcome, where=&compwhere,   tag=c);

  proc iml;
    use est_a; read all var {Intercept s1 s2 s3 s4} where(_TYPE_='PARMS') into ba;
               read all var {Intercept s1 s2 s3 s4} where(_TYPE_='COV')   into Va; close est_a;
    use est_c; read all var {Intercept s1 s2 s3 s4} where(_TYPE_='PARMS') into bc;
               read all var {Intercept s1 s2 s3 s4} where(_TYPE_='COV')   into Vc; close est_c;
    use grid;   read all var {s1 s2 s3 s4} into G; read all var {bmi} into bmi; close grid;
    use refpts; read all var {s1 s2 s3 s4} into R; read all var {bmi} into rb;  close refpts;
    X  = j(nrow(G),1,1) || G;
    XR = j(nrow(R),1,1) || R;

    start firstcross(pa, r, bmi);
      d = pa - r;
      idx = loc(d >= 0);
      if ncol(idx) = 0 then return(.);
      return(bmi[idx[1]]);
    finish;
    start ncross(pa, r);
      s = sign(pa - r);
      return( sum(abs(dif(s)) > 0) );
    finish;

    call randseed(20261215);
    nsim = 1000;
    Da = randnormal(nsim, ba, Va);
    Dc = randnormal(nsim, bc, Vc);

    out = j(2, 7, .);
    do k = 1 to 2;
      /* point estimate */
      pa  = logistic(X * ba`);
      ref = logistic(XR[k,] * bc`);
      est = firstcross(pa, ref, bmi);
      nc  = ncross(pa, ref);
      /* simulation */
      sim = j(nsim, 1, .);
      do i = 1 to nsim;
        pai  = logistic(X * Da[i,]`);
        refi = logistic(XR[k,] * Dc[i,]`);
        sim[i] = firstcross(pai, refi, bmi);
      end;
      nomiss = sim[loc(sim ^= .)];
      pct_none = 100 * (nsim - nrow(nomiss)) / nsim;
      if nrow(nomiss) > 0 then do;
        call qntl(q, nomiss, {0.025 0.975});
        out[k,] = rb[k] || 100*ref || est || q[1] || q[2] || nc || pct_none;
      end;
      else out[k,] = rb[k] || 100*ref || est || . || . || nc || pct_none;
    end;

    cn = {"ref_bmi" "ref_risk_pct" "eq_bmi" "eq_lo" "eq_hi" "n_crossings" "pct_sims_no_cross"};
    create _eq from out[colname=cn]; append from out; close _eq;
  quit;

  data _eq; length outcome $12 comparator $8; set _eq;
    outcome = "&outcome"; comparator = "&comp"; run;
  proc append base=eq_all data=_eq force; run;
%mend req;

proc datasets lib=work nolist; delete eq_all; quit;

%req(outcome=gdm,          comp=NonAsian, compwhere=asian=0);
%req(outcome=htn_disorder, comp=NonAsian, compwhere=asian=0);
%req(outcome=ptb,          comp=NonAsian, compwhere=asian=0);
%req(outcome=primary_cs,   comp=NonAsian, compwhere=asian=0);
%req(outcome=gdm,          comp=White,    compwhere=raceeth='NHWhite');
%req(outcome=htn_disorder, comp=White,    compwhere=raceeth='NHWhite');
%req(outcome=ptb,          comp=White,    compwhere=raceeth='NHWhite');
%req(outcome=primary_cs,   comp=White,    compwhere=raceeth='NHWhite');

title "Risk-matched BMI: Asian BMI with the comparator's risk at BMI 25 and 30";
title2 "95% CI from 1,000 simulations of both curves; search limited to Asian BMI &lo to &hi";
proc print data=eq_all noobs;
  var outcome comparator ref_bmi ref_risk_pct eq_bmi eq_lo eq_hi n_crossings pct_sims_no_cross;
  format ref_risk_pct 6.2 eq_bmi eq_lo eq_hi 5.1 pct_sims_no_cross 5.1;
run;
