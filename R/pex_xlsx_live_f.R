# Live Excel models (D384) -------------------------------------------------------------
#
# pex_write_xlsx(live = TRUE) adds sheets whose cells are Excel formulas that
# compute the model as PExEasy's engine does (R/pex_xlsx_sheets_f.R). This file
# holds their cells, their names and the translation of PExEasy's formulas into
# Excel's. Each formula cell also holds PExEasy's own value, computed in R, so
# that the file shows the numbers before Excel recalculates and every cell can
# be checked against what Excel or LibreOffice computes.

# Cells -----------------------------------------------------------------------------------

# A live sheet: an environment that collects cells (row, column, a number or
# text as the value, Excel's formula without "=", a style) and the columns'
# widths. A later cell at the same place replaces an earlier one.
.pex_xl_sheet <- function(name) {
  sh <- new.env(parent = emptyenv())
  sh$name <- name
  sh$parts <- list()
  sh$widths <- numeric()
  sh
}

.pex_xl_put <- function(sh, row, col, num = NA_real_, txt = NA_character_,
                        formula = NA_character_, style = 0L) {
  n <- max(length(row), length(col), length(num), length(txt), length(formula),
           length(style))
  if (min(length(row), length(col)) == 0L) return(invisible(sh))
  sh$parts[[length(sh$parts) + 1L]] <- list(
    row = rep_len(as.integer(row), n), col = rep_len(as.integer(col), n),
    num = rep_len(as.double(num), n), txt = rep_len(as.character(txt), n),
    formula = rep_len(as.character(formula), n), style = rep_len(as.integer(style), n))
  invisible(sh)
}

# Styles: 0 plain, 1 bold, 2 an input to edit (yellow), 3 a note (grey
# italics), 4 a result (bold on pale blue), 5 a title (bold, larger), 6 a check
# that needs attention (bold red text), 7 a probability or share (6
# decimals), 8 money (thousands separated, 2 decimals), 9 QALYs, life years
# and other values (4 decimals), 10 and 11 results as money and as values, 12
# a header (bold, wrapped). The formats show fewer digits than the cells hold.
.pex_xl_style <- c(plain = 0L, bold = 1L, input = 2L, note = 3L, result = 4L, title = 5L,
                   warn = 6L, prob = 7L, money = 8L, value = 9L, result_money = 10L,
                   result_value = 11L, header = 12L)

.pex_xl_styles_xml <- function() {
  ns <- "http://schemas.openxmlformats.org/"
  paste0(
    .pex_xml_head, "<styleSheet xmlns=\"", ns, "spreadsheetml/2006/main\">",
    "<numFmts count=\"2\"><numFmt numFmtId=\"164\" formatCode=\"0.000000\"/>",
    "<numFmt numFmtId=\"165\" formatCode=\"0.0000\"/></numFmts>",
    "<fonts count=\"5\"><font><sz val=\"11\"/><name val=\"Calibri\"/></font>",
    "<font><b/><sz val=\"11\"/><name val=\"Calibri\"/></font>",
    "<font><i/><sz val=\"11\"/><color rgb=\"FF595959\"/><name val=\"Calibri\"/></font>",
    "<font><b/><sz val=\"14\"/><name val=\"Calibri\"/></font>",
    "<font><b/><sz val=\"11\"/><color rgb=\"FFC00000\"/><name val=\"Calibri\"/></font></fonts>",
    "<fills count=\"4\"><fill><patternFill patternType=\"none\"/></fill>",
    "<fill><patternFill patternType=\"gray125\"/></fill>",
    "<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FFFFF2CC\"/>",
    "<bgColor indexed=\"64\"/></patternFill></fill>",
    "<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FFDDEBF7\"/>",
    "<bgColor indexed=\"64\"/></patternFill></fill></fills>",
    "<borders count=\"1\"><border><left/><right/><top/><bottom/><diagonal/></border></borders>",
    "<cellStyleXfs count=\"1\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\"/>",
    "</cellStyleXfs><cellXfs count=\"13\">",
    "<xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/>",
    "<xf numFmtId=\"0\" fontId=\"1\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>",
    "<xf numFmtId=\"0\" fontId=\"0\" fillId=\"2\" borderId=\"0\" xfId=\"0\" applyFill=\"1\"/>",
    "<xf numFmtId=\"0\" fontId=\"2\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>",
    "<xf numFmtId=\"0\" fontId=\"1\" fillId=\"3\" borderId=\"0\" xfId=\"0\" applyFont=\"1\" ",
    "applyFill=\"1\"/>",
    "<xf numFmtId=\"0\" fontId=\"3\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>",
    "<xf numFmtId=\"0\" fontId=\"4\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>",
    "<xf numFmtId=\"164\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\" ",
    "applyNumberFormat=\"1\"/>",
    "<xf numFmtId=\"4\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\" ",
    "applyNumberFormat=\"1\"/>",
    "<xf numFmtId=\"165\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\" ",
    "applyNumberFormat=\"1\"/>",
    "<xf numFmtId=\"4\" fontId=\"1\" fillId=\"3\" borderId=\"0\" xfId=\"0\" applyNumberFormat=\"1\" ",
    "applyFont=\"1\" applyFill=\"1\"/>",
    "<xf numFmtId=\"165\" fontId=\"1\" fillId=\"3\" borderId=\"0\" xfId=\"0\" ",
    "applyNumberFormat=\"1\" applyFont=\"1\" applyFill=\"1\"/>",
    "<xf numFmtId=\"0\" fontId=\"1\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\" ",
    "applyAlignment=\"1\"><alignment wrapText=\"1\" vertical=\"top\"/></xf>",
    "</cellXfs><cellStyles count=\"1\"><cellStyle name=\"Normal\" xfId=\"0\" builtinId=\"0\"/>",
    "</cellStyles></styleSheet>")
}

# Excel 2010's functions whose names have a dot are written with the prefix
# _xlfn. in the file, as Excel writes them.
.pex_xl_new_functions <- c(
  "NORM.DIST", "NORM.S.DIST", "NORM.INV", "NORM.S.INV", "LOGNORM.DIST", "LOGNORM.INV",
  "GAMMA.DIST", "GAMMA.INV", "BETA.DIST", "BETA.INV", "WEIBULL.DIST", "BINOM.DIST",
  "BINOM.INV", "POISSON.DIST")

.pex_xl_file_formula <- function(f) {
  alts <- paste(gsub(".", "\\.", .pex_xl_new_functions, fixed = TRUE), collapse = "|")
  gsub(paste0("(?<![A-Za-z0-9_.])(", alts, ")\\("), "_xlfn.\\1(", f, perl = TRUE)
}

