<div class="pex-hero">
<div class="pex-hero-text">

<p class="ipen-pill"><a href="https://www.ipen.page/"><img src="img/ipen-mark.svg" width="26" height="26" alt=""><span>A tool of <b>Indian PharmacoEcoNomics (IPEN)</b></span></a></p>

<p class="pex-eyebrow">PExEasy · Health economic models without code</p>

<h1 class="pex-hero-title">The hard part should be the health economics, not the code.</h1>

<p class="pex-hero-lead">Deciding whether a treatment is worth its cost takes a model. PExEasy builds it with you in your browser: you bring the clinical question, the evidence and the methods; it does the programming, checks your work, and hands you the R code behind every number and a live Excel model.</p>

<div class="pex-hero-actions">
<a class="btn btn-primary btn-lg" href="app/index.html">Open PExEasy</a>
<a class="btn btn-outline-primary btn-lg" href="articles/why.html">Why PExEasy</a>
</div>

<p class="pex-hero-strength">The strongest health economic modelling software. <a href="#pieces">Why we say so</a></p>

<p class="pex-hero-points">Free and open source · Nothing to install · <a href="#excel">A live Excel model in one click</a> · <a href="articles/examples.html">Browse the examples</a></p>

<p class="pex-hero-note"><i class="fa-solid fa-shield-halved" aria-hidden="true"></i> Your model never leaves your computer: R runs inside the web page.</p>

</div>

<img class="pex-shot pex-shot-hero" src="img/app-results.webp" width="1800" height="1085" alt="PExEasy showing the results of a Markov model: what the results say in plain words, the total costs and QALYs of each strategy, and the efficiency frontier.">

</div>

<section class="pex-section">

<h2 class="pex-section-title">Why this matters, in four sentences</h2>

<ol class="pex-why">
<li>A new treatment arrives, and a health system must decide whether to pay for it.</li>
<li>The decision rests on a model: what the treatment costs, how much health it gains, and how sure we can be.</li>
<li>Building that model has taken a programmer, or a licence for special software.</li>
<li>PExEasy removes that barrier. What remains is the part that needs your judgement.</li>
</ol>

</section>

<section class="pex-section" id="ways">

<h2 class="pex-section-title">Three ways to build a model, each with a catch</h2>

<div class="row g-4">
<div class="col-lg-4">
<div class="pex-way">
<h3>Excel or other spreadsheets</h3>
<p class="pex-tag pex-tag-good">Good at</p>
<p class="pex-way-good">Familiar to almost every modeller, quick for a simple model, and the file many HTA bodies expect.</p>
<p class="pex-tag pex-tag-catch">The catch</p>
<p class="pex-way-catch">Fine for a simple model. For a complex one, a paper in Value in Health says such tools “put unnecessary constraints on the analysis that may ultimately limit its credibility and relevance”. A reader may have to trace the logic cell by cell; patient-level simulations can take very long or become infeasible; the value of information needs macros or other software.</p>
</div>
</div>
<div class="col-lg-4">
<div class="pex-way">
<h3>R or other programming languages and their packages</h3>
<p class="pex-tag pex-tag-good">Good at</p>
<p class="pex-way-good">Flexible, transparent and reproducible, free, with the newest methods.</p>
<p class="pex-tag pex-tag-catch">The catch</p>
<p class="pex-way-catch">Only for people who program. For many modellers, coding a model “can be a large jump”, a published tutorial says, and a reviewer has to know the language to check the model.</p>
</div>
</div>
<div class="col-lg-4">
<div class="pex-way">
<h3>Licensed point-and-click desktop programs</h3>
<p class="pex-tag pex-tag-good">Good at</p>
<p class="pex-way-good">No programming for standard models; polished and long established, with training and support.</p>
<p class="pex-tag pex-tag-catch">The catch</p>
<p class="pex-way-catch">A paid licence and an installation for everyone who builds models. To open a model, others need the program or the vendor’s own sharing service.</p>
</div>
</div>
</div>

