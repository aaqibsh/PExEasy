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

  # The macro's inputs, from Live MDP and the strategies' sheets.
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
    paste0("Private Const RL_S As Long = ", S),
    paste0("Private Const RL_N As Long = ", N),
    paste0("Private Const RL_A As Long = ", K),
    paste0("Private Const RL_DEFAULT As Long = ", d_idx),
    paste0("Private Const RL_LIVING As String = ", .pex_vb_str(paste(as.integer(living),
                                                                     collapse = ""))),
    paste0("Private Const RL_SHEET As String = ", .pex_vb_str(sh$name)),
    paste0("Private Const RL_SET_ROW As Long = ", r_set),
    paste0("Private Const RL_CQ_ROW As Long = ", r_cq + 1L),
    paste0("Private Const RL_START_ROW As Long = ", r_start),
    paste0("Private Const RL_TR_ROW As Long = ", r_tr + 1L),
    paste0("Private Const RL_M0_ROW As Long = ", r_m0),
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
    strsplit(.pex_vba_rl_code, "\n")[[1L]][-1L])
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
Private rlP() As Double, rlCum() As Double
Private rlCost() As Double, rlQaly() As Double, rlCost0() As Double, rlQaly0() As Double
Private rlNmb() As Double, rlNmb0() As Double, rlM0() As Double, rlWtp As Double
Private rlCnt() As Double, rlTr() As Double, rlQ() As Double, rlSame() As Boolean

