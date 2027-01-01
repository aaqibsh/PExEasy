# Write an interactive value dossier of a PExEasy model

Writes one web page that presents a technology's value to payers (item
256): the modeller's text on the disease and its burden, the technology,
the clinical evidence and the references, around the parts the model
fills (the economic model, its results and their uncertainty, the budget
impact), with buttons that switch the results between values of chosen
inputs. The page has no scripts, and says why at its top: it opens in
any web browser, offline, even where scripts are blocked, and can be
sent by email as it is, as nothing in it can run code or load anything
from the internet. Its results are written from the model each time the
dossier is written; the results for the inputs' other values are
computed then, in advance, and for anything else readers can follow
`link` to re-run the model.

## Usage

``` r
pex_dossier(
  model,
  file = NULL,
  dsa = NULL,
  scenarios = NULL,
  psa = NULL,
  wtp = NULL,
  link = NULL,
  title = NULL
)
```

## Arguments

- model:

  A `pex_model` without errors.

- file:

  Path of the file to write, or `NULL` to only return the page.

- dsa, scenarios, psa:

  Optional results of
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  for this model, shown in the part on uncertainty. Results that were
  run on another version of the model are refused.

- wtp:

  Thresholds for the acceptability curve of the PSA, as in
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md);
  the net monetary benefits of the inputs' results are at the model's
  threshold.

- link:

  Optional address where readers can re-run the model, such as the link
  to its Present page that the web version gives (Save and export). Such
  a link holds the model.

- title:

  The dossier's title; by default the model's name.

## Value

The HTML text, invisibly.

## Details

The model's `dossier` rows
([`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md))
choose the parts, in order: `"summary"` (key messages, with the base
case's result), `"disease"` (the disease and its burden), `"technology"`
(with the strategies compared), `"evidence"` (clinical evidence),
`"model"` (the economic model: its key points and inputs), `"results"`
(the base case and the results switched by the inputs), `"uncertainty"`
(the analyses given), `"budget"` (the budget impact, for a model with a
budget table), `"references"`, and `"custom"`, a part with a heading of
one's own. A row's `name` replaces the part's heading, and its `text`,
written as below, comes before what the model fills. A row of part
`"input"` names a parameter (in `name`) and its values (in `text`,
separated by spaces or commas, such as `2000 2278 2600`): the results
part then has a row of buttons for each input (at most three, and 200
combinations), the base case's value chosen at first, for Markov,
partitioned survival and decision tree models. Without rows, the dossier
has the parts the model fills. Rows that cannot be used are left out
with a warning, as the model's checks report them.

The text is plain text: a blank line between paragraphs, `- ` at the
start of each item of a list, `### ` at the start of a subheading, rows
between `|` for a table (the first row its header), web addresses that
start with `https://` or `http://` as links, and `**bold**` and
`*italic*`. Nothing else in it is read as markup.

Confidential parameters' values show as "Confidential", as in
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md), and
cannot be inputs; results computed with them can still reveal them, so
write a public dossier from a model with public values
([`pex_redact()`](https://pexeasy.ipen.page/reference/pex_redact.md)).

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
[`pex_precompute()`](https://pexeasy.ipen.page/reference/pex_precompute.md),
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)

## Examples

``` r
m <- pex_example("hiv")
m$dossier <- data.frame(
  part = c("summary", "disease", "results", "input", "references"),
  name = c("", "", "", "rr_comb", ""),
  text = c("Combination therapy gives **more QALYs** below the threshold.",
           "HIV infection goes through stages:\n\n- A\n- B\n- C and AIDS",
           "", "0.4 0.509 0.6",
           "Chancellor JV et al. (1997). PharmacoEconomics 12(1), 54-66."))
page <- pex_dossier(m)
if (FALSE) { # \dontrun{
pex_dossier(m, "dossier.html")
} # }
```
