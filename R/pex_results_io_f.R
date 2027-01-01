# Results kept with the model in its file (item 140) --------------------------------
#
# The app saves the analyses that are current with the model (a PSA, a DSA,
# scenarios, a simulation's base case) in the app's part of the file and
# shows them again when the file is opened, without running them again. The
# results are written as data only: numbers as text that reads back exactly,
# text, true and false, with their dimensions, names and PExEasy's classes;
# reading them makes nothing but such data, never code. A result's model
# (the model it ran, with its scenario or left-out strategies) is written as
# a model file is, and read back by pex_from_json(). A fingerprint of the
# model (its parts that change results) is kept with them, and results whose
# fingerprint differs from the opened model's are not shown.

# The attributes a kept result's other attributes cannot set (D417).
.pex_results_structural <- c("class", "dim", "dimnames", "names", "row.names", "levels", "tsp",
                             "comment", "srcref")

# The classes a kept result can carry.
.pex_results_classes <- c("pex_psa", "pex_dsa", "pex_scenarios", "data.frame",
                          "pex_psa_scenarios", "pex_psa_subgroups", "pex_subgroups")

# The most a file keeps of results, written (bytes).
.pex_results_max_bytes <- 30 * 1024^2

# A fingerprint of the parts of a model that change its results: the MD5 sum
# of its JSON without the parts .pex_same_results() leaves out, or NA where
# it cannot be computed.
.pex_model_fingerprint <- function(model) {
  neutral <- c("observed", "parameter_groups", "budget", "price_changes", "budget_scenarios",
               "budget_prevalent", "calibration_targets", "calibration_parameters",
               "review_notes", "expected", "present", "dossier", "front", "cell_links", "sealed")
  tryCatch({
    x <- unclass(model)
    for (nm in neutral) x[[nm]] <- NULL
    x$analysis_settings <- pex_analysis_settings()
    if (is.data.frame(x$parameters)) x$parameters$source <- rep("", nrow(x$parameters))
    f <- tempfile(fileext = ".json")
    on.exit(unlink(f), add = TRUE)
    writeLines(pex_to_json(.pex_as_model(x), pretty = FALSE), f, useBytes = TRUE)
    # tools by name: the web build lists only the packages it bundles, and
    # tools comes with R and webR.
    unname(getExportedValue("tools", "md5sum")(f))
  }, error = \(e) NA_character_)
}

# An R value as data for JSON: list(t = type, v = values, d = dim, n = names,
# dn = dimnames, c = class, a = other atomic attributes). Numbers are text in
# C's hexadecimal notation (sprintf("%a")), which as.numeric() reads back as
# the same number on every system: decimal text with 17 significant digits
# does not on those where R reads it without a long double of more
# precision, such as macOS on Apple's processors. Files whose numbers are
# decimal text, written before, read as before.
.pex_results_encode <- function(x, depth = 0L) {
  if (depth > 20L) stop("The results are nested too deeply to keep.", call. = FALSE)
  # Functions, environments and other objects are not data: left out, with
  # their attributes (a function's srcref among them).
  if (is.null(x) || !(is.atomic(x) || is.list(x))) return(list(t = "null"))
  if (is.factor(x)) x <- as.character(x)
  cls <- intersect(class(x), .pex_results_classes)
  extra <- setdiff(names(attributes(x)), c("names", "dim", "dimnames", "class", "row.names"))
  attrs <- list()
  for (a in extra) {
    v <- attr(x, a)
    if (is.atomic(v) && is.null(dim(v)) && length(v) <= 1000L) {
      attrs[[a]] <- .pex_results_encode(unclass(v), depth + 1L)
    }
  }
  out <- if (is.data.frame(x)) {
    list(t = "df", v = lapply(unclass(x), .pex_results_encode, depth = depth + 1L),
         n = names(x), r = nrow(x))
  } else if (is.list(x)) {
    keep <- names(x) %||% rep("", length(x))
    items <- lapply(seq_along(x), function(k) {
      if (identical(keep[k], "model") && inherits(x[[k]], "pex_model")) {
        list(t = "model", v = pex_to_json(x[[k]], pretty = FALSE))
      } else {
        .pex_results_encode(x[[k]], depth + 1L)
      }
    })
    list(t = "list", v = items, n = names(x))
  } else if (is.double(x) || is.integer(x)) {
    v <- if (is.integer(x)) as.character(x) else sprintf("%a", x)
    v[is.na(x)] <- "NA"
    list(t = if (is.integer(x)) "int" else "num", v = v, n = names(x))
  } else if (is.logical(x)) {
    list(t = "lgl", v = ifelse(is.na(x), "NA", ifelse(x, "T", "F")), n = names(x))
  } else if (is.character(x)) {
    # A missing value is kept as its position, with "" in its place, as JSON's
    # null would be dropped from the values and shift the others.
    list(t = "chr", v = ifelse(is.na(x), "", x), na = which(is.na(x)), n = names(x))
  } else {
    # Complex and raw vectors are not kept.
    list(t = "null")
  }
  if (!is.null(dim(x)) && !is.data.frame(x)) {
    out$d <- dim(x)
    if (!is.null(dimnames(x))) {
      out$dn <- lapply(dimnames(x), \(v) if (is.null(v)) list() else as.character(v))
      out$dnn <- names(dimnames(x))
    }
  }
  if (length(cls) > 0L && !identical(cls, "data.frame")) out$c <- cls
  if (length(attrs) > 0L) out$a <- attrs
  out
}

