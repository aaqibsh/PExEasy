# The live workbook's threshold analysis (D384, stage 9c): a result of
# pex_threshold() found again, the curve by a data table in a cohort model
# and every value by the macro in a simulation, and the thresholds by the
# macro PEX_RunThreshold, which refines each change of sign as R's uniroot()
# does (R_zeroin2(), Brent's method).

# The sheet Live threshold: the cell thr_x, which gives the parameter its
# value on Live parameters (its input, a formula, which the curve's data table
# or the macro replaces); the analysis's threshold
# (thr_wtp); the net benefit of the intervention against the comparator at
# it, on Live results; the curve, the net benefit at each value of the grid
# (a data table in a cohort model, PExEasy's values until it is recalculated)
# with where a straight line between two values crosses 0; and the
# thresholds, PExEasy's until the macro finds them again. Gives what Live
# parameters and the macro need.
.pex_xl_threshold <- function(model, prep, wb, base, th, outputs, fixed = FALSE) {
  strategies <- prep$strategies
  ii <- match(th$intervention, strategies)
  ic <- match(th$comparator, strategies)
  x <- th$curve$value
  f <- th$curve$inmb
  n <- length(x)
  st <- .pex_xl_style
  sh <- .pex_xl_new(wb, "Live threshold", paste(
    "Live: the threshold analysis of one parameter, the net benefit over its range and the",
    "values where it is 0, found by the macro PEX_RunThreshold as pex_threshold() finds them."))
  .pex_xl_heading(sh, "Live threshold", c(
    paste0("The net benefit of ", th$intervention, " against ", th$comparator, " at each value of ",
           th$parameter, ", the other parameters at their values, as pex_threshold() runs it."),
    if (fixed) {
      paste("The macro PEX_RunThreshold runs the simulation at each value, with the base case's",
            "random numbers, and refines each change of sign as R's uniroot() does, to a",
            "millionth of the range, a run at each step.")
    } else {
      paste("The curve is a data table (in Excel, press F9 to recalculate it after a change); the",
            "macro PEX_RunThreshold finds the thresholds again, refining each change of sign as",
            "R's uniroot() does, to 1e-14 of the range.")
    }))
  bold <- st[["bold"]]
  .pex_xl_put(sh, 5:7, 1L, style = bold, txt = c(
    paste(th$parameter, "in a run (its input outside the curve)"), "Threshold of the analysis",
    paste0("Net benefit of ", th$intervention, " against ", th$comparator)))
  j <- match(th$parameter, model$parameters$name)
  par_ref <- paste0(.pex_xl_sheet_name(base$par_sheet$name), "!$C$", base$rows[j])
  .pex_xl_put(sh, 5L, 2L, num = model$parameters$value[j], formula = par_ref)
  .pex_xl_put(sh, 6L, 2L, num = th$wtp, style = st[["input"]])
  .pex_xl_add_name(wb, "thr_x", sh$name, 5L, 2L)
  .pex_xl_add_name(wb, "thr_wtp", sh$name, 6L, 2L)
  inmb <- paste0("thr_wtp*(", outputs$qaly[ii], "-", outputs$qaly[ic], ")-(", outputs$cost[ii],
                 "-", outputs$cost[ic], ")")
  .pex_xl_put(sh, 7L, 2L, num = th$base$inmb, style = st[["money"]], formula = inmb)
  head <- 9L
  frow <- head + 1L
  rows <- frow + seq_len(n)
  .pex_xl_put(sh, head, 1:3, style = st[["header"]], txt = c(
    paste("Value of", th$parameter), paste("Net benefit of", th$intervention),
    "Zero between this value and the next, by a straight line"))
  .pex_xl_put(sh, frow, 1L, txt = "At its value", style = st[["note"]])
  .pex_xl_put(sh, frow, 2L, num = th$base$inmb, formula = "B7", style = st[["money"]])
  .pex_xl_put(sh, rows, 1L, num = x, style = st[["input"]])
  .pex_xl_put(sh, rows, 2L, num = f, style = st[["money"]])
  k <- seq_len(n - 1L)
  line <- ifelse(f[k] * f[k + 1L] < 0, x[k] - f[k] * (x[k + 1L] - x[k]) / (f[k + 1L] - f[k]),
                 NA_real_)
  r1 <- rows[k]
  r2 <- rows[k + 1L]
  .pex_xl_put(sh, r1, 3L, num = line, txt = ifelse(is.na(line), "", NA_character_),
              formula = paste0("IF(B", r1, "*B", r2, "<0,A", r1, "-B", r1, "*(A", r2, "-A", r1,
                               ")/(B", r2, "-B", r1, "),\"\")"))
  sh$tables <- if (!fixed) {
    list(list(row = min(rows), col = 2L, r1 = "B5",
              ref = paste0("B", min(rows), ":B", max(rows))))
  } else {
    list()
  }
  # The thresholds: PExEasy's until the macro finds them again (at most one
  # for each value and each change of sign between two).
  tr <- max(rows) + 2L
  .pex_xl_put(sh, tr, 1:2, style = st[["header"]],
              txt = c("Thresholds", paste("Value of", th$parameter)))
  status <- tr + 1L
  .pex_xl_put(sh, status, 1L, style = st[["note"]], txt = paste(
    "PExEasy's thresholds, as written; run PEX_RunThreshold to find them again in this",
    "workbook."))
  out <- status + 1L
  if (length(th$thresholds) > 0L) {
    .pex_xl_put(sh, out + seq_along(th$thresholds) - 1L, 2L, num = th$thresholds,
                style = st[["result"]])
  }
  sh$widths <- c(44, 18, 24)
  list(sheet = sh$name, j = j, n = n, grid = min(rows), out = out,
       status = paste0("A", status), ii = ii, ic = ic, xf = paste0("=", par_ref),
       xref = paste0(.pex_xl_sheet_name(sh$name), "!$B$5"))
}

