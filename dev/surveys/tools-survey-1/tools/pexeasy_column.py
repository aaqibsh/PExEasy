"""PExEasy's own column for the tools comparison.

Rated from the package itself (its functions and decisions), not by the
survey, with the survey's rules: Yes, Partial, No, Not verified, plus
"Out of scope" for what PExEasy leaves out on purpose. Writes
dev/surveys/tools-survey-1/tools-comparison-pexeasy.csv, and for the comparison page
dev/surveys/tools-survey-1/tools/features.csv (the features in order, with their codes) and
dev/surveys/tools-survey-1/tools/tools.csv (each tool's group).

Run: python3 -I dev/surveys/tools-survey-1/tools/pexeasy_column.py
"""
import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from data_meta import AREAS, FEATURES, TOOLS  # noqa: E402

Y, P, N, OUT = "Yes", "Partial", "No", "Out of scope"

R = {
    "A01": (Y, "pex_model(type = \"decision_tree\") (D119)", "Built by hand or step by step in the app (D202)."),
    "A02": (Y, "pex_model(), pex_run()", ""),
    "A03": (Y, "formulas of cycle and age", "Probabilities can depend on the cycle, the age or a lookup table such as a life table."),
    "A04": (Y, "cycle_in_state (D54)", "Time in state tracked by tunnel states made for you."),
    "A05": (Y, "pex_settings(transitions = \"rates\") (D186)", "Yearly rates turned into probabilities by the matrix exponential."),
    "A06": (Y, "pex_model(type = \"psm\") (D62)", ""),
    "A07": (Y, "pex_microsim()", "A Markov model run person by person; patient-level simulations also run on the simulation engine."),
    "A08": (Y, "pex_model(type = \"des\") (D86)", "PExEasy's simulation engine, adapted from WARDEN; it also runs in the browser (D181)."),
    "A09": (Y, "resources of a simulation (D90)", "Resources the patients share, with queues."),
    "A10": (OUT, "", "Infectious disease and transmission models are left out on purpose."),
    "A11": (Y, "pex_budget_impact() (D72, D94, D206, D214, D222)", ""),
    "A12": (Y, "pex_sequence_model() (D230)", ""),
    "A13": (Y, "settings$arrival (D330); pex_budget_impact() (D72, D222)", "Patients who arrive over time in a simulation, discounted and counted on the analysis's clock and meeting at shared resources; new cohorts each year in the budget impact."),
    "B01": (Y, "parameters table", "Base value, distribution, SE, DSA range and source of each parameter (D234)."),
    "B02": (Y, "pex_set_distribution() (D256)", ""),
    "B03": (Y, "pex_set_distribution() (D256)", ""),
    "B04": (Y, "pex_set_distribution() (D256)", ""),
    "B05": (Y, "pex_set_distribution() (D256)", ""),
    "B06": (Y, "pex_set_distribution() (D256)", ""),
    "B07": (Y, "pex_set_distribution() (D256)", ""),
    "B08": (Y, "beta-PERT (D194)", ""),
    "B09": (Y, "Dirichlet groups (D183)", ""),
    "B10": (Y, "truncated normal, gamma and lognormal (D209, D329)", "Beta, uniform, triangular and PERT are bounded already."),
    "B11": (Y, "correlations (D53, D65, D208); pex_set_covariance()", "Gaussian copula with Pearson or rank correlations, or a covariance matrix."),
    "B12": (Y, "pex_set_samples() (D127); pex_psa() (D137)", "Sets of samples from files, such as MCMC or NMA output, drawn by rows."),
    "B13": (Y, "lookup tables", ""),
    "B14": (Y, "pex_add_life_table() (D191, D225)", "Life tables of 237 countries (UN WPP 2024); risk of death held at least the general population's."),
    "B15": (Y, "pex_add_utility_norms() (D226)", "UK EQ-5D population norms by age and sex."),
    "B16": (Y, "pex_fit_survival() (D75); pex_survival_fit() (D74)", "Seven distributions fitted in base R, or flexsurv fits read in; app page 6a (D77)."),
    "B17": (Y, "pex_fit_survival() (D112)", ""),
    "B18": (Y, "pex_fit_survival() (D111); flexsurvcure fits (D110)", ""),
    "B19": (Y, "pex_average_curves() (D253)", "Weights from AIC or BIC, or the best fit; curve scenarios with pex_add_curve_scenarios() (D254)."),
    "B20": (Y, "the app's digitizer (D128)", "Axes and points clicked or traced by color; the image stays in the browser."),
    "B21": (Y, "pex_reconstruct_ipd() (D76)", "Guyot's algorithm, cross-checked against its published code."),
    "B22": (Y, "waning_hr()", "Also in the step-by-step builder."),
    "B23": (Y, "pex_calibrate() (D101, D205, D250, D326)", "Nelder-Mead or Brent, and Bayesian by sampling-importance-resampling; patient-level simulations too."),
    "B24": (Y, "pex_inflate(), pex_convert_currency() (D228)", ""),
    "B25": (Y, "pex_settings(correction) (D193)", "Trapezoid, start, end or Simpson's rule."),
    "B26": (Y, "pex_settings(); pex_apply_preset() (D190, D328)", "Reference cases of 20 HTA bodies."),
    "B27": (Y, "pex_settings(discount_after) (D249)", "Rates that change after some years, as in France, Norway and the UK Green Book."),
    "C01": (Y, "pex_icer(), pex_plot_frontier() (D51)", ""),
    "C02": (Y, "summary(); pex_submission_tables() (D321)", "Incremental net monetary and net health benefit."),
    "C03": (Y, "pex_run_dsa(), pex_plot_tornado()", ""),
    "C04": (Y, "pex_threshold(), pex_thresholds() (D49)", ""),
    "C05": (Y, "pex_twoway() (D52, D203)", ""),
    "C06": (Y, "pex_run_scenarios() (D47)", ""),
    "C07": (Y, "pex_run_psa(), pex_plot_ce_plane() (D53)", ""),
    "C08": (Y, "pex_ceac(), pex_plot_ceac()", ""),
    "C09": (Y, "pex_plot_ceac()", "The acceptability frontier on the acceptability curves."),
    "C10": (Y, "pex_expected_loss() (D66)", ""),
    "C11": (Y, "pex_evpi()", ""),
    "C12": (Y, "pex_evppi() (D50, D69, D93, D246)", "Regression for single parameters and groups, over thresholds too."),
    "C13": (Y, "pex_evsi() (D106, D247)", ""),
    "C14": (Y, "pex_enbs() (D107, D109, D213)", ""),
    "C15": (Y, "Latin hypercube sampling (D196)", ""),
    "C16": (Y, "pex_run_subgroups() (D87, D187, D220)", ""),
    "C17": (Y, "pex_dcea() (D229)", ""),
    "C18": (Y, "pex_severity() (D223)", ""),
    "C19": (Y, "pex_budget_impact(), pex_uptake() (D206)", ""),
    "C20": (Y, "pex_headroom(), pex_price_curve()", "The highest price that could be cost-effective, and the probability of being cost-effective at each price."),
    "C21": (Y, "pex_mcda() (D316)", "Linear value functions and weights, the simplest form."),
    "C22": (Y, "pex_trial_cea(), pex_qaly_auc() (D313, D314)", "Bootstrap within arms and regression on baseline utility."),
    "C23": (Y, "pex_convergence() (D57)", ""),
    "C24": (Y, "pex_verify() (D224), pex_validate() (D67)", ""),
    "D01": (Y, "pex_plot_*()", "PNG, SVG or PDF downloads under every plot in the app (D257)."),
    "D02": (Y, "pex_report(), pex_methods() (D48, D84, D212)", "HTML and Word."),
    "D03": (Y, "pex_write_xlsx() (D227)", "Inputs, results and PSA samples as values; a live Excel model is planned."),
    "D04": (Y, "pex_slides() (D323)", ""),
    "D05": (Y, "pex_to_r_script(), pex_write_json(), pex_to_link() (D73)", ""),
    "D06": (Y, "pex_cheers(), pex_philips(), pex_advishe() (D189, D319)", ""),
    "D07": (Y, "pex_submission_tables() (D321)", ""),
    "D08": (Y, "pex_lay_summary() (D320)", ""),
    "D09": (Y, "pex_diagram_svg()", "State-transition, event and tree diagrams; a model can be drawn with the mouse (D312)."),
    "E01": (Y, "run_pexeasy(); the website", "A guided view and a step-by-step builder."),
    "E02": (Y, "the R package", ""),
    "E03": (Y, "the website (D43, D181, D327)", "webR in the browser, simulations included; works offline after the first visit."),
    "E04": (Y, "R and any modern browser", ""),
    "E05": (Y, "GPL (>= 3)", ""),
    "E06": (Y, "free", ""),
    "E07": (P, "pex_to_link() (D73), pex_add_note() (D325)", "Models shared as files or links; reviewers' notes kept in the model; no shared online workspace."),
    "E08": (Y, "undo and redo; pex_changes(), pex_compare_versions() (D80)", ""),
    "E09": (Y, "pex_read_xlsx(), pex_read_csv(), pex_read_heemod() (D322)", ""),
    "E10": (P, "the validation article", "7,354 numbers agree with WARDEN, heemod, hesim, flexsurv, dampack, BCEA, voi, rdecision and others; not yet in a peer-reviewed paper."),
    "E11": (Y, "help pages, articles, the app's guide", ""),
    "E12": (Y, "pex_exercises() (D310)", "Exercises that check each step, a guided view and 30 examples."),
    "E13": (P, "the app's menus (D231)", "Menus, titles and buttons in Spanish, French and Portuguese; full translations are not planned."),
    "E14": (Y, "run_sim_parallel() (D88, D331)", "Several cores for simulations on the desktop; on the website, a simulation's PSA runs in up to four browser workers."),
    "E15": (N, "", "A new tool: no known use in an HTA submission yet."),
}