# The value .pex_results_encode() wrote, read from parse_json()'s lists
# (simplifyVector = FALSE).
.pex_results_decode <- function(x, depth = 0L) {
  if (depth > 20L || !is.list(x) || !is.character(x$t) || length(x$t) != 1L) {
    stop("The kept results cannot be read.", call. = FALSE)
  }
  text <- function(v) {
    v <- unlist(v, use.names = FALSE)
    if (is.null(v)) character(0) else as.character(v)
  }
  nms <- if (!is.null(x$n)) text(x$n)
  out <- switch(x$t,
    null = NULL,
    model = pex_from_json(text(x$v)),
    num = suppressWarnings(as.numeric(text(x$v))),
    int = suppressWarnings(as.integer(text(x$v))),
    lgl = c(T = TRUE, F = FALSE)[text(x$v)],
    chr = {
      v <- text(x$v)
      na <- as.integer(unlist(x$na))
      if (length(na) > 0L) v[na[na >= 1L & na <= length(v)]] <- NA_character_
      v
    },
    list = lapply(x$v, .pex_results_decode, depth = depth + 1L),
    df = {
      cols <- lapply(x$v, .pex_results_decode, depth = depth + 1L)
      r <- as.integer(unlist(x$r))
      if (length(cols) != length(nms) || any(lengths(cols) != r)) {
        stop("The kept results cannot be read.", call. = FALSE)
      }
      names(cols) <- nms
      nms <- NULL
      structure(cols, class = "data.frame", row.names = seq_len(r))
    },
    stop("The kept results cannot be read.", call. = FALSE))
  if (identical(x$t, "lgl")) out <- unname(out)
  if (!is.null(nms) && length(nms) == length(out)) names(out) <- nms
  if (!is.null(x$d)) {
    d <- as.integer(unlist(x$d))
    if (prod(d) != length(out)) stop("The kept results cannot be read.", call. = FALSE)
    dim(out) <- d
    if (!is.null(x$dn)) {
      dn <- lapply(x$dn, \(v) if (length(v) == 0L) NULL else text(v))
      if (!is.null(x$dnn)) names(dn) <- text(x$dnn)
      if (length(dn) == length(d)) dimnames(out) <- dn
    }
  }
  # Nothing carries attributes (a file kept before the encoder left a
  # function's out whole is still read).
  # The attributes that give a value's structure or kind come from their own
  # fields (class only from PExEasy's classes), never from the others (D417).
  if (!is.null(out)) {
    for (a in setdiff(names(x$a), .pex_results_structural)) {
      attr(out, a) <- .pex_results_decode(x$a[[a]], depth + 1L)
    }
  }
  cls <- intersect(text(x$c), .pex_results_classes)
  if (length(cls) > 0L) class(out) <- cls
  out
}

# The results kept for a model: list(fingerprint, version, kinds...) of the
# named results given (NULL ones left out), or NULL when there are none or
# they would make the file too large.
.pex_results_part <- function(model, results) {
  results <- results[!vapply(results, is.null, logical(1))]
  if (length(results) == 0L) return(NULL)
  part <- c(list(fingerprint = .pex_model_fingerprint(model), version = .pex_version()),
            lapply(results, .pex_results_encode))
  size <- tryCatch(utils::object.size(part), error = \(e) Inf)
  if (size > .pex_results_max_bytes) return(NULL)
  part
}

# The kept results of a file's app part, decoded, for `model`: a named list,
# or NULL when the file keeps none, they cannot be read, or the model's
# fingerprint differs from theirs.
.pex_results_read <- function(part, model) {
  if (!is.list(part) || length(part) == 0L) return(NULL)
  saved <- unlist(part$fingerprint)
  now <- .pex_model_fingerprint(model)
  if (length(saved) != 1L || is.na(now) || !identical(as.character(saved), now)) return(NULL)
  kinds <- setdiff(names(part), c("fingerprint", "version"))
  out <- lapply(kinds, function(k) {
    tryCatch(.pex_results_decode(part[[k]]), error = \(e) NULL)
  })
  names(out) <- kinds
  out[!vapply(out, is.null, logical(1))]
}
