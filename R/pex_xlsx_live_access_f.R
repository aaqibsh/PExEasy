# The live workbook of access to care (D384, stage 10a): Live places holds the
# inputs (the settings, the areas, the facilities and the road network) and
# Live access computes the result again: the travel times (straight lines by
# formulas; along the roads by the macro PEX_RunAccess, which ports PExEasy's
# shortest paths), the people each area sends to each facility (to the
# nearest by formulas; within the facilities' capacities by the macro, which
# ports PExEasy's transportation problem), each area's minutes, and the
# people, mean and 90th percentile of the minutes and the share within the
# threshold, overall and by region, with the patient data for a simulation.

# The live sheets of `a`, a result of pex_access(), after the sheets named
# `taken`: a list of `sheets`, defined `names`, the `about` of each sheet and
# the `vba` module (NULL without a road network or capacities).
.pex_access_live <- function(a, taken) {
  if (is.null(a$speed) || is.null(a$detour)) {
    stop("pex_write_xlsx(live = TRUE): this access to care result was computed before the ",
         "live workbook kept its speed and detour; compute it again with pex_access().",
         call. = FALSE)
  }
  pp <- a$people
  fc <- a$facilities
  net <- a$network
  lonlat <- isTRUE(attr(pp, "lonlat"))
  cap <- isTRUE(a$capacity)
  macro <- !is.null(net) || cap
  A <- nrow(pp)
  Fn <- nrow(fc)
  st <- .pex_xl_style
  L <- function(col) .pex_xlsx_columns(col)
  wb <- .pex_xl_book(taken)
  coord <- if (lonlat) c("Longitude", "Latitude") else c("x (km)", "y (km)")

  # Live places: the inputs.
  sp <- .pex_xl_new(wb, "Live places", paste(
    "Live: the inputs of the access to care: the settings, the areas, the facilities and",
    "the road network."))
  .pex_xl_heading(sp, "Live places", c(
    paste("Change a setting, an area's people, region or place, a facility's place or",
          "capacity, or a road's minutes, and Live access follows."),
    if (macro) {
      paste("With a road network or the facilities' capacities, run the macro PEX_RunAccess",
            "after a change: it computes the travel times along the roads and the people",
            "sent within the capacities as PExEasy does.")
    }))
  labels <- c("Speed off the roads (km per hour)", "Detour (road over straight line)",
              "Minutes per km", "Threshold (minutes)")
  .pex_xl_put(sp, 5:8, 1L, txt = labels)
  .pex_xl_put(sp, c(5L, 6L, 8L), 2L, num = c(a$speed, a$detour, a$threshold),
              style = st[["input"]])
  .pex_xl_put(sp, 7L, 2L, num = a$detour / a$speed * 60, formula = "B6/B5*60",
              style = st[["result"]])
  for (k in 1:4) .pex_xl_add_name(wb, c("acc_speed", "acc_detour", "acc_per_km",
                                        "acc_threshold")[k], sp$name, 4L + k, 2L)
  places <- function(head, title, df, extra, extra_num) {
    .pex_xl_put(sp, head, seq_len(3L + length(extra)), style = st[["header"]],
                txt = c(title, coord, extra))
    rows <- head + seq_len(nrow(df))
    .pex_xl_put(sp, rows, 1L, txt = df$id)
    .pex_xl_put(sp, rows, 2L, num = df$.x, style = st[["input"]])
    .pex_xl_put(sp, rows, 3L, num = df$.y, style = st[["input"]])
    for (k in seq_along(extra)) {
      v <- extra_num[[k]]
      if (is.character(v)) {
        .pex_xl_put(sp, rows, 3L + k, txt = v, style = st[["input"]])
      } else {
        .pex_xl_put(sp, rows, 3L + k, num = v, style = st[["input"]])
      }
    }
    rows
  }
  people <- if ("people" %in% names(pp)) as.numeric(pp$people) else rep(1, A)
  region <- as.character(pp$region)
  region[is.na(region)] <- ""
  ar <- places(10L, "Area", pp, c("People", "Region"), list(people, region))
  capacity <- if ("capacity" %in% names(fc)) suppressWarnings(as.numeric(fc$capacity)) else
    rep(NA_real_, Fn)
  fr <- places(max(ar) + 2L, "Facility", fc, "Capacity", list(capacity))
  nr <- lr <- integer()
  if (!is.null(net)) {
    nr <- places(max(fr) + 2L, "Node", net$nodes, character(), list())
    lh <- max(nr) + 2L
    .pex_xl_put(sp, lh, 1:3, txt = c("From (node row)", "To (node row)", "Minutes"),
                style = st[["header"]])
    lr <- lh + seq_along(net$from)
    .pex_xl_put(sp, lr, 1L, num = net$from)
    .pex_xl_put(sp, lr, 2L, num = net$to)
    .pex_xl_put(sp, lr, 3L, num = net$minutes, style = st[["input"]])
  }
  sp$widths <- c(22, 14, 14, 12, 14)
  P <- function(col, row) paste0(.pex_xl_sheet_name(sp$name), "!$", col, "$", row)

  # Live access: the results.
  sh <- .pex_xl_new(wb, "Live access", paste(
    "Live: the travel times, the people each area sends to each facility and the access to",
    "care, overall and by region."))
  .pex_xl_heading(sh, "Live access", c(
    paste("Each area's travel time to each facility,",
          if (!is.null(net)) "along the roads (the macro PEX_RunAccess)" else
            "along a straight line made longer by the detour,",
          "the people it sends to each,",
          if (cap) "within the facilities' capacities (the macro)" else "all to the nearest,",
          "its minutes, and the people within the threshold, overall and by region."),
    paste("The 90th percentile is the least minutes within which 90% of the people served",
          "travel, as PExEasy finds it.")))
  status_row <- 4L
  if (macro) {
    .pex_xl_put(sh, status_row, 1L, txt = "Status", style = st[["bold"]])
    .pex_xl_put(sh, status_row, 2L, txt = paste(
      "PExEasy's results, as written; run PEX_RunAccess to compute them in this workbook."))
  }
  regs <- unique(a$assignment$region[!is.na(a$assignment$region)])
  R <- length(regs)
  sum_head <- 6L
  sum_rows <- sum_head + seq_len(1L + R)
  t_head <- max(sum_rows) + 2L
  tr <- t_head + seq_len(A)
  f_head <- max(tr) + 2L
  frr <- f_head + seq_len(A)
  fcols <- 1L + seq_len(Fn)
  served_c <- Fn + 2L
  mt_c <- Fn + 3L
  min_c <- Fn + 4L
  within_c <- Fn + 5L
  left_c <- Fn + 6L
  near_c <- Fn + 7L
  rng <- function(rows) paste0("$", L(min(fcols)), "$", min(rows), ":$", L(max(fcols)), "$",
                               max(rows))
  col_rng <- function(col, rows) paste0("$", L(col), "$", min(rows), ":$", L(col), "$",
                                        max(rows))
  T_all <- rng(tr)
  F_all <- rng(frr)
  ppl <- paste0(.pex_xl_sheet_name(sp$name), "!$D$", min(ar), ":$D$", max(ar))
  reg_rng <- paste0(.pex_xl_sheet_name(sp$name), "!$E$", min(ar), ":$E$", max(ar))

  # The travel times: a straight line by formulas, the roads' by the macro.
  .pex_xl_put(sh, t_head, c(1L, fcols), txt = c("Travel minutes", fc$id), style = st[["header"]])
  .pex_xl_put(sh, tr, 1L, txt = pp$id)
  tm <- a$times
  for (j in seq_len(Fn)) {
    v <- tm[, j]
    f <- if (is.null(net)) {
      xa <- P("B", ar)
      ya <- P("C", ar)
      xb <- P("B", fr[j])
      yb <- P("C", fr[j])
      if (lonlat) {
        rad <- function(x) paste0(x, "*(PI()/180)")
        paste0("2*6371.0088*ASIN(MIN(1,SQRT(SIN((", rad(ya), "-", rad(yb), ")/2)^2+COS(",
               rad(ya), ")*COS(", rad(yb), ")*SIN((", rad(xa), "-", rad(xb),
               ")/2)^2)))*acc_per_km")
      } else {
        paste0("SQRT((", xa, "-", xb, ")^2+(", ya, "-", yb, ")^2)*acc_per_km")
      }
    } else NA_character_
    fin <- is.finite(v)
    .pex_xl_put(sh, tr[fin], fcols[j], num = v[fin],
                formula = if (is.null(net)) f[fin] else NA_character_, style = st[["value"]])
  }

  # The people each area sends to each facility: the nearest by formulas, or
  # within the capacities by the macro; the minutes served, the people left.
  .pex_xl_put(sh, f_head, c(1L, fcols, served_c, mt_c, min_c, within_c, left_c,
                            if (!cap) near_c), style = st[["header"]],
              txt = c("People sent", fc$id, "Served", "People x minutes", "Minutes",
                      "Within the threshold", "Without a facility",
                      if (!cap) "Nearest facility (number)"))
  .pex_xl_put(sh, frr, 1L, txt = pp$id)
  asg <- a$assignment
  flow <- matrix(0, A, Fn)
  k <- !is.na(asg$facility)
  flow[cbind(match(asg$area[k], pp$id), match(asg$facility[k], fc$id))] <- asg$people[k]
  trow <- function(i) paste0("$", L(min(fcols)), "$", tr[i], ":$", L(max(fcols)), "$", tr[i])
  frow <- function(i) paste0("$", L(min(fcols)), "$", frr[i], ":$", L(max(fcols)), "$", frr[i])
  near <- integer(A)
  for (i in seq_len(A)) {
    if (!cap) {
      ok <- is.finite(tm[i, ])
      near[i] <- if (any(ok)) which(ok)[which.min(tm[i, ok])] else 0L
      .pex_xl_put(sh, frr[i], near_c, num = if (near[i] > 0L) near[i] else NA_real_,
                  txt = if (near[i] > 0L) NA_character_ else "",
                  formula = paste0("IF(COUNT(", trow(i), ")=0,\"\",MATCH(MIN(", trow(i), "),",
                                   trow(i), ",0))"))
      .pex_xl_put(sh, frr[i], fcols, num = flow[i, ], style = st[["value"]],
                  formula = paste0("IF($", L(near_c), frr[i], "=", seq_len(Fn), ",",
                                   P("D", ar[i]), ",0)"))
    } else {
      .pex_xl_put(sh, frr[i], fcols, num = flow[i, ], style = st[["value"]])
    }
  }
  served <- rowSums(flow)
  mt <- rowSums(flow * replace(tm, !is.finite(tm), 0))
  minutes <- .pex_sp_area_minutes(asg, pp$id)
  within <- rowSums(flow * (replace(tm, !is.finite(tm), Inf) <= a$threshold))
  tol <- 1e-9 * max(1, sum(people))
  left <- ifelse(people - served > tol, people - served, 0)
  .pex_xl_put(sh, frr, served_c, num = served, formula = paste0("SUM(", vapply(seq_len(A), frow,
                                                                               ""), ")"),
              style = st[["value"]])
  .pex_xl_put(sh, frr, mt_c, num = mt, style = st[["value"]],
              formula = paste0("SUMPRODUCT(", vapply(seq_len(A), frow, ""), ",",
                               vapply(seq_len(A), trow, ""), ")"))
  .pex_xl_put(sh, frr, min_c, num = minutes, txt = ifelse(is.na(minutes), "", NA_character_),
              style = st[["value"]],
              formula = paste0("IF(", L(served_c), frr, ">0,", L(mt_c), frr, "/", L(served_c),
                               frr, ",\"\")"))
  .pex_xl_put(sh, frr, within_c, num = within, style = st[["value"]],
              formula = paste0("SUMPRODUCT(", vapply(seq_len(A), frow, ""), "*(",
                               vapply(seq_len(A), trow, ""), "<=acc_threshold))"))
  .pex_xl_put(sh, frr, left_c, num = left, style = st[["value"]],
              formula = paste0("IF(", P("D", ar), "-", L(served_c), frr, ">1E-9*MAX(1,SUM(", ppl,
                               ")),", P("D", ar), "-", L(served_c), frr, ",0)"))

  # The 90th percentile: a matrix of each pair's minutes where the people
  # served within them reach 90% of those served (blank elsewhere), whose
  # least is the percentile; for a region, its areas' flows.
  h_first <- max(frr) + 2L
  blocks <- list()
  pair_f <- function(flows, total) {
    out <- character(0)
    for (i in seq_len(A)) {
      ti <- paste0(L(fcols), tr[i])
      fi <- paste0(L(fcols), flows$rows[i])
      out <- c(out, paste0("IF(", fi, ">0,IF(SUMPRODUCT(", flows$all, "*(", T_all, "<=", ti,
                           "))/", total, ">=0.9,", ti, ",\"\"),\"\")"))
    }
    matrix(out, A, byrow = TRUE)
  }
  next_row <- h_first
  served_ref <- function(r) paste0("$C$", sum_rows[r])
  for (r in seq_len(1L + R)) {
    nm <- if (r == 1L) "overall" else regs[r - 1L]
    flows <- list(rows = frr, all = F_all)
    if (r > 1L) {
      # The region's flows.
      fh <- next_row
      rr <- fh + seq_len(A)
      .pex_xl_put(sh, fh, c(1L, fcols), style = st[["header"]],
                  txt = c(paste("People sent,", nm), fc$id))
      .pex_xl_put(sh, rr, 1L, txt = pp$id)
      for (i in seq_len(A)) {
        .pex_xl_put(sh, rr[i], fcols, num = if (region[i] == nm) flow[i, ] else rep(0, Fn),
                    style = st[["value"]],
                    formula = paste0("IF(", P("E", ar[i]), "=", .pex_xl_str(nm), ",",
                                     L(fcols), frr[i], ",0)"))
      }
      flows <- list(rows = rr, all = rng(rr))
      next_row <- max(rr) + 2L
    }
    hh <- next_row
    hr <- hh + seq_len(A)
    .pex_xl_put(sh, hh, c(1L, fcols), style = st[["header"]],
                txt = c(paste("90th percentile,", nm), fc$id))
    .pex_xl_put(sh, hr, 1L, txt = pp$id)
    pf <- pair_f(flows, served_ref(r))
    # Their values: each served pair's minutes where the people served within
    # them reach 90% of those served.
    fl <- if (r == 1L) flow else flow * (region == nm)
    tt <- replace(tm, !is.finite(tm), Inf)
    tot <- sum(fl)
    hv <- matrix(NA_real_, A, Fn)
    for (i in seq_len(A)) for (j in seq_len(Fn)) {
      if (fl[i, j] > 0 && sum(fl[tt <= tt[i, j]]) / tot >= 0.9) hv[i, j] <- tt[i, j]
    }
    for (i in seq_len(A)) {
      .pex_xl_put(sh, hr[i], fcols, formula = pf[i, ], num = hv[i, ],
                  txt = ifelse(is.na(hv[i, ]), "", NA_character_), style = st[["value"]])
    }
    blocks[[r]] <- list(rows = hr, flows = flows)
    next_row <- max(hr) + 2L
  }

  # The summary: overall and by region.
  .pex_xl_put(sh, sum_head, 1:7, style = st[["header"]],
              txt = c("Region", "People", "Served", "Mean minutes", "90th percentile (minutes)",
                      "Share within the threshold", "Without a facility"))
  rows_of <- function(r) {
    list(people = paste0("SUMPRODUCT((", reg_rng, "=", .pex_xl_str(regs[r - 1L]), ")*", ppl, ")"),
         col = function(col) paste0("SUMPRODUCT((", reg_rng, "=", .pex_xl_str(regs[r - 1L]),
                                    ")*", col_rng(col, frr), ")"))
  }
  summ <- rbind(cbind(region = "Overall", a$overall, stringsAsFactors = FALSE),
                if (R) a$by_region)
  for (r in seq_len(1L + R)) {
    row <- sum_rows[r]
    f <- if (r == 1L) {
      list(people = paste0("SUM(", ppl, ")"),
           col = function(col) paste0("SUM(", col_rng(col, frr), ")"))
    } else rows_of(r)
    s <- summ[r, ]
    served_r <- s$people - s$unserved
    .pex_xl_put(sh, row, 1L, txt = s$region)
    .pex_xl_put(sh, row, 2L, num = s$people, formula = f$people, style = st[["result"]])
    .pex_xl_put(sh, row, 3L, num = served_r, formula = f$col(served_c), style = st[["value"]])
    .pex_xl_put(sh, row, 4L, num = s$mean_minutes, style = st[["result"]],
                txt = if (is.na(s$mean_minutes)) "" else NA_character_,
                formula = paste0("IF(C", row, ">0,", f$col(mt_c), "/C", row, ",\"\")"))
    .pex_xl_put(sh, row, 5L, num = s$p90_minutes, style = st[["result"]],
                txt = if (is.na(s$p90_minutes)) "" else NA_character_,
                formula = paste0("IF(COUNT(", rng(blocks[[r]]$rows), ")=0,\"\",MIN(",
                                 rng(blocks[[r]]$rows), "))"))
    .pex_xl_put(sh, row, 6L, num = s$within, style = st[["prob"]],
                formula = paste0(f$col(within_c), "/MAX(B", row, ",1E-300)"))
    .pex_xl_put(sh, row, 7L, num = s$unserved, formula = f$col(left_c), style = st[["value"]])
  }

  # The patient data for a simulation: the areas PExEasy kept (served, with
  # people), each one's weight and minutes.
  keep <- which(is.finite(minutes) & people > 0)
  if (length(keep)) {
    ph <- next_row
    prow <- ph + seq_len(2L * length(keep))
    .pex_xl_put(sh, ph, 1:3, txt = c("Patient data: patient", "variable", "value"),
                style = st[["header"]])
    .pex_xl_put(sh, prow, 1L, num = rep(seq_along(keep), each = 2L))
    .pex_xl_put(sh, prow, 2L, txt = rep(c("weight", "travel_minutes"), length(keep)))
    .pex_xl_put(sh, prow, 3L, num = as.vector(rbind(people[keep], minutes[keep])),
                style = st[["value"]],
                formula = as.vector(rbind(P("D", ar[keep]), paste0(L(min_c), frr[keep]))))
  }
  sh$widths <- c(22, rep(13, max(Fn, 6L) + 6L))
  lay <- list(A = A, F = Fn, N = length(nr), L = length(lr), lonlat = lonlat,
              network = !is.null(net), capacity = cap, places = sp$name, sheet = sh$name,
              area_row = min(ar), fac_row = min(fr), node_row = if (length(nr)) min(nr) else 0L,
              link_row = if (length(lr)) min(lr) else 0L, time_row = min(tr),
              flow_row = min(frr), status = paste0("B", status_row))
  list(sheets = wb$sheets, names = wb$names, about = wb$about,
       vba = if (macro) .pex_vba_access(lay))
}

