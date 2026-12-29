// Changed for PExEasy (December 2026, see inst/COPYRIGHTS): qcond_gompertz()
// takes a shape of 0 (the exponential distribution) and gives Inf, not NaN,
// to the share that never has the event when the shape is below 0 (D114);
// qtimecov() takes the time left from each step's own time, ends its last
// step at max_time, takes steps of start_time plus whole multiples of dt and
// checks its arguments and the values of a and b, and its Gompertz curve
// takes a rate of 0 (D115); it computes with the log of the survival, so that
// its normal, lognormal and gamma curves give times far into their tails
// (D171).
// [[Rcpp::depends(Rcpp)]]
#include <Rcpp.h>
#include <algorithm>
#include <cmath>

using namespace Rcpp;

// Helper to recycle scalar values
inline NumericVector recycle_or_check(NumericVector x, int n) {
  if (x.size() == 1) return rep(x[0], n);
  if (x.size() != n) stop("Input vectors must have length 1 or equal to 'rnd'");
  return x;
}

//' Conditional quantile function for exponential distribution 
//'
//' @param rnd Vector of quantiles
//' @param rate The rate parameter
//' 
//' Note taht the conditional quantile for an exponential is independent of time due to constant hazard
//'
//' @return Estimate(s) from the conditional exponential distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_exp(rnd = 0.5,rate = 3)
// [[Rcpp::export]]
NumericVector qcond_exp(NumericVector rnd, NumericVector rate) {
  int n = rnd.size();
  NumericVector rate_ = recycle_or_check(rate, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      out[i] = -std::log1p(-rnd[i]) / rate_[i];
    }
  }
  return out;
}

//' Conditional quantile function for weibull distribution 
//'
//' @param rnd Vector of quantiles
//' @param shape The shape parameter as in R stats package weibull
//' @param scale The scale parameter as in R stats package weibull
//' @param lower_bound The lower bound to be used (current time)
//'
//' @return Estimate(s) from the conditional weibull distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_weibull(rnd = 0.5,shape = 3,scale = 66.66,lower_bound = 50)
// [[Rcpp::export]]
NumericVector qcond_weibull(NumericVector rnd, NumericVector shape, NumericVector scale, NumericVector lower_bound = NumericVector::create(0.0)) {
  int n = rnd.size();
  NumericVector shape_ = recycle_or_check(shape, n);
  NumericVector scale_ = recycle_or_check(scale, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      out[i] = std::pow(std::pow(lb_[i] / scale_[i], shape_[i]) - std::log1p(-rnd[i]), 1.0 / shape_[i]) * scale_[i] - lb_[i];
    }
  }
  return out;
}

//' Conditional quantile function for WeibullPH (flexsurv)
//'
//' @param rnd Vector of quantiles (between 0 and 1)
//' @param shape Shape parameter of WeibullPH
//' @param scale Scale (rate) parameter of WeibullPH (i.e., as in hazard = scale * t^(shape - 1))
//' @param lower_bound Lower bound (current time)
//'
//' @return Estimate(s) from the conditional weibullPH distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_weibullPH(rnd = 0.5, shape = 2, scale = 0.01, lower_bound = 5)
// [[Rcpp::export]]
NumericVector qcond_weibullPH(NumericVector rnd, NumericVector shape, NumericVector scale, NumericVector lower_bound = NumericVector::create(0.0)) {
  int n = rnd.size();
  NumericVector shape_ = recycle_or_check(shape, n);
  NumericVector scale_ = recycle_or_check(scale, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      double base = std::pow(lb_[i], shape_[i]) - std::log1p(-rnd[i]) / scale_[i];
      out[i] = base < 0 ? NA_REAL : std::pow(base, 1.0 / shape_[i]) - lb_[i];
    }
  }
  return out;
}

