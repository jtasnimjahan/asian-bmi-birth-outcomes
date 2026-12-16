/******************************************************************************
*** 09_gdm_matched_sensitivity.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Gestational diabetes only. Classification performance of every
***           Asian BMI cut-off from 18.0 to 26.0 (step 0.1), compared with
***           the non-Asian cut-off of 25. Finds
***             (1) the sensitivity-matched cut-off: the Asian cut-off whose
***                 sensitivity is closest (smallest absolute difference) to
***                 the non-Asian sensitivity at 25, and the share flagged;
***             (2) the proportion-matched cut-off: the Asian cut-off whose
***                 share flagged is closest to the non-Asian share flagged
***                 at 25, and the sensitivity there;
***           with 95% CIs from 2,000 multinomial bootstrap draws.
***           Matches are approximate, within cut-offs 18.0-26.0 (0.1 steps).
***           Ties go to the lower cut-off.
*** Input   : ana.analytic_sga (from 01). gdm is already missing for
***           mothers with pre-existing diabetes, as in the main analysis.
*** Produces: gdm_cutoff_grid.csv, gdm_matched_cutoffs.csv,
***           09_gdm_matched_sensitivity.log
*** Software: SAS 9.4M5 or later (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";

proc printto log="&outdir/09_gdm_matched_sensitivity.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

%let nboot = 2000;
%let seed  = 20261216;


/*--------------------------------------------------------------------------
  Part 1. GDM cases and non-cases by population and 0.1 BMI unit
--------------------------------------------------------------------------*/
data v / view=v;
  set ana.analytic_sga(keep=asian bmi gdm);
  where gdm in (0, 1);
  length pop $8;
  pop   = ifc(asian = 1, 'Asian', 'NonAsian');
  bmi10 = round(bmi*10);
run;

proc sql;
  create table bins as
  select pop, bmi10,
         sum(gdm = 1) as a,          /* cases     */
         sum(gdm = 0) as d           /* non-cases */
  from v
  group by pop, bmi10
  order by pop, bmi10;
quit;

title "Check: records by population (Asian GDM about 13.9%)";
proc sql;
  select pop, sum(a) as cases format=comma12., sum(a+d) as n format=comma12.,
         100*sum(a)/sum(a+d) as pct format=6.2
  from bins group by pop;
quit;
title;


