# PExEasy import, export and example models ---------------------------------------

.pex_sections <- c("states", "strategies", "cost_categories", "natural_outcomes", "parameters",
                   "correlations", "constraints", "expected", "samples", "dirichlet",
                   "calculations",
                   "functions", "tables",
                   "transitions",
                   "curves", "initial_shares", "state_values", "entry_values", "start_values",
                   "scenarios", "subgroups", "subgroup_values", "observed",
                   "parameter_groups", "budget", "price_changes", "budget_scenarios",
                   "budget_prevalent", "calibration_targets",
                   "calibration_parameters", "items", "events", "resources", "reactions",
                   "timed_changes", "outcomes", "patient_data", "nodes", "node_values",
                   "review_notes",
                   "present", "dossier", "front", "cell_links", "sealed")

.pex_need <- function(pkg, fn) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop(fn, "() needs the '", pkg, "' package. Install it with ",
         "install.packages(\"", pkg, "\").", call. = FALSE)
  }
}

# PExEasy's version, for exported scripts and reports. The web app
# (tools/build_pexeasy_web.R) runs without the installed package and sets
# the option instead.
.pex_version <- function() {
  getOption("pexeasy.version", as.character(utils::packageVersion("PExEasy")))
}

# Shortest decimal text that reads back as exactly the same double: 15
# significant digits when that is exact, otherwise 17. Exact as the C library's
# strtod() reads it (jsonlite, for JSON files); R's own reader can read a number
# of 16 or 17 digits one unit off in its last place where a long double is a
# double (a Mac with an Apple processor), so a model that its R script rebuilds
# can differ there in the 16th digit (?pex_to_r_script).
.pex_num_text <- function(x) {
  out <- rep("NA", length(x))
  ok <- is.finite(x)
  s <- trimws(formatC(x[ok], digits = 15, format = "g"))
  inexact <- as.numeric(s) != x[ok]
  s[inexact] <- sprintf("%.17g", x[ok][inexact])
  out[ok] <- s
  out[is.infinite(x)] <- ifelse(x[is.infinite(x)] > 0, "Inf", "-Inf")
  out
}

# JSON ------------------------------------------------------------------------------

#' Save and load PExEasy models as JSON
#'
#' PExEasy models are saved as plain JSON text, the format used by the app's
#' *Save* and *Open* buttons. Numbers are written so that they read back
#' exactly. JSON files cannot contain code: formulas are stored as text and
#' are checked again when the model is opened.
#'
#' @param model A `pex_model`.
#' @param json JSON text (a single string or a character vector of lines).
#' @param path Path of the file to write or read.
#' @param password For `pex_write_json()`, a password of at least 8
#'   characters that locks the file (item 251), or `NULL` for a plain file;
#'   for `pex_read_json()`, the password of a locked file. A locked file holds
#'   the model encrypted with AES-256-GCM, its key derived from the password
#'   by PBKDF2 with HMAC-SHA-256 (600,000 iterations), as the app's browser
#'   locks and opens them, so files locked in the app open in R and the other
#'   way round. It needs the openssl package. A lost password cannot be
#'   recovered.
#' @param pretty Whether to indent the JSON for readability.
#'
#' @return `pex_to_json()` returns a string, `pex_from_json()` and
#'   `pex_read_json()` a `pex_model`, `pex_write_json()` the `path`
#'   (invisibly).
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' json <- pex_to_json(m)
#' identical(pex_from_json(json), m)
pex_to_json <- function(model, pretty = TRUE) {
  model <- .pex_read_model(model, "pex_to_json")
  .pex_need("jsonlite", "pex_to_json")
  raw <- function(x) structure(x, class = "json")
  scalar <- function(v) {
    if (is.numeric(v)) {
      raw(if (is.finite(v)) .pex_num_text(v) else "null")
    } else {
      jsonlite::unbox(v)
    }
  }
  column <- function(v) {
    if (!is.numeric(v)) return(v)
    s <- .pex_num_text(v)
    s[!is.finite(v)] <- "null"
    raw(paste0("[", paste(s, collapse = ","), "]"))
  }
  # The budget categories and the numbers of patients of repeated runs stay
  # lists, also when there is one; NULL (all categories, or the model's
  # number of patients) is null.
  a <- model$analysis_settings
  lists <- c("budget_categories", "replicate_patients")
  analysis <- lapply(a[!names(a) %in% lists], scalar)
  analysis$budget_categories <- if (is.null(a$budget_categories)) raw("null") else
    a$budget_categories
  analysis$replicate_patients <- if (is.null(a$replicate_patients)) raw("null") else
    column(a$replicate_patients)
  analysis <- analysis[names(a)]
  x <- list(format = jsonlite::unbox("PExEasy model"),
            spec_version = scalar(model$spec_version),
            type = scalar(model$type), name = scalar(model$name),
            description = scalar(model$description),
            # Settings of several numbers (the changes of the discount rates,
            # D261) are arrays.
            settings = lapply(model$settings, \(v) {
              if (is.numeric(v) && length(v) != 1L) column(v) else scalar(v)
            }),
            analysis_settings = analysis)
  for (sec in .pex_sections) x[[sec]] <- lapply(as.list(model[[sec]]), column)
  as.character(jsonlite::toJSON(x, json_verbatim = TRUE, na = "null",
                                pretty = pretty))
}

.pex_json_df <- function(x, section) {
  if (is.null(x) || is.data.frame(x)) return(x)
  if (!is.list(x) || is.null(names(x))) {
    stop("The '", section, "' section of the file is not a table.", call. = FALSE)
  }
  x <- x[lengths(x) > 0L]
  if (length(x) == 0L) return(data.frame())
  if (any(vapply(x, is.list, logical(1))) || length(unique(lengths(x))) != 1L) {
    stop("The '", section, "' section of the file is not a table with ",
         "columns of equal length.", call. = FALSE)
  }
  # The file's names as they are: two columns of one name, which .pex_df()
  # refuses, where check.names would name one 'value.1', and a column of an
  # empty name, which would be named after its values.
  as.data.frame(x, stringsAsFactors = FALSE, optional = TRUE, fix.empty.names = FALSE)
}

# jsonlite reads an array whose strings are all "NA", "NaN", "Inf" or "-Inf"
# (with nulls) as R's missing, undefined and infinite values, and a missing
# value of text is a blank: an expression written "NA", an error, would come
# back as no value (D134). Such columns of text, of the sections `x` written
# as objects of columns, are read again from `json` as written: null as
# missing, any other value as its text. The budget categories, names of cost
# categories that can be "NA", are read again when they are not text and the
# file wrote each as text or null; numbers are left for
# pex_analysis_settings() to refuse. Other files are parsed once.
.pex_json_text <- function(x, json) {
  redo <- lapply(.pex_sections, function(sec) {
    cols <- .pex_cols[[sec]]
    nms <- intersect(names(x[[sec]]), names(cols)[vapply(cols, is.character, TRUE)])
    nms[vapply(nms, \(nm) !is.character(x[[sec]][[nm]]) && anyNA(x[[sec]][[nm]]), TRUE)]
  })
  names(redo) <- .pex_sections
  redo <- redo[lengths(redo) > 0L]
  a <- x[["analysis_settings"]]
  cats <- if (is.list(a)) a[["budget_categories"]]
  redo_cats <- length(cats) > 0L && is.atomic(cats) && !is.character(cats)
  if (length(redo) == 0L && !redo_cats) return(x)
  written <- jsonlite::parse_json(json, simplifyVector = FALSE)
  if (redo_cats) {
    cats <- written[["analysis_settings"]][["budget_categories"]]
    if (is.list(cats) && all(vapply(cats, \(v) is.null(v) || is.character(v), TRUE))) {
      x[["analysis_settings"]][["budget_categories"]] <-
        vapply(cats, \(v) if (is.null(v)) NA_character_ else v, "")
    }
  }
  for (sec in names(redo)) {
    columns <- written[[sec]]
    if (is.null(names(columns))) next # an array of rows, which jsonlite made a table
    for (nm in redo[[sec]]) {
      x[[sec]][[nm]] <- vapply(columns[[nm]], function(v) {
        if (is.null(v)) NA_character_ else as.character(v)
      }, "")
    }
  }
  x
}

#' @rdname pex_to_json
#' @export
pex_from_json <- function(json) {
  .pex_need("jsonlite", "pex_from_json")
  if (!is.character(json) || length(json) == 0L) {
    stop("pex_from_json(): 'json' must be text.", call. = FALSE)
  }
  # In a session whose encoding has no accents paste() writes text of another
  # encoding as <e9>, so the lines are made UTF-8 first, once the byte order
  # mark, which says the text is UTF-8, is dropped.
  json[1L] <- .pex_drop_bom(json[1L])
  .pex_model_from_json(paste(.pex_utf8(json, guess = FALSE), collapse = "\n"), "pex_from_json")
}

# A byte order mark, which some editors write at the start of a file: R's
# readLines() drops it in a UTF-8 locale, and jsonlite warns of it. The mark
# says the text is UTF-8. Its three bytes are found and dropped as bytes:
# startsWith() does not find it in text not marked as UTF-8 when the locale
# is not UTF-8, and substring() would stop on later bytes that are not
# UTF-8, which jsonlite names.
.pex_drop_bom <- function(json) {
  if (!grepl("^\\xEF\\xBB\\xBF", json, perl = TRUE, useBytes = TRUE)) return(json)
  json <- sub("^\\xEF\\xBB\\xBF", "", json, perl = TRUE, useBytes = TRUE)
  Encoding(json) <- "UTF-8"
  json
}

# The most levels of arrays and objects, one inside another, that a model's
# JSON may have: a model has a handful, and jsonlite parses each level by
# calling itself, so text nested thousands of levels deep, which a crafted
# file or link can be, exhausts R's stack.
.pex_json_max_depth <- 50L

# The levels of arrays and objects of JSON text, one inside another: its
# strings, whose brackets are text, are dropped (a string ends at the first
# quote that no backslash escapes), then the brackets that are left are
# counted. Invalid JSON gives some count, and parse_json() refuses it.
.pex_json_depth <- function(json) {
  brackets <- gsub('(?s)"(?:[^"\\\\]++|\\\\.)*+"|[^][{}"]++', "", json, perl = TRUE,
                   useBytes = TRUE)
  r <- charToRaw(brackets)
  open <- r == as.raw(0x5b) | r == as.raw(0x7b)
  close <- r == as.raw(0x5d) | r == as.raw(0x7d)
  if (!any(open)) 0L else max(cumsum(open - close))
}

# JSON text to a model. `fn` is the function the user called, which the
# warning about names that are not part of a model names.
.pex_model_from_json <- function(json, fn) {
  # JSON is UTF-8: text that is neither UTF-8 nor in a session's own encoding
  # is not guessed, and jsonlite refuses it.
  json <- .pex_utf8(.pex_drop_bom(json), guess = FALSE)
  if (.pex_json_depth(json) > .pex_json_max_depth) {
    stop("This is not a PExEasy model (its JSON is nested more than ", .pex_json_max_depth,
         " levels deep).", call. = FALSE)
  }
  # parse_json() only parses text; jsonlite::fromJSON() would also treat a
  # string as a file path or URL.
  x <- tryCatch(
    jsonlite::parse_json(json, simplifyVector = TRUE, simplifyMatrix = FALSE),
    error = function(e) {
      # jsonlite quotes the text near the fault, which can be bytes that are
      # not UTF-8: these are shown as <ff>, so that the message is text.
      stop("The text is not valid JSON: ",
           iconv(conditionMessage(e), "UTF-8", "UTF-8", sub = "byte"), call. = FALSE)
    }
  )
  if (!is.list(x) || is.null(names(x)) || is.null(x[["spec_version"]]) ||
      is.null(x[["type"]])) {
    stop("This is not a PExEasy model (it has no 'spec_version' and 'type').",
         call. = FALSE)
  }
  for (sec in .pex_sections) x[[sec]] <- .pex_json_df(x[[sec]], sec)
  x <- .pex_json_text(x, json)
  x[["format"]] <- NULL # the label of the file, not part of the model
  x[["app_session"]] <- NULL # the app's choices and page 6a's data (D83), not part of it
  # A blank box of the app is a missing value, which JSON writes as null and
  # reads back as NULL: put the missing value back, of the setting's type,
  # where one is possible. The settings chosen from a list, the budget
  # categories (NULL for all) and the numbers of patients of repeated runs
  # (NULL for the model's) take their defaults.
  missing_back <- function(values, defaults, keys) {
    if (!is.list(values)) return(values)
    for (k in intersect(keys, names(values))) {
      if (is.null(values[[k]])) values[[k]] <- defaults[[k]][NA_integer_]
    }
    values
  }
  s <- pex_settings()
  x[["settings"]] <- missing_back(x[["settings"]], s,
                                  c(names(s)[vapply(s, is.numeric, logical(1))], "comparator",
                                    "patient_weight", "state_item", "arrival",
                                    "mortality_table",
                                    "start_age", "utility_norms", "population_shares"))
  a <- pex_analysis_settings()
  x[["analysis_settings"]] <- missing_back(x[["analysis_settings"]], a,
                                           setdiff(names(a), c("budget_categories",
                                                               "replicate_patients")))
  .pex_warn_unknown(x, fn)
  .pex_as_model(x)
}

# The file the app saves (D83, D77): the model's JSON with the app's part,
# `app`, a list of its display choices and page 6a's data and choices, which
# the readers of models leave out. Numbers keep 15 significant digits. No
# `app` writes the model alone.
.pex_session_json <- function(model, app = NULL) {
  json <- pex_to_json(model)
  if (length(app) == 0L) return(json)
  part <- jsonlite::toJSON(app, digits = NA, na = "null", null = "null",
                           dataframe = "columns")
  paste0(sub("\\s*\\}\\s*$", "", json), ",\n  \"app_session\": ", part, "\n}")
}

# The app's part of a saved model's JSON, or NULL: text that
# .pex_model_from_json() has read, so valid JSON and not nested too deeply.
# Arrays are vectors and objects named lists; what they hold is checked
# where they are used.
.pex_session_from_json <- function(json) {
  x <- jsonlite::parse_json(json, simplifyVector = TRUE, simplifyDataFrame = FALSE,
                            simplifyMatrix = FALSE)
  app <- x[["app_session"]]
  if (is.list(app) && !is.null(names(app))) app
}

# A table that a saved file wrote as an object of columns, or NULL unless it
# is one: named columns of numbers, text or true and false, of one length. An
# empty column (JSON's []) is a column of no rows.
.pex_session_df <- function(x) {
  if (!is.list(x) || length(x) == 0L || is.null(names(x)) || anyNA(names(x))) return(NULL)
  x <- lapply(x, \(v) if (is.list(v) && length(v) == 0L) logical(0) else v)
  ok <- vapply(x, \(v) is.numeric(v) || is.character(v) || is.logical(v), TRUE)
  if (!all(ok) || length(unique(lengths(x))) != 1L) return(NULL)
  as.data.frame(x, stringsAsFactors = FALSE, optional = TRUE, fix.empty.names = FALSE)
}

#' @rdname pex_to_json
#' @export
pex_write_json <- function(model, path, password = NULL) {
  json <- pex_to_json(model)
  # A file locked with a password (item 251).
  if (!is.null(password)) {
    .pex_lock_need("pex_write_json")
    json <- .pex_lock(json, password, "pex_write_json")
  }
  writeLines(enc2utf8(json), path, useBytes = TRUE)
  invisible(path)
}

