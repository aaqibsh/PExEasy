# Models read from files made elsewhere (D322) -------------------------------------
#
# PExEasy's Excel workbook (pex_write_xlsx(), also as a template) and its sheets
# saved as CSV files come back as models; heemod's tabular input files are
# translated into a Markov model, with a note for each part that did not carry
# over. Everything is base R: a workbook is a zip of XML, read with unzip() and
# regular expressions.

#' Read a model from an Excel workbook or CSV files
#'
#' `pex_read_xlsx()` reads a model's inputs from an Excel workbook laid out as
#' [pex_write_xlsx()] writes one, such as a template written with
#' `template = TRUE` and filled in: the About sheet (the model's name,
#' description and type), the Settings sheet (columns `group`, `setting` and
#' `value`) and one sheet for each part of the model, named as its sections
#' (`states`, `parameters`, `transitions`, ...) and with the columns of
#' [pex_model()]. Other sheets, such as the results, are not read.
#' `pex_read_csv()` reads the same sheets saved as CSV files, each named after
#' its sheet (`parameters.csv`, ...).
#'
#' Columns that PExEasy does not use are left out with a warning, and a part
#' that is not given takes its defaults; the model's checks
#' ([pex_validate()]) say what is still missing. Without an About sheet, the
#' type is read from the parts given: a tree's `nodes`, a partitioned survival
#' model's `curves`, a simulation's `events` or `items`, else a Markov model.
#' Confidential values, which [pex_write_xlsx()] leaves out, come back blank.
#'
#' @param file Path of an `.xlsx` workbook.
#' @param files Paths of CSV files, or one folder whose `.csv` files are read.
#' @param dec The files' decimal mark: `"."`, or `","` for files whose numbers
#'   have decimal commas and whose fields are separated by semicolons, as
#'   spreadsheets in many countries save them (item 135).
#' @return A `pex_model`.
#' @seealso [pex_read_heemod()] for heemod's tabular files,
#'   [pex_read_json()] for PExEasy's model files.
#' @examples
#' file <- tempfile(fileext = ".xlsx")
#' pex_write_xlsx(pex_example("hiv"), file)
#' m <- pex_read_xlsx(file)
#' @export
pex_read_xlsx <- function(file) {
  fn <- "pex_read_xlsx"
  .pex_check_paths(file, fn, "file", one = TRUE)
  keep <- function(nm) tolower(nm) %in% tolower(c("About", "Settings", .pex_sections))
  .pex_model_from_tables(.pex_xlsx_read(file, keep, fn), fn)
}

#' @rdname pex_read_xlsx
#' @export
pex_read_csv <- function(files, dec = ".") {
  fn <- "pex_read_csv"
  .pex_check_paths(files, fn, "files")
  if (!identical(dec, ".") && !identical(dec, ",")) {
    stop(fn, "(): 'dec' must be \".\" or \",\".", call. = FALSE)
  }
  if (length(files) == 1L && dir.exists(files)) {
    files <- list.files(files, pattern = "[.]csv$", full.names = TRUE, ignore.case = TRUE)
    if (length(files) == 0L) stop(fn, "(): the folder has no CSV files.", call. = FALSE)
  }
  tables <- lapply(files, .pex_read_csv_file, fn = fn, dec = dec)
  names(tables) <- sub("[.][^.]*$", "", basename(files))
  .pex_model_from_tables(tables, fn)
}

# Paths given to the readers: text, each a file or (unless `one`) a folder.
.pex_check_paths <- function(x, fn, what, one = FALSE) {
  if (!is.character(x) || length(x) == 0L || anyNA(x) || !all(nzchar(x)) ||
      (one && length(x) != 1L)) {
    stop(fn, "(): '", what, "' must be ", if (one) "the path of a file" else "paths of files",
         ", as text.", call. = FALSE)
  }
  missing <- x[!file.exists(x)]
  if (length(missing)) stop(fn, "(): there is no file at '", missing[1L], "'.", call. = FALSE)
  if (one && dir.exists(x)) stop(fn, "(): '", x, "' is a folder, not a file.", call. = FALSE)
}

# A model from named tables of text (sheets or CSV files): About, Settings and
# the sections, whatever the case of their names.
.pex_model_from_tables <- function(tables, fn) {
  key <- tolower(names(tables))
  get <- function(n) {
    i <- match(tolower(n), key)
    if (is.na(i)) NULL else tables[[i]]
  }
  x <- list()
  about <- get("About")
  if (is.data.frame(about) && all(c("Item", "Value") %in% names(about))) {
    item <- function(n) {
      v <- about$Value[match(n, about$Item)]
      if (length(v) == 0L || is.na(v)) NULL else v
    }
    x$name <- item("Model")
    x$description <- item("Description")
    type <- item("Type")
    if (!is.null(type)) {
      known <- match(type, .pex_type_labels)
      x$type <- if (is.na(known)) type else names(.pex_type_labels)[known]
    }
  }
  st <- get("Settings")
  if (is.data.frame(st) && all(c("setting", "value") %in% names(st))) {
    analyses <- if ("group" %in% names(st)) st$group %in% "analyses" else rep(FALSE, nrow(st))
    x$settings <- .pex_settings_from_text(st$setting[!analyses], st$value[!analyses],
                                          pex_settings())
    x$analysis_settings <- .pex_settings_from_text(st$setting[analyses], st$value[analyses],
                                                   pex_analysis_settings())
  }
  for (s in .pex_sections) {
    df <- get(s)
    if (!is.data.frame(df)) next
    df[] <- lapply(df, function(v) {
      v[!is.na(v) & !nzchar(trimws(v))] <- NA
      v
    })
    x[[s]] <- df
  }
  if (is.null(x$type)) {
    x$type <- if (!is.null(x$nodes)) "decision_tree" else if (!is.null(x$curves)) "psm"
              else if (!is.null(x$events) || !is.null(x$items)) "des" else "markov"
  }
  .pex_list_model(x, fn)
}

# A model from a list of its parts, as the model files' reader makes one:
# names that PExEasy does not use are named in a warning and left out.
.pex_list_model <- function(x, fn) {
  .pex_warn_unknown(x, fn)
  .pex_as_model(x)
}

# Settings written as text (the workbook's Settings sheet), each read as its
# default's kind: numbers (a list of them split at commas), TRUE or FALSE, or
# text. A blank, or NA as the workbook writes a missing value, keeps the
# default. Text that is not of its kind is passed on
# as it is, for pex_settings() to name the setting in its message.
.pex_settings_from_text <- function(names, values, defaults) {
  out <- list()
  for (i in seq_along(names)) {
    nm <- trimws(names[i])
    v <- trimws(values[i])
    if (is.na(nm) || !nzchar(nm) || is.na(v) || !nzchar(v) || v == "NA") next
    d <- defaults[[nm]]
    parts <- trimws(strsplit(v, ",", fixed = TRUE)[[1L]])
    num <- suppressWarnings(as.numeric(parts))
    out[[nm]] <- if (is.numeric(d)) {
      if (anyNA(num)) v else num
    } else if (is.logical(d)) {
      if (toupper(v) %in% c("TRUE", "FALSE")) toupper(v) == "TRUE" else v
    } else if (is.null(d) && nm %in% names(defaults)) {
      if (anyNA(num)) parts else num
    } else {
      v
    }
  }
  out
}

