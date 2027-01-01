# The EQ-5D value sets built into pex_eq5d() besides the UK's and England's
# (D414, D416): every set of the eq5d package's tables of published value sets
# (eq5d 0.17.1, MIT licence, Fraser Morton; each set cites its paper), the
# EQ-5D-5L sets and the EQ-5D-3L time trade-off and visual analogue scale
# sets; written as R code in R/pex_eq5d_sets_f.R.
#
#   Rscript tools/build_eq5d_sets.R <eq5d source folder>
#
# The numbers are eq5d's, with their signs turned to PExEasy's decrements. A
# 5L set that values level 1 (Canada's) has those values taken into its
# start, the decrements of the other levels counted from level 1. Germany's
# visual analogue scale set multiplies, its decrements being the proportions
# taken off; Australia's time trade-off set gives 22 states the values its
# paper fixed, as eq5d does. tests/testthat/test-pex_utility_norms_f.R checks
# them against values the papers give.
`%||%` <- function(a, b) if (is.null(a)) b else a
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Give the eq5d package's source folder.")
e <- new.env()
load(file.path(args[1L], "R", "sysdata.rda"), envir = e)
refs <- e$REFERENCES
dims <- c("MO", "SC", "UA", "PD", "AD")
labels <- c(Japan_cTTO = "Japan", Japan_DCE = "Japan (DCE)", Peru_cTTO = "Peru",
            Peru_DCE = "Peru (DCE)", Sweden_2022 = "Sweden", Sweden_2020 = "Sweden (2020)",
            Netherlands_2026 = "Netherlands", Netherlands_2006 = "Netherlands (2006)",
            HongKong = "Hong Kong", NewZealand = "New Zealand", SaudiArabia = "Saudi Arabia",
            SouthKorea = "South Korea", SriLanka = "Sri Lanka",
            Trinidad_and_Tobago = "Trinidad and Tobago", UAE = "United Arab Emirates",
            USA = "United States", UK = "United Kingdom", WePP = "Western preference pattern")
label_of <- function(cty) if (cty %in% names(labels)) labels[[cty]] else cty
key_of <- function(label, suffix) {
  base <- switch(label, "United States" = "usa", "United Arab Emirates" = "uae",
                 "United Kingdom" = "uk", "Western preference pattern" = "wepp",
                 gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(label))))
  paste0(base, suffix)
}
num <- function(x) {
  txt <- format(x, digits = 15, scientific = FALSE, trim = TRUE)
  if (!identical(as.numeric(txt), x)) txt <- format(x, digits = 17, scientific = FALSE, trim = TRUE)
  stopifnot(identical(as.numeric(txt), x))
  txt
}
# A number worked out from two of eq5d's (a difference or a sum of decimals),
# rounded back to the decimals it has.
tidy <- function(x) round(x, 12L)
paper <- function(version, type, cty) {
  r <- refs[refs$Version == version & refs$Type == type & refs$Country == cty, ]
  stopifnot(nrow(r) == 1L)
  doi <- sub("\\.$", "", r$DOI)
  reference <- NA_character_
  if (is.na(doi)) {
    reference <- if (!is.na(r$ISBN)) {
      paste0("Szende, Oppe and Devlin (eds., 2007), ISBN ", r$ISBN)
    } else {
      r$ExternalURL
    }
    stopifnot(!is.na(reference))
  }
  list(doi = doi, reference = reference)
}
sets <- list()
info <- list()
add <- function(key, set, label, version, src) {
  stopifnot(!key %in% names(sets))
  sets[[key]] <<- set
  info[[key]] <<- data.frame(name = key, country = label, version = version, doi = src$doi,
                             reference = src$reference)
}