# The macro of a live access workbook (module PExEasyAccess; `lay` from
# .pex_access_live()): PEX_RunAccess reads Live places, computes the travel
# times along the roads as pex_travel_times() does (each place joined to its
# nearest node, the shortest paths by Dijkstra's method from the side with
# fewer nodes) and the people sent within the capacities as
# pex_assign_facilities() does (successive shortest augmenting paths found by
# Bellman-Ford rounds), and writes them on Live access.
.pex_vba_access <- function(lay) {
  b <- function(x) if (isTRUE(x)) "True" else "False"
  head <- c(
    "Option Explicit", "",
    "' PExEasy's access to care computed again (D384, stage 10a), from Live places.",
    paste0("Private Const ACC_A As Long = ", lay$A),
    paste0("Private Const ACC_F As Long = ", lay$F),
    paste0("Private Const ACC_N As Long = ", lay$N),
    paste0("Private Const ACC_L As Long = ", lay$L),
    paste0("Private Const ACC_LONLAT As Boolean = ", b(lay$lonlat)),
    paste0("Private Const ACC_NETWORK As Boolean = ", b(lay$network)),
    paste0("Private Const ACC_CAPACITY As Boolean = ", b(lay$capacity)),
    paste0("Private Const ACC_PLACES As String = ", .pex_vb_str(lay$places)),
    paste0("Private Const ACC_SHEET As String = ", .pex_vb_str(lay$sheet)),
    paste0("Private Const ACC_AREA_ROW As Long = ", lay$area_row),
    paste0("Private Const ACC_FAC_ROW As Long = ", lay$fac_row),
    paste0("Private Const ACC_NODE_ROW As Long = ", lay$node_row),
    paste0("Private Const ACC_LINK_ROW As Long = ", lay$link_row),
    paste0("Private Const ACC_TIME_ROW As Long = ", lay$time_row),
    paste0("Private Const ACC_FLOW_ROW As Long = ", lay$flow_row),
    paste0("Private Const ACC_STATUS As String = ", .pex_vb_str(lay$status)))
  c(head, strsplit(.pex_vba_access_code, "\n")[[1L]][-1L])
}