<div class="pex-way pex-way-us">
<h3>PExEasy keeps what each kind does well, and goes beyond each tool</h3>
<ul class="pex-way-points">
<li><strong>A live Excel model</strong> to hand over, like spreadsheets.</li>
<li><strong>An R script behind every number</strong>, like code.</li>
<li><strong>Point and click</strong>, like the desktop programs.</li>
<li><strong>One engine, checked</strong> against 11 established R packages.</li>
<li><strong>Free</strong>, with nothing to install.</li>
<li><a href="#pieces">Beyond each tool: see the numbers</a></li>
</ul>
<p class="pex-way-us-catch"><span class="pex-tag pex-tag-catch">The catch</span> It is new, with no years of track record yet. <a href="#limits">When another tool is the better choice</a></p>
</div>

<p class="pex-note">What is said here about other tools comes from published papers. <a href="articles/why.html#papers">The papers and what they say</a></p>

</section>

<section class="pex-section">

<h2 class="pex-section-title">PExEasy takes away the programming, not the thinking</h2>

<div class="row g-4">
<div class="col-md-6">
<div class="pex-swap">
<p class="pex-tag pex-tag-good">You bring</p>
<ul>
<li><strong>The decision:</strong> which patients, which treatments, compared with what.</li>
<li><strong>The clinical picture:</strong> the health states and events that matter.</li>
<li><strong>The evidence:</strong> trial results, costs, quality of life.</li>
<li><strong>The judgement:</strong> which methods and assumptions fit the question.</li>
</ul>
</div>
</div>
<div class="col-md-6">
<div class="pex-swap pex-swap-us">
<p class="pex-tag pex-tag-good">PExEasy does</p>
<ul>
<li><strong>Builds the model</strong> from your answers or your tables, and draws it as you go.</li>
<li><strong>Checks it as you type</strong>, in plain words, and warns about likely mistakes.</li>
<li><strong>Runs the analyses</strong>, from the base case to the value of further research.</li>
<li><strong>Writes</strong> the report, the methods, the reporting checklist and the R script that rebuilds every number.</li>
</ul>
</div>
</div>
</div>

<p class="pex-note pex-note-strong">A model is only as good as its structure and its inputs. Those stay with you.</p>

</section>

<section class="pex-section" id="pieces">

<p class="pex-kicker">Four kinds of model and the value of sample information</p>

<h2 class="pex-section-title pex-section-title-big">Nowhere else together.</h2>

<p class="pex-lede">We read the public documentation of 26 tools used for health economic models and listed every feature they describe: 476 in all. Here is how many of them document each piece of an analysis.</p>

<div class="pex-bars">
<p class="pex-tag">How many of the 26 tools document each piece</p>
<ul>
<li><span class="pex-bar-label">Markov models</span><span class="pex-bar" aria-hidden="true"><span style="width: 34.6%"></span></span><span class="pex-bar-count">9 of 26</span></li>
<li><span class="pex-bar-label">Patient-level simulation, event by event</span><span class="pex-bar" aria-hidden="true"><span style="width: 26.9%"></span></span><span class="pex-bar-count">7 of 26</span></li>
<li><span class="pex-bar-label">Decision trees</span><span class="pex-bar" aria-hidden="true"><span style="width: 23.1%"></span></span><span class="pex-bar-count">6 of 26</span></li>
<li><span class="pex-bar-label">Partitioned survival models</span><span class="pex-bar" aria-hidden="true"><span style="width: 19.2%"></span></span><span class="pex-bar-count">5 of 26</span></li>
<li><span class="pex-bar-label">Survival curves fitted to data</span><span class="pex-bar" aria-hidden="true"><span style="width: 15.4%"></span></span><span class="pex-bar-count">4 of 26</span></li>
<li><span class="pex-bar-label">Value of sample information</span><span class="pex-bar" aria-hidden="true"><span style="width: 7.7%"></span></span><span class="pex-bar-count">2 of 26</span></li>
<li><span class="pex-bar-label">Budget impact</span><span class="pex-bar" aria-hidden="true"><span style="width: 3.8%"></span></span><span class="pex-bar-count">1 of 26</span></li>
<li><span class="pex-bar-label">A step-by-step model builder</span><span class="pex-bar" aria-hidden="true"><span style="width: 3.8%"></span></span><span class="pex-bar-count">1 of 26</span></li>
</ul>
</div>

