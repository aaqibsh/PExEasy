# AGENTS.md

Guidance for everyone who works on PExEasy's code, people and AI coding
assistants alike. Claude reads it through CLAUDE.md. Contributors start with
[.github/CONTRIBUTING.md](.github/CONTRIBUTING.md).

## What PExEasy is

PExEasy 1.0.0 (not yet released) builds, checks and analyses the decision
models that health technology assessment (HTA) needs, in the browser, free,
with every result reproducible in R. It is an R package whose point-and-click
app (shiny, bslib) also runs as a static web app (Shinylive and webR) at
https://pexeasy.ipen.page. Model types: decision trees, Markov cohort models,
partitioned survival models and patient-level simulations, which run on
PExEasy's simulation engine (WARDEN 2.0.6's code, adapted and credited in
`inst/COPYRIGHTS`); also networks and influence diagrams, system dynamics and
access to care. Users: health economists first, later non-experts.

## Map

| Path | What it holds |
|---|---|
| `R/pex_*.R` | PExEasy: model, engine, analyses, files, reports; the app in `pex_app_*` |
| other files of `R/` | The simulation engine (WARDEN's code): `run_sim*.R`, `run_engine*.R`, `input_f.R`, ... |
| `src/` | C++: WARDEN's event queue and resources; PExEasy's `pex_signals.cpp`, `pex_crypto.cpp` |
| `inst/pexeasy/` | The app's JavaScript and CSS (`www/pex-grid.js`, `pex-app.js`, `pex-web.js`) |
| `tests/testthat/` | `test-pex_<name>.R` for `R/pex_<name>_f.R`; WARDEN's own tests |
| `vignettes/articles/` | The website's articles: guide, features, examples, validation, developers |
| `pkgdown/`, `_pkgdown.yml` | The website |
| `tools/` | The web build, the web checks, the cross-check against other packages, screenshots |
| `tools/dev/` | Developer scripts: function index, decisions, NEWS bullets, checks |
| `dev/` | Project notes ([dev/README.md](dev/README.md)): status, plan, test framework, decisions, function index, master list |
| `.github/` | Workflows, issue forms, contributing guide, code of conduct, security policy |

## Commands

From the repository's root, with R 4.1 or later:

```
Rscript -e "devtools::load_all(); code"                # run code
Rscript -e "devtools::test(filter = 'pex_model')"      # the tests of one file
Rscript -e "devtools::document()"                       # after a roxygen change
Rscript tools/dev/checks.R                              # before each commit
Rscript tools/dev/function_index.R                      # after adding or moving functions
Rscript tools/dev/decisions.R new "Title"               # record a decision
Rscript tools/dev/news.R "Bullet text (#12)."           # a NEWS.md bullet in its place
Rscript tools/dev/uk_spelling.R check [files]           # US spellings (UK English, D382)
Rscript tools/build_pexeasy_web.R docs/app              # the web app
```

In a C locale, run tests with `LANG=C.UTF-8` too. After a C++ change, run
`Rcpp::compileAttributes()`. Use roxygen2 7.3.2: a newer one rewrites every
Rd file.

## The owner's rules

Kept word for word from the owner's instructions. Where they name a file
that has moved, read the new place: `.claude/CLAUDE.md` is now this file,
CLAUDE.md and [dev/STATUS.md](dev/STATUS.md); `progress.md` is
[dev/progress.md](dev/progress.md); the function locations are
[dev/function-index.md](dev/function-index.md). "Use US English" is
replaced by UK English (below, under Spelling; D382).

### Key commands
Be careful with segfault errors when running bash or powershell and executing R code, likely caused by either Rcpp or by very long commands (you may want to create temporary scripts instead or similar).

```
# To run code
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::load_all(); code"

# To run all tests
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::test()"

# To run all tests for files starting with {name} (e.g., 'input_f')
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::test(filter = '{name}')"

# To redocument the package
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::document()"

# To check pkgdown documentation
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "pkgdown::check_pkgdown()"

# To check the package with R CMD check
"/c/Program Files/R/R-4.2.3/bin/Rscript.exe" -e "devtools::check()"

```

### Coding

* Use the base pipe operator (`|>`) not the magrittr pipe (`%>%`) whenever possible.
* Use `\() ...` for single-line anonymous functions. For all other cases, use `function() {...}` 

### Testing

- New tests for `R/{name}.R` go in `tests/testthat/test-{name}.R`. 
- All new code should have an accompanying test.
- If there are existing tests, place new tests next to similar existing tests.
- Strive to keep your tests minimal with few comments.

### Documentation

- Every user-facing function should be exported and have roxygen2 documentation.
- Wrap roxygen comments at 80 characters.
- Whenever you add a new (non-internal) documentation topic, also add the topic to `_pkgdown.yml`. 
- Always re-document the package after changing a roxygen2 comment.
- Use `pkgdown::check_pkgdown()` to check that all topics are included in the reference index.

### `NEWS.md`

- Every user-facing change should be given a bullet in `NEWS.md`. Do not add bullets for small documentation changes or internal refactorings.
- Each bullet should briefly describe the change to the end user and mention the related issue in parentheses.
- A bullet can consist of multiple sentences but should not contain any new lines (i.e. DO NOT line wrap).
- If the change is related to a function, put the name of the function early in the bullet.
- Order bullets alphabetically by function name. Put all bullets that don't mention function names at the beginning.

### Writing

- Use sentence case for headings.
- Use US English.

### Proofreading

If the user asks you to proofread a file, act as an expert proofreader and editor with a deep understanding of clear, engaging, and well-structured writing. 

Work paragraph by paragraph, always starting by making a TODO list that includes individual items for each top-level heading. 

Fix spelling, grammar, and other minor problems without asking the user. Label any unclear, confusing, or ambiguous sentences with a FIXME comment.

Only report what you have changed.

### Workflow Guidance

Populate and maintain .claude/CLAUDE.md within the with all relevant project-wide context so you can resume work efficiently without me repeating context each session. Include:
- Project summary & active features
- Tech stack
- Location of all functions in each file within R/ folder for easy retrieval with a one line summary
- Code style & naming conventions
- Known bugs and next TODOs
- Test scenarios we haven’t completed yet (if any)
Keep it under 5k tokens total.

The workflow will always follow the following steps: 1) design, with questions, brainstorming, 2) general specifications, 3) detailed implementation plan (saved within progress.md), 4) plan-review against specs, 4) test writing, 5) implementation, 6) testing. If test fails, modify implementation until tests work (do not modify tests at this stage without my explicit permission), 7) code-review against plan.