#' Hide confidential values before sharing a model
#'
#' Replaces the values of the parameters marked confidential (D277), such as a
#' discounted price, by public values or by `NA`, and clears their standard
#' errors, ranges and PSA samples, so that a file, link or R script made from
#' the result does not hold them. Links made in the app always leave them out;
#' reports, methods and workbooks show "Confidential" in their place. Results
#' computed with the confidential values, such as costs and ICERs, can still
#' reveal them: share results of a model run with public values.
#'
#' @param model A model.
#' @param public Named numbers: the values to put in place of some confidential
#'   values, such as a list price; the others become `NA`.
#'
#' @return The model without its confidential values.
#' @seealso [pex_write_json()], [pex_to_link()], [pex_to_r_script()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m$parameters$confidential[m$parameters$name == "c_lami"] <- TRUE
#' pex_redact(m)$parameters[14:15, c("name", "value", "confidential")]
pex_redact <- function(model, public = NULL) {
  model <- .pex_read_model(model, "pex_redact")
  if (!is.null(public) && (!is.numeric(public) || is.null(names(public)))) {
    stop("pex_redact(): 'public' must be named numbers.", call. = FALSE)
  }
  x <- unclass(model)
  p <- x$parameters
  hide <- which(p$confidential %in% TRUE)
  if (length(hide) == 0L) return(model)
  p$value[hide] <- if (is.null(public)) NA_real_ else unname(public[p$name[hide]])
  for (col in c("se", "min", "max", "dsa_low", "dsa_high")) p[[col]][hide] <- NA_real_
  p$dist[hide] <- "fixed"
  x$parameters <- p
  if (is.data.frame(x$samples) && nrow(x$samples)) {
    x$samples <- x$samples[!x$samples$parameter %in% p$name[hide], , drop = FALSE]
  }
  .pex_as_model(x)
}

#' @rdname pex_to_json
#' @export
pex_read_json <- function(path, password = NULL) {
  .pex_need("jsonlite", "pex_read_json")
  if (!is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)) {
    stop("pex_read_json(): 'path' must be the path of a file, as one piece of text.",
         call. = FALSE)
  }
  if (dir.exists(path)) {
    stop("pex_read_json(): '", path, "' is a folder, not a file.", call. = FALSE)
  }
  # R's warnings ("cannot open file ...") would come before the message.
  lines <- tryCatch(suppressWarnings(readLines(path, warn = FALSE, encoding = "UTF-8")),
                    error = function(e) {
                      stop("pex_read_json(): ",
                           if (file.exists(path)) "the file cannot be read."
                           else paste0("there is no file at '", path, "'."), call. = FALSE)
                    })
  json <- .pex_drop_bom(paste(lines, collapse = "\n"))
  if (!grepl("[^ \t\r\n]", json, perl = TRUE, useBytes = TRUE)) {
    stop("pex_read_json(): the file is empty, so it holds no model.", call. = FALSE)
  }
  # A file locked with a password (item 251).
  if (.pex_is_locked(json)) {
    .pex_lock_need("pex_read_json")
    json <- .pex_unlock(json, password, "pex_read_json")
  }
  .pex_model_from_json(json, "pex_read_json")
}

# Links -----------------------------------------------------------------------------

# A link holds at most this many characters of model (D73); the app notes
# that some email and chat programs cut links longer than .pex_link_long.
# Its model unpacks to at most .pex_link_max_bytes bytes: models of 50,000
# characters unpack to far less, while a crafted link of that length could
# unpack to tens of megabytes.
.pex_link_max <- 50000L
.pex_link_long <- 8000L
.pex_link_max_bytes <- 5e6

# Text to the part of a link after "#model=": a gzip file (RFC 1952) of the
# text, written in the URL-safe base64 alphabet (RFC 4648, section 5) without
# the line breaks and padding of base64_enc(). Links are written and read
# through a temporary file because memDecompress() never returns from
# compressed data that is cut short (R 4.0 and later, unless R uses
# libdeflate), while gzfile() reads at most what the file holds (D73).
.pex_link_encode <- function(text) {
  path <- tempfile(fileext = ".gz")
  on.exit(unlink(path))
  con <- gzfile(path, "wb", compression = 9)
  tryCatch(writeBin(charToRaw(enc2utf8(text)), con), finally = close(con))
  b64 <- jsonlite::base64_enc(readBin(path, "raw", file.size(path)))
  sub("=+$", "", chartr("+/", "-_", gsub("[\r\n]", "", b64)))
}

# The part of a link after "#model=" back to text; NULL if it is not a whole,
# unchanged gzip file. base64_dec() skips characters outside the alphabet,
# so the caller checks them first.
.pex_link_decode <- function(payload) {
  n <- nchar(payload)
  if (n %% 4L == 1L) return(NULL)
  bytes <- jsonlite::base64_dec(paste0(chartr("-_", "+/", payload),
                                       strrep("=", (4L - n %% 4L) %% 4L)))
  # gzfile() would read anything but gzip data as plain text
  n_bytes <- length(bytes)
  if (n_bytes < 18L || !identical(bytes[1:3], as.raw(c(0x1f, 0x8b, 0x08)))) {
    return(NULL)
  }
  # The length of the text, stored in the last four bytes.
  stored_length <- sum(as.numeric(bytes[n_bytes - 3:0]) * 256^(0:3))
  if (stored_length > .pex_link_max_bytes) return(NULL)
  path <- tempfile(fileext = ".gz")
  on.exit(unlink(path))
  writeBin(bytes, path)
  con <- gzfile(path, "rb")
  on.exit(close(con), add = TRUE, after = FALSE)
  # gzfile() warns when the data are damaged or the CRC does not match. One
  # byte more than the stored length is read, to tell data that go on from
  # data that end where they should, and no more.
  unpacked <- tryCatch(readBin(con, "raw", stored_length + 1),
                       warning = \(w) NULL, error = \(e) NULL)
  # It checks the CRC only when the compressed data end where they should, so
  # the stored length must match too.
  if (is.null(unpacked) || length(unpacked) != stored_length ||
      any(unpacked == as.raw(0L))) {
    return(NULL)
  }
  text <- rawToChar(unpacked)
  Encoding(text) <- "UTF-8"
  text
}

# The part of a link to the model after "#model=".
.pex_link_payload <- function(model) .pex_link_encode(pex_to_json(model, pretty = FALSE))

#' Share PExEasy models as links
#'
#' `pex_to_link()` writes a link that opens a model in the web version of
#' PExEasy, and `pex_from_link()` reads the model back from such a link. The
#' link holds the whole model after `#model=`: its JSON, as [pex_to_json()]
#' writes it, compressed and written with letters, digits, `-` and `_`.
#' Browsers do not send the part of a link after `#` to the web server, so
#' the model is stored only in the link, and anyone who has the link can open
#' the model. Opening a link checks the model as opening a file does. The
#' Save and export page of the web version creates links from its own
#' address.
#'
#' @param model A `pex_model`.
#' @param url The address of a PExEasy web app, such as the `app/` page of
#'   the package website. Anything from a `#` on is dropped.
#' @param link A link from `pex_to_link()` or the web version, the part of it
#'   from `#model=`, or the text after `#model=`. Spaces and line breaks, as
#'   in links wrapped in emails, are ignored, also when written as `%20` or
#'   `%0A`.
#'
#' @return `pex_to_link()` returns the link, `pex_from_link()` a
#'   `pex_model`.
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' link <- pex_to_link(m, "https://example.org/pexeasy/app/")
#' nchar(link)
#' identical(pex_from_link(link), m)
pex_to_link <- function(model, url) {
  model <- .pex_read_model(model, "pex_to_link")
  .pex_need("jsonlite", "pex_to_link")
  if (missing(url) || !is.character(url) || length(url) != 1L || is.na(url) ||
      !nzchar(url)) {
    stop("pex_to_link(): give 'url', the address of a PExEasy web app, as text.",
         call. = FALSE)
  }
  payload <- .pex_link_payload(model)
  if (nchar(payload) > .pex_link_max) {
    stop("pex_to_link(): the model is too large for a link (",
         format(nchar(payload), big.mark = ","), " characters; a link holds at most ",
         format(.pex_link_max, big.mark = ","), "). Save it as a file with ",
         "pex_write_json() instead.", call. = FALSE)
  }
  paste0(sub("#.*$", "", url), "#model=", payload)
}

#' @rdname pex_to_link
#' @export
pex_from_link <- function(link) {
  .pex_need("jsonlite", "pex_from_link")
  if (!is.character(link) || length(link) != 1L || is.na(link)) {
    stop("pex_from_link(): 'link' must be one piece of text.", call. = FALSE)
  }
  link <- gsub("[[:space:]]|%(20|0[9AaDd])", "", link)
  at <- regexpr("#model=", link, fixed = TRUE)
  payload <- if (at > 0L) {
    substring(link, at + 7L)
  } else if (grepl("[#/:]", link)) {
    stop("pex_from_link(): this link has no '#model=' part, so it holds no model.",
         call. = FALSE)
  } else {
    sub("^model=", "", link)
  }
  if (nchar(payload) > .pex_link_max) {
    stop("pex_from_link(): the link is longer than a PExEasy link can be (",
         format(.pex_link_max, big.mark = ","), " characters of model).", call. = FALSE)
  }
  json <- if (grepl("^[A-Za-z0-9_-]+$", payload)) .pex_link_decode(payload)
  if (is.null(json) || !isTRUE(tryCatch(jsonlite::validate(json), error = \(e) FALSE))) {
    stop("pex_from_link(): the link is incomplete or was changed, so its model cannot be ",
         "read. Copy the whole link again.", call. = FALSE)
  }
  .pex_model_from_json(json, "pex_from_link")
}

# R script --------------------------------------------------------------------------

# R string literal with every non-ASCII or control character escaped, so the
# script parses identically in any locale.
.pex_r_str <- function(x) {
  vapply(enc2utf8(as.character(x)), function(s) {
    cp <- utf8ToInt(s)
    if (anyNA(cp)) stop("Text is not valid UTF-8: ", s, call. = FALSE)
    plain <- cp >= 32L & cp < 127L
    chars <- character(length(cp))
    chars[plain] <- vapply(cp[plain], intToUtf8, character(1))
    chars[cp == 34L] <- "\\\""
    chars[cp == 92L] <- "\\\\"
    big <- cp > 0xFFFF
    chars[!plain & !big] <- sprintf("\\u{%04x}", cp[!plain & !big])
    chars[big] <- sprintf("\\U{%08x}", cp[big])
    paste0("\"", paste(chars, collapse = ""), "\"")
  }, character(1), USE.NAMES = FALSE)
}

.pex_r_value <- function(x) {
  if (is.character(x)) return(.pex_r_str(x))
  if (is.logical(x)) return(ifelse(is.na(x), "NA", ifelse(x, "TRUE", "FALSE")))
  if (is.integer(x)) return(ifelse(is.na(x), "NA", paste0(x, "L")))
  .pex_num_text(x)
}

# A vector as R code, wrapped at about 80 characters.
.pex_r_vector <- function(x, indent) {
  if (length(x) == 0L) return(paste0(typeof(x), "(0)"))
  items <- .pex_r_value(x)
  if (length(items) == 1L) return(items)
  lines <- character(0)
  cur <- "c("
  width <- 80L - nchar(indent)
  for (k in seq_along(items)) {
    piece <- paste0(items[k], if (k < length(items)) ", " else ")")
    if (nchar(cur) + nchar(piece) > width && nzchar(trimws(cur)) && cur != "c(") {
      lines <- c(lines, sub(" +$", "", cur))
      cur <- "  "
    }
    cur <- paste0(cur, piece)
  }
  paste(c(lines, cur), collapse = paste0("\n", indent))
}

.pex_r_df <- function(df, indent) {
  inner <- paste0(indent, "  ")
  cols <- vapply(names(df), function(nm) {
    paste0(inner, nm, " = ", .pex_r_vector(df[[nm]], paste0(inner, "  ")))
  }, character(1))
  paste0("data.frame(\n", paste(cols, collapse = ",\n"), "\n", indent, ")")
}

#' Export a PExEasy model as an R script
#'
#' Writes R code that rebuilds the model with [pex_model()], checks it and
#' runs the base case. The script documents the model in a form that can be
#' reviewed, version-controlled and extended in R.
#'
#' The script of a patient-level simulation runs its base case with the
#' simulation engine: its parameters and calculations at their base-case
#' values, its items, events, reactions and outcomes as the engine's inputs,
#' and [run_sim()], which gives the results of [pex_run()], with the same
#' patients. The script also runs with WARDEN (Sanchez Alvarez), from which
#' the simulation engine is adapted, when `library(WARDEN)` replaces its
#' `library(PExEasy)`; WARDEN installed from CRAN draws other numbers, and its
#' results differ from PExEasy's.
#'
#' With `all = TRUE` the script is one script that regenerates every result
#' (item 128): it runs every analysis the model's settings name instead of
#' leaving them commented, draws their figures into one PDF file and writes
#' the report, the methods and the Excel workbook of inputs and results into
#' the folder it names (`pexeasy-results`, made where the script runs). The
#' analyses that need a choice of the user's, such as the parameter that is
#' the price, stay commented. A model with expected results
#' ([pex_check_expected()]) has them checked after its base case either way.
#'
#' Numbers are written in decimal notation, with up to 17 significant digits.
#' On a Mac with an Apple processor, R can read a number of 16 or 17 digits one
#' unit off in its last place, so the model and the results of the script can
#' differ from the original's in the 16th significant digit there. Files saved
#' with [pex_write_json()] keep every number exactly.
#'
#' @param model A `pex_model`.
#' @param path Optional file path; if given, the script is also written there.
#' @param all `TRUE` for a script that runs every analysis and writes the
#'   figures, report, methods and workbook (item 128); `FALSE` leaves the
#'   analyses commented.
#'
#' @return The script as a single string (invisibly if `path` is given).
#' @export
#'
#' @examples
#' cat(pex_to_r_script(pex_example("hiv")))
pex_to_r_script <- function(model, path = NULL, all = FALSE) {
  model <- .pex_read_model(model, "pex_to_r_script")
  if (!isTRUE(all) && !isFALSE(all)) {
    stop("pex_to_r_script(): 'all' must be TRUE or FALSE.", call. = FALSE)
  }
  out <- if (model$type == "des") {
    paste(.pex_des_script(model, all), collapse = "\n")
  } else {
    .pex_model_script(model, all)
  }
  if (!is.null(path)) {
    writeLines(out, path, useBytes = TRUE)
    return(invisible(out))
  }
  out
}

# The script of a cohort model: pex_model() with its sections, then its
# checks, base case and analyses; with `all`, the analyses run and their
# outputs are written (item 128).
.pex_model_script <- function(model, all = FALSE) {
  script <- c(
    paste0("# PExEasy model: ", gsub("[\r\n]+", " ", model$name)),
    paste0("# Exported from PExEasy ", .pex_version(), "."),
    "",
    "library(PExEasy)",
    "",
    .pex_model_call(model),
    "",
    "# Check the model, run the base case and show the incremental results",
    "print(pex_validate(model))",
    "results <- pex_run(model)",
    "print(summary(results))",
    .pex_script_expected(model, "results"),
    "",
    if (all) "# Every analysis, with its figures, report, methods and workbook" else
      "# Sensitivity analyses (uncomment to run)",
    .pex_script_all(model, .pex_script_analyses(model), all),
    ""
  )
  paste(script, collapse = "\n")
}

# The check of a model's expected results after its base case (item 128).
.pex_script_expected <- function(model, results) {
  if (nrow(model$expected %||% data.frame()) == 0L) return(NULL)
  c("", "# The results the model is expected to give",
    paste0("print(pex_check_expected(model, ", results, "))"))
}

