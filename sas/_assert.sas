/******************************************************************************
*** _assert.sas : hard validation checks, included by the scripts that need it.
*** %assert(cond, msg) evaluates a numeric condition (macro variables allowed).
*** If it is false, it writes "ERROR: VALIDATION FAILED: msg" and stops the
*** whole submitted run (ABORT CANCEL), so no later script runs on bad data.
*** Every check that passes writes "NOTE: VALIDATION PASSED: msg".
******************************************************************************/
%macro assert(cond, msg);
  %local _ok;
  data _null_;
    _ok = (&cond);
    call symputx('_ok', _ok);
  run;
  %if &_ok = 1 %then %put NOTE: VALIDATION PASSED: &msg;
  %else %do;
    %put ERROR: VALIDATION FAILED: &msg;
    proc printto; run;
    %put ERROR: VALIDATION FAILED: &msg;
    %abort cancel;
  %end;
%mend assert;
