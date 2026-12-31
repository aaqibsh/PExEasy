# Parameters linked to cells of a workbook (survey D19, D403) -------------------

#' Update a model's parameters from the cells of a workbook
#'
#' Reads the cells that the model's `cell_links` rows name in an Excel
#' workbook and gives their numbers to the parameters (survey D19): a
#' parameter's value, standard error, minimum, maximum or DSA range can come
#' from the user's own workbook, such as an inputs sheet a team keeps, or
#' from a cell its formulas compute, as the workbook last computed it before
#' it was saved. Run it again after the workbook changes: the analyses then
#' use the new values. The workbook is only read, and nothing in it runs.
#'
#' Each `cell_links` row ([pex_model()]) names a `parameter`, its `field`
#' (`"value"`, `"se"`, `"min"`, `"max"`, `"dsa_low"` or `"dsa_high"`) and a
#' `cell`: `Inputs!C5`, with quotes around a sheet name that has spaces or
#' other signs (`'Unit costs'!C5`), `C5` for the first sheet, or the name of
#' one cell defined in the workbook (in Excel, Formulas, Name Manager).
#' Dollar signs are ignored. A cell must hold a number, or text that is one;
#' a cell whose formula the workbook has not computed (a file written by a
#' program other than Excel or LibreOffice) is refused: open it in one of
#' them and save it.
#'
#' @param model A `pex_model` with `cell_links` rows.
#' @param file The workbook, an .xlsx or .xlsm file.
#'
#' @return The model with the cells' numbers, and the attribute `updated`: a
#'   data frame of each link's `parameter`, `field`, `cell`, `old` and `new`
#'   value.
#' @seealso [pex_read_xlsx()], [pex_write_xlsx()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' path <- tempfile(fileext = ".xlsx")
#' pex_write_xlsx(m, path)
#' # The workbook's sheet parameters has a row for each parameter, its value
#' # in column C; c_zido is the 14th parameter, so its value is in row 15.
#' m$cell_links <- data.frame(parameter = "c_zido", field = "value",
#'                            cell = "parameters!C15")
#' m2 <- pex_update_from_xlsx(m, path)
#' attr(m2, "updated")
pex_update_from_xlsx <- function(model, file) {
  fn <- "pex_update_from_xlsx"
  model <- .pex_read_model(model, fn)
  if (!(is.character(file) && length(file) == 1L && !is.na(file) && file.exists(file))) {
    stop(fn, "(): 'file' must be the path of a workbook (.xlsx).", call. = FALSE)
  }
  plan <- .pex_cell_links_plan(model)
  links <- plan$links
  if (nrow(links) == 0L) {
    stop(fn, "(): the model links no parameter to a cell: give it cell_links rows, each a ",
         "parameter, its field and a cell such as Inputs!C5", if (length(plan$problems) > 0L) {
           paste0(" (", paste0("row ", names(plan$problems), ": ", plan$problems,
                               collapse = "; "), ")")
         }, ".", call. = FALSE)
  }
  if (length(plan$problems) > 0L) {
    warning(fn, "(): left out: ", paste0("row ", names(plan$problems), " (", plan$problems, ")",
                                         collapse = "; "), ".", call. = FALSE)
  }
  read <- .pex_xlsx_cell_values(file, links$cell, fn)
  if (length(read$problems) > 0L) {
    stop(fn, "(): ", paste(read$problems, collapse = "; "), ".", call. = FALSE)
  }
  p <- model$parameters
  row <- match(links$parameter, p$name)
  old <- vapply(seq_len(nrow(links)), \(k) p[[links$field[k]]][row[k]], numeric(1))
  for (k in seq_len(nrow(links))) p[[links$field[k]]][row[k]] <- read$values[k]
  x <- unclass(model)
  x$parameters <- p
  out <- .pex_as_model(x)
  attr(out, "updated") <- data.frame(parameter = links$parameter, field = links$field,
                                     cell = links$cell, old = old, new = read$values)
  out
}

# The fields of a parameter that a cell can give.
.pex_cell_fields <- c("value", "se", "min", "max", "dsa_low", "dsa_high")

# A cell's address in a link: an optional sheet (quoted, or without spaces or
# signs) and "!", then a cell such as C5 (dollar signs allowed); or a defined
# name.
.pex_cell_pattern <- paste0("^(?:(?:'((?:[^']|'')+)'|([^'!:\\[\\]*?/\\\\]+))!)?",
                            "\\$?([A-Za-z]{1,3})\\$?([0-9]{1,7})$")
.pex_cell_name_pattern <- "^[A-Za-z_\\\\][A-Za-z0-9_.\\\\]*$"

# The links of the model that can be used (`links`: parameter, field, cell)
# and the problems of the others, named by their row (.pex_check_cell_links()
# reports them as warnings): an unknown parameter or field, a cell that is
# not an address or a name, a parameter's field linked twice.
.pex_cell_links_plan <- function(model) {
  d <- .pex_norm_cell_links(model$cell_links)
  problems <- character(0)
  use <- logical(nrow(d))
  seen <- character(0)
  for (k in seq_len(nrow(d))) {
    cell <- trimws(d$cell[k])
    key <- paste(d$parameter[k], d$field[k])
    why <- if (!d$parameter[k] %in% model$parameters$name) {
      paste0(.pex_q(d$parameter[k]), " is not a parameter of the model")
    } else if (!d$field[k] %in% .pex_cell_fields) {
      paste0("the field must be one of ", .pex_and(.pex_cell_fields), ", not ", .pex_q(d$field[k]))
    } else if (!grepl(.pex_cell_pattern, cell, perl = TRUE) &&
               !grepl(.pex_cell_name_pattern, cell, perl = TRUE)) {
      paste0(.pex_q(cell), " is not a cell, such as Inputs!C5, or the name of one")
    } else if (key %in% seen) {
      paste0("the ", d$field[k], " of ", .pex_q(d$parameter[k]), " is linked already")
    }
    if (is.null(why)) {
      use[k] <- TRUE
      seen <- c(seen, key)
    } else {
      problems[[as.character(k)]] <- why
    }
  }
  list(links = data.frame(parameter = d$parameter[use], field = d$field[use],
                          cell = trimws(d$cell[use])),
       problems = problems)
}

