# A page of the app to fit survival curves (D77) ----------------------------------------

# Two columns pasted as text: the points read off a Kaplan-Meier curve (`what =
# "points"`: time and survival) or the numbers at risk printed under it
# (`"at_risk"`: time and number). The two values of a line are separated by a
# tab, a semicolon, a comma or spaces: the first of these that splits every
# line in two, else the first one present, to name the line at fault. Blank
# lines are skipped, a first line with no number in it is a header, and quotes
# around values and empty values at the end of a line are dropped. Returns a
# data frame whose attribute "lines" gives the line of each row as pasted.
.pex_read_pasted <- function(text, what) {
  label <- c(points = "points", at_risk = "numbers at risk")[[what]]
  pair <- c(points = "the time and the survival", at_risk = "the time and the number")[[what]]
  columns <- list(points = c("time", "survival"), at_risk = c("time", "n"))[[what]]
  refuse <- function(...) stop(..., call. = FALSE)
  lines <- strsplit(gsub("\r", "", paste(text, collapse = "\n"), fixed = TRUE), "\n",
                    fixed = TRUE)[[1L]]
  line_no <- which(grepl("[^[:space:]]", lines))
  lines <- lines[line_no]
  split <- function(sep) {
    parts <- if (sep == " ") {
      strsplit(trimws(lines), "[[:space:]]+")
    } else {
      strsplit(lines, sep, fixed = TRUE)
    }
    lapply(parts, function(x) {
      x <- gsub("^[[:space:]\"]+|[[:space:]\"]+$", "", x)
      x[seq_len(max(0L, which(nzchar(x))))]
    })
  }
  seps <- c("\t", ";", ",")
  seps <- c(seps[vapply(seps, \(s) any(grepl(s, lines, fixed = TRUE)), logical(1))], " ")
  for (sep in seps) {
    cells <- split(sep)
    if (all(lengths(cells) == 2L)) break
  }
  if (!all(lengths(cells) == 2L)) cells <- split(seps[1L])
  # A first line with no value that begins like a number (a digit, or a sign
  # or a decimal point before one) is a header. The lines of data are read in
  # decimal notation only (D133), so a mistyped number such as "1e" is refused,
  # not taken for a header (R reads "1e" as 1 before R 4.4.1 and as NA since).
  is_number <- function(x) is.finite(.pex_as_number(x))
  if (length(cells) > 0L && !any(grepl("^[-+]?[.]?[0-9]", cells[[1L]]))) {
    cells <- cells[-1L]
    line_no <- line_no[-1L]
  }
  if (length(cells) == 0L) refuse("Paste the ", label, ": one per line, ", pair, ".")
  for (i in seq_along(cells)) {
    k <- length(cells[[i]])
    if (k != 2L) {
      refuse("Line ", line_no[i], " of the ", label, " has ", k,
             if (k == 1L) " value" else " values", ": give two, ", pair, ".")
    }
    bad <- which(!is_number(cells[[i]]))
    if (length(bad) > 0L) {
      refuse("Line ", line_no[i], " of the ", label, ": ", .pex_q(cells[[i]][bad[1L]]),
             " is not a number. Write numbers with a decimal point and no thousands separators.")
    }
  }
  values <- matrix(as.numeric(unlist(cells)), ncol = 2L, byrow = TRUE)
  out <- stats::setNames(data.frame(values[, 1L], values[, 2L]), columns)
  attr(out, "lines") <- line_no
  out
}

# The lines of a text file in UTF-8. The byte-order mark that starts a file
# saved as "CSV UTF-8" is removed (by its bytes, so in any locale), and a line
# that is not UTF-8 is read by .pex_utf8(): in the session's encoding when
# that is not UTF-8 and holds it, else as Windows-1252 (the code page of a
# spreadsheet saved on Windows). The mark's bytes are written as escapes that
# PCRE reads, as in .pex_drop_bom(): text with bytes above 127 in the code
# would warn when PExEasy is installed in the C locale and runs in another.
.pex_file_lines <- function(path) {
  lines <- readLines(path, warn = FALSE)
  if (length(lines) > 0L) {
    lines[1L] <- sub("^\\xEF\\xBB\\xBF", "", lines[1L], perl = TRUE, useBytes = TRUE)
  }
  .pex_utf8(lines)
}

# A file with one row per person and the column names in its first line. The
# columns are separated by tabs, semicolons or commas, whichever the first line
# has outside quotes, in that order, else by spaces. Read with R's own reader:
# quoted text, blank or NA values as missing, and the columns of the types it
# makes, but kept as text when a value is a number only as R reads it, such as
# "1e" (.pex_file_column(), D133). Blank lines are skipped, so row k
# of the data is line `which(grepl("[^[:space:]]", .pex_file_lines(path)))[k +
# 1]` of the file. An unnamed column at the end with no values (from
# separators at the ends of the lines) is dropped. Fewer than `min_columns`
# columns are refused: a file with one column is usually one whose separator
# was not recognised, but a set of samples can have one parameter. With
# `row_names`, a column of the rows' names is left out, and the attribute
# `row_names` is TRUE: the first value of lines that all have one more value
# than the first line (as write.table() writes row names), or a first column
# without a name (as write.csv() and pandas write them).
.pex_read_data_file <- function(path, min_columns = 2L, row_names = FALSE) {
  refuse <- function(...) stop(..., call. = FALSE)
  lines <- .pex_file_lines(path)
  filled <- which(grepl("[^[:space:]]", lines))
  if (length(filled) == 0L) refuse("The file is empty.")
  first <- filled[1L]
  if (length(filled) == 1L) refuse("The file has no rows below its first line.")
  names_line <- gsub("\"[^\"]*\"", "", lines[first])
  sep <- ""
  for (s in c("\t", ";", ",")) {
    if (grepl(s, names_line, fixed = TRUE)) {
      sep <- s
      break
    }
  }
  con <- textConnection(lines[filled], encoding = "UTF-8")
  fields <- tryCatch(utils::count.fields(con, sep = sep, quote = "\"", blank.lines.skip = FALSE,
                                         comment.char = ""),
                     finally = close(con))
  fields <- fields[seq_along(filled)]
  mismatch <- function(k) {
    refuse("Line ", filled[k], " of the file has ", fields[k],
           if (fields[k] == 1L) " value" else " values", ", but its first line names ",
           fields[1L], if (fields[1L] == 1L) " column." else " columns.")
  }
  named_rows <- row_names && isTRUE(all(fields[-1L] == fields[1L] + 1L))
  # The number of values each line should have.
  width <- c(fields[1L], rep(fields[1L] + named_rows, length(fields) - 1L))
  bad <- which(is.na(fields) | fields != width)[1L]
  if (!is.na(bad)) {
    if (is.na(fields[bad])) {
      refuse("Line ", filled[bad], " of the file has a quote that does not close on the same line.")
    }
    mismatch(bad)
  }
  # A header one name short makes read.table() take the first column as the
  # rows' names; with `row.names = NULL` it keeps it as a column, which is
  # left out below, so that repeated or missing names stop nothing.
  x <- utils::read.table(text = lines[filled], header = TRUE, sep = sep, quote = "\"", dec = ".",
                         na.strings = c("", "NA"), comment.char = "", check.names = FALSE,
                         stringsAsFactors = FALSE, strip.white = TRUE, colClasses = "character",
                         row.names = NULL)
  if (named_rows) {
    # Lines that end with a separator have one value more too, an empty one.
    if (all(is.na(x[[ncol(x)]]))) mismatch(2L)
    x <- x[-1L]
  } else if (row_names && !nzchar(names(x)[1L]) && !all(is.na(x[[1L]]))) {
    x <- x[-1L]
    named_rows <- TRUE
  }
  # The names are checked before the columns are taken: `[` would make
  # repeated names unique.
  keep <- nzchar(names(x)) | !vapply(x, \(v) all(is.na(v)), logical(1))
  if (sum(keep) < min_columns) {
    if (min_columns > 1L) {
      refuse("The file has only one column: separate the columns with commas, semicolons or ",
             "tabs.")
    }
    refuse("The file has no column with a name in its first line.")
  }
  if (!all(nzchar(names(x)[keep])) || anyDuplicated(names(x)[keep])) {
    refuse("Every column needs a name of its own in the first line of the file.")
  }
  x <- x[keep]
  x[] <- lapply(x, .pex_file_column)
  if (named_rows) attr(x, "row_names") <- TRUE
  x
}

# A column of a file read as text, of the type read.table() would make it
# (whole numbers, numbers, TRUE and FALSE, or text), except that a column of
# numbers with a value that is a number only as R reads it, such as "1e" or
# "0x1A", stays text (D133).
.pex_file_column <- function(v) {
  out <- utils::type.convert(v, as.is = TRUE, na.strings = character(0))
  if (is.numeric(out)) {
    num <- .pex_as_number(v)
    if (any(is.na(num) & !is.nan(num) & !is.na(v))) return(v)
  }
  out
}

# Puts `expression` into strategy `strategy` of the model: as the curve of
# alive state `state` of a partitioned survival model, or as the transition
# probability from `from` to `to` of a Markov model. A formula already there
# is replaced in place.
.pex_place_formula <- function(model, strategy, expression, state = NULL, from = NULL,
                               to = NULL) {
  refuse <- function(...) stop(..., call. = FALSE)
  chosen <- function(x) length(x) == 1L && !is.na(x) && nzchar(x)
  if (!chosen(strategy)) refuse("Choose the strategy.")
  if (!strategy %in% model$strategies$name) refuse("There is no strategy ", .pex_q(strategy), ".")
  x <- unclass(model)
  if (model$type == "psm") {
    if (!chosen(state)) refuse("Choose the state of the curve.")
    if (!state %in% model$states$name[!model$states$dead]) {
      refuse(.pex_q(state), " is not an alive state of the model.")
    }
    k <- which(x$curves$strategy == strategy & x$curves$state == state)
    if (length(k) > 0L) {
      x$curves$expression[k] <- expression
    } else {
      x$curves <- rbind(x$curves, data.frame(strategy = strategy, state = state,
                                             expression = expression))
    }
  } else {
    if (!chosen(from) || !chosen(to)) refuse("Choose the states the transition goes from and to.")
    unknown <- setdiff(c(from, to), model$states$name)
    if (length(unknown) > 0L) refuse(.pex_q(unknown[1L]), " is not a state of the model.")
    k <- which(x$transitions$strategy == strategy & x$transitions$from == from &
                 x$transitions$to == to)
    if (length(k) > 0L) {
      x$transitions$expression[k] <- expression
    } else {
      x$transitions <- rbind(x$transitions, data.frame(strategy = strategy, from = from, to = to,
                                                       expression = expression))
    }
  }
  .pex_as_model(x)
}

# The name of the hazard ratio that gives `strategy` its curve from another
# strategy's (D215): "hr", the strategy and the curve's states (the state of a
# partitioned survival model's curve, or a transition's two) in lower-case
# ASCII, a name without such letters taking its kind and position
# ("strategy2"), cut to the longest name a model takes.
.pex_hr_name <- function(model, strategy, states) {
  key <- function(x, kind, names) {
    k <- gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(.pex_wizard_ascii(x))))
    ifelse(nzchar(k), k, paste0(kind, match(x, names)))
  }
  parts <- c("hr", key(strategy, "strategy", model$strategies$name),
             key(states, "state", model$states$name))
  sub("_+$", "", substr(paste(parts, collapse = "_"), 1L, .pex_max_name_chars))
}

# A curve's formula with hazard ratio `hr` (a name) and proportional hazards:
# the survival raised to it (`psm`), or the probability of a transition
# through apply_hr(), 1 - (1 - p)^hr, which is exact for each cycle.
.pex_hr_formula <- function(formula, hr, psm) {
  if (!psm) return(paste0("apply_hr(", formula, ", ", hr, ")"))
  e <- str2lang(formula)
  plain <- is.name(e) || is.numeric(e) ||
    (is.call(e) && is.name(e[[1L]]) && make.names(as.character(e[[1L]])) == as.character(e[[1L]]))
  paste0(if (plain) formula else paste0("(", formula, ")"), "^", hr)
}

# The model where `other` has `strategy`'s curve `formula` (already placed for
# `strategy`) with hazard ratio `hr` (D215): a parameter, lognormal from its
# 95% `interval` when one is given (the standard error on the log scale and the
# interval as its DSA range), fixed otherwise; a parameter of its name is
# replaced. A list of the model, the hazard ratio's name and the formula.
.pex_place_hr <- function(model, strategy, other, formula, hr, interval = NULL, state = NULL,
                          from = NULL, to = NULL) {
  refuse <- function(...) stop(..., call. = FALSE)
  if (identical(other, strategy)) {
    refuse("Choose a strategy for the hazard ratio other than the curve's own.")
  }
  if (!other %in% model$strategies$name) refuse("There is no strategy ", .pex_q(other), ".")
  if (!(length(hr) == 1L && is.finite(hr) && hr > 0)) {
    refuse("The hazard ratio must be a number above 0.")
  }
  ci <- length(interval) > 0L
  if (ci && !(length(interval) == 2L && all(is.finite(interval)) && interval[1L] > 0 &&
              interval[1L] < interval[2L])) {
    refuse("The 95% interval of the hazard ratio must be two numbers above 0, the lower one ",
           "first, such as 0.55 0.89.")
  }
  if (ci && (hr < interval[1L] || hr > interval[2L])) {
    refuse("The hazard ratio, ", hr, ", is not inside its 95% interval.")
  }
  psm <- model$type == "psm"
  name <- .pex_hr_name(model, other, if (psm) state else c(from, to))
  where <- if (psm) paste("curve of", state) else paste("transition from", from, "to", to)
  row <- data.frame(name = name,
                    description = paste0("Hazard ratio of ", other, "'s ", where, " versus ",
                                         strategy, "'s"),
                    value = hr, dist = if (ci) "lognormal" else "fixed",
                    se = if (ci) pex_se_from_ci(interval[1L], interval[2L], "lognormal") else NA,
                    min = NA_real_, max = NA_real_, dsa_low = if (ci) interval[1L] else NA,
                    dsa_high = if (ci) interval[2L] else NA)
  x <- unclass(model)
  k <- match(name, x$parameters$name)
  if (is.na(k)) {
    x$parameters <- rbind(x$parameters, .pex_df(row, "parameters"))
  } else {
    x$parameters[k, names(row)] <- row
  }
  hr_formula <- .pex_hr_formula(formula, name, psm)
  list(model = .pex_place_formula(.pex_as_model(x), other, hr_formula, state = state, from = from,
                                  to = to),
       name = name, formula = hr_formula)
}

