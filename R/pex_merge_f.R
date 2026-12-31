# Two edited copies of a model merged (survey M29, D405) -----------------------

#' Merge two edited copies of a model
#'
#' Merges the changes made to two copies of the same model (survey M29):
#' `mine` and `theirs`, each edited from `base`, their common original, as
#' two people working on one model would. Each part of the model is merged
#' row by row, a row known by the same key as in [pex_changes()] (a
#' parameter by its name, a transition by its strategy and states): a change
#' made in one copy is taken, the same change made in both is taken once, and
#' a row added in one copy is added. Different changes to the same value, a
#' row added in both copies with different values, and a row removed in one
#' copy but changed in the other are conflicts: `mine` is kept, and each
#' conflict is listed to settle by hand. Rows that `theirs` adds come after
#' `mine`'s. Nothing runs: check the merged model with [pex_validate()].
#'
#' @param base The common original: a `pex_model`, or the path of a model
#'   file ([pex_read_json()]).
#' @param mine,theirs The two edited copies, each a `pex_model` or a path.
#'
#' @return The merged model, with the attribute `conflicts`: a data frame of
#'   each conflict's `section`, `item`, `field` and its values in `base`,
#'   `mine` and `theirs` (as text), with no rows when there are none.
#' @seealso [pex_changes()], [pex_add_note()]
#' @export
#'
#' @examples
#' base <- pex_example("hiv")
#' mine <- base
#' mine$parameters$value[mine$parameters$name == "c_zido"] <- 2500
#' theirs <- base
#' theirs$settings$n_cycles <- 25
#' merged <- pex_merge(base, mine, theirs)
#' pex_changes(base, merged)
#' attr(merged, "conflicts")
pex_merge <- function(base, mine, theirs) {
  fn <- "pex_merge"
  base <- .pex_read_model(base, fn)
  mine <- .pex_read_model(mine, fn)
  theirs <- .pex_read_model(theirs, fn)
  if (!identical(mine$type, base$type) || !identical(theirs$type, base$type)) {
    stop(fn, "(): the copies must be of the same type of model as their original.",
         call. = FALSE)
  }
  conflicts <- list()
  clash <- function(section, item, field, b, m, t) {
    conflicts[[length(conflicts) + 1L]] <<- data.frame(
      section = section, item = item, field = field, base = .pex_merge_text(b),
      mine = .pex_merge_text(m), theirs = .pex_merge_text(t))
  }
  # One value merged: theirs where only theirs changed it, mine otherwise.
  pick <- function(b, m, t, section, item, field) {
    if (identical(m, b) || identical(m, t)) return(t)
    if (!identical(t, b)) clash(section, item, field, b, m, t)
    m
  }
  x <- unclass(mine)
  for (f in c("name", "description")) x[[f]] <- pick(base[[f]], mine[[f]], theirs[[f]],
                                                     "Model", f, "")
  for (part in c("settings", "analysis_settings")) {
    label <- if (part == "settings") "Settings" else "Analysis settings"
    keys <- union(union(names(base[[part]]), names(mine[[part]])), names(theirs[[part]]))
    for (k in keys) {
      x[[part]][k] <- list(pick(base[[part]][[k]], mine[[part]][[k]], theirs[[part]][[k]],
                                label, k, ""))
    }
  }
  for (sec in .pex_sections) {
    got <- .pex_merge_rows(base[[sec]], mine[[sec]], theirs[[sec]], sec)
    x[[sec]] <- got$rows
    for (cf in got$conflicts) clash(.pex_change_sections[[sec]] %||% sec, cf$item, cf$field,
                                    cf$base, cf$mine, cf$theirs)
  }
  out <- .pex_as_model(x)
  attr(out, "conflicts") <- if (length(conflicts) > 0L) do.call(rbind, conflicts) else
    data.frame(section = character(0), item = character(0), field = character(0),
               base = character(0), mine = character(0), theirs = character(0))
  out
}