# A CSV file as a table of text. The apostrophe that PExEasy's CSV files put
# before text that a spreadsheet would take for a formula is dropped.
.pex_read_csv_file <- function(path, fn, label = basename(path), dec = ".") {
  lines <- tryCatch(suppressWarnings(readLines(path, warn = FALSE, encoding = "UTF-8")),
                    error = function(e) stop(fn, "(): '", label, "' cannot be read.",
                                             call. = FALSE))
  if (length(lines) == 0L) return(data.frame())
  lines[1L] <- .pex_drop_bom(lines[1L])
  lines <- .pex_utf8(lines, guess = FALSE)
  if (!any(nzchar(trimws(lines)))) return(data.frame())
  # With decimal commas (item 135), fields are separated by semicolons, as
  # spreadsheets save them, and every number's comma becomes a point.
  df <- tryCatch(utils::read.csv(text = lines, colClasses = "character", check.names = FALSE,
                                 na.strings = character(0), stringsAsFactors = FALSE,
                                 encoding = "UTF-8", sep = if (dec == ",") ";" else ","),
                 error = function(e) {
                   stop(fn, "(): '", label, "' could not be read as a CSV file: ",
                        conditionMessage(e), call. = FALSE)
                 })
  df[] <- lapply(df, function(v) {
    hit <- grepl("^'[-=+@\t\r]", v)
    v[hit] <- substring(v[hit], 2L)
    if (dec == ",") {
      num <- grepl("^[ ]*[-+]?([0-9]+,?[0-9]*|,[0-9]+)([eE][-+]?[0-9]+)?[ ]*$", v)
      v[num] <- sub(",", ".", v[num], fixed = TRUE)
    }
    v
  })
  df
}

# Excel workbooks ------------------------------------------------------------------

# The largest part of a workbook that is read (its XML, unzipped).
.pex_xlsx_max_bytes <- 256 * 1024^2

# The sheets of a workbook whose names `keep()` accepts, as named tables of
# text: the first row with any value is the header, rows without values are
# dropped. Numbers are written as the shortest text that reads back as the
# same number, TRUE and FALSE as such, errors as blanks.
.pex_xlsx_read <- function(file, keep, fn, label = basename(file)) {
  wb <- .pex_xlsx_open(file, fn, label)
  out <- list()
  for (k in which(keep(wb$names) & !is.na(wb$paths))) {
    xml <- wb$read(wb$paths[k])
    if (!is.null(xml)) out[[wb$names[k]]] <- .pex_xlsx_table(xml, wb$strings)
  }
  out
}

# A workbook's parts: its sheets' `names` and the `paths` of their XML, its
# shared `strings`, the XML of `workbook.xml`, and `read()`, which gives the
# text of any part (NULL for one the workbook does not have).
.pex_xlsx_open <- function(file, fn, label = basename(file)) {
  listing <- tryCatch(suppressWarnings(utils::unzip(file, list = TRUE)),
                      error = function(e) NULL)
  if (!is.data.frame(listing) || !"xl/workbook.xml" %in% listing$Name) {
    stop(fn, "(): '", label, "' is not an Excel workbook (.xlsx). An older .xls file can be ",
         "saved as .xlsx in Excel.", call. = FALSE)
  }
  read <- function(entry) {
    size <- listing$Length[match(entry, listing$Name)]
    if (is.na(size)) return(NULL)
    if (size > .pex_xlsx_max_bytes) {
      stop(fn, "(): the part '", entry, "' of '", label, "' is larger than PExEasy reads ",
           "(256 MB).", call. = FALSE)
    }
    dir <- tempfile("pex_xlsx_")
    dir.create(dir)
    on.exit(unlink(dir, recursive = TRUE))
    out <- utils::unzip(file, files = entry, exdir = dir, junkpaths = TRUE)
    text <- rawToChar(readBin(out, "raw", n = size + 1L))
    Encoding(text) <- "UTF-8"
    .pex_drop_bom(text)
  }
  workbook <- read("xl/workbook.xml")
  tags <- regmatches(workbook, gregexpr("<sheet\\b[^>]*>", workbook, perl = TRUE))[[1L]]
  sheet_names <- .pex_xml_decode(.pex_xml_attr(tags, "name"))
  ids <- .pex_xml_attr(tags, "[A-Za-z0-9_]+:id")
  rels <- read("xl/_rels/workbook.xml.rels")
  rtags <- if (is.null(rels)) character() else
    regmatches(rels, gregexpr("<Relationship\\b[^>]*>", rels, perl = TRUE))[[1L]]
  rel_id <- .pex_xml_attr(rtags, "Id")
  target <- .pex_xml_attr(rtags, "Target")
  part <- function(t) ifelse(startsWith(t, "/"), substring(t, 2L), paste0("xl/", t))
  path <- part(target[match(ids, rel_id)])
  shared <- target[grepl("/sharedStrings$", .pex_xml_attr(rtags, "Type"))]
  shared <- if (length(shared)) part(shared[1L]) else "xl/sharedStrings.xml"
  strings <- if (shared %in% listing$Name) .pex_xlsx_strings(read(shared)) else character()
  list(names = sheet_names, paths = path, strings = strings, workbook = workbook, read = read)
}

# The value of the attribute `name` (a regular expression) in each tag, or NA.
.pex_xml_attr <- function(tags, name) {
  if (length(tags) == 0L) return(character())
  m <- regmatches(tags, regexec(paste0("\\s", name, "\\s*=\\s*([\"'])(.*?)\\1"), tags,
                                perl = TRUE))
  vapply(m, function(g) if (length(g) == 3L) g[3L] else NA_character_, character(1))
}

# XML text with its character references, its five entities and Excel's
# _xHHHH_ escapes of control characters decoded (_x005F_ keeps an escape as
# text, as matches do not overlap).
.pex_xml_decode <- function(x) {
  if (length(x) == 0L) return(x)
  code <- function(m, from, base) {
    out <- intToUtf8(strtoi(substring(m, from, nchar(m) - 1L), base), multiple = TRUE)
    out[is.na(out)] <- ""
    out
  }
  x <- .pex_sub_each(x, "&#[xX][0-9A-Fa-f]+;", \(m) code(m, 4L, 16L))
  x <- .pex_sub_each(x, "&#[0-9]+;", \(m) code(m, 3L, 10L))
  entities <- c(lt = "<", gt = ">", quot = "\"", apos = "'", amp = "&")
  for (nm in names(entities)) x <- gsub(paste0("&", nm, ";"), entities[[nm]], x, fixed = TRUE)
  .pex_sub_each(x, "_x[0-9A-Fa-f]{4}_", function(m) {
    out <- intToUtf8(strtoi(substring(m, 3L, 6L), 16L), multiple = TRUE)
    out[is.na(out)] <- ""
    out
  })
}

# `x` with each match of `pattern` replaced by fun(matches).
.pex_sub_each <- function(x, pattern, fun) {
  m <- gregexpr(pattern, x, perl = TRUE)
  hit <- vapply(m, \(g) g[1L] != -1L, logical(1))
  if (!any(hit)) return(x)
  y <- x[hit]
  regmatches(y, m[hit]) <- lapply(regmatches(y, m[hit]), fun)
  x[hit] <- y
  x
}