# The XML of a live sheet, as a list of raw vectors.
.pex_xl_sheet_xml <- function(sh) {
  get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
  row <- get("row")
  col <- get("col")
  keep <- !duplicated(row * 20000 + col, fromLast = TRUE)
  o <- which(keep)[order(row[keep], col[keep])]
  row <- row[o]
  col <- col[o]
  num <- get("num")[o]
  txt <- get("txt")[o]
  formula <- get("formula")[o]
  style <- get("style")[o]
  ref <- paste0(.pex_xlsx_columns(col), row)
  s <- ifelse(style > 0L, paste0(" s=\"", style, "\""), "")
  has_f <- !is.na(formula)
  has_t <- !is.na(txt)
  has_n <- !has_t & is.finite(num)
  f <- character(length(o))
  f[has_f] <- paste0("<f>", .pex_docx_text(.pex_xl_file_formula(formula[has_f])), "</f>")
  # A data table (sh$tables): its first cell holds the table's formula, which
  # names its range and its input cell (a two-way table, stage 9b: the cell of
  # the values along its top, r1, and of those down its side, r2); the other
  # cells hold values.
  for (tb in sh$tables) {
    k <- which(row == tb$row & col == tb$col)
    f[k] <- if (is.null(tb$r2)) {
      paste0("<f t=\"dataTable\" ref=\"", tb$ref, "\" dt2D=\"0\" dtr=\"0\" r1=\"", tb$r1, "\"/>")
    } else {
      paste0("<f t=\"dataTable\" ref=\"", tb$ref, "\" dt2D=\"1\" dtr=\"1\" r1=\"", tb$r1,
             "\" r2=\"", tb$r2, "\"/>")
    }
    has_f[k] <- TRUE
  }
  text <- character(length(o))
  text[has_t] <- .pex_xlsx_text(txt[has_t])
  value <- character(length(o))
  value[has_n] <- sprintf("%.17g", num[has_n])
  open <- paste0("<c r=\"", ref, "\"", s)
  cell <- ifelse(style > 0L, paste0(open, "/>"), "")
  k <- has_n & !has_f
  cell[k] <- paste0(open[k], "><v>", value[k], "</v></c>")
  k <- has_t & !has_f
  cell[k] <- paste0(open[k], " t=\"inlineStr\"><is><t xml:space=\"preserve\">", text[k],
                    "</t></is></c>")
  k <- has_f & !has_t
  cell[k] <- paste0(open[k], ">", f[k], ifelse(has_n[k], paste0("<v>", value[k], "</v>"), ""),
                    "</c>")
  k <- has_f & has_t
  cell[k] <- paste0(open[k], " t=\"str\">", f[k], "<v>", text[k], "</v></c>")
  rows <- split(cell, factor(row, levels = unique(row)))
  body <- paste0("<row r=\"", names(rows), "\">", vapply(rows, paste, "", collapse = ""),
                 "</row>", collapse = "")
  widths <- sh$widths
  cols <- if (length(widths)) {
    paste0("<cols>", paste0("<col min=\"", seq_along(widths), "\" max=\"", seq_along(widths),
                            "\" width=\"", widths, "\" customWidth=\"1\"/>", collapse = ""),
           "</cols>")
  } else ""
  head <- paste0(
    .pex_xml_head,
    "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" ",
    "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">",
    cols, "<sheetData>")
  list(charToRaw(enc2utf8(head)), charToRaw(enc2utf8(body)),
       charToRaw("</sheetData></worksheet>"))
}

# An Excel reference: "C5", or "$C$5" when `absolute`, after the sheet's name
# when given.
.pex_xl_ref <- function(row, col, sheet = NULL, absolute = FALSE) {
  d <- if (absolute) "$" else ""
  ref <- paste0(d, .pex_xlsx_columns(col), d, row)
  if (is.null(sheet)) ref else paste0(.pex_xl_sheet_name(sheet), "!", ref)
}

# A sheet's name in a formula: in single quotes, its quotes doubled.
.pex_xl_sheet_name <- function(sheet) paste0("'", gsub("'", "''", sheet, fixed = TRUE), "'")

# Names ------------------------------------------------------------------------------------

# Whether `x` can be an Excel name: a letter, _ or \ first, then letters,
# digits, _ and dots; not a cell reference in A1 style (up to XFD1048576) or
# R1C1 style, nor TRUE or FALSE.
.pex_xl_name_ok <- function(x) {
  u <- toupper(x)
  m <- regmatches(u, regexec("^([A-Z]{1,3})([0-9]+)$", u))
  a1 <- vapply(m, function(g) {
    if (length(g) != 3L) return(FALSE)
    ch <- match(strsplit(g[2L], "")[[1L]], LETTERS)
    row <- as.numeric(g[3L])
    sum(ch * 26^(rev(seq_along(ch)) - 1)) <= 16384 && row >= 1 && row <= 1048576
  }, logical(1))
  r1c1 <- grepl("^(R[0-9]*C?[0-9]*|C[0-9]*)$", u)
  grepl("^[[:alpha:]_\\\\][[:alnum:]_.]*$", x) & nchar(x) <= 255L & !a1 & !r1c1 &
    !u %in% c("TRUE", "FALSE")
}

# A function that gives each name its Excel name: the name where Excel takes
# it, otherwise with "_" before it (a name such as c1 reads as a cell), and
# "_" after it as often as it takes to differ, whatever the case, from the
# names given before and from `reserved`.
.pex_xl_namer <- function(reserved = character()) {
  used <- tolower(reserved)
  function(x) {
    out <- if (.pex_xl_name_ok(x)) x else paste0("_", x)
    while (tolower(out) %in% used) out <- paste0(out, "_")
    used <<- c(used, tolower(out))
    out
  }
}

# The names of the workbook that the live sheets give their own cells.
.pex_xl_own_names <- c("cycle_length", "pex_disc_costs", "pex_disc_effects", "pex_threshold",
                       "pex_age0", "pex_u0")

# Numbers in formulas ---------------------------------------------------------------------

# A number as a formula writes it: whole numbers as such, others with the
# fewest significant digits (15 to 17) that read back as the same double.
.pex_xl_num <- function(x) {
  if (!is.finite(x)) stop("A formula's number must be finite.", call. = FALSE)
  if (x == round(x) && abs(x) < 1e15) return(format(x, scientific = FALSE, trim = TRUE))
  for (d in 15:17) {
    out <- sprintf(paste0("%.", d, "g"), x)
    if (as.numeric(out) == x) break
  }
  toupper(out)
}

# Translation of formulas ----------------------------------------------------------------

# What a translation gives: Excel's text and its precedence, to know when it
# needs brackets. Excel reads comparisons last, then + and -, then * and /,
# then ^, then a minus sign before a value: -2^2 is 4 in Excel and -4 in R, and
# Excel reads 2^3^2 as (2^3)^2.
.pex_xl_prec <- c(compare = 1L, add = 3L, mul = 4L, pow = 5L, neg = 6L, atom = 9L)

.pex_xl_piece <- function(text, prec = 9L) list(text = text, prec = prec)

.pex_xl_br <- function(p, below) if (p$prec < below) paste0("(", p$text, ")") else p$text

# The Excel formula of a formula's parsed and expanded expression `e`.
# `ctx$ref(name)` gives the reference of a name, or NULL; `ctx$table(name)` the
# names of a table's ranges.
.pex_xl_formula <- function(e, ctx) .pex_xl_tr(e, ctx)$text

