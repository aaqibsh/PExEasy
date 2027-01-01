# A model's sections read and normalised: numbers, text, tables, functions -----

# Normalisation -------------------------------------------------------------------

.pex_text <- function(x) {
  if (length(x) == 0L) return(character(0))
  if (is.factor(x)) x <- as.character(x)
  x <- as.character(x)
  if (anyNA(x)) x[is.na(x)] <- ""
  # trimws() of the distinct values only: the long columns of a model, the
  # sets and parameters of its samples, repeat a few names.
  u <- unique(x)
  trimmed <- trimws(.pex_utf8(u))
  # identical() takes the same characters in two encodings as the same text,
  # so the marks are compared too.
  same <- identical(trimmed, u) && identical(Encoding(trimmed), Encoding(u))
  if (same) x else trimmed[match(x, u)]
}

# Text as UTF-8, marked so. R marks text as latin1 or UTF-8 when it knows its
# encoding, and leaves unknown the encoding of text typed in a script, read
# from a file whose encoding was not given or made from bytes. Text marked
# latin1 is converted as R converts it, from Windows-1252. Other text that is
# valid UTF-8 is UTF-8. Text that is not is in the session's encoding when
# that is not UTF-8 and holds it (R's rule for text of unknown encoding),
# else in Windows-1252, the code page of files saved on Windows; with
# guess = FALSE its bytes are left as they are, though marked UTF-8, for the
# JSON reader to refuse.
.pex_utf8 <- function(x, guess = TRUE) {
  latin1 <- Encoding(x) == "latin1"
  bad <- !latin1 & !validUTF8(x)
  if (any(bad) && !l10n_info()[["UTF-8"]]) {
    native <- iconv(x[bad], "", "UTF-8")
    held <- !is.na(native)
    x[bad][held] <- native[held]
    bad[bad] <- !held
  }
  if (guess && any(bad)) {
    Encoding(x[bad]) <- "latin1"
    latin1 <- latin1 | bad
  }
  if (any(latin1)) x[latin1] <- enc2utf8(x[latin1])
  Encoding(x) <- "UTF-8"
  x
}

# A number as written: R's decimal numbers with an optional exponent, and
# nothing else (no hexadecimal, Inf or thousands separators). The grids of the
# app mark their cells by the same pattern (NUMBER in pex-grid.js).
.pex_number_pattern <- "^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$"

# The same with the spaces, tabs and line ends that trimws() trims around a
# number, a quarter of the time of trimming the text first.
.pex_number_padded <- paste0("^[ \t\r\n]*", gsub("^\\^|\\$$", "", .pex_number_pattern),
                             "[ \t\r\n]*$")

# Text read as a number only when written in decimal notation, as the grids
# show it (D133): R's as.numeric() also reads "0x1A" as 26 and, before R 4.4.1,
# "1e" as 1.
# R's names of infinite and undefined values ("Inf", "-infinity", "NaN") are
# read as as.numeric() reads them, and any other text is NA; values that are
# not text are as.numeric()'s.
.pex_as_number <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  out <- suppressWarnings(as.numeric(x))
  if (!is.character(x)) return(out)
  read <- which(!is.na(out) | is.nan(out))
  # Bytes: text with any other character is not a number, whatever its encoding.
  odd <- read[!grepl(.pex_number_padded, x[read], perl = TRUE, useBytes = TRUE)]
  named <- !is.finite(out[odd]) & grepl("^[ \t\r\n]*[-+]?(nan|inf(inity)?)[ \t\r\n]*$", x[odd],
                                        ignore.case = TRUE, perl = TRUE, useBytes = TRUE)
  out[odd[!named]] <- NA_real_
  out
}

.pex_number <- function(x) {
  out <- .pex_as_number(x)
  # Text such as "Inf" is not a number of the model.
  if (is.character(x) || is.factor(x)) out[!is.finite(out) & !is.na(out)] <- NA_real_
  out
}

.pex_flag <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  out <- as.logical(if (is.character(x)) trimws(x) else x)
  out[is.na(out)] <- FALSE
  out
}

# A blank SE, min, max, DSA low, DSA high or limit on the time in a state
# means "not given", so text that is not a number there would silently
# switch it off, and text in a time or survival of observed survival, in the
# budget table or in a calibration target would leave its row out (or stop
# the budget impact or the calibration) with only a warning: such text is
# refused, by the app's grids (.pex_grid_bad_number()) and in files, links
# and models given in R (.pex_optional_number(), D134), as is text in a
# subgroup's or a target's weight, where a blank means equal weights, and in
# the bounds of a parameter to calibrate, where a blank means none. Other
# number cells of files, links and models given in R keep the text as a
# missing value, which the checks report as an error; the grids refuse text
# in every number cell (D37).
.pex_optional_numbers <- c("se", "min", "max", "dsa_low", "dsa_high", "max_cycle_in_state",
                           "time", "survival", "year", "current", "new", "patient", "weight",
                           "share", "lower", "upper")