# The EQ-5D-5L sets: main effects (level 1 too, for Canada), a constant, a
# level-5 term and the further terms of Canada, Singapore and South Korea.
vt <- e$VT
extra5 <- c("MO45", "SC45", "UA45", "PD45", "AD45", "Num45sq", "N4", "MOAD", "PDAD")
known5 <- c("StartValue", "Intercept", "N5", paste0(rep(dims, each = 5L), 1:5), extra5)
for (cty in setdiff(colnames(vt), c("UK", "England"))) {
  v <- stats::setNames(vt[[cty]], rownames(vt))
  stopifnot(all(names(v)[!is.na(v)] %in% known5))
  one <- v[paste0(dims, 1L)]
  one[is.na(one)] <- 0
  dec <- t(vapply(dims, \(d) v[paste0(d, 2:5)], numeric(4)))
  stopifnot(!anyNA(dec))
  dec <- if (all(one == 0)) -dec else tidy(-(dec - one))
  terms <- v[extra5]
  label <- label_of(cty)
  add(key_of(label, "_5l"),
      list(levels = 5L, start = tidy(v[["StartValue"]] + sum(one)),
           constant = if (is.na(v[["Intercept"]])) 0 else -v[["Intercept"]],
           worst = if (is.na(v[["N5"]])) 0 else -v[["N5"]], decrements = dec,
           terms = -terms[!is.na(terms)]),
      label, "EQ-5D-5L", paper("EQ-5D-5L", "VT", cty))
}

# The EQ-5D-3L sets: main effects, a constant, a level-3 term and the terms
# some papers add (counts of dimensions at a level, and pairs of levels).
ordinal <- c("D1", "I2", "I2square", "I3", "I3square", "O2", "O3", "Z2", "Z3", "C2square",
             "C3square", "X5")
pairs <- grep("^(MO|SC|UA|PD|AD)[23](MO|SC|UA|PD|AD)[23]$", rownames(e$TTO), value = TRUE)
known3 <- c("FullHealth", "AtLeastOne2Or3", "AtLeastOne3", paste0(rep(dims, each = 2L), 2:3),
            ordinal, pairs)
# The states whose values Viney et al. (2011) fixed in Australia's set, as eq5d
# gives them (eq5d3l.R).
australia <- c("12133" = 0.154, "12233" = 0.101, "13133" = 0.154, "13233" = 0.101,
               "13332" = 0.02, "13333" = 0.02, "22133" = 0.086, "22233" = 0.033,
               "23133" = 0.086, "23233" = 0.033, "23332" = -0.048, "23333" = -0.048,
               "32133" = -0.083, "32233" = -0.136, "32333" = -0.206, "33132" = -0.045,
               "33133" = -0.083, "33232" = -0.098, "33233" = -0.136, "33323" = -0.199,
               "33332" = -0.217, "33333" = -0.217)
for (type in c("TTO", "VAS")) {
  x <- e[[type]]
  for (cty in colnames(x)) {
    if (type == "TTO" && cty == "UK") next
    v <- stats::setNames(x[[cty]], rownames(x))
    stopifnot(all(names(v)[!is.na(v)] %in% known3))
    dec <- t(vapply(dims, \(d) v[paste0(d, 2:3)], numeric(2)))
    # Germany's time trade-off set has no main effects for usual activities
    # and for level 2 of anxiety or depression: 0, as eq5d counts them.
    if (anyNA(dec)) {
      stopifnot(type == "TTO", cty == "Germany", sum(is.na(dec)) == 3L)
      dec[is.na(dec)] <- 0
    }
    opt <- \(k) if (is.na(v[[k]])) NULL else v[[k]]
    terms <- v[c(ordinal, pairs)]
    terms <- terms[!is.na(terms)]
    label <- label_of(cty)
    set <- if (type == "VAS" && cty == "Germany") {
      stopifnot(length(terms) == 0L)
      list(levels = 3L, start = v[["FullHealth"]], multiplicative = TRUE,
           constant = tidy(1 - (opt("AtLeastOne2Or3") %||% 1)),
           worst = tidy(1 - (opt("AtLeastOne3") %||% 1)), decrements = tidy(1 - dec))
    } else {
      list(levels = 3L, start = v[["FullHealth"]], constant = -(opt("AtLeastOne2Or3") %||% 0),
           worst = -(opt("AtLeastOne3") %||% 0), decrements = -dec, terms = -terms)
    }
    if (type == "TTO" && cty == "Australia") set$states <- australia
    if (type == "VAS") label <- paste0(label, " (VAS)")
    add(key_of(sub(" \\(VAS\\)$", "", label), if (type == "VAS") "_3l_vas" else "_3l"), set,
        label, "EQ-5D-3L", paper("EQ-5D-3L", type, cty))
  }
}

