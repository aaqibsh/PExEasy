# PExEasy: run times

How long PExEasy takes to run each of its examples in R, on one core of
an ordinary computer: the base case, the one-way analysis of every
parameter with a range, and a probabilistic analysis (PSA) of 1,000
samples for the cohort models, or of 10 samples for a patient-level
simulation, each sample a run with all its patients. The times were
taken on R version 4.3.3 (2024-02-29); PExEasy 1.0.0; Intel(R) Xeon(R)
Processor @ 2.10GHz; 2026-12-26.

## In short

- A cohort model’s base case takes a median of 54 ms; its one-way
  analysis 96 ms, and a PSA of 1,000 samples 222 ms, as the samples are
  run together as vectors.
- A decision tree runs in milliseconds.
- A patient-level simulation takes from seconds to minutes, by its
  number of patients and events; its PSA multiplies that by the number
  of samples, so PExEasy offers several cores for it in R and up to four
  browser workers on the website.

## Every example

| Example | Model | Analysis | Runs | Time |
|:---|:---|:---|---:|---:|
| hiv | Markov cohort | Base case | 1 | 29 ms |
| hiv | Markov cohort | One-way analysis | 26 | 37 ms |
| hiv | Markov cohort | PSA 1,000 samples | 1,000 | 77 ms |
| heart_valve | Markov cohort | Base case | 1 | 16 ms |
| heart_valve | Markov cohort | PSA 1,000 samples | 1,000 | 27 ms |
| thr | Markov cohort | Base case | 1 | 40 ms |
| thr | Markov cohort | One-way analysis | 24 | 55 ms |
| thr | Markov cohort | PSA 1,000 samples | 1,000 | 149 ms |
| tkr | Markov cohort | Base case | 1 | 56 ms |
| tkr | Markov cohort | One-way analysis | 98 | 96 ms |
| tkr | Markov cohort | PSA 1,000 samples | 1,000 | 296 ms |
| sick_sicker | Markov cohort | Base case | 1 | 52 ms |
| sick_sicker | Markov cohort | One-way analysis | 30 | 69 ms |
| sick_sicker | Markov cohort | PSA 1,000 samples | 1,000 | 145 ms |
| sick_sicker_time | Markov cohort | Base case | 1 | 68 ms |
| sick_sicker_time | Markov cohort | One-way analysis | 40 | 115 ms |
| sick_sicker_time | Markov cohort | PSA 1,000 samples | 1,000 | 622 ms |
| vaccination | Markov cohort | Base case | 1 | 30 ms |
| vaccination | Markov cohort | One-way analysis | 20 | 43 ms |
| vaccination | Markov cohort | PSA 1,000 samples | 1,000 | 92 ms |
| cancer_psm | Partitioned survival | Base case | 1 | 100 ms |
| cancer_psm | Partitioned survival | One-way analysis | 22 | 152 ms |
| cancer_psm | Partitioned survival | PSA 1,000 samples | 1,000 | 333 ms |
| cancer_severity | Partitioned survival | Base case | 1 | 99 ms |
| cancer_severity | Partitioned survival | One-way analysis | 22 | 151 ms |
| cancer_severity | Partitioned survival | PSA 1,000 samples | 1,000 | 337 ms |
| lines_psm | Partitioned survival | Base case | 1 | 95 ms |
| lines_psm | Partitioned survival | One-way analysis | 50 | 147 ms |
| lines_psm | Partitioned survival | PSA 1,000 samples | 1,000 | 315 ms |
| diet_tree | Decision tree | Base case | 1 | 14 ms |
| diet_tree | Decision tree | One-way analysis | 4 | 15 ms |
| diet_tree | Decision tree | PSA 1,000 samples | 1,000 | 24 ms |
| migraine_tree | Decision tree | Base case | 1 | 17 ms |
| migraine_tree | Decision tree | One-way analysis | 2 | 19 ms |
| migraine_tree | Decision tree | PSA 1,000 samples | 1,000 | 29 ms |
| tegaderm_tree | Decision tree | Base case | 1 | 18 ms |
| tegaderm_tree | Decision tree | One-way analysis | 22 | 22 ms |
| tegaderm_tree | Decision tree | PSA 1,000 samples | 1,000 | 38 ms |
| screening_tree | Decision tree | Base case | 1 | 16 ms |
| screening_tree | Decision tree | One-way analysis | 22 | 19 ms |
| screening_tree | Decision tree | PSA 1,000 samples | 1,000 | 38 ms |
| ssd_sim | Patient-level simulation | Base case | 1 | 621 ms |
| ssd_sim | Patient-level simulation | PSA of 10 samples | 10 | 7.5 s |
| sick_sicker_microsim | Patient-level simulation | Base case | 1 | 3.3 s |
| sick_sicker_microsim | Patient-level simulation | PSA of 10 samples | 10 | 36.4 s |
| markov_sim | Patient-level simulation | Base case | 1 | 75 ms |
| markov_sim | Patient-level simulation | PSA of 10 samples | 10 | 577 ms |
| thr_sim | Patient-level simulation | Base case | 1 | 1.0 s |
| thr_sim | Patient-level simulation | PSA of 10 samples | 10 | 14.2 s |
| cancer_sim | Patient-level simulation | Base case | 1 | 1.1 s |
| cancer_sim | Patient-level simulation | PSA of 10 samples | 10 | 12.9 s |
| exacerbations | Patient-level simulation | Base case | 1 | 1.2 s |
| exacerbations | Patient-level simulation | PSA of 10 samples | 10 | 15.7 s |
| ebc_sim | Patient-level simulation | Base case | 1 | 3.4 s |
| ebc_sim | Patient-level simulation | PSA of 10 samples | 10 | 35.6 s |
| ipd_sim | Patient-level simulation | Base case | 1 | 579 ms |
| ipd_sim | Patient-level simulation | PSA of 10 samples | 10 | 6.5 s |
| colon_sim | Patient-level simulation | Base case | 1 | 12.4 s |
| colon_sim | Patient-level simulation | PSA of 10 samples | 10 | 130.2 s |
| colon_cycles_sim | Patient-level simulation | Base case | 1 | 5.2 s |
| colon_cycles_sim | Patient-level simulation | PSA of 10 samples | 10 | 60.7 s |
| scotcvd_sim | Patient-level simulation | Base case | 1 | 66.8 s |
| cycles_sim | Patient-level simulation | Base case | 1 | 15.3 s |
| cycles_sim | Patient-level simulation | PSA of 10 samples | 10 | 163.9 s |
| no_cycles_sim | Patient-level simulation | Base case | 1 | 4.0 s |
| no_cycles_sim | Patient-level simulation | PSA of 10 samples | 10 | 47.8 s |
| ranges_sim | Patient-level simulation | Base case | 1 | 65 ms |
| ranges_sim | Patient-level simulation | PSA of 10 samples | 10 | 481 ms |
| ssd_streams_sim | Patient-level simulation | Base case | 1 | 638 ms |
| ssd_streams_sim | Patient-level simulation | PSA of 10 samples | 10 | 7.7 s |
| ebc_psa_sim | Patient-level simulation | Base case | 1 | 1.7 s |
| ebc_psa_sim | Patient-level simulation | PSA of 10 samples | 10 | 21.4 s |
| beds_sim | Patient-level simulation | Base case | 1 | 1.0 s |
| beds_sim | Patient-level simulation | PSA of 10 samples | 10 | 16.3 s |
| chronic_sim | Patient-level simulation | Base case | 1 | 1.0 s |
| chronic_sim | Patient-level simulation | PSA of 10 samples | 10 | 11.4 s |

A simulation’s PSA is left out where its base case alone takes more than
20 seconds; `-` marks a run that failed.

## On the website

The website runs the same R code in the browser, through WebAssembly,
which is slower than R on a desktop and varies with the device. Before a
long simulation, the website times a short trial run on the device
itself and offers the files to run it in R instead; a simulation’s PSA
runs in up to four browser workers, with results identical to one run.

## Doing it again

The times come from `tools/pex_timings.R` in the source repository, run
with PExEasy installed (not loaded with `devtools::load_all()`, whose
compiled code is built without optimization):

    Rscript tools/pex_timings.R

It writes `vignettes/articles/pexeasy-timings.csv`, which this article
reads. Fast analyses are repeated five times and their median kept.
