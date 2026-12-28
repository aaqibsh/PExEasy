# Adds a bullet to NEWS.md in its place, under the first version heading:
# bullets that start with a function name (`name()`) go in alphabetical order
# of that name; the others go first, the newest at the top.
#   Rscript tools/dev/news.R "`pex_run()` now ... (#123)."
# A bullet is one line, never wrapped. Run from the repository's root.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !nzchar(trimws(args[[1L]]))) {
  stop("Give the bullet's text as one argument.", call. = FALSE)
}
text <- trimws(sub("^\\* ", "", args[[1L]]))
if (grepl("[\r\n]", text)) stop("A bullet is one line, without line breaks.", call. = FALSE)
if (!file.exists("NEWS.md")) stop("Run this from the repository's root.", call. = FALSE)

news <- readLines("NEWS.md", encoding = "UTF-8", warn = FALSE)
headings <- which(startsWith(news, "# "))
if (!length(headings)) stop("NEWS.md has no version heading.", call. = FALSE)
end <- if (length(headings) > 1L) headings[2L] - 1L else length(news)
rows <- seq(headings[1L] + 1L, end)
bullets <- rows[startsWith(news[rows], "* ")]
fn_re <- "^\\* `([A-Za-z0-9_.]+)\\("
fn_of <- function(x) ifelse(grepl(fn_re, x), sub(paste0(fn_re, ".*$"), "\\1", x), NA_character_)

line <- paste("*", text)
fn <- fn_of(line)
at <- if (!length(bullets)) {
  headings[1L] + 1L
} else if (is.na(fn)) {
  bullets[1L]
} else {
  names_now <- fn_of(news[bullets])
  later <- bullets[!is.na(names_now) & tolower(names_now) > tolower(fn)]
  if (length(later)) later[1L] else max(bullets) + 1L
}
news <- append(news, line, after = at - 1L)
if (!length(bullets)) news <- append(news, "", after = headings[1L])
writeLines(news, "NEWS.md", useBytes = TRUE)
cat("Added to NEWS.md at line", at, "\n")
