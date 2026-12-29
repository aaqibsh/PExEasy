<div class="pex-hero">
<div class="pex-hero-text">

<p class="pex-eyebrow">Free · In your browser · Reproducible in R</p>

<h1 class="pex-hero-title">Health economic models, without code</h1>

<p class="pex-hero-lead">Build, check and analyse the decision models that health technology assessment needs: Markov and partitioned survival models, decision trees and patient-level simulations. Nothing to install, and every result is reproducible in R.</p>

<div class="pex-hero-actions">
<a class="btn btn-primary btn-lg" href="app/index.html">Open PExEasy</a>
<a class="btn btn-outline-primary btn-lg" href="articles/examples.html">Browse the examples</a>
</div>

<p class="pex-hero-note"><i class="fa-solid fa-shield-halved" aria-hidden="true"></i> Your model never leaves your computer: R runs inside the web page.</p>

</div>

<img class="pex-shot pex-shot-hero" src="img/app-results.webp" width="1800" height="1085" alt="PExEasy showing the results of a Markov model: what the results say in plain words, the total costs and QALYs of each strategy, and the efficiency frontier.">

</div>

<div class="pex-stats">
<div class="pex-stat"><span class="pex-stat-number">4</span><span class="pex-stat-label">kinds of model</span></div>
<div class="pex-stat"><span class="pex-stat-number">32</span><span class="pex-stat-label">worked examples</span></div>
<div class="pex-stat"><span class="pex-stat-number">7,354</span><span class="pex-stat-label">results checked against 11 R packages</span></div>
<div class="pex-stat"><span class="pex-stat-number">0</span><span class="pex-stat-label">things to install</span></div>
</div>

<section class="pex-section">

<h2 class="pex-section-title">From question to report, in one place</h2>

<div class="row g-4">
<div class="col-md-4">
<div class="pex-step">
<span class="pex-step-number">1</span>
<h3>Build</h3>
<p>Answer plain questions and PExEasy builds the model for you, or fill in its tables directly: health states, strategies, parameters with their uncertainty, formulas and survival curves. Draw arrows on the state diagram, fit curves to patient data, or read a published Kaplan-Meier curve off its figure.</p>
</div>
</div>
<div class="col-md-4">
<div class="pex-step">
<span class="pex-step-number">2</span>
<h3>Check</h3>
<p>The model is checked as you type, with messages that name the table and row. Warnings flag likely mistakes, black-box checks test the model's behaviour, and a checklist says what to do next. Every result can be rebuilt in R from a script PExEasy writes.</p>
</div>
</div>
<div class="col-md-4">
<div class="pex-step">
<span class="pex-step-number">3</span>
<h3>Analyse and report</h3>
<p>Run the incremental analysis, one-way, two-way and scenario analyses, the probabilistic analysis and the value of information, then export a report in HTML or Word, the methods with the CHEERS 2022 checklist, an Excel workbook or slides.</p>
</div>
</div>
</div>

</section>

<section class="pex-section">

<h2 class="pex-section-title">Four kinds of model</h2>

<div class="row g-4">
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="app/index.html#example=hiv">
<i class="fa-solid fa-diagram-project pex-card-icon" aria-hidden="true"></i>
<h3>Markov models</h3>
<p>A cohort moving between health states each cycle, with probabilities or rates, time spent in a state and death from other causes from life tables.</p>
<span class="pex-card-link">Open the HIV example <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="app/index.html#example=cancer_psm">
<i class="fa-solid fa-chart-area pex-card-icon" aria-hidden="true"></i>
<h3>Partitioned survival</h3>
<p>The share of people in each state read from survival curves, as in most cancer appraisals, with parametric, spline and cure curves.</p>
<span class="pex-card-link">Open the cancer example <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="app/index.html#example=diet_tree">
<i class="fa-solid fa-sitemap pex-card-icon" aria-hidden="true"></i>
<h3>Decision trees</h3>
<p>Chance events and their paths, with probabilities, costs and effects at each node, and Bayes' revision for the branches of a test.</p>
<span class="pex-card-link">Open the diet example <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="app/index.html#example=sick_sicker_microsim">
<i class="fa-solid fa-people-group pex-card-icon" aria-hidden="true"></i>
<h3>Patient-level simulations</h3>
<p>Individual patients with their own characteristics, events and histories, and resources such as beds that they share, on PExEasy's simulation engine.</p>
<span class="pex-card-link">Open the Sick-Sicker example <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
</div>

</section>

<section class="pex-section">

<div class="row align-items-center g-5 pex-feature">
<div class="col-lg-6">
<h2>Draw the model, or let questions build it</h2>
<p>The step-by-step builder asks about the decision, the health states, the strategies and the evidence in plain words, and turns the answers into a working model. The state diagram is drawn as you go: click an arrow to set its probability, or draw a new one.</p>
<ul class="pex-checks">
<li>Markov, partitioned survival and decision tree models from questions, and simulations too</li>
<li>Death from other causes from the life tables of 237 countries</li>
<li>Formulas with survival, conversion and distribution functions, checked as you type</li>
</ul>
</div>
<div class="col-lg-6">
<img class="pex-shot" src="img/app-diagram.webp" width="1400" height="1003" loading="lazy" alt="The state diagram of the HIV model: four health states with the probabilities on their arrows.">
</div>
</div>