# The external survival typed on page 6a (D301): a line per time, "time,
# survival, SE" and optionally ", group"; NULL for none. A line that does not
# read stops the fit with its number.
.pex_parse_external <- function(text) {
  lines <- trimws(strsplit(text %||% "", "\n", fixed = TRUE)[[1L]])
  lines <- lines[nzchar(lines)]
  if (length(lines) == 0L) return(NULL)
  rows <- lapply(seq_along(lines), function(i) {
    parts <- trimws(strsplit(lines[i], ",", fixed = TRUE)[[1L]])
    nums <- suppressWarnings(as.numeric(parts[1:3]))
    if (length(parts) < 3L || length(parts) > 4L || anyNA(nums)) {
      stop("pex_fit_survival(): line ", i, " of the external survival must read time, ",
           "survival, SE and, with groups, the group.", call. = FALSE)
    }
    data.frame(time = nums[1L], survival = nums[2L], se = nums[3L],
               group = if (length(parts) == 4L) parts[4L] else NA_character_)
  })
  do.call(rbind, rows)
}

# A message of pex_fit_survival() or pex_add_survival_fit() as the page shows
# it: without the function's name, and a row of the data as its line in the
# file (`lines` holds the line of each row the function was given).
.pex_fit_message <- function(msg, lines = NULL) {
  msg <- sub("^[a-z_]+\\(\\): ", "", msg)
  row <- regmatches(msg, regexec("^row ([0-9]+) of ", msg))[[1L]]
  if (length(row) > 0L && !is.null(lines)) {
    msg <- sub(row[1L], paste0("line ", lines[as.integer(row[2L])], " of the file: "), msg,
               fixed = TRUE)
  }
  paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L))
}

# A message of pex_reconstruct_ipd() in the page's words: its arguments as the
# boxes of the page, and a row of a table as the line pasted.
.pex_rebuild_message <- function(msg, points_lines = NULL, at_risk_lines = NULL) {
  msg <- sub("^pex_reconstruct_ipd\\(\\): ", "", msg)
  row <- regmatches(msg, regexec("\\brow ([0-9]+)", msg, perl = TRUE))[[1L]]
  lines <- if (grepl("at.risk", msg)) at_risk_lines else points_lines
  if (length(row) > 0L && !is.null(lines)) {
    msg <- sub(row[1L], paste("line", lines[as.integer(row[2L])]), msg, fixed = TRUE)
  }
  words <- c("'curve' needs" = "the points need", "'curve'" = "the points",
             "'at_risk'" = "the numbers at risk", "'events'" = "the total number of events",
             ", or NULL." = ".",
             "(divide percentages by 100)" = "(tick Percentages for readings from 0 to 100)")
  for (w in names(words)) msg <- gsub(w, words[[w]], msg, fixed = TRUE)
  paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L))
}

# A note under one of the page's buttons: what was done, then any warnings, or
# the error that stopped it.
.pex_fit_note <- function(done = NULL, warnings = character(0), error = NULL) {
  item <- function(severity, text) {
    shiny::tags$li(class = paste0("pex-check pex-check-", severity),
                   shiny::tags$span(class = "pex-check-tag",
                                    if (severity == "error") "Error" else "Warning"),
                   text)
  }
  shiny::tagList(
    if (!is.null(done)) shiny::p(done),
    if (!is.null(error) || length(warnings) > 0L) {
      shiny::tags$ul(class = "pex-checks", if (!is.null(error)) item("error", error),
                     lapply(warnings, \(w) item("warning", w)))
    })
}

# A curve from its parameters (D121) -------------------------------------------------

# Each distribution's survival function, as ?pex_survival writes it, shown
# beside its boxes so that a publication's parametrisation can be matched
# against flexsurv's.
.pex_curve_survival_text <- local({
  flexsurv <- ", with t in the unit of the parameters, as flexsurv defines it"
  spline <- paste0(", where s(x) is a natural cubic spline of x = log(t), t in the unit of the ",
                   "parameters, with the coefficients gamma0, gamma1, ... and the knots on log ",
                   "time, as flexsurvspline() gives them.")
  c(exponential = paste0("S(t) = exp(-rate * t)", flexsurv, "."),
    weibull = paste0("S(t) = exp(-(t / scale)^shape)", flexsurv, "."),
    weibull_ph = paste0("S(t) = exp(-scale * t^shape)", flexsurv, "."),
    gompertz = paste0("S(t) = exp(-(rate / shape) * (exp(shape * t) - 1))", flexsurv,
                      "; the shape can be negative."),
    loglogistic = paste0("S(t) = 1 / (1 + (t / scale)^shape)", flexsurv, "."),
    lognormal = paste0("S(t) = 1 - Phi((log(t) - meanlog) / sdlog)", flexsurv, "."),
    gamma = paste0("S(t) = 1 - pgamma(t, shape, rate)", flexsurv, "."),
    gengamma = paste0("S(t) = 1 - pgamma(u, 1 / Q^2) when Q > 0, pgamma(u, 1 / Q^2) when Q < 0 ",
                      "and 1 - Phi(w) when Q = 0, where w = (log(t) - mu) / sigma and u = ",
                      "exp(Q * w) / Q^2", flexsurv, ": Prentice's generalised gamma, the Weibull ",
                      "when Q = 1 and the gamma when Q = sigma."),
    polyweibull = paste0("S(t) = exp(-(t / scale1)^shape1 - (t / scale2)^shape2): two Weibull ",
                         "hazards added (Demiris, Lunn and Sharples 2015), so that the hazard ",
                         "can fall and then rise; fitted without groups or covariates."),
    genf = paste0("log T = mu + sigma / delta * log F, F an F variable with 2 s1 and 2 s2 ",
                  "degrees of freedom, delta = sqrt(Q^2 + 2 P), s1 = 2 / (delta (delta + Q)) ",
                  "and s2 = 2 / (delta (delta - Q))", flexsurv, ": Prentice's generalised F, ",
                  "the generalised gamma as P falls to 0 and the log-logistic when Q = 0 and ",
                  "P = 1."),
    spline = paste0("S(t) = exp(-exp(s(x)))", spline),
    spline_odds = paste0("S(t) = 1 / (1 + exp(s(x)))", spline),
    spline_normal = paste0("S(t) = Phi(-s(x))", spline))
})

# Text typed or copied into a box, with the minus sign and the spaces that
# PDFs use (U+2212; no-break, figure, thin and narrow no-break spaces) made
# plain. NULL, NA or several values are empty.
.pex_typed_text <- function(text) {
  if (length(text) != 1L || is.na(text)) return("")
  for (space in c("\u00a0", "\u2007", "\u2009", "\u202f")) {
    text <- gsub(space, " ", text, fixed = TRUE)
  }
  trimws(gsub("\u2212", "-", text, fixed = TRUE))
}

# The number in one box of the card, or an error naming the box (`what`, such
# as "the value of shape"). A decimal comma is refused rather than guessed.
.pex_read_number <- function(text, what) {
  x <- .pex_typed_text(text)
  if (!nzchar(x)) stop("Type ", what, ".", call. = FALSE)
  if (!grepl(.pex_number_pattern, x)) {
    stop(toupper(substr(what, 1L, 1L)), substring(what, 2L), ", ", .pex_q(x), ", is not a number",
         if (grepl(",", x, fixed = TRUE)) {
           ": write numbers with a decimal point and no thousands separators"
         }, ".", call. = FALSE)
  }
  as.numeric(x)
}

# The numbers in one box of the card, separated by spaces, semicolons or a
# comma and a space, or an error naming the box (`what`, such as "the knots").
# Names with numbers, such as "shape 0.08, scale 0.05" (also with = or :, or
# one per line), as a named vector.
.pex_read_named_numbers <- function(text, what) {
  items <- trimws(strsplit(.pex_typed_text(text), "[,;\n]+")[[1L]])
  items <- items[nzchar(items)]
  parts <- regmatches(items, regexec("^([A-Za-z][A-Za-z0-9_.]*)(?:\\s*[=:]\\s*|\\s+)(\\S+)$", items,
                                     perl = TRUE))
  bad <- match(TRUE, lengths(parts) != 3L)
  if (!is.na(bad)) {
    stop("Write ", what, " as a name and a number each, such as shape 0.08, scale 0.05: ",
         .pex_q(items[bad]), " is not",
         if (grepl("^[0-9]", items[bad])) ", and numbers take a decimal point", ".", call. = FALSE)
  }
  values <- .pex_as_number(vapply(parts, `[`, "", 3L))
  bad <- match(TRUE, is.na(values))
  if (!is.na(bad)) stop(.pex_q(parts[[bad]][3L]), " in ", what, " is not a number.", call. = FALSE)
  stats::setNames(values, vapply(parts, `[`, "", 2L))
}

.pex_read_numbers <- function(text, what) {
  cells <- strsplit(.pex_typed_text(text), "[[:space:]]*;[[:space:]]*|,[[:space:]]+|[[:space:]]+")
  cells <- cells[[1L]][nzchar(cells[[1L]])]
  if (length(cells) == 0L) stop("Type ", what, ", separated by spaces.", call. = FALSE)
  bad <- match(FALSE, grepl(.pex_number_pattern, cells))
  if (!is.na(bad)) {
    stop(.pex_q(cells[bad]), " in ", what, " is not a number",
         if (grepl(",", cells[bad], fixed = TRUE)) {
           ": write numbers with a decimal point, separated by spaces"
         }, ".", call. = FALSE)
  }
  as.numeric(cells)
}

# A message of pex_survival_curve(), or of the evaluation of its curve for
# the note and the plot, in the page's words: its arguments as the card's
# boxes, without unnamed matrices, which the card does not take.
.pex_curve_message <- function(msg) {
  msg <- sub("^plot: ", "", msg)
  words <- c("'theta', the cure fraction," = "the cure fraction", "'knots'" = "the knots",
             "'gamma1'" = "gamma1, the second coefficient,", "'cov'" = "the covariance matrix",
             "'se'" = "the standard errors",
             ", or leave them unnamed" = "")
  for (w in names(words)) msg <- gsub(w, words[[w]], msg, fixed = TRUE)
  .pex_fit_message(msg)
}

# The median of a curve without covariates, in its unit (NA when its survival
# does not fall below 50% by the end of the horizon), and its survival at the
# end of the horizon, `horizon` in years. The median is the first time the
# survival falls below 50% on the plot's grid of times, found to within 1e-10
# times the horizon. A survival that is not a number is an error in the page's
# words; other errors of the formula are its own.
.pex_curve_landmarks <- function(curve, horizon) {
  per_year <- .pex_unit_per_year[[curve$curve$unit]]
  survival <- function(t) {
    tryCatch(.pex_fit_survival_values(curve, 1L, t / per_year), error = function(e) {
      # .pex_eval()'s refusal of a result that is not a number.
      if (!startsWith(conditionMessage(e), "plot: the result is not a finite number")) stop(e)
      stop("The curve's survival is not a number at some times before the end of the time ",
           "horizon: check its parameters.", call. = FALSE)
    })
  }
  times <- seq(0, horizon * per_year, length.out = 201L)
  s <- survival(times)
  k <- match(TRUE, s < 0.5)
  median <- if (is.na(k)) {
    NA_real_
  } else {
    stats::uniroot(\(t) survival(t) - 0.5, times[c(k - 1L, k)], tol = 1e-10 * times[201L])$root
  }
  list(median = median, end = s[201L])
}

# What the card says of the curve it made: its name, kind and unit, where its
# survival falls to 50% and what it is at the end of the horizon (`horizon`, in
# years), and that its parameters are fixed without a covariance matrix.
.pex_curve_made_text <- function(curve, horizon) {
  cv <- curve$curve
  at <- .pex_curve_landmarks(curve, horizon)
  num <- \(v) sub("[.]$", "", formatC(signif(v, 3), digits = 3, format = "fg", flag = "#"))
  percent <- \(v) if (100 * v < 0.01) "less than 0.01%" else paste0(format(signif(100 * v, 2)), "%")
  h <- format(signif(horizon, 3))
  end <- paste0("the end of the time horizon (", h, if (h == "1") " year)" else " years)")
  where <- if (is.na(at$median)) {
    paste0("Its survival does not fall below 50% by ", end, ", where it is ", percent(at$end), ".")
  } else {
    median <- paste(num(at$median), cv$unit)
    if (cv$unit != "years") {
      median <- paste0(median, " (", num(at$median / .pex_unit_per_year[[cv$unit]]), " years)")
    }
    paste0("Its survival falls to 50% at ", median, " and is ", percent(at$end), " at ", end, ".")
  }
  converted <- if (!is.null(cv$software)) {
    p <- curve$parameters
    paste0(", converted from ", .pex_software_labels[[cv$software]], " to ",
           .pex_and(paste(p$name, "=", num(p$value))))
  }
  paste0("Made the curve ", cv$name, ": ", cv$label, ", parameters in ", cv$unit, converted, ". ",
         where,
         if (all(curve$parameters$dist == "fixed")) {
           " Without a covariance matrix, its parameters are fixed in the probabilistic analysis."
         })
}

# The choices of Curve under Add to the model: the curve made from its
# parameters (value "parameters"), then the fitted curves that converged, by
# AIC.
.pex_curve_choices <- function(fits, curve, averages = FALSE) {
  choices <- character(0)
  if (!is.null(curve)) {
    choices <- stats::setNames("parameters", paste0(curve$curve$label, ", from its parameters"))
  }
  if (!is.null(fits)) {
    tab <- attr(fits, "table")
    tab <- tab[tab$converged, , drop = FALSE]
    tab <- tab[order(tab$aic), , drop = FALSE]
    choices <- c(choices, stats::setNames(tab$distribution, tab$label))
    # The average of the fitted curves (D253), with two or more.
    if (averages && nrow(tab) >= 2L) {
      choices <- c(choices, c("Average of the fitted curves (AIC weights)" = "average_aic",
                              "Average of the fitted curves (BIC weights)" = "average_bic",
                              "The curve with the lowest AIC, the others as scenarios" =
                                "average_best"))
    }
  }
  choices
}

