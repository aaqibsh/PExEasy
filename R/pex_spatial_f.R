# Access to care (item 145, its spatial part outside transmission models):
# where people live and where care is given, the travel times between them
# along roads or straight lines, the facility each area goes to (the nearest,
# or within the facilities' capacities), the sites that serve people best,
# summaries by region and maps. The results feed models as the patients'
# travel times (patient data of a simulation).

#' Travel times as a table of a simulation
#'
#' Turns travel times between places, from [pex_travel_times()], into the rows
#' of a model's table with two keys (survey C38), so that a simulation's
#' patients can travel between those places during a run: a patient's place
#' is an item holding its number, and a reaction schedules the arrival
#' somewhere else at `time + lookup(travel, place, to) / 525960`, the
#' minutes from the place numbered `place` to the place numbered `to` (minutes
#' over 525,960 are years); a reaction to the arrival sets the item to the new
#' place. Places are numbered in the order of the matrix's rows, which must
#' be the order of its columns; staying at a place takes no time.
#'
#' @param times A square matrix of minutes from each place (rows) to each
#'   place (columns), as [pex_travel_times()] gives with the same places as
#'   `from` and `to`.
#' @param name The table's name.
#'
#' @return A data frame of the table's rows, for a model's `tables`: `name`,
#'   `x` (the place travelled from), `y` (the minutes) and `by` (the place
#'   travelled to); its attribute `places` gives each place's `number` and
#'   `id`.
#' @seealso [pex_travel_times()], [pex_model()]
#' @examples
#' ex <- pex_access_example()
#' sites <- ex$facilities[1:3, c("id", "x", "y")]
#' tab <- pex_travel_table(pex_travel_times(sites, sites, ex$network))
#' attr(tab, "places")
#' head(tab)
#' @export
pex_travel_table <- function(times, name = "travel") {
  fn <- "pex_travel_table"
  if (!(is.matrix(times) && is.numeric(times) && nrow(times) == ncol(times) &&
        nrow(times) >= 1L)) {
    stop(fn, "(): 'times' must be a square matrix of minutes, from each place to each place, ",
         "as pex_travel_times() gives with the same places as from and to.", call. = FALSE)
  }
  ids <- rownames(times) %||% as.character(seq_len(nrow(times)))
  if (!is.null(colnames(times)) && !identical(colnames(times), ids)) {
    stop(fn, "(): the places of the rows and of the columns must be the same, in the same ",
         "order.", call. = FALSE)
  }
  if (anyNA(times) || any(times < 0)) {
    stop(fn, "(): the minutes must be numbers of 0 or more.", call. = FALSE)
  }
  far <- which(!is.finite(times), arr.ind = TRUE)
  if (nrow(far) > 0L) {
    stop(fn, "(): no road joins ", .pex_q(ids[far[1L, 1L]]), " to ", .pex_q(ids[far[1L, 2L]]),
         ": give a network that joins every place, or leave the place out.", call. = FALSE)
  }
  if (!(is.character(name) && length(name) == 1L && grepl("^[A-Za-z][A-Za-z0-9_.]*$", name))) {
    stop(fn, "(): 'name' must be a table's name, such as travel.", call. = FALSE)
  }
  n <- nrow(times)
  # Staying at a place takes no time (the matrix may hold twice the walk to
  # its nearest node of the roads).
  diag(times) <- 0
  out <- data.frame(name = name, x = rep(seq_len(n), times = n), y = as.vector(times),
                    by = rep(seq_len(n), each = n))
  attr(out, "places") <- data.frame(number = seq_len(n), id = ids)
  out
}

#' A road network
#'
#' Builds a network of roads from its links, for [pex_travel_times()].
#'
#' @param edges A data frame of links: `from` and `to` (nodes), and either
#'   `minutes` or `km` (then the travel time is km over `speed`), with
#'   optionally `two_way` (`TRUE` by default) and `speed` (km per hour, for a
#'   link given in km). Of two links between the same nodes the faster counts.
#' @param nodes A data frame of the nodes' places: `id` and `x`, `y` (km) or
#'   `lon`, `lat` (degrees), by which places are joined to the nearest node.
#' @param speed The speed in km per hour of links given in km without one.
#'
#' @return An object of class `pex_road_network`.
#' @seealso [pex_travel_times()], [pex_access()]
#' @examples
#' net <- pex_road_network(
#'   edges = data.frame(from = c("a", "b"), to = c("b", "c"), minutes = c(10, 15)),
#'   nodes = data.frame(id = c("a", "b", "c"), x = c(0, 10, 20), y = 0))
#' net
#' @export
pex_road_network <- function(edges, nodes, speed = 60) {
  fn <- "pex_road_network"
  ed <- .pex_net_frame(edges, "edges", fn, list(from = "", to = "", minutes = NA_real_,
                                                km = NA_real_, two_way = "",
                                                speed = NA_real_))
  nd <- .pex_sp_places(nodes, "nodes", fn)
  if (!(is.numeric(speed) && length(speed) == 1L && is.finite(speed) && speed > 0)) {
    stop(fn, "(): 'speed' must be a number above 0.", call. = FALSE)
  }
  if (nrow(ed) == 0L) stop(fn, "(): the network needs links.", call. = FALSE)
  bad <- setdiff(c(ed$from, ed$to), nd$id)
  if (length(bad)) stop(fn, "(): link from or to ", .pex_q(bad[1L]), ", which is not a node.",
                        call. = FALSE)
  sp <- ifelse(is.finite(ed$speed), ed$speed, speed)
  minutes <- ifelse(is.finite(ed$minutes), ed$minutes, ed$km / sp * 60)
  if (any(!is.finite(minutes) | minutes < 0)) {
    stop(fn, "(): each link needs minutes, or km, of 0 or more.", call. = FALSE)
  }
  two <- .pex_sp_flag(ed$two_way, TRUE, "two_way", fn)
  from <- match(c(ed$from, ed$to[two]), nd$id)
  to <- match(c(ed$to, ed$from[two]), nd$id)
  w <- c(minutes, minutes[two])
  # The faster of parallel links, and no link from a node to itself.
  key <- paste(from, to)
  keep <- !duplicated(key[order(w)])[order(order(w))] & from != to
  from <- from[keep]
  to <- to[keep]
  w <- w[keep]
  n <- nrow(nd)
  adj <- function(a, b) {
    out <- split(seq_along(a), factor(a, levels = seq_len(n)))
    list(to = lapply(out, \(k) b[k]), w = lapply(out, \(k) w[k]))
  }
  structure(list(nodes = nd, from = from, to = to, minutes = w,
                 forward = adj(from, to), backward = adj(to, from)),
            class = "pex_road_network")
}

