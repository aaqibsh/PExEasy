# Contributing to PExEasy

Thank you for helping. PExEasy is free and open source, and help of every
kind is welcome: reports of problems, ideas, corrections to the
documentation, examples and code.

## Report a problem or suggest an idea

Use [GitHub's Issues](https://github.com/aaqibsh/PExEasy/issues) and pick a
form: *Report a problem* or *Suggest an improvement*. Issues are public:
never post patient data, confidential prices or confidential models. For
anything private, write to [support@ipen.page](mailto:support@ipen.page);
for a security problem, follow
[SECURITY.md](https://github.com/aaqibsh/PExEasy/blob/main/.github/SECURITY.md).

## Before you write code

For anything more than a small fix, open an issue first, so that we can
agree on the approach before you spend time on it. The labels *good first
issue* and *help wanted* mark good places to start.

## Set up

1. Install R 4.1 or later and the tools that build packages with C++
   (Rtools on Windows, the Xcode command line tools on macOS).
2. Clone the repository: `git clone https://github.com/aaqibsh/PExEasy`.
3. In R, from the repository's folder:

   ```r
   install.packages("devtools")
   devtools::install_deps(dependencies = TRUE)
   devtools::load_all()
   run_pexeasy()   # opens the app
   ```

[AGENTS.md](https://github.com/aaqibsh/PExEasy/blob/main/AGENTS.md) describes the
layout of the code, the commands and the rules: read it first. The website's
[guide for developers](https://pexeasy.ipen.page/articles/developers.html)
explains how to add an analysis, a plot or an example, and
[dev/](https://github.com/aaqibsh/PExEasy/blob/main/dev/README.md) holds the
project's notes and decisions.

## The rules in short

- Base R where it can. Ask in an issue before adding a package: the web
  version can use only shiny, bslib and jsonlite.
- The base pipe `|>`, and `\(x)` for one-line functions. Exported functions
  start with `pex_`, internal helpers with `.pex_`.
- New code comes with tests in `tests/testthat/test-<file>.R`. A function
  users call has roxygen documentation and a place in `_pkgdown.yml`. A
  change users can see has a bullet in NEWS.md
  (`Rscript tools/dev/news.R "..."`).
- UK English (organise, analyse, colour), and sentence case for headings.
- Out of scope: infectious-disease and transmission models.

## Pull requests

1. Fork the repository and make a branch from main.
2. Make one focused change, and run the tests of the files you changed, for
   example `devtools::test(filter = "pex_model")`.
3. Run `devtools::document()` and `Rscript tools/dev/checks.R`.
4. Open a pull request into main and fill in its template. Its check builds
   the website and opens the app in a browser; it must pass.
5. A maintainer reviews it and merges it.

By contributing, you agree that your contribution is licensed under the
project's licence, the GNU General Public License, version 3 or later.

## Code of conduct

Please follow the
[code of conduct](https://github.com/aaqibsh/PExEasy/blob/main/.github/CODE_OF_CONDUCT.md).
Report anything that breaks it to [support@ipen.page](mailto:support@ipen.page).