# The shared strings of a workbook, without their phonetic guides.
.pex_xlsx_strings <- function(xml) {
  si <- regmatches(xml, gregexpr("(?s)<si\\b[^>]*/>|<si\\b[^>]*>.*?</si>", xml,
                                 perl = TRUE))[[1L]]
  si <- gsub("(?s)<rPh\\b.*?</rPh>", "", si, perl = TRUE)
  vapply(si, .pex_xlsx_runs, character(1), USE.NAMES = FALSE)
}

# The text of a string's runs, joined.
.pex_xlsx_runs <- function(x) {
  t <- regmatches(x, gregexpr("(?s)<t\\b[^>]*>.*?</t>", x, perl = TRUE))[[1L]]
  .pex_xml_decode(paste(sub("(?s)^<t\\b[^>]*>(.*)</t>$", "\\1", t, perl = TRUE), collapse = ""))
}

# A sheet's cells as a table of text (see .pex_xlsx_read()).
.pex_xlsx_table <- function(xml, strings) {
  cells <- .pex_xlsx_values(xml, strings)
  if (length(cells$ref) == 0L) return(data.frame())
  letters <- sub("[0-9]+$", "", cells$ref)
  rows <- as.integer(sub("^[A-Za-z]+", "", cells$ref))
  u <- unique(letters)
  col_of <- vapply(u, function(l) {
    d <- utf8ToInt(toupper(l)) - 64L
    sum(d * 26^(rev(seq_along(d)) - 1L))
  }, numeric(1))
  cols <- col_of[match(letters, u)]
  ur <- sort(unique(rows))
  uc <- sort(unique(cols))
  m <- matrix(NA_character_, length(ur), length(uc))
  m[cbind(match(rows, ur), match(cols, uc))] <- cells$value
  header <- trimws(m[1L, ])
  body <- m[-1L, , drop = FALSE]
  named <- !is.na(header) & nzchar(header)
  header[!named] <- paste0("V", which(!named))
  df <- as.data.frame(body, stringsAsFactors = FALSE)
  names(df) <- header
  df
}

# A sheet's cells that hold a value: their references (`ref`, such as "C5")
# and values as text (`value`): numbers as the shortest text that reads back
# as the same number, the last value a formula computed, TRUE and FALSE as
# such; errors and empty cells are left out. `number` says which values were
# numbers in the sheet.
.pex_xlsx_values <- function(xml, strings) {
  none <- list(ref = character(0), value = character(0), number = logical(0))
  data <- regmatches(xml, regexpr("(?s)<sheetData\\b[^>]*>.*</sheetData>", xml, perl = TRUE))
  if (length(data) == 0L) return(none)
  cells <- regmatches(data, gregexpr("(?s)<c\\b[^>]*/>|<c\\b[^>]*>.*?</c>", data,
                                     perl = TRUE))[[1L]]
  if (length(cells) == 0L) return(none)
  start <- sub("(?s)^(<c\\b[^>]*?)/?>.*$", "\\1", cells, perl = TRUE)
  ref <- .pex_xml_attr(start, "r")
  if (anyNA(ref)) ref <- .pex_xlsx_refs(data)
  type <- .pex_xml_attr(start, "t")
  type[is.na(type)] <- "n"
  v <- rep(NA_character_, length(cells))
  has_v <- grepl("<v[ >]", cells, perl = TRUE)
  v[has_v] <- sub("(?s)^.*?<v[^>]*>(.*?)</v>.*$", "\\1", cells[has_v], perl = TRUE)
  inline <- type == "inlineStr"
  v[inline] <- vapply(cells[inline], .pex_xlsx_runs, character(1), USE.NAMES = FALSE)
  s <- type == "s" & !is.na(v)
  v[s] <- strings[suppressWarnings(as.integer(v[s])) + 1L]
  b <- type == "b" & !is.na(v)
  v[b] <- ifelse(v[b] == "1", "TRUE", "FALSE")
  v[type == "e"] <- NA_character_
  plain <- type %in% c("str", "d")
  v[plain] <- .pex_xml_decode(v[plain])
  num <- type == "n" & !is.na(v)
  x <- suppressWarnings(as.numeric(v[num]))
  v[num] <- ifelse(is.finite(x), .pex_num_text(x), v[num])
  filled <- !is.na(v) & nzchar(v)
  list(ref = toupper(ref[filled]), value = v[filled], number = num[filled])
}

# Cell references of a sheet whose cells do not give them: each row's number
# (its own, or one after the last) and each cell's place in its row.
.pex_xlsx_refs <- function(data) {
  rows <- regmatches(data, gregexpr("(?s)<row\\b[^>]*/>|<row\\b[^>]*>.*?</row>", data,
                                    perl = TRUE))[[1L]]
  last <- 0L
  unlist(lapply(rows, function(r) {
    n <- suppressWarnings(as.integer(.pex_xml_attr(sub("(?s)>.*$", ">", r, perl = TRUE), "r")))
    last <<- if (is.na(n)) last + 1L else n
    cells <- regmatches(r, gregexpr("(?s)<c\\b[^>]*/>|<c\\b[^>]*>.*?</c>", r, perl = TRUE))[[1L]]
    start <- sub("(?s)^(<c\\b[^>]*?)/?>.*$", "\\1", cells, perl = TRUE)
    given <- .pex_xml_attr(start, "r")
    col <- 0L
    vapply(seq_along(cells), function(j) {
      if (!is.na(given[j])) {
        col <<- .pex_xlsx_col(sub("[0-9]+$", "", given[j]))
        return(given[j])
      }
      col <<- col + 1L
      paste0(.pex_xlsx_columns(col), last)
    }, character(1))
  }))
}

# A column's number from its letters.
.pex_xlsx_col <- function(l) {
  d <- utf8ToInt(toupper(l)) - 64L
  as.integer(sum(d * 26^(rev(seq_along(d)) - 1L)))
}

# A table file, CSV or Excel (its first sheet).
.pex_read_table_file <- function(path, fn, label = basename(path)) {
  ext <- tolower(sub("^.*[.]", "", label))
  if (ext == "xlsx") {
    tabs <- .pex_xlsx_read(path, \(nm) seq_along(nm) == 1L, fn, label)
    return(if (length(tabs)) tabs[[1L]] else data.frame())
  }
  if (ext %in% c("xls", "ods")) {
    stop(fn, "(): '", label, "' is a .", ext, " file: save it as .xlsx or .csv to read it.",
         call. = FALSE)
  }
  .pex_read_csv_file(path, fn, label)
}

# heemod's tabular files ------------------------------------------------------------