# Column `column` of `section` as numbers, where a blank means "not given":
# text that is neither blank, "NA" nor a number is refused, with its row and
# the row's name (`names`, the section's names as given, when there are as
# many). Only the values that read as missing are looked at.
.pex_optional_number <- function(v, column, section, names) {
  out <- .pex_number(v)
  if (!is.character(v) && !is.factor(v)) return(out)
  miss <- which(is.na(out))
  text <- trimws(as.character(v[miss]))
  bad <- miss[!is.na(text) & nzchar(text) & text != "NA"]
  if (length(bad) == 0L) return(out)
  k <- bad[1L]
  name <- if (length(names) == length(v)) .pex_text(names[k]) else ""
  stop("Column '", column, "' of '", section, "', row ", k,
       if (nzchar(name)) paste0(" (", .pex_q(name), ")"), ": ",
       .pex_q(trimws(as.character(v[k]))), " is not a number. Use a point for decimals and no ",
       "thousands separators, for example 1500.5.", call. = FALSE)
}

# A section as a data frame of its columns, each of the type of its default.
# A section given as a list of columns is read as a data frame is, by the
# columns of the section's names: an element NULL is no column, as in
# data.frame(), and the elements of other names, which .pex_warn_unknown()
# names, count no rows. A column of one value is that value in every row,
# where as.data.frame() would repeat any column that fits the rows a whole
# number of times, and count the rows of the columns that are ignored.
.pex_df <- function(x, section) {
  cols <- .pex_cols[[section]]
  if (is.null(x)) x <- list()
  if (!is.list(x)) {
    # A function, environment, formula or symbol is not data.
    if (!is.atomic(x)) {
      stop("'", section, "' must be a table: a data frame or a list of columns.", call. = FALSE)
    }
    x <- as.data.frame(x, stringsAsFactors = FALSE)
  }
  n <- if (is.data.frame(x)) nrow(x)
  from_list <- is.null(n)
  # The columns in a plain list, which [[ reads faster than a data frame.
  x <- unclass(x)
  if (from_list) {
    x <- x[!vapply(x, is.null, TRUE)]
    nms <- names(x)
    if (length(x) > 0L && (is.null(nms) || anyNA(nms) || !all(nzchar(nms)))) {
      stop("'", section, "' given as a list must name its columns.", call. = FALSE)
    }
  }
  given <- names(x)[names(x) %in% names(cols)]
  twice <- given[duplicated(given)]
  if (length(twice) > 0L) {
    stop("'", section, "' has more than one column named '", twice[1L], "'.", call. = FALSE)
  }
  for (nm in given) {
    if (!.pex_is_column(x[[nm]])) {
      stop("Column '", nm, "' of '", section, "' must hold one value per row.", call. = FALSE)
    }
  }
  if (from_list) n <- .pex_list_rows(x[given], section)
  # A subgroup's weight that is not a number is marked for the checks
  # (.pex_norm_subgroups()) rather than refused.
  optional <- if (section != "subgroups") intersect(names(cols), .pex_optional_numbers)
  names_given <- if ("name" %in% given) x[["name"]]
  out <- lapply(names(cols), function(nm) {
    default <- cols[[nm]]
    v <- if (nm %in% given) x[[nm]] else rep(default, n)
    if (from_list && length(v) == 1L) v <- rep(v, n)
    v <- if (is.character(default)) .pex_text(v)
         else if (is.logical(default)) .pex_flag(v)
         else if (nm %in% optional) .pex_optional_number(v, nm, section, names_given)
         else .pex_number(v)
    # A guard: a data frame built by hand can hold a column of another length.
    if (length(v) != n) {
      stop("Column '", nm, "' of '", section, "' must hold one value per row.", call. = FALSE)
    }
    v
  })
  names(out) <- names(cols)
  list2DF(out)
}

# The number of rows of a section given as a list of its columns `x`: the
# most values a column has. Every other column has as many, or one.
.pex_list_rows <- function(x, section) {
  if (length(x) == 0L) return(0L)
  lens <- lengths(x)
  n <- max(lens)
  bad <- which(lens != n & lens != 1L)
  if (length(bad) > 0L) {
    stop("Columns '", names(x)[which.max(lens)], "' and '", names(x)[bad[1L]], "' of '",
         section, "' have ", n, " and ", lens[bad[1L]], " values: give each column one value ",
         "per row, or one value for all rows.", call. = FALSE)
  }
  n
}