<div class="pex-claim">
<p>Decision trees, Markov models, partitioned survival, patient-level simulation and the value of sample information.</p>
<p class="pex-claim-big">All five in one tool: none of the 26.</p>
<p class="pex-claim-us">PExEasy has all five, and much more around them</p>
<ul class="pex-chips">
<li>Survival curves fitted in the browser</li>
<li>Published curves read off their figure</li>
<li>Calibration</li>
<li>Budget impact</li>
<li>Severity and equity</li>
<li>Checks as you build</li>
<li>The report, the R script and a live Excel model</li>
</ul>
</div>

<h3 class="pex-strength">The strongest health economic modelling software.</h3>

<p class="pex-kicker pex-kicker-muted">Why we say so</p>

<div class="pex-figures">
<div class="pex-figure pex-figure-us"><span class="pex-figure-number">77%</span><span class="pex-figure-label">of the 476 features are in PExEasy. No other tool documents more than 41%.</span></div>
<div class="pex-figure"><span class="pex-figure-number">194 to 350</span><span class="pex-figure-label">features that PExEasy has and a tool does not document, for each of the 26 in turn.</span></div>
<div class="pex-figure"><span class="pex-figure-number">8</span><span class="pex-figure-label">things that none of the 26 has built in. They are listed below.</span></div>
</div>

<div class="pex-eight">
<p class="pex-tag">None of the 26 has these built in</p>
<ul class="pex-chips pex-chips-soft">
<li>Distributional cost-effectiveness analysis</li>
<li>Severity weighting from the QALY shortfall</li>
<li>Adjustment for treatment switching</li>
<li>The reference cases of 20 HTA bodies in one click</li>
<li>Quality-of-life norms by age</li>
<li>Inflation and currency conversion</li>
<li>The reporting checklist filled in from your model</li>
<li>Treatment sequences built in one step</li>
</ul>
</div>

<p class="pex-smallprint">Features in full or in part, on 26 December 2026. PExEasy was rated by its own developers, the other tools from their public documentation, which can leave features out. The eight are not documented as built-in features by any of the 26, though a spreadsheet or code can be programmed to do them. Each tool has specialities of its own: up to 33 features that PExEasy lacks. The survey was carried out by an AI system. <a href="articles/why.html#measured">Method, data and limits</a></p>

</section>

<section class="pex-section" id="excel">

