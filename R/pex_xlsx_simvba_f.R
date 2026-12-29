# The fixed part of the simulation macro (D384, stage 6): the engine of
# PEX_RunSimulation, the functions of formulas computed as R computes them and
# the vectors, in VBA. .pex_vb_model() writes the model's part, which these
# procedures call. R's pnorm() and qnorm() are written as R's nmath computes
# them (W. J. Cody's and M. J. Wichura's algorithms), WARDEN's conditional
# quantiles and luck_adj() as its C++ computes them (inst/COPYRIGHTS).

.pex_vba_sim_head <- r"---(
' PExEasy's simulation macro (D384): PEX_RunSimulation runs the model's
' patient-level simulation as PExEasy runs it, with WARDEN's event queue,
' reactions and discounting, and writes each patient's results and their means
' on the sheet Simulation. The random numbers come from the sheet Random
' numbers, which holds every number PExEasy's run drew: while a draw's
' parameters are those of that run, the macro uses the number drawn, so the
' results are PExEasy's. When an input changes a draw's parameters, the macro
' makes the draw from the number's standard value (its place in its
' distribution), as R makes most draws; draws past the recorded ones come from
' the macro's own generator, so those patients differ from PExEasy's.

Private Const PEX_INF As Double = 1E+300
Private Const PEX_MAX_EVENTS As Long = 100000

Private gPatient As Long
Private gStrategy As Long
Private gTime As Double
Private gPrevTime As Double
Private gEnd As Boolean
Private gEvTime() As Double
Private gEvOn() As Boolean
Private gRowTime() As Double
Private gRowVal() As Double
Private gNRows As Long
Private gOutKind() As Long
Private gOutInstant() As Boolean
Private gOutWeight() As Double
Private gDrc As Double
Private gDrq As Double
Private gTot(1 To 6) As Double
Private gD As Variant
Private gFirst() As Long
Private gLast() As Long
Private gRow As Long
Private gRowEnd As Long
Private gReplayed As Long
Private gChanged As Long
Private gOwn As Long
Private gWH1 As Long
Private gWH2 As Long
Private gWH3 As Long
)---"

.pex_vba_sim_engine <- r"---(
' The run -------------------------------------------------------------------

Public Sub PEX_RunSimulation()
    Dim res() As Variant, p As Long, s As Long, r As Long, k As Long, t0 As Double
    Dim msg As String
    On Error GoTo Failed
    t0 = Timer
    PexQuiet True
    PexModelInfo
    PexReadInputs
    PexLoadDraws
    gReplayed = 0
    gChanged = 0
    gOwn = 0
    ReDim res(1 To PEX_N_PATIENTS * PEX_N_STRATEGIES, 1 To 8 + PEX_N_KEPT)
    ReDim gEvTime(1 To PEX_N_EVENTS)
    ReDim gEvOn(1 To PEX_N_EVENTS)
    ReDim gRowTime(1 To 64)
    ReDim gRowVal(1 To PEX_N_OUTCOMES + 1, 1 To 64)
    gPatient = 0
    gStrategy = 0
    PexGroup 0, 0
    PexRunItems
    PexSaveRun
    For p = 1 To PEX_N_PATIENTS
        gPatient = p
        gStrategy = 0
        PexRestoreRun
        PexGroup p, 0
        PexPatientItems
        PexSavePatient
        For s = 1 To PEX_N_STRATEGIES
            gStrategy = s
            PexRestorePatient
            PexGroup p, s
            PexRunStrategy
            r = (s - 1) * PEX_N_PATIENTS + p
            res(r, 1) = PexStrategyName(s)
            res(r, 2) = p
            For k = 1 To 6
                res(r, 2 + k) = gTot(k)
            Next k
            For k = 1 To PEX_N_KEPT
                res(r, 8 + k) = PexKept(k)
            Next k
        Next s
    Next p
    PexWrite res, Timer - t0
    PexQuiet False
    Exit Sub
Failed:
    msg = Err.Description
    If gPatient > 0 Then
        msg = msg & " (patient " & gPatient
        If gStrategy > 0 Then msg = msg & ", strategy " & PexStrategyName(gStrategy)
        If gNRows > 0 Then msg = msg & ", time " & CStr(gTime)
        msg = msg & ")"
    End If
    PexQuiet False
    PexFailed msg
End Sub

' One patient in one strategy: the strategy's items, the start, the events in
' the order of their times (ties in the order of the events' list), and the
' discounted totals of the outcomes from event to event.
Private Sub PexRunStrategy()
    Dim ev As Long, k As Long, t As Double, n As Long, finite As Boolean
    For k = 1 To PEX_N_EVENTS
        gEvTime(k) = PEX_INF
        gEvOn(k) = False
    Next k
    gTime = 0
    gPrevTime = 0
    gNRows = 0
    PexStrategyItems
    PexStart
    finite = False
    For k = 1 To PEX_N_EVENTS
        gEvOn(k) = True
        If gEvTime(k) < PEX_INF Then finite = True
    Next k
    If Not finite Then
        PexStop "no event of this patient has a finite time; schedule an event that every " & _
            "patient has, such as death"
    End If
    n = 0
    Do
        ev = PexNextEvent()
        If ev = 0 Then Exit Do
        t = gEvTime(ev)
        If t >= PEX_INF Then Exit Do
        gEvOn(ev) = False
        If t < gTime Then
            PexStop "the time of event '" & PexEventName(ev) & "', " & CStr(t) & _
                ", is before the time of the previous event, " & CStr(gTime)
        End If
        n = n + 1
        If n > PEX_MAX_EVENTS Then
            PexStop "a patient had more than " & PEX_MAX_EVENTS & " events in a strategy"
        End If
        gPrevTime = gTime
        gTime = t
        gEnd = False
        PexResetInstant
        PexReact ev
        gNRows = gNRows + 1
        If gNRows > UBound(gRowTime) Then
            ReDim Preserve gRowTime(1 To 2 * gNRows)
            ReDim Preserve gRowVal(1 To PEX_N_OUTCOMES + 1, 1 To 2 * gNRows)
        End If
        gRowTime(gNRows) = gTime
        PexOutcomes gNRows
        If gEnd Then Exit Do
    Loop
    PexTotals
End Sub

' The pending event that comes next: the earliest, the first in the events'
' list among those at the same time; 0 when none is pending.
Private Function PexNextEvent() As Long
    Dim k As Long, best As Long
    best = 0
    For k = 1 To PEX_N_EVENTS
        If gEvOn(k) Then
            If best = 0 Then
                best = k
            ElseIf gEvTime(k) < gEvTime(best) Then
                best = k
            End If
        End If
    Next k
    PexNextEvent = best
End Function

' The discounted and undiscounted totals of a patient in a strategy (gTot:
' costs, QALYs, life years, then the same undiscounted), from the values of
' the outcomes after each event: ongoing values count from the event to the
' next (the last event counts for no time), instant values at the event.
Private Sub PexTotals()
    Dim j As Long, k As Long, t0 As Double, t1 As Double, v As Double
    Dim d As Double, u As Double, rate As Double, lr As Double, lc As Double, lq As Double
    For k = 1 To 6
        gTot(k) = 0
    Next k
    lc = PexLog1p(gDrc)
    lq = PexLog1p(gDrq)
    For j = 1 To gNRows
        t0 = gRowTime(j)
        If j < gNRows Then t1 = gRowTime(j + 1) Else t1 = t0
        For k = 1 To PEX_N_OUTCOMES
            v = gRowVal(k, j)
            If gOutKind(k) = 1 Then
                rate = gDrc
                lr = lc
            Else
                rate = gDrq
                lr = lq
            End If
            If gOutInstant(k) Then
                d = v * (1 + rate) ^ (-t0)
                u = v
            Else
                d = PexOngoing(rate, lr, t0, t1, v)
                u = v * (t1 - t0)
            End If
            If gOutKind(k) = 1 Then
                gTot(1) = gTot(1) + gOutWeight(k) * d
                gTot(4) = gTot(4) + gOutWeight(k) * u
            ElseIf gOutKind(k) = 2 Then
                gTot(2) = gTot(2) + d
                gTot(5) = gTot(5) + u
            End If
        Next k
        gTot(3) = gTot(3) + PexOngoing(gDrq, lq, t0, t1, 1)
        gTot(6) = gTot(6) + (t1 - t0)
    Next j
End Sub

' WARDEN's continuous discounting of a value counted from t0 to t1.
Private Function PexOngoing(ByVal rate As Double, ByVal lr As Double, ByVal t0 As Double, _
        ByVal t1 As Double, ByVal v As Double) As Double
    If rate = 0 Then
        PexOngoing = v * (t1 - t0)
    Else
        PexOngoing = (v / (-lr)) * (Exp(-lr * t1) - Exp(-lr * t0))
    End If
End Function

' The queue: schedule, change a pending event's time, remove, read ----------

