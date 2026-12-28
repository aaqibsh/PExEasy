# PExEasy: health economic models without code

PExEasy builds, checks and analyzes the decision models that health
technology assessment needs (Markov models, partitioned survival models,
decision trees and patient-level simulations) without code, in a browser
app
([`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md))
or with R functions (start with
[`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md),
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) and the
article *PExEasy*), with every result reproducible in R. The article
*About PExEasy* on the package's website gives its status, how data is
handled, where to report problems, its license and what it is built
with.

## Credits

The app is built with shiny, bslib and jsonlite, its compiled parts with
Rcpp, and the web version runs on webR and Shinylive. PExEasy
reimplements published methods (of flexsurv, mgcv, voi, heemod, and
Guyot and colleagues) and is checked against eleven R packages in the
validation article.

Patient-level simulation is one of the things PExEasy does. For it,
PExEasy built its own model format, checks, app pages, builder and
analyses, and to run the events it adapted the engine of WARDEN 2.0.6
(Workflows for Health Technology Assessments in R using Discrete
EveNts), by Javier Sanchez Alvarez, with contributions from Gabriel
Lemyre and Valerie Aponte Ribero, under the GNU General Public License
(version 3 or later), rather than writing one: PExEasy includes its
discrete event simulation engine
([`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)), helpers
and datasets. PExEasy corrected errors in the engine's draws of times to
events (such as
[`rcond_gompertz()`](https://pexeasy.ipen.page/reference/rcond_gompertz.md),
[`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md) and
[`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)), in
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
[`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and in
its summaries of probabilistic results (such as
[`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)); gave
each simulated patient a random number stream of its own (see
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)), so
simulations give other numbers than WARDEN's; checks values before they
reach the engine; and stops a simulation when a patient has more than
100,000 events in a strategy. WARDEN's authors are listed as copyright
holder and contributors of the code PExEasy includes; they have not
reviewed PExEasy. PExEasy builds on tested tools wherever it can, and
credits each one.

`system.file("COPYRIGHTS", package = "PExEasy")` lists the files that
come from WARDEN, what changed in them, and the methods PExEasy
reimplements, and `citation("PExEasy")` cites PExEasy and WARDEN.

## See also

Useful links:

- <https://github.com/aaqibsh/PExEasy>

- <https://pexeasy.ipen.page/>

- Report bugs at <https://github.com/aaqibsh/PExEasy/issues>

## Author

**Maintainer**: PExEasy maintainer <support@ipen.page>

Other contributors:

- Javier Sanchez Alvarez (author of WARDEN, from which PExEasy's
  simulation engine is adapted) \[contributor, copyright holder\]

- Gabriel Lemyre (contributor to WARDEN) \[contributor\]

- Valerie Aponte Ribero (contributor to WARDEN) \[contributor\]