#' @export
print.pex_road_network <- function(x, ...) {
  cat("Road network:", nrow(x$nodes), "nodes and", length(x$from), "one-way links\n")
  invisible(x)
}

# A column of yes or no, given as TRUE/FALSE, 1/0 or their text (blank: the
# default).
.pex_sp_flag <- function(v, default, what, fn) {
  t <- toupper(trimws(as.character(v)))
  t[is.na(t)] <- ""
  out <- rep(default, length(t))
  out[t %in% c("TRUE", "T", "YES", "1")] <- TRUE
  out[t %in% c("FALSE", "F", "NO", "0")] <- FALSE
  bad <- !t %in% c("", "TRUE", "T", "YES", "1", "FALSE", "F", "NO", "0")
  if (any(bad)) stop(fn, "(): ", what, " must be TRUE or FALSE, not ", .pex_q(v[bad][1L]), ".",
                     call. = FALSE)
  out
}

# Places as a data frame of id and coordinates (x, y in km, or lon, lat in
# degrees), with their other columns.
.pex_sp_places <- function(df, what, fn) {
  if (is.list(df) && !is.data.frame(df)) df <- as.data.frame(df, stringsAsFactors = FALSE)
  if (!is.data.frame(df) || nrow(df) == 0L) {
    stop(fn, "(): '", what, "' must be a data frame with a row for each place.", call. = FALSE)
  }
  lonlat <- all(c("lon", "lat") %in% names(df))
  if (!lonlat && !all(c("x", "y") %in% names(df))) {
    stop(fn, "(): '", what, "' needs the columns x and y (km) or lon and lat (degrees).",
         call. = FALSE)
  }
  cx <- suppressWarnings(as.numeric(df[[if (lonlat) "lon" else "x"]]))
  cy <- suppressWarnings(as.numeric(df[[if (lonlat) "lat" else "y"]]))
  if (any(!is.finite(cx) | !is.finite(cy))) {
    stop(fn, "(): each place of '", what, "' needs numbers for its coordinates.", call. = FALSE)
  }
  if (lonlat && (any(abs(cy) > 90) || any(abs(cx) > 180))) {
    stop(fn, "(): '", what, "': lat must be within -90 and 90, lon within -180 and 180.",
         call. = FALSE)
  }
  id <- if ("id" %in% names(df)) as.character(df$id) else as.character(seq_len(nrow(df)))
  if (anyDuplicated(id) || any(is.na(id) | !nzchar(id))) {
    stop(fn, "(): each place of '", what, "' needs an id of its own.", call. = FALSE)
  }
  df$id <- id
  df$.x <- cx
  df$.y <- cy
  attr(df, "lonlat") <- lonlat
  df
}

# The distances in km between two sets of places, as a matrix: great-circle
# distances for longitudes and latitudes, straight lines for x and y.
.pex_sp_dist <- function(a, b) {
  if (!identical(attr(a, "lonlat"), attr(b, "lonlat"))) {
    stop("places given as x and y cannot be joined to places given as lon and lat.",
         call. = FALSE)
  }
  if (isTRUE(attr(a, "lonlat"))) {
    rad <- pi / 180
    la1 <- a$.y * rad
    la2 <- b$.y * rad
    dlat <- outer(la1, la2, "-")
    dlon <- outer(a$.x * rad, b$.x * rad, "-")
    h <- sin(dlat / 2)^2 + outer(cos(la1), cos(la2)) * sin(dlon / 2)^2
    # pmin() keeps the attributes of its first argument: the matrix first.
    2 * 6371.0088 * asin(pmin(sqrt(h), 1))
  } else {
    sqrt(outer(a$.x, b$.x, "-")^2 + outer(a$.y, b$.y, "-")^2)
  }
}