.pex_xl_tr <- function(e, ctx) {
  P <- .pex_xl_prec
  if (is.numeric(e)) {
    if (length(e) != 1L) stop("A formula's number must be one number.", call. = FALSE)
    if (e < 0) return(.pex_xl_piece(paste0("-", .pex_xl_num(-e)), P[["neg"]]))
    return(.pex_xl_piece(.pex_xl_num(e)))
  }
  if (is.logical(e)) return(.pex_xl_piece(if (isTRUE(e)) "TRUE" else "FALSE"))
  if (is.symbol(e)) {
    nm <- as.character(e)
    ref <- ctx$ref(nm)
    if (is.null(ref)) stop("The name '", nm, "' has no cell in the workbook.", call. = FALSE)
    return(.pex_xl_piece(ref))
  }
  if (!is.call(e) || !is.symbol(e[[1L]])) {
    stop("A formula holds something Excel cannot take.", call. = FALSE)
  }
  fn <- as.character(e[[1L]])
  a <- as.list(e)[-1L]
  tr <- function(x) .pex_xl_tr(x, ctx)
  binary <- function(op, prec) {
    l <- tr(a[[1L]])
    r <- tr(a[[2L]])
    .pex_xl_piece(paste0(.pex_xl_br(l, prec), op, .pex_xl_br(r, prec + 1L)), prec)
  }
  switch(fn,
    "(" = return(.pex_xl_piece(paste0("(", tr(a[[1L]])$text, ")"))),
    "+" = return(if (length(a) == 1L) tr(a[[1L]]) else binary("+", P[["add"]])),
    "-" = {
      if (length(a) == 2L) return(binary("-", P[["add"]]))
      return(.pex_xl_piece(paste0("-", .pex_xl_br(tr(a[[1L]]), P[["atom"]])), P[["neg"]]))
    },
    "*" = return(binary("*", P[["mul"]])),
    "/" = return(binary("/", P[["mul"]])),
    # Both sides of ^ in brackets unless they are values or calls: R reads ^
    # from the right and puts it before a minus sign; Excel does neither.
    "^" = return(.pex_xl_piece(paste0(.pex_xl_br(tr(a[[1L]]), P[["atom"]]), "^",
                                      .pex_xl_br(tr(a[[2L]]), P[["atom"]])), P[["pow"]])),
    "%%" = return(.pex_xl_fun("MOD", tr(a[[1L]]), tr(a[[2L]]))),
    "%/%" = return(.pex_xl_tpl("INT({1}/{2})", tr(a[[1L]]), tr(a[[2L]]))),
    "==" = return(binary("=", P[["compare"]])),
    "!=" = return(binary("<>", P[["compare"]])),
    "<" = return(binary("<", P[["compare"]])),
    ">" = return(binary(">", P[["compare"]])),
    "<=" = return(binary("<=", P[["compare"]])),
    ">=" = return(binary(">=", P[["compare"]])),
    "&" = , "&&" = return(.pex_xl_fun("AND", tr(a[[1L]]), tr(a[[2L]]))),
    "|" = , "||" = return(.pex_xl_fun("OR", tr(a[[1L]]), tr(a[[2L]]))),
    "!" = return(.pex_xl_fun("NOT", tr(a[[1L]]))),
    "ifelse" = return(.pex_xl_fun("IF", tr(a[[1L]]), tr(a[[2L]]), tr(a[[3L]])))
  )
  handler <- .pex_xl_funs[[fn]]
  if (is.null(handler)) {
    stop(fn, "() has no Excel formula in this version of PExEasy.", call. = FALSE)
  }
  handler(e, ctx)
}

# Excel's function `name` of translated pieces (or text).
.pex_xl_fun <- function(name, ...) {
  parts <- vapply(list(...), function(x) if (is.list(x)) x$text else x, character(1))
  .pex_xl_piece(paste0(name, "(", paste(parts, collapse = ","), ")"))
}

# A formula from a template: {1}, {2}, ... are the pieces, each in brackets
# unless it is a value or a call. `prec` is the precedence of the template's
# outermost operation; by default it is a call (or a bracket).
.pex_xl_tpl <- function(template, ..., prec = .pex_xl_prec[["atom"]]) {
  pieces <- list(...)
  out <- template
  for (k in seq_along(pieces)) {
    out <- gsub(paste0("{", k, "}"), .pex_xl_br(pieces[[k]], .pex_xl_prec[["atom"]]), out,
                fixed = TRUE)
  }
  .pex_xl_piece(out, prec)
}

# The arguments of a call matched to the formals of `def` as R matches them,
# translated, with the defaults that are numbers filled in; `flags` are TRUE
# or FALSE as written, and `given` names the arguments the call gives.
.pex_xl_args <- function(e, def, fn, ctx, flags = character()) {
  matched <- tryCatch(match.call(def, e), error = function(err) {
    stop(fn, "(): ", conditionMessage(err), call. = FALSE)
  })
  args <- as.list(matched)[-1L]
  given <- names(args)
  f <- formals(def)
  for (nm in setdiff(names(f), c(given, "..."))) {
    d <- f[[nm]]
    if ((is.numeric(d) || is.logical(d)) && length(d) == 1L) args[nm] <- list(d)
  }
  out <- list()
  for (nm in names(args)) {
    if (nm %in% flags) {
      v <- args[[nm]]
      if (!(is.logical(v) && length(v) == 1L && !is.na(v))) {
        stop(fn, "(): ", nm, " must be TRUE or FALSE, as written.", call. = FALSE)
      }
      out[[nm]] <- v
    } else if (is.character(args[[nm]])) {
      out[[nm]] <- args[[nm]]
    } else {
      out[[nm]] <- .pex_xl_tr(args[[nm]], ctx)
    }
  }
  attr(out, "given") <- given
  out
}

# The unnamed arguments of a call, in order.
.pex_xl_dots <- function(e) {
  a <- as.list(e)[-1L]
  if (!is.null(names(a)) && any(nzchar(names(a)))) {
    stop(as.character(e[[1L]]), "(): its values take no names.", call. = FALSE)
  }
  a
}

