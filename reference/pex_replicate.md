# Repeat a simulation's base case with other patients

Runs the base case of a patient-level simulation `n` times for each
number of patients, each run with other simulated patients, as
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) does with
`psa_bool = FALSE`. The spread of a result between the runs is its Monte
Carlo error: the part of it that comes from simulating a finite number
of patients, which more patients reduce. Parameters keep their base
values and the name `psa` is `FALSE`, so nothing else changes between
runs; a probabilistic analysis
([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md))
adds the uncertainty of the parameters.

## Usage

``` r
pex_replicate(model, n = 20L, patients = NULL, cores = 1L)

# S3 method for class 'pex_replicate'
summary(object, comparator = NULL, wtp = NULL, ...)

# S3 method for class 'pex_replicate'
print(x, ...)
```

## Arguments

- model:

  A patient-level simulation (`type = "des"`).

- n:

  Number of runs for each number of patients, from 2 to 10,000 (default
  20).

- patients:

  Numbers of patients of a run, such as `c(100, 500, 1000)`; the default
  is the model's number of patients.

- cores:

  Number of the computer's cores to run on, from 1 to the cores
  available. With more than one,
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  runs the runs in that many R sessions, which take a few seconds to
  start; the results are the same, as each run's random numbers are set
  before the runs start. Each of those sessions loads the installed
  PExEasy, so more than one core needs PExEasy loaded with
  [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy) (not
  `devtools::load_all()`). Not available in the web version. `"plan"`
  runs on the future plan the session has set, such as a cluster (item
  241).

- object:

  A `pex_replicate` object.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold of the incremental net monetary benefit;
  defaults to the model setting.

- ...:

  Not used.

- x:

  A `pex_replicate` object.

## Value

An object of class `pex_replicate`: a list with the `model`, `n`, the
numbers of `patients` (sorted) and `runs`, a data frame with one row per
number of patients, run and strategy and the run's discounted mean
`cost`, `qaly` and `ly` per patient.
[`summary()`](https://rdrr.io/r/base/summary.html) gives, for each
number of patients, the mean, standard deviation (`sd`) and coefficient
of variation (`cv`, 100 x SD / \|mean\|, missing when the mean is 0)
over the runs of each strategy's cost, QALYs and life years and, against
the comparator, of the incremental cost and QALYs, the ICER and the
incremental net monetary benefit at the threshold (`measure` is
`"cost"`, `"qaly"`, `"ly"`, `"inc_cost"`, `"inc_qaly"`, `"icer"` or
`"inmb"`).

## Details

From the model's seed, each simulated patient draws from a random number
stream of its own, and each run's patients take the streams after those
of the run before: run 1 has the patients of the base case
([`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)) and,
with the model's number of patients, run k those of the PSA's sample k.
A result whose coefficient of variation stays large with the largest
number of patients needs more patients; the ICER varies most, as a ratio
of two small differences.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), whose
summary gives the Monte Carlo standard errors of a single run, and
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

## Examples

``` r
rep <- pex_replicate(pex_example("ssd_sim"), n = 5, patients = c(50, 200))
rep
#> Repeated runs of the base case, each with other patients: 5 runs for each number of patients (seed 1)
#> Mean, standard deviation (SD) and coefficient of variation (CV) over the runs; incremental results against noint, INMB at GBP 20,000 per QALY
#> 
#> 50 patients
#>  Strategy Result            Mean   SD      CV (%)
#>  int      Cost              72,876 6,046.9 8.3   
#>  int      QALYs             6.997  0.3962  5.7   
#>  int      Life years        11.330 0.6363  5.6   
#>  noint    Cost              64,429 5,308.3 8.2   
#>  noint    QALYs             6.661  0.3712  5.6   
#>  noint    Life years        11.213 0.6441  5.7   
#>  int      Incremental cost  8,447  763.0   9.0   
#>  int      Incremental QALYs 0.336  0.0565  16.8  
#>  int      ICER              25,884 5,886.5 22.7  
#>  int      INMB              -1,728 1,737.2 100.6 
#> 
#> 200 patients
#>  Strategy Result            Mean   SD      CV (%)
#>  int      Cost              68,741 3,879.6 5.6   
#>  int      QALYs             6.741  0.3032  4.5   
#>  int      Life years        10.815 0.5329  4.9   
#>  noint    Cost              60,795 3,449.9 5.7   
#>  noint    QALYs             6.401  0.2886  4.5   
#>  noint    Life years        10.694 0.5289  4.9   
#>  int      Incremental cost  7,946  433.2   5.5   
#>  int      Incremental QALYs 0.339  0.0183  5.4   
#>  int      ICER              23,456 1,285.2 5.5   
#>  int      INMB              -1,162 411.9   35.4  
summary(rep)
#>    patients strategy  measure          mean           sd         cv
#> 1        50      int     cost 72875.5684469 6.046936e+03   8.297618
#> 2        50      int     qaly     6.9972120 3.962155e-01   5.662476
#> 3        50      int       ly    11.3298906 6.363088e-01   5.616196
#> 4        50    noint     cost 64428.7325462 5.308344e+03   8.239094
#> 5        50    noint     qaly     6.6612456 3.711969e-01   5.572484
#> 6        50    noint       ly    11.2130737 6.440677e-01   5.743899
#> 7        50      int inc_cost  8446.8359007 7.630064e+02   9.033044
#> 8        50      int inc_qaly     0.3359664 5.646649e-02  16.807184
#> 9        50      int     icer 25884.0072789 5.886507e+03  22.741868
#> 10       50      int     inmb -1727.5078797 1.737246e+03 100.563726
#> 11      200      int     cost 68740.6448474 3.879580e+03   5.643793
#> 12      200      int     qaly     6.7405036 3.031726e-01   4.497773
#> 13      200      int       ly    10.8145927 5.328673e-01   4.927299
#> 14      200    noint     cost 60794.5058084 3.449875e+03   5.674650
#> 15      200    noint     qaly     6.4013151 2.886298e-01   4.508914
#> 16      200    noint       ly    10.6935639 5.289011e-01   4.945976
#> 17      200      int inc_cost  7946.1390390 4.331609e+02   5.451212
#> 18      200      int inc_qaly     0.3391885 1.825724e-02   5.382624
#> 19      200      int     icer 23455.8891531 1.285163e+03   5.479061
#> 20      200      int     inmb -1162.3682885 4.118842e+02  35.434911
```
