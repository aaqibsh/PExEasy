# Give a parameter a distribution made of others

Gives a parameter a distribution made of other distributions (item 231):
a mixture (one of the parts, each with its weight), a sum of independent
parts, a splice (the first part below a point and the second above it,
each cut there, with their weights) or a compound sum (the sum of a
Poisson number of draws of the first part, the Poisson's mean drawn from
the second part, such as the cost of a year's exacerbations). The
distribution is drawn `n` times and kept as the parameter's set of
samples (see
[`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)),
which the PSA draws from; the parameter's value becomes the mean of the
draws. A parameter the model does not have is added.

## Usage

``` r
pex_add_combined_distribution(
  model,
  name,
  parts,
  type = c("mixture", "sum", "splice", "compound"),
  weights = NULL,
  at = NULL,
  n = 10000L,
  seed = 1L,
  description = ""
)
```

## Arguments

- model:

  A `pex_model`.

- name:

  The parameter.

- parts:

  A list of distributions from
  [`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md).

- type:

  `"mixture"`, `"sum"`, `"splice"` or `"compound"`.

- weights:

  The parts' weights, for a mixture or a splice (adding up to 1).

- at:

  The point of a splice.

- n:

  The number of draws kept.

- seed:

  The random seed of the draws.

- description:

  The parameter's description, for one that is added.

## Value

The model with the parameter and its set of samples.

## See also

[`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md),
[`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)

## Examples

``` r
# A cost that is usually moderate but sometimes much larger
parts <- list(pex_distribution("gamma", mean = 1000, sd = 200),
              pex_distribution("gamma", mean = 8000, sd = 2000))
m <- pex_add_combined_distribution(pex_example("hiv"), "c_event", parts,
                                   "mixture", weights = c(0.9, 0.1))
m$parameters[m$parameters$name == "c_event", c("name", "value", "dist")]
#>       name    value    dist
#> 16 c_event 1728.478 samples
```