# Shortest times from node `source` over the links `adj` (lists of next nodes
# and minutes per node), stopping once the nodes `targets` are reached; with
# the previous node of each, for the paths.
.pex_sp_dijkstra <- function(adj, n, source, targets = NULL) {
  dist <- rep(Inf, n)
  prev <- rep(NA_integer_, n)
  dist[source] <- 0
  open <- dist
  want <- logical(n)
  if (length(targets)) want[targets] <- TRUE
  left <- sum(want)
  repeat {
    u <- which.min(open)
    if (length(u) == 0L || !is.finite(open[u])) break
    open[u] <- Inf
    if (want[u]) {
      left <- left - 1L
      if (left == 0L) break
    }
    v <- adj$to[[u]]
    if (length(v) == 0L) next
    w <- dist[u] + adj$w[[u]]
    better <- w < dist[v]
    if (any(better)) {
      v <- v[better]
      dist[v] <- w[better]
      open[v] <- w[better]
      prev[v] <- u
    }
  }
  list(dist = dist, prev = prev)
}

#' Travel times between places
#'
#' The minutes from each place of `from` to each of `to`: along the roads of
#' `network` (each place joined to its nearest node by a straight line at
#' `speed` times `detour`), or without a network along straight lines
#' (great-circle distances for longitudes and latitudes) at `speed`, made
#' longer by `detour` for the bends of roads.
#'
#' @param from,to Data frames of places: `id` and `x`, `y` (km) or `lon`,
#'   `lat` (degrees).
#' @param network Optional: a network from [pex_road_network()].
#' @param speed The speed in km per hour off the network (or without one).
#' @param detour The ratio of the road distance to the straight line.
#'
#' @return A matrix of minutes, a row for each place of `from` and a column for
#'   each of `to`; `Inf` where no road joins them.
#' @seealso [pex_road_network()], [pex_access()]
#' @examples
#' people <- data.frame(id = c("p1", "p2"), x = c(0, 30), y = c(0, 40))
#' sites <- data.frame(id = "hospital", x = 0, y = 10)
#' pex_travel_times(people, sites, speed = 60, detour = 1)
#' @export
pex_travel_times <- function(from, to, network = NULL, speed = 50, detour = 1.3) {
  fn <- "pex_travel_times"
  a <- .pex_sp_places(from, "from", fn)
  b <- .pex_sp_places(to, "to", fn)
  for (v in list(speed, detour)) {
    if (!(is.numeric(v) && length(v) == 1L && is.finite(v) && v > 0)) {
      stop(fn, "(): 'speed' and 'detour' must be numbers above 0.", call. = FALSE)
    }
  }
  per_km <- detour / speed * 60
  out <- if (is.null(network)) {
    .pex_sp_dist(a, b) * per_km
  } else {
    if (!inherits(network, "pex_road_network")) {
      stop(fn, "(): 'network' must be from pex_road_network().", call. = FALSE)
    }
    nd <- network$nodes
    da <- .pex_sp_dist(a, nd)
    db <- .pex_sp_dist(b, nd)
    na <- max.col(-da, ties.method = "first")
    nb <- max.col(-db, ties.method = "first")
    access_a <- da[cbind(seq_len(nrow(a)), na)] * per_km
    access_b <- db[cbind(seq_len(nrow(b)), nb)] * per_km
    n <- nrow(nd)
    ua <- unique(na)
    ub <- unique(nb)
    # From each node of the fewer side: forward from `from`, backward to `to`.
    road <- if (length(ua) <= length(ub)) {
      m <- vapply(ua, \(s) .pex_sp_dijkstra(network$forward, n, s, ub)$dist[ub],
                  numeric(length(ub)))
      m <- matrix(m, nrow = length(ub))
      t(m)[match(na, ua), match(nb, ub), drop = FALSE]
    } else {
      m <- vapply(ub, \(s) .pex_sp_dijkstra(network$backward, n, s, ua)$dist[ua],
                  numeric(length(ua)))
      matrix(m, nrow = length(ua))[match(na, ua), match(nb, ub), drop = FALSE]
    }
    road + outer(access_a, access_b, "+")
  }
  dimnames(out) <- list(a$id, b$id)
  out
}