/*--------------------------------------------------------------------------
  Part 2. Grid, reference, matched cut-offs and bootstrap
--------------------------------------------------------------------------*/
proc iml;
  /* note: IML names are case-insensitive, so every matrix name below is unique */
  call randseed(&seed);
  R = &nboot;

  use bins where(pop = "Asian");    read all var {bmi10 a d} into XA; close bins;
  use bins where(pop = "NonAsian"); read all var {bmi10 a d} into XN; close bins;

  grid = do(180, 260, 1)`;                 /* cut-offs x 10: 18.0 to 26.0 */
  G    = nrow(grid);
  nb   = nrow(XA);

  /* M[i,g] = 1 if Asian bin i is flagged at cut-off g (BMI >= cut-off) */
  M = (repeat(XA[,1], 1, G) >= repeat(grid`, nb, 1));

  /* metrics (%) for one row of case counts A and non-case counts D by bin;
     returns 5 x G: sensitivity, specificity, PPV, NPV, flagged */
  start grid_met(A, D, M);
    TP = A*M;  FP = D*M;
    nA = sum(A); nD = sum(D);
    FN = nA - TP;  TN = nD - FP;
    return( 100 # ( TP/nA // TN/nD // TP/(TP+FP) // TN/(TN+FN) // (TP+FP)/(nA+nD) ) );
  finish;

  /* grid column whose value is closest to ref (first column on ties) */
  start closest(x, ref);
    dist = abs(x - ref);
    k = loc(dist = min(dist));
    return(k[1]);
  finish;

  /* 2.5th and 97.5th percentiles of each column, ignoring missing;
     returns ncol(X) x 2 */
  start ci(X);
    out = j(ncol(X), 2, .);
    do c = 1 to ncol(X);
      ok = loc(X[,c] ^= .);
      if ncol(ok) >= 2 then do;
        v = X[ok, c];
        call qntl(q, v, {0.025, 0.975});
        out[c,] = q`;
      end;
    end;
    return(out);
  finish;

  /* ---- point estimates ---- */
  P = grid_met(XA[,2]`, XA[,3]`, M);
  sens = P[1,]; spec = P[2,]; ppv = P[3,]; npv = P[4,]; flg = P[5,];

  f25 = (XN[,1] >= 250);
  tpN = sum(XN[,2] # f25); fnN = sum(XN[,2]) - tpN;
  fpN = sum(XN[,3] # f25); tnN = sum(XN[,3]) - fpN;
  refSens = 100 # tpN / (tpN + fnN);
  refSpec = 100 # tnN / (tnN + fpN);
  refPPV  = 100 # tpN / (tpN + fpN);
  refNPV  = 100 # tnN / (tnN + fnN);
  refFlg  = 100 # (tpN + fpN) / (tpN + fnN + fpN + tnN);

  kS = closest(sens, refSens);           /* sensitivity-matched */
  kF = closest(flg,  refFlg);            /* proportion-matched  */

  /* ---- bootstrap: Asian bins x case status; non-Asian 2x2 at 25 ---- */
  pA = (XA[,2] // XA[,3])`;              /* 1 x 2nb: cases then non-cases */
  idx = loc(pA > 0);                     /* draw only over non-empty cells */
  BA  = j(R, ncol(pA), 0);
  prA = shape(pA[idx], 1) / sum(pA);     /* must be a row vector */
  BA[, idx] = randmultinomial(R, sum(pA), prA);
  cN = tpN || fnN || fpN || tnN;
  BN = randmultinomial(R, sum(cN), cN / sum(cN));
  print "Bootstrap matrices (rows, columns):" (nrow(BA)) (ncol(BA)) (nrow(BN)) (ncol(BN));
  /* every draw must keep the original totals; stop if not */
  chkA = min(BA[,+]) || max(BA[,+]) || sum(pA);
  chkN = min(BN[,+]) || max(BN[,+]) || sum(cN);
  print "Draw totals (min, max, expected) Asian:" chkA, "Non-Asian:" chkN;
  if any(BA[,+] ^= sum(pA)) | any(BN[,+] ^= sum(cN)) then do;
    print "ERROR: bootstrap draws failed; see log";
    abort;
  end;

  bsens = j(R, G, .);                    /* Asian sensitivity by cut-off */
  bRefS = j(R, 1, .);  bRefF = j(R, 1, .);
  eqS   = j(R, 3, .);                    /* cut-off, flagged, sensitivity */
  eqF   = j(R, 3, .);
  do ib = 1 to R;
    Pr = grid_met(BA[ib, 1:nb], BA[ib, (nb+1):(2*nb)], M);
    bsens[ib,] = Pr[1,];
    n = BN[ib,];
    bRefS[ib] = 100 # n[1] / (n[1] + n[2]);
    bRefF[ib] = 100 # (n[1] + n[3]) / sum(n);
    k = closest(Pr[1,], bRefS[ib]);
    if k ^= . then eqS[ib,] = (grid[k]/10) || Pr[5,k] || Pr[1,k];
    k = closest(Pr[5,], bRefF[ib]);
    if k ^= . then eqF[ib,] = (grid[k]/10) || Pr[5,k] || Pr[1,k];
  end;

  /* ---- grid output ---- */
  cutoff = grid / 10;
  sens = sens`; spec = spec`; ppv = ppv`; npv = npv`; flagged = flg`;
  gq = ci(bsens); sens_lo = gq[,1]; sens_hi = gq[,2];
  create grid var {cutoff sens sens_lo sens_hi spec ppv npv flagged};
  append;
  close grid;

  /* ---- summary output ---- */
  summary  = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  estimate = 0; lo = 0; hi = 0;
  create matched var {summary estimate lo hi};

  q = ci(bRefS); summary = "Non-Asian >=25: sensitivity (%)";   estimate = refSens; lo = q[1,1]; hi = q[1,2]; append;
  q = ci(bRefF); summary = "Non-Asian >=25: flagged (%)";       estimate = refFlg;  lo = q[1,1]; hi = q[1,2]; append;
  summary = "Non-Asian >=25: specificity (%)"; estimate = refSpec; lo = .; hi = .; append;
  summary = "Non-Asian >=25: PPV (%)";         estimate = refPPV;  lo = .; hi = .; append;
  summary = "Non-Asian >=25: NPV (%)";         estimate = refNPV;  lo = .; hi = .; append;

  if kS ^= . then do;
    q = ci(eqS);
    summary = "Sensitivity-matched: Asian cut-off";            estimate = grid[kS]/10; lo = q[1,1]; hi = q[1,2]; append;
    summary = "Sensitivity-matched: Asian flagged (%)";        estimate = flg[kS];     lo = q[2,1]; hi = q[2,2]; append;
    summary = "Sensitivity-matched: Asian sensitivity (%)";    estimate = sens[kS];    lo = q[3,1]; hi = q[3,2]; append;
    summary = "Sensitivity-matched: difference from target (points)"; estimate = sens[kS] - refSens; lo = .; hi = .; append;
  end;
  if kF ^= . then do;
    q = ci(eqF);
    summary = "Proportion-matched: Asian cut-off";               estimate = grid[kF]/10; lo = q[1,1]; hi = q[1,2]; append;
    summary = "Proportion-matched: Asian flagged (%)";           estimate = flg[kF];     lo = q[2,1]; hi = q[2,2]; append;
    summary = "Proportion-matched: Asian sensitivity (%)";       estimate = sens[kF];    lo = q[3,1]; hi = q[3,2]; append;
    summary = "Proportion-matched: difference from target (points)"; estimate = flg[kF] - refFlg; lo = .; hi = .; append;
  end;
  close matched;

  nmissS = sum(eqS[,1] = .); nmissF = sum(eqF[,1] = .);
  print "Bootstrap draws with no matched cut-off (should be 0 0):" nmissS nmissF;
quit;


/*--------------------------------------------------------------------------
  Part 3. Checks and output
--------------------------------------------------------------------------*/
title "Check: Asian at 23 should be sensitivity 66.97, flagged 52.51; at 25, 49.2 and 34.6";
proc print data=grid noobs;
  where round(cutoff, 0.1) in (23, 25);
  format sens--flagged 8.2;
run;

title "Matched cut-offs (95% CI, &nboot multinomial bootstrap draws)";
title2 "Check: non-Asian >=25 sensitivity 78.21, flagged 57.25";
proc print data=matched noobs; format estimate lo hi 8.2; run;
title;

proc export data=grid    outfile="&outdir/gdm_cutoff_grid.csv"     dbms=csv replace; run;
proc export data=matched outfile="&outdir/gdm_matched_cutoffs.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