.pex_vba_access_code <- "
Private Const ACC_INF As Double = 1E+308

Private aX() As Double, aY() As Double, aPeople() As Double
Private fX() As Double, fY() As Double, fCap() As Double
Private nX() As Double, nY() As Double
Private gTime() As Double, gFlow() As Double

Public Sub PEX_RunAccess()
    Dim t0 As Double, msg As String
    On Error GoTo Failed
    t0 = Timer
    Application.Calculate
    PexAccRead
    If ACC_NETWORK Then
        PexAccRoadTimes
    Else
        PexAccSheetTimes
    End If
    If ACC_CAPACITY Then PexAccTransport
    Application.Calculate
    Worksheets(ACC_SHEET).Range(ACC_STATUS).Value = \"Run by the macro on \" & CStr(Now) & _
        \" in \" & CStr(CLng(Timer - t0)) & \" seconds, from the inputs on Live places.\"
    Exit Sub
Failed:
    msg = Err.Description
    On Error Resume Next
    Worksheets(ACC_SHEET).Range(ACC_STATUS).Value = \"The macro stopped: \" & msg
End Sub

' The inputs of Live places.
Private Sub PexAccRead()
    Dim v As Variant, i As Long
    v = Worksheets(ACC_PLACES).Range(\"B\" & ACC_AREA_ROW & \":D\" & (ACC_AREA_ROW + ACC_A - 1)).Value
    ReDim aX(1 To ACC_A)
    ReDim aY(1 To ACC_A)
    ReDim aPeople(1 To ACC_A)
    For i = 1 To ACC_A
        aX(i) = CDbl(v(i, 1))
        aY(i) = CDbl(v(i, 2))
        aPeople(i) = CDbl(v(i, 3))
    Next i
    v = Worksheets(ACC_PLACES).Range(\"B\" & ACC_FAC_ROW & \":D\" & (ACC_FAC_ROW + ACC_F - 1)).Value
    ReDim fX(1 To ACC_F)
    ReDim fY(1 To ACC_F)
    ReDim fCap(1 To ACC_F)
    For i = 1 To ACC_F
        fX(i) = CDbl(v(i, 1))
        fY(i) = CDbl(v(i, 2))
        If ACC_CAPACITY Then fCap(i) = CDbl(v(i, 3))
    Next i
    If ACC_NETWORK Then
        v = Worksheets(ACC_PLACES).Range(\"B\" & ACC_NODE_ROW & \":C\" & _
            (ACC_NODE_ROW + ACC_N - 1)).Value
        ReDim nX(1 To ACC_N)
        ReDim nY(1 To ACC_N)
        For i = 1 To ACC_N
            nX(i) = CDbl(v(i, 1))
            nY(i) = CDbl(v(i, 2))
        Next i
    End If
End Sub

' The distance in km between two places: great-circle for longitudes and
' latitudes, a straight line for x and y, as PExEasy's .pex_sp_dist().
Private Function PexAccDist(ByVal x1 As Double, ByVal y1 As Double, ByVal x2 As Double, _
        ByVal y2 As Double) As Double
    Dim rad As Double, la1 As Double, la2 As Double, h As Double, z As Double
    If ACC_LONLAT Then
        rad = 4 * Atn(1) / 180
        la1 = y1 * rad
        la2 = y2 * rad
        h = Sin((la1 - la2) / 2) ^ 2 + Cos(la1) * Cos(la2) * Sin((x1 * rad - x2 * rad) / 2) ^ 2
        z = Sqr(h)
        If z >= 1 Then
            PexAccDist = 2 * 6371.0088 * (2 * Atn(1))
        Else
            PexAccDist = 2 * 6371.0088 * Atn(z / Sqr(1 - z * z))
        End If
    Else
        PexAccDist = Sqr((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2))
    End If
End Function

' The travel times that the sheet's formulas give (straight lines).
Private Sub PexAccSheetTimes()
    Dim v As Variant, i As Long, j As Long
    v = Worksheets(ACC_SHEET).Range(Worksheets(ACC_SHEET).Cells(ACC_TIME_ROW, 2), _
        Worksheets(ACC_SHEET).Cells(ACC_TIME_ROW + ACC_A - 1, 1 + ACC_F)).Value
    ReDim gTime(1 To ACC_A, 1 To ACC_F)
    For i = 1 To ACC_A
        For j = 1 To ACC_F
            If IsEmpty(v(i, j)) Or VarType(v(i, j)) = vbString Then
                gTime(i, j) = ACC_INF
            Else
                gTime(i, j) = CDbl(v(i, j))
            End If
        Next j
    Next i
End Sub

' The travel times along the roads, as pex_travel_times(): each place joined
' to its nearest node (the first of equal ones) at the speed times the
' detour, and the shortest paths between those nodes, from the side with
' fewer of them (forward from the areas' nodes, else backward from the
' facilities').
Private Sub PexAccRoadTimes()
    Dim perKm As Double, i As Long, j As Long, k As Long, d As Double, best As Double
    Dim na() As Long, nb() As Long, legA() As Double, legB() As Double
    Dim ua() As Long, ub() As Long, nua As Long, nub As Long, posA() As Long, posB() As Long
    Dim road() As Double, dist() As Double, want() As Boolean, out() As Variant
    Dim lv As Variant, eFrom() As Long, eTo() As Long, eW() As Double
    perKm = CDbl(Worksheets(ACC_PLACES).Range(\"B6\").Value) / _
        CDbl(Worksheets(ACC_PLACES).Range(\"B5\").Value) * 60
    lv = Worksheets(ACC_PLACES).Range(\"A\" & ACC_LINK_ROW & \":C\" & _
        (ACC_LINK_ROW + ACC_L - 1)).Value
    ReDim eFrom(1 To ACC_L)
    ReDim eTo(1 To ACC_L)
    ReDim eW(1 To ACC_L)
    For k = 1 To ACC_L
        eFrom(k) = CLng(lv(k, 1))
        eTo(k) = CLng(lv(k, 2))
        eW(k) = CDbl(lv(k, 3))
    Next k
    ReDim na(1 To ACC_A)
    ReDim legA(1 To ACC_A)
    For i = 1 To ACC_A
        best = ACC_INF
        For j = 1 To ACC_N
            d = PexAccDist(aX(i), aY(i), nX(j), nY(j))
            If d < best Then
                best = d
                na(i) = j
            End If
        Next j
        legA(i) = best * perKm
    Next i
    ReDim nb(1 To ACC_F)
    ReDim legB(1 To ACC_F)
    For i = 1 To ACC_F
        best = ACC_INF
        For j = 1 To ACC_N
            d = PexAccDist(fX(i), fY(i), nX(j), nY(j))
            If d < best Then
                best = d
                nb(i) = j
            End If
        Next j
        legB(i) = best * perKm
    Next i
    ' The distinct nodes of each side, in their first order.
    ReDim ua(1 To ACC_A)
    ReDim posA(1 To ACC_N)
    For i = 1 To ACC_A
        If posA(na(i)) = 0 Then
            nua = nua + 1
            ua(nua) = na(i)
            posA(na(i)) = nua
        End If
    Next i
    ReDim ub(1 To ACC_F)
    ReDim posB(1 To ACC_N)
    For i = 1 To ACC_F
        If posB(nb(i)) = 0 Then
            nub = nub + 1
            ub(nub) = nb(i)
            posB(nb(i)) = nub
        End If
    Next i
    ReDim road(1 To nua, 1 To nub)
    ReDim dist(1 To ACC_N)
    ReDim want(1 To ACC_N)
    If nua <= nub Then
        For k = 1 To ACC_N
            want(k) = False
        Next k
        For k = 1 To nub
            want(ub(k)) = True
        Next k
        For i = 1 To nua
            PexAccDijkstra ua(i), True, want, nub, eFrom, eTo, eW, dist
            For k = 1 To nub
                road(i, k) = dist(ub(k))
            Next k
        Next i
    Else
        For k = 1 To ACC_N
            want(k) = False
        Next k
        For k = 1 To nua
            want(ua(k)) = True
        Next k
        For k = 1 To nub
            PexAccDijkstra ub(k), False, want, nua, eFrom, eTo, eW, dist
            For i = 1 To nua
                road(i, k) = dist(ua(i))
            Next i
        Next k
    End If
    ReDim gTime(1 To ACC_A, 1 To ACC_F)
    ReDim out(1 To ACC_A, 1 To ACC_F)
    For i = 1 To ACC_A
        For j = 1 To ACC_F
            d = road(posA(na(i)), posB(nb(j)))
            If d >= ACC_INF Then
                gTime(i, j) = ACC_INF
                out(i, j) = Empty
            Else
                gTime(i, j) = d + (legA(i) + legB(j))
                out(i, j) = gTime(i, j)
            End If
        Next j
    Next i
    With Worksheets(ACC_SHEET)
        .Range(.Cells(ACC_TIME_ROW, 2), .Cells(ACC_TIME_ROW + ACC_A - 1, 1 + ACC_F)).Value = out
    End With
End Sub

' The shortest minutes from node `src` (forward along the links, or backward
' against them), stopping once the `nWant` nodes of `want` are reached, as
' PExEasy's .pex_sp_dijkstra(): the open node of the least minutes (the
' first of equal ones) is settled next.
Private Sub PexAccDijkstra(ByVal src As Long, ByVal fwd As Boolean, want() As Boolean, _
        ByVal nWant As Long, eFrom() As Long, eTo() As Long, eW() As Double, dist() As Double)
    Dim openV() As Double, u As Long, j As Long, k As Long, best As Double, w As Double
    Dim leftN As Long, a As Long, b As Long
    ReDim openV(1 To ACC_N)
    For j = 1 To ACC_N
        dist(j) = ACC_INF
        openV(j) = ACC_INF
    Next j
    dist(src) = 0
    openV(src) = 0
    leftN = nWant
    Do
        u = 0
        best = ACC_INF
        For j = 1 To ACC_N
            If openV(j) < best Then
                best = openV(j)
                u = j
            End If
        Next j
        If u = 0 Then Exit Do
        openV(u) = ACC_INF
        If want(u) Then
            leftN = leftN - 1
            If leftN = 0 Then Exit Do
        End If
        For k = 1 To ACC_L
            If fwd Then
                a = eFrom(k)
                b = eTo(k)
            Else
                a = eTo(k)
                b = eFrom(k)
            End If
            If a = u Then
                w = dist(u) + eW(k)
                If w < dist(b) Then
                    dist(b) = w
                    openV(b) = w
                End If
            End If
        Next k
    Loop
End Sub

' The people sent within the capacities, as pex_assign_facilities(): the
' transportation problem by successive shortest augmenting paths, each found
' by Bellman-Ford rounds over the areas and facilities; flows of at most a
' billionth of the people are left out.
Private Sub PexAccTransport()
    Dim dem() As Double, capv() As Double, da() As Double, df() As Double
    Dim pa() As Long, pf() As Long, pathA() As Long, pathF() As Long
    Dim i As Long, j As Long, k As Long, rd As Long, nPath As Long, startA As Long, endF As Long
    Dim tol As Double, total As Double, sumCap As Double, c As Double, best As Double
    Dim bestI As Long, amount As Double, changed As Boolean, anySrc As Boolean, anyCap As Boolean
    Dim out() As Variant
    ReDim gFlow(1 To ACC_A, 1 To ACC_F)
    ReDim dem(1 To ACC_A)
    ReDim capv(1 To ACC_F)
    ReDim da(1 To ACC_A)
    ReDim df(1 To ACC_F)
    ReDim pa(1 To ACC_A)
    ReDim pf(1 To ACC_F)
    ReDim pathA(1 To ACC_A + ACC_F + 1)
    ReDim pathF(1 To ACC_A + ACC_F + 1)
    For i = 1 To ACC_A
        dem(i) = aPeople(i)
        total = total + aPeople(i)
    Next i
    For j = 1 To ACC_F
        capv(j) = fCap(j)
        sumCap = sumCap + fCap(j)
    Next j
    tol = 1
    If total > tol Then tol = total
    If sumCap > tol Then tol = sumCap
    tol = 1E-12 * tol
    Do
        anySrc = False
        For i = 1 To ACC_A
            If dem(i) > tol Then anySrc = True
        Next i
        anyCap = False
        For j = 1 To ACC_F
            If capv(j) > tol Then anyCap = True
        Next j
        If Not anySrc Or Not anyCap Then Exit Do
        For i = 1 To ACC_A
            If dem(i) > tol Then da(i) = 0 Else da(i) = ACC_INF
            pa(i) = 0
        Next i
        For j = 1 To ACC_F
            df(j) = ACC_INF
            pf(j) = 0
        Next j
        For rd = 1 To ACC_A + ACC_F + 1
            changed = False
            ' Areas to facilities.
            For j = 1 To ACC_F
                best = ACC_INF
                bestI = 0
                For i = 1 To ACC_A
                    If da(i) < ACC_INF And gTime(i, j) < ACC_INF Then
                        c = da(i) + gTime(i, j)
                        If c < best Then
                            best = c
                            bestI = i
                        End If
                    End If
                Next i
                If bestI > 0 Then
                    If best < df(j) - 1E-12 Then
                        df(j) = best
                        pf(j) = bestI
                        changed = True
                    End If
                End If
            Next j
            ' Facilities back to areas, where flow goes.
            For i = 1 To ACC_A
                best = ACC_INF
                bestI = 0
                For j = 1 To ACC_F
                    If gFlow(i, j) > tol And df(j) < ACC_INF And gTime(i, j) < ACC_INF Then
                        c = df(j) - gTime(i, j)
                        If c < best Then
                            best = c
                            bestI = j
                        End If
                    End If
                Next j
                If bestI > 0 Then
                    If best < da(i) - 1E-12 Then
                        da(i) = best
                        pa(i) = bestI
                        changed = True
                    End If
                End If
            Next i
            If Not changed Then Exit For
        Next rd
        endF = 0
        best = ACC_INF
        For j = 1 To ACC_F
            If capv(j) > tol And df(j) < ACC_INF Then
                If df(j) < best Then
                    best = df(j)
                    endF = j
                End If
            End If
        Next j
        If endF = 0 Then Exit Do
        ' The path back from endF to an area with people left.
        nPath = 0
        j = endF
        Do
            i = pf(j)
            nPath = nPath + 1
            If nPath > ACC_A + ACC_F Then
                Err.Raise 1001, \"PExEasy\", \"the augmenting path does not end\"
            End If
            pathF(nPath) = j
            pathA(nPath) = i
            If pa(i) = 0 Then Exit Do
            j = pa(i)
        Loop
        startA = pathA(nPath)
        amount = dem(startA)
        If capv(endF) < amount Then amount = capv(endF)
        For k = 2 To nPath
            If gFlow(pathA(k - 1), pathF(k)) < amount Then amount = gFlow(pathA(k - 1), pathF(k))
        Next k
        For k = 1 To nPath
            gFlow(pathA(k), pathF(k)) = gFlow(pathA(k), pathF(k)) + amount
        Next k
        For k = 2 To nPath
            gFlow(pathA(k - 1), pathF(k)) = gFlow(pathA(k - 1), pathF(k)) - amount
        Next k
        dem(startA) = dem(startA) - amount
        capv(endF) = capv(endF) - amount
    Loop
    ReDim out(1 To ACC_A, 1 To ACC_F)
    c = 1
    If total > c Then c = total
    For i = 1 To ACC_A
        For j = 1 To ACC_F
            If gFlow(i, j) > 1E-09 * c Then out(i, j) = gFlow(i, j) Else out(i, j) = 0
        Next j
    Next i
    With Worksheets(ACC_SHEET)
        .Range(.Cells(ACC_FLOW_ROW, 2), .Cells(ACC_FLOW_ROW + ACC_A - 1, 1 + ACC_F)).Value = out
    End With
End Sub
"