# The analyses of the script: commented, or with `all` run, their figures
# drawn into one PDF file and the report, methods and workbook written into
# a folder (item 128). Lines that need the user's choice (attribute
# "manual") stay commented.
.pex_script_all <- function(model, lines, all) {
  if (!all) return(lines)
  manual <- attr(lines, "manual") %||% integer(0)
  run <- setdiff(seq_along(lines), manual)
  lines[run] <- sub("^# ", "", lines[run])
  made <- function(name) any(grepl(paste0("^", name, " <- "), lines[run]))
  extra <- function(name, arg = name) if (made(name)) paste0(", ", arg, " = ", name)
  outputs <- paste0(extra("dsa"), extra("psa"), extra("scenarios"),
                    extra("threshold"), extra("twoway"), extra("oneway"),
                    extra("subgroups"), extra("calibration"),
                    extra("psa_all", "psa_scenarios"), extra("psa_sub", "psa_subgroups"),
                    extra("dcea"))
  xlsx <- paste0(extra("dsa"), extra("psa"), extra("scenarios"),
                 extra("psa_all", "psa_scenarios"), extra("psa_sub", "psa_subgroups"),
                 extra("dcea"))
  c("out <- \"pexeasy-results\"",
    "dir.create(out, showWarnings = FALSE)",
    "grDevices::pdf(file.path(out, \"figures.pdf\"), width = 9, height = 6)",
    lines,
    "grDevices::dev.off()",
    "",
    "# The report, the methods and the workbook of inputs and results",
    paste0("pex_report(model, file.path(out, \"report.html\")", outputs, ")"),
    paste0("pex_methods(model, file.path(out, \"methods.md\")", outputs, ")"),
    paste0("pex_write_xlsx(model, file.path(out, \"results.xlsx\")", xlsx, ")"))
}

# The lines of `model <- pex_model(...)` that build the model with its
# settings, the analysis settings that are not the defaults and its sections.
.pex_model_call <- function(model) {
  value <- function(v) {
    if (is.null(v)) "NULL" else if (length(v) == 1L && is.na(v)) "NA" else
      .pex_r_vector(v, "      ")
  }
  # The settings of simulations, and those of cycles in a decision tree, are
  # written only if they are not the defaults.
  s <- model$settings
  optional <- c("patients", "simulation_seed", "accumulate", "patient_rows",
                "patient_weight", "constrained", "event_streams", "state_item", "arrival",
                "discount_steps",
                "discount_after", "discount_costs_after", "discount_effects_after",
                "cycle_after", "cycle_length_after", "warmup",
                "transitions", "mortality_table", "start_age", "utility_norms",
                "population_shares",
                if (model$type == "decision_tree") {
                  c("cycle_length", "cycle_unit", "n_cycles", "discount_timing", "correction")
                })
  s <- s[!(names(s) %in% optional & mapply(identical, s, pex_settings()[names(s)]))]
  settings <- paste0("    ", names(s), " = ", vapply(s, value, character(1)))
  # Only the analysis settings that differ from the defaults.
  a <- model$analysis_settings
  changed <- names(a)[!mapply(identical, a, pex_analysis_settings())]
  analysis <- paste0("    ", changed, " = ", vapply(a[changed], value, character(1)))
  args <- c(
    paste0("  name = ", .pex_r_str(model$name)),
    paste0("  description = ", .pex_r_str(model$description)),
    if (model$type != "markov") paste0("  type = ", .pex_r_str(model$type)),
    paste0("  settings = pex_settings(\n", paste(settings, collapse = ",\n"), "\n  )"),
    if (length(changed) > 0L) {
      paste0("  analysis_settings = pex_analysis_settings(\n",
             paste(analysis, collapse = ",\n"), "\n  )")
    }
  )
  for (sec in .pex_sections) {
    df <- model[[sec]]
    if (nrow(df) == 0L && sec != "cost_categories") next
    # The parameters' sources only where one is given (D234).
    if (sec == "parameters" && !any(nzchar(df$source))) df$source <- NULL
    args <- c(args, paste0("  ", sec, " = ", .pex_r_df(df, "  ")))
  }
  c("model <- pex_model(", paste(args, collapse = ",\n"), ")")
}

# The commented analyses of the R script, run with the model's analysis
# settings as the app runs them (D83); `results` is the code of the base
# case's results (in a simulation's script, which holds the engine's own).
.pex_script_analyses <- function(model, results = "results") {
  a <- model$analysis_settings
  p <- model$parameters
  num <- .pex_num_text
  # A range with a blank end takes the parameter's DSA value; with both ends
  # blank, the function's default (the DSA range) applies.
  range_text <- function(parameter, low, high) {
    if (is.na(low) && is.na(high)) return(NULL)
    j <- match(parameter, p$name)
    paste0("c(", num(if (is.na(low)) p$dsa_low[j] else low), ", ",
           num(if (is.na(high)) p$dsa_high[j] else high), ")")
  }
  others <- setdiff(model$strategies$name, .pex_comparator(model))
  lines <- c("# dsa <- pex_run_dsa(model)",
             "# pex_plot_tornado(pex_tornado(dsa, intervention = model$strategies$name[2]))")
  if (isTRUE(a$threshold_parameter %in% p$name) && length(others) > 0L) {
    iv <- if (isTRUE(a$threshold_strategy %in% others)) a$threshold_strategy else others[1L]
    r <- range_text(a$threshold_parameter, a$threshold_low, a$threshold_high)
    lines <- c(lines,
               paste0("# threshold <- pex_threshold(model, ", .pex_r_str(a$threshold_parameter),
                      ", ", .pex_r_str(iv), if (!is.null(r)) paste0(", range = ", r), ")"),
               "# pex_plot_threshold(threshold)")
  }
  if (length(others) > 0L && any(is.finite(p$dsa_low) & is.finite(p$dsa_high))) {
    lines <- c(lines, "# oneway <- pex_oneway(model)", "# pex_plot_oneway(oneway)")
  }
  x <- a$twoway_x
  y <- a$twoway_y
  if (isTRUE(x %in% p$name) && isTRUE(y %in% p$name) && x != y && length(others) > 0L) {
    rx <- range_text(x, a$twoway_x_low, a$twoway_x_high)
    ry <- range_text(y, a$twoway_y_low, a$twoway_y_high)
    n <- a$twoway_grid
    lines <- c(lines,
               paste0("# twoway <- pex_twoway(model, ", .pex_r_str(x), ", ", .pex_r_str(y),
                      if (!is.null(rx)) paste0(", x_range = ", rx),
                      if (!is.null(ry)) paste0(", y_range = ", ry),
                      if (is.finite(n) && n != 31) paste0(", n = ", num(n)), ")"),
               "# pex_plot_twoway(twoway)")
  }
  # The PSA of the saved scenario when the app offers it, as the app runs it.
  psa <- c(if (is.finite(a$psa_samples)) paste0("n_sim = ", num(a$psa_samples)),
           paste0("seed = ", if (is.finite(a$psa_seed)) num(a$psa_seed) else "NULL"),
           if (isTRUE(a$psa_sampling %in% c("latin", "sobol", "antithetic"))) {
             paste0('sampling = "', a$psa_sampling, '"')
           },
           if (isTRUE(is.finite(a$psa_target_se) && a$psa_target_se > 0)) {
             paste0("target_se = ", num(a$psa_target_se))
           },
           if (isTRUE(a$psa_scenario %in% .pex_psa_scenario_choices(model))) {
             paste0("scenario = ", .pex_r_str(a$psa_scenario))
           })
  wtp_max <- if (is.finite(a$wtp_max) && a$wtp_max > 0) a$wtp_max else 100000
  lines <- c(lines,
             paste0("# psa <- pex_run_psa(model, ", paste(psa, collapse = ", "), ")"),
             "# print(summary(psa))",
             paste0("# pex_plot_ceac(pex_ceac(psa, wtp = seq(0, ", num(wtp_max),
                    ", length.out = 101)))"),
             "# print(pex_evppi(psa))",
             paste0("# pex_plot_evppi_curve(pex_evppi_curve(psa, wtp = seq(0, ", num(wtp_max),
                    ", length.out = 11)))"))
  # A study of the first probability, as the value of a study card offers.
  beta <- model$parameters$name[model$parameters$dist == "beta"]
  if (length(beta) > 0L) {
    lines <- c(lines, paste0("# pex_plot_evsi(pex_evsi(psa, ", .pex_r_str(beta[1L]),
                             ", \"binary\"))"))
  }
  if (is.finite(a$population_people)) {
    rate <- if (is.finite(a$population_discount)) num(a$population_discount) else
      "model$settings$discount_costs"
    lines <- c(lines,
               paste0("# population <- pex_population(", num(a$population_people), ", ",
                      num(a$population_years), ", ", rate, ")"),
               "# print(pex_evpi(psa, model$settings$wtp, population = population))")
  }
  if (is.finite(a$general_qalys) && nrow(model$strategies) > 1L) {
    lines <- c(lines, paste0("# print(pex_severity(", results, "))"))
  }
  # The PSA of every scenario (D185) and of every subgroup (D187), with the
  # PSA's samples and seed.
  runs_args <- paste(psa[!startsWith(psa, "scenario = ")], collapse = ", ")
  if (nrow(model$scenarios) > 0L) {
    lines <- c(lines, "# scenarios <- pex_run_scenarios(model)", "# print(scenarios)")
    if (length(.pex_psa_scenario_choices(model)) > 1L) {
      lines <- c(lines, paste0("# psa_all <- pex_run_psa_scenarios(model, ", runs_args, ")"),
                 "# print(psa_all)")
    }
  }
  if (nrow(model$subgroups) > 0L) {
    lines <- c(lines, "# subgroups <- pex_run_subgroups(model)", "# print(subgroups)",
               paste0("# psa_sub <- pex_run_psa_subgroups(model, ", runs_args, ")"),
               "# print(psa_sub)")
  }
  if (length(others) > 0L) {
    # The patients treated: the population's, else the app's 1,000.
    lines <- c(lines, paste0("# dcea <- pex_dcea(model, groups = pex_dcea_england()",
                             if (!is.finite(a$population_people)) ", patients = 1000", ")"),
               "# print(dcea)")
  }
  # Prices (D264, D265) and the value of implementation (D266), with
  # everyone on the comparator now; the price's parameter is not saved with
  # the model (D235), so these lines stay commented in a script that runs
  # every analysis (item 128).
  manual <- integer(0)
  if (length(others) > 0L && model$type != "des") {
    manual <- length(lines) + 1:3
    lines <- c(lines, "# Prices: write the name of the parameter that is the price.",
               "# price <- pex_price_curve(psa, \"price parameter\")",
               "# print(pex_headroom(model, \"price parameter\"))",
               paste0("# print(pex_implementation(psa, c(", .pex_r_str(.pex_comparator(model)),
                      " = 1)))"))
  }
  if (model$type != "decision_tree" && nrow(model$calibration_targets) > 0L &&
      nrow(model$calibration_parameters) > 0L) {
    lines <- c(lines, "# calibration <- pex_calibrate(model)", "# print(calibration)",
               "# pex_plot_calibration(calibration)")
  }
  if (nrow(model$budget) > 0L) {
    all_categories <- model$cost_categories$name
    chosen <- .pex_budget_choice(a$budget_categories, all_categories)
    categories <- if (length(chosen) > 0L && length(chosen) < length(all_categories)) {
      paste0(", categories = ", .pex_r_vector(chosen, "#   "))
    }
    lines <- c(lines,
               paste0("# budget <- pex_budget_impact(results", categories, ")"),
               "# print(budget)",
               paste0("# print(pex_budget_impact(psa", categories, "))"),
               if (nrow(model$scenarios) > 0L) {
                 paste0("# print(pex_budget_impact(scenarios", categories, "))")
               })
  }
  structure(lines, manual = manual)
}

# CSV -------------------------------------------------------------------------------

# A data frame as a CSV file in UTF-8 in any session, as
# utils::write.csv(x, file, row.names = FALSE) writes it in a UTF-8 session.
# Its columns are vectors, as the app's tables are: write.csv() writes a
# matrix column as several, under names that this header does not give.
# write.csv() writes text in the session's encoding, and the C locale's has
# no accents (an e with an acute accent is written <U+00E9>), but it writes
# text of unknown encoding byte for byte: the text is given to it as UTF-8
# marked unknown, and the names are written here. A spreadsheet takes text
# that starts with =, +, -, @, a tab or a carriage return for a formula, which
# can open links or run commands: such text (a strategy named "=HYPERLINK()"
# in a model someone shared) is written after an apostrophe, which
# spreadsheets show as text.
.pex_write_csv <- function(x, file) {
  as_text <- function(v) {
    v <- .pex_utf8(v)
    formula <- !is.na(v) & grepl("^[=+@\t\r-]", v, useBytes = TRUE)
    v[formula] <- paste0("'", v[formula])
    v
  }
  quote <- function(v) sprintf("\"%s\"", gsub("\"", "\"\"", v, fixed = TRUE))
  # write.csv() writes "" as the names of a data frame of no columns.
  header <- if (length(x) > 0L) paste(quote(as_text(names(x))), collapse = ",") else "\"\""
  writeLines(header, file, useBytes = TRUE)
  text <- vapply(x, \(v) is.character(v) || is.factor(v), logical(1))
  x[text] <- lapply(x[text], function(v) {
    v <- as_text(as.character(v))
    Encoding(v) <- "unknown"
    v
  })
  utils::write.table(x, file, append = TRUE, sep = ",", dec = ".", qmethod = "double",
                     row.names = FALSE, col.names = FALSE)
}

# Example models --------------------------------------------------------------------