#' Read a model from heemod's tabular files
#'
#' Translates a Markov model written in heemod's tabular input files
#' (Filipovic-Pierucci et al. 2017) into a PExEasy model: the reference file,
#' which lists the others; the states file (`.model`, `.state`, the values,
#' and `.discount.<value>` columns); the transitions file (`.model`, `from`,
#' `to`, `prob`); and, when listed, the parameters file (`parameter`, `value`,
#' `low`, `high`, `psa`), the options file (`cost`, `effect`, `init`,
#' `method`, `base`, `cycles`, `n`), a demographics file and a folder of data
#' frames. Files may be CSV or Excel (`.xlsx`).
#'
#' heemod's `model_time` (and `markov_cycle`) is PExEasy's `cycle`,
#' `state_time` is `cycle_in_state`, and each cycle is read as a year, so
#' rates per cycle stay as they are. The value named by the `cost` option
#' becomes the cost category and the `effect` value the utility, with the
#' values they are made of written out; their `.discount` rates become the
#' discount rates, applied from the start of the model as heemod's
#' `discount()` does. Method `"beginning"` is the start-of-cycle correction,
#' `"end"` the end, `"life-table"` the trapezoid. Parameters given as numbers
#' are parameters, with their one-way ranges and PSA distributions;
#' parameters given as formulas are calculations, and their one-way ranges
#' become two scenarios each. heemod's `look_up()` on one number, or on one
#' number and one text column whose text a formula picks with `ifelse()`,
#' becomes `lookup()` tables; `rescale_prob()`, `rate_to_prob()`,
#' `or_to_prob()`, `rr_to_prob()` and `combine_probs()` are rewritten for
#' PExEasy's functions; `dispatch_strategy()` is resolved in each strategy's
#' transitions and values. A demographics file becomes subgroups weighted by
#' its `.weights`. PExEasy gives costs and QALYs per person, heemod's totals
#' are for the people of `init`.
#'
#' What cannot be translated is kept as written, so that the model's checks
#' point to it, and named in a warning: PSA distributions whose mean differs
#' from the base case (PExEasy centres a distribution on the parameter's
#' value), binomial and Poisson draws (taken as a beta and a gamma of the
#' same mean and standard error), heemod's survival functions, `get_who_mr()`
#' and text values.
#'
#' @param path The reference file, a folder holding one (named
#'   `REFERENCE.csv` or `REFERENCE.xlsx`), or the paths of all the files with
#'   the reference among them.
#' @return A `pex_model`.
#' @references Filipovic-Pierucci A, Zarca K, Durand-Zaleski I (2017). Markov
#'   models for health economic evaluation: the R package heemod. arXiv
#'   1702.03252.
#' @seealso [pex_read_xlsx()] and [pex_read_csv()] for PExEasy's own files.
#' @export
pex_read_heemod <- function(path) {
  fn <- "pex_read_heemod"
  .pex_check_paths(path, fn, "path")
  is_ref <- function(f) grepl("^reference", tolower(basename(f)))
  if (length(path) == 1L) {
    base <- if (dir.exists(path)) path else dirname(path)
    reference <- if (dir.exists(path)) {
      ref <- list.files(path, full.names = TRUE)
      ref <- ref[is_ref(ref) & grepl("[.](csv|xlsx)$", tolower(ref))]
      if (length(ref) == 0L) stop(fn, "(): the folder has no reference file.", call. = FALSE)
      ref[1L]
    } else {
      path
    }
    out <- .pex_heemod_import(reference, base = base, fn = fn)
  } else {
    ref <- path[is_ref(path)]
    if (length(ref) == 0L) stop(fn, "(): no reference file among the files.", call. = FALSE)
    out <- .pex_heemod_import(ref[1L], files = path, names = basename(path), fn = fn)
  }
  if (length(out$notes)) {
    warning(fn, "(): ", paste(out$notes, collapse = "\n"), call. = FALSE)
  }
  out$model
}

