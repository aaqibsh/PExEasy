# WARDEN 2.0.6: patients' related random numbers, and smaller problems

PExEasy includes WARDEN 2.0.6's code with credit; testing found one serious and several smaller problems, most corrected in our copy (see `inst/COPYRIGHTS`).

## Serious: the seeds (`run_sim()`, `run_sim_parallel()`, both engines)

Under L'Ecuyer-CMRG, seeds a constant apart (`seed*(simulation*1007+i*349)`, and `i*53` for inputs) give consecutive patients nearly evenly spaced first numbers: early draws correlate (|r| up to 0.33), and with seed 1 the 5th uniform averages 0.4942 (6.4 standard errors low). As 1007 = 19 × 53, a PSA's simulations share most patients' inputs. Our version of hesim's hip replacement simulation gave 0.0669 (Standard) and 0.0186 (NP1) revisions per patient; plain R gives 0.0627 and 0.0167: about five standard errors at 100,000 patients.

**Corrected:** a stream per patient (`parallel::nextRNGStream()`), its event draws restored for each arm; a substream per simulation; the constrained engine keeps patients' streams between events. Now 0.0623 and 0.0166.

## Smaller, corrected

- `draw_tte()`: the default `beta_tx = 1` drew normal values 1 below `coef1`.
- Conditional Gompertz helpers: NaN for shape 0, and no Inf for those never having the event (negative shape). `rbeta_mse()`, `qbeta_mse()`: 0.5 for a standard error of 0.
- `rpoisgamma()`: with `theta`, seeds did not repeat draws; without, `return_ind_rate = TRUE` failed.
- `qtimecov()`: time left measured from the previous step (only "exp" exact; 0.6% to 1.3% off at `dt = 1`); steps drifted from whole years; `dt = 0` hung; bad values passed silently. `luck_adj()` read past short vectors; `extract_from_reactions()` stopped on `function(.time)`.
- `ceac_des()` gave every arm 0 if any sample's best net benefit was not positive; PSA ICERs were means of ratios; failed runs were renumbered; `evpi_des()` repeated rows.
- Help: `seize()` (larger priorities first), `beta_tx`'s directions, `pcond_gompertz()`, `cond_dirichlet()`, `rdirichlet_prob()`.

**Worked around:** `run_sim(timed_freq =)`'s totals shift a step early when no patient has an event at time 0. The article "Example for a Markov Model" counts the starting cohort twice, dropping the last cycle (4.90, not 4.00, undiscounted QALYs without the intervention); `accum_backwards = TRUE` fixes it.

Thank you for WARDEN, which powers PExEasy's simulations.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