ids = [f[0] for f in FEATURES]
missing = sorted(set(ids) - set(R))
extra = sorted(set(R) - set(ids))
if missing or extra:
    sys.exit(f"missing: {missing}; extra: {extra}")

with open(os.path.join(HERE, "..", "tools-comparison-pexeasy.csv"), "w", encoding="utf-8", newline="") as fh:
    w = csv.writer(fh)
    w.writerow(["tool", "area", "feature", "status", "source", "note"])
    for fid, short, name in FEATURES:
        status, source, note = R[fid]
        w.writerow(["PExEasy", AREAS[fid[0]], name, status, source, note])

with open(os.path.join(HERE, "features.csv"), "w", encoding="utf-8", newline="") as fh:
    w = csv.writer(fh)
    w.writerow(["id", "code", "area", "feature"])
    for fid, short, name in FEATURES:
        w.writerow([fid, short, AREAS[fid[0]], name])

with open(os.path.join(HERE, "tools.csv"), "w", encoding="utf-8", newline="") as fh:
    w = csv.writer(fh)
    w.writerow(["tool", "group"])
    w.writerow(["PExEasy", "PExEasy"])
    for t in TOOLS:
        w.writerow([t["name"], t["group"]])

counts = {}
for v in R.values():
    counts[v[0]] = counts.get(v[0], 0) + 1
print(counts)
