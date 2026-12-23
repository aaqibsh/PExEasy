# About PEx Easy

## What PEx Easy is

PEx Easy builds, checks and analyzes decision models for health
technology assessment (HTA) without writing code: Markov models,
partitioned survival models, decision trees and patient-level
simulations. It is an app that runs in the web browser with nothing to
install, and an R package whose functions give the same results, so that
analysts who prefer code can review, script and extend every model. The
app has a guided view, which explains each step for researchers new to
these models, and an expert view, which shows every option.

## How finished it is

This is version 1.0.0, the first public release.

- **Markov models, partitioned survival models and decision trees** are
  complete in the web version and in R. Their results agree, number by
  number, with published models and with 11 other R packages: see [the
  validation
  article](https://pexeasy.ipen.page/articles/pexeasy_validation.md).
- **Patient-level simulations** are built, checked and saved in both
  versions, but run only in R: in the web version, *Run simulation*
  gives the model file and an R script to run on your computer. Their
  engine is WARDEN’s, checked against exact results and against hesim
  and flexsurv.

Known limitations:

- Costs are entered per cycle and utilities per year: a yearly cost in a
  model with monthly cycles must be divided by 12. A unit for each cost
  is planned.
- Large analyses, such as a probabilistic analysis of thousands of
  samples of a large model, take longer in the web version than in R on
  your computer.
- WARDEN’s own functions, used directly in R, keep some problems of
  WARDEN 2.0.6: the normal draws of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) and
  the direction of its `beta_tx`, the times that
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) gives
  for curves other than the exponential, and
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
  the probabilistic ICERs among its summaries. PEx Easy’s own models
  refuse them, warn about them or do not use them. `DECISIONS.md` in the
  repository describes them (D114 to D116), and an update will correct
  them.

Each version’s changes are listed in the
[news](https://pexeasy.ipen.page/news/index.md).

## Your data

**The web version** runs in your browser: R and the app run inside the
page, whose files come from GitHub Pages, which hosts this website. The
models, files and figures you open (model files, patient data, a figure
of a Kaplan-Meier curve) are read in your browser and are not sent
anywhere. Nothing is kept when you close the page, so save your model as
a file first. The app keeps one cookie, `pexeasy_view`, for your choice
of the guided or the expert view.

A link to a model holds the whole model, including any patient data in
it, after the `#` sign, which browsers do not send to the website.
Anyone who has the link can open the model, and the app says so before
you copy one.

GitHub records the IP address of each visit to the website for security,
as its [documentation of GitHub
Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/about-github-pages#data-collection)
says. The home page also shows the status of the package’s checks, an
image that comes from GitHub.

**In R on your computer**, PEx Easy and its app run there, and nothing
is sent anywhere. **When an organization hosts PEx Easy on its own
server**, the models are computed on that server, under that
organization’s rules.

## Using the results

PEx Easy comes with no warranty, as its license says. Its results are
only as good as the model and its inputs. The app’s checks, warnings and
checklist find common mistakes, not every mistake: check the model, its
inputs and its results, and have them checked by someone who knows the
methods, before they inform a decision such as a submission to an HTA
body. [The validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.md) shows
what has been checked and how.

PEx Easy models populations for health technology assessment. It is not
meant for decisions about the care of individual patients.

## Report a problem

**In public**, in [GitHub’s
Issues](https://github.com/aaqibsh/PExEasy/issues): choose *Report a
problem* or *Suggest an improvement*. Anyone can read them, and writing
one needs a free GitHub account. Never post patient data, confidential
prices or confidential models there: show the problem with an example
([`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md))
or with a copy of the model whose numbers are made up.

**In private**, for anything that cannot be public: Write to
<support@ipen.page>.

Please give the version (in the app, *Help* \> *About PEx Easy*; in R,
`packageVersion("PExEasy")`), whether you used the web version, the app
in R or the R functions, and the steps that lead to the problem.

## Who made PEx Easy

PEx Easy was made by Claude, from the ideas of Muhammad Aaqib Shamim. It
includes the code of
[WARDEN](https://CRAN.R-project.org/package=WARDEN), by Javier Sanchez
Alvarez, with contributions from Gabriel Lemyre and Valerie Aponte
Ribero, who are credited as its authors. They have not made or reviewed
PEx Easy, and the changes PEx Easy makes to WARDEN’s code are its own.

## License and credits

PEx Easy is free software under the [GNU General Public
License](https://pexeasy.ipen.page/LICENSE.md), version 3 or later, as
WARDEN is: you can use, share and change it under its terms.

- [WARDEN](https://CRAN.R-project.org/package=WARDEN) 2.0.6 runs PEx
  Easy’s patient-level simulations. PExEasy includes its code, changed
  so that each simulated patient draws random numbers from a stream of
  its own, which gives other numbers than WARDEN’s, and so that a
  simulation stops with an error when a patient has more than 100,000
  events in a strategy.
- PEx Easy reimplements methods published by others, so that it also
  runs in a browser: the reconstruction of patient data from
  Kaplan-Meier curves of Guyot and colleagues (2012), the regression
  splines of mgcv for the EVPPI of Strong and colleagues (2014), the
  correlated draws of heemod and the survival distributions of flexsurv.
  [COPYRIGHTS](https://github.com/aaqibsh/PExEasy/blob/main/inst/COPYRIGHTS)
  gives the details.
- The app is built with shiny, bslib and jsonlite, and the web version
  runs R in the browser with [webR](https://docs.r-wasm.org/webr/) and
  [Shinylive](https://posit-dev.github.io/r-shinylive/).

## Cite PEx Easy

`citation("PExEasy")` in R gives the citations of PEx Easy and WARDEN,
as does the [authors page](https://pexeasy.ipen.page/authors.md).

## Running PEx Easy on a server

The web version needs no server: it is a folder of files that any web
host can serve (`tools/build_pexeasy_web.R` in the repository builds
it). To run the app in R on a Shiny server instead, deploy
`inst/pexeasy/app.R`, which calls
[`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md),
where PExEasy is installed.

Anyone who can open the app can open a model file or a link. PEx Easy
refuses files and links that are malformed, nested too deeply or too
large once unpacked, and stops a simulation with an error when a patient
has more than 100,000 events in a strategy. A model can still be large
enough to compute for minutes, such as hundreds of states over thousands
of cycles, or ask for more memory than the server has. Set a limit on
the time and the memory of each R process, and give each session a
process of its own where the server allows it (at most one connection
per process), so that one model cannot slow down the others.