#' Facilities that people go to
#'
#' Gives each area (a row of `times`) the facility (a column) it goes to: the
#' nearest, or, with capacities, the assignment of the people to facilities
#' within their capacities that makes the total travel time least (a
#' transportation problem, solved exactly by shortest augmenting paths), in
#' which an area's people can be shared between facilities.
#'
#' @param times A matrix of travel times, as [pex_travel_times()] gives.
#' @param demand The people of each area (1 each by default).
#' @param capacity Optional: the people each facility can take; people beyond
#'   the capacities are left unassigned.
#'
#' @return A data frame of `area`, `facility`, `people` and `minutes`, a row for
#'   each area and facility it sends people to (with `facility` `NA` for
#'   people left unassigned).
#' @seealso [pex_access()], [pex_locate_facilities()]
#' @examples
#' times <- matrix(c(10, 30, 25, 5), 2,
#'                 dimnames = list(c("a1", "a2"), c("f1", "f2")))
#' pex_assign_facilities(times, demand = c(100, 50), capacity = c(80, 100))
#' @export
pex_assign_facilities <- function(times, demand = NULL, capacity = NULL) {
  fn <- "pex_assign_facilities"
  tm <- .pex_sp_times(times, fn)
  na <- nrow(tm)
  nf <- ncol(tm)
  demand <- .pex_sp_weights(demand, na, "demand", fn)
  areas <- rownames(tm) %||% as.character(seq_len(na))
  facs <- colnames(tm) %||% as.character(seq_len(nf))
  if (is.null(capacity)) {
    best <- max.col(-replace(tm, !is.finite(tm), .Machine$double.xmax), ties.method = "first")
    mins <- tm[cbind(seq_len(na), best)]
    fac <- ifelse(is.finite(mins), facs[best], NA_character_)
    return(data.frame(area = areas, facility = fac, people = demand,
                      minutes = ifelse(is.finite(mins), mins, NA_real_),
                      stringsAsFactors = FALSE))
  }
  capacity <- .pex_sp_weights(capacity, nf, "capacity", fn)
  flow <- .pex_sp_transport(tm, demand, capacity)
  k <- which(flow > 1e-9 * max(1, sum(demand)), arr.ind = TRUE)
  k <- k[order(k[, 1L], k[, 2L]), , drop = FALSE]
  out <- data.frame(area = areas[k[, 1L]], facility = facs[k[, 2L]], people = flow[k],
                    minutes = tm[k], stringsAsFactors = FALSE)
  left <- demand - rowSums(flow)
  miss <- which(left > 1e-9 * max(1, sum(demand)))
  if (length(miss)) {
    out <- rbind(out, data.frame(area = areas[miss], facility = NA_character_,
                                 people = left[miss], minutes = NA_real_,
                                 stringsAsFactors = FALSE))
    out <- out[order(match(out$area, areas)), , drop = FALSE]
  }
  rownames(out) <- NULL
  out
}

.pex_sp_times <- function(times, fn) {
  if (!(is.matrix(times) && is.numeric(times)) || length(times) == 0L || anyNA(times) ||
      any(times < 0)) {
    stop(fn, "(): 'times' must be a matrix of travel times of 0 or more (Inf where no road ",
         "joins them), as pex_travel_times() gives.", call. = FALSE)
  }
  times
}

.pex_sp_weights <- function(w, n, what, fn) {
  if (is.null(w)) return(rep(1, n))
  if (!(is.numeric(w) && length(w) == n && all(is.finite(w)) && all(w >= 0))) {
    stop(fn, "(): '", what, "' must be ", n, " numbers of 0 or more.", call. = FALSE)
  }
  as.numeric(w)
}

# The transportation problem: flows from areas (rows) to facilities (columns)
# within the demands and capacities, as much in all as can be sent, at the
# least total time. Successive shortest augmenting paths: the residual graph
# goes from areas to facilities at their times, and back from facilities to
# areas at minus their times where some flow goes; Bellman-Ford finds the
# shortest path from an area with people left to a facility with room left.
.pex_sp_transport <- function(tm, demand, capacity) {
  na <- nrow(tm)
  nf <- ncol(tm)
  flow <- matrix(0, na, nf)
  dem <- demand
  cap <- capacity
  finite <- is.finite(tm)
  cost <- replace(tm, !finite, Inf)
  tol <- 1e-12 * max(1, sum(demand), sum(capacity))
  repeat {
    src <- dem > tol
    if (!any(src) || !any(cap > tol)) break
    da <- ifelse(src, 0, Inf)
    pa <- rep(NA_integer_, na)
    df <- rep(Inf, nf)
    pf <- rep(NA_integer_, nf)
    for (round in seq_len(na + nf + 1L)) {
      # Areas to facilities.
      cand <- t(da + cost)
      j <- max.col(-replace(cand, !is.finite(cand), .Machine$double.xmax),
                   ties.method = "first")
      best <- cand[cbind(seq_len(nf), j)]
      upd <- best < df - 1e-12
      changed <- any(upd)
      df[upd] <- best[upd]
      pf[upd] <- j[upd]
      # Facilities back to areas, where flow goes.
      back <- matrix(df, na, nf, byrow = TRUE) - cost
      back[flow <= tol] <- Inf
      j2 <- max.col(-replace(back, !is.finite(back), .Machine$double.xmax),
                    ties.method = "first")
      best2 <- back[cbind(seq_len(na), j2)]
      upd2 <- best2 < da - 1e-12
      changed <- changed || any(upd2)
      da[upd2] <- best2[upd2]
      pa[upd2] <- j2[upd2]
      if (!changed) break
    }
    room <- which(cap > tol & is.finite(df))
    if (length(room) == 0L) break
    end <- room[which.min(df[room])]
    # The path back from `end` to an area with people left.
    path_f <- integer(0)
    path_a <- integer(0)
    f <- end
    repeat {
      a <- pf[f]
      path_f <- c(path_f, f)
      path_a <- c(path_a, a)
      if (is.na(pa[a])) break
      f <- pa[a]
      if (length(path_f) > na + nf) stop("internal: the augmenting path does not end.")
    }
    start <- path_a[length(path_a)]
    amount <- min(dem[start], cap[end])
    if (length(path_f) > 1L) {
      back_f <- path_f[-1L]
      back_a <- path_a[-length(path_a)]
      amount <- min(amount, flow[cbind(back_a, back_f)])
    }
    flow[cbind(path_a, path_f)] <- flow[cbind(path_a, path_f)] + amount
    if (length(path_f) > 1L) {
      flow[cbind(back_a, back_f)] <- flow[cbind(back_a, back_f)] - amount
    }
    dem[start] <- dem[start] - amount
    cap[end] <- cap[end] - amount
  }
  flow
}

