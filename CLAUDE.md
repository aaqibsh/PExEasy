# CLAUDE.md

@AGENTS.md
@dev/STATUS.md

## For Claude only

- **Cloud container.** `Rscript` is R 4.3.3; write scripts in the scratchpad
  rather than long `-e` commands. The locale is C, so also run tests with
  `LANG=C.UTF-8`. Packages for the cross-check go in scratch libraries;
  several cores need a scratch install (`R_LIBS`) and
  `test_file(load_package = "installed")`. `devtools::test()` stops after 10
  failures: call `testthat::set_max_fails(Inf)` first.
- **GitHub** only through `gh api` (REST). Commit messages end with the
  session's attribution lines and name no model anywhere else.
- **Private pages** (artifacts: say "created" or "updated", never
  "published"). The master list, slug 911277d9-3015-450e-8ac9-9033326a3c01:
  after a change to dev/MASTER.md, `Rscript dev/master/build.R`, then
  publish_files with `index.html` from dev/master/index.html and the
  base_version from get_artifact. The test framework, slug
  685c2ef1-a6b9-41ec-91f1-3b64b5cb5c76.
- **The owner's choices.** Decisions marked [discuss] are the owner's to
  weigh; Claude's calls on them are in dev/calls.md (D232). Testing waits for
  the testing pass or the release unless the owner asks (D157, D379).