# The density (k = "d"), distribution function ("p") or quantile ("q") of the
# distribution `d` of stats, with their tails and logs.
.pex_xl_dist <- function(k, d) {
  force(k)
  force(d)
  function(e, ctx) {
    fn <- paste0(k, d)
    a <- .pex_xl_args(e, getExportedValue("stats", fn), fn, ctx, flags = .pex_stats_flags)
    given <- attr(a, "given")
    if ("ncp" %in% given) return(.pex_xl_ncp(k, d, a, fn))
    x <- a[[1L]]
    lower <- !isFALSE(a$lower.tail)
    P <- .pex_xl_prec
    tpl <- .pex_xl_tpl
    # A quantile's probability from its log when log.p is TRUE.
    if (k == "q" && isTRUE(a$log.p)) x <- tpl("EXP({1})", x)
    # A gamma distribution's scale: as given, or 1 / rate (R's rate is 1 by default).
    sc <- if (d == "gamma") {
      if ("scale" %in% given) a$scale else if ("rate" %in% given)
        tpl("1/{1}", a$rate, prec = P[["mul"]]) else .pex_xl_piece("1")
    }
    up <- function(lower_tpl, upper_tpl, ..., prec_lower = P[["atom"]], prec_upper = P[["atom"]]) {
      if (lower) tpl(lower_tpl, ..., prec = prec_lower) else tpl(upper_tpl, ..., prec = prec_upper)
    }
    out <- switch(paste(k, d),
      "d norm" = tpl("NORM.DIST({1},{2},{3},FALSE)", x, a$mean, a$sd),
      "p norm" = up("NORM.DIST({1},{2},{3},TRUE)", "NORM.S.DIST(-(({1}-{2})/{3}),TRUE)",
                    x, a$mean, a$sd),
      "q norm" = up("NORM.INV({1},{2},{3})", "{2}-{3}*NORM.S.INV({1})", x, a$mean, a$sd,
                    prec_upper = P[["add"]]),
      "d lnorm" = tpl("IF({1}>0,LOGNORM.DIST({1},{2},{3},FALSE),0)", x, a$meanlog, a$sdlog),
      "p lnorm" = up("IF({1}>0,LOGNORM.DIST({1},{2},{3},TRUE),0)",
                     "IF({1}>0,NORM.S.DIST(-((LN({1})-{2})/{3}),TRUE),1)", x, a$meanlog,
                     a$sdlog),
      "q lnorm" = up("LOGNORM.INV({1},{2},{3})", "EXP({2}-{3}*NORM.S.INV({1}))", x,
                     a$meanlog, a$sdlog),
      "d gamma" = tpl("GAMMA.DIST({1},{2},{3},FALSE)", x, a$shape, sc),
      "p gamma" = up("GAMMA.DIST({1},{2},{3},TRUE)", "1-GAMMA.DIST({1},{2},{3},TRUE)",
                     x, a$shape, sc, prec_upper = P[["add"]]),
      "q gamma" = up("GAMMA.INV({1},{2},{3})", "GAMMA.INV(1-{1},{2},{3})", x, a$shape, sc),
      "d beta" = tpl("BETA.DIST({1},{2},{3},FALSE)", x, a$shape1, a$shape2),
      "p beta" = up("BETA.DIST({1},{2},{3},TRUE)", "1-BETA.DIST({1},{2},{3},TRUE)",
                    x, a$shape1, a$shape2, prec_upper = P[["add"]]),
      "q beta" = up("BETA.INV({1},{2},{3})", "BETA.INV(1-{1},{2},{3})", x, a$shape1, a$shape2),
      "d weibull" = tpl("IF({1}>=0,WEIBULL.DIST({1},{2},{3},FALSE),0)", x, a$shape, a$scale),
      "p weibull" = up("1-EXP(-((MAX({1},0)/{3})^{2}))", "EXP(-((MAX({1},0)/{3})^{2}))",
                       x, a$shape, a$scale, prec_lower = P[["add"]]),
      "q weibull" = up("{3}*(-LN(1-{1}))^(1/{2})", "{3}*(-LN({1}))^(1/{2})", x, a$shape,
                       a$scale, prec_lower = P[["mul"]], prec_upper = P[["mul"]]),
      "d exp" = tpl("IF({1}>=0,{2}*EXP(-{2}*{1}),0)", x, a$rate),
      "p exp" = up("1-EXP(-{2}*MAX({1},0))", "EXP(-{2}*MAX({1},0))", x, a$rate,
                   prec_lower = P[["add"]]),
      "q exp" = up("-LN(1-{1})/{2}", "-LN({1})/{2}", x, a$rate, prec_lower = P[["mul"]],
                   prec_upper = P[["mul"]]),
      "d logis" = tpl("EXP(-(({1}-{2})/{3}))/({3}*(1+EXP(-(({1}-{2})/{3})))^2)", x,
                      a$location, a$scale, prec = P[["mul"]]),
      "p logis" = up("1/(1+EXP(-(({1}-{2})/{3})))", "1/(1+EXP(({1}-{2})/{3}))", x,
                     a$location, a$scale, prec_lower = P[["mul"]], prec_upper = P[["mul"]]),
      "q logis" = up("{2}+{3}*LN({1}/(1-{1}))", "{2}+{3}*LN((1-{1})/{1})", x, a$location,
                     a$scale, prec_lower = P[["add"]], prec_upper = P[["add"]]),
      "d unif" = tpl("IF(AND({1}>={2},{1}<={3}),1/({3}-{2}),0)", x, a$min, a$max),
      "p unif" = up("MIN(MAX(({1}-{2})/({3}-{2}),0),1)", "MIN(MAX(({3}-{1})/({3}-{2}),0),1)",
                    x, a$min, a$max),
      "q unif" = up("{2}+{1}*({3}-{2})", "{3}-{1}*({3}-{2})", x, a$min, a$max,
                    prec_lower = P[["add"]], prec_upper = P[["add"]]),
      "d binom" = tpl("BINOM.DIST({1},{2},{3},FALSE)", x, a$size, a$prob),
      "p binom" = up("BINOM.DIST({1},{2},{3},TRUE)", "1-BINOM.DIST({1},{2},{3},TRUE)", x,
                     a$size, a$prob, prec_upper = P[["add"]]),
      "q binom" = up("BINOM.INV({2},{3},{1})", "BINOM.INV({2},{3},1-{1})", x, a$size, a$prob),
      "d pois" = tpl("POISSON.DIST({1},{2},FALSE)", x, a$lambda),
      "p pois" = up("POISSON.DIST({1},{2},TRUE)", "1-POISSON.DIST({1},{2},TRUE)", x,
                    a$lambda, prec_upper = P[["add"]]),
      "q pois" = .pex_xl_qpois(x, a$lambda, lower)
    )
    if ((k == "p" && isTRUE(a$log.p)) || (k == "d" && isTRUE(a$log))) out <- tpl("LN({1})", out)
    out
  }
}

# A non-central distribution (`ncp`), which Excel's functions lack: the beta,
# the only one formulas take with ncp, by the workbook's macro functions
# (D384, stage 5b), which take the tails and logs themselves.
.pex_xl_ncp <- function(k, d, a, fn) {
  if (d != "beta") stop(fn, "(): ncp has no Excel formula.", call. = FALSE)
  flag <- function(v) if (v) "TRUE" else "FALSE"
  args <- paste(vapply(list(a[[1L]], a$shape1, a$shape2, a$ncp), `[[`, "", "text"),
                collapse = ",")
  .pex_xl_piece(paste0("PEX_", toupper(k), "NBETA(", args, ",",
                       if (k == "d") flag(isTRUE(a$log)) else {
                         paste0(flag(!isFALSE(a$lower.tail)), ",", flag(isTRUE(a$log.p)))
                       }, ")"))
}

