# The check of the live Excel workbooks (D384): each example that the live
# sheets write, and models made from them that use what the examples do not
# (live_models() below), is written with pex_write_xlsx(live = TRUE); a copy
# without the cached values of its formula cells is recalculated by
# LibreOffice; every formula cell's value is compared with the cached value
# (PExEasy's), and each strategy's totals on Live results with pex_run().
# Models the live sheets do not write yet are listed with the reason. A
# simulation's workbook runs its macro in LibreOffice (stage 6), and each
# patient's totals are compared with pex_run().
#
#   Rscript tools/check_xlsx_live.R [name ...]
#
# Workbooks with a DSA or a PSA (the *_runs names) have data tables, which
# LibreOffice computes through the whole model on a hard recalculation
# (tools/xlsx_recalc.py); their cells are compared with PExEasy's DSA and PSA
# results.
#
# Needs LibreOffice (soffice) and its Python bridge (python3 with uno) on the
# PATH. Run from the repository's root.

suppressMessages(devtools::load_all(".", quiet = TRUE))

tol_rel <- 1e-9
tol_abs <- 1e-12
work <- tempfile("xlsx_live_")
dir.create(file.path(work, "bare"), recursive = TRUE)
dir.create(file.path(work, "lo"))

# A LibreOffice profile that recalculates every workbook it opens.
profile <- file.path(work, "profile")
dir.create(file.path(profile, "user"), recursive = TRUE)
writeLines(c(
  '<?xml version="1.0" encoding="UTF-8"?>',
  '<oor:items xmlns:oor="http://openoffice.org/2001/registry" ',
  'xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">',
  paste0('<item oor:path="/org.openoffice.Office.Calc/Formula/Load"><prop oor:name="OOXMLRecalcMode" ',
         'oor:op="fuse"><value>0</value></prop></item>'),
  # Macros allowed and the VBA project loaded, for the macro functions.
  paste0('<item oor:path="/org.openoffice.Office.Common/Security/Scripting"><prop ',
         'oor:name="MacroSecurityLevel" oor:op="fuse"><value>0</value></prop></item>'),
  paste0('<item oor:path="/org.openoffice.Office.Calc/Filter/Import/VBA"><prop oor:name="Load" ',
         'oor:op="fuse"><value>true</value></prop></item>'),
  paste0('<item oor:path="/org.openoffice.Office.Calc/Filter/Import/VBA"><prop ',
         'oor:name="Executable" oor:op="fuse"><value>true</value></prop></item>'),
  '</oor:items>'), file.path(profile, "user", "registrymodifications.xcu"))

