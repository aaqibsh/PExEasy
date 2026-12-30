# The checks before each commit, in under a minute:
#   Rscript tools/dev/checks.R [base]
# They look at what changed since the branch left `base` (default
# origin/main), committed or not, new files included:
# 1. PExEasy's own files (R/pex_*, its tests, inst/pexeasy, src/pex_*): added
#    lines at most 102 characters, roxygen lines at most 80. WARDEN's files
#    keep their own style, and lines that only moved are not checked again.
# 2. No function defined twice in R/.
# 3. No new e-mail address in added lines but the project's support address,
#    the commit trailers' noreply addresses, those of DESCRIPTION and the
#    reserved example domains (an address in a line that was rewritten is
#    not new).
# 4. NEWS.md bullets on one line each.
# 5. The function index and the decisions' index up to date.
# 6. pkgdown::check_pkgdown(), when pkgdown is installed.
# 7. UK spelling (D382) in the lines added: prose, comments and messages, as
#    tools/dev/uk_spelling.R reads them.
# Run from the repository's root; it fails (status 1) when a check fails.
args <- commandArgs(trailingOnly = TRUE)
base <- if (length(args)) args[[1L]] else "origin/main"
if (!file.exists("DESCRIPTION")) stop("Run this from the repository's root.", call. = FALSE)
problems <- character()
note <- function(...) problems <<- c(problems, paste0(...))
git <- function(...) {
  out <- suppressWarnings(system2("git", c(...), stdout = TRUE, stderr = TRUE))
  Encoding(out) <- "UTF-8"
  out
}

# The added lines: file, line number, text.
merge_base <- git("merge-base", base, "HEAD")
if (!is.null(attr(merge_base, "status"))) stop("git cannot compare with ", base, ".", call. = FALSE)
diff <- git("diff", "--unified=0", "--no-color", "--no-ext-diff", merge_base)
added <- list()
removed <- character()
file <- ""
at <- 0L
for (l in diff) {
  if (startsWith(l, "+++ ")) {
    file <- sub("^\\+\\+\\+ (b/)?", "", l)
  } else if (startsWith(l, "@@ ")) {
    at <- as.integer(sub("^@@ -[0-9,]+ \\+([0-9]+).*$", "\\1", l))
  } else if (startsWith(l, "+")) {
    added[[length(added) + 1L]] <- list(file = file, line = at, text = substring(l, 2L))
    at <- at + 1L
  } else if (startsWith(l, "-") && !startsWith(l, "--- ")) {
    removed <- c(removed, substring(l, 2L))
  }
}
for (f in git("ls-files", "--others", "--exclude-standard")) {
  if (!file.exists(f) || dir.exists(f)) next
  lines <- readLines(f, encoding = "UTF-8", warn = FALSE)
  for (k in seq_along(lines)) added[[length(added) + 1L]] <- list(file = f, line = k, text = lines[k])
}
files <- vapply(added, `[[`, "", "file")
texts <- vapply(added, `[[`, "", "text")
nums <- vapply(added, `[[`, 0L, "line")

# A line removed in one place and added in another has moved, not been
# written: the line checks skip it.
moved <- logical(length(texts))
left <- table(removed)
for (k in seq_along(texts)) {
  n <- left[texts[k]]
  if (!is.na(n) && n > 0L) {
    moved[k] <- TRUE
    left[texts[k]] <- n - 1L
  }
}

# 1. Line lengths in PExEasy's own files.
own <- grepl("^(R/pex_|tests/testthat/(test|helper)-pex|inst/pexeasy/|src/pex_)", files) & !moved
width <- nchar(texts, type = "chars", allowNA = TRUE)
roxygen <- grepl("^\\s*#'", texts)
long <- own & !is.na(width) & ((roxygen & width > 80L) | (!roxygen & width > 102L))
for (k in which(long)) {
  note(sprintf("%s:%d: %d characters (at most %d)", files[k], nums[k], width[k],
               if (roxygen[k]) 80L else 102L))
}

# 2. Functions defined twice.
defs <- do.call(rbind, lapply(list.files("R", "\\.R$", full.names = TRUE), function(f) {
  exprs <- parse(f, keep.source = FALSE, encoding = "UTF-8")
  nm <- vapply(exprs, function(e) {
    if (is.call(e) && as.character(e[[1L]])[1L] %in% c("<-", "=") && is.name(e[[2L]]) &&
        is.call(e[[3L]]) && identical(e[[3L]][[1L]], as.name("function"))) as.character(e[[2L]]) else ""
  }, "")
  if (any(nzchar(nm))) data.frame(name = nm[nzchar(nm)], file = f)
}))
for (nm in unique(defs$name[duplicated(defs$name)])) {
  note(sprintf("%s() is defined more than once: %s", nm, paste(defs$file[defs$name == nm], collapse = ", ")))
}

# 3. E-mail addresses.
email_re <- "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
desc <- readLines("DESCRIPTION", warn = FALSE)
allowed <- unique(c("support@ipen.page", "noreply@anthropic.com", "noreply@github.com",
                    unlist(regmatches(desc, gregexpr(email_re, desc)))))
# An address already in the lines a change rewrote is not new.
allowed <- c(allowed, unlist(regmatches(removed, gregexpr(email_re, removed))))
found <- regmatches(texts, gregexpr(email_re, texts))
for (k in which(lengths(found) > 0L)) {
  others <- setdiff(found[[k]], allowed)
  others <- others[!grepl("@example\\.(com|org|net)$", others)]
  # Picture names at a pixel density, such as card@2.png, are not addresses.
  others <- others[!grepl("@[0-9]+\\.(png|jpe?g|svg|webp|gif)$", others)]
  for (e in others) note(sprintf("%s:%d: an e-mail address (%s)", files[k], nums[k], e))
}

# 4. NEWS.md bullets on one line each.
news <- readLines("NEWS.md", encoding = "UTF-8", warn = FALSE)
wrapped <- which(nzchar(news) & !startsWith(news, "#") & !startsWith(news, "* "))
for (k in wrapped) note(sprintf("NEWS.md:%d: a bullet continues on this line (bullets are not wrapped)", k))

# 5. The indexes.
for (cmd in list(c("tools/dev/function_index.R", "--check"), c("tools/dev/decisions.R", "check"))) {
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), cmd, stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(out, "status"))) note(paste(c(paste(cmd, collapse = " "), "failed:", out), collapse = "\n  "))
}

# 6. The website's reference index.
if (requireNamespace("pkgdown", quietly = TRUE)) {
  res <- tryCatch({
    utils::capture.output(pkgdown::check_pkgdown(), type = "message")
    NULL
  }, error = function(e) conditionMessage(e))
  if (!is.null(res)) note("pkgdown::check_pkgdown(): ", res)
} else {
  message("pkgdown is not installed: its check was skipped.")
}

# 7. UK spelling in the lines added.
uk <- new.env()
sys.source("tools/dev/uk_spelling.R", envir = uk)
for (f in unique(files[!moved])) {
  if (!file.exists(f)) next
  hits <- uk$uk_find(f, only = nums[files == f & !moved])
  for (k in seq_len(nrow(hits))) {
    note(sprintf("%s:%d: %s is US spelling; UK: %s (D382; a line that must keep it says uk-spelling: skip)",
                 f, hits$line[k], hits$word[k], hits$uk[k]))
  }
}

if (length(problems)) {
  cat(problems, sep = "\n")
  cat(sprintf("\n%d problems.\n", length(problems)))
  quit(status = 1L)
}
cat(sprintf("All checks passed (%d added lines, %d of them moved, compared with %s).\n",
            length(texts), sum(moved), base))