//' Conditional quantile function for loglogistic distribution 
//'
//' @param rnd Vector of quantiles
//' @param shape The shape parameter
//' @param scale The scale parameter
//' @param lower_bound The lower bound to be used (current time)
//'
//' @return Estimate(s) from the conditional loglogistic distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_llogis(rnd = 0.5,shape = 1,scale = 1,lower_bound = 1)
// [[Rcpp::export]]
NumericVector qcond_llogis(NumericVector rnd, NumericVector shape, NumericVector scale, NumericVector lower_bound = NumericVector::create(0.0)) {
  int n = rnd.size();
  NumericVector shape_ = recycle_or_check(shape, n);
  NumericVector scale_ = recycle_or_check(scale, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      out[i] = scale_[i] * std::pow((1 / (1 - rnd[i])) * (rnd[i] + std::pow(lb_[i] / scale_[i], shape_[i])), 1.0 / shape_[i]) - lb_[i];
    }
  }
  return out;
}

//' Quantile function for conditional Gompertz distribution (lower bound only)
//'
//' @param rnd Vector of quantiles
//' @param shape The shape parameter of the Gompertz distribution, defined as in the coef() output on a flexsurvreg object
//' @param rate The rate parameter of the Gompertz distribution, defined as in the coef() output on a flexsurvreg object
//' @param lower_bound The lower bound of the conditional distribution
//'
//' @return Estimate(s) from the conditional Gompertz distribution based on given parameters.
//'   A shape below 0 gives Inf to the share that never has the event, and a
//'   shape of 0 is the exponential distribution (changed for PExEasy: WARDEN
//'   gives NaN).
//'
//' @export
//'
//' @examples
//' qcond_gompertz(rnd=0.5,shape=0.05,rate=0.01,lower_bound = 50)
// [[Rcpp::export]]
NumericVector qcond_gompertz(NumericVector rnd, NumericVector shape, NumericVector rate, NumericVector lower_bound = NumericVector::create(0.0)) {
  int n = rnd.size();
  NumericVector shape_ = recycle_or_check(shape, n);
  NumericVector rate_ = recycle_or_check(rate, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else if (shape_[i] == 0.0) {
      // PExEasy (D114): the exponential distribution, where WARDEN's 0/0 gives NaN.
      out[i] = -std::log1p(-rnd[i]) / rate_[i];
    } else {
      // PExEasy (D114): below -1, the quantile is past the share that ever has
      // the event (a shape below 0), and log1p(-1) gives it Inf in place of NaN.
      const double x = -((shape_[i] / rate_[i]) * std::log1p(-rnd[i]) /
                         (std::expm1(shape_[i] * lb_[i]) + 1));
      out[i] = (1.0 / shape_[i]) * std::log1p(std::max(x, -1.0));
    }
  }
  return out;
}

//' Conditional quantile function for lognormal distribution 
//'
//' @param rnd Vector of quantiles
//' @param meanlog The meanlog parameter
//' @param sdlog The sdlog parameter
//' @param lower_bound The lower bound to be used (current time)
//' @param s_obs is the survival observed up to lower_bound time,
//'  normally defined from time 0 as 1 - plnorm(q = lower_bound, meanlog, sdlog) but may be different if parametrisation has changed previously
//'
//' @importFrom stats qnorm
//'
//' @return Estimate(s) from the conditional lognormal distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_lnorm(rnd = 0.5, meanlog = 1,sdlog = 1,lower_bound = 1, s_obs=0.8)
// [[Rcpp::export]]
NumericVector qcond_lnorm(NumericVector rnd, NumericVector meanlog, NumericVector sdlog, NumericVector lower_bound, NumericVector s_obs) {
  int n = rnd.size();
  NumericVector meanlog_ = recycle_or_check(meanlog, n);
  NumericVector sdlog_ = recycle_or_check(sdlog, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector s_obs_ = recycle_or_check(s_obs, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      out[i] = std::expm1(meanlog_[i] + sdlog_[i] * R::qnorm(1 - s_obs_[i] * (1 - rnd[i]), 0.0, 1.0, 1, 0)) + 1 - lb_[i];
    }
  }
  return out;
}