# The cells of each sheet of a workbook: sheet, ref, formula, number and text.
read_cells <- function(file) {
  dir <- tempfile("cells_")
  utils::unzip(file, exdir = dir)
  on.exit(unlink(dir, recursive = TRUE))
  read <- function(p) paste(readLines(file.path(dir, p), warn = FALSE, encoding = "UTF-8"),
                            collapse = "")
  unescape <- function(x) {
    for (e in list(c("&lt;", "<"), c("&gt;", ">"), c("&quot;", "\""), c("&apos;", "'"),
                   c("&amp;", "&"))) {
      x <- gsub(e[1L], e[2L], x, fixed = TRUE)
    }
    x
  }
  wb <- read("xl/workbook.xml")
  tags <- regmatches(wb, gregexpr("<sheet [^>]*>", wb))[[1L]]
  name <- sub('.*name="([^"]*)".*', "\\1", tags)
  rid <- sub('.*r:id="([^"]*)".*', "\\1", tags)
  rels <- read("xl/_rels/workbook.xml.rels")
  rtags <- regmatches(rels, gregexpr("<Relationship [^>]*>", rels))[[1L]]
  target <- sub('.*Target="([^"]*)".*', "\\1", rtags)[match(rid, sub('.*Id="([^"]*)".*', "\\1", rtags))]
  shared <- character()
  if (file.exists(file.path(dir, "xl/sharedStrings.xml"))) {
    x <- read("xl/sharedStrings.xml")
    si <- regmatches(x, gregexpr("<si>.*?</si>", x, perl = TRUE))[[1L]]
    shared <- vapply(si, function(s) {
      paste(gsub("<[^>]*>", "", regmatches(s, gregexpr("<t[^>]*>[^<]*</t>", s, perl = TRUE))[[1L]]),
            collapse = "")
    }, "")
  }
  out <- lapply(seq_along(name), function(k) {
    x <- read(file.path("xl", sub("^/?xl/", "", target[k])))
    in_table <- table_cells(x)
    cells <- regmatches(x, gregexpr("<c [^>]*?(/>|>.*?</c>)", x, perl = TRUE))[[1L]]
    if (!length(cells)) return(NULL)
    type <- ifelse(grepl(' t="[a-zA-Z]+"', cells), sub('.*? t="([a-zA-Z]+)".*', "\\1", cells), "n")
    v <- ifelse(grepl("<v>", cells), sub(".*?<v>(.*?)</v>.*", "\\1", cells), NA_character_)
    txt <- ifelse(type %in% c("str", "e"), unescape(v), NA_character_)
    txt[type == "s"] <- unescape(shared[as.integer(v[type == "s"]) + 1L])
    ref <- sub('.*? r="([A-Z]+[0-9]+)".*', "\\1", cells)
    data.frame(sheet = name[k], ref = ref,
               formula = grepl("<f[ >]", cells) | ref %in% in_table,
               num = ifelse(type == "n", suppressWarnings(as.numeric(v)), NA_real_),
               txt = txt, stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# The cells of the data tables of a sheet's XML: those in the range of a
# dataTable formula.
table_cells <- function(x) {
  refs <- regmatches(x, gregexpr('<f t="dataTable" ref="[A-Z]+[0-9]+:[A-Z]+[0-9]+"', x))[[1L]]
  col_num <- function(l) vapply(strsplit(l, ""), function(ch) {
    Reduce(function(a, b) a * 26L + b, match(ch, LETTERS))
  }, 0)
  out <- character()
  for (r in sub('.*ref="([^"]+)"', "\\1", refs)) {
    ends <- strsplit(r, ":")[[1L]]
    c1 <- col_num(sub("[0-9]+$", "", ends))
    r1 <- as.integer(sub("^[A-Z]+", "", ends))
    cols <- vapply(seq(c1[1L], c1[2L]), function(k) {
      s <- ""
      while (k > 0) {
        s <- paste0(LETTERS[(k - 1L) %% 26L + 1L], s)
        k <- (k - 1L) %/% 26L
      }
      s
    }, "")
    out <- c(out, as.vector(outer(cols, seq(r1[1L], r1[2L]), paste0)))
  }
  out
}

# A copy of a workbook without the cached values of its formula cells; the
# cells of its data tables hold 0.
strip_values <- function(file, to) {
  dir <- tempfile("strip_")
  utils::unzip(file, exdir = dir)
  for (p in list.files(file.path(dir, "xl", "worksheets"), full.names = TRUE)) {
    x <- paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "")
    for (ref in table_cells(x)) {
      x <- sub(paste0('(<c r="', ref, '"[^>]*>(<f[^>]*/>)?)<v>[^<]*</v>'), "\\1<v>0</v>", x,
               perl = TRUE)
    }
    x <- gsub("(</f>)<v>[^<]*</v>", "\\1", x, perl = TRUE)
    x <- gsub(' t="str"(>)<f>', "\\1<f>", x, perl = TRUE)
    writeLines(x, p, useBytes = TRUE)
  }
  files <- list.files(dir, recursive = TRUE, all.files = TRUE)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  utils::zip(to, c("[Content_Types].xml", setdiff(files, "[Content_Types].xml")), flags = "-q -X")
}

# Models made from the examples, for what the examples do not use: transitions
# given as rates (with the general population's risk of death, the exact time
# in each state, cycles of several lengths), that risk and the population's
# utilities by age (D225, D226), curves built cycle by cycle (D129), and
# tunnels with them.
live_models <- function() {
  with_table <- function(m, name, x, y) {
    m <- unclass(m)
    add <- m$tables[0, , drop = FALSE]
    add[seq_along(x), ] <- NA
    add$name <- name
    add$x <- x
    add$y <- y
    m$tables <- rbind(m$tables, add)
    .pex_as_model(m)
  }
  set <- function(m, ...) {
    m <- unclass(m)
    for (nm in names(list(...))) m$settings[[nm]] <- list(...)[[nm]]
    .pex_as_model(m)
  }
  floor <- function(m, age = "50") {
    set(with_table(m, "gp", c(0, 40, 60, 80, 90), c(0.001, 0.004, 0.015, 0.08, 0.2)),
        mortality_table = "gp", start_age = age)
  }
  norms <- function(m, age = "50") {
    set(with_table(m, "un", c(0, 45, 55, 65, 75), c(0.95, 0.9, 0.86, 0.8, 0.74)),
        utility_norms = "un", start_age = age)
  }
  # Tables with a second key (D393): men (1) and women (2), mixed by the
  # cohort's shares, which follow those still alive.
  with_keyed <- function(m, name, x, y, by) {
    m <- unclass(m)
    add <- m$tables[0, , drop = FALSE]
    add[seq_along(x), ] <- NA
    add$name <- name
    add$x <- x
    add$y <- y
    add$by <- by
    m$tables <- rbind(m$tables, add)
    .pex_as_model(m)
  }
  floor_by <- function(m, age = "50") {
    set(with_keyed(m, "gp2", rep(c(0, 40, 60, 80, 90), 2),
                   c(0.0012, 0.005, 0.019, 0.1, 0.24, 0.0008, 0.003, 0.011, 0.06, 0.16),
                   rep(1:2, each = 5)),
        mortality_table = "gp2", start_age = age, population_shares = "1: 0.6; 2: 1 - 0.6")
  }
  norms_by <- function(m) {
    set(with_keyed(m, "un2", rep(c(0, 45, 55, 65, 75), 2),
                   c(0.96, 0.91, 0.87, 0.81, 0.75, 0.94, 0.89, 0.85, 0.79, 0.73),
                   rep(1:2, each = 5)), utility_norms = "un2")
  }
  rates <- function(m) {
    m <- unclass(m)
    tr <- m$transitions
    tr$expression[tr$from == tr$to] <- "C"
    m$transitions <- tr
    m$settings$transitions <- "rates"
    .pex_as_model(m)
  }
  varying <- function(m, after, len) set(m, cycle_after = after, cycle_length_after = len)
  hiv <- pex_example("hiv")
  hiv_rates <- rates(hiv)
  # A rate that changes with the time.
  hiv_rates_td <- unclass(hiv_rates)
  k <- which(hiv_rates_td$transitions$expression == "p_AD")[1L]
  hiv_rates_td$transitions$expression[k] <- "p_AD * (1 + 0.05 * time)"
  hiv_rates_td <- .pex_as_model(hiv_rates_td)
  built <- pex_model(
    name = "Curves", type = "psm",
    settings = pex_settings(cycle_length = 0.25, n_cycles = 40),
    states = data.frame(name = c("PF", "PD", "Dead"), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("a", "b", "c", "d", "hr"),
                            value = c(1.3, 4, 1.1, 12, 0.6)),
    curves = data.frame(strategy = c("A", NA, "B"), state = c("PF", "PD", "PF"),
                        expression = c("surv_from_tp(tp_weibull(time, cycle_length, a, b))",
                                       "surv_from_tp(p = tp_weibull(time, cycle_length, c, d))",
                                       "surv_from_tp(apply_hr(tp_weibull(time, cycle_length, a, b), hr))")),
    state_values = data.frame(state = c("PF", "PF", "PD", "PD"),
                              value = c("utility", "cost", "utility", "cost"),
                              expression = c("0.8", "1000", "0.5", "3000")))
  # Tunnels whose transitions change with both the cycle and the time in the
  # state, through a calculation that changes with both.
  sst <- pex_example("sick_sicker_time")
  sst_td <- unclass(sst)
  cl <- sst_td$calculations
  cl$expression[cl$name == "p_S1D"] <- "rate_to_prob(r_HD * hr_S1 * (1 + 0.02 * time))"
  cl$expression[cl$name == "r_S1S2_cycle"] <- paste0("(", cl$expression[cl$name == "r_S1S2_cycle"],
                                                     ") * (1 + 0.01 * time)")
  sst_td$calculations <- cl
  sst_td <- set(.pex_as_model(sst_td), n_cycles = 30L)
  # A decision tree in front of a Markov model, and treatment sequences: both
  # make one Markov model.
  ss <- pex_example("sick_sicker")
  tree <- pex_model(
    type = "decision_tree", name = "Front tree", strategies = ss$strategies[, c("name", "description")],
    cost_categories = data.frame(name = c("cost", "test"), description = c("Costs", "Tests")),
    parameters = data.frame(name = c("p_treat", "p_resp", "c_test", "c_trt"),
                            value = c(0.7, 0.6, 100, 2000), dist = "fixed", description = ""),
    nodes = data.frame(name = c("Diagnosis", "Treated", "Responds", "No response", "Untreated"),
                       description = "",
                       parent = c("", "Diagnosis", "Treated", "Treated", "Diagnosis")),
    node_values = data.frame(
      strategy = "",
      node = c("Treated", "Responds", "No response", "Untreated", "Diagnosis", "Treated",
               "Treated"),
      value = c("probability", "probability", "probability", "probability", "test", "cost",
                "qaly"),
      expression = c("p_treat", "p_resp", "C", "C", "c_test", "c_trt", "-0.01")))
  front <- pex_tree_front(ss, tree, c(Responds = "Healthy", `No response` = "Sick",
                                      Untreated = "Sicker"))
  tx <- data.frame(treatment = c("A", "B", "C"), time_on_treatment = c(2, 1.5, 1),
                   cost = c(12000, 8000, 5000), utility = c(0.75, 0.72, 0.7))
  sequences <- pex_sequence_model(tx, c("A > B > C", "B > A > C"), death = 0.02,
                                  death_after = 0.1, cost_after = 3000, utility_after = 0.6)
  # Budget tables: the new strategy takes a growing share from the first.
  with_budget <- function(m, years = 5L) {
    st <- m$strategies$name
    current <- stats::setNames(c(1, rep(0, length(st) - 1L)), st)
    pex_set_budget(m, eligible = 100 * seq_len(years), current = current,
                   uptake = seq_len(years) / (years + 1), strategy = st[length(st)])
  }
  hiv_priced <- unclass(hiv)
  hiv_priced$price_changes <- data.frame(strategy = c("Combination", "Combination", "Monotherapy"),
                                         category = c("drug", "drug", "medical"),
                                         year = c(5, 3, 2), multiplier = c(0.25, 0.5, 1.1))
  hiv_priced <- .pex_as_model(hiv_priced)
  hiv_priced <- pex_set_budget(hiv_priced, eligible = c(2000, 500, 500),
                               current = c(Monotherapy = 1, Combination = 0),
                               new = rbind(c(Monotherapy = 0.6, Combination = 0.4), c(0.4, 0.6),
                                           c(0.2, 0.8)), scenario = "More people")
  hiv_prevalent <- unclass(hiv)
  hiv_prevalent$budget_prevalent <- data.frame(strategy = c("Monotherapy", "Combination"),
                                               state = c("CD4 below 200", "AIDS"),
                                               current = c(300, 0),
                                               new = c(200, 100))
  hiv_prevalent <- .pex_as_model(hiv_prevalent)
  # Stage 5a: spline, generalised F and fractional polynomial curves (their
  # transition probabilities in a Markov model, their survival in a
  # partitioned survival model), digamma() and qpois().
  hiv_more <- unclass(hiv)
  tr <- hiv_more$transitions
  sv <- hiv_more$state_values
  put <- function(d, strategy, from, to, expr) {
    d$expression[d$strategy == strategy & d[[2L]] == from & d[[3L]] == to] <- expr
    d
  }
  tr <- put(tr, "Monotherapy", "CD4 200-500", "Death",
            "tp_spline(time, cycle_length, c(-3.5, 1.1, 0.05), c(-1, 1.2, 3.2))")
  tr <- put(tr, "Monotherapy", "CD4 below 200", "Death",
            "tp_genf(time, cycle_length, 2.5, 0.8, 0.5, 1.2)")
  tr <- put(tr, "Monotherapy", "AIDS", "Death", "tp_fp(time, cycle_length, -1.5, 0.3, -0.2, 0, 1)")
  tr <- put(tr, "Combination", "CD4 200-500", "Death",
            "tp_spline_odds(time, cycle_length, c(-4, 1.3), c(-1, 3))")
  tr <- put(tr, "Combination", "CD4 below 200", "Death",
            "tp_spline_normal(time, cycle_length, c(-2.2, 0.6, 0.02, -0.01), c(-1, 0.5, 1.5, 3))")
  tr <- put(tr, "Combination", "AIDS", "Death",
            "tp_fp(time, cycle_length, -1.2, 0.4, 0.1, 0.5, step = 0.5)")
  sv <- put(sv, "Monotherapy", "CD4 200-500", "medical", "c_med_A * (1 + 0.01 * digamma(1 + time))")
  sv <- put(sv, "Monotherapy", "AIDS", "medical", "c_med_C + 100 * qpois(0.2 + 0.03 * time, 3)")
  sv <- put(sv, "Combination", "AIDS", "medical",
            "c_med_C + 50 * qpois(0.4, 2 + 0.5 * time, lower.tail = FALSE)")
  sv <- put(sv, "Combination", "CD4 below 200", "medical",
            paste("c_med_B * (1 + 0.001 * digamma(-0.5 - 0.37 * time)) +",
                  "qpois(log(0.6), 5, log.p = TRUE)"))
  hiv_more$transitions <- tr
  hiv_more$state_values <- sv
  hiv_more <- .pex_as_model(hiv_more)
  # Stage 5b: the non-central beta distribution, by the workbook's macro
  # functions (its density, both tails and a quantile, with logs).
  hiv_nbeta <- unclass(hiv)
  sv <- hiv_nbeta$state_values
  sv <- put(sv, "Monotherapy", "CD4 200-500", "medical",
            "c_med_A * (1 + 0.1 * pbeta(0.3 + 0.02 * time, 2, 3, ncp = 1.5))")
  sv <- put(sv, "Monotherapy", "AIDS", "medical",
            "c_med_C * (1 + 0.1 * qbeta(0.4, 2, 5, ncp = 3, lower.tail = FALSE))")
  sv <- put(sv, "Combination", "CD4 below 200", "medical",
            paste("c_med_B * (1 + 0.01 * dbeta(0.2 + 0.03 * time, 2, 3, ncp = 0.7, log = TRUE)",
                  "+ 0.01 * pbeta(0.5, 3, 2, ncp = 4 + 0.1 * time, lower.tail = FALSE,",
                  "log.p = TRUE))"))
  hiv_nbeta$state_values <- sv
  hiv_nbeta <- .pex_as_model(hiv_nbeta)
  # Stage 6d: a simulation with a cost counted per cycle (every half year, at
  # most 8 cycles, a different amount in each strategy).
  ssd_sim_cycles <- unclass(pex_example("ssd_sim"))
  add <- ssd_sim_cycles$items[rep(1L, 3L), ]
  add$name <- c("c_monitor", "c_monitor_cycle_l", "c_monitor_max_cycles")
  add$level <- "patient_strategy"
  add$expression <- c("if (strategy == \"int\") 120 else 80", "0.5", "8")
  add$output <- FALSE
  ssd_sim_cycles$items <- rbind(ssd_sim_cycles$items, add)
  oc <- ssd_sim_cycles$outcomes[1L, ]
  oc$variable <- "c_monitor"
  oc$kind <- "cost"
  oc$accrual <- "cycle"
  ssd_sim_cycles$outcomes <- rbind(ssd_sim_cycles$outcomes, oc)
  ssd_sim_cycles <- .pex_as_model(ssd_sim_cycles)
  # Stage 6d: outcomes counted backward (WARDEN fills each ongoing value back
  # from the next event that set it).
  thr_sim_backward <- pex_example("thr_sim")
  thr_sim_backward$settings$accumulate <- "backward"
  # Stage 6d: random streams of one number, which draw_n() makes again in the
  # reactions once they run out.
  ebc_sim_regen <- unclass(pex_example("ebc_sim"))
  ebc_sim_regen$items$expression[grepl("^random_stream\\(", ebc_sim_regen$items$expression)] <-
    "random_stream(1)"
  ebc_sim_regen <- .pex_as_model(ebc_sim_regen)
  # Stage 6d: clocks in months and weeks, and patients drawn from the patient
  # data (with replacement, each row's chance in proportion to the age, which
  # R draws by Walker's method; and without replacement).
  clock <- function(ex, unit) {
    m <- pex_example(ex)
    m$settings$time_unit <- unit
    m
  }
  # Rates that change after some years in a simulation (D413): France's 2.5%
  # falling to 1.5%, here after 2 years, and the Green Book's two steps.
  stepped <- function(m, after = 2, costs = 0.015, effects = 0.015) {
    m$settings$discount_costs <- 0.025
    m$settings$discount_effects <- 0.025
    m$settings$discount_after <- after
    m$settings$discount_costs_after <- costs
    m$settings$discount_effects_after <- effects
    m
  }
  drawn <- function(rows, weight = NA) {
    m <- pex_example("ipd_sim")
    m$settings$patient_rows <- rows
    m$settings$patient_weight <- weight
    m
  }
  # Stage 6d: a calculation that reads a table (tables reach a simulation's
  # formulas through the calculations, which the workbook computes).
  ssd_sim_tables <- unclass(pex_example("ssd_sim"))
  ssd_sim_tables$tables <- data.frame(name = "cost_by_hr", x = c(0, 0.5, 1),
                                      y = c(500, 900, 1600), by = NA)
  ssd_sim_tables$calculations <- data.frame(name = "cost_int_tab", description = "",
                                            expression = "lookup_linear(cost_by_hr, HR_int)")
  ssd_sim_tables$items$expression[ssd_sim_tables$items$name == "c_default"] <-
    "cost.sick + if (strategy == \"int\") cost_int_tab else 0"
  ssd_sim_tables <- .pex_as_model(ssd_sim_tables)
  # Stage 6d: changes at set times (item 258): a parameter and an item at the
  # start, a parameter later (whose calculation the macro computes again) and
  # an outcome later.
  ssd_sim_changes <- unclass(pex_example("ssd_sim"))
  ssd_sim_changes$calculations <- data.frame(name = "c_sicker", description = "",
                                             expression = "cost.sicker + 100")
  rx_cost <- ssd_sim_changes$reactions$event == "sicker" &
    ssd_sim_changes$reactions$target == "c_default"
  ssd_sim_changes$reactions$expression[rx_cost] <-
    "c_sicker + if (strategy == \"int\") cost.int else 0"
  ssd_sim_changes$timed_changes <- data.frame(
    time = c(3, 0, 6, 0), input = c("cost.sicker", "cost.int", "c_default", "fl.sick"),
    value = c("cost.sicker * 2", "cost.int * 0.9", "c_default * 1.5", "1"))
  ssd_sim_changes <- .pex_as_model(ssd_sim_changes)
  # The same counted backward, where an outcome a change sets is filled back
  # as the engine fills it.
  ssd_sim_changes_backward <- ssd_sim_changes
  ssd_sim_changes_backward$settings$accumulate <- "backward"
  # Stage 7: patients on one clock (constrained) without resources, with
  # random streams each patient keeps between its events, and with changes at
  # set times; the examples with resources (beds_sim, clinic_sim) run as they
  # are.
  shared <- function(m) {
    m$settings$constrained <- TRUE
    m
  }
  # Stage 7b: group sessions booked when a visit ends (with patients who
  # arrive over time), a pre-emptive resource with urgent patients first, and
  # beds whose units fall and rise at set times.
  clinic_sim_sessions <- local({
    m <- pex_example("clinic_sim")
    m$resources <- rbind(m$resources, .pex_df(list(name = "groups", kind = "sessions",
                                                   expression = "3", schedule = "0.002; 0.001"),
                                              "resources"))
    m$items <- rbind(m$items, .pex_df(list(name = "t_group", level = "patient_strategy",
                                           expression = "0", output = TRUE), "items"))
    rx <- m$reactions
    k <- which(rx$event == "done")[1L]
    new <- .pex_df(list(event = "done", action = "set", target = "t_group",
                        expression = "book_session(groups)"), "reactions")
    m$reactions <- rbind(rx[seq_len(k - 1L), ], new, rx[k:nrow(rx), ])
    m
  })
  clinic_sim_preempt <- local({
    x <- unclass(pex_example("clinic_sim"))
    x$items <- rbind(data.frame(name = "urgent", description = "Urgent", level = "patient",
                                expression = "ifelse(runif(1) < 0.2, 1, 0)", output = TRUE),
                     x$items)
    k <- x$reactions$action == "set" & x$reactions$target == "got"
    x$reactions$expression[k] <- "seize(doctors, ifelse(urgent == 1, 1, 2))"
    x$resources$preempt <- TRUE
    .pex_as_model(x)
  })
  # Stage 7c: linked patients in households of three, with every group
  # function, of items, the clock, the patient's number and a parameter, and
  # a signal after a delay.
  carers_sim_groups <- local({
    x <- unclass(pex_example("carers_sim"))
    x$items$expression[x$items$name == "pair"] <- "ceiling(patient / 3)"
    x$items <- rbind(x$items, data.frame(
      name = c("g_mean", "g_sum", "g_min", "g_max", "g_n"),
      description = c("Mean utility of the others", "Others severe",
                      "Earliest clock of the others", "Last of the others",
                      "Others in the group"),
      level = "patient_strategy", expression = "0", output = TRUE))
    row <- function(event, target, expression) {
      data.frame(event = event, strategy = "", action = "set", target = target,
                 expression = expression, condition = "")
    }
    new <- rbind(row("severe", "g_mean", "if (group_count() > 0) group_mean(q) else -1"),
                 row("severe", "g_sum", "group_sum(is_severe) + group_sum(r_severe)"),
                 row("severe", "g_min", "if (group_count() > 0) group_min(time) else -1"),
                 row("severe", "g_max", "if (group_count() > 0) group_max(patient) else -1"),
                 row("care_home", "g_n", "group_count() + 10 * group_sum(caring)"))
    rx <- x$reactions
    k <- which(rx$event == "severe")[1L]
    rx <- rbind(rx[seq_len(k - 1L), ], new, rx[k:nrow(rx), ])
    rx$expression[rx$event == "care_home" & rx$action == "signal"] <- "0.25 * is_severe"
    x$reactions <- rx
    .pex_as_model(x)
  })
  beds_sim_plan <- local({
    m <- pex_example("beds_sim")
    m$resources$expression[1L] <- "60"
    m$resources$schedule[1L] <- "1: 30; 3: 80; 6: 50"
    m
  })
  # Builder simulations whose people gain characteristics, by year and at an
  # event (L47, D390): each kind of time drawn again keeping the person's
  # luck (moves with effects that end and fade, death from other causes by a
  # life table or Gompertz's law, events).
  wizard_gain <- function(death) {
    m <- .pex_wizard_model(list(
      name = "Gains", type = "des", strategies = c("No statin", "Statin"),
      states = c("Healthy", "Sick", "Dead"), start = "Healthy", age = 60, age_sd = 5,
      other_death = 1,
      life_table = if (death == "life") list(country = "GBR", sex = "both", share = 0.5),
      horizon = 10, cycle = "year", patients = 300,
      moves = data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                         number = c(10, 2, 20)),
      effects = data.frame(strategy = "Statin", from = c("Healthy", "Sick"),
                           to = c("Sick", "Dead"), hr = c(0.5, 0.7)),
      effect_years = c(Statin = 3), effect_fade = c(Statin = 2),
      state_costs = c(Healthy = 100, Sick = 2000), utilities = c(Healthy = 0.9, Sick = 0.6),
      events = "Fall", event_rates = data.frame(event = "Fall", state = c("Healthy", "Sick"),
                                                rate = c(0.5, 1)),
      event_effects = data.frame(strategy = "Statin", event = "Fall", rr = 0.5),
      currency = "EUR", discount = 3, wtp = 30000, traits = c("Woman", "Smoker"),
      trait_shares = c(Woman = 50, Smoker = 20),
      trait_effects = data.frame(trait = c("Woman", "Smoker", "Smoker"),
                                 from = c("Healthy", "Healthy", "Sick"),
                                 to = c("Sick", "Sick", "Dead"), hr = c(0.8, 2, 1.5)),
      trait_other = c(Smoker = 2),
      trait_event_effects = data.frame(trait = "Smoker", event = "Fall", rr = 1.5),
      trait_gains = c(Smoker = 10), trait_gain_events = c(Woman = "Fall")))
    m
  }
  # Round 7b: the builder's place people wait for (L47, D398), on one clock
  # with each event's own random numbers.
  wizard_queue <- function(units) {
    .pex_wizard_model(list(
      name = "Queue", type = "des", strategies = c("No statin", "Statin"),
      states = c("Healthy", "Sick", "Dead"), start = "Healthy", age = 60, age_sd = 5,
      other_death = 1, horizon = 10, cycle = "year", patients = 150,
      moves = data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                         number = c(20, 2, 20)),
      first_year = data.frame(from = "Healthy", to = "Sick", number = 30),
      effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 0.5),
      state_costs = c(Healthy = 100, Sick = 2000), utilities = c(Healthy = 0.9, Sick = 0.6),
      events = "Fall", event_rates = data.frame(event = "Fall", state = c("Healthy", "Sick"),
                                                rate = c(0.5, 1)),
      currency = "EUR", discount = 3, wtp = 30000,
      queue = list(state = "Sick", name = "Beds", units = units)))
  }
  # Round 8: the builder's moves given by fitted curves, each person's own by
  # age and a characteristic gained (L42).
  wizard_curves <- function() {
    .pex_wizard_model(list(
      name = "Curves", type = "des", strategies = c("No statin", "Statin"),
      states = c("Healthy", "Sick", "Dead"), start = "Healthy", age = 60, age_sd = 8,
      other_death = 1, horizon = 15, cycle = "year", patients = 150,
      moves = data.frame(from = "Healthy", to = "Dead", number = 2),
      move_curves = data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"),
                               dist = c("weibull", "lognormal"), a = c(1.3, 1.6),
                               b = c(14, 0.9)),
      curve_coefs = data.frame(from = c("Healthy", "Healthy", "Sick"),
                               to = c("Sick", "Sick", "Dead"),
                               covariate = c("age", "Smoker", "age"),
                               coefficient = c(-0.02, -0.4, -0.015)),
      effects = data.frame(strategy = "Statin", from = c("Healthy", "Sick"),
                           to = c("Sick", "Dead"), hr = c(0.5, 0.8)),
      effect_years = c(Statin = 3), effect_fade = c(Statin = 2),
      state_costs = c(Healthy = 100, Sick = 2000), utilities = c(Healthy = 0.9, Sick = 0.6),
      events = "Fall", event_rates = data.frame(event = "Fall", state = c("Healthy", "Sick"),
                                                rate = c(0.5, 1)),
      currency = "EUR", discount = 3, wtp = 30000, traits = "Smoker",
      trait_shares = c(Smoker = 25), trait_gains = c(Smoker = 6)))
  }
  # Round 8d: the builder's other curves (L48): a generalised gamma by age
  # and a characteristic gained, and a spline by the age on arrival with a
  # share cured.
  wizard_curves2 <- function() {
    .pex_wizard_model(list(
      name = "Curves", type = "des", strategies = c("No statin", "Statin"),
      states = c("Healthy", "Sick", "Dead"), start = "Healthy", age = 60, age_sd = 8,
      other_death = 1, horizon = 15, cycle = "year", patients = 60,
      moves = data.frame(from = "Healthy", to = "Dead", number = 2),
      move_curves = data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"),
                               dist = c("gengamma", "spline"), a = c(2.4, NA),
                               b = c(0.8, NA), c = c(0.5, NA), d = NA, cure = c(0, 0.2),
                               mixture = TRUE, gamma = c("", "-1.8, 1.3, 0.05"),
                               knots = c("", "-2.4, 0.8, 2.1")),
      curve_coefs = data.frame(from = c("Healthy", "Healthy", "Sick"),
                               to = c("Sick", "Sick", "Dead"),
                               covariate = c("age", "Smoker", "age"),
                               coefficient = c(-0.02, -0.3, 0.02)),
      effects = data.frame(strategy = "Statin", from = c("Healthy", "Sick"),
                           to = c("Sick", "Dead"), hr = c(0.5, 0.8)),
      effect_years = c(Statin = 3), effect_fade = c(Statin = 2),
      state_costs = c(Healthy = 100, Sick = 2000), utilities = c(Healthy = 0.9, Sick = 0.6),
      currency = "EUR", discount = 3, wtp = 30000, traits = "Smoker",
      trait_shares = c(Smoker = 25), trait_gains = c(Smoker = 6)))
  }
  # Round 8: each person's own fitted curve (L42), drawn by qcurve() with a
  # strategy's hazard ratio that lasts and fades, and drawn again by hcurve()
  # and qcurve() at a gain, each person keeping their luck.
  curve_sim <- function(dist, a, b, extra = "", patients = 120L) {
    curve <- paste0("dist = \"", dist, "\", a = ", a, ", b = ", b, extra)
    pex_model(
      type = "des", name = paste("Each person's own", dist, "curve"),
      settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03, patients = patients),
      strategies = c("Usual", "New"),
      parameters = data.frame(name = c("hr_new", "c_year", "years_full", "years_fade"),
                              value = c(0.6, 1000, 3, 2)),
      items = data.frame(
        name = c("age", "luck", "hr_now", "c_on", "u_on"),
        level = c("patient", "patient", "patient_strategy", "patient_strategy",
                  "patient_strategy"),
        expression = c("rnorm(1, 60, 8)", "qexp(runif(1))",
                       "ifelse(strategy == \"New\", hr_new, 1)", "c_year", "0.8"),
        output = FALSE),
      events = data.frame(name = c("start", "gain", "death", "horizon")),
      reactions = data.frame(
        event = c("", "", "", "", "gain", "gain", "gain", "death", "horizon"),
        action = c("schedule", "schedule", "schedule", "schedule", "set", "set", "schedule",
                   "end", "end"),
        target = c("start", "death", "gain", "horizon", "luck", "hr_now", "death", "", ""),
        expression = c("0",
                       paste0("qcurve(", curve, ", hr = hr_now, keep = years_full, ",
                              "fade = years_fade, hazard = luck)"),
                       "2", "30",
                       paste0("luck - hcurve(0, time, ", curve, ", hr = hr_now, ",
                              "keep = years_full, fade = years_fade)"),
                       "hr_now * 1.5",
                       paste0("time + qcurve(", curve, ", from = time, hr = hr_now, ",
                              "keep = years_full - time, fade = years_fade, hazard = luck)"),
                       "", "")),
      outcomes = data.frame(variable = c("c_on", "u_on"), kind = c("cost", "qaly"),
                            accrual = "ongoing"))
  }
  # Stage 6d: patients who arrive over time (D330), at random and in turn
  # (with outcomes counted per cycle, whose cycles start at the arrival).
  arriving <- function(ex, arrival) {
    m <- pex_example(ex)
    m$settings$arrival <- arrival
    m
  }
  psm_more <- pex_model(
    name = "More curves", type = "psm",
    settings = pex_settings(cycle_length = 0.25, n_cycles = 60),
    states = data.frame(name = c("PF", "PD", "Dead"), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("A", "B", "C"),
    parameters = data.frame(name = c("g0", "g1", "g2", "mu", "sigma", "Q", "P"),
                            value = c(-2, 1.4, 0.03, 2.2, 0.6, -0.4, 0.8)),
    curves = data.frame(
      strategy = c("A", "A", "B", "B", "C", "C"), state = c("PF", "PD", "PF", "PD", "PF", "PD"),
      expression = c("surv_spline(time, c(g0, g1, g2), c(-2, 0.8, 3))",
                     "surv_genf(time, mu, sigma, Q, P)",
                     "surv_fp(time, -2.8, 0.3, 0.05, -0.5, 1, step = 0.25)",
                     "surv_spline_normal(time, c(-2.5, 1.1), c(-2, 3))",
                     "surv_spline_odds(time, c(-2, 1.2, 0.04, -0.02), c(-2, 0, 1.5, 3))",
                     "surv_genf(time, 3.2, 0.7, 0.8, 1.5)")),
    state_values = data.frame(state = c("PF", "PF", "PD", "PD"),
                              value = c("utility", "cost", "utility", "cost"),
                              expression = c("0.8", "1000", "0.5", "3000")))
  list(
    hiv_rates = hiv_rates,
    hiv_rates_td = hiv_rates_td,
    hiv_rates_floor = floor(hiv_rates_td, "75"),
    hiv_rates_exact = set(hiv_rates_td, correction = "exact"),
    hiv_rates_varying = varying(hiv_rates, 5, 0.5),
    hiv_varying = varying(hiv, 5, 2),
    hiv_floor_norms = norms(floor(hiv, "70"), "70"),
    hiv_floor_norms_by_sex = norms_by(floor_by(hiv, "70")),
    cancer_psm_floor_by_sex = floor_by(pex_example("cancer_psm"), "85"),
    hiv_rates_floor_by_sex = floor_by(hiv_rates_td, "75"),
    hiv_simpson = set(hiv, correction = "simpson"),
    sick_sicker_floor = floor(pex_example("sick_sicker"), "60"),
    cancer_psm_floor = floor(pex_example("cancer_psm"), "85"),
    cancer_psm_norms_varying = varying(norms(pex_example("cancer_psm"), "60"), 5, 1),
    built_curves = built,
    built_curves_floor = floor(built, "85"),
    sick_sicker_time_floor = set(floor(sst, "30"), n_cycles = 40L),
    sick_sicker_time_td = sst_td,
    tree_front = front,
    sequences = sequences,
    hiv_budget_priced = hiv_priced,
    hiv_budget_prevalent = hiv_prevalent,
    cancer_psm_budget = with_budget(pex_example("cancer_psm")),
    migraine_tree_budget = with_budget(pex_example("migraine_tree")),
    sick_sicker_time_budget = with_budget(sst),
    hiv_varying_budget = varying(hiv, 2, 1.5),
    tree_front_budget = with_budget(front, 4L),
    hiv_more = hiv_more,
    psm_more = psm_more,
    hiv_nbeta = hiv_nbeta,
    ssd_sim_cycles = ssd_sim_cycles,
    thr_sim_backward = thr_sim_backward,
    ebc_sim_regen = ebc_sim_regen,
    ssd_sim_months = clock("ssd_sim", "months"),
    ssd_sim_steps = stepped(pex_example("ssd_sim")),
    # A first rate of 0, then rates after a year (D417).
    ssd_sim_steps_zero = local({
      m <- stepped(pex_example("ssd_sim"), 1, 0.05, 0.03)
      m$settings$discount_costs <- 0
      m$settings$discount_effects <- 0
      m
    }),
    ssd_sim_steps_months = stepped(clock("ssd_sim", "months"), c(1.5, 4), c(0.02, 0.01),
                                   c(0.015, 0)),
    ssd_sim_cycles_steps = stepped(ssd_sim_cycles, c(0.5, 3)),
    thr_sim_backward_steps = stepped(thr_sim_backward, 1),
    cancer_sim_weeks = clock("cancer_sim", "weeks"),
    ipd_sim_drawn = drawn("with_replacement", "AGE"),
    ipd_sim_without = drawn("without_replacement"),
    ssd_sim_tables = ssd_sim_tables,
    ssd_sim_arrival = arriving("ssd_sim", "runif(1, 0, 4)"),
    cycles_sim_arrival = arriving("cycles_sim", "(patient %% 3) * 1.5"),
    # next_event_time() on the patient's clock with arrivals (D389).
    scotcvd_sim_arrival = arriving("scotcvd_sim", "(patient %% 4) * 0.75"),
    wizard_gain_life = wizard_gain("life"),
    wizard_gain_gompertz = wizard_gain("gompertz"),
    wizard_queue = wizard_queue(4),
    # Batches that start when full (survey C31).
    batch_sim = pex_model(
      type = "des", name = "batches", strategies = c("A", "B"),
      settings = pex_settings(patients = 30, simulation_seed = 3, constrained = TRUE,
                              arrival = "runif(1, 0, 1)"),
      parameters = data.frame(name = c("c", "size_a"), value = c(100, 4)),
      items = data.frame(name = c("t_start", "cost", "q"), level = "patient_strategy",
                         expression = c("-1", "0", "rexp(1, 2)"), output = c(TRUE, FALSE, FALSE)),
      events = data.frame(name = c("arrive", "group")),
      outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                            accrual = c("instant", "ongoing")),
      resources = data.frame(name = "batch", kind = "batches", expression = "size_a"),
      reactions = data.frame(event = c("", "arrive", "group", "group", "group"),
                             action = c("schedule", "join", "set", "set", "end"),
                             target = c("arrive", "batch", "t_start", "cost", ""),
                             expression = c("0", "group", "time", "c * (1 + q)", ""))),
    # A stock with a flow (survey C41): doses delivered and spoiling, taken by
    # patients who arrive over two years; strategy B doubles the delivery
    # when the stock falls below 5, and each patient schedules the time the
    # stock would reach 0.
    stock_sim = pex_model(
      type = "des", name = "stock", strategies = c("A", "B"),
      settings = pex_settings(patients = 40, simulation_seed = 5, constrained = TRUE,
                              arrival = "runif(1, 0, 2)"),
      parameters = data.frame(name = c("c", "start"), value = c(20, 10)),
      items = data.frame(name = c("got", "seen", "empty_in", "cost", "q"),
                         level = "patient_strategy", expression = c("0", "0", "0", "0", "0"),
                         output = c(TRUE, TRUE, TRUE, FALSE, FALSE)),
      events = data.frame(name = c("arrive", "leave")),
      outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                            accrual = c("instant", "ongoing")),
      resources = data.frame(name = "doses", kind = "stock", expression = "start",
                             schedule = "15; 0.1"),
      reactions = data.frame(
        event = c("", "arrive", "arrive", "arrive", "arrive", "arrive", "arrive", "leave"),
        strategy = c("", "", "", "", "B", "", "", ""),
        action = c("schedule", "set", "set", "set", "set", "set", "schedule", "end"),
        target = c("arrive", "seen", "got", "cost", "q", "empty_in", "leave", ""),
        expression = c("0", "stock_level(doses)", "ifelse(stock_level(doses) >= 1, 1, 0)",
                       "ifelse(got == 1, stock_add(doses, -1) * 0 + c, 0)",
                       "ifelse(stock_level(doses) < 5, stock_flow(doses, 30, 0.1) * 0, 0)",
                       "min(time_to_stock(doses, 0), 99)", "time + 0.5", ""))),
    # Patients who move during a run (survey C38): from two places to a
    # hospital by road and home again, the minutes read from a table with
    # two keys made by pex_travel_table(); strategy Fast goes to the nearer
    # hospital, a second table read between its keys.
    transfers_sim = local({
      ex <- pex_access_example()
      sites <- ex$facilities[1:3, c("id", "x", "y")]
      tab <- rbind(pex_travel_table(pex_travel_times(sites, sites, ex$network)),
                   data.frame(name = "wait", x = c(0, 1, 3), y = c(0.02, 0.05, 0.01), by = NA))
      pex_model(
        type = "des", name = "transfers", strategies = c("Usual", "Fast"),
        settings = pex_settings(patients = 30, simulation_seed = 2),
        parameters = data.frame(name = c("c_min", "rate_ill"), value = c(2, 0.5)),
        tables = tab,
        items = data.frame(
          name = c("place", "home", "minutes", "t_ill", "cost", "q"),
          level = c("patient", "patient", "patient_strategy", "patient", "patient_strategy",
                    "patient_strategy"),
          expression = c("ifelse(runif(1) < 0.5, 1, 3)", "place", "0", "rexp(1, rate_ill)", "0",
                         "1"),
          output = c(TRUE, FALSE, TRUE, FALSE, FALSE, FALSE)),
        events = data.frame(name = c("start", "ill", "at_hospital", "home_again", "death")),
        outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                              accrual = c("instant", "ongoing")),
        reactions = data.frame(
          event = c("", "", "", "ill", "ill", "at_hospital", "at_hospital", "home_again",
                    "home_again", "death"),
          strategy = c("", "", "", "Usual", "Fast", "", "", "", "", ""),
          action = c("schedule", "schedule", "schedule", "set", "set", "schedule", "schedule",
                     "set", "set", "end"),
          target = c("start", "ill", "death", "minutes", "minutes", "at_hospital", "home_again",
                     "place", "cost", ""),
          expression = c("0", "t_ill", "5", "lookup(travel, place, 2)",
                         "min(lookup(travel, place, 1), lookup(travel, place, 2))",
                         "time + minutes / 525960",
                         "time + minutes / 525960 + lookup_linear(wait, time)",
                         "home", "cost + c_min * minutes", "")))
    }),
    # A decision left to pex_rl() (survey F08), its default in a run.
    decide_sim = pex_model(
      type = "des", name = "switch", strategies = c("A", "B"),
      settings = pex_settings(patients = 200, simulation_seed = 4, wtp = 20000),
      parameters = data.frame(name = c("c_switch", "r_prog", "r_death"),
                              value = c(3000, 0.3, 0.1)),
      items = data.frame(name = c("old", "sw", "cost", "q"),
                         level = c("patient", "patient_strategy", "patient_strategy",
                                   "patient_strategy"),
                         expression = c("ifelse(runif(1) < 0.5, 1, 0)", "1", "0", "0.8"),
                         output = c(TRUE, TRUE, FALSE, FALSE)),
      events = data.frame(name = c("start", "prog", "death")),
      outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                            accrual = c("instant", "ongoing")),
      reactions = data.frame(
        event = c("", "", "", "prog", "prog", "prog", "death"),
        strategy = c("", "", "", "", "B", "", ""),
        action = c("schedule", "schedule", "schedule", "set", "set", "set", "end"),
        target = c("start", "prog", "death", "sw", "sw", "cost", ""),
        expression = c("0", "rexp(1, r_prog)", "rexp(1, r_death)", "decide(1 + old, 2)",
                       "decide(state = 1 + old, options = 2, default = 2)",
                       "cost + ifelse(sw == 2, c_switch * (1 + 20 * old), 0)", ""))),
    wizard_curves = wizard_curves(),
    wizard_curves2 = wizard_curves2(),
    curve_sim_weibull = curve_sim("weibull", "1.3", "9 * exp(-0.03 * (age - 60))"),
    curve_sim_weibull_ph = curve_sim("weibull_ph", "0.8", "0.08 * exp(0.03 * (age - 60))"),
    curve_sim_exponential = curve_sim("exponential", "0.1 * exp(0.03 * (age - 60))", "1"),
    curve_sim_gompertz = curve_sim("gompertz", "-0.05", "0.15 * exp(0.03 * (age - 60))"),
    curve_sim_loglogistic = curve_sim("loglogistic", "0.9", "6 * exp(-0.03 * (age - 60))"),
    curve_sim_lognormal = curve_sim("lognormal", "1.8 - 0.03 * (age - 60)", "0.9"),
    # Round 8d (L48 (c)): the other curves, and cure fractions.
    curve_sim_gamma = curve_sim("gamma", "1.6", "0.3 * exp(0.03 * (age - 60))", patients = 60L),
    curve_sim_gengamma = curve_sim("gengamma", "1.5 - 0.03 * (age - 60)", "0.8", ", c = 0.6",
                                   patients = 60L),
    curve_sim_gengamma_neg = curve_sim("gengamma", "1.5 - 0.03 * (age - 60)", "0.8",
                                       ", c = -0.6", patients = 60L),
    curve_sim_genf = curve_sim("genf", "1.5 - 0.02 * (age - 60)", "0.8", ", c = 0.4, d = 1.2",
                               patients = 60L),
    curve_sim_polyweibull = curve_sim("polyweibull", "0.7", "8 * exp(-0.02 * (age - 60))",
                                      ", c = 2.5, d = 12", patients = 60L),
    curve_sim_spline = curve_sim("spline", "c(-1.8 + 0.03 * (age - 60), 1.3, 0.05, -0.02)",
                                 "c(-2.4, 0.8, 1.4, 2.1)", patients = 60L),
    curve_sim_spline_odds = curve_sim("spline_odds", "c(-1.8 + 0.03 * (age - 60), 1.3, 0.05)",
                                      "c(-2.4, 1.1, 2.1)", patients = 60L),
    curve_sim_spline_normal = curve_sim("spline_normal", "c(-1.5 + 0.02 * (age - 60), 0.9, 0.04)",
                                        "c(-2.4, 1.1, 2.1)", patients = 60L),
    curve_sim_cure = curve_sim("weibull", "1.3", "9 * exp(-0.03 * (age - 60))", ", cure = 0.2"),
    curve_sim_cure_nonmixture = curve_sim("lognormal", "1.8 - 0.03 * (age - 60)", "0.9",
                                          ", cure = 0.25, mixture = FALSE", patients = 60L),
    ssd_sim_changes = ssd_sim_changes,
    ssd_sim_changes_backward = ssd_sim_changes_backward,
    ssd_sim_shared = shared(pex_example("ssd_sim")),
    streams_sim_shared = shared(pex_example("ssd_streams_sim")),
    # Draws in reactions on one clock (the patients' rows in turn), and each
    # event's own random numbers (D397), on one clock and not.
    sick_sicker_microsim_shared = shared(pex_example("sick_sicker_microsim")),
    sick_sicker_microsim_shared_streams = local({
      m <- shared(pex_example("sick_sicker_microsim"))
      m$settings$event_streams <- TRUE
      m
    }),
    thr_sim_streams = local({
      m <- pex_example("thr_sim")
      m$settings$event_streams <- TRUE
      m
    }),
    ssd_sim_changes_shared = shared(ssd_sim_changes),
    clinic_sim_sessions = clinic_sim_sessions,
    clinic_sim_preempt = clinic_sim_preempt,
    beds_sim_plan = beds_sim_plan,
    carers_sim_groups = carers_sim_groups
  )
}
extra <- live_models()
# System dynamics models beyond the examples: Euler's method, a lookup table,
# ramp, pulse, third-order delay and smoothing.
sd_extra <- list(sd_variant = pex_sd_model(
  stocks = data.frame(name = c("waiting", "treated"), initial = c("4000", "0")),
  flows = data.frame(
    name = c("referrals", "surgery", "dropouts"),
    from = c("", "waiting", "waiting"), to = c("waiting", "treated", ""),
    rate = c("referral_rate * (1 + growth * time) + pulse(800, 2, 0.5) + ramp(150, 3, 6)",
             "pmin(capacity * lookup_linear(cap_curve, time), delay3(waiting, 0.5) / min_wait)",
             "dropout * smooth3(waiting, 1)")),
  parameters = data.frame(name = c("referral_rate", "growth", "capacity", "min_wait", "dropout",
                                   "cost_op", "u_wait", "u_after"),
                          value = c(5000, 0.02, 4800, 0.25, 0.05, 6000, 0.6, 0.85)),
  tables = data.frame(name = "cap_curve", x = c(0, 2, 5, 10), y = c(0.9, 1, 1.2, 1.3)),
  outcomes = data.frame(name = c("cost", "qalys"), kind = c("cost", "effect"),
                        rate = c("cost_op * surgery", "u_wait * waiting + u_after * treated")),
  strategies = data.frame(strategy = c("Current", "More"), parameter = "capacity",
                          value = c(4800, 5600)),
  horizon = 8, dt = 0.25, method = "euler", name = "Variant"),
  # max() and min() of values with levels (element by element, as pmax() and
  # pmin()), in a flow and in an outcome.
  sd_levels = local({
    m <- pex_sd_example("chronic")
    fl <- m$flows
    fl$rate[fl$name == "diagnosis"] <- paste(
      "undiagnosed * (dx_rate + delay1(screen_boost, 2)) *",
      "(0.9 + 0.2 * min(undiagnosed) / max(undiagnosed, 1))")
    oc <- rbind(m$outcomes, data.frame(name = "peak_cost", kind = "cost",
                                       rate = "0.01 * max(min(treated), 2000 * dx_rate)"))
    # With two cost outcomes, none is named cost, the summary's total.
    oc$name[oc$name == "cost"] <- "care_cost"
    pex_sd_model(stocks = m$stocks, flows = fl, variables = m$variables, parameters = m$parameters,
                 dimensions = m$dimensions, outcomes = oc, strategies = m$strategies,
                 horizon = 6, dt = 0.25, name = "Levels")
  }))