# The macro's PexThresholdInfo (stage 9c): where PEX_RunThreshold finds the
# grid (`lay`, from .pex_xl_threshold(), NULL for none) and puts its results.
.pex_vb_threshold_info <- function(lay, sim) {
  c("Private Sub PexThresholdInfo()", if (is.null(lay)) "    gThrN = 0" else paste0(
    "    ", c("gThrN", "gThrSheet", "gThrGrid", "gThrOut", "gThrStatus", "gThrTolF", "gThrI",
             "gThrC", "gThrXCell", "gThrFCell", "gThrWtpCell", "gThrXFormula"), " = ",
    c(lay$n, .pex_vb_str(lay$sheet), lay$grid, lay$out, .pex_vb_str(lay$status),
      if (sim) "0.000001" else "1E-14", lay$ii, lay$ic, .pex_vb_str("B5"), .pex_vb_str("B7"),
      .pex_vb_str("B6"), .pex_vb_str(lay$xf))), "End Sub", "")
}

# The globals of the threshold's macro, in a simulation's module (with the
# engine's) and at the top of a cohort model's module PExEasyThreshold.
.pex_vba_threshold_globals <- c(
  "' Stage 9c: the threshold analysis run by the macro (PexThresholdInfo): the",
  "' grid's size, sheet and first row, the first row of the thresholds, the cell",
  "' of the status, the tolerance as a share of the range, the intervention and",
  "' comparator, and the cells thr_x, the net benefit and thr_wtp.",
  "Private gThrN As Long", "Private gThrSheet As String", "Private gThrGrid As Long",
  "Private gThrOut As Long", "Private gThrStatus As String", "Private gThrTolF As Double",
  "Private gThrI As Long", "Private gThrC As Long", "Private gThrXCell As String",
  "Private gThrFCell As String", "Private gThrWtpCell As String",
  "Private gThrXFormula As String")

