# The project's notes

Kept in the open so that anyone can see how PExEasy is built and why. None
of it is in the R package or on the website.

| File | What it is |
|---|---|
| [STATUS.md](STATUS.md) | One page: where things stand, the plan, known bugs and limits |
| [progress.md](progress.md) | The current plan, round by round, and the tests changed for the owner's review |
| [testing.md](testing.md) | The test framework: which checks run when |
| [decisions/](decisions/README.md) | One file per decision: the choice, the alternatives, why, when to revisit (`tools/dev/decisions.R`) |
| [function-index.md](function-index.md) | Every function of `R/` with its lines and a one-line summary (lines kept by `tools/dev/function_index.R`) |
| [MASTER.md](MASTER.md) | The master list of work: open, checks, after the release, gaps, cancelled, done; [master/](master/) builds its page |
| [calls.md](calls.md) | Claude's calls on the open points, made under the owner's delegation (D232) |
| [meta-analysis-requirements.md](meta-analysis-requirements.md) | What PExEasy would need from a separate meta-analysis tool |
| [reports/](reports/README.md) | Drafts of the reports to other packages' authors and the question to NICE's DSU, for the owner to send at once (T22, T26) |
| [release-steps.md](release-steps.md) | The owner's steps at the release: names, Excel and Word, GitHub and Zenodo, R-universe, the mails |
| [paper/](paper/paper.md) | The draft of the paper describing PExEasy (item 104) |
| [surveys/](surveys/) | Two surveys comparing PExEasy with other modelling tools: their protocols, data and reports |
| [archive/](archive/) | The long logs up to 28 December 2026: the progress log and the first plan |

Side chats write their notes in `dev/side-<topic>.md` (AGENTS.md).
