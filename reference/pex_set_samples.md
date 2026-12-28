# Put a set of samples of parameters into a model

Puts a table of samples, with a row per sample and a column per
parameter, into the model as a set for the probabilistic analysis: the
posterior samples of a network meta-analysis (its CODA output, say), the
bootstrap samples of a regression or the samples of a Bayesian model.
The parameters of the set are then drawn from it: in each sample of the
PSA they take one of its samples together, so they keep their joint
distribution, with its skewness and any dependence between them (see
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).

## Usage

``` r
pex_set_samples(
  model,
  samples,
  set = "Samples",
  value = c("keep", "mean", "median")
)
```

## Arguments

- model:

  A `pex_model`.

- samples:

  A data frame or matrix of finite numbers with a row per sample and a
  column per parameter, named by the parameters of the model (each once,
  none of them in another set of the model); or `NULL` to remove the set
  and make its parameters fixed.

- set:

  The name of the set.

- value:

  `"keep"` keeps the values of the parameters; `"mean"` and `"median"`
  set them to the means or medians of their samples.

## Value

The model with the set.

## Details

The parameters of the columns get the distribution `"samples"`, and
their correlations with other parameters are removed: the samples give
them. A set of the same name is replaced where it is among the sets,
which are drawn in their order, and its parameters that the new set does
not have become fixed. The parameters keep their values, the base case,
unless `value` asks for the means or medians of their samples; their
standard errors, minimums and maximums are not used.
[`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
takes their DSA ranges from the samples.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) (its
`samples`),
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)

## Examples

``` r
# 2,000 samples of the relative risk of the combination therapy, as an
# NMA might give them
set.seed(1)
nma <- data.frame(rr_comb = exp(rnorm(2000, log(0.509), 0.17)))
m <- pex_set_samples(pex_example("hiv"), nma, "NMA", value = "median")
m$parameters[m$parameters$name == "rr_comb", c("name", "value", "dist")]
#>       name     value    dist
#> 10 rr_comb 0.5059801 samples
summary(pex_sample_parameters(m, n_sim = 1000, seed = 1)[, "rr_comb"])
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>  0.2928  0.4533  0.5067  0.5172  0.5771  0.9728 
```