<div class="row align-items-center g-5 pex-feature pex-feature-last">
<div class="col-lg-6">
<p class="pex-kicker pex-kicker-left">The file your client or HTA body expects</p>
<h2>Need the model in Excel? One click.</h2>
<p>PExEasy writes your model as a live Excel workbook. Its live sheets compute every result with formulas linked to the inputs: a reviewer changes a number in Excel and the results follow, without PExEasy.</p>
<ul class="pex-checks">
<li>The whole calculation in cells: every cycle, every cost and QALY, the ICER</li>
<li>The one-way and probabilistic analyses you ran, run again by Excel's own data tables</li>
<li>A patient-level simulation, run again by a macro in the workbook</li>
</ul>
<p class="pex-note pex-note-left">Apart from the spreadsheet tools themselves, 2 of the 26 tools we surveyed document writing a model out as a working spreadsheet, one of them for Markov models only. <a href="articles/why.html#measured">The survey</a></p>
</div>
<div class="col-lg-6">
<div class="pex-sheet" role="img" aria-label="A sheet of the live Excel workbook of an example model: the share of the cohort in each health state, cycle by cycle, for the strategy New treatment. The selected cell holds a formula that reads the cycle before.">
<div class="pex-sheet-bar"><span class="pex-sheet-name">D29</span><span class="pex-sheet-fx">fx</span><span class="pex-sheet-formula">=<b class="pex-sheet-ref-a">C28</b>&#42;&#36;K29+<b class="pex-sheet-ref-b">D28</b>&#42;&#36;Q29</span></div>
<div class="pex-sheet-body"><div class="pex-sheet-grid"><span class="pex-sheet-h"></span><span class="pex-sheet-h">A</span><span class="pex-sheet-h">B</span><span class="pex-sheet-h">C</span><span class="pex-sheet-h">D</span><span class="pex-sheet-h">E</span><span class="pex-sheet-h">F</span><span class="pex-sheet-h">26</span><span class="pex-sheet-b">Cycle</span><span class="pex-sheet-b">Time</span><span class="pex-sheet-b">In Mild</span><span class="pex-sheet-b">In Moderate</span><span class="pex-sheet-b">In Severe</span><span class="pex-sheet-b">In Dead</span><span class="pex-sheet-h">27</span><span>0</span><span></span><span>1.000000</span><span>0.000000</span><span>0.000000</span><span>0.000000</span><span class="pex-sheet-h">28</span><span>1</span><span>0</span><span class="pex-sheet-ref-a">0.860882</span><span class="pex-sheet-ref-b">0.113927</span><span>0.000000</span><span>0.025190</span><span class="pex-sheet-h">29</span><span>2</span><span>1</span><span>0.740444</span><span class="pex-sheet-sel">0.189712</span><span>0.015722</span><span>0.054122</span><span class="pex-sheet-h">30</span><span>3</span><span>2</span><span>0.636225</span><span>0.236783</span><span>0.039048</span><span>0.087945</span><span class="pex-sheet-h">31</span><span>4</span><span>3</span><span>0.546083</span><span>0.262506</span><span>0.064598</span><span>0.126813</span><span class="pex-sheet-h">32</span><span>5</span><span>4</span><span>0.468160</span><span>0.272613</span><span>0.088967</span><span>0.170260</span></div></div>
<div class="pex-sheet-tabs"><span>Live parameters</span><span>Live cycles</span><span>Live Current care</span><span class="is-on">Live New treatment</span><span>Live results</span><span>Live PSA</span><span>Live DSA</span></div>
</div>
<p class="pex-sheet-caption">From the live workbook of an example model. The selected cell is a formula: the people who move from Mild to Moderate in the cycle, plus those who stay in Moderate.</p>
</div>
</div>

</section>

<section class="pex-section" id="who">

<h2 class="pex-section-title">Who it is for</h2>

<div class="pex-who">
<div class="pex-who-card">
<h3>Clinicians and clinical researchers</h3>
<p>You know the disease and the evidence. The step-by-step builder asks plain questions and builds the model.</p>
</div>
<div class="pex-who-card">
<h3>Health economists and HTA analysts</h3>
<p>Time for the structure and the evidence, not for debugging formulas. Every analysis a submission needs, with its R script. <a href="#inside">See what is inside</a></p>
</div>
<div class="pex-who-card">
<h3>Students and teachers</h3>
<p>35 worked examples, exercises checked step by step, nothing to install in a computer room.</p>
</div>
<div class="pex-who-card">
<h3>Agencies and teams with small budgets</h3>
<p>No licence, no server, no installation, and it works offline.</p>
</div>
<div class="pex-who-card">
<h3>Reviewers</h3>
<p>Open the model file, rerun every number, compare two versions, or rebuild it in R.</p>
</div>
</div>

</section>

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
<p>Run the incremental analysis, one-way, two-way and scenario analyses, the probabilistic analysis and the value of information, then export a report in HTML or Word, the methods with the reporting checklist, a live Excel workbook or slides.</p>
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

