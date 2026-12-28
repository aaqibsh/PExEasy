# Status data part 2: R packages and R-based web apps. Codes: Y, P, N, ? (Not verified).
from data_status_1 import S, HTADOC, SHINYTUT, ZIN, DESNETS

CRAN = "https://cran.r-project.org/package="
REF = "https://cran.r-project.org/web/packages/{0}/refman/{0}.html"
ZIN_Y = ("Y", ZIN, "on Zorginstituut Nederland's 2022 list of accepted R packages; R models also accepted by NICE")
ZIN_P = ("P", HTADOC, "R models accepted by NICE and several agencies; package not on Zorginstituut Nederland's 2022 list")
WEB_P = ("P", SHINYTUT, "R code can be wrapped in a Shiny web app (not built in)")


def r_common(pkg, license):
    """Interface entries shared by R packages."""
    return {
        "D05": ("Y", CRAN + pkg, "models and analyses are R code"),
        "E01": ("N", CRAN + pkg, "R package (code)"),
        "E02": ("Y", CRAN + pkg, "R"),
        "E03": WEB_P,
        "E04": ("Y", CRAN + pkg, "R on Windows, macOS and Linux"),
        "E05": ("Y", CRAN + pkg, license),
        "E06": ("Y", CRAN + pkg, "free"),
        "E11": ("Y", CRAN + pkg, "reference manual and vignettes"),
    }


def fill(keys, value):
    return {k: value for k in keys}


A_ALL = ["A%02d" % i for i in range(1, 14)]
B_PARAM = ["B%02d" % i for i in range(1, 12)]          # parameter table, distributions, correlation
B_REST = ["B13", "B14", "B15", "B16", "B17", "B18", "B19", "B20", "B21", "B22", "B23", "B24", "B25", "B26", "B27"]

# ---------------------------------------------------------------- heemod
he = REF.format("heemod")
S["heemod"] = {
    **r_common("heemod", "GPL (>= 3)"),
    "A01": ("?", "", "no decision-tree feature documented"),
    "A02": ("Y", he, "define_transition(), run_model()"),
    "A03": ("Y", he, "model_time (non-homogeneous models)"),
    "A04": ("Y", he, "state_time; expand_state() creates tunnel states"),
    "A06": ("Y", he, "define_part_surv()"),
    "A11": ("P", he, "define_inflow() for budget impact populations"),
    "A13": ("P", he, "new individuals enter each cycle (define_inflow)"),
    "B01": ("Y", he, "define_psa()"),
    "B02": ("Y", he, "normal()"), "B03": ("Y", he, "beta()"), "B04": ("Y", he, "gamma()"),
    "B05": ("Y", he, "lognormal()"),
    "B06": ("P", he, "through define_distribution() with a quantile function"),
    "B07": ("Y", he, "triangle()"),
    "B08": ("P", he, "through define_distribution()"),
    "B09": ("Y", he, "multinomial() (Dirichlet)"),
    "B10": ("P", he, "through define_distribution()"),
    "B11": ("Y", he, "define_correlation()"),
    "B12": ("Y", he, "use_distribution() for MCMC output"),
    "B13": ("Y", he, "look_up()"),
    "B14": ("Y", he, "get_who_mr(): WHO mortality rates (cached for high-income countries)"),
    "B16": ("P", he, "uses flexsurv fits through define_surv_fit(); fitting is done in flexsurv"),
    "B17": ("Y", he, "define_surv_spline()"),
    "B19": ("P", he, "mix() pools survival distributions with user-chosen weights"),
    "B22": ("P", he, "join() and apply_hr() can switch or modify curves; no dedicated waning function"),
    "B23": ("Y", he, "calibrate_model(): Nelder-Mead, BFGS or L-BFGS-B"),
    "B25": ("Y", he, "counting method life-table (trapezoid), beginning or end"),
    "B26": ("Y", he, "discount() for each value"),
    "C01": ("Y", he, "compute_icer() sequential ICERs; get_frontier() efficiency frontier"),
    "C02": ("Y", he, "NMB at a threshold in compute_icer()"),
    "C03": ("Y", he, "run_dsa(); tornado plot"),
    "C07": ("Y", he, "run_psa(); cost-effectiveness plane plot"),
    "C08": ("Y", he, "acceptability_curve()"),
    "C11": ("Y", he, "EVPI plot"),
    "C12": ("P", he, "export_savi() and run_bcea() pass PSA results to SAVI or BCEA"),
    "C16": ("Y", he, "heterogeneity and demographic analysis (update_model, combine_models)"),
    "C19": ("P", he, "define_inflow(); market shares not documented"),
    "C24": ("Y", he, "check_matrix(): rows sum to 1 and probabilities lie in [0, 1]"),
    "D01": ("Y", he, "state counts (trace), tornado, CE plane, CEAC and EVPI plots"),
    "D09": ("Y", he, "transition diagram (plot of a transition matrix with diagram::plotmat)"),
    "E09": ("Y", he, "models from CSV or Excel tables (run_model_tabular)"),
    "E10": ("Y", CRAN + "heemod", "vignette reproduces exact results of the Briggs et al. textbook models"),
    "E12": ("Y", CRAN + "heemod", "vignette reproducing textbook exercises"),
    "E14": ("Y", he, "use_cluster()"),
    "E15": ZIN_Y,
}