Public Sub PEX_RunRL()
    Dim t0 As Double, seed As Double, episodes As Double, batch As Double
    Dim ex1 As Double, ex2 As Double, nb As Long, b As Long, done As Double, n As Long
    Dim eps As Double, behave() As Long, pol() As Long, curve() As Variant, old As Long
    Dim t As Long, s As Long, k As Long, out() As Variant, visits() As Variant
    On Error GoTo Failed
    t0 = Timer
    With Worksheets(RL_SHEET)
        seed = PexRlWhole(.Cells(RL_SET_ROW + 1, 2).Value, "The seed", -2147483647#, 2147483647#)
        episodes = PexRlWhole(.Cells(RL_SET_ROW + 2, 2).Value, "The people simulated", 1, 100000000#)
        batch = PexRlWhole(.Cells(RL_SET_ROW + 3, 2).Value, "The people between updates", 1, episodes)
        ex1 = PexRlChance(.Cells(RL_SET_ROW + 4, 2).Value, "first batch")
        ex2 = PexRlChance(.Cells(RL_SET_ROW + 5, 2).Value, "last batch")
        rlWtp = CDbl(.Cells(RL_SET_ROW + 6, 2).Value)
    End With
    nb = CLng(-Int(-episodes / batch))
    If nb > 100000 Then Err.Raise 1001, "PExEasy", "more than 100,000 batches: make the batch larger"
    PexRlRead
    ReDim rlCnt(1 To RL_N, 1 To RL_S, 1 To RL_A)
    ReDim rlTr(1 To RL_N, 1 To RL_S, 1 To RL_A, 1 To RL_S)
    ReDim rlQ(1 To RL_N, 1 To RL_S, 1 To RL_A)
    ReDim rlSame(1 To RL_N, 1 To RL_S, 1 To RL_A)
    ReDim behave(1 To RL_N, 1 To RL_S)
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
            For t = 1 To RL_N
                For s = 1 To RL_S
                    behave(t, s) = RL_DEFAULT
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
    ReDim out(1 To RL_S, 1 To RL_N)
    For s = 1 To RL_S
        For t = 1 To RL_N
            out(s, t) = pol(t, s)
        Next t
    Next s
    k = 0
    For s = 1 To RL_S
        If Mid(RL_LIVING, s, 1) = "1" Then k = k + 1
    Next s
    ReDim visits(1 To k, 1 To RL_N)
    k = 0
    For s = 1 To RL_S
        If Mid(RL_LIVING, s, 1) = "1" Then
            k = k + 1
            For t = 1 To RL_N
                visits(k, t) = PexRlVisits(t, s)
            Next t
        End If
    Next s
    With Worksheets(RL_SHEET)
        .Range(.Cells(RL_MAP_ROW, 2), .Cells(RL_MAP_ROW + RL_S - 1, 1 + RL_N)).Value = out
        .Range(.Cells(RL_VISIT_ROW, 2), .Cells(RL_VISIT_ROW + k - 1, 1 + RL_N)).Value = visits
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
    Worksheets(RL_SHEET).Cells(4, 2).Value = "The macro stopped: " & Err.Description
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

' Each strategy's cost, QALYs and transitions per cycle, the values at the
' start and the starting shares, from the sheet; the net benefit as pex_rl()
' computes it (willingness to pay times QALYs, less the cost) and each row of
' transitions summed in order, to draw from.
Private Sub PexRlRead()
    Dim v As Variant, w As Variant, a As Long, t As Long, s As Long, j As Long, r As Long
    ReDim rlP(1 To RL_A, 1 To RL_N, 1 To RL_S, 1 To RL_S)
    ReDim rlCum(1 To RL_A, 1 To RL_N, 1 To RL_S, 1 To RL_S)
    ReDim rlCost(1 To RL_A, 1 To RL_N, 1 To RL_S)
    ReDim rlQaly(1 To RL_A, 1 To RL_N, 1 To RL_S)
    ReDim rlNmb(1 To RL_A, 1 To RL_N, 1 To RL_S)
    ReDim rlCost0(1 To RL_A, 1 To RL_S)
    ReDim rlQaly0(1 To RL_A, 1 To RL_S)
    ReDim rlNmb0(1 To RL_A, 1 To RL_S)
    ReDim rlM0(1 To RL_S)
    With Worksheets(RL_SHEET)
        v = .Range(.Cells(RL_CQ_ROW, 3), .Cells(RL_CQ_ROW + RL_A * RL_N - 1, 2 + 2 * RL_S)).Value
        w = .Range(.Cells(RL_TR_ROW, 3), .Cells(RL_TR_ROW + RL_A * RL_N - 1, 2 + RL_S * RL_S)).Value
        For a = 1 To RL_A
            For t = 1 To RL_N
                r = (a - 1) * RL_N + t
                For s = 1 To RL_S
                    rlCost(a, t, s) = CDbl(v(r, s))
                    rlQaly(a, t, s) = CDbl(v(r, RL_S + s))
                    rlNmb(a, t, s) = rlWtp * rlQaly(a, t, s) - rlCost(a, t, s)
                    For j = 1 To RL_S
                        rlP(a, t, s, j) = CDbl(w(r, (s - 1) * RL_S + j))
                        If j = 1 Then
                            rlCum(a, t, s, j) = rlP(a, t, s, j)
                        Else
                            rlCum(a, t, s, j) = rlCum(a, t, s, j - 1) + rlP(a, t, s, j)
                        End If
                    Next j
                Next s
            Next t
        Next a
        v = .Range(.Cells(RL_START_ROW, 3), .Cells(RL_START_ROW + RL_A - 1, 2 + 2 * RL_S)).Value
        For a = 1 To RL_A
            For s = 1 To RL_S
                rlCost0(a, s) = CDbl(v(a, s))
                rlQaly0(a, s) = CDbl(v(a, RL_S + s))
                rlNmb0(a, s) = rlWtp * rlQaly0(a, s) - rlCost0(a, s)
            Next s
        Next a
        v = .Range(.Cells(RL_M0_ROW, 3), .Cells(RL_M0_ROW, 2 + RL_S)).Value
        For s = 1 To RL_S
            rlM0(s) = CDbl(v(1, s))
        Next s
    End With
End Sub

' One batch of n people choosing by pol (cycles x states), at random a share
' eps of the time: the visits and the moves to the next states, counted.
Private Sub PexRlSimulate(ByVal n As Long, pol() As Long, ByVal eps As Double)
    Dim s() As Long, s2() As Long, a() As Long, rd() As Boolean, ord() As Long, seen() As Boolean
    Dim i As Long, t As Long, k As Long, nu As Long, aa As Long
    ReDim s(1 To n)
    ReDim s2(1 To n)
    ReDim a(1 To n)
    ReDim rd(1 To n)
    ReDim ord(1 To RL_A)
    ReDim seen(1 To RL_A)
    PexSampleProb rlM0, RL_S, n, s
    For t = 1 To RL_N
        For i = 1 To n
            a(i) = pol(t, s(i))
        Next i
        For i = 1 To n
            rd(i) = PexUnif() < eps
        Next i
        For i = 1 To n
            If rd(i) Then a(i) = CLng(PexIndex(RL_A)) + 1
        Next i
        For i = 1 To n
            rlCnt(t, s(i), a(i)) = rlCnt(t, s(i), a(i)) + 1
        Next i
        If t = RL_N Then Exit For
        For k = 1 To RL_A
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
    u = PexUnif() * rlCum(a, t, s, RL_S)
    c = 1
    For j = 1 To RL_S
        If rlCum(a, t, s, j) < u Then c = c + 1
    Next j
    If c > RL_S Then c = RL_S
    PexRlDraw = c
End Function

Private Function PexRlGain(ByVal a As Long, ByVal t As Long, ByVal s As Long) As Double
    If t = 1 Then PexRlGain = rlNmb(a, t, s) + rlNmb0(a, s) Else PexRlGain = rlNmb(a, t, s)
End Function

' The learned values backward over the counts: the cycle's net benefit plus
' the mean value of the next states seen, where tried; a strategy the same
' choice as the default where its net benefit in the cycle is the default's
' and its next states pass the chi-squared test.
Private Sub PexRlSolve()
    Dim t As Long, s As Long, a As Long, j As Long, d As Long, v() As Double
    Dim acc As Double, top As Double, tried As Boolean, g1 As Double, g2 As Double, m As Double
    d = RL_DEFAULT
    ReDim v(1 To RL_S)
    For t = RL_N To 1 Step -1
        For s = 1 To RL_S
            For a = 1 To RL_A
                If rlCnt(t, s, a) > 0 Then
                    If t < RL_N Then
                        acc = 0
                        For j = 1 To RL_S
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
        For a = 1 To RL_A
            If a <> d Then
                For s = 1 To RL_S
                    If rlCnt(t, s, a) > 0 And rlCnt(t, s, d) > 0 Then
                        g1 = PexRlGain(a, t, s)
                        g2 = PexRlGain(d, t, s)
                        m = 1
                        If Abs(g1) > m Then m = Abs(g1)
                        If Abs(g2) > m Then m = Abs(g2)
                        If Not (Abs(g1 - g2) > 1E-12 * m) Then
                            If t = RL_N Then
                                rlSame(t, s, a) = True
                            Else
                                rlSame(t, s, a) = PexRlSameMoves(t, s, a, d)
                            End If
                        End If
                    End If
                Next s
            End If
        Next a
        For s = 1 To RL_S
            tried = False
            top = 0
            For a = 1 To RL_A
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
    For j = 1 To RL_S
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
    For j = 1 To RL_S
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
    d = RL_DEFAULT
    ReDim pol(1 To RL_N, 1 To RL_S)
    For t = 1 To RL_N
        For s = 1 To RL_S
            best = 1
            tried = rlCnt(t, s, 1) > 0
            If tried Then top = rlQ(t, s, 1)
            For a = 2 To RL_A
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
                For a = 1 To RL_A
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
    ReDim m(1 To RL_S)
    ReDim m2(1 To RL_S)
    c = 0
    q = 0
    For s = 1 To RL_S
        m(s) = rlM0(s)
        c = c + m(s) * rlCost0(pol(1, s), s)
        q = q + m(s) * rlQaly0(pol(1, s), s)
    Next s
    cost = c
    qaly = q
    For t = 1 To RL_N
        c = 0
        q = 0
        For s = 1 To RL_S
            c = c + m(s) * rlCost(pol(t, s), t, s)
            q = q + m(s) * rlQaly(pol(t, s), t, s)
        Next s
        cost = cost + c
        qaly = qaly + q
        For j = 1 To RL_S
            acc = 0
            For s = 1 To RL_S
                acc = acc + rlP(pol(t, s), t, s, j) * m(s)
            Next s
            m2(j) = acc
        Next j
        For j = 1 To RL_S
            m(j) = m2(j)
        Next j
    Next t
    PexRlValue = rlWtp * qaly - cost
End Function

Private Function PexRlVisits(ByVal t As Long, ByVal s As Long) As Double
    Dim a As Long, n As Double
    n = 0
    For a = 1 To RL_A
        n = n + rlCnt(t, s, a)
    Next a
    PexRlVisits = n
End Function
)---"