# Networks: the examples, the diagnosis network with evidence (a state seen
# and soft evidence), and an influence diagram with a noisy-MAX node, a first
# decision that observes a node, a node revealed by an option, a decision of
# three options and a restriction.
net_extra <- list(
  net_diagnosis = list(net = pex_network_example("diagnosis")),
  net_test_treat = list(net = pex_network_example("test_treat")),
  net_evidence = list(net = pex_network_example("diagnosis"),
                      evidence = list(Test = "positive", Smoker = c(no = 0.3, yes = 0.9))),
  net_variant = list(net = pex_network(
    nodes = data.frame(
      name = c("Risk", "Exposure", "Severity", "Screen", "Finding", "Treat", "Cost", "QALY"),
      kind = c("chance", "chance", "chance", "decision", "chance", "decision", "cost",
               "effect"),
      states = c("low, high", "no, yes", "mild, moderate, severe", "no, yes", "neg, pos",
                 "none, drug, surgery", "", ""),
      parents = c("", "", "Risk, Exposure", "Risk", "Severity, Screen", "Finding, Screen",
                  "Screen, Treat", "Severity, Treat"),
      model = c("table", "table", "noisy_max", "table", "table", "table", "table", "table"),
      reveals = c("", "", "", "", "Screen = yes", "", "", "")),
    probabilities = data.frame(
      node = c("Risk", "Risk", "Exposure", "Exposure", rep("Severity", 9L), rep("Finding", 8L)),
      parents = c("", "", "", "", "", "", "", rep("Risk = high", 3L), rep("Exposure = yes", 3L),
                  rep("Severity = mild, Screen = yes", 2L),
                  rep("Severity = moderate, Screen = yes", 2L),
                  rep("Severity = severe, Screen = yes", 2L), rep("Screen = no", 2L)),
      state = c("low", "high", "no", "yes", rep(c("mild", "moderate", "severe"), 3L),
                rep(c("neg", "pos"), 4L)),
      probability = c(0.7, 0.3, 0.6, 0.4, 0.9, 0.08, 0.02, 0.5, 0.3, 0.2, 0.6, 0.3, 0.1,
                      0.9, 0.1, 0.4, 0.6, 0.1, 0.9, 1, 0)),
    values = data.frame(
      node = c(rep("Cost", 6L), rep("QALY", 9L)),
      parents = c(paste0("Screen = ", rep(c("no", "yes"), each = 3L), ", Treat = ",
                         rep(c("none", "drug", "surgery"), 2L)),
                  paste0("Severity = ", rep(c("mild", "moderate", "severe"), each = 3L),
                         ", Treat = ", rep(c("none", "drug", "surgery"), 3L))),
      value = c(0, 2000, 15000, 500, 2500, 15500, 9.5, 9.6, 9, 7, 8, 8.5, 4, 5.5, 7.5)),
    restrictions = data.frame(decision = "Treat", option = "surgery", when = "Screen = no"))),
  # Rows for several states and number ranges (survey A18): a general rule
  # with exceptions, evidence on the event.
  net_ranges = list(net = pex_network(
    nodes = data.frame(name = c("Age", "Sev", "Event"),
                       states = c("40,50,60,70,80", "mild,moderate,severe", "no,yes"),
                       parents = c("", "", "Age, Sev")),
    probabilities = data.frame(
      node = c(rep("Age", 5), rep("Sev", 3), rep("Event", 8)),
      parents = c(rep("", 8), "", "", "Age = 70..80, Sev = mild|moderate",
                  "Age = 70..80, Sev = mild|moderate", "Age >= 65", "Age >= 65", "Age = 80",
                  "Age = 80"),
      state = c("40", "50", "60", "70", "80", "mild", "moderate", "severe", "no", "yes",
                "no", "yes", "no", "yes", "no", "yes"),
      probability = c(0.1, 0.2, 0.3, 0.2, 0.2, 0.5, 0.3, 0.2, 0.9, 0.1, 0.7, 0.3, 0.4, 0.6,
                      0.5, 0.5))),
    evidence = list(Event = "yes")))