# ---------------------------------------------------------------- hesim
hs = REF.format("hesim")
S["hesim"] = {
    **r_common("hesim", "GPL-3"),
    "A01": ("?", "", "no decision-tree feature documented"),
    "A02": ("Y", hs, "CohortDtstm"),
    "A03": ("Y", hs, "time-inhomogeneous cohort and individual models"),
    "A04": ("Y", hs, "semi-Markov (clock-reset) individual-level models"),
    "A05": ("Y", hs, "qmatrix() and expmat() (matrix exponential)"),
    "A06": ("Y", hs, "Psm (N-state)"),
    "A07": ("Y", hs, "IndivCtstm (individual-level continuous-time state transition)"),
    "A08": ("P", hs, "individual-level continuous-time simulation samples event times; not a general DES"),
    "A12": ("P", hs, "create_lines_dt() stores lines of therapy; sequencing logic built by the user"),
    "B01": ("Y", hs, "define_rng()"),
    "B02": ("Y", hs, "normal_rng()"), "B03": ("Y", hs, "beta_rng()"), "B04": ("Y", hs, "gamma_rng()"),
    "B05": ("Y", hs, "lognormal_rng()"), "B06": ("Y", hs, "uniform_rng()"),
    "B09": ("Y", hs, "dirichlet_rng()"),
    "B11": ("Y", hs, "multi_normal_rng()"),
    "B12": ("Y", hs, "custom() takes posterior samples"),
    "B16": ("P", hs, "parameters from models fitted with flexsurv and others (create_params)"),
    "B17": ("Y", hs, "spline survival distributions"),
    "B25": ("Y", hs, "trapezoid rule or left/right Riemann sums"),
    "B26": ("Y", hs, "separate discount rates in sim_qalys() and sim_costs()"),
    "C01": ("P", hs, "pairwise ICERs against a comparator (icer()), dominance flagged; no sequential frontier"),
    "C02": ("Y", hs, "NMB and incremental NMB"),
    "C07": ("Y", hs, "cost-effectiveness plane"),
    "C08": ("Y", hs, "plot_ceac()"),
    "C09": ("Y", hs, "plot_ceaf()"),
    "C11": ("Y", hs, "plot_evpi()"),
    "C16": ("Y", hs, "results by subgroup; individualized CEA (icea)"),
    "D01": ("Y", hs, "state probabilities, survival, CE plane, CEAC, CEAF and EVPI plots"),
    "E12": ("P", CRAN + "hesim", "tutorial vignettes"),
    "E15": ZIN_Y,
}

