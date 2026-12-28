# Read a model from heemod's tabular files

Translates a Markov model written in heemod's tabular input files
(Filipovic-Pierucci et al. 2017) into a PExEasy model: the reference
file, which lists the others; the states file (`.model`, `.state`, the
values, and `.discount.<value>` columns); the transitions file
(`.model`, `from`, `to`, `prob`); and, when listed, the parameters file
(`parameter`, `value`, `low`, `high`, `psa`), the options file (`cost`,
`effect`, `init`, `method`, `base`, `cycles`, `n`), a demographics file
and a folder of data frames. Files may be CSV or Excel (`.xlsx`).

## Usage

``` r
pex_read_heemod(path)
```

## Arguments

- path:

  The reference file, a folder holding one (named `REFERENCE.csv` or
  `REFERENCE.xlsx`), or the paths of all the files with the reference
  among them.

## Value

A `pex_model`.

## Details

heemod's `model_time` (and `markov_cycle`) is PExEasy's `cycle`,
`state_time` is `cycle_in_state`, and each cycle is read as a year, so
rates per cycle stay as they are. The value named by the `cost` option
becomes the cost category and the `effect` value the utility, with the
values they are made of written out; their `.discount` rates become the
discount rates, applied from the start of the model as heemod's
`discount()` does. Method `"beginning"` is the start-of-cycle
correction, `"end"` the end, `"life-table"` the trapezoid. Parameters
given as numbers are parameters, with their one-way ranges and PSA
distributions; parameters given as formulas are calculations, and their
one-way ranges become two scenarios each. heemod's `look_up()` on one
number, or on one number and one text column whose text a formula picks
with [`ifelse()`](https://rdrr.io/r/base/ifelse.html), becomes
`lookup()` tables;
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
[`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
`or_to_prob()`, `rr_to_prob()` and `combine_probs()` are rewritten for
PExEasy's functions; `dispatch_strategy()` is resolved in each
strategy's transitions and values. A demographics file becomes subgroups
weighted by its `.weights`. PExEasy gives costs and QALYs per person,
heemod's totals are for the people of `init`.

What cannot be translated is kept as written, so that the model's checks
point to it, and named in a warning: PSA distributions whose mean
differs from the base case (PExEasy centers a distribution on the
parameter's value), binomial and Poisson draws (taken as a beta and a
gamma of the same mean and standard error), heemod's survival functions,
`get_who_mr()` and text values.

## References

Filipovic-Pierucci A, Zarca K, Durand-Zaleski I (2017). Markov models
for health economic evaluation: the R package heemod. arXiv 1702.03252.

## See also

[`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
and
[`pex_read_csv()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
for PExEasy's own files.