#' Example PExEasy models
#'
#' Ready-made models, most of which reproduce published analyses. The package
#' tests check their base-case results against the published values or
#' against other packages. Each model's description names its sources: the
#' publication first and then, where we took the example from another
#' package's documentation, that package, with thanks to its authors.
#'
#' Markov models:
#'
#' * `"heart_valve"`: a patient with a prosthetic heart valve (Sonnenberg and
#'   Beck 1993), who may become disabled and dies at a higher rate once
#'   disabled: one strategy, three states, 25 yearly cycles counted at their
#'   ends, no discounting, QALYs only. We took it from the rdecision
#'   package's vignette "Introduction to the construction of Markov models";
#'   the tests give the vignette's QALYs.
#' * `"hiv"`: HIV/AIDS, zidovudine monotherapy versus zidovudine plus
#'   lamivudine (Chancellor et al. 1997), as in Briggs, Claxton and Sculpher
#'   (2006). Four states, annual cycles, 20 years, time-dependent treatment
#'   effect, costs discounted at 6%, life years undiscounted.
#' * `"thr"`: total hip replacement, standard versus NP1 prosthesis (Briggs,
#'   Claxton and Sculpher 2006). Five states, 60 annual cycles, age-dependent
#'   mortality from a lookup table and a time-dependent (Weibull) revision
#'   risk. Its probabilistic distributions are those of the hesim package's
#'   version of the model. Its calibration targets, the share in revision
#'   surgery after 19 years with each prosthesis, are illustrative (those of
#'   the heemod package's calibration vignette).
#' * `"tkr"`: total knee replacement, conventional or computer-assisted
#'   surgery (Dong and Buxton 2006): nine states, monthly cycles over 10
#'   years, the costs of operations counted on entering a state, and the
#'   published probabilistic distributions (gamma counts for the transitions,
#'   betas for the utilities, gammas for the costs and a log-normal effect of
#'   computer-assisted surgery). We took it from the rdecision package's
#'   vignette "Markov model with probabilistic sensitivity analysis"; the
#'   tests give the vignette's costs, and its QALYs, which rdecision discounts
#'   half a month less.
#' * `"sick_sicker"`: the Sick-Sicker model with four strategies (Alarid-
#'   Escudero et al. 2023), time-independent version. The published analysis
#'   weights the cohort at each cycle boundary as in its code (a version of
#'   Simpson's rule); this example uses the trapezoidal rule, so its totals
#'   are about 2% (costs) and 3% (QALYs) higher, with the same conclusions.
#'   The tests also reproduce the published results by entering those
#'   weights as a calculation.
#' * `"sick_sicker_time"`: the Sick-Sicker model in which the risk of
#'   becoming Sicker grows with the time spent Sick, with the Weibull hazard of
#'   the time-dependent tutorial (Alarid-Escudero et al. 2023b), and in which
#'   becoming Sick costs $1,000 and 0.01 QALYs and dying costs $2,000. Its
#'   formulas use `time_in_state`, so the engine tracks how long the cohort
#'   has been Sick (tunnel states). Mortality is constant, as in the first
#'   tutorial, whereas the time-dependent tutorial uses a life table, so there
#'   are no published results to compare with; the tests compare it with the
#'   tutorial's tunnel states built by hand and with heemod.
#' * `"vaccination"`: a template of a vaccine given once at age 65, with
#'   made-up values: each year people who are Well may fall ill, which costs
#'   money and QALYs, kills a few and leaves some with long-term effects; the
#'   vaccine prevents a share of the illnesses, and its protection halves
#'   every few years. The app offers it when a new model is started.
#'
#' Partitioned survival:
#'
#' * `"cancer_psm"`: a partitioned survival model of a new drug for advanced
#'   cancer, with made-up inputs. Progression-free and overall survival with
#'   standard care follow Weibull curves, the new drug multiplies their
#'   hazards by hazard ratios, and it is given until progression. Monthly
#'   cycles over 20 years. The tests compare it with a direct computation from
#'   its curves.
#' * `"cancer_severity"`: `"cancer_psm"` with the analysis settings that NICE's
#'   severity weight ([pex_severity()]) and a distributional analysis
#'   ([pex_dcea()]) need: the expected QALYs of the general population of the
#'   same age (65) and sex (half men) in the United Kingdom, discounted as the
#'   model's, and 2,000 patients treated a year. The weight of 1.2 brings the
#'   new drug's ICER under the threshold.
#' * `"lines_psm"`: the partitioned survival model of hesim's vignette
#'   "Partitioned survival models" (Incerti and Jansen): three strategies for
#'   a cancer treated in two lines, with four states from three Weibull
#'   curves (progression on the first line, progression on the second line,
#'   death) fitted by `flexsurv::flexsurvreg()` to hesim's `psm4_exdata`, with
#'   age, sex and strategy as covariates, and annual drug and medical costs.
#'   The subgroups are the vignette's three patients; with equal weights their
#'   population is hesim's mean. Undiscounted, it gives hesim's QALYs, life
#'   years and drug costs. hesim's medical costs differ: its cost regression
#'   names the states state1 to state3, which hesim matches to its own state
#'   names in alphabetical order, so that its first state takes the cost of
#'   the second; this example gives each state its own cost. hesim discounts
#'   continuously; this example discounts 3% a year at the middle of each
#'   cycle. The coefficients' standard errors and their larger correlations
#'   (0.1 or more) give the probabilistic analysis.
#'
#' Decision trees:
#'
#' * `"diet_tree"`: a first decision tree, with made-up numbers: people with
#'   vascular disease are offered a diet or an exercise programme, and those
#'   whose programme fails need a stent. The probabilities of success have
#'   beta distributions, and two scenarios set both at their 2.5% or 97.5%
#'   quantiles. We took it from the rdecision package's tutorial vignette
#'   "Introduction to the construction of decision trees"; the tests give the
#'   vignette's costs and QALYs, those of the scenarios included.
#' * `"migraine_tree"`: a decision tree of a migraine attack treated with
#'   oral sumatriptan or with caffeine/ergotamine (Evans et al. 1997), as in
#'   Briggs, Claxton and Sculpher (2006), Box 2.3: relief, then a recurrence
#'   or not; without relief, enduring the attack or the emergency room, then
#'   relief there or a stay in hospital. Drug and hospital costs in Canadian
#'   dollars, and QALYs of the day of the attack. The probability of relief
#'   with sumatriptan has the one-way range of Evans et al. and an
#'   illustrative beta distribution; the other inputs are fixed. We took it
#'   from the rdecision package's vignette of the book's model; the tests
#'   reproduce the book's paths and results, and the validation article
#'   compares them with rdecision.
#' * `"tegaderm_tree"`: the decision tree of Jenks et al. (2016), a
#'   chlorhexidine dressing (Tegaderm CHG) or a standard dressing for
#'   catheters, with the bloodstream and local infections and the dermatitis
#'   it may prevent; costs only, in pounds. The one-way ranges are the 95%
#'   intervals of the published distributions, which are not set as PSA
#'   distributions: their log-normal ratios are fitted to a mean, and the
#'   value of a log-normal parameter in PExEasy is its median. We took it
#'   from the rdecision package's vignette "Decision tree with PSA (Jenks
#'   2016)"; the tests give the vignette's costs, and the validation article
#'   its tornado diagram.
#' * `"screening_tree"`: a template of a one-off screening test, with
#'   made-up values: the test finds most people with the disease early (its
#'   sensitivity) and wrongly flags some people free of it (one minus its
#'   specificity), who then need further tests; without screening, some
#'   people with the disease are found early by their symptoms. The app
#'   offers it when a new model is started; the tests compare its results
#'   with a calculation by hand.
#'
#' Patient-level simulations (each strategy's model run patient by patient
#' by PExEasy's simulation engine, adapted from WARDEN):
#'
#' * `"ssd_sim"`: a Sick-Sicker-Dead model with its names, values, one-way
#'   ranges and scenarios: 1,000 patients start sick, may become sicker,
#'   which shortens their remaining life by 20%, and die; the intervention
#'   lowers the hazard of becoming sicker. We took it from the WARDEN
#'   package's vignette "Example for a Sick-Sicker-Dead model" (Sanchez
#'   Alvarez). Its PSA distributions are those of the vignette's PSA. The
#'   vignette's second scenario lists nine values for eight parameters; its
#'   eighth value is left out, so the hazard ratio of that scenario is 0.9.
#'   The tests reproduce the vignette's results exactly with its own code.
#' * `"sick_sicker_microsim"`: the simple Sick-Sicker microsimulation of
#'   Krijkamp et al.'s (2018) tutorial: each year a person's next state is
#'   drawn with `sample.int()` from the row of a transition matrix, and the
#'   costs and QALYs of each year, from year 0 to year 30, are counted at its
#'   start, discounted at 3%. We took it from the tutorial and the code its
#'   authors, of the DARTH workgroup, published with it. The tests compare
#'   its results with the exact expected values of the tutorial's cohort
#'   model.
#' * `"markov_sim"`: a cohort Markov model run as a simulation: one patient
#'   carries the trace of a four-state cohort model through 30 annual cycles,
#'   and the comparator pays the intervention's cost. We took it from the
#'   WARDEN package's article "Example for a Markov Model". Each cycle's
#'   costs and QALYs are set by the event at the cycle's end, so they count
#'   backward, to the previous event (`accumulate = "backward"` in
#'   [pex_settings()]); the article counts them forward, so its totals count
#'   the starting cohort twice and leave out the last cycle. Its event
#'   `cycle` is named `annual`, as `cycle` is a reserved name. Utilities and
#'   costs of 0 are fixed in the PSA.
#' * `"thr_sim"`: the hip replacement model of Briggs, Claxton and Sculpher
#'   (2006) simulated patient by patient in continuous time, for women aged
#'   60, with the parameters at their expected values: the time to revision
#'   from the model's Weibull regression and death from mortality rates that
#'   change at 65, 75 and 85, drawn again at each event and change of age
#'   band. We took it from the hesim package's vignette "Time inhomogeneous
#'   Markov individual-level models"; the tests and the validation article
#'   compare its results with hesim's.
#' * `"cancer_sim"`: the worked example of Incerti and Jansen (2021), a
#'   cancer model with stable disease, progression and death, comparing two
#'   new first-line treatments with standard of care in 1,000 patients whose
#'   age and sex are drawn at the start. From stable disease, progression
#'   and death follow Weibull curves fitted to hesim's simulated data, with
#'   the treatment, sex and age acting on their scales; after progression,
#'   death follows a Weibull curve of the time since progression, and
#'   nobody lives beyond 100. The second line costs more in its first 3
#'   months. A PSA varies the utilities and medical costs only. We took it
#'   from the paper on the hesim package; the tests compare its results with
#'   hesim's.
#' * `"ckd_sim"`: an illustrative simulation, with made-up inputs, of a value
#'   that changes between events: each patient's eGFR falls along a straight
#'   line at a slope of their own, which the new drug slows; dialysis starts
#'   when it reaches 15, at the time [time_to_level()] gives, and an acute
#'   kidney injury lowers it and brings dialysis forward (`change_time`).
#' * `"carers_sim"`: an illustrative simulation, with made-up inputs, of linked
#'   patients: people with dementia and their carers, in pairs (the setting
#'   `group_item`). A carer's quality of life falls while they care; when the
#'   person with dementia moves into a care home or dies, the carer's caring
#'   ends (a reaction of the action `"signal"`), and when the carer dies, the
#'   person moves into a care home sooner (`group_count()`).
#' * `"exacerbations"`: an illustrative simulation, with made-up inputs, of a
#'   chronic disease with exacerbations, such as chronic obstructive
#'   pulmonary disease, over 10 years. Each patient's exacerbations come at
#'   the patient's own rate, from a gamma distribution, so that without
#'   deaths their counts would follow a negative binomial distribution; they
#'   are drawn at the start with `unlist(draw_tte(1, "poisgamma", ...))`, and
#'   the new treatment multiplies the rate by 0.75. Each exacerbation costs
#'   1,500, loses 0.02 QALYs and is fatal with probability 0.02, and patients
#'   also die of other causes. The strategies share each patient's draws (the
#'   seed of the exacerbations, the time of death from other causes and the
#'   first fatal exacerbation, which run items draw for all patients), so the
#'   new treatment's times are those of usual care stretched by 1/0.75, up to
#'   the 47 that the simulation engine draws at most with it (61 with usual
#'   care). The probability of a fatal exacerbation has a one-way range of
#'   0.01 to 0.03 and no PSA distribution, so that a scenario can set it to 0.
#'   The tests and the validation article compare its results with their
#'   exact expected values.
#' * `"ebc_sim"`: early breast cancer: twelve events, first events that depend
#'   on the patient (remission or an early metastasis), adverse events
#'   counted from a random stream, each bringing death forward, and an
#'   instant cost. We took it from the WARDEN package's article "Example in
#'   Early Breast Cancer". As in the article's code, values are computed from
#'   flags before the flags change. The tests reproduce its results exactly
#'   with its own code.
#' * `"ipd_sim"`: the 500 patients of a trial, whose sex and age the formulas
#'   read from the patient data with `patient_value()`, times to progression
#'   and death from Weibull curves fitted to the trial (flexsurv
#'   coefficients), drawn with seeds made from the patient and the run with
#'   `paste0()`, so that an adverse event redraws the same patient's time to
#'   progression. We took it from the WARDEN package's article "Example with
#'   IPD trial data". The sex and age are drawn once with a fixed seed, as
#'   the article draws them without one. The tests reproduce its results
#'   exactly with its own code.
#' * `"colon_sim"` and `"colon_cycles_sim"`: the colon cancer model of
#'   Degeling et al. (2025): up to 10 cycles of adjuvant treatment, each with
#'   a chance of a toxicity, then up to 5 yearly monitoring visits, until a
#'   recurrence from a log-logistic cure model (`qllogis()`), by arm and risk
#'   group. We took both from the WARDEN package's article that rebuilds the
#'   model. `"colon_sim"` is the article's "one to one conversion", with an
#'   event for each cycle and visit; `"colon_cycles_sim"` is its reworked
#'   model, whose costs are counted per cycle, with the article's
#'   probabilistic case drawn by its items in a PSA (the coefficients of the
#'   survival models from multivariate normals). As in the article's code,
#'   the reworked model always counts 10 treatment cycles for the toxicities
#'   and its PSA's probabilities of a toxicity have half the base values as
#'   means. The tests reproduce both models and the PSA exactly with the
#'   article's code.
#' * `"scotcvd_sim"`: the Scottish cardiovascular disease (CVD) model of Lin
#'   and Briggs (2026): 30,000 patients aged 60 have a first event (a
#'   nonfatal coronary heart disease or cerebrovascular disease event, a CVD
#'   death or another death) from Gompertz curves of their risk factors, and
#'   die after a nonfatal one; the treatment lowers the LDL and raises the
#'   HDL cholesterol. Costs and utilities follow restricted cubic splines of
#'   the time and the age, averaged month by month by `adj_val()` with
#'   `vectorized = TRUE`, with the coefficients of the article's workbook and
#'   its calibration. We took it from the WARDEN package's article on the
#'   model. The article's PSA is left out. The tests reproduce its results
#'   exactly with its own code.
#' * `"cycles_sim"` and `"no_cycles_sim"`: a risk of death that grows each
#'   year, a utility that falls with age and a yearly treatment cost, with a
#'   yearly event that updates them, or without it, using `qtimecov()`,
#'   `adj_val()` and a cost counted per cycle. We took both from the WARDEN
#'   package's article "How to Avoid Using Cycles to Speed Up Model". The
#'   tests reproduce the results of both versions exactly with the article's
#'   code.
#' * `"ranges_sim"`: seven parameters with base values, PSA distributions
#'   (the first four vary), one-way ranges and scenarios, in a model of two
#'   years with a constant utility and cost. We took it from the WARDEN
#'   package's article "Selecting inputs". The tests reproduce its base case,
#'   one-way runs and scenarios exactly with the article's own runs.
#' * `"ssd_streams_sim"`: a Sick-Sicker-Dead model in which each patient's
#'   times come from two random streams (`random_stream()`, `draw_n()`) and a
#'   luck adjustment (`set_random_n`) moves the time of death of some
#'   patients who become sicker. The parameters hold the one-way ranges, PSA
#'   distributions and scenarios of the source's sensitivity analysis. We
#'   took it from the WARDEN package's article "Example for a
#'   Sick-Sicker-Dead model with random streams". The tests reproduce its
#'   results exactly with its own code.
#' * `"ebc_psa_sim"`: the early breast cancer model, whose utilities, costs
#'   and coefficients of the times to events are items that draw their own
#'   values in a PSA (`if (psa) ...`, with `mvrnorm()`, `rgamma_mse()` and
#'   `rnorm()`). We took it from the WARDEN package's article "Structural and
#'   Parametric Uncertainty". [pex_replicate()] runs its base case again with
#'   other patients, as the article does 20 times for 50, 100, 500 and 1,000
#'   patients, to show the Monte Carlo error (which the article calls
#'   structural uncertainty); its analysis settings run the article's 20 PSA
#'   samples. The tests reproduce the article's runs, PSA, acceptability
#'   curves and EVPI exactly with its own code.
#' * `"beds_sim"`: the patients of a strategy share 650 beds (`resources`,
#'   with `constrained = TRUE` in [pex_settings()]), asked for with `seize()`
#'   on becoming sicker and released at death; a patient who finds no free
#'   bed joins the queue and dies sooner, and becomes sicker again, taking a
#'   bed, when one is freed. We took it from the WARDEN package's article
#'   "Example for a Resource Constrained Sick-Sicker-Dead model", whose item
#'   `had_to_queue` is named `queued`. The tests reproduce the article's
#'   results constrained and not, its one-way analysis and its repeated runs
#'   exactly with its own code.
#' * `"clinic_sim"`: an operations example (item 205): 1,400 patients
#'   arrive at a clinic over a week and wait for one of three doctors; a
#'   patient who has waited an hour leaves unseen (`leave_queue()`), and with
#'   nurse triage a nurse resolves some patients first. The scenario has four
#'   doctors; [pex_resource_use()] gives the doctors' use day by day.
#' * `"chronic_sim"`: a template of a patient-level simulation with
#'   illustrative numbers (D243), built as *Build a model step by step* builds
#'   one: people aged 60 on average, one in five smokers, who may fall sick,
#'   stay in hospital again and again and die of other causes as they age; a
#'   new treatment lowers the risk of falling sick; each number varies 20%
#'   either way in the PSA.
#'
#' The simulations' earlier names, such as `"warden_ssd"` for `"ssd_sim"`,
#' still open them.
#'
#' The probabilistic distributions of the HIV and Sick-Sicker examples are
#' illustrative approximations of the published ones (with the published
#' correlation of 0.5 between the two Weibull parameters); the hip replacement
#' example has those of hesim's version of the model, including the
#' correlations between its regression coefficients. DSA ranges are the 95%
#' intervals of the distributions, except those of the simulations taken from
#' WARDEN's documentation, which are their sources' own, and that of the
#' probability of a fatal exacerbation in `"exacerbations"`.
#' Each example also has a few illustrative scenarios for
#' [pex_run_scenarios()], which are not part of the publications.
#'
#' @param name Name of the example.
#'
#' @return A `pex_model`.
#' @references
#' Briggs A, Claxton K, Sculpher M. *Decision Modelling for Health Economic
#' Evaluation*. Oxford University Press; 2006.
#'
#' Chancellor JV, Hill AM, Sabin CA, Simpson KN, Youle M. Modelling the cost
#' effectiveness of lamivudine/zidovudine combination therapy in HIV
#' infection. *PharmacoEconomics*. 1997;12(1):54-66.
#'
#' Sonnenberg FA, Beck JR. Markov models in medical decision making: a
#' practical guide. *Medical Decision Making*. 1993;13(4):322-338.
#' \doi{10.1177/0272989X9301300409}
#'
#' Dong H, Buxton M. Early assessment of the likely cost-effectiveness of a
#' new technology: a Markov model with probabilistic sensitivity analysis of
#' computer-assisted total knee replacement. *International Journal of
#' Technology Assessment in Health Care*. 2006;22(2):191-202.
#' \doi{10.1017/S0266462306051014}
#'
#' Alarid-Escudero F, Krijkamp E, Enns EA, et al. An introductory tutorial on
#' cohort state-transition models in R using a cost-effectiveness analysis
#' example. *Medical Decision Making*. 2023;43(1):3-20.
#'
#' Alarid-Escudero F, Krijkamp E, Enns EA, et al. A tutorial on time-dependent
#' cohort state-transition models in R using a cost-effectiveness analysis
#' example. *Medical Decision Making*. 2023;43(1):21-41.
#'
#' Krijkamp EM, Alarid-Escudero F, Enns EA, Jalal HJ, Hunink MGM,
#' Pechlivanoglou P. Microsimulation modeling for health decision sciences
#' using R: a tutorial. *Medical Decision Making*. 2018;38(3):400-422.
#' \doi{10.1177/0272989X18754513}
#'
#' Evans KW, Boan JA, Evans JL, Shuaib A. Economic evaluation of oral
#' sumatriptan compared with oral caffeine/ergotamine for migraine.
#' *PharmacoEconomics*. 1997;12(5):565-577.
#' \doi{10.2165/00019053-199712050-00007}
#'
#' Jenks M, Craig J, Green W, Hewitt N, Arber M, Sims AJ. Tegaderm CHG IV
#' securement dressing for central venous and arterial catheter insertion
#' sites: a NICE medical technology guidance. *Applied Health Economics and
#' Health Policy*. 2016;14(2):135-149. \doi{10.1007/s40258-015-0202-5}
#'
#' Degeling K, Karnon J, van de Ven M, Brennan A, Koffijberg H. Discrete
#' event simulation in R using the 'simmer' package for health economic
#' modelling: a tutorial and illustration in colon cancer. *Applied Health
#' Economics and Health Policy*. 2025;23(6):961-975.
#' \doi{10.1007/s40258-025-00983-8}
#'
#' Lin Z, Briggs A. Beyond the states: developing a discrete event simulation
#' model using R. *PharmacoEconomics*. 2026;44(4):389-408.
#' \doi{10.1007/s40273-025-01560-6}
#'
#' Sims A, Keltie K, Cognigni P. rdecision: decision analytic modelling in
#' health economics. R package version 1.3.1. Vignettes "Introduction to the
#' construction of Markov models", "Markov model with probabilistic
#' sensitivity analysis", "Introduction to the construction of decision
#' trees", "Decision tree with PSA (Jenks 2016)" and the vignette of the
#' sumatriptan model.
#'
#' Incerti D, Jansen JP. hesim: health economic simulation modeling and
#' decision analysis. arXiv:2102.09437; 2021. Its oncology example (section
#' 4.1) and the vignettes "Time inhomogeneous Markov cohort models" and "Time
#' inhomogeneous Markov individual-level models".
#'
#' Sanchez Alvarez J, Lemyre G, Aponte Ribero V. WARDEN: Workflows for Health
#' Technology Assessments in R using Discrete EveNts. R package version 2.0.6;
#' 2026. Vignette "Example for a Sick-Sicker-Dead model" and the articles on
#' its website, <https://jsanchezalv.github.io/WARDEN/>.
#' @export
#'
#' @examples
#' m <- pex_example("thr")
#' m
#' summary(pex_run(m))
pex_example <- function(name = c("hiv", "heart_valve", "thr", "tkr", "sick_sicker",
                                 "sick_sicker_time", "vaccination", "cancer_psm", "cancer_severity",
                                 "lines_psm",
                                 "diet_tree", "migraine_tree", "tegaderm_tree",
                                 "screening_tree", "ssd_sim",
                                 "sick_sicker_microsim", "markov_sim", "thr_sim",
                                 "cancer_sim", "exacerbations", "ckd_sim", "carers_sim",
                                 "ebc_sim", "ipd_sim", "colon_sim",
                                 "colon_cycles_sim", "scotcvd_sim", "cycles_sim",
                                 "no_cycles_sim", "ranges_sim", "ssd_streams_sim",
                                 "ebc_psa_sim", "beds_sim", "chronic_sim", "clinic_sim")) {
  if (length(name) == 1L && name %in% names(.pex_example_aliases)) {
    name <- .pex_example_aliases[[name]]
  }
  name <- match.arg(name)
  model <- switch(name,
                  hiv = .pex_example_hiv(),
                  heart_valve = .pex_example_heart_valve(),
                  thr = .pex_example_thr(),
                  tkr = .pex_example_tkr(),
                  sick_sicker = .pex_example_sick_sicker(),
                  sick_sicker_time = .pex_example_sick_sicker_time(),
                  vaccination = .pex_example_vaccination(),
                  cancer_psm = .pex_example_cancer_psm(),
                  cancer_severity = .pex_example_cancer_severity(),
                  lines_psm = .pex_example_lines_psm(),
                  diet_tree = .pex_example_diet_tree(),
                  migraine_tree = .pex_example_migraine_tree(),
                  tegaderm_tree = .pex_example_tegaderm_tree(),
                  screening_tree = .pex_example_screening_tree(),
                  ssd_sim = .pex_example_ssd_sim(),
                  sick_sicker_microsim = .pex_example_sick_sicker_microsim(),
                  markov_sim = .pex_example_markov_sim(),
                  thr_sim = .pex_example_thr_sim(),
                  cancer_sim = .pex_example_cancer_sim(),
                  exacerbations = .pex_example_exacerbations(),
                  ckd_sim = .pex_example_ckd_sim(),
                  carers_sim = .pex_example_carers_sim(),
                  ebc_sim = .pex_example_ebc_sim(),
                  ipd_sim = .pex_example_ipd_sim(),
                  colon_sim = .pex_example_colon_sim(FALSE),
                  colon_cycles_sim = .pex_example_colon_sim(TRUE),
                  scotcvd_sim = .pex_example_scotcvd_sim(),
                  cycles_sim = .pex_example_cycles_sim(TRUE),
                  no_cycles_sim = .pex_example_cycles_sim(FALSE),
                  ranges_sim = .pex_example_ranges_sim(),
                  ssd_streams_sim = .pex_example_ssd_streams_sim(),
                  ebc_psa_sim = .pex_example_ebc_sim(uncertainty = TRUE),
                  beds_sim = .pex_example_beds_sim(),
                  chronic_sim = .pex_example_chronic_sim(),
                  clinic_sim = .pex_example_clinic_sim())
  pex_dsa_fill_ranges(.pex_example_with_sources(model, name))
}

