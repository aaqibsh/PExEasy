# Brief: rating PExEasy against the master feature list (step 4, PExEasy's row)

Read `PROTOCOL.md` in this folder first. You rate one tool, PExEasy (the R
package and browser app in this repository), against the rows of
`master-features.csv` whose area letters your task names, by the same rules
the other tools were marked by. Another agent rates the other areas.

## Evidence to use
The repository at /home/user/PExEasy: the R code (`R/`), its documentation
(roxygen in the code and `man/`), the app's code (`R/pex_app*.R`,
`inst/pexeasy/www/`), `NEWS.md`, `DECISIONS.md`, `.claude/CLAUDE.md` (a
summary of the features) and `.claude/function_index.md` (every function with
a one-line summary). Confirm each mark in the code or its documentation; the
summaries are a map, not proof. Do not run long analyses; reading code and
documentation is enough, with a quick R call only to settle a doubt.

## Marks
- Yes: the package documents and implements the capability (cite the
  exported function, app page or setting, and the file).
- Partial: possible only in a limited form or with substantial manual work;
  say what is missing. As for the other tools, a capability that needs the
  user's own programming beyond calling PExEasy's documented functions, or
  a separately installed package other than those PExEasy's app needs, is
  Partial.
- No: PExEasy does not have it. Be strict: a feature that only a related
  capability approaches is No or Partial, not Yes.
- Out of scope: only for infectious-disease or transmission features, which
  PExEasy leaves out on purpose. Evidence synthesis and network
  meta-analysis are a separate project: mark them No with that note.
In R, Yes means a documented function; whether the browser app offers it too
goes in the note ("app and R" or "R only").

## Output
`work/pexeasy_<part>.csv` (your task names the part): `master_id, mark,
evidence, note`, one row per master feature of your areas, where `evidence` names the function, setting or app page and
its file (and a decision number such as D223 when one records it).

## Final message
The counts of Yes, Partial, No and Out of scope, the master features you found
hardest to judge (one line each), and the file path. Keep it short.