Do not add additional dependencies without explicitly asking me so. Speed is vital in this code, make sure your implementation tries to be as efficient as possible. 

Write high quality, efficient code as if the code failing could imply human life losses. Code should be human readable and clear, avoid ai-ism and wrapping too many functions, make the code as simple and intuitive as possible while keeping the other criteria true.

## Rules decided since

- **Dependencies.** The app needs only shiny, bslib and jsonlite (Suggests).
  The web build sources `R/pex_*.R` alone, so those files name only shiny,
  bslib, jsonlite and base R's packages; desktop-only packages are reached
  through `getExportedValue()`, and a test scans for others (D113). One
  source, two builds: every change runs in R and in the browser.
- **Spelling.** UK English with -ise and -yse (organise, analyse,
  modelling, colour, centre, licence as a noun), in everything people read,
  comments and the project's records (the owner, 29 December 2026; D382).
  Names in code, proper names and the titles of published works keep their
  spelling. `Rscript tools/dev/uk_spelling.R check` lists US spellings; the
  checks look at the lines a branch adds.
- **Calls.** A choice that sets the direction or sets or shows a limit
  (leaving out, refusing or deferring a feature, numbers where live formulas
  were asked, a method whose answer differs from the app's) goes to the owner
  first, with the options and Claude's opinion; smaller calls (names, layout,
  code structure, tests, the order inside an agreed stage) Claude takes and
  lists in its report (the owner, 30 December 2026: "Opine on the direction
  defining and limit-showing things before doing, smaller calls you have to
  take and present"; D385).
- **Never.** Infectious-disease or transmission models; meta-analysis and
  evidence synthesis (a separate project); languages other than English in
  the app.
- **Safety.** Formulas are sandboxed (a whitelist of calls, no `$` or `[[`);
  saved files and simulation states are read as data, never run as code.
- **Privacy.** Models stay in the user's browser. Pushed content does not
  name the owner; the credit note reads "made by Claude, under the ideas of
  the Lab of Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of
  Pharmacology, All India Institute of Medical Sciences, Jodhpur", as on
  IPEN.Page (D383); the contact is support@ipen.page. Never commit secrets or
  `.claude/settings.local.json`.
- **Naming.** Exported functions start with `pex_` (also `run_pexeasy()`,
  `pexeasy_app()` and conversion helpers such as `rescale_prob()`); internal
  helpers with `.pex_`; Rcpp wrappers end in `_cpp`. An exported function
  that takes a model starts with `model <- .pex_read_model(model, "fn")`
  (D71). Messages name the section and the row in plain words. `sens` is the
  index of a PSA sample.
- **WARDEN's code** keeps its style; each change to it is listed in
  `inst/COPYRIGHTS`. Its deferred expressions (`add_item()`, `add_tte()`,
  `add_reactevt()`) see only the simulation's environment and the global
  one, so tests write their values into the expressions.

## A round is done when

1. The code has its tests, written with it and run once (the test
   framework below).
2. roxygen and `devtools::document()`; a new topic in `_pkgdown.yml`; a
   NEWS.md bullet for a change users see; a decision file for a real
   choice; the function index updated; [dev/progress.md](dev/progress.md)
   has the round's plan and lists any changed test; [dev/STATUS.md](dev/STATUS.md)
   says where things stand.
3. `Rscript tools/dev/checks.R` passes.
4. The round is a pull request into main whose check passes; it is merged
   with a merge commit, and the live site updates.

## Tests and checks

The full framework is [dev/testing.md](dev/testing.md) (D157, D379). While
building, the changed code runs once, and an engine change runs every
example before and after, with identical results. Every pull request into
main and every merge build the website and open the app in a browser (the
job `pkgdown`). Everything else runs before a new version: all tests in two
locales, R CMD check on Linux, Windows and macOS, the cross-check against 11
packages, the browser check in three browsers against R, code and security
reviews, the checks only people can do, and for 1.0 a pilot. A test is
never changed to make broken code pass; one changed because a recorded
decision changes its expected result, or for a rename or wording, is listed
in the commit and in dev/progress.md's "Changed tests".

## Branches and pull requests

- main is the live site: each merge publishes https://pexeasy.ipen.page.
  main takes changes only through pull requests whose check passes.
- Work happens on short-lived branches. Each round is a pull request into
  main, merged with a merge commit once its check passes. The owner's
  permission: "Commit and push to the working branch as and where required
  (permission given on 2026-12-11). Do not open pull requests, merge, or
  comment on GitHub unless asked." On 28 December 2026 the owner asked for
  pull requests that Claude merges (D379); comments on GitHub still only
  when asked.
- Previews run only by hand (Actions, `preview.yaml`).
- Side chats (D158): another chat starts its own branch from the main
  working branch, pushes only there, never merges, and writes its notes in
  `dev/side-<topic>.md`, never in `dev/decisions/`, NEWS.md,
  `dev/progress.md`, `dev/STATUS.md`, AGENTS.md or CLAUDE.md. The main chat
  merges its branch, folds the notes in and tests the parts changed.
- pkgdown publishes every Markdown file of the top folder as a page (D154),
  so the website's workflows delete AGENTS.md and CLAUDE.md from their
  checkout before they build.