# Rows `i` (logical or integer) of a data frame, numbered from 1; much faster
# than df[i, , drop = FALSE] for the small sections of a model.
.pex_rows <- function(df, i) list2DF(lapply(df, \(col) col[i]))

.pex_named_df <- function(x, section) {
  # Text in a vector, or in a matrix of one column, holds names; a matrix of
  # more columns is read by its columns, as a data frame is.
  if ((is.character(x) || is.factor(x)) && .pex_is_column(x)) {
    x <- data.frame(name = as.character(x), stringsAsFactors = FALSE)
  }
  .pex_df(x, section)
}

# Outcomes counted in their own units (D255): rows without a name or a
# description dropped, a blank unit per cycle and a blank direction "fewer".
.pex_norm_natural_outcomes <- function(x) {
  out <- .pex_named_df(x, "natural_outcomes")
  out <- .pex_rows(out, nzchar(out$name) | nzchar(out$description))
  out$unit <- tolower(out$unit)
  out$unit[!nzchar(out$unit)] <- "cycle"
  out$better <- tolower(out$better)
  out$better[!nzchar(out$better)] <- "fewer"
  out
}

# The first state takes the whole cohort when the shares are not given, as
# when the states are given by their names.
.pex_norm_states <- function(x) {
  had_initial <- if (is.list(x)) !is.null(x[["initial"]])
                 else is.matrix(x) && ncol(x) > 1L && "initial" %in% colnames(x)
  out <- .pex_named_df(x, "states")
  if (!had_initial && nrow(out) > 0L) {
    out$initial <- c(1, rep(0, nrow(out) - 1L))
  }
  out
}

.pex_norm_parameters <- function(x) {
  out <- .pex_df(x, "parameters")
  out$dist <- tolower(out$dist)
  out$dist[out$dist == ""] <- "fixed"
  out
}

# The names of the columns of a table given in a list: a data frame, a list
# or a matrix; NULL for anything else, such as a vector.
.pex_table_cols <- function(t) if (is.matrix(t)) colnames(t) else if (is.list(t)) names(t)

# Whether `v` can be a column, as data frames take one: atomic values in a
# vector, in one dimension (as tapply() gives) or in a matrix of one column;
# not a list, a data frame or a matrix of more columns.
.pex_is_column <- function(v) {
  d <- dim(v)
  !is.null(v) && is.atomic(v) && (length(d) <= 1L || (length(d) == 2L && d[2L] == 1L))
}

# Whether `x`, tables given in a list, is the long form given as a list of
# columns, as every section can be: its element `name`, `x` or `y` is a
# column, where a list of tables would hold tables of those names (data
# frames, lists or matrices of columns).
.pex_tables_as_columns <- function(x) {
  any(vapply(c("name", "x", "y"), \(nm) .pex_is_column(x[[nm]]), TRUE))
}

# Tables given as a named list become the long form. Each table is read by
# its columns' exact names: R's `$` would take a column `xx` for `x`.
.pex_norm_tables <- function(x) {
  if (is.list(x) && !is.data.frame(x) && length(x) > 0L && !.pex_tables_as_columns(x)) {
    nms <- names(x)
    if (is.null(nms) || any(is.na(nms) | nms == "")) {
      stop("pex_model(): 'tables' given as a list must be named.", call. = FALSE)
    }
    dup <- unique(nms[duplicated(nms)])
    if (length(dup) > 0L) {
      stop("pex_model(): 'tables' given as a list has more than one table named ",
           .pex_and(.pex_q(dup)), ".", call. = FALSE)
    }
    x <- do.call(rbind, lapply(nms, function(nm) {
      t <- x[[nm]]
      where <- paste0("pex_model(): table ", .pex_q(nm), " of 'tables'")
      cols <- .pex_table_cols(t)
      if (!all(c("x", "y") %in% cols)) {
        stop(where, " must be a data frame with columns 'x' and 'y'",
             if (length(cols) > 0L) paste0("; it has columns ", .pex_and(.pex_q(cols))), ".",
             call. = FALSE)
      }
      twice <- intersect(c("x", "y"), cols[duplicated(cols)])
      if (length(twice) > 0L) {
        stop(where, " has more than one column named ", .pex_q(twice[1L]), ".", call. = FALSE)
      }
      xy <- if (is.matrix(t)) list(x = t[, "x"], y = t[, "y"]) else list(x = t[["x"]], y = t[["y"]])
      bad <- names(xy)[!vapply(xy, .pex_is_column, TRUE)]
      if (length(bad) > 0L) {
        stop("pex_model(): column ", .pex_q(bad[1L]), " of table ", .pex_q(nm),
             " of 'tables' must hold one value per row.", call. = FALSE)
      }
      xy <- lapply(xy, as.vector)
      if (length(xy$x) != length(xy$y)) {
        stop(where, " has ", length(xy$x), " values of 'x' and ", length(xy$y), " of 'y'.",
             call. = FALSE)
      }
      if (length(xy$x) == 0L) stop(where, " has no rows.", call. = FALSE)
      # A second key (item 195).
      by <- if ("by" %in% cols) as.vector(if (is.matrix(t)) t[, "by"] else t[["by"]]) else NA_real_
      data.frame(name = nm, x = xy$x, y = xy$y, by = by, stringsAsFactors = FALSE)
    }))
  }
  .pex_df(x, "tables")
}