# heemod's tabular files as a PExEasy model and its notes. Files are found
# next to the reference (`base`, in R) or by their names among those given
# (`files`, `names`: uploads, whose folders are not known).
.pex_heemod_import <- function(reference, base = NULL, files = NULL, names = NULL, fn) {
  notes <- character()
  note <- function(...) notes <<- c(notes, paste0(...))
  ref_label <- if (is.null(names)) basename(reference) else names[match(reference, files)]
  ref <- .pex_read_table_file(reference, fn, ref_label)
  if (!all(c("data", "file") %in% names(ref))) {
    stop(fn, "(): the reference file needs the columns 'data' and 'file'.", call. = FALSE)
  }
  ref <- ref[nzchar(trimws(ref$data)), , drop = FALSE]
  entry <- function(kind) {
    f <- trimws(ref$file[ref$data == kind])
    if (length(f) && nzchar(f[1L])) f[1L] else NULL
  }
  used <- ref_label
  find <- function(f) {
    if (!is.null(base)) {
      p <- file.path(base, f)
      return(if (file.exists(p) && !dir.exists(p)) p)
    }
    i <- match(tolower(basename(f)), tolower(names))
    if (is.na(i)) NULL else files[i]
  }
  read <- function(kind, required = FALSE) {
    f <- entry(kind)
    if (is.null(f)) {
      if (required) stop(fn, "(): the reference file lists no '", kind, "' file.", call. = FALSE)
      return(NULL)
    }
    p <- find(f)
    if (is.null(p)) {
      if (required) stop(fn, "(): the '", kind, "' file '", f, "' was not found.", call. = FALSE)
      note("The ", kind, " file '", f, "' was not found, so it was left out.")
      return(NULL)
    }
    used <<- c(used, basename(f))
    df <- .pex_read_table_file(p, fn, basename(f))
    df <- df[, !grepl("^[.]comment", names(df)), drop = FALSE]
    keep <- apply(df, 1L, \(r) any(!is.na(r) & nzchar(trimws(r))))
    df[keep, , drop = FALSE]
  }
  st <- read("state", TRUE)
  tm <- read("tm", TRUE)
  pr <- read("parameters")
  op <- read("options")
  dm <- read("demographics")
  for (k in setdiff(ref$data, c("state", "tm", "parameters", "options", "demographics",
                                "data", "output"))) {
    note("The reference file's '", k, "' entry is not read by PExEasy.")
  }
  need <- function(df, cols, what) {
    miss <- setdiff(cols, names(df))
    if (length(miss)) {
      stop(fn, "(): the ", what, " file has no column '", miss[1L], "'.", call. = FALSE)
    }
  }
  need(st, ".state", "states")
  need(tm, c("from", "to", "prob"), "transitions")

  # Data frames for look_up(): the files of the data folder, or the other
  # uploads.
  data_frames <- list()
  folder <- entry("data")
  data_paths <- if (!is.null(base) && !is.null(folder) && dir.exists(file.path(base, folder))) {
    list.files(file.path(base, folder), full.names = TRUE)
  } else if (is.null(base)) {
    files[!tolower(names) %in% tolower(used)]
  } else {
    character()
  }
  data_labels <- if (is.null(base)) names[match(data_paths, files)] else basename(data_paths)
  for (j in seq_along(data_paths)) {
    if (!grepl("[.](csv|xlsx)$", tolower(data_labels[j]))) next
    data_frames[[sub("[.][^.]*$", "", data_labels[j])]] <-
      .pex_read_table_file(data_paths[j], fn, data_labels[j])
  }

  # Options.
  opt <- list()
  if (!is.null(op)) {
    need(op, c("option", "value"), "options")
    op <- op[nzchar(trimws(op$option)), , drop = FALSE]
    opt <- stats::setNames(as.list(trimws(op$value)), trimws(op$option))
  }
  extra <- setdiff(names(opt), c("cost", "effect", "init", "method", "base", "cycles", "n",
                                 "num_cores"))
  if (length(extra)) note("Options not read: ", paste(extra, collapse = ", "), ".")

  strategies <- unique(c(if (".model" %in% names(st)) st$.model,
                         if (".model" %in% names(tm)) tm$.model))
  strategies <- strategies[!is.na(strategies) & nzchar(strategies)]
  if (length(strategies) == 0L) strategies <- "Strategy"
  # As heemod reads them, a state or a move given once is the same in every
  # strategy, whatever its .model; one given once for each strategy is that
  # strategy's own.
  once <- function(key, what) {
    n <- as.vector(table(key)[key])
    bad <- n > 1L & n < length(strategies)
    if (any(bad)) {
      stop(fn, "(): the ", what, " file gives '", gsub("\r", "' to '", key[bad][1L]),
           "' for some strategies only: give it once for all strategies or once for each.",
           call. = FALSE)
    }
    n == 1L | !".model" %in% names(if (what == "states") st else tm)
  }
  states <- unique(trimws(st$.state))
  st_once <- once(trimws(st$.state), "states")
  tm_once <- once(paste(trimws(tm$from), trimws(tm$to), sep = "\r"), "transitions")
  value_cols <- setdiff(names(st), c(".model", ".state"))
  discount_cols <- value_cols[startsWith(value_cols, ".discount.")]
  value_cols <- setdiff(value_cols, discount_cols)
  rates <- stats::setNames(rep(NA_real_, length(value_cols)), value_cols)
  for (d in discount_cols) {
    r <- suppressWarnings(as.numeric(st[[d]]))
    r <- r[!is.na(r)]
    v <- sub("^[.]discount[.]", "", d)
    if (length(r) && v %in% value_cols) rates[[v]] <- r[1L]
  }

  # Parameters: numbers or formulas, their ranges and distributions.
  number <- function(t) {
    e <- tryCatch(str2lang(t), error = function(e) NULL)
    if (is.null(e)) NA_real_ else .pex_heemod_number(e)
  }
  par_rows <- list()
  calc_rows <- list()
  scen_rows <- list()
  dir_rows <- list()
  defs <- list()
  text_helpers <- character()
  if (!is.null(pr)) {
    need(pr, c("parameter", "value"), "parameters")
    col <- function(n) if (n %in% names(pr)) pr[[n]] else rep(NA_character_, nrow(pr))
    low <- col("low")
    high <- col("high")
    psa <- col("psa")
    source <- paste0("heemod's parameters file ", basename(entry("parameters")))
    for (i in seq_len(nrow(pr))) {
      nm <- trimws(pr$parameter[i])
      v <- trimws(pr$value[i])
      has_psa <- !is.na(psa[i]) && nzchar(trimws(psa[i]))
      if (grepl("+", nm, fixed = TRUE)) {
        parts <- trimws(strsplit(nm, "+", fixed = TRUE)[[1L]])
        counts <- if (has_psa) .pex_heemod_multinomial(psa[i]) else NULL
        if (is.null(counts) || length(counts) != length(parts)) {
          note("The multinomial '", nm, "' could not be read, so it was left out.")
          next
        }
        for (k in seq_along(parts)) {
          par_rows[[length(par_rows) + 1L]] <- data.frame(
            name = parts[k], value = counts[k] / sum(counts), dist = "dirichlet", se = NA_real_,
            min = NA_real_, max = NA_real_, dsa_low = NA_real_, dsa_high = NA_real_,
            source = source)
          dir_rows[[length(dir_rows) + 1L]] <- data.frame(group = paste(parts, collapse = "_"),
                                                          parameter = parts[k], count = counts[k])
        }
        next
      }
      val <- number(v)
      lo <- number(low[i])
      hi <- number(high[i])
      if (is.finite(val)) {
        dist <- if (has_psa) .pex_heemod_psa(psa[i], val, nm, note) else list(dist = "fixed")
        par_rows[[length(par_rows) + 1L]] <- data.frame(
          name = nm, value = val, dist = dist$dist, se = dist$se %||% NA_real_,
          min = dist$min %||% NA_real_, max = dist$max %||% NA_real_,
          dsa_low = if (is.finite(lo) && is.finite(hi)) lo else NA_real_,
          dsa_high = if (is.finite(lo) && is.finite(hi)) hi else NA_real_, source = source)
      } else {
        defs[[nm]] <- v
        calc_rows[[length(calc_rows) + 1L]] <- data.frame(name = nm, description = "",
                                                          expression = v)
        if (is.finite(lo) && is.finite(hi)) {
          for (b in c(low[i], high[i])) {
            scen_rows[[length(scen_rows) + 1L]] <- data.frame(
              scenario = paste(nm, "=", trimws(b)), input = nm, value = trimws(b))
          }
        }
        if (has_psa) {
          note("'", nm, "' is a formula, so its PSA distribution (", psa[i], ") was left out: ",
               "make it a parameter to draw it.")
        }
      }
    }
  }
  pars <- if (length(par_rows)) do.call(rbind, par_rows) else NULL
  calcs <- if (length(calc_rows)) do.call(rbind, calc_rows) else NULL

  # Formulas: heemod's names and functions in PExEasy's terms.
  tables <- list()
  translate <- function(text, strategy = NULL) {
    e <- tryCatch(str2lang(text), error = function(err) NULL)
    if (is.null(e)) {
      note("'", text, "' is not a formula PExEasy can read.")
      return(text)
    }
    out <- .pex_heemod_walk(e, list(strategy = strategy, defs = defs, data = data_frames,
                                    tables = function(nm, df) tables[[nm]] <<- df,
                                    helper = function(nm) text_helpers <<- union(text_helpers,
                                                                                 nm),
                                    note = note))
    if (identical(out, e)) text else paste(deparse(out, width.cutoff = 500L), collapse = " ")
  }
  if (!is.null(calcs)) calcs$expression <- vapply(calcs$expression, translate, "",
                                                  USE.NAMES = FALSE)

  # Transitions, for each strategy.
  tm_strategy <- if (".model" %in% names(tm)) tm$.model else rep(NA_character_, nrow(tm))
  trans <- do.call(rbind, lapply(seq_len(nrow(tm)), function(i) {
    who <- if (tm_once[i] || is.na(tm_strategy[i]) || !nzchar(tm_strategy[i])) strategies
           else tm_strategy[i]
    do.call(rbind, lapply(who, function(s) {
      p <- trimws(tm$prob[i])
      data.frame(strategy = s, from = trimws(tm$from[i]), to = trimws(tm$to[i]),
                 expression = if (identical(p, "C")) "C" else translate(p, s))
    }))
  }))

  # The cost and effect of each state, written out from the values.
  expand_value <- function(what, s, k) {
    text <- opt[[what]]
    if (is.null(text) || !nzchar(text)) return(NULL)
    rows <- st[trimws(st$.state) == k & (st_once | st$.model %in% s), , drop = FALSE]
    if (nrow(rows) == 0L) return(NULL)
    vals <- lapply(value_cols, function(v) {
      e <- tryCatch(str2lang(trimws(rows[[v]][1L])), error = function(err) NULL)
      if (is.call(e) && identical(e[[1L]], as.symbol("discount"))) {
        r <- if (length(e) >= 3L) .pex_heemod_number(e[[3L]]) else NA_real_
        if (is.finite(r) && is.na(rates[[v]])) rates[[v]] <<- r
        e <- e[[2L]]
      }
      e
    })
    names(vals) <- value_cols
    e <- str2lang(text)
    seen <- character()
    for (depth in seq_len(length(value_cols) + 1L)) {
      hit <- intersect(all.names(e), value_cols)
      if (length(hit) == 0L) break
      seen <- union(seen, hit)
      e <- .pex_substitute_symbols(e, lapply(vals[hit], \(x) if (is.null(x)) 0 else call("(", x)))
    }
    if (is.call(e) && identical(e[[1L]], as.symbol("("))) e <- e[[2L]]
    list(text = translate(paste(deparse(e, width.cutoff = 500L), collapse = " "), s), used = seen)
  }
  cost_name <- if (!is.null(opt$cost) && grepl("^[A-Za-z][A-Za-z0-9_.]*$", opt$cost) &&
                   !opt$cost %in% c("utility", "qaly")) opt$cost else "cost"
  sv_rows <- list()
  used_cost <- used_effect <- character()
  for (s in strategies) for (k in states) {
    for (what in c("cost", "effect")) {
      x <- expand_value(what, s, k)
      if (is.null(x) || identical(x$text, "0")) next
      if (what == "cost") used_cost <- union(used_cost, x$used)
      else used_effect <- union(used_effect, x$used)
      sv_rows[[length(sv_rows) + 1L]] <- data.frame(
        strategy = s, state = k, value = if (what == "cost") cost_name else "utility",
        expression = x$text)
    }
  }
  if (is.null(opt$cost)) note("The options name no cost, so costs are 0.")
  if (is.null(opt$effect)) note("The options name no effect, so QALYs are 0.")
  rate_of <- function(used, what) {
    r <- unique(rates[used][!is.na(rates[used])])
    if (length(r) > 1L) {
      note("The values that make up the ", what, " have different discount rates; ",
           format(r[1L]), " was used.")
    }
    if (length(r)) r[1L] else 0
  }

  # States: the starting shares, and a death state.
  init <- if (!is.null(opt$init)) {
    suppressWarnings(as.numeric(strsplit(gsub("^c\\(|\\)$", "", opt$init), ",")[[1L]]))
  }
  if (is.null(init) || length(init) != length(states) || anyNA(init) || sum(init) <= 0) {
    if (!is.null(init)) note("The 'init' option does not give one number per state, so ",
                             "everyone starts in ", states[1L], ".")
    init <- c(1, rep(0, length(states) - 1L))
  }
  zero_values <- function(k) {
    rows <- st[trimws(st$.state) == k, value_cols, drop = FALSE]
    all(vapply(unlist(rows), \(x) isTRUE(number(x) == 0), logical(1)))
  }
  absorbing <- function(k) {
    out <- trans[trans$from == k, , drop = FALSE]
    all(out$to == k) || all(out$to[out$expression != "0"] == k)
  }
  dead <- vapply(states, function(k) {
    absorbing(k) && (grepl("^(dead|death|died|deceased)$", tolower(k)) || zero_values(k))
  }, logical(1))

  method <- opt$method %||% "life-table"
  correction <- c(beginning = "start", end = "end", `life-table` = "trapezoid")[method]
  if (is.na(correction)) {
    note("Method '", method, "' has no match in PExEasy; the trapezoid correction was used.")
    correction <- "trapezoid"
  }
  cycles <- suppressWarnings(as.integer(opt$cycles %||% NA))
  if (is.na(cycles)) {
    note("The options give no number of cycles: heemod's default, 1, was used.")
    cycles <- 1L
  }
  settings <- list(cycle_length = 1, n_cycles = cycles,
                   discount_costs = rate_of(used_cost, "cost"),
                   discount_effects = rate_of(used_effect, "effect"),
                   discount_timing = "start", correction = unname(correction))
  if (!is.null(opt$base) && opt$base %in% strategies) settings$comparator <- opt$base
  analysis <- list()
  n <- suppressWarnings(as.integer(opt$n %||% NA))
  if (!is.na(n) && n > 0L) analysis$psa_samples <- n

  # Text used only to pick a look-up table is dropped, as PExEasy's formulas
  # hold numbers.
  if (!is.null(calcs) && length(text_helpers)) {
    other <- unlist(lapply(c(calcs$expression[!calcs$name %in% text_helpers],
                             trans$expression,
                             if (length(sv_rows)) vapply(sv_rows, `[[`, "", "expression")),
                           \(t) tryCatch(all.names(str2lang(t)), error = function(e) character())))
    drop <- setdiff(text_helpers, other)
    if (length(drop)) {
      calcs <- calcs[!calcs$name %in% drop, , drop = FALSE]
      note(paste(drop, collapse = ", "), ", text used only to choose a look-up table, ",
           "was folded into the look-ups.")
    }
  }

  # Names that PExEasy keeps for itself are renamed everywhere.
  clash <- intersect(c(pars$name, calcs$name), .pex_reserved_names())
  rename <- function(text) if (length(clash)) .pex_rename_symbols(text, map) else text
  if (length(clash)) {
    map <- stats::setNames(paste0(clash, "_value"), clash)
    note("Renamed, as PExEasy uses these names: ", paste(clash, collapse = ", "), ".")
    if (!is.null(pars)) pars$name <- ifelse(pars$name %in% clash, map[pars$name], pars$name)
    if (!is.null(calcs)) {
      calcs$name <- ifelse(calcs$name %in% clash, map[calcs$name], calcs$name)
      calcs$expression <- vapply(calcs$expression, rename, "", USE.NAMES = FALSE)
    }
    trans$expression <- vapply(trans$expression, rename, "", USE.NAMES = FALSE)
    for (j in seq_along(scen_rows)) {
      if (scen_rows[[j]]$input %in% clash) scen_rows[[j]]$input <- map[[scen_rows[[j]]$input]]
    }
    for (j in seq_along(dir_rows)) {
      p <- dir_rows[[j]]$parameter
      if (p %in% clash) dir_rows[[j]]$parameter <- map[[p]]
    }
    sv_rows <- lapply(sv_rows, function(r) {
      r$expression <- rename(r$expression)
      r
    })
  }

  label <- if (!is.null(base)) basename(normalizePath(base, mustWork = FALSE)) else "heemod"
  x <- list(
    type = "markov",
    name = paste0(label, " (imported from heemod)"),
    description = paste0("Imported from heemod's tabular files: ", paste(used, collapse = ", "),
                         "."),
    settings = settings, analysis_settings = analysis,
    states = data.frame(name = states, initial = init / sum(init), dead = unname(dead)),
    strategies = data.frame(name = strategies),
    cost_categories = data.frame(name = cost_name),
    parameters = pars, calculations = calcs,
    tables = if (length(tables)) {
      do.call(rbind, lapply(names(tables), \(t) data.frame(name = t, x = tables[[t]]$x,
                                                           y = tables[[t]]$y)))
    },
    dirichlet = if (length(dir_rows)) do.call(rbind, dir_rows),
    transitions = trans,
    state_values = if (length(sv_rows)) do.call(rbind, sv_rows),
    scenarios = if (length(scen_rows)) do.call(rbind, scen_rows))
  model <- .pex_list_model(x[!vapply(x, is.null, TRUE)], fn)
  if (!is.null(dm)) {
    cols <- setdiff(names(dm), ".weights")
    w <- if (".weights" %in% names(dm)) suppressWarnings(as.numeric(dm$.weights))
    data <- as.data.frame(lapply(dm[cols], \(v) suppressWarnings(as.numeric(v))),
                          check.names = FALSE)
    model <- tryCatch(pex_set_subgroups(model, data, weights = w), error = function(e) {
      note("The demographics file could not become subgroups: ",
           sub("^pex_set_subgroups\\(\\): ", "", conditionMessage(e)))
      model
    })
  }
  list(model = model, notes = notes)
}