# ---------------------------------------------------------------- dampack
dp = REF.format("dampack")
S["dampack"] = {
    **r_common("dampack", "GPL-3"),
    **fill(A_ALL, ("N", CRAN + "dampack", "analyses outputs of a user's model; builds no model")),
    "B01": ("Y", dp, "gen_psa_samp()"),
    "B02": ("Y", dp, ""), "B03": ("Y", dp, ""), "B04": ("Y", dp, ""), "B05": ("Y", dp, ""),
    "B07": ("Y", dp, "triangle"), "B09": ("Y", dp, ""),
    "B10": ("Y", dp, "truncated normal"),
    "B12": ("Y", dp, "make_psa_obj() takes PSA samples from any model; bootstrap option"),
    "C01": ("Y", dp, "calculate_icers(): dominated, extended dominated; frontier plot"),
    "C02": ("Y", dp, "NMB or NHB"),
    "C03": ("Y", dp, "owsa(); owsa_tornado()"),
    "C04": ("P", dp, "owsa_opt_strat() shows where the optimal strategy changes"),
    "C05": ("Y", dp, "run_twsa_det(); twsa()"),
    "C07": ("Y", dp, "run_psa(); plot of the PSA object"),
    "C08": ("Y", dp, "ceac()"),
    "C09": ("Y", dp, "plot.ceac(frontier = TRUE)"),
    "C10": ("Y", dp, "calc_exp_loss()"),
    "C11": ("Y", dp, "calc_evpi()"),
    "C12": ("Y", dp, "regression metamodel: GAM or polynomial"),
    "C13": ("Y", dp, "calc_evsi(): GAM-based Gaussian approximation"),
    "D01": ("Y", dp, "CE plane, tornado, CEAC/CEAF, ELC, EVPI, EVPPI, EVSI plots"),
    "D09": ("N", CRAN + "dampack", "no model structure to draw"),
    "E12": ("P", CRAN + "dampack", "vignettes"),
    "E15": ZIN_Y,
}

# ---------------------------------------------------------------- BCEA / BCEAweb
bc = REF.format("BCEA")
bcw = "https://gianluca--gianlucabaio.netlify.app/books/online/bcea/chapter5"
bcbook = "https://doi.org/10.1007/978-3-319-55718-2"
_bc_scope = "post-processes supplied simulations of costs and effects"
S["bcea"] = {
    **r_common("BCEA", "GPL-3"),
    **fill(A_ALL, ("N", CRAN + "BCEA", _bc_scope + "; builds no model")),
    **fill(B_PARAM, ("N", CRAN + "BCEA", _bc_scope + "; no parameter sampling")),
    **fill(B_REST, ("N", CRAN + "BCEA", "out of scope: " + _bc_scope)),
    "B12": ("Y", CRAN + "BCEA", "designed for MCMC simulations, e.g. from BUGS or JAGS"),
    "B19": ("P", bc, "struct.psa(): weights for competing models (structural PSA)"),
    "C01": ("Y", bc, "ICER; efficiency frontier with dominance and extended dominance"),
    "C02": ("Y", bc, "expected incremental benefit (net benefit)"),
    "C03": ("N", CRAN + "BCEA", "PSA output only"),
    "C07": ("Y", bc, "cost-effectiveness plane"),
    "C08": ("Y", bc, "pairwise and multiple-comparison CEAC"),
    "C09": ("Y", bc, "CEAF"),
    "C10": ("P", bc, "opportunity loss computed; no expected loss curve plot"),
    "C11": ("Y", bc, "EVPI"),
    "C12": ("Y", bc, "evppi(): GAM, GP and INLA-SPDE regression (via voi)"),
    "C23": ("P", bcw, "BCEAweb shows MCMC diagnostics (Gelman-Rubin, effective sample size) of inputs"),
    "D01": ("Y", bc, "CE plane, CEAC, CEAF, EIB, EVPI, EVPPI and info-rank plots"),
    "D02": ("Y", bcw, "BCEAweb: modular PDF or Word reports"),
    "D09": ("N", CRAN + "BCEA", "no model structure to draw"),
    "E01": ("Y", bcw, "BCEAweb point-and-click interface"),
    "E03": ("Y", bcw, "BCEAweb online (or run locally)"),
    "E09": ("Y", bcw, "CSV from spreadsheets, BUGS/JAGS CODA files, RDS"),
    "E12": ("Y", bcbook, "book on BCEA (Baio, Berardi, Heath 2017)"),
    "E15": ZIN_Y,
}

