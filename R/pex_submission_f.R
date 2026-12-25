# Results tables laid out as in a company submission to NICE (D321).

#' Results tables laid out for a submission to NICE
#'
#' Lays the model's results out as the tables of NICE's template for company
#' submissions (D321): the base-case results, each strategy against the next
#' on the efficiency frontier (strategies dominated or extendedly dominated
#' marked); the pairwise results against the comparator; the net health
#' benefit at two thresholds; with a PSA, the probabilistic results and the
#' chance that each strategy is cost-effective; with a one-way analysis, its
#' ten largest effects on the ICER; with scenarios, their ICERs; and the
#' summary of the variables in the model, their distributions and sources.
#' Costs, QALYs and life years are discounted. Check each table against the
#' template's current version before submitting.
#'
#' @param model A `pex_model`.
#' @param results Its results from [pex_run()]; run when `NULL`.
#' @param psa,dsa,scenarios Results of [pex_run_psa()], [pex_run_dsa()] and
#'   [pex_run_scenarios()], or `NULL`.
#' @param intervention The strategy of the one-way and scenario tables; the
#'   first strategy that is not the comparator by default.
#' @param thresholds The two willingness-to-pay thresholds of the net health
#'   benefit and the probabilistic results.
#' @param file A file to write: `.md`, `.html` or `.docx`.
#' @param format `"markdown"`, `"html"` or `"docx"`.
#' @return A list of data frames, each with the attribute `caption`, of class
#'   `pex_submission`; or, with `file`, the text or the Word file's bytes,
#'   invisibly.
#' @seealso [pex_report()], [pex_icer()]
#' @export
#' @examples
#' tabs <- pex_submission_tables(pex_example("thr"))
#' tabs$base
pex_submission_tables <- function(model, results = NULL, psa = NULL, dsa = NULL,
                                  scenarios = NULL, intervention = NULL,
                                  thresholds = c(20000, 30000), file = NULL, format = NULL) {
  fn <- "pex_submission_tables"
  model <- .pex_read_model(model, fn)
  if (!is.numeric(thresholds) || length(thresholds) != 2L || any(!is.finite(thresholds)) ||
      any(thresholds <= 0)) {
    stop(fn, "(): 'thresholds' must be two positive numbers.", call. = FALSE)
  }
  res <- if (is.null(results)) pex_run(model) else results
  sm <- res$summary
  comp <- .pex_comparator(model)
  others <- setdiff(sm$strategy, comp)
  if (is.null(intervention)) intervention <- others[1L]
  if (length(others) && !intervention %in% others) {
    stop(fn, "(): 'intervention' must be one of ", paste(.pex_q(others), collapse = ", "), ".",
         call. = FALSE)
  }
  cur <- model$settings$currency %||% "GBP"
  money <- function(x) ifelse(is.finite(x), format(round(x), big.mark = ",", trim = TRUE), "")
  num <- function(x, d = 3) ifelse(is.finite(x), formatC(x, format = "f", digits = d), "")
  icer_text <- function(dc, dq) {
    ifelse(!is.finite(dc) | !is.finite(dq), "",
           ifelse(dq > 0 & dc <= 0, "Dominant",
                  ifelse(dq <= 0 & dc >= 0, "Dominated", money(dc / dq))))
  }
  ly <- function(who) sm$ly[match(who, sm$strategy)]
  cap <- function(df, text) structure(df, caption = text)
  tabs <- list()

  # Base case, incremental along the frontier.
  ic <- pex_icer(sm$cost, sm$qaly, sm$strategy)
  ref <- ic$compared_to
  for (k in which(is.na(ref) & ic$status != "reference")) {
    cheaper <- which(ic$status %in% c("reference", "frontier") & ic$cost <= ic$cost[k])
    ref[k] <- if (length(cheaper)) ic$strategy[cheaper[length(cheaper)]] else NA_character_
  }
  at <- match(ref, ic$strategy)
  inc_c <- ic$cost - ic$cost[at]
  inc_q <- ic$effect - ic$effect[at]
  inc_l <- ly(ic$strategy) - ly(ref)
  icer <- ifelse(ic$status == "dominated", "Dominated",
                 ifelse(grepl("extend", ic$status), "Extendedly dominated",
                        ifelse(ic$status == "reference", "", money(inc_c / inc_q))))
  base <- data.frame(ic$strategy, money(ic$cost), num(ly(ic$strategy)), num(ic$effect),
                     money(inc_c), num(inc_l), num(inc_q), icer, stringsAsFactors = FALSE)
  names(base) <- c("Technologies", paste0("Total costs (", cur, ")"), "Total LYG",
                   "Total QALYs", paste0("Incremental costs (", cur, ")"), "Incremental LYG",
                   "Incremental QALYs", paste0("ICER incremental (", cur, "/QALY)"))
  tabs$base <- cap(base, paste("Base-case results (deterministic), each strategy against the",
                               "previous one on the efficiency frontier"))

  # Pairwise against the comparator.
  if (length(others)) {
    at <- match(comp, sm$strategy)
    k <- match(others, sm$strategy)
    dc <- sm$cost[k] - sm$cost[at]
    dq <- sm$qaly[k] - sm$qaly[at]
    pair <- data.frame(others, money(dc), num(sm$ly[k] - sm$ly[at]), num(dq), icer_text(dc, dq),
                       stringsAsFactors = FALSE)
    names(pair) <- c("Technologies", paste0("Incremental costs (", cur, ")"),
                     "Incremental LYG", "Incremental QALYs",
                     paste0("ICER versus ", comp, " (", cur, "/QALY)"))
    tabs$pairwise <- cap(pair, paste0("Pairwise results against ", comp))
    nhb <- data.frame(others, money(dc), num(dq), num(dq - dc / thresholds[1L]),
                      num(dq - dc / thresholds[2L]), stringsAsFactors = FALSE)
    names(nhb) <- c("Technologies", paste0("Incremental costs (", cur, ")"),
                    "Incremental QALYs",
                    paste0("Incremental NHB at ", money(thresholds), " (QALYs)"))
    tabs$nhb <- cap(nhb, paste0("Net health benefit against ", comp))
  }

  # Probabilistic results.
  if (!is.null(psa)) {
    mc <- colMeans(psa$cost)
    mq <- colMeans(psa$qaly)
    st <- psa$strategies
    ce <- pex_ceac(psa, wtp = thresholds)
    pr <- function(w) ce$prob[ce$wtp == w][match(st, ce$strategy[ce$wtp == w])]
    j <- match(comp, st)
    dc <- mc - mc[j]
    dq <- mq - mq[j]
    pt <- data.frame(st, money(mc), num(mq), ifelse(st == comp, "", money(dc)),
                     ifelse(st == comp, "", num(dq)),
                     ifelse(st == comp, "", icer_text(dc, dq)),
                     num(pr(thresholds[1L]), 2), num(pr(thresholds[2L]), 2),
                     row.names = NULL, stringsAsFactors = FALSE)
    names(pt) <- c("Technologies", paste0("Mean total costs (", cur, ")"), "Mean total QALYs",
                   paste0("Incremental costs (", cur, ")"), "Incremental QALYs",
                   paste0("ICER versus ", comp, " (", cur, "/QALY)"),
                   paste0("Probability cost-effective at ", money(thresholds)))
    tabs$psa <- cap(pt, paste0("Probabilistic results (", format(psa$n_sim, big.mark = ","),
                               " samples)"))
  }

  # The one-way analysis's largest effects on the ICER.
  if (!is.null(dsa) && length(others)) {
    order <- pex_tornado(dsa, intervention, comp)$parameter
    r <- dsa$runs
    one <- function(p, b) {
      x <- r[r$parameter == p & r$bound == b, , drop = FALSE]
      i <- x[x$strategy == intervention, ]
      c0 <- x[x$strategy == comp, ]
      c(value = i$value[1L], icer = icer_text(i$cost - c0$cost, i$qaly - c0$qaly))
    }
    top <- utils::head(order, 10L)
    lo <- lapply(top, one, b = "low")
    hi <- lapply(top, one, b = "high")
    dt <- data.frame(top, r$description[match(top, r$parameter)],
                     vapply(lo, function(v) format(signif(as.numeric(v[["value"]]), 4)), ""),
                     vapply(hi, function(v) format(signif(as.numeric(v[["value"]]), 4)), ""),
                     vapply(lo, `[[`, "", "icer"), vapply(hi, `[[`, "", "icer"),
                     stringsAsFactors = FALSE)
    names(dt) <- c("Parameter", "Description", "Lower value", "Upper value",
                   paste0("ICER at the lower value (", cur, "/QALY)"),
                   paste0("ICER at the upper value (", cur, "/QALY)"))
    tabs$dsa <- cap(dt, paste0("One-way sensitivity analysis: the ten largest effects, ",
                               intervention, " against ", comp))
  }

  # Scenarios.
  if (!is.null(scenarios) && length(others)) {
    r <- scenarios$runs
    sc <- unique(r$scenario)
    row <- function(s, who, v) r[[v]][r$scenario == s & r$strategy == who]
    dc <- vapply(sc, function(s) row(s, intervention, "cost") - row(s, comp, "cost"), 1)
    dq <- vapply(sc, function(s) row(s, intervention, "qaly") - row(s, comp, "qaly"), 1)
    stab <- data.frame(sc, money(dc), num(dq), icer_text(dc, dq), row.names = NULL,
                       stringsAsFactors = FALSE)
    names(stab) <- c("Scenario", paste0("Incremental costs (", cur, ")"), "Incremental QALYs",
                     paste0("ICER (", cur, "/QALY)"))
    tabs$scenarios <- cap(stab, paste0("Scenario analyses, ", intervention, " against ", comp))
  }

  # The summary of the variables.
  pt <- .pex_parameter_table(model)
  unc <- trimws(paste0(pt$Distribution, ifelse(nzchar(pt$Uncertainty), paste0("; ",
                                                                             pt$Uncertainty), ""),
                       ifelse(nzchar(pt$`DSA low`) | nzchar(pt$`DSA high`),
                              paste0("; one-way range ", pt$`DSA low`, " to ", pt$`DSA high`), "")))
  vars <- data.frame(Variable = ifelse(nzchar(pt$Description), pt$Description, pt$Name),
                     Name = pt$Name, Value = pt$Value,
                     `Measurement of uncertainty and distribution` = unc,
                     Source = pt$Source, check.names = FALSE, stringsAsFactors = FALSE)
  tabs$variables <- cap(vars, "Summary of the variables applied in the economic model")

  tabs <- structure(tabs, class = "pex_submission")
  if (is.null(file) && is.null(format)) return(tabs)
  format <- .pex_doc_format(format, file, c("markdown", "html", "docx"), "markdown", fn)
  title <- paste0("Submission tables: ", model$name)
  blocks <- c(list(.pex_doc_h(1, title),
                   .pex_doc_p(paste("Laid out as in NICE's template for company submissions;",
                                    "costs, QALYs and life years discounted. Check each table",
                                    "against the template's current version."))),
              lapply(unclass(tabs), function(t) {
                .pex_doc_table(as.data.frame(t), paste0("l", strrep("r", ncol(t) - 1L)),
                               caption = attr(t, "caption"))
              }))
  if (format == "docx") {
    out <- .pex_docx(.pex_doc_html_body(blocks), title)
    if (!is.null(file)) writeBin(out, file)
    return(if (is.null(file)) out else invisible(out))
  }
  text <- if (format == "html") .pex_doc_html(blocks, title) else .pex_doc_md(blocks)
  if (!is.null(file)) {
    writeLines(enc2utf8(text), file, useBytes = TRUE)
    return(invisible(text))
  }
  text
}

#' @export
print.pex_submission <- function(x, ...) {
  for (t in unclass(x)) {
    cat(attr(t, "caption"), "\n", sep = "")
    print(as.data.frame(t), row.names = FALSE)
    cat("\n")
  }
  invisible(x)
}