.pex_fit_ui <- function() {
  dists <- .pex_mle_default
  dist_choices <- stats::setNames(names(.pex_mle_dists), .pex_fit_labels[names(.pex_mle_dists)])
  splines <- c("spline", "spline_odds", "spline_normal")
  is_spline <- "['spline', 'spline_odds', 'spline_normal'].indexOf(input.pc_dist)"
  bslib::nav_panel(
    "6a. Fit survival curves", value = "fit",
    .pex_intro(shiny::p(
      "Fit parametric survival curves to patient data, or to patient data rebuilt from a",
      "published Kaplan-Meier curve, or make a curve from its published parameters, and put",
      "the curve you choose into the model. Its parameters keep their uncertainty, as",
      "standard errors and correlations, for the probabilistic analysis.")),
    .pex_guided("fit"),
    bslib::card(
      bslib::card_header("Data"),
      shiny::div(class = "pex-inline",
                 shiny::radioButtons("fit_source", NULL,
                                     c("Patient data from a file" = "file",
                                       "A published Kaplan-Meier curve" = "published"),
                                     inline = TRUE),
                 shiny::selectInput("fit_unit", "Unit of the times",
                                    c("Choose the unit" = "", "years", "months", "weeks", "days"),
                                    width = "12rem")),
      shiny::conditionalPanel(
        "input.fit_source == 'file'",
        shiny::p(class = "text-muted",
                 "A CSV or tab-separated file with one row per person and the names of the",
                 "columns in its first line: the time of each person's event or censoring,",
                 "whether it is an event (1) or a censoring (0), and optionally a group such",
                 "as the arm. Write numbers with a decimal point."),
        shiny::fileInput("fit_file", "File", accept = c(".csv", ".txt", ".tsv"), width = "24rem"),
        shiny::uiOutput("fit_file_note"),
        shiny::div(class = "pex-inline",
                   shiny::selectInput("fit_time", "Time column", character(0), width = "14rem"),
                   shiny::selectInput("fit_event", "Event column (1 or 0)", character(0),
                                      width = "14rem"),
                   shiny::selectInput("fit_group", "Group column (optional)", character(0),
                                      width = "14rem"),
                   # Patient characteristics as covariates (D300).
                   shiny::selectInput("fit_covariates", "Covariates (optional)", character(0),
                                      multiple = TRUE, width = "16rem"),
                   # Each person's background hazard, for relative survival (D302).
                   shiny::selectInput("fit_background",
                                      "Background hazard column (optional, relative survival)",
                                      character(0), width = "16rem"),
                   # Case weights and delayed entry (item 122).
                   shiny::selectInput("fit_weights", "Case weights column (optional)",
                                      character(0), width = "14rem"),
                   shiny::selectInput("fit_entry",
                                      "Entry time column (optional, delayed entry)",
                                      character(0), width = "16rem"),
                   # Events seen only between two times (E21).
                   shiny::selectInput("fit_upper",
                                      "Upper time column (optional, interval-censored events)",
                                      character(0), width = "18rem"),
                   # Survival known from outside the trial (D301).
                   shiny::textAreaInput("fit_external",
                                        "Survival known from outside the trial (optional)",
                                        rows = 2, width = "20rem",
                                        placeholder = "10, 0.25, 0.03 (time, survival, SE)")),
        # A state-transition check of a partitioned survival model (D293).
        bslib::accordion(
          open = FALSE, class = "mt-2",
          bslib::accordion_panel(
            "Check a partitioned survival model (NICE TSD 19)",
            shiny::p(class = "text-muted",
                     "From the file's times of progression-free and overall survival, fit",
                     "the moves of a three-state model and compare its life years with this",
                     "partitioned survival model's. The arms are the group column."),
            shiny::div(class = "pex-inline",
                       shiny::selectInput("stm_pfs_time", "Progression-free time", character(0),
                                          width = "13rem"),
                       shiny::selectInput("stm_pfs_event", "Its event (1 or 0)", character(0),
                                          width = "11rem"),
                       shiny::selectInput("stm_os_time", "Overall survival time", character(0),
                                          width = "13rem"),
                       shiny::selectInput("stm_os_event", "Its event (1 or 0)", character(0),
                                          width = "11rem")),
            shiny::div(class = "pex-inline",
                       shiny::selectInput("stm_dist", "Distribution",
                                          names(.pex_mle_dists), selected = "weibull",
                                          width = "12rem"),
                       shiny::actionButton("stm_run", "Fit and compare", class = "mt-4"),
                       shiny::downloadButton("stm_download", "Save the check model (.json)",
                                             class = "mt-4")),
            shiny::uiOutput("stm_result")),
          # Multi-state data of any structure (item 138).
          bslib::accordion_panel(
            "Fit a multi-state model (any structure)",
            shiny::p(class = "text-muted",
                     "For data with a row per person and move they could make from the state",
                     "they are in (the long form of mstate's msprep()): each move is fitted",
                     "with the distributions ticked below, the other moves out of its state",
                     "counted as censoring, and the moves of lowest AIC make a cohort model.",
                     "The group column, if any, gives the strategies."),
            shiny::div(class = "pex-inline",
                       shiny::selectInput("ms_from", "From state", character(0), width = "10rem"),
                       shiny::selectInput("ms_to", "To state", character(0), width = "10rem"),
                       shiny::selectInput("ms_start", "Time entering", character(0),
                                          width = "10rem"),
                       shiny::selectInput("ms_stop", "Time leaving", character(0),
                                          width = "10rem"),
                       shiny::selectInput("ms_status", "Move made (1 or 0)", character(0),
                                          width = "11rem")),
            shiny::radioButtons("ms_clock", "Each move's time",
                                c("Since entering the state (semi-Markov)" = "reset",
                                  "Since the start (Markov)" = "forward"), inline = TRUE),
            shiny::div(class = "pex-inline",
                       shiny::actionButton("msfit_run", "Fit the moves", class = "mt-2"),
                       shiny::actionButton("ms_open", "Open as the model", class = "mt-2"),
                       shiny::downloadButton("ms_download", "Save the model (.json)",
                                             class = "mt-2")),
            shiny::uiOutput("ms_result")))),
      shiny::conditionalPanel(
        "input.fit_source == 'published'",
        shiny::p(class = "text-muted",
                 "Read the curve off its figure below, or with a digitiser such as",
                 "WebPlotDigitizer, clicking both ends of each drop, and paste the points: time,",
                 "then survival, one per line. Type the numbers at risk printed under the",
                 "figure, from time 0, and the total number of events if the paper gives it.",
                 "Rebuild each curve of the figure under its own name."),
        .pex_dg_ui(),
        shiny::textInput("rb_name", "Name of the curve (for example the arm)", "",
                         width = "24rem"),
        bslib::layout_columns(
          col_widths = c(6, 6),
          shiny::textAreaInput("rb_points", "Points read off the curve: time and survival",
                               "", rows = 10, width = "100%"),
          shiny::textAreaInput("rb_at_risk", "Numbers at risk: time and number", "", rows = 10,
                               width = "100%")),
        shiny::div(class = "pex-inline",
                   shiny::checkboxInput("rb_percent", "Percentages (readings from 0 to 100)",
                                        FALSE),
                   shiny::numericInput("rb_events", "Total events (if published)", NULL, min = 0,
                                       step = 1, width = "14rem"),
                   shiny::actionButton("rb_add", "Rebuild the patient data",
                                       class = "btn-primary pex-btn-inline")),
        shiny::uiOutput("rb_note"),
        .pex_table_div("rb_table"),
        shiny::div(class = "pex-actions",
                   shiny::actionButton("rb_clear", "Remove the rebuilt curves")))),
    bslib::card(
      bslib::card_header("Fit"),
      shiny::div(class = "pex-inline",
                 shiny::textInput("fit_name", "Name of the parameters", "os", width = "12rem"),
                 shiny::selectInput("fit_cure", "Cure fraction",
                                    c("None" = "none", "Mixture cure model" = "mixture",
                                      "Non-mixture cure model" = "non_mixture"),
                                    width = "14rem"),
                 # The cure fraction's link and covariates (E16).
                 shiny::conditionalPanel(
                   "input.fit_cure != 'none'",
                   shiny::div(class = "pex-inline",
                              shiny::selectInput("fit_link", "Link of the cure fraction",
                                                 c("Logistic" = "logistic", "Probit" = "probit",
                                                   "Log-log" = "loglog"), width = "12rem"),
                              shiny::selectInput("fit_cure_covariates",
                                                 "Covariates on the cure fraction (optional)",
                                                 character(0), multiple = TRUE,
                                                 width = "16rem"))),
                 shiny::conditionalPanel(
                   "input.set_type == 'markov'",
                   shiny::selectInput("fit_clock", "Time in the formulas",
                                      c("Since the start of the model" = "time",
                                        "Since entering the state" = "time_in_state"),
                                      width = "16rem"))),
      shiny::conditionalPanel(
        "input.fit_source == 'published' || !!input.fit_group",
        shiny::checkboxGroupInput("fit_groups", "Groups to fit", character(0), inline = TRUE),
        # The group on the shape too (E19).
        shiny::checkboxInput("fit_group_shape",
                             "The groups' effect also changes the shape (no proportional hazards)"),
        shiny::p(class = "text-muted",
                 "Several groups get one curve with a group effect on its location parameter",
                 "(and, in a cure model, on its cure fraction), so they share its shape unless",
                 "the box above is ticked; for separate curves, fit one group at a time under",
                 "different names.")),
      shiny::checkboxGroupInput("fit_dists", "Distributions", dist_choices, selected = dists,
                                inline = TRUE),
      # Spline curves have no cure model (D112).
      shiny::conditionalPanel(
        "input.fit_cure == 'none'",
        shiny::div(class = "pex-inline",
                   shiny::checkboxGroupInput("fit_spline_scales", "Spline curves",
                                             c("Hazard scale" = "spline",
                                               "Odds scale" = "spline_odds",
                                               "Normal scale" = "spline_normal"),
                                             inline = TRUE),
                   shiny::checkboxGroupInput("fit_spline_knots", "Internal knots",
                                             as.character(1:5), selected = c("1", "2"),
                                             inline = TRUE),
                   shiny::textInput("fit_knot_times", "Knots at times (optional)", "",
                                    placeholder = "1.5, 4", width = "12rem"))),
      shiny::div(class = "pex-actions",
                 shiny::actionButton("fit_run", "Fit the curves", class = "btn-primary")),
      shiny::uiOutput("fit_note"),
      .pex_table_div("fit_table"),
      shiny::tags$details(class = "mb-2",
                          shiny::tags$summary("Parameter estimates with 95% intervals"),
                          .pex_table_div("fit_estimates")),
      shiny::selectInput("fit_plot_type", "Plot",
                         c("Survival" = "survival", "Hazard" = "hazard",
                           "Hazard, data smoothed" = "hazard_smooth",
                           "Log cumulative hazard" = "cloglog",
                           "Log cumulative hazard, with the curves" = "cloglog_fit",
                           "Residuals (Cox-Snell)" = "residuals",
                           "Hazard ratio between groups" = "hazard_ratio"),
                         width = "18rem"),
      shiny::conditionalPanel(
        "input.fit_plot_type != 'cloglog'",
        shiny::checkboxGroupInput("fit_show", "Curves in the plot", character(0), inline = TRUE)),
      # The general population's survival beside the curves (item 160).
      shiny::conditionalPanel(
        "input.fit_plot_type == 'survival' || input.fit_plot_type == 'hazard'",
        shiny::div(class = "pex-inline",
                   shiny::selectInput("fit_general", "General population of",
                                      c("None" = "", .pex_life_table_choices()[-1L]),
                                      width = "14rem"),
                   shiny::numericInput("fit_general_age", "Age at time 0", 60, 0, 100, 1,
                                       width = "8rem"),
                   shiny::numericInput("fit_general_male", "Share of men", 0.5, 0, 1, 0.05,
                                       width = "8rem"))),
      .pex_plot_output("fit_plot", 420, readout = TRUE),
      shiny::p(class = "text-muted",
               "The curves run to the end of the model's time horizon. The hazard is the risk",
               "of the event at each time among those still at risk: in the data, the events",
               "divided by the time at risk in intervals with equal numbers of events, or",
               "smoothed with a kernel; in each curve, a shape that carries on beyond the data",
               "and decides the extrapolation.",
               "On the log cumulative hazard plot, parallel lines suggest that one curve with",
               "a group effect suits the groups, and straight lines suggest a Weibull curve;",
               "with the curves, a curve whose line follows the data's suits them.",
               "Choose a curve by how closely it follows the data and by whether its",
               "extrapolation is plausible, not by AIC alone. A cure model's curve levels off",
               "at its cure fraction, the share of people who never have the event; the table",
               "under Add to the model gives each group's cure fraction with its 95% interval.",
               "A spline curve bends at its knots, placed at quantiles of the event times, to",
               "follow the data more closely; beyond the last event it carries on as a",
               "Weibull (hazard scale), log-logistic (odds scale) or lognormal (normal scale)",
               "curve. The data are not saved with the model; the parameters you add are.")),
    bslib::card(
      bslib::card_header("A curve from its parameters"),
      shiny::p(class = "text-muted",
               "Make a curve from the parameters a publication gives, such as those of a",
               "flexsurv, survreg() or Stata fit. Check that the survival function written",
               "beside the boxes is the publication's, and that the median in the note is the",
               "publication's: a curve with its parameters in another unit of time, or in",
               "another parametrisation than the one chosen, looks like any other curve."),
      shiny::div(class = "pex-inline",
                 shiny::textInput("pc_name", "Name of the parameters", "os", width = "12rem"),
                 shiny::selectInput("pc_software", "Parametrisation",
                                    c("flexsurv" = "flexsurv",
                                      "R's survreg() or SAS's LIFEREG" = "survreg",
                                      "Stata's streg, proportional hazards" = "stata_ph",
                                      "Stata's streg, accelerated failure time" = "stata_aft"),
                                    width = "18rem"),
                 shiny::selectInput("pc_dist", "Distribution",
                                    stats::setNames(names(.pex_fit_labels), .pex_fit_labels),
                                    selected = "weibull", width = "16rem"),
                 shiny::selectInput("pc_unit", "Unit of time of the parameters",
                                    c("Choose the unit" = "", "years", "months", "weeks", "days"),
                                    width = "16rem"),
                 shiny::conditionalPanel(
                   "input.set_type == 'markov'",
                   shiny::selectInput("pc_clock", "Time in the formulas",
                                      c("Since the start of the model" = "time",
                                        "Since entering the state" = "time_in_state"),
                                      width = "16rem"))),
      # flexsurv's boxes, then another software's (D204), which has neither
      # splines nor cure models. Spline curves have no cure model (D112).
      shiny::conditionalPanel(
        "input.pc_software == 'flexsurv'",
        shiny::conditionalPanel(
          paste(is_spline, "< 0"),
          shiny::div(class = "pex-inline",
                     shiny::selectInput("pc_cure", "Cure fraction",
                                        c("None" = "none", "Mixture cure model" = "mixture",
                                          "Non-mixture cure model" = "non_mixture"),
                                        width = "14rem"),
                     shiny::conditionalPanel(
                       "input.pc_cure != 'none'",
                       shiny::div(class = "pex-inline",
                                  shiny::selectInput("pc_link", "Link",
                                                     c("Logistic" = "logistic",
                                                       "Log(-log)" = "loglog", "Probit" = "probit",
                                                       "Identity" = "identity"),
                                                     width = "12rem"),
                                  shiny::textInput("pc_theta",
                                                   "Cure fraction theta, from 0 to 1", "",
                                                   width = "14rem")))),
          lapply(setdiff(names(.pex_fit_labels), splines), function(d) {
            pars <- names(formals(get(paste0("surv_", d), mode = "function")))[-1L]
            shiny::conditionalPanel(
              paste0("input.pc_dist == '", d, "'"),
              shiny::p(class = "text-muted", .pex_curve_survival_text[[d]]),
              shiny::div(class = "pex-inline",
                         lapply(pars, function(p) {
                           shiny::textInput(paste0("pc_", d, "_", p), p, "", width = "10rem")
                         })))
          })),
        shiny::conditionalPanel(
          paste(is_spline, ">= 0"),
          lapply(splines, function(d) {
            shiny::conditionalPanel(paste0("input.pc_dist == '", d, "'"),
                                    shiny::p(class = "text-muted", .pex_curve_survival_text[[d]]))
          }),
          shiny::div(class = "pex-inline",
                     shiny::textInput("pc_spline_knots", "Knots, on log time", "", width = "20rem"),
                     shiny::textInput("pc_spline_gammas", "Coefficients gamma0, gamma1, ...", "",
                                      width = "20rem")))),
      shiny::conditionalPanel(
        "input.pc_software != 'flexsurv'",
        lapply(names(.pex_curve_software), function(s) {
          lapply(names(.pex_curve_software[[s]]), function(d) {
            spec <- .pex_curve_software[[s]][[d]]
            shiny::conditionalPanel(
              paste0("input.pc_software == '", s, "' && input.pc_dist == '", d, "'"),
              shiny::p(class = "text-muted",
                       paste0(spec$survival, ", with t in the unit of the parameters and the ",
                              "estimates as ", .pex_software_labels[[s]], " reports them.")),
              shiny::div(class = "pex-inline",
                         lapply(spec$pars, function(p) {
                           shiny::textInput(paste0("pc_", s, "_", d, "_", p), p, "",
                                            width = "10rem")
                         })))
          })
        })),
      shiny::textAreaInput("pc_cov", "Covariance matrix of the estimates (optional)", "",
                           rows = 4, width = "100%"),
      shiny::conditionalPanel(
        "input.pc_software == 'flexsurv'",
        shiny::p(class = "text-muted",
                 "Paste it with the names of the parameters in its first row and first column:",
                 "theta for the cure fraction, and gamma0, gamma1, ... for a spline's",
                 "coefficients. Its scale is flexsurv's, as vcov() of a flexsurv or flexsurvcure",
                 "fit gives it: the log of a positive parameter, such as a Weibull's shape and",
                 "scale, and a cure fraction on the scale of its link. Without it, the parameters",
                 "are fixed in the probabilistic analysis, unless their standard errors are",
                 "given below.")),
      shiny::conditionalPanel(
        "input.pc_software != 'flexsurv'",
        shiny::p(class = "text-muted",
                 "Paste it with the names of the estimates in its first row and first column,",
                 "as the boxes or the software name them, such as (Intercept) and Log(scale),",
                 "or _cons and /ln_p: vcov() of survreg(), or e(V) of Stata. Its scale is the",
                 "estimates' own, which PExEasy converts to flexsurv's. With Stata, cons is",
                 "the constant itself: when Stata reports hazard or time ratios, its table can",
                 "show the exponential of the constant instead. SAS's LIFEREG reports the scale",
                 "itself: log_scale is its log. Without the matrix, the parameters are fixed in",
                 "the probabilistic analysis, unless their standard errors are given below.")),
      shiny::textInput("pc_se", "Or standard errors of the estimates, on the same scale (optional)",
                       "", width = "100%", placeholder = "shape 0.08, scale 0.05"),
      shiny::p(class = "text-muted",
               "A name and a number for each parameter. The parameters are then drawn",
               "independently, which can exaggerate or understate the uncertainty of a curve",
               "whose estimates are correlated, as they usually are."),
      shiny::div(class = "pex-actions",
                 shiny::actionButton("pc_make", "Make the curve", class = "btn-primary")),
      shiny::uiOutput("pc_note"),
      .pex_plot_output("pc_plot", 360, readout = TRUE)),
    bslib::card(
      bslib::card_header("Add to the model"),
      shiny::p(class = "text-muted",
               "Add a curve's parameters to use them in your own formulas, for example with a",
               "hazard ratio, or put its formula straight into the model. Undo takes back",
               "either."),
      shiny::div(class = "pex-inline",
                 shiny::selectInput("fit_use", "Curve", character(0), width = "20rem"),
                 # A curve made from its parameters has no groups.
                 shiny::conditionalPanel(
                   "input.fit_use != 'parameters'",
                   shiny::selectInput("fit_pattern", "Group", character(0), width = "14rem"))),
      # A fitted curve after the data's Kaplan-Meier curve (D184).
      shiny::conditionalPanel(
        "input.fit_use != 'parameters'",
        shiny::textInput("fit_km_at", "Follow the Kaplan-Meier curve up to (optional)", "",
                         width = "20rem", placeholder = "a time, in the data's unit"),
        shiny::p(class = "text-muted",
                 "With a time, the curve follows the data's Kaplan-Meier curve up to it and the",
                 "fitted curve after it, scaled to meet it (a Kaplan-Meier curve with a parametric",
                 "tail). The Kaplan-Meier curve of each group becomes a table of the model, fixed",
                 "in the probabilistic analysis. Leave it blank for the fitted curve alone."),
        shiny::checkboxInput("fit_km_after",
                             "Fit the tail again to the data after that time only", FALSE),
        shiny::p(class = "text-muted",
                 "Ticked, the chosen distribution is fitted again to the people still at risk",
                 "at that time, in the time since then, as many appraisals do; its parameters",
                 "are named ..._tail_..."),
        shiny::uiOutput("fit_km_note")),
      .pex_table_div("fit_params"),
      .pex_table_div("fit_formulas"),
      # A scenario for each curve of an average (D254).
      shiny::conditionalPanel(
        "(input.fit_use || '').indexOf('average_') === 0",
        shiny::checkboxInput("fit_scenarios", "And a scenario with each curve alone", TRUE)),
      shiny::div(class = "pex-actions",
                 shiny::actionButton("fit_add", "Add the parameters to the model"),
                 # The evidence for choosing a curve (D272).
                 shiny::downloadButton("fit_report", "Report to choose a curve (Word)")),
      # Adjustment for treatment switching (D304, L44).
      bslib::accordion(
        open = FALSE,
        bslib::accordion_panel(
          "Adjust for treatment switching (NICE TSD 16)",
          shiny::p(class = "text-muted",
                   "For control patients who switched to the experimental treatment: their",
                   "survival without it, from the time and event columns above. RPSFTM uses",
                   "each patient's time on the treatment; the two-stage method a secondary",
                   "baseline, such as progression, at which they switched; IPCW censors them",
                   "when they switch and weights the others by their characteristics. Using",
                   "it adds the adjusted columns, to fit."),
          shiny::radioButtons("sw_method", NULL, inline = TRUE,
                              c("RPSFTM" = "rpsftm", "Two-stage" = "two_stage",
                                "IPCW" = "ipcw")),
          shiny::div(class = "pex-inline",
                     shiny::selectInput("sw_arm", "Arm column", character(0), width = "12rem"),
                     shiny::selectInput("sw_experimental", "Experimental arm", character(0),
                                        width = "12rem")),
          shiny::conditionalPanel(
            "input.sw_method == 'rpsftm'",
            shiny::div(class = "pex-inline",
                       shiny::selectInput("sw_treated", "Time on the experimental treatment",
                                          character(0), width = "14rem"))),
          shiny::conditionalPanel(
            "input.sw_method == 'two_stage'",
            shiny::div(class = "pex-inline",
                       shiny::selectInput("sw_secondary", "Time of the secondary baseline",
                                          character(0), width = "14rem"),
                       shiny::selectInput("sw_switched", "Switched (1 or 0)", character(0),
                                          width = "12rem"),
                       shiny::selectInput("sw_dist", "First stage",
                                          c("Weibull" = "weibull", "Log-normal" = "lognormal",
                                            "Log-logistic" = "llogis"), width = "10rem"))),
          shiny::conditionalPanel(
            "input.sw_method == 'ipcw'",
            shiny::div(class = "pex-inline",
                       shiny::selectInput("sw_switch_time", "Time of switching (empty if none)",
                                          character(0), width = "14rem"),
                       shiny::selectInput("sw_eligible", "Could switch from (optional)",
                                          character(0), width = "13rem"),
                       shiny::numericInput("sw_interval", "Period length", 0.1, min = 0.001,
                                           step = 0.01, width = "9rem")),
            shiny::p(class = "text-muted",
                     "Periods in the time column's unit, short enough that few patients switch",
                     "in any one, such as 0.083 for a month when times are in years.")),
          shiny::conditionalPanel(
            "input.sw_method != 'rpsftm'",
            shiny::selectInput("sw_covs", "Characteristics that affect switching and survival",
                               character(0), multiple = TRUE, width = "100%")),
          shiny::conditionalPanel(
            "input.sw_method != 'ipcw'",
            shiny::selectInput("sw_censor", "Censoring time (optional)", character(0),
                               width = "13rem")),
          shiny::div(class = "pex-actions",
                     shiny::actionButton("sw_run", "Estimate"),
                     shiny::actionButton("sw_use", "Use the adjusted times")),
          shiny::uiOutput("sw_result"),
          shiny::div(class = "pex-inline",
                     shiny::numericInput("sw_boot_n", "Resamples", 200, min = 10, max = 5000,
                                         step = 10, width = "8rem"),
                     shiny::actionButton("sw_boot", "Bootstrap the hazard ratio")),
          shiny::uiOutput("sw_boot_result"))),
      # The bootstrap of the chosen curve (D303).
      bslib::accordion(
        open = FALSE,
        bslib::accordion_panel(
          "Uncertainty by resampling patients (bootstrap)",
          shiny::p(class = "text-muted",
                   "Fits the chosen curve again to resamples of the patients and compares the",
                   "spread of its parameters with the normal approximation. Using the",
                   "resamples adds the curve and a set of samples from which the PSA draws",
                   "its parameters together."),
          shiny::div(class = "pex-inline",
                     shiny::numericInput("boot_n", "Resamples", 200, min = 10, max = 5000,
                                         step = 50, width = "9rem"),
                     shiny::actionButton("boot_run", "Resample", class = "pex-btn-inline"),
                     shiny::actionButton("boot_use", "Use the resamples in the PSA",
                                         class = "pex-btn-inline")),
          shiny::uiOutput("boot_result"))),
      # A piecewise exponential curve and the test of proportional hazards
      # (D269), from the same file, columns, groups, name and unit.
      bslib::accordion(
        open = FALSE,
        bslib::accordion_panel(
          "Piecewise exponential curve and test of proportional hazards",
          shiny::p(class = "text-muted",
                   "A constant hazard between the times given, in the unit of the data. With",
                   "two groups or more, the test says whether one hazard ratio fits the whole",
                   "time (a small p-value says it does not)."),
          shiny::div(class = "pex-inline",
                     shiny::textInput("pw_cuts", "New hazard from (such as 6 12 24)", "",
                                      width = "16rem"),
                     shiny::actionButton("pw_fit", "Fit", class = "mt-4"),
                     shiny::actionButton("pw_add", "Add the parameters to the model",
                                         class = "mt-4")),
          shiny::uiOutput("pw_result"))),
      shiny::div(class = "pex-inline",
                 shiny::selectInput("fit_strategy", "Strategy", character(0), width = "14rem"),
                 shiny::conditionalPanel(
                   "input.set_type == 'psm'",
                   shiny::selectInput("fit_state", "Curve of the state", character(0),
                                      width = "14rem")),
                 shiny::conditionalPanel(
                   "input.set_type == 'markov'",
                   shiny::div(class = "pex-inline",
                              shiny::selectInput("fit_from", "Transition from", character(0),
                                                 width = "12rem"),
                              shiny::selectInput("fit_to", "to", character(0),
                                                 width = "12rem")))),
      # Another strategy's curve with a hazard ratio (D215).
      shiny::div(class = "pex-inline",
                 shiny::selectizeInput("fit_hr_strategy", "And for (optional)",
                                       c("No other strategy" = ""), width = "14rem",
                                       options = list(allowEmptyOption = TRUE,
                                                      placeholder = "No other strategy")),
                 shiny::textInput("fit_hr", "with the hazard ratio", "", width = "9rem",
                                  placeholder = "such as 0.7"),
                 shiny::textInput("fit_hr_ci", "and its 95% interval (optional)", "",
                                  width = "13rem", placeholder = "such as 0.55 0.89"),
                 shiny::actionButton("fit_place", "Add the parameters and use the formula",
                                     class = "btn-primary pex-btn-inline")),
      shiny::p(class = "text-muted",
               "With another strategy and a hazard ratio, that strategy gets the same curve with",
               "proportional hazards: its survival raised to the power of the hazard ratio, or",
               "its transition's probability through apply_hr(). The hazard ratio becomes a",
               "parameter, lognormal from its 95% interval when one is given (fixed in the",
               "probabilistic analysis otherwise)."),
      shiny::uiOutput("fit_add_note")))
}