# What every import of heemod's files should know, which the app shows.
.pex_heemod_note <- paste("PExEasy gives costs and QALYs per person; heemod's totals are for",
                          "the people of 'init' (1,000 by default). Each heemod cycle is read",
                          "as one year.")

# The model of uploaded files (the app's import, D322): heemod's tabular
# files when one of them is a reference file, else a PExEasy workbook or its
# sheets as CSV files. A list of the model and the notes for the user, the
# warnings of reading it among them.
.pex_import_files <- function(paths, names) {
  fn <- "import"
  ext <- tolower(sub("^.*[.]", "", names))
  bad <- names[!ext %in% c("csv", "xlsx")]
  if (length(bad)) {
    stop(fn, "(): only Excel (.xlsx) and CSV files can be imported, not '", bad[1L], "'.",
         call. = FALSE)
  }
  notes <- character()
  out <- withCallingHandlers({
    ref <- grepl("^reference", tolower(names))
    if (any(ref)) {
      .pex_heemod_import(paths[ref][1L], files = paths, names = names, fn = fn)
    } else if (length(paths) == 1L && ext == "xlsx") {
      keep <- function(nm) tolower(nm) %in% tolower(c("About", "Settings", .pex_sections))
      list(model = .pex_model_from_tables(.pex_xlsx_read(paths, keep, fn, names), fn))
    } else {
      if (any(ext == "xlsx")) {
        stop(fn, "(): import one workbook on its own, or CSV files.", call. = FALSE)
      }
      tables <- Map(function(p, n) .pex_read_csv_file(p, fn, n), paths, names)
      names(tables) <- sub("[.][^.]*$", "", names)
      list(model = .pex_model_from_tables(tables, fn))
    }
  }, warning = function(w) {
    notes <<- c(notes, sub("^import\\(\\): ", "", conditionMessage(w)))
    invokeRestart("muffleWarning")
  })
  list(model = out$model, notes = c(out$notes, notes),
       heemod = any(grepl("^reference", tolower(names))))
}