# Models written with their best policy (pex_mdp()): name_mdp, with pex_mdp()'s
# arguments where they are not its defaults.
mdps <- c("hiv", "thr", "tkr", "sick_sicker", "vaccination", "hiv_rates_exact", "hiv_varying",
          "hiv_floor_norms", "hiv_simpson", "sick_sicker_choice")
mdp_args <- list(sick_sicker_choice = list(base = "sick_sicker", states = c("Sick", "Sicker"),
                                           default = "B"))
# Models written with a distributional analysis (pex_dcea()): name_dcea.
dceas <- c("hiv", "cancer_severity", "migraine_tree", "tkr")
# Simulations (stage 6), with at most 1000 patients, and a simulation whose
# workbook has an input changed before its macro runs: name_changed, compared
# with PExEasy's run of the model with that input.
sim_patients <- 1000L
# Slow macros run fewer patients: the Scottish CVD model's adj_val() steps
# through each month (LibreOffice takes about 1.4 seconds a patient), and on
# one clock each patient's random streams are kept between its events; the
# variants of stage 7 run fewer patients to keep the check short.
sim_patients_at_most <- list(scotcvd_sim = 150L, scotcvd_sim_arrival = 100L, streams_sim_shared = 200L, beds_sim_plan = 200L,
                             carers_sim_groups = 300L)
sim_changes <- list(ssd_sim_changed = list(base = "ssd_sim", parameter = "HR_int", value = 0.6),
                    sick_sicker_microsim_changed = list(base = "sick_sicker_microsim",
                                                        parameter = "p_HS1", value = 0.25),
                    # Patients who live longer draw past the recorded numbers,
                    # from their streams as R draws them (stage 9a).
                    sick_sicker_microsim_longer = list(base = "sick_sicker_microsim",
                                                       parameter = "p_HD", value = 0.0025))