//' Conditional quantile function for normal distribution 
//'
//' @param rnd Vector of quantiles
//' @param mean The mean parameter
//' @param sd The sd parameter
//' @param lower_bound The lower bound to be used (current time)
//' @param s_obs is the survival observed up to lower_bound time,
//'  normally defined from time 0 as 1 - pnorm(q = lower_bound, mean, sd) but may be different if parametrisation has changed previously
//'
//' @importFrom stats qnorm
//'
//' @return Estimate(s) from the conditional normal distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_norm(rnd = 0.5, mean = 1,sd = 1,lower_bound = 1, s_obs=0.8)
// [[Rcpp::export]]
NumericVector qcond_norm(NumericVector rnd, NumericVector mean, NumericVector sd, NumericVector lower_bound, NumericVector s_obs) {
  int n = rnd.size();
  NumericVector mean_ = recycle_or_check(mean, n);
  NumericVector sd_ = recycle_or_check(sd, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector s_obs_ = recycle_or_check(s_obs, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      out[i] = R::qnorm(1 - s_obs_[i] * (1 - rnd[i]), mean_[i], sd_[i], 1, 0) - lb_[i];
    }
  }
  return out;
}

//' Conditional quantile function for gamma distribution 
//'
//' @param rnd Vector of quantiles
//' @param rate The rate parameter
//' @param shape The shape parameter
//' @param lower_bound The lower bound to be used (current time)
//' @param s_obs is the survival observed up to lower_bound time,
//'  normally defined from time 0 as 1 - pgamma(q = lower_bound, rate, shape) but may be different if parametrisation has changed previously
//'
//' @importFrom stats qgamma
//'
//' @return Estimate(s) from the conditional gamma distribution based on given parameters
//'
//' @export
//'
//' @examples
//' qcond_gamma(rnd = 0.5, shape = 1.06178, rate = 0.01108,lower_bound = 1, s_obs=0.8)
// [[Rcpp::export]]
NumericVector qcond_gamma(NumericVector rnd, NumericVector shape, NumericVector rate, NumericVector lower_bound, NumericVector s_obs) {
  int n = rnd.size();
  NumericVector shape_ = recycle_or_check(shape, n);
  NumericVector rate_ = recycle_or_check(rate, n);
  NumericVector lb_ = recycle_or_check(lower_bound, n);
  NumericVector s_obs_ = recycle_or_check(s_obs, n);
  NumericVector out(n);
  for (int i = 0; i < n; ++i) {
    if (rnd[i] < 0.0 || rnd[i] > 1.0) {
      out[i] = NA_REAL;
    } else {
      out[i] = R::qgamma(1 - s_obs_[i] * (1 - rnd[i]), shape_[i], 1.0 / rate_[i], 1, 0) - lb_[i];
    }
  }
  return out;
}


// --- Log survival functions of qtimecov() --- //
// Changed for PExEasy (D171): the log of the survival, log S(t), which stays
// exact far into a curve's tail, where the survival itself rounds to 0 and
// its complement to 1 (WARDEN's functions gave the survival).

// Exponential: R::pexp takes the scale, 1 / rate
static double lsf_exp(double time, double rate) {
  return R::pexp(time, 1 / rate, /*lower.tail=*/false, /*log.p=*/true);
}

// Gamma: R::pgamma takes the scale, 1 / rate
static double lsf_gamma(double time, double shape, double rate) {
  return R::pgamma(time, shape, 1.0 / rate, /*lower.tail=*/false, /*log.p=*/true);
}

static double lsf_lnorm(double time, double meanlog, double sdlog) {
  return R::plnorm(time, meanlog, sdlog, /*lower.tail=*/false, /*log.p=*/true);
}

static double lsf_norm(double time, double mean, double sd) {
  return R::pnorm(time, mean, sd, /*lower.tail=*/false, /*log.p=*/true);
}

static double lsf_weibull(double time, double shape, double scale) {
  return R::pweibull(time, shape, scale, /*lower.tail=*/false, /*log.p=*/true);
}