# A number from a formula of numbers (+, -, *, /, ^, exp, log, sqrt and
# brackets), never evaluating the text, or NA.
.pex_heemod_number <- function(e) {
  if (is.numeric(e) && length(e) == 1L) return(as.double(e))
  if (!is.call(e) || !is.symbol(e[[1L]])) return(NA_real_)
  f <- as.character(e[[1L]])
  a <- if (length(e) >= 2L) .pex_heemod_number(e[[2L]]) else NA_real_
  if (f == "(" && length(e) == 2L) return(a)
  if (f %in% c("+", "-") && length(e) == 2L) return(if (f == "-") -a else a)
  if (f %in% c("exp", "log", "sqrt") && length(e) == 2L) return(match.fun(f)(a))
  if (f %in% c("+", "-", "*", "/", "^") && length(e) == 3L) {
    b <- .pex_heemod_number(e[[3L]])
    return(switch(f, `+` = a + b, `-` = a - b, `*` = a * b, `/` = a / b, `^` = a^b))
  }
  NA_real_
}

# The counts of a PSA's multinomial(...), or NULL.
.pex_heemod_multinomial <- function(text) {
  e <- tryCatch(str2lang(text), error = function(err) NULL)
  if (!is.call(e) || !identical(e[[1L]], as.symbol("multinomial")) || length(e) < 3L) {
    return(NULL)
  }
  counts <- vapply(as.list(e)[-1L], .pex_heemod_number, numeric(1))
  if (anyNA(counts) || any(counts <= 0)) NULL else counts
}