# Each row's key in a section, as pex_changes() keys it (numbers exact, a
# correlation's two parameters in either order), with its occurrence among
# rows of the same key.
.pex_merge_keys <- function(df, sec) {
  keys <- .pex_change_keys[[sec]]
  if (is.null(df) || nrow(df) == 0L) return(character(0))
  parts <- lapply(df[keys], \(col) if (is.numeric(col)) sprintf("%.17g", col) else
    as.character(col))
  if (sec == "correlations") parts <- list(pmin(parts[[1L]], parts[[2L]]),
                                           pmax(parts[[1L]], parts[[2L]]))
  key <- do.call(paste, c(parts, sep = "\u001f"))
  paste(key, stats::ave(seq_along(key), key, FUN = seq_along), sep = "\u001f")
}

# A section merged row by row (see pex_merge()): the merged `rows` and the
# `conflicts`, each a list of item, field and the three values.
.pex_merge_rows <- function(b, m, t, sec) {
  conflicts <- list()
  if (identical(m, b) || identical(m, t)) return(list(rows = t, conflicts = conflicts))
  if (identical(t, b)) return(list(rows = m, conflicts = conflicts))
  kb <- .pex_merge_keys(b, sec)
  km <- .pex_merge_keys(m, sec)
  kt <- .pex_merge_keys(t, sec)
  keys <- .pex_change_keys[[sec]]
  fields <- setdiff(names(m), keys)
  item <- function(df, i) paste(vapply(keys, \(k) .pex_merge_text(df[[k]][i]), ""),
                                collapse = ", ")
  same_row <- function(x, i, y, j) all(vapply(names(m), \(f) identical(x[[f]][i], y[[f]][j]),
                                              logical(1)))
  note <- function(it, field, bv, mv, tv) {
    conflicts[[length(conflicts) + 1L]] <<- list(item = it, field = field, base = bv,
                                                 mine = mv, theirs = tv)
  }
  out <- m
  keep <- rep(TRUE, nrow(m))
  for (i in seq_along(km)) {
    ib <- match(km[i], kb)
    it <- match(km[i], kt)
    if (!is.na(ib) && !is.na(it)) {
      for (f in fields) {
        bv <- b[[f]][ib]
        mv <- m[[f]][i]
        tv <- t[[f]][it]
        if (identical(mv, bv) && !identical(tv, bv)) {
          out[[f]][i] <- tv
        } else if (!identical(mv, bv) && !identical(tv, bv) && !identical(mv, tv)) {
          note(item(m, i), f, bv, mv, tv)
        }
      }
    } else if (!is.na(ib)) {
      if (same_row(m, i, b, ib)) {
        keep[i] <- FALSE
      } else {
        note(item(m, i), "", "the row", "the row, changed", "removed")
      }
    } else if (!is.na(it) && !same_row(m, i, t, it)) {
      for (f in fields) {
        if (!identical(m[[f]][i], t[[f]][it])) note(item(m, i), f, NA, m[[f]][i], t[[f]][it])
      }
    }
  }
  out <- out[keep, , drop = FALSE]
  added <- integer(0)
  for (j in seq_along(kt)) {
    if (kt[j] %in% km) next
    ib <- match(kt[j], kb)
    if (is.na(ib)) {
      added <- c(added, j)
    } else if (!same_row(t, j, b, ib)) {
      note(item(t, j), "", "the row", "removed", "the row, changed")
    }
  }
  if (length(added) > 0L) out <- rbind(out, t[added, names(out), drop = FALSE])
  rownames(out) <- NULL
  list(rows = out, conflicts = conflicts)
}

# A value as short text for the list of conflicts.
.pex_merge_text <- function(x) {
  if (is.null(x) || length(x) == 0L) return("")
  if (is.character(x) && length(x) == 1L) return(if (is.na(x)) "" else x)
  if (length(x) == 1L && is.na(x)) return("")
  paste(.pex_change_text(x), collapse = ", ")
}