# Models written with their DSA (none for a simulation, whose Live PSA holds
# each sample's results) and a PSA of `n` samples: name_runs.
runs <- list(hiv = 30L, tkr = 12L, cancer_psm = 15L, migraine_tree = 40L, hiv_rates_floor = 10L,
             sick_sicker_time = 5L, ssd_sim = 6L, sick_sicker = 100L, screening_tree = 100L)

# Simulations whose PSA the macro runs again (PEX_RunPSA, stage 8c), each
# sample with the base case's random numbers, against PExEasy run with the
# sample's parameters and the base case's seed.
psa_reruns <- list(ssd_sim_psarun = list(base = "ssd_sim", patients = 300L, n_sim = 5L),
                   sick_sicker_microsim_psarun = list(base = "sick_sicker_microsim",
                                                      patients = 200L, n_sim = 4L))
# Simulations whose one-way analysis the macro runs again (PEX_RunDSA, stage
# 9a), against PExEasy's pex_run_dsa(), which runs each with the base seed.
# Access to care (stage 10a): straight lines and roads, nearest and within
# capacities, places in km and in longitude and latitude.
access_cases <- local({
  ex <- pex_access_example()
  ll <- data.frame(id = c("p1", "p2", "p3", "p4"), lon = c(-1.2, -1.0, -0.8, -1.4),
                   lat = c(52.9, 53.1, 52.8, 53.0), people = c(100, 250, 80, 40),
                   region = c("North", "North", "South", "South"))
  ll_f <- data.frame(id = c("H1", "H2"), lon = c(-1.15, -0.9), lat = c(52.95, 53.05),
                     capacity = c(300, 300))
  list(
    access_straight = function() pex_access(ex$people, ex$facilities, threshold = 45),
    access_road = function() pex_access(ex$people, ex$facilities, network = ex$network,
                                        threshold = 45),
    access_road_capacity = function() {
      pex_access(ex$people, ex$facilities, network = ex$network, threshold = 45,
                 capacity = TRUE)
    },
    access_straight_capacity = function() {
      pex_access(ex$people, ex$facilities, threshold = 45, capacity = TRUE)
    },
    access_lonlat = function() pex_access(ll, ll_f, speed = 60, detour = 1.2, threshold = 15),
    access_lonlat_capacity = function() {
      pex_access(ll, ll_f, speed = 60, detour = 1.2, threshold = 15, capacity = TRUE)
    },
    access_road_capacity_zeroed = function() {
      pex_access(ex$people, ex$facilities, network = ex$network, threshold = 45,
                 capacity = TRUE)
    },
    access_straight_capacity_zeroed = function() {
      pex_access(ex$people, ex$facilities, threshold = 45, capacity = TRUE)
    })
})
# Policies learned by simulation (stage 10b): the macro PEX_RunRL learns the
# policy again with R's random numbers, against pex_rl() with seed 1; a case
# with `written` is written from pex_rl() with that seed and the seed 1 in its
# cell, so that only the macro's own learning can pass.
rl_cases <- list(
  hiv_rl = list(base = "hiv", episodes = 2000, batch = 250),
  hiv_rl_reseeded = list(base = "hiv", episodes = 2000, batch = 250, written = 7),
  sick_sicker_rl = list(base = "sick_sicker", episodes = 3000, batch = 400),
  sick_sicker_rl_reseeded = list(base = "sick_sicker", episodes = 3000, batch = 400, written = 7),
  thr_rl = list(base = "thr", episodes = 1500, batch = 300, explore = 0.3))
# Policies by what is seen (stage 10c): the macro PEX_RunPOMDP works the
# policy out again, against pex_pomdp() with seed 1; `cycles` shortens the
# model so that its value stays exact, and `written` as for rl_cases.
pomdp_seen <- local({
  s <- pex_example("hiv")$states$name
  o <- rbind(c(0.8, 0.2, 0), c(0.2, 0.8, 0), c(0, 0, 1))
  dimnames(o) <- list(s[1:3], c("high", "low", "aids"))
  o
})
pomdp_cases <- list(
  hiv_pomdp_short = list(base = "hiv", cycles = 8L, beliefs = 30, simulate = 100),
  hiv_pomdp_short_reseeded = list(base = "hiv", cycles = 8L, beliefs = 30, simulate = 100,
                                  written = 7),
  hiv_pomdp = list(base = "hiv", beliefs = 30, simulate = 100),
  # Only combination therapy tests; monotherapy sees nothing of the living.
  hiv_pomdp_tests = list(base = "hiv", cycles = 8L, beliefs = 30, simulate = 100, observe = local({
    s <- pex_example("hiv")$states$name
    list(Monotherapy = matrix(1, 3, 1, dimnames = list(s[1:3], "none")),
         Combination = pomdp_seen)
  })),
  # Sick and Sicker confused, four strategies, 75 cycles.
  sick_sicker_pomdp = list(base = "sick_sicker", beliefs = 30, simulate = 100,
                           observe = rbind(Healthy = c(well = 1, ill = 0, worse = 0),
                                           Sick = c(well = 0, ill = 0.8, worse = 0.2),
                                           Sicker = c(well = 0, ill = 0.2, worse = 0.8))))
# Scenarios and subgroups run again (stage 9d): a model (made from an
# example), with its scenarios or subgroups.
with_rows <- function(m, slot, rows) {
  x <- unclass(m)
  x[[slot]] <- rbind(x[[slot]], rows)
  .pex_as_model(x)
}
scen_rows <- function(...) {
  a <- list(...)
  data.frame(scenario = a[[1L]], input = a[[2L]], value = a[[3L]], stringsAsFactors = FALSE)
}
scen_cases <- c(
  stats::setNames(lapply(c("hiv", "thr", "sick_sicker", "sick_sicker_time", "vaccination",
                           "cancer_psm", "diet_tree"), function(ex) {
    list(model = function() pex_example(ex), scenarios = TRUE)
  }), paste0(c("hiv", "thr", "sick_sicker", "sick_sicker_time", "vaccination", "cancer_psm",
               "diet_tree"), "_scen")),
  list(
    # Longer and odd time horizons, with Simpson's rule.
    hiv_scen_longer = list(scenarios = TRUE, model = function() {
      m <- pex_example("hiv")
      x <- unclass(m)
      x$settings$correction <- "simpson"
      with_rows(.pex_as_model(x), "scenarios",
                scen_rows(c("Horizon 9 years", "Horizon 31 years", "Horizon 31 years"),
                          c("time_horizon", "time_horizon", "rr_comb"), c("9", "31", "0.6")))
    }),
    lines_psm_sub = list(subgroups = TRUE, model = function() pex_example("lines_psm")),
    # Subgroups with their own time horizons and weights.
    hiv_sub_horizon = list(subgroups = TRUE, model = function() {
      pex_set_subgroups(pex_example("hiv"),
                        data.frame(time_horizon = c(12, 25), c_zido = c(2000, 2600)),
                        names = c("Short", "Long"), weights = c(1, 3))
    }),
    ssd_sim_scen = list(scenarios = TRUE, model = function() {
      m <- pex_example("ssd_sim")
      m$settings$patients <- 100L
      m
    }),
    # Rates that change after some years (D413), and scenarios that set a
    # discount rate, which then holds for the whole time horizon (D261).
    ssd_sim_scen_steps = list(scenarios = TRUE, model = function() {
      m <- pex_example("ssd_sim")
      m$settings$patients <- 100L
      m$settings$discount_costs <- 0.025
      m$settings$discount_effects <- 0.025
      m$settings$discount_after <- 2
      m$settings$discount_costs_after <- 0.015
      m$settings$discount_effects_after <- 0.01
      with_rows(m, "scenarios", scen_rows(c("Costs at 5%", "Effects at 0%"),
                                           c("discount_costs", "discount_effects"),
                                           c("0.05", "0")))
    }),
    # Scenarios of the method settings (stage 9e): the correction, the
    # discount timing and steps, with monthly cycles; the exact time in each
    # state in a run, and Simpson's rule in a run of an odd time horizon.
    cancer_psm_methods = list(scenarios = TRUE, model = function() {
      with_rows(pex_example("cancer_psm"), "scenarios", scen_rows(
        c("Start", "Simpson", "Mid-cycle", "By year", "By year"),
        c("correction", "correction", "discount_timing", "discount_steps", "discount_timing"),
        c("start", "simpson", "middle", "year", "end")))
    }),
    hiv_rates_methods = list(scenarios = TRUE, model = function() {
      with_rows(extra$hiv_rates, "scenarios", scen_rows(
        c("Exact", "End"), c("correction", "correction"), c("exact", "end")))
    }),
    hiv_rates_exact_methods = list(scenarios = TRUE, model = function() {
      with_rows(extra$hiv_rates_exact, "scenarios", scen_rows(
        c("Trapezoid", "Simpson 9 years", "Simpson 9 years"),
        c("correction", "correction", "time_horizon"), c("trapezoid", "simpson", "9")))
    }),
    ssd_sim_sub = list(subgroups = TRUE, model = function() {
      m <- pex_example("ssd_sim")
      m$settings$patients <- 100L
      pex_set_subgroups(m, data.frame(HR_int = c(0.6, 0.9)), names = c("Strong", "Weak"))
    }))
)
# Two-way and threshold analyses run again (stages 9b and 9c).
twoway_cases <- list(hiv_twoway = list(base = "hiv", x = "c_lami", y = "rr_comb",
                                       x_range = c(0, 10000), n = 5L),
                     cancer_psm_twoway = list(base = "cancer_psm", x = "hr_pfs", y = "hr_os", n = 4L),
                     ssd_sim_twoway = list(base = "ssd_sim", x = "util.sick", y = "HR_int", n = 3L,
                                           patients = 100L))
threshold_cases <- list(hiv_threshold = list(base = "hiv", parameter = "c_lami",
                                             intervention = "Combination", range = c(0, 10000),
                                             n = 11L),
                        ssd_sim_threshold = list(base = "ssd_sim", parameter = "cost.int",
                                                 intervention = "int", n = 4L, patients = 100L))
# The draws R makes by rejection (D396): a binomial draw in the patients'
# items (cancer_sim), seeded draws in events on one clock (beds_sim), and
# vectors of binomial, gamma and beta draws in the run's items, some drawing
# nothing in the base case (scotcvd_sim); `ranges` gives other ranges, `only`
# keeps the analysis to these parameters.
dsa_reruns <- list(ssd_sim_dsarun = list(base = "ssd_sim", patients = 300L),
                   sick_sicker_microsim_dsarun = list(base = "sick_sicker_microsim",
                                                      patients = 100L,
                                                      vary = c("p_HS1", "rr_S1", "c_S2", "u_S1")),
                   cancer_sim_dsarun = list(base = "cancer_sim", patients = 100L,
                                            vary = "p_female",
                                            only = c("p_female", "b_female_sp")),
                   beds_sim_dsarun = list(base = "beds_sim", patients = 60L,
                                          only = c("coef_noint", "HR_int")),
                   thr_sim_streams_dsarun = list(base = "thr_sim", patients = 100L,
                                                 settings = list(event_streams = TRUE),
                                                 vary = c("omr", "rrr", "lngamma"),
                                                 only = c("omr", "rrr", "lngamma")),
                   wizard_curves_dsarun = list(base = "wizard_curves", patients = 80L,
                                               vary = c("hr_statin_healthy_sick",
                                                        "c_sick"),
                                               only = c("hr_statin_healthy_sick", "c_sick")),
                   wizard_queue_dsarun = list(base = "wizard_queue", patients = 100L,
                                              vary = c("p_healthy_sick", "u_sick"),
                                              only = c("p_healthy_sick", "u_sick")),
                   sick_sicker_microsim_shared_dsarun = list(
                     base = "sick_sicker_microsim", patients = 60L,
                     settings = list(constrained = TRUE, event_streams = TRUE),
                     vary = c("p_HS1", "rr_S1"), only = c("p_HS1", "rr_S1")),
                   scotcvd_sim_dsarun = list(base = "scotcvd_sim", patients = 40L,
                                             vary = c("simd_mean", "p_male"),
                                             ranges = list(p_diabetes = c(0.05, 0.15),
                                                           cpd_sd = c(2, 6)),
                                             only = c("simd_mean", "p_male", "p_diabetes",
                                                      "cpd_sd")))

# The macro's copies of R's draws by rejection (D396) against R's own draws:
# a test macro, added for the check to a small simulation's macro, loads R's
# state before each run of draws, makes them with the macro's copies of R's
# algorithms and writes them with the state after them on Random numbers
# (column BH); every value and state must be R's.
macro_draws_cases <- c(
  lapply(list(c(0.05, 1), c(0.3, 0.37), c(0.999, 12.5), c(1, 1), c(1.5, 2), c(3.686, 1),
              c(3.7, 0.5), c(8, 1), c(13.022, 3), c(13.1, 1), c(50, 0.1), c(1000, 1)),
         \(p) list(fn = "rgamma", p = c(p, 0), r = \(n) stats::rgamma(n, p[1], scale = p[2]))),
  list(list(fn = "draw_tte gamma", p = c(2.5, 0.8, 0),
            r = \(n) stats::rgamma(n, 2.5, rate = 0.8))),
  lapply(list(c(0.2, 0.3), c(0.5, 10), c(1, 1), c(1.5, 2.5), c(3, 0.3), c(20, 10), c(0, 0),
              c(2, 0)),
         \(p) list(fn = "rbeta", p = c(p, 0), r = \(n) stats::rbeta(n, p[1], p[2]))),
  lapply(c(0.001, 0.5, 3, 9.99, 10, 10.5, 25, 100, 1234.5, 1e5),
         \(mu) list(fn = "rpois", p = c(mu, 0, 0), r = \(n) stats::rpois(n, mu))),
  lapply(list(c(1, 0.3), c(10, 0.5), c(50, 0.2), c(100, 0.29), c(100, 0.31), c(1000, 0.05),
              c(1000, 0.5), c(1e5, 0.7), c(37, 0.9), c(5000, 0.999), c(200, 0.6)),
         \(p) list(fn = "rbinom", p = c(p, 0), r = \(n) stats::rbinom(n, p[1], p[2]))),
  lapply(list(c(2, 0.3), c(0.5, 0.9), c(30, 0.05)),
         \(p) list(fn = "rnbinom", p = c(p, 0), r = \(n) stats::rnbinom(n, p[1], p[2]))),
  lapply(list(c(2, 3.5), c(0.5, 40)),
         \(p) list(fn = "rnbinom", p = c(p[1], p[1] / (p[1] + p[2]), p[2]),
                   r = \(n) stats::rnbinom(n, p[1], mu = p[2]))),
  lapply(list(c(5, 2), c(100, 30), c(3, 0)),
         \(p) list(fn = "rgamma_mse", p = c(p, 0), r = \(n) rgamma_mse(n, p[1], p[2]))),
  lapply(list(c(0.3, 0.1), c(0.9, 0.05), c(0.5, 0)),
         \(p) list(fn = "rbeta_mse", p = c(p, 0), r = \(n) rbeta_mse(n, p[1], p[2]))))

