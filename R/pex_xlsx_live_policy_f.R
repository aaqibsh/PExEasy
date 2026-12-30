# Policies learned by simulation and policies by what is seen, computed again
# in the workbook (D384, stages 10b and 10c): the macros PEX_RunRL and
# PEX_RunPOMDP (module PExEasyPolicy) follow pex_rl() and pex_pomdp() step for
# step, with R's random numbers: the Mersenne-Twister seeded as set.seed()
# seeds it, and sample.int() and runif() drawn from it as R draws them.

# R's random numbers in Basic: the Mersenne-Twister as R's RNG.c steps it (its
# 32-bit words held in Longs, shifted by division), unif_rand()'s guard against
# 0 and 1, R_unif_index() (sample.kind "Rejection"), and sample.int() with
# probabilities (revsort() and ProbSampleReplace(), or Walker's alias method
# for more than 200 likely values).
.pex_vba_policy_rng <- r"---(
Private Const MT_A As Long = -1727483681
Private Const MT_B As Long = -1658038656
Private Const MT_C As Long = -272236544
Private gMt(0 To 623) As Long
Private gMti As Long

' set.seed(seed): the seed scrambled 50 times by 69069 s + 1 (mod 2^32), then
' each word of the state in turn, the first (mti) set to 624.
Private Sub PexSetSeed(ByVal seed As Double)
    Dim s As Double, j As Long
    s = seed
    If s < 0 Then s = s + 4294967296#
    For j = 1 To 51
        s = PexLcg(s)
    Next j
    For j = 0 To 623
        s = PexLcg(s)
        If s >= 2147483648# Then gMt(j) = CLng(s - 4294967296#) Else gMt(j) = CLng(s)
    Next j
    gMti = 624
End Sub