# A template of a patient-level simulation (D243), built step by step as the
# app's builder builds it from illustrative answers: people aged 60 on
# average, some of them smokers, who may fall sick, stay in hospital again
# and again and die of other causes as they age; a new treatment lowers the
# risk of falling sick. Each number varies 20% either way (D200).
.pex_example_chronic_sim <- function() {
  m <- .pex_wizard_model(list(
    name = "Chronic disease, person by person (template)",
    strategies = c("Current care", "New treatment"), states = c("Healthy", "Sick", "Dead"),
    start = "Healthy", type = "des", patients = 1000, age = 60, age_sd = 8,
    other_death = 1, other_doubling = 8, horizon = "lifetime", cycle = "year",
    moves = data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"), number = c(5, 10)),
    effects = data.frame(strategy = "New treatment", from = "Healthy", to = "Sick", hr = 0.7),
    state_costs = c(Healthy = 200, Sick = 3000),
    strategy_costs = data.frame(strategy = "New treatment", state = c("Healthy", "Sick"),
                                cost = c(800, 800)),
    utilities = c(Healthy = 0.85, Sick = 0.6),
    events = "Stay in hospital",
    event_rates = data.frame(event = "Stay in hospital", state = c("Healthy", "Sick"),
                             rate = c(0.02, 0.3)),
    event_costs = c("Stay in hospital" = 4000),
    event_drops = data.frame(event = "Stay in hospital", drop = 0.2, weeks = 6),
    traits = "Smoker", trait_shares = c(Smoker = 20),
    trait_effects = data.frame(trait = "Smoker", from = "Healthy", to = "Sick", hr = 1.8),
    currency = "GBP", discount = 3.5, wtp = 20000, ranges = 0.2))
  m$description <- paste(
    "A template of a patient-level simulation with illustrative numbers: replace them with",
    "those of your own question. People aged 60 on average (some older, some younger), one",
    "in five of them smokers, who are more likely to fall sick, may fall sick, stay in",
    "hospital again and again, and die of the disease or of other causes as they age; a new",
    "treatment lowers the risk of falling sick. Build such a model from your own answers",
    "with Build a model step by step.", m$description)
  m
}

# The source of each example's values, which its parameters without one take
# (D234). The templates' made-up values (vaccination, cancer_psm,
# screening_tree, chronic_sim) have none, so that the checklist asks for the
# user's own.
.pex_example_sources <- c(
  hiv = paste("Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the",
              "standard errors of the costs are illustrative"),
  heart_valve = paste("Sonnenberg and Beck (1993), as in rdecision's vignette \"Introduction",
                      "to the construction of Markov models\""),
  thr = paste("Briggs, Claxton and Sculpher (2006); the PSA distributions of hesim's version",
              "of the model"),
  tkr = paste("Dong and Buxton (2006), as in rdecision's vignette \"Markov model with",
              "probabilistic sensitivity analysis\""),
  sick_sicker = paste("Alarid-Escudero et al. (2023), the time-independent Sick-Sicker",
                      "tutorial; PSA distributions approximate the tutorial's"),
  sick_sicker_time = paste("Alarid-Escudero et al. (2023), the time-dependent Sick-Sicker",
                           "tutorial; the costs of events and the PSA distributions are",
                           "illustrative"),
  diet_tree = paste("rdecision's vignette \"Introduction to the construction of decision",
                    "trees\" (made-up numbers)"),
  migraine_tree = "Evans et al. (1997), as in Briggs, Claxton and Sculpher (2006), Box 2.3",
  tegaderm_tree = paste("Jenks et al. (2016), Table 4, as in rdecision's vignette \"Decision",
                        "tree with PSA (Jenks 2016)\""),
  ssd_sim = "WARDEN's vignette \"Example for a Sick-Sicker-Dead model\"",
  sick_sicker_microsim = "Krijkamp et al. (2018), the simple microsimulation tutorial",
  markov_sim = "WARDEN's article \"Example for a Markov Model\"",
  thr_sim = paste("Briggs, Claxton and Sculpher (2006), as in hesim's vignette \"Time",
                  "inhomogeneous Markov individual-level models\""),
  cancer_sim = "Incerti and Jansen (2021), the oncology example of the hesim paper",
  lines_psm = paste("hesim's vignette \"Partitioned survival models\" (Incerti and Jansen),",
                    "Weibull fits to its example data psm4_exdata"),
  exacerbations = "Made up for this illustration",
  ebc_sim = "WARDEN's article \"Example in Early Breast Cancer\"",
  ipd_sim = "WARDEN's article \"Example with IPD trial data\"",
  colon_sim = "Degeling et al. (2025), as in WARDEN's article that rebuilds the model",
  colon_cycles_sim = "Degeling et al. (2025), as in WARDEN's article that rebuilds the model",
  scotcvd_sim = "Lin and Briggs (2026)",
  cycles_sim = "WARDEN's article \"How to Avoid Using Cycles to Speed Up Model\"",
  no_cycles_sim = "WARDEN's article \"How to Avoid Using Cycles to Speed Up Model\"",
  ranges_sim = "WARDEN's article \"Selecting inputs\"",
  ssd_streams_sim = paste("WARDEN's article \"Example for a Sick-Sicker-Dead model with random",
                          "streams\""),
  beds_sim = paste("WARDEN's article \"Example for a Resource Constrained Sick-Sicker-Dead",
                   "model\"")
)

.pex_example_with_sources <- function(model, name) {
  src <- .pex_example_sources[name]
  if (is.na(src) || nrow(model$parameters) == 0L) return(model)
  x <- unclass(model)
  blank <- !nzchar(trimws(x$parameters$source))
  x$parameters$source[blank] <- unname(src)
  .pex_as_model(x)
}

# The names of the simulation examples before D174, which still open them.
.pex_example_aliases <- c(
  warden_ssd = "ssd_sim", warden_markov = "markov_sim", warden_inputs = "ranges_sim",
  warden_ssd_stream = "ssd_streams_sim", warden_ebc = "ebc_sim",
  warden_uncertainty = "ebc_psa_sim", warden_cycles = "cycles_sim",
  warden_no_cycles = "no_cycles_sim", warden_ipd = "ipd_sim", warden_colon = "colon_sim",
  warden_colon_cycles = "colon_cycles_sim", warden_ssd_constrained = "beds_sim",
  warden_scotcvd = "scotcvd_sim")