# ---------------------------------------------------------------- voi
vo = REF.format("voi")
vobook = "https://doi.org/10.1201/9781003156109"
_vo_scope = "value-of-information package"
S["voi"] = {
    **r_common("voi", "GPL-3"),
    **fill(A_ALL, ("N", CRAN + "voi", _vo_scope + "; uses PSA output or a user's model function")),
    **fill(B_PARAM, ("N", CRAN + "voi", _vo_scope + "; uses supplied PSA samples")),
    **fill(B_REST, ("N", CRAN + "voi", "out of scope: " + _vo_scope)),
    "B12": ("Y", vo, "PSA samples from any model; import_heemod()"),
    **fill(["C01", "C02", "C03", "C04", "C05", "C06", "C07", "C08", "C09", "C10", "C15"],
           ("N", CRAN + "voi", "out of scope: " + _vo_scope)),
    "C11": ("Y", vo, "evpi()"),
    "C12": ("Y", vo, "GAM, Gaussian process, INLA-SPDE, BART, MARS, Strong-Oakley, Sadatsafavi, two-level Monte Carlo"),
    "C13": ("Y", vo, "regression, importance sampling, moment matching"),
    "C14": ("Y", vo, "enbs(), enbs_opt(); pop_voi()"),
    "D01": ("Y", vo, "EVPPI and VOI plots"),
    "D09": ("N", CRAN + "voi", "no model structure to draw"),
    "E12": ("Y", vobook, "book on VOI methods (Heath et al. 2024)"),
    "E15": ZIN_P,
}

# ---------------------------------------------------------------- survHE
sv = REF.format("survHE")
svjss = "https://doi.org/10.18637/jss.v095.i14"
_sv = "survival analysis package"
S["survhe"] = {
    **r_common("survHE", "GPL (>= 3)"),
    "A01": ("N", CRAN + "survHE", _sv),
    "A02": ("P", sv, "three_state_mm() and markov_trace() for a three-state multi-state model"),
    **fill(["A07", "A08", "A09", "A10", "A11", "A12", "A13"], ("N", CRAN + "survHE", _sv)),
    "B01": ("P", sv, "PSA draws of survival-model parameters (make.surv)"),
    **fill(["B02", "B03", "B04", "B05", "B06", "B07", "B08", "B09", "B10", "B11"],
           ("N", CRAN + "survHE", _sv + "; no general parameter table")),
    **fill(["B13", "B14", "B15", "B23", "B24", "B25", "B26", "B27"], ("N", CRAN + "survHE", "out of scope: " + _sv)),
    "B16": ("Y", sv, "exponential, gamma, gen. F, gen. gamma, Gompertz, Weibull (AFT/PH), log-logistic, lognormal; Bayesian INLA/HMC"),
    "B17": ("Y", sv, "Royston-Parmar splines (rps)"),
    "B20": ("N", sv, "digitise() takes coordinates from external digitizing software"),
    "B21": ("Y", sv, "digitise() and make.ipd() (Guyot algorithm)"),
    **fill(["C01", "C02", "C03", "C04", "C05", "C06", "C08", "C09", "C10", "C11", "C12", "C13", "C14", "C15",
            "C17", "C18", "C19", "C20", "C21", "C22"], ("N", CRAN + "survHE", "out of scope: " + _sv)),
    "C07": ("P", sv, "PSA samples of survival curves (make.surv, psa.plot); no CE plane"),
    "C16": ("P", sv, "curves for covariate profiles (make_newdata)"),
    "D01": ("P", sv, "survival, model-fit and PSA-curve plots; no CE plots"),
    "D03": ("Y", sv, "write.surv() writes survival summaries to Excel"),
    "E12": ("P", svjss, "JSS paper with worked examples"),
    "E15": ZIN_Y,
}