Private Function PexLcg(ByVal s As Double) As Double
    s = 69069# * s + 1#
    PexLcg = s - Int(s / 4294967296#) * 4294967296#
End Function

' A word shifted right by k places, its top bit 0: d = 2^k, hb = 2^(31 - k).
Private Function PexShr(ByVal y As Long, ByVal d As Long, ByVal hb As Long) As Long
    If y >= 0 Then
        PexShr = y \ d
    Else
        PexShr = ((y And 2147483647) \ d) Or hb
    End If
End Function

' A word shifted left by k places within 32 bits: lo = 2^(31 - k) - 1, m = 2^k.
Private Function PexShl(ByVal y As Long, ByVal lo As Long, ByVal m As Long) As Long
    Dim r As Long
    r = (y And lo) * m
    If (y And (lo + 1)) <> 0 Then r = r Or (-2147483647 - 1)
    PexShl = r
End Function

' MT_genrand(): the next word of the Mersenne-Twister, over 2^32.
Private Function PexMtNext() As Double
    Dim kk As Long, y As Long, top As Long
    top = -2147483647 - 1
    If gMti >= 624 Then
        For kk = 0 To 622
            y = (gMt(kk) And top) Or (gMt(kk + 1) And 2147483647)
            If kk < 227 Then
                gMt(kk) = gMt(kk + 397) Xor PexShr(y, 2, 1073741824)
            Else
                gMt(kk) = gMt(kk - 227) Xor PexShr(y, 2, 1073741824)
            End If
            If (y And 1) <> 0 Then gMt(kk) = gMt(kk) Xor MT_A
        Next kk
        y = (gMt(623) And top) Or (gMt(0) And 2147483647)
        gMt(623) = gMt(396) Xor PexShr(y, 2, 1073741824)
        If (y And 1) <> 0 Then gMt(623) = gMt(623) Xor MT_A
        gMti = 0
    End If
    y = gMt(gMti)
    gMti = gMti + 1
    y = y Xor PexShr(y, 2048, 1048576)
    y = y Xor (PexShl(y, 16777215, 128) And MT_B)
    y = y Xor (PexShl(y, 65535, 32768) And MT_C)
    y = y Xor PexShr(y, 262144, 8192)
    If y < 0 Then
        PexMtNext = (CDbl(y) + 4294967296#) / 4294967296#
    Else
        PexMtNext = CDbl(y) / 4294967296#
    End If
End Function

' unif_rand(): never 0 or 1.
Private Function PexUnif() As Double
    Dim u As Double
    u = PexMtNext()
    If u <= 0 Then u = 0.5 * 2.328306437080797E-10
    If 1 - u <= 0 Then u = 1 - 0.5 * 2.328306437080797E-10
    PexUnif = u
End Function

' R_unif_index(): a whole number below dn, by rejection from the next power of
' two, its bits 16 at a time.
Private Function PexIndex(ByVal dn As Double) As Double
    Dim bits As Long, n As Long, v As Double, pw As Double
    If dn <= 0 Then
        PexIndex = 0
        Exit Function
    End If
    bits = 0
    Do While 2 ^ bits < dn
        bits = bits + 1
    Loop
    pw = 2 ^ bits
    Do
        v = 0
        For n = 0 To bits Step 16
            v = 65536 * v + Int(PexUnif() * 65536)
        Next n
        v = v - Int(v / pw) * pw
    Loop While dn <= v
    PexIndex = v
End Function

' sample.int(nn, cnt, replace = TRUE, prob = p(1 To nn)) into out(1 To cnt),
' as R draws it.
Private Sub PexSampleProb(p() As Double, ByVal nn As Long, ByVal cnt As Long, out() As Long)
    Dim q() As Double, perm() As Long, i As Long, j As Long, k As Long, nc As Long
    Dim tot As Double, u As Double
    ReDim q(1 To nn)
    ReDim perm(1 To nn)
    tot = 0
    For i = 1 To nn
        If p(i) > 0 Then tot = tot + p(i)
    Next i
    nc = 0
    For i = 1 To nn
        q(i) = p(i) / tot
        perm(i) = i
        If nn * q(i) > 0.1 Then nc = nc + 1
    Next i
    If nc > 200 Then
        PexWalker q, nn, cnt, out
        Exit Sub
    End If
    PexRevSort q, perm, nn
    For i = 2 To nn
        q(i) = q(i) + q(i - 1)
    Next i
    For k = 1 To cnt
        u = PexUnif()
        For j = 1 To nn - 1
            If u <= q(j) Then Exit For
        Next j
        out(k) = perm(j)
    Next k
End Sub

' R's walker_ProbSampleReplace(): Walker's alias method (Ripley 1987,
' algorithm 3.13B), indexes counted from 0 as in R's C code (R 3.6.0 and
' later).
Private Sub PexWalker(p() As Double, ByVal nn As Long, ByVal cnt As Long, out() As Long)
    Dim q() As Double, hl() As Long, a() As Long, h As Long, l As Long
    Dim i As Long, j As Long, k As Long, u As Double
    ReDim q(0 To nn - 1)
    ReDim hl(0 To nn - 1)
    ReDim a(0 To nn - 1)
    h = -1
    l = nn
    For i = 0 To nn - 1
        q(i) = p(i + 1) * nn
        If q(i) < 1 Then
            h = h + 1
            hl(h) = i
        Else
            l = l - 1
            hl(l) = i
        End If
    Next i
    If h >= 0 And l < nn Then
        For k = 0 To nn - 2
            i = hl(k)
            j = hl(l)
            a(i) = j
            q(j) = q(j) + (q(i) - 1)
            If q(j) < 1 Then l = l + 1
            If l >= nn Then Exit For
        Next k
    End If
    For i = 0 To nn - 1
        q(i) = q(i) + i
    Next i
    ' Each draw's place: a whole number by R_unif_index(), then a uniform (R's
    ' sample.kind "Rejection").
    For k = 1 To cnt
        j = CLng(PexIndex(nn))
        u = j + PexUnif()
        If u < q(j) Then out(k) = j + 1 Else out(k) = a(j) + 1
    Next k
End Sub

' R's revsort(): a() into decreasing order by heapsort, ib() alongside.
Private Sub PexRevSort(a() As Double, ib() As Long, ByVal n As Long)
    Dim l As Long, j As Long, ir As Long, i As Long, ii As Long, ra As Double
    If n <= 1 Then Exit Sub
    l = n \ 2 + 1
    ir = n
    Do
        If l > 1 Then
            l = l - 1
            ra = a(l)
            ii = ib(l)
        Else
            ra = a(ir)
            ii = ib(ir)
            a(ir) = a(1)
            ib(ir) = ib(1)
            ir = ir - 1
            If ir = 1 Then
                a(1) = ra
                ib(1) = ii
                Exit Sub
            End If
        End If
        i = l
        j = l * 2
        Do While j <= ir
            If j < ir Then
                If a(j) > a(j + 1) Then j = j + 1
            End If
            If ra > a(j) Then
                a(i) = a(j)
                ib(i) = ib(j)
                i = j
                j = j + i
            Else
                j = ir + 1
            End If
        Loop
        a(i) = ra
        ib(i) = ii
    Loop
End Sub
)---"

# Live RL (stage 10b), for `x`, a result of pex_rl() on this model: Live MDP
# with the best policy and the learned policy's run, and a sheet with what the
# macro PEX_RunRL reads (the settings, and each strategy's cost, QALYs and
# transitions per cycle from Live MDP and the strategies' sheets) and writes
# (the learned strategy in each state and cycle, the people who met each
# choice, the learning curve), with the values, the regret and the agreement
# as formulas. Gives the module's code.
.pex_xl_rl <- function(model, prep, wb, base, x) {
  fn <- "pex_write_xlsx"
  if (!all(c("seed", "choice") %in% names(x))) {
    stop(fn, "(live = TRUE): this result of pex_rl() was made by an older PExEasy; compute ",
         "it again for its live workbook.", call. = FALSE)
  }
  st <- .pex_mdp_setup(model, x$wtp, x$strategies, x$default, x$start, fn)
  S <- prep$S
  N <- prep$N_base %||% prep$N
  K <- length(st$strategies)
  states <- prep$states
  living <- !prep$dead
  L <- sum(living)
  d_idx <- match(st$default, st$strategies)
  n_batches <- nrow(x$curve)
  if (!identical(dim(x$choice), c(S, N)) || n_batches > 100000L) {
    stop(fn, "(live = TRUE): this result of pex_rl() does not fit the model's states and ",
         "cycles, or has more than 100,000 batches to write.", call. = FALSE)
  }
  col <- .pex_xlsx_columns
  num <- .pex_xl_style[["value"]]
  money <- .pex_xl_style[["money"]]
  hd <- .pex_xl_style[["header"]]
  bold <- .pex_xl_style[["bold"]]
  sh <- .pex_xl_new(wb, "Live RL", paste(
    "Live: the policy learned by simulation, which the macro PEX_RunRL learns again as",
    "pex_rl() does, and its value."))
  # Where everything goes: the settings, the macro's inputs and its outputs.
  r_set <- 6L
  r_cq <- r_set + 11L
  r_start <- r_cq + K * N + 2L
  r_tr <- r_start + K + 2L
  r_m0 <- r_tr + K * N + 1L
  r_map <- r_m0 + 3L
  r_name <- r_map + S + 2L
  r_visit <- r_name + L + 2L
  r_val <- r_visit + L + 2L
  r_agree <- r_val + K + 6L
  r_occ <- r_agree + L + 2L
  r_curve <- r_occ + L + 3L
  map_cell <- \(t, s) paste0("$", col(1L + t), "$", r_map + s)
  ref <- \(cell) paste0("'", sh$name, "'!", cell)
  mdp <- .pex_xl_mdp(model, prep, wb, base, x, extra = list(
    label = "Learned policy", choose = \(t, s) ref(map_cell(t, s)), choice = x$choice))
  # Live RL after Live MDP among the sheets.
  rest <- setdiff(names(wb$sheets), sh$name)
  wb$sheets <- wb$sheets[c(rest, sh$name)]
  wb$about <- wb$about[c(setdiff(names(wb$about), sh$name), sh$name)]

  .pex_xl_heading(sh, "Live RL: the policy learned by simulation", c(
    paste("The macro PEX_RunRL simulates people through the cycles in batches, as pex_rl()",
          "does with R's random numbers, and learns each strategy's value in each state and",
          "cycle from what happened to them; the values below follow its policy."),
    paste("Change an input or a setting, then run the macro (Developer, Macros, PEX_RunRL)",
          "to learn the policy again.")))
  .pex_xl_put(sh, 4L, 1L, txt = "Status", style = bold)
  .pex_xl_put(sh, 4L, 2L, txt = paste(
    "Written by PExEasy with pex_rl()'s policy; run the macro PEX_RunRL to learn it again."))
  .pex_xl_put(sh, r_set, 1L, txt = "Settings", style = bold)
  labels <- c("Seed", "People simulated (episodes)", "People between updates (batch)",
              "Chance of choosing at random, first batch",
              "Chance of choosing at random, last batch", "Willingness to pay",
              "Default strategy (number)")
  .pex_xl_put(sh, r_set + seq_along(labels), 1L, txt = labels)
  inp <- .pex_xl_style[["input"]]
  .pex_xl_put(sh, r_set + 1L, 2L, num = if (is.null(x$seed)) NA_real_ else x$seed, style = inp)
  if (is.null(x$seed)) {
    .pex_xl_put(sh, r_set + 1L, 3L, txt = paste(
      "PExEasy learned this policy without a seed: give one, and the macro learns a policy",
      "of its own."), style = .pex_xl_style[["note"]])
  }
  .pex_xl_put(sh, r_set + 2:5, 2L, num = c(x$episodes, x$batch, x$explore), style = inp)
  .pex_xl_put(sh, r_set + 6L, 2L, num = st$wtp, formula = mdp$wtp, style = money)
  .pex_xl_put(sh, r_set + 7L, 2L, num = d_idx)
  .pex_xl_put(sh, r_set + 7L, 3L, txt = st$default)
  .pex_xl_put(sh, r_set + 8L, 1L, txt = "Strategies")
  .pex_xl_put(sh, r_set + 8L, 1L + seq_len(K), txt = st$strategies)
  names_rng <- paste0("$B$", r_set + 8L, ":$", col(1L + K), "$", r_set + 8L)

  .pex_xl_policy_inputs(sh, st, mdp, N, r_cq, r_start, r_tr, r_m0)

  # The macro's outputs: the learned strategy (its number) in every state and
  # cycle, the strategies' names and the people who met each choice in the
  # living states.
  cyc <- paste("Cycle", seq_len(N))
  .pex_xl_put(sh, r_map - 1L, 1L, style = bold,
              txt = "The learned policy: the strategy's number in each state and cycle")
  .pex_xl_put(sh, r_map, c(1L, 1L + seq_len(N)), txt = c("State", cyc), style = hd)
  .pex_xl_put(sh, r_map + seq_len(S), 1L, txt = states)
  for (t in seq_len(N)) .pex_xl_put(sh, r_map + seq_len(S), 1L + t, num = x$choice[, t])
  .pex_xl_put(sh, r_name - 1L, 1L, txt = "The learned policy", style = bold)
  .pex_xl_put(sh, r_name, c(1L, 1L + seq_len(N)), txt = c("State", cyc), style = hd)
  liv <- which(living)
  .pex_xl_put(sh, r_name + seq_len(L), 1L, txt = states[liv])
  people <- matrix(x$policy$people, L, N)
  for (t in seq_len(N)) {
    .pex_xl_put(sh, r_name + seq_len(L), 1L + t, txt = st$strategies[x$choice[liv, t]],
                formula = paste0("INDEX(", names_rng, ",", map_cell(t, liv), ")"),
                style = .pex_xl_style[["result"]])
    .pex_xl_put(sh, r_visit + seq_len(L), 1L + t, num = people[, t])
  }
  .pex_xl_put(sh, r_visit - 1L, 1L, txt = "People who met each choice", style = bold)
  .pex_xl_put(sh, r_visit, c(1L, 1L + seq_len(N)), txt = c("State", cyc), style = hd)
  .pex_xl_put(sh, r_visit + seq_len(L), 1L, txt = states[liv])

  # The values (Live MDP's runs), the regret and the agreement.
  .pex_xl_put(sh, r_val, 1:4, txt = c("Option", "Cost", "QALYs", "Net benefit"), style = hd)
  opts <- c("Learned policy", "Best policy", st$strategies)
  at <- c(K + 2L, 1L, 1L + seq_len(K))
  for (i in seq_along(opts)) {
    r <- r_val + i
    .pex_xl_put(sh, r, 1L, txt = opts[i])
    .pex_xl_put(sh, r, 2:4, num = unlist(x$values[i, c("cost", "qaly", "nmb")]),
                formula = c(mdp$value(at[i], "B"), mdp$value(at[i], "C"), mdp$value(at[i], "D")),
                style = c(.pex_xl_style[["result_money"]], .pex_xl_style[["result_value"]],
                          .pex_xl_style[["result_money"]]))
  }
  r_reg <- r_val + K + 3L
  .pex_xl_put(sh, r_reg, 1L, txt = "Regret: net benefit per person short of the best policy")
  .pex_xl_put(sh, r_reg, 2L, num = x$regret, formula = paste0("D", r_val + 2L, "-D", r_val + 1L),
              style = .pex_xl_style[["result_money"]])
  .pex_xl_put(sh, r_reg + 1L, 1L, txt = paste(
    "Agreement: share of the choices people meet under the best policy where the learned",
    "strategy is as good as the best one"))
  .pex_xl_put(sh, r_reg + 1L, 2L, num = x$agreement, style = .pex_xl_style[["result_value"]],
              formula = paste0("IF(SUM(", col(2L), r_occ + 1L, ":", col(1L + N), r_occ + L,
                               ")>0,SUMPRODUCT(", col(2L), r_agree + 1L, ":", col(1L + N),
                               r_agree + L, ",", col(2L), r_occ + 1L, ":", col(1L + N), r_occ + L,
                               ")/SUM(", col(2L), r_occ + 1L, ":", col(1L + N), r_occ + L, "),1)"))
  .pex_xl_put(sh, r_agree, c(1L, 1L + seq_len(N)), style = hd,
              txt = c("As good as the best (1)", cyc))
  .pex_xl_put(sh, r_occ, c(1L, 1L + seq_len(N)), style = hd,
              txt = c("Best policy's shares", cyc))
  sol <- .pex_mdp_solve(st$rw, st$wtp, rep(TRUE, S), d_idx)
  best <- .pex_mdp_evaluate(st$rw, st$m0, sol$choice, states)
  for (i in seq_len(L)) {
    s <- liv[i]
    .pex_xl_put(sh, r_agree + i, 1L, txt = states[s])
    .pex_xl_put(sh, r_occ + i, 1L, txt = states[s])
    for (t in seq_len(N)) {
      rng <- paste0(mdp$q(t, s, 1L), ":", sub(".*!", "", mdp$q(t, s, K)))
      qt <- sol$q[t, s, ]
      good <- qt[x$choice[s, t]] >= max(qt) - 1e-9 * max(1, abs(max(qt)))
      .pex_xl_put(sh, r_agree + i, 1L + t, num = as.numeric(good), formula = paste0(
        "IF(INDEX(", rng, ",", map_cell(t, s), ")>=MAX(", rng, ")-1E-9*MAX(1,ABS(MAX(", rng,
        "))),1,0)"))
      .pex_xl_put(sh, r_occ + i, 1L + t, num = best$trace[t, s], formula = mdp$shares(t, s),
                  style = .pex_xl_style[["prob"]])
    }
  }

  # The learning curve, last as it grows with the batches.
  .pex_xl_put(sh, r_curve - 1L, 1L, txt = "The learning curve", style = bold)
  .pex_xl_put(sh, r_curve - 1L, 4L, num = n_batches)
  .pex_xl_put(sh, r_curve - 1L, 5L, txt = "rows written", style = .pex_xl_style[["note"]])
  .pex_xl_put(sh, r_curve, 1:3, txt = c("Batch", "People so far", "Net benefit per person"),
              style = hd)
  .pex_xl_put(sh, r_curve + seq_len(n_batches), 1L, num = seq_len(n_batches))
  .pex_xl_put(sh, r_curve + seq_len(n_batches), 2L, num = x$curve$episodes)
  .pex_xl_put(sh, r_curve + seq_len(n_batches), 3L, num = x$curve$nmb, style = money)
  sh$widths <- c(30, rep(13, max(N, 2L * S, S * S, 4L) + 1L))

  crit <- if (S >= 2L) stats::qchisq(0.95, seq_len(S - 1L))
  head <- c(
    "Option Explicit", "",
    "' A policy learned by simulation, learned again as pex_rl() learns it (D384, stage 10b).",
    paste0("Private Const PL_S As Long = ", S),
    paste0("Private Const PL_N As Long = ", N),
    paste0("Private Const PL_A As Long = ", K),
    paste0("Private Const PL_DEFAULT As Long = ", d_idx),
    paste0("Private Const PL_LIVING As String = ", .pex_vb_str(paste(as.integer(living),
                                                                     collapse = ""))),
    paste0("Private Const PL_SHEET As String = ", .pex_vb_str(sh$name)),
    paste0("Private Const PL_SET_ROW As Long = ", r_set),
    paste0("Private Const PL_WTP_ROW As Long = ", r_set + 6L),
    paste0("Private Const PL_CQ_ROW As Long = ", r_cq + 1L),
    paste0("Private Const PL_START_ROW As Long = ", r_start),
    paste0("Private Const PL_TR_ROW As Long = ", r_tr + 1L),
    paste0("Private Const PL_M0_ROW As Long = ", r_m0),
    paste0("Private Const RL_MAP_ROW As Long = ", r_map + 1L),
    paste0("Private Const RL_VISIT_ROW As Long = ", r_visit + 1L),
    paste0("Private Const RL_CURVE_ROW As Long = ", r_curve + 1L), "",
    "' qchisq(0.95, df): a strategy's next states like the default's at p above 0.05.",
    "Private Function PexChiCrit(ByVal df As Long) As Double",
    "    Select Case df",
    if (length(crit)) paste0("        Case ", seq_along(crit), ": PexChiCrit = ",
                             sprintf("%.17g", crit)),
    "    End Select",
    "End Function")
  c(head, strsplit(.pex_vba_policy_rng, "\n")[[1L]][-1L],
    strsplit(.pex_vba_policy_read, "\n")[[1L]][-1L], strsplit(.pex_vba_rl_code, "\n")[[1L]][-1L])
}

# The tables both policy macros read (stages 10b and 10c), from Live MDP and
# the strategies' sheets: each strategy's cost and QALYs per cycle and state
# (rows from r_cq + 1), its values at the start (rows from r_start), its
# transitions per cycle (rows from r_tr + 1) and the starting shares (row r_m0).
.pex_xl_policy_inputs <- function(sh, st, mdp, N, r_cq, r_start, r_tr, r_m0) {
  S <- length(st$m0)
  K <- length(st$strategies)
  states <- st$prep$states
  num <- .pex_xl_style[["value"]]
  money <- .pex_xl_style[["money"]]
  hd <- .pex_xl_style[["header"]]
  bold <- .pex_xl_style[["bold"]]
  .pex_xl_put(sh, r_cq - 1L, 1L, style = bold, txt = paste(
    "Cost and QALYs in a cycle per person starting it in each state (from Live MDP)"))
  .pex_xl_put(sh, r_cq, 1:2, txt = c("Strategy", "Cycle"), style = hd)
  .pex_xl_put(sh, r_cq, 2L + seq_len(2L * S), style = hd,
              txt = c(paste("Cost:", states), paste("QALYs:", states)))
  for (k in seq_len(K)) {
    rows <- r_cq + (k - 1L) * N + seq_len(N)
    .pex_xl_put(sh, rows, 1L, txt = st$strategies[k])
    .pex_xl_put(sh, rows, 2L, num = seq_len(N))
    for (s in seq_len(S)) {
      .pex_xl_put(sh, rows, 2L + s, num = st$rw[[k]]$cost[seq_len(N), s], style = money,
                  formula = vapply(seq_len(N), \(t) mdp$cost(k, t, s), ""))
      .pex_xl_put(sh, rows, 2L + S + s, num = st$rw[[k]]$qaly[seq_len(N), s], style = num,
                  formula = vapply(seq_len(N), \(t) mdp$qaly(k, t, s), ""))
    }
  }
  .pex_xl_put(sh, r_start - 1L, 1L, style = bold,
              txt = "Values at the start per person in each state (from Live MDP)")
  for (k in seq_len(K)) {
    r <- r_start + k - 1L
    .pex_xl_put(sh, r, 1L, txt = st$strategies[k])
    .pex_xl_put(sh, r, 2L + seq_len(S), num = st$rw[[k]]$start_cost, style = money,
                formula = vapply(seq_len(S), \(s) mdp$start_cost(k, s), ""))
    .pex_xl_put(sh, r, 2L + S + seq_len(S), num = st$rw[[k]]$start_qaly, style = num,
                formula = vapply(seq_len(S), \(s) mdp$start_qaly(k, s), ""))
  }
  .pex_xl_put(sh, r_tr - 1L, 1L, style = bold,
              txt = "Transitions in each cycle, from each state (row) to each state (column)")
  .pex_xl_put(sh, r_tr, 1:2, txt = c("Strategy", "Cycle"), style = hd)
  .pex_xl_put(sh, r_tr, 2L + seq_len(S * S), style = hd,
              txt = paste(rep(states, each = S), "to", rep(states, S)))
  for (k in seq_len(K)) {
    rows <- r_tr + (k - 1L) * N + seq_len(N)
    .pex_xl_put(sh, rows, 1L, txt = st$strategies[k])
    .pex_xl_put(sh, rows, 2L, num = seq_len(N))
    for (s in seq_len(S)) for (j in seq_len(S)) {
      f <- vapply(seq_len(N), \(t) mdp$P(k, t, s, j) %||% NA_character_, "")
      .pex_xl_put(sh, rows, 2L + (s - 1L) * S + j, num = st$rw[[k]]$P[s, j, seq_len(N)],
                  formula = f, style = .pex_xl_style[["prob"]])
    }
  }
  .pex_xl_put(sh, r_m0, 1L, txt = "Starting shares")
  .pex_xl_put(sh, r_m0, 2L + seq_len(S), num = st$m0, formula = mdp$m0,
              style = .pex_xl_style[["prob"]])
  invisible(NULL)
}

# The macro PEX_RunRL: pex_rl() step for step. Each batch simulates its people
# through the cycles (their starting states by sample.int() with the starting
# shares, then in each cycle a uniform each for exploring, the explorers'
# strategies by sample.int(), and each person's next state from a uniform,
# strategy by strategy in the order the strategies first appear); after it,
# the values of each strategy in each state and cycle are worked out backward
# over all the counts (with the chi-squared test that makes a strategy the
# same choice as the default), and the greedy policy's value goes on the
# learning curve.
.pex_vba_rl_code <- r"---(
Private rlCnt() As Double, rlTr() As Double, rlQ() As Double, rlSame() As Boolean

Public Sub PEX_RunRL()
    Dim t0 As Double, seed As Double, episodes As Double, batch As Double
    Dim ex1 As Double, ex2 As Double, nb As Long, b As Long, done As Double, n As Long
    Dim eps As Double, behave() As Long, pol() As Long, curve() As Variant, old As Long
    Dim t As Long, s As Long, k As Long, out() As Variant, visits() As Variant
    On Error GoTo Failed
    t0 = Timer
    With Worksheets(PL_SHEET)
        seed = PexRlWhole(.Cells(PL_SET_ROW + 1, 2).Value, "The seed", -2147483647#, 2147483647#)
        episodes = PexRlWhole(.Cells(PL_SET_ROW + 2, 2).Value, "The people simulated", 1, 100000000#)
        batch = PexRlWhole(.Cells(PL_SET_ROW + 3, 2).Value, "The people between updates", 1, episodes)
        ex1 = PexRlChance(.Cells(PL_SET_ROW + 4, 2).Value, "first batch")
        ex2 = PexRlChance(.Cells(PL_SET_ROW + 5, 2).Value, "last batch")
    End With
    nb = CLng(-Int(-episodes / batch))
    If nb > 100000 Then Err.Raise 1001, "PExEasy", "more than 100,000 batches: make the batch larger"
    PexPlRead
    ReDim rlCnt(1 To PL_N, 1 To PL_S, 1 To PL_A)
    ReDim rlTr(1 To PL_N, 1 To PL_S, 1 To PL_A, 1 To PL_S)
    ReDim rlQ(1 To PL_N, 1 To PL_S, 1 To PL_A)
    ReDim rlSame(1 To PL_N, 1 To PL_S, 1 To PL_A)
    ReDim behave(1 To PL_N, 1 To PL_S)
    ReDim curve(1 To nb, 1 To 3)
    PexSetSeed seed
    done = 0
    For b = 1 To nb
        If nb > 1 Then
            eps = ex1 + (ex2 - ex1) * (b - 1) / (nb - 1)
        Else
            eps = ex1 + (ex2 - ex1) * (b - 1)
        End If
        If b = 1 Then
            For t = 1 To PL_N
                For s = 1 To PL_S
                    behave(t, s) = PL_DEFAULT
                Next s
            Next t
        Else
            PexRlGreedy behave, True
        End If
        If episodes - done < batch Then n = CLng(episodes - done) Else n = CLng(batch)
        PexRlSimulate n, behave, eps
        done = done + n
        PexRlSolve
        PexRlGreedy pol, False
        curve(b, 1) = b
        curve(b, 2) = done
        curve(b, 3) = PexRlValue(pol)
    Next b
    ReDim out(1 To PL_S, 1 To PL_N)
    For s = 1 To PL_S
        For t = 1 To PL_N
            out(s, t) = pol(t, s)
        Next t
    Next s
    k = 0
    For s = 1 To PL_S
        If Mid(PL_LIVING, s, 1) = "1" Then k = k + 1
    Next s
    ReDim visits(1 To k, 1 To PL_N)
    k = 0
    For s = 1 To PL_S
        If Mid(PL_LIVING, s, 1) = "1" Then
            k = k + 1
            For t = 1 To PL_N
                visits(k, t) = PexRlVisits(t, s)
            Next t
        End If
    Next s
    With Worksheets(PL_SHEET)
        .Range(.Cells(RL_MAP_ROW, 2), .Cells(RL_MAP_ROW + PL_S - 1, 1 + PL_N)).Value = out
        .Range(.Cells(RL_VISIT_ROW, 2), .Cells(RL_VISIT_ROW + k - 1, 1 + PL_N)).Value = visits
        old = CLng(.Cells(RL_CURVE_ROW - 2, 4).Value)
        If old > 0 Then
            .Range(.Cells(RL_CURVE_ROW, 1), .Cells(RL_CURVE_ROW + old - 1, 3)).ClearContents
        End If
        .Range(.Cells(RL_CURVE_ROW, 1), .Cells(RL_CURVE_ROW + nb - 1, 3)).Value = curve
        .Cells(RL_CURVE_ROW - 2, 4).Value = nb
        .Cells(4, 2).Value = "Run by the macro on " & CStr(Now) & " in " & _
            Format(Timer - t0, "0") & " seconds: seed " & CStr(seed) & ", " & CStr(episodes) & _
            " people in " & CStr(nb) & " batches."
    End With
    Exit Sub
Failed:
    Worksheets(PL_SHEET).Cells(4, 2).Value = "The macro stopped: " & Err.Description
End Sub

Private Function PexRlWhole(ByVal v As Variant, ByVal what As String, ByVal lo As Double, _
        ByVal hi As Double) As Double
    Dim x As Double
    If Not IsNumeric(v) Or IsEmpty(v) Then Err.Raise 1001, "PExEasy", what & " must be a number"
    x = CDbl(v)
    If x <> Int(x) Or x < lo Or x > hi Then
        Err.Raise 1001, "PExEasy", what & " must be a whole number from " & CStr(lo) & _
            " to " & CStr(hi)
    End If
    PexRlWhole = x
End Function

Private Function PexRlChance(ByVal v As Variant, ByVal what As String) As Double
    Dim x As Double
    If Not IsNumeric(v) Or IsEmpty(v) Then
        Err.Raise 1001, "PExEasy", "The chance of choosing at random, " & what & ", must be a number"
    End If
    x = CDbl(v)
    If x < 0 Or x > 1 Then
        Err.Raise 1001, "PExEasy", "The chance of choosing at random, " & what & _
            ", must be from 0 to 1"
    End If
    PexRlChance = x
End Function

' One batch of n people choosing by pol (cycles x states), at random a share
' eps of the time: the visits and the moves to the next states, counted.
Private Sub PexRlSimulate(ByVal n As Long, pol() As Long, ByVal eps As Double)
    Dim s() As Long, s2() As Long, a() As Long, rd() As Boolean, ord() As Long, seen() As Boolean
    Dim i As Long, t As Long, k As Long, nu As Long, aa As Long
    ReDim s(1 To n)
    ReDim s2(1 To n)
    ReDim a(1 To n)
    ReDim rd(1 To n)
    ReDim ord(1 To PL_A)
    ReDim seen(1 To PL_A)
    PexSampleProb plM0, PL_S, n, s
    For t = 1 To PL_N
        For i = 1 To n
            a(i) = pol(t, s(i))
        Next i
        For i = 1 To n
            rd(i) = PexUnif() < eps
        Next i
        For i = 1 To n
            If rd(i) Then a(i) = CLng(PexIndex(PL_A)) + 1
        Next i
        For i = 1 To n
            rlCnt(t, s(i), a(i)) = rlCnt(t, s(i), a(i)) + 1
        Next i
        If t = PL_N Then Exit For
        For k = 1 To PL_A
            seen(k) = False
        Next k
        nu = 0
        For i = 1 To n
            If Not seen(a(i)) Then
                seen(a(i)) = True
                nu = nu + 1
                ord(nu) = a(i)
            End If
        Next i
        For k = 1 To nu
            aa = ord(k)
            For i = 1 To n
                If a(i) = aa Then s2(i) = PexRlDraw(aa, t, s(i))
            Next i
        Next k
        For i = 1 To n
            rlTr(t, s(i), a(i), s2(i)) = rlTr(t, s(i), a(i), s2(i)) + 1
            s(i) = s2(i)
        Next i
    Next t
End Sub

' The next state from state s by strategy a in cycle t: one uniform times the
' row's total, against the row's sums (R's .pex_draw_rows()).
Private Function PexRlDraw(ByVal a As Long, ByVal t As Long, ByVal s As Long) As Long
    Dim u As Double, j As Long, c As Long
    u = PexUnif() * plCum(a, t, s, PL_S)
    c = 1
    For j = 1 To PL_S
        If plCum(a, t, s, j) < u Then c = c + 1
    Next j
    If c > PL_S Then c = PL_S
    PexRlDraw = c
End Function

Private Function PexRlGain(ByVal a As Long, ByVal t As Long, ByVal s As Long) As Double
    If t = 1 Then PexRlGain = plNmb(a, t, s) + plNmb0(a, s) Else PexRlGain = plNmb(a, t, s)
End Function

' The learned values backward over the counts: the cycle's net benefit plus
' the mean value of the next states seen, where tried; a strategy the same
' choice as the default where its net benefit in the cycle is the default's
' and its next states pass the chi-squared test.
Private Sub PexRlSolve()
    Dim t As Long, s As Long, a As Long, j As Long, d As Long, v() As Double
    Dim acc As Double, top As Double, tried As Boolean, g1 As Double, g2 As Double, m As Double
    d = PL_DEFAULT
    ReDim v(1 To PL_S)
    For t = PL_N To 1 Step -1
        For s = 1 To PL_S
            For a = 1 To PL_A
                If rlCnt(t, s, a) > 0 Then
                    If t < PL_N Then
                        acc = 0
                        For j = 1 To PL_S
                            acc = acc + v(j) * rlTr(t, s, a, j)
                        Next j
                        rlQ(t, s, a) = PexRlGain(a, t, s) + acc / rlCnt(t, s, a)
                    Else
                        rlQ(t, s, a) = PexRlGain(a, t, s)
                    End If
                End If
                rlSame(t, s, a) = False
            Next a
        Next s
        For a = 1 To PL_A
            If a <> d Then
                For s = 1 To PL_S
                    If rlCnt(t, s, a) > 0 And rlCnt(t, s, d) > 0 Then
                        g1 = PexRlGain(a, t, s)
                        g2 = PexRlGain(d, t, s)
                        m = 1
                        If Abs(g1) > m Then m = Abs(g1)
                        If Abs(g2) > m Then m = Abs(g2)
                        If Not (Abs(g1 - g2) > 1E-12 * m) Then
                            If t = PL_N Then
                                rlSame(t, s, a) = True
                            Else
                                rlSame(t, s, a) = PexRlSameMoves(t, s, a, d)
                            End If
                        End If
                    End If
                Next s
            End If
        Next a
        For s = 1 To PL_S
            tried = False
            top = 0
            For a = 1 To PL_A
                If rlCnt(t, s, a) > 0 Then
                    If Not tried Then
                        top = rlQ(t, s, a)
                        tried = True
                    ElseIf rlQ(t, s, a) > top Then
                        top = rlQ(t, s, a)
                    End If
                End If
            Next a
            v(s) = top
        Next s
    Next t
End Sub

' Whether the next states of strategy a and of the default d from state x in
' cycle t could come from the same chances: the chi-squared test of
' homogeneity at p above 0.05.
Private Function PexRlSameMoves(ByVal t As Long, ByVal x As Long, ByVal a As Long, _
        ByVal d As Long) As Boolean
    Dim j As Long, k As Long, r1 As Double, r2 As Double, tot As Double, stat As Double
    Dim c1 As Double, c2 As Double, e1 As Double, e2 As Double
    k = 0
    r1 = 0
    r2 = 0
    For j = 1 To PL_S
        c1 = rlTr(t, x, a, j)
        c2 = rlTr(t, x, d, j)
        If c1 + c2 > 0 Then
            k = k + 1
            r1 = r1 + c1
            r2 = r2 + c2
        End If
    Next j
    If k < 2 Then
        PexRlSameMoves = True
        Exit Function
    End If
    tot = r1 + r2
    stat = 0
    For j = 1 To PL_S
        c1 = rlTr(t, x, a, j)
        c2 = rlTr(t, x, d, j)
        If c1 + c2 > 0 Then
            e1 = r1 * (c1 + c2) / tot
            e2 = r2 * (c1 + c2) / tot
            stat = stat + (c1 - e1) * (c1 - e1) / e1
            stat = stat + (c2 - e2) * (c2 - e2) / e2
        End If
    Next j
    PexRlSameMoves = stat < PexChiCrit(k - 1)
End Function

' The policy of the learned values: the best tried strategy (the first of
' equal ones), the default where it is as good, the same choice or nothing
' was tried; while learning, a strategy not yet tried first.
Private Sub PexRlGreedy(pol() As Long, ByVal learning As Boolean)
    Dim t As Long, s As Long, a As Long, best As Long, d As Long
    Dim top As Double, tried As Boolean, near As Boolean
    d = PL_DEFAULT
    ReDim pol(1 To PL_N, 1 To PL_S)
    For t = 1 To PL_N
        For s = 1 To PL_S
            best = 1
            tried = rlCnt(t, s, 1) > 0
            If tried Then top = rlQ(t, s, 1)
            For a = 2 To PL_A
                If rlCnt(t, s, a) > 0 Then
                    If Not tried Then
                        best = a
                        top = rlQ(t, s, a)
                        tried = True
                    ElseIf top < rlQ(t, s, a) Then
                        best = a
                        top = rlQ(t, s, a)
                    End If
                End If
            Next a
            near = False
            If tried And rlCnt(t, s, d) > 0 Then
                If Abs(top) > 1 Then
                    near = top - rlQ(t, s, d) <= 1E-9 * Abs(top)
                Else
                    near = top - rlQ(t, s, d) <= 1E-9
                End If
            End If
            If near Or rlSame(t, s, best) Or Not tried Then best = d
            If learning Then
                For a = 1 To PL_A
                    If rlCnt(t, s, a) = 0 Then
                        best = a
                        Exit For
                    End If
                Next a
            End If
            pol(t, s) = best
        Next s
    Next t
End Sub

' The value of a policy (cycles x states) from the starting shares, as
' pex_mdp()'s evaluation: willingness to pay times its QALYs, less its cost.
Private Function PexRlValue(pol() As Long) As Double
    Dim m() As Double, m2() As Double, t As Long, s As Long, j As Long
    Dim cost As Double, qaly As Double, c As Double, q As Double, acc As Double
    ReDim m(1 To PL_S)
    ReDim m2(1 To PL_S)
    c = 0
    q = 0
    For s = 1 To PL_S
        m(s) = plM0(s)
        c = c + m(s) * plCost0(pol(1, s), s)
        q = q + m(s) * plQaly0(pol(1, s), s)
    Next s
    cost = c
    qaly = q
    For t = 1 To PL_N
        c = 0
        q = 0
        For s = 1 To PL_S
            c = c + m(s) * plCost(pol(t, s), t, s)
            q = q + m(s) * plQaly(pol(t, s), t, s)
        Next s
        cost = cost + c
        qaly = qaly + q
        For j = 1 To PL_S
            acc = 0
            For s = 1 To PL_S
                acc = acc + plP(pol(t, s), t, s, j) * m(s)
            Next s
            m2(j) = acc
        Next j
        For j = 1 To PL_S
            m(j) = m2(j)
        Next j
    Next t
    PexRlValue = plWtp * qaly - cost
End Function

Private Function PexRlVisits(ByVal t As Long, ByVal s As Long) As Double
    Dim a As Long, n As Double
    n = 0
    For a = 1 To PL_A
        n = n + rlCnt(t, s, a)
    Next a
    PexRlVisits = n
End Function
)---"

# What both policy macros read (stages 10b and 10c): each strategy's cost,
# QALYs and transitions per cycle, the values at the start and the starting
# shares, from the sheet's tables of them.
.pex_vba_policy_read <- r"---(
Private plP() As Double, plCum() As Double
Private plCost() As Double, plQaly() As Double, plCost0() As Double, plQaly0() As Double
Private plNmb() As Double, plNmb0() As Double, plM0() As Double, plWtp As Double

' Each strategy's cost, QALYs and transitions per cycle, the values at the
' start and the starting shares, from the sheet; the net benefit as pex_rl()
' computes it (willingness to pay times QALYs, less the cost) and each row of
' transitions summed in order, to draw from.
Private Sub PexPlRead()
    Dim v As Variant, w As Variant, a As Long, t As Long, s As Long, j As Long, r As Long
    ReDim plP(1 To PL_A, 1 To PL_N, 1 To PL_S, 1 To PL_S)
    ReDim plCum(1 To PL_A, 1 To PL_N, 1 To PL_S, 1 To PL_S)
    ReDim plCost(1 To PL_A, 1 To PL_N, 1 To PL_S)
    ReDim plQaly(1 To PL_A, 1 To PL_N, 1 To PL_S)
    ReDim plNmb(1 To PL_A, 1 To PL_N, 1 To PL_S)
    ReDim plCost0(1 To PL_A, 1 To PL_S)
    ReDim plQaly0(1 To PL_A, 1 To PL_S)
    ReDim plNmb0(1 To PL_A, 1 To PL_S)
    ReDim plM0(1 To PL_S)
    With Worksheets(PL_SHEET)
        plWtp = CDbl(.Cells(PL_WTP_ROW, 2).Value)
        v = .Range(.Cells(PL_CQ_ROW, 3), .Cells(PL_CQ_ROW + PL_A * PL_N - 1, 2 + 2 * PL_S)).Value
        w = .Range(.Cells(PL_TR_ROW, 3), .Cells(PL_TR_ROW + PL_A * PL_N - 1, 2 + PL_S * PL_S)).Value
        For a = 1 To PL_A
            For t = 1 To PL_N
                r = (a - 1) * PL_N + t
                For s = 1 To PL_S
                    plCost(a, t, s) = CDbl(v(r, s))
                    plQaly(a, t, s) = CDbl(v(r, PL_S + s))
                    plNmb(a, t, s) = plWtp * plQaly(a, t, s) - plCost(a, t, s)
                    For j = 1 To PL_S
                        plP(a, t, s, j) = CDbl(w(r, (s - 1) * PL_S + j))
                        If j = 1 Then
                            plCum(a, t, s, j) = plP(a, t, s, j)
                        Else
                            plCum(a, t, s, j) = plCum(a, t, s, j - 1) + plP(a, t, s, j)
                        End If
                    Next j
                Next s
            Next t
        Next a
        v = .Range(.Cells(PL_START_ROW, 3), .Cells(PL_START_ROW + PL_A - 1, 2 + 2 * PL_S)).Value
        For a = 1 To PL_A
            For s = 1 To PL_S
                plCost0(a, s) = CDbl(v(a, s))
                plQaly0(a, s) = CDbl(v(a, PL_S + s))
                plNmb0(a, s) = plWtp * plQaly0(a, s) - plCost0(a, s)
            Next s
        Next a
        v = .Range(.Cells(PL_M0_ROW, 3), .Cells(PL_M0_ROW, 2 + PL_S)).Value
        For s = 1 To PL_S
            plM0(s) = CDbl(v(1, s))
        Next s
    End With
End Sub
)---"

# Live POMDP (stage 10c), for `x`, a result of pex_pomdp() on this model: Live
# MDP with the best policy if the state were seen, and a sheet with what the
# macro PEX_RunPOMDP reads (the seed, the beliefs per cycle, the people
# followed, the chances of what is seen under each strategy, and each
# strategy's cost, QALYs and transitions per cycle) and writes (the policy's
# cost, QALYs and standard error, its first choice, the value of its plan at
# the start, the share on each strategy and the trace), with the values and
# the value of knowing the state as formulas. Gives the module's code.
.pex_xl_pomdp <- function(model, prep, wb, base, x) {
  fn <- "pex_write_xlsx"
  if (!"seed" %in% names(x)) {
    stop(fn, "(live = TRUE): this result of pex_pomdp() was made by an older PExEasy; ",
         "compute it again for its live workbook.", call. = FALSE)
  }
  st <- .pex_mdp_setup(model, x$wtp, x$strategies, x$default, x$start, fn)
  S <- prep$S
  N <- prep$N_base %||% prep$N
  K <- length(st$strategies)
  states <- prep$states
  obs <- x$observations
  Ko <- length(obs)
  d_idx <- match(st$default, st$strategies)
  col <- .pex_xlsx_columns
  money <- .pex_xl_style[["money"]]
  hd <- .pex_xl_style[["header"]]
  bold <- .pex_xl_style[["bold"]]
  inp <- .pex_xl_style[["input"]]
  sh <- .pex_xl_new(wb, "Live POMDP", paste(
    "Live: the best policy by what is seen, which the macro PEX_RunPOMDP works out again as",
    "pex_pomdp() does, and its value."))
  mdp <- .pex_xl_mdp(model, prep, wb, base, x)
  rest <- setdiff(names(wb$sheets), sh$name)
  wb$sheets <- wb$sheets[c(rest, sh$name)]
  wb$about <- wb$about[c(setdiff(names(wb$about), sh$name), sh$name)]
  # Where everything goes.
  r_set <- 6L
  r_obs <- r_set + 9L
  r_cq <- r_obs + K * (S + 2L) + 2L
  r_start <- r_cq + K * N + 2L
  r_tr <- r_start + K + 2L
  r_m0 <- r_tr + K * N + 1L
  r_val <- r_m0 + 3L
  r_info <- r_val + K + 4L
  r_share <- r_info + 5L
  r_trace <- r_share + N + 3L

  .pex_xl_heading(sh, "Live POMDP: the best policy by what is seen", c(
    paste("The macro PEX_RunPOMDP works out the policy by point-based value iteration at",
          "beliefs of each cycle, as pex_pomdp() does with R's random numbers, and follows",
          "it from the starting shares; the values below follow it."),
    paste("Change an input, what is seen or a setting, then run the macro (Developer,",
          "Macros, PEX_RunPOMDP) to work the policy out again.")))
  .pex_xl_put(sh, 4L, 1L, txt = "Status", style = bold)
  .pex_xl_put(sh, 4L, 2L, txt = paste(
    "Written by PExEasy with pex_pomdp()'s policy; run the macro PEX_RunPOMDP to work it out",
    "again."))
  .pex_xl_put(sh, r_set, 1L, txt = "Settings", style = bold)
  labels <- c("Seed", "Beliefs per cycle (beliefs)",
              "People followed once the beliefs are too many (simulate)", "Willingness to pay",
              "Default strategy (number)", "Strategies")
  .pex_xl_put(sh, r_set + seq_along(labels), 1L, txt = labels)
  .pex_xl_put(sh, r_set + 1L, 2L, num = if (is.null(x$seed)) NA_real_ else x$seed, style = inp)
  if (is.null(x$seed)) {
    .pex_xl_put(sh, r_set + 1L, 3L, txt = paste(
      "PExEasy worked this policy out without a seed: give one, and the macro works out a",
      "policy of its own."), style = .pex_xl_style[["note"]])
  }
  .pex_xl_put(sh, r_set + 2:3, 2L, num = c(x$beliefs, x$simulate), style = inp)
  .pex_xl_put(sh, r_set + 4L, 2L, num = st$wtp, formula = mdp$wtp, style = money)
  .pex_xl_put(sh, r_set + 5L, 2L, num = d_idx)
  .pex_xl_put(sh, r_set + 5L, 3L, txt = st$default)
  .pex_xl_put(sh, r_set + 6L, 1L + seq_len(K), txt = st$strategies)
  names_rng <- paste0("$B$", r_set + 6L, ":$", col(1L + K), "$", r_set + 6L)

  # What is seen at the end of a cycle under each strategy: inputs.
  .pex_xl_put(sh, r_obs, 1L, style = bold, txt = paste(
    "What is seen at the end of each cycle: the chances of each observation in each state",
    "reached, under each strategy (each row adds up to 1)"))
  for (k in seq_len(K)) {
    r <- r_obs + 1L + (k - 1L) * (S + 2L)
    .pex_xl_put(sh, r, c(1L, 1L + seq_len(Ko)), txt = c(st$strategies[k], obs), style = hd)
    .pex_xl_put(sh, r + seq_len(S), 1L, txt = states)
    O <- x$observe[[st$strategies[k]]]
    for (o in seq_len(Ko)) {
      .pex_xl_put(sh, r + seq_len(S), 1L + o, num = O[states, obs[o]], style = inp)
    }
  }
  .pex_xl_policy_inputs(sh, st, mdp, N, r_cq, r_start, r_tr, r_m0)

  # The values: the policy's (from the macro), the policy if the state were
  # seen and each strategy followed throughout (Live MDP's runs).
  v <- x$values
  .pex_xl_put(sh, r_val, 1:5, txt = c("Option", "Cost", "QALYs", "Net benefit",
                                      "Standard error"), style = hd)
  .pex_xl_put(sh, r_val + 1L, 1L, txt = v$option[1L])
  .pex_xl_put(sh, r_val + 1L, 2:3, num = c(v$cost[1L], v$qaly[1L]),
              style = c(.pex_xl_style[["result_money"]], .pex_xl_style[["result_value"]]))
  .pex_xl_put(sh, r_val + 1L, 4L, num = v$nmb[1L], style = .pex_xl_style[["result_money"]],
              formula = paste0("$B$", r_set + 4L, "*C", r_val + 1L, "-B", r_val + 1L))
  .pex_xl_put(sh, r_val + 1L, 5L, num = v$se[1L], style = money)
  for (i in seq_len(K + 1L)) {
    r <- r_val + 1L + i
    .pex_xl_put(sh, r, 1L, txt = v$option[1L + i])
    .pex_xl_put(sh, r, 2:4, num = unlist(v[1L + i, c("cost", "qaly", "nmb")]),
                formula = c(mdp$value(i, "B"), mdp$value(i, "C"), mdp$value(i, "D")),
                style = c(.pex_xl_style[["result_money"]], .pex_xl_style[["result_value"]],
                          .pex_xl_style[["result_money"]]))
  }
  .pex_xl_put(sh, r_info, 1L, txt = paste(
    "Value of knowing the state: net benefit per person if the state were seen, over the policy"))
  .pex_xl_put(sh, r_info, 2L, num = v$nmb[2L] - v$nmb[1L], style = .pex_xl_style[["result_money"]],
              formula = paste0("D", r_val + 2L, "-D", r_val + 1L))
  .pex_xl_put(sh, r_info + 1L, 1L, txt = "First choice, from the starting shares (number)")
  first <- match(x$first, st$strategies)
  .pex_xl_put(sh, r_info + 1L, 2L, num = first)
  .pex_xl_put(sh, r_info + 1L, 3L, txt = x$first, style = .pex_xl_style[["result"]],
              formula = paste0("INDEX(", names_rng, ",B", r_info + 1L, ")"))
  .pex_xl_put(sh, r_info + 2L, 1L, txt = paste(
    "Net benefit of the plan chosen at the start, which the policy's is at least"))
  .pex_xl_put(sh, r_info + 2L, 2L, num = x$bound, style = money)
  .pex_xl_put(sh, r_info + 3L, 1L, txt = "The policy's value")
  .pex_xl_put(sh, r_info + 3L, 2L, txt = if (isTRUE(x$exact)) "exact" else {
    paste("averaged over", format(x$simulate, big.mark = ","), "people")
  })

  # The share of the living on each strategy, and the trace.
  shares <- matrix(x$shares$share, N, K)
  .pex_xl_put(sh, r_share - 1L, 1L, txt = "The share of the living on each strategy",
              style = bold)
  .pex_xl_put(sh, r_share, c(1L, 1L + seq_len(K)), txt = c("Cycle", st$strategies), style = hd)
  .pex_xl_put(sh, r_share + seq_len(N), 1L, num = seq_len(N))
  for (k in seq_len(K)) {
    .pex_xl_put(sh, r_share + seq_len(N), 1L + k, num = shares[, k],
                style = .pex_xl_style[["prob"]])
  }
  .pex_xl_put(sh, r_trace - 1L, 1L, txt = "The cohort's shares in each state under the policy",
              style = bold)
  .pex_xl_put(sh, r_trace, c(1L, 1L + seq_len(S)), txt = c("Cycle", states), style = hd)
  .pex_xl_put(sh, r_trace + seq_len(N + 1L), 1L, num = 0:N)
  for (s in seq_len(S)) {
    .pex_xl_put(sh, r_trace + seq_len(N + 1L), 1L + s, num = x$trace[, s],
                style = .pex_xl_style[["prob"]])
  }
  sh$widths <- c(30, rep(13, max(Ko, 2L * S, S * S, 5L) + 1L))

  head <- c(
    "Option Explicit", "",
    "' The best policy by what is seen, worked out again as pex_pomdp() does (D384, stage 10c).",
    paste0("Private Const PL_S As Long = ", S),
    paste0("Private Const PL_N As Long = ", N),
    paste0("Private Const PL_A As Long = ", K),
    paste0("Private Const PL_DEFAULT As Long = ", d_idx),
    paste0("Private Const PL_SHEET As String = ", .pex_vb_str(sh$name)),
    paste0("Private Const PL_SET_ROW As Long = ", r_set),
    paste0("Private Const PL_WTP_ROW As Long = ", r_set + 4L),
    paste0("Private Const PL_CQ_ROW As Long = ", r_cq + 1L),
    paste0("Private Const PL_START_ROW As Long = ", r_start),
    paste0("Private Const PL_TR_ROW As Long = ", r_tr + 1L),
    paste0("Private Const PL_M0_ROW As Long = ", r_m0),
    paste0("Private Const PM_K As Long = ", Ko),
    paste0("Private Const PM_DEAD As String = ", .pex_vb_str(paste(as.integer(prep$dead),
                                                                   collapse = ""))),
    paste0("Private Const PM_OBS_ROW As Long = ", r_obs + 1L),
    paste0("Private Const PM_VAL_ROW As Long = ", r_val + 1L),
    paste0("Private Const PM_INFO_ROW As Long = ", r_info),
    paste0("Private Const PM_SHARE_ROW As Long = ", r_share + 1L),
    paste0("Private Const PM_TRACE_ROW As Long = ", r_trace + 1L))
  c(head, strsplit(.pex_vba_policy_rng, "\n")[[1L]][-1L],
    strsplit(.pex_vba_policy_read, "\n")[[1L]][-1L],
    strsplit(.pex_vba_pomdp_code, "\n")[[1L]][-1L])
}

# The macro PEX_RunPOMDP: pex_pomdp() step for step. The beliefs of each cycle
# are the states, a grid over the states the observations confuse and beliefs
# reached from the start (choosing at random, then by the first policy,
# exploring 1 in 10), kept distinct by R's round() and drawn as sample.int()
# draws; point-based backups from the last cycle build each cycle's plans; the
# policy is then followed from the starting shares over the cohort's beliefs,
# merged when equal, until they are more than 20,000 (or `simulate`), then
# over `simulate` people drawn from them.
.pex_vba_pomdp_code <- r"---(
Private pmOb() As Double, pmDead() As Boolean
Private pmSetB() As Double, pmSetN() As Long, pmMaxSet As Long, pmMaxP As Long
Private pmAc() As Double, pmAq() As Double, pmAl() As Double, pmAct() As Long, pmSucc() As Long
Private pmNp() As Long

Public Sub PEX_RunPOMDP()
    Dim t0 As Double, seed As Double, beliefs As Double, simulate As Double
    Dim part As Long, t As Long, s As Long, k As Long, ng As Long, cap As Long
    Dim hidden() As Boolean, grid() As Double, res() As Double, sh() As Double, tr() As Double
    Dim exact As Boolean, plan() As Long, b0() As Double, out() As Variant, bound As Double
    Dim p As Long, acc As Double
    On Error GoTo Failed
    t0 = Timer
    With Worksheets(PL_SHEET)
        seed = PexPmWhole(.Cells(PL_SET_ROW + 1, 2).Value, "The seed", -2147483647#, 2147483647#)
        beliefs = PexPmWhole(.Cells(PL_SET_ROW + 2, 2).Value, "The beliefs per cycle", 3, 100000)
        simulate = PexPmWhole(.Cells(PL_SET_ROW + 3, 2).Value, "The people followed", 100, 10000000#)
    End With
    PexPlRead
    PexPmReadObs
    PexSetSeed seed
    part = CLng(-Int(-beliefs / 3))
    PexPmHidden hidden
    ng = PexPmGrid(hidden, part, grid)
    pmMaxSet = PL_S + ng + 2 * part + 1
    pmMaxP = pmMaxSet + PL_A
    ReDim pmSetB(1 To PL_N, 1 To pmMaxSet, 1 To PL_S)
    ReDim pmSetN(1 To PL_N)
    ReDim pmAc(1 To PL_N, 1 To PL_S, 1 To pmMaxP)
    ReDim pmAq(1 To PL_N, 1 To PL_S, 1 To pmMaxP)
    ReDim pmAl(1 To PL_N, 1 To PL_S, 1 To pmMaxP)
    ReDim pmAct(1 To PL_N, 1 To pmMaxP)
    ReDim pmSucc(1 To PL_N, 1 To pmMaxP, 1 To PM_K)
    ReDim pmNp(1 To PL_N)
    For t = 1 To PL_N
        For s = 1 To PL_S
            pmSetB(t, s, s) = 1
        Next s
        For k = 1 To ng
            For s = 1 To PL_S
                pmSetB(t, PL_S + k, s) = grid(k, s)
            Next s
        Next k
        pmSetN(t) = PL_S + ng
    Next t
    ' Round 1: beliefs reached by choosing at random, and the starting shares.
    PexPmReach False, 1, CLng(beliefs), part
    pmSetN(1) = pmSetN(1) + 1
    For s = 1 To PL_S
        pmSetB(1, pmSetN(1), s) = plM0(s)
    Next s
    PexPmBackup
    ' Round 2: and beliefs reached by round 1's policy, exploring 1 in 10.
    PexPmReach True, 0.1, CLng(beliefs), part
    PexPmBackup
    If simulate > 20000 Then cap = CLng(simulate) Else cap = 20000
    PexPmFollow CLng(simulate), cap, res, sh, tr, exact
    ReDim b0(1 To 1, 1 To PL_S)
    For s = 1 To PL_S
        b0(1, s) = plM0(s)
    Next s
    PexPmPlans 1, b0, 1, plan
    bound = 0
    For p = 1 To pmNp(1)
        acc = 0
        For s = 1 To PL_S
            acc = acc + pmAl(1, s, p) * plM0(s)
        Next s
        If p = 1 Or acc > bound Then bound = acc
    Next p
    With Worksheets(PL_SHEET)
        .Cells(PM_VAL_ROW, 2).Value = res(1)
        .Cells(PM_VAL_ROW, 3).Value = res(2)
        .Cells(PM_VAL_ROW, 5).Value = res(3)
        .Cells(PM_INFO_ROW + 1, 2).Value = pmAct(1, plan(1))
        .Cells(PM_INFO_ROW + 2, 2).Value = bound
        If exact Then
            .Cells(PM_INFO_ROW + 3, 2).Value = "exact"
        Else
            .Cells(PM_INFO_ROW + 3, 2).Value = "averaged over " & _
                Format(simulate, "#,##0") & " people"
        End If
        ReDim out(1 To PL_N, 1 To PL_A)
        For t = 1 To PL_N
            For k = 1 To PL_A
                out(t, k) = sh(t, k)
            Next k
        Next t
        .Range(.Cells(PM_SHARE_ROW, 2), .Cells(PM_SHARE_ROW + PL_N - 1, 1 + PL_A)).Value = out
        ReDim out(1 To PL_N + 1, 1 To PL_S)
        For t = 1 To PL_N + 1
            For s = 1 To PL_S
                out(t, s) = tr(t, s)
            Next s
        Next t
        .Range(.Cells(PM_TRACE_ROW, 2), .Cells(PM_TRACE_ROW + PL_N, 1 + PL_S)).Value = out
        .Cells(4, 2).Value = "Run by the macro on " & CStr(Now) & " in " & _
            Format(Timer - t0, "0") & " seconds: seed " & CStr(seed) & ", " & CStr(beliefs) & _
            " beliefs per cycle."
    End With
    Exit Sub
Failed:
    Worksheets(PL_SHEET).Cells(4, 2).Value = "The macro stopped: " & Err.Description
End Sub

Private Function PexPmWhole(ByVal v As Variant, ByVal what As String, ByVal lo As Double, _
        ByVal hi As Double) As Double
    Dim x As Double
    If Not IsNumeric(v) Or IsEmpty(v) Then Err.Raise 1001, "PExEasy", what & " must be a number"
    x = CDbl(v)
    If x <> Int(x) Or x < lo Or x > hi Then
        Err.Raise 1001, "PExEasy", what & " must be a whole number from " & CStr(lo) & _
            " to " & CStr(hi)
    End If
    PexPmWhole = x
End Function

' The chances of what is seen in each state under each strategy, as written:
' from 0 to 1, each row adding up to 1 (within 1 in a million).
Private Sub PexPmReadObs()
    Dim v As Variant, a As Long, s As Long, o As Long, r As Long, tot As Double
    ReDim pmOb(1 To PL_A, 1 To PL_S, 1 To PM_K)
    ReDim pmDead(1 To PL_S)
    For s = 1 To PL_S
        pmDead(s) = Mid(PM_DEAD, s, 1) = "1"
    Next s
    With Worksheets(PL_SHEET)
        For a = 1 To PL_A
            r = PM_OBS_ROW + (a - 1) * (PL_S + 2)
            v = .Range(.Cells(r + 1, 2), .Cells(r + PL_S, 1 + PM_K)).Value
            For s = 1 To PL_S
                tot = 0
                For o = 1 To PM_K
                    If Not IsNumeric(v(s, o)) Or IsEmpty(v(s, o)) Then
                        Err.Raise 1001, "PExEasy", "the chances of what is seen must be numbers"
                    End If
                    pmOb(a, s, o) = CDbl(v(s, o))
                    If pmOb(a, s, o) < 0 Or pmOb(a, s, o) > 1 Then
                        Err.Raise 1001, "PExEasy", "the chances of what is seen must be from 0 to 1"
                    End If
                    tot = tot + pmOb(a, s, o)
                Next o
                If Abs(tot - 1) > 0.000001 Then
                    Err.Raise 1001, "PExEasy", "the chances of what is seen in the row of " & _
                        CStr(.Cells(r + s, 1).Value) & " for " & CStr(.Cells(r, 1).Value) & _
                        " add up to " & CStr(tot) & ", not 1"
                End If
            Next s
        Next a
    End With
End Sub

' The states that observations can confuse: those that share an observation
' with another state under some strategy.
Private Sub PexPmHidden(h() As Boolean)
    Dim a As Long, o As Long, s As Long, n As Long
    ReDim h(1 To PL_S)
    For a = 1 To PL_A
        For o = 1 To PM_K
            n = 0
            For s = 1 To PL_S
                If pmOb(a, s, o) > 0 Then n = n + 1
            Next s
            If n > 1 Then
                For s = 1 To PL_S
                    If pmOb(a, s, o) > 0 Then h(s) = True
                Next s
            End If
        Next o
    Next a
End Sub

Private Function PexPmChoose(ByVal n As Long, ByVal k As Long) As Double
    Dim i As Long, c As Double
    c = 1
    For i = 1 To k
        c = c * (n - k + i) / i
    Next i
    PexPmChoose = c
End Function

' Beliefs on a grid over the confused states: each share a multiple of 1/r,
' for the largest r that gives at most n beliefs, in the order of R's combn().
Private Function PexPmGrid(h() As Boolean, ByVal n As Long, g() As Double) As Long
    Dim hn As Long, s As Long, r As Long, m As Long, cnt As Long, c() As Long, i As Long
    Dim parts() As Long, idx() As Long, k As Long, prev As Long
    hn = 0
    For s = 1 To PL_S
        If h(s) Then hn = hn + 1
    Next s
    PexPmGrid = 0
    If hn < 2 Then Exit Function
    If PexPmChoose(2 + hn - 1, hn - 1) > n Then Exit Function
    r = 2
    Do While PexPmChoose(r + 1 + hn - 1, hn - 1) <= n
        r = r + 1
    Loop
    cnt = CLng(PexPmChoose(r + hn - 1, hn - 1))
    ReDim g(1 To cnt, 1 To PL_S)
    ReDim idx(1 To hn)
    k = 0
    For s = 1 To PL_S
        If h(s) Then
            k = k + 1
            idx(k) = s
        End If
    Next s
    m = hn - 1
    ReDim c(1 To m)
    For i = 1 To m
        c(i) = i
    Next i
    ReDim parts(1 To hn)
    For k = 1 To cnt
        prev = 0
        For i = 1 To m
            parts(i) = c(i) - prev - 1
            prev = c(i)
        Next i
        parts(hn) = r + hn - prev - 1
        For i = 1 To hn
            g(k, idx(i)) = parts(i) / r
        Next i
        ' The next combination of m of 1 to r + hn - 1, in lexicographic order.
        i = m
        Do While i >= 1
            If c(i) < r + hn - 1 - (m - i) Then Exit Do
            i = i - 1
        Loop
        If i >= 1 Then
            c(i) = c(i) + 1
            For s = i + 1 To m
                c(s) = c(s - 1) + 1
            Next s
        End If
    Next k
    PexPmGrid = cnt
End Function

' R's round(x, dig) (fround(), R 4.0.0 and later): the nearer of x rounded down
' and up at dig digits, the even one where they are as near.
Private Function PexPmRound(ByVal x As Double, ByVal dig As Long) As Double
    Dim sgn As Double, p10 As Double, x10 As Double, i10 As Double, xd As Double, xu As Double
    Dim du As Double, dd As Double, e As Long, y As Double, k As Long
    If x = 0 Then
        PexPmRound = x
        Exit Function
    End If
    sgn = 1
    If x < 0 Then
        sgn = -1
        x = -x
    End If
    ' logb(x), for R's test that no rounding is needed.
    e = 0
    y = x
    Do While y >= 2
        y = y / 2
        e = e + 1
    Loop
    Do While y < 1
        y = y * 2
        e = e - 1
    Loop
    If 0.301029995663981 * (0.5 + e) + dig > 15 Then
        PexPmRound = sgn * x
        Exit Function
    End If
    p10 = 1
    For k = 1 To dig
        p10 = p10 * 10
    Next k
    x10 = x * p10
    i10 = Int(x10)
    xd = i10 / p10
    xu = -Int(-x10) / p10
    du = xu - x
    dd = x - xd
    If du < dd Or (i10 - 2 * Int(i10 / 2) = 1 And du = dd) Then
        PexPmRound = sgn * xu
    Else
        PexPmRound = sgn * xd
    End If
End Function

Private Function PexPmLess(km() As Double, ByVal x As Long, ByVal y As Long, _
        ByVal nc As Long) As Boolean
    Dim c As Long
    For c = 1 To nc
        If km(x, c) < km(y, c) Then
            PexPmLess = True
            Exit Function
        End If
        If km(x, c) > km(y, c) Then Exit Function
    Next c
End Function

' The rows of km(1 To n, 1 To nc) in increasing order, ties in their order
' (a merge sort, stable as R's order()).
Private Sub PexPmSort(km() As Double, ByVal n As Long, ByVal nc As Long, ord() As Long)
    Dim tmp() As Long, w As Long, lo As Long, md As Long, hi As Long
    Dim i As Long, j As Long, k As Long
    ReDim ord(1 To n)
    ReDim tmp(1 To n)
    For i = 1 To n
        ord(i) = i
    Next i
    w = 1
    Do While w < n
        lo = 1
        Do While lo <= n
            md = lo + w - 1
            If md > n Then md = n
            hi = lo + 2 * w - 1
            If hi > n Then hi = n
            i = lo
            j = md + 1
            k = lo
            Do While i <= md And j <= hi
                If PexPmLess(km, ord(j), ord(i), nc) Then
                    tmp(k) = ord(j)
                    j = j + 1
                Else
                    tmp(k) = ord(i)
                    i = i + 1
                End If
                k = k + 1
            Loop
            Do While i <= md
                tmp(k) = ord(i)
                i = i + 1
                k = k + 1
            Loop
            Do While j <= hi
                tmp(k) = ord(j)
                j = j + 1
                k = k + 1
            Loop
            lo = lo + 2 * w
        Loop
        For i = 1 To n
            ord(i) = tmp(i)
        Next i
        w = w * 2
    Loop
End Sub

' The rows of B(1 To n, 1 To nc) that no earlier row equals (rounded to dig
' digits, or as they are for dig below 0), in order: R's
' !duplicated(.pex_same_rows(round(B, dig))). Gives their number.
Private Function PexPmDistinct(B() As Double, ByVal n As Long, ByVal nc As Long, _
        ByVal dig As Long, idx() As Long) As Long
    Dim km() As Double, ord() As Long, keep() As Boolean, i As Long, c As Long, m As Long
    Dim same As Boolean
    ReDim km(1 To n, 1 To nc)
    For i = 1 To n
        For c = 1 To nc
            If dig >= 0 Then km(i, c) = PexPmRound(B(i, c), dig) Else km(i, c) = B(i, c)
        Next c
    Next i
    PexPmSort km, n, nc, ord
    ReDim keep(1 To n)
    keep(ord(1)) = True
    For i = 2 To n
        same = True
        For c = 1 To nc
            If km(ord(i), c) <> km(ord(i - 1), c) Then
                same = False
                Exit For
            End If
        Next c
        If Not same Then keep(ord(i)) = True
    Next i
    m = 0
    ReDim idx(1 To n)
    For i = 1 To n
        If keep(i) Then
            m = m + 1
            idx(m) = i
        End If
    Next i
    PexPmDistinct = m
End Function

' sample.int(n, k) without replacement (R's partial shuffle), sorted.
Private Sub PexPmSampleSorted(ByVal n As Long, ByVal k As Long, pick() As Long)
    Dim x() As Long, i As Long, j As Long, m As Long, v As Long
    ReDim x(0 To n - 1)
    ReDim pick(1 To k)
    For i = 0 To n - 1
        x(i) = i
    Next i
    m = n
    For i = 1 To k
        j = CLng(PexIndex(m))
        pick(i) = x(j) + 1
        x(j) = x(m - 1)
        m = m - 1
    Next i
    For i = 2 To k
        v = pick(i)
        j = i - 1
        Do While j >= 1
            If pick(j) <= v Then Exit Do
            pick(j + 1) = pick(j)
            j = j - 1
        Loop
        pick(j + 1) = v
    Next i
End Sub

' The best plan of cycle t at each belief (row of B); the default strategy's
' best plan where it is as good, within 1 in a billion.
Private Sub PexPmPlans(ByVal t As Long, B() As Double, ByVal n As Long, plan() As Long)
    Dim i As Long, p As Long, s As Long, sc As Double, top As Double, kb As Long
    Dim dtop As Double, dk As Long, m As Double
    ReDim plan(1 To n)
    For i = 1 To n
        kb = 0
        dk = 0
        For p = 1 To pmNp(t)
            sc = 0
            For s = 1 To PL_S
                sc = sc + pmAl(t, s, p) * B(i, s)
            Next s
            If kb = 0 Then
                top = sc
                kb = p
            ElseIf top < sc Then
                top = sc
                kb = p
            End If
            If pmAct(t, p) = PL_DEFAULT Then
                If dk = 0 Then
                    dtop = sc
                    dk = p
                ElseIf dtop < sc Then
                    dtop = sc
                    dk = p
                End If
            End If
        Next p
        m = Abs(top)
        If m < 1 Then m = 1
        If top - dtop <= 0.000000001 * m Then plan(i) = dk Else plan(i) = kb
    Next i
End Sub

' One cycle of the beliefs B (rows 1 to n) by the strategies a(): strategy by
' strategy in the order they first appear, each belief's observation drawn
' from one uniform and the belief updated by Bayes' rule.
Private Sub PexPmStep(ByVal t As Long, B() As Double, ByVal n As Long, a() As Long, obs() As Long)
    Dim ord() As Long, seen() As Boolean, nu As Long, k As Long, aa As Long, i As Long
    Dim pred() As Double, cum() As Double, x() As Double, j As Long, l As Long, o As Long
    Dim acc As Double, u As Double, c As Long, tot As Double
    ReDim ord(1 To PL_A)
    ReDim seen(1 To PL_A)
    ReDim pred(1 To PL_S)
    ReDim cum(1 To PM_K)
    ReDim x(1 To PL_S)
    ReDim obs(1 To n)
    nu = 0
    For i = 1 To n
        If Not seen(a(i)) Then
            seen(a(i)) = True
            nu = nu + 1
            ord(nu) = a(i)
        End If
    Next i
    For k = 1 To nu
        aa = ord(k)
        For i = 1 To n
            If a(i) = aa Then
                For j = 1 To PL_S
                    acc = 0
                    For l = 1 To PL_S
                        acc = acc + plP(aa, t, l, j) * B(i, l)
                    Next l
                    pred(j) = acc
                Next j
                For o = 1 To PM_K
                    acc = 0
                    For j = 1 To PL_S
                        acc = acc + pmOb(aa, j, o) * pred(j)
                    Next j
                    If o = 1 Then cum(o) = acc Else cum(o) = cum(o - 1) + acc
                Next o
                u = PexUnif() * cum(PM_K)
                c = 1
                For o = 1 To PM_K
                    If cum(o) < u Then c = c + 1
                Next o
                If c > PM_K Then c = PM_K
                obs(i) = c
                tot = 0
                For l = 1 To PL_S
                    x(l) = pred(l) * pmOb(aa, l, c)
                    tot = tot + x(l)
                Next l
                For l = 1 To PL_S
                    B(i, l) = x(l) / tot
                Next l
            End If
        Next i
    Next k
End Sub

' The beliefs reached at each cycle by `paths` people from the starting shares,
' choosing at random (useSol False) or by the plans, at random a share
' `explore` of the time; at most `keep` distinct beliefs of each cycle are
' added to its set.
Private Sub PexPmReach(ByVal useSol As Boolean, ByVal explore As Double, ByVal paths As Long, _
        ByVal keep As Long)
    Dim B() As Double, a() As Long, rd() As Boolean, t As Long, i As Long, s As Long
    Dim idx() As Long, n As Long, pick() As Long, m As Long, plan() As Long, obs() As Long
    ReDim B(1 To paths, 1 To PL_S)
    ReDim a(1 To paths)
    ReDim rd(1 To paths)
    For i = 1 To paths
        For s = 1 To PL_S
            B(i, s) = plM0(s)
        Next s
    Next i
    For t = 1 To PL_N
        n = PexPmDistinct(B, paths, PL_S, 10, idx)
        If n > keep Then
            PexPmSampleSorted n, keep, pick
            For m = 1 To keep
                pmSetN(t) = pmSetN(t) + 1
                For s = 1 To PL_S
                    pmSetB(t, pmSetN(t), s) = B(idx(pick(m)), s)
                Next s
            Next m
        Else
            For m = 1 To n
                pmSetN(t) = pmSetN(t) + 1
                For s = 1 To PL_S
                    pmSetB(t, pmSetN(t), s) = B(idx(m), s)
                Next s
            Next m
        End If
        If t = PL_N Then Exit For
        If Not useSol Then
            For i = 1 To paths
                a(i) = CLng(PexIndex(PL_A)) + 1
            Next i
        Else
            PexPmPlans t, B, paths, plan
            For i = 1 To paths
                a(i) = pmAct(t, plan(i))
            Next i
            For i = 1 To paths
                rd(i) = PexUnif() < explore
            Next i
            For i = 1 To paths
                If rd(i) Then a(i) = CLng(PexIndex(PL_A)) + 1
            Next i
        End If
        PexPmStep t, B, paths, a, obs
    Next t
End Sub

' Point-based backups from the last cycle to the first at the distinct beliefs
' of each cycle (rounded to 12 digits): a plan at a belief for strategy a is
' a's values in the cycle plus, for each observation, the best plan of the
' next cycle at the belief it leads to; the plans that follow one strategy
' throughout are added in every cycle.
Private Sub PexPmBackup()
    Dim t As Long, a As Long, s As Long, j As Long, o As Long, i As Long, p As Long
    Dim raw() As Double, B() As Double, nb As Long, idx() As Long, nn As Long
    Dim nxtC() As Double, nxtQ() As Double, nxtA() As Double, npn As Long
    Dim bc() As Double, bq() As Double, bcNew() As Double, bqNew() As Double
    Dim vc() As Double, vq() As Double, key() As Long, val() As Double, best() As Long
    Dim mm() As Double, w() As Double, ca() As Double, qa() As Double
    Dim km() As Double, kidx() As Long, nk As Long, used As Boolean
    Dim sc As Double, top As Double, kb As Long, acc As Double, m As Double
    ReDim nxtC(1 To PL_S, 1 To 1)
    ReDim nxtQ(1 To PL_S, 1 To 1)
    ReDim nxtA(1 To PL_S, 1 To 1)
    npn = 1
    ReDim bc(1 To PL_S, 1 To PL_A)
    ReDim bq(1 To PL_S, 1 To PL_A)
    ReDim ca(1 To PL_S)
    ReDim qa(1 To PL_S)
    ReDim mm(1 To PL_S, 1 To PL_S)
    For t = PL_N To 1 Step -1
        nn = pmSetN(t)
        ReDim raw(1 To nn, 1 To PL_S)
        For i = 1 To nn
            For s = 1 To PL_S
                raw(i, s) = pmSetB(t, i, s)
            Next s
        Next i
        nb = PexPmDistinct(raw, nn, PL_S, 12, idx)
        ReDim B(1 To nb, 1 To PL_S)
        For i = 1 To nb
            For s = 1 To PL_S
                B(i, s) = raw(idx(i), s)
            Next s
        Next i
        ReDim vc(1 To PL_A, 1 To PL_S, 1 To nb)
        ReDim vq(1 To PL_A, 1 To PL_S, 1 To nb)
        ReDim key(1 To PL_A, 1 To nb, 1 To PM_K)
        ReDim val(1 To nb, 1 To PL_A)
        ReDim bcNew(1 To PL_S, 1 To PL_A)
        ReDim bqNew(1 To PL_S, 1 To PL_A)
        ReDim w(1 To PL_S, 1 To npn)
        For a = 1 To PL_A
            For s = 1 To PL_S
                ca(s) = plCost(a, t, s)
                qa(s) = plQaly(a, t, s)
                If t = 1 Then
                    ca(s) = ca(s) + plCost0(a, s)
                    qa(s) = qa(s) + plQaly0(a, s)
                End If
                For i = 1 To nb
                    vc(a, s, i) = ca(s)
                    vq(a, s, i) = qa(s)
                Next i
            Next s
            For i = 1 To nb
                For o = 1 To PM_K
                    key(a, i, o) = 1
                Next o
            Next i
            For o = 1 To PM_K
                used = False
                For j = 1 To PL_S
                    If pmOb(a, j, o) > 0 Then used = True
                Next j
                If used Then
                    For s = 1 To PL_S
                        For j = 1 To PL_S
                            mm(s, j) = plP(a, t, s, j) * pmOb(a, j, o)
                        Next j
                    Next s
                    For s = 1 To PL_S
                        For p = 1 To npn
                            acc = 0
                            For j = 1 To PL_S
                                acc = acc + nxtA(j, p) * mm(s, j)
                            Next j
                            w(s, p) = acc
                        Next p
                    Next s
                    For i = 1 To nb
                        kb = 0
                        For p = 1 To npn
                            sc = 0
                            For s = 1 To PL_S
                                sc = sc + w(s, p) * B(i, s)
                            Next s
                            If kb = 0 Then
                                top = sc
                                kb = p
                            ElseIf top < sc Then
                                top = sc
                                kb = p
                            End If
                        Next p
                        key(a, i, o) = kb
                        For s = 1 To PL_S
                            acc = 0
                            For j = 1 To PL_S
                                acc = acc + nxtC(j, kb) * mm(s, j)
                            Next j
                            vc(a, s, i) = vc(a, s, i) + acc
                            acc = 0
                            For j = 1 To PL_S
                                acc = acc + nxtQ(j, kb) * mm(s, j)
                            Next j
                            vq(a, s, i) = vq(a, s, i) + acc
                        Next s
                    Next i
                End If
            Next o
            For i = 1 To nb
                acc = 0
                For s = 1 To PL_S
                    acc = acc + B(i, s) * (plWtp * vq(a, s, i) - vc(a, s, i))
                Next s
                val(i, a) = acc
            Next i
            For s = 1 To PL_S
                acc = 0
                For j = 1 To PL_S
                    acc = acc + bc(j, a) * plP(a, t, s, j)
                Next j
                bcNew(s, a) = ca(s) + acc
                acc = 0
                For j = 1 To PL_S
                    acc = acc + bq(j, a) * plP(a, t, s, j)
                Next j
                bqNew(s, a) = qa(s) + acc
            Next s
        Next a
        ' Copied value by value: LibreOffice's Basic shares an array assigned to
        ' another, which the next ReDim of the same bounds would clear.
        For a = 1 To PL_A
            For s = 1 To PL_S
                bc(s, a) = bcNew(s, a)
                bq(s, a) = bqNew(s, a)
            Next s
        Next a
        ' Each belief's best strategy; the default where it is as good.
        ReDim best(1 To nb)
        For i = 1 To nb
            kb = 1
            top = val(i, 1)
            For a = 2 To PL_A
                If top < val(i, a) Then
                    top = val(i, a)
                    kb = a
                End If
            Next a
            m = Abs(top)
            If m < 1 Then m = 1
            If top - val(i, PL_DEFAULT) <= 0.000000001 * m Then kb = PL_DEFAULT
            best(i) = kb
        Next i
        ' The plans: one for each distinct strategy and continuation, then the
        ' strategies followed throughout.
        ReDim km(1 To nb, 1 To 1 + PM_K)
        For i = 1 To nb
            km(i, 1) = best(i)
            For o = 1 To PM_K
                km(i, 1 + o) = key(best(i), i, o)
            Next o
        Next i
        nk = PexPmDistinct(km, nb, 1 + PM_K, -1, kidx)
        pmNp(t) = nk + PL_A
        For p = 1 To nk
            i = kidx(p)
            For s = 1 To PL_S
                pmAc(t, s, p) = vc(best(i), s, i)
                pmAq(t, s, p) = vq(best(i), s, i)
            Next s
            pmAct(t, p) = best(i)
            For o = 1 To PM_K
                pmSucc(t, p, o) = key(best(i), i, o)
            Next o
        Next p
        For a = 1 To PL_A
            p = nk + a
            For s = 1 To PL_S
                pmAc(t, s, p) = bc(s, a)
                pmAq(t, s, p) = bq(s, a)
            Next s
            pmAct(t, p) = a
            For o = 1 To PM_K
                If t = PL_N Then pmSucc(t, p, o) = 1 Else pmSucc(t, p, o) = npn - PL_A + a
            Next o
        Next a
        For p = 1 To pmNp(t)
            For s = 1 To PL_S
                pmAl(t, s, p) = plWtp * pmAq(t, s, p) - pmAc(t, s, p)
            Next s
        Next p
        npn = pmNp(t)
        ReDim nxtC(1 To PL_S, 1 To npn)
        ReDim nxtQ(1 To PL_S, 1 To npn)
        ReDim nxtA(1 To PL_S, 1 To npn)
        For p = 1 To npn
            For s = 1 To PL_S
                nxtC(s, p) = pmAc(t, s, p)
                nxtQ(s, p) = pmAq(t, s, p)
                nxtA(s, p) = pmAl(t, s, p)
            Next s
        Next p
    Next t
End Sub
' The policy followed from the starting shares, as pex_pomdp() follows it: the
' plan chosen at the start (exact) plus the gains of the later choices over the
' plans' own next steps, summed over the cohort's beliefs (merged when equal to
' 12 digits) while at most cap are distinct, then averaged over `simulate`
' people drawn from them. res: the cost, QALYs and standard error of the net
' benefit; sh: the share of the living on each strategy per cycle; tr: the
' cohort's shares in each state.
Private Sub PexPmFollow(ByVal simulate As Long, ByVal cap As Long, res() As Double, _
        sh() As Double, tr() As Double, exact As Boolean)
    Dim B() As Double, w() As Double, jj() As Long, j2() As Long, kn() As Long, n As Long
    Dim nB() As Double, nw() As Double, nk() As Long, nn As Long, gi() As Long, ng As Long
    Dim predG() As Double, probG() As Double, a() As Long, ord() As Long, seen() As Boolean
    Dim t As Long, s As Long, i As Long, r As Long, l As Long, o As Long, k As Long
    Dim aa As Long, nu As Long, obs() As Long, pick() As Long
    Dim acc As Double, dsum As Double, cost As Double, qaly As Double, gc() As Double
    Dim gq() As Double, pc() As Double, pq() As Double, sc As Double, sq As Double
    Dim tot As Double, mean As Double, v As Double
    ReDim res(1 To 3)
    ReDim sh(1 To PL_N, 1 To PL_A)
    ReDim tr(1 To PL_N + 1, 1 To PL_S)
    ReDim ord(1 To PL_A)
    ReDim seen(1 To PL_A)
    n = 1
    ReDim B(1 To 1, 1 To PL_S)
    ReDim w(1 To 1)
    For s = 1 To PL_S
        B(1, s) = plM0(s)
        tr(1, s) = plM0(s)
    Next s
    w(1) = 1
    PexPmPlans 1, B, 1, jj
    cost = 0
    qaly = 0
    For s = 1 To PL_S
        cost = cost + plM0(s) * pmAc(1, s, jj(1))
        qaly = qaly + plM0(s) * pmAq(1, s, jj(1))
    Next s
    exact = True
    For t = 1 To PL_N
        ReDim a(1 To n)
        For i = 1 To n
            a(i) = pmAct(t, jj(i))
        Next i
        For k = 1 To PL_A
            seen(k) = False
        Next k
        nu = 0
        For i = 1 To n
            If Not seen(a(i)) Then
                seen(a(i)) = True
                nu = nu + 1
                ord(nu) = a(i)
            End If
        Next i
        ' The share of the living on each strategy.
        For k = 1 To nu
            aa = ord(k)
            acc = 0
            For i = 1 To n
                If a(i) = aa Then
                    dsum = 0
                    For s = 1 To PL_S
                        If pmDead(s) Then dsum = dsum + B(i, s)
                    Next s
                    acc = acc + w(i) * (1 - dsum)
                End If
            Next i
            sh(t, aa) = acc
        Next k
        If exact Then
            ' Every observation of every belief, with its chance.
            nn = 0
            ReDim nB(1 To n * PM_K, 1 To PL_S)
            ReDim nw(1 To n * PM_K)
            ReDim nk(1 To n * PM_K)
            ReDim gi(1 To n)
            For k = 1 To nu
                aa = ord(k)
                ng = 0
                For i = 1 To n
                    If a(i) = aa Then
                        ng = ng + 1
                        gi(ng) = i
                    End If
                Next i
                ReDim predG(1 To ng, 1 To PL_S)
                ReDim probG(1 To ng, 1 To PM_K)
                For r = 1 To ng
                    i = gi(r)
                    For l = 1 To PL_S
                        acc = 0
                        For s = 1 To PL_S
                            acc = acc + plP(aa, t, s, l) * B(i, s)
                        Next s
                        predG(r, l) = acc
                    Next l
                    For o = 1 To PM_K
                        acc = 0
                        For l = 1 To PL_S
                            acc = acc + pmOb(aa, l, o) * predG(r, l)
                        Next l
                        probG(r, o) = acc
                    Next o
                Next r
                For o = 1 To PM_K
                    For r = 1 To ng
                        If probG(r, o) > 0 Then
                            nn = nn + 1
                            For l = 1 To PL_S
                                nB(nn, l) = predG(r, l) * pmOb(aa, l, o) / probG(r, o)
                            Next l
                            nw(nn) = w(gi(r)) * probG(r, o)
                            nk(nn) = pmSucc(t, jj(gi(r)), o)
                        End If
                    Next r
                Next o
            Next k
            n = nn
            PexPmTake nB, nw, n, B, w
            ReDim kn(1 To n)
            For i = 1 To n
                kn(i) = nk(i)
            Next i
        Else
            PexPmStep t, B, n, a, obs
            ReDim kn(1 To n)
            For i = 1 To n
                kn(i) = pmSucc(t, jj(i), obs(i))
            Next i
        End If
        For s = 1 To PL_S
            acc = 0
            For i = 1 To n
                acc = acc + B(i, s) * w(i)
            Next i
            tr(t + 1, s) = acc
        Next s
        If t = PL_N Then Exit For
        ' The best plan at each belief reached, and its gain over the plan the
        ' last one continues with.
        PexPmPlans t + 1, B, n, j2
        ReDim gc(1 To n)
        ReDim gq(1 To n)
        For i = 1 To n
            acc = 0
            For s = 1 To PL_S
                acc = acc + B(i, s) * (pmAc(t + 1, s, j2(i)) - pmAc(t + 1, s, kn(i)))
            Next s
            gc(i) = acc
            acc = 0
            For s = 1 To PL_S
                acc = acc + B(i, s) * (pmAq(t + 1, s, j2(i)) - pmAq(t + 1, s, kn(i)))
            Next s
            gq(i) = acc
        Next i
        If exact Then
            sc = 0
            sq = 0
            For i = 1 To n
                sc = sc + w(i) * gc(i)
                sq = sq + w(i) * gq(i)
            Next i
            cost = cost + sc
            qaly = qaly + sq
            PexPmMerge B, w, j2, n
            If n > cap Then
                ReDim pick(1 To simulate)
                PexSampleProb w, n, simulate, pick
                ReDim nB(1 To simulate, 1 To PL_S)
                ReDim jj(1 To simulate)
                For i = 1 To simulate
                    For s = 1 To PL_S
                        nB(i, s) = B(pick(i), s)
                    Next s
                    jj(i) = j2(pick(i))
                Next i
                ReDim nw(1 To simulate)
                For i = 1 To simulate
                    nw(i) = 1 / simulate
                Next i
                n = simulate
                PexPmTake nB, nw, n, B, w
                exact = False
                ReDim pc(1 To n)
                ReDim pq(1 To n)
            Else
                ReDim jj(1 To n)
                For i = 1 To n
                    jj(i) = j2(i)
                Next i
            End If
        Else
            For i = 1 To n
                pc(i) = pc(i) + gc(i)
                pq(i) = pq(i) + gq(i)
            Next i
            ReDim jj(1 To n)
            For i = 1 To n
                jj(i) = j2(i)
            Next i
        End If
    Next t
    For t = 1 To PL_N
        tot = 0
        For k = 1 To PL_A
            tot = tot + sh(t, k)
        Next k
        If tot > 0 Then
            For k = 1 To PL_A
                sh(t, k) = sh(t, k) / tot
            Next k
        End If
    Next t
    res(3) = 0
    If Not exact Then
        acc = 0
        For i = 1 To n
            acc = acc + pc(i)
        Next i
        cost = cost + acc / n
        acc = 0
        For i = 1 To n
            acc = acc + pq(i)
        Next i
        qaly = qaly + acc / n
        mean = 0
        For i = 1 To n
            mean = mean + (plWtp * pq(i) - pc(i))
        Next i
        mean = mean / n
        v = 0
        For i = 1 To n
            v = v + (plWtp * pq(i) - pc(i) - mean) * (plWtp * pq(i) - pc(i) - mean)
        Next i
        res(3) = Sqr(v / (n - 1)) / Sqr(n)
    End If
    res(1) = cost
    res(2) = qaly
End Sub

' The beliefs B (rows 1 to n) merged where equal to 12 digits, in the order of
' R's .pex_same_rows() (sorted), each group's weight summed in its rows' order
' and its first row's plan kept.
Private Sub PexPmMerge(B() As Double, w() As Double, jj() As Long, n As Long)
    Dim km() As Double, ord() As Long, i As Long, s As Long, g As Long, same As Boolean
    Dim nB() As Double, nw() As Double, nj() As Long
    ReDim km(1 To n, 1 To PL_S)
    For i = 1 To n
        For s = 1 To PL_S
            km(i, s) = PexPmRound(B(i, s), 12)
        Next s
    Next i
    PexPmSort km, n, PL_S, ord
    ReDim nB(1 To n, 1 To PL_S)
    ReDim nw(1 To n)
    ReDim nj(1 To n)
    g = 0
    For i = 1 To n
        same = i > 1
        If same Then
            For s = 1 To PL_S
                If km(ord(i), s) <> km(ord(i - 1), s) Then
                    same = False
                    Exit For
                End If
            Next s
        End If
        If same Then
            nw(g) = nw(g) + w(ord(i))
        Else
            g = g + 1
            For s = 1 To PL_S
                nB(g, s) = B(ord(i), s)
            Next s
            nw(g) = w(ord(i))
            nj(g) = jj(ord(i))
        End If
    Next i
    n = g
    PexPmTake nB, nw, n, B, w
    ReDim jj(1 To n)
    For i = 1 To n
        jj(i) = nj(i)
    Next i
End Sub

' Rows 1 to n of nB and nw copied into B and w, value by value (LibreOffice's
' Basic shares an array assigned to another).
Private Sub PexPmTake(nB() As Double, nw() As Double, ByVal n As Long, B() As Double, _
        w() As Double)
    Dim i As Long, s As Long
    ReDim B(1 To n, 1 To PL_S)
    ReDim w(1 To n)
    For i = 1 To n
        For s = 1 To PL_S
            B(i, s) = nB(i, s)
        Next s
        w(i) = nw(i)
    Next i
End Sub
)---"