# Numbers given in R are kept as text that reads back exactly; empty rows are
# dropped.
.pex_norm_scenarios <- function(x) {
  if (is.list(x) && is.numeric(x[["value"]])) {
    v <- .pex_num_text(x[["value"]])
    v[is.na(x[["value"]])] <- ""
    x[["value"]] <- v
  }
  out <- .pex_df(x, "scenarios")
  .pex_rows(out, nzchar(out$scenario) | nzchar(out$input) | nzchar(out$value))
}

.pex_norm_subgroups <- function(x) {
  out <- .pex_df(x, "subgroups")
  # A weight given as text that is not a number (such as "25%") becomes NaN,
  # which the checks report, rather than a blank weight (equal weights).
  w <- if (is.list(x)) x[["weight"]]
       else if (is.matrix(x) && "weight" %in% colnames(x)) x[, "weight"]
  if (length(w) == 1L) w <- rep(w, nrow(out))
  if ((is.character(w) || is.factor(w)) && length(w) == nrow(out)) {
    w <- trimws(as.character(w))
    out$weight[is.na(out$weight) & !is.na(w) & nzchar(w) & toupper(w) != "NA"] <- NaN
  }
  .pex_rows(out, nzchar(out$name) | nzchar(out$description) | !is.na(out$weight) |
              is.nan(out$weight))
}

# Weights left blank (NA); NaN marks a weight that is not a number.
.pex_blank_weight <- function(w) is.na(w) & !is.nan(w)

# Values are kept as text, as a scenario's.
.pex_norm_subgroup_values <- function(x) {
  if (is.list(x) && is.numeric(x[["value"]])) {
    v <- .pex_num_text(x[["value"]])
    v[is.na(x[["value"]])] <- ""
    x[["value"]] <- v
  }
  out <- .pex_df(x, "subgroup_values")
  .pex_rows(out, nzchar(out$subgroup) | nzchar(out$input) | nzchar(out$value))
}

.pex_norm_correlations <- function(x) {
  out <- .pex_df(x, "correlations")
  out <- .pex_rows(out, nzchar(out$parameter_1) | nzchar(out$parameter_2) |
                     !is.na(out$correlation))
  # A blank kind is a correlation between normal scores (D208).
  out$kind <- tolower(out$kind)
  out$kind[!nzchar(out$kind)] <- "normal"
  out
}

# Blank rows are dropped; a blank curve is overall survival.
.pex_norm_observed <- function(x) {
  out <- .pex_df(x, "observed")
  out <- .pex_rows(out, nzchar(out$strategy) | nzchar(out$curve) | !is.na(out$time) |
                     !is.na(out$survival))
  out$curve[!nzchar(out$curve)] <- .pex_os_curve
  out
}

.pex_norm_samples <- function(x) {
  out <- .pex_df(x, "samples")
  # A set can have a million rows: a blank row has no set, so the other
  # columns are looked at only when a row has none.
  if (all(nzchar(out$set))) return(out)
  .pex_rows(out, nzchar(out$set) | !is.na(out$sample) | nzchar(out$parameter) |
              !is.na(out$value))
}

.pex_norm_dirichlet <- function(x) {
  out <- .pex_df(x, "dirichlet")
  .pex_rows(out, nzchar(out$group) | nzchar(out$parameter) | !is.na(out$count))
}

.pex_norm_parameter_groups <- function(x) {
  out <- .pex_df(x, "parameter_groups")
  .pex_rows(out, nzchar(out$group) | nzchar(out$parameter))
}

.pex_norm_constraints <- function(x) {
  out <- .pex_df(x, "constraints")
  .pex_rows(out, nzchar(out$lower) | nzchar(out$upper))
}