// Weibull proportional hazards (flexsurv): log S(t) = -scale * t^shape; a
// scale of 0 has no hazard (0 times an overflowed power would be NaN)
static double lsf_weibullPH(double time, double shape, double scale) {
  if (time < 0 || scale == 0) return 0.0;
  return -scale * std::pow(time, shape);
}

// Loglogistic (flexsurv): log S(t) = -log(1 + (t / scale)^shape)
static double lsf_llogis(double time, double shape, double scale) {
  if (time < 0) return 0.0;
  return -std::log1p(std::pow(time / scale, shape));
}

// Helper functions from flexsurv
inline double exprel(const double x) {
  if (x != 0) {
    return expm1(x) / x;
  } else {
    return 1;
  }
}

inline double safe_coeff(const double q, const double shape, const double rate) {
  if (!std::isinf(q)) {
    const double scale_q = shape * q;
    return -rate * q * exprel(scale_q);
  } else {
    if (shape < 0) {
      return rate / shape;
    } else {
      return R_NegInf;
    }
  }
}

// Gompertz (flexsurv): log S(t) = -(rate / shape) * (exp(shape * t) - 1),
// -rate * t for a shape of 0; a rate of 0 has no hazard (0 times an
// overflowed coefficient would be NaN). qtimecov() checks that the rate is
// 0 or more.
static double lsf_gompertz(double time, double shape, double rate) {
  if (time < 0 || rate == 0) return 0.0;
  return shape != 0 ? safe_coeff(time, shape, rate) : -rate * time;
}

NumericVector luck_adj(NumericVector prevsurv,
                            NumericVector cursurv,
                            NumericVector luck,
                            bool condq);

// --- Scalar helpers for qtimecov tight loop (no NumericVector allocation) ---

static inline double luck_adj_scalar(double prevsurv, double cursurv, double luck) {
  double adj = (prevsurv != 0.0) ? 1.0 - ((1.0 - luck) * (prevsurv / cursurv)) : luck;
  return std::min(std::max(adj, 1e-9), 0.999999999);
}

// Scalar qcond functions with uniform signature (luck, a, b, t, lsp), lsp the
// log of the survival at t. Those of the normal, lognormal and gamma curves
// take the upper tail as its log (changed for PExEasy, D171: WARDEN's lower
// tail, 1 - sp * (1 - luck), rounded to 1, no event, past about 8 standard
// deviations).
static inline double qcond_exp_s(double luck, double a, double /*b*/, double /*t*/, double /*sp*/) {
  return -std::log1p(-luck) / a;
}
static inline double qcond_weibull_s(double luck, double a, double b, double t, double /*sp*/) {
  return std::pow(std::pow(t / b, a) - std::log1p(-luck), 1.0 / a) * b - t;
}
static inline double qcond_weibullPH_s(double luck, double a, double b, double t, double /*sp*/) {
  double base = std::pow(t, a) - std::log1p(-luck) / b;
  return (base < 0) ? NA_REAL : std::pow(base, 1.0 / a) - t;
}
static inline double qcond_llogis_s(double luck, double a, double b, double t, double /*sp*/) {
  return b * std::pow((1.0 / (1.0 - luck)) * (luck + std::pow(t / b, a)), 1.0 / a) - t;
}
static inline double qcond_gompertz_s(double luck, double a, double b, double t, double /*sp*/) {
  // A rate of 0: no event (changed for PExEasy: a / b overflowed to NaN)
  if (b == 0.0) return R_PosInf;
  // A shape of 0 is the exponential distribution, and with a shape below 0 the
  // share that never has the event gets Inf, as in qcond_gompertz() (changed
  // for PExEasy, which refused such shapes before)
  if (a == 0.0) return -std::log1p(-luck) / b;
  const double x = -((a / b) * std::log1p(-luck) / (std::expm1(a * t) + 1));
  return (1.0 / a) * std::log1p(std::max(x, -1.0));
}
static inline double qcond_lnorm_s(double luck, double a, double b, double t, double lsp) {
  return R::qlnorm(lsp + std::log1p(-luck), a, b, /*lower.tail=*/0, /*log.p=*/1) - t;
}
static inline double qcond_norm_s(double luck, double a, double b, double t, double lsp) {
  return R::qnorm(lsp + std::log1p(-luck), a, b, /*lower.tail=*/0, /*log.p=*/1) - t;
}
static inline double qcond_gamma_s(double luck, double a, double b, double t, double lsp) {
  return R::qgamma(lsp + std::log1p(-luck), a, 1.0 / b, /*lower.tail=*/0, /*log.p=*/1) - t;
}