# The net benefit of the intervention against the comparator at a value of
# the parameter: a cohort model's from its formulas, recalculated; a
# simulation's from a run of the macro with the base case's random numbers.
.pex_vba_threshold_f <- list(cohort = r"---(
Private Function PexThrF(ByVal x As Double) As Double
    With Worksheets(gThrSheet)
        .Range(gThrXCell).Value = x
        Application.Calculate
        PexThrF = CDbl(.Range(gThrFCell).Value)
    End With
End Function
)---", sim = r"---(
Private Function PexThrF(ByVal x As Double) As Double
    Dim res() As Variant, p As Long, r As Long, wtp As Double
    Dim ci As Double, cc As Double, qi As Double, qc As Double
    Worksheets(gThrSheet).Range(gThrXCell).Value = x
    Application.Calculate
    PexRunAll res
    wtp = CDbl(Worksheets(gThrSheet).Range(gThrWtpCell).Value)
    For p = 1 To PEX_N_PATIENTS
        r = (gThrI - 1) * PEX_N_PATIENTS + p
        ci = ci + res(r, 3)
        qi = qi + res(r, 4)
        r = (gThrC - 1) * PEX_N_PATIENTS + p
        cc = cc + res(r, 3)
        qc = qc + res(r, 4)
    Next p
    PexThrF = wtp * (qi / PEX_N_PATIENTS - qc / PEX_N_PATIENTS) - _
        (ci / PEX_N_PATIENTS - cc / PEX_N_PATIENTS)
End Function
)---")

# The threshold's macro (stage 9c): PEX_RunThreshold, as pex_threshold()
# finds the thresholds, and R's R_zeroin2() (src/library/stats/src/zeroin.c),
# step for step, as uniroot() calls it (at most 1,000 iterations).
.pex_vba_threshold_code <- r"---(
' The threshold analysis run by the macro (stage 9c), as pex_threshold() runs
' it: the net benefit at each value of the grid on Live threshold, the values
' where it is 0 (unless it is 0 at all of them), and each change of its sign
' between two values refined as R's uniroot() refines it; the thresholds,
' sorted, go below the grid.
Public Sub PEX_RunThreshold()
    Dim x() As Double, f() As Double, roots() As Double, k As Long, m As Long, i As Long
    Dim tol As Double, allzero As Boolean, t0 As Double, msg As String, tmp As Double
    On Error GoTo Failed
    PexThresholdInfo
    If gThrN = 0 Then
        PexThrStatus "The workbook has no threshold analysis to run again."
        Exit Sub
    End If
    t0 = Timer
    PexThrQuiet True
    ReDim x(1 To gThrN)
    ReDim f(1 To gThrN)
    ReDim roots(1 To 2 * gThrN)
    For k = 1 To gThrN
        x(k) = CDbl(Worksheets(gThrSheet).Cells(gThrGrid + k - 1, 1).Value)
    Next k
    For k = 1 To gThrN
        f(k) = PexThrF(x(k))
    Next k
    tol = (x(gThrN) - x(1)) * gThrTolF
    allzero = True
    For k = 1 To gThrN
        If f(k) <> 0 Then allzero = False
    Next k
    m = 0
    If Not allzero Then
        For k = 1 To gThrN
            If f(k) = 0 Then
                m = m + 1
                roots(m) = x(k)
            End If
        Next k
    End If
    For k = 1 To gThrN - 1
        If PexThrSign(f(k)) * PexThrSign(f(k + 1)) < 0 Then
            m = m + 1
            roots(m) = PexZeroin(x(k), x(k + 1), f(k), f(k + 1), tol)
        End If
    Next k
    For k = 2 To m
        tmp = roots(k)
        i = k - 1
        Do While i >= 1
            If roots(i) <= tmp Then Exit Do
            roots(i + 1) = roots(i)
            i = i - 1
        Loop
        roots(i + 1) = tmp
    Next k
    With Worksheets(gThrSheet)
        .Range(gThrXCell).Formula = gThrXFormula
        For k = 1 To 2 * gThrN
            If k <= m Then
                .Cells(gThrOut + k - 1, 2).Value = roots(k)
            Else
                .Cells(gThrOut + k - 1, 2).ClearContents
            End If
        Next k
    End With
    PexThrDone Timer - t0
    PexThrStatus "Found by the macro on " & CStr(Now) & " in " & _
        CStr(Int((Timer - t0) * 10 + 0.5) / 10) & " seconds: " & m & " threshold(s)."
    PexThrQuiet False
    Exit Sub
Failed:
    msg = Err.Description
    On Error Resume Next
    Worksheets(gThrSheet).Range(gThrXCell).Formula = gThrXFormula
    PexThrQuiet False
    PexThrStatus "The macro stopped: " & msg
End Sub

Private Function PexThrSign(ByVal v As Double) As Long
    If v > 0 Then
        PexThrSign = 1
    ElseIf v < 0 Then
        PexThrSign = -1
    Else
        PexThrSign = 0
    End If
