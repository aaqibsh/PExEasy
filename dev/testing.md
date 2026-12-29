# Tests and checks

Most checks run only before a new version. Day to day, one automatic check
keeps the live website working; everything else waits for the release of a
new version, where it all runs at once (D157, D379).

The owner, 24 December 2026: "Please keep on developing with very minimal
test ... just do the testing later"; "keep validations minimal, paperwork just
as much as required, and you take decisions". On 28 December 2026: "Suggest a
minimal test framework (most tests only before new version release ...)".
And on 28 December 2026: "don't start tests yet, planned for later once we
finalise the website especially including looks and all, just let things
come online now as and when they are changed". So the testing pass comes
after the website, its look included, is final (D381).

## The five stops

| Stop | When | Who | Time | What runs |
|---|---|---|---|---|
| While building | Every change | Claude | Seconds | The changed code runs once on an example. For an engine change, every example runs before and after, and the results must be identical. Tests are written with the code, not run. |
| Every pull request | Each round | GitHub | About 12 minutes | The website is built (site, app and browser engine) and opened in a browser with an example. If this fails, the round cannot be merged. |
| Merge into main | Each round | GitHub | About 12 minutes | The same build and browser check, then the live site is published. If this fails, the live site stays as it was. |
| Before a new version | Each release | Claude and the owner | About a day, plus fixes | All the tests, R CMD check on three systems, the cross-check against 11 packages, the browser check in three browsers, reviews, and the checks only people can do. |
| After a release | Each release | Automatic and Claude | Minutes | The live site checked, the R-universe build confirmed and the DOI recorded. |

## Which check runs at which stop

| Check | While building | Pull request | Merge (live) | Before a version | After a release |
|---|:-:|:-:|:-:|:-:|:-:|
| Quick run of the changed code | yes | | | | |
| Before-and-after results (engine changes) | yes | | | | |
| Website build: site, app, browser engine | | yes | yes | yes | |
| Browser check: the app opens with an example | | yes | yes | yes | yes |
| All tests, about 1,900, in two locales | | | | yes | |
| R CMD check on Linux, Windows and macOS | | | | yes | |
| Cross-check against 11 packages (7,354 numbers) | | | | yes | |
| Full browser check in Chrome, Firefox and Safari, against R | | | | yes | |
| Code review and security review | | | | yes | |
| People checks: Excel, Word, a phone, a screen reader, HTA values | | | | yes | |
| Pilot with other modellers | | | | 1.0 only | |
| R-universe build and DOI | | | | | yes |

A full testing pass can also run at any time the owner asks, for example
before showing the tool to someone.

## What each check finds

| Check | What it finds | Time | Who |
|---|---|---|---|
| Quick run of the changed code | Mistakes in the code just written | Seconds | Claude |
| Before-and-after results | An engine change that moves any result | Minutes | Claude |
| Website build | Anything that stops the site, the app or the browser engine from building, as on 26 December | About 12 minutes | GitHub |
| Browser check, one example | An app that does not open, or shows the wrong results for the HIV example | Part of the build | GitHub |
| All tests | Broken features: about 1,900 checks of results, messages and saved files | About an hour | Claude |
| R CMD check | Problems installing or running the package on each system | About an hour each | GitHub |
| Cross-check | Results that differ from 11 established packages, such as heemod, hesim and voi | Several hours | Claude |
| Full browser check | The website giving different numbers from R, in three browsers | About an hour | Claude |
| Code and security reviews | Bugs and risks a careful reader can spot | A few hours | Claude |
| People checks | What only a person can judge: files open, the phone layout, a screen reader | About an hour | The owner and Claude |
| Pilot | Whether other modellers can build a model and trust it | Days | Other modellers |
| R-universe build and DOI | That the release installs and can be cited | Minutes | Automatic |

## What we give up, and how we limit it

A problem made between releases is found at the next release, together with
the others, in one bigger round of fixes. To limit it:

- Release more often: a new version every 4 to 8 weeks, or after each big
  group of features.
- The pull request's check keeps the live site working every day.
- A full testing pass any time the owner asks.
- Claude says when more than about 150 changes have built up since the last
  full run.

## Before each release, in order

1. No new features until the release is out.
2. All tests in two locales (`LANG=C.UTF-8` and the default). Failures are
   fixed in the code, not the tests; any changed test is listed for the
   owner in [progress.md](progress.md).
3. R CMD check on Linux, Windows and macOS (the workflows `R-CMD-check.yaml`
   and `R-CMD-check-macos.yaml`, started by hand).
4. The cross-check against the 11 packages (`tools/pex_crossvalidate.R`),
   with its large runs; the validation article updated.
5. The full browser check in three browsers, against R
   (`Rscript tools/check_pexeasy_web.R`, or `pkgdown.yaml` started by hand
   with check "full"), and `check-live.yaml` once published.
6. Code review and security review of everything since the last release.
7. People checks: the owner opens the Excel and Word files and tries a
   phone; Claude checks LibreOffice, a screen reader and the HTA values.
8. Version number, the changelog's section, tag and DOI; then the
   after-release checks.

## Changed tests

A test is never changed to make broken code pass. A test may change when a
recorded decision changes its expected result, or for a rename or wording;
each such change is listed in the commit and in [progress.md](progress.md)'s
"Changed tests" for the owner's review.
