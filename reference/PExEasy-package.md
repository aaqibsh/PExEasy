# PExEasy: point-and-click decision models for health technology assessment

PEx Easy builds, checks and analyzes Markov models, partitioned survival
models, decision trees and patient-level simulations, in a browser app
([`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md))
or with R functions (start with
[`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md),
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) and the
article *PEx Easy*). The article *About PEx Easy* on the package's
website gives its status, how data is handled, where to report problems
and its license.

## WARDEN

PExEasy includes the code of the WARDEN package (Workflows for Health
Technology Assessments in R using Discrete EveNts), version 2.0.6, by
Javier Sanchez Alvarez, with contributions from Gabriel Lemyre and
Valerie Aponte Ribero, under the GNU General Public License (version 3
or later): its discrete event simulation engine
([`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)), helpers
and datasets. WARDEN's code is unchanged except that its compiled code
is registered under PExEasy's name and that each simulated patient draws
random numbers from a stream of its own (see
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)), so
simulations give other numbers than WARDEN's, and that a simulation
stops with an error when a patient has more than 100,000 events in a
strategy. `system.file("COPYRIGHTS", package = "PExEasy")` lists the
files that come from WARDEN and the methods PEx Easy reimplements from
other work, and `citation("PExEasy")` cites both packages.

## See also

Useful links:

- <https://github.com/aaqibsh/PExEasy>

- <https://pexeasy.ipen.page/>

- Report bugs at <https://github.com/aaqibsh/PExEasy/issues>

## Author

**Maintainer**: PEx Easy maintainer <support@ipen.page>

Authors:

- Javier Sanchez Alvarez (author of WARDEN, whose code is included)
  \[copyright holder\]

Other contributors:

- Gabriel Lemyre (contributor to WARDEN) \[contributor\]

- Valerie Aponte Ribero (contributor to WARDEN) \[contributor\]