</section>

<section class="pex-section pex-inside" id="inside">

<p class="pex-kicker">If you know the field</p>

<h2 class="pex-section-title">For health economists: what is inside</h2>

<p class="pex-lede">The methods you would look for, in the app and in R.</p>

<div class="pex-inside-grid">
<div>
<h3>Model structures</h3>
<ul>
<li>Markov cohort models, with probabilities per cycle or yearly rates</li>
<li>Transitions that change with time and with time in state</li>
<li>Partitioned survival from parametric, spline, cure or Kaplan-Meier curves</li>
<li>Decision trees, with copied subtrees and test accuracy</li>
<li>Discrete event simulation: repeated events, resources and queues</li>
<li>Treatment sequences, subgroups and competing risks</li>
<li>Within-cycle correction</li>
</ul>
</div>
<div>
<h3>Survival analysis</h3>
<ul>
<li>Seven parametric distributions fitted in the browser</li>
<li>Mixture cure models and splines</li>
<li>AIC, BIC and model averaging</li>
<li>Patient data rebuilt from a published Kaplan-Meier figure</li>
<li>Curves from published parameters and hazard ratios</li>
<li>Treatment-effect waning</li>
<li>Treatment switching: RPSFTM or the two-stage method</li>
</ul>
</div>
<div>
<h3>Uncertainty</h3>
<ul>
<li>One-way analyses, with tornado and spider diagrams</li>
<li>Threshold analysis</li>
<li>Two-way and multi-way analyses</li>
<li>Scenarios</li>
<li>Probabilistic analysis by Monte Carlo or Latin hypercube sampling</li>
<li>Correlations and Dirichlet groups</li>
<li>Acceptability curves and frontier, expected loss curves</li>
</ul>
</div>
<div>
<h3>Value of information</h3>
<ul>
<li>EVPI</li>
<li>EVPPI for parameters and groups of parameters</li>
<li>Standard errors, and EVPPI across thresholds</li>
<li>EVSI for study designs</li>
<li>Expected net benefit of sampling</li>
<li>The optimal study size</li>
<li>Per person or for a population</li>
</ul>
</div>
<div>
<h3>HTA and policy</h3>
<ul>
<li>The reference cases of 20 HTA bodies in one click</li>
<li>Budget impact with market shares and price changes</li>
<li>The severity modifier, from the QALY shortfall</li>
<li>Distributional cost-effectiveness analysis</li>
<li>Threshold prices and headroom</li>
<li>Life tables of 237 countries</li>
<li>Quality-of-life norms by age; inflation and currency conversion</li>
</ul>
</div>
<div>
<h3>Quality and reporting</h3>
<ul>
<li>Checks as you build, in plain words</li>
<li>Black-box verification tests</li>
<li>The model against observed data</li>
<li>Calibration to targets, also Bayesian</li>
<li>Two versions of a model compared</li>
<li>The methods, with the CHEERS 2022 checklist filled in</li>
<li>HTML and Word reports, slides, a live Excel workbook, the R script</li>
</ul>
</div>
</div>

<p class="pex-more"><a class="btn btn-light" href="articles/features.html">Everything PExEasy does <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a></p>

</section>

<section class="pex-section pex-panel">

<h2><i class="fa-solid fa-scale-balanced" aria-hidden="true"></i> Built for HTA submissions</h2>

<ul class="pex-checks pex-checks-2">
<li>A live Excel workbook of the model: formulas linked to the inputs, with the sensitivity analyses run again in Excel</li>
<li>An R script that rebuilds the model and every analysis, and a model file that keeps every number exactly</li>
<li>Reports in HTML and Word, with the methods written out and the CHEERS 2022 checklist filled in from the model</li>
<li>The reference cases of 20 HTA bodies in one click, and budget impact analysis</li>
<li>Survival analysis: curves fitted to patient data, flexsurv fits, cure and spline models, and published curves rebuilt from their figures</li>
<li>Calibration to targets, treatment switching adjustments, NICE's severity modifier</li>
</ul>