#' Sites that serve people best
#'
#' Chooses `p` sites among the candidates (the columns of `times`) to open,
#' with the sites of `open` open already: the sites that make the people's
#' mean travel time to their nearest open site least (`"time"`, the
#' p-median problem), or that bring the most people within `threshold`
#' minutes of one (`"coverage"`, then the least mean time among those). Every
#' set of sites is tried when there are at most 20,000 sets; otherwise a
#' greedy start is improved by swapping one site at a time until no swap
#' helps (Teitz and Bart's method), which is often but not always the best.
#'
#' @inheritParams pex_assign_facilities
#' @param p The number of sites to open.
#' @param objective `"time"` or `"coverage"`.
#' @param threshold The minutes of `"coverage"`.
#' @param open Optional: names (or numbers) of columns open already.
#'
#' @return A list: `sites` (the chosen sites), `open` (those open already),
#'   `mean_minutes`, `covered` (the share of people within `threshold`, if
#'   given), `exact` (whether every set was tried) and `assignment` (as
#'   [pex_assign_facilities()] gives it, to the nearest open site).
#' @seealso [pex_access()]
#' @examples
#' times <- matrix(c(5, 40, 30, 35, 10, 30, 30, 30, 5), 3,
#'                 dimnames = list(paste0("a", 1:3), paste0("s", 1:3)))
#' pex_locate_facilities(times, p = 2)$sites
#' @export
pex_locate_facilities <- function(times, demand = NULL, p = 1, objective = c("time", "coverage"),
                                  threshold = NULL, open = NULL) {
  fn <- "pex_locate_facilities"
  objective <- match.arg(objective)
  tm <- .pex_sp_times(times, fn)
  w <- .pex_sp_weights(demand, nrow(tm), "demand", fn)
  if (sum(w) <= 0) stop(fn, "(): 'demand' must add up to more than 0.", call. = FALSE)
  sites <- colnames(tm) %||% as.character(seq_len(ncol(tm)))
  colnames(tm) <- sites
  fixed <- if (is.null(open)) integer(0) else if (is.numeric(open)) as.integer(open) else
    match(open, sites)
  if (anyNA(fixed) || any(fixed < 1L | fixed > ncol(tm))) {
    stop(fn, "(): 'open' names a site that is not a column of 'times'.", call. = FALSE)
  }
  cand <- setdiff(seq_len(ncol(tm)), fixed)
  if (!(is.numeric(p) && length(p) == 1L && p == round(p) && p >= 1 && p <= length(cand))) {
    stop(fn, "(): 'p' must be a whole number from 1 to the ", length(cand), " sites to choose ",
         "from.", call. = FALSE)
  }
  if (objective == "coverage" &&
      !(is.numeric(threshold) && length(threshold) == 1L && is.finite(threshold))) {
    stop(fn, "(): the objective \"coverage\" needs a threshold in minutes.", call. = FALSE)
  }
  big <- 1e12
  tmf <- replace(tm, !is.finite(tm), big)
  base <- if (length(fixed)) .pex_sp_rowmin(tmf[, fixed, drop = FALSE]) else rep(big, nrow(tm))
  # A set's score: the time, or the people not covered then the time, to lower.
  score <- function(best) {
    time <- sum(w * best) / sum(w)
    if (objective == "time") time else sum(w[best > threshold]) * big + time
  }
  set_best <- function(s) pmin(base, .pex_sp_rowmin(tmf[, s, drop = FALSE]))
  n_sets <- choose(length(cand), p)
  if (n_sets <= 20000) {
    sets <- utils::combn(length(cand), p)
    scores <- apply(sets, 2L, \(k) score(set_best(cand[k])))
    chosen <- cand[sets[, which.min(scores)]]
    exact <- TRUE
  } else {
    chosen <- integer(0)
    best <- base
    for (k in seq_len(p)) {
      left <- setdiff(cand, chosen)
      sc <- vapply(left, \(j) score(pmin(best, tmf[, j])), numeric(1))
      chosen <- c(chosen, left[which.min(sc)])
      best <- pmin(best, tmf[, chosen[k]])
    }
    current <- score(best)
    repeat {
      improved <- FALSE
      for (i in seq_along(chosen)) {
        others <- chosen[-i]
        rest <- if (length(others)) pmin(base, .pex_sp_rowmin(tmf[, others, drop = FALSE])) else
          base
        left <- setdiff(cand, chosen)
        sc <- vapply(left, \(j) score(pmin(rest, tmf[, j])), numeric(1))
        if (length(sc) && min(sc) < current - 1e-9 * max(1, abs(current))) {
          chosen[i] <- left[which.min(sc)]
          current <- min(sc)
          improved <- TRUE
        }
      }
      if (!improved) break
    }
    exact <- FALSE
  }
  all_open <- c(fixed, chosen)
  best <- set_best(chosen)
  asg <- pex_assign_facilities(tm[, all_open, drop = FALSE], demand = w)
  list(sites = sites[chosen], open = sites[fixed],
       mean_minutes = sum(w * ifelse(best >= big, NA, best), na.rm = TRUE) /
         sum(w[best < big]),
       covered = if (!is.null(threshold)) sum(w[best <= threshold]) / sum(w),
       exact = exact, assignment = asg)
}