# ---------------------------------------------------------------- flexsurv (+ flexsurvcure)
fs = REF.format("flexsurv")
fc = REF.format("flexsurvcure")
_fs = "estimation package"
S["flexsurv"] = {
    **r_common("flexsurv", "GPL (>= 2)"),
    **fill(["A01", "A02", "A03", "A04", "A06", "A08", "A09", "A10", "A11", "A12", "A13"], ("N", CRAN + "flexsurv", _fs + "; not a CEA model builder")),
    "A05": ("P", fs, "transition probability matrices from continuous-time multi-state models (pmatrix.fs)"),
    "A07": ("P", fs, "simulates individual paths through semi-Markov multi-state models (sim.fmsm)"),
    **fill(["B01", "B02", "B03", "B04", "B05", "B06", "B07", "B08", "B09", "B10", "B11", "B12", "B13", "B15",
            "B20", "B21", "B23", "B24", "B25", "B26", "B27"], ("N", CRAN + "flexsurv", "out of scope: " + _fs)),
    "B14": ("P", fs, "relative survival with user-supplied expected hazards (bhazard)"),
    "B16": ("Y", fs, "exponential, Weibull (AFT/PH), gamma, gen. gamma, gen. F, lognormal, log-logistic, Gompertz, custom"),
    "B17": ("Y", fs, "flexsurvspline()"),
    "B18": ("Y", fc, "flexsurvcure: mixture and non-mixture cure models"),
    **fill(["C01", "C02", "C03", "C04", "C05", "C06", "C08", "C09", "C10", "C11", "C12", "C13", "C14", "C15",
            "C17", "C18", "C19", "C20", "C21", "C22"], ("N", CRAN + "flexsurv", "out of scope: " + _fs)),
    "C07": ("P", fs, "normboot.flexsurvreg() draws parameter samples for PSA"),
    "C16": ("P", fs, "covariates; standardized (marginal) survival with standsurv()"),
    "D01": ("P", fs, "survival and hazard plots"),
    "E15": ("Y", ZIN, "flexsurv and flexsurvcure on Zorginstituut Nederland's 2022 list; R accepted by NICE"),
}

# ---------------------------------------------------------------- rdecision
rd = REF.format("rdecision")
S["rdecision"] = {
    **r_common("rdecision", "GPL-3"),
    "A01": ("Y", rd, "DecisionTree"),
    "A02": ("Y", rd, "SemiMarkovModel (cohort)"),
    "A04": ("P", rd, "temporary (one-cycle) states"),
    "A05": ("N", rd, "documentation: per-cycle probabilities are estimated by the modeler; matrix exponential not applicable with temporary states"),
    "B01": ("Y", rd, "model variables with uncertainty distributions; modvar_table()"),
    "B02": ("Y", rd, ""), "B03": ("Y", rd, ""), "B04": ("Y", rd, ""), "B05": ("Y", rd, ""),
    "B09": ("Y", rd, ""),
    "B12": ("Y", rd, "EmpiricalDistribution"),
    "B25": ("Y", rd, "half-cycle correction options for populations, costs and QALYs"),
    "B26": ("Y", rd, "discount.cost and discount.utility"),
    "C01": ("P", rd, "ICERs computed in vignettes; no dominance or frontier function"),
    "C03": ("Y", rd, "DecisionTree$tornado(); tornado_plot()"),
    "C04": ("Y", rd, "DecisionTree$threshold()"),
    "C07": ("Y", rd, "PSA by sampling model variables (vignettes); CE plane drawn by the user"),
    "D01": ("P", rd, "tree drawings and tornado plots; others by the user"),
    "D09": ("Y", rd, "draw() trees; export to graphviz DOT"),
    "E10": ("P", CRAN + "rdecision", "vignettes reproduce published models (e.g. Evans 1997, Jenks 2016, Chancellor 1997)"),
    "E12": ("Y", CRAN + "rdecision", "vignettes follow the Briggs et al. textbook"),
    "E15": ZIN_P,
}

