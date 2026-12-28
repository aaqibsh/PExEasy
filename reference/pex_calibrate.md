# Calibrate parameters to targets

Looks for the values of one or more parameters at which the model's
shares of the cohort in states at given times best match observed
values, the targets: the values that minimize the weighted sum of
squared differences between the model's shares and the targets, with
every other input at its base-case value.

## Usage

``` r
pex_calibrate(
  model,
  parameters = NULL,
  targets = NULL,
  start = NULL,
  lower = NULL,
  upper = NULL,
  method = NULL,
  control = list()
)
```

## Arguments

- model:

  A Markov or partitioned survival `pex_model`.

- parameters:

  Names of the parameters to calibrate; by default those of the model's
  `calibration_parameters` (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)),
  whose bounds and starts are then the defaults of `lower`, `upper` and
  `start`.

- targets:

  A data frame with a row per target: `strategy`, `state`, `time`
  (years, within the time horizon), `share` (from 0 to 1) and optionally
  `weight` (at least 0; 1 when missing) and `n` (the people the share
  was observed in, at least 1; missing for a share without a count); by
  default the model's `calibration_targets`.

- start:

  Where each search starts: by default the base-case values (or the
  starts of the model's parameters to calibrate); a numeric vector named
  by the parameters or in their order; or a data frame or matrix with a
  row per start and a column per parameter. Brent's method searches the
  whole range between the bounds, so it takes one start at most, which
  only gives the shares at the start. SIR takes none.

- lower, upper:

  Bounds of the parameters, named by the parameters or in their order.
  By default there are none (or those of the model's parameters to
  calibrate), and for Brent's method they are the lower and the higher
  of the parameter's DSA low and high values. SIR gives the samples
  outside them no weight.

- method:

  `"Nelder-Mead"`, `"BFGS"`, `"L-BFGS-B"`, `"Brent"`, or one of the
  Bayesian calibrations `"SIR"`, `"IMIS"` and `"MCMC"` (see Details); by
  default Brent for one parameter and Nelder-Mead for more. BFGS takes
  no bounds.

- control:

  A list of settings for
  [`stats::optim()`](https://rdrr.io/r/stats/optim.html), such as
  `maxit`, `reltol` or `parscale`; for SIR, `n_sim`, `n_post` and
  `seed`; for IMIS, also `n_round` and `rounds`; for MCMC, `n_sim`,
  `chains`, `n_post` and `seed`.

## Value

An object of class `pex_calibration`: a list with

- `model`: the model with the calibrated values as base-case values;

- `method` and `control`;

- `parameters`: a data frame with `name`, `lower`, `upper`, `start` and
  `calibrated`;

- `targets`: the targets with their `weight` and the model's shares at
  the start, `start`, and at the calibrated values, `calibrated`;

- `start_values` and `values`: matrices with a row per search and a
  column per parameter, where each search started and the values it
  reached;

- `searches`: a data frame with a row per search: `sum_of_squares`,
  `convergence` (the code of
  [`stats::optim()`](https://rdrr.io/r/stats/optim.html), 0 when it
  converged), `message`, `evaluations` (the sets of values tried) and
  `infeasible` (the infeasible ones);

- `best`: the search with the lowest sum, whose start and values
  `parameters`, `targets` and `model` show;

- `warnings`: the warnings given, without the function's name;

- `traces`: `start` and `calibrated`, each a list with, for each
  strategy with targets, the share of its cohort in each state (columns)
  at each cycle boundary (rows) at the start and at the calibrated
  values of the best search, as
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) gives
  them;

- for SIR, also `posterior`, the posterior samples (a matrix with a row
  per sample and a column per parameter), `prior`, the prior samples in
  the same form, and `sir`: the effective sample size of the weights
  `ess`, the distinct samples in the posterior `unique` and the prior
  samples that weighed 0 `infeasible`. Its `parameters` also have the
  posterior's 2.5% and 97.5% percentiles, `low` and `high`, with the
  base-case values as `start` and the posterior means as `calibrated`;
  its `targets` have the 2.5% and 97.5% percentiles of the model's share
  over the posterior samples, `low` and `high` (the 95% posterior
  predictive interval); `searches` has one row, whose `evaluations` are
  the prior samples.

## Details

Each target is the share of one strategy's cohort in one state at a time
in years, such as survival (1 minus the share in the dead state), the
prevalence of a state or the share free of progression. Between two
cycle boundaries the share is joined by a straight line, as in the
survival curves of
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md),
so a target at a boundary is compared with the model's share there. The
sum is \$\$\sum_i w_i (m_i - y_i)^2\$\$ with \\m_i\\ the model's share,
\\y_i\\ the target and \\w_i\\ its weight: a weight of 1 / SE^2 gives a
chi-squared measure of fit, 1 / target^2 compares relative differences,
and 0 leaves a target out.

A target that gives the number of people its share was observed in
(`n`), such as 112 alive of 140, is a count: it is fitted by its
binomial deviance instead of its squared difference (D250), \$\$D_i =
2\left\[x_i \log\frac{x_i}{n_i m_i} + (n_i - x_i) \log\frac{n_i -
x_i}{n_i (1 - m_i)}\right\], \quad x_i = n_i y_i,\$\$ times its weight
(1 when missing). The deviance is minus twice the binomial
log-likelihood, less its largest value, so the sum of the deviances and
of the other targets' squared differences weighted 1 / SE^2 is minus
twice the log-likelihood of all the targets, up to a constant. A model's
share of 0 or 1 where people were observed with the other outcome is
infeasible.

The search uses [`stats::optim()`](https://rdrr.io/r/stats/optim.html)
with its default settings, as heemod's `calibrate_model()` does:
Nelder-Mead (the default with two or more parameters), BFGS, L-BFGS-B
(which keeps within the bounds) or, for one parameter, Brent's method
(the default then), which searches between the bounds. A step outside
the bounds, to a value that the parameter's distribution does not allow
(such as a beta value outside 0 to 1) or to values at which the model
cannot run (such as a probability above 1) is infeasible: its sum is
infinite, and Nelder-Mead moves away from it. Brent's method needs every
value between the bounds to be feasible, and warns when it meets one
that is not. The model must run at each start. Only the strategies with
targets are run. [`optim()`](https://rdrr.io/r/stats/optim.html) takes
steps of the same size for every parameter, so parameters of very
different sizes may need `control = list(parscale = ...)`.

Several starts show whether the targets identify the parameters: when
searches from different starts reach different values with about the
same sum, they do not, and the decision may depend on which values are
used. After a search, the calibrated parameters keep their distributions
and DSA ranges, so the PSA does not include the uncertainty of the
calibration.

`method = "SIR"` calibrates the parameters the Bayesian way, by
sampling-importance-resampling (Menzies et al., 2017), so that the PSA
can include that uncertainty. The parameters' distributions are the
priors: `control$n_sim` samples (10,000 by default) are drawn from them
with
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
and the seed `control$seed` (1 by default), every other input at its
base-case value. Each sample weighs as much as the likelihood of the
targets, each normal around the model's share with a variance of 1 /
weight (a count, binomial, as above): \$\$L \propto \exp(-\frac{1}{2}
\sum_i w_i (m_i - y_i)^2)\$\$ so the weight of each target must be 1 /
SE^2, with SE the standard error of its share. Samples outside the
bounds, or at which the model cannot run, weigh 0. The posterior is
`control$n_post` samples (1,000 by default) drawn from the prior samples
with replacement, in proportion to their weights, and the calibrated
values are its means. A small effective sample size of the weights means
that few prior samples make up the posterior: draw more. The calibrated
parameters need distributions of their own, neither fixed nor drawn from
a set of samples or with a Dirichlet group.
`pex_set_samples(cal$model, cal$posterior, "Calibration")` gives the
model with the calibrated values and the posterior as a set of samples,
from which the PSA draws the calibrated parameters together.

Two other Bayesian methods need fewer model runs when the posterior is
narrow beside the priors (D298); both weigh samples by the priors'
densities, those of correlated parameters with the density of the
Gaussian copula that the PSA draws them with. `method = "IMIS"` is
incremental mixture importance sampling (Raftery and Bao, 2010): after
`control$n_sim` prior samples, each of at most `control$rounds` rounds
(20) adds `control$n_round` samples (a tenth of `n_sim`, at least 100)
from a normal distribution around the sample of highest weight, with the
weighted covariance of its `n_round` nearest samples; each sample weighs
its likelihood times its prior density divided by the density of the
mixture of the prior and the rounds' normal distributions, and the
rounds stop once the expected number of distinct samples among `n_post`
drawn reaches (1 - 1/e) `n_post`. `method = "MCMC"` runs
`control$chains` chains (10) of an adaptive random-walk Metropolis
algorithm (Haario et al., 2001) side by side, `control$n_sim` model runs
in all (20,000), from prior samples drawn by their likelihoods;
proposals are normal with 2.38^2 / d times the priors' covariance,
adapted to the chains' states every 50 steps of the first half (the
burn-in, discarded). The posterior is `n_post` states taken evenly from
the chains; R-hat above 1.1 or few accepted proposals give a warning.

A patient-level simulation (D326) is calibrated to the shares of its
patients in the states of its state item (the setting `state_item`) at
the targets' times, read from its state trace between the trace's times.
Each step of the search runs the simulation with the same patients (the
model's seed), so the shares change in small steps as patients' events
move: use enough patients, and Nelder-Mead, or Brent's method for one
parameter (the other methods are refused, and so are the Bayesian ones,
which would run the simulation for every sample). The traces kept in the
result carry their times as the attribute `time`.

## References

Vanni T, Karnon J, Madan J, et al. Calibrating models in economic
evaluation: a seven-step approach. Pharmacoeconomics. 2011;29(1):35-49.

Alarid-Escudero F, MacLehose RF, Peralta Y, Kuntz KM, Enns EA.
Nonidentifiability in model calibration and implications for medical
decision making. Med Decis Making. 2018;38(7):810-821.

Menzies NA, Soeteman DI, Pandya A, Kim JJ. Bayesian methods for
calibrating health policy models: a tutorial. Pharmacoeconomics.
2017;35(6):613-624.

Raftery AE, Bao L. Estimating and projecting trends in HIV/AIDS
generalized epidemics using incremental mixture importance sampling.
Biometrics. 2010;66(4):1162-1173.

Haario H, Saksman E, Tamminen J. An adaptive Metropolis algorithm.
Bernoulli. 2001;7(2):223-242.

## See also

[`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
and
[`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md);
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
for the value of one parameter at which the decision changes.

## Examples

``` r
# The hip replacement model with 2.5 and 0.8 of every 1,000 people in
# revision surgery after 19 years, the example's illustrative targets: the
# log Weibull shape of the revision hazard and the log relative risk of
# revision with the new prosthesis, the example's parameters to calibrate
m <- pex_example("thr")
m$calibration_targets
#>   strategy       state time  share weight  n
#> 1 Standard RevisionTHR   19 0.0025     NA NA
#> 2      NP1 RevisionTHR   19 0.0008     NA NA
cal <- pex_calibrate(m)
cal
#> Calibration of 2 parameters to 2 targets (Nelder-Mead)
#> 
#>  Parameter Start    Calibrated
#>  lngamma   0.374097 0.400834  
#>  lnrrNP1   -1.34447 -1.16012  
#> 
#>  Target                            Share  Start       Calibrated 
#>  Standard, RevisionTHR at 19 years 0.0025 0.00219523  0.00249996 
#>  NP1, RevisionTHR at 19 years      0.0008 0.000583662 0.000799982
#> 
#> Sum of squared differences: 1.55e-15; converged after 59 evaluations
pex_plot_calibration(cal)

# The same calibration with the parameters and the targets given
targets <- data.frame(strategy = c("Standard", "NP1"), state = "RevisionTHR",
                      time = 19, share = c(2.5, 0.8) / 1000)
pex_calibrate(m, c("lngamma", "lnrrNP1"), targets)$parameters
#>      name lower upper      start calibrated
#> 1 lngamma  -Inf   Inf  0.3740968  0.4008338
#> 2 lnrrNP1  -Inf   Inf -1.3444740 -1.1601233
# A Bayesian calibration, with standard errors of 0.0005 for the targets
# (weights 1 / SE^2); the posterior then goes into the model for the PSA
m$calibration_targets$weight <- 1 / 0.0005^2
bayes <- pex_calibrate(m, method = "SIR", control = list(n_sim = 2000))
bayes
#> Calibration of 2 parameters to 2 targets (SIR)
#> 
#>  Parameter Start    Calibrated 2.5%     97.5%    
#>  lngamma   0.374097 0.384352   0.318504 0.443814 
#>  lnrrNP1   -1.34447 -1.31847   -2.03369 -0.646401
#> 
#>  Target                            Share  Start       Calibrated  2.5%       
#>  Standard, RevisionTHR at 19 years 0.0025 0.00219523  0.00230673  0.00168967 
#>  NP1, RevisionTHR at 19 years      0.0008 0.000583662 0.000629921 0.000293396
#>  97.5%      Weight   
#>  0.00309826 4,000,000
#>  0.00124235 4,000,000
#> 
#> Sum of squared differences at the calibrated values: 0.265
#> Posterior: 1000 samples (732 distinct) from 2000 samples (0 weighing 0); effective sample size 1557.5
m2 <- pex_set_samples(bayes$model, bayes$posterior, "Calibration")
```
