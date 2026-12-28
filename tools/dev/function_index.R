# The function index, dev/function-index.md: for each file of R/, its
# top-level functions with their lines and a one-line summary. The summaries
# are written by hand; this script keeps the lines true and the list whole.
#   Rscript tools/dev/function_index.R           update the lines, move entries
#                                                to the file that defines them,
#                                                add the functions not listed
#   Rscript tools/dev/function_index.R --check   change nothing; fail when the
#                                                index is out of date
# An entry is the names in backticks just before a line range such as
# [L10–20] (or [L10]); a range covers its names from the first to the last.
# A function added here gets its roxygen title or the comment above it as its
# summary, to be improved by hand. Entries whose functions no longer exist are
# reported, never deleted: remove them by hand. Run from the repository root.
args <- commandArgs(trailingOnly = TRUE)
check_only <- "--check" %in% args
index_path <- file.path("dev", "function-index.md")
if (!file.exists(index_path)) stop("Run this from the repository's root.", call. = FALSE)
dash <- "\u2013"
range_re <- paste0("\\[L([0-9]+)(", dash, "([0-9]+))?\\]")
header_re <- "^\\*\\*`(R/[^`]+)`\\*\\*"

# Each top-level assignment of a file: its name, lines, and whether it is a
# function.
definitions <- function(path) {
  exprs <- parse(path, keep.source = TRUE, encoding = "UTF-8")
  refs <- attr(exprs, "srcref")
  ops <- c("<-", "=")
  rows <- lapply(seq_along(exprs), function(k) {
    e <- exprs[[k]]
    if (!is.call(e) || !as.character(e[[1L]])[1L] %in% ops || !is.name(e[[2L]])) return(NULL)
    value <- e[[3L]]
    while (is.call(value) && as.character(value[[1L]])[1L] %in% ops) value <- value[[3L]]
    data.frame(name = as.character(e[[2L]]), first = refs[[k]][1L], last = refs[[k]][3L],
               fun = is.call(value) && identical(value[[1L]], as.name("function")))
  })
  rows <- do.call(rbind, rows)
  if (is.null(rows)) data.frame(name = character(), first = integer(), last = integer(), fun = logical()) else rows
}

# The summary of a function not yet listed: its roxygen title, else the first
# sentence of the comment just above it.
auto_summary <- function(src, first) {
  k <- first - 1L
  block <- character()
  while (k >= 1L && grepl("^#", src[k])) {
    block <- c(src[k], block)
    k <- k - 1L
  }
  roxygen <- trimws(sub("^#' ?", "", block[startsWith(block, "#'")]))
  if (length(roxygen)) {
    title_end <- which(!nzchar(roxygen) | startsWith(roxygen, "@"))
    roxygen <- roxygen[seq_len(if (length(title_end)) title_end[1L] - 1L else length(roxygen))]
  }
  comment <- trimws(sub("^#+ ?", "", block[!startsWith(block, "#'")]))
  text <- paste(if (length(roxygen)) roxygen else comment[nzchar(comment)], collapse = " ")
  if (!nzchar(text)) return("Not described yet")
  sentence <- sub("^(.*?[.;])(\\s.*)?$", "\\1", text, perl = TRUE)
  if (nchar(sentence) > 200L) sentence <- paste0(substr(sentence, 1L, 197L), "...")
  sub("[.;:]$", "", sentence)
}

# The entries of one bullet line: the line split at backticks (even parts are
# code), and for each range its text part, its position there and its names,
# the code parts just before it joined by nothing but " / ", ", " or "and".
entries_of <- function(line) {
  parts <- strsplit(line, "`", fixed = TRUE)[[1L]]
  if (endsWith(line, "`")) parts <- c(parts, "")
  out <- list()
  for (p in seq(1L, length(parts), by = 2L)) {
    hits <- gregexpr(range_re, parts[p], perl = TRUE)[[1L]]
    if (hits[1L] == -1L) next
    for (h in seq_along(hits)) {
      before <- substr(parts[p], 1L, hits[h] - 1L)
      names <- character()
      if (h == 1L && p > 1L && grepl("^\\s*$", before)) {
        q <- p - 1L
        repeat {
          names <- c(sub("\\(.*$", "", parts[q]), names)
          if (q < 3L || !grepl("^\\s*(/|,|and|or)?\\s*$", parts[q - 1L])) break
          q <- q - 2L
        }
      }
      names <- names[nzchar(names) & !grepl("\\s", names)]
      out[[length(out) + 1L]] <- list(part = p, hit = h, names = names,
                                      single = attr(hits, "capture.length")[h, 2L] == 0L)
    }
  }
  list(parts = parts, entries = out)
}

files <- sort(list.files("R", pattern = "\\.R$", full.names = TRUE))
defs <- lapply(files, definitions)
names(defs) <- files
sources <- lapply(files, readLines, encoding = "UTF-8", warn = FALSE)
names(sources) <- files
where <- do.call(rbind, lapply(files, function(f) if (nrow(defs[[f]])) data.frame(name = defs[[f]]$name, file = f)))

