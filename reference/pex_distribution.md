# A parameter's distribution from what is known about it

Makes the distribution of a parameter for the probabilistic analysis
from what a source reports about it, in PExEasy's terms (`value`, `se`,
`min` and `max` of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)'s
parameters), with its mean, its standard deviation and the quantiles the
PSA would draw (D256).
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws it and
[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md)
gives it to a parameter of a model.

## Usage

``` r
pex_distribution(
  dist,
  value = NULL,
  se = NULL,
  mean = NULL,
  sd = NULL,
  lower = NULL,
  upper = NULL,
  level = 0.95,
  median = NULL,
  q1 = NULL,
  q3 = NULL,
  events = NULL,
  n = NULL,
  time = NULL,
  min = NULL,
  max = NULL,
  prior = NULL,
  data = NULL
)

# S3 method for class 'pex_distribution'
print(x, ...)

# S3 method for class 'pex_distribution'
plot(x, ...)
```

## Arguments

- dist:

  The distribution: `"normal"`, `"lognormal"`, `"beta"`, `"gamma"`,
  `"truncnormal"`, `"truncgamma"`, `"trunclognormal"`, `"uniform"`,
  `"triangular"` or `"pert"`.

- value, se:

  The value (the base case) and the standard error.

- mean, sd:

  The mean and the standard deviation.

- lower, upper, level:

  The limits of a confidence interval and its level, 0.95 by default.

- median, q1, q3:

  The median and the first and third quartiles.

- events, n, time:

  A number of events out of `n` people or in a `time` at risk.

- min, max:

  The smallest and largest values.

- prior:

  A beta or gamma `pex_distribution` that the events update.

- data:

  Sample data, such as patients' costs (item 121): the distribution of
  their mean, with the standard error \\sd / \sqrt{n}\\, as a model's
  parameter's uncertainty;
  [`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md)
  compares the families' fits to the values themselves.

- x:

  A `pex_distribution` object.

- ...:

  Not used.

## Value

An object of class `pex_distribution`: a list with `dist`, `value`,
`se`, `min` and `max` (as a model's parameters take them, `NA` where
they are not used), `from` (what it was made from), `mean`, `sd`,
`quantiles` (2.5%, 25%, 50%, 75% and 97.5%) and `note` (a remark, or
`""`).

## Details

Give one of these:

- `value` and `se`, as a model's parameters take them: for a lognormal
  distribution its median and the standard error of its log;

- `mean` and `sd`, the mean and standard deviation on the parameter's
  own scale (a lognormal's are turned into its median and the standard
  deviation of its log, so its value, the base case, is its median);

- `lower` and `upper`, a confidence interval at `level`, with `value`
  (needed for a beta or gamma distribution, whose standard error is then
  fitted to both limits as
  [`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)
  does; otherwise the middle of the interval, on the log scale for a
  lognormal);

- `median`, `q1` and `q3`, the median and quartiles (a beta or gamma
  distribution is fitted to the three by least squares);

- `events` with `n` people (a beta distribution of the share,
  Beta(events, n - events)) or with a `time` at risk (a gamma
  distribution of the rate, Gamma(events, time)); with a `prior`, a beta
  or gamma distribution made by this function, the prior updated with
  them (D259): Beta(a + events, b + n - events) or Gamma(k + events, r +
  time);

- for a uniform distribution `min` and `max`, and for a triangular or
  beta-PERT distribution also `value`, its most likely value.

A truncated normal, gamma or lognormal distribution takes any of the
first four, as the distribution it cuts does, and is cut at `min`, `max`
or both (D329).

## See also

[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md),
[`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)

## Examples

``` r
d <- pex_distribution("beta", events = 12, n = 100)
d
#> Beta distribution from events out of a number of people: value (the base
#> case) 0.12, standard error 0.03233; mean 0.12, standard deviation 0.03233;
#> 95% of the PSA's draws between 0.06423 and 0.1901.
plot(d)

pex_distribution("lognormal", value = 0.402, lower = 0.186, upper = 0.868)
#> Lognormal distribution from a 95% interval: value (the base case) 0.402,
#> standard error 0.393 on the log scale; mean 0.4343, standard deviation
#> 0.1775; 95% of the PSA's draws between 0.1861 and 0.8684.
pex_distribution("gamma", median = 1200, q1 = 900, q3 = 1700)
#> Gamma distribution from a median and quartiles: value (the base case) 1,333,
#> standard error 624.3; mean 1,333, standard deviation 624.3; 95% of the PSA's
#> draws between 404 and 2,806.
```