.pex_norm_expected <- function(x) {
  out <- .pex_df(x, "expected")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$outcome) | !is.na(out$value))
}

.pex_norm_budget <- function(x) {
  out <- .pex_df(x, "budget")
  .pex_rows(out, !is.na(out$year) | nzchar(out$strategy) | !is.na(out$current) |
              !is.na(out$new))
}

# Changes at set times (item 258): rows without an input dropped, the input
# and the formula trimmed.
.pex_norm_timed_changes <- function(x) {
  out <- .pex_df(x, "timed_changes")
  out$input <- trimws(out$input)
  out$value <- trimws(out$value)
  .pex_rows(out, nzchar(out$input) | nzchar(out$value) | !is.na(out$time))
}

# Reviewers' notes (D325): rows without a note dropped; a status that is not
# "resolved" is open.
.pex_norm_sealed <- function(x) {
  out <- .pex_df(x, "sealed")
  .pex_rows(out, nzchar(trimws(out$section)))
}

.pex_norm_present <- function(x) {
  out <- .pex_df(x, "present")
  out$kind <- tolower(trimws(out$kind))
  .pex_rows(out, nzchar(out$kind) | nzchar(trimws(out$name)) | nzchar(trimws(out$label)))
}

.pex_norm_dossier <- function(x) {
  out <- .pex_df(x, "dossier")
  out$part <- tolower(trimws(out$part))
  .pex_rows(out, nzchar(out$part) | nzchar(trimws(out$name)) | nzchar(trimws(out$text)))
}

.pex_norm_front <- function(x) {
  out <- .pex_df(x, "front")
  out$node <- trimws(out$node)
  .pex_rows(out, nzchar(out$node))
}

.pex_norm_cell_links <- function(x) {
  out <- .pex_df(x, "cell_links")
  out$parameter <- trimws(out$parameter)
  out$field <- tolower(trimws(out$field))
  out$field[!nzchar(out$field)] <- "value"
  .pex_rows(out, nzchar(out$parameter) | nzchar(trimws(out$cell)))
}

.pex_norm_review_notes <- function(x) {
  out <- .pex_df(x, "review_notes")
  out <- .pex_rows(out, nzchar(trimws(out$note)))
  out$status <- ifelse(tolower(trimws(out$status)) == "resolved", "resolved", "open")
  out
}

.pex_norm_functions <- function(x) {
  out <- .pex_df(x, "functions")
  .pex_rows(out, nzchar(trimws(out$name)) | nzchar(trimws(out$expression)))
}

# The model's functions (item 99) that can be read, by name: their argument
# names and parsed formula. Rows with mistakes are left out; the checks
# report them (.pex_check_functions()).
.pex_function_defs <- function(model) {
  f <- model$functions
  if (is.null(f) || nrow(f) == 0L) return(list())
  defs <- list()
  for (k in seq_len(nrow(f))) {
    args <- .pex_function_args(f$arguments[k])
    body <- tryCatch(.pex_parse(f$expression[k], "Function"), error = function(e) NULL)
    if (!is.null(args) && !is.null(body) && grepl("^[A-Za-z][A-Za-z0-9_.]*$", f$name[k])) {
      defs[[f$name[k]]] <- list(args = args, body = body)
    }
  }
  defs
}

# A function's argument names from text such as "p, hr", or NULL when one is
# not a name or a name repeats.
.pex_function_args <- function(text) {
  args <- trimws(strsplit(text, ",", fixed = TRUE)[[1L]])
  args <- args[nzchar(args)]
  if (!all(grepl("^[A-Za-z][A-Za-z0-9_.]*$", args)) || anyDuplicated(args)) return(NULL)
  args
}