# PExEasy's helpers: conversions, competing ways out, lookups and waning.
.pex_xl_he_funs <- function() {
  P <- .pex_xl_prec
  tpl <- .pex_xl_tpl
  args <- function(e, def, ctx) .pex_xl_args(e, def, as.character(e[[1L]]), ctx)
  # The ways out of a state (the way's own first) of competing_prob() and
  # rescale_competing(), translated, and their named arguments.
  ways <- function(e, def, ctx) {
    m <- as.list(match.call(def, e))[-1L]
    nm <- names(m) %||% rep("", length(m))
    w <- m[nm %in% c("", "prob")]
    list(ways = lapply(w, .pex_xl_tr, ctx = ctx), named = m[!nm %in% c("", "prob")])
  }
  sum_of <- function(pieces, f = function(p) .pex_xl_br(p, P[["atom"]])) {
    paste(vapply(pieces, f, ""), collapse = "+")
  }
  h <- list()
  h$rate_to_prob <- function(e, ctx) {
    a <- args(e, rate_to_prob, ctx)
    tpl("1-EXP(-{1}*{2})", a$rate, a$time, prec = P[["add"]])
  }
  h$prob_to_rate <- function(e, ctx) {
    a <- args(e, prob_to_rate, ctx)
    tpl("-LN(1-{1})/{2}", a$prob, a$time, prec = P[["mul"]])
  }
  h$rescale_prob <- function(e, ctx) {
    a <- args(e, rescale_prob, ctx)
    tpl("1-(1-{1})^({3}/{2})", a$prob, a$from, a$to, prec = P[["add"]])
  }
  h$median_to_rate <- function(e, ctx) {
    tpl("LN(2)/{1}", args(e, median_to_rate, ctx)$median, prec = P[["mul"]])
  }
  h$prob_to_odds <- function(e, ctx) {
    tpl("{1}/(1-{1})", args(e, prob_to_odds, ctx)$prob, prec = P[["mul"]])
  }
  h$odds_to_prob <- function(e, ctx) {
    tpl("{1}/(1+{1})", args(e, odds_to_prob, ctx)$odds, prec = P[["mul"]])
  }
  h$apply_hr <- function(e, ctx) {
    a <- args(e, apply_hr, ctx)
    tpl("1-(1-{1})^{2}", a$prob, a$hr, prec = P[["add"]])
  }
  h$apply_rr <- function(e, ctx) {
    a <- args(e, apply_rr, ctx)
    tpl("{1}*{2}", a$prob, a$rr, prec = P[["mul"]])
  }
  h$apply_or <- function(e, ctx) {
    a <- args(e, apply_or, ctx)
    tpl("IF({1}=1,1,{1}/(1-{1})*{2}/(1+{1}/(1-{1})*{2}))", a$prob, a$or)
  }
  h$apply_or_surv <- function(e, ctx) {
    a <- args(e, apply_or_surv, ctx)
    tpl("IF({1}=1,1,{1}/({1}+{2}*(1-{1})))", a$surv, a$or)
  }
  h$test_positive <- function(e, ctx) {
    a <- args(e, test_positive, ctx)
    tpl("{2}*{1}+(1-{3})*(1-{1})", a$prevalence, a$sensitivity, a$specificity,
        prec = P[["add"]])
  }
  h$ppv <- function(e, ctx) {
    a <- args(e, ppv, ctx)
    tpl("IF({2}*{1}+(1-{3})*(1-{1})>0,{2}*{1}/({2}*{1}+(1-{3})*(1-{1})),0)", a$prevalence,
        a$sensitivity, a$specificity)
  }
  h$npv <- function(e, ctx) {
    a <- args(e, npv, ctx)
    tpl("IF({3}*(1-{1})+(1-{2})*{1}>0,{3}*(1-{1})/({3}*(1-{1})+(1-{2})*{1}),0)", a$prevalence,
        a$sensitivity, a$specificity)
  }
  h$competing_prob <- function(e, ctx) {
    w <- ways(e, competing_prob, ctx)$ways
    hz <- vapply(w, function(p) paste0("(-LN(1-", .pex_xl_br(p, P[["atom"]]), "))"), "")
    total <- paste0("(", paste(hz, collapse = "+"), ")")
    one <- vapply(w, function(p) paste0("(", .pex_xl_br(p, P[["atom"]]), "=1)"), "")
    .pex_xl_piece(paste0(
      "IF(OR(", paste(one, collapse = ","), "),", one[1L], "/(", paste(one, collapse = "+"), "),",
      "IF(", total, "=0,0,(1-EXP(-", total, "))*", hz[1L], "/", total, "))"))
  }
  h$combine_prob <- function(e, ctx) {
    w <- lapply(.pex_xl_dots(e), .pex_xl_tr, ctx = ctx)
    .pex_xl_piece(paste0("1-", paste0("(1-", vapply(w, .pex_xl_br, "", below = P[["atom"]]), ")",
                                      collapse = "*")), P[["add"]])
  }
  h$rescale_competing <- function(e, ctx) {
    x <- ways(e, rescale_competing, ctx)
    w <- x$ways
    from <- .pex_xl_tr(x$named$from, ctx)
    to <- .pex_xl_tr(x$named$to, ctx)
    alone <- x$named$alone %||% FALSE
    if (!(is.logical(alone) && length(alone) == 1L && !is.na(alone))) {
      stop("rescale_competing(): 'alone' must be TRUE or FALSE, as written.", call. = FALSE)
    }
    p1 <- .pex_xl_br(w[[1L]], P[["atom"]])
    total <- paste0("(", sum_of(w), ")")
    r <- paste0("(", .pex_xl_br(to, P[["atom"]]), "/", .pex_xl_br(from, P[["atom"]]), ")")
    share <- paste0("(", p1, "/", total, ")")
    stay <- paste0("(1-MIN(", total, ",1))")
    body <- if (alone) paste0("1-", stay, "^(", share, "*", r, ")") else
      paste0(share, "*(1-", stay, "^", r, ")")
    .pex_xl_piece(paste0("IF(OR(", total, "=0,", p1, "=0,", .pex_xl_br(to, P[["atom"]]),
                         "=0),0,", body, ")"))
  }
  h$pick_value <- function(e, ctx) {
    a <- as.list(match.call(pick_value, e))[-1L]
    i <- .pex_xl_tr(a$i, ctx)
    v <- lapply(a[names(a) != "i"], .pex_xl_tr, ctx = ctx)
    .pex_xl_piece(paste0("CHOOSE(MIN(", i$text, ",", length(v), "),",
                         paste(vapply(v, `[[`, "", "text"), collapse = ","), ")"))
  }
  h$waning_hr <- function(e, ctx) {
    a <- args(e, .pex_waning_hr, ctx)
    type <- a$type %||% "linear"
    switch(type,
      instant = tpl("IF({2}<={3},{1},1)", a$base_hr, a$time_on_tx, a$start),
      linear = tpl("IF({2}<={3},{1},IF({2}<{3}+{4},{1}+(({2}-{3})/{4})*(1-{1}),1))",
                   a$base_hr, a$time_on_tx, a$start, a$duration),
      exponential = tpl("IF({2}<={3},{1},IF({2}<{3}+{4},{1}*EXP((({2}-{3})/{4})*LN(1/{1})),1))",
                        a$base_hr, a$time_on_tx, a$start, a$duration))
  }
  h$blend_weight <- function(e, ctx) {
    a <- args(e, blend_weight, ctx)
    tpl("BETA.DIST(MIN(MAX(({1}-{2})/({3}-{2}),0),1),{4},{5},TRUE)", a$time, a$from, a$to,
        a$shape1, a$shape2)
  }
  h$surv_blend <- function(e, ctx) {
    a <- args(e, surv_blend, ctx)
    w <- tpl("BETA.DIST(MIN(MAX(({1}-{2})/({3}-{2}),0),1),{4},{5},TRUE)", a$time, a$from,
             a$to, a$shape1, a$shape2)
    tpl("{1}^(1-{3})*{2}^{3}", a$s1, a$s2, w, prec = P[["mul"]])
  }
  # lookup(table, x) and lookup_linear(): the largest key not above x, or a
  # straight line between keys and the last value beyond the last key; below
  # the first key Excel gives #N/A, as PExEasy refuses it. A table with a
  # second key has ranges for each of its values.
  lookup_of <- function(linear) {
    force(linear)
    function(e, ctx) {
      a <- as.list(e)[-1L]
      tb <- ctx$table(as.character(a[[1L]]))
      x <- .pex_xl_br(.pex_xl_tr(a[[2L]], ctx), P[["atom"]])
      one <- function(g) {
        k <- paste0("MATCH(", x, ",", g$keys, ",1)")
        if (!linear) return(paste0("INDEX(", g$values, ",", k, ")"))
        paste0("IF(", x, ">=INDEX(", g$keys, ",", g$n, "),INDEX(", g$values, ",", g$n, "),",
               "INDEX(", g$values, ",", k, ")+(INDEX(", g$values, ",", k, "+1)-INDEX(",
               g$values, ",", k, "))*((", x, "-INDEX(", g$keys, ",", k, "))/(INDEX(",
               g$keys, ",", k, "+1)-INDEX(", g$keys, ",", k, "))))")
      }
      if (is.null(tb$by)) return(.pex_xl_piece(one(tb)))
      if (length(a) < 3L) {
        stop(as.character(e[[1L]]), "(", as.character(a[[1L]]), "): the table has a second ",
             "key; give its value as the third argument.", call. = FALSE)
      }
      by <- .pex_xl_tr(a[[3L]], ctx)
      .pex_xl_piece(paste0("CHOOSE(MATCH(", by$text, ",", tb$by, ",0),",
                           paste(vapply(tb$groups, one, ""), collapse = ","), ")"))
    }
  }
  h$lookup <- lookup_of(FALSE)
  h$lookup_linear <- lookup_of(TRUE)
  h
}