# ---------------------------------------------------------------- WARDEN
wa = REF.format("WARDEN")
WS = "https://jsanchezalv.github.io/WARDEN/"
S["warden"] = {
    **r_common("WARDEN", "GPL (>= 3)"),
    "A02": ("Y", WS + "articles/example_markov.html", "cohort Markov model in the same framework"),
    "A03": ("Y", wa, "qtimecov(): time-to-event with time-dependent covariates"),
    "A04": ("Y", WS, "Markov and semi-Markov models"),
    "A07": ("P", WS, "simulation-based Markov models can be run"),
    "A08": ("Y", WS, ""),
    "A09": ("Y", wa, "resource_discrete(), seize/release; constrained engine"),
    "B01": ("P", WS + "articles/inputs_selector.html", "input blocks and automatic input selection; no parameter table"),
    "B03": ("Y", wa, "rbeta_mse(), qbeta_mse()"),
    "B04": ("Y", wa, "rgamma_mse(), qgamma_mse()"),
    "B09": ("Y", wa, "rdirichlet(), rdirichlet_prob()"),
    "B11": ("P", wa, "cond_mvn() conditional multivariate normal"),
    "B12": ("P", WS + "articles/example_ipd.html", "individual patient data and data frames feed the model"),
    "B13": ("P", WS, "data frames integrated into the model"),
    "B16": ("P", wa, "draw_tte() samples from flexsurv parametric distributions; fitting done elsewhere"),
    "B22": ("Y", wa, "waning_hr()"),
    "B26": ("Y", wa, "separate cost (drc) and QALY (drq) rates"),
    "C01": ("P", wa, "summary_results_det(): costs, QALYs and ICERs; dominance and frontier not documented"),
    "C03": ("P", wa, "DSA runs (sens_iterator); tornado drawn by the user"),
    "C06": ("Y", wa, "scenarios through sensitivity inputs"),
    "C07": ("Y", wa, "PSA (psa_bool); CE plane drawn by the user"),
    "C08": ("Y", wa, "ceac_des()"),
    "C11": ("Y", wa, "evpi_des()"),
    "C15": ("P", WS + "articles/example_ssd_sobol.html", "quasi-random Sobol sequences"),
    "C16": ("P", wa, "patient profiles (replicate_profiles); subgroup output built by the user"),
    "C23": ("P", WS + "articles/example_colon_degeling.html", "convergence plots in an article"),
    "C24": ("Y", wa, "validate_model() static checks; debug mode"),
    "D01": ("P", WS, "plots drawn with ggplot2 in the articles"),
    "E10": ("P", WS + "articles/example_colon_degeling.html", "re-implements a published simmer model; no numeric comparison reported"),
    "E12": ("P", WS, "tutorial articles"),
    "E14": ("Y", wa, "run_sim_parallel()"),
    "E15": ("P", HTADOC, "aims at NICE TSD 15; R accepted by NICE; not on Zorginstituut Nederland's 2022 list"),
}

