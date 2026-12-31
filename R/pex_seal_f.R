# Sealed parts of a model (item 236) ----------------------------------------------

# The sections whose rows a seal can name one by one, and the column that
# names them; any other section, and the settings, are sealed whole.
.pex_seal_keys <- c(states = "name", strategies = "name", cost_categories = "name",
                    natural_outcomes = "name", parameters = "name", calculations = "name",
                    functions = "name", tables = "name", events = "name", items = "name",
                    resources = "name", outcomes = "variable", nodes = "name")

# Parts that a seal cannot cover: the seals themselves, and the parts that
# others write on a model they reuse.
.pex_seal_never <- c("sealed", "review_notes", "present", "dossier", "front")

#' Seal parts of a model
#'
#' Seals rows of a model, or whole parts of it, so that others reuse them as
#' they are (item 236): a template's settings, or a piece's parameters and
#' formulas. A seal keeps a copy of what it covers. The app refuses an edit
#' that would change sealed rows, [pex_validate()] warns of sealed rows that
#' have changed since they were sealed (in R, or in the file), and
#' [pex_import_inputs()] carries the seals of the rows it imports. A seal
#' guards against changes made by mistake; it does not stop someone who
#' edits the file, or who unseals it.
#'
#' `pex_unseal()` takes seals away, and `pex_seal_status()` lists them with
#' whether what each covers is unchanged.
#'
#' @param model A `pex_model` from [pex_model()].
#' @param section The part of the model: a section such as `"parameters"` or
#'   `"transitions"`, or `"settings"`. For `pex_unseal()`, `NULL` takes every
#'   seal away.
#' @param names For a section whose rows have names (parameters,
#'   calculations, tables, states, strategies and others), the rows to seal or
#'   unseal; `NULL` for the whole section.
#' @param by Who sealed it, kept with the seal.
#' @param note What it is or why it is sealed.
#'
#' @return `pex_seal()` and `pex_unseal()`: the model with the seals added or
#'   taken away. `pex_seal_status()`: a data frame with `section`, `name`
#'   (blank for a whole section), `by`, `note` and `status`: `"unchanged"`,
#'   `"changed"` or `"removed"`.
#' @export
#' @examples
#' m <- pex_seal(pex_example("hiv"), "parameters", c("c_zido", "c_lami"),
#'               by = "Health economics team", note = "Agreed drug prices")
#' m <- pex_seal(m, "settings")
#' pex_seal_status(m)
#' m$parameters$value[m$parameters$name == "c_zido"] <- 3000
#' pex_seal_status(m)
#' m <- pex_unseal(m, "parameters", "c_zido")
pex_seal <- function(model, section, names = NULL, by = "", note = "") {
  fn <- "pex_seal(): "
  model <- .pex_read_model(model, "pex_seal")
  .pex_seal_section(model, section, fn)
  for (a in c("by", "note")) {
    v <- get(a)
    if (!is.character(v) || length(v) != 1L || is.na(v)) {
      stop(fn, "'", a, "' must be one text.", call. = FALSE)
    }
  }
  if (is.null(names) || section == "settings" || !section %in% names(.pex_seal_keys)) {
    if (!is.null(names) && length(names) > 0L) {
      stop(fn, "the rows of ", .pex_q(section), " have no names: seal it whole.",
           call. = FALSE)
    }
    names <- ""
  } else {
    known <- unique(model[[section]][[.pex_seal_keys[[section]]]])
    if (!is.character(names) || length(names) == 0L || anyNA(names) || !all(names %in% known)) {
      stop(fn, "'names' must name rows of ", .pex_q(section), ".", call. = FALSE)
    }
    names <- unique(names)
  }
  content <- vapply(names, \(nm) .pex_seal_content(model, section, nm), character(1),
                    USE.NAMES = FALSE)
  x <- unclass(model)
  old <- x$sealed
  keep <- !(old$section == section & old$name %in% names)
  x$sealed <- rbind(old[keep, , drop = FALSE],
                    data.frame(section = section, name = names, content = content, by = by,
                               note = note, stringsAsFactors = FALSE))
  rownames(x$sealed) <- NULL
  .pex_as_model(x)
}