# Survival curves and the probabilities of their transitions in a cycle.
.pex_xl_surv_funs <- function() {
  P <- .pex_xl_prec
  tpl <- .pex_xl_tpl
  # A piece that stands alone as a function's argument, without brackets.
  arg <- function(p) .pex_xl_piece(p$text)
  # expm1(x) / x, with its series near 0, where exp(x) - 1 loses digits.
  g_of <- function(x) {
    tpl("IF(ABS({1})<0.001,1+{1}*(1/2+{1}*(1/6+{1}*(1/24+{1}/120))),(EXP({1})-1)/{1})", x)
  }
  # Each curve's survival at time t (a piece) from its arguments `a`, and its
  # log where PExEasy computes the probability of a transition from logs.
  surv <- list(
    exponential = function(t, a) tpl("EXP(-{2}*{1})", t, a$rate),
    weibull = function(t, a) tpl("EXP(-(({1}/{3})^{2}))", t, a$shape, a$scale),
    weibull_ph = function(t, a) tpl("EXP(-({3}*{1}^{2}))", t, a$shape, a$scale),
    gompertz = function(t, a) {
      tpl("EXP(-{2}*{1}*{3})", t, a$rate, g_of(tpl("{1}*{2}", a$shape, t, prec = P[["mul"]])))
    },
    loglogistic = function(t, a) tpl("1/(1+({1}/{3})^{2})", t, a$shape, a$scale,
                                     prec = P[["mul"]]),
    lognormal = function(t, a) {
      tpl("IF({1}>0,NORM.S.DIST(-((LN({1})-{2})/{3}),TRUE),1)", t, a$meanlog, a$sdlog)
    },
    gamma = function(t, a) tpl("1-GAMMA.DIST({1},{2},1/{3},TRUE)", t, a$shape, a$rate,
                               prec = P[["add"]]),
    gengamma = function(t, a) {
      w <- "((LN({1})-{2})/{3})"
      u <- paste0("EXP({4}*", w, ")/{4}^2")
      tpl(paste0("IF({1}>0,IF({4}>0,1-GAMMA.DIST(", u, ",1/{4}^2,1,TRUE),IF({4}<0,",
                 "GAMMA.DIST(", u, ",1/{4}^2,1,TRUE),NORM.S.DIST(-", w, ",TRUE))),1)"),
          t, a$mu, a$sigma, a$Q)
    },
    polyweibull = function(t, a) {
      tpl("EXP(-(({1}/{3})^{2})-({1}/{5})^{4})", t, a$shape1, a$scale1, a$shape2, a$scale2)
    },
    weibull_prob = function(t, a) {
      scale <- tpl("{1}/(-LN(1-{2}))^(1/{3})", a$period, a$p, a$shape, prec = P[["mul"]])
      tpl("EXP(-(({1}/{3})^{2}))", t, a$shape, scale)
    },
    pwexp = function(t, a) tpl("EXP(-{1})", .pex_xl_pwexp_cumhaz(t, a)),
    spline = function(t, a) tpl("IF({1}>0,EXP(-EXP({2})),1)", t, arg(.pex_xl_spline_s(t, a))),
    spline_odds = function(t, a) {
      tpl("IF({1}>0,1/(1+EXP({2})),1)", t, arg(.pex_xl_spline_s(t, a)))
    },
    spline_normal = function(t, a) {
      tpl("IF({1}>0,NORM.S.DIST(-{2},TRUE),1)", t, .pex_xl_spline_s(t, a))
    },
    genf = function(t, a) .pex_xl_genf_surv(t, a),
    fp = function(t, a) tpl("EXP(-{1})", .pex_xl_fp_cumhaz(.pex_xl_piece("0"), t, a))
  )
  log_surv <- list(
    weibull = function(t, a) tpl("-(({1}/{3})^{2})", t, a$shape, a$scale, prec = P[["neg"]]),
    weibull_ph = function(t, a) tpl("-({3}*{1}^{2})", t, a$shape, a$scale, prec = P[["neg"]]),
    polyweibull = function(t, a) {
      tpl("-(({1}/{3})^{2})-({1}/{5})^{4}", t, a$shape1, a$scale1, a$shape2, a$scale2,
          prec = P[["add"]])
    },
    pwexp = function(t, a) tpl("-{1}", .pex_xl_pwexp_cumhaz(t, a), prec = P[["neg"]]),
    spline = function(t, a) tpl("IF({1}>0,-EXP({2}),0)", t, arg(.pex_xl_spline_s(t, a))),
    # -log(1 + e^s), written so that a large s does not overflow, as PExEasy.
    spline_odds = function(t, a) {
      tpl("IF({1}>0,-(MAX({2},0)+LN(1+EXP(-ABS({2})))),0)", t, arg(.pex_xl_spline_s(t, a)))
    },
    spline_normal = function(t, a) {
      tpl("IF({1}>0,LN(NORM.S.DIST(-{2},TRUE)),0)", t, .pex_xl_spline_s(t, a))
    }
  )
  h <- list()
  for (d in names(surv)) {
    h[[paste0("surv_", d)]] <- local({
      dd <- d
      function(e, ctx) {
        a <- .pex_xl_curve_args(e, get(paste0("surv_", dd), mode = "function"), ctx)
        surv[[dd]](a$time, a)
      }
    })
    h[[paste0("tp_", d)]] <- local({
      dd <- d
      function(e, ctx) {
        a <- .pex_xl_curve_args(e, get(paste0("tp_", dd), mode = "function"), ctx)
        t <- a$time
        th <- tpl("{1}+{2}", t, a$cycle_length, prec = P[["add"]])
        if (dd == "exponential") {
          return(tpl("1-EXP(-{1}*{2})", a$rate, a$cycle_length, prec = P[["add"]]))
        }
        if (dd == "gompertz") {
          x <- tpl("{1}*{2}", a$shape, a$cycle_length, prec = P[["mul"]])
          return(tpl("1-EXP(-{1}*EXP({2}*{3})*{4}*{5})", a$rate, a$shape, t, a$cycle_length,
                     g_of(x), prec = P[["add"]]))
        }
        # A fractional polynomial's sum of its hazard over the cycle itself.
        if (dd == "fp") {
          return(tpl("1-EXP(-{1})", .pex_xl_fp_cumhaz(t, th, a), prec = P[["add"]]))
        }
        if (dd == "weibull_prob") {
          a$scale <- tpl("{1}/(-LN(1-{2}))^(1/{3})", a$period, a$p, a$shape, prec = P[["mul"]])
          return(tpl("1-EXP(({1}/{3})^{2}-({4}/{3})^{2})", t, a$shape, a$scale, th,
                     prec = P[["add"]]))
        }
        if (!is.null(log_surv[[dd]])) {
          return(tpl("1-EXP({1}-{2})", log_surv[[dd]](th, a), log_surv[[dd]](t, a),
                     prec = P[["add"]]))
        }
        tpl("1-{1}/{2}", surv[[dd]](th, a), surv[[dd]](t, a), prec = P[["add"]])
      }
    })
  }
  h
}