# The smallest value of each row of a matrix.
.pex_sp_rowmin <- function(m) {
  if (ncol(m) == 1L) return(m[, 1L])
  do.call(pmin, lapply(seq_len(ncol(m)), \(j) m[, j]))
}

# Each area's mean minutes to the facilities that serve it, weighted by the
# people it sends to each (NA for an area no facility serves).
.pex_sp_area_minutes <- function(asg, ids) {
  served <- asg[!is.na(asg$minutes) & asg$people > 0, , drop = FALSE]
  num <- rowsum(served$people * served$minutes, served$area)
  den <- rowsum(served$people, served$area)
  out <- (num / den)[match(ids, rownames(num))]
  out[is.na(out)] <- NA_real_
  as.numeric(out)
}

#' Regions of places
#'
#' The region that contains each point, from the regions' boundaries
#' (polygons, a point on a boundary counting as inside).
#'
#' @param points A data frame of places: `x`, `y` or `lon`, `lat`.
#' @param regions A data frame of the boundaries' corners, in order: `region`,
#'   `x`, `y` (or `lon`, `lat`), and optionally `part` for regions of several
#'   pieces or with holes (a point inside an odd number of a region's parts is
#'   inside it).
#' @return The region of each point (`NA` for points outside every region).
#' @seealso [pex_access()]
#' @examples
#' sq <- data.frame(region = "A", x = c(0, 10, 10, 0), y = c(0, 0, 10, 10))
#' pex_regions(data.frame(x = c(5, 15), y = c(5, 5)), sq)
#' @export
pex_regions <- function(points, regions) {
  fn <- "pex_regions"
  pt <- .pex_sp_places(points, "points", fn)
  rg <- regions
  if (is.list(rg) && !is.data.frame(rg)) rg <- as.data.frame(rg, stringsAsFactors = FALSE)
  if (!is.data.frame(rg) || !"region" %in% names(rg)) {
    stop(fn, "(): 'regions' must be a data frame with the column region.", call. = FALSE)
  }
  rg$id <- seq_len(nrow(rg))
  rg <- .pex_sp_places(rg, "regions", fn)
  if (!identical(attr(rg, "lonlat"), attr(pt, "lonlat"))) {
    stop(fn, "(): points and regions must both use x and y, or both lon and lat.",
         call. = FALSE)
  }
  part <- if ("part" %in% names(rg)) paste(rg$region, rg$part) else as.character(rg$region)
  out <- rep(NA_character_, nrow(pt))
  for (r in unique(rg$region)) {
    inside <- edge <- logical(nrow(pt))
    for (pp in unique(part[rg$region == r])) {
      k <- which(part == pp)
      hit <- .pex_sp_in_polygon(pt$.x, pt$.y, rg$.x[k], rg$.y[k])
      inside <- xor(inside, hit$inside)
      edge <- edge | hit$edge
    }
    out[is.na(out) & (inside | edge)] <- as.character(r)
  }
  out
}

# Whether points are inside a polygon (ray casting) and whether they are on
# one of its edges, which counts as inside the region it bounds, a hole's too.
.pex_sp_in_polygon <- function(px, py, vx, vy) {
  n <- length(vx)
  inside <- logical(length(px))
  edge <- logical(length(px))
  j <- n
  for (i in seq_len(n)) {
    xi <- vx[i]
    yi <- vy[i]
    xj <- vx[j]
    yj <- vy[j]
    cross <- ((yi > py) != (yj > py)) & (px < (xj - xi) * (py - yi) / (yj - yi) + xi)
    inside <- xor(inside, cross)
    # Points on the edge from j to i.
    on <- abs((xj - xi) * (py - yi) - (yj - yi) * (px - xi)) <= 1e-12 * (1 + abs(xi) + abs(yi)) &
      px >= min(xi, xj) - 1e-12 & px <= max(xi, xj) + 1e-12 &
      py >= min(yi, yj) - 1e-12 & py <= max(yi, yj) + 1e-12
    edge <- edge | on
    j <- i
  }
  list(inside = inside & !edge, edge = edge)
}