// The text of a number in qtimecov()'s messages, as R writes it (added for
// PExEasy, D115)
static std::string qtimecov_text(double v) {
  if (R_IsNA(v)) return "NA";
  if (std::isnan(v)) return "NaN";
  if (std::isinf(v)) return v > 0 ? "Inf" : "-Inf";
  return tfm::format("%g", v);
}

// The value of a_fun or b_fun at a step (added for PExEasy, D115): one number
// (a logical is 0 or 1, as in R), finite and of the range `range`: 0 any, 1
// one of 0 or more, 2 one above 0. Its messages name the parameter, `par` ("a"
// or "b"), what it is for the distribution, `role`, the value and the time
// (D238), so that PExEasy needs no checks of its own at each step.
static double qtimecov_value(SEXP x, const char* par, const char* role, int range,
                             const std::string& dist, double time) {
  const int type = TYPEOF(x);
  const char* kind = range == 0 ? "a finite number" :
    (range == 1 ? "a finite number of 0 or more" : "a finite number above 0");
  if (Rf_length(x) == 1 && type == STRSXP && STRING_ELT(x, 0) != NA_STRING) {
    stop("qtimecov() with \"%s\": %s (%s) must be %s, not the text \"%s\", at time %s.",
         dist, par, role, kind, CHAR(STRING_ELT(x, 0)), qtimecov_text(time));
  }
  if (Rf_length(x) != 1 || Rf_isFactor(x) ||
      (type != REALSXP && type != INTSXP && type != LGLSXP)) {
    stop("qtimecov() with \"%s\": %s (%s) must be one number, not text, a list or several "
         "values, at time %s.", dist, par, role, qtimecov_text(time));
  }
  const double v = Rf_asReal(x);
  if (!std::isfinite(v) || (range == 1 && v < 0) || (range == 2 && v <= 0)) {
    stop("qtimecov() with \"%s\": %s (%s) must be %s, not %s, at time %s.", dist, par, role,
         kind, qtimecov_text(v), qtimecov_text(time));
  }
  return v;
}

// The error of a time left to the event, or a luck, that is not a number, in
// the step from `time` with the values a and b (added for PExEasy, D115)
[[noreturn]] static void qtimecov_nan(double time, double a, double b) {
  stop("qtimecov(): the time left to the event is not a number at time %s (a = %s, b = %s).",
       qtimecov_text(time), qtimecov_text(a), qtimecov_text(b));
}