# Sonnenberg and Beck's (1993) prosthetic heart valve, as rdecision's
# vignette SM00 builds it.
.pex_example_heart_valve <- function() {
  pex_model(
    name = "Prosthetic heart valve (Sonnenberg and Beck 1993)",
    description = paste(
      "The Markov model of a patient with a prosthetic heart valve from Sonnenberg and",
      "Beck's (1993) primer on Markov models in medical decision making: patients start",
      "well, may become disabled, and die at a higher rate once disabled. 25 yearly",
      "cycles, counted at their ends, without discounting; QALYs only. We met this",
      "example in the rdecision package's vignette \"Introduction to the construction of",
      "Markov models\", which builds it in R, and took it from there with thanks to its",
      "authors; PExEasy gives the vignette's results (see the validation article)."),
    settings = pex_settings(cycle_length = 1, n_cycles = 25, discount_costs = 0,
                            discount_effects = 0, discount_timing = "end", correction = "end"),
    states = data.frame(name = c("Well", "Disabled", "Dead"), initial = c(1, 0, 0),
                        dead = c(FALSE, FALSE, TRUE)),
    strategies = data.frame(name = "Prosthetic valve",
                            description = "Life with a prosthetic heart valve"),
    parameters = data.frame(
      name = c("p_disabled", "p_dead_well", "p_dead_disabled", "u_disabled"),
      description = c("Yearly probability of becoming disabled when well",
                      "Yearly probability of death when well",
                      "Yearly probability of death when disabled", "Utility when disabled"),
      value = c(0.2, 0.2, 0.4, 0.7)),
    transitions = data.frame(
      from = c("Well", "Well", "Well", "Disabled", "Disabled", "Dead"),
      to = c("Well", "Disabled", "Dead", "Disabled", "Dead", "Dead"),
      expression = c("C", "p_disabled", "p_dead_well", "C", "p_dead_disabled", "1")),
    state_values = data.frame(state = c("Well", "Disabled"), value = "utility",
                              expression = c("1", "u_disabled")))
}

.pex_example_hiv <- function() {
  sA <- "CD4 200-500"
  sB <- "CD4 below 200"
  sC <- "AIDS"
  sD <- "Death"
  pex_model(
    name = "HIV: combination versus monotherapy",
    description = paste(
      "Zidovudine monotherapy versus zidovudine plus lamivudine in HIV",
      "(Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006).",
      "Transition probabilities come from counts of annual transitions",
      "(sampled as a Dirichlet distribution in the PSA). Lamivudine is given",
      "for 2 years, during which combination therapy reduces the risk of",
      "progression. Effects are life years (utility 1 in every living state).",
      "Costs and SEs of the cost parameters are illustrative for the PSA, and so",
      "is the budget table (the people who start each strategy each year)."),
    settings = pex_settings(cycle_length = 1, n_cycles = 20,
                            discount_costs = 0.06, discount_effects = 0,
                            discount_timing = "end", correction = "end",
                            wtp = 20000, currency = "GBP",
                            comparator = "Monotherapy"),
    states = data.frame(
      name = c(sA, sB, sC, sD),
      description = c("State A: CD4 count between 200 and 500 cells/mm3",
                      "State B: CD4 count below 200 cells/mm3",
                      "State C: AIDS", "State D: death"),
      initial = c(1, 0, 0, 0), dead = c(FALSE, FALSE, FALSE, TRUE)),
    strategies = data.frame(
      name = c("Monotherapy", "Combination"),
      description = c("Zidovudine alone",
                      "Zidovudine plus lamivudine for the first 2 years")),
    cost_categories = data.frame(
      name = c("medical", "drug"),
      description = c("Direct medical and community care costs per year",
                      "Drug costs per year")),
    parameters = data.frame(
      name = c("n_AA", "n_AB", "n_AC", "n_AD", "n_BB", "n_BC", "n_BD", "n_CC",
               "n_CD", "rr_comb", "c_med_A", "c_med_B", "c_med_C", "c_zido",
               "c_lami"),
      description = c(
        "Annual transitions observed from A to A (of 1734 from A)",
        "Annual transitions observed from A to B",
        "Annual transitions observed from A to C",
        "Annual transitions observed from A to death",
        "Annual transitions observed from B to B (of 1258 from B)",
        "Annual transitions observed from B to C",
        "Annual transitions observed from B to death",
        "Annual transitions observed from C to C (of 1749 from C)",
        "Annual transitions observed from C to death",
        "Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)",
        "Medical and community costs in state A per year (1701 + 1055)",
        "Medical and community costs in state B per year (1774 + 1278)",
        "Medical and community costs in state C per year (6948 + 2059)",
        "Annual cost of zidovudine", "Annual cost of lamivudine"),
      value = c(1251, 350, 116, 17, 731, 512, 15, 1312, 437, 0.509, 2756, 3052,
                9007, 2278, 2086.5),
      dist = c(rep("gamma", 9), "lognormal", rep("gamma", 3), "fixed", "fixed"),
      se = c(sqrt(c(1251, 350, 116, 17, 731, 512, 15, 1312, 437)),
             (log(0.71) - log(0.365)) / (2 * stats::qnorm(0.975)),
             2756, 3052, 9007, NA, NA)),
    calculations = data.frame(
      name = c("tot_A", "p_AB", "p_AC", "p_AD", "tot_B", "p_BC", "p_BD", "p_CD",
               "rr", "c_lami_t"),
      description = c(
        "Transitions observed from A", "Probability A to B (monotherapy)",
        "Probability A to C (monotherapy)", "Probability A to death (monotherapy)",
        "Transitions observed from B", "Probability B to C (monotherapy)",
        "Probability B to death (monotherapy)", "Probability C to death (monotherapy)",
        "Relative risk applied in this cycle (only during the first 2 years)",
        "Lamivudine cost in this cycle (only during the first 2 years)"),
      expression = c("n_AA + n_AB + n_AC + n_AD", "n_AB / tot_A", "n_AC / tot_A",
                     "n_AD / tot_A", "n_BB + n_BC + n_BD", "n_BC / tot_B",
                     "n_BD / tot_B", "n_CD / (n_CC + n_CD)",
                     "ifelse(cycle <= 2, rr_comb, 1)",
                     "ifelse(cycle <= 2, c_lami, 0)")),
    transitions = data.frame(
      strategy = c(NA, NA, NA, NA, rep("Monotherapy", 6), rep("Combination", 6)),
      from = c(sA, sB, sC, sD, sA, sA, sA, sB, sB, sC, sA, sA, sA, sB, sB, sC),
      to = c(sA, sB, sC, sD, sB, sC, sD, sC, sD, sD, sB, sC, sD, sC, sD, sD),
      expression = c("C", "C", "C", "1",
                     "p_AB", "p_AC", "p_AD", "p_BC", "p_BD", "p_CD",
                     "p_AB * rr", "p_AC * rr", "p_AD * rr", "p_BC * rr",
                     "p_BD * rr", "p_CD * rr")),
    state_values = data.frame(
      strategy = c(rep(NA, 6), rep("Monotherapy", 3), rep("Combination", 3)),
      state = c(sA, sB, sC, sA, sB, sC, sA, sB, sC, sA, sB, sC),
      value = c(rep("utility", 3), rep("medical", 3), rep("drug", 6)),
      expression = c("1", "1", "1", "c_med_A", "c_med_B", "c_med_C",
                     "c_zido", "c_zido", "c_zido", "c_zido + c_lami_t",
                     "c_zido + c_lami_t", "c_zido + c_lami_t")),
    scenarios = data.frame(
      scenario = c("Time horizon 10 years", "Lamivudine for 3 years",
                   "Lamivudine for 3 years", "Discount rates 3.5%",
                   "Discount rates 3.5%"),
      input = c("time_horizon", "rr", "c_lami_t", "discount_costs", "discount_effects"),
      value = c("10", "ifelse(cycle <= 3, rr_comb, 1)", "ifelse(cycle <= 3, c_lami, 0)",
                "0.035", "0.035")),
    budget = data.frame(
      year = rep(1:5, each = 2), strategy = c("Monotherapy", "Combination"),
      current = c(1000, 0, 250, 0, 250, 0, 250, 0, 250, 0),
      new = c(750, 250, 125, 125, 75, 175, 50, 200, 50, 200))
  )
}

.pex_example_thr <- function() {
  beta_se <- function(a, b) sqrt(a * b / ((a + b)^2 * (a + b + 1)))
  # The covariance matrix of the revision regression (Briggs et al. 2006), as
  # given in hesim's vignette "Time inhomogeneous Markov cohort models": it
  # sets the coefficients' standard errors and correlations, so the PSA
  # samples them together.
  vcov <- matrix(c(0.0474501^2, -0.005691, 0.000000028, 0.0000051, 0.000259,
                   -0.005691, 0.207892^2, -0.000783, -0.007247, -0.000642,
                   0.000000028, -0.000783, 0.0052112^2, 0.000033, -0.000111,
                   0.0000051, -0.007247, 0.000033, 0.109066^2, 0.000184,
                   0.000259, -0.000642, -0.000111, 0.000184, 0.3825815^2), 5, 5,
                 dimnames = rep(list(c("lngamma", "cons", "ageC", "maleC", "lnrrNP1")), 2))
  model <- pex_model(
    name = "Total hip replacement: NP1 versus standard prosthesis",
    description = paste(
      "Hip replacement model of Briggs, Claxton and Sculpher (2006). Women",
      "aged 60 receive a standard or a new (NP1) prosthesis. The risk of",
      "revision increases with time since surgery (Weibull regression), and",
      "background mortality depends on age (lookup table). The PSA",
      "distributions are those of hesim's version of the model: the five",
      "regression coefficients are drawn together from a multivariate",
      "normal distribution with their published covariance matrix (see",
      "the correlations between parameters). The calibration targets are",
      "illustrative: those of heemod's calibration vignette."),
    settings = pex_settings(cycle_length = 1, n_cycles = 60,
                            discount_costs = 0.06, discount_effects = 0.015,
                            discount_timing = "start", correction = "start",
                            wtp = 20000, currency = "GBP",
                            comparator = "Standard"),
    states = data.frame(
      name = c("PrimaryTHR", "SuccessP", "RevisionTHR", "SuccessR", "Death"),
      description = c("Primary hip replacement (everyone starts here)",
                      "Successful primary replacement",
                      "Revision of the replacement",
                      "Successful revision", "Death"),
      initial = c(1, 0, 0, 0, 0), dead = c(FALSE, FALSE, FALSE, FALSE, TRUE)),
    strategies = data.frame(
      name = c("Standard", "NP1"),
      description = c("Standard prosthesis", "New prosthesis NP1")),
    cost_categories = data.frame(name = "cost",
                                 description = "Prosthesis and revision costs"),
    parameters = data.frame(
      name = c("age_init", "sex", "omrPTHR", "omrRTHR", "rrr", "cons", "ageC",
               "maleC", "lngamma", "lnrrNP1", "u_successP", "u_revisionTHR",
               "u_successR", "c_revisionTHR", "c_standard", "c_np1"),
      description = c(
        "Age at primary surgery (years)", "Sex (0 = female, 1 = male)",
        "Operative mortality of the primary procedure",
        "Operative mortality of a revision", "Annual re-revision risk",
        "Revision regression: constant", "Revision regression: age coefficient",
        "Revision regression: male coefficient",
        "Revision regression: log of the Weibull shape",
        "Log relative risk of revision, NP1 versus standard",
        "Utility after a successful primary replacement",
        "Utility in the revision year", "Utility after a successful revision",
        "Cost of a revision", "Cost of the standard prosthesis",
        "Cost of the NP1 prosthesis"),
      value = c(60, 0, 0.02, 0.02, 0.04, -5.490935, -0.0367022, 0.768536,
                0.3740968, -1.344474, 0.85, 0.30, 0.75, 5294, 394, 579),
      dist = c("fixed", "fixed", "beta", "beta", "beta", "normal", "normal",
               "normal", "normal", "normal", "beta", "beta", "beta", "gamma",
               "fixed", "fixed"),
      se = c(NA, NA, beta_se(2, 98), beta_se(2, 98), beta_se(4, 96), NA, NA, NA, NA,
             NA, 0.03, 0.03, 0.04, 1487, NA, NA)),
    calculations = data.frame(
      name = c("age", "lambda", "gamma_shape", "rrNP1", "standardRR", "np1RR",
               "mr"),
      description = c(
        "Age during the cycle", "Weibull scale of the revision hazard",
        "Weibull shape of the revision hazard", "Relative risk of revision with NP1",
        "Revision probability in this cycle (standard)",
        "Revision probability in this cycle (NP1)",
        "Background mortality at this age (life table)"),
      expression = c(
        "age_init + cycle", "exp(cons + ageC * age_init + maleC * sex)",
        "exp(lngamma)", "exp(lnrrNP1)",
        "1 - exp(lambda * ((cycle - 1)^gamma_shape - cycle^gamma_shape))",
        "1 - exp(lambda * rrNP1 * ((cycle - 1)^gamma_shape - cycle^gamma_shape))",
        "ifelse(sex == 0, lookup(mr_female, age), lookup(mr_male, age))")),
    tables = data.frame(
      name = rep(c("mr_female", "mr_male"), each = 6),
      x = rep(seq(35, 85, 10), 2),
      y = c(0.00099, 0.0026, 0.0067, 0.0193, 0.0535, 0.1548,
            0.00151, 0.00393, 0.0109, 0.0316, 0.0801, 0.1879)),
    transitions = data.frame(
      strategy = c(NA, NA, NA, "Standard", "NP1", NA, NA, NA, NA, NA, NA, NA),
      from = c("PrimaryTHR", "PrimaryTHR", "SuccessP", "SuccessP", "SuccessP",
               "SuccessP", "RevisionTHR", "RevisionTHR", "SuccessR", "SuccessR",
               "SuccessR", "Death"),
      to = c("SuccessP", "Death", "SuccessP", "RevisionTHR", "RevisionTHR",
             "Death", "SuccessR", "Death", "RevisionTHR", "SuccessR", "Death",
             "Death"),
      expression = c("C", "omrPTHR", "C", "standardRR", "np1RR", "mr", "C",
                     "omrRTHR + mr", "rrr", "C", "mr", "1")),
    state_values = data.frame(
      strategy = c(NA, NA, NA, NA, "Standard", "NP1"),
      state = c("SuccessP", "RevisionTHR", "SuccessR", "RevisionTHR",
                "PrimaryTHR", "PrimaryTHR"),
      value = c("utility", "utility", "utility", "cost", "cost", "cost"),
      expression = c("u_successP", "u_revisionTHR", "u_successR",
                     "c_revisionTHR", "c_standard", "c_np1")),
    scenarios = data.frame(
      scenario = c("Men", "Time horizon 20 years", "Discount rates 3.5%",
                   "Discount rates 3.5%"),
      input = c("sex", "time_horizon", "discount_costs", "discount_effects"),
      value = c("1", "20", "0.035", "0.035")),
    # Illustrative targets, those of heemod's calibration vignette: 2.5 and 0.8
    # of every 1,000 people in revision surgery after 19 years (D101).
    calibration_targets = data.frame(strategy = c("Standard", "NP1"), state = "RevisionTHR",
                                     time = 19, share = c(2.5, 0.8) / 1000),
    calibration_parameters = data.frame(parameter = c("lngamma", "lnrrNP1"))
  )
  pex_set_covariance(model, vcov)
}