#' @rdname pex_seal
#' @export
pex_unseal <- function(model, section = NULL, names = NULL) {
  model <- .pex_read_model(model, "pex_unseal")
  x <- unclass(model)
  s <- x$sealed
  drop <- if (is.null(section)) rep(TRUE, nrow(s)) else
    s$section == section & (is.null(names) | s$name %in% (names %||% character(0)))
  x$sealed <- s[!drop, , drop = FALSE]
  rownames(x$sealed) <- NULL
  .pex_as_model(x)
}

#' @rdname pex_seal
#' @export
pex_seal_status <- function(model) {
  model <- .pex_read_model(model, "pex_seal_status")
  s <- model$sealed
  data.frame(section = s$section, name = s$name, by = s$by, note = s$note,
             status = .pex_seal_state(model), stringsAsFactors = FALSE)
}

# A part a seal can cover.
.pex_seal_section <- function(model, section, fn) {
  parts <- c(setdiff(.pex_sections, .pex_seal_never), "settings")
  if (!is.character(section) || length(section) != 1L || !section %in% parts) {
    stop(fn, "'section' must be one of the model's parts, such as \"parameters\", or ",
         "\"settings\".", call. = FALSE)
  }
}

# The canonical text of what a seal covers: the rows of `section` that
# `name` names (every row for a blank name), or the settings; NA where no row
# is left.
.pex_seal_content <- function(model, section, name) {
  if (section == "settings") {
    return(as.character(jsonlite::toJSON(unclass(model$settings), auto_unbox = TRUE,
                                         digits = NA, null = "null", na = "null")))
  }
  df <- model[[section]]
  if (!is.data.frame(df)) return(NA_character_)
  if (nzchar(name)) df <- df[df[[.pex_seal_keys[[section]]]] %in% name, , drop = FALSE]
  if (nrow(df) == 0L) return(NA_character_)
  rownames(df) <- NULL
  as.character(jsonlite::toJSON(df, dataframe = "rows", digits = NA, na = "null"))
}

# Each seal's state: "unchanged", "changed" or "removed" (rows it named are
# gone; a whole section sealed empty and still empty is unchanged).
.pex_seal_state <- function(model) {
  s <- model$sealed
  if (is.null(s) || nrow(s) == 0L) return(character(0))
  vapply(seq_len(nrow(s)), function(k) {
    now <- .pex_seal_content(model, s$section[k], s$name[k])
    kept <- s$content[k]
    if (is.na(kept) || !nzchar(kept)) kept <- NA_character_
    if (identical(now, kept)) "unchanged" else if (is.na(now)) "removed" else "changed"
  }, character(1))
}

# A seal's label in messages.
.pex_seal_label <- function(section, name) {
  part <- unname(.pex_change_sections[section])
  part[is.na(part)] <- section[is.na(part)]
  part[section == "settings"] <- "Settings"
  ifelse(nzchar(name), paste0(part, " ", .pex_q(name)), paste0(part, " (all of it)"))
}

# The labels of the seals that a change from `before` to `after` breaks: kept
# in `after`, unchanged in `before` (or new), and no longer unchanged.
.pex_seal_newly_broken <- function(before, after) {
  s <- after$sealed
  if (is.null(s) || nrow(s) == 0L) return(character(0))
  state <- .pex_seal_state(after)
  bad <- which(state != "unchanged")
  if (length(bad) == 0L) return(character(0))
  b <- before$sealed
  was <- .pex_seal_state(before)
  key_b <- paste(b$section, b$name, sep = "\r")
  key_a <- paste(s$section, s$name, sep = "\r")
  held <- was[match(key_a[bad], key_b)]
  bad <- bad[is.na(held) | held == "unchanged"]
  .pex_seal_label(s$section[bad], s$name[bad])
}

# Warnings of sealed rows that have changed since they were sealed.
.pex_check_sealed <- function(log, model) {
  s <- model$sealed
  if (is.null(s) || nrow(s) == 0L) return(invisible(NULL))
  state <- .pex_seal_state(model)
  for (k in which(state != "unchanged")) {
    label <- .pex_seal_label(s$section[k], s$name[k])
    log$add("warning", "Sealed parts", label, "Sealed: ", label, " has been ",
            if (state[k] == "removed") "removed" else "changed", " since it was sealed",
            if (nzchar(s$by[k])) paste0(" by ", s$by[k]), "; go back to the sealed version, ",
            "or unseal it to change it.")
  }
  invisible(NULL)
}
