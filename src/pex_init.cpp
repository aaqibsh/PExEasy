// PExEasy's own code, not WARDEN's: when the package's library is loaded,
// its routines are found only by the symbols registered for them, which is
// how the R functions Rcpp writes call them (R-devel's R CMD check asks for
// this).
#include <Rcpp.h>
#include <R_ext/Rdynload.h>

// [[Rcpp::init]]
void pex_force_symbols(DllInfo *dll) {
  R_forceSymbols(dll, TRUE);
}