</section>

<section class="pex-section" id="proof">

<h2 class="pex-section-title">Do not take our word for it</h2>

<div class="row g-4">
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="articles/pexeasy_validation.html">
<i class="fa-solid fa-circle-check pex-card-icon" aria-hidden="true"></i>
<h3>It agrees with established software</h3>
<p>7,354 results agree with 11 established R packages. Every one of them is listed.</p>
<span class="pex-card-link">See every number <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="app/index.html#example=hiv">
<i class="fa-solid fa-book-open pex-card-icon" aria-hidden="true"></i>
<h3>It reproduces published models</h3>
<p>The HIV model of Chancellor and colleagues gives 6,276 per life year gained, the published figure. The hip replacement model and the Sick-Sicker tutorial are reproduced too.</p>
<span class="pex-card-link">Open it and check <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="https://github.com/aaqibsh/PExEasy">
<i class="fa-solid fa-code pex-card-icon" aria-hidden="true"></i>
<h3>Its code is open</h3>
<p>The code and the decisions behind it are public, under a free software licence.</p>
<span class="pex-card-link">Read the code <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
<div class="col-sm-6 col-lg-3">
<a class="pex-card" href="articles/r-users.html">
<i class="fa-brands fa-r-project pex-card-icon" aria-hidden="true"></i>
<h3>Nothing is hidden in a result</h3>
<p>Every result comes with the R script that rebuilds it and a live Excel workbook that recalculates it, so analysts who prefer code or a spreadsheet can check every number.</p>
<span class="pex-card-link">See how <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></span>
</a>
</div>
</div>

</section>

<section class="pex-section" id="limits">

<h2 class="pex-section-title">When another tool is the better choice</h2>

<ul class="pex-limits">
<li><strong>Your simulation is very large.</strong> It runs faster in R on a desktop than in a browser. PExEasy is also an R package, so the same model runs there.</li>
<li><strong>Several people must edit one model at the same time, with access rights.</strong> PExEasy shares models as files and links.</li>
<li><strong>You need a vendor's helpdesk, training courses or years of track record.</strong> PExEasy is new; help comes from its developers.</li>
</ul>

<p class="pex-note"><a href="articles/why.html">The whole argument, the comparison and the sources: Why PExEasy</a></p>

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

<section class="ipen-band" aria-label="Indian PharmacoEcoNomics (IPEN)">
<a class="ipen-band-logo" href="https://www.ipen.page/"><img src="img/ipen-logo.svg" width="241" height="64" alt="IPEN.Page, Indian PharmacoEcoNomics"></a>
<div class="ipen-band-text">
<p class="ipen-band-line">PExEasy is a tool of <b>Indian PharmacoEcoNomics (IPEN)</b>.</p>
<p class="ipen-motto"><span class="visually-hidden">Developed in India, for the World.</span><span class="ipen-motto-word" aria-hidden="true">Developed</span><span class="ipen-motto-lines" aria-hidden="true"><span>in India</span><span>for the World</span></span></p>
</div>
<div class="ipen-band-more">
<p class="ipen-band-label">Also from IPEN</p>
<p class="ipen-band-tool"><a href="https://www.ipen.page/ESEasy"><b>ESEasy</b><br>Evidence Synthesis Made Easy</a></p>
</div>
</section>

<p class="pex-fineprint">PExEasy comes with no warranty: its results are only as good as the model and its inputs, so have them checked by someone who knows the methods before they inform a decision. <a href="articles/about.html#report-a-problem">Report a problem</a> · <a href="articles/about.html#cite-pexeasy">Cite PExEasy</a> · <a href="articles/about.html#licence">Licence</a> · <a href="articles/about.html#who-made-pexeasy">Who made PExEasy</a></p>