# A formula with each call to one of the model's functions (`defs`, from
# .pex_function_defs()) replaced by the function's formula, its arguments
# replaced by the call's, each in brackets; the arguments first, then the
# formula put in, so that a function can use another. A function that calls
# itself, directly or through others, is refused.
.pex_expand_functions <- function(e, defs, where, depth = 0L) {
  if (length(defs) == 0L || !is.call(e)) return(e)
  if (depth > 25L) {
    stop(where, ": a function calls itself, directly or through other functions.",
         call. = FALSE)
  }
  for (i in seq_along(e)[-1L]) {
    if (!is.null(e[[i]])) e[[i]] <- .pex_expand_functions(e[[i]], defs, where, depth)
  }
  fname <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
  def <- defs[[fname]]
  if (is.null(def)) return(e)
  given <- as.list(e)[-1L]
  if (length(given) != length(def$args) || any(nzchar(names(given) %||% ""))) {
    stop(where, ": ", fname, "() takes ", length(def$args), " argument",
         if (length(def$args) != 1L) "s", " (", paste(def$args, collapse = ", "),
         "), given in that order without names.", call. = FALSE)
  }
  # The size once written out, known before it is: a few levels of functions
  # that repeat their arguments could make millions of parts and stop the app
  # (D417). Names are counted, each argument once for each of its uses.
  size <- length(all.names(def$body)) +
    sum(vapply(seq_along(given), function(k) {
      sum(all.names(def$body) == def$args[k]) * (length(all.names(given[[k]])) + 1)
    }, 1))
  if (size > .pex_max_expanded) {
    stop(where, ": written out with the model's functions, the formula would have more than ",
         format(.pex_max_expanded, big.mark = ","), " parts; call the functions fewer times ",
         "within one another.", call. = FALSE)
  }
  wrapped <- lapply(given, \(a) call("(", a))
  body <- do.call(substitute, list(def$body, stats::setNames(wrapped, def$args)))
  .pex_expand_functions(body, defs, where, depth + 1L)
}

# The most names a formula may have once its model's functions are written
# out (D417).
.pex_max_expanded <- 20000

# The checks of the model's functions (item 99): names that are new and
# valid, arguments that are names, and formulas that read when given their
# own arguments, in a model whose formulas can use them.
.pex_check_functions <- function(log, model) {
  f <- model$functions
  if (is.null(f) || nrow(f) == 0L) return(invisible())
  if (model$type == "des") {
    log$add("error", "Functions", paste(f$name, collapse = ", "),
            "Functions are for the formulas of Markov, partitioned survival and decision ",
            "tree models; a simulation's formulas cannot use them.")
    return(invisible())
  }
  builtin <- c(.pex_operators, .pex_math_funs, .pex_special_funs, .pex_stats_funs,
               .pex_he_funs)
  taken <- c(model$parameters$name, model$calculations$name, unique(model$tables$name))
  .pex_check_identifiers(log, "Functions", "Function", f$name)
  defs <- .pex_function_defs(model)
  tree <- model$type == "decision_tree"
  for (k in seq_len(nrow(f))) {
    nm <- f$name[k]
    item <- if (nzchar(nm)) nm else paste("row", k)
    if (!nzchar(nm)) {
      log$add("error", "Functions", item, "Give the function's name.")
      next
    }
    if (nm %in% c(builtin, taken) || sum(f$name == nm) > 1L) {
      log$add("error", "Functions", item, "The name ", .pex_q(nm), " is taken by ",
              if (nm %in% builtin) "a built-in function" else if (nm %in% taken)
                "a parameter, calculation or table" else "another function",
              "; choose another.")
      next
    }
    args <- .pex_function_args(f$arguments[k])
    if (is.null(args) || length(args) == 0L) {
      log$add("error", "Functions", item, "Give the arguments' names, separated by commas, ",
              "such as \"p, hr\".")
      next
    }
    where <- paste0("Function ", .pex_q(nm))
    probe <- as.call(c(as.name(nm), lapply(args, as.name)))
    msg <- tryCatch({
      e <- .pex_expand_functions(probe, defs, where)
      .pex_check_ast(e, c(args, taken, if (!tree) .pex_time_vars), unique(model$tables$name),
                     where)
      NULL
    }, error = conditionMessage)
    if (!is.null(msg)) log$add("error", "Functions", item, msg)
  }
}

.pex_norm_price_changes <- function(x) {
  out <- .pex_df(x, "price_changes")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$category) | !is.na(out$year) |
              !is.na(out$multiplier))
}

.pex_norm_budget_scenarios <- function(x) {
  out <- .pex_df(x, "budget_scenarios")
  .pex_rows(out, nzchar(out$scenario) | !is.na(out$year) | nzchar(out$strategy) |
              !is.na(out$current) | !is.na(out$new))
}

.pex_norm_budget_prevalent <- function(x) {
  out <- .pex_df(x, "budget_prevalent")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$state) | !is.na(out$current) |
              !is.na(out$new))
}

# Blank rows are dropped; a blank weight counts as 1 where the targets are
# used (D101).
.pex_norm_calibration_targets <- function(x) {
  out <- .pex_df(x, "calibration_targets")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$state) | !is.na(out$time) |
              !is.na(out$share) | !is.na(out$weight))
}

.pex_norm_calibration_parameters <- function(x) {
  out <- .pex_df(x, "calibration_parameters")
  .pex_rows(out, nzchar(out$parameter) | !is.na(out$lower) | !is.na(out$upper) |
              nzchar(trimws(out$start)))
}

