# Builds the private page of the master list from notes/MASTER.md: the
# Markdown goes into notes/master/template.html, whose own script draws the
# tables, search and filters. Run from the package's folder:
#   Rscript notes/master/build.R [output.html]
# then republish the page (the artifact named in .claude/CLAUDE.md).
args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) > 0L) args[[1L]] else "notes/master/index.html"
md <- readLines("notes/MASTER.md", warn = FALSE)
page <- readLines("notes/master/template.html", warn = FALSE)
at <- which(page == "@@MASTER@@")
if (length(at) != 1L) stop("The template must hold one line @@MASTER@@.", call. = FALSE)
# "</" would end the element that holds the Markdown: it is written "<\/",
# which the page's script turns back.
md <- gsub("</", "<\\/", md, fixed = TRUE, useBytes = TRUE)
writeLines(c(page[seq_len(at - 1L)], md, page[-seq_len(at)]), out, useBytes = TRUE)
cat("Wrote", out, "\n")