//' Draw time-to-event with time-dependent covariates and luck adjustment
//'
//' Simulate a time-to-event (TTE) from a parametric distribution with parameters varying over time.
//' User provides parameter functions and distribution name. The function uses internal survival and
//' conditional quantile functions, plus luck adjustment to simulate the event time. See
//' the vignette on avoiding cycles for an example in a model.
//' 
//'
//' @param luck Numeric, 0 or more and below 1. Initial random quantile (luck).
//' @param a_fun Function of time .time returning the first distribution parameter (e.g., rate, shape, meanlog).
//' @param b_fun Function of time .time returning the second distribution parameter
//'   (e.g., scale, sdlog). Needed by every distribution but "exp", which does not call it.
//' @param dist Character string specifying the distribution. Supported: "exp", "gamma", "lnorm", "norm", "weibull", "llogis", "gompertz".
//' @param dt Numeric above 0. Time step increment to update parameters and survival. Default 0.1.
//' @param max_time Numeric, finite and not before `start_time`. Max allowed event time to
//'   prevent infinite loops: a later event comes back as `max_time`, with the luck of
//'   `max_time`. Default 100.
//' @param start_time Numeric, finite and 0 or more. Time to use as a starting point of
//'   reference (e.g., curtime).
//'
//' @return List with simulated time-to-event and final luck value: the luck of the step in which
//'   the event comes, or that of `max_time`.
//' 
//' 
//' @importFrom stats pexp pgamma plnorm pnorm pweibull
//' 
//' @export
//' 
//' @details The objective of this function is to avoid the user to have cycle events
//' with the only scope of updating some variables that depend on time and re-evaluate
//' a TTE. The idea is that this function should only be called at start and when 
//' an event impacts a variable (e.g., stroke event impacting death TTE), in which case
//' it would need to be called again at that point. In that case, the user would need to 
//' call e.g., `a <- qtimecov` with `max_time = curtime` arguments,
//' and then call it again with no max_time, and
//' `luck = a$luck, start_time=a$tte` (so there is no need to add curtime to the resulting time).
//' 
//' It's recommended to play with `dt` argument to balance running time and precision of the estimates.
//' For example, if we know we only update the equation annually (not continuously),
//' then we could just set `dt = 1`, which would make computations faster.
//'
//' The steps end at `start_time` plus whole multiples of `dt`, the last one at
//' `max_time`. In each step, `a` and `b` keep their values at the step's start,
//' so the time is that of the curve whose parameters change at the steps: exact
//' where they change only there.
//'
//' Changed for PExEasy (see inst/COPYRIGHTS): the time left is taken from each
//' step's own time (WARDEN took it from the previous step's, which was right
//' only for "exp"); a later event comes back as `max_time` also within the
//' first step, with the luck of `max_time`, so that two calls chained at
//' `max_time` give the time of one; the steps are `start_time` plus `k * dt`
//' (WARDEN added `dt` step by step, and the sums drifted off whole multiples of
//' it); the arguments are checked, and each value of `a` and `b` must be one
//' finite number of its distribution's range: the means of "lnorm" and "norm"
//' and the shape of "gompertz" any (a shape of 0 is the exponential
//' distribution; below 0, those who never have the event reach `max_time`),
//' the rates of "exp" and "gompertz" and the scale of "weibullPH" 0 or more,
//' the others above 0 (a logical is taken as 0 or 1); a luck of 0 gives
//' `start_time`; and the survival is computed as its log, so that "norm",
//' "lnorm" and "gamma" give times far into their tails (WARDEN's formula gave
//' no event past about 8 standard deviations).
//'
//' @examples
//'
//' param_fun_factory <- function(p0, p1, p2, p3) {
//'   function(.time) p0 + p1*.time + p2*.time^2 + p3*(floor(.time) + 1)
//' }
//' 
//' set.seed(42)
//' 
//' # 1. Exponential Example
//' rate_exp <- param_fun_factory(0.1, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = rate_exp,
//'   dist = "exp"
//' )
//' 
//' 
//' # 2. Gamma Example
//' shape_gamma <- param_fun_factory(2, 0, 0, 0)
//' rate_gamma <- param_fun_factory(0.2, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = shape_gamma,
//'   b_fun = rate_gamma,
//'   dist = "gamma"
//' )
//' 
//' 
//' # 3. Lognormal Example
//' meanlog_lnorm <- param_fun_factory(log(10) - 0.5*0.5^2, 0, 0, 0)
//' sdlog_lnorm <- param_fun_factory(0.5, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = meanlog_lnorm,
//'   b_fun = sdlog_lnorm,
//'   dist = "lnorm"
//' )
//' 
//' 
//' # 4. Normal Example
//' mean_norm <- param_fun_factory(10, 0, 0, 0)
//' sd_norm <- param_fun_factory(2, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = mean_norm,
//'   b_fun = sd_norm,
//'   dist = "norm"
//' )
//' 
//' 
//' # 5. Weibull Example
//' shape_weibull <- param_fun_factory(2, 0, 0, 0)
//' scale_weibull <- param_fun_factory(10, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = shape_weibull,
//'   b_fun = scale_weibull,
//'   dist = "weibull"
//' )
//' 
//' 
//' # 6. Loglogistic Example
//' shape_llogis <- param_fun_factory(2.5, 0, 0, 0)
//' scale_llogis <- param_fun_factory(7.6, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = shape_llogis,
//'   b_fun = scale_llogis,
//'   dist = "llogis"
//' )
//' 
//' 
//' # 7. Gompertz Example
//' shape_gomp <- param_fun_factory(0.01, 0, 0, 0)
//' rate_gomp <- param_fun_factory(0.091, 0, 0, 0)
//' qtimecov(
//'   luck = runif(1),
//'   a_fun = shape_gomp,
//'   b_fun = rate_gomp,
//'   dist = "gompertz"
//' )
//'
//' #Time varying example, with change at time 8
//' rate_exp <- function(.time) 0.1 + 0.01*.time * 0.00001*.time^2
//' rate_exp2 <- function(.time) 0.2 + 0.02*.time
//' time_change <- 8
//' init_luck <- 0.95
//'
//' a <- qtimecov(luck = init_luck,a_fun = rate_exp,dist = "exp", dt = 0.005,
//'                       max_time = time_change)
//' qtimecov(luck = a$luck,a_fun = rate_exp2,dist = "exp", dt = 0.005, start_time=a$tte)
//' 
//' 
//' #An example of how it would work in the model, this would also work with time varying covariates!
//' rate_exp <- function(.time) 0.1
//' rate_exp2 <- function(.time) 0.2
//' rate_exp3 <- function(.time) 0.3
//' time_change <- 10 #evt 1
//' time_change2 <- 15 #evt2
//' init_luck <- 0.95
//' #at start, we would just draw TTE
//' qtimecov(luck = init_luck,a_fun = rate_exp,dist = "exp", dt = 0.005)
//' 
//' #at event in which rate changes (at time 10) we need to do this:
//' a <- qtimecov(luck = init_luck,a_fun = rate_exp,dist = "exp", dt = 0.005,
//'                       max_time = time_change)
//' new_luck <- a$luck
//' qtimecov(luck = new_luck,a_fun = rate_exp2,dist = "exp", dt = 0.005, start_time=a$tte)
//' 
//' #at second  event in which rate changes again (at time 15) we need to do this:
//' a <- qtimecov(luck = new_luck,a_fun = rate_exp2,dist = "exp", dt = 0.005,
//'                       max_time = time_change2, start_time=a$tte)
//' new_luck <- a$luck
//' #final TTE is
//' qtimecov(luck = new_luck,a_fun = rate_exp3,dist = "exp", dt = 0.005, start_time=a$tte)
// [[Rcpp::export]]
List qtimecov(double luck,
                  Function a_fun,
                  RObject b_fun = R_NilValue,
                  std::string dist = "exp",
                  double dt = 0.1,
                  double max_time = 100,
                  double start_time = 0) {

  // The arguments, checked (changed for PExEasy, D115)
  if (!(luck >= 0.0 && luck < 1.0)) {
    stop("qtimecov(): luck must be a number of 0 or more and below 1, not %s.",
         qtimecov_text(luck));
  }
  if (!(dt > 0.0)) stop("qtimecov(): dt must be a number above 0, not %s.", qtimecov_text(dt));
  if (!(start_time >= 0.0 && std::isfinite(start_time))) {
    stop("qtimecov(): start_time must be a finite number of 0 or more, not %s.",
         qtimecov_text(start_time));
  }
  if (!(std::isfinite(max_time) && max_time >= start_time)) {
    stop("qtimecov(): max_time must be a finite number, not before start_time (%s); it is %s.",
         qtimecov_text(start_time), qtimecov_text(max_time));
  }

  if (a_fun.isNULL()) stop("a_fun must be a valid function");

  // Select scalar qcond function and log survival function based on distribution
  typedef double (*LogSfFun)(double, double, double);
  typedef double (*QCondScalarFun)(double, double, double, double, double);

  LogSfFun lsf_fun = nullptr;
  QCondScalarFun qcond_s = nullptr;
  // The values that a and b take (D115): 0 any, 1 one of 0 or more, 2 one above 0,
  // and what they are (D238)
  int range_a = 2;
  int range_b = 2;
  const char* role_a = "the shape";
  const char* role_b = "the scale";

  if (dist == "exp") {
    lsf_fun = [](double t, double rate, double) { return lsf_exp(t, rate); };
    qcond_s = qcond_exp_s;
    range_a = 1;
    role_a = "the rate";
  } else if (dist == "gamma") {
    lsf_fun = lsf_gamma;
    qcond_s = qcond_gamma_s;
    role_b = "the rate";
  } else if (dist == "lnorm") {
    lsf_fun = lsf_lnorm;
    qcond_s = qcond_lnorm_s;
    range_a = 0;
    role_a = "the mean of the log of the time";
    role_b = "the SD of the log of the time";
  } else if (dist == "norm") {
    lsf_fun = lsf_norm;
    qcond_s = qcond_norm_s;
    range_a = 0;
    role_a = "the mean";
    role_b = "the SD";
  } else if (dist == "weibull") {
    lsf_fun = lsf_weibull;
    qcond_s = qcond_weibull_s;
  } else if (dist == "weibullPH") {
    lsf_fun = lsf_weibullPH;
    qcond_s = qcond_weibullPH_s;
    range_b = 1;
  } else if (dist == "llogis") {
    lsf_fun = lsf_llogis;
    qcond_s = qcond_llogis_s;
  } else if (dist == "gompertz") {
    lsf_fun = lsf_gompertz;
    qcond_s = qcond_gompertz_s;
    range_a = 0;
    range_b = 1;
    role_b = "the rate";
  } else {
    stop("Unsupported distribution");
  }

  const bool has_b = !b_fun.isNULL();
  if (has_b && TYPEOF(b_fun) != CLOSXP) stop("b_fun is not a function or NULL");
  const bool needs_b = dist != "exp";
  if (needs_b && !has_b) {
    stop("qtimecov(): \"%s\" needs b_fun, the function of .time that gives its second "
         "parameter.", dist);
  }
  // Construct b_fun_func once outside the loop (C4 optimisation)
  Function b_fun_func = has_b ? Function(b_fun) : Function("identity");

  // Each step starts at `time`, with the values of a and b there and the log
  // of the survival there under them, and ends at start_time plus a whole
  // multiple of dt, or at max_time. The time left is taken from the step's
  // own time (changed for PExEasy, D115: WARDEN took it from the previous
  // step's time, added dt step by step and could step past max_time).
  double time = start_time;
  double a = qtimecov_value(a_fun(time), "a", role_a, range_a, dist, time);
  double b = needs_b ? qtimecov_value(b_fun_func(time), "b", role_b, range_b, dist, time) : NA_REAL;
  double lsurv = lsf_fun(time, a, b);
  double left = luck > 0.0 ? qcond_s(luck, a, b, time, lsurv) : 0.0;

  for (double k = 1.0;; k++) {
    if (std::isnan(left)) qtimecov_nan(time, a, b);
    const double end = std::min(start_time + k * dt, max_time);
    if (time + left <= end) {
      return List::create(Named("tte") = std::max(time + left, time), Named("luck") = luck);
    }
    // No event within the step: the luck moves to its end under the step's
    // values, 1 - luck becoming (1 - luck) * S(time) / S(end), the ratio
    // given to luck_adj_scalar() from the logs
    luck = luck_adj_scalar(std::exp(lsurv - lsf_fun(end, a, b)), 1.0, luck);
    if (std::isnan(luck)) qtimecov_nan(time, a, b);
    if (end >= max_time) return List::create(Named("tte") = max_time, Named("luck") = luck);
    time = end;
    a = qtimecov_value(a_fun(time), "a", role_a, range_a, dist, time);
    if (needs_b) b = qtimecov_value(b_fun_func(time), "b", role_b, range_b, dist, time);
    lsurv = lsf_fun(time, a, b);
    left = qcond_s(luck, a, b, time, lsurv);
  }
}