.pex_norm_patient_data <- function(x) {
  out <- .pex_df(x, "patient_data")
  .pex_rows(out, !is.na(out$patient) | nzchar(out$variable) | !is.na(out$value))
}

# Rows with an empty strategy apply to every strategy without its own row.
.pex_expand <- function(x, section, keys, strategies, order_keys) {
  df <- .pex_df(x, section)
  df <- .pex_rows(df, nzchar(df$expression))
  is_generic <- !nzchar(df$strategy)
  if (any(is_generic)) {
    explicit <- .pex_rows(df, !is_generic)
    generic <- .pex_rows(df, is_generic)
    explicit_key <- do.call(paste, c(explicit[c("strategy", keys)], sep = "\r"))
    copies <- lapply(strategies, function(s) {
      g <- generic
      g$strategy <- rep(s, nrow(g))
      g_key <- do.call(paste, c(g[c("strategy", keys)], sep = "\r"))
      .pex_rows(g, !g_key %in% explicit_key)
    })
    df <- do.call(rbind, c(list(explicit), copies))
  }
  ord_args <- c(list(match(df$strategy, strategies)),
                lapply(names(order_keys), function(k) match(df[[k]], order_keys[[k]])),
                list(seq_len(nrow(df))))
  .pex_rows(df, do.call(order, c(ord_args, list(na.last = TRUE))))
}