# Dong and Buxton's (2006) knee replacement with or without computer-assisted
# surgery, as rdecision's vignette SM02 builds it, with its probabilistic
# distributions: each row of the transition matrix a Dirichlet group whose
# counts are 1,000 times the probabilities (D183, D242), the utilities from
# Beta(u nu, (1 - u) nu), the costs from gammas with standard deviations from
# their 95% ranges, and the effect of computer-assisted surgery on serious
# complications log-normal. The rest of each row is the complement C, its
# probability a member of the row's group.
.pex_example_tkr <- function() {
  ids <- LETTERS[1:9]
  # Each month's transition probabilities, by row (from) and column (to);
  # NA is the rest of the row.
  p <- matrix(c(
    0, 0.01495, 0.04285, NA, 0, 0, 0, 0, 0,
    0, 0, 0.01385, 0, 0.02469, 0.00523, NA, 0, 0.00387,
    0, 0.00921, 0.02505, NA, 0, 0.0025, 0.01701, 0, 0.00387,
    0, 0.00921, 0.01385, NA, 0, 0, 0, 0, 0.00387,
    0, 0.02545, 0, 0, 0, 0, 0, NA, 0.00492,
    0, 0.0159, 0.00816, 0, 0, 0, 0.01701, NA, 0.00492,
    0, 0.00921, 0.01385, NA, 0, 0.0025, 0, 0, 0.00387,
    0, 0, 0, 0, 0.02003, 0.01038, 0, NA, 0.00492,
    0, 0, 0, 0, 0, 0, 0, 0, 1), nrow = 9, byrow = TRUE)
  rest <- is.na(p)
  p[rest] <- (1 - rowSums(p, na.rm = TRUE))[row(p)[rest]]
  cell <- which(p > 0 & row(p) < 9, arr.ind = TRUE)
  cell <- cell[order(cell[, 1L], cell[, 2L]), ]
  from <- ids[cell[, 1L]]
  to <- ids[cell[, 2L]]
  g <- paste0("p_", from, to)
  count <- 1000 * p[cell]
  move <- ifelse(rest[cell], "C", g)
  u <- c(0.72, 0.35, 0.66, 0.78, 0.51, 0.66, 0.72, 0.68)
  nu <- c(0.42, 0.8, 0.32, 0.34, 0.55, 0.57, 0.34, 0.38)
  cost <- c(c_A = 5197, c_E = 7326, c_F = 6234, c_G = 2844)
  cost_sd <- c(6217 - 4218, 11307 - 5086, 7972 - 5043, 5579 - 1428) / (2 * 1.96)
  strategies <- c("Conventional", "Computer-assisted")
  entry <- c(rep("ifelse(cycle == 1, c_A, 0)", 3), "c_E", "c_F", "c_G")
  pex_model(
    name = "Knee replacement: computer-assisted surgery (Dong and Buxton 2006)",
    description = paste(
      "The Markov model of Dong and Buxton (2006), who assessed computer-assisted surgery",
      "for total knee replacement early in its development: after the operation, a patient",
      "may have minor or serious complications, revisions and other treatments, or die,",
      "over 10 years in monthly cycles. Computer-assisted surgery costs 235 more per",
      "operation and lowers the probability of serious complications by 34%. Costs in",
      "pounds and QALYs, both discounted at 3.5%, with the published probabilistic",
      "distributions. We took this example from the rdecision package's vignette",
      "\"Markov model with probabilistic sensitivity analysis\", with thanks to its",
      "authors; PExEasy gives the vignette's costs, and its QALYs, which rdecision",
      "discounts half a month less (see the validation article)."),
    settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120, discount_costs = 0.035,
                            discount_effects = 0.035, discount_timing = "end",
                            correction = "trapezoid", currency = "GBP",
                            comparator = "Conventional"),
    states = data.frame(
      name = ids,
      description = c("TKR operation for knee problems", "TKR with serious complications",
                      "TKR with minor complications", "Normal health after primary TKR",
                      "Complex revision", "Simple revision", "Other treatments",
                      "Normal health after TKR revision", "Death"),
      initial = c(1, rep(0, 8)), dead = c(rep(FALSE, 8), TRUE)),
    strategies = data.frame(name = strategies,
                            description = c("Conventional surgery",
                                            "Computer-assisted surgery")),
    cost_categories = data.frame(name = "operations",
                                 description = "Operations and other treatments"),
    parameters = data.frame(
      name = c(g, paste0("u_", ids[1:8]), names(cost), "c_CAS", "cas_effect"),
      description = c(
        paste0("Monthly probability of moving from ", from, " to ", to,
               ifelse(rest[cell], " (the rest of the row: its transition is C)", "")),
        paste("Utility of state", ids[1:8]),
        "Cost of a knee replacement", "Cost of a complex revision",
        "Cost of a simple revision", "Cost of other treatments",
        "Extra cost of computer-assisted surgery per operation",
        paste("Relative reduction of the probability of serious complications with",
              "computer-assisted surgery (the vignette's log-normal: the article gives no",
              "range)")),
      value = c(p[cell], u, cost, 235, 0.34),
      dist = c(rep("dirichlet", length(g)), rep("beta", 8), rep("gamma", 5), "lognormal"),
      se = c(rep(NA, length(g)), sqrt(u * (1 - u) / (nu + 1)), cost_sd,
             4 * cost_sd[1] / cost[[1]] * 235, log(1.25))),
    dirichlet = data.frame(group = paste("Moves from", from), parameter = g, count = count),
    transitions = data.frame(
      strategy = rep(strategies, each = length(g) + 1L), from = c(from, "I"), to = c(to, "I"),
      expression = c(move, "1", ifelse(to == "B", paste0(move, " * (1 - cas_effect)"), move),
                     "1")),
    state_values = data.frame(state = ids[1:8], value = "utility",
                              expression = paste0("u_", ids[1:8])),
    entry_values = data.frame(
      strategy = rep(strategies, each = 6), state = c("B", "C", "D", "E", "F", "G"),
      value = "operations",
      expression = c(entry, sub("c_([AEF])", "(c_\\1 + c_CAS)", entry))))
}

.pex_example_sick_sicker <- function() {
  trt <- c("SoC", "A", "B", "AB")
  pex_model(
    name = "Sick-Sicker: four treatment strategies",
    description = paste(
      "The Sick-Sicker model (Alarid-Escudero et al. 2023), time-independent",
      "version. A cohort aged 25 is followed to age 100. Treatment A improves",
      "quality of life when Sick; treatment B slows progression from Sick to",
      "Sicker; both are given to everyone who is Sick or Sicker. The horizon",
      "ends at age 100, so the checks warn that part of the cohort is still",
      "alive. PSA distributions approximate those of the tutorial (betas",
      "replace truncated normals)."),
    settings = pex_settings(cycle_length = 1, n_cycles = 75,
                            discount_costs = 0.03, discount_effects = 0.03,
                            discount_timing = "start", correction = "trapezoid",
                            wtp = 100000, currency = "USD", comparator = "SoC"),
    states = data.frame(
      name = c("Healthy", "Sick", "Sicker", "Dead"),
      description = c("Healthy (H)", "Sick (S1)", "Sicker (S2)", "Dead (D)"),
      initial = c(1, 0, 0, 0), dead = c(FALSE, FALSE, FALSE, TRUE)),
    strategies = data.frame(
      name = trt,
      description = c("Standard of care", "Treatment A",
                      "Treatment B", "Treatments A and B")),
    cost_categories = data.frame(name = "cost",
                                 description = "Health care and treatment costs"),
    parameters = data.frame(
      name = c("r_HD", "r_HS1", "r_S1H", "r_S1S2", "hr_S1", "hr_S2",
               "hr_S1S2_trtB", "c_H", "c_S1", "c_S2", "c_trtA", "c_trtB",
               "u_H", "u_S1", "u_S2", "u_trtA"),
      description = c(
        "Rate of death when Healthy (per year)",
        "Rate of becoming Sick when Healthy", "Rate of recovery when Sick",
        "Rate of becoming Sicker when Sick",
        "Hazard ratio of death when Sick versus Healthy",
        "Hazard ratio of death when Sicker versus Healthy",
        "Hazard ratio of becoming Sicker with treatment B",
        "Annual cost when Healthy", "Annual cost when Sick",
        "Annual cost when Sicker", "Annual cost of treatment A",
        "Annual cost of treatment B", "Utility when Healthy",
        "Utility when Sick", "Utility when Sicker",
        "Utility when Sick and treated with A"),
      value = c(0.002, 0.15, 0.5, 0.105, 3, 10, 0.6, 2000, 4000, 15000, 12000,
                13000, 1, 0.75, 0.5, 0.95),
      dist = c("lognormal", "gamma", "gamma", "gamma", "lognormal", "lognormal",
               "lognormal", "gamma", "gamma", "gamma", "gamma", "gamma", "fixed",
               "beta", "beta", "beta"),
      se = c(0.01, 0.0274, 0.0645, 0.0115, 0.01, 0.02, 0.02, 200, 300, 1000,
             1400, 1400, NA, 0.02, 0.03, 0.02)),
    calculations = data.frame(
      name = c("p_HD", "p_S1D", "p_S2D", "p_HS1", "p_S1H", "p_S1S2",
               "p_S1S2_trtB"),
      description = c(
        "Annual probability of death when Healthy",
        "Annual probability of death when Sick",
        "Annual probability of death when Sicker",
        "Annual probability of becoming Sick", "Annual probability of recovery",
        "Annual probability of becoming Sicker",
        "Annual probability of becoming Sicker with treatment B"),
      expression = c("rate_to_prob(r_HD)", "rate_to_prob(r_HD * hr_S1)",
                     "rate_to_prob(r_HD * hr_S2)", "rate_to_prob(r_HS1)",
                     "rate_to_prob(r_S1H)", "rate_to_prob(r_S1S2)",
                     "rate_to_prob(r_S1S2 * hr_S1S2_trtB)")),
    transitions = data.frame(
      strategy = c(rep(NA, 10), "B", "AB"),
      from = c("Healthy", "Healthy", "Healthy", "Sick", "Sick", "Sick", "Sick",
               "Sicker", "Sicker", "Dead", "Sick", "Sick"),
      to = c("Healthy", "Sick", "Dead", "Healthy", "Sick", "Sicker", "Dead",
             "Sicker", "Dead", "Dead", "Sicker", "Sicker"),
      expression = c("C", "(1 - p_HD) * p_HS1", "p_HD", "(1 - p_S1D) * p_S1H",
                     "C", "(1 - p_S1D) * p_S1S2", "p_S1D", "C", "p_S2D", "1",
                     "(1 - p_S1D) * p_S1S2_trtB", "(1 - p_S1D) * p_S1S2_trtB")),
    state_values = data.frame(
      strategy = c(NA, NA, "A", "AB", NA, NA, "SoC", "A", "B", "AB", "SoC", "A",
                   "B", "AB"),
      state = c("Healthy", "Sick", "Sick", "Sick", "Sicker", "Healthy",
                rep("Sick", 4), rep("Sicker", 4)),
      value = c(rep("utility", 5), rep("cost", 9)),
      expression = c("u_H", "u_S1", "u_trtA", "u_trtA", "u_S2", "c_H",
                     "c_S1", "c_S1 + c_trtA", "c_S1 + c_trtB",
                     "c_S1 + c_trtA + c_trtB", "c_S2", "c_S2 + c_trtA",
                     "c_S2 + c_trtB", "c_S2 + c_trtA + c_trtB")),
    scenarios = data.frame(
      scenario = c("Effect of B lasts 10 years", "Time horizon 30 years",
                   "No discounting", "No discounting"),
      input = c("p_S1S2_trtB", "time_horizon", "discount_costs", "discount_effects"),
      value = c("ifelse(cycle <= 10, p_S1S2_trtB, p_S1S2)", "30", "0", "0"))
  )
}

# The Sick-Sicker model with progression that depends on the time spent Sick
# (the Weibull hazard of the time-dependent tutorial) and its transition
# rewards as values on entering a state.
.pex_example_sick_sicker_time <- function() {
  base <- .pex_example_sick_sicker()
  cols <- c("name", "description", "value", "dist", "se")
  par <- base$parameters[, cols]
  par$description[par$name == "r_S1S2"] <-
    "Constant rate of becoming Sicker when Sick (used by a scenario)"
  calc <- base$calculations
  calc$description[calc$name == "p_S1S2"] <-
    "Probability of becoming Sicker in the cycle, by time spent Sick"
  calc$expression[calc$name == "p_S1S2"] <- "rate_to_prob(r_S1S2_cycle)"
  calc$description[calc$name == "p_S1S2_trtB"] <-
    "Probability of becoming Sicker in the cycle with treatment B, by time spent Sick"
  calc$expression[calc$name == "p_S1S2_trtB"] <- "rate_to_prob(r_S1S2_cycle * hr_S1S2_trtB)"
  pex_model(
    name = "Sick-Sicker: progression depends on time spent Sick",
    description = paste(
      "The Sick-Sicker model (Alarid-Escudero et al. 2023) in which the risk",
      "of becoming Sicker grows with the time spent Sick, following the",
      "Weibull hazard of the time-dependent tutorial (scale 0.08, shape 1.1);",
      "treatment B multiplies it by its hazard ratio. The formula of",
      "r_S1S2_cycle uses time_in_state, so the model tracks how long the",
      "cohort has been Sick. Becoming Sick costs $1,000 and 0.01 QALYs; dying",
      "costs $2,000. Mortality is constant, unlike the tutorial's life table,",
      "so the results are not the published ones. PSA distributions are",
      "illustrative; the logarithms of the two Weibull parameters have a",
      "correlation of 0.5."),
    settings = base$settings,
    states = base$states,
    strategies = base$strategies,
    cost_categories = base$cost_categories,
    parameters = rbind(par, data.frame(
      name = c("r_S1S2_scale", "r_S1S2_shape", "du_HS1", "ic_HS1", "ic_D"),
      description = c("Scale of the Weibull hazard of becoming Sicker when Sick",
                      "Shape of the Weibull hazard of becoming Sicker when Sick",
                      "QALYs lost on becoming Sick", "Cost of becoming Sick",
                      "Cost of dying"),
      value = c(0.08, 1.1, 0.01, 1000, 2000),
      dist = c("lognormal", "lognormal", "beta", "gamma", "gamma"),
      se = c(0.25, 0.045, 0.003, 200, 200))),
    correlations = data.frame(parameter_1 = "r_S1S2_scale",
                              parameter_2 = "r_S1S2_shape", correlation = 0.5),
    calculations = rbind(calc, data.frame(
      name = "r_S1S2_cycle",
      description = "Rate of becoming Sicker during the cycle (Weibull cumulative hazard)",
      expression = paste("(r_S1S2_scale * (time_in_state + cycle_length))^r_S1S2_shape -",
                         "(r_S1S2_scale * time_in_state)^r_S1S2_shape"))),
    transitions = base$transitions,
    state_values = base$state_values,
    entry_values = data.frame(strategy = NA, state = c("Sick", "Sick", "Dead"),
                              value = c("qaly", "cost", "cost"),
                              expression = c("-du_HS1", "ic_HS1", "ic_D")),
    scenarios = data.frame(
      scenario = c(rep("Progression does not depend on time Sick", 2),
                   rep("No discounting", 2)),
      input = c("p_S1S2", "p_S1S2_trtB", "discount_costs", "discount_effects"),
      value = c("rate_to_prob(r_S1S2)", "rate_to_prob(r_S1S2 * hr_S1S2_trtB)", "0", "0"))
  )
}