check_macro_draws <- function(ex) {
  n_each <- 300L
  old <- RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  on.exit(RNGkind(old[1L], old[2L], old[3L]), add = TRUE)
  cases <- lapply(seq_along(macro_draws_cases), function(k) {
    cs <- macro_draws_cases[[k]]
    set.seed(1000L + k)
    st <- .pex_sim_unsigned(.Random.seed[-1L])
    v <- as.numeric(cs$r(n_each))
    c(cs, list(state = st, values = v, after = .pex_sim_unsigned(.Random.seed[-1L])))
  })
  num <- function(x) {
    out <- sprintf("%.15g", x)
    if (as.numeric(out) != x) out <- sprintf("%.17g", x)
    toupper(out)
  }
  total <- length(cases) * (n_each + 6L)
  code <- c("", "Public Sub PEX_TestDraws()", "    Dim r As Long, out() As Variant",
            sprintf("    ReDim out(1 To %d, 1 To 1)", total),
            "    gDblMax = PexDblMax()", "    r = 1",
            vapply(cases, function(cs) {
              sprintf("    PexTestRun \"%s\", %s, %s, %s, %d, %s, r, out", cs$fn, num(cs$p[1]),
                      num(cs$p[2]), num(cs$p[3]), n_each,
                      paste(vapply(cs$state, num, ""), collapse = ", "))
            }, ""),
            sprintf("    Worksheets(\"Random numbers\").Range(\"BH1:BH%d\").Value = out", total),
            "End Sub", "",
            "Private Sub PexTestRun(ByVal fn As String, ByVal p1 As Double, ByVal p2 As Double, _",
            "        ByVal p3 As Double, ByVal cnt As Long, ByVal s0 As Double, ByVal s1 As Double, _",
            "        ByVal s2 As Double, ByVal s3 As Double, ByVal s4 As Double, ByVal s5 As Double, _",
            "        ByRef r As Long, out() As Variant)",
            "    Dim k As Long, j As Long",
            "    gMrg(0) = s0", "    gMrg(1) = s1", "    gMrg(2) = s2", "    gMrg(3) = s3",
            "    gMrg(4) = s4", "    gMrg(5) = s5", "    gMrgOn = True",
            "    For k = 1 To cnt", "        out(r, 1) = PexRejectValue(fn, p1, p2, p3)",
            "        r = r + 1", "    Next k",
            "    For j = 0 To 5", "        out(r, 1) = gMrg(j)", "        r = r + 1", "    Next j",
            "End Sub")
  ns <- asNamespace("PExEasy")
  orig <- get(".pex_vba_sim_engine", envir = ns)
  if (bindingIsLocked(".pex_vba_sim_engine", ns)) unlockBinding(".pex_vba_sim_engine", ns)
  assign(".pex_vba_sim_engine", paste(c(orig, code), collapse = "\n"), envir = ns)
  on.exit(assign(".pex_vba_sim_engine", orig, envir = ns), add = TRUE)
  m <- pex_example("cancer_sim")
  m$settings$patients <- 5L
  orig_file <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsm")),
                                               live = TRUE))
  bare <- file.path(work, "bare", basename(orig_file))
  strip_values(orig_file, bare)
  system(sprintf("env -u LD_LIBRARY_PATH PEX_MACRO=PEX_TestDraws python3 %s %s %s %s >/dev/null 2>&1",
                 shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                 shQuote(file.path(work, "lo")), shQuote(bare)))
  lo_file <- file.path(work, "lo", basename(orig_file))
  if (!file.exists(lo_file)) {
    return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
  }
  cells <- read_cells(lo_file)
  d <- cells[cells$sheet == "Random numbers" & grepl("^BH[0-9]+$", cells$ref), ]
  got <- d$num[order(as.integer(sub("^BH", "", d$ref)))]
  want <- unlist(lapply(cases, function(cs) c(cs$values, cs$after)), use.names = FALSE)
  if (length(got) != length(want)) {
    return(data.frame(example = ex, result = "FAILED",
                      detail = sprintf("the test macro wrote %d of %d values", length(got),
                                       length(want))))
  }
  rel <- abs(got - want) / pmax(abs(want), 1e-300)
  states <- unlist(lapply(seq_along(cases), function(k) (k - 1L) * (n_each + 6L) + n_each + 1:6))
  bad_case <- unique(ceiling(which(rel > 1e-13) / (n_each + 6L)))
  ok <- all(rel[states] == 0) && !length(bad_case)
  data.frame(example = ex, result = if (ok) "passed" else "FAILED",
             detail = sprintf(paste("%d runs of %d draws by the macro's copies of R's algorithms",
                                    "(%s): worst relative difference %.1e, states after each run",
                                    "%s%s"),
                              length(cases), n_each,
                              paste(unique(vapply(cases, `[[`, "", "fn")), collapse = ", "),
                              max(rel), if (all(rel[states] == 0)) "identical" else "DIFFER",
                              if (length(bad_case)) paste0("; runs differing: ",
                                paste(vapply(cases[bad_case], function(cs)
                                  paste0(cs$fn, "(", paste(cs$p, collapse = ", "), ")"), ""),
                                  collapse = "; ")) else ""))
}

# Models written with a PSA and an EVSI of pex_evsi() (stage 8b): Live EVSI
# against the R computation of its own method, for each design it takes.
evsi_cases <- list(
  cancer_psm_evsi_trial = list(base = "cancer_psm", n_sim = 100L, parameter = "hr_os",
                               design = "trial_survival", n = c(50, 200, 1000), followup = 2,
                               rate = 0.3),
  cancer_psm_evsi_binary = list(base = "cancer_psm", n_sim = 100L, parameter = "u_pf",
                                design = "binary", n = c(10, 100)),
  cancer_psm_evsi_gamma = list(base = "cancer_psm", n_sim = 100L, parameter = "c_pd",
                               design = "gamma_known", n = c(10, 100), sd = 300),
  sick_sicker_evsi_survival = list(base = "sick_sicker", n_sim = 100L, parameter = "r_HS1",
                                   design = "survival", n = c(25, 250), followup = 2),
  sick_sicker_evsi_poisson = list(base = "sick_sicker", n_sim = 100L, parameter = "r_S1H",
                                  design = "poisson", n = c(25, 250), followup = 1),
  sick_sicker_evsi_normal = list(base = "sick_sicker", n_sim = 100L, parameter = "u_S1",
                                 design = "normal_known", n = c(10, 100), sd = 0.1))

# A copy of a workbook with the value of a cell of a sheet of values changed.
set_value <- function(file, sheet, ref, value) {
  dir <- tempfile("set_")
  utils::unzip(file, exdir = dir)
  wb <- paste(readLines(file.path(dir, "xl/workbook.xml"), warn = FALSE), collapse = "")
  tags <- regmatches(wb, gregexpr("<sheet [^>]*>", wb))[[1L]]
  k <- grep(paste0('name="', sheet, '"'), tags, fixed = TRUE)
  p <- file.path(dir, "xl", "worksheets", paste0("sheet", k, ".xml"))
  x <- paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "")
  x <- sub(paste0('(<c r="', ref, '"[^>]*>)<v>[^<]*</v>'), paste0("\\1<v>", value, "</v>"), x)
  writeLines(x, p, useBytes = TRUE)
  files <- list.files(dir, recursive = TRUE, all.files = TRUE)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  unlink(file)
  utils::zip(file, c("[Content_Types].xml", setdiff(files, "[Content_Types].xml")), flags = "-q -X")
}

# Each patient's totals on the sheet Simulation, which the macro wrote, against
# `patients` (pex_run()'s), and whether the macro ran.
check_simulation <- function(cells, patients) {
  sim <- cells[cells$sheet == "Simulation", ]
  row <- as.integer(sub("^[A-Z]+", "", sim$ref))
  col <- sub("[0-9]+$", "", sim$ref)
  status <- sim$txt[col == "B" & row == row[col == "A" & sim$txt %in% "Status"][1L]]
  head <- max(row[col == "A" & sim$txt %in% "Strategy"])
  worst <- 0
  vars <- c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")
  for (j in seq_along(vars)) {
    cl <- .pex_xlsx_columns(2L + j)
    got <- sim$num[col == cl & row > head]
    got <- got[order(row[col == cl & row > head])]
    want <- patients[[vars[j]]]
    if (length(got) != length(want)) return(list(ran = FALSE, worst = Inf, status = status))
    worst <- max(worst, abs(got - want) / pmax(abs(want), 1))
  }
  list(ran = isTRUE(grepl("^Run by the macro", status)), worst = worst, status = status)
}

