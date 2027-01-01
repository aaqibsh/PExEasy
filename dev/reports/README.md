# Reports to other packages' authors (T22), and the DSU's question (T26)

Drafts for the owner to send, as the first plan's answers A2 and A3 asked
([archive/plan-2026.md](../archive/plan-2026.md)): one short, polite report
per package on the problems PExEasy's checks found in it, written on 31
December 2026 from the project's notes (decisions, `inst/COPYRIGHTS`, the
validation article). Nothing has been sent. Each can be pasted into an
email or an issue of the package's repository; add a greeting. They link
only to the website, not to the repository.

| File | Package | What |
|---|---|---|
| [warden.md](warden.md) | WARDEN 2.0.6 | The patients' related random numbers (D103) and the smaller problems corrected in PExEasy's copy |
| [dampack.md](dampack.md) | dampack | Two vignettes: the Sick and Sicker values swapped; three PSA draws the model never reads |
| [rdecision.md](rdecision.md) | rdecision 1.3.1 | Vignette SM01: a transition divided by the counts from the wrong state (6,264 for 6,276) |
| [voi.md](voi.md) | voi 1.0.3 | Help and vignette ranges that differ from the data; `pop_voi()` and `enbs()` at a discount rate of 0; `enbs()`'s standard errors |
| [flexsurv.md](flexsurv.md) | flexsurv 2.4.0 | A survival on the wrong scale in the user guide; `qllogis(log.p = TRUE)`; `rgengamma()` with some Q of 0 |
| [heemod.md](heemod.md) | heemod 1.1.1 | Two vignettes: resampled costs the states do not use; women coded 2; PSA means away from the base case |
| [hesim.md](hesim.md) | hesim 0.5.8 | The partitioned survival vignette's medical costs matched to the states in alphabetical order (D333) |
| [book-script.md](book-script.md) | The book's chemotherapy code | A file name in the wrong case in the model run that voi installs |
| [nice-dsu.md](nice-dsu.md) | NICE Decision Support Unit (T26) | Permission to include its EQ-5D-3L and 5L population norms, which state no licence (D226) |

Points beyond the first plan's list, all from the notes, which the owner may
drop: voi's `sd` and `se` columns and its squared population multiplier;
dampack's ties broken at random by `max.col()` (said to be perhaps
intended); rdecision's lognormal "LN7" (marked less certain); flexsurv's
`qllogis()` and `rgengamma()` (D180).

All the mails can go together (the owner, 1 January 2027: "We can mail all
such required things at once"): the eight reports (T22) and the question to
NICE's Decision Support Unit (T26, optional).