<div class="row align-items-center g-5 pex-feature pex-feature-flip">
<div class="col-lg-6">
<h2>See what drives the decision</h2>
<p>One-way analyses and tornado diagrams, threshold analyses, the optimal strategy across each parameter's range, two-way maps and multi-way grids, scenarios and subgroups. Discount rates and time horizons are inputs like any other.</p>
<ul class="pex-checks">
<li>Spider diagrams and two-way maps of the net benefit</li>
<li>Scenarios and subgroups, each with its own probabilistic analysis</li>
<li>Reference cases of 20 HTA bodies in one click</li>
</ul>
</div>
<div class="col-lg-6">
<img class="pex-shot" src="img/app-tornado.webp" width="1400" height="689" loading="lazy" alt="A tornado diagram of the HIV model: the incremental net monetary benefit as each parameter moves from its low to its high value.">
</div>
</div>

<div class="row align-items-center g-5 pex-feature">
<div class="col-lg-6">
<h2>Put numbers on the uncertainty</h2>
<p>The probabilistic analysis draws every uncertain parameter, with correlations and Dirichlet groups, and runs thousands of samples in seconds. From it come the cost-effectiveness plane, acceptability curves and the value of further research.</p>
<ul class="pex-checks">
<li>EVPI, EVPPI and EVSI, the expected net benefit of sampling and the optimal study size</li>
<li>Budget impact with market shares, price changes and people already treated</li>
<li>Severity weights and distributional cost-effectiveness analysis</li>
</ul>
</div>
<div class="col-lg-6">
<img class="pex-shot" src="img/app-psa.webp" width="1400" height="732" loading="lazy" alt="The cost-effectiveness plane of 1,000 samples and the cost-effectiveness acceptability curves of the HIV model.">
</div>
</div>

<p class="pex-more"><a class="btn btn-outline-primary" href="articles/features.html">See everything PExEasy does <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a></p>

</section>

<section class="pex-section pex-panel">

<div class="row g-5">
<div class="col-lg-6">
<h2><i class="fa-solid fa-scale-balanced" aria-hidden="true"></i> Built for HTA submissions</h2>
<ul class="pex-checks">
<li>Reports in HTML and Word, with the methods written out and the CHEERS 2022 checklist filled in from the model</li>
<li>An R script that rebuilds the model and every analysis, and a model file that keeps every number exactly</li>
<li>Survival analysis: curves fitted to patient data, flexsurv fits, cure and spline models, and published curves rebuilt from their figures</li>
<li>Calibration to targets, treatment switching adjustments, NICE's severity modifier</li>
</ul>
</div>
<div class="col-lg-6">
<h2><i class="fa-solid fa-circle-check" aria-hidden="true"></i> Checked, and open to check</h2>
<p>PExEasy reproduces the published HIV and hip replacement models of Briggs, Claxton and Sculpher and the Sick-Sicker tutorial, and agrees with 11 R packages: BCEA, dampack, flexsurv, flexsurvcure, heemod, hesim, mgcv, rdecision, survHE, voi and WARDEN. All 7,354 results compared are listed in <a href="articles/pexeasy_validation.html">the validation article</a>.</p>
<p>Its code is open, its decisions are written down, and every model it builds is also an R object, so analysts who prefer code get exactly the same results.</p>
</div>
</div>

</section>

<section class="pex-section">

<div class="row g-4">
<div class="col-md-4">
<h3 class="pex-small-title"><i class="fa-solid fa-lock" aria-hidden="true"></i> Your data stays yours</h3>
<p>In the browser, R and the app run inside the web page: the models and files you open are not sent anywhere. <a href="articles/about.html#your-data">More about your data</a>.</p>
</div>
<div class="col-md-4">
<h3 class="pex-small-title"><i class="fa-brands fa-r-project" aria-hidden="true"></i> Also an R package</h3>
<p>Install it from R-universe, open the app on your own computer, or write models in code. <a href="articles/r-users.html">PExEasy for R users</a>.</p>
</div>
<div class="col-md-4">
<h3 class="pex-small-title"><i class="fa-solid fa-book-open" aria-hidden="true"></i> Learn it</h3>
<p>The <a href="articles/pexeasy.html">guide</a> walks through the app and the same models in R; <a href="articles/examples.html">the examples</a> open in one click.</p>
</div>
</div>

</section>

<section class="pex-cta">
<h2>Try it with a published model</h2>
<p>Open the app, pick an example such as the HIV model of Chancellor and colleagues, and run its probabilistic analysis. The first visit downloads about 65 MB; after that it works offline.</p>
<a class="btn btn-primary btn-lg" href="app/index.html">Open PExEasy</a>
</section>

<p class="pex-fineprint">PExEasy comes with no warranty: its results are only as good as the model and its inputs, so have them checked by someone who knows the methods before they inform a decision. <a href="articles/about.html#report-a-problem">Report a problem</a> · <a href="articles/about.html#cite-pexeasy">Cite PExEasy</a> · <a href="articles/about.html#licence">Licence</a> · <a href="articles/about.html#who-made-pexeasy">Who made PExEasy</a></p>
