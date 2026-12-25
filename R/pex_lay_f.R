# A summary of the results in plain words, for patients and the public (D320).

#' A summary in plain words for patients and the public
#'
#' Writes what the model compared and found in short sentences without
#' technical terms (D320): how much longer and how much better people live on
#' average with each strategy than with the comparator (life years and QALYs
#' undiscounted, the QALYs told as time in full health), what each costs the
#' health service per person, and whether it is good value at the
#' willingness to pay per QALY, judged on the discounted results as in the
#' report. With a PSA, it says in how many of 100 runs each strategy was the
#' best value for money. It ends with what the results cannot tell a reader.
#' It is a first draft for the authors to edit: it leaves out the model's own
#' description, which is seldom in plain words.
#'
#' @param model A `pex_model`.
#' @param results Its results from [pex_run()]; run when `NULL`.
#' @param psa Results of [pex_run_psa()], or `NULL`.
#' @param file A file to write: `.md`, `.html` or `.docx`; the format follows
#'   its extension unless `format` is given.
#' @param format `"markdown"`, `"html"` or `"docx"`.
#' @return The summary as text (Markdown or HTML), or the Word file's bytes,
#'   invisibly when `file` is given.
#' @seealso [pex_report()], [pex_methods()]
#' @export
#' @examples
#' cat(pex_lay_summary(pex_example("hiv")))
pex_lay_summary <- function(model, results = NULL, psa = NULL, file = NULL, format = NULL) {
  fn <- "pex_lay_summary"
  model <- .pex_read_model(model, fn)
  format <- .pex_doc_format(format, file, c("markdown", "html", "docx"), "markdown", fn)
  res <- if (is.null(results)) pex_run(model) else results
  if (!inherits(res, "pex_results")) {
    stop(fn, "(): 'results' must be the model's results from pex_run().", call. = FALSE)
  }
  title <- paste0("A summary in plain words: ", model$name)
  blocks <- Filter(Negate(is.null), .pex_lay_blocks(model, res, psa))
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

# An amount of money as a reader expects it: the currency's sign where it has
# a common one, else its code after the number.
.pex_lay_money <- function(x, currency) {
  sign <- c(GBP = "\u00a3", USD = "$", EUR = "\u20ac", AUD = "A$", CAD = "C$")[currency]
  n <- format(round(abs(x)), big.mark = ",", scientific = FALSE, trim = TRUE)
  if (is.na(sign)) paste(n, currency) else paste0(sign, n)
}

# A difference in years as words: months below a year, else years.
.pex_lay_time <- function(d) {
  if (abs(d) < 1) {
    m <- round(12 * abs(d))
    if (m == 0) return("about the same time")
    return(paste0("about ", m, if (m == 1) " month" else " months"))
  }
  paste0("about ", format(round(abs(d), 1), nsmall = 1), " years")
}

.pex_lay_blocks <- function(model, res, psa) {
  sm <- res$summary
  s <- model$settings
  cur <- s$currency %||% "GBP"
  wtp <- s$wtp
  comp <- .pex_comparator(model)
  others <- setdiff(sm$strategy, comp)
  tree <- model$type == "decision_tree"
  pick <- function(col, who) {
    v <- sm[[col]]
    if (is.null(v)) v <- sm[[sub("_undisc$", "", col)]]
    v[match(who, sm$strategy)]
  }
  compared <- paste0("This study used a computer model to compare ", .pex_and(sm$strategy),
                     ". Each is compared with ", comp, ", the comparison treatment.")
  found <- lapply(others, function(x) {
    d_ly <- pick("ly_undisc", x) - pick("ly_undisc", comp)
    d_q <- pick("qaly_undisc", x) - pick("qaly_undisc", comp)
    d_c <- pick("cost_undisc", x) - pick("cost_undisc", comp)
    life <- if (tree || !is.finite(d_ly)) NULL else if (round(12 * abs(d_ly)) == 0) {
      paste0("People given ", x, " live about as long as with ", comp, ".")
    } else {
      paste0("On average, people given ", x, " live ", .pex_lay_time(d_ly),
             if (d_ly > 0) " longer" else " less", " than with ", comp, ".")
    }
    quality <- if (!is.finite(d_q) || d_q == 0) {
      "Counting how well people feel as well as how long they live, the two are the same."
    } else if (round(12 * abs(d_q)) == 0) {
      paste0("Counting how well people feel as well as how long they live, ", x, " gives ",
             if (d_q > 0) "slightly more" else "slightly less", " health: less than a month ",
             "in full health.")
    } else {
      paste0("Counting how well people feel as well as how long they live, ", x, " gives ",
             if (d_q > 0) "the same as " else "less: the same as losing ", .pex_lay_time(d_q),
             " in full health", if (d_q > 0) " more", ".")
    }
    money <- paste0(x, " costs the health service ", .pex_lay_money(d_c, cur), " ",
                    if (d_c >= 0) "more" else "less", " per person than ", comp, ".")
    dc <- pick("cost", x) - pick("cost", comp)
    dq <- pick("qaly", x) - pick("qaly", comp)
    worth <- paste0("The health service usually pays up to ", .pex_lay_money(wtp, cur), " for each ",
                    "year of full health. ")
    value <- if (dq > 0 && dc <= 0) {
      paste0("Because ", x, " improves health and saves money, it is good value for money.")
    } else if (dq > 0) {
      icer <- dc / dq
      paste0(worth, x, " costs about ", .pex_lay_money(icer, cur), " for each extra year of full ",
             "health, so it is ", if (icer <= wtp) "good value for money" else
               "not good value for money at that price", ".")
    } else if (dc < 0) {
      paste0(x, " saves money but gives less health; whether that is worth it depends on how ",
             "much health people would give up.")
    } else {
      paste0(x, " costs more and does not improve health, so it is not good value for money.")
    }
    .pex_doc_p(paste(c(life, quality, money, value), collapse = " "))
  })
  sure <- if (!is.null(psa)) {
    ce <- pex_ceac(psa, wtp = wtp)
    best <- ce[ce$wtp == wtp & ce$prob > 0, , drop = FALSE]
    best <- best[order(-best$prob), , drop = FALSE]
    paste0("The numbers that go into the model are not known exactly. When they were varied ",
           "together ", format(psa$n_sim, big.mark = ","), " times, ",
           paste0(best$strategy, " was the best value for money in ", round(100 * best$prob),
                  " out of 100 runs", collapse = "; "), ".")
  } else {
    paste("The numbers that go into the model are not known exactly. The full report tests",
          "how much the results change when they change.")
  }
  if (!length(found)) {
    found <- list(.pex_doc_p("The model has one strategy, so there is nothing to compare."))
  }
  c(list(.pex_doc_h(1, paste0("A summary in plain words: ", model$name)),
         .pex_doc_h(2, "What was compared"), .pex_doc_p(compared),
         .pex_doc_h(2, "What the model found")),
    found,
    list(.pex_doc_h(2, "How sure we can be"), .pex_doc_p(sure),
         .pex_doc_h(2, "What this cannot tell you"),
         .pex_doc_p(paste("These are averages for a group of people, worked out with a model.",
                          "They may not apply to any one person. They are not medical advice:",
                          "decisions about your own care are for you and your doctor or",
                          "nurse."))))
}