# ---------------------------------------------------------------- simmer
sm = REF.format("simmer")
smjss = "https://doi.org/10.18637/jss.v090.i02"
degel = "https://doi.org/10.1007/s40258-025-00983-8"
S["simmer"] = {
    **r_common("simmer", "GPL (>= 2)"),
    "A01": ("N", CRAN + "simmer", "generic DES framework"),
    "A02": ("N", CRAN + "simmer", "generic DES framework; no cohort models"),
    "A05": ("P", CRAN + "simmer", "vignette on simulating continuous-time Markov chains"),
    "A06": ("N", CRAN + "simmer", "generic DES framework"),
    "A07": ("P", degel, "individual trajectories can encode health states (tutorial)"),
    "A08": ("Y", sm, ""),
    "A09": ("Y", sm, "resources, queues, priorities, preemption"),
    "A11": ("N", CRAN + "simmer", "generic DES framework"),
    "A13": ("Y", sm, "arrival generators"),
    "B26": ("P", degel, "discounting coded in the tutorial"),
    "C01": ("P", degel, "cost-effectiveness outcomes coded by the user (tutorial)"),
    "C07": ("P", degel, "deterministic and probabilistic analysis coded in the tutorial"),
    "D01": ("P", CRAN + "simmer", "simmer.plot for resource and arrival plots; health-economic plots by the user"),
    "E12": ("Y", degel, "health-economic DES tutorial (Degeling et al. 2025)"),
    "E14": ("P", smjss, "replications run in parallel with the parallel package"),
    "E15": ZIN_Y,
}

# ---------------------------------------------------------------- SAVI
sa = "https://savi.shef.ac.uk/SAVI/"
_sa = "VOI web app for PSA output"
S["savi"] = {
    **fill(A_ALL, ("N", sa, _sa + "; builds no model")),
    **fill(B_PARAM, ("N", sa, _sa + "; uses uploaded PSA samples")),
    **fill(B_REST, ("N", sa, "out of scope: " + _sa)),
    "B12": ("Y", sa, "uploads PSA samples as CSV"),
    "C02": ("Y", sa, "net benefit summaries and densities"),
    **fill(["C03", "C04", "C05", "C06", "C15"], ("N", sa, "out of scope: " + _sa)),
    "C07": ("Y", sa, "cost-effectiveness plane"),
    "C08": ("Y", sa, ""),
    "C11": ("Y", sa, "overall and population EVPI"),
    "C12": ("Y", sa, "single-parameter and group EVPPI: GAM (up to 5 parameters) or Gaussian process"),
    "D01": ("Y", sa, "CE plane, CEAC, EVPI and EVPPI charts"),
    "D02": ("Y", sa, "summary report as PDF, HTML or Word"),
    "D03": ("P", sa, "tables download as CSV"),
    "D09": ("N", sa, "no model structure to draw"),
    "E01": ("Y", sa, "web app"),
    "E02": ("P", sa, "R package to run SAVI locally"),
    "E03": ("Y", sa, ""),
    "E04": ("Y", sa, "browser-based"),
    "E05": ("Y", sa, "BSD 3-clause"),
    "E06": ("Y", sa, ""),
    "E09": ("Y", sa, "CSV uploads"),
    "E11": ("Y", sa, "instructions in the app"),
}