End Function

Private Sub PexThrStatus(ByVal msg As String)
    On Error Resume Next
    Worksheets(gThrSheet).Range(gThrStatus).Value = msg
End Sub

' R's R_zeroin2(): the root of PexThrF between ax and bx (fa and fb its values
' there, of opposite signs) to the tolerance tol, by Brent's method, as R
' steps it.
Private Function PexZeroin(ByVal ax As Double, ByVal bx As Double, ByVal fa As Double, _
        ByVal fb As Double, ByVal tol As Double) As Double
    Const EPS As Double = 2.220446049250313E-16
    Dim a As Double, b As Double, c As Double, fc As Double, maxit As Long
    Dim prev_step As Double, tol_act As Double, p As Double, q As Double, new_step As Double
    Dim t1 As Double, cb As Double, t2 As Double
    a = ax
    b = bx
    c = a
    fc = fa
    maxit = 1001
    If fa = 0 Then
        PexZeroin = a
        Exit Function
    End If
    If fb = 0 Then
        PexZeroin = b
        Exit Function
    End If
    Do While maxit > 0
        maxit = maxit - 1
        prev_step = b - a
        If Abs(fc) < Abs(fb) Then
            a = b
            b = c
            c = a
            fa = fb
            fb = fc
            fc = fa
        End If
        tol_act = 2 * EPS * Abs(b) + tol / 2
        new_step = (c - b) / 2
        If Abs(new_step) <= tol_act Or fb = 0 Then
            PexZeroin = b
            Exit Function
        End If
        If Abs(prev_step) >= tol_act And Abs(fa) > Abs(fb) Then
            cb = c - b
            If a = c Then
                t1 = fb / fa
                p = cb * t1
                q = 1 - t1
            Else
                q = fa / fc
                t1 = fb / fc
                t2 = fb / fa
                p = t2 * (cb * q * (q - t1) - (b - a) * (t1 - 1))
                q = (q - 1) * (t1 - 1) * (t2 - 1)
            End If
            If p > 0 Then
                q = -q
            Else
                p = -p
            End If
            If p < (0.75 * cb * q - Abs(tol_act * q) / 2) And p < Abs(prev_step * q / 2) Then
                new_step = p / q
            End If
        End If
        If Abs(new_step) < tol_act Then
            If new_step > 0 Then
                new_step = tol_act
            Else
                new_step = -tol_act
            End If
        End If
        a = b
        fa = fb
        b = b + new_step
        fb = PexThrF(b)
        If (fb > 0 And fc > 0) Or (fb < 0 And fc < 0) Then
            c = a
            fc = fa
        End If
    Loop
    PexZeroin = b
End Function
)---"

# The parts that differ: a simulation's macro runs its base case at the end
# for the sheet Simulation and uses the engine's quiet mode; a cohort model's
# recalculates.
.pex_vba_threshold_ends <- list(cohort = r"---(
Private Sub PexThrDone(ByVal seconds As Double)
    Application.Calculate
End Sub

Private Sub PexThrQuiet(ByVal quiet As Boolean)
    On Error Resume Next
    Application.ScreenUpdating = Not quiet
End Sub
)---", sim = r"---(
Private Sub PexThrDone(ByVal seconds As Double)
    Dim res() As Variant
    Application.Calculate
    PexRunAll res
    PexWrite res, seconds
End Sub

Private Sub PexThrQuiet(ByVal quiet As Boolean)
    PexQuiet quiet
End Sub
)---")

# The code of the threshold's macro: a cohort model's module PExEasyThreshold
# (`sim` FALSE), whole, or the procedures a simulation's module adds.
.pex_vba_threshold <- function(lay, sim) {
  kind <- if (sim) "sim" else "cohort"
  code <- paste(.pex_vba_threshold_code, .pex_vba_threshold_f[[kind]],
                .pex_vba_threshold_ends[[kind]], sep = "\n")
  body <- c(.pex_vb_threshold_info(lay, sim), strsplit(code, "\n", fixed = TRUE)[[1L]])
  if (sim) return(body)
  c("Option Explicit", "", .pex_vba_threshold_globals, "", body)
}
