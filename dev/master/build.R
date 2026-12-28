# Builds the private page of the master list from dev/MASTER.md: the
# Markdown goes into dev/master/template.html, whose own script draws the
# tables, search and filters. Run from the package's folder:
#   Rscript dev/master/build.R [output.html]
# then republish the page (the artifact named in .claude/CLAUDE.md).
args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) > 0L) args[[1L]] else "dev/master/index.html"
md <- readLines("dev/MASTER.md", warn = FALSE)
page <- readLines("dev/master/template.html", warn = FALSE)
at <- which(page == "@@MASTER@@")
if (length(at) != 1L) stop("The template must hold one line @@MASTER@@.", call. = FALSE)
# "</" would end the element that holds the Markdown: it is written "<\/",
# which the page's script turns back.
md <- gsub("</", "<\\/", md, fixed = TRUE, useBytes = TRUE)
writeLines(c(page[seq_len(at - 1L)], md, page[-seq_len(at)]), out, useBytes = TRUE)
cat("Wrote", out, "\n")
