// PEx Easy's own code, not WARDEN's: SIGPIPE ignored while simulations run
// on several cores (.pex_des_call() in R/pex_des_f.R). On a Mac a failed
// write to a worker raises SIGPIPE for the whole R process, and once R has
// caught its own error for one on its thread, the next goes to another
// thread, where R's handler crashes R. Ignored, the write fails with an
// error that future handles. Windows has no SIGPIPE.
#include <Rcpp.h>
#ifndef _WIN32
#include <signal.h>
#include <string.h>

static struct sigaction kept_action;
static bool kept = false;
#endif

// Has SIGPIPE ignored, keeping the action it had (`ignore` TRUE), or puts
// that action back (FALSE). Calls are not nested. Neither function touches
// R's random numbers (rng = false), so a session without a seed gets none.
// [[Rcpp::export(rng = false)]]
void pex_ignore_sigpipe_cpp(bool ignore) {
#ifdef _WIN32
  (void) ignore;
#else
  if (ignore && !kept) {
    struct sigaction ignored;
    memset(&ignored, 0, sizeof ignored);
    ignored.sa_handler = SIG_IGN;
    sigemptyset(&ignored.sa_mask);
    kept = sigaction(SIGPIPE, &ignored, &kept_action) == 0;
  } else if (!ignore && kept) {
    sigaction(SIGPIPE, &kept_action, NULL);
    kept = false;
  }
#endif
}

// Whether SIGPIPE is ignored now (never on Windows).
// [[Rcpp::export(rng = false)]]
bool pex_sigpipe_ignored_cpp() {
#ifdef _WIN32
  return false;
#else
  struct sigaction now;
  return sigaction(SIGPIPE, NULL, &now) == 0 && now.sa_handler == SIG_IGN;
#endif
}