# The page's logic. `model`, `set_model()` and `show_model()` are the app's:
# each change of the model is one set_model() step, after which show_model()
# shows the model again. Returns the page's state for tests: the file's data,
# the rebuilt curves, the fits, the curve made from its parameters and the
# digitiser's state (D128).
.pex_fit_server <- function(input, output, session, model, set_model, show_model) {
  file_data <- shiny::reactiveVal(NULL)
  data_lines <- NULL
  file_name <- NULL
  rebuilt <- shiny::reactiveVal(list())
  fits <- shiny::reactiveVal(NULL)
  # The arguments of the last fit, for its bootstrap (D303), and the bootstrap.
  fit_args <- shiny::reactiveVal(NULL)
  boot <- shiny::reactiveVal(NULL)
  typed <- shiny::reactiveVal(NULL)
  typed_warnings <- shiny::reactiveVal(character(0))
  notes <- shiny::reactiveValues(file = NULL, rebuild = NULL, fit = NULL, curve = NULL, add = NULL)
  chosen <- function(x) length(x) == 1L && !is.na(x) && nzchar(x)
  # The model's time horizon in years, or NULL while it is not set.
  horizon_years <- function() {
    s <- model()$settings
    h <- .pex_horizon_years(s)
    if (length(h) == 1L && is.finite(h) && h > 0) h
  }

  # A file that cannot be read also removes the one read before, so that no
  # fit uses it unnoticed.
  shiny::observeEvent(input$fit_file, {
    file <- input$fit_file
    x <- tryCatch(.pex_read_data_file(file$datapath), error = function(e) {
      notes$file <- .pex_fit_note(error = conditionMessage(e))
      NULL
    })
    file_data(x)
    data_lines <<- NULL
    file_name <<- if (!is.null(x)) file$name
    if (!is.null(x)) {
      data_lines <<- which(grepl("[^[:space:]]", .pex_file_lines(file$datapath)))[-1L]
      shown <- utils::head(names(x), 8L)
      notes$file <- .pex_fit_note(paste0(
        format(nrow(x), big.mark = ","), if (nrow(x) == 1L) " row and " else " rows and ",
        ncol(x), " columns read from ", file$name, ": ", paste(shown, collapse = ", "),
        if (ncol(x) > length(shown)) ", ...", "."))
    }
    columns <- c("Choose a column" = "", names(x))
    for (id in c("stm_pfs_time", "stm_pfs_event", "stm_os_time", "stm_os_event", "ms_from",
                 "ms_to", "ms_start", "ms_stop", "ms_status")) {
      shiny::updateSelectInput(session, id, choices = columns, selected = "")
    }
    shiny::updateSelectInput(session, "fit_time", choices = columns, selected = "")
    shiny::updateSelectInput(session, "fit_event", choices = columns, selected = "")
    shiny::updateSelectInput(session, "fit_group", choices = c("No groups" = "", names(x)),
                             selected = "")
    shiny::updateSelectInput(session, "fit_covariates", choices = names(x), selected = character(0))
    shiny::updateSelectInput(session, "fit_background", choices = c("None" = "", names(x)),
                             selected = "")
    for (id in c("fit_weights", "fit_entry", "fit_upper")) {
      shiny::updateSelectInput(session, id, choices = c("None" = "", names(x)), selected = "")
    }
    shiny::updateSelectInput(session, "fit_cure_covariates", choices = names(x),
                             selected = character(0))
    for (id in c("sw_arm", "sw_treated", "sw_secondary", "sw_switched", "sw_switch_time")) {
      shiny::updateSelectInput(session, id, choices = c("Choose a column" = "", names(x)),
                               selected = "")
    }
    for (id in c("sw_censor", "sw_eligible")) {
      shiny::updateSelectInput(session, id, choices = c("None" = "", names(x)), selected = "")
    }
    shiny::updateSelectInput(session, "sw_covs", choices = names(x), selected = character(0))
  })
  output$fit_file_note <- shiny::renderUI(notes$file)

  # The state-transition check of a partitioned survival model (D293).
  stm <- shiny::reactiveVal(NULL)
  shiny::observeEvent(input$stm_run, {
    x <- file_data()
    ids <- c(input$fit_group, input$stm_pfs_time, input$stm_pfs_event, input$stm_os_time,
             input$stm_os_event)
    if (is.null(x) || any(!nzchar(ids %||% ""))) {
      stm(list(error = "Choose the group column and the four columns of times and events."))
      return()
    }
    m <- model()
    res <- tryCatch({
      check <- pex_psm_to_stm(x, ids[1L], ids[2L], ids[3L], ids[4L], ids[5L],
                              distribution = input$stm_dist %||% "weibull",
                              cycle_length = m$settings$cycle_length,
                              n_cycles = m$settings$n_cycles)
      cmp <- if (m$type == "psm") pex_compare_psm(pex_run(m), pex_run(check))
      list(model = check, compare = cmp)
    }, error = function(e) list(error = sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e))))
    stm(res)
  })
  output$stm_result <- shiny::renderUI({
    r <- stm()
    if (is.null(r)) return(NULL)
    if (!is.null(r$error)) return(shiny::p(class = "text-danger", r$error))
    if (is.null(r$compare)) {
      return(shiny::p(class = "text-muted", paste(
        "The check model is fitted; open a partitioned survival model with the same arms",
        "as strategies to compare their life years, or save the check model.")))
    }
    cmp <- r$compare
    shiny::renderTable(data.frame(
      Strategy = cmp$strategy, State = cmp$state, PSM = .pex_report_num(cmp$psm),
      `State transition` = .pex_report_num(cmp$stm),
      Difference = .pex_report_num(cmp$difference), check.names = FALSE), align = "llrrr")
  })
  output$stm_download <- shiny::downloadHandler(
    filename = function() "psm_check_model.json",
    content = function(file) {
      r <- stm()
      if (is.null(r$model)) {
        writeLines("Fit the check model first.", file)
      } else {
        pex_write_json(r$model, file)
      }
    })

  # Multi-state data of any structure (item 138).
  ms <- shiny::reactiveVal(NULL)
  shiny::observeEvent(input$msfit_run, {
    x <- file_data()
    ids <- c(input$ms_from, input$ms_to, input$ms_start, input$ms_stop, input$ms_status)
    if (is.null(x) || length(ids) < 5L || any(!nzchar(ids))) {
      ms(list(error = "Read a file and choose its five columns of states, times and moves."))
      return()
    }
    dists <- intersect(input$fit_dists %||% character(0), names(.pex_mle_dists))
    if (length(dists) == 0L) {
      ms(list(error = "Tick at least one distribution."))
      return()
    }
    m <- model()
    group <- input$fit_group %||% ""
    res <- shiny::withProgress(message = "Fitting the moves", tryCatch({
      f <- pex_fit_multistate(x, ids[1L], ids[2L], ids[3L], ids[4L], ids[5L],
                              distributions = dists, clock = input$ms_clock %||% "reset",
                              group = if (nzchar(group)) group,
                              unit = input$fit_unit %||% "years")
      built <- pex_multistate_model(f, cycle_length = m$settings$cycle_length,
                                    n_cycles = m$settings$n_cycles)
      list(fits = f, model = built)
    }, error = function(e) list(error = sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e)))))
    ms(res)
  })
  output$ms_result <- shiny::renderUI({
    r <- ms()
    if (is.null(r)) return(NULL)
    if (!is.null(r$error)) return(shiny::p(class = "text-danger", r$error))
    tr <- r$fits$transitions
    best <- .pex_ms_best(r$fits)[tr$name]
    aic <- vapply(seq_len(nrow(tr)), function(k) {
      if (is.na(best[k])) return(NA_real_)
      tb <- r$fits$table
      tb$aic[tb$transition == tr$name[k] & tb$distribution == best[k]]
    }, 1)
    shiny::tagList(
      shiny::renderTable(data.frame(
        Move = paste(tr$from, "to", tr$to), Events = .pex_report_num(tr$events),
        Curve = ifelse(tr$events == 0, "(no events: left out)",
                       ifelse(is.na(best), "(none converged)", .pex_fit_labels[best])),
        AIC = ifelse(is.na(aic), "", format(round(aic, 1), nsmall = 1)), check.names = FALSE),
        align = "lrlr"),
      shiny::p(class = "text-muted",
               "Open the model to see it in the app, or save it; its alive states have a",
               "utility of 1, so its QALYs are life years until you add costs and utilities."))
  })
  shiny::observeEvent(input$ms_open, {
    r <- ms()
    if (is.null(r$model)) {
      shiny::showNotification("Fit the moves first.", type = "warning")
      return()
    }
    set_model(r$model)
    show_model()
    shiny::showNotification("The multi-state model is open.", type = "message")
  })
  output$ms_download <- shiny::downloadHandler(
    filename = function() "multistate_model.json",
    content = function(file) {
      r <- ms()
      if (is.null(r$model)) {
        writeLines("Fit the moves first.", file)
      } else {
        pex_write_json(r$model, file)
      }
    })

  # The groups that can be fitted: new ones are ticked, the others keep the
  # user's choice.
  shown_groups <- character(0)
  restored_groups <- NULL
  shiny::observe({
    groups <- if (identical(input$fit_source, "published")) {
      names(rebuilt())
    } else if (!is.null(file_data()) && chosen(input$fit_group) &&
               input$fit_group %in% names(file_data())) {
      g <- file_data()[[input$fit_group]]
      sort(unique(as.character(g[!is.na(g)])))
    } else {
      character(0)
    }
    if (identical(groups, shown_groups)) return()
    # The ticks of an opened file apply to its groups, once they are known.
    restoring <- restored_groups
    if (length(groups) > 0L) restored_groups <<- NULL
    ticked <- intersect(if (is.null(restoring)) shiny::isolate(input$fit_groups) else restoring,
                        groups)
    selected <- groups[groups %in% ticked | (is.null(restoring) & !groups %in% shown_groups)]
    shown_groups <<- groups
    shiny::updateCheckboxGroupInput(session, "fit_groups", choices = groups, selected = selected,
                                    inline = TRUE)
  })

  shiny::observeEvent(input$rb_add, {
    pasted <- tryCatch(list(points = .pex_read_pasted(input$rb_points, "points"),
                            at_risk = .pex_read_pasted(input$rb_at_risk, "at_risk")),
                       error = function(e) {
                         notes$rebuild <- .pex_fit_note(error = conditionMessage(e))
                         NULL
                       })
    if (is.null(pasted)) return()
    points <- pasted$points
    point_lines <- attr(points, "lines")
    if (isTRUE(input$rb_percent)) {
      bad <- which(points$survival < 0 | points$survival > 100)
      if (length(bad) > 0L) {
        notes$rebuild <- .pex_fit_note(error = paste0(
          "With Percentages ticked, survival readings go from 0 to 100: line ",
          point_lines[bad[1L]], " has ", format(points$survival[bad[1L]]), "."))
        return()
      }
      if (all(points$survival <= 1)) {
        notes$rebuild <- .pex_fit_note(error = paste(
          "Percentages is ticked, but every survival reading is 1 or less: untick it for",
          "readings from 0 to 1."))
        return()
      }
      points$survival <- points$survival / 100
    }
    events <- input$rb_events
    if (length(events) != 1L || is.na(events)) events <- NULL
    caught <- character(0)
    ipd <- tryCatch(
      withCallingHandlers(
        pex_reconstruct_ipd(data.frame(time = points$time, survival = points$survival),
                            data.frame(time = pasted$at_risk$time, n = pasted$at_risk$n), events),
        warning = function(w) {
          caught <<- c(caught, .pex_rebuild_message(conditionMessage(w)))
          invokeRestart("muffleWarning")
        }),
      error = function(e) {
        notes$rebuild <- .pex_fit_note(error = .pex_rebuild_message(
          conditionMessage(e), point_lines, attr(pasted$at_risk, "lines")))
        NULL
      })
    if (is.null(ipd)) return()
    curves <- rebuilt()
    name <- trimws(if (is.null(input$rb_name)) "" else input$rb_name)
    if (!nzchar(name)) name <- paste("Curve", length(curves) + 1L)
    curves[[name]] <- ipd
    rebuilt(curves)
    notes$rebuild <- .pex_fit_note(
      paste0("Rebuilt ", format(nrow(ipd), big.mark = ","), " people, ",
             format(sum(ipd$event), big.mark = ","), " with an event, for ", .pex_q(name), "."),
      caught)
  })
  shiny::observeEvent(input$rb_clear, {
    rebuilt(list())
    notes$rebuild <- NULL
  })
  output$rb_note <- shiny::renderUI(notes$rebuild)
  output$rb_table <- shiny::renderTable({
    curves <- rebuilt()
    if (length(curves) == 0L) return(NULL)
    at_risk <- vapply(curves, function(x) {
      ar <- attr(x, "at_risk")
      differ <- ar$rebuilt != ar$published
      if (!any(differ)) return("as published")
      paste(ar$rebuilt[differ], "instead of", ar$published[differ], "at time",
            format(ar$time[differ]), collapse = "; ")
    }, "")
    acc <- lapply(curves, pex_ipd_accuracy)
    value_of <- function(a, m) a$summary$value[a$summary$measure == m]
    medians <- vapply(acc, function(a) {
      read <- value_of(a, "Median read off the curve")
      rebuilt <- value_of(a, "Median of the rebuilt data")
      if (is.na(read) && is.na(rebuilt)) return("not reached")
      paste(ifelse(is.na(read), "not reached", format(signif(read, 3))), "and",
            ifelse(is.na(rebuilt), "not reached", format(signif(rebuilt, 3))))
    }, "")
    data.frame(Curve = names(curves), People = vapply(curves, nrow, 1L),
               Events = vapply(curves, \(x) sum(x$event), 1), "Numbers at risk" = at_risk,
               "Largest gap in survival" = vapply(acc, function(a) {
                 format(round(value_of(a, "Largest difference in survival"), 4), nsmall = 4)
               }, ""),
               "Medians (read off, rebuilt)" = medians, check.names = FALSE)
  }, digits = 0)

  # The fit of the choices `value(id)` gives: the inputs' values, or a saved
  # file's (D77).
  fit_now <- function(value) {
    fail <- function(msg) notes$fit <- .pex_fit_note(error = msg)
    if (!chosen(value("fit_unit"))) return(fail("Choose the unit of the times."))
    lines <- NULL
    if (identical(value("fit_source"), "published")) {
      curves <- rebuilt()
      if (length(curves) == 0L) return(fail("Rebuild at least one published curve first."))
      curves <- curves[names(curves) %in% value("fit_groups")]
      if (length(curves) == 0L) return(fail("Choose at least one group to fit."))
      d <- do.call(rbind, lapply(names(curves), function(nm) {
        data.frame(time = curves[[nm]]$time, event = curves[[nm]]$event, arm = nm)
      }))
      time <- "time"
      event <- "event"
      group <- if (length(curves) > 1L) "arm"
      what <- paste0("the rebuilt ", if (length(curves) > 1L) "curves " else "curve ",
                     paste(.pex_q(names(curves)), collapse = ", "))
    } else {
      d <- file_data()
      if (is.null(d)) return(fail("Choose a file with one row per person."))
      time <- value("fit_time")
      event <- value("fit_event")
      if (!chosen(time) || !time %in% names(d)) return(fail("Choose the column with the times."))
      if (!chosen(event) || !event %in% names(d)) return(fail("Choose the column with the events."))
      lines <- data_lines
      # R reads numbers written with commas as text, of which the fit would
      # only say that the column must hold numbers.
      for (column in c(time, event)) {
        v <- d[[column]]
        given <- !is.na(v)
        comma <- given & grepl(",", v, fixed = TRUE)
        if (is.character(v) && any(comma) && all(grepl("^[-+]?[0-9][0-9.,]*$", v[given]))) {
          k <- which(comma)[1L]
          return(fail(paste0("The column ", .pex_q(column), " has numbers written with commas ",
                             "(line ", lines[k], " has ", .pex_q(v[k]), "): write numbers with a ",
                             "decimal point and no thousands separators.")))
        }
      }
      group <- NULL
      what <- "the file"
      if (chosen(value("fit_group")) && value("fit_group") %in% names(d)) {
        g <- d[[value("fit_group")]]
        missing <- which(is.na(g))
        if (length(missing) > 0L) {
          return(fail(paste0("Line ", lines[missing[1L]], " of the file has no group in ",
                             .pex_q(value("fit_group")), ": give everyone a group, or choose no ",
                             "group column.")))
        }
        keep <- as.character(g) %in% value("fit_groups")
        groups <- unique(as.character(g[keep]))
        if (length(groups) == 0L) return(fail("Choose at least one group to fit."))
        d <- d[keep, , drop = FALSE]
        lines <- lines[keep]
        if (length(groups) > 1L) group <- value("fit_group")
        what <- paste0(if (length(groups) > 1L) "the groups " else "the group ",
                       paste(.pex_q(sort(groups)), collapse = ", "), " of the file")
      }
    }
    name <- if (is.null(value("fit_name"))) "" else trimws(value("fit_name"))
    if (!nzchar(name)) return(fail("Name the parameters, for example os for overall survival."))
    cure <- if (chosen(value("fit_cure"))) value("fit_cure") else "none"
    # Each spline scale ticked, with each number of knots ticked; none with a
    # cure model, whose page hides them.
    splines <- character(0)
    if (cure == "none" && length(value("fit_spline_scales")) > 0L) {
      if (length(value("fit_spline_knots")) == 0L) {
        return(fail("Choose the number of internal knots of the spline curves."))
      }
      splines <- as.vector(outer(value("fit_spline_scales"), value("fit_spline_knots"), paste,
                                 sep = "_"))
    }
    distributions <- c(value("fit_dists"), splines)
    if (length(distributions) == 0L) return(fail("Choose at least one distribution."))
    knot_text <- trimws(value("fit_knot_times") %||% "")
    knot_times <- NULL
    if (length(splines) > 0L && nzchar(knot_text)) {
      knot_times <- suppressWarnings(as.numeric(strsplit(knot_text, "[,;[:space:]]+")[[1L]]))
      if (anyNA(knot_times)) {
        return(fail("Write the knots' times as numbers, such as 1.5, 4."))
      }
    }
    clock <- value("fit_clock")
    if (model()$type == "psm" || !chosen(clock)) clock <- "time"
    args <- list(data = d, time = time, event = event, name = name, group = group,
                 unit = value("fit_unit"), clock = clock, cure = cure,
                 covariates = if (length(input$fit_covariates) > 0L) input$fit_covariates,
                 background = if (chosen(value("fit_background"))) value("fit_background"),
                 weights = if (chosen(value("fit_weights"))) value("fit_weights"),
                 entry = if (chosen(value("fit_entry"))) value("fit_entry"),
                 time_upper = if (chosen(value("fit_upper"))) value("fit_upper"))
    # The cure fraction's link and covariates (E16), and the group on the
    # shape (E19).
    if (cure != "none") {
      args$link <- if (chosen(value("fit_link"))) value("fit_link") else "logistic"
      if (length(input$fit_cure_covariates) > 0L) {
        args$cure_covariates <- input$fit_cure_covariates
      }
    }
    if (!is.null(group) && isTRUE(input$fit_group_shape)) args$on_shape <- group
    f <- tryCatch(
      shiny::withProgress(message = "Fitting the curves", value = 0.5, {
        args$external <- .pex_parse_external(input$fit_external)
        do.call(pex_fit_survival, c(args, list(distributions = distributions,
                                               knots = knot_times)))
      }),
      error = function(e) {
        fail(.pex_fit_message(conditionMessage(e), lines))
        NULL
      })
    if (is.null(f)) return()
    fits(f)
    fit_args(c(args, list(external = attr(f, "data")$external)))
    boot(NULL)
    notes$add <- NULL
    tab <- attr(f, "table")
    failed <- tab[!tab$converged, , drop = FALSE]
    notes$fit <- .pex_fit_note(
      paste0("Fitted to ", format(nrow(d), big.mark = ","), " people from ", what, ", with ",
             format(sum(d[[event]] == 1), big.mark = ","), " events; times in ",
             value("fit_unit"), "."),
      paste0("The ", failed$label, " curve ", failed$note, ".", recycle0 = TRUE))
    # A curve made from its parameters stays the first choice, but the best
    # fit is chosen.
    fitted <- .pex_curve_choices(f, NULL)
    choices <- .pex_curve_choices(f, typed(), averages = TRUE)
    shiny::updateSelectInput(session, "fit_use", choices = choices,
                             selected = c(fitted, choices)[1L])
    shiny::updateCheckboxGroupInput(session, "fit_show", choices = fitted, selected = fitted,
                                    inline = TRUE)
    levels <- attr(f, "data")$levels
    shiny::updateSelectInput(session, "fit_pattern",
                             choices = if (is.null(levels)) c("All the data" = "") else levels)
    }
  shiny::observeEvent(input$fit_run, fit_now(\(id) input[[id]]))
  output$fit_note <- shiny::renderUI(notes$fit)
  output$fit_table <- shiny::renderTable({
    f <- fits()
    if (is.null(f)) return(NULL)
    tab <- attr(f, "table")
    tab <- tab[order(!tab$converged, tab$aic), , drop = FALSE]
    best <- if (any(tab$converged)) min(tab$aic[tab$converged]) else NA_real_
    out <- data.frame(Distribution = tab$label, Parameters = as.integer(tab$parameters),
                      "Log-likelihood" = tab$log_likelihood, AIC = tab$aic,
                      "BIC (people)" = tab$bic, "BIC (events)" = tab$bic_events,
                      "AIC difference" = tab$aic - best, check.names = FALSE)
    if (any(nzchar(tab$note))) out$Note <- tab$note
    out
  }, digits = 2, na = "")
  output$fit_estimates <- shiny::renderTable({
    f <- fits()
    shiny::req(length(f) > 0L)
    shown <- intersect(input$fit_show, names(f))
    if (length(shown) == 0L) shown <- names(f)
    est <- pex_fit_estimates(structure(f[shown], class = "pex_survival_fits"))
    num <- \(v) ifelse(is.na(v), "", format(signif(v, 4), trim = TRUE))
    data.frame(Curve = ifelse(duplicated(est$distribution), "", est$distribution),
               Parameter = est$parameter, Estimate = num(est$estimate),
               "95% interval" = ifelse(is.na(est$lower), "",
                                       paste0(num(est$lower), " to ", num(est$upper))),
               Scale = est$scale, check.names = FALSE)
  })
  .pex_readout_plot(input, output, "fit_plot", function() {
    f <- fits()
    shiny::req(length(f) > 0L)
    shown <- intersect(input$fit_show, names(f))
    if (length(shown) == 0L) shown <- names(f)
    s <- model()$settings
    horizon <- .pex_horizon_years(s) * .pex_unit_per_year[[attr(f, "data")$unit]]
    type <- if (chosen(input$fit_plot_type)) input$fit_plot_type else "survival"
    dat <- attr(f, "data")
    shiny::validate(
      shiny::need(type != "hazard_ratio" || length(dat$levels) >= 2L,
                  "The hazard ratio needs curves fitted to two groups or more."),
      shiny::need(type != "residuals" || (length(dat$covariates) == 0L &&
                                           is.null(dat$background)),
                  paste("Residuals are drawn for curves fitted to the data alone or by group,",
                        "without covariates or background mortality.")))
    smooth <- type == "hazard_smooth"
    fitted <- type == "cloglog_fit"
    # The average of the curves when it is the curve to add (D253).
    average <- if (isTRUE(input$fit_use %in% c("average_aic", "average_bic", "average_best"))) {
      fitted_curve()$curve
    }
    general <- NULL
    age <- suppressWarnings(as.numeric(input$fit_general_age))
    male <- suppressWarnings(as.numeric(input$fit_general_male))
    if (chosen(input$fit_general) && type %in% c("survival", "hazard", "hazard_smooth") &&
        isTRUE(age >= 0 && age <= 100) && isTRUE(male >= 0 && male <= 1)) {
      general <- tryCatch(pex_general_survival(input$fit_general, round(age), 0, male),
                          error = function(e) NULL)
    }
    plot(f, distributions = shown, max_time = max(horizon, attr(f, "data")$time),
         type = if (smooth) "hazard" else if (fitted) "cloglog" else type, smooth = smooth,
         fitted = fitted, average = average, general = general)
  }, res = 72)

  # A curve from its parameters (D121): the boxes are read in the order the
  # card shows them, and a curve that cannot be made leaves the one made
  # before. notes$curve holds the error of the last click, if any; the note
  # of the curve made follows the time horizon, as its plot does.
  no_horizon <- paste("Set the time horizon of the model first: the note and the plot of the curve",
                      "run to its end.")
  shiny::observeEvent(input$pc_make, {
    fail <- \(msg) notes$curve <- .pex_fit_note(error = msg)
    name <- .pex_typed_text(input$pc_name)
    if (!nzchar(name)) return(fail("Name the parameters, for example os for overall survival."))
    software <- if (chosen(input$pc_software)) input$pc_software else "flexsurv"
    other <- software %in% names(.pex_curve_software)
    dist <- input$pc_dist
    offered <- if (other) names(.pex_curve_software[[software]]) else names(.pex_fit_labels)
    if (!chosen(dist) || !dist %in% offered) return(fail("Choose the distribution."))
    if (!chosen(input$pc_unit)) return(fail("Choose the unit of time of the parameters."))
    horizon <- horizon_years()
    if (is.null(horizon)) return(fail(no_horizon))
    spline <- startsWith(dist, "spline")
    # The page hides the cure fraction of a spline curve, which has none, and
    # of another software's curve, given without one.
    cure <- if (other || spline || !chosen(input$pc_cure)) "none" else input$pc_cure
    link <- if (chosen(input$pc_link)) input$pc_link else "logistic"
    clock <- if (model()$type == "psm" || !chosen(input$pc_clock)) "time" else input$pc_clock
    args <- tryCatch({
      values <- list()
      knots <- NULL
      if (cure != "none") values$theta <- .pex_read_number(input$pc_theta, "the cure fraction")
      if (spline) {
        knots <- .pex_read_numbers(input$pc_spline_knots, "the knots")
        gammas <- .pex_read_numbers(input$pc_spline_gammas, "the coefficients")
        k <- length(knots)
        if (k >= 2L && length(gammas) != k) {
          stop("There are ", k, " knots, so the curve has ", k, " coefficients, gamma0 ",
               if (k == 2L) "and" else "to", " gamma", k - 1L, "; ", length(gammas),
               if (length(gammas) == 1L) " is" else " are", " given.", call. = FALSE)
        }
        values[paste0("gamma", seq_along(gammas) - 1L)] <- as.list(gammas)
      } else if (other) {
        for (p in .pex_curve_software[[software]][[dist]]$pars) {
          values[[p]] <- .pex_read_number(input[[paste0("pc_", software, "_", dist, "_", p)]],
                                          paste("the value of", p))
        }
      } else {
        for (p in names(formals(get(paste0("surv_", dist), mode = "function")))[-1L]) {
          values[[p]] <- .pex_read_number(input[[paste0("pc_", dist, "_", p)]],
                                          paste("the value of", p))
        }
      }
      cov_text <- .pex_typed_text(input$pc_cov)
      se_text <- .pex_typed_text(input$pc_se)
      list(values = values, knots = knots, cov = if (nzchar(cov_text)) .pex_parse_matrix(cov_text),
           se = if (nzchar(se_text)) .pex_read_named_numbers(se_text, "the standard errors"))
    }, error = function(e) {
      fail(conditionMessage(e))
      NULL
    })
    if (is.null(args)) return()
    caught <- character(0)
    curve <- tryCatch(
      withCallingHandlers(
        do.call(pex_survival_curve,
                c(list(name, dist), args$values,
                  list(knots = args$knots, cure = cure, link = link, unit = input$pc_unit,
                       clock = clock, cov = args$cov, se = args$se,
                       software = if (other) software else "flexsurv"))),
        warning = function(w) {
          caught <<- c(caught, .pex_curve_message(conditionMessage(w)))
          invokeRestart("muffleWarning")
        }),
      error = function(e) {
        fail(.pex_curve_message(conditionMessage(e)))
        NULL
      })
    if (is.null(curve)) return()
    # Extreme parameters can give a survival that is not a number, such as
    # a generalised gamma whose Q is so close to 0 that Q^2 is 0.
    landmarks <- tryCatch(.pex_curve_landmarks(curve, horizon), error = function(e) {
      fail(.pex_curve_message(conditionMessage(e)))
      NULL
    })
    if (is.null(landmarks)) return()
    typed(curve)
    typed_warnings(caught)
    notes$curve <- NULL
    notes$add <- NULL
    shiny::updateSelectInput(session, "fit_use",
                             choices = .pex_curve_choices(fits(), curve, averages = TRUE),
                             selected = "parameters")
  })
  # Another software's distributions (D204), keeping the one chosen where it
  # has it.
  shiny::observeEvent(input$pc_software, {
    soft <- .pex_curve_software[[input$pc_software]]
    choices <- names(if (is.null(soft)) .pex_fit_labels else soft)
    choices <- stats::setNames(choices, .pex_fit_labels[choices])
    selected <- if (isTRUE(input$pc_dist %in% choices)) input$pc_dist else "weibull"
    shiny::updateSelectInput(session, "pc_dist", choices = choices, selected = selected)
  }, ignoreInit = TRUE)
  output$pc_note <- shiny::renderUI({
    if (!is.null(notes$curve)) return(notes$curve)
    curve <- typed()
    if (is.null(curve)) return(NULL)
    horizon <- horizon_years()
    if (is.null(horizon)) return(.pex_fit_note(error = no_horizon))
    tryCatch(.pex_fit_note(.pex_curve_made_text(curve, horizon), typed_warnings()),
             error = \(e) .pex_fit_note(error = .pex_curve_message(conditionMessage(e))))
  })
  .pex_readout_plot(input, output, "pc_plot", function() {
    curve <- typed()
    horizon <- horizon_years()
    shiny::req(curve, horizon)
    cv <- curve$curve
    per_year <- .pex_unit_per_year[[cv$unit]]
    times <- seq(0, horizon * per_year, length.out = 201L)
    # The note says why a survival that is not a number has no plot.
    survival <- tryCatch(.pex_fit_survival_values(curve, 1L, times / per_year),
                         error = \(e) NULL)
    shiny::req(survival)
    op <- .pex_par()
    on.exit(graphics::par(op))
    .pex_frame(range(times), c(0, 1), paste0(cv$name, ": ", cv$label),
               paste0("Time (", cv$unit, ")"), "Survival", ypct = TRUE)
    graphics::lines(times, survival, col = .pex_series_col(1L), lwd = 2)
    .pex_readout_panel(list(list(name = "Survival", x = times, y = survival)),
                       \(x) paste("At", .pex_readout_n(x, sub("s$", "", cv$unit), cv$unit)),
                       "percent")
  }, res = 72)

  # The fitted curve chosen under Add to the model, after the data's
  # Kaplan-Meier curve where a time is given (D184): list(curve) or
  # list(error), or an empty list.
  fitted_curve <- shiny::reactive({
    f <- fits()
    # The average of the fitted curves (D253).
    if (!is.null(f) && isTRUE(input$fit_use %in% c("average_aic", "average_bic",
                                                    "average_best"))) {
      w <- sub("average_", "", input$fit_use)
      # After the data's Kaplan-Meier curve where a time is given (D415).
      return(tryCatch({
        if (nzchar(.pex_typed_text(input$fit_km_at))) {
          at <- .pex_read_number(input$fit_km_at,
                                 "the time up to which the curve follows the data")
          list(curve = pex_km_tail(f, at, distribution = "average", weights = w,
                                   fit = if (isTRUE(input$fit_km_after)) "after" else "all"))
        } else {
          list(curve = pex_average_curves(f, weights = w))
        }
      }, error = function(e) list(error = .pex_fit_message(conditionMessage(e)))))
    }
    if (is.null(f) || !chosen(input$fit_use) || !input$fit_use %in% names(f)) return(list())
    if (!nzchar(.pex_typed_text(input$fit_km_at))) return(list(curve = f[[input$fit_use]]))
    tryCatch({
      at <- .pex_read_number(input$fit_km_at, "the time up to which the curve follows the data")
      list(curve = pex_km_tail(f, at, distribution = input$fit_use,
                               fit = if (isTRUE(input$fit_km_after)) "after" else "all"))
    }, error = function(e) list(error = .pex_fit_message(conditionMessage(e))))
  })
  # The curve chosen under Add to the model: the one made from its parameters
  # or a fitted one, or NULL.
  use_curve <- function() {
    if (identical(input$fit_use, "parameters")) return(typed())
    fitted_curve()$curve
  }
  # The curve chosen to add, or NULL with a note.
  chosen_curve <- function() {
    if (is.null(fits()) && is.null(typed())) {
      notes$add <- .pex_fit_note(
        error = "Fit the curves, or make a curve from its parameters, first.")
      return(NULL)
    }
    curve <- use_curve()
    if (is.null(curve)) {
      error <- if (identical(input$fit_use, "parameters")) NULL else fitted_curve()$error
      notes$add <- .pex_fit_note(error = if (is.null(error)) "Choose a curve." else error)
    }
    curve
  }
  added_text <- function(curve) {
    p <- curve$parameters$name
    k <- nrow(curve$correlations)
    tables <- unique(curve$tables$name)
    paste0("The model now has the curve's ", length(p),
           if (length(p) == 1L) " parameter (" else " parameters (", paste(p, collapse = ", "), ")",
           if (k == 1L) " and their correlation",
           if (k > 1L) paste(" and their", k, "correlations"),
           if (length(tables) > 0L) {
             paste0(", and its Kaplan-Meier ", if (length(tables) == 1L) "table " else "tables ",
                    paste(tables, collapse = ", "))
           },
           ".")
  }
  # An average's scenario of each curve alone, when asked for (D254).
  with_scenarios <- function(m, curve) {
    if (is.null(curve$weights) || !isTRUE(input$fit_scenarios)) return(m)
    pex_add_curve_scenarios(m, curve)
  }
  output$fit_report <- shiny::downloadHandler(
    filename = function() "pexeasy-survival-curves.docx",
    content = function(file) {
      f <- fits()
      if (!inherits(f, "pex_survival_fits")) stop("Fit the curves first.", call. = FALSE)
      pex_survival_report(f, file, format = "docx")
    })
  # The piecewise exponential curve (D269).
  pw_fit <- shiny::reactiveVal(NULL)
  shiny::observeEvent(input$pw_fit, {
    d <- file_data()
    group <- NULL
    if (!is.null(d) && chosen(input$fit_group) && input$fit_group %in% names(d)) {
      d <- d[as.character(d[[input$fit_group]]) %in% input$fit_groups, , drop = FALSE]
      if (length(unique(d[[input$fit_group]])) > 1L) group <- input$fit_group
    }
    name <- trimws(input$fit_name %||% "")
    out <- tryCatch({
      if (is.null(d)) stop("Choose a file with one row per person.", call. = FALSE)
      if (!nzchar(name)) stop("Name the parameters, for example os.", call. = FALSE)
      pex_fit_piecewise(d, input$fit_time, input$fit_event, name,
                        cuts = .pex_number_list(input$pw_cuts), group = group,
                        unit = input$fit_unit %||% "years")
    }, error = function(e) sub("^pex_fit_piecewise\\(\\): ", "", conditionMessage(e)))
    pw_fit(out)
  })
  output$pw_result <- shiny::renderUI({
    x <- pw_fit()
    if (is.null(x)) return(NULL)
    if (is.character(x)) return(shiny::p(class = "text-danger", x))
    text <- c(utils::capture.output(print(x)),
              if (!is.null(x$ph_test)) c("", utils::capture.output(print(x$ph_test))))
    shiny::tags$pre(paste(text, collapse = "\n"))
  })
  shiny::observeEvent(input$pw_add, {
    x <- pw_fit()
    if (!inherits(x, "pex_survival_fit")) {
      shiny::showNotification("Fit the piecewise curve first.", type = "warning")
      return()
    }
    m <- tryCatch(pex_add_survival_fit(model(), x), error = function(e) conditionMessage(e))
    if (is.character(m)) return(shiny::showNotification(m, type = "error"))
    set_model(m)
    show_model()
    shiny::showNotification(paste("Added; use the formulas shown in the transitions or curves."),
                            type = "message")
  })
  shiny::observeEvent(input$fit_add, {
    curve <- chosen_curve()
    if (is.null(curve)) return()
    m <- tryCatch(with_scenarios(pex_add_survival_fit(model(), curve), curve),
                  error = function(e) {
                    notes$add <- .pex_fit_note(error = .pex_fit_message(conditionMessage(e)))
                    NULL
                  })
    if (is.null(m)) return()
    set_model(m)
    show_model()
    notes$add <- .pex_fit_note(added_text(curve))
  })
  # Adjustment for treatment switching (D304, L44).
  sw_res <- shiny::reactiveVal(NULL)
  sw_boot <- shiny::reactiveVal(NULL)
  shiny::observeEvent(input$sw_arm, {
    d <- file_data()
    values <- if (!is.null(d) && chosen(input$sw_arm) && input$sw_arm %in% names(d)) {
      unique(as.character(d[[input$sw_arm]]))
    }
    shiny::updateSelectInput(session, "sw_experimental", choices = values %||% character(0))
  })
  shiny::observeEvent(input$sw_run, {
    d <- file_data()
    sw_boot(NULL)
    method <- input$sw_method %||% "rpsftm"
    needed <- switch(method, rpsftm = "sw_treated", two_stage = c("sw_secondary", "sw_switched"),
                     ipcw = "sw_switch_time")
    if (is.null(d) || !chosen(input$fit_time) || !chosen(input$fit_event) ||
        !chosen(input$sw_arm) || !chosen(input$sw_experimental) ||
        !all(vapply(needed, \(id) chosen(input[[id]]), logical(1)))) {
      sw_res(paste("Read a file and choose the time, event and arm columns and",
                   switch(method, rpsftm = "the time on treatment.",
                          two_stage = "the columns of the secondary baseline and of switching.",
                          ipcw = "the time of switching.")))
      return()
    }
    optional <- \(id) if (chosen(input[[id]])) input[[id]]
    covs <- intersect(input$sw_covs, names(d))
    if (length(covs) == 0L) covs <- NULL
    warned <- character(0)
    out <- tryCatch(withCallingHandlers(
      switch(method,
             rpsftm = pex_rpsftm(d, input$fit_time, input$fit_event, input$sw_arm,
                                 input$sw_experimental, input$sw_treated,
                                 censor_time = optional("sw_censor")),
             two_stage = pex_two_stage(d, input$fit_time, input$fit_event, input$sw_arm,
                                       input$sw_experimental, input$sw_secondary,
                                       input$sw_switched, distribution = input$sw_dist,
                                       covariates = covs, censor_time = optional("sw_censor")),
             ipcw = pex_ipcw(d, input$fit_time, input$fit_event, input$sw_arm,
                             input$sw_experimental, input$sw_switch_time, covariates = covs,
                             interval = input$sw_interval,
                             eligible_time = optional("sw_eligible"))),
      warning = function(w) {
        warned <<- c(warned, sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(w)))
        invokeRestart("muffleWarning")
      }),
      error = \(e) sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e)))
    if (is.list(out)) attr(out, "warned") <- warned
    sw_res(out)
  })
  output$sw_result <- shiny::renderUI({
    r <- sw_res()
    if (is.null(r)) return(NULL)
    if (is.character(r)) return(shiny::p(class = "text-danger", r))
    f <- \(v) .pex_num_label(v, 4)
    hr <- paste0("the hazard ratio of the experimental arm against the control arm without ",
                 "switching is ", f(r$hazard_ratio))
    text <- if (inherits(r, "pex_rpsftm")) {
      paste0("psi ", f(r$psi), " (95% interval ", f(r$lower), " to ", f(r$upper),
             "): an acceleration factor of ", f(r$acceleration), "; ", r$switchers,
             " control patients switched",
             if (!r$recensored) "; not recensored, as no censoring time was given", "; ", hr,
             ".")
    } else if (inherits(r, "pex_two_stage")) {
      paste0("Switching multiplies the time after the secondary baseline by ",
             f(r$time_ratio), " (95% interval ", f(r$lower), " to ", f(r$upper), "); ",
             r$switchers, " control patients switched; ", hr, ".")
    } else {
      paste0(r$switchers, " control patients switched and are censored then; the others' ",
             "weights run from ", f(r$weights[["min"]]), " to ", f(r$weights[["max"]]), "; ",
             hr, " (95% interval ", f(r$lower), " to ", f(r$upper), ", robust).")
    }
    shiny::tagList(shiny::p(text),
                   lapply(attr(r, "warned"), \(w) shiny::p(class = "text-warning", w)))
  })
  shiny::observeEvent(input$sw_use, {
    r <- sw_res()
    d <- file_data()
    if (!inherits(r, c("pex_rpsftm", "pex_two_stage", "pex_ipcw")) || is.null(d) ||
        nrow(d) != nrow(r$args$data)) {
      shiny::showNotification("Estimate the adjustment first.", type = "warning")
      return()
    }
    if (inherits(r, "pex_ipcw")) {
      # A row per period of each control patient: the file's rows no longer
      # match its lines.
      d <- r$data
      data_lines <<- NULL
      picks <- c(fit_time = "ipcw_stop", fit_event = "ipcw_event", fit_entry = "ipcw_start",
                 fit_weights = "ipcw_weight")
    } else {
      d$adjusted_time <- r$data$adjusted_time
      d$adjusted_event <- r$data$adjusted_event
      picks <- c(fit_time = "adjusted_time", fit_event = "adjusted_event")
    }
    file_data(d)
    for (id in names(picks)) {
      none <- if (id %in% c("fit_time", "fit_event")) c("Choose a column" = "") else c("None" = "")
      shiny::updateSelectInput(session, id, choices = c(none, names(d)), selected = picks[[id]])
    }
    shiny::showNotification(
      if (inherits(r, "pex_ipcw")) {
        paste("Each control patient now has a row per period, weighted, until they switched;",
              "the entry and weights columns are chosen: fit the curves.")
      } else {
        "The adjusted times are the time and event columns: fit the curves."
      },
      type = "message")
  })
  shiny::observeEvent(input$sw_boot, {
    r <- sw_res()
    n <- input$sw_boot_n
    if (!inherits(r, c("pex_rpsftm", "pex_two_stage", "pex_ipcw"))) {
      sw_boot("Estimate the adjustment first.")
      return()
    }
    if (!isTRUE(n >= 10 && n <= 5000 && n == round(n))) {
      sw_boot("Give from 10 to 5,000 resamples.")
      return()
    }
    out <- shiny::withProgress(message = "Resampling the patients", value = 0, {
      tryCatch(withCallingHandlers(
        pex_switching_bootstrap(r, n = n, progress = \(i, k) shiny::setProgress(i / k)),
        warning = function(w) invokeRestart("muffleWarning")),
        error = \(e) sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e)))
    })
    sw_boot(out)
  })
  output$sw_boot_result <- shiny::renderUI({
    b <- sw_boot()
    if (is.null(b)) return(NULL)
    if (is.character(b)) return(shiny::p(class = "text-danger", b))
    f <- \(v) .pex_num_label(v, 4)
    rows <- vapply(seq_len(nrow(b$table)), function(i) {
      paste0(b$table$quantity[i], " ", f(b$table$estimate[i]), " (95% interval ",
             f(b$table$lower[i]), " to ", f(b$table$upper[i]), ")")
    }, "")
    shiny::p(paste0("From ", nrow(b$samples), " resamples",
                    if (b$failed > 0L) paste0(" (", b$failed, " failed)"), ": ",
                    paste(rows, collapse = "; "), "."))
  })
  # The bootstrap of the chosen curve (D303): the last fit's arguments, its
  # distribution.
  shiny::observeEvent(input$boot_run, {
    curve <- chosen_curve()
    args <- fit_args()
    if (is.null(curve) || is.null(args)) return()
    same <- vapply(fits(), \(cv) identical(cv$curve$label, curve$curve$label), logical(1))
    dist <- names(fits())[same][1L]
    n <- input$boot_n
    if (is.na(dist)) {
      boot("Choose one of the curves fitted on this page, not an average or a joined curve.")
      return()
    }
    if (!isTRUE(n >= 10 && n <= 5000)) {
      boot("Give from 10 to 5,000 resamples.")
      return()
    }
    out <- tryCatch(shiny::withProgress(message = "Resampling the patients", value = 0, {
      do.call(pex_bootstrap_fit, c(args, list(distribution = dist, n_boot = round(n),
                                              progress = \(b, k) shiny::setProgress(b / k))))
    }), error = \(e) sub("^pex_bootstrap_fit\\(\\): ", "", conditionMessage(e)))
    boot(out)
  })
  output$boot_result <- shiny::renderUI({
    b <- boot()
    if (is.null(b)) return(NULL)
    if (is.character(b)) return(shiny::p(class = "text-danger", b))
    tab <- b$table
    shiny::tagList(
      shiny::p(paste0(nrow(b$samples), " resamples",
                      if (b$failed > 0L) paste0(" (", b$failed, " did not converge)"), ".")),
      shiny::renderTable(data.frame(
        Parameter = tab$parameter, Estimate = .pex_num_label(tab$estimate, 4),
        Scale = tab$scale, `SE, normal` = .pex_num_label(tab$se_normal, 3),
        `SD, bootstrap` = .pex_num_label(tab$sd_bootstrap, 3),
        `2.5%` = .pex_num_label(tab$lower, 4), `97.5%` = .pex_num_label(tab$upper, 4),
        check.names = FALSE), align = "llrrrrr"))
  })
  shiny::observeEvent(input$boot_use, {
    b <- boot()
    if (!inherits(b, "pex_bootstrap")) {
      shiny::showNotification("Resample a curve first.", type = "warning")
      return()
    }
    m <- tryCatch(pex_set_samples(pex_add_survival_fit(model(), b$curve), b$samples,
                                  paste("Bootstrap", b$curve$curve$name)),
                  error = function(e) conditionMessage(e))
    if (is.character(m)) return(shiny::showNotification(m, type = "error"))
    set_model(m)
    show_model()
    shiny::showNotification("Added the curve and its resamples, which the PSA draws from.",
                            type = "message")
  })
  shiny::observeEvent(input$fit_place, {
    curve <- chosen_curve()
    if (is.null(curve)) return()
    psm <- model()$type == "psm"
    if (psm && curve$curve$clock != "time") {
      notes$add <- .pex_fit_note(error = paste0(
        "This curve uses the time since entering a state, which the curves of a partitioned ",
        "survival model cannot: ",
        if (identical(curve$curve$source, "parameters")) "make" else "fit", " it again."))
      return()
    }
    fm <- curve$formulas
    label <- setdiff(names(fm), c("survival", "probability", "cure_fraction"))
    k <- if (length(label) == 0L) 1L else match(input$fit_pattern, as.character(fm[[label[1L]]]))
    if (length(k) != 1L || is.na(k)) {
      notes$add <- .pex_fit_note(error = "Choose the group of the formula.")
      return()
    }
    formula <- if (psm) fm$survival[k] else fm$probability[k]
    other <- input$fit_hr_strategy
    hr <- NULL
    m <- tryCatch({
      if (chosen(other)) {
        ci <- .pex_typed_text(input$fit_hr_ci)
        hr <- list(value = .pex_read_number(input$fit_hr, "the hazard ratio"),
                   interval = if (nzchar(ci)) {
                     .pex_read_numbers(ci, "the 95% interval of the hazard ratio")
                   })
      }
      m <- .pex_place_formula(with_scenarios(pex_add_survival_fit(model(), curve), curve),
                              input$fit_strategy, formula, state = input$fit_state,
                              from = input$fit_from, to = input$fit_to)
      if (!is.null(hr)) {
        hr <- c(hr, .pex_place_hr(m, input$fit_strategy, other, formula, hr$value, hr$interval,
                                  state = input$fit_state, from = input$fit_from,
                                  to = input$fit_to))
        m <- hr$model
      }
      m
    }, error = function(e) {
      notes$add <- .pex_fit_note(error = .pex_fit_message(conditionMessage(e)))
      NULL
    })
    if (is.null(m)) return()
    set_model(m)
    show_model()
    where <- if (psm) {
      paste("The curve of", .pex_q(input$fit_state), "for", .pex_q(input$fit_strategy))
    } else {
      paste("The transition from", .pex_q(input$fit_from), "to", .pex_q(input$fit_to), "for",
            .pex_q(input$fit_strategy))
    }
    with_hr <- if (!is.null(hr)) {
      paste0(" For ", .pex_q(other), " it is ", hr$formula, ", with the hazard ratio ", hr$name,
             if (length(hr$interval)) " (lognormal, from its 95% interval)" else
               " (fixed in the probabilistic analysis)", ".")
    }
    notes$add <- .pex_fit_note(paste0(added_text(curve), " ", where, " is now ", formula, ".",
                                      with_hr))
  })
  output$fit_add_note <- shiny::renderUI(notes$add)
  output$fit_km_note <- shiny::renderUI({
    error <- fitted_curve()$error
    if (!is.null(error)) .pex_fit_note(error = error)
  })
  output$fit_params <- shiny::renderTable({
    curve <- use_curve()
    if (is.null(curve)) return(NULL)
    p <- curve$parameters
    # A fixed parameter, of a curve made without a covariance matrix, has no SE.
    se <- rep("", nrow(p))
    given <- !is.na(p$se)
    se[given] <- format(signif(p$se[given], 4))
    data.frame(Parameter = p$name, Value = format(signif(p$value, 6)), SE = se,
               "PSA distribution" = p$dist, check.names = FALSE)
  })
  output$fit_formulas <- shiny::renderTable({
    curve <- use_curve()
    if (is.null(curve)) return(NULL)
    fm <- curve$formulas
    out <- fm[setdiff(names(fm), c("survival", "probability", "cure_fraction"))]
    out$Formula <- if (model()$type == "psm") fm$survival else fm$probability
    cf <- curve$cure_fraction
    if (!is.null(cf)) {
      num <- \(v) formatC(v, digits = 3, format = "fg", flag = "#")
      # A fixed cure fraction has no interval.
      if (any(cf$lower != cf$upper)) {
        out[["Cure fraction (95% interval)"]] <- paste0(num(cf$estimate), " (", num(cf$lower),
                                                        " to ", num(cf$upper), ")")
      } else {
        out[["Cure fraction"]] <- num(cf$estimate)
      }
    }
    out
  })

  # The strategies and states to put a formula in, kept in step with the model.
  shown_targets <- NULL
  shiny::observe({
    m <- model()
    targets <- list(m$strategies$name, m$states$name, m$states$dead)
    if (identical(targets, shown_targets)) return()
    shown_targets <<- targets
    keep <- function(id, choices) {
      current <- shiny::isolate(input[[id]])
      if (chosen(current) && current %in% choices) current else choices[1L]
    }
    alive <- m$states$name[!m$states$dead]
    shiny::updateSelectInput(session, "fit_strategy", choices = m$strategies$name,
                             selected = keep("fit_strategy", m$strategies$name))
    shiny::updateSelectInput(session, "fit_state", choices = alive,
                             selected = keep("fit_state", alive))
    shiny::updateSelectInput(session, "fit_from", choices = m$states$name,
                             selected = keep("fit_from", m$states$name))
    shiny::updateSelectInput(session, "fit_to", choices = m$states$name,
                             selected = keep("fit_to", m$states$name))
    other <- shiny::isolate(input$fit_hr_strategy)
    shiny::updateSelectizeInput(session, "fit_hr_strategy",
                                choices = c("No other strategy" = "", m$strategies$name),
                                selected = if (chosen(other) && other %in% m$strategies$name) {
                                  other
                                } else "")
  })

  # The page as a saved file keeps it (D77): the file's data, the rebuilt
  # curves, the choices and whether curves were fitted; NULL while the page
  # has no data and no readings, so that a model's file holds data only when
  # the page was given some.
  session_part <- function() {
    d <- file_data()
    curves <- rebuilt()
    values <- .pex_input_values(input, .pex_fit_session_inputs)
    # Inputs the browser has not reported yet are empty text.
    typed_text <- paste0(values$rb_points %||% "", values$rb_at_risk %||% "")
    if (is.null(d) && length(curves) == 0L && !grepl("[^[:space:]]", typed_text)) return(NULL)
    list(file_name = file_name, file = d, lines = data_lines,
         rebuilt = lapply(curves, function(x) {
           list(time = x$time, event = x$event, at_risk = attr(x, "at_risk"),
                points = attr(x, "points"))
         }),
         inputs = values, fitted = !is.null(fits()))
  }
  # A saved file's page: its data, rebuilt curves and choices, and its curves
  # fitted again from them, as Fit would. Parts that are not what the page
  # saves are left out.
  restore <- function(s) {
    d <- .pex_session_df(s$file)
    file_data(d)
    file_name <<- if (!is.null(d) && is.character(s$file_name) && length(s$file_name) == 1L) {
      s$file_name
    } else if (!is.null(d)) "the saved file"
    lines <- suppressWarnings(as.integer(unlist(s$lines)))
    data_lines <<- if (!is.null(d) && length(lines) == nrow(d) && !anyNA(lines)) lines else
      if (!is.null(d)) seq_len(nrow(d)) + 1L
    curves <- if (is.list(s$rebuilt)) lapply(s$rebuilt, function(x) {
      if (!is.list(x)) return(NULL)
      out <- .pex_session_df(x[c("time", "event")])
      at_risk <- .pex_session_df(x$at_risk)
      if (is.null(out) || !is.numeric(out$time) || !is.numeric(out$event) ||
          !all(c("time", "published", "rebuilt") %in% names(at_risk))) {
        return(NULL)
      }
      attr(out, "at_risk") <- at_risk
      attr(out, "points") <- .pex_session_df(x$points)
      out
    })
    curves <- Filter(Negate(is.null), curves)
    rebuilt(if (length(curves) > 0L && !is.null(names(curves))) curves else list())
    values <- if (is.list(s$inputs)) s$inputs else list()
    column <- function(id) {
      v <- values[[id]]
      if (is.character(v) && length(v) == 1L && v %in% names(d)) v else ""
    }
    shiny::updateSelectInput(session, "fit_time", choices = c("Choose a column" = "", names(d)),
                             selected = column("fit_time"))
    shiny::updateSelectInput(session, "fit_event", choices = c("Choose a column" = "", names(d)),
                             selected = column("fit_event"))
    shiny::updateSelectInput(session, "fit_group", choices = c("No groups" = "", names(d)),
                             selected = column("fit_group"))
    shiny::updateSelectInput(session, "fit_covariates", choices = names(d),
                             selected = intersect(as.character(unlist(values$fit_covariates)),
                                                  names(d)))
    shiny::updateSelectInput(session, "fit_background", choices = c("None" = "", names(d)),
                             selected = column("fit_background"))
    for (id in c("fit_weights", "fit_entry", "fit_upper")) {
      shiny::updateSelectInput(session, id, choices = c("None" = "", names(d)),
                               selected = column(id))
    }
    shiny::updateSelectInput(session, "fit_cure_covariates", choices = names(d),
                             selected = intersect(as.character(unlist(values$fit_cure_covariates)),
                                                  names(d)))
    # Saved ticks wait for their groups; none saved leaves the page's rule (new
    # groups are ticked).
    ticks <- as.character(unlist(values$fit_groups))
    restored_groups <<- if (length(ticks) > 0L) ticks
    shown_groups <<- character(0)
    later <- c("fit_time", "fit_event", "fit_group", "fit_groups", "fit_use", "fit_show")
    .pex_restore_inputs(session, values[setdiff(names(values), later)], .pex_fit_session_inputs)
    fits(NULL)
    notes$fit <- NULL
    notes$add <- NULL
    notes$rebuild <- NULL
    notes$file <- if (!is.null(d)) {
      .pex_fit_note(paste0(format(nrow(d), big.mark = ","), if (nrow(d) == 1L) " row" else " rows",
                           " of ", file_name, ", kept in the model's file. They are patient ",
                           "data: share the file only where the data may go."))
    }
    if (isTRUE(s$fitted)) {
      fit_now(\(id) values[[id]])
      .pex_restore_inputs(session, values[intersect(names(values), c("fit_use", "fit_show"))],
                          .pex_fit_session_inputs)
    }
    invisible(!is.null(d))
  }

  list(data = file_data, rebuilt = rebuilt, fits = fits, curve = typed, chosen = use_curve,
       digitizer = .pex_dg_server(input, output, session), session_part = session_part,
       restore = restore)
}

# The page's inputs that a saved file keeps (D77, D83), by kind: the choices
# of the fit, the readings typed or pasted, and the fitted curves shown and
# used.
.pex_fit_session_inputs <- c(
  fit_source = "radio", fit_unit = "select", fit_time = "select", fit_event = "select",
  fit_group = "select", fit_groups = "group", fit_covariates = "multi",
  fit_background = "select", fit_weights = "select", fit_entry = "select",
  fit_upper = "select", fit_external = "textarea", fit_name = "text",
  fit_cure = "select", fit_link = "select", fit_cure_covariates = "multi",
  fit_group_shape = "checkbox",
  fit_clock = "select", fit_dists = "group", fit_spline_scales = "group",
  fit_spline_knots = "group", fit_knot_times = "text", fit_plot_type = "select",
  fit_general = "select", fit_general_age = "numeric", fit_general_male = "numeric",
  fit_use = "select", fit_show = "group",
  rb_name = "text", rb_points = "textarea", rb_at_risk = "textarea", rb_percent = "checkbox",
  rb_events = "numeric")