original <- readLines(index_path, encoding = "UTF-8", warn = FALSE)
index <- original
sections <- function(index) {
  current <- ""
  vapply(index, function(l) {
    if (grepl(header_re, l)) current <<- sub(paste0(header_re, ".*$"), "\\1", l)
    current
  }, "", USE.NAMES = FALSE)
}

# 1. Entries filed under a file that does not define them, when every name
# they give is defined in one other file, move to the end of that file's
# section.
section_of <- sections(index)
moves <- list()
for (k in which(startsWith(index, "- ") & nzchar(section_of))) {
  nm <- unlist(lapply(entries_of(index[k])$entries, `[[`, "names"))
  if (!length(nm) || any(nm %in% defs[[section_of[k]]]$name)) next
  home <- unique(where$file[where$name %in% nm])
  if (length(home) == 1L && home %in% sub(paste0(header_re, ".*$"), "\\1", index[grepl(header_re, index)])) {
    moves[[length(moves) + 1L]] <- list(line = k, to = home)
  }
}
if (length(moves)) {
  moved <- vapply(moves, `[[`, 0L, "line")
  lines <- index[moved]
  index <- index[-moved]
  for (j in seq_along(moves)) {
    section_of <- sections(index)
    rows <- which(section_of == moves[[j]]$to)
    at <- max(rows[startsWith(index[rows], "- ")], rows[1L])
    index <- append(index, lines[j], after = at)
  }
}

# 2. Every range set from the definitions.
section_of <- sections(index)
problems <- character()
listed <- list()
for (k in which(startsWith(index, "- ") & nzchar(section_of))) {
  f <- section_of[k]
  parsed <- entries_of(index[k])
  if (!length(parsed$entries)) next
  if (!f %in% files) {
    problems <- c(problems, sprintf("%s: listed in the index, but the file does not exist", f))
    next
  }
  d <- defs[[f]]
  parts <- parsed$parts
  for (e in rev(parsed$entries)) {
    nm <- e$names
    listed[[f]] <- c(listed[[f]], nm)
    found <- nm[nm %in% d$name]
    if (!length(found)) {
      if (length(nm)) {
        problems <- c(problems, sprintf("%s: %s is not a top-level definition of this file", f,
                                        paste(nm, collapse = ", ")))
      }
      next
    }
    first <- d$first[match(found[1L], d$name)]
    last <- d$last[match(found[length(found)], d$name)]
    new <- if (e$single) sprintf("[L%d]", first) else sprintf("[L%d%s%d]", first, dash, last)
    hits <- gregexpr(range_re, parts[e$part], perl = TRUE)[[1L]]
    old <- regmatches(parts[e$part], list(hits))[[1L]]
    old[e$hit] <- new
    regmatches(parts[e$part], list(hits)) <- list(old)
  }
  index[k] <- paste(parts, collapse = "`")
}

# 3. Functions not listed yet, at the end of their file's section (or of the
# index, for a file the index does not have).
added <- 0L
for (f in files) {
  d <- defs[[f]]
  missing <- d[d$fun & !d$name %in% listed[[f]], , drop = FALSE]
  if (!nrow(missing)) next
  summaries <- if (f == file.path("R", "RcppExports.R")) {
    rep("Generated by Rcpp::compileAttributes(): calls the compiled function of src/", nrow(missing))
  } else {
    vapply(missing$first, function(x) auto_summary(sources[[f]], x), "")
  }
  bullets <- sprintf("- `%s()` [L%d%s%d]: %s", missing$name, missing$first, dash, missing$last, summaries)
  added <- added + length(bullets)
  section_of <- sections(index)
  rows <- which(section_of == f)
  if (length(rows)) {
    index <- append(index, bullets, after = max(rows[startsWith(index[rows], "- ")], rows[1L]))
  } else {
    index <- c(index, "", sprintf("**`%s`** \u2014 Not described yet", f), bullets)
  }
}

for (p in problems) message(p)
if (check_only) {
  stale <- !identical(index, original)
  if (stale) {
    message(sprintf("The index is out of date (%d entries in the wrong section, %d functions not listed, ",
                    length(moves), added), "or wrong lines). Run: Rscript tools/dev/function_index.R")
  }
  if (length(problems)) message(length(problems), " entries to correct by hand (above).")
  if (stale || length(problems)) quit(status = 1L)
  cat("The function index is up to date.\n")
} else {
  changed <- sum(index[seq_len(min(length(index), length(original)))] !=
                   original[seq_len(min(length(index), length(original)))])
  if (!identical(index, original)) writeLines(index, index_path, useBytes = TRUE)
  cat(sprintf("Function index: %d entries moved to their file, %d functions added, %d to correct by hand.\n",
              length(moves), added, length(problems)))
}