# A heemod PSA distribution as PExEasy's, centred on the parameter's value
# `value`: a list of dist, se, min and max.
.pex_heemod_psa <- function(text, value, name, note) {
  e <- tryCatch(str2lang(text), error = function(err) NULL)
  f <- if (is.call(e) && is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
  forms <- list(normal = function(mean, sd) NULL, lognormal = function(mean, sd, meanlog, sdlog)
    NULL, gamma = function(mean, sd) NULL, binomial = function(prob, size) NULL,
    beta = function(shape1, shape2) NULL, triangle = function(lower, upper, peak) NULL,
    poisson = function(mean) NULL)
  if (!f %in% names(forms)) {
    note("The PSA distribution of '", name, "' (", text, ") has no match in PExEasy, so it ",
         "is fixed.")
    return(list(dist = "fixed"))
  }
  m <- tryCatch(match.call(forms[[f]], e), error = function(err) NULL)
  a <- if (is.null(m)) list() else lapply(as.list(m)[-1L], .pex_heemod_number)
  centre <- function(mean) {
    if (is.finite(mean) && abs(mean - value) > 1e-9 * max(1, abs(value))) {
      note("The PSA of '", name, "' is centred on its value, ", format(value), ", not on ",
           "heemod's ", format(signif(mean, 6)), ".")
    }
  }
  out <- switch(f,
    normal = {
      centre(a$mean %||% NA)
      list(dist = "normal", se = a$sd)
    },
    gamma = {
      centre(a$mean %||% NA)
      list(dist = "gamma", se = a$sd)
    },
    lognormal = {
      sdlog <- a$sdlog %||% sqrt(log(1 + (a$sd %||% NA)^2 / (a$mean %||% NA)^2))
      meanlog <- a$meanlog %||% (log(a$mean %||% NA) - sdlog^2 / 2)
      centre(exp(meanlog))
      list(dist = "lognormal", se = sdlog)
    },
    binomial = {
      p <- a$prob %||% NA
      centre(p)
      note("The binomial draw of '", name, "' is taken as a beta of the same mean and ",
           "standard error.")
      list(dist = "beta", se = sqrt(p * (1 - p) / (a$size %||% NA)))
    },
    beta = {
      s1 <- a$shape1 %||% NA
      s2 <- a$shape2 %||% NA
      centre(s1 / (s1 + s2))
      list(dist = "beta", se = sqrt(s1 * s2 / ((s1 + s2)^2 * (s1 + s2 + 1))))
    },
    triangle = {
      lo <- a$lower %||% NA
      hi <- a$upper %||% NA
      centre(a$peak %||% (lo + hi) / 2)
      list(dist = "triangular", min = lo, max = hi)
    },
    poisson = {
      centre(a$mean %||% NA)
      note("The Poisson draw of '", name, "' is taken as a gamma of the same mean and ",
           "standard error.")
      list(dist = "gamma", se = sqrt(a$mean %||% NA))
    })
  bad <- vapply(out[c("se", "min", "max")], \(x) !is.null(x) && !is.finite(x), logical(1))
  if (any(bad)) {
    note("The PSA distribution of '", name, "' (", text, ") could not be read, so it is fixed.")
    return(list(dist = "fixed"))
  }
  out
}

# An expression with the symbols named in `map` replaced by its values.
.pex_substitute_symbols <- function(e, map) {
  if (is.symbol(e)) {
    nm <- as.character(e)
    return(if (nzchar(nm) && nm %in% names(map)) map[[nm]] else e)
  }
  if (!is.call(e)) return(e)
  for (i in seq_along(e)[-1L]) {
    if (!is.null(e[[i]])) e[[i]] <- .pex_substitute_symbols(e[[i]], map)
  }
  e
}

# heemod's survival functions, which have no match in PExEasy's formulas.
.pex_heemod_survival <- c("define_survival", "define_spline_survival", "define_surv_table",
                          "define_survival_cure", "compute_surv", "join", "mix", "pool",
                          "project", "apply_af", "apply_shift", "add_hazards", "set_covariates",
                          "get_who_mr")

# A heemod formula in PExEasy's terms (see pex_read_heemod()); `ctx` holds the
# strategy (or NULL), the parameters' formulas, the data frames, and functions
# that keep the look-up tables, mark text helpers and record notes.
.pex_heemod_walk <- function(e, ctx) {
  rename <- c(model_time = "cycle", markov_cycle = "cycle", state_time = "cycle_in_state",
              state_cycle = "cycle_in_state")
  walk <- function(e) {
    if (is.symbol(e)) {
      nm <- as.character(e)
      return(if (nzchar(nm) && nm %in% names(rename)) as.symbol(rename[[nm]]) else e)
    }
    if (!is.call(e)) return(e)
    f <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
    if (f == "look_up") return(.pex_heemod_lookup(e, ctx, walk))
    if (f == "dispatch_strategy") {
      arms <- as.list(e)[-1L]
      if (!is.null(ctx$strategy) && ctx$strategy %in% names(arms)) {
        return(walk(arms[[ctx$strategy]]))
      }
      ctx$note("dispatch_strategy() in '", paste(deparse(e), collapse = " "), "' is kept: ",
               "PExEasy's calculations are the same in every strategy; write the strategy's ",
               "value in its transitions or values.")
      return(e)
    }
    for (i in seq_along(e)[-1L]) {
      if (!is.null(e[[i]]) && !identical(e[[i]], quote(expr = ))) e[[i]] <- walk(e[[i]])
    }
    switch(f,
      rescale_prob = , prob_to_prob = {
        m <- match.call(function(p, to = 1, from = 1) NULL, e)
        out <- call("rescale_prob", m$p)
        if (!is.null(m$from)) out$from <- m$from
        if (!is.null(m$to)) out$to <- m$to
        out
      },
      rate_to_prob = {
        m <- match.call(function(r, to = 1, per = 1) NULL, e)
        out <- call("rate_to_prob", m$r)
        if (!is.null(m$to) || !is.null(m$per)) {
          out$time <- if (is.null(m$per)) m$to else call("/", m$to %||% 1, m$per)
        }
        out
      },
      or_to_prob = {
        m <- match.call(function(or, p) NULL, e)
        call("apply_or", m$p, m$or)
      },
      rr_to_prob = {
        m <- match.call(function(rr, p) NULL, e)
        call("apply_rr", m$p, m$rr)
      },
      combine_probs = {
        terms <- lapply(as.list(e)[-1L], \(p) call("(", call("-", 1, p)))
        call("-", 1, call("(", Reduce(\(a, b) call("*", a, b), terms)))
      },
      {
        if (f %in% .pex_heemod_survival) {
          ctx$note(f, "() in '", paste(deparse(e), collapse = " "), "' has no match in ",
                   "PExEasy's formulas, so the formula is kept as written for you to rewrite.")
        }
        e
      })
  }
  walk(e)
}

# heemod's look_up(data, ..., bin, value) as PExEasy's lookup() tables: one
# number column, or a number column and a text column that is a text literal
# or a parameter whose formula picks its text with ifelse().
.pex_heemod_lookup <- function(e, ctx, walk) {
  keep <- function(why) {
    ctx$note("look_up() in '", paste(deparse(e), collapse = " "), "' is kept as written (",
             why, ").")
    e
  }
  m <- tryCatch(match.call(function(data, ..., bin = FALSE, value = "value") NULL, e),
                error = function(err) NULL)
  if (is.null(m) || !is.symbol(m$data)) return(keep("its data could not be read"))
  dname <- as.character(m$data)
  df <- ctx$data[[dname]]
  if (is.null(df)) return(keep(paste0("no data frame '", dname, "' was given")))
  vcol <- if (is.null(m$value)) "value" else if (is.character(m$value)) m$value else ""
  if (!vcol %in% names(df)) return(keep(paste0("its data has no column '", vcol, "'")))
  keys <- as.list(m)[setdiff(names(m), c("", "data", "bin", "value"))]
  if (!length(keys) || !all(names(keys) %in% names(df))) {
    return(keep("its keys are not columns of its data"))
  }
  y <- suppressWarnings(as.numeric(df[[vcol]]))
  numeric <- vapply(names(keys), \(k) !anyNA(suppressWarnings(as.numeric(df[[k]]))), logical(1))
  if (sum(numeric) != 1L || length(keys) > 2L || anyNA(y)) {
    return(keep("PExEasy looks up one number, with at most one text column to choose by"))
  }
  num_key <- names(keys)[numeric]
  table_name <- function(level) {
    nm <- paste(c(dname, if (vcol != "value") vcol, level), collapse = "_")
    gsub("[^A-Za-z0-9_]", "_", nm)
  }
  table_for <- function(rows, level = NULL) {
    tn <- table_name(level)
    x <- as.numeric(df[[num_key]][rows])
    o <- order(x)
    ctx$tables(tn, data.frame(x = x[o], y = y[rows][o]))
    call("lookup", as.symbol(tn), walk(keys[[num_key]]))
  }
  if (length(keys) == 1L) return(table_for(rep(TRUE, nrow(df))))
  text_key <- names(keys)[!numeric]
  levels <- unique(df[[text_key]])
  pick <- function(level) {
    if (!level %in% levels) stop("no rows for ", level)
    table_for(df[[text_key]] == level, level)
  }
  tree <- function(x) {
    if (is.character(x) && length(x) == 1L) return(pick(x))
    if (is.call(x) && identical(x[[1L]], as.symbol("ifelse")) && length(x) == 4L) {
      x[[2L]] <- walk(x[[2L]])
      x[[3L]] <- tree(x[[3L]])
      x[[4L]] <- tree(x[[4L]])
      return(x)
    }
    stop("not a choice of text")
  }
  arg <- keys[[text_key]]
  out <- tryCatch({
    if (is.symbol(arg) && !is.null(ctx$defs[[as.character(arg)]])) {
      res <- tree(str2lang(ctx$defs[[as.character(arg)]]))
      ctx$helper(as.character(arg))
      res
    } else {
      tree(arg)
    }
  }, error = function(err) NULL)
  if (is.null(out)) return(keep(paste0("its text column '", text_key, "' is not chosen by a ",
                                       "text or an ifelse() of texts")))
  out
}