# ---------------------------------------------------------------- DARTH tools
dt_gh = "https://github.com/DARTH-git/darthtools"
dt_ns = "https://github.com/DARTH-git/darthtools/blob/main/NAMESPACE"
dp_gh = "https://github.com/DARTH-git/darthpack"
cstm1 = "https://doi.org/10.1177/0272989X221103163"
cstm2 = "https://doi.org/10.1177/0272989X221121747"
micro = "https://doi.org/10.1177/0272989X18754513"
desmdm = "https://doi.org/10.1177/0272989X261437826"
frame = "https://doi.org/10.1007/s40273-019-00837-x"
opentree = "https://github.com/hjalal/OpenTree"
S["darth"] = {
    "A01": ("P", opentree, "companion OpenTree package builds trees interactively; little documentation"),
    "A02": ("Y", cstm1, "cohort state-transition tutorial"),
    "A03": ("Y", cstm2, "time-dependent cohort tutorial"),
    "A04": ("Y", cstm2, "state-residence time with tunnel states"),
    "A06": ("Y", dt_ns, "partsurv(), all_partsurv()"),
    "A07": ("Y", micro, "microsimulation tutorial"),
    "A08": ("Y", desmdm, "DES tutorial (2026)"),
    "B01": ("P", frame, "PSA parameter-generation function in the coding framework"),
    "B16": ("Y", dt_ns, "fit.fun(): parametric survival fits (flexsurv)"),
    "B18": ("Y", dt_ns, "fit.fun.cure(), fit.models.cure()"),
    "B23": ("Y", dp_gh, "Bayesian calibration with IMIS (darthpack)"),
    "B25": ("Y", dt_ns, "gen_wcc(): within-cycle correction (Simpson's 1/3 rule)"),
    "B26": ("Y", cstm1, "separate discount rates for costs and QALYs"),
    "C01": ("P", dt_ns, "plot_icers(); ICERs through dampack"),
    "C07": ("P", dt_ns, "plot_psa(); PSA set up in the tutorials"),
    "C08": ("Y", dt_ns, "plot_ceac()"),
    "C10": ("Y", dt_ns, "plot_exp_loss()"),
    "C11": ("Y", dt_ns, "plot_evpi()"),
    "C24": ("Y", dt_ns, "check_transition_probability(), check_sum_of_transition_array()"),
    "D01": ("Y", dt_ns, "trace (cohort, microsimulation, PSM), CEAC, EVPI, ELC plots"),
    "D05": ("Y", dt_gh, "models are R code"),
    "E01": ("N", dt_gh, "R code"),
    "E02": ("Y", dt_gh, "R"),
    "E03": ("P", SHINYTUT, "the Shiny tutorial wraps the DARTH Sick-Sicker model"),
    "E04": ("Y", dt_gh, "R on Windows, macOS and Linux"),
    "E05": ("Y", dt_gh, "MIT"),
    "E06": ("Y", dt_gh, "free"),
    "E11": ("Y", cstm1, "peer-reviewed tutorials"),
    "E12": ("Y", cstm1, "tutorials written for teaching"),
    "E15": ZIN_P,
}

# ---------------------------------------------------------------- IPDfromKM
ip = REF.format("IPDfromKM")
ip_paper = "https://doi.org/10.1186/s12874-021-01308-8"
ip_app = "https://biostatistics.mdanderson.org/shinyapps/IPDfromKM"
_ip = "IPD reconstruction tool"
S["ipdfromkm"] = {
    **r_common("IPDfromKM", "GPL-2"),
    **fill(A_ALL, ("N", CRAN + "IPDfromKM", _ip + "; builds no model")),
    **fill(["B%02d" % i for i in range(1, 16)] + ["B17", "B18", "B19", "B22", "B23", "B24", "B25", "B26", "B27"],
           ("N", CRAN + "IPDfromKM", "out of scope: " + _ip)),
    "B16": ("N", ip, "secondary analysis is non-parametric (K-M, cumulative hazard)"),
    "B20": ("Y", ip, "getpoints() by mouse clicks; also in the Shiny app"),
    "B21": ("Y", ip, "modified iterative K-M algorithm improving on Guyot (2012)"),
    **fill(["C%02d" % i for i in range(1, 25)], ("N", CRAN + "IPDfromKM", "out of scope: " + _ip)),
    "D01": ("P", ip, "K-M and cumulative hazard plots"),
    "D09": ("N", CRAN + "IPDfromKM", "no model structure to draw"),
    "E01": ("Y", ip_app, "point-and-click Shiny app"),
    "E03": ("Y", ip_app, "free web app"),
    "E09": ("Y", ip, "coordinates from DigitizeIt or ScanIt, or bitmap images"),
    "E10": ("P", ip_paper, "accuracy shown by simulation and real data, not against other tools"),
}