check <- function(ex) {
  if (ex == "macro_draws") return(check_macro_draws(ex))
  # A policy by what is seen (stage 10c): Live POMDP after the macro
  # PEX_RunPOMDP against pex_pomdp(): the policy's cost, QALYs and standard
  # error, its first choice, the value of its plan at the start, the shares on
  # each strategy, the trace, and the values that follow by formulas.
  pmc <- pomdp_cases[[ex]]
  if (!is.null(pmc)) {
    m <- pex_example(pmc$base)
    if (!is.null(pmc$cycles)) m$settings$n_cycles <- pmc$cycles
    args <- list(m, pmc$observe %||% pomdp_seen, beliefs = pmc$beliefs, simulate = pmc$simulate)
    x <- do.call(pex_pomdp, c(args, seed = 1))
    w <- x
    if (!is.null(pmc$written)) {
      w <- do.call(pex_pomdp, c(args, seed = pmc$written))
      w$seed <- 1
    }
    orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")), mdp = w,
                                            live = TRUE))
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH PEX_MACRO=PEX_RunPOMDP python3 %s %s %s %s >/dev/null 2>&1",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    d <- read_cells(lo_file)
    d <- d[d$sheet == "Live POMDP", ]
    at <- function(row, col) {
      k <- d$ref == paste0(.pex_xlsx_columns(col), row)
      if (any(k)) d$num[k][1L] else NA_real_
    }
    row_of <- function(text) {
      k <- d$txt %in% text & grepl("^A[0-9]+$", d$ref)
      as.integer(sub("^A", "", d$ref[k][1L]))
    }
    rel <- function(got, want) max(abs(got - want) / pmax(abs(want), 1))
    N <- nrow(x$trace) - 1L
    K <- length(x$strategies)
    r_val <- row_of("Option")
    got_val <- t(vapply(seq_len(nrow(x$values)), \(i) c(at(r_val + i, 2L), at(r_val + i, 3L)),
                        numeric(2)))
    r_inf <- row_of("Value of knowing the state: net benefit per person if the state were seen, over the policy")
    r_sh <- row_of("The share of the living on each strategy") + 1L
    got_sh <- outer(seq_len(N), seq_len(K), Vectorize(\(t, k) at(r_sh + t, 1L + k)))
    r_tr <- row_of("The cohort's shares in each state under the policy") + 1L
    got_tr <- outer(seq_len(N + 1L), seq_len(ncol(x$trace)), Vectorize(\(t, s) at(r_tr + t, 1L + s)))
    exact_txt <- d$txt[d$ref == paste0("B", r_inf + 3L)]
    want_txt <- if (isTRUE(x$exact)) "exact" else paste("averaged over",
                                                         format(x$simulate, big.mark = ","), "people")
    status <- d$txt[d$ref == "B4"]
    ran <- length(status) && startsWith(status[1L], "Run by the macro")
    worst <- max(rel(got_val, as.matrix(x$values[, c("cost", "qaly")])),
                 rel(at(r_val + 1L, 5L), x$values$se[1L]),
                 # a difference of net benefits, at their scale
                 abs(at(r_inf, 2L) - (x$values$nmb[2L] - x$values$nmb[1L])) /
                   max(1, abs(x$values$nmb[2L])),
                 rel(at(r_inf + 2L, 2L), x$bound),
                 rel(got_sh, matrix(x$shares$share, N, K)), rel(got_tr, unname(x$trace)))
    same_first <- isTRUE(at(r_inf + 1L, 2L) == match(x$first, x$strategies))
    ok <- ran && same_first && identical(exact_txt, want_txt) && is.finite(worst) && worst <= 1e-9
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED", detail = sprintf(
      "first choice %s, value %s; values, shares and trace %.1e; %s",
      if (same_first) "the same" else "DIFFERS", if (length(exact_txt)) exact_txt else "?", worst,
      if (length(status)) status[1L] else "no status")))
  }
  # A policy learned by simulation (stage 10b): Live RL after the macro
  # PEX_RunRL against pex_rl(): the learned strategy in each living state and
  # cycle, the people who met each choice, the learning curve, and the values,
  # regret and agreement, whose formulas follow the macro's policy.
  rlc <- rl_cases[[ex]]
  if (!is.null(rlc)) {
    m <- pex_example(rlc$base)
    args <- c(list(m), rlc[intersect(names(rlc), c("episodes", "batch", "explore"))])
    x <- do.call(pex_rl, c(args, seed = 1))
    w <- x
    if (!is.null(rlc$written)) {
      w <- do.call(pex_rl, c(args, seed = rlc$written))
      w$seed <- 1
    }
    orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")), mdp = w,
                                            live = TRUE))
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH PEX_MACRO=PEX_RunRL python3 %s %s %s %s >/dev/null 2>&1",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    d <- read_cells(lo_file)
    d <- d[d$sheet == "Live RL", ]
    at <- function(row, col) {
      k <- d$ref == paste0(.pex_xlsx_columns(col), row)
      if (any(k)) d$num[k][1L] else NA_real_
    }
    row_of <- function(text) {
      k <- d$txt %in% text & grepl("^A[0-9]+$", d$ref)
      as.integer(sub("^A", "", d$ref[k][1L]))
    }
    N <- ncol(x$map)
    L <- nrow(x$map)
    rel <- function(got, want) max(abs(got - want) / pmax(abs(want), 1))
    r_map <- row_of("The learned policy: the strategy's number in each state and cycle") + 1L
    states <- rownames(x$choice)
    liv <- match(rownames(x$map), states)
    got_map <- outer(liv, seq_len(N), Vectorize(\(s, t) at(r_map + s, 1L + t)))
    want_map <- matrix(match(x$map, x$strategies), L, N)
    r_vis <- row_of("People who met each choice") + 1L
    got_vis <- outer(seq_len(L), seq_len(N), Vectorize(\(i, t) at(r_vis + i, 1L + t)))
    r_cur <- row_of("The learning curve") + 1L
    nb <- nrow(x$curve)
    got_cur <- cbind(vapply(seq_len(nb), \(b) at(r_cur + b, 2L), 0),
                     vapply(seq_len(nb), \(b) at(r_cur + b, 3L), 0))
    r_val <- row_of("Option")
    got_val <- t(vapply(seq_len(nrow(x$values)), \(i) c(at(r_val + i, 2L), at(r_val + i, 3L)),
                        numeric(2)))
    r_reg <- row_of("Regret: net benefit per person short of the best policy")
    status <- d$txt[d$ref == "B4"]
    ran <- length(status) && startsWith(status[1L], "Run by the macro")
    same_policy <- isTRUE(all(got_map == want_map)) && isTRUE(all(got_vis == matrix(x$policy$people, L, N)))
    worst <- max(rel(got_cur[, 1L], x$curve$episodes), rel(got_cur[, 2L], x$curve$nmb),
                 rel(got_val, as.matrix(x$values[, c("cost", "qaly")])),
                 rel(at(r_reg, 2L), x$regret), rel(at(r_reg + 1L, 2L), x$agreement))
    ok <- ran && same_policy && is.finite(worst) && worst <= 1e-9
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED", detail = sprintf(
      "policy and people %s; curve, values, regret and agreement %.1e; %s",
      if (same_policy) "the same" else "DIFFER", worst,
      if (length(status)) status[1L] else "no status")))
  }
  # Access to care (stage 10a): Live access against pex_access(), its travel
  # times, each area's minutes and the summary overall and by region; with a
  # road network or capacities the macro PEX_RunAccess computes them.
  acs <- access_cases[[ex]]
  if (!is.null(acs)) {
    a <- acs()
    # A case named _zeroed writes 0 for the travel times and the people sent
    # that the macro computes, so that only the macro's own numbers can pass.
    w <- a
    if (grepl("_zeroed$", ex)) {
      w$times[is.finite(w$times)] <- 0
      w$assignment$people[] <- 0
    }
    orig <- suppressMessages(pex_write_xlsx(w, file.path(work, paste0(ex, ".xlsx")), live = TRUE))
    macro <- if (grepl("\\.xlsm$", orig)) "PEX_RunAccess" else ""
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH%s python3 %s %s %s %s >/dev/null 2>&1",
                   if (nzchar(macro)) paste0(" PEX_MACRO=", macro) else "",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    cells <- read_cells(lo_file)
    d <- cells[cells$sheet == "Live access", ]
    at <- function(row, col) {
      k <- d$ref == paste0(.pex_xlsx_columns(col), row)
      if (any(k)) d$num[k][1L] else NA_real_
    }
    row_of <- function(text) {
      k <- d$txt %in% text & grepl("^A[0-9]+$", d$ref)
      as.integer(sub("^A", "", d$ref[k][1L]))
    }
    A <- nrow(a$people)
    Fn <- nrow(a$facilities)
    rel <- function(got, want) {
      ok <- is.finite(want)
      if (!any(ok)) return(0)
      max(abs(got[ok] - want[ok]) / pmax(abs(want[ok]), 1))
    }
    t0 <- row_of("Travel minutes")
    got_t <- outer(seq_len(A), seq_len(Fn), Vectorize(\(i, j) at(t0 + i, 1L + j)))
    worst_t <- rel(as.vector(got_t), as.vector(a$times))
    f0 <- row_of("People sent")
    got_m <- vapply(seq_len(A), \(i) at(f0 + i, Fn + 4L), 0)
    worst_m <- rel(got_m, .pex_sp_area_minutes(a$assignment, a$people$id))
    s0 <- row_of("Overall")
    summ <- rbind(cbind(region = "Overall", a$overall, stringsAsFactors = FALSE),
                  if (!is.null(a$by_region)) a$by_region)
    worst_s <- 0
    for (r in seq_len(nrow(summ))) {
      got <- vapply(c(2L, 4L, 5L, 6L, 7L), \(col) at(s0 + r - 1L, col), 0)
      want <- unlist(summ[r, c("people", "mean_minutes", "p90_minutes", "within", "unserved")])
      worst_s <- max(worst_s, rel(got, want), na.rm = FALSE)
    }
    status <- d$txt[d$ref == "B4"]
    ran <- !nzchar(macro) || (length(status) && startsWith(status[1L], "Run by the macro"))
    ok <- ran && max(worst_t, worst_m, worst_s) <= 1e-9
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED", detail = sprintf(
      "times %.1e, areas' minutes %.1e, summary %.1e%s", worst_t, worst_m, worst_s,
      if (nzchar(macro)) paste0("; ", if (length(status)) status[1L] else "no status") else "")))
  }
  # The runs of scenarios and subgroups (stage 9d): by data tables in a
  # cohort model, by the macro in a simulation, against pex_run_scenarios()
  # and pex_run_subgroups(), each run's costs, QALYs and life years (and the
  # population of subgroups).
  scs <- scen_cases[[ex]]
  if (!is.null(scs)) {
    m <- scs$model()
    sc <- if (isTRUE(scs$scenarios)) pex_run_scenarios(m)
    sg <- if (isTRUE(scs$subgroups)) pex_run_subgroups(m)
    orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")),
                                            scenarios = sc, subgroups = sg, live = TRUE))
    macro <- if (!identical(m$type, "des")) "" else if (!is.null(sc)) "PEX_RunScenarios" else
      "PEX_RunSubgroups"
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH%s python3 %s %s %s %s >/dev/null 2>&1",
                   if (nzchar(macro)) paste0(" PEX_MACRO=", macro) else "",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    cells <- read_cells(lo_file)
    at <- function(sheet, row, col) {
      d <- cells[cells$sheet == sheet & cells$ref == paste0(.pex_xlsx_columns(col), row), ]
      if (nrow(d)) d$num[1L] else NA_real_
    }
    txt_at <- function(sheet, row, col) {
      d <- cells[cells$sheet == sheet & cells$ref == paste0(.pex_xlsx_columns(col), row), ]
      if (nrow(d)) d$txt[1L] else NA_character_
    }
    strategies <- m$strategies$name
    worst <- 0
    n_runs <- 0L
    for (part in list(list(res = sc, sheet = "Live scenarios", key = "scenario"),
                      list(res = sg, sheet = "Live subgroups", key = "subgroup"))) {
      if (is.null(part$res)) next
      runs <- part$res$runs
      labels <- unique(runs[[part$key]])
      d <- cells[cells$sheet == part$sheet & grepl("^B[0-9]+$", cells$ref) &
                   cells$txt %in% .pex_base_label, ]
      zrow <- max(as.integer(sub("^B", "", d$ref)))
      for (q in seq_along(labels)) for (s in seq_along(strategies)) {
        row <- zrow + q - 1L
        if (!identical(txt_at(part$sheet, row, 2L), labels[q])) {
          return(data.frame(example = ex, result = "FAILED",
                            detail = paste("row", row, "of", part$sheet, "is not", labels[q])))
        }
        want <- runs[runs[[part$key]] == labels[q] & runs$strategy == strategies[s], ]
        c0 <- 3L + 5L * (s - 1L)
        got <- c(at(part$sheet, row, c0 + 1L), at(part$sheet, row, c0 + 2L),
                 at(part$sheet, row, c0 + 4L))
        rel <- abs(got - c(want$cost, want$qaly, want$ly)) /
          pmax(abs(c(want$cost, want$qaly, want$ly)), 1)
        worst <- max(worst, rel, na.rm = FALSE)
      }
      n_runs <- n_runs + length(labels)
    }
    ok <- is.finite(worst) && worst <= 1e-9
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf("%d runs and their strategies: worst relative difference %.1e",
                                       n_runs, worst)))
  }
  # A two-way or threshold analysis run again (stages 9b and 9c): by data
  # tables in a cohort model (the threshold's search by its macro), by the
  # macro in a simulation, against PExEasy's own results.
  tws <- twoway_cases[[ex]]
  ths <- threshold_cases[[ex]]
  if (!is.null(tws) || !is.null(ths)) {
    spec <- if (is.null(tws)) ths else tws
    m <- pex_dsa_fill_ranges(pex_example(spec$base))
    if (!is.null(spec$patients)) m$settings$patients <- spec$patients
    if (!is.null(tws)) {
      res <- pex_twoway(m, tws$x, tws$y, x_range = tws$x_range, n = tws$n)
      orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")),
                                              twoway = res, live = TRUE))
      macro <- if (identical(m$type, "des")) "PEX_RunTwoway" else ""
    } else {
      res <- pex_threshold(m, ths$parameter, ths$intervention, range = ths$range, n = ths$n)
      orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")),
                                              threshold = res, live = TRUE))
      macro <- "PEX_RunThreshold"
    }
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH%s python3 %s %s %s %s >/dev/null 2>&1",
                   if (nzchar(macro)) paste0(" PEX_MACRO=", macro) else "",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    cells <- read_cells(lo_file)
    at <- function(sheet, row, col) {
      d <- cells[cells$sheet == sheet & cells$ref == paste0(.pex_xlsx_columns(col), row), ]
      if (nrow(d)) d$num[1L] else NA_real_
    }
    rel <- function(got, want) max(abs(got - want) / pmax(abs(want), 1))
    if (!is.null(tws)) {
      n <- length(res$x_values)
      s_names <- m$strategies$name
      K <- length(s_names)
      comp <- match(.pex_comparator(m), s_names)
      others <- setdiff(seq_len(K), comp)
      nb <- res$wtp * res$qaly[, s_names, drop = FALSE] - res$cost[, s_names, drop = FALSE]
      corner <- 9L + K + 1L + length(others) + 3L
      grid <- function(r0) {
        vapply(seq_len(n * n), \(g) at("Live two-way", r0 + (g - 1L) %/% n + 1L,
                                       2L + (g - 1L) %% n + 1L), 0)
      }
      same_best <- sum(grid(corner) == max.col(nb, ties.method = "first"))
      worst <- 0
      for (b in seq_along(others)) {
        worst <- max(worst, rel(grid(corner + b * (n + 3L)), nb[, others[b]] - nb[, comp]))
      }
      ok <- same_best == n * n && worst <= 1e-9
      detail <- sprintf("%d x %d grid: the best strategy at %d points of %d; net benefits %.1e",
                        n, n, same_best, n * n, worst)
    } else {
      n <- nrow(res$curve)
      curve <- vapply(seq_len(n), \(k) at("Live threshold", 10L + k, 2L), 0)
      out <- 10L + n + 4L
      got <- vapply(seq_along(res$thresholds), \(k) at("Live threshold", out + k - 1L, 2L), 0)
      span <- diff(range(res$curve$value))
      worst_t <- if (length(got)) max(abs(got - res$thresholds)) / span else 0
      ok <- rel(curve, res$curve$inmb) <= 1e-9 && worst_t <= 1e-9 &&
        is.na(at("Live threshold", out + length(got), 2L))
      detail <- sprintf("curve %.1e; %d thresholds found again, %.1e of the range",
                        rel(curve, res$curve$inmb), length(got), worst_t)
    }
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED", detail = detail))
  }
  dre <- dsa_reruns[[ex]]
  if (!is.null(dre)) {
    m <- pex_dsa_fill_ranges(if (dre$base %in% names(extra)) extra[[dre$base]] else
      pex_example(dre$base))
    m$settings$patients <- dre$patients
    for (nm in names(dre$settings)) m$settings[[nm]] <- dre$settings[[nm]]
    # Parameters without a distribution: 80% and 120% of a few values.
    for (nm in dre$vary) {
      k <- m$parameters$name == nm
      m$parameters$dsa_low[k] <- 0.8 * m$parameters$value[k]
      m$parameters$dsa_high[k] <- 1.2 * m$parameters$value[k]
    }
    for (nm in names(dre$ranges)) {
      k <- m$parameters$name == nm
      m$parameters$dsa_low[k] <- dre$ranges[[nm]][1L]
      m$parameters$dsa_high[k] <- dre$ranges[[nm]][2L]
    }
    if (!is.null(dre$only)) {
      k <- !m$parameters$name %in% dre$only
      m$parameters$dsa_low[k] <- NA
      m$parameters$dsa_high[k] <- NA
    }
    dsa <- pex_run_dsa(m)
    orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")), dsa = dsa,
                                            live = TRUE))
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH PEX_MACRO=PEX_RunDSA python3 %s %s %s %s >/dev/null 2>&1",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    cells <- read_cells(lo_file)
    d <- cells[cells$sheet == "Live DSA", ]
    row <- as.integer(sub("^[A-Z]+", "", d$ref))
    col <- sub("[0-9]+$", "", d$ref)
    runs <- dsa$runs
    key <- paste(runs$parameter, runs$bound)
    ids <- unique(key)
    strategies <- m$strategies$name
    worst <- 0
    for (s in seq_along(strategies)) {
      for (what in c("cost", "qaly")) {
        cl <- .pex_xlsx_columns(7L + 3L * (s - 1L) + (what == "qaly"))
        want <- vapply(ids, \(id) runs[[what]][key == id & runs$strategy == strategies[s]], 0)
        at <- col == cl & row >= 10L & row < 10L + length(ids)
        got <- d$num[at][order(row[at])]
        if (length(got) != length(want)) return(data.frame(example = ex, result = "FAILED",
                                                           detail = "runs missing on Live DSA"))
        worst <- max(worst, abs(got - want) / pmax(abs(want), 1e-12))
      }
    }
    res <- check_simulation(cells, pex_run(m)$patients)
    ok <- worst <= tol_rel && res$ran && res$worst <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf(paste("%d runs of the one-way analysis run again by the",
                                             "macro: worst relative difference %.1e from",
                                             "pex_run_dsa(); base case after it %.1e; %s"),
                                       length(ids), worst, res$worst, res$status)))
  }
  rerun <- psa_reruns[[ex]]
  if (!is.null(rerun)) {
    # The macro's PSA (PEX_RunPSA, stage 8c) against PExEasy run with each
    # sample's parameters and the base case's seed, and the base case after it.
    m <- pex_example(rerun$base)
    m$settings$patients <- rerun$patients
    psa <- pex_run_psa(m, n_sim = rerun$n_sim, seed = 11)
    orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")), psa = psa,
                                            live = TRUE))
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    system(sprintf("env -u LD_LIBRARY_PATH PEX_MACRO=PEX_RunPSA python3 %s %s %s %s >/dev/null 2>&1",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    p <- m$parameters
    used <- intersect(p$name, colnames(psa$params))
    used <- used[vapply(used, function(nm) any(psa$params[, nm] != p$value[p$name == nm]), TRUE)]
    strategies <- m$strategies$name
    want <- t(vapply(seq_len(rerun$n_sim), function(s) {
      ms <- m
      ms$parameters$value[match(used, p$name)] <- psa$params[s, used]
      pt <- pex_run(ms)$patients
      as.vector(rbind(tapply(pt$cost, pt$strategy, mean)[strategies],
                      tapply(pt$qaly, pt$strategy, mean)[strategies]))
    }, numeric(2L * length(strategies))))
    cells <- read_cells(lo_file)
    r <- cells[cells$sheet == "Live PSA runs", ]
    row <- as.integer(sub("^[A-Z]+", "", r$ref))
    col <- sub("[0-9]+$", "", r$ref)
    got <- vapply(.pex_xlsx_columns(1L + ncol(want) + seq_len(ncol(want))), function(cl) {
      at <- col == cl & row %in% (4L + seq_len(rerun$n_sim))
      r$num[at][order(row[at])]
    }, numeric(rerun$n_sim))
    worst <- max(abs(got - want) / pmax(abs(want), 1e-12))
    use <- cells$num[cells$sheet == "Live PSA" & cells$ref == "B6"]
    res <- check_simulation(cells, pex_run(m)$patients)
    ok <- isTRUE(use == 2) && worst <= tol_rel && res$ran && res$worst <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf(paste("%d samples run again by the macro: worst relative",
                                             "difference %.1e; base case after it %.1e; %s"),
                                       rerun$n_sim, worst, res$worst, res$status)))
  }
  change <- sim_changes[[ex]]
  if (!is.null(change)) {
    m <- pex_example(change$base)
    m$settings$patients <- min(m$settings$patients, sim_patients)
    orig <- suppressMessages(pex_write_xlsx(m, file.path(work, paste0(ex, ".xlsx")), live = TRUE))
    bare <- file.path(work, "bare", basename(orig))
    strip_values(orig, bare)
    k <- match(change$parameter, m$parameters$name)
    set_value(bare, "parameters", paste0(.pex_xlsx_columns(match("value", names(m$parameters))),
                                         k + 1L), change$value)
    system(sprintf("env -u LD_LIBRARY_PATH python3 %s %s %s %s >/dev/null 2>&1",
                   shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                   shQuote(file.path(work, "lo")), shQuote(bare)))
    lo_file <- file.path(work, "lo", basename(orig))
    if (!file.exists(lo_file)) {
      return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
    }
    m$parameters$value[k] <- change$value
    res <- check_simulation(read_cells(lo_file), pex_run(m)$patients)
    ok <- res$ran && res$worst <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf("%s = %s in the workbook: patients' totals %.1e; %s",
                                       change$parameter, change$value, res$worst, res$status)))
  }
  base_name <- sub("_(runs|dcea|mdp)$", "", ex)
  espec <- evsi_cases[[ex]]
  if (!is.null(espec)) base_name <- espec$base
  margs <- mdp_args[[base_name]]
  if (!is.null(margs)) base_name <- margs$base
  is_sd <- startsWith(ex, "sd_")
  is_net <- startsWith(ex, "net_")
  m <- if (is_net) net_extra[[ex]]$net else if (is_sd) {
    if (ex %in% names(sd_extra)) sd_extra[[ex]] else pex_sd_example(sub("^sd_", "", ex))
  } else if (base_name %in% names(extra)) {
    extra[[base_name]]
  } else pex_example(base_name)
  is_sim <- !is_net && !is_sd && identical(m$type, "des")
  if (is_sim) {
    m$settings$patients <- min(m$settings$patients, sim_patients_at_most[[ex]] %||% sim_patients)
  }
  orig <- file.path(work, paste0(ex, ".xlsx"))
  written <- tryCatch({
    if (is_net) {
      writeBin(.pex_net_xlsx(m, TRUE, evidence = net_extra[[ex]]$evidence), orig)
    } else if (!is.null(espec)) {
      psa <- pex_run_psa(m, n_sim = espec$n_sim, seed = 11)
      ev <- do.call(pex_evsi, c(list(psa, espec$parameter, espec$design, n = espec$n,
                                     method = "gaussian"),
                                espec[intersect(names(espec), c("sd", "followup", "rate"))]))
      orig <- pex_write_xlsx(m, orig, psa = psa, evsi = ev, live = TRUE)
    } else if (grepl("_runs$", ex)) {
      # The simulations' examples have no DSA limits: 95% of each distribution.
      if (is_sim) m <- pex_dsa_fill_ranges(m)
      orig <- pex_write_xlsx(m, orig, dsa = pex_run_dsa(m),
                             psa = pex_run_psa(m, n_sim = runs[[base_name]], seed = 11),
                             live = TRUE)
    } else if (grepl("_mdp$", ex)) {
      mdp <- do.call(pex_mdp, c(list(m), margs[setdiff(names(margs), "base")]))
      orig <- pex_write_xlsx(m, orig, mdp = mdp, live = TRUE)
    } else if (grepl("_dcea$", ex)) {
      orig <- pex_write_xlsx(m, orig, dcea = pex_dcea(m, patients = 1000), live = TRUE)
    } else {
      # A model with macro functions is written as an .xlsm (D384, stage 5b).
      orig <- suppressMessages(pex_write_xlsx(m, orig, live = TRUE))
    }
    TRUE
  }, error = function(e) conditionMessage(e))
  if (!isTRUE(written)) return(data.frame(example = ex, result = "not written", detail = written))
  bare <- file.path(work, "bare", basename(orig))
  strip_values(orig, bare)
  # A hard recalculation in LibreOffice, which also computes data tables. R
  # sets LD_LIBRARY_PATH to its own libraries, which LibreOffice must not load.
  system(sprintf("env -u LD_LIBRARY_PATH python3 %s %s %s %s >/dev/null 2>&1",
                 shQuote(normalizePath("tools/xlsx_recalc.py")), shQuote(profile),
                 shQuote(file.path(work, "lo")), shQuote(bare)))
  lo_file <- file.path(work, "lo", basename(orig))
  if (!file.exists(lo_file)) {
    return(data.frame(example = ex, result = "FAILED", detail = "LibreOffice wrote no file"))
  }
  a <- read_cells(orig)
  a <- a[a$formula, ]
  b <- read_cells(lo_file)
  b <- b[match(paste(a$sheet, a$ref), paste(b$sheet, b$ref)), ]
  num <- !is.na(a$num)
  # The EVPPI's gaps and results are differences of net benefits, rounded as
  # the net benefits are: on Live EVPPI each cell is compared at the scale of
  # its column's largest value.
  scale <- abs(a$num)
  voi <- num & a$sheet %in% c("Live EVPPI", "Live EVSI")
  if (any(voi)) {
    column <- paste(a$sheet, sub("[0-9]+$", "", a$ref))
    top <- tapply(abs(a$num[voi]), column[voi], max)
    scale[voi] <- top[column[voi]]
  }
  bad_num <- num & (is.na(b$num) | abs(a$num - b$num) > tol_abs + tol_rel * scale)
  bad_txt <- !num & !is.na(a$txt) & (is.na(b$txt) | a$txt != b$txt)
  worst <- max(c(0, abs(a$num - b$num)[num] / pmax(abs(a$num[num]), 1e-300)), na.rm = TRUE)
  # Each strategy's totals on Live results against pex_run().
  lo_all <- read_cells(lo_file)
  if (grepl("_mdp$", ex)) {
    # The best policy's and each strategy's values on Live MDP against pex_mdp().
    vals <- mdp$values
    lr <- lo_all[lo_all$sheet == "Live MDP", ]
    row <- as.integer(sub("^[A-Z]+", "", lr$ref))
    col <- sub("[0-9]+$", "", lr$ref)
    at <- function(r, c) lr$num[row == r & col == c]
    head_r <- max(row[col == "A" & lr$txt %in% "Option"])
    worst_total <- 0
    for (k in seq_len(nrow(vals))) {
      r <- min(row[col == "A" & lr$txt %in% vals$option[k] & row > head_r])
      got <- c(at(r, "B"), at(r, "C"))
      want <- c(vals$cost[k], vals$qaly[k])
      worst_total <- max(worst_total, abs(got - want) / pmax(abs(want), 1e-12))
    }
    ok <- !any(bad_num | bad_txt) && worst_total <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf(paste("%d formula cells, %d differ; worst relative",
                                             "difference %.1e; totals %.1e"),
                                       nrow(a), sum(bad_num | bad_txt), worst, worst_total)))
  }
  if (is_net) {
    # An influence diagram's strategies and policy on Live results against
    # pex_network_solve(); a network's query is checked cell by cell above, as
    # its cells hold pex_network_query()'s numbers.
    worst_total <- 0
    if (any(m$kind == "decision")) {
      sol <- pex_network_solve(m)
      lr <- lo_all[lo_all$sheet == "Live results", ]
      row <- as.integer(sub("^[A-Z]+", "", lr$ref))
      col <- sub("[0-9]+$", "", lr$ref)
      at <- function(r, c) lr$num[row == r & col == c]
      for (k in seq_len(nrow(sol$strategies))) {
        r <- min(row[col == "A" & lr$txt %in% sol$strategies$strategy[k]])
        got <- c(at(r, "B"), at(r, "C"))
        want <- c(sol$strategies$cost[k], sol$strategies$effect[k])
        worst_total <- max(worst_total, abs(got - want) / pmax(abs(want), 1e-12))
      }
      r <- min(row[col == "A" & lr$txt %in% "The policy"])
      got <- c(at(r, "B"), at(r, "C"))
      want <- c(sol$value$cost, sol$value$effect)
      worst_total <- max(worst_total, abs(got - want) / pmax(abs(want), 1e-12))
    }
    ok <- !any(bad_num | bad_txt) && worst_total <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf(paste("%d formula cells, %d differ; worst relative",
                                             "difference %.1e; totals %.1e"),
                                       nrow(a), sum(bad_num | bad_txt), worst, worst_total)))
  }
  if (is_sim) {
    # Each patient's totals, which the macro computed, against pex_run().
    res <- check_simulation(lo_all, pex_run(m)$patients)
    ok <- !any(bad_num | bad_txt) && res$ran && res$worst <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf(paste("%d formula cells, %d differ; patients' totals",
                                             "%.1e; %s"), nrow(a), sum(bad_num | bad_txt),
                                       res$worst, res$status)))
  }
  if (is_sd) {
    # Each strategy's outcomes on Live SD results against PExEasy's solver
    # (pex_sd_run()'s summary adds the outcomes of a kind into cost and effect).
    strategies <- pex_sd_run(m)$summary$strategy
    lr <- lo_all[lo_all$sheet == "Live SD results", ]
    row <- as.integer(sub("^[A-Z]+", "", lr$ref))
    col <- sub("[0-9]+$", "", lr$ref)
    worst_total <- 0
    for (k in seq_along(strategies)) {
      run <- .pex_sd_solve(m, strategies[k], keep = FALSE)
      r <- min(row[col == "A" & lr$txt %in% strategies[k]])
      for (j in seq_along(run$outcomes)) {
        got <- c(lr$num[row == r & col == .pex_xlsx_columns(2L * j)],
                 lr$num[row == r & col == .pex_xlsx_columns(2L * j + 1L)])
        want <- c(run$outcomes[[j]], run$undisc[[j]])
        worst_total <- max(worst_total, abs(got - want) / pmax(abs(want), 1e-12), na.rm = TRUE)
      }
    }
    ok <- !any(bad_num | bad_txt) && worst_total <= tol_rel
    return(data.frame(example = ex, result = if (ok) "passed" else "FAILED",
                      detail = sprintf(paste("%d formula cells, %d differ; worst relative",
                                             "difference %.1e; totals %.1e"),
                                       nrow(a), sum(bad_num | bad_txt), worst, worst_total)))
  }
  all_lr <- lo_all[lo_all$sheet == "Live results", ]
  row <- as.integer(sub("^[A-Z]+", "", all_lr$ref))
  col <- sub("[0-9]+$", "", all_lr$ref)
  s <- pex_run(m)$summary
  worst_total <- 0
  for (k in seq_len(nrow(s))) {
    r <- min(row[col == "A" & all_lr$txt %in% s$strategy[k]])
    got <- vapply(c("B", "C", "D", "E", "F", "G"), function(cl) all_lr$num[row == r & col == cl], 0)
    want <- c(s$cost[k], s$qaly[k], s$ly[k], s$cost_undisc[k], s$qaly_undisc[k], s$ly_undisc[k])
    worst_total <- max(worst_total, abs(got - want) / pmax(abs(want), 1e-12), na.rm = TRUE)
  }
  # The budget impact on Live budget (its first table) against pex_budget_impact().
  lb <- lo_all[lo_all$sheet == "Live budget", ]
  if (nrow(lb)) {
    all_c <- m$cost_categories$name
    chosen <- .pex_budget_choice(m$analysis_settings$budget_categories, all_c)
    bia <- pex_budget_impact(pex_run(m), categories = if (length(chosen) < length(all_c)) chosen)
    brow <- as.integer(sub("^[A-Z]+", "", lb$ref))
    bcol <- sub("[0-9]+$", "", lb$ref)
    for (y in seq_len(nrow(bia$years))) {
      got <- vapply(c("B", "C", "D", "E"), function(cl) lb$num[brow == 6L + y & bcol == cl], 0)
      want <- unlist(bia$years[y, c("cost_current", "cost_new", "impact", "cumulative_impact")])
      worst_total <- max(worst_total, abs(got - want) / pmax(abs(want), 1), na.rm = TRUE)
    }
  }
  ok <- !any(bad_num | bad_txt) && worst_total <= tol_rel
  data.frame(example = ex, result = if (ok) "passed" else "FAILED",
             detail = sprintf("%d formula cells, %d differ; worst relative difference %.1e; totals %.1e",
                              nrow(a), sum(bad_num | bad_txt), worst, worst_total))
}

examples <- commandArgs(TRUE)
if (!length(examples)) {
  examples <- c(Filter(function(n) pex_example(n)$type %in% c("markov", "psm", "decision_tree",
                                                               "des"),
                       eval(formals(pex_example)$name)), names(sim_changes), names(extra),
                paste0(names(runs), "_runs"), names(evsi_cases), names(psa_reruns),
                names(dsa_reruns), names(twoway_cases), names(threshold_cases), names(scen_cases),
                names(access_cases), names(rl_cases), names(pomdp_cases),
                paste0(dceas, "_dcea"), paste0("sd_", eval(formals(pex_sd_example)$name)),
                names(sd_extra), names(net_extra), paste0(mdps, "_mdp"), "macro_draws")
}
out <- do.call(rbind, lapply(examples, check))
print(out, right = FALSE, row.names = FALSE)
unlink(work, recursive = TRUE)
if (any(out$result == "FAILED")) quit(status = 1)