# The model's warnings about its links to cells, which change no result until
# pex_update_from_xlsx() reads them: a link that cannot be used is left out.
.pex_check_cell_links <- function(log, model) {
  if (is.null(model$cell_links) || nrow(model$cell_links) == 0L) return(invisible(NULL))
  problems <- .pex_cell_links_plan(model)$problems
  for (k in names(problems)) {
    log$add("warning", "Cells of a workbook", paste("row", k),
            paste0("Cells of a workbook, row ", k), ": ", problems[[k]], ".")
  }
  invisible(NULL)
}

# The numbers in the cells `cells` of the workbook `file` (`values`) and what
# stops any of them being read (`problems`): a sheet or name the workbook does
# not have, an empty cell, text that is not a number, a formula the workbook
# has not computed.
.pex_xlsx_cell_values <- function(file, cells, fn) {
  wb <- .pex_xlsx_open(file, fn)
  defined <- .pex_xlsx_defined_names(wb$workbook)
  sheet <- rep(NA_character_, length(cells))
  ref <- character(length(cells))
  problems <- character(0)
  for (k in seq_along(cells)) {
    target <- cells[k]
    if (!grepl(.pex_cell_pattern, target, perl = TRUE)) {
      hit <- match(tolower(target), tolower(names(defined)))
      if (is.na(hit)) {
        problems <- c(problems, paste0("the workbook defines no name ", .pex_q(target)))
        next
      }
      target <- defined[[hit]]
      if (!grepl(.pex_cell_pattern, target, perl = TRUE)) {
        problems <- c(problems, paste0("the name ", .pex_q(cells[k]), " is not one cell (",
                                       target, ")"))
        next
      }
    }
    m <- regmatches(target, regexec(.pex_cell_pattern, target, perl = TRUE))[[1L]]
    sheet[k] <- if (nzchar(m[2L])) gsub("''", "'", m[2L]) else if (nzchar(m[3L])) m[3L] else
      wb$names[1L]
    ref[k] <- toupper(paste0(m[4L], m[5L]))
  }
  values <- rep(NA_real_, length(cells))
  for (sh in unique(sheet[!is.na(sheet)])) {
    at <- match(tolower(sh), tolower(wb$names))
    ks <- which(sheet %in% sh)
    if (is.na(at) || is.na(wb$paths[at])) {
      problems <- c(problems, paste0("the workbook has no sheet ", .pex_q(sh)))
      next
    }
    xml <- wb$read(wb$paths[at])
    got <- if (is.null(xml)) .pex_xlsx_values("", wb$strings) else .pex_xlsx_values(xml, wb$strings)
    formula <- if (is.null(xml)) character(0) else .pex_xlsx_formula_refs(xml)
    for (k in ks) {
      i <- match(ref[k], got$ref)
      where <- paste0(cells[k], if (!identical(cells[k], paste0(sh, "!", ref[k]))) {
        paste0(" (", sh, "!", ref[k], ")")
      })
      x <- if (is.na(i)) NA_real_ else suppressWarnings(as.numeric(trimws(got$value[i])))
      if (is.na(i)) {
        problems <- c(problems, paste0("the cell ", where, if (ref[k] %in% formula) {
          paste(" has a formula whose value the file does not keep: open the workbook in",
                "Excel or LibreOffice and save it")
        } else {
          " is empty"
        }))
      } else if (!is.finite(x)) {
        problems <- c(problems, paste0("the cell ", where, " holds ", .pex_q(got$value[i]),
                                       ", not a number"))
      } else {
        values[k] <- x
      }
    }
  }
  list(values = values, problems = problems)
}

# The names a workbook defines for one cell or range, their targets as text
# (such as "Inputs!$C$5"), without names local to one sheet's view of
# others (the first of a name defined twice is kept).
.pex_xlsx_defined_names <- function(workbook) {
  tags <- regmatches(workbook, gregexpr("(?s)<definedName\\b[^>]*>.*?</definedName>", workbook,
                                        perl = TRUE))[[1L]]
  if (length(tags) == 0L) return(character(0))
  nm <- .pex_xml_decode(.pex_xml_attr(sub("(?s)>.*$", ">", tags, perl = TRUE), "name"))
  target <- .pex_xml_decode(sub("(?s)^<definedName\\b[^>]*>(.*)</definedName>$", "\\1", tags,
                                perl = TRUE))
  keep <- !is.na(nm) & !duplicated(tolower(nm))
  stats::setNames(trimws(target[keep]), nm[keep])
}

# The references of a sheet's cells that hold a formula.
.pex_xlsx_formula_refs <- function(xml) {
  cells <- regmatches(xml, gregexpr("(?s)<c\\b[^>]*>(?:(?!</c>).)*<f[ >/].*?</c>", xml,
                                    perl = TRUE))[[1L]]
  toupper(.pex_xml_attr(sub("(?s)>.*$", ">", cells, perl = TRUE), "r"))
}