Private Sub PexSchedule(ByVal ev As Long, ByVal t As Variant)
    gEvTime(ev) = PexTimeOf(t, ev)
    gEvOn(ev) = True
End Sub

Private Sub PexChangeTime(ByVal ev As Long, ByVal t As Variant)
    Dim v As Double
    v = PexTimeOf(t, ev)
    If gEvOn(ev) Then gEvTime(ev) = v
End Sub

Private Sub PexRemove(ByVal ev As Long)
    gEvOn(ev) = False
End Sub

' A time the start gives an event (the last such row gives it).
Private Sub PexStartTime(ByVal ev As Long, ByVal t As Variant)
    gEvTime(ev) = PexTimeOf(t, ev)
End Sub

Private Function PexTimeOf(ByVal t As Variant, ByVal ev As Long) As Double
    If IsArray(t) Or IsNull(t) Or IsEmpty(t) Or VarType(t) = vbString Then
        PexStop "the time of event '" & PexEventName(ev) & "' must be one number, not " & _
            PexText(t)
    End If
    If t >= PEX_INF Then PexTimeOf = PEX_INF Else PexTimeOf = CDbl(t)
End Function

Private Function PexGetEvent(ByVal ev As Long) As Double
    If Not gEvOn(ev) Then
        PexStop "get_event(""" & PexEventName(ev) & """): the event is not pending"
    End If
    PexGetEvent = gEvTime(ev)
End Function

Private Function PexHasEvent(ByVal ev As Long, ByVal excludeInf As Variant) As Double
    PexHasEvent = 0
    If gEvOn(ev) Then
        If PexIsTrue(excludeInf) And gEvTime(ev) >= PEX_INF Then Exit Function
        PexHasEvent = 1
    End If
End Function

Private Function PexNextEventTime() As Double
    Dim ev As Long
    ev = PexNextEvent()
    If ev = 0 Then PexStop "next_event_time(): no event is pending"
    PexNextEventTime = gEvTime(ev)
End Function

' The recorded random numbers -------------------------------------------------

' The sheet Random numbers in memory, and the rows of each patient (0 for the
' run's items) and strategy (0 for the patient's items).
Private Sub PexLoadDraws()
    Dim r As Long, p As Long, s As Long
    ReDim gFirst(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES)
    ReDim gLast(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES)
    For p = 0 To PEX_N_PATIENTS
        For s = 0 To PEX_N_STRATEGIES
            gFirst(p, s) = 1
            gLast(p, s) = 0
        Next s
    Next p
    If PEX_N_DRAWS = 0 Then Exit Sub
    gD = Worksheets(PEX_DRAW_SHEET).Range("A" & PEX_DRAW_ROW & ":K" & _
        (PEX_DRAW_ROW + PEX_N_DRAWS - 1)).Value
    For r = 1 To PEX_N_DRAWS
        If IsEmpty(gD(r, 1)) Then p = 0 Else p = CLng(gD(r, 1))
        If IsEmpty(gD(r, 2)) Then s = 0 Else s = PexStrategyIndex(CStr(gD(r, 2)))
        If p < 0 Or p > PEX_N_PATIENTS Or s < 0 Then
            PexStop "row " & (PEX_DRAW_ROW + r - 1) & " of the sheet " & PEX_DRAW_SHEET & _
                " names no patient and strategy of the model"
        End If
        If gLast(p, s) = 0 Then gFirst(p, s) = r
        gLast(p, s) = r
    Next r
End Sub

' The draws of patient p (0 for the run) in strategy s (0 for the patient's
' items) come next; the macro's own generator starts from the pair.
Private Sub PexGroup(ByVal p As Long, ByVal s As Long)
    gRow = gFirst(p, s)
    gRowEnd = gLast(p, s)
    gWH1 = 1 + (7 * p + 13 * s) Mod 30268
    gWH2 = 1 + (11 * p + 17 * s + 101) Mod 30306
    gWH3 = 1 + (19 * p + 23 * s + 1009) Mod 30322
End Sub

' A draw of n values by fn with the parameters a1 to a3 (each one value, or one
' for each value).
Private Function PexDraw(ByVal fn As String, ByVal kind As String, ByVal n As Variant, _
        ByVal a1 As Variant, ByVal a2 As Variant, ByVal a3 As Variant) As Variant
    Dim cnt As Long, k As Long, row As Long, same As Boolean, out() As Variant
    Dim p1 As Double, p2 As Double, p3 As Double
    cnt = PexCount(n, fn)
    If cnt = 0 Then
        PexDraw = PexNone()
        Exit Function
    End If
    same = PexRecorded(fn, cnt)
    ReDim out(1 To cnt)
    For k = 1 To cnt
        p1 = PexNth(a1, k)
        p2 = PexNth(a2, k)
        p3 = PexNth(a3, k)
        If same Then
            row = gRow + k - 1
            If PexSame(gD(row, 6), p1) And PexSame(gD(row, 7), p2) And _
                    PexSame(gD(row, 8), p3) Then
                out(k) = CDbl(gD(row, 9))
                gReplayed = gReplayed + 1
            Else
                out(k) = PexValue(fn, CDbl(gD(row, 10)), p1, p2)
                gChanged = gChanged + 1
            End If
        Else
            out(k) = PexValue(fn, PexNextStandard(kind), p1, p2)
        End If
    Next k
    If same Then gRow = gRow + cnt
    If cnt = 1 Then PexDraw = out(1) Else PexDraw = out
End Function

' sample.int(n, size, replace): the recorded values while n, size and replace
' are those of PExEasy's run, else a partial shuffle (R's) driven by the
' standard values.
Private Function PexSampleInt(ByVal n As Variant, ByVal size As Variant, _
        ByVal repl As Variant) As Variant
    Dim nn As Long, cnt As Long, k As Long, j As Long, m As Long, same As Boolean
    Dim r As Boolean, out() As Variant, x() As Long, u As Double
    nn = PexCount(n, "sample.int")
    If IsMissing(size) Then cnt = nn Else cnt = PexCount(size, "sample.int")
    r = PexIsTrue(repl)
    If cnt = 0 Then
        PexSampleInt = PexNone()
        Exit Function
    End If
    If Not r And cnt > nn Then
        PexStop "sample.int(): cannot take a sample larger than the population when " & _
            "replace = FALSE"
    End If
    same = PexRecorded("sample.int", cnt)
    If same Then
        same = PexSame(gD(gRow, 6), nn) And PexSame(gD(gRow, 7), cnt) And _
            PexSame(gD(gRow, 8), -CDbl(r))
    End If
    ReDim out(1 To cnt)
    If same Then
        For k = 1 To cnt
            out(k) = CDbl(gD(gRow + k - 1, 9))
        Next k
        gRow = gRow + cnt
        gReplayed = gReplayed + cnt
    Else
        If Not r Then
            ReDim x(0 To nn - 1)
            For j = 0 To nn - 1
                x(j) = j
            Next j
        End If
        m = nn
        For k = 1 To cnt
            u = PexNextStandard("u")
            j = Int(u * m)
            If j >= m Then j = m - 1
            If r Then
                out(k) = CDbl(j + 1)
            Else
                out(k) = CDbl(x(j) + 1)
                x(j) = x(m - 1)
                m = m - 1
            End If
        Next k
    End If
    If cnt = 1 Then PexSampleInt = out(1) Else PexSampleInt = out
End Function

' Whether the next recorded draw of the group is a draw of cnt values by fn.
Private Function PexRecorded(ByVal fn As String, ByVal cnt As Long) As Boolean
    PexRecorded = False
    If gRow + cnt - 1 > gRowEnd Then Exit Function
    If CStr(gD(gRow, 4)) <> fn Then Exit Function
    If CLng(gD(gRow, 5)) <> cnt Then Exit Function
    PexRecorded = True
End Function

Private Function PexSame(ByVal recorded As Variant, ByVal v As Double) As Boolean
    Dim x As Double
    If IsEmpty(recorded) Then x = 0 Else x = CDbl(recorded)
    If x = v Then
        PexSame = True
    Else
        PexSame = Abs(x - v) <= 0.000000000001 * PexMax2(Abs(x), Abs(v))
    End If
End Function

' The next standard value of the group, as one of kind `kind`: the next
' recorded row's, else the macro's own.
Private Function PexNextStandard(ByVal kind As String) As Double
    Dim k0 As String
    If gRow <= gRowEnd Then
        k0 = CStr(gD(gRow, 11))
        If k0 = kind Then
            PexNextStandard = CDbl(gD(gRow, 10))
        Else
            PexNextStandard = PexFromUniform(kind, PexToUniform(k0, CDbl(gD(gRow, 10))))
        End If
        gRow = gRow + 1
        gChanged = gChanged + 1
    Else
        PexNextStandard = PexFromUniform(kind, PexOwnUniform())
        gOwn = gOwn + 1
    End If
End Function

Private Function PexToUniform(ByVal kind As String, ByVal s As Double) As Double
    Select Case kind
        Case "z"
            PexToUniform = PexPnorm(s, 0, 1, 1, 0)
        Case "h"
            PexToUniform = -PexExpm1(-s)
        Case "l"
            PexToUniform = 1 / (1 + Exp(-s))
        Case Else
            PexToUniform = s
    End Select
End Function

Private Function PexFromUniform(ByVal kind As String, ByVal u As Double) As Double
    Select Case kind
        Case "z"
            PexFromUniform = PexQnorm(u, 0, 1, 1, 0)
        Case "h"
            PexFromUniform = -PexLog1p(-u)
        Case "l"
            PexFromUniform = Log(u / (1 - u))
        Case Else
            PexFromUniform = u
    End Select
End Function

' The value a draw by fn with parameters p1 and p2 gives from a standard value.
Private Function PexValue(ByVal fn As String, ByVal s As Double, ByVal p1 As Double, _
        ByVal p2 As Double) As Double
    Select Case fn
        Case "runif"
            PexValue = p1 + (p2 - p1) * s
        Case "rnorm", "draw_tte norm", "rlogis"
            PexValue = p1 + p2 * s
        Case "rlnorm", "draw_tte lnorm"
            PexValue = Exp(p1 + p2 * s)
        Case "rexp", "draw_tte exp"
            PexValue = s / p1
        Case "rweibull", "draw_tte weibull"
            PexValue = p2 * s ^ (1 / p1)
        Case "rweibullPH", "draw_tte weibullPH"
            PexValue = (s / p2) ^ (1 / p1)
        Case "rgompertz", "draw_tte gompertz"
            If p1 = 0 Then
                PexValue = s / p2
            ElseIf p1 * s / p2 <= -1 Then
                PexValue = PEX_INF
            Else
                PexValue = PexLog1p(p1 * s / p2) / p1
            End If
        Case "rllogis", "draw_tte llogis"
            PexValue = p2 * PexExpm1(s) ^ (1 / p1)
        Case "rbinom"
            PexValue = PexQBinom(s, p1, p2)
        Case "rpois"
            PexValue = PexQPois(s, p1)
        Case Else
            PexStop fn & "(): an input changed its parameters, and the macro makes this draw " & _
                "only with PExEasy's; write the workbook again from PExEasy"
    End Select
End Function

' The macro's own uniforms (Wichmann and Hill's generator).
Private Function PexOwnUniform() As Double
    Dim u As Double
    gWH1 = (171 * gWH1) Mod 30269
    gWH2 = (172 * gWH2) Mod 30307
    gWH3 = (170 * gWH3) Mod 30323
    u = gWH1 / 30269.0 + gWH2 / 30307.0 + gWH3 / 30323.0
    u = u - Int(u)
    If u <= 0 Then u = 0.5
    PexOwnUniform = u
End Function

Private Function PexQBinom(ByVal u As Double, ByVal size As Double, ByVal prob As Double) As Double
    Dim x As Double, f As Double, cdf As Double
    If prob <= 0 Then
        PexQBinom = 0
        Exit Function
    End If
    If prob >= 1 Then
        PexQBinom = size
        Exit Function
    End If
    x = 0
    f = (1 - prob) ^ size
    cdf = f
    Do While cdf < u And x < size
        x = x + 1
        f = f * (size - x + 1) / x * prob / (1 - prob)
        cdf = cdf + f
    Loop
    PexQBinom = x
End Function

Private Function PexQPois(ByVal u As Double, ByVal lambda As Double) As Double
    Dim x As Double, f As Double, cdf As Double
    If lambda <= 0 Then
        PexQPois = 0
        Exit Function
    End If
    If lambda > 700 Then PexStop "rpois(): the macro redraws a Poisson count of a mean up to 700"
    x = 0
    f = Exp(-lambda)
    cdf = f
    Do While cdf < u
        x = x + 1
        f = f * lambda / x
        cdf = cdf + f
        If f = 0 Then Exit Do
    Loop
    PexQPois = x
End Function

' Values of formulas -----------------------------------------------------------

Private Sub PexStop(ByVal msg As String)
    Err.Raise 1001, "PExEasy", msg
End Sub

' The number of values a draw makes.
Private Function PexCount(ByVal n As Variant, ByVal fn As String) As Long
    If IsArray(n) Then
        PexCount = PexLength(n)
    ElseIf IsNull(n) Or IsEmpty(n) Or VarType(n) = vbString Then
        PexStop fn & "(): the number of values must be a number, not " & PexText(n)
    ElseIf n < 0 Then
        PexStop fn & "(): the number of values must be 0 or more, not " & PexText(n)
    Else
        PexCount = CLng(Fix(n))
    End If
End Function

' The k-th value of x, as R recycles a vector (a single value for every k).
Private Function PexNth(ByVal x As Variant, ByVal k As Long) As Variant
    Dim n As Long
    If IsArray(x) Then
        n = PexLength(x)
        If n = 0 Then
            PexNth = Null
        Else
            PexNth = x(LBound(x) + (k - 1) Mod n)
        End If
    ElseIf IsEmpty(x) Then
        PexNth = 0
    Else
        PexNth = x
    End If
End Function

Private Function PexLength(ByVal x As Variant) As Long
    If IsArray(x) Then
        If UBound(x) < LBound(x) Then PexLength = 0 Else PexLength = UBound(x) - LBound(x) + 1
    Else
        PexLength = 1
    End If
End Function

' A vector of no values (R's numeric(0)).
Private Function PexNone() As Variant
    Dim v() As Variant
    PexNone = Array()
End Function

' An outcome's value after an event: one number.
Private Function PexNumber(ByVal v As Variant, ByVal name As String) As Double
    If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Then
        PexStop "an outcome is missing or not one number: " & name & " = " & PexText(v)
    End If
    PexNumber = CDbl(v)
End Function

' R's test of a condition: one value, TRUE (not 0) or FALSE (0).
Private Function PexIsTrue(ByVal v As Variant) As Boolean
    If IsArray(v) Then
        If PexLength(v) <> 1 Then PexStop "a condition has " & PexLength(v) & " values, not one"
        v = v(LBound(v))
    End If
    If IsNull(v) Or IsEmpty(v) Then PexStop "missing value where TRUE/FALSE needed"
    If VarType(v) = vbString Then PexStop "the text """ & v & """ is not TRUE or FALSE"
    PexIsTrue = (v <> 0)
End Function

Private Function PexText(ByVal v As Variant) As String
    Dim k As Long, s As String
    If IsArray(v) Then
        s = "c("
        For k = LBound(v) To UBound(v)
            If k > LBound(v) Then s = s & ", "
            s = s & PexText(v(k))
            If k - LBound(v) >= 5 Then
                s = s & ", ..."
                Exit For
            End If
        Next k
        PexText = s & ")"
    ElseIf IsNull(v) Then
        PexText = "NA"
    ElseIf IsEmpty(v) Then
        PexText = "NULL"
    ElseIf VarType(v) = vbString Then
        PexText = """" & v & """"
    ElseIf v >= PEX_INF Then
        PexText = "Inf"
    ElseIf v <= -PEX_INF Then
        PexText = "-Inf"
    Else
        PexText = CStr(v)
    End If
End Function

Private Function PexMax2(ByVal a As Double, ByVal b As Double) As Double
    If a >= b Then PexMax2 = a Else PexMax2 = b
End Function

' Writing the results ------------------------------------------------------------

Private Sub PexQuiet(ByVal quiet As Boolean)
    On Error Resume Next
    Application.ScreenUpdating = Not quiet
    If quiet Then Application.Calculation = -4135 Else Application.Calculation = -4105
End Sub

Private Sub PexWrite(res As Variant, ByVal seconds As Double)
    Dim sh As Object, n As Long, s As Long, p As Long, k As Long, r As Long
    Dim means() As Variant
    Set sh = Worksheets(PEX_SIM_SHEET)
    n = PEX_N_PATIENTS * PEX_N_STRATEGIES
    sh.Range(sh.Cells(PEX_PATIENT_ROW, 1), _
        sh.Cells(PEX_PATIENT_ROW + n - 1, 8 + PEX_N_KEPT)).Value = res
    ReDim means(1 To PEX_N_STRATEGIES, 1 To 6)
    For s = 1 To PEX_N_STRATEGIES
        For k = 1 To 6
            means(s, k) = 0
            For p = 1 To PEX_N_PATIENTS
                r = (s - 1) * PEX_N_PATIENTS + p
                means(s, k) = means(s, k) + res(r, 2 + k)
            Next p
            means(s, k) = means(s, k) / PEX_N_PATIENTS
        Next k
    Next s
    sh.Range(sh.Cells(PEX_MEAN_ROW, 2), _
        sh.Cells(PEX_MEAN_ROW + PEX_N_STRATEGIES - 1, 7)).Value = means
    sh.Cells(PEX_STATUS_ROW, 2).Value = "Run by the macro on " & CStr(Now) & " in " & _
        CStr(Int(seconds * 10 + 0.5) / 10) & " seconds: " & gReplayed & _
        " random numbers as PExEasy drew them, " & gChanged & _
        " made again from their standard values, " & gOwn & " from the macro's own generator."
End Sub

Private Sub PexFailed(ByVal msg As String)
    On Error Resume Next
    Worksheets(PEX_SIM_SHEET).Cells(PEX_STATUS_ROW, 2).Value = "The macro stopped: " & msg
End Sub

' Functions of formulas, computed as R computes them ---------------------------

Private Function PexLog1p(ByVal y As Double) As Double
    Dim u As Double
    u = 1 + y
    If u = 1 Then
        PexLog1p = y
    Else
        PexLog1p = Log(u) * y / (u - 1)
    End If
End Function

Private Function PexExpm1(ByVal y As Double) As Double
    Dim u As Double
    If y > 709.78 Then
        PexExpm1 = PEX_INF
        Exit Function
    End If
    u = Exp(y)
    If u = 1 Then
        PexExpm1 = y
    ElseIf u - 1 = -1 Then
        PexExpm1 = -1
    Else
        PexExpm1 = (u - 1) * y / Log(u)
    End If
End Function

Private Function PexLog(ByVal x As Variant) As Variant
    If IsNull(x) Then
        PexLog = Null
    ElseIf x > 0 Then
        PexLog = Log(x)
    ElseIf x = 0 Then
        PexLog = -PEX_INF
    Else
        PexStop "log() of " & PexText(x) & " is not a number"
    End If
End Function

Private Function PexExp(ByVal x As Variant) As Variant
    If IsNull(x) Then
        PexExp = Null
    ElseIf x > 709.78 Then
        PexExp = PEX_INF
    ElseIf x < -745.2 Then
        PexExp = 0
    Else
        PexExp = Exp(x)
    End If
End Function

Private Function PexSqrt(ByVal x As Variant) As Variant
    If IsNull(x) Then
        PexSqrt = Null
    ElseIf x < 0 Then
        PexStop "sqrt() of " & PexText(x) & " is not a number"
    Else
        PexSqrt = Sqr(x)
    End If
End Function

' a / b as R divides: a number over 0 is Inf or -Inf.
Private Function PexDiv(ByVal a As Variant, ByVal b As Variant) As Variant
    If IsNull(a) Or IsNull(b) Then
        PexDiv = Null
    ElseIf b <> 0 Then
        PexDiv = a / b
    ElseIf a > 0 Then
        PexDiv = PEX_INF
    ElseIf a < 0 Then
        PexDiv = -PEX_INF
    Else
        PexStop "0 / 0 is not a number"
    End If
End Function

' a ^ b as R computes it.
Private Function PexPow(ByVal a As Variant, ByVal b As Variant) As Variant
    If IsNull(a) Or IsNull(b) Then
        PexPow = Null
    ElseIf b = 0 Then
        PexPow = 1
    ElseIf a = 0 Then
        If b > 0 Then PexPow = 0 Else PexPow = PEX_INF
    ElseIf a < 0 And b <> Int(b) Then
        PexStop PexText(a) & " ^ " & PexText(b) & " is not a number"
    Else
        PexPow = a ^ b
    End If
End Function

' R's %% and %/%: the remainder takes the sign of the divisor.
Private Function PexMod(ByVal a As Variant, ByVal b As Variant) As Variant
    If IsNull(a) Or IsNull(b) Then
        PexMod = Null
    ElseIf b = 0 Then
        PexStop PexText(a) & " %% 0 is not a number"
    Else
        PexMod = a - b * Int(a / b)
    End If
End Function

Private Function PexIntDiv(ByVal a As Variant, ByVal b As Variant) As Variant
    If IsNull(a) Or IsNull(b) Then
        PexIntDiv = Null
    Else
        PexIntDiv = Int(PexDiv(a, b))
    End If
End Function

Private Function PexDT0(ByVal lower As Long, ByVal logp As Long) As Double
    If lower <> 0 Then
        If logp <> 0 Then PexDT0 = -PEX_INF Else PexDT0 = 0
    Else
        If logp <> 0 Then PexDT0 = 0 Else PexDT0 = 1
    End If
End Function

Private Function PexDT1(ByVal lower As Long, ByVal logp As Long) As Double
    PexDT1 = PexDT0(1 - lower, logp)
End Function

' log(1 - exp(x)) for x of 0 or less.
Private Function PexLog1Exp(ByVal x As Double) As Double
    If x > -0.693147180559945 Then
        PexLog1Exp = Log(-PexExpm1(x))
    Else
        PexLog1Exp = PexLog1p(-Exp(x))
    End If
End Function

' The lower-tail probability of p as given (R's R_DT_qIv).
Private Function PexDTqIv(ByVal p As Double, ByVal lower As Long, ByVal logp As Long) As Double
    If logp <> 0 Then
        If lower <> 0 Then PexDTqIv = Exp(p) Else PexDTqIv = -PexExpm1(p)
    Else
        If lower <> 0 Then PexDTqIv = p Else PexDTqIv = 0.5 - p + 0.5
    End If
End Function

' The upper-tail probability of p as given (R's R_DT_CIv).
Private Function PexDTCIv(ByVal p As Double, ByVal lower As Long, ByVal logp As Long) As Double
    If logp <> 0 Then
        If lower <> 0 Then PexDTCIv = -PexExpm1(p) Else PexDTCIv = Exp(p)
    Else
        If lower <> 0 Then PexDTCIv = 0.5 - p + 0.5 Else PexDTCIv = p
    End If
End Function

' log(1 - p) of p as given (R's R_DT_Clog).
Private Function PexDTClog(ByVal p As Double, ByVal lower As Long, ByVal logp As Long) As Double
    If lower <> 0 Then
        If logp <> 0 Then PexDTClog = PexLog1Exp(p) Else PexDTClog = PexLog1p(-p)
    Else
        If logp <> 0 Then PexDTClog = p Else PexDTClog = Log(p)
    End If
End Function

' A probability's check: 0 when p is inside (0, 1), -1 at the lower end, 1 at
' the upper end (on the scale of log.p).
Private Function PexPEnd(ByVal fn As String, ByVal p As Double, ByVal logp As Long) As Long
    If logp <> 0 Then
        If p > 0 Then PexStop fn & "(): a log probability above 0"
        If p = 0 Then
            PexPEnd = 1
        ElseIf p <= -PEX_INF Then
            PexPEnd = -1
        Else
            PexPEnd = 0
        End If
    Else
        If p < 0 Or p > 1 Then PexStop fn & "(): a probability outside 0 to 1, " & PexText(p)
        If p = 0 Then
            PexPEnd = -1
        ElseIf p = 1 Then
            PexPEnd = 1
        Else
            PexPEnd = 0
        End If
    End If
End Function

' The end value of a quantile function at p's end (lower or upper).
Private Function PexQEnd(ByVal e As Long, ByVal lower As Long, ByVal lo As Double, _
        ByVal hi As Double) As Double
    If (e = -1) = (lower <> 0) Then PexQEnd = lo Else PexQEnd = hi
End Function

' R's pnorm (W. J. Cody's algorithm, as in R's nmath).
Private Function PexPnorm(ByVal x As Double, ByVal mu As Double, ByVal sigma As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim p As Double, cum As Double, ccum As Double
    If sigma < 0 Then PexStop "pnorm(): sd below 0"
    If sigma = 0 Or Abs(x) >= PEX_INF Then
        If x < mu Then PexPnorm = PexDT0(lower, logp) Else PexPnorm = PexDT1(lower, logp)
        Exit Function
    End If
    p = (x - mu) / sigma
    If lower <> 0 Then
        PexPnormBoth p, cum, ccum, 0, logp
        PexPnorm = cum
    Else
        PexPnormBoth p, cum, ccum, 1, logp
        PexPnorm = ccum
    End If
End Function

Private Sub PexPnormBoth(ByVal x As Double, cum As Double, ccum As Double, ByVal iTail As Long, _
        ByVal logp As Long)
    Dim xden As Double, xnum As Double, temp As Double, del As Double, xsq As Double
    Dim y As Double, i As Long, lower As Boolean, upper As Boolean
    Dim a As Variant, b As Variant, c As Variant, d As Variant, p As Variant, q As Variant
    a = Array(2.2352520354606839, 161.02823106855587, 1067.6894854603709, 18154.981253343561, _
        0.065682337918207449)
    b = Array(47.20258190468824, 976.09855173777669, 10260.932208618978, 45507.789335026729)
    c = Array(0.39894151208813466, 8.8831497943883759, 93.506656132177855, 597.27027639480026, _
        2494.5375852903726, 6848.1904505362823, 11602.651437647350, 9842.7148383839780, _
        1.0765576773720192E-08)
    d = Array(22.266688044328115, 235.38790178262499, 1519.377599407554805, 6485.558298266760, _
        18615.571640885098, 34900.952721145977, 38912.003286093271, 19685.429676859990)
    p = Array(0.21589853405795699, 0.1274011611602473639, 0.022235277870649807, _
        0.001421619193227893466, 2.9112874951168792E-05, 0.02307344176494017303)
    q = Array(1.28426009614491121, 0.468238212480865118, 0.0659881378689285515, _
        0.00378239633202758244, 7.29751555083966205E-05)
    lower = (iTail <> 1)
    upper = (iTail <> 0)
    y = Abs(x)
    If y <= 0.67448975 Then
        If y > 1.1102230246251565E-16 Then
            xsq = x * x
            xnum = a(4) * xsq
            xden = xsq
            For i = 0 To 2
                xnum = (xnum + a(i)) * xsq
                xden = (xden + b(i)) * xsq
            Next i
        Else
            xnum = 0
            xden = 0
        End If
        temp = x * (xnum + a(3)) / (xden + b(3))
        If lower Then cum = 0.5 + temp
        If upper Then ccum = 0.5 - temp
        If logp <> 0 Then
            If lower Then cum = Log(cum)
            If upper Then ccum = Log(ccum)
        End If
        Exit Sub
    ElseIf y <= 5.6568542494923806 Then
        xnum = c(8) * y
        xden = y
        For i = 0 To 6
            xnum = (xnum + c(i)) * y
            xden = (xden + d(i)) * y
        Next i
        temp = (xnum + c(7)) / (xden + d(7))
        PexPnormDel y, x, temp, cum, ccum, lower, upper, logp
    ElseIf (logp <> 0 And y < 1E+170) Or (lower And -37.5193 < x And x < 8.2924) Or _
            (upper And -8.2924 < x And x < 37.5193) Then
        xsq = 1 / (x * x)
        xnum = p(5) * xsq
        xden = xsq
        For i = 0 To 3
            xnum = (xnum + p(i)) * xsq
            xden = (xden + q(i)) * xsq
        Next i
        temp = xsq * (xnum + p(4)) / (xden + q(4))
        temp = (0.398942280401432677939946059934 - temp) / y
        PexPnormDel x, x, temp, cum, ccum, lower, upper, logp
    Else
        If x > 0 Then
            cum = PexDT1(1, logp)
            ccum = PexDT0(1, logp)
        Else
            cum = PexDT0(1, logp)
            ccum = PexDT1(1, logp)
        End If
        Exit Sub
    End If
    ' The tails swap where x is above 0.
    If x > 0 Then
        temp = cum
        If lower Then cum = ccum
        ccum = temp
    End If
End Sub

Private Sub PexPnormDel(ByVal z As Double, ByVal x As Double, ByVal temp As Double, _
        cum As Double, ccum As Double, ByVal lower As Boolean, ByVal upper As Boolean, _
        ByVal logp As Long)
    Dim xsq As Double, del As Double
    xsq = Fix(z * 16) / 16
    del = (z - xsq) * (z + xsq)
    If logp <> 0 Then
        cum = (-xsq * (xsq / 2)) - del / 2 + Log(temp)
        If (lower And x > 0) Or (upper And x <= 0) Then
            ccum = PexLog1p(-Exp(-xsq * (xsq / 2)) * Exp(-del / 2) * temp)
        End If
    Else
        cum = Exp(-xsq * (xsq / 2)) * Exp(-del / 2) * temp
        ccum = 1 - cum
    End If
End Sub

' R's qnorm (Wichura's algorithm AS 241, as in R's nmath).
Private Function PexQnorm(ByVal p As Double, ByVal mu As Double, ByVal sigma As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim e As Long, pLow As Double, q As Double, r As Double, v As Double, lp As Double
    Dim s2 As Double, x2 As Double
    e = PexPEnd("qnorm", p, logp)
    If e <> 0 Then
        PexQnorm = PexQEnd(e, lower, -PEX_INF, PEX_INF)
        Exit Function
    End If
    If sigma < 0 Then PexStop "qnorm(): sd below 0"
    If sigma = 0 Then
        PexQnorm = mu
        Exit Function
    End If
    pLow = PexDTqIv(p, lower, logp)
    q = pLow - 0.5
    If Abs(q) <= 0.425 Then
        r = 0.180625 - q * q
        v = q * (((((((r * 2509.0809287301227 + 33430.575583588128) * r + _
            67265.770927008701) * r + 45921.953931549871) * r + 13731.693765509461) * r + _
            1971.5909503065514) * r + 133.14166789178438) * r + 3.387132872796366608) / _
            (((((((r * 5226.495278852854561 + 28729.085735721943) * r + 39307.89580009271) * r + _
            21213.794301586596) * r + 5394.1960214247511) * r + 687.1870074920579) * r + _
            42.313330701600911) * r + 1)
    Else
        If logp <> 0 And ((lower <> 0 And q <= 0) Or (lower = 0 And q > 0)) Then
            lp = p
        ElseIf q > 0 Then
            lp = Log(PexDTCIv(p, lower, logp))
        Else
            lp = Log(pLow)
        End If
        r = Sqr(-lp)
        If r <= 5 Then
            r = r - 1.6
            v = (((((((r * 0.00077454501427834140764 + 0.0227238449892691845833) * r + _
                0.24178072517745061177) * r + 1.27045825245236838258) * r + _
                3.64784832476320460504) * r + 5.7694972214606914055) * r + _
                4.6303378461565452959) * r + 1.42343711074968357734) / _
                (((((((r * 1.05075007164441684324E-09 + 0.0005475938084995344946) * r + _
                0.0151986665636164571966) * r + 0.14810397642748007459) * r + _
                0.68976733498510000455) * r + 1.6763848301838038494) * r + _
                2.05319162663775882187) * r + 1)
        ElseIf r <= 27 Then
            r = r - 5
            v = (((((((r * 2.01033439929228813265E-07 + 2.71155556874348757815E-05) * r + _
                0.0012426609473880784386) * r + 0.026532189526576123093) * r + _
                0.29656057182850489123) * r + 1.7848265399172913358) * r + _
                5.4637849111641143699) * r + 6.6579046435011037772) / _
                (((((((r * 2.04426310338993978564E-15 + 1.4215117583164458887E-07) * r + _
                1.8463183175100546818E-05) * r + 0.0007868691311456132591) * r + _
                0.0148753612908506148525) * r + 0.13692988092273580531) * r + _
                0.59983220655588793769) * r + 1)
        ElseIf r >= 640000000 Then
            v = r * 1.4142135623730951
        Else
            s2 = -2 * lp
            x2 = s2 - Log(6.2831853071795865 * s2)
            If r < 36000 Then
                x2 = s2 - Log(6.2831853071795865 * x2) - 2 / (2 + x2)
                If r < 840 Then
                    x2 = s2 - Log(6.2831853071795865 * x2) + _
                        2 * PexLog1p(-(1 - 1 / (4 + x2)) / (2 + x2))
                    If r < 109 Then
                        x2 = s2 - Log(6.2831853071795865 * x2) + _
                            2 * PexLog1p(-(1 - (1 - 5 / (6 + x2)) / (4 + x2)) / (2 + x2))
                        If r < 55 Then
                            x2 = s2 - Log(6.2831853071795865 * x2) + 2 * PexLog1p(-(1 - (1 - _
                                (5 - 9 / (8 + x2)) / (6 + x2)) / (4 + x2)) / (2 + x2))
                        End If
                    End If
                End If
            End If
            v = Sqr(x2)
        End If
        If q < 0 Then v = -v
    End If
    PexQnorm = mu + sigma * v
End Function

Private Function PexPexp(ByVal x As Double, ByVal rate As Double, ByVal lower As Long, _
        ByVal logp As Long) As Double
    If rate < 0 Then PexStop "pexp(): a rate below 0"
    If x <= 0 Then
        PexPexp = PexDT0(lower, logp)
        Exit Function
    End If
    x = -(x / (1 / rate))
    If lower <> 0 Then
        If logp <> 0 Then PexPexp = PexLog1Exp(x) Else PexPexp = -PexExpm1(x)
    Else
        If logp <> 0 Then PexPexp = x Else PexPexp = Exp(x)
    End If
End Function

Private Function PexQexp(ByVal p As Double, ByVal rate As Double, ByVal lower As Long, _
        ByVal logp As Long) As Double
    Dim e As Long
    If rate < 0 Then PexStop "qexp(): a rate below 0"
    e = PexPEnd("qexp", p, logp)
    If e <> 0 Then
        PexQexp = PexQEnd(e, lower, 0, PEX_INF)
        Exit Function
    End If
    PexQexp = -(1 / rate) * PexDTClog(p, lower, logp)
End Function

Private Function PexPweibull(ByVal x As Double, ByVal shape As Double, ByVal scale As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    If shape <= 0 Or scale <= 0 Then PexStop "pweibull(): shape and scale must be above 0"
    If x <= 0 Then
        PexPweibull = PexDT0(lower, logp)
        Exit Function
    End If
    x = -((x / scale) ^ shape)
    If lower <> 0 Then
        If logp <> 0 Then PexPweibull = PexLog1Exp(x) Else PexPweibull = -PexExpm1(x)
    Else
        If logp <> 0 Then PexPweibull = x Else PexPweibull = Exp(x)
    End If
End Function

Private Function PexQweibull(ByVal p As Double, ByVal shape As Double, ByVal scale As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim e As Long
    If shape <= 0 Or scale <= 0 Then PexStop "qweibull(): shape and scale must be above 0"
    e = PexPEnd("qweibull", p, logp)
    If e <> 0 Then
        PexQweibull = PexQEnd(e, lower, 0, PEX_INF)
        Exit Function
    End If
    PexQweibull = scale * (-PexDTClog(p, lower, logp)) ^ (1 / shape)
End Function

Private Function PexPlnorm(ByVal x As Double, ByVal ml As Double, ByVal sl As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    If x > 0 Then
        PexPlnorm = PexPnorm(Log(x), ml, sl, lower, logp)
    Else
        PexPlnorm = PexDT0(lower, logp)
    End If
End Function

Private Function PexQlnorm(ByVal p As Double, ByVal ml As Double, ByVal sl As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim e As Long
    e = PexPEnd("qlnorm", p, logp)
    If e <> 0 Then
        PexQlnorm = PexQEnd(e, lower, 0, PEX_INF)
    Else
        PexQlnorm = Exp(PexQnorm(p, ml, sl, lower, logp))
    End If
End Function

Private Function PexPlogis(ByVal x As Double, ByVal loc As Double, ByVal scale As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim z As Double
    If scale <= 0 Then PexStop "plogis(): a scale of 0 or less"
    x = (x - loc) / scale
    If lower <> 0 Then z = -x Else z = x
    If logp <> 0 Then
        If z <= 18 Then
            PexPlogis = -PexLog1p(Exp(z))
        ElseIf z > 33.3 Then
            PexPlogis = -z
        Else
            PexPlogis = -(z + Exp(-z))
        End If
    ElseIf z > 709 Then
        PexPlogis = 0
    Else
        PexPlogis = 1 / (1 + Exp(z))
    End If
End Function

Private Function PexQlogis(ByVal p As Double, ByVal loc As Double, ByVal scale As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim e As Long
    e = PexPEnd("qlogis", p, logp)
    If e <> 0 Then
        PexQlogis = PexQEnd(e, lower, -PEX_INF, PEX_INF)
        Exit Function
    End If
    If scale < 0 Then PexStop "qlogis(): a scale below 0"
    If scale = 0 Then
        PexQlogis = loc
        Exit Function
    End If
    If logp <> 0 Then
        If lower <> 0 Then p = p - PexLog1Exp(p) Else p = PexLog1Exp(p) - p
    ElseIf lower <> 0 Then
        p = Log(p / (1 - p))
    Else
        p = Log((1 - p) / p)
    End If
    PexQlogis = loc + scale * p
End Function

Private Function PexPunif(ByVal x As Double, ByVal a As Double, ByVal b As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim v As Double
    If b < a Then PexStop "punif(): max below min"
    If x >= b Then
        PexPunif = PexDT1(lower, logp)
        Exit Function
    End If
    If x <= a Then
        PexPunif = PexDT0(lower, logp)
        Exit Function
    End If
    If lower <> 0 Then v = (x - a) / (b - a) Else v = (b - x) / (b - a)
    If logp <> 0 Then PexPunif = Log(v) Else PexPunif = v
End Function

Private Function PexQunif(ByVal p As Double, ByVal a As Double, ByVal b As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim e As Long
    e = PexPEnd("qunif", p, logp)
    If b < a Then PexStop "qunif(): max below min"
    If b = a Then
        PexQunif = a
        Exit Function
    End If
    PexQunif = a + PexDTqIv(p, lower, logp) * (b - a)
End Function

Private Function PexPgompertz(ByVal x As Double, ByVal shape As Double, ByVal rate As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim sq As Double, ls As Double
    If rate <= 0 Then PexStop "pgompertz(): a rate of 0 or less"
    If x < 0 Then
        PexPgompertz = PexDT0(lower, logp)
        Exit Function
    End If
    If shape = 0 Then
        PexPgompertz = PexPexp(x * rate, 1, lower, logp)
        Exit Function
    End If
    If x >= PEX_INF Then
        If shape < 0 Then ls = rate / shape Else ls = -PEX_INF
    Else
        sq = shape * x
        If sq = 0 Then ls = -rate * x Else ls = -rate * x * (PexExpm1(sq) / sq)
    End If
    If lower <> 0 Then
        If logp <> 0 Then PexPgompertz = PexLog1p(-PexExp(ls)) Else PexPgompertz = -PexExpm1(ls)
    Else
        If logp <> 0 Then PexPgompertz = ls Else PexPgompertz = PexExp(ls)
    End If
End Function

Private Function PexQgompertz(ByVal p As Double, ByVal shape As Double, ByVal rate As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    If rate <= 0 Then PexStop "qgompertz(): a rate of 0 or less"
    p = PexDTqIv(p, lower, logp)
    If p < 0 Or p > 1 Then PexStop "qgompertz(): a probability outside 0 to 1"
    If shape = 0 Then
        PexQgompertz = PexQexp(p, rate, 1, 0)
    ElseIf shape < 0 And p > 1 - Exp(rate / shape) Then
        PexQgompertz = PEX_INF
    ElseIf p = 1 Then
        PexQgompertz = PEX_INF
    Else
        PexQgompertz = 1 / shape * PexLog1p(-PexLog1p(-p) * shape / rate)
    End If
End Function

Private Function PexPllogis(ByVal x As Double, ByVal shape As Double, ByVal scale As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    If shape <= 0 Or scale <= 0 Then PexStop "pllogis(): shape and scale must be above 0"
    If x < 0 Then
        PexPllogis = PexDT0(lower, logp)
    ElseIf x = 0 Then
        PexPllogis = PexDT0(lower, logp)
    Else
        PexPllogis = PexPlogis(Log(x), Log(scale), 1 / shape, lower, logp)
    End If
End Function

Private Function PexQllogis(ByVal p As Double, ByVal shape As Double, ByVal scale As Double, _
        ByVal lower As Long, ByVal logp As Long) As Double
    Dim v As Double
    If shape <= 0 Or scale <= 0 Then PexStop "qllogis(): shape and scale must be above 0"
    v = PexQlogis(p, Log(scale), 1 / shape, lower, logp)
    PexQllogis = PexExp(v)
End Function

' WARDEN's conditional quantiles and luck_adj() -----------------------------------

Private Function PexQcondExp(ByVal u0 As Double, ByVal rate As Double) As Variant
    If u0 < 0 Or u0 > 1 Then
        PexQcondExp = Null
    ElseIf u0 = 1 Then
        PexQcondExp = PEX_INF
    Else
        PexQcondExp = -PexLog1p(-u0) / rate
    End If
End Function

Private Function PexQcondWeibull(ByVal u0 As Double, ByVal shape As Double, _
        ByVal scale As Double, ByVal lb As Double) As Variant
    If u0 < 0 Or u0 > 1 Then
        PexQcondWeibull = Null
    ElseIf u0 = 1 Then
        PexQcondWeibull = PEX_INF
    Else
        PexQcondWeibull = ((lb / scale) ^ shape - PexLog1p(-u0)) ^ (1 / shape) * scale - lb
    End If
End Function

Private Function PexQcondWeibullPH(ByVal u0 As Double, ByVal shape As Double, _
        ByVal scale As Double, ByVal lb As Double) As Variant
    Dim b0 As Double
    If u0 < 0 Or u0 > 1 Then
        PexQcondWeibullPH = Null
    ElseIf u0 = 1 Then
        PexQcondWeibullPH = PEX_INF
    Else
        b0 = lb ^ shape - PexLog1p(-u0) / scale
        If b0 < 0 Then PexQcondWeibullPH = Null Else PexQcondWeibullPH = b0 ^ (1 / shape) - lb
    End If
End Function

Private Function PexQcondLlogis(ByVal u0 As Double, ByVal shape As Double, _
        ByVal scale As Double, ByVal lb As Double) As Variant
    If u0 < 0 Or u0 > 1 Then
        PexQcondLlogis = Null
    ElseIf u0 = 1 Then
        PexQcondLlogis = PEX_INF
    Else
        PexQcondLlogis = scale * ((1 / (1 - u0)) * (u0 + (lb / scale) ^ shape)) ^ (1 / shape) - lb
    End If
End Function

Private Function PexQcondGompertz(ByVal u0 As Double, ByVal shape As Double, _
        ByVal rate As Double, ByVal lb As Double) As Variant
    Dim x As Double
    If u0 < 0 Or u0 > 1 Then
        PexQcondGompertz = Null
    ElseIf u0 = 1 Then
        PexQcondGompertz = PEX_INF
    ElseIf shape = 0 Then
        PexQcondGompertz = -PexLog1p(-u0) / rate
    Else
        x = -((shape / rate) * PexLog1p(-u0) / (PexExpm1(shape * lb) + 1))
        If x <= -1 Then PexQcondGompertz = PEX_INF Else PexQcondGompertz = PexLog1p(x) / shape
    End If
End Function

Private Function PexLuckAdj(ByVal prevsurv As Double, ByVal cursurv As Double, _
        ByVal luck As Double, ByVal condq As Variant) As Double
    Dim adj As Double
    If prevsurv <> 0 Then
        If PexIsTrue(condq) Then
            adj = 1 - ((1 - luck) * (prevsurv / cursurv))
        Else
            adj = 1 - ((1 - luck) * (cursurv / prevsurv))
        End If
    Else
        adj = luck
    End If
    If adj < 0.000000001 Then adj = 0.000000001
    If adj > 0.999999999 Then adj = 0.999999999
    PexLuckAdj = adj
End Function

' PExEasy's helpers of formulas ------------------------------------------------------

Private Function PexProbToRate(ByVal prob As Double, ByVal t As Double) As Double
    If prob < 0 Or prob > 1 Then PexStop "prob_to_rate(): prob must be between 0 and 1"
    If t <= 0 Then PexStop "prob_to_rate(): time must be above 0"
    If prob = 1 Then PexProbToRate = PEX_INF Else PexProbToRate = -PexLog1p(-prob) / t
End Function

Private Function PexRateToProb(ByVal rate As Double, ByVal t As Double) As Double
    If rate < 0 Or t < 0 Then PexStop "rate_to_prob(): rate and time must be 0 or more"
    PexRateToProb = 1 - PexExp(-rate * t)
End Function

Private Function PexRescaleProb(ByVal prob As Double, ByVal from As Double, _
        ByVal upto As Double) As Double
    If prob < 0 Or prob > 1 Then PexStop "rescale_prob(): prob must be between 0 and 1"
    If from <= 0 Or upto < 0 Then PexStop "rescale_prob(): from must be above 0, to 0 or more"
    PexRescaleProb = 1 - PexPow(1 - prob, upto / from)
End Function

Private Function PexMedianToRate(ByVal median As Double) As Double
    If median <= 0 Then PexStop "median_to_rate(): median must be above 0"
    PexMedianToRate = Log(2) / median
End Function

Private Function PexProbToOdds(ByVal prob As Double) As Double
    If prob < 0 Or prob >= 1 Then PexStop "prob_to_odds(): prob must be from 0 to below 1"
    PexProbToOdds = prob / (1 - prob)
End Function

Private Function PexOddsToProb(ByVal odds As Double) As Double
    If odds < 0 Then PexStop "odds_to_prob(): odds must be 0 or more"
    If odds >= PEX_INF Then PexOddsToProb = 1 Else PexOddsToProb = odds / (1 + odds)
End Function

Private Function PexApplyHr(ByVal prob As Double, ByVal hr As Double) As Double
    If prob < 0 Or prob > 1 Or hr < 0 Then PexStop "apply_hr(): prob from 0 to 1, hr 0 or more"
    PexApplyHr = 1 - PexPow(1 - prob, hr)
End Function

Private Function PexApplyRr(ByVal prob As Double, ByVal rr As Double) As Double
    If prob < 0 Or prob > 1 Or rr < 0 Then PexStop "apply_rr(): prob from 0 to 1, rr 0 or more"
    PexApplyRr = prob * rr
End Function

Private Function PexRound(ByVal x As Variant, ByVal digits As Variant) As Variant
    If IsNull(x) Then PexRound = Null Else PexRound = Round(x, CLng(digits))
End Function

' A value that changes continuously: its level t years on, the years it takes to
' reach a level, and its mean over t years (laws linear, exponential, logistic).
Private Function PexLevelAt(ByVal x0 As Double, ByVal rate As Double, ByVal t As Double, _
        ByVal law As String, ByVal top As Variant) As Double
    Select Case law
        Case "linear"
            PexLevelAt = x0 + rate * t
        Case "exponential"
            PexLevelAt = x0 * PexExp(rate * t)
        Case "logistic"
            PexLevelAt = top / (1 + (top / x0 - 1) * PexExp(-rate * t))
    End Select
End Function

Private Function PexTimeToLevel(ByVal x0 As Double, ByVal rate As Double, _
        ByVal level As Double, ByVal law As String, ByVal top As Variant) As Double
    Dim t As Variant
    If level = x0 Then
        PexTimeToLevel = 0
        Exit Function
    End If
    On Error GoTo Never
    Select Case law
        Case "linear"
            t = PexDiv(level - x0, rate)
        Case "exponential"
            t = PexDiv(PexLog(level / x0), rate)
        Case "logistic"
            t = -PexDiv(PexLog((top / level - 1) / (top / x0 - 1)), rate)
    End Select
    On Error GoTo 0
    If IsNull(t) Then GoTo Never
    If t < 0 Or Abs(t) >= PEX_INF Then GoTo Never
    PexTimeToLevel = t
    Exit Function
Never:
    PexTimeToLevel = PEX_INF
End Function

Private Function PexMeanLevel(ByVal x0 As Double, ByVal rate As Double, ByVal t As Double, _
        ByVal law As String, ByVal top As Variant) As Double
    Dim rt As Double, c0 As Double
    rt = rate * t
    If t = 0 Then
        PexMeanLevel = x0
        Exit Function
    End If
    Select Case law
        Case "linear"
            PexMeanLevel = x0 + rate * t / 2
        Case "exponential"
            If Abs(rt) < 0.0000000001 Then
                PexMeanLevel = x0
            Else
                PexMeanLevel = x0 * PexExpm1(rt) / rt
            End If
        Case "logistic"
            c0 = top / x0 - 1
            If Abs(rt) < 0.0000000001 Then
                PexMeanLevel = x0
            Else
                PexMeanLevel = top * (1 + Log((1 + c0 * Exp(-rt)) / (1 + c0)) / rt)
            End If
    End Select
End Function

' Vectors: R's values of several numbers, as arrays from 1 ---------------------

' The arithmetic of two values, a vector or a number each, as R recycles them.
Private Function PexArith(ByVal op As String, ByVal a As Variant, ByVal b As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant, x As Variant, y As Variant
    If Not IsArray(a) And Not IsArray(b) Then
        PexArith = PexOp(op, a, b)
        Exit Function
    End If
    n = PexMaxLen(a, b)
    If n = 0 Then
        PexArith = PexNone()
        Exit Function
    End If
    ReDim out(1 To n)
    For k = 1 To n
        out(k) = PexOp(op, PexNth(a, k), PexNth(b, k))
    Next k
    PexArith = out
End Function

Private Function PexOp(ByVal op As String, ByVal a As Variant, ByVal b As Variant) As Variant
    If IsNull(a) Or IsNull(b) Then
        PexOp = Null
        Exit Function
    End If
    Select Case op
        Case "+": PexOp = a + b
        Case "-": PexOp = a - b
        Case "*": PexOp = a * b
        Case "/": PexOp = PexDiv(a, b)
        Case "^": PexOp = PexPow(a, b)
        Case "%%": PexOp = PexMod(a, b)
        Case "%/%": PexOp = PexIntDiv(a, b)
        Case "==": PexOp = -CDbl(a = b)
        Case "!=": PexOp = -CDbl(a <> b)
        Case "<": PexOp = -CDbl(a < b)
        Case ">": PexOp = -CDbl(a > b)
        Case "<=": PexOp = -CDbl(a <= b)
        Case ">=": PexOp = -CDbl(a >= b)
        Case "&": PexOp = -CDbl((a <> 0) And (b <> 0))
        Case "|": PexOp = -CDbl((a <> 0) Or (b <> 0))
        Case "pmax": If a >= b Then PexOp = a Else PexOp = b
        Case "pmin": If a <= b Then PexOp = a Else PexOp = b
        Case Else: PexStop "the operator " & op & " has no macro translation"
    End Select
End Function

Private Function PexMaxLen(ByVal a As Variant, ByVal b As Variant) As Long
    Dim na As Long, nb As Long
    na = PexLength(a)
    nb = PexLength(b)
    If na = 0 Or nb = 0 Then
        PexMaxLen = 0
    ElseIf na >= nb Then
        PexMaxLen = na
    Else
        PexMaxLen = nb
    End If
End Function

' A function of one number applied to each value of x.
Private Function PexMap(ByVal fn As String, ByVal x As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant
    If Not IsArray(x) Then
        PexMap = PexMap1(fn, x)
        Exit Function
    End If
    n = PexLength(x)
    If n = 0 Then
        PexMap = PexNone()
        Exit Function
    End If
    ReDim out(1 To n)
    For k = 1 To n
        out(k) = PexMap1(fn, x(LBound(x) + k - 1))
    Next k
    PexMap = out
End Function

Private Function PexMap1(ByVal fn As String, ByVal x As Variant) As Variant
    If IsNull(x) Then
        If fn = "is.na" Then PexMap1 = 1 Else PexMap1 = Null
        Exit Function
    End If
    Select Case fn
        Case "-": PexMap1 = -x
        Case "!": PexMap1 = -CDbl(x = 0)
        Case "abs": PexMap1 = Abs(x)
        Case "sqrt": PexMap1 = PexSqrt(x)
        Case "exp": PexMap1 = PexExp(x)
        Case "log": PexMap1 = PexLog(x)
        Case "log1p": PexMap1 = PexLog1p(x)
        Case "expm1": PexMap1 = PexExpm1(x)
        Case "floor": PexMap1 = Int(x)
        Case "ceiling": PexMap1 = -Int(-x)
        Case "trunc", "as.integer": PexMap1 = Fix(x)
        Case "sign": PexMap1 = Sgn(x)
        Case "is.na": PexMap1 = 0
        Case Else: PexStop fn & "() has no macro translation"
    End Select
End Function

' c(...): the values of each argument, in order.
Private Function PexC(ByVal parts As Variant) As Variant
    Dim n As Long, k As Long, j As Long, i As Long, out() As Variant, x As Variant
    n = 0
    For k = LBound(parts) To UBound(parts)
        n = n + PexLength(parts(k))
    Next k
    If n = 0 Then
        PexC = PexNone()
        Exit Function
    End If
    ReDim out(1 To n)
    i = 0
    For k = LBound(parts) To UBound(parts)
        x = parts(k)
        If IsArray(x) Then
            For j = LBound(x) To UBound(x)
                i = i + 1
                out(i) = x(j)
            Next j
        Else
            i = i + 1
            out(i) = x
        End If
    Next k
    If n = 1 Then PexC = out(1) Else PexC = out
End Function

' from:to
Private Function PexColon(ByVal a As Variant, ByVal b As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant, s As Double
    If b >= a Then s = 1 Else s = -1
    n = Int(Abs(b - a) + 0.0000000001) + 1
    ReDim out(1 To n)
    For k = 1 To n
        out(k) = a + s * (k - 1)
    Next k
    If n = 1 Then PexColon = out(1) Else PexColon = out
End Function

' seq(from, to, by) and seq(from, to, length.out = n), as R's seq.default.
Private Function PexSeq(ByVal from As Variant, ByVal upto As Variant, ByVal by As Variant, _
        ByVal lengthOut As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant, del As Double, x As Double
    If Not IsEmpty(lengthOut) Then
        n = CLng(-Int(-lengthOut))
        If n <= 0 Then
            PexSeq = PexNone()
            Exit Function
        End If
        ReDim out(1 To n)
        If n = 1 Then
            out(1) = from
        Else
            by = (upto - from) / (n - 1)
            For k = 1 To n
                out(k) = from + (k - 1) * by
            Next k
        End If
    Else
        If IsEmpty(by) Then by = 1
        del = upto - from
        If del = 0 And upto = 0 Then
            PexSeq = upto
            Exit Function
        End If
        If (del > 0 And by <= 0) Or (del < 0 And by >= 0) Then PexStop "seq(): wrong sign in 'by'"
        n = CLng(Fix(del / by + 0.0000000001))
        ReDim out(1 To n + 1)
        For k = 0 To n
            x = from + k * by
            If by > 0 And x > upto Then x = upto
            If by < 0 And x < upto Then x = upto
            out(k + 1) = x
        Next k
        n = n + 1
    End If
    If n = 1 Then PexSeq = out(1) Else PexSeq = out
End Function

' rep(x, times, each)
Private Function PexRep(ByVal x As Variant, ByVal nTimes As Variant, _
        ByVal nEach As Variant) As Variant
    Dim nx As Long, n As Long, k As Long, j As Long, m As Long, e As Long, t As Long, i As Long
    Dim out() As Variant
    nx = PexLength(x)
    If IsEmpty(nTimes) Then t = 1 Else t = CLng(nTimes)
    If IsEmpty(nEach) Then e = 1 Else e = CLng(nEach)
    n = nx * e * t
    If n = 0 Then
        PexRep = PexNone()
        Exit Function
    End If
    ReDim out(1 To n)
    i = 0
    For k = 1 To t
        For j = 1 To nx
            For m = 1 To e
                i = i + 1
                out(i) = PexNth(x, j)
            Next m
        Next j
    Next k
    If n = 1 Then PexRep = out(1) Else PexRep = out
End Function

Private Function PexIf(ByVal test As Boolean, ByVal a As Variant, ByVal b As Variant) As Variant
    If test Then PexIf = a Else PexIf = b
End Function

' x[i]: the i-th value of x (NA past its end).
Private Function PexAt(ByVal x As Variant, ByVal i As Variant) As Variant
    Dim k As Long, n As Long
    If IsArray(i) Then
        PexAt = PexSub(x, i)
        Exit Function
    End If
    If IsNull(i) Then
        PexAt = Null
        Exit Function
    End If
    k = CLng(Fix(i))
    n = PexLength(x)
    If k < 1 Or k > n Then
        If k = 0 Then PexAt = PexNone() Else PexAt = Null
    ElseIf IsArray(x) Then
        PexAt = x(LBound(x) + k - 1)
    Else
        PexAt = x
    End If
End Function

Private Function PexSub(ByVal x As Variant, ByVal idx As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant
    n = PexLength(idx)
    If n = 0 Then
        PexSub = PexNone()
        Exit Function
    End If
    ReDim out(1 To n)
    For k = 1 To n
        out(k) = PexAt(x, PexNth(idx, k))
    Next k
    If n = 1 Then PexSub = out(1) Else PexSub = out
End Function

Private Function PexLengthOf(ByVal x As Variant) As Double
    PexLengthOf = PexLength(x)
End Function

' sum, prod, max, min and mean of all the values of the arguments.
Private Function PexReduce(ByVal fn As String, ByVal parts As Variant) As Variant
    Dim v As Variant, k As Long, n As Long, acc As Variant, x As Variant
    v = PexC(parts)
    n = PexLength(v)
    Select Case fn
        Case "sum", "mean": acc = 0
        Case "prod": acc = 1
        Case "max": acc = -PEX_INF
        Case "min": acc = PEX_INF
    End Select
    For k = 1 To n
        x = PexNth(v, k)
        If IsNull(x) Then
            PexReduce = Null
            Exit Function
        End If
        Select Case fn
            Case "sum", "mean": acc = acc + x
            Case "prod": acc = acc * x
            Case "max": If x > acc Then acc = x
            Case "min": If x < acc Then acc = x
        End Select
    Next k
    If fn = "mean" Then
        If n = 0 Then PexStop "mean() of no values"
        acc = acc / n
    End If
    PexReduce = acc
End Function

' pmax and pmin of the arguments, value by value.
Private Function PexParallel(ByVal fn As String, ByVal parts As Variant) As Variant
    Dim k As Long, acc As Variant
    acc = parts(LBound(parts))
    For k = LBound(parts) + 1 To UBound(parts)
        acc = PexArith(fn, acc, parts(k))
    Next k
    PexParallel = acc
End Function

' ifelse() with a test of several values: both answers are computed.
Private Function PexIfElse(ByVal test As Variant, ByVal yes As Variant, _
        ByVal no As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant, t As Variant
    n = PexLength(test)
    If n = 0 Then
        PexIfElse = PexNone()
        Exit Function
    End If
    ReDim out(1 To n)
    For k = 1 To n
        t = PexNth(test, k)
        If IsNull(t) Then
            out(k) = Null
        ElseIf t <> 0 Then
            out(k) = PexNth(yes, k)
        Else
            out(k) = PexNth(no, k)
        End If
    Next k
    If n = 1 Then PexIfElse = out(1) Else PexIfElse = out
End Function

' x %in% table
Private Function PexIn(ByVal x As Variant, ByVal table As Variant) As Variant
    Dim n As Long, k As Long, j As Long, out() As Variant, found As Double, xv As Variant
    n = PexLength(x)
    ReDim out(1 To PexIf(n = 0, 1, n))
    For k = 1 To n
        xv = PexNth(x, k)
        found = 0
        For j = 1 To PexLength(table)
            If Not IsNull(xv) And Not IsNull(PexNth(table, j)) Then
                If xv = PexNth(table, j) Then found = 1
            End If
        Next j
        out(k) = found
    Next k
    If n = 1 Then PexIn = out(1) Else PexIn = out
End Function

Private Function PexAsNumber(ByVal x As Variant) As Variant
    If IsArray(x) Or IsNull(x) Then
        PexAsNumber = x
    ElseIf VarType(x) = vbString Then
        If IsNumeric(x) Then PexAsNumber = CDbl(x) Else PexAsNumber = Null
    Else
        PexAsNumber = CDbl(x)
    End If
End Function
)---"