.pex_as_model <- function(x) {
  if (!is.list(x)) stop("A PExEasy model must be a list.", call. = FALSE)
  version <- if (is.null(x[["spec_version"]])) .pex_spec_version else x[["spec_version"]]
  if (!is.numeric(version) || length(version) != 1L || is.na(version)) {
    stop("The model's 'spec_version' must be one number, the version of PExEasy's model ",
         "format (", .pex_spec_version, ").", call. = FALSE)
  }
  if (version > .pex_spec_version) {
    stop("This model was saved with a newer PExEasy format (spec_version ",
         format(version), "); update PExEasy to open it.", call. = FALSE)
  }
  type <- if (is.null(x[["type"]])) "markov" else x[["type"]]
  if (!(is.character(type) && length(type) == 1L && type %in% .pex_choices$type)) {
    stop(if (is.character(type)) paste0("Model type '", paste(type, collapse = "', '"),
                                        "' is not supported; use ")
         else "The model's type must be written as text: use ",
         "'markov' (Markov cohort), 'psm' (partitioned survival), 'des' (patient-level ",
         "simulation) or 'decision_tree' (decision tree).", call. = FALSE)
  }
  # The name and description: the first value of a vector, as text; none, or
  # an empty list (JSON's []), is a blank. An environment, which has no
  # length, is not text.
  label <- function(v, what) {
    if (is.null(v) || (length(v) == 0L && (is.atomic(v) || is.list(v)))) return("")
    if (!is.atomic(v)) stop("The model's ", what, " must be text.", call. = FALSE)
    .pex_text(v)[1L]
  }
  # The settings are given to pex_settings() and pex_analysis_settings() as
  # values (quote = TRUE: a symbol is not evaluated), and their messages name
  # the model's settings, which a file, a link or the app's user did not give
  # to these functions.
  settings_of <- function(given, fn, what) {
    if (is.null(given)) given <- list()
    if (!is.list(given)) {
      stop("The model's ", what, " must be a list, such as one made by ", fn, "().",
           call. = FALSE)
    }
    f <- match.fun(fn)
    defaults <- f()
    given <- utils::modifyList(defaults, given[intersect(names(given), names(defaults))])
    tryCatch(do.call(f, given, quote = TRUE), error = function(e) {
      stop(sub(paste0("^", fn, "\\(\\): "), paste0("The model's ", what, ": "),
               conditionMessage(e)), call. = FALSE)
    })
  }
  settings <- settings_of(x[["settings"]], "pex_settings", "settings")
  analysis_settings <- settings_of(x[["analysis_settings"]], "pex_analysis_settings",
                                   "analysis settings")

  states <- .pex_norm_states(x[["states"]])
  strategies <- .pex_named_df(x[["strategies"]], "strategies")
  cats <- if (is.null(x[["cost_categories"]])) "cost" else x[["cost_categories"]]
  cost_categories <- .pex_named_df(cats, "cost_categories")
  # A blank unit is per cycle, as in the files written before units (D178).
  cost_categories$unit <- tolower(cost_categories$unit)
  cost_categories$unit[!nzchar(cost_categories$unit)] <- "cycle"
  # A blank perspective is the payer's, as in files written before (D278).
  cost_categories$perspective <- tolower(cost_categories$perspective)
  cost_categories$perspective[!nzchar(cost_categories$perspective)] <- "payer"
  natural_outcomes <- .pex_norm_natural_outcomes(x[["natural_outcomes"]])
  value_order <- c("utility", "qaly", cost_categories$name, natural_outcomes$name)
  nodes <- .pex_norm_nodes(x[["nodes"]])
  parameters <- .pex_norm_parameters(x[["parameters"]])
  if (type %in% c("markov", "psm")) {
    for (k in intersect(.pex_discount_names, parameters$name)) {
      parameters$value[parameters$name == k] <- settings[[k]]
    }
  }

  model <- list(
    spec_version = .pex_spec_version,
    type = type,
    name = label(x[["name"]], "name"),
    description = label(x[["description"]], "description"),
    settings = settings,
    analysis_settings = analysis_settings,
    states = states,
    strategies = strategies,
    cost_categories = cost_categories,
    natural_outcomes = natural_outcomes,
    parameters = parameters,
    correlations = .pex_norm_correlations(x[["correlations"]]),
    samples = .pex_norm_samples(x[["samples"]]),
    dirichlet = .pex_norm_dirichlet(x[["dirichlet"]]),
    calculations = .pex_df(x[["calculations"]], "calculations"),
    functions = .pex_norm_functions(x[["functions"]]),
    tables = .pex_norm_tables(x[["tables"]]),
    transitions = .pex_expand(x[["transitions"]], "transitions", c("from", "to"),
                              strategies$name,
                              list(from = states$name, to = states$name)),
    curves = .pex_expand(x[["curves"]], "curves", "state", strategies$name,
                         list(state = states$name)),
    initial_shares = .pex_expand(x[["initial_shares"]], "initial_shares", "state",
                                 strategies$name, list(state = states$name)),
    state_values = .pex_expand(x[["state_values"]], "state_values",
                               c("state", "value"), strategies$name,
                               list(state = states$name, value = value_order)),
    entry_values = .pex_expand(x[["entry_values"]], "entry_values",
                               c("state", "value"), strategies$name,
                               list(state = states$name, value = value_order)),
    start_values = .pex_expand(x[["start_values"]], "start_values",
                               c("state", "value"), strategies$name,
                               list(state = states$name, value = value_order)),
    scenarios = .pex_norm_scenarios(x[["scenarios"]]),
    subgroups = .pex_norm_subgroups(x[["subgroups"]]),
    subgroup_values = .pex_norm_subgroup_values(x[["subgroup_values"]]),
    observed = .pex_norm_observed(x[["observed"]]),
    parameter_groups = .pex_norm_parameter_groups(x[["parameter_groups"]]),
    constraints = .pex_norm_constraints(x[["constraints"]]),
    expected = .pex_norm_expected(x[["expected"]]),
    budget = .pex_norm_budget(x[["budget"]]),
    price_changes = .pex_norm_price_changes(x[["price_changes"]]),
    review_notes = .pex_norm_review_notes(x[["review_notes"]]),
    present = .pex_norm_present(x[["present"]]),
    dossier = .pex_norm_dossier(x[["dossier"]]),
    front = .pex_norm_front(x[["front"]]),
    cell_links = .pex_norm_cell_links(x[["cell_links"]]),
    sealed = .pex_norm_sealed(x[["sealed"]]),
    budget_scenarios = .pex_norm_budget_scenarios(x[["budget_scenarios"]]),
    budget_prevalent = .pex_norm_budget_prevalent(x[["budget_prevalent"]]),
    calibration_targets = .pex_norm_calibration_targets(x[["calibration_targets"]]),
    calibration_parameters = .pex_norm_calibration_parameters(x[["calibration_parameters"]]),
    items = .pex_norm_items(x[["items"]]),
    events = .pex_norm_events(x[["events"]]),
    timed_changes = .pex_norm_timed_changes(x[["timed_changes"]]),
    resources = .pex_norm_resources(x[["resources"]]),
    reactions = .pex_norm_reactions(x[["reactions"]]),
    outcomes = .pex_norm_outcomes(x[["outcomes"]]),
    patient_data = .pex_norm_patient_data(x[["patient_data"]]),
    nodes = nodes,
    node_values = .pex_expand(x[["node_values"]], "node_values", c("node", "value"),
                              strategies$name,
                              list(node = nodes$name,
                                   value = .pex_tree_value_names(cost_categories$name,
                                                                 natural_outcomes$name)))
  )
  structure(model, class = "pex_model")
}