#' Access to care
#'
#' Travel times from where people live to the facilities that treat them,
#' each area's facility (the nearest, or within the facilities' capacities),
#' and the people within a travel time, overall and by region: an analysis of
#' where services should be, or of the travel times a model's patients have.
#'
#' @param people A data frame of areas: `id`, `x`, `y` (km) or `lon`, `lat`,
#'   optionally `people` (the people of each area, 1 by default) and `region`.
#' @param facilities A data frame of facilities: `id`, the coordinates and
#'   optionally `capacity`.
#' @inheritParams pex_travel_times
#' @param threshold The minutes within which people count as near care.
#' @param capacity Whether to keep within the facilities' capacities.
#' @param regions Optional: the regions' boundaries, as [pex_regions()] takes
#'   them, for areas without a region.
#'
#' @return A list of class `pex_access`: `times` (the matrix), `assignment`
#'   (as [pex_assign_facilities()] gives it), `by_region` and `overall` (people,
#'   mean and 90th percentile of the minutes, the share within `threshold`),
#'   and `patient_data`: each area's people and minutes as a simulation's
#'   patient data (variables `weight` and `travel_minutes`), for a model whose
#'   patients are drawn from the areas (`patient_rows = "with_replacement"`,
#'   `patient_weight = "weight"`); with the inputs, and `speed`, `detour` and
#'   `capacity` for its live workbook ([pex_write_xlsx()] with `live = TRUE`).
#' @seealso [pex_travel_times()], [pex_locate_facilities()], [pex_access_example()]
#' @examples
#' ex <- pex_access_example()
#' acc <- pex_access(ex$people, ex$facilities, network = ex$network, threshold = 45)
#' acc$by_region
#' plot(acc)
#' @export
pex_access <- function(people, facilities, network = NULL, speed = 50, detour = 1.3,
                       threshold = 60, capacity = FALSE, regions = NULL) {
  fn <- "pex_access"
  pp <- .pex_sp_places(people, "people", fn)
  fc <- .pex_sp_places(facilities, "facilities", fn)
  if (!(is.numeric(threshold) && length(threshold) == 1L && is.finite(threshold) &&
        threshold >= 0)) {
    stop(fn, "(): 'threshold' must be a number of minutes, 0 or more.", call. = FALSE)
  }
  w <- if ("people" %in% names(pp)) suppressWarnings(as.numeric(pp$people)) else
    rep(1, nrow(pp))
  if (any(!is.finite(w) | w < 0)) stop(fn, "(): each area's people must be a number of 0 or ",
                                       "more.", call. = FALSE)
  if (!"region" %in% names(pp)) {
    pp$region <- if (!is.null(regions)) pex_regions(pp, regions) else NA_character_
  }
  tm <- pex_travel_times(pp, fc, network = network, speed = speed, detour = detour)
  cap <- NULL
  if (isTRUE(capacity)) {
    if (!"capacity" %in% names(fc)) stop(fn, "(): 'capacity' needs the facilities' column ",
                                         "capacity.", call. = FALSE)
    cap <- suppressWarnings(as.numeric(fc$capacity))
  }
  asg <- pex_assign_facilities(tm, demand = w, capacity = cap)
  asg$region <- pp$region[match(asg$area, pp$id)]
  summ <- function(rows) {
    a <- asg[rows, , drop = FALSE]
    served <- a[!is.na(a$minutes), , drop = FALSE]
    n <- sum(a$people)
    o <- order(served$minutes)
    cum <- cumsum(served$people[o]) / max(sum(served$people), 1e-300)
    data.frame(people = n,
               mean_minutes = if (nrow(served)) sum(served$people * served$minutes) /
                 sum(served$people) else NA_real_,
               p90_minutes = if (nrow(served)) served$minutes[o][which(cum >= 0.9)[1L]] else
                 NA_real_,
               within = sum(served$people[served$minutes <= threshold]) / max(n, 1e-300),
               unserved = sum(a$people[is.na(a$minutes)]))
  }
  regs <- unique(asg$region[!is.na(asg$region)])
  by_region <- if (length(regs)) do.call(rbind, lapply(regs, \(r) {
    cbind(region = r, summ(which(asg$region == r)), stringsAsFactors = FALSE)
  }))
  # Each area's people and mean minutes, as patient data rows.
  area_min <- .pex_sp_area_minutes(asg, pp$id)
  keep <- is.finite(area_min) & w > 0
  k <- which(keep)
  patient_data <- data.frame(
    patient = rep(seq_along(k), each = 2L),
    variable = rep(c("weight", "travel_minutes"), length(k)),
    value = as.vector(rbind(w[k], area_min[k])))
  # The speed, detour and capacity's use rebuild it in the live workbook (D384,
  # stage 10a).
  structure(list(times = tm, assignment = asg, by_region = by_region,
                 overall = summ(seq_len(nrow(asg))), threshold = threshold,
                 people = pp, facilities = fc, network = network, regions = regions,
                 patient_data = patient_data, speed = speed, detour = detour,
                 capacity = isTRUE(capacity)),
            class = "pex_access")
}

#' @export
print.pex_access <- function(x, ...) {
  cat("Access to care: ", nrow(x$people), " areas, ", nrow(x$facilities), " facilities\n",
      sep = "")
  o <- x$overall
  cat(sprintf("Mean travel time %.1f minutes; %.1f%% within %g minutes", o$mean_minutes,
              100 * o$within, x$threshold))
  if (o$unserved > 0) cat(sprintf("; %g people without a facility", o$unserved))
  cat("\n")
  if (!is.null(x$by_region)) print(x$by_region, row.names = FALSE, digits = 3)
  invisible(x)
}