# The arguments of a curve's call, translated; a piecewise exponential
# curve's cuts and rates as lists of pieces from their c().
.pex_xl_curve_args <- function(e, def, ctx) {
  fn <- as.character(e[[1L]])
  m <- tryCatch(as.list(match.call(def, e))[-1L], error = function(err) {
    stop(fn, "(): ", conditionMessage(err), call. = FALSE)
  })
  f <- formals(def)
  for (nm in setdiff(names(f), names(m))) {
    d <- f[[nm]]
    if (is.numeric(d) && length(d) == 1L) m[nm] <- list(d)
  }
  lapply(m, function(v) {
    if (is.call(v) && identical(v[[1L]], as.name("c"))) {
      return(lapply(as.list(v)[-1L], .pex_xl_tr, ctx = ctx))
    }
    .pex_xl_tr(v, ctx)
  })
}

# TRUE for the translated values of a c() (.pex_xl_curve_args()), FALSE for one
# translated value, itself a list of its text and precedence.
.pex_xl_is_c <- function(x) is.list(x) && is.null(x$text)

# The cumulative hazard of a piecewise exponential curve at t: each rate times
# the time spent in its period, its cuts the periods' starts (D269).
.pex_xl_pwexp_cumhaz <- function(t, a) {
  cuts <- a$cuts
  rates <- a$rates
  if (!.pex_xl_is_c(cuts) || !.pex_xl_is_c(rates) || length(cuts) != length(rates)) {
    stop("A piecewise exponential curve needs its cuts and rates as c() of as many values.",
         call. = FALSE)
  }
  b <- function(p) .pex_xl_br(p, .pex_xl_prec[["atom"]])
  tt <- b(t)
  k <- length(cuts)
  terms <- vapply(seq_len(k), function(j) {
    end <- if (j < k) paste0("MIN(", tt, ",", cuts[[j + 1L]]$text, ")") else tt
    paste0(b(rates[[j]]), "*MAX(", end, "-", b(cuts[[j]]), ",0)")
  }, "")
  .pex_xl_piece(paste(terms, collapse = "+"), .pex_xl_prec[["add"]])
}

# A spline's s(x) at x = LN(t), t above 0 (D112), as .pex_spline() computes
# it: gamma0 + gamma1 x + the sum over the inner knots k_j of
# gamma_(j+1) (v(k_j) - l_j v(k_min) - (1 - l_j) v(k_max)), v(k) = max(x - k, 0)^3
# and l_j = (k_max - k_j) / (k_max - k_min); gamma and knots as c() lists.
.pex_xl_spline_s <- function(t, a) {
  g <- a$gamma
  k <- a$knots
  if (!.pex_xl_is_c(g) || !.pex_xl_is_c(k) || length(g) != length(k) || length(k) < 2L) {
    stop("A spline curve needs its gamma and knots as c() of as many values, two or more.",
         call. = FALSE)
  }
  b <- function(p) .pex_xl_br(p, .pex_xl_prec[["atom"]])
  x <- paste0("LN(", t$text, ")")
  m <- length(k)
  cube <- function(kn) paste0("MAX(", x, "-", b(kn), ",0)^3")
  terms <- c(b(g[[1L]]), paste0(b(g[[2L]]), "*", x))
  for (j in seq_len(m - 2L)) {
    l <- paste0("(", b(k[[m]]), "-", b(k[[j + 1L]]), ")/(", b(k[[m]]), "-", b(k[[1L]]), ")")
    terms <- c(terms, paste0(b(g[[j + 2L]]), "*(", cube(k[[j + 1L]]), "-", l, "*",
                             cube(k[[1L]]), "-(1-", l, ")*", cube(k[[m]]), ")"))
  }
  .pex_xl_piece(paste(terms, collapse = "+"), .pex_xl_prec[["add"]])
}

# The generalised F's survival at t (.pex_genf_logS()): with delta, s1, s2 and
# the log ratio from Q and P and r = log ratio + delta (LN(t) - mu) / sigma,
# the beta(s2, s1) distribution at plogis(-r) where r is above 0, else 1 less
# the beta(s1, s2) distribution at plogis(r).
.pex_xl_genf_surv <- function(t, a) {
  b <- function(p) .pex_xl_br(p, .pex_xl_prec[["atom"]])
  q <- b(a$Q)
  delta <- paste0("SQRT(", q, "^2+2*", b(a$P), ")")
  small <- paste0("2*", b(a$P), "/(", delta, "+ABS(", q, "))")
  plus <- paste0("IF(", q, "<0,", small, ",", delta, "+", q, ")")
  minus <- paste0("IF(", q, ">0,", small, ",", delta, "-", q, ")")
  s1 <- paste0("2/(", delta, "*", plus, ")")
  s2 <- paste0("2/(", delta, "*", minus, ")")
  tt <- b(t)
  r <- paste0("(LN(", minus, ")-LN(", plus, ")+", delta, "*(LN(", tt, ")-", b(a$mu), ")/",
              b(a$sigma), ")")
  .pex_xl_piece(paste0("IF(", tt, ">0,IF(", r, ">0,BETA.DIST(1/(1+EXP(", r, ")),", s2, ",", s1,
                       ",TRUE),1-BETA.DIST(1/(1+EXP(-", r, ")),", s1, ",", s2, ",TRUE)),1)"))
}

# A fractional polynomial's cumulative hazard from `from` to `to`
# (.pex_fp_cumhaz()): its hazard exp(b0 + b1 B(u, p1) + b2 B2(u)) at the
# middles u of K equal steps no longer than `step`, times the step; B(u, p)
# is LN(u) for the power 0 and u^p otherwise, and B2 is B(u, p1) LN(u) for a
# repeated power. The steps are rows 1 to K, as ROW(INDIRECT()) gives them.
.pex_xl_fp_cumhaz <- function(from, to, a) {
  b <- function(p) .pex_xl_br(p, .pex_xl_prec[["atom"]])
  num <- function(p) if (is.null(p)) NA_real_ else suppressWarnings(as.numeric(p$text))
  width <- paste0("(", b(to), "-", b(from), ")")
  k <- paste0("MAX(1,-INT(-(", width, "/", b(a$step), "-1E-9)))")
  dt <- paste0("(", width, "/", k, ")")
  u <- paste0("(", b(from), "+", dt, "*(ROW(INDIRECT(\"1:\"&", k, "))-0.5))")
  basis <- function(p) {
    v <- num(p)
    if (!is.na(v)) return(if (v == 0) paste0("LN(", u, ")") else paste0(u, "^", b(p)))
    paste0("((", b(p), "=0)*LN(", u, ")+(", b(p), "<>0)*", u, "^", b(p), ")")
  }
  b1 <- basis(a$p1)
  log_term <- paste0(b1, "*LN(", u, ")")
  p1 <- num(a$p1)
  p2 <- num(a$p2)
  second <- if (is.null(a$p2) || identical(a$p2$text, a$p1$text)) {
    log_term
  } else if (!is.na(p1) && !is.na(p2)) {
    if (p1 == p2) log_term else basis(a$p2)
  } else {
    paste0("((", b(a$p2), "=", b(a$p1), ")*", log_term, "+(", b(a$p2), "<>", b(a$p1), ")*",
           basis(a$p2), ")")
  }
  terms <- paste0(b(a$b0), "+", b(a$b1), "*", b1)
  if (!identical(num(a$b2), 0)) terms <- paste0(terms, "+", b(a$b2), "*", second)
  .pex_xl_piece(paste0("IF(", width, ">0,SUMPRODUCT(EXP(", terms, "))*", dt, ",0)"))
}

