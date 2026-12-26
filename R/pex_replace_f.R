# Find and replace in a model's formulas (item 113, D341) ---------------------------

# Every formula of a model with `find` replaced by `replace`: a data frame of
# those that change, with their section, row, a label of the row (`where`),
# column, the formula before and after, and whether the new formula can be
# read (`readable`). With `whole_name`, a `find` that is one name or one
# number matches whole names (as called functions too) and whole numbers as
# R reads the formula, never inside a longer name or number, nor an argument
# name; any other `find` matches its text anywhere.
.pex_formula_replacements <- function(model, find, replace, whole_name = TRUE) {
  empty <- data.frame(section = character(), row = integer(), where = character(),
                      column = character(), before = character(), after = character(),
                      readable = logical(), stringsAsFactors = FALSE)
  if (!is.character(find) || length(find) != 1L || is.na(find) || !nzchar(find)) return(empty)
  if (!is.character(replace) || length(replace) != 1L || is.na(replace)) return(empty)
  # A number token never has a sign (R reads it as an operator), so a
  # signed number is replaced as text.
  number <- grepl(.pex_number_pattern, find) && !grepl("^[-+]", find)
  token <- isTRUE(whole_name) && (number || .pex_single_name(find))
  swap <- function(text) {
    if (!token) return(ifelse(is.na(text), text, gsub(find, replace, text, fixed = TRUE)))
    .pex_rename_tokens(text, function(pd) {
      kinds <- if (number) "NUM_CONST" else c("SYMBOL", "SYMBOL_FUNCTION_CALL")
      hit <- pd[pd$token %in% kinds & pd$text == find, , drop = FALSE]
      list(tokens = hit, new = rep(replace, nrow(hit)))
    })
  }
  cells <- list()
  add <- function(section, column, rows) {
    df <- model[[section]]
    text <- df[[column]]
    if (is.null(text) || length(rows) == 0L) return()
    new <- text
    new[rows] <- swap(text[rows])
    hit <- rows[!is.na(text[rows]) & new[rows] != text[rows]]
    if (length(hit) == 0L) return()
    cells[[length(cells) + 1L]] <<- data.frame(
      section = section, row = hit, where = .pex_row_labels(df, hit, c(column, "description")),
      column = column, before = text[hit], after = new[hit],
      readable = vapply(new[hit], .pex_readable, logical(1)), stringsAsFactors = FALSE)
  }
  for (sec in names(.pex_formula_columns)) {
    rows <- seq_len(NROW(model[[sec]]))
    # In a function, a name that is one of its arguments is the argument.
    if (sec == "functions" && token && length(rows) > 0L) {
      own <- vapply(model$functions$arguments, \(a) find %in% .pex_function_args(a), logical(1))
      rows <- rows[!own]
    }
    for (col in .pex_formula_columns[[sec]]) add(sec, col, rows)
  }
  # The scenarios' and subgroups' values that are formulas: those of
  # calculations.
  for (sec in c("scenarios", "subgroup_values")) {
    df <- model[[sec]]
    if (NROW(df) > 0L) add(sec, "value", which(df$input %in% model$calculations$name))
  }
  if (length(cells) == 0L) return(empty)
  out <- do.call(rbind, cells)
  rownames(out) <- NULL
  out
}

# Whether `x` is one name that is not a reserved word of R.
.pex_single_name <- function(x) make.names(x) == x && !x %in% .pex_r_reserved

# TRUE when a formula can be read (an empty one can).
.pex_readable <- function(text) {
  is.na(text) || !nzchar(trimws(text)) ||
    !inherits(tryCatch(parse(text = text, keep.source = FALSE), error = identity), "error")
}

# A label of rows of a section: their name, or else the text of their first
# three other columns, such as a transition's strategy, from and to.
.pex_row_labels <- function(df, rows, skip = character()) {
  if ("name" %in% names(df)) return(as.character(df$name[rows]))
  cols <- setdiff(names(df)[vapply(df, is.character, logical(1))], skip)
  cols <- utils::head(cols, 3L)
  if (length(cols) == 0L) return(paste("row", rows))
  do.call(paste, c(lapply(cols, \(cl) as.character(df[[cl]][rows])), sep = ", "))
}

#' Find and replace in a model's formulas
#'
#' Replaces text in every formula of a model at once: transitions, values in
#' states and on entering them, calculations, functions, curves, starting
#' shares and values, a tree's node values, a simulation's items, reactions
#' and resources, and the values that scenarios and subgroups give
#' calculations. A `find` that is one name or one number matches whole names
#' and numbers only, as R reads each formula, unless `whole_name = FALSE`:
#' `p_d` does not change `p_death`, nor `0.03` change `0.035`, nor `rate`
#' an argument named `rate =`. Any other `find`, such as `* 12`, matches its
#' text anywhere.
#'
#' @param model A `pex_model` from [pex_model()].
#' @param find The text to find.
#' @param replace The text to put in its place.
#' @param whole_name Whether a name or a number matches only as a whole.
#'
#' @return The model with the replacements; its attribute `"replacements"`
#'   lists each formula that changed (`section`, `row`, `where`, `column`,
#'   `before`, `after`). A replacement that leaves a formula that cannot be
#'   read is refused, with the formulas it would break.
#' @export
#' @examples
#' m <- pex_example("hiv")
#' m2 <- pex_replace_in_formulas(m, "tot_A", "total_A")
#' attr(m2, "replacements")[, c("section", "where", "before", "after")]
pex_replace_in_formulas <- function(model, find, replace, whole_name = TRUE) {
  model <- .pex_read_model(model, "pex_replace_in_formulas")
  for (a in list(list(find, "find"), list(replace, "replace"))) {
    if (!is.character(a[[1L]]) || length(a[[1L]]) != 1L || is.na(a[[1L]])) {
      stop("pex_replace_in_formulas(): '", a[[2L]], "' must be one piece of text.",
           call. = FALSE)
    }
  }
  if (!nzchar(find)) stop("pex_replace_in_formulas(): 'find' is empty.", call. = FALSE)
  if (!is.logical(whole_name) || length(whole_name) != 1L || is.na(whole_name)) {
    stop("pex_replace_in_formulas(): 'whole_name' must be TRUE or FALSE.", call. = FALSE)
  }
  changes <- .pex_formula_replacements(model, find, replace, whole_name)
  bad <- changes[!changes$readable, , drop = FALSE]
  if (nrow(bad) > 0L) {
    stop("pex_replace_in_formulas(): the replacement would leave formulas that cannot be ",
         "read: ", paste0(bad$section, " (", bad$where, "): ", bad$after, collapse = "; "),
         ".", call. = FALSE)
  }
  x <- unclass(model)
  for (k in seq_len(nrow(changes))) {
    x[[changes$section[k]]][[changes$column[k]]][changes$row[k]] <- changes$after[k]
  }
  out <- .pex_as_model(x)
  attr(out, "replacements") <- changes[setdiff(names(changes), "readable")]
  out
}