#' @export
plot.pex_access <- function(x, sites = NULL, ...) {
  pp <- x$people
  fc <- x$facilities
  asg <- x$assignment
  lonlat <- isTRUE(attr(pp, "lonlat"))
  xs <- c(pp$.x, fc$.x)
  ys <- c(pp$.y, fc$.y)
  if (!is.null(x$network)) {
    xs <- c(xs, x$network$nodes$.x)
    ys <- c(ys, x$network$nodes$.y)
  }
  asp <- if (lonlat) 1 / cos(mean(range(ys)) * pi / 180) else 1
  graphics::plot(range(xs), range(ys), type = "n", asp = asp, xlab = if (lonlat) "Longitude"
                 else "x (km)", ylab = if (lonlat) "Latitude" else "y (km)",
                 main = "Travel time to care", ...)
  if (!is.null(x$regions)) {
    rg <- .pex_sp_places(transform(x$regions, id = seq_len(nrow(x$regions))), "regions",
                         "plot.pex_access")
    part <- if ("part" %in% names(rg)) paste(rg$region, rg$part) else rg$region
    for (pp_ in unique(part)) {
      k <- part == pp_
      graphics::polygon(rg$.x[k], rg$.y[k], border = .pex_ink[["axis"]], col = "#f6f6f6")
    }
  }
  if (!is.null(x$network)) {
    nd <- x$network$nodes
    graphics::segments(nd$.x[x$network$from], nd$.y[x$network$from], nd$.x[x$network$to],
                       nd$.y[x$network$to], col = "#d0d0d0", lwd = 1)
  }
  served <- asg[!is.na(asg$facility), , drop = FALSE]
  ia <- match(served$area, pp$id)
  jf <- match(served$facility, fc$id)
  graphics::segments(pp$.x[ia], pp$.y[ia], fc$.x[jf], fc$.y[jf], col = "#25252518", lwd = 1)
  mins <- .pex_sp_area_minutes(asg, pp$id)
  ramp <- grDevices::colorRampPalette(c("#cde2f8", "#257de0", "#0b2f5c"))(9)
  brk <- pretty(c(0, max(mins, x$threshold, na.rm = TRUE)), 8)
  col <- ramp[pmin(9L, findInterval(mins, brk, all.inside = TRUE))]
  col[is.na(mins)] <- "#ec4647"
  w <- if ("people" %in% names(pp)) as.numeric(pp$people) else rep(1, nrow(pp))
  cex <- 0.6 + 1.6 * sqrt(w / max(w, 1e-300))
  graphics::points(pp$.x, pp$.y, pch = 21, bg = col, col = "white", cex = cex, lwd = 0.8)
  chosen <- fc$id %in% (sites %||% fc$id)
  graphics::points(fc$.x, fc$.y, pch = 24, bg = ifelse(chosen, "#f47230", "white"),
                   col = "#191919", cex = 1.6, lwd = 1.2)
  graphics::text(fc$.x, fc$.y, fc$id, pos = 3, cex = 0.75, col = .pex_ink[["primary"]])
  graphics::legend("bottomright", bty = "n", cex = 0.75, title = "Minutes",
                   legend = c(paste0(utils::head(brk, -1L), "-", brk[-1L])[seq_len(min(8L,
                     length(brk) - 1L))], if (any(is.na(mins))) "no facility"),
                   pt.bg = c(ramp[seq_len(min(8L, length(brk) - 1L))],
                             if (any(is.na(mins))) "#ec4647"),
                   pch = 21, col = "white", pt.cex = 1.3)
  invisible(x)
}

#' An example of access to care
#'
#' A made-up region of 60 by 60 km for [pex_access()]: 144 areas with their
#' people around two towns, two regions, a grid of roads with a faster road
#' between the towns, two hospitals and four candidate sites.
#'
#' @return A list: `people`, `facilities` (with `capacity` and `candidate`),
#'   `network` (from [pex_road_network()]), `edges`, `nodes` and `regions`.
#' @examples
#' ex <- pex_access_example()
#' str(ex$people)
#' @export
pex_access_example <- function() {
  g <- expand.grid(i = 0:11, j = 0:11)
  x <- 2.5 + 5 * g$i
  y <- 2.5 + 5 * g$j
  dens <- 4000 * exp(-((x - 15)^2 + (y - 20)^2) / 120) +
    2500 * exp(-((x - 45)^2 + (y - 40)^2) / 90) + 150
  people <- data.frame(id = sprintf("A%03d", seq_len(nrow(g))), x = x, y = y,
                       people = round(dens), region = ifelse(x < 30, "West", "East"))
  nodes <- expand.grid(i = 0:6, j = 0:6)
  nodes <- data.frame(id = sprintf("N%d_%d", nodes$i, nodes$j), x = 10 * nodes$i,
                      y = 10 * nodes$j)
  key <- function(i, j) sprintf("N%d_%d", i, j)
  h <- expand.grid(i = 0:5, j = 0:6)
  v <- expand.grid(i = 0:6, j = 0:5)
  edges <- rbind(data.frame(from = key(h$i, h$j), to = key(h$i + 1L, h$j), km = 10, speed = 50),
                 data.frame(from = key(v$i, v$j), to = key(v$i, v$j + 1L), km = 10, speed = 50))
  # A faster road from the western town to the eastern one.
  fast <- data.frame(from = key(c(1, 2, 3, 4), c(2, 2, 3, 3)),
                     to = key(c(2, 3, 4, 4), c(2, 3, 3, 4)),
                     km = c(10, 14.1, 10, 10), speed = 100)
  edges <- rbind(edges, fast)
  facilities <- data.frame(id = c("Hospital West", "Hospital East", "Site 1", "Site 2", "Site 3",
                                  "Site 4"),
                           x = c(15, 45, 30, 10, 50, 30), y = c(20, 40, 30, 50, 10, 55),
                           capacity = c(60000, 40000, 30000, 30000, 30000, 30000),
                           candidate = c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE))
  regions <- data.frame(region = rep(c("West", "East"), each = 4L),
                        x = c(0, 30, 30, 0, 30, 60, 60, 30),
                        y = c(0, 0, 60, 60, 0, 0, 60, 60))
  list(people = people, facilities = facilities, edges = edges, nodes = nodes,
       network = pex_road_network(edges, nodes), regions = regions)
}