# qpois(): the number of whole numbers k from 0 whose distribution function
# is below p (lower tail), or whose upper tail is at or above p, as R's search
# with its fuzz of 8 times the machine's precision; k runs over rows from
# 10 standard deviations and 15 below the mean to as far above it.
.pex_xl_qpois <- function(p, lambda, lower) {
  b <- function(x) .pex_xl_br(x, .pex_xl_prec[["atom"]])
  lam <- b(lambda)
  from <- paste0("MAX(0,INT(", lam, "-10*SQRT(", lam, ")-15))")
  n <- paste0("INT(", lam, "+10*SQRT(", lam, ")+15)-", from, "+1")
  cdf <- paste0("POISSON.DIST(", from, "-1+ROW(INDIRECT(\"1:\"&(", n, "))),", lam, ",TRUE)")
  pp <- b(p)
  test <- if (lower) {
    paste0(cdf, "<", pp, "*(1-8*2^-52)")
  } else {
    paste0("1-", cdf, ">=IF(1-", pp, ">32*2^-52,", pp, "*(1+8*2^-52),", pp, ")")
  }
  .pex_xl_piece(paste0(from, "+SUMPRODUCT(--(", test, "))"), .pex_xl_prec[["add"]])
}

# Handlers of the functions that formulas call: function(e, ctx) giving a
# piece.
.pex_xl_funs <- local({
  P <- .pex_xl_prec
  tpl <- .pex_xl_tpl
  tr <- function(x, ctx) .pex_xl_tr(x, ctx)
  h <- list()
  one <- function(xl) {
    force(xl)
    function(e, ctx) .pex_xl_fun(xl, tr(e[[2L]], ctx))
  }
  simple <- c(exp = "EXP", sqrt = "SQRT", abs = "ABS", trunc = "TRUNC", sign = "SIGN",
              sin = "SIN", cos = "COS", tan = "TAN", asin = "ASIN", acos = "ACOS",
              atan = "ATAN", sinh = "SINH", cosh = "COSH", tanh = "TANH", lgamma = "GAMMALN",
              floor = "INT", log10 = "LOG10")
  for (nm in names(simple)) h[[nm]] <- one(simple[[nm]])
  h$ceiling <- function(e, ctx) tpl("-INT(-{1})", tr(e[[2L]], ctx), prec = P[["neg"]])
  h$log <- function(e, ctx) {
    m <- as.list(match.call(function(x, base) NULL, e))[-1L]
    if (is.null(m$base)) return(.pex_xl_fun("LN", tr(m$x, ctx)))
    .pex_xl_fun("LOG", tr(m$x, ctx), tr(m$base, ctx))
  }
  h$log2 <- function(e, ctx) .pex_xl_fun("LOG", tr(e[[2L]], ctx), "2")
  h$log1p <- function(e, ctx) tpl("LN(1+{1})", tr(e[[2L]], ctx))
  h$expm1 <- function(e, ctx) tpl("EXP({1})-1", tr(e[[2L]], ctx), prec = P[["add"]])
  many <- function(xl) {
    force(xl)
    function(e, ctx) do.call(.pex_xl_fun, c(list(xl), lapply(.pex_xl_dots(e), tr, ctx = ctx)))
  }
  h$min <- h$pmin <- many("MIN")
  h$max <- h$pmax <- many("MAX")
  # R rounds halves to the even number; Excel away from 0.
  h$round <- function(e, ctx) {
    m <- as.list(match.call(function(x, digits = 0) NULL, e))[-1L]
    x <- tr(m$x, ctx)
    if (is.null(m$digits) || (is.numeric(m$digits) && m$digits == 0)) {
      return(tpl("IF(ABS({1}-TRUNC({1}))=0.5,2*ROUND({1}/2,0),ROUND({1},0))", x))
    }
    tpl(paste0("IF(ABS({1}*10^{2}-TRUNC({1}*10^{2}))=0.5,2*ROUND({1}*10^{2}/2,0)/10^{2},",
               "ROUND({1},{2}))"), x, tr(m$digits, ctx))
  }
  h$gamma <- function(e, ctx) tpl("EXP(GAMMALN({1}))", tr(e[[2L]], ctx))
  h$beta <- function(e, ctx) {
    tpl("EXP(GAMMALN({1})+GAMMALN({2})-GAMMALN({1}+{2}))", tr(e[[2L]], ctx), tr(e[[3L]], ctx))
  }
  h$lbeta <- function(e, ctx) {
    tpl("GAMMALN({1})+GAMMALN({2})-GAMMALN({1}+{2})", tr(e[[2L]], ctx), tr(e[[3L]], ctx),
        prec = P[["add"]])
  }
  h$factorial <- function(e, ctx) {
    tpl("IF({1}=INT({1}),FACT({1}),EXP(GAMMALN({1}+1)))", tr(e[[2L]], ctx))
  }
  h$lfactorial <- function(e, ctx) tpl("GAMMALN({1}+1)", tr(e[[2L]], ctx))
  h$choose <- function(e, ctx) {
    tpl(paste0("IF(AND({1}=INT({1}),{2}=INT({2})),COMBIN({1},{2}),",
               "EXP(GAMMALN({1}+1)-GAMMALN({2}+1)-GAMMALN({1}-{2}+1)))"),
        tr(e[[2L]], ctx), tr(e[[3L]], ctx))
  }
  # digamma(x): psi(x + 10) by its asymptotic series, less 1/x + ... + 1/(x + 9);
  # at or below 0 by the reflection psi(1 - x) - pi / tan(pi x).
  h$digamma <- function(e, ctx) {
    x <- .pex_xl_br(tr(e[[2L]], ctx), P[["atom"]])
    psi <- function(a) {
      y <- paste0("(", a, "+10)")
      z <- paste0("(1/", y, "^2)")
      series <- paste0("LN(", y, ")-0.5/", y, "-", z, "*(1/12-", z, "*(1/120-", z, "*(1/252-",
                       z, "*(1/240-", z, "*(1/132-", z, "*(691/32760-", z, "/12))))))")
      paste0(series, "-(1/", a, paste0("+1/(", a, "+", 1:9, ")", collapse = ""), ")")
    }
    .pex_xl_piece(paste0("IF(", x, ">0,", psi(x), ",", psi(paste0("(1-", x, ")")),
                         "-PI()/TAN(PI()*", x, "))"))
  }
  for (d in .pex_dist_names) {
    for (k in c("d", "p", "q")) h[[paste0(k, d)]] <- .pex_xl_dist(k, d)
  }
  c(h, .pex_xl_he_funs(), .pex_xl_surv_funs())
})