.pex_example_cancer_psm <- function() {
  pex_model(
    name = "Advanced cancer: partitioned survival (illustrative)",
    description = paste(
      "An illustrative partitioned survival model of a new drug for advanced",
      "cancer; the inputs are made up. Progression-free and overall survival",
      "with standard care follow Weibull curves, and the new drug multiplies",
      "the hazards of progression and of death by hazard ratios. The new drug",
      "is given until progression, at 850 a month instead of 500 for",
      "standard care drugs. Monthly cycles over 20 years."),
    type = "psm",
    settings = pex_settings(cycle_length = 1 / 12, n_cycles = 240,
                            discount_costs = 0.035, discount_effects = 0.035,
                            discount_timing = "start", correction = "trapezoid",
                            wtp = 30000, currency = "GBP",
                            comparator = "Standard care", cycle_unit = "months"),
    states = data.frame(
      name = c("Progression-free", "Progressed", "Death"),
      description = c("Alive without progression", "Alive after progression", "Dead"),
      dead = c(FALSE, FALSE, TRUE)),
    strategies = data.frame(
      name = c("Standard care", "New drug"),
      description = c("Standard care drugs",
                      "New drug until progression, then standard care drugs")),
    cost_categories = data.frame(
      name = c("drug", "care"),
      description = c("Drug acquisition", "Health care, including end-of-life care")),
    parameters = data.frame(
      name = c("pfs_shape", "pfs_scale", "os_shape", "os_scale", "hr_pfs", "hr_os",
               "c_soc", "c_new", "c_pf", "c_pd", "c_death", "u_pf", "u_pd"),
      description = c(
        "Shape of the Weibull curve of progression-free survival with standard care",
        "Scale (years) of the Weibull curve of progression-free survival with standard care",
        "Shape of the Weibull curve of overall survival with standard care",
        "Scale (years) of the Weibull curve of overall survival with standard care",
        "Hazard ratio of progression or death, new drug versus standard care",
        "Hazard ratio of death, new drug versus standard care",
        "Monthly cost of standard care drugs", "Monthly cost of the new drug",
        "Monthly cost of health care when progression-free",
        "Monthly cost of health care after progression",
        "Cost of end-of-life care", "Utility when progression-free",
        "Utility after progression"),
      value = c(1.25, 1.10, 1.15, 2.60, 0.60, 0.75, 500, 850, 400, 1200, 5000,
                0.75, 0.55),
      dist = c(rep("lognormal", 6), "fixed", "fixed", "gamma", "gamma", "gamma",
               "beta", "beta"),
      se = c(0.07, 0.06, 0.06, 0.07, 0.10, 0.12, NA, NA, 40, 120, 500, 0.03, 0.05)),
    correlations = data.frame(parameter_1 = c("pfs_shape", "os_shape"),
                              parameter_2 = c("pfs_scale", "os_scale"),
                              correlation = -0.3),
    curves = data.frame(
      strategy = c("Standard care", "New drug", "Standard care", "New drug"),
      state = rep(c("Progression-free", "Progressed"), each = 2),
      expression = c("surv_weibull(time, pfs_shape, pfs_scale)",
                     "surv_weibull(time, pfs_shape, pfs_scale)^hr_pfs",
                     "surv_weibull(time, os_shape, os_scale)",
                     "surv_weibull(time, os_shape, os_scale)^hr_os")),
    state_values = data.frame(
      strategy = c(NA, NA, "Standard care", "New drug", NA, NA, NA),
      state = c("Progression-free", "Progressed", "Progression-free",
                "Progression-free", "Progressed", "Progression-free", "Progressed"),
      value = c("utility", "utility", "drug", "drug", "drug", "care", "care"),
      expression = c("u_pf", "u_pd", "c_soc", "c_new", "c_soc", "c_pf", "c_pd")),
    entry_values = data.frame(state = "Death", value = "care", expression = "c_death"),
    scenarios = data.frame(
      scenario = c("No effect on overall survival", rep("Discounting at 1.5%", 2),
                   "Time horizon 10 years"),
      input = c("hr_os", "discount_costs", "discount_effects", "time_horizon"),
      value = c("1", "0.015", "0.015", "10"))
  )
}

# The illustrative cancer model with NICE's severity weight and a
# distributional analysis ready to run (D334): the analysis settings hold the
# general population's QALYs of a UK cohort aged 65, half men,
# pex_general_qalys("United Kingdom", 65, pex_utility_norms()) with the
# model's discounting (11.7552), and 2,000 patients treated a year.
.pex_example_cancer_severity <- function() {
  m <- .pex_example_cancer_psm()
  m$name <- "Advanced cancer: severity weight and distributional analysis (illustrative)"
  m$description <- paste(
    m$description, "The analysis settings give the expected QALYs of people of the",
    "same age (65) and sex (half men) in the United Kingdom, for NICE's severity",
    "weight, and 2,000 patients treated a year, for the distributional analysis",
    "by deprivation in England.")
  m$analysis_settings <- pex_analysis_settings(general_qalys = 11.7552,
                                               population_people = 2000)
  m
}

# hesim's partitioned survival model of two lines of treatment (vignette
# "Partitioned survival models"): Weibull curves of three endpoints fitted by
# flexsurvreg() to hesim's psm4_exdata with age, sex and strategy as
# covariates, and the vignette's three patients as subgroups (D333).
.pex_example_lines_psm <- function() {
  s <- paste("Strategy", 1:3)
  alive <- c("Progression-free, first line", "Progression-free, second line", "Progressed")
  terms <- c("log_shape", "cons", "age", "female", "s2", "s3")
  what <- c("Log of the Weibull shape", "Intercept of the log scale",
            "Effect of each year of age on the log scale", "Effect of being female on the log scale",
            "Effect of strategy 2 on the log scale", "Effect of strategy 3 on the log scale")
  endpoint <- c("progression on the first line", "progression on the second line", "death")
  coef <- c(0.0117088732, 0.5403774796, -0.01011043476, 0.1375469495, 0.2033425125,
            0.2694026846, 0.331414595, 1.207150958, -0.01036642779, 0.1284012425,
            0.1802494497, 0.2840905866, 0.368907583, 1.603164848, -0.01135913839,
            0.1333408822, 0.1757364532, 0.2613855398)
  coef_se <- c(0.0211041, 0.11758, 0.0018574, 0.053777, 0.0657367, 0.0655836, 0.0216558,
               0.0897858, 0.00141088, 0.0408417, 0.0498547, 0.0496667, 0.0229447, 0.08818,
               0.00136707, 0.0408994, 0.0498448, 0.0495856)
  fit <- "hesim's psm4_exdata, Weibull fit by flexsurv::flexsurvreg() (hesim vignette)"
  # The correlations of each fit's coefficients of 0.1 or more in absolute value.
  pairs <- rbind(c("cons", "age"), c("cons", "female"), c("cons", "s2"), c("cons", "s3"),
                 c("s2", "s3"))
  m <- pex_model(
    name = "Two lines of cancer treatment: partitioned survival (hesim)",
    description = paste(
      "The partitioned survival model of hesim's vignette: three strategies for a",
      "cancer treated in two lines. Three Weibull curves (progression on the first",
      "line, progression on the second line, death) depend on age, sex and strategy,",
      "with annual drug and medical costs and utilities by state. The subgroups are",
      "the vignette's three patients; the base case is the second, a man aged 50.",
      "Cycles of 0.1 year over 12 years."),
    type = "psm",
    settings = pex_settings(cycle_length = 0.1, n_cycles = 120, discount_costs = 0.03,
                            discount_effects = 0.03, discount_timing = "middle",
                            correction = "trapezoid", wtp = 100000, currency = "USD",
                            comparator = s[1]),
    states = data.frame(
      name = c(alive, "Death"),
      description = c("Alive on the first line without progression",
                      "Alive on the second line without progression",
                      "Alive after progression on the second line", "Dead"),
      dead = c(FALSE, FALSE, FALSE, TRUE)),
    strategies = data.frame(name = s, description = paste("hesim's strategy", 1:3)),
    cost_categories = data.frame(name = c("drug", "medical"), unit = "year",
                                 description = c("Drug acquisition, a year",
                                                 "Medical care, a year")),
    parameters = data.frame(
      name = c(paste0("e", rep(1:3, each = 6), "_", terms), "age", "female", "u_pf1",
               "u_pf2", "u_pd", "c_drug_1", "c_drug_2", "c_drug_3", "mc_cons", "mc_female",
               "mc_pf2", "mc_pd"),
      description = c(
        paste0(rep(what, 3), ", time to ", rep(endpoint, each = 6)),
        "Age at the start (years)", "Female (1) or male (0)",
        "Utility when progression-free on the first line",
        "Utility when progression-free on the second line", "Utility after progression",
        paste("Yearly drug cost of strategy", 1:3),
        "Yearly medical cost on the first line, men",
        "Additional yearly medical cost of women",
        "Difference in yearly medical cost on the second line",
        "Difference in yearly medical cost after progression"),
      value = c(coef, 50, 0, 0.85, 0.75, 0.65, 120000, 130000, 200000, 32563.32224,
                2147.034657, -5630.30749, 1756.559573),
      dist = c(rep("normal", 18), "fixed", "fixed", rep("uniform", 3), rep("fixed", 3),
               rep("normal", 4)),
      se = c(coef_se, rep(NA, 8), 2170.26, 2110.15, 2561.32, 2561.32),
      min = c(rep(NA, 20), 0.8, 0.7, 0.6, rep(NA, 7)),
      max = c(rep(NA, 20), 0.9, 0.8, 0.7, rep(NA, 7)),
      source = c(rep(fit, 18), rep("hesim vignette's patients", 2),
                 rep("hesim's psm4_exdata$utility", 3), rep("hesim's psm4_exdata$costs$drugs", 3),
                 rep("hesim's psm4_exdata$costs$medical, linear regression", 4))),
    correlations = data.frame(
      parameter_1 = c(paste0("e", rep(1:3, each = 5), "_", pairs[, 1]), "mc_cons", "mc_cons",
                      "mc_cons", "mc_pf2"),
      parameter_2 = c(paste0("e", rep(1:3, each = 5), "_", pairs[, 2]), "mc_female",
                      "mc_pf2", "mc_pd", "mc_pd"),
      correlation = c(-0.8928, -0.2102, -0.2732, -0.2430, 0.4895,
                      -0.8989, -0.2049, -0.2815, -0.2391, 0.4861,
                      -0.8965, -0.2390, -0.2864, -0.2342, 0.4793,
                      -0.5510, -0.5901, -0.5901, 0.5)),
    calculations = data.frame(
      name = c(paste0("shape", 1:3), paste0("lp", 1:3)),
      expression = c(paste0("exp(e", 1:3, "_log_shape)"),
                     paste0("e", 1:3, "_cons + e", 1:3, "_age * age + e", 1:3,
                            "_female * female"))),
    curves = data.frame(
      strategy = rep(s, times = 3),
      state = rep(alive, each = 3),
      expression = c(vapply(1:3, function(k) c(
        sprintf("surv_weibull(time, shape%d, exp(lp%d))", k, k),
        sprintf("surv_weibull(time, shape%d, exp(lp%d + e%d_s2))", k, k, k),
        sprintf("surv_weibull(time, shape%d, exp(lp%d + e%d_s3))", k, k, k)), character(3)))),
    state_values = data.frame(
      strategy = c(NA, NA, NA, rep(s, each = 3), NA, NA, NA),
      state = c(alive, rep(alive, 3), alive),
      value = c(rep("utility", 3), rep("drug", 9), rep("medical", 3)),
      expression = c("u_pf1", "u_pf2", "u_pd", rep(paste0("c_drug_", 1:3), each = 3),
                     "mc_cons + mc_female * female", "mc_cons + mc_female * female + mc_pf2",
                     "mc_cons + mc_female * female + mc_pd")))
  pex_set_subgroups(m, data.frame(age = c(45, 50, 60), female = c(0, 0, 1)),
                    names = paste("Patient", 1:3),
                    descriptions = c("A man aged 45", "A man aged 50", "A woman aged 60"))
}

# A template of a vaccine whose protection wanes (D210), with made-up values.
.pex_example_vaccination <- function() {
  nv <- "No vaccination"
  va <- "Vaccination"
  pex_model(
    name = "Vaccination: protection that wanes (illustrative)",
    description = paste(
      "A template of a vaccine given once at age 65, with made-up values to replace",
      "with your own. Each year, people who are Well may fall ill: an illness costs",
      "money and QALYs, a few people die of it and some are left with long-term",
      "effects. The vaccine prevents a share of the illnesses, its efficacy, and its",
      "protection halves every few years. People also die of other causes, by a",
      "Gompertz curve of age. Yearly cycles until age 105."),
    settings = pex_settings(cycle_length = 1, n_cycles = 40, wtp = 20000,
                            currency = "GBP", comparator = nv),
    states = data.frame(
      name = c("Well", "Long-term effects", "Dead"),
      description = c("Alive without long-term effects of the illness",
                      "Alive with long-term effects of the illness", "Death"),
      initial = c(1, 0, 0), dead = c(FALSE, FALSE, TRUE)),
    strategies = data.frame(
      name = c(nv, va),
      description = c("No vaccine", "The vaccine, given once at the start")),
    cost_categories = data.frame(
      name = c("vaccine", "illness"),
      description = c("The vaccine and giving it",
                      "Treating the illness and its long-term effects")),
    parameters = data.frame(
      name = c("age_start", "mort_a", "mort_b", "p_ill", "efficacy", "half_life",
               "p_fatal", "p_long_term", "c_vaccine", "c_illness", "c_long_term",
               "u_well", "q_loss_illness", "u_long_term"),
      description = c(
        "Age at vaccination (years)",
        "Death from other causes: Gompertz scale (illustrative)",
        "Death from other causes: Gompertz shape (illustrative)",
        "Yearly probability of the illness without the vaccine",
        "Efficacy of the vaccine just after it is given: the share of illnesses it prevents",
        "Years after which the protection of the vaccine has halved",
        "Probability of dying of the illness (case fatality)",
        "Probability of long-term effects after the illness",
        "Cost of the vaccine and of giving it",
        "Cost of treating an illness",
        "Yearly cost of care with long-term effects",
        "Utility when Well",
        "QALYs lost to an illness",
        "Utility with long-term effects"),
      value = c(65, 0.00003, 0.095, 0.01, 0.6, 5, 0.02, 0.05, 100, 800, 2000, 0.8,
                0.01, 0.6),
      dist = c("fixed", "fixed", "fixed", "beta", "beta", "gamma", "beta", "beta",
               "fixed", "gamma", "gamma", "beta", "gamma", "beta"),
      se = c(NA, NA, NA, 0.002, 0.08, 1, 0.005, 0.01, NA, 160, 400, 0.03, 0.003, 0.05)),
    calculations = data.frame(
      name = c("age", "p_other_death", "protection", "p_ill_vaccinated"),
      description = c("Age at the start of the cycle",
                      "Yearly probability of death from other causes at this age",
                      "Share of illnesses the vaccine still prevents this year",
                      "Yearly probability of the illness after the vaccine"),
      expression = c("age_start + time", "rate_to_prob(mort_a * exp(mort_b * age))",
                     "efficacy * 0.5^(time / half_life)", "p_ill * (1 - protection)")),
    transitions = data.frame(
      strategy = c(NA, nv, va, nv, va, NA, NA, NA),
      from = c("Well", "Well", "Well", "Well", "Well", "Long-term effects",
               "Long-term effects", "Dead"),
      to = c("Well", "Long-term effects", "Long-term effects", "Dead", "Dead",
             "Long-term effects", "Dead", "Dead"),
      expression = c("C", "p_ill * p_long_term", "p_ill_vaccinated * p_long_term",
                     "p_other_death + p_ill * p_fatal",
                     "p_other_death + p_ill_vaccinated * p_fatal", "C", "p_other_death",
                     "1")),
    state_values = data.frame(
      strategy = c(nv, va, nv, va, NA, NA),
      state = c("Well", "Well", "Well", "Well", "Long-term effects", "Long-term effects"),
      value = c("utility", "utility", "illness", "illness", "utility", "illness"),
      expression = c("u_well - p_ill * q_loss_illness",
                     "u_well - p_ill_vaccinated * q_loss_illness", "p_ill * c_illness",
                     "p_ill_vaccinated * c_illness", "u_long_term", "c_long_term")),
    start_values = data.frame(strategy = va, state = "Well", value = "vaccine",
                              expression = "c_vaccine"),
    scenarios = data.frame(
      scenario = c("Protection halves after 10 years", "Protection halves after 2 years"),
      input = "half_life", value = c("10", "2"))
  )
}