# R code: one list per set, the optional parts only where a set has them.
wrap <- function(head, items, end, indent = "      ") {
  out <- character(0)
  line <- head
  for (k in seq_along(items)) {
    piece <- paste0(items[k], if (k < length(items)) ", " else end)
    split <- grepl("\n", piece, fixed = TRUE)
    if (split || nchar(line) + nchar(piece) > 92L) {
      out <- c(out, sub(" +$", "", line))
      line <- indent
    }
    if (split) {
      parts <- strsplit(piece, "\n", fixed = TRUE)[[1L]]
      out <- c(out, paste0(indent, parts[-length(parts)]))
      line <- paste0(indent, parts[length(parts)])
    } else {
      line <- paste0(line, piece)
    }
  }
  c(out, line)
}
# A text value as R code; a long one (a web address) in two parts.
quoted <- function(x) {
  if (is.na(x)) return("NA")
  if (nchar(x) <= 80L) return(paste0('"', x, '"'))
  cut <- max(gregexpr("/", substr(x, 1L, 70L), fixed = TRUE)[[1L]])
  paste0('paste0("', substr(x, 1L, cut), '",\n  "', substr(x, cut + 1L, nchar(x)), '")')
}
set_code <- function(k) {
  s <- sets[[k]]
  rows <- vapply(seq_len(5L), function(i) {
    paste0(dims[i], " = c(", paste(vapply(s$decrements[i, ], num, ""), collapse = ", "), ")")
  }, "")
  head <- paste0("  ", k, " = list(\n    levels = ", s$levels, "L, ")
  if (!identical(s$start, 1)) head <- paste0(head, "start = ", num(s$start), ", ")
  if (isTRUE(s$multiplicative)) head <- paste0(head, "multiplicative = TRUE, ")
  out <- c(paste0(head, "constant = ", num(s$constant), ", worst = ", num(s$worst), ","),
           paste0("    decrements = rbind(\n      ", paste(rows, collapse = ",\n      "), ")"))
  if (length(s$terms)) {
    out[length(out)] <- paste0(out[length(out)], ",")
    out <- c(out, wrap("    terms = c(", paste0(names(s$terms), " = ",
                                                vapply(unname(s$terms), num, "")), ")"))
  }
  if (length(s$states)) {
    out[length(out)] <- paste0(out[length(out)], ",")
    out <- c(out, wrap("    states = c(", paste0('"', names(s$states), '" = ',
                                                 vapply(unname(s$states), num, "")), ")"))
  }
  out[length(out)] <- paste0(out[length(out)], ")")
  paste(out, collapse = "\n")
}
text_column <- function(label, x, end) {
  wrap(paste0("  ", label, " = c("), vapply(x, quoted, ""), paste0(")", end), indent = "    ")
}
inf <- do.call(rbind, info)
inf <- inf[order(inf$country, inf$version), ]
five <- sort(grep("_5l$", names(sets), value = TRUE))
three <- sort(setdiff(names(sets), five))
lines <- c(
  "# Generated by tools/build_eq5d_sets.R from the eq5d package's tables of",
  "# published EQ-5D value sets (eq5d 0.17.1, MIT licence, Fraser Morton;",
  "# inst/COPYRIGHTS), D414 and D416, the signs turned to decrements. Do not",
  "# edit by hand.",
  "",
  ".pex_eq5d_sets_5l <- list(",
  paste(vapply(five, set_code, ""), collapse = ",\n"),
  ")",
  "",
  ".pex_eq5d_sets_3l <- list(",
  paste(vapply(three, set_code, ""), collapse = ",\n"),
  ")",
  "",
  "# Each set's country, version and paper (the DOI of its publication, or",
  "# where there is none, the book or report that gives it).",
  ".pex_eq5d_set_papers <- data.frame(",
  text_column("name", inf$name, ","), text_column("country", inf$country, ","),
  text_column("version", inf$version, ","), text_column("doi", inf$doi, ","),
  text_column("reference", inf$reference, ")"))
writeLines(lines, "R/pex_eq5d_sets_f.R")
message(length(five), " EQ-5D-5L and ", length(three), " EQ-5D-3L value sets written to ",
        "R/pex_eq5d_sets_f.R")
