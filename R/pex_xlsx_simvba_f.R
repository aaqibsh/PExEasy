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
' log1p()'s constants (PexL1pInit)
Private gL1pReady As Boolean, gLn2Hi As Double, gLn2Lo As Double, gLp() As Double
Private gTwoThirds As Double, gL1pT1 As Double, gL1pT2 As Double, gL1pTiny As Double
Private gL1pTinier As Double, gL1pBig As Double
Private gPrevTime As Double
Private gEnd As Boolean
Private gEvTime() As Double
Private gEvOn() As Boolean
Private gRowTime() As Double
Private gRowVal() As Double
Private gNRows As Long
Private gOutKind() As Long
Private gOutAccrual() As Long
Private gRowCl() As Double
Private gRowCs() As Double
Private gRowCm() As Variant
Private gRowSet() As Boolean
Private gWrote() As Boolean
Private gStreamNum() As Double
Private gStreamSize() As Long
Private gStreamAt() As Long
Private gStreamLast() As Variant
Private gStreamCap As Long
Private gPD As Variant
Private gOutWeight() As Double
Private gDrc As Double
' The clock's units per year (12 for months): ongoing QALYs and life years are
' divided by it, as the engine gives its results in years.
Private gClock As Double
' The rows of the patient data the patients take when they are drawn from it
' (Empty: patient i takes row i).
Private gPdRows As Variant
' The patient's arrival time, when patients arrive over time (D330).
Private gArrival As Double
' The number of changes at set times made so far in the strategy (item 258).
Private gChangeN As Long
Private gDrq As Double
Private gDrN As Long
Private gDrB() As Double
Private gDrcA() As Double
Private gDrqA() As Double
Private gTot(1 To 6) As Double
Private gD As Variant
Private gFirst() As Long
Private gLast() As Long
Private gRow As Long
Private gRowEnd As Long
Private gReplayed As Long
Private gChanged As Long
Private gOwn As Long
' Stage 9a: draws past the recorded ones made from the patient's own stream
' as R makes them (gCont); the stream's state (gMrg), whether it is still in
' step with R's (gMrgOn); each patient and strategy's row of the streams (gSt);
' the function of the draw being made (gDrawFn).
Private gCont As Long
Private gMrg(0 To 5) As Double
Private gMrgOn As Boolean
Private gContAt() As Long
Private gSt As Variant
Private gDrawFn As String
' D396: R's state before each draw by rejection (gBf; each row's place in it,
' gBeforeAt); the first row of each part of each patient's draws (gPartAt: 1
' the patient's items, 2 the strategy's items, 3 its events, 4 past them),
' each drawn by R from a stream of its own, and whether a group's rows have
' their parts (gPartOK); the group (gGP, gGS); whether the part's stream is
' still in step with R's draws (gInStep); a seed's state for the next draw
' (gSeedSt, gSeedOn); the largest double (gDblMax).
Private gBf As Variant
Private gBeforeAt() As Long
Private gPartAt() As Long
Private gPartOK() As Boolean
Private gGP As Long
Private gGS As Long
Private gInStep As Boolean
Private gSeedSt(0 To 5) As Double
Private gSeedOn As Boolean
Private gDblMax As Double
' The parts of patients' draws that went out of step with R's draws (gOff).
Private gOff As Long
' With each event's own random numbers (D397): the part being drawn from
' (gCurPart) and, for each patient and part, where it was left (gPS: its row,
' last row, stream, whether on it and in step, whether kept).
Private gCurPart As Long
Private gPS() As Double
Private gWH1 As Long
Private gWH2 As Long
Private gWH3 As Long
' Patients on one clock (a constrained model, PEX_SHARED): the queue of every
' patient's events (by patient and event: its time, its version, pending; the
' heap of times, events, versions and patients), each patient's values
' between its events, each row's patient and the rows of each patient.
Private gQT() As Double
Private gQV() As Double
Private gQOn() As Boolean
Private gQNext As Double
Private gHT() As Double
Private gHE() As Long
Private gHV() As Double
Private gHP() As Long
Private gHN As Long
Private gPt() As Variant
Private gPtE() As Double
Private gPEnd() As Boolean
Private gRowPat() As Long
Private gIdx() As Long
' The resources of units, as the engine's compiled resource keeps them: by
' resource its units, those in use, the entries in its queue (valid, added,
' operations since the last clean-up), the next order and version, and the
' heap of its queue (patient, priority, order, version); by resource and
' patient the entries queued, the version, the units used, whether it ever
' queued, the times its entries joined the queue and its last wait. The
' shared values, the strategy's and the run's.
Private gRSize() As Long
Private gRUsed() As Long
Private gRValid() As Long
Private gRTotal() As Long
Private gROps() As Long
Private gRNextIns() As Double
Private gRNextVer() As Double
Private gRQN() As Long
Private gRQP() As Long
Private gRQPr() As Double
Private gRQIns() As Double
Private gRQV() As Double
Private gRCount() As Long
Private gRVer() As Double
Private gRUsing() As Long
Private gRQueued() As Boolean
Private gRSt() As Variant
Private gRWait() As Variant
Private gSV() As Variant
Private gSV0() As Variant
' Stage 7b: each resource's units at the start and units still to lose, its
' units in use in the order taken (patient, start), a pre-emptive resource's
' priorities of its users and of those waiting after losing a unit with the
' time they still need, and what the model fixes (the event that ends a use
' of a pre-emptive resource, the event a resource whose units change at set
' times gives the next in line); group sessions' places, interval, first
' time and places booked; the plan of changes of units (each step's time,
' resource and units, the distinct times, the next).
Private gRSize0() As Long
Private gRPend() As Long
Private gRUN() As Long
Private gRUP() As Long
Private gRUT() As Double
Private gRPrio() As Variant
Private gRWPrio() As Variant
Private gRLeft() As Variant
Private gRPreEnd() As Long
Private gRResume() As Long
Private gSSeats() As Long
Private gBSize() As Long
Private gTKey() As Double
Private gTVal() As Double
Private gTGStart() As Long
Private gTGLen() As Long
Private gTGBy() As Double
Private gTFirst() As Long
Private gTNG() As Long
Private gTName() As String
Private gTByOn() As Boolean
Private gTNGroups As Long
Private gTNRows As Long
Private gBWait() As Variant
Private gBLen() As Long
Private gKLevel0() As Double
Private gKIn0() As Double
Private gKOut0() As Double
Private gKLevel() As Double
Private gKAt() As Double
Private gKIn() As Double
Private gKOut() As Double
Private gSInt() As Double
Private gSFirst() As Double
Private gSCnt() As Variant
Private gSLen() As Long
Private gPlT() As Double
Private gPlR() As Long
Private gPlU() As Long
Private gPlN As Long
Private gPlTimes() As Double
Private gPlNT As Long
Private gPlK As Long
' Stage 7c: linked patients' groups, found once per strategy (the strategy
' they are for, each patient's group, each group's first place and size in
' the patients ordered by group, each patient's value of the item of the
' groups by kind: 0 missing, 1 a number, 2 text), and the other patients of
' the current patient's group found by the last call.
Private gGrpFor As Long
Private gGrpOf() As Long
Private gGrpFirst() As Long
Private gGrpLen() As Long
Private gGrpIdx() As Long
Private gGrpKind() As Long
Private gGrpNum() As Double
Private gGrpStr() As String
Private gGrpOthers() As Long
' Stage 8c: the PSA run again by the macro (PexPsaInfo): the samples, the
' sheet and first row and column of the results, and the cells psa_run and
' psa_use on their sheet.
Private gPsaN As Long
Private gPsaSheet As String
Private gPsaRow As Long
Private gPsaCol As Long
Private gPsaRunSheet As String
Private gPsaRunCell As String
Private gPsaUseCell As String
' Stage 9a: the one-way analysis run by the macro (PexDsaInfo): its runs, its
' sheet, the row of run 0 (the base case) and the first strategy's column of
' costs (each strategy's costs and QALYs three columns on), and dsa_run.
Private gDsaN As Long
Private gDsaSheet As String
Private gDsaRow As Long
Private gDsaCol As Long
Private gDsaRunCell As String
' Stage 9b: the two-way analysis run by the macro (PexTwowayInfo): the grid's
' size and sheet, the row of the first block's values of x (each block a step
' further down), the comparator, and the cells tw_x, tw_y and tw_wtp.
Private gTwN As Long
Private gTwSheet As String
Private gTwCorner As Long
Private gTwStep As Long
Private gTwComp As Long
Private gTwXCell As String
Private gTwYCell As String
Private gTwWtpCell As String
Private gTwXFormula As String
Private gTwYFormula As String
' Stage 9c: the threshold analysis run by the macro (PexThresholdInfo): the
' grid's size, sheet and first row, the first row of the thresholds, the cell
' of the status, the tolerance as a share of the range, the intervention and
' comparator, and the cells thr_x, the net benefit and thr_wtp.
Private gThrN As Long
Private gThrSheet As String
Private gThrGrid As Long
Private gThrOut As Long
Private gThrStatus As String
Private gThrTolF As Double
Private gThrI As Long
Private gThrC As Long
Private gThrXCell As String
Private gThrFCell As String
Private gThrWtpCell As String
Private gThrXFormula As String
)---"

.pex_vba_sim_engine <- r"---(
' The run -------------------------------------------------------------------

Public Sub PEX_RunSimulation()
    Dim res() As Variant, t0 As Double, msg As String
    On Error GoTo Failed
    t0 = Timer
    PexQuiet True
    PexRunAll res
    PexWrite res, Timer - t0
    PexQuiet False
    Exit Sub
Failed:
    msg = PexWhere(Err.Description)
    PexQuiet False
    PexFailed msg
End Sub

' The PSA run again by the macro (stage 8c): each sample of PExEasy's PSA
' (Live PSA samples) becomes the parameters' values (psa_run on Live PSA),
' the workbook is recalculated and the simulation run with the base case's
' random numbers, made again from their places in the distributions where a
' sample changes a draw's parameters; each strategy's mean costs and QALYs go
' to Live PSA runs, and Live PSA then uses them (psa_use 2). PExEasy's PSA
' gave each sample random numbers of its own, so the two differ by chance.
Public Sub PEX_RunPSA()
    Dim res() As Variant, out() As Variant, s As Long, p As Long, r As Long, sample As Long
    Dim cost As Double, qaly As Double, t0 As Double, msg As String
    On Error GoTo Failed
    PexPsaInfo
    If gPsaN = 0 Then
        PexFailed "the workbook has no PSA to run again"
        Exit Sub
    End If
    t0 = Timer
    PexQuiet True
    ReDim out(1 To gPsaN, 1 To 2 * PEX_N_STRATEGIES)
    For sample = 1 To gPsaN
        Worksheets(gPsaRunSheet).Range(gPsaRunCell).Value = sample
        Application.Calculate
        PexRunAll res
        For s = 1 To PEX_N_STRATEGIES
            cost = 0
            qaly = 0
            For p = 1 To PEX_N_PATIENTS
                r = (s - 1) * PEX_N_PATIENTS + p
                cost = cost + res(r, 3)
                qaly = qaly + res(r, 4)
            Next p
            out(sample, 2 * s - 1) = cost / PEX_N_PATIENTS
            out(sample, 2 * s) = qaly / PEX_N_PATIENTS
        Next s
    Next sample
    With Worksheets(gPsaSheet)
        .Range(.Cells(gPsaRow, gPsaCol), _
            .Cells(gPsaRow + gPsaN - 1, gPsaCol + 2 * PEX_N_STRATEGIES - 1)).Value = out
    End With
    ' The base case again, on the sheet Simulation.
    sample = 0
    Worksheets(gPsaRunSheet).Range(gPsaRunCell).Value = 0
    Application.Calculate
    PexRunAll res
    PexWrite res, Timer - t0
    Worksheets(gPsaRunSheet).Range(gPsaUseCell).Value = 2
    PexQuiet False
    Exit Sub
Failed:
    msg = PexWhere(Err.Description)
    If sample > 0 Then msg = msg & " (sample " & sample & " of the PSA)"
    On Error Resume Next
    Worksheets(gPsaRunSheet).Range(gPsaRunCell).Value = 0
    PexQuiet False
    PexFailed msg
End Sub

' The one-way analysis run by the macro (stage 9a): each run of PExEasy's
' analysis (Live DSA) sets its parameter (dsa_run), the workbook is
' recalculated and the simulation run with the base case's random numbers,
' as PExEasy's analysis runs each with the base case's seed; each strategy's
' mean costs and QALYs go to the run's row on Live DSA. The base case (run 0)
' runs last, for the sheet Simulation.
Public Sub PEX_RunDSA()
    Dim res() As Variant, s As Long, p As Long, r As Long, run As Long, t0 As Double
    Dim cost As Double, qaly As Double, msg As String, k As Long
    On Error GoTo Failed
    PexDsaInfo
    If gDsaN = 0 Then
        PexFailed "the workbook has no one-way analysis to run again"
        Exit Sub
    End If
    t0 = Timer
    PexQuiet True
    For k = 1 To gDsaN + 1
        If k > gDsaN Then run = 0 Else run = k
        Worksheets(gDsaSheet).Range(gDsaRunCell).Value = run
        Application.Calculate
        PexRunAll res
        For s = 1 To PEX_N_STRATEGIES
            cost = 0
            qaly = 0
            For p = 1 To PEX_N_PATIENTS
                r = (s - 1) * PEX_N_PATIENTS + p
                cost = cost + res(r, 3)
                qaly = qaly + res(r, 4)
            Next p
            With Worksheets(gDsaSheet)
                .Cells(gDsaRow + run, gDsaCol + 3 * (s - 1)).Value = cost / PEX_N_PATIENTS
                .Cells(gDsaRow + run, gDsaCol + 3 * (s - 1) + 1).Value = qaly / PEX_N_PATIENTS
            End With
        Next s
    Next k
    PexWrite res, Timer - t0
    PexQuiet False
    Exit Sub
Failed:
    msg = PexWhere(Err.Description)
    If run > 0 Then msg = msg & " (run " & run & " of the one-way analysis)"
    On Error Resume Next
    Worksheets(gDsaSheet).Range(gDsaRunCell).Value = 0
    PexQuiet False
    PexFailed msg
End Sub

' The scenarios' and subgroups' runs by the macro (stage 9d): each run sets
' its sheet's run cell, the workbook is recalculated and the simulation run
' with the base case's random numbers, as pex_run_scenarios() and
' pex_run_subgroups() run each; each strategy's mean costs, QALYs and life
' years go in the run's row. The base case runs last, for the sheet
' Simulation.
Public Sub PEX_RunScenarios()
    Dim sheetName As String, nRuns As Long, rowZero As Long, runCell As String
    Dim outCols As Variant
    PexScenarioInfo sheetName, nRuns, rowZero, runCell, outCols
    PexRunRuns "scenario", sheetName, nRuns, rowZero, runCell, outCols
End Sub

Public Sub PEX_RunSubgroups()
    Dim sheetName As String, nRuns As Long, rowZero As Long, runCell As String
    Dim outCols As Variant
    PexSubgroupInfo sheetName, nRuns, rowZero, runCell, outCols
    PexRunRuns "subgroup", sheetName, nRuns, rowZero, runCell, outCols
End Sub

Private Sub PexRunRuns(ByVal what As String, ByVal sheetName As String, ByVal nRuns As Long, _
        ByVal rowZero As Long, ByVal runCell As String, outCols As Variant)
    Dim res() As Variant, s As Long, p As Long, r As Long, run As Long, k As Long
    Dim j As Long, sums(1 To 3) As Double, t0 As Double, msg As String
    On Error GoTo Failed
    If nRuns = 0 Then
        PexFailed "the workbook has no " & what & "s to run again"
        Exit Sub
    End If
    t0 = Timer
    PexQuiet True
    For k = 1 To nRuns + 1
        If k > nRuns Then run = 0 Else run = k
        Worksheets(sheetName).Range(runCell).Value = run
        Application.Calculate
        PexRunAll res
        For s = 1 To PEX_N_STRATEGIES
            For j = 1 To 3
                sums(j) = 0
            Next j
            For p = 1 To PEX_N_PATIENTS
                r = (s - 1) * PEX_N_PATIENTS + p
                For j = 1 To 3
                    sums(j) = sums(j) + res(r, 2 + j)
                Next j
            Next p
            For j = 1 To 3
                Worksheets(sheetName).Cells(rowZero + run, _
                    outCols(LBound(outCols) + 3 * (s - 1) + j - 1)).Value = sums(j) / PEX_N_PATIENTS
            Next j
        Next s
    Next k
    PexWrite res, Timer - t0
    PexQuiet False
    Exit Sub
Failed:
    msg = PexWhere(Err.Description)
    If run > 0 Then msg = msg & " (" & what & " " & run & ")"
    On Error Resume Next
    Worksheets(sheetName).Range(runCell).Value = 0
    PexQuiet False
    PexFailed msg
End Sub

' The two-way analysis run by the macro (stage 9b): each point of the grid on
' Live two-way sets its two parameters (tw_x from the values along the top,
' tw_y from those down the side), the workbook is recalculated and the
' simulation run with the base case's random numbers, as pex_twoway() runs
' each point; the first block gets the best strategy's number (the first of
' the largest net benefits at the analysis's threshold) and each next block a
' strategy's net benefit against the comparator. The base case runs last, for
' the sheet Simulation.
Public Sub PEX_RunTwoway()
    Dim res() As Variant, ix As Long, iy As Long, s As Long, p As Long, r As Long
    Dim b As Long, best As Long, t0 As Double, msg As String, wtp As Double
    Dim nb() As Double, cost As Double, qaly As Double, running As Boolean
    On Error GoTo Failed
    PexTwowayInfo
    If gTwN = 0 Then
        PexFailed "the workbook has no two-way analysis to run again"
        Exit Sub
    End If
    t0 = Timer
    PexQuiet True
    ReDim nb(1 To PEX_N_STRATEGIES)
    With Worksheets(gTwSheet)
        wtp = CDbl(.Range(gTwWtpCell).Value)
        running = True
        For iy = 1 To gTwN
            For ix = 1 To gTwN
                .Range(gTwXCell).Value = .Cells(gTwCorner, 2 + ix).Value
                .Range(gTwYCell).Value = .Cells(gTwCorner + iy, 2).Value
                Application.Calculate
                PexRunAll res
                For s = 1 To PEX_N_STRATEGIES
                    cost = 0
                    qaly = 0
                    For p = 1 To PEX_N_PATIENTS
                        r = (s - 1) * PEX_N_PATIENTS + p
                        cost = cost + res(r, 3)
                        qaly = qaly + res(r, 4)
                    Next p
                    nb(s) = wtp * (qaly / PEX_N_PATIENTS) - cost / PEX_N_PATIENTS
                Next s
                best = 1
                For s = 2 To PEX_N_STRATEGIES
                    If nb(s) > nb(best) Then best = s
                Next s
                .Cells(gTwCorner + iy, 2 + ix).Value = best
                b = 0
                For s = 1 To PEX_N_STRATEGIES
                    If s <> gTwComp Then
                        b = b + 1
                        .Cells(gTwCorner + b * gTwStep + iy, 2 + ix).Value = nb(s) - nb(gTwComp)
                    End If
                Next s
            Next ix
        Next iy
        .Range(gTwXCell).Formula = gTwXFormula
        .Range(gTwYCell).Formula = gTwYFormula
        running = False
    End With
    Application.Calculate
    PexRunAll res
    PexWrite res, Timer - t0
    PexQuiet False
    Exit Sub
Failed:
    msg = PexWhere(Err.Description)
    If running Then msg = msg & " (point " & ix & ", " & iy & " of the two-way grid)"
    On Error Resume Next
    Worksheets(gTwSheet).Range(gTwXCell).Formula = gTwXFormula
    Worksheets(gTwSheet).Range(gTwYCell).Formula = gTwYFormula
    PexQuiet False
    PexFailed msg
End Sub

' An error's message with the patient, strategy and time the run stopped at.
Private Function PexWhere(ByVal msg As String) As String
    If gPatient > 0 Then
        msg = msg & " (patient " & gPatient
        If gStrategy > 0 Then msg = msg & ", strategy " & PexStrategyName(gStrategy)
        If gNRows > 0 Then msg = msg & ", time " & CStr(gTime)
        msg = msg & ")"
    End If
    PexWhere = msg
End Function

' The simulation of every strategy from the workbook's inputs: each
' patient's row of each strategy into res.
Private Sub PexRunAll(res() As Variant)
    Dim p As Long, s As Long, k As Long
    PexModelInfo
    PexReadInputs
    PexLoadDraws
    gReplayed = 0
    gChanged = 0
    gOwn = 0
    gCont = 0
    gDblMax = PexDblMax()
    gSeedOn = False
    gInStep = True
    gOff = 0
    ReDim res(1 To PEX_N_PATIENTS * PEX_N_STRATEGIES, 1 To 8 + PEX_N_KEPT)
    ReDim gEvTime(1 To PEX_N_EVENTS)
    ReDim gEvOn(1 To PEX_N_EVENTS)
    ReDim gRowTime(1 To 64)
    ReDim gRowPat(1 To 64)
    ReDim gIdx(1 To 64)
    ReDim gRowVal(1 To PEX_N_OUTCOMES + 1, 1 To 64)
    ReDim gRowCl(1 To PEX_N_OUTCOMES + 1, 1 To 64)
    ReDim gRowCs(1 To PEX_N_OUTCOMES + 1, 1 To 64)
    ReDim gRowCm(1 To PEX_N_OUTCOMES + 1, 1 To 64)
    ReDim gRowSet(1 To PEX_N_OUTCOMES + 1, 1 To 64)
    ReDim gWrote(1 To PEX_N_OUTCOMES + 1)
    ReDim gStreamNum(1 To PEX_N_STREAMS + 1, 1 To 1)
    ReDim gStreamSize(1 To PEX_N_STREAMS + 1)
    ReDim gStreamAt(1 To PEX_N_STREAMS + 1)
    ReDim gStreamLast(1 To PEX_N_STREAMS + 1)
    gStreamCap = 1
    PexLoadPatientData
    PexLoadTables
    gPdRows = Empty
    gArrival = 0
    gPatient = 0
    gStrategy = 0
    PexGroup 0, 0
    ' The resources, made after the parameters and calculations and before the
    ' run's items, which can read them; each strategy gets a copy of their
    ' state after the run's items.
    PexResDim
    PexResources
    PexRunItems
    For k = 1 To PEX_N_RES
        gSV0(k) = gSV(k)
    Next k
    PexSaveRun
    If PEX_SHARED Then
        For s = 1 To PEX_N_STRATEGIES
            gStrategy = s
            PexRunShared res
        Next s
    Else
        For p = 1 To PEX_N_PATIENTS
            gPatient = p
            gStrategy = 0
            PexRestoreRun
            PexGroup p, 0
            PexPart 1
            PexPatientItems
            PexSavePatient
            For s = 1 To PEX_N_STRATEGIES
                gStrategy = s
                PexRestorePatient
                PexGroup p, s
                PexRunStrategy
                PexResult res
            Next s
        Next p
    End If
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
    PexPart 2
    PexStrategyItems
    ' The items' changes due at the start, then the change event at the next.
    If PEX_N_CHANGES > 0 Then gEvTime(PEX_CHANGE_EV) = PexChanges(2, gArrival)
    PexPart 3
    PexStart
    finite = False
    For k = 1 To PEX_N_EVENTS
        gEvOn(k) = True
        If gEvTime(k) < PEX_INF And k <= PEX_N_MODEL_EVENTS Then finite = True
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
        For k = 1 To PEX_N_OUTCOMES
            gWrote(k) = False
        Next k
        If PEX_EVENT_STREAMS Then PexEvPart ev
        PexReact ev
        PexAddRow gPatient
        If gEnd Then Exit Do
    Loop
    ' (A ReDim in a one-line If makes LibreOffice skip the lines after it when
    ' the condition is false.)
    If gNRows > UBound(gIdx) Then
        ReDim gIdx(1 To gNRows)
    End If
    For k = 1 To gNRows
        gIdx(k) = k
    Next k
    PexTotals 0, gNRows
End Sub

' The patient's row of results in the strategy.
Private Sub PexResult(res() As Variant)
    Dim r As Long, k As Long
    r = (gStrategy - 1) * PEX_N_PATIENTS + gPatient
    res(r, 1) = PexStrategyName(gStrategy)
    res(r, 2) = gPatient
    For k = 1 To 6
        res(r, 2 + k) = gTot(k)
    Next k
    For k = 1 To PEX_N_KEPT
        res(r, 8 + k) = PexKept(k)
    Next k
End Sub

' Changes at set times (item 258), as the engine makes them: mode 1 the
' parameters' changes due at the patient's start (before its items), mode 2
' the items' changes due at a strategy's start (before its first events),
' mode 3 those due at the change event that the strategy has not made. The
' calculations are computed again after a parameter's change, before a later
' change's formula reads them and at the end. Modes 2 and 3 keep the number
' made and give the time of the next change (PEX_INF when none is left).
Private Function PexChanges(ByVal mode As Long, ByVal upto As Double) As Double
    Dim k As Long, m As Long, k0 As Long, stale As Boolean, doIt As Boolean
    m = 0
    For k = 1 To PEX_N_CHANGES
        If PexChangeAt(k) <= upto Then m = k
    Next k
    If mode = 3 Then k0 = gChangeN + 1 Else k0 = 1
    stale = False
    For k = k0 To m
        Select Case mode
            Case 1: doIt = PexChangeKind(k) = 1
            Case 2: doIt = PexChangeKind(k) = 2
            Case Else: doIt = True
        End Select
        If doIt Then
            If stale Then
                PexRecalc
                stale = False
            End If
            If PexChangeMake(k, mode = 3) Then stale = True
        End If
    Next k
    If stale Then PexRecalc
    If mode = 1 Then Exit Function
    If m > gChangeN Or mode = 2 Then gChangeN = m
    If gChangeN < PEX_N_CHANGES Then
        PexChanges = PexChangeAt(gChangeN + 1)
    Else
        PexChanges = PEX_INF
    End If
End Function

' The change event: the changes due by now, then the event at the next while
' the patient has another event.
Private Sub PexChangeEvent()
    Dim nxt As Double
    nxt = PexChanges(3, gTime)
    If nxt < PEX_INF And PexChangeReal() Then PexSchedule PEX_CHANGE_EV, nxt
End Sub

' TRUE when the patient has a pending event other than the change event.
Private Function PexChangeReal() As Boolean
    Dim k As Long
    For k = 1 To PEX_N_EVENTS
        If k <> PEX_CHANGE_EV And PexPending(k) Then
            PexChangeReal = True
            Exit Function
        End If
    Next k
End Function

' TRUE when the patient's event k is pending at a finite time (with patients
' on one clock, in the queue of every patient's events).
Private Function PexPending(ByVal k As Long) As Boolean
    If PEX_SHARED Then
        If gQOn(gPatient, k) Then PexPending = gQT(gPatient, k) < PEX_INF
    ElseIf gEvOn(k) Then
        PexPending = gEvTime(k) < PEX_INF
    End If
End Function

' Last in each reaction to an event of the model: the change event goes once
' it is the patient's only pending event, as it would make the patient's run
' last until it.
Private Sub PexChangeGuard()
    Dim k As Long, n As Long, kl As Long
    n = 0
    For k = 1 To PEX_N_EVENTS
        If PexPending(k) Then
            n = n + 1
            kl = k
        End If
    Next k
    If n = 1 And kl = PEX_CHANGE_EV Then
        If PEX_SHARED Then
            gQOn(gPatient, PEX_CHANGE_EV) = False
        Else
            gEvOn(PEX_CHANGE_EV) = False
        End If
    End If
End Sub

' A parameter's new value at a change at a set time: one finite number.
Private Function PexChangeParameter(ByVal v As Variant, ByVal what As String) As Double
    If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Or _
            VarType(v) = vbBoolean Then
        PexStop "In " & what & ": a parameter takes one finite number, not " & PexText(v)
    End If
    If Abs(v) >= PEX_INF Then
        PexStop "In " & what & ": a parameter takes one finite number, not " & PexText(v)
    End If
    PexChangeParameter = CDbl(v)
End Function

' The new value of an outcome or an item kept for each patient at a change at
' a set time: one number (or TRUE or FALSE).
Private Function PexChangeNumber(ByVal v As Variant, ByVal what As String, _
        ByVal nm As String) As Variant
    Dim bad As Boolean
    bad = IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString
    If Not bad And VarType(v) <> vbBoolean Then bad = Abs(v) >= PEX_INF
    If bad Then
        PexStop "In " & what & ": " & nm & " is an outcome or kept for each patient, so it " & _
            "takes one number, not " & PexText(v)
    End If
    PexChangeNumber = v
End Function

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
' Counted backward (PEX_BACKWARD), each event counts from the event before it
' (from 0 for the first), with each ongoing value that of the next event that
' set it (or the last event's), as WARDEN fills it back. The patient's n rows
' are gIdx(off + 1) to gIdx(off + n), in the order of its events.
Private Sub PexTotals(ByVal off As Long, ByVal n As Long)
    Dim jj As Long, j As Long, k As Long, t0 As Double, t1 As Double, v As Double
    Dim d As Double, u As Double, rate As Double, lr As Double, lc As Double, lq As Double
    For k = 1 To 6
        gTot(k) = 0
    Next k
    lc = PexLog1p(gDrc)
    lq = PexLog1p(gDrq)
    If PEX_BACKWARD Then
        For k = 1 To PEX_N_OUTCOMES
            If gOutAccrual(k) = 0 Then
                For jj = n - 1 To 1 Step -1
                    j = gIdx(off + jj)
                    If Not gRowSet(k, j) Then gRowVal(k, j) = gRowVal(k, gIdx(off + jj + 1))
                Next jj
            End If
        Next k
    End If
    For jj = 1 To n
        j = gIdx(off + jj)
        If PEX_BACKWARD Then
            If jj = 1 Then t0 = 0 Else t0 = gRowTime(gIdx(off + jj - 1))
            t1 = gRowTime(j)
        Else
            t0 = gRowTime(j)
            If jj < n Then t1 = gRowTime(gIdx(off + jj + 1)) Else t1 = t0
        End If
        For k = 1 To PEX_N_OUTCOMES
            v = gRowVal(k, j)
            If gOutKind(k) = 1 Then
                rate = gDrc
                lr = lc
            Else
                rate = gDrq
                lr = lq
            End If
            If gDrN > 0 Then
                ' Rates that change after some years (D413), a first rate of 0
                ' included (D417).
                If gOutAccrual(k) = 1 Then
                    If PEX_BACKWARD Then d = v * Exp(-PexDiscLog(t1, gOutKind(k))) _
                        Else d = v * Exp(-PexDiscLog(t0, gOutKind(k)))
                    u = v
                ElseIf gOutAccrual(k) = 2 Then
                    u = PexCycles(0, t0, t1, v, gRowCl(k, j), gRowCs(k, j), gRowCm(k, j))
                    d = v * PexDiscCycles(t0, gRowCl(k, j), _
                        PexCycles(0, t0, t1, 1, gRowCl(k, j), gRowCs(k, j), gRowCm(k, j)), _
                        gOutKind(k))
                Else
                    d = v * (PexDiscArea(t1, gOutKind(k)) - PexDiscArea(t0, gOutKind(k)))
                    u = v * (t1 - t0)
                End If
            ElseIf gOutAccrual(k) = 1 Then
                If PEX_BACKWARD Then d = v * (1 + rate) ^ (-t1) Else d = v * (1 + rate) ^ (-t0)
                u = v
            ElseIf gOutAccrual(k) = 2 Then
                d = PexCycles(rate, t0, t1, v, gRowCl(k, j), gRowCs(k, j), gRowCm(k, j))
                u = PexCycles(0, t0, t1, v, gRowCl(k, j), gRowCs(k, j), gRowCm(k, j))
            Else
                d = PexOngoing(rate, lr, t0, t1, v)
                u = v * (t1 - t0)
            End If
            If gOutKind(k) = 1 Then
                gTot(1) = gTot(1) + gOutWeight(k) * d
                gTot(4) = gTot(4) + gOutWeight(k) * u
            ElseIf gOutKind(k) = 2 Then
                If gOutAccrual(k) = 0 Then
                    d = d / gClock
                    u = u / gClock
                End If
                gTot(2) = gTot(2) + d
                gTot(5) = gTot(5) + u
            End If
        Next k
        If gDrN > 0 Then
            gTot(3) = gTot(3) + PexDiscArea(t1, 2) - PexDiscArea(t0, 2)
        Else
            gTot(3) = gTot(3) + PexOngoing(gDrq, lq, t0, t1, 1)
        End If
        gTot(6) = gTot(6) + (t1 - t0)
    Next jj
    gTot(3) = gTot(3) / gClock
    gTot(6) = gTot(6) / gClock
End Sub

' Rates that change after some years (D413), as PExEasy's .pex_disc_*():
' the rate of costs (kind 1) or effects of period k, 0 before the first
' change.
Private Function PexDiscRate(ByVal k As Long, ByVal kind As Long) As Double
    If k = 0 Then
        If kind = 1 Then PexDiscRate = gDrc Else PexDiscRate = gDrq
    ElseIf kind = 1 Then
        PexDiscRate = gDrcA(k)
    Else
        PexDiscRate = gDrqA(k)
    End If
End Function

' The logarithm of the discount factor at t: the first rate before the first
' change (and before 0), then each rate for the time spent in its period.
Private Function PexDiscLog(ByVal t As Double, ByVal kind As Long) As Double
    Dim k As Long, out As Double, e As Double, x As Double
    If t < gDrB(1) Then x = t Else x = gDrB(1)
    out = PexLog1p(PexDiscRate(0, kind)) * x
    For k = 1 To gDrN
        If k < gDrN Then e = gDrB(k + 1) Else e = PEX_INF
        If t < e Then x = t Else x = e
        x = x - gDrB(k)
        If x > 0 Then out = out + PexLog1p(PexDiscRate(k, kind)) * x
    Next k
    PexDiscLog = out
End Function

' The discounted time of a period's piece of length x at rate r per unit.
Private Function PexDiscPiece(ByVal r As Double, ByVal x As Double) As Double
    Dim rho As Double
    rho = PexLog1p(r)
    If rho = 0 Then PexDiscPiece = x Else PexDiscPiece = -PexExpm1(-rho * x) / rho
End Function

' The discounted time from 0 to t (negative for t below 0).
Private Function PexDiscArea(ByVal t As Double, ByVal kind As Long) As Double
    Dim k As Long, out As Double, e As Double, x As Double
    If t < gDrB(1) Then x = t Else x = gDrB(1)
    out = PexDiscPiece(PexDiscRate(0, kind), x)
    For k = 1 To gDrN
        If k < gDrN Then e = gDrB(k + 1) Else e = PEX_INF
        If t < e Then x = t Else x = e
        x = x - gDrB(k)
        If x > 0 Then
            out = out + Exp(-PexDiscLog(gDrB(k), kind)) * PexDiscPiece(PexDiscRate(k, kind), x)
        End If
    Next k
    PexDiscArea = out
End Function

' The sum of the discount factors of n cycles of length clen, the j-th at
' t0 plus j - 1 cycles, as WARDEN discounts them: period by period, each a
' geometric series.
Private Function PexDiscCycles(ByVal t0 As Double, ByVal clen As Double, ByVal n As Double, _
        ByVal kind As Long) As Double
    Dim k As Long, first As Double, last As Double, m As Double, rho As Double, out As Double
    Dim lo As Double, hi As Double, geo As Double
    out = 0
    For k = 0 To gDrN
        If k = 0 Then
            first = 0
        Else
            lo = gDrB(k)
            first = -Int(-((lo - t0) / clen))
            If first < 0 Then first = 0
        End If
        If k = gDrN Then
            last = n - 1
        Else
            hi = gDrB(k + 1)
            last = -Int(-((hi - t0) / clen)) - 1
            If last > n - 1 Then last = n - 1
        End If
        m = last - first + 1
        If m > 0 Then
            rho = PexLog1p(PexDiscRate(k, kind))
            If rho = 0 Then
                geo = m
            Else
                geo = PexExpm1(-rho * clen * m) / PexExpm1(-rho * clen)
            End If
            out = out + Exp(-PexDiscLog(t0 + first * clen, kind)) * geo
        End If
    Next k
    PexDiscCycles = out
End Function

' WARDEN's continuous discounting of a value counted from t0 to t1.
Private Function PexOngoing(ByVal rate As Double, ByVal lr As Double, ByVal t0 As Double, _
        ByVal t1 As Double, ByVal v As Double) As Double
    If rate = 0 Then
        PexOngoing = v * (t1 - t0)
    Else
        PexOngoing = (v / (-lr)) * (Exp(-lr * t1) - Exp(-lr * t0))
    End If
End Function

' WARDEN's discounting of a value counted once per cycle of length clen from
' start, at most most cycles (Null: no limit), from t0 to t1.
Private Function PexCycles(ByVal rate As Double, ByVal t0 As Double, ByVal t1 As Double, _
        ByVal v As Double, ByVal clen As Double, ByVal start As Double, _
        ByVal most As Variant) As Double
    Dim total As Double, before As Double, n As Double, x As Double, s As Double
    Dim d As Double, eff As Double
    total = -Int(-((t1 - start) / clen))
    before = -Int(-((t0 - start) / clen))
    If total < 0 Then total = 0
    If before < 0 Then before = 0
    n = total - before
    x = t1 - start
    If t0 = t1 And x - clen * Fix(x / clen) = 0 Then n = n + 1
    eff = n
    If Not IsNull(most) Then
        If most < PEX_INF Then
            x = most - before
            If x < 0 Then x = 0
            If x < eff Then eff = x
        End If
    End If
    If rate = 0 Then
        PexCycles = v * eff
    Else
        s = (1 + rate) ^ clen - 1
        If t0 = 0 Then d = -1 Else d = t0 / clen - 1
        PexCycles = v * (1 - (1 + s) ^ (-eff)) / (s * (1 + s) ^ d)
    End If
End Function

' The queue: schedule, change a pending event's time, remove, read ----------

' With patients on one clock (PEX_SHARED), the patient's events are in the
' queue of every patient's events.
Private Sub PexSchedule(ByVal ev As Long, ByVal t As Variant)
    If PEX_SHARED Then
        PexQPush gPatient, ev, PexTimeOf(t, ev)
        Exit Sub
    End If
    gEvTime(ev) = PexTimeOf(t, ev)
    gEvOn(ev) = True
End Sub

Private Sub PexChangeTime(ByVal ev As Long, ByVal t As Variant)
    Dim v As Double
    v = PexTimeOf(t, ev)
    If PEX_SHARED Then
        If gQOn(gPatient, ev) Then PexQPush gPatient, ev, v
        Exit Sub
    End If
    If gEvOn(ev) Then gEvTime(ev) = v
End Sub

Private Sub PexRemove(ByVal ev As Long)
    If PEX_SHARED Then
        gQOn(gPatient, ev) = False
        Exit Sub
    End If
    gEvOn(ev) = False
End Sub

' A patient's arrival time (D330): one number of years, 0 or more.
Private Function PexArrival(ByVal t As Variant) As Double
    If IsArray(t) Or IsNull(t) Or IsEmpty(t) Or VarType(t) = vbString Or _
            VarType(t) = vbBoolean Then
        PexStop "the arrival time of a patient must be one number of years, 0 or more, not " & _
            PexText(t)
    End If
    If t < 0 Or t >= PEX_INF Then
        PexStop "the arrival time of a patient must be one number of years, 0 or more, not " & _
            PexText(t)
    End If
    PexArrival = CDbl(t)
End Function

' A time a reaction gives event ev, since the patient's arrival, on the
' analysis's clock (D330).
Private Function PexOnClock(ByVal t As Variant, ByVal ev As Long) As Double
    PexOnClock = gArrival + PexTimeOf(t, ev)
End Function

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
    If PEX_SHARED Then
        If Not gQOn(gPatient, ev) Then
            PexStop "get_event(""" & PexEventName(ev) & """): the event is not pending"
        End If
        PexGetEvent = gQT(gPatient, ev)
        Exit Function
    End If
    If Not gEvOn(ev) Then
        PexStop "get_event(""" & PexEventName(ev) & """): the event is not pending"
    End If
    PexGetEvent = gEvTime(ev)
End Function

Private Function PexHasEvent(ByVal ev As Long, ByVal excludeInf As Variant) As Double
    Dim t As Double
    PexHasEvent = 0
    If PEX_SHARED Then
        If Not gQOn(gPatient, ev) Then Exit Function
        t = gQT(gPatient, ev)
    Else
        If Not gEvOn(ev) Then Exit Function
        t = gEvTime(ev)
    End If
    If PexIsTrue(excludeInf) And t >= PEX_INF Then Exit Function
    PexHasEvent = 1
End Function

' The time of the patient's own next event (with patients on one clock, the
' next of the queue can be another patient's).
Private Function PexNextEventTime() As Double
    Dim ev As Long, k As Long, found As Boolean
    If PEX_SHARED Then
        For k = 1 To PEX_N_EVENTS
            If gQOn(gPatient, k) Then
                If Not found Then
                    PexNextEventTime = gQT(gPatient, k)
                    found = True
                ElseIf gQT(gPatient, k) < PexNextEventTime Then
                    PexNextEventTime = gQT(gPatient, k)
                End If
            End If
        Next k
        If Not found Then PexStop "next_event_time(): no event is pending"
        Exit Function
    End If
    ev = PexNextEvent()
    If ev = 0 Then PexStop "next_event_time(): no event is pending"
    PexNextEventTime = gEvTime(ev)
End Function

' Functions of time: qtimecov() and adj_val() ----------------------------------

' qtimecov(): WARDEN's time to an event whose parameters change with time (its
' C++ with PExEasy's changes): steps of dt from start_time, the parameters at
' each step's start, the luck carried to the end of a step without the event.
' ka and kb are the formulas of time of a and b (kb 0 without b).
Private Function PexQTimecov(ByVal luck As Variant, ByVal ka As Long, ByVal kb As Long, _
        ByVal dist As String, ByVal dt As Variant, ByVal maxTime As Variant, _
        ByVal startTime As Variant) As Double
    Dim lk As Double, d As Double, mx As Double, st As Double, t As Double, a As Double
    Dim b As Double, lsurv As Double, lft As Double, k As Double, e As Double
    lk = PexTimedNumber(luck, "luck")
    If Not (lk >= 0 And lk < 1) Then
        PexStop "qtimecov(): luck must be a number of 0 or more and below 1, not " & PexText(luck)
    End If
    d = PexTimedNumber(dt, "dt")
    If Not (d > 0) Then PexStop "qtimecov(): dt must be a number above 0, not " & PexText(dt)
    st = PexTimedNumber(startTime, "start_time")
    If Not (st >= 0 And st < PEX_INF) Then
        PexStop "qtimecov(): start_time must be a finite number of 0 or more, not " & _
            PexText(startTime)
    End If
    mx = PexTimedNumber(maxTime, "max_time")
    If Not (mx < PEX_INF And mx >= st) Then
        PexStop "qtimecov(): max_time must be a finite number, not before start_time (" & _
            PexText(st) & "); it is " & PexText(maxTime)
    End If
    If dist <> "exp" And kb = 0 Then
        PexStop "qtimecov(): """ & dist & """ needs b_fun, the function of .time that gives " & _
            "its second parameter"
    End If
    t = st
    a = PexTimedParam(ka, t, "a", dist)
    If dist <> "exp" Then b = PexTimedParam(kb, t, "b", dist)
    lsurv = PexLsf(dist, t, a, b)
    If lk > 0 Then lft = PexQcondS(dist, lk, a, b, t, lsurv) Else lft = 0
    k = 1
    Do
        e = st + k * d
        If e > mx Then e = mx
        If t + lft <= e Then
            If lft > 0 Then PexQTimecov = t + lft Else PexQTimecov = t
            Exit Function
        End If
        lk = PexLuckStep(lsurv - PexLsf(dist, e, a, b), lk)
        If e >= mx Then
            PexQTimecov = mx
            Exit Function
        End If
        t = e
        a = PexTimedParam(ka, t, "a", dist)
        If dist <> "exp" Then b = PexTimedParam(kb, t, "b", dist)
        lsurv = PexLsf(dist, t, a, b)
        lft = PexQcondS(dist, lk, a, b, t, lsurv)
        k = k + 1
    Loop
End Function

' WARDEN's luck_adj_scalar() of the survival ratio exp(dl) at the end of a
' step: 1 - (1 - luck) * ratio, kept within 1e-9 and 1 - 1e-9.
Private Function PexLuckStep(ByVal dl As Double, ByVal luck As Double) As Double
    Dim adj As Double
    If dl > 709 Then
        adj = 0
    Else
        adj = 1 - (1 - luck) * Exp(dl)
    End If
    If adj < 0.000000001 Then adj = 0.000000001
    If adj > 0.999999999 Then adj = 0.999999999
    PexLuckStep = adj
End Function

Private Function PexTimedNumber(ByVal v As Variant, ByVal nm As String) As Double
    If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Then
        PexStop "qtimecov(): " & nm & " must be one number, not " & PexText(v)
    End If
    PexTimedNumber = CDbl(v)
End Function

' A parameter of qtimecov() at time t, checked as WARDEN checks it: one finite
' number, 0 or more or above 0 as the distribution needs.
Private Function PexTimedParam(ByVal k As Long, ByVal t As Double, ByVal par As String, _
        ByVal dist As String) As Double
    Dim v As Variant, rng As Long, role As String, kind As String
    v = PexTimedValue(k, t)
    Select Case dist & " " & par
        Case "exp a": rng = 1: role = "the rate"
        Case "weibull a", "weibullPH a", "llogis a": rng = 2: role = "the shape"
        Case "weibull b", "llogis b": rng = 2: role = "the scale"
        Case "weibullPH b": rng = 1: role = "the scale"
        Case "gompertz a": rng = 0: role = "the shape"
        Case "gompertz b": rng = 1: role = "the rate"
        Case "lnorm a": rng = 0: role = "the mean of the log of the time"
        Case "lnorm b": rng = 2: role = "the SD of the log of the time"
        Case "norm a": rng = 0: role = "the mean"
        Case "norm b": rng = 2: role = "the SD"
    End Select
    If rng = 0 Then
        kind = "a finite number"
    ElseIf rng = 1 Then
        kind = "a finite number of 0 or more"
    Else
        kind = "a finite number above 0"
    End If
    If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Then
        PexStop "qtimecov() with """ & dist & """: " & par & " (" & role & ") must be one " & _
            "number, at time " & PexText(t)
    End If
    If Abs(v) >= PEX_INF Or (rng = 1 And v < 0) Or (rng = 2 And v <= 0) Then
        PexStop "qtimecov() with """ & dist & """: " & par & " (" & role & ") must be " & _
            kind & ", not " & PexText(v) & ", at time " & PexText(t)
    End If
    PexTimedParam = CDbl(v)
End Function

' The log of the survival at t (WARDEN's lsf_*).
Private Function PexLsf(ByVal dist As String, ByVal t As Double, ByVal a As Double, _
        ByVal b As Double) As Double
    Dim x As Double
    Select Case dist
        Case "exp"
            PexLsf = PexPexp(t, a, 0, 1)
        Case "weibull"
            PexLsf = PexPweibull(t, a, b, 0, 1)
        Case "weibullPH"
            If t < 0 Or b = 0 Then PexLsf = 0 Else PexLsf = -b * t ^ a
        Case "llogis"
            If t < 0 Then PexLsf = 0 Else PexLsf = -PexLog1p((t / b) ^ a)
        Case "gompertz"
            If t < 0 Or b = 0 Then
                PexLsf = 0
            ElseIf a = 0 Then
                PexLsf = -b * t
            Else
                x = a * t
                If x = 0 Then PexLsf = -b * t Else PexLsf = -b * t * (PexExpm1(x) / x)
            End If
        Case "lnorm"
            PexLsf = PexPlnorm(t, a, b, 0, 1)
        Case "norm"
            PexLsf = PexPnorm(t, a, b, 0, 1)
    End Select
End Function

' The time left to the event from t with luck (WARDEN's qcond_*_s), lsp the
' log of the survival at t.
Private Function PexQcondS(ByVal dist As String, ByVal luck As Double, ByVal a As Double, _
        ByVal b As Double, ByVal t As Double, ByVal lsp As Double) As Double
    Dim bs As Double, x As Double
    Select Case dist
        Case "exp"
            PexQcondS = -PexLog1p(-luck) / a
        Case "weibull"
            PexQcondS = ((t / b) ^ a - PexLog1p(-luck)) ^ (1 / a) * b - t
        Case "weibullPH"
            bs = t ^ a - PexLog1p(-luck) / b
            If bs < 0 Then
                PexStop "qtimecov(): the time left to the event is not a number at time " & _
                    PexText(t)
            End If
            PexQcondS = bs ^ (1 / a) - t
        Case "llogis"
            PexQcondS = b * ((1 / (1 - luck)) * (luck + (t / b) ^ a)) ^ (1 / a) - t
        Case "gompertz"
            If b = 0 Then
                PexQcondS = PEX_INF
            ElseIf a = 0 Then
                PexQcondS = -PexLog1p(-luck) / b
            Else
                x = -((a / b) * PexLog1p(-luck) / (PexExpm1(a * t) + 1))
                If x <= -1 Then PexQcondS = PEX_INF Else PexQcondS = (1 / a) * PexLog1p(x)
            End If
        Case "lnorm"
            PexQcondS = PexQlnorm(lsp + PexLog1p(-luck), a, b, 0, 1) - t
        Case "norm"
            PexQcondS = PexQnorm(lsp + PexLog1p(-luck), a, b, 0, 1) - t
    End Select
End Function

' adj_val(): WARDEN's mean of a formula of time over from to to, at steps of
' by (the last step to `to`), each value taken at its step's start; weighted
' by each step's discounted length where a discount rate is given, else by
' its length.
Private Function PexAdjVal(ByVal fromT As Variant, ByVal toT As Variant, ByVal byT As Variant, _
        ByVal k As Long, ByVal disc As Variant, ByVal hasDisc As Boolean) As Double
    Dim f As Double, tt As Double, by As Double, dur As Double, n As Long, i As Long, m As Long
    Dim t0 As Double, t1 As Double, v As Variant, w As Double, sw As Double, sv As Double
    Dim r As Double, lr As Double, times() As Double
    f = CDbl(fromT)
    tt = CDbl(toT)
    by = CDbl(byT)
    dur = tt - f
    If dur < 0 Then PexStop "adj_val(): curtime - nexttime is negative (negative duration)"
    If dur = 0 Then
        PexAdjVal = 0
        Exit Function
    End If
    If hasDisc Then
        r = CDbl(disc)
        If r >= PEX_INF Then
            PexAdjVal = 0
            Exit Function
        End If
        lr = PexLog1p(r)
    End If
    n = Int(dur / by)
    ReDim times(0 To n + 1)
    For i = 0 To n
        times(i) = f + by * i
    Next i
    m = n
    If times(n) < tt Then
        m = n + 1
        times(m) = tt
    End If
    sw = 0
    sv = 0
    For i = 0 To m - 1
        t0 = times(i)
        t1 = times(i + 1)
        v = PexTimedValue(k, t0)
        If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Then
            PexStop "adj_val(): NA value encountered during evaluation at time: " & PexText(t0)
        End If
        If hasDisc Then
            If r = 0 Then w = t1 - t0 Else w = PexOngoing(r, lr, t0, t1, 1)
            If w <> 0 Then sv = sv + v * w
            sw = sw + w
        Else
            sv = sv + v * (t1 - t0)
        End If
    Next i
    If hasDisc Then PexAdjVal = sv / sw Else PexAdjVal = sv / dur
End Function

' The patient data ------------------------------------------------------------

' The sheet Patient data in memory: a row for each patient, a column for each
' variable (as an array even for one cell).
Private Sub PexLoadPatientData()
    Dim one(1 To 1, 1 To 1) As Variant
    If PEX_N_PD_VARS = 0 Then Exit Sub
    If PEX_N_PD_ROWS * PEX_N_PD_VARS = 1 Then
        one(1, 1) = Worksheets(PEX_PD_SHEET).Range(PEX_PD_RANGE).Value
        gPD = one
    Else
        gPD = Worksheets(PEX_PD_SHEET).Range(PEX_PD_RANGE).Value
    End If
End Sub

' patient_value(): the patient's value of variable k (an empty cell is NA),
' from the patient's row: drawn, or the patient's own number.
Private Function PexPatientValue(ByVal k As Long) As Variant
    Dim r As Long
    If IsEmpty(gPdRows) Then r = gPatient Else r = CLng(PexNth(gPdRows, gPatient))
    If r < 1 Or r > PEX_N_PD_ROWS Then
        PexStop "patient_value(): the patient data has no row for patient " & gPatient
    End If
    If IsEmpty(gPD(r, k)) Then
        PexPatientValue = Null
    Else
        PexPatientValue = gPD(r, k)
    End If
End Function

' Variable k of the patient data, a value for each row (the weights of the
' patients' rows when they are drawn).
Private Function PexPdColumn(ByVal k As Long) As Variant
    Dim r As Long, res() As Variant
    ReDim res(1 To PEX_N_PD_ROWS)
    For r = 1 To PEX_N_PD_ROWS
        If IsEmpty(gPD(r, k)) Then res(r) = Null Else res(r) = gPD(r, k)
    Next r
    PexPdColumn = res
End Function

' Random streams (WARDEN's random_stream()) ------------------------------------

' Stream k made for the patient (or the patient in a strategy): n uniforms,
' drawn in turn by draw_n() and remembered by random_n(). A stream made once
' for a patient is one stream for all the strategies, each drawing on from
' where the one before stopped, as in PExEasy's engine.
Private Sub PexStreamNew(ByVal k As Long, ByVal n As Variant)
    Dim cnt As Long
    cnt = PexCount(n, "random_stream")
    PexStreamFill k, PexDraw("random_stream", "u", cnt, 0.0, 1.0, 0.0), cnt
    gStreamLast(k) = Empty
End Sub

Private Sub PexStreamFill(ByVal k As Long, ByVal x As Variant, ByVal cnt As Long)
    Dim j As Long
    If cnt > gStreamCap Then
        gStreamCap = cnt
        ReDim Preserve gStreamNum(1 To PEX_N_STREAMS + 1, 1 To gStreamCap)
    End If
    If cnt = 1 Then
        gStreamNum(k, 1) = CDbl(x)
    Else
        For j = 1 To cnt
            gStreamNum(k, j) = CDbl(x(LBound(x) + j - 1))
        Next j
    End If
    gStreamSize(k) = cnt
    gStreamAt(k) = 0
End Sub

' draw_n(): the stream's next number; once its numbers have run out, WARDEN
' makes the stream again, of the one number asked for.
Private Function PexStreamDraw(ByVal k As Long) As Double
    If gStreamAt(k) >= gStreamSize(k) Then
        PexStreamFill k, PexDraw("random_stream", "u", 1, 0.0, 1.0, 0.0), 1
    End If
    gStreamAt(k) = gStreamAt(k) + 1
    gStreamLast(k) = gStreamNum(k, gStreamAt(k))
    PexStreamDraw = gStreamLast(k)
End Function

' random_n(): the stream's last number drawn, or set by set_random_n.
Private Function PexStreamLast(ByVal k As Long, ByVal nm As String) As Double
    If IsEmpty(gStreamLast(k)) Then
        PexStop "random_n(" & nm & "): no number has been drawn from the random stream '" & _
            nm & "' for the patient yet; draw_n(" & nm & ") draws one"
    End If
    PexStreamLast = gStreamLast(k)
End Function

Private Sub PexStreamSetLast(ByVal k As Long, ByVal nm As String, ByVal v As Variant)
    If IsArray(v) Then
        If PexLength(v) = 1 Then v = v(LBound(v))
    End If
    If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Then
        PexStop "the last number drawn from the random stream '" & nm & _
            "' must be one number from 0 to 1, not " & PexText(v)
    End If
    If v < 0 Or v > 1 Then
        PexStop "the last number drawn from the random stream '" & nm & _
            "' must be one number from 0 to 1, not " & PexText(v)
    End If
    gStreamLast(k) = CDbl(v)
End Sub

' The recorded random numbers -------------------------------------------------

' The sheet Random numbers in memory, and the rows of each patient (0 for the
' run's items) and strategy (0 for the patient's items).
Private Sub PexLoadDraws()
    Dim r As Long, p As Long, s As Long, ph As Long, k As Long
    ReDim gFirst(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES)
    ReDim gLast(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES)
    ReDim gPartAt(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES, 1 To PEX_N_PARTS + 1)
    ReDim gPartOK(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES)
    For p = 0 To PEX_N_PATIENTS
        For s = 0 To PEX_N_STRATEGIES
            gFirst(p, s) = 1
            gLast(p, s) = 0
            gPartOK(p, s) = True
        Next s
    Next p
    ReDim gContAt(0 To PEX_N_PATIENTS, 0 To PEX_N_STRATEGIES, 1 To PEX_N_PARTS)
    ReDim gBeforeAt(0 To PEX_N_DRAWS + 1)
    If PEX_EVENT_STREAMS Then
        ReDim gPS(1 To PEX_N_PATIENTS, 1 To PEX_N_PARTS, 1 To 11)
    End If
    If PEX_N_DRAWS = 0 Then
        PexParts
        Exit Sub
    End If
    If PEX_N_CONT > 0 Then
        gSt = Worksheets(PEX_DRAW_SHEET).Range("M" & PEX_DRAW_ROW & ":U" & _
            (PEX_DRAW_ROW + PEX_N_CONT - 1)).Value
        For r = 1 To PEX_N_CONT
            If Not IsEmpty(gSt(r, 1)) And Not IsEmpty(gSt(r, 2)) Then
                p = CLng(gSt(r, 1))
                s = PexStrategyIndex(CStr(gSt(r, 2)))
                If IsEmpty(gSt(r, 9)) Then ph = 3 Else ph = CLng(gSt(r, 9))
                If p >= 1 And p <= PEX_N_PATIENTS And s >= 1 And ph >= 1 And _
                        ph <= PEX_N_PARTS Then gContAt(p, s, ph) = r
            End If
        Next r
    End If
    If PEX_N_BEFORE > 0 Then
        gBf = Worksheets(PEX_DRAW_SHEET).Range("V" & PEX_DRAW_ROW & ":AB" & _
            (PEX_DRAW_ROW + PEX_N_BEFORE - 1)).Value
        For r = 1 To PEX_N_BEFORE
            k = CLng(gBf(r, 1))
            If k >= 1 And k <= PEX_N_DRAWS Then gBeforeAt(k) = r
        Next r
    End If
    gD = Worksheets(PEX_DRAW_SHEET).Range("A" & PEX_DRAW_ROW & ":L" & _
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
        ' Each part's first row; a patient's group whose rows have no part keeps
        ' them together.
        If IsEmpty(gD(r, 12)) Then ph = 0 Else ph = CLng(gD(r, 12))
        If ph >= 1 And ph <= PEX_N_PARTS Then
            If gPartAt(p, s, ph) = 0 Then gPartAt(p, s, ph) = r
        ElseIf p > 0 Then
            gPartOK(p, s) = False
        End If
    Next r
    PexParts
End Sub

' Each part's first row, a part without rows starting where the next does.
Private Sub PexParts()
    Dim p As Long, s As Long, ph As Long
    For p = 0 To PEX_N_PATIENTS
        For s = 0 To PEX_N_STRATEGIES
            gPartAt(p, s, PEX_N_PARTS + 1) = gLast(p, s) + 1
            If gLast(p, s) = 0 Then gPartAt(p, s, PEX_N_PARTS + 1) = gFirst(p, s)
            For ph = PEX_N_PARTS To 1 Step -1
                If gPartAt(p, s, ph) = 0 Then gPartAt(p, s, ph) = gPartAt(p, s, ph + 1)
            Next ph
        Next s
    Next p
End Sub

' The draws of patient p (0 for the run) in strategy s (0 for the patient's
' items) come next; the macro's own generator starts from the pair.
Private Sub PexGroup(ByVal p As Long, ByVal s As Long)
    Dim k As Long, j As Long
    gGP = p
    gGS = s
    gInStep = True
    gSeedOn = False
    gRow = gFirst(p, s)
    gRowEnd = gLast(p, s)
    gWH1 = 1 + (7 * p + 13 * s) Mod 30268
    gWH2 = 1 + (11 * p + 17 * s + 101) Mod 30306
    gWH3 = 1 + (19 * p + 23 * s + 1009) Mod 30322
    ' The patient's stream past its recorded draws, where the sheet has it.
    k = 0
    If p > 0 And s > 0 Then k = gContAt(p, s, 3)
    gMrgOn = k > 0
    If gMrgOn Then
        For j = 0 To 5
            gMrg(j) = CDbl(gSt(k, 3 + j))
        Next j
    End If
End Sub

' The start of a part of a patient's draws (1 its items, 2 the strategy's
' items, 3 its events), each drawn by R from a stream of its own (D103): the
' replay takes the part's recorded draws, so that a changed number of draws
' in one part does not shift the next, and past them the part's stream as R
' goes on (for the events, from R's state after them, stage 9a; D396).
Private Sub PexPart(ByVal ph As Long)
    Dim k As Long, j As Long
    If Not gPartOK(gGP, gGS) Then Exit Sub
    gRow = gPartAt(gGP, gGS, ph)
    gRowEnd = gPartAt(gGP, gGS, ph + 1) - 1
    gInStep = True
    gSeedOn = False
    gMrgOn = False
    gCurPart = ph
    If ph = 3 And PEX_EVENT_STREAMS And gGP > 0 Then
        For j = 1 To PEX_N_PARTS
            gPS(gGP, j, 11) = 0
        Next j
    End If
    If ph = 3 And gGP > 0 And gGS > 0 Then
        k = gContAt(gGP, gGS, 3)
        If k > 0 Then
            For j = 0 To 5
                gMrg(j) = CDbl(gSt(k, 3 + j))
            Next j
            gMrgOn = True
        End If
    End If
End Sub

' Before a reaction to event ev, with each event's own random numbers (D397):
' the draws come from the event's part (its rows, its place among them and
' its stream), each part kept for the patient where it was left.
Private Sub PexEvPart(ByVal ev As Long)
    Dim ph As Long, j As Long, p As Long, k As Long
    If ev <= PEX_N_MODEL_EVENTS Then ph = 3 + ev Else ph = 3
    If ph = gCurPart Then Exit Sub
    p = gPatient
    If p < 1 Or Not gPartOK(p, gStrategy) Then Exit Sub
    gPS(p, gCurPart, 1) = gRow
    gPS(p, gCurPart, 2) = gRowEnd
    For j = 0 To 5
        gPS(p, gCurPart, 3 + j) = gMrg(j)
    Next j
    gPS(p, gCurPart, 9) = -CDbl(gMrgOn)
    gPS(p, gCurPart, 10) = -CDbl(gInStep)
    gPS(p, gCurPart, 11) = 1
    If gPS(p, ph, 11) = 1 Then
        gRow = CLng(gPS(p, ph, 1))
        gRowEnd = CLng(gPS(p, ph, 2))
        For j = 0 To 5
            gMrg(j) = gPS(p, ph, 3 + j)
        Next j
        gMrgOn = gPS(p, ph, 9) <> 0
        gInStep = gPS(p, ph, 10) <> 0
    Else
        gRow = gPartAt(p, gStrategy, ph)
        gRowEnd = gPartAt(p, gStrategy, ph + 1) - 1
        gInStep = True
        gMrgOn = False
        k = gContAt(p, gStrategy, ph)
        If k > 0 Then
            For j = 0 To 5
                gMrg(j) = CDbl(gSt(k, 3 + j))
            Next j
            gMrgOn = True
        End If
    End If
    gSeedOn = False
    gCurPart = ph
End Sub

' R's stream from the state st (D396): a seed's, or R's state before a
' changed draw.
Private Sub PexLoadState(st() As Double)
    Dim j As Long
    For j = 0 To 5
        gMrg(j) = st(j)
    Next j
    gMrgOn = True
    gInStep = True
End Sub

' A changed draw by fn, the next recorded one, from R's state before it, if
' the recording has it and the part is still in step with R's draws: the rest
' of the part then comes from R's stream, as R draws it with the new
' parameters (D396).
Private Function PexFollow(ByVal fn As String) As Boolean
    Dim k As Long, j As Long
    PexFollow = False
    If Not gInStep Or gRow > gRowEnd Then Exit Function
    If CStr(gD(gRow, 4)) <> fn Then Exit Function
    k = gBeforeAt(gRow)
    If k = 0 Then Exit Function
    For j = 0 To 5
        gMrg(j) = CDbl(gBf(k, 2 + j))
    Next j
    gMrgOn = True
    gRow = gRowEnd + 1
    PexFollow = True
End Function

' set.seed(seed) inside a draw (draw_tte() and WARDEN's seeded draws): R's
' L'Ecuyer-CMRG state from the seed as R's RNG_Init() makes it (D396). R's
' draws after it come from that stream: the macro takes it at once past the
' recorded draws, and for a changed draw by rejection.
Private Sub PexSeed(ByVal seed As Variant)
    Dim s As Double, j As Long
    s = Fix(CDbl(PexNth(seed, 1)))
    If Abs(s) > 2147483647# Then PexStop "set.seed(): the seed must be a whole number below 2^31"
    If s < 0 Then s = s + 4294967296#
    For j = 1 To 50
        s = PexLcg(s)
    Next j
    For j = 0 To 5
        s = PexLcg(s)
        Do While s >= 4294944443#
            s = PexLcg(s)
        Loop
        gSeedSt(j) = s
    Next j
    gSeedOn = True
    If gRow > gRowEnd Then PexLoadState gSeedSt
End Sub

' The largest double, (2 - 2^-52) 2^1023, by exact doublings and halvings
' (LibreOffice's ^ gives infinity for it).
Private Function PexDblMax() As Double
    Dim x As Double, y As Double, j As Long
    x = 1
    For j = 1 To 1023
        x = x * 2
    Next j
    y = 1
    For j = 1 To 52
        y = y / 2
    Next j
    PexDblMax = x * (2 - y)
End Function

' R's seed scrambling, 69069 s + 1 in unsigned 32-bit arithmetic (exact in
' doubles).
Private Function PexLcg(ByVal s As Double) As Double
    Dim x As Double
    x = 69069# * s + 1#
    PexLcg = x - Int(x / 4294967296#) * 4294967296#
End Function

' The next uniform of the patient's stream: R's L'Ecuyer-CMRG generator
' (MRG32k3a) stepped as R's RNG.c steps it, exact in doubles (every product
' is below 2^53), and unif_rand()'s guard against 0 and 1.
Private Function PexMrgUniform() As Double
    Const M1 As Double = 4294967087#
    Const M2 As Double = 4294944443#
    Dim p1 As Double, p2 As Double, k As Double, u As Double
    p1 = 1403580# * gMrg(1) - 810728# * gMrg(0)
    k = Fix(p1 / M1)
    p1 = p1 - k * M1
    If p1 < 0 Then p1 = p1 + M1
    If p1 >= M1 Then p1 = p1 - M1
    gMrg(0) = gMrg(1)
    gMrg(1) = gMrg(2)
    gMrg(2) = p1
    p2 = 527612# * gMrg(5) - 1370589# * gMrg(3)
    k = Fix(p2 / M2)
    p2 = p2 - k * M2
    If p2 < 0 Then p2 = p2 + M2
    If p2 >= M2 Then p2 = p2 - M2
    gMrg(3) = gMrg(4)
    gMrg(4) = gMrg(5)
    gMrg(5) = p2
    If p1 > p2 Then
        u = (p1 - p2) * 2.328306549295727688E-10
    Else
        u = (p1 - p2 + M1) * 2.328306549295727688E-10
    End If
    If u <= 0 Then u = 0.5 * 2.328306437080797E-10
    If 1 - u <= 0 Then u = 1 - 0.5 * 2.328306437080797E-10
    PexMrgUniform = u
End Function

' R's exp_rand() (Ahrens and Dieter, 1972) from PexU()'s uniforms.
Private Function PexExpRand() As Double
    Dim q(0 To 15) As Double, a As Double, u As Double, ustar As Double, umin As Double
    Dim i As Long
    q(0) = 0.6931471805599453
    q(1) = 0.9333736875190459
    q(2) = 0.9888777961838675
    q(3) = 0.998495925291496
    q(4) = 0.9998292811061389
    q(5) = 0.9999833164100727
    q(6) = 0.9999985508245044
    q(7) = 0.9999998906925558
    q(8) = 0.9999999924734159
    q(9) = 0.9999999995283275
    q(10) = 0.9999999999728814
    q(11) = 0.9999999999985598
    q(12) = 0.9999999999999289
    q(13) = 0.9999999999999968
    q(14) = 0.9999999999999999
    q(15) = 1
    a = 0
    u = PexU()
    Do While u <= 0 Or u >= 1
        u = PexU()
    Loop
    Do
        u = u + u
        If u > 1 Then Exit Do
        a = a + q(0)
    Loop
    u = u - 1
    If u <= q(0) Then
        PexExpRand = a + u
        Exit Function
    End If
    i = 0
    ustar = PexU()
    umin = ustar
    Do
        ustar = PexU()
        If umin > ustar Then umin = ustar
        i = i + 1
    Loop While u > q(i)
    PexExpRand = a + umin * q(0)
End Function

' R's R_unif_index() (sample.kind "Rejection"): a whole number below dn from
' the patient's stream, by rejection from the next power of two, its bits 16
' at a time.
Private Function PexUnifIndex(ByVal dn As Double) As Double
    Dim bits As Long, n As Long, v As Double, pw As Double
    If dn <= 0 Then
        PexUnifIndex = 0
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
            v = 65536 * v + Int(PexMrgUniform() * 65536)
        Next n
        v = v - Int(v / pw) * pw
    Loop While dn <= v
    PexUnifIndex = v
End Function

' Whether R makes a draw by fn from a fixed number of uniforms that the
' parameters do not change (by inversion, or R's exp_rand()), so that the
' macro can go on with the patient's stream after it.
Private Function PexStreamExact(ByVal fn As String) As Boolean
    Select Case fn
        Case "runif", "random_stream", "sample.int prob", "rnorm", "rlnorm", "draw_tte norm", _
                "draw_tte lnorm", "rlogis", "rexp", "draw_tte exp", "rweibull", "rweibullPH", _
                "draw_tte weibull", "draw_tte weibullPH", "rcond_gompertz", "rgompertz", _
                "draw_tte gompertz", "rllogis", "draw_tte llogis"
            PexStreamExact = True
        Case Else
            PexStreamExact = False
    End Select
End Function

' The standard value of the next draw by fn from the patient's stream, as R
' makes it: a normal value by inversion (R's norm_rand()), R's exp_rand(),
' -log(u) (R's rweibull() and WARDEN's conditional Gompertz draw), -log(1 - u)
' (the inverse distribution functions of the Gompertz and log-logistic),
' log(u / (1 - u)) (R's rlogis()), else a uniform.
Private Function PexStreamStandard(ByVal fn As String) As Double
    Dim u As Double
    Select Case fn
        Case "rnorm", "rlnorm", "draw_tte norm", "draw_tte lnorm"
            u = PexMrgUniform()
            u = Int(134217728# * u) + PexMrgUniform()
            PexStreamStandard = PexQnorm(u / 134217728#, 0, 1, 1, 0)
        Case "rexp", "draw_tte exp"
            PexStreamStandard = PexExpRand()
        Case "rweibull", "rweibullPH", "draw_tte weibull", "draw_tte weibullPH", "rcond_gompertz"
            PexStreamStandard = -Log(PexMrgUniform())
        Case "rgompertz", "draw_tte gompertz", "rllogis", "draw_tte llogis"
            PexStreamStandard = -PexLog1p(-PexMrgUniform())
        Case "rlogis"
            u = PexMrgUniform()
            PexStreamStandard = Log(u / (1 - u))
        Case Else
            PexStreamStandard = PexMrgUniform()
    End Select
End Function

' A place below m for sample.int(): R's R_unif_index() from the patient's
' stream past its recorded draws, else a standard value's uniform times m.
Private Function PexIndexDraw(ByVal m As Double) As Long
    Dim u As Double, j As Double
    If gRow > gRowEnd And gMrgOn Then
        PexIndexDraw = CLng(PexUnifIndex(m))
        gCont = gCont + 1
    Else
        u = PexNextStandard("u")
        j = Int(u * m)
        If j >= m Then j = m - 1
        PexIndexDraw = CLng(j)
    End If
End Function

' A draw of n values by fn with the parameters a1 to a3 (each one value, or one
' for each value).
Private Function PexDraw(ByVal fn As String, ByVal kind As String, ByVal n As Variant, _
        ByVal a1 As Variant, ByVal a2 As Variant, ByVal a3 As Variant) As Variant
    Dim cnt As Long, k As Long, row As Long, same As Boolean, out() As Variant
    Dim p1 As Double, p2 As Double, p3 As Double, rej As Boolean, seeded As Boolean
    gDrawFn = fn
    seeded = gSeedOn
    gSeedOn = False
    cnt = PexCount(n, fn)
    If cnt = 0 Then
        PexDraw = PexNone()
        Exit Function
    End If
    same = PexRecorded(fn, cnt)
    rej = PexRejected(fn)
    ' A draw by rejection whose parameters changed takes other uniforms than
    ' R's recorded ones: R draws it from its state before the draw (a seed's,
    ' or the recorded one), and the rest of the part from R's stream. A seeded
    ' draw (its seed its third parameter) with another seed, or not recorded
    ' here, comes from the seed's stream (D396).
    If seeded Then
        If same Then
            If Not PexSame(gD(gRow, 8), PexNth(a3, 1)) Then
                same = False
            ElseIf rej Then
                same = Not PexChanged(cnt, a1, a2, a3)
            End If
        End If
        If Not same Then
            PexLoadState gSeedSt
            If gRow <= gRowEnd Then gRow = gRowEnd + 1
        End If
    ElseIf rej Then
        If same Then same = Not PexChanged(cnt, a1, a2, a3)
        If Not same Then
            If Not PexFollow(fn) And gRow <= gRowEnd Then PexOffStep
        End If
    ElseIf same Then
        ' A draw by inversion that R makes with no uniform for some parameters
        ' (a standard deviation of 0, say): where an input changes whether it
        ' takes uniforms, R's later draws move, from R's state before it if the
        ' recording has it (D396).
        If PexUniformsChanged(fn, cnt, a1, a2) Then
            If PexFollow(fn) Then same = False Else PexOffStep
        End If
    End If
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
                ' R makes such a draw from other uniforms than these.
                If Not PexStreamExact(fn) Then PexOffStep
            End If
        ElseIf rej And gRow <= gRowEnd Then
            ' No state of R's to go on from: a count from its recorded standard
            ' value, a gamma or beta value from the macro's own generator; the
            ' part is out of step with R's draws.
            If fn = "rbinom" Or fn = "rpois" Or fn = "rnbinom" Then
                out(k) = PexValue(fn, PexNextStandard("u"), p1, p2)
            Else
                gRow = gRow + 1
                PexOffStep
                out(k) = PexRejectValue(fn, p1, p2, p3)
            End If
        ElseIf rej Then
            out(k) = PexRejectValue(fn, p1, p2, p3)
        ElseIf gRow > gRowEnd And PexNoUniform(fn, p1, p2) Then
            out(k) = PexNoUniformValue(fn, p1, p2)
            gCont = gCont + 1
        Else
            out(k) = PexValue(fn, PexNextStandard(kind), p1, p2)
        End If
    Next k
    If same Then gRow = gRow + cnt
    If cnt = 1 Then PexDraw = out(1) Else PexDraw = out
End Function

' The part's draws out of step with R's from here: its later draws differ from
' PExEasy's by chance, counted once a part (D396).
Private Sub PexOffStep()
    If gInStep Then gOff = gOff + 1
    gInStep = False
    gMrgOn = False
End Sub

' Whether R makes a draw by inversion with these parameters without a uniform
' (R's shortcuts: a standard deviation, scale or range of 0, an infinite
' rate), and its value then.
Private Function PexNoUniform(ByVal fn As String, ByVal p1 As Double, ByVal p2 As Double) As Boolean
    Select Case fn
        Case "rnorm", "draw_tte norm", "rlnorm", "draw_tte lnorm", "rlogis", "rweibull", _
                "draw_tte weibull"
            PexNoUniform = p2 = 0
        Case "runif"
            PexNoUniform = p1 = p2
        Case "rexp", "draw_tte exp"
            PexNoUniform = p1 >= PEX_INF
        Case Else
            PexNoUniform = False
    End Select
End Function

Private Function PexNoUniformValue(ByVal fn As String, ByVal p1 As Double, _
        ByVal p2 As Double) As Double
    Select Case fn
        Case "rlnorm", "draw_tte lnorm"
            PexNoUniformValue = Exp(p1)
        Case "rweibull", "draw_tte weibull", "rexp", "draw_tte exp"
            PexNoUniformValue = 0
        Case Else
            PexNoUniformValue = p1
    End Select
End Function

' Whether any of the next cnt recorded values of a draw by inversion took
' uniforms where it would not now, or the other way round.
Private Function PexUniformsChanged(ByVal fn As String, ByVal cnt As Long, ByVal a1 As Variant, _
        ByVal a2 As Variant) As Boolean
    Dim k As Long, row As Long, r1 As Double, r2 As Double
    PexUniformsChanged = False
    Select Case fn
        Case "rnorm", "draw_tte norm", "rlnorm", "draw_tte lnorm", "rlogis", "rweibull", _
                "draw_tte weibull", "runif", "rexp", "draw_tte exp"
        Case Else
            Exit Function
    End Select
    For k = 1 To cnt
        row = gRow + k - 1
        If IsEmpty(gD(row, 6)) Then r1 = 0 Else r1 = CDbl(gD(row, 6))
        If IsEmpty(gD(row, 7)) Then r2 = 0 Else r2 = CDbl(gD(row, 7))
        If PexNoUniform(fn, r1, r2) <> PexNoUniform(fn, PexNth(a1, k), PexNth(a2, k)) Then
            PexUniformsChanged = True
            Exit Function
        End If
    Next k
End Function

' Whether fn makes its draws by rejection, with a number of uniforms that
' depends on its parameters (D396).
Private Function PexRejected(ByVal fn As String) As Boolean
    Select Case fn
        Case "rgamma", "rbeta", "rpois", "rbinom", "rnbinom", "rgamma_mse", "rbeta_mse", _
                "draw_tte gamma", "draw_tte beta"
            PexRejected = True
        Case Else
            PexRejected = False
    End Select
End Function

' Whether any of the next cnt recorded values had other parameters.
Private Function PexChanged(ByVal cnt As Long, ByVal a1 As Variant, ByVal a2 As Variant, _
        ByVal a3 As Variant) As Boolean
    Dim k As Long, row As Long
    PexChanged = False
    For k = 1 To cnt
        row = gRow + k - 1
        If Not (PexSame(gD(row, 6), PexNth(a1, k)) And PexSame(gD(row, 7), PexNth(a2, k)) And _
                PexSame(gD(row, 8), PexNth(a3, k))) Then
            PexChanged = True
            Exit Function
        End If
    Next k
End Function

' A draw by fn made as R makes it (D396): R 4.3's own algorithms for draws by
' rejection, from the patient's stream while it is in step with R's draws,
' else from the macro's own generator.
Private Function PexRejectValue(ByVal fn As String, ByVal p1 As Double, ByVal p2 As Double, _
        ByVal p3 As Double) As Double
    If gMrgOn Then gCont = gCont + 1 Else gOwn = gOwn + 1
    Select Case fn
        Case "rgamma"
            PexRejectValue = PexRGamma(p1, p2)
        Case "draw_tte gamma"
            PexRejectValue = PexRGamma(p1, 1 / p2)
        Case "rbeta", "draw_tte beta"
            PexRejectValue = PexRBeta(p1, p2)
        Case "rpois"
            PexRejectValue = PexRPois(p1)
        Case "rbinom"
            PexRejectValue = PexRBinom(p1, p2)
        Case "rnbinom"
            PexRejectValue = PexRNBinom(p1, p2, p3)
        Case "rgamma_mse"
            PexRejectValue = PexRGammaMse(p1, p2)
        Case "rbeta_mse"
            PexRejectValue = PexRBetaMse(p1, p2)
        Case Else
            PexStop fn & "(): the macro does not make this draw by rejection"
    End Select
End Function

' A uniform for a draw made as R makes it: the patient's stream while it is in
' step with R's draws, else the macro's own generator.
Private Function PexU() As Double
    If gMrgOn Then PexU = PexMrgUniform() Else PexU = PexOwnUniform()
End Function

' R's norm_rand() by inversion, its default, from two of PexU()'s uniforms.
Private Function PexN() As Double
    Dim u As Double
    u = PexU()
    u = Int(134217728# * u) + PexU()
    PexN = PexQnorm(u / 134217728#, 0, 1, 1, 0)
End Function

' R's rgamma(): Ahrens and Dieter's GS (1974) for a shape below 1, GD (1982)
' above, as R 4.3's rgamma.c computes them, R's constants included.
Private Function PexRGamma(ByVal a As Double, ByVal scale As Double) As Double
    Dim e As Double, p As Double, q As Double, r As Double, t As Double, u As Double
    Dim w As Double, x As Double, s As Double, s2 As Double, d As Double, q0 As Double
    Dim b As Double, si As Double, c As Double, retv As Double
    If a <= 0 Or scale <= 0 Then
        If scale = 0 Or a = 0 Then
            PexRGamma = 0
            Exit Function
        End If
        PexStop "rgamma(): the shape and the scale must be above 0"
    End If
    If a >= PEX_INF Or scale >= PEX_INF Then
        PexRGamma = PEX_INF
        Exit Function
    End If
    If a < 1 Then
        e = 1 + 0.36787944117144233 * a
        Do
            p = e * PexU()
            If p >= 1 Then
                x = -Log((e - p) / a)
                ' log(0) is minus infinity in C, which R's test always passes.
                If x <= 0 Then Exit Do
                If PexExpRand() >= (1 - a) * Log(x) Then Exit Do
            Else
                x = Exp(Log(p) / a)
                If PexExpRand() >= x Then Exit Do
            End If
        Loop
        PexRGamma = scale * x
        Exit Function
    End If
    s2 = a - 0.5
    s = Sqr(s2)
    d = 5.656854 - s * 12
    t = PexN()
    x = s + 0.5 * t
    retv = x * x
    If t >= 0 Then
        PexRGamma = scale * retv
        Exit Function
    End If
    u = PexU()
    If d * u <= t * t * t Then
        PexRGamma = scale * retv
        Exit Function
    End If
    r = 1 / a
    q0 = ((((((0.0002424 * r + 0.00024511) * r - 0.00007388) * r + 0.00144121) * r + _
        0.00801191) * r + 0.02083148) * r + 0.04166669) * r
    If a <= 3.686 Then
        b = 0.463 + s + 0.178 * s2
        si = 1.235
        c = 0.195 / s - 0.079 + 0.16 * s
    ElseIf a <= 13.022 Then
        b = 1.654 + 0.0076 * s2
        si = 1.68 / s + 0.275
        c = 0.062 / s + 0.024
    Else
        b = 1.77
        si = 0.75
        c = 0.1515 / s
    End If
    If x > 0 Then
        q = PexGammaQ(t, s, s2, q0)
        If Log(1 - u) <= q Then
            PexRGamma = scale * retv
            Exit Function
        End If
    End If
    Do
        e = PexExpRand()
        u = PexU()
        u = u + u - 1
        If u < 0 Then t = b - si * e Else t = b + si * e
        If t >= -0.71874483771719 Then
            q = PexGammaQ(t, s, s2, q0)
            If q > 0 Then
                w = PexExpm1(q)
                If c * Abs(u) <= w * Exp(e - 0.5 * t * t) Then Exit Do
            End If
        End If
    Loop
    x = s + 0.5 * t
    PexRGamma = scale * x * x
End Function

' The quotient q of R's GD algorithm at t.
Private Function PexGammaQ(ByVal t As Double, ByVal s As Double, ByVal s2 As Double, _
        ByVal q0 As Double) As Double
    Dim v As Double
    v = t / (s + s)
    If Abs(v) <= 0.25 Then
        PexGammaQ = q0 + 0.5 * t * t * ((((((0.1233795 * v - 0.1367177) * v + 0.1423657) * v - _
            0.1662921) * v + 0.2000062) * v - 0.250003) * v + 0.3333333) * v
    Else
        PexGammaQ = q0 - s * t + 0.25 * t * t + (s2 + s2) * Log(1 + v)
    End If
End Function

' R's rbeta(): Cheng's algorithms BC (1978) for a smaller shape up to 1 and BB
' above, as R 4.3's rbeta.c computes them.
Private Function PexRBeta(ByVal aa As Double, ByVal bb As Double) As Double
    Dim a As Double, b As Double, alpha As Double, beta As Double, gam As Double
    Dim delta As Double, k1 As Double, k2 As Double, r As Double, s As Double
    Dim t As Double, u1 As Double, u2 As Double, v As Double, w As Double
    Dim y As Double, z As Double, tryit As Boolean
    If aa < 0 Or bb < 0 Then PexStop "rbeta(): the shapes must be 0 or above"
    If aa >= PEX_INF And bb >= PEX_INF Then
        PexRBeta = 0.5
        Exit Function
    End If
    If aa = 0 And bb = 0 Then
        If PexU() < 0.5 Then PexRBeta = 0 Else PexRBeta = 1
        Exit Function
    End If
    If aa >= PEX_INF Or bb = 0 Then
        PexRBeta = 1
        Exit Function
    End If
    If bb >= PEX_INF Or aa = 0 Then
        PexRBeta = 0
        Exit Function
    End If
    If aa < bb Then
        a = aa
        b = bb
    Else
        a = bb
        b = aa
    End If
    alpha = a + b
    If a <= 1 Then
        beta = 1 / a
        delta = 1 + b - a
        k1 = delta * (0.0138889 + 0.0416667 * a) / (b * beta - 0.777778)
        k2 = 0.25 + (0.5 + 0.25 / delta) * a
        Do
            u1 = PexU()
            u2 = PexU()
            If u1 < 0.5 Then
                y = u1 * u2
                z = u1 * y
                tryit = 0.25 * u2 + z - y < k1
            Else
                z = u1 * u1 * u2
                If z <= 0.25 Then
                    w = PexBetaW(u1, b, beta, v)
                    Exit Do
                End If
                tryit = z < k2
            End If
            If tryit Then
                w = PexBetaW(u1, b, beta, v)
                If alpha * (Log(alpha / (a + w)) + v) - 1.3862944 >= Log(z) Then Exit Do
            End If
        Loop
        If aa = a Then PexRBeta = a / (a + w) Else PexRBeta = w / (a + w)
    Else
        beta = Sqr((alpha - 2) / (2 * a * b - alpha))
        gam = a + 1 / beta
        Do
            u1 = PexU()
            u2 = PexU()
            w = PexBetaW(u1, a, beta, v)
            z = u1 * u1 * u2
            r = gam * v - 1.3862944
            s = a + r - w
            If s + 2.609438 >= 5 * z Then Exit Do
            t = Log(z)
            If s > t Then Exit Do
            If r + alpha * Log(alpha / (b + w)) >= t Then Exit Do
        Loop
        If aa <> a Then PexRBeta = b / (b + w) Else PexRBeta = w / (b + w)
    End If
End Function

' rbeta.c's v and w from u1: w the largest double where R's product
' overflows (VBA stops at an overflow, C gives infinity).
Private Function PexBetaW(ByVal u1 As Double, ByVal aa As Double, ByVal beta As Double, _
        ByRef v As Double) As Double
    Dim ev As Double
    v = beta * Log(u1 / (1 - u1))
    If v > 709.78271289338 Then
        PexBetaW = gDblMax
        Exit Function
    End If
    ev = Exp(v)
    If ev <= 1 Then
        PexBetaW = aa * ev
    ElseIf aa > gDblMax / ev Then
        PexBetaW = gDblMax
    Else
        PexBetaW = aa * ev
    End If
End Function

' R's rpois(): inversion from a table below a mean of 10, Ahrens and Dieter's
' PD (1982) from 10, as R 4.3's rpois.c computes them.
Private Function PexRPois(ByVal mu As Double) As Double
    Dim pp(1 To 35) As Double, p0 As Double, p As Double, q As Double, u As Double
    Dim k As Long, s As Double, d As Double, bigl As Double, g As Double, pois As Double
    Dim fk As Double, difmuk As Double, omega As Double, b1 As Double, b2 As Double
    Dim c0 As Double, c1 As Double, c2 As Double, c3 As Double, c As Double
    Dim px As Double, py As Double, fx As Double, fy As Double, e As Double, t As Double
    If mu < 0 Or mu >= PEX_INF Then PexStop "rpois(): the mean must be 0 or above, and finite"
    If mu <= 0 Then
        PexRPois = 0
        Exit Function
    End If
    If mu < 10 Then
        p0 = Exp(-mu)
        p = p0
        q = p0
        For k = 1 To 35
            p = p * (mu / k)
            q = q + p
            pp(k) = q
        Next k
        Do
            u = PexU()
            If u <= p0 Then
                PexRPois = 0
                Exit Function
            End If
            For k = 1 To 35
                If u <= pp(k) Then
                    PexRPois = k
                    Exit Function
                End If
            Next k
        Loop
    End If
    s = Sqr(mu)
    d = 6 * mu * mu
    bigl = Int(mu - 1.1484)
    g = mu + s * PexN()
    If g >= 0 Then
        pois = Int(g)
        If pois >= bigl Then
            PexRPois = pois
            Exit Function
        End If
        fk = pois
        difmuk = mu - fk
        u = PexU()
        If d * u >= difmuk * difmuk * difmuk Then
            PexRPois = pois
            Exit Function
        End If
    End If
    omega = 0.3989422804014327 / s
    b1 = (1# / 24#) / mu
    b2 = 0.3 * b1 * b1
    c3 = (1# / 7#) * b1 * b2
    c2 = b2 - 15 * c3
    c1 = b1 - 6 * b2 + 45 * c3
    c0 = 1 - b1 + 3 * b2 - 15 * c3
    c = 0.1069 / mu
    If g >= 0 Then
        PexPoisF mu, s, omega, c0, c1, c2, c3, pois, fk, difmuk, px, py, fx, fy
        If fy - u * fy <= py * Exp(px - fx) Then
            PexRPois = pois
            Exit Function
        End If
    End If
    Do
        e = PexExpRand()
        u = 2 * PexU() - 1
        If u >= 0 Then t = 1.8 + Abs(e) Else t = 1.8 - Abs(e)
        If t > -0.6744 Then
            pois = Int(mu + s * t)
            fk = pois
            difmuk = mu - fk
            PexPoisF mu, s, omega, c0, c1, c2, c3, pois, fk, difmuk, px, py, fx, fy
            If c * Abs(u) <= py * Exp(px + e) - fy * Exp(fx + e) Then Exit Do
        End If
    Loop
    PexRPois = pois
End Function

' rpois.c's "subroutine F": px, py, fx and fy at pois.
Private Sub PexPoisF(ByVal mu As Double, ByVal s As Double, ByVal omega As Double, _
        ByVal c0 As Double, ByVal c1 As Double, ByVal c2 As Double, ByVal c3 As Double, _
        ByVal pois As Double, ByVal fk As Double, ByVal difmuk As Double, ByRef px As Double, _
        ByRef py As Double, ByRef fx As Double, ByRef fy As Double)
    Dim del As Double, v As Double, x As Double
    If pois < 10 Then
        px = -mu
        py = mu ^ pois / PexFactorial(CLng(pois))
    Else
        del = (1# / 12#) / fk
        del = del * (1 - 4.8 * del * del)
        v = difmuk / fk
        If Abs(v) <= 0.25 Then
            px = fk * v * v * (((((((0.125006 * v - 0.1384794) * v + 0.1421878) * v - _
                0.1661269) * v + 0.2000118) * v - 0.2500068) * v + 0.3333333) * v - 0.5) - del
        Else
            px = fk * Log(1 + v) - difmuk - del
        End If
        py = 0.3989422804014327 / Sqr(fk)
    End If
    x = (0.5 - difmuk) / s
    x = x * x
    fx = -0.5 * x
    fy = omega * (((c3 * x + c2) * x + c1) * x + c0)
End Sub

' k! for k from 0 to 9, as rpois.c's table.
Private Function PexFactorial(ByVal k As Long) As Double
    Dim j As Long, f As Double
    f = 1
    For j = 2 To k
        f = f * j
    Next j
    PexFactorial = f
End Function

' R's rbinom(): inversion for a mean below 30, Kachitvichyanukul and
' Schmeiser's BTPE (1988) from 30, as R 4.3's rbinom.c computes them; R's
' casts to int truncate towards 0 (Fix).
Private Function PexRBinom(ByVal nin As Double, ByVal pp As Double) As Double
    Dim n As Long, ix As Long, m As Long, i As Long, k As Long, ixd As Double
    Dim p As Double, q As Double, np As Double, r As Double, g As Double, qn As Double
    Dim f As Double, u As Double, v As Double, x As Double, ffm As Double, fm As Double
    Dim npq As Double, p1 As Double, p2 As Double, p3 As Double, p4 As Double
    Dim xm As Double, xl As Double, xr As Double, c As Double, al As Double
    Dim xll As Double, xlr As Double, amaxp As Double, ynorm As Double, alv As Double
    Dim x1 As Double, f1 As Double, z As Double, w As Double, z2 As Double, x2 As Double
    Dim f2 As Double, w2 As Double, bound As Double, done As Boolean, ok As Boolean
    If nin <> Int(nin) Or nin < 0 Or pp < 0 Or pp > 1 Then
        PexStop "rbinom(): the size must be a whole number from 0 and the probability from 0 to 1"
    End If
    If nin = 0 Or pp = 0 Then
        PexRBinom = 0
        Exit Function
    End If
    If pp = 1 Then
        PexRBinom = nin
        Exit Function
    End If
    If nin >= 2147483647# Then PexStop "rbinom(): the macro draws sizes below 2147483647"
    n = CLng(nin)
    If pp < 1 - pp Then p = pp Else p = 1 - pp
    q = 1 - p
    np = n * p
    r = p / q
    g = r * (n + 1)
    If np < 30 Then
        qn = PexPowDi(q, n)
        Do
            ix = 0
            f = qn
            u = PexU()
            done = False
            Do
                If u < f Then
                    done = True
                    Exit Do
                End If
                If ix > 110 Then Exit Do
                u = u - f
                ix = ix + 1
                f = f * (g / ix - r)
            Loop
            If done Then Exit Do
        Loop
    Else
        ffm = np + p
        m = Fix(ffm)
        fm = m
        npq = np * q
        p1 = Fix(2.195 * Sqr(npq) - 4.6 * q) + 0.5
        xm = fm + 0.5
        xl = xm - p1
        xr = xm + p1
        c = 0.134 + 20.5 / (15.3 + fm)
        al = (ffm - xl) / (ffm - xl * p)
        xll = al * (1 + 0.5 * al)
        al = (xr - ffm) / (xr * q)
        xlr = al * (1 + 0.5 * al)
        p2 = p1 * (1 + c + c)
        p3 = p2 + c / xll
        p4 = p3 + c / xlr
        Do
            u = PexU() * p4
            v = PexU()
            If u <= p1 Then
                ix = Fix(xm - p1 * v + u)
                Exit Do
            End If
            ok = True
            If u <= p2 Then
                x = xl + (u - p1) / c
                v = v * c + 1 - Abs(xm - x) / p1
                If v > 1 Or v <= 0 Then ok = False Else ix = Fix(x)
            ElseIf u > p3 Then
                ixd = Fix(xr - Log(v) / xlr)
                If ixd > n Then
                    ok = False
                Else
                    ix = ixd
                    v = v * (u - p3) * xlr
                End If
            Else
                ixd = Fix(xl + Log(v) / xll)
                If ixd < 0 Then
                    ok = False
                Else
                    ix = ixd
                    v = v * (u - p2) * xll
                End If
            End If
            If ok Then
                k = Abs(ix - m)
                If k <= 20 Or k >= npq / 2 - 1 Then
                    f = 1
                    If m < ix Then
                        For i = m + 1 To ix
                            f = f * (g / i - r)
                        Next i
                    ElseIf m <> ix Then
                        For i = ix + 1 To m
                            f = f / (g / i - r)
                        Next i
                    End If
                    If v <= f Then Exit Do
                Else
                    amaxp = (k / npq) * ((k * (k / 3 + 0.625) + 0.1666666666666) / npq + 0.5)
                    ynorm = -CDbl(k) * k / (2 * npq)
                    alv = Log(v)
                    If alv < ynorm - amaxp Then Exit Do
                    If alv <= ynorm + amaxp Then
                        x1 = ix + 1
                        f1 = fm + 1
                        z = n + 1 - fm
                        w = n - ix + 1
                        z2 = z * z
                        x2 = x1 * x1
                        f2 = f1 * f1
                        w2 = w * w
                        bound = xm * Log(f1 / x1) + (n - m + 0.5) * Log(z / w) + _
                            (ix - m) * Log(w * p / (x1 * q)) + _
                            (13860 - (462 - (132 - (99 - 140 / f2) / f2) / f2) / f2) / f1 / 166320 + _
                            (13860 - (462 - (132 - (99 - 140 / z2) / z2) / z2) / z2) / z / 166320 + _
                            (13860 - (462 - (132 - (99 - 140 / x2) / x2) / x2) / x2) / x1 / 166320 + _
                            (13860 - (462 - (132 - (99 - 140 / w2) / w2) / w2) / w2) / w / 166320
                        If alv <= bound Then Exit Do
                    End If
                End If
            End If
        Loop
    End If
    If pp > 0.5 Then ix = n - ix
    PexRBinom = ix
End Function

' R's R_pow_di(): x to the whole power n (n above 0) by repeated squaring.
Private Function PexPowDi(ByVal x As Double, ByVal n As Long) As Double
    Dim xn As Double
    xn = 1
    Do
        If (n And 1) = 1 Then xn = xn * x
        n = n \ 2
        If n = 0 Then Exit Do
        x = x * x
    Loop
    PexPowDi = xn
End Function

' R's rnbinom(): a Poisson count of a gamma mean, by size and prob, or by size
' and mu (rnbinom_mu(); mu above 0).
Private Function PexRNBinom(ByVal size As Double, ByVal prob As Double, _
        ByVal mu As Double) As Double
    If size <= 0 Then PexStop "rnbinom(): the size must be above 0"
    If size >= PEX_INF Then size = gDblMax / 2
    If mu > 0 Then
        PexRNBinom = PexRPois(PexRGamma(size, mu / size))
    Else
        If prob <= 0 Or prob > 1 Then PexStop "rnbinom(): the probability must be above 0, up to 1"
        If prob = 1 Then
            PexRNBinom = 0
        Else
            PexRNBinom = PexRPois(PexRGamma(size, (1 - prob) / prob))
        End If
    End If
End Function

' WARDEN's rgamma_mse(): R's gamma draw of a mean and standard error (the
' mean itself for a standard error or mean of 0, as R draws nothing then).
Private Function PexRGammaMse(ByVal m As Double, ByVal se As Double) As Double
    Dim sc As Double
    If se = 0 Or m = 0 Then
        PexRGammaMse = m
        Exit Function
    End If
    sc = se * se / m
    PexRGammaMse = PexRGamma(m / sc, sc)
End Function

' WARDEN's rbeta_mse(): R's beta draw of a mean and standard error (the mean
' itself for a standard error of 0, D114).
Private Function PexRBetaMse(ByVal m As Double, ByVal se As Double) As Double
    Dim alpha As Double
    If se = 0 Then
        PexRBetaMse = m
        Exit Function
    End If
    If m <= 0 Or m >= 1 Then PexStop "rbeta_mse(): the mean must be between 0 and 1"
    alpha = ((1 - m) / (se * se) - (1 / m)) * (m * m)
    PexRBetaMse = PexRBeta(alpha, alpha * ((1 / m) - 1))
End Function

' sample.int(n, size, replace): the recorded values while n, size and replace
' are those of PExEasy's run, else a partial shuffle (R's) driven by the
' standard values.
Private Function PexSampleInt(ByVal n As Variant, ByVal size As Variant, _
        ByVal repl As Variant) As Variant
    Dim nn As Long, cnt As Long, k As Long, j As Long, m As Long, same As Boolean
    Dim r As Boolean, out() As Variant, x() As Long
    gDrawFn = "sample.int"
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
    ' Changed: R's R_unif_index() takes other bits for another n, from R's
    ' state before the draw for the rest of the part (D396).
    If Not same Then PexFollow "sample.int"
    ReDim out(1 To cnt)
    If same Then
        For k = 1 To cnt
            out(k) = CDbl(gD(gRow + k - 1, 9))
        Next k
        gRow = gRow + cnt
        gReplayed = gReplayed + cnt
    ElseIf Not r And nn > 10000000 And cnt <= nn / 2 Then
        ' R's draw by hashing: each value a uniform's place, again where it is
        ' one already drawn.
        For k = 1 To cnt
            Do
                j = PexIndexDraw(nn)
                out(k) = CDbl(j + 1)
                For m = 1 To k - 1
                    If out(m) = out(k) Then Exit For
                Next m
            Loop While m < k
        Next k
    Else
        If Not r Then
            ReDim x(0 To nn - 1)
            For j = 0 To nn - 1
                x(j) = j
            Next j
        End If
        m = nn
        For k = 1 To cnt
            j = PexIndexDraw(m)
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

' sample.int() with probabilities, as R draws it: the probabilities over
' their sum, put in decreasing order by R's heapsort (revsort()), then each
' value from one uniform (R's ProbSampleReplace() and ProbSampleNoReplace()).
' The uniforms are those PExEasy's run drew while n, size and replace are its
' own, so that changed probabilities draw as R would.
Private Function PexSampleProb(ByVal n As Variant, ByVal size As Variant, _
        ByVal repl As Variant, ByVal prob As Variant) As Variant
    Dim nn As Long, cnt As Long, r As Boolean, same As Boolean, k As Long, j As Long
    Dim i As Long, n1 As Long, npos As Long, nc As Long, total As Double, mass As Double
    Dim tot As Double, u As Double, v As Variant, p() As Double, perm() As Long, out() As Variant
    Dim walker As Boolean
    gDrawFn = "sample.int prob"
    nn = PexCount(n, "sample.int")
    cnt = PexCount(size, "sample.int")
    r = PexIsTrue(repl)
    If PexLength(prob) <> nn Then PexStop "sample.int(): incorrect number of probabilities"
    If Not r And cnt > nn Then
        PexStop "sample.int(): cannot take a sample larger than the population when " & _
            "replace = FALSE"
    End If
    If cnt = 0 Then
        PexSampleProb = PexNone()
        Exit Function
    End If
    ReDim p(1 To nn)
    ReDim perm(1 To nn)
    tot = 0
    npos = 0
    For i = 1 To nn
        v = PexNth(prob, i)
        If IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Then
            PexStop "sample.int(): NA in probability vector"
        End If
        p(i) = CDbl(v)
        If p(i) < 0 Then PexStop "sample.int(): a negative probability"
        If p(i) > 0 Then
            npos = npos + 1
            tot = tot + p(i)
        End If
    Next i
    If npos = 0 Or (Not r And cnt > npos) Then PexStop "sample.int(): too few positive probabilities"
    For i = 1 To nn
        p(i) = p(i) / tot
        perm(i) = i
    Next i
    If r Then
        nc = 0
        For i = 1 To nn
            If nn * p(i) > 0.1 Then nc = nc + 1
        Next i
        walker = nc > 200
    End If
    If Not walker Then PexRevSort p, perm, nn
    same = PexRecorded("sample.int prob", cnt)
    If same Then
        same = PexSame(gD(gRow, 6), nn) And PexSame(gD(gRow, 7), cnt) And _
            PexSame(gD(gRow, 8), -CDbl(r))
    End If
    ReDim out(1 To cnt)
    If walker Then
        PexWalker p, nn, cnt, same, out
    ElseIf r Then
        For i = 2 To nn
            p(i) = p(i) + p(i - 1)
        Next i
        For k = 1 To cnt
            u = PexProbUniform(same, k)
            For j = 1 To nn - 1
                If u <= p(j) Then Exit For
            Next j
            out(k) = CDbl(perm(j))
        Next k
    Else
        total = 1
        n1 = nn - 1
        For k = 1 To cnt
            u = total * PexProbUniform(same, k)
            mass = 0
            For j = 1 To n1
                mass = mass + p(j)
                If u <= mass Then Exit For
            Next j
            out(k) = CDbl(perm(j))
            total = total - p(j)
            For i = j To n1
                p(i) = p(i + 1)
                perm(i) = perm(i + 1)
            Next i
            n1 = n1 - 1
        Next k
    End If
    If same Then gRow = gRow + cnt
    If cnt = 1 Then PexSampleProb = out(1) Else PexSampleProb = out
End Function

' R's walker_ProbSampleReplace(): Walker's alias method (Ripley 1987,
' algorithm 3.13B), which R uses to draw with replacement from more than 200
' likely values, with indexes counted from 0 as in R's C code.
Private Sub PexWalker(p() As Double, ByVal nn As Long, ByVal cnt As Long, _
        ByVal same As Boolean, out() As Variant)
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
    ' Each value's place k + u in 0 to n: recorded as R drew it (kind w), else
    ' a uniform times n.
    For k = 1 To cnt
        If same Then
            u = CDbl(gD(gRow + k - 1, 10))
            If CStr(gD(gRow + k - 1, 11)) <> "w" Then u = u * nn
            gReplayed = gReplayed + 1
        Else
            u = PexNextStandard("u") * nn
        End If
        j = Int(u)
        If j > nn - 1 Then j = nn - 1
        If u < q(j) Then out(k) = CDbl(j + 1) Else out(k) = CDbl(a(j) + 1)
    Next k
End Sub

Private Function PexProbUniform(ByVal same As Boolean, ByVal k As Long) As Double
    If same Then
        PexProbUniform = CDbl(gD(gRow + k - 1, 10))
        If CStr(gD(gRow + k - 1, 11)) = "w" Then
            PexProbUniform = PexProbUniform / CDbl(gD(gRow + k - 1, 6))
        End If
        gReplayed = gReplayed + 1
    Else
        PexProbUniform = PexNextStandard("u")
    End If
End Function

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

' Matrices --------------------------------------------------------------------

' matrix(): a two-dimensional array from 1, filled by column (or by row) with
' the values recycled; a missing number of rows or columns from the values'.
Private Function PexMatrix(ByVal x As Variant, ByVal nr As Variant, ByVal nc As Variant, _
        ByVal byrow As Variant) As Variant
    Dim n As Long, r As Long, c As Long, i As Long, j As Long, k As Long, out() As Variant
    n = PexLength(x)
    If n = 0 Then PexStop "matrix(): no values"
    If IsEmpty(nr) And IsEmpty(nc) Then
        r = n
        c = 1
    ElseIf IsEmpty(nc) Then
        r = PexCount(nr, "matrix")
        If r > 0 Then c = -Int(-(n / r))
    ElseIf IsEmpty(nr) Then
        c = PexCount(nc, "matrix")
        If c > 0 Then r = -Int(-(n / c))
    Else
        r = PexCount(nr, "matrix")
        c = PexCount(nc, "matrix")
    End If
    If r < 1 Or c < 1 Then PexStop "matrix(): the macro makes matrices of a row and a column or more"
    ReDim out(1 To r, 1 To c)
    k = 1
    If PexIsTrue(byrow) Then
        For i = 1 To r
            For j = 1 To c
                out(i, j) = PexNth(x, k)
                k = k + 1
            Next j
        Next i
    Else
        For j = 1 To c
            For i = 1 To r
                out(i, j) = PexNth(x, k)
                k = k + 1
            Next i
        Next j
    End If
    PexMatrix = out
End Function

' x[i, j], an index missing (Empty) for all; one row or column is a vector, and
' one cell its value, as R drops them.
Private Function PexAt2(ByVal x As Variant, ByVal i As Variant, ByVal j As Variant) As Variant
    Dim ri() As Long, ci() As Long, nr As Long, nc As Long, a As Long, b As Long
    Dim out() As Variant
    PexIndexList i, UBound(x, 1), ri, nr
    PexIndexList j, UBound(x, 2), ci, nc
    If nr = 1 And nc = 1 Then
        PexAt2 = PexCell(x, ri(1), ci(1))
    ElseIf nr = 1 Or nc = 1 Then
        ReDim out(1 To nr * nc)
        For a = 1 To nr
            For b = 1 To nc
                out(a + b - 1) = PexCell(x, ri(a), ci(b))
            Next b
        Next a
        PexAt2 = out
    Else
        ReDim out(1 To nr, 1 To nc)
        For a = 1 To nr
            For b = 1 To nc
                out(a, b) = PexCell(x, ri(a), ci(b))
            Next b
        Next a
        PexAt2 = out
    End If
End Function

' A matrix's value at row a and column b; NA where an index was NA (0).
Private Function PexCell(ByVal x As Variant, ByVal a As Long, ByVal b As Long) As Variant
    If (a = 0) Or (b = 0) Then PexCell = Null Else PexCell = x(a, b)
End Function

Private Sub PexIndexList(ByVal i As Variant, ByVal n As Long, idx() As Long, cnt As Long)
    Dim k As Long, v As Variant
    If IsEmpty(i) Then
        cnt = n
        ReDim idx(1 To n)
        For k = 1 To n
            idx(k) = k
        Next k
        Exit Sub
    End If
    cnt = PexLength(i)
    If cnt = 0 Then PexStop "x[i, j]: no index"
    ReDim idx(1 To cnt)
    For k = 1 To cnt
        v = PexNth(i, k)
        ' NA picks NA, as in R (the place 0 here).
        If IsNull(v) Then
            idx(k) = 0
            GoTo NextIndex
        End If
        If IsArray(v) Or IsEmpty(v) Or VarType(v) = vbString Then
            PexStop "x[i, j]: an index must be a number, not " & PexText(v)
        End If
        If v < 1 Or v >= n + 1 Then
            PexStop "x[i, j]: the index " & PexText(v) & " is outside the matrix (the macro " & _
                "takes indices from 1 to " & n & ")"
        End If
        idx(k) = Fix(v)
NextIndex:
    Next k
End Sub

' a %*% b, the shapes as the translation knows them ("v" a vector, "m" a
' matrix): a vector by a vector is one value, a vector by a matrix (as a row)
' or a matrix by a vector (as a column) a vector, two matrices a matrix.
Private Function PexMatMul(ByVal a As Variant, ByVal b As Variant, ByVal sa As String, _
        ByVal sb As String) As Variant
    Dim m As Long, n As Long, q As Long, i As Long, j As Long, l As Long, s As Double
    Dim out() As Variant
    If sa = "v" And sb = "v" Then
        n = PexLength(a)
        If PexLength(b) <> n Then PexStop "%*%: non-conformable arguments"
        s = 0
        For l = 1 To n
            s = s + CDbl(PexNth(a, l)) * CDbl(PexNth(b, l))
        Next l
        PexMatMul = s
    ElseIf sa = "v" Then
        n = PexLength(a)
        If UBound(b, 1) <> n Then PexStop "%*%: non-conformable arguments"
        q = UBound(b, 2)
        ReDim out(1 To q)
        For j = 1 To q
            s = 0
            For l = 1 To n
                s = s + CDbl(PexNth(a, l)) * CDbl(b(l, j))
            Next l
            out(j) = s
        Next j
        If q = 1 Then PexMatMul = out(1) Else PexMatMul = out
    ElseIf sb = "v" Then
        m = UBound(a, 1)
        n = UBound(a, 2)
        If PexLength(b) <> n Then PexStop "%*%: non-conformable arguments"
        ReDim out(1 To m)
        For i = 1 To m
            s = 0
            For l = 1 To n
                s = s + CDbl(a(i, l)) * CDbl(PexNth(b, l))
            Next l
            out(i) = s
        Next i
        If m = 1 Then PexMatMul = out(1) Else PexMatMul = out
    Else
        m = UBound(a, 1)
        n = UBound(a, 2)
        If UBound(b, 1) <> n Then PexStop "%*%: non-conformable arguments"
        q = UBound(b, 2)
        ReDim out(1 To m, 1 To q)
        For i = 1 To m
            For j = 1 To q
                s = 0
                For l = 1 To n
                    s = s + CDbl(a(i, l)) * CDbl(b(l, j))
                Next l
                out(i, j) = s
            Next j
        Next i
        PexMatMul = out
    End If
End Function

Private Function PexTranspose(ByVal x As Variant) As Variant
    Dim i As Long, j As Long, out() As Variant
    ReDim out(1 To UBound(x, 2), 1 To UBound(x, 1))
    For i = 1 To UBound(x, 1)
        For j = 1 To UBound(x, 2)
            out(j, i) = x(i, j)
        Next j
    Next i
    PexTranspose = out
End Function

Private Function PexNRow(ByVal x As Variant) As Double
    PexNRow = UBound(x, 1)
End Function

Private Function PexNCol(ByVal x As Variant) As Double
    PexNCol = UBound(x, 2)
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
' recorded row's (the replay is then out of step with R's draws), else the
' next from the patient's stream as R makes it (stage 9a), else the macro's
' own.
Private Function PexNextStandard(ByVal kind As String) As Double
    Dim k0 As String
    If gRow <= gRowEnd Then
        k0 = CStr(gD(gRow, 11))
        If k0 = kind Then
            PexNextStandard = CDbl(gD(gRow, 10))
        ElseIf k0 = "w" Then
            PexNextStandard = PexFromUniform(kind, CDbl(gD(gRow, 10)) / CDbl(gD(gRow, 6)))
        Else
            PexNextStandard = PexFromUniform(kind, PexToUniform(k0, CDbl(gD(gRow, 10))))
        End If
        gRow = gRow + 1
        gChanged = gChanged + 1
        PexOffStep
    ElseIf gMrgOn And PexStreamExact(gDrawFn) Then
        PexNextStandard = PexStreamStandard(gDrawFn)
        gCont = gCont + 1
    Else
        PexOffStep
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
        Case "runif", "random_stream"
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
        Case "rgompertz", "draw_tte gompertz", "rcond_gompertz"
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
        Case "rnbinom"
            PexValue = PexQNBinom(s, p1, p2)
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

' The count whose step of the negative binomial distribution function holds u.
Private Function PexQNBinom(ByVal u As Double, ByVal size As Double, ByVal prob As Double) As Double
    Dim x As Double, f As Double, cdf As Double
    If prob <= 0 Or prob > 1 Or size < 0 Then PexStop "rnbinom(): size or prob out of range"
    If prob = 1 Or size = 0 Then
        PexQNBinom = 0
        Exit Function
    End If
    f = Exp(size * Log(prob))
    If f = 0 Then PexStop "rnbinom(): the macro redraws counts whose chance of 0 is above 1e-300"
    x = 0
    cdf = f
    Do While cdf < u
        x = x + 1
        f = f * (x - 1 + size) / x * (1 - prob)
        cdf = cdf + f
        If f = 0 Then Exit Do
    Loop
    PexQNBinom = x
End Function

' A draw of event times (draw_tte()'s "poisgamma"): the times recorded, while
' its rate, theta, time observed and seed (its standard value) are those of
' PExEasy's run; it has no standard values, so a change of them stops the
' macro.
Private Function PexDrawTimes(ByVal fn As String, ByVal a1 As Variant, ByVal a2 As Variant, _
        ByVal a3 As Variant, ByVal seed As Variant) As Variant
    Dim cnt As Long, k As Long, out() As Variant
    gSeedOn = False
    If gRow > gRowEnd Then
        PexStop fn & "(): the macro makes these event times only as PExEasy drew them; " & _
            "write the workbook again from PExEasy"
    End If
    If CStr(gD(gRow, 4)) <> fn Or Not (PexSame(gD(gRow, 6), PexNth(a1, 1)) And _
            PexSame(gD(gRow, 7), PexNth(a2, 1)) And PexSame(gD(gRow, 8), PexNth(a3, 1))) Then
        PexStop fn & "(): an input changed its parameters, and the macro makes these event " & _
            "times only as PExEasy drew them; write the workbook again from PExEasy"
    End If
    If Not IsNull(seed) And Not IsEmpty(gD(gRow, 10)) Then
        If Not PexSame(gD(gRow, 10), CDbl(PexNth(seed, 1))) Then
            PexStop fn & "(): an input changed its seed, and the macro makes these event " & _
                "times only as PExEasy drew them; write the workbook again from PExEasy"
        End If
    End If
    cnt = CLng(gD(gRow, 5))
    If cnt = 0 Then
        gRow = gRow + 1
        PexDrawTimes = PexNone()
        Exit Function
    End If
    ReDim out(1 To cnt)
    For k = 1 To cnt
        out(k) = CDbl(gD(gRow + k - 1, 9))
    Next k
    gRow = gRow + cnt
    gReplayed = gReplayed + cnt
    PexDrawTimes = out
End Function

' qpois(): R's search for the smallest count whose distribution function
' reaches p, after R's fuzz of 8 epsilons. Another tail, or the log scale,
' comes back to the lower tail first.
Private Function PexQpoisR(ByVal p As Double, ByVal lambda As Double, ByVal lower As Long, _
        ByVal logp As Long) As Double
    Dim x As Double, f As Double, cdf As Double
    If lambda < 0 Then PexStop "qpois(): a mean below 0"
    If logp <> 0 Then p = Exp(p)
    If lower = 0 Then p = 1 - p
    If p < 0 Or p > 1 Then PexStop "qpois(): a probability outside 0 to 1"
    If lambda = 0 Or p = 0 Then
        PexQpoisR = 0
        Exit Function
    End If
    If p = 1 Then
        PexQpoisR = PEX_INF
        Exit Function
    End If
    If lambda > 700 Then PexStop "qpois(): the macro computes it for a mean up to 700"
    p = p * (1 - 8 * 2.22044604925031E-16)
    x = 0
    f = Exp(-lambda)
    cdf = f
    Do While cdf < p
        x = x + 1
        f = f * lambda / x
        cdf = cdf + f
        If f = 0 Then Exit Do
    Loop
    PexQpoisR = x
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
        " made again from their standard values, " & gCont & _
        " from the patients' streams as R makes them, " & gOwn & _
        " from the macro's own generator; " & gOff & _
        " parts of patients' draws out of step with R's (their later draws differ from " & _
        "PExEasy's by chance)."
End Sub

Private Sub PexFailed(ByVal msg As String)
    On Error Resume Next
    Worksheets(PEX_SIM_SHEET).Cells(PEX_STATUS_ROW, 2).Value = "The macro stopped: " & msg
End Sub

' Functions of formulas, computed as R computes them ---------------------------

' log1p() as glibc computes it (its sysdeps/ieee754/dbl-64/s_log1p.c, from
' fdlibm), step for step: where the macro's Log is the C library's, as in
' LibreOffice, it gives R's values to the last digit, so that a time that a
' formula's jump depends on is the same as R's. The double's exponent and the
' first 20 bits of its fraction are read by exact halving and doubling.
Private Function PexLog1p(ByVal x As Double) As Double
    Dim hfsq As Double, f As Double, c As Double, s As Double, z As Double, r As Double
    Dim u As Double, z2 As Double, z4 As Double, z6 As Double, r1 As Double, r2 As Double
    Dim r3 As Double, r4 As Double, ax As Double, k As Long, hu As Long
    If Not gL1pReady Then PexL1pInit
    ax = Abs(x)
    k = 1
    If x < gL1pT1 Then
        If ax >= 1 Then
            If x = -1 Then
                PexLog1p = -PEX_INF
            Else
                PexStop "log1p() of " & PexText(x) & ", below -1, is not a number"
            End If
            Exit Function
        End If
        If ax < gL1pTiny Then
            If ax < gL1pTinier Then
                PexLog1p = x
            Else
                PexLog1p = x - ((x * x) * 0.5)
            End If
            Exit Function
        End If
        If (x > 0) Or (ax < gL1pT2) Then
            k = 0
            f = x
            hu = 1
        End If
    ElseIf x >= PEX_INF Then
        PexLog1p = PEX_INF
        Exit Function
    End If
    If k <> 0 Then
        If x < gL1pBig Then
            u = 1 + x
            k = PexExponent(u)
            If k > 0 Then c = 1 - (u - x) Else c = x - (u - 1)
            c = c / u
        Else
            u = x
            k = PexExponent(u)
            c = 0
        End If
        u = PexScaled(u, -k)
        hu = Fix((u - 1) * 1048576)
        If hu >= &H6A09E Then
            k = k + 1
            u = u * 0.5
            hu = (&H100000 - hu) \ 4
        End If
        f = u - 1
    End If
    hfsq = (0.5 * f) * f
    If hu = 0 Then
        If f = 0 Then
            If k = 0 Then
                PexLog1p = 0
            Else
                c = c + (k * gLn2Lo)
                PexLog1p = (k * gLn2Hi) + c
            End If
            Exit Function
        End If
        r = hfsq * (1 - (gTwoThirds * f))
        If k = 0 Then
            PexLog1p = f - r
        Else
            PexLog1p = (k * gLn2Hi) - ((r - ((k * gLn2Lo) + c)) - f)
        End If
        Exit Function
    End If
    s = f / (2 + f)
    z = s * s
    r1 = z * gLp(1)
    z2 = z * z
    r2 = gLp(2) + (z * gLp(3))
    z4 = z2 * z2
    r3 = gLp(4) + (z * gLp(5))
    z6 = z4 * z2
    r4 = gLp(6) + (z * gLp(7))
    r = ((r1 + (z2 * r2)) + (z4 * r3)) + (z6 * r4)
    If k = 0 Then
        PexLog1p = f - (hfsq - (s * (hfsq + r)))
    Else
        PexLog1p = (k * gLn2Hi) - ((hfsq - ((s * (hfsq + r)) + ((k * gLn2Lo) + c))) - f)
    End If
End Function

' The constants of log1p(), each made from its bits (as glibc gives them), so
' that no reading of a decimal number can change its last digit.
Private Sub PexL1pInit()
    gLn2Hi = PexBits(&H3FE62E42, &HFEE00000)
    gLn2Lo = PexBits(&H3DEA39EF, &H35793C76)
    ReDim gLp(1 To 7)
    gLp(1) = PexBits(&H3FE55555, &H55555593)
    gLp(2) = PexBits(&H3FD99999, &H9997FA04)
    gLp(3) = PexBits(&H3FD24924, &H94229359)
    gLp(4) = PexBits(&H3FCC71C5, &H1D8E78AF)
    gLp(5) = PexBits(&H3FC74664, &H96CB03DE)
    gLp(6) = PexBits(&H3FC39A09, &HD078C69F)
    gLp(7) = PexBits(&H3FC2F112, &HDF3E5244)
    gTwoThirds = PexBits(&H3FE55555, &H55555555)
    gL1pT1 = PexBits(&H3FDA827A, 0)
    gL1pT2 = PexBits(&H3FD2BEC4, 0)
    gL1pTiny = PexScaled(1, -29)
    gL1pTinier = PexScaled(1, -54)
    gL1pBig = PexScaled(1, 53)
    gL1pReady = True
End Sub

' A positive double from its high and low 32-bit words (each read as a whole
' number from 0 to 2^32 - 1; VBA's hex literals above &H7FFFFFFF are negative
' Longs, so 2^32 is added back).
Private Function PexBits(ByVal hiWord As Double, ByVal loWord As Double) As Double
    Dim e As Long, m As Double
    If hiWord < 0 Then hiWord = hiWord + 4294967296.0
    If loWord < 0 Then loWord = loWord + 4294967296.0
    e = Fix(hiWord / 1048576) - 1023
    m = (hiWord - (Fix(hiWord / 1048576) * 1048576)) * 4294967296.0 + loWord
    PexBits = PexScaled(1 + PexScaled(m, -52), e)
End Function

' x times 2^e, exactly (halving and doubling).
Private Function PexScaled(ByVal x As Double, ByVal e As Long) As Double
    Do While e > 0
        x = x * 2
        e = e - 1
    Loop
    Do While e < 0
        x = x * 0.5
        e = e + 1
    Loop
    PexScaled = x
End Function

' The exponent of a positive double, Fix(log2(u)) for u of 1 or more and
' its floor below: halving or doubling to 1 to 2.
Private Function PexExponent(ByVal u As Double) As Long
    Dim e As Long
    Do While u >= 2
        u = u * 0.5
        e = e + 1
    Loop
    Do While u < 1
        u = u * 2
        e = e - 1
    Loop
    PexExponent = e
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
    If k < 0 Then
        PexAt = PexDrop(x, i)
    ElseIf k < 1 Or k > n Then
        If k = 0 Then PexAt = PexNone() Else PexAt = Null
    ElseIf IsArray(x) Then
        PexAt = x(LBound(x) + k - 1)
    Else
        PexAt = x
    End If
End Function

' x[-i]: the values of x but those at the places i (R's negative indices;
' places beyond x drop nothing).
Private Function PexDrop(ByVal x As Variant, ByVal idx As Variant) As Variant
    Dim n As Long, k As Long, j As Long, m As Long, keep() As Boolean, res() As Variant
    Dim y As Variant
    n = PexLength(x)
    If n = 0 Then
        PexDrop = PexNone()
        Exit Function
    End If
    ReDim keep(1 To n)
    For k = 1 To n
        keep(k) = True
    Next k
    For j = 1 To PexLength(idx)
        y = PexNth(idx, j)
        If IsNull(y) Then PexStop "x[-i] with NA among the places i"
        If y > 0 Then PexStop "x[i] with places both above and below 0"
        k = CLng(Fix(-y))
        If (k >= 1) And (k <= n) Then keep(k) = False
    Next j
    m = 0
    For k = 1 To n
        If keep(k) Then m = m + 1
    Next k
    If m = 0 Then
        PexDrop = PexNone()
        Exit Function
    End If
    ReDim res(1 To m)
    m = 0
    For k = 1 To n
        If keep(k) Then
            m = m + 1
            res(m) = PexNth(x, k)
        End If
    Next k
    PexDrop = res
End Function

Private Function PexSub(ByVal x As Variant, ByVal idx As Variant) As Variant
    Dim n As Long, k As Long, out() As Variant
    n = PexLength(idx)
    If n = 0 Then
        PexSub = PexNone()
        Exit Function
    End If
    If PexNth(idx, 1) < 0 Then
        PexSub = PexDrop(x, idx)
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

' findInterval(): for each x, the number of breaks at or below it (R's
' findInterval(), with its rightmost.closed, all.inside and left.open).
Private Function PexFindInterval(ByVal x As Variant, ByVal vec As Variant, _
        ByVal rightClosed As Variant, ByVal allInside As Variant, _
        ByVal leftOpen As Variant) As Variant
    Dim v As Variant, n As Long, k As Long, i As Long, y As Variant, res() As Variant
    If IsArray(x) Then
        n = PexLength(x)
        ReDim res(1 To n)
        For k = 1 To n
            res(k) = PexFindInterval(PexNth(x, k), vec, rightClosed, allInside, leftOpen)
        Next k
        PexFindInterval = res
        Exit Function
    End If
    If IsNull(x) Then
        PexFindInterval = Null
        Exit Function
    End If
    v = PexC(Array(vec))
    n = PexLength(v)
    i = 0
    For k = 1 To n
        y = PexNth(v, k)
        If IsNull(y) Then PexStop "findInterval(): the breaks must not contain NA"
        If k > 1 Then
            If y < PexNth(v, k - 1) Then
                PexStop "findInterval(): the breaks must be sorted from smallest to largest"
            End If
        End If
        If PexIsTrue(leftOpen) Then
            If y < x Then i = k
        ElseIf y <= x Then
            i = k
        End If
    Next k
    If PexIsTrue(rightClosed) And (n >= 2) Then
        If PexIsTrue(leftOpen) Then
            If x = PexNth(v, 1) Then i = 1
        ElseIf x = PexNth(v, n) Then
            i = n - 1
        End If
    End If
    If PexIsTrue(allInside) Then
        If i > n - 1 Then i = n - 1
        If i < 1 Then i = 1
    End If
    PexFindInterval = CDbl(i)
End Function

' qpiecewise() and hpiecewise() (D237, D390), as R computes them: yearly
' rates rates(k) from times(k) until times(k + 1), the last after the last
' time, each times hr. PexQpiecewise gives the time from `from` that uses up
' the cumulative hazard -log(1 - u), or `hazard` where u is Empty;
' PexHpiecewise the cumulative hazard from `from` to toTime. A rate of
' PEX_INF or more is R's Inf.
Private Sub PexPiecewiseCheck(ByVal fn As String, ByVal tv As Variant, ByVal rv As Variant, _
        ByVal from As Variant, ByVal hr As Variant)
    Dim n As Long, k As Long
    n = PexLength(tv)
    If n = 0 Or n <> PexLength(rv) Then
        PexStop fn & "(): 'times' and 'rates' must be numbers, as many of each, the times finite."
    End If
    For k = 1 To n
        If IsNull(PexNth(tv, k)) Or IsNull(PexNth(rv, k)) Then
            PexStop fn & "(): 'times' and 'rates' must be numbers, as many of each, the times finite."
        End If
        If Abs(PexNth(tv, k)) >= PEX_INF Then
            PexStop fn & "(): 'times' and 'rates' must be numbers, as many of each, the times finite."
        End If
        If k > 1 Then
            If PexNth(tv, k) <= PexNth(tv, k - 1) Then PexStop fn & "(): 'times' must increase."
        End If
        If PexNth(rv, k) < 0 Then
            PexStop fn & "(): 'rates' must be 0 or more (Inf for certain death)."
        End If
    Next k
    If IsNull(from) Then PexStop fn & "(): 'from' must be a finite number at or after the first time."
    If Abs(from) >= PEX_INF Or from < PexNth(tv, 1) Then
        PexStop fn & "(): 'from' must be a finite number at or after the first time."
    End If
    If IsNull(hr) Then PexStop fn & "(): 'hr' must be a finite number of 0 or more."
    If hr < 0 Or hr >= PEX_INF Then PexStop fn & "(): 'hr' must be a finite number of 0 or more."
End Sub

Private Function PexQpiecewise(ByVal u As Variant, ByVal times As Variant, _
        ByVal rates As Variant, ByVal from As Variant, ByVal hr As Variant, _
        ByVal hazard As Variant) As Variant
    Dim tv As Variant, rv As Variant, n As Long, k As Long
    Dim need As Double, at As Double, rate As Double, used As Double, ends As Double
    tv = PexC(Array(times))
    rv = PexC(Array(rates))
    n = PexLength(tv)
    If n > 0 And IsEmpty(from) Then from = PexNth(tv, 1)
    PexPiecewiseCheck "qpiecewise", tv, rv, from, hr
    If IsEmpty(hazard) Then
        If IsEmpty(u) Then PexStop "qpiecewise(): 'u' must be a number from 0 to 1."
        If IsNull(u) Then PexStop "qpiecewise(): 'u' must be a number from 0 to 1."
        If u < 0 Or u > 1 Then PexStop "qpiecewise(): 'u' must be a number from 0 to 1."
        If u = 1 Then need = PEX_INF Else need = -PexLog1p(-u)
    Else
        If Not IsEmpty(u) Then PexStop "qpiecewise(): give 'u' or 'hazard', not both."
        If IsNull(hazard) Then
            PexStop "qpiecewise(): 'hazard' must be a cumulative hazard of 0 or more."
        ElseIf hazard < 0 Then
            PexStop "qpiecewise(): 'hazard' must be a cumulative hazard of 0 or more."
        End If
        need = hazard
    End If
    If need = 0 Then
        PexQpiecewise = 0#
        Exit Function
    End If
    PexQpiecewise = PEX_INF
    If hr = 0 Then Exit Function
    k = 0
    For n = 1 To PexLength(tv)
        If PexNth(tv, n) <= from Then k = n
    Next n
    n = PexLength(tv)
    at = from
    Do While k <= n
        If PexNth(rv, k) >= PEX_INF Then
            PexQpiecewise = at - from
            Exit Function
        End If
        rate = PexNth(rv, k) * hr
        If k = n Then
            ' The last rate holds for ever: any rate above 0 uses the hazard up.
            If rate > 0 And need < PEX_INF Then PexQpiecewise = at - from + need / rate
            Exit Function
        End If
        ends = PexNth(tv, k + 1)
        If rate = 0 Then used = 0 Else used = rate * (ends - at)
        If used >= need Then
            PexQpiecewise = at - from + need / rate
            Exit Function
        End If
        need = need - used
        at = ends
        k = k + 1
    Loop
End Function

Private Function PexHpiecewise(ByVal from As Variant, ByVal toTime As Variant, _
        ByVal times As Variant, ByVal rates As Variant, ByVal hr As Variant) As Variant
    Dim tv As Variant, rv As Variant, n As Long, k As Long
    Dim total As Double, lo As Double, hi As Double, ends As Double
    tv = PexC(Array(times))
    rv = PexC(Array(rates))
    PexPiecewiseCheck "hpiecewise", tv, rv, from, hr
    If IsNull(toTime) Then PexStop "hpiecewise(): 'to' must be a number."
    If toTime < from Then PexStop "hpiecewise(): 'to' must be at or after 'from'."
    n = PexLength(tv)
    total = 0
    For k = 1 To n
        If k < n Then ends = PexNth(tv, k + 1) Else ends = PEX_INF
        lo = PexNth(tv, k)
        If from > lo Then lo = from
        hi = ends
        If toTime < hi Then hi = toTime
        If hi - lo > 0 And PexNth(rv, k) > 0 Then
            If PexNth(rv, k) >= PEX_INF Or hi >= PEX_INF Then
                If hr = 0 Then PexHpiecewise = 0# Else PexHpiecewise = PEX_INF
                Exit Function
            End If
            total = total + PexNth(rv, k) * (hi - lo)
        End If
    Next k
    If hr = 0 Then PexHpiecewise = 0# Else PexHpiecewise = hr * total
End Function

' qcurve() and hcurve() (L42, round 8; L48, round 8d), as R computes them:
' the cumulative hazard of a fitted curve (dist "exponential", "weibull",
' "weibull_ph", "gompertz", "loglogistic", "lognormal", "gamma", "gengamma",
' "genf", "polyweibull", "spline", "spline_odds" or "spline_normal", with
' parameters a, b, c and d, a spline's gammas and knots the vectors a and b,
' and a cure fraction, a mixture or not), times a hazard ratio hr for `keep`
' years from `from` (PEX_INF: for ever) that then falls evenly to 1 over
' `fade` years. PexQcurve gives the time from `from` at which it reaches
' -log(1 - u), or `hazard` where u is Empty; PexHcurve that cumulative hazard
' from `from` to toTime. Each step in R's order; log Gamma and the gamma and
' beta distribution functions by Stirling's series, series and continued
' fractions, within about 1e-13 of R's.

' log(1 + exp(x)) without overflow, as R's .pex_log1pexp().
Private Function PexLog1pexp(ByVal x As Double) As Double
    Dim m As Double
    If x > 0 Then m = x Else m = 0
    If -Abs(x) < -745 Then
        PexLog1pexp = m
    Else
        PexLog1pexp = m + PexLog1p(Exp(-Abs(x)))
    End If
End Function

' log Gamma(x) for x above 0: Stirling's series from 10 on, a smaller x
' shifted up by Gamma(x + 1) = x Gamma(x).
Private Function PexLgamma(ByVal x As Double) As Double
    Dim s As Double, z As Double
    s = 0
    Do While x < 10
        s = s - Log(x)
        x = x + 1
    Loop
    z = 1 / (x * x)
    PexLgamma = s + (x - 0.5) * Log(x) - x + 0.9189385332046727 + _
        (1 / 12 + z * (-1 / 360 + z * (1 / 1260 + z * (-1 / 1680 + z * (1 / 1188 + _
        z * (-691 / 360360 + z * (1 / 156))))))) / x
End Function

' log P(a, x) (lower) or log Q(a, x), the regularised incomplete gamma
' functions, as R's pgamma(x, a, lower.tail = lower, log.p = TRUE): a series
' below a + 1, Lentz's continued fraction for Q from there.
Private Function PexLogPgamma(ByVal x As Double, ByVal a As Double, _
        ByVal lower As Boolean) As Double
    Dim lead As Double, total As Double, term As Double, ap As Double, n As Long
    Dim b As Double, c As Double, d As Double, h As Double, an As Double, del As Double
    Dim logp As Double
    If x <= 0 Then
        If lower Then PexLogPgamma = -PEX_INF Else PexLogPgamma = 0
        Exit Function
    End If
    If x >= PEX_INF Then
        If lower Then PexLogPgamma = 0 Else PexLogPgamma = -PEX_INF
        Exit Function
    End If
    lead = a * Log(x) - x - PexLgamma(a)
    If x < a + 1 Then
        ap = a
        total = 1 / a
        term = total
        For n = 1 To 100000
            ap = ap + 1
            term = term * x / ap
            total = total + term
            If Abs(term) < Abs(total) * 1E-17 Then Exit For
        Next n
        logp = lead + Log(total)
        If lower Then PexLogPgamma = logp Else PexLogPgamma = PexLog1p(-Exp(logp))
    Else
        b = x + 1 - a
        c = 1 / 1E-300
        d = 1 / b
        h = d
        For n = 1 To 100000
            an = -n * (n - a)
            b = b + 2
            d = an * d + b
            If Abs(d) < 1E-300 Then d = 1E-300
            c = b + an / c
            If Abs(c) < 1E-300 Then c = 1E-300
            d = 1 / d
            del = d * c
            h = h * del
            If Abs(del - 1) < 1E-16 Then Exit For
        Next n
        logp = lead + Log(h)
        If lower Then PexLogPgamma = PexLog1p(-Exp(logp)) Else PexLogPgamma = logp
    End If
End Function

' The continued fraction of the regularised incomplete beta function
' (Lentz's method), for x below (a + 1) / (a + b + 2).
Private Function PexBetaCF(ByVal x As Double, ByVal a As Double, ByVal b As Double) As Double
    Dim m As Long, m2 As Long, aa As Double, c As Double, d As Double, del As Double
    Dim h As Double, qab As Double, qap As Double, qam As Double
    qab = a + b
    qap = a + 1
    qam = a - 1
    c = 1
    d = 1 - qab * x / qap
    If Abs(d) < 1E-300 Then d = 1E-300
    d = 1 / d
    h = d
    For m = 1 To 100000
        m2 = 2 * m
        aa = m * (b - m) * x / ((qam + m2) * (a + m2))
        d = 1 + aa * d
        If Abs(d) < 1E-300 Then d = 1E-300
        c = 1 + aa / c
        If Abs(c) < 1E-300 Then c = 1E-300
        d = 1 / d
        h = h * d * c
        aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2))
        d = 1 + aa * d
        If Abs(d) < 1E-300 Then d = 1E-300
        c = 1 + aa / c
        If Abs(c) < 1E-300 Then c = 1E-300
        d = 1 / d
        del = d * c
        h = h * del
        If Abs(del - 1) < 1E-16 Then Exit For
    Next m
    PexBetaCF = h
End Function

' log I_x(a, b) (lower) or log(1 - I_x(a, b)), as R's pbeta(x, a, b,
' lower.tail = lower, log.p = TRUE), x from 0 to 1: the continued fraction on
' the side where it converges fast.
Private Function PexLogPbeta(ByVal x As Double, ByVal a As Double, ByVal b As Double, _
        ByVal lower As Boolean) As Double
    Dim lb As Double, l As Double
    If x <= 0 Then
        If lower Then PexLogPbeta = -PEX_INF Else PexLogPbeta = 0
        Exit Function
    End If
    If x >= 1 Then
        If lower Then PexLogPbeta = 0 Else PexLogPbeta = -PEX_INF
        Exit Function
    End If
    lb = PexLgamma(a) + PexLgamma(b) - PexLgamma(a + b)
    If x < (a + 1) / (a + b + 2) Then
        l = a * Log(x) + b * PexLog1p(-x) - lb - Log(a) + Log(PexBetaCF(x, a, b))
        If lower Then PexLogPbeta = l Else PexLogPbeta = PexLog1p(-Exp(l))
    Else
        l = b * PexLog1p(-x) + a * Log(x) - lb - Log(b) + Log(PexBetaCF(1 - x, b, a))
        If lower Then PexLogPbeta = PexLog1p(-Exp(l)) Else PexLogPbeta = l
    End If
End Function

' The generalised gamma's log survival at t, as surv_gengamma() on the log
' scale: an upper gamma tail for Q above 0, a lower one below, the lognormal
' at 0.
Private Function PexGengammaLogS(ByVal t As Double, ByVal mu As Double, _
        ByVal sigma As Double, ByVal qv As Double) As Double
    Dim w As Double, u As Double, sh As Double
    If t <= 0 Then
        PexGengammaLogS = 0
        Exit Function
    End If
    w = (Log(t) - mu) / sigma
    If qv = 0 Then
        PexGengammaLogS = PexPnorm(w, 0, 1, 0, 1)
        Exit Function
    End If
    If qv * w > 709 Then u = PEX_INF Else u = Exp(qv * w) / PexPow(qv, 2)
    sh = 1 / PexPow(qv, 2)
    If qv > 0 Then
        PexGengammaLogS = PexLogPgamma(u, sh, False)
    Else
        PexGengammaLogS = PexLogPgamma(u, sh, True)
    End If
End Function

' The generalised F's log survival at t, as R's .pex_genf_logS(): the upper
' tail of beta(s1, s2) at plogis(r), taken as the lower tail of beta(s2, s1)
' at plogis(-r) where r is above 0.
Private Function PexGenfLogS(ByVal t As Double, ByVal mu As Double, ByVal sigma As Double, _
        ByVal qv As Double, ByVal pv As Double) As Double
    Dim delta As Double, small As Double, plus As Double, minus As Double
    Dim s1 As Double, s2 As Double, r As Double
    If t <= 0 Then
        PexGenfLogS = 0
        Exit Function
    End If
    delta = Sqr(PexPow(qv, 2) + 2 * pv)
    small = 2 * pv / (delta + Abs(qv))
    If qv < 0 Then plus = small Else plus = delta + qv
    If qv > 0 Then minus = small Else minus = delta - qv
    s1 = 2 / (delta * plus)
    s2 = 2 / (delta * minus)
    r = (Log(minus) - Log(plus)) + delta * (Log(t) - mu) / sigma
    If r > 0 Then
        PexGenfLogS = PexLogPbeta(PexPlogis(-r, 0, 1, 1, 0), s2, s1, True)
    Else
        PexGenfLogS = PexLogPbeta(PexPlogis(r, 0, 1, 1, 0), s1, s2, False)
    End If
End Function

' A spline's value at log t, as R's .pex_spline(): gammas g and knots kv.
Private Function PexSplineEta(ByVal t As Double, ByVal g As Variant, ByVal kv As Variant) As Double
    Dim x As Double, k As Long, kmin As Double, kmax As Double, s As Double, j As Long
    Dim kj As Double, lj As Double, cmin As Double, cmax As Double
    If t <= 0 Then
        PexSplineEta = -PEX_INF
        Exit Function
    End If
    x = Log(t)
    k = PexLength(kv)
    kmin = PexNth(kv, 1)
    kmax = PexNth(kv, k)
    cmin = PexCube(x - kmin)
    cmax = PexCube(x - kmax)
    s = PexNth(g, 1) + PexNth(g, 2) * x
    For j = 1 To k - 2
        kj = PexNth(kv, j + 1)
        lj = (kmax - kj) / (kmax - kmin)
        s = s + PexNth(g, j + 2) * (PexCube(x - kj) - lj * cmin - (1 - lj) * cmax)
    Next j
    PexSplineEta = s
End Function

Private Function PexCube(ByVal z As Double) As Double
    If z > 0 Then PexCube = PexPow(z, 3) Else PexCube = 0
End Function

' The cumulative hazard H0(t) of a curve without its cure fraction.
Private Function PexCurveBase(ByVal dist As String, ByVal t As Double, ByVal a As Variant, _
        ByVal b As Variant, ByVal c As Double, ByVal d As Double) As Double
    Dim x As Double, g As Double, eta As Double
    Select Case dist
    Case "exponential"
        PexCurveBase = a * t
    Case "weibull"
        PexCurveBase = PexPow(t / b, a)
    Case "weibull_ph"
        PexCurveBase = b * PexPow(t, a)
    Case "gompertz"
        x = a * t
        If x = 0 Then g = 1 Else g = PexExpm1(x) / x
        PexCurveBase = b * t * g
    Case "loglogistic"
        PexCurveBase = PexLog1p(PexPow(t / b, a))
    Case "lognormal"
        If t <= 0 Then
            PexCurveBase = 0
        Else
            PexCurveBase = -PexPnorm((Log(t) - a) / b, 0, 1, 0, 1)
        End If
    Case "gamma"
        PexCurveBase = -PexLogPgamma(b * t, a, False)
    Case "gengamma"
        PexCurveBase = -PexGengammaLogS(t, a, b, c)
    Case "genf"
        PexCurveBase = -PexGenfLogS(t, a, b, c, d)
    Case "polyweibull"
        PexCurveBase = PexPow(t / b, a) + PexPow(t / d, c)
    Case Else
        eta = PexSplineEta(t, a, b)
        Select Case dist
        Case "spline"
            If eta < -745 Then
                PexCurveBase = 0
            ElseIf eta > 709 Then
                PexCurveBase = PEX_INF
            Else
                PexCurveBase = Exp(eta)
            End If
        Case "spline_odds"
            PexCurveBase = PexLog1pexp(eta)
        Case Else
            PexCurveBase = -PexPnorm(eta, 0, 1, 0, 1)
        End Select
    End Select
End Function

' H(t) with the cure fraction: -log(cure + (1 - cure) S0) for a mixture,
' -log(cure) (1 - S0) otherwise.
Private Function PexCurveH(ByVal dist As String, ByVal t As Double, ByVal a As Variant, _
        ByVal b As Variant, ByVal c As Double, ByVal d As Double, ByVal cure As Double, _
        ByVal mix As Boolean) As Double
    Dim h As Double, f As Double
    h = PexCurveBase(dist, t, a, b, c, d)
    If cure > 0 Then
        If h >= PEX_INF Then f = 1 Else f = -PexExpm1(-h)
        If mix Then h = -PexLog1p(-(1 - cure) * f) Else h = -Log(cure) * f
    End If
    PexCurveH = h
End Function

' The time at which H0 reaches x for a curve with no closed form, by bisection
' on log time from -700 to log(1e15) until the midpoint is an end, as R.
Private Function PexCurveSearch(ByVal dist As String, ByVal x As Double, ByVal a As Variant, _
        ByVal b As Variant, ByVal c As Double, ByVal d As Double) As Double
    Dim lo As Double, hi As Double, mid As Double, k As Long
    If x = 0 Then
        PexCurveSearch = 0
        Exit Function
    End If
    If x >= PEX_INF Then
        PexCurveSearch = PEX_INF
        Exit Function
    End If
    lo = -700
    hi = Log(1E+15)
    For k = 1 To 200
        mid = lo + (hi - lo) / 2
        If mid <= lo Or mid >= hi Then Exit For
        If PexCurveBase(dist, Exp(mid), a, b, c, d) < x Then lo = mid Else hi = mid
    Next k
    If PexCurveBase(dist, 1E+15, a, b, c, d) < x Then
        PexCurveSearch = PEX_INF
    Else
        PexCurveSearch = Exp(hi)
    End If
End Function

' The time at which H0 reaches x: in closed form, a Gompertz curve of
' negative shape stopping at rate / -shape; otherwise searched for.
Private Function PexCurveBaseTime(ByVal dist As String, ByVal x As Double, ByVal a As Variant, _
        ByVal b As Variant, ByVal c As Double, ByVal d As Double) As Double
    Dim y As Double
    If x >= PEX_INF Then
        PexCurveBaseTime = PEX_INF
        Exit Function
    End If
    Select Case dist
    Case "exponential"
        If a = 0 Then PexCurveBaseTime = PEX_INF Else PexCurveBaseTime = x / a
    Case "weibull"
        PexCurveBaseTime = b * PexPow(x, 1 / a)
    Case "weibull_ph"
        PexCurveBaseTime = PexPow(x / b, 1 / a)
    Case "gompertz"
        y = a * x / b
        If a < 0 And y <= -1 Then
            PexCurveBaseTime = PEX_INF
        ElseIf a = 0 Then
            PexCurveBaseTime = x / b
        Else
            PexCurveBaseTime = PexLog1p(y) / a
        End If
    Case "loglogistic"
        If x > 709.78 Then
            PexCurveBaseTime = PEX_INF
        Else
            PexCurveBaseTime = b * PexPow(PexExpm1(x), 1 / a)
        End If
    Case "lognormal"
        y = a + b * PexQnorm(-x, 0, 1, 0, 1)
        If y > 709.78 Then PexCurveBaseTime = PEX_INF Else PexCurveBaseTime = Exp(y)
    Case Else
        PexCurveBaseTime = PexCurveSearch(dist, x, a, b, c, d)
    End Select
End Function

' The time at which H reaches x, through H0 for a cure model; never for x of
' -log(cure) or more.
Private Function PexCurveTime(ByVal dist As String, ByVal x As Double, ByVal a As Variant, _
        ByVal b As Variant, ByVal c As Double, ByVal d As Double, ByVal cure As Double, _
        ByVal mix As Boolean) As Double
    Dim top As Double
    If cure > 0 Then
        top = -Log(cure)
        If x >= top Then
            PexCurveTime = PEX_INF
            Exit Function
        End If
        If mix Then x = -PexLog1p(PexExpm1(-x) / (1 - cure)) Else x = -PexLog1p(-x / top)
    End If
    PexCurveTime = PexCurveBaseTime(dist, x, a, b, c, d)
End Function

' Gauss-Legendre's rule of 8 points on [0, 1], as R's .pex_curve_gl.
Private Sub PexCurveGL(ByRef gx() As Double, ByRef gw() As Double)
    Dim x As Variant, w As Variant, j As Long
    x = Array(0.1834346424956498, 0.525532409916329, 0.7966664774136267, 0.9602898564975363)
    w = Array(0.362683783378362, 0.3137066458778873, 0.2223810344533745, 0.1012285362903763)
    ReDim gx(1 To 8)
    ReDim gw(1 To 8)
    For j = 1 To 4
        gx(j) = (1 + -x(4 - j)) / 2
        gw(j) = w(4 - j) / 2
        gx(4 + j) = (1 + x(j - 1)) / 2
        gw(4 + j) = w(j - 1) / 2
    Next j
End Sub

' The integral of H from 0 to t, for the curves that have one in closed form.
Private Function PexCurveG(ByVal dist As String, ByVal t As Double, ByVal a As Double, _
        ByVal b As Double) As Double
    Dim x As Double, k As Double
    Select Case dist
    Case "exponential"
        PexCurveG = a * PexPow(t, 2) / 2
    Case "weibull"
        PexCurveG = t * PexPow(t / b, a) / (a + 1)
    Case "weibull_ph"
        PexCurveG = b * PexPow(t, a + 1) / (a + 1)
    Case Else
        x = a * t
        If Abs(x) < 0.01 Then
            k = 1 / 2 + x / 6 + PexPow(x, 2) / 24 + PexPow(x, 3) / 120 + PexPow(x, 4) / 720 + _
                PexPow(x, 5) / 5040
        Else
            k = (PexExpm1(x) - x) / PexPow(x, 2)
        End If
        PexCurveG = b * PexPow(t, 2) * k
    End Select
End Function

' The integral of H(s) - H(s1) from s1 to s2: closed forms for the
' exponential, Weibull and Gompertz curves without a cure fraction,
' Gauss-Legendre's rule otherwise, as R.
Private Function PexCurveArea(ByVal dist As String, ByVal s1 As Double, ByVal s2 As Double, _
        ByVal a As Variant, ByVal b As Variant, ByVal c As Double, ByVal d As Double, _
        ByVal cure As Double, ByVal mix As Boolean) As Double
    Dim h1 As Double, lenS As Double, total As Double, v As Double, weight As Double
    Dim panel As Long, j As Long, gx() As Double, gw() As Double, closed As Boolean
    h1 = PexCurveH(dist, s1, a, b, c, d, cure, mix)
    lenS = s2 - s1
    closed = (dist = "exponential" Or dist = "weibull" Or dist = "weibull_ph" Or _
              dist = "gompertz") And cure = 0
    If closed Then
        PexCurveArea = PexCurveG(dist, s2, a, b) - PexCurveG(dist, s1, a, b) - h1 * lenS
        Exit Function
    End If
    PexCurveGL gx, gw
    total = 0
    For panel = 0 To 7
        For j = 1 To 8
            v = (panel + gx(j)) / 8
            weight = 4 * (gw(j) / 8) * PexPow(v, 3)
            total = total + weight * (PexCurveH(dist, s1 + lenS * PexPow(v, 4), a, b, c, d, _
                cure, mix) - h1)
        Next j
    Next panel
    PexCurveArea = total * lenS
End Function

' The cumulative hazard from s1, where a ratio hr falls evenly to 1 over fade
' years, to s.
Private Function PexCurveFading(ByVal dist As String, ByVal s1 As Double, ByVal s As Double, _
        ByVal a As Variant, ByVal b As Variant, ByVal c As Double, ByVal d As Double, _
        ByVal cure As Double, ByVal mix As Boolean, ByVal hr As Double, _
        ByVal fade As Double) As Double
    Dim dh As Double, m As Double
    dh = PexCurveH(dist, s, a, b, c, d, cure, mix) - PexCurveH(dist, s1, a, b, c, d, cure, mix)
    m = hr + (1 - hr) * (s - s1) / fade
    PexCurveFading = m * dh - (1 - hr) / fade * PexCurveArea(dist, s1, s, a, b, c, d, cure, mix)
End Function

' Whether x is not one finite number, or is not above 0 (positive), or is
' below 0 (nonnegative).
Private Function PexCurveBad(ByVal x As Variant, ByVal positive As Boolean, _
        ByVal nonnegative As Boolean) As Boolean
    PexCurveBad = True
    If IsNull(x) Or IsEmpty(x) Or IsArray(x) Then Exit Function
    If Abs(x) >= PEX_INF Then Exit Function
    If positive And x <= 0 Then Exit Function
    If nonnegative And x < 0 Then Exit Function
    PexCurveBad = False
End Function

' The checks of qcurve() and hcurve() (function fn), as R's
' .pex_curve_make(); a spline's gammas and knots become the vectors ga and kv.
Private Sub PexCurveCheck(ByVal fn As String, ByVal dist As Variant, ByVal a As Variant, _
        ByVal b As Variant, ByVal c As Variant, ByVal d As Variant, ByVal cure As Variant, _
        ByVal mixture As Variant, ByVal from As Variant, ByVal hr As Variant, _
        ByVal keep As Variant, ByVal fade As Variant, ByRef ga As Variant, ByRef kv As Variant)
    Dim ok As Boolean, dn As String, nm As String, k As Long, n As Long
    ok = (VarType(dist) = vbString)
    If ok Then
        dn = dist
        Select Case dn
        Case "exponential", "weibull", "weibull_ph", "gompertz", "loglogistic", "lognormal", _
                "gamma", "gengamma", "genf", "polyweibull", "spline", "spline_odds", _
                "spline_normal"
        Case Else
            ok = False
        End Select
    End If
    If Not ok Then
        PexStop fn & "(): 'dist' must be one of ""exponential"", ""weibull"", ""weibull_ph"", " & _
            """gompertz"", ""loglogistic"", ""lognormal"", ""gamma"", ""gengamma"", ""genf"", " & _
            """polyweibull"", ""spline"", ""spline_odds"", ""spline_normal""."
    End If
    Select Case dn
    Case "exponential": nm = "exponential"
    Case "weibull", "weibull_ph": nm = "Weibull"
    Case "gompertz": nm = "Gompertz"
    Case "loglogistic": nm = "log-logistic"
    Case "lognormal": nm = "lognormal"
    Case "gamma": nm = "gamma"
    Case "gengamma": nm = "generalised gamma"
    Case "genf": nm = "generalised F"
    Case "polyweibull": nm = "poly-Weibull"
    End Select
    If Left(dn, 6) = "spline" Then
        ga = PexC(Array(a))
        kv = PexC(Array(b))
        n = PexLength(ga)
        ok = (n >= 2 And n = PexLength(kv))
        If ok Then
            For k = 1 To n
                If PexCurveBad(PexNth(ga, k), False, False) Then ok = False
                If PexCurveBad(PexNth(kv, k), False, False) Then ok = False
            Next k
        End If
        If Not ok Then
            PexStop fn & "(): a spline's gammas 'a' and knots 'b' must be finite numbers, as " & _
                "many of each, two or more."
        End If
        For k = 2 To n
            If PexNth(kv, k) <= PexNth(kv, k - 1) Then
                PexStop fn & "(): a spline's knots 'b' must increase."
            End If
        Next k
        If PexNth(ga, 2) <= 0 Then
            PexStop fn & "(): a spline's gamma1, the second of 'a', must be above 0 for the " & _
                "curve to start at 1."
        End If
    Else
        Select Case dn
        Case "exponential"
            If PexCurveBad(a, False, True) Then
                PexStop fn & "(): the exponential curve's rate 'a' must be a finite number of 0 " & _
                    "or more."
            End If
        Case "gompertz"
            If PexCurveBad(a, False, False) Then
                PexStop fn & "(): the Gompertz curve's shape 'a' must be a finite number."
            End If
            If PexCurveBad(b, True, False) Then
                PexStop fn & "(): the Gompertz curve's rate 'b' must be a finite number above 0."
            End If
        Case "lognormal"
            If PexCurveBad(a, False, False) Then
                PexStop fn & "(): the lognormal curve's meanlog 'a' must be a finite number."
            End If
            If PexCurveBad(b, True, False) Then
                PexStop fn & "(): the lognormal curve's sdlog 'b' must be a finite number above 0."
            End If
        Case "gamma"
            If PexCurveBad(a, True, False) Then
                PexStop fn & "(): the gamma curve's shape 'a' must be a finite number above 0."
            End If
            If PexCurveBad(b, True, False) Then
                PexStop fn & "(): the gamma curve's rate 'b' must be a finite number above 0."
            End If
        Case "gengamma", "genf"
            If PexCurveBad(a, False, False) Then
                PexStop fn & "(): the " & nm & " curve's mu 'a' must be a finite number."
            End If
            If PexCurveBad(b, True, False) Then
                PexStop fn & "(): the " & nm & " curve's sigma 'b' must be a finite number above 0."
            End If
            If PexCurveBad(c, False, False) Then
                PexStop fn & "(): the " & nm & " curve's Q 'c' must be a finite number."
            End If
            If dn = "genf" Then
                If PexCurveBad(d, True, False) Then
                    PexStop fn & "(): the generalised F curve's P 'd' must be a finite number " & _
                        "above 0."
                End If
            End If
        Case "polyweibull"
            If PexCurveBad(a, True, False) Then
                PexStop fn & "(): the poly-Weibull curve's shape1 'a' must be a finite " & _
                    "number above 0."
            End If
            If PexCurveBad(b, True, False) Then
                PexStop fn & "(): the poly-Weibull curve's scale1 'b' must be a finite " & _
                    "number above 0."
            End If
            If PexCurveBad(c, True, False) Then
                PexStop fn & "(): the poly-Weibull curve's shape2 'c' must be a finite " & _
                    "number above 0."
            End If
            If PexCurveBad(d, True, False) Then
                PexStop fn & "(): the poly-Weibull curve's scale2 'd' must be a finite " & _
                    "number above 0."
            End If
        Case Else
            If PexCurveBad(a, True, False) Then
                PexStop fn & "(): the " & nm & " curve's shape 'a' must be a finite number above 0."
            End If
            If PexCurveBad(b, True, False) Then
                PexStop fn & "(): the " & nm & " curve's scale 'b' must be a finite number above 0."
            End If
        End Select
        ga = a
        kv = b
    End If
    ok = Not PexCurveBad(cure, False, True)
    If ok Then ok = (cure < 1)
    If Not ok Then PexStop fn & "(): 'cure' must be a cure fraction from 0 to below 1."
    If IsNull(mixture) Or IsEmpty(mixture) Or IsArray(mixture) Then
        PexStop fn & "(): 'mixture' must be TRUE or FALSE."
    End If
    If PexCurveBad(from, False, True) Then
        PexStop fn & "(): 'from' must be a finite number of 0 or more."
    End If
    If PexCurveBad(hr, False, True) Then
        PexStop fn & "(): 'hr' must be a finite number of 0 or more."
    End If
    ok = Not (IsNull(keep) Or IsEmpty(keep) Or IsArray(keep))
    If ok Then ok = (keep >= 0)
    If Not ok Then
        PexStop fn & "(): 'keep' must be a number of 0 or more (Inf: the ratio never ends)."
    End If
    If PexCurveBad(fade, False, True) Then
        PexStop fn & "(): 'fade' must be a finite number of 0 or more."
    End If
End Sub

Private Function PexQcurve(ByVal u As Variant, ByVal dist As Variant, ByVal a As Variant, _
        ByVal b As Variant, ByVal from As Variant, ByVal hr As Variant, ByVal keep As Variant, _
        ByVal fade As Variant, ByVal hazard As Variant, ByVal c As Variant, ByVal d As Variant, _
        ByVal cure As Variant, ByVal mixture As Variant) As Variant
    Dim need As Double, h0 As Double, atEnd As Double, s1 As Double, leftH As Double
    Dim total As Double, lo As Double, hi As Double, mid As Double, k As Long, dn As String
    Dim ga As Variant, kv As Variant, cc As Double, dd As Double, cu As Double, mix As Boolean
    PexCurveCheck "qcurve", dist, a, b, c, d, cure, mixture, from, hr, keep, fade, ga, kv
    dn = dist
    cc = c
    dd = d
    cu = cure
    mix = (mixture <> 0)
    If IsEmpty(hazard) Then
        If IsEmpty(u) Or IsNull(u) Then PexStop "qcurve(): 'u' must be a number from 0 to 1."
        If u < 0 Or u > 1 Then PexStop "qcurve(): 'u' must be a number from 0 to 1."
        If u = 1 Then need = PEX_INF Else need = -PexLog1p(-u)
    Else
        If Not IsEmpty(u) Then PexStop "qcurve(): give 'u' or 'hazard', not both."
        If IsNull(hazard) Then
            PexStop "qcurve(): 'hazard' must be a cumulative hazard of 0 or more."
        ElseIf hazard < 0 Then
            PexStop "qcurve(): 'hazard' must be a cumulative hazard of 0 or more."
        End If
        need = hazard
    End If
    If need = 0 Then
        PexQcurve = 0#
        Exit Function
    End If
    h0 = PexCurveH(dn, from, ga, kv, cc, dd, cu, mix)
    If keep >= PEX_INF Then
        If hr = 0 Or need >= PEX_INF Then
            PexQcurve = PEX_INF
        Else
            PexQcurve = PexCurveTime(dn, h0 + need / hr, ga, kv, cc, dd, cu, mix) - from
        End If
        Exit Function
    End If
    atEnd = hr * (PexCurveH(dn, from + keep, ga, kv, cc, dd, cu, mix) - h0)
    If hr > 0 And need <= atEnd Then
        PexQcurve = PexCurveTime(dn, h0 + need / hr, ga, kv, cc, dd, cu, mix) - from
        Exit Function
    End If
    If need >= PEX_INF Then
        PexQcurve = PEX_INF
        Exit Function
    End If
    leftH = need - atEnd
    s1 = from + keep
    total = 0
    If fade > 0 Then total = PexCurveFading(dn, s1, s1 + fade, ga, kv, cc, dd, cu, mix, hr, fade)
    If fade > 0 And leftH <= total Then
        ' The time in the fading by bisection, at most 100 halvings, until the
        ' midpoint is an end, as R.
        lo = s1
        hi = s1 + fade
        For k = 1 To 100
            mid = lo + (hi - lo) / 2
            If mid <= lo Or mid >= hi Then Exit For
            If PexCurveFading(dn, s1, mid, ga, kv, cc, dd, cu, mix, hr, fade) < leftH Then
                lo = mid
            Else
                hi = mid
            End If
        Next k
        PexQcurve = hi - from
    Else
        PexQcurve = PexCurveTime(dn, PexCurveH(dn, s1 + fade, ga, kv, cc, dd, cu, mix) + leftH - _
            total, ga, kv, cc, dd, cu, mix) - from
    End If
End Function

Private Function PexHcurve(ByVal from As Variant, ByVal toTime As Variant, ByVal dist As Variant, _
        ByVal a As Variant, ByVal b As Variant, ByVal hr As Variant, ByVal keep As Variant, _
        ByVal fade As Variant, ByVal c As Variant, ByVal d As Variant, ByVal cure As Variant, _
        ByVal mixture As Variant) As Variant
    Dim s1 As Double, s2 As Double, total As Double, dn As String
    Dim ga As Variant, kv As Variant, cc As Double, dd As Double, cu As Double, mix As Boolean
    PexCurveCheck "hcurve", dist, a, b, c, d, cure, mixture, from, hr, keep, fade, ga, kv
    dn = dist
    cc = c
    dd = d
    cu = cure
    mix = (mixture <> 0)
    If PexCurveBad(toTime, False, False) Then PexStop "hcurve(): 'to' must be a finite number."
    If toTime < from Then PexStop "hcurve(): 'to' must be at or after 'from'."
    s1 = toTime
    If keep < PEX_INF Then
        If from + keep < s1 Then s1 = from + keep
    End If
    total = hr * (PexCurveH(dn, s1, ga, kv, cc, dd, cu, mix) - _
        PexCurveH(dn, from, ga, kv, cc, dd, cu, mix))
    If hr = 0 Then total = 0
    If keep < PEX_INF Then
        If toTime > from + keep And fade > 0 Then
            s2 = s1 + fade
            If toTime < s2 Then s2 = toTime
            total = total + PexCurveFading(dn, s1, s2, ga, kv, cc, dd, cu, mix, hr, fade)
        End If
        If toTime > from + keep + fade Then
            total = total + PexCurveH(dn, toTime, ga, kv, cc, dd, cu, mix) - _
                PexCurveH(dn, from + keep + fade, ga, kv, cc, dd, cu, mix)
        End If
    End If
    PexHcurve = total
End Function

' A matrix of one row as the vector of its values (R's arithmetic on it gives
' the same values in the same order).
Private Function PexRowVector(ByVal x As Variant) As Variant
    Dim k As Long, nc As Long, res() As Variant
    If UBound(x, 1) <> LBound(x, 1) Then
        PexStop "a matrix of " & (UBound(x, 1) - LBound(x, 1) + 1) & _
            " rows where the formula takes one row"
    End If
    nc = UBound(x, 2) - LBound(x, 2) + 1
    ReDim res(1 To nc)
    For k = 1 To nc
        res(k) = x(LBound(x, 1), LBound(x, 2) + k - 1)
    Next k
    PexRowVector = res
End Function

' which.min() and which.max(): the place of the first smallest or largest
' value, NAs left out.
Private Function PexWhichMin(ByVal parts As Variant, ByVal largest As Boolean) As Variant
    Dim v As Variant, k As Long, n As Long, best As Long, b As Variant, y As Variant
    v = PexC(parts)
    n = PexLength(v)
    best = 0
    For k = 1 To n
        y = PexNth(v, k)
        If Not IsNull(y) Then
            If best = 0 Then
                best = k
                b = y
            ElseIf (largest And (y > b)) Or ((Not largest) And (y < b)) Then
                best = k
                b = y
            End If
        End If
    Next k
    If best = 0 Then PexStop "which.min() or which.max() of no numbers"
    PexWhichMin = CDbl(best)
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

' paste() and paste0() of single values, a number written as R writes it
' (whole numbers below 1e15 without decimals, others to 15 digits).
Private Function PexPaste(ByVal parts As Variant, ByVal sep As String) As String
    Dim k As Long, s As String, v As Variant
    For k = LBound(parts) To UBound(parts)
        If k > LBound(parts) Then s = s & sep
        v = parts(k)
        If IsNull(v) Then
            s = s & "NA"
        ElseIf VarType(v) = vbString Then
            s = s & v
        ElseIf v = Int(v) And Abs(v) < 1E+15 Then
            s = s & Format(v, "0")
        Else
            s = s & Trim(Str(v))
        End If
    Next k
    PexPaste = s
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

# The macro's part for patients on one clock (a constrained model, D90): the
# queue of every patient's events, each patient's values kept between its
# events, and the resources of units and shared values (stage 7).
.pex_vba_sim_shared <- r"---(
' Patients on one clock (a constrained model, D90) ------------------------------
'
' The patients of a strategy share one clock, as PExEasy's constrained engine
' runs them (WARDEN's run_engine_constrained()): every patient's items and
' start, then every event of every patient from one queue, ordered by time,
' then by the events' list, then by when the event was scheduled (the queue's
' versions); a patient's values are kept between its events, and a patient's
' events after its end are passed over. A resource of units keeps its units,
' its users and its queue as the engine's compiled resource does (WARDEN's
' resource_constrained.cpp), and each strategy has its own copy of the
' resources and shared values.

Private Sub PexRunShared(res() As Variant)
    Dim p As Long, ev As Long, k As Long, j As Long, t As Double, finite As Boolean
    Dim cnt() As Long, off() As Long, pos() As Long
    ReDim gQT(1 To PEX_N_PATIENTS, 1 To PEX_N_EVENTS)
    ReDim gQV(1 To PEX_N_PATIENTS, 1 To PEX_N_EVENTS)
    ReDim gQOn(1 To PEX_N_PATIENTS, 1 To PEX_N_EVENTS)
    ReDim gPEnd(1 To PEX_N_PATIENTS)
    ReDim gPt(1 To PEX_N_PATIENTS, 1 To PEX_N_STATE + 1)
    ReDim gPtE(1 To PEX_N_PATIENTS, 1 To 19)
    ReDim gHT(1 To 64)
    ReDim gHE(1 To 64)
    ReDim gHV(1 To 64)
    ReDim gHP(1 To 64)
    gHN = 0
    gQNext = 0
    gNRows = 0
    PexResReset
    gGrpFor = 0
    ReDim gGrpOthers(1 To 8)
    ' Each patient's items and start, and its events into the queue in the
    ' order of the events' list.
    For p = 1 To PEX_N_PATIENTS
        gPatient = p
        gTime = 0
        gPrevTime = 0
        PexRestoreRun
        PexGroup p, gStrategy
        PexPart 1
        PexPatientItems
        For k = 1 To PEX_N_EVENTS
            gEvTime(k) = PEX_INF
            gEvOn(k) = False
        Next k
        PexPart 2
        PexStrategyItems
        ' The items' changes due at the start, then the change event at the next.
        If PEX_N_CHANGES > 0 Then gEvTime(PEX_CHANGE_EV) = PexChanges(2, gArrival)
        PexPart 3
        PexStart
        finite = False
        For k = 1 To PEX_N_EVENTS
            If gEvTime(k) < PEX_INF And k <= PEX_N_MODEL_EVENTS Then finite = True
            PexQPush p, k, gEvTime(k)
        Next k
        If Not finite Then
            PexStop "no event of this patient has a finite time; schedule an event that every " & _
                "patient has, such as death"
        End If
        gTime = 0
        PexSavePt p
        gPtE(p, 9) = 0
    Next p
    ' The events, in the queue's order, until none has a finite time; the
    ' changes of units at set times due by the next event's time first.
    Do
        Do While gPlK <= gPlNT
            If Not PexQPeek(t) Then Exit Do
            If Not (t < PEX_INF And gPlTimes(gPlK) <= t) Then Exit Do
            PexPlanApply gPlK
            gPlK = gPlK + 1
        Loop
        If Not PexQPop(p, ev, t) Then Exit Do
        If t >= PEX_INF Then Exit Do
        If Not gPEnd(p) Then
            gPatient = p
            PexLoadPt p
            gPtE(p, 9) = gPtE(p, 9) + 1
            If gPtE(p, 9) > PEX_MAX_EVENTS Then
                PexStop "a patient had more than " & PEX_MAX_EVENTS & " events in a strategy"
            End If
            If t < gTime Then
                PexStop "the time of event '" & PexEventName(ev) & "', " & CStr(t) & _
                    ", is before the time of the previous event, " & CStr(gTime)
            End If
            gPrevTime = gTime
            gTime = t
            gEnd = False
            PexResetInstant
            For k = 1 To PEX_N_OUTCOMES
                gWrote(k) = False
            Next k
            If PEX_EVENT_STREAMS Then PexEvPart ev
            PexReact ev
            PexAddRow p
            If gEnd Then gPEnd(p) = True
            PexSavePt p
        End If
    Loop
    ' Each patient's rows, in the order of its events, and its totals.
    ReDim cnt(1 To PEX_N_PATIENTS)
    ReDim off(1 To PEX_N_PATIENTS)
    ReDim pos(1 To PEX_N_PATIENTS)
    For j = 1 To gNRows
        cnt(gRowPat(j)) = cnt(gRowPat(j)) + 1
    Next j
    For p = 2 To PEX_N_PATIENTS
        off(p) = off(p - 1) + cnt(p - 1)
    Next p
    If gNRows > UBound(gIdx) Then
        ReDim gIdx(1 To gNRows)
    End If
    For j = 1 To gNRows
        p = gRowPat(j)
        pos(p) = pos(p) + 1
        gIdx(off(p) + pos(p)) = j
    Next j
    For p = 1 To PEX_N_PATIENTS
        gPatient = p
        PexLoadPt p
        PexTotals off(p), cnt(p)
        PexResult res
    Next p
End Sub

' A patient's values between its events: its items (PexSaveItems), its clock,
' its arrival, its place among the recorded random numbers and its changes at
' set times made so far.
Private Sub PexSavePt(ByVal p As Long)
    Dim j As Long
    PexSaveItems p
    gPtE(p, 10) = gChangeN
    gPtE(p, 1) = gTime
    gPtE(p, 2) = gPrevTime
    gPtE(p, 3) = gArrival
    gPtE(p, 4) = gRow
    gPtE(p, 5) = gRowEnd
    gPtE(p, 6) = gWH1
    gPtE(p, 7) = gWH2
    gPtE(p, 8) = gWH3
    ' The patient's stream of R's generator (D396).
    For j = 0 To 5
        gPtE(p, 11 + j) = gMrg(j)
    Next j
    gPtE(p, 17) = -CDbl(gMrgOn)
    gPtE(p, 18) = -CDbl(gInStep)
    gPtE(p, 19) = gCurPart
End Sub

Private Sub PexLoadPt(ByVal p As Long)
    Dim j As Long
    PexLoadItems p
    gChangeN = CLng(gPtE(p, 10))
    gTime = gPtE(p, 1)
    gPrevTime = gPtE(p, 2)
    gArrival = gPtE(p, 3)
    gRow = CLng(gPtE(p, 4))
    gRowEnd = CLng(gPtE(p, 5))
    gWH1 = CLng(gPtE(p, 6))
    gWH2 = CLng(gPtE(p, 7))
    gWH3 = CLng(gPtE(p, 8))
    For j = 0 To 5
        gMrg(j) = gPtE(p, 11 + j)
    Next j
    gMrgOn = gPtE(p, 17) <> 0
    gInStep = gPtE(p, 18) <> 0
    gCurPart = CLng(gPtE(p, 19))
    gSeedOn = False
End Sub

' A random stream's state (its size, the numbers drawn, the last number and
' its numbers), to keep a patient's stream between its events.
Private Function PexStreamGet(ByVal k As Long) As Variant
    Dim v() As Variant, j As Long
    ReDim v(1 To 3 + gStreamSize(k))
    v(1) = gStreamSize(k)
    v(2) = gStreamAt(k)
    v(3) = gStreamLast(k)
    For j = 1 To gStreamSize(k)
        v(3 + j) = gStreamNum(k, j)
    Next j
    PexStreamGet = v
End Function

Private Sub PexStreamPut(ByVal k As Long, ByVal v As Variant)
    Dim j As Long, cnt As Long
    cnt = v(1)
    If cnt > gStreamCap Then
        gStreamCap = cnt
        ReDim Preserve gStreamNum(1 To PEX_N_STREAMS + 1, 1 To gStreamCap)
    End If
    For j = 1 To cnt
        gStreamNum(k, j) = v(3 + j)
    Next j
    gStreamSize(k) = cnt
    gStreamAt(k) = v(2)
    gStreamLast(k) = v(3)
End Sub

' The queue of every patient's events: entry i comes before entry j when its
' time is earlier, then its event is earlier in the events' list, then it was
' scheduled first (the engine's evt_queue.cpp).
Private Function PexQBefore(ByVal i As Long, ByVal j As Long) As Boolean
    If gHT(i) <> gHT(j) Then
        PexQBefore = gHT(i) < gHT(j)
    ElseIf gHE(i) <> gHE(j) Then
        PexQBefore = gHE(i) < gHE(j)
    Else
        PexQBefore = gHV(i) < gHV(j)
    End If
End Function

Private Sub PexQSwap(ByVal i As Long, ByVal j As Long)
    Dim t As Double, e As Long
    t = gHT(i)
    gHT(i) = gHT(j)
    gHT(j) = t
    e = gHE(i)
    gHE(i) = gHE(j)
    gHE(j) = e
    t = gHV(i)
    gHV(i) = gHV(j)
    gHV(j) = t
    e = gHP(i)
    gHP(i) = gHP(j)
    gHP(j) = e
End Sub

' The event ev of patient p at time t, with a new version: an entry of the
' pair already in the queue is no longer valid (the engine's push()).
Private Sub PexQPush(ByVal p As Long, ByVal ev As Long, ByVal t As Double)
    Dim i As Long
    gHN = gHN + 1
    If gHN > UBound(gHT) Then
        ReDim Preserve gHT(1 To 2 * gHN)
        ReDim Preserve gHE(1 To 2 * gHN)
        ReDim Preserve gHV(1 To 2 * gHN)
        ReDim Preserve gHP(1 To 2 * gHN)
    End If
    gHT(gHN) = t
    gHE(gHN) = ev
    gHV(gHN) = gQNext
    gHP(gHN) = p
    gQT(p, ev) = t
    gQV(p, ev) = gQNext
    gQOn(p, ev) = True
    gQNext = gQNext + 1
    i = gHN
    Do While i > 1
        If Not PexQBefore(i, i \ 2) Then Exit Do
        PexQSwap i, i \ 2
        i = i \ 2
    Loop
End Sub

' Removes the queue's first entry.
Private Sub PexQDrop()
    Dim i As Long, c As Long
    gHT(1) = gHT(gHN)
    gHE(1) = gHE(gHN)
    gHV(1) = gHV(gHN)
    gHP(1) = gHP(gHN)
    gHN = gHN - 1
    i = 1
    Do
        c = 2 * i
        If c > gHN Then Exit Do
        If c < gHN Then
            If PexQBefore(c + 1, c) Then c = c + 1
        End If
        If Not PexQBefore(c, i) Then Exit Do
        PexQSwap i, c
        i = c
    Loop
End Sub

' The next pending event of any patient, taken out of the queue: False when
' no event is pending. Entries no longer valid are dropped.
Private Function PexQPop(ByRef p As Long, ByRef ev As Long, ByRef t As Double) As Boolean
    Do While gHN > 0
        If gQOn(gHP(1), gHE(1)) Then
            If gQV(gHP(1), gHE(1)) = gHV(1) Then Exit Do
        End If
        PexQDrop
    Loop
    If gHN = 0 Then Exit Function
    p = gHP(1)
    ev = gHE(1)
    t = gHT(1)
    gQOn(p, ev) = False
    PexQDrop
    PexQPop = True
End Function

' A row of results after an event of patient p: the time and the values of
' the outcomes.
Private Sub PexAddRow(ByVal p As Long)
    Dim k As Long
    gNRows = gNRows + 1
    If gNRows > UBound(gRowTime) Then
        ReDim Preserve gRowTime(1 To 2 * gNRows)
        ReDim Preserve gRowPat(1 To 2 * gNRows)
        ReDim Preserve gRowVal(1 To PEX_N_OUTCOMES + 1, 1 To 2 * gNRows)
        ReDim Preserve gRowCl(1 To PEX_N_OUTCOMES + 1, 1 To 2 * gNRows)
        ReDim Preserve gRowCs(1 To PEX_N_OUTCOMES + 1, 1 To 2 * gNRows)
        ReDim Preserve gRowCm(1 To PEX_N_OUTCOMES + 1, 1 To 2 * gNRows)
        ReDim Preserve gRowSet(1 To PEX_N_OUTCOMES + 1, 1 To 2 * gNRows)
    End If
    gRowPat(gNRows) = p
    gRowTime(gNRows) = gTime
    PexOutcomes gNRows
    For k = 1 To PEX_N_OUTCOMES
        gRowSet(k, gNRows) = gWrote(k)
    Next k
End Sub

' The resources -------------------------------------------------------------

' The resources' arrays, and what the model fixes for each (PexResInfo: the
' event that ends a use of a pre-emptive resource, the event that a resource
' whose units change at set times gives the next in line, the times of group
' sessions, and the plan of changes of units).
Private Sub PexResDim()
    ReDim gRSize(0 To PEX_N_RES)
    ReDim gRSize0(0 To PEX_N_RES)
    ReDim gSV(0 To PEX_N_RES)
    ReDim gSV0(0 To PEX_N_RES)
    ReDim gRPreEnd(0 To PEX_N_RES)
    ReDim gRResume(0 To PEX_N_RES)
    ReDim gSSeats(0 To PEX_N_RES)
    ReDim gBSize(0 To PEX_N_RES)
    ReDim gKLevel0(0 To PEX_N_RES)
    ReDim gKIn0(0 To PEX_N_RES)
    ReDim gKOut0(0 To PEX_N_RES)
    ReDim gSInt(0 To PEX_N_RES)
    ReDim gSFirst(0 To PEX_N_RES)
    gPlN = 0
    gPlNT = 0
    ReDim gPlT(0 To 0)
    ReDim gPlR(0 To 0)
    ReDim gPlU(0 To 0)
    ReDim gPlTimes(0 To 0)
    PexResInfo
    PexResReset
End Sub

' A strategy's copy of each resource: its units at the start, none in use,
' an empty queue, no session booked, and the shared values as the run's items
' left them; the plan of changes of units from its first time.
Private Sub PexResReset()
    Dim k As Long
    ReDim gRUsed(0 To PEX_N_RES)
    ReDim gRValid(0 To PEX_N_RES)
    ReDim gRTotal(0 To PEX_N_RES)
    ReDim gROps(0 To PEX_N_RES)
    ReDim gRNextIns(0 To PEX_N_RES)
    ReDim gRNextVer(0 To PEX_N_RES)
    ReDim gRPend(0 To PEX_N_RES)
    ReDim gRQN(0 To PEX_N_RES)
    ReDim gRQP(0 To PEX_N_RES, 1 To 16)
    ReDim gRQPr(0 To PEX_N_RES, 1 To 16)
    ReDim gRQIns(0 To PEX_N_RES, 1 To 16)
    ReDim gRQV(0 To PEX_N_RES, 1 To 16)
    ReDim gRUN(0 To PEX_N_RES)
    ReDim gRUP(0 To PEX_N_RES, 1 To 16)
    ReDim gRUT(0 To PEX_N_RES, 1 To 16)
    ReDim gRCount(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRVer(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRUsing(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRQueued(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRSt(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRWait(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRPrio(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRWPrio(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gRLeft(0 To PEX_N_RES, 1 To PEX_N_PATIENTS)
    ReDim gSCnt(0 To PEX_N_RES)
    ReDim gSLen(0 To PEX_N_RES)
    ReDim gBWait(0 To PEX_N_RES)
    ReDim gBLen(0 To PEX_N_RES)
    ReDim gKLevel(0 To PEX_N_RES)
    ReDim gKAt(0 To PEX_N_RES)
    ReDim gKIn(0 To PEX_N_RES)
    ReDim gKOut(0 To PEX_N_RES)
    For k = 1 To PEX_N_RES
        gKLevel(k) = gKLevel0(k)
        gKIn(k) = gKIn0(k)
        gKOut(k) = gKOut0(k)
        gRNextVer(k) = 1
        gRSize(k) = gRSize0(k)
        gSV(k) = gSV0(k)
    Next k
    gPlK = 1
End Sub

' A resource's units, its formula's value: one whole number, 0 or more.
Private Function PexUnits(ByVal v As Variant, ByVal nm As String) As Long
    Dim bad As Boolean
    If IsArray(v) Then
        If PexLength(v) = 1 Then v = v(LBound(v))
    End If
    bad = IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString
    If Not bad Then bad = v < 0 Or v <> Int(v) Or v > 2147483647#
    If bad Then
        PexStop "Resource '" & nm & "': the number of units must be a whole number of at least " & _
            "0, not " & PexText(v)
    End If
    PexUnits = CLng(v)
End Function

' The places in each group session, its formula's value: one whole number, 1
' or more.
Private Function PexSeats(ByVal v As Variant, ByVal nm As String) As Long
    Dim bad As Boolean
    If IsArray(v) Then
        If PexLength(v) = 1 Then v = v(LBound(v))
    End If
    bad = IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString
    If Not bad Then bad = v < 1 Or v <> Int(v) Or v > 2147483647#
    If bad Then
        PexStop "Resource '" & nm & "': the places in each session must be a whole number of " & _
            "at least 1, not " & PexText(v)
    End If
    PexSeats = CLng(v)
End Function

' The queue of resource r: entry i comes before entry j when its priority is
' larger, then when it joined first (the engine's FIFO queue).
Private Function PexRBefore(ByVal r As Long, ByVal i As Long, ByVal j As Long) As Boolean
    If gRQPr(r, i) <> gRQPr(r, j) Then
        PexRBefore = gRQPr(r, i) > gRQPr(r, j)
    Else
        PexRBefore = gRQIns(r, i) < gRQIns(r, j)
    End If
End Function

Private Sub PexRSwap(ByVal r As Long, ByVal i As Long, ByVal j As Long)
    Dim x As Double, q As Long
    q = gRQP(r, i)
    gRQP(r, i) = gRQP(r, j)
    gRQP(r, j) = q
    x = gRQPr(r, i)
    gRQPr(r, i) = gRQPr(r, j)
    gRQPr(r, j) = x
    x = gRQIns(r, i)
    gRQIns(r, i) = gRQIns(r, j)
    gRQIns(r, j) = x
    x = gRQV(r, i)
    gRQV(r, i) = gRQV(r, j)
    gRQV(r, j) = x
End Sub

Private Sub PexRDown(ByVal r As Long, ByVal i As Long)
    Dim c As Long
    Do
        c = 2 * i
        If c > gRQN(r) Then Exit Do
        If c < gRQN(r) Then
            If PexRBefore(r, c + 1, c) Then c = c + 1
        End If
        If Not PexRBefore(r, c, i) Then Exit Do
        PexRSwap r, i, c
        i = c
    Loop
End Sub

' A new entry of patient p in the queue of r, with the priority and version.
Private Sub PexRPush(ByVal r As Long, ByVal p As Long, ByVal prio As Double, _
        ByVal ver As Double)
    Dim i As Long
    gRQN(r) = gRQN(r) + 1
    i = gRQN(r)
    If i > UBound(gRQP, 2) Then
        ReDim Preserve gRQP(0 To PEX_N_RES, 1 To 2 * i)
        ReDim Preserve gRQPr(0 To PEX_N_RES, 1 To 2 * i)
        ReDim Preserve gRQIns(0 To PEX_N_RES, 1 To 2 * i)
        ReDim Preserve gRQV(0 To PEX_N_RES, 1 To 2 * i)
    End If
    gRQP(r, i) = p
    gRQPr(r, i) = prio
    gRQIns(r, i) = gRNextIns(r)
    gRQV(r, i) = ver
    gRNextIns(r) = gRNextIns(r) + 1
    Do While i > 1
        If Not PexRBefore(r, i, i \ 2) Then Exit Do
        PexRSwap r, i, i \ 2
        i = i \ 2
    Loop
End Sub

' Removes the first entry of the queue of r.
Private Sub PexRPop(ByVal r As Long)
    Dim i As Long
    i = gRQN(r)
    gRQP(r, 1) = gRQP(r, i)
    gRQPr(r, 1) = gRQPr(r, i)
    gRQIns(r, 1) = gRQIns(r, i)
    gRQV(r, 1) = gRQV(r, i)
    gRQN(r) = i - 1
    PexRDown r, 1
End Sub

' TRUE while entry i of the queue of r has its patient's version.
Private Function PexRValid(ByVal r As Long, ByVal i As Long) As Boolean
    Dim v As Double
    v = gRVer(r, gRQP(r, i))
    PexRValid = v <> 0 And v = gRQV(r, i)
End Function

' Drops the entries no longer valid at the front of the queue of r.
Private Sub PexRClean(ByVal r As Long)
    Do While gRQN(r) > 0
        If PexRValid(r, 1) Then Exit Do
        PexRPop r
    Loop
End Sub

' The engine's next_patient_in_line(): the patient first in the queue of r
' (0 when none waits).
Private Function PexRFirst(ByVal r As Long) As Long
    If gRValid(r) = 0 Then Exit Function
    PexRClean r
    If gRQN(r) > 0 Then PexRFirst = gRQP(r, 1)
End Function

' The engine's clean-up after a change of the queue of r: every 10,000
' changes, or when the entries no longer valid are more than twice those
' valid, the queue keeps its valid entries only and counts them.
Private Sub PexRCheck(ByVal r As Long)
    Dim i As Long, m As Long
    gROps(r) = gROps(r) + 1
    If gROps(r) < 10000 And gRTotal(r) - gRValid(r) <= gRValid(r) * 2 Then Exit Sub
    m = 0
    For i = 1 To gRQN(r)
        If PexRValid(r, i) Then
            m = m + 1
            gRQP(r, m) = gRQP(r, i)
            gRQPr(r, m) = gRQPr(r, i)
            gRQIns(r, m) = gRQIns(r, i)
            gRQV(r, m) = gRQV(r, i)
        End If
    Next i
    gRQN(r) = m
    For i = m \ 2 To 1 Step -1
        PexRDown r, i
    Next i
    gRTotal(r) = m
    gRValid(r) = m
    gROps(r) = 0
End Sub

' The times patient p's entries joined the queue of r, the first first: one
' more, or the first taken away.
Private Sub PexRJoin(ByVal r As Long, ByVal p As Long, ByVal t As Double)
    Dim old As Variant, nw() As Double, m As Long, j As Long
    old = gRSt(r, p)
    m = 0
    If IsArray(old) Then m = UBound(old)
    ReDim nw(1 To m + 1)
    For j = 1 To m
        nw(j) = old(j)
    Next j
    nw(m + 1) = t
    gRSt(r, p) = nw
End Sub

Private Sub PexRUnjoin(ByVal r As Long, ByVal p As Long)
    Dim old As Variant, nw() As Double, m As Long, j As Long
    old = gRSt(r, p)
    If Not IsArray(old) Then Exit Sub
    m = UBound(old)
    If m <= 1 Then
        gRSt(r, p) = Empty
        Exit Sub
    End If
    ReDim nw(1 To m - 1)
    For j = 2 To m
        nw(j - 1) = old(j)
    Next j
    gRSt(r, p) = nw
End Sub

' The units of r in use, in the order taken (the engine's patients_using),
' with their patients and start times: one more for patient p from time t,
' or patient p's first taken away.
Private Sub PexRUse(ByVal r As Long, ByVal p As Long, ByVal t As Double)
    Dim n As Long
    gRUN(r) = gRUN(r) + 1
    n = gRUN(r)
    If n > UBound(gRUP, 2) Then
        ReDim Preserve gRUP(0 To PEX_N_RES, 1 To 2 * n)
        ReDim Preserve gRUT(0 To PEX_N_RES, 1 To 2 * n)
    End If
    gRUP(r, n) = p
    gRUT(r, n) = t
    gRUsing(r, p) = gRUsing(r, p) + 1
    gRUsed(r) = gRUsed(r) + 1
End Sub

Private Sub PexRUnuse(ByVal r As Long, ByVal p As Long)
    Dim i As Long, j As Long
    For i = 1 To gRUN(r)
        If gRUP(r, i) = p Then Exit For
    Next i
    For j = i To gRUN(r) - 1
        gRUP(r, j) = gRUP(r, j + 1)
        gRUT(r, j) = gRUT(r, j + 1)
    Next j
    gRUN(r) = gRUN(r) - 1
    gRUsing(r, p) = gRUsing(r, p) - 1
    gRUsed(r) = gRUsed(r) - 1
End Sub

' The engine's attempt_block() of one unit of r for patient p at time t,
' with the queue's priority rank: 1 when p has the unit (at once, or as the
' first in line, whose wait then ends), 0 when p joins the queue, which has
' no limit.
Private Function PexRBlock(ByVal r As Long, ByVal p As Long, ByVal rank As Double, _
        ByVal t As Double, ByVal nm As String) As Long
    Dim joined As Double, v As Variant
    If gRCount(r, p) >= 1000 Then
        PexStop "seize(): a patient has more than 1000 places in the queue of '" & nm & "'"
    End If
    If gRValid(r) = 0 And gRSize(r) - gRUsed(r) >= 1 Then
        PexRUse r, p, t
        PexRBlock = 1
        Exit Function
    End If
    If gRValid(r) > 0 Then
        PexRClean r
        If gRQN(r) > 0 Then
            If gRQP(r, 1) = p And gRSize(r) - gRUsed(r) >= 1 Then
                joined = 0
                v = gRSt(r, p)
                If IsArray(v) Then joined = v(1)
                gRWait(r, p) = t - joined
                PexRPop r
                PexRUse r, p, t
                gRCount(r, p) = gRCount(r, p) - 1
                If gRCount(r, p) = 0 Then
                    gRSt(r, p) = Empty
                    gRVer(r, p) = 0
                Else
                    PexRUnjoin r, p
                End If
                gRValid(r) = gRValid(r) - 1
                PexRBlock = 1
                Exit Function
            End If
        End If
    End If
    If gRVer(r, p) = 0 Then
        gRVer(r, p) = gRNextVer(r)
        gRNextVer(r) = gRNextVer(r) + 1
        gRCount(r, p) = 0
    End If
    PexRPush r, p, rank, gRVer(r, p)
    gRCount(r, p) = gRCount(r, p) + 1
    PexRJoin r, p, t
    gRTotal(r) = gRTotal(r) + 1
    gRValid(r) = gRValid(r) + 1
    gRQueued(r, p) = True
    PexRCheck r
    PexRBlock = 0
End Function

' The engine's attempt_free() of one unit of r for patient p: its first unit
' in use, else its first place in the queue; with removeAll, all its units,
' else all its places.
Private Sub PexRFree(ByVal r As Long, ByVal p As Long, ByVal removeAll As Boolean)
    If gRUsing(r, p) > 0 Then
        PexRUnuse r, p
        If removeAll Then
            Do While gRUsing(r, p) > 0
                PexRUnuse r, p
            Loop
        End If
        Exit Sub
    End If
    If gRCount(r, p) = 0 Then Exit Sub
    If removeAll Then
        gRValid(r) = gRValid(r) - gRCount(r, p)
        gRCount(r, p) = 0
        gRSt(r, p) = Empty
        gRVer(r, p) = 0
    Else
        gRCount(r, p) = gRCount(r, p) - 1
        gRValid(r) = gRValid(r) - 1
        PexRUnjoin r, p
        If gRCount(r, p) = 0 Then
            gRSt(r, p) = Empty
            gRVer(r, p) = 0
        End If
    End If
    PexRCheck r
End Sub

' seize(): PExEasy's seize of one unit of r for the patient at the current
' time, with its priority (lower numbers first, in the queue as minus twice
' the number). On a pre-emptive resource a patient who would wait may take a
' unit from one of lower priority; on a resource whose units change at set
' times a unit still free goes on to the next in line. 1 when the patient
' has the unit, 0 when it waits.
Private Function PexSeize(ByVal r As Long, ByVal prio As Variant, ByVal nm As String) As Double
    Dim p As Long, bad As Boolean, got As Long
    If IsArray(prio) Then
        If PexLength(prio) = 1 Then prio = prio(LBound(prio))
    End If
    bad = IsArray(prio) Or IsNull(prio) Or IsEmpty(prio) Or VarType(prio) = vbString
    If Not bad Then bad = prio <> Int(prio) Or Abs(prio) >= 1000000000#
    If bad Then
        PexStop "seize(): the priority in the queue of '" & nm & "' must be one whole number, " & _
            "not " & PexText(prio)
    End If
    p = gPatient
    got = PexRBlock(r, p, -2 * CDbl(prio), gTime, nm)
    If gRPreEnd(r) > 0 Then
        If got = 0 Then got = PexRPreempt(r, p, CDbl(prio), nm)
        If got = 1 Then gRPrio(r, p) = CDbl(prio)
    End If
    If got = 1 And gRResume(r) > 0 Then PexRGive r, gRResume(r), gTime, nm
    PexSeize = got
End Function

' A user's priority on the pre-emptive resource r (1 when not set).
Private Function PexRUserPrio(ByVal r As Long, ByVal p As Long) As Double
    If IsEmpty(gRPrio(r, p)) Then PexRUserPrio = 1 Else PexRUserPrio = gRPrio(r, p)
End Function

' Patient p of priority prio, who has just joined the queue of the
' pre-emptive resource r, takes the unit of the patient using r with the
' lowest priority (the largest number; of those, the one who began last), if
' lower than p's own and p is first in line. That patient loses its event
' that ends the use, keeps the time it still needed and waits first among
' its priority. 1 when p has the unit.
Private Function PexRPreempt(ByVal r As Long, ByVal p As Long, ByVal prio As Double, _
        ByVal nm As String) As Long
    Dim i As Long, k As Long, v As Long, low As Double, pk As Double, endsAt As Double
    Dim ev As Long
    If PexRFirst(r) <> p Then Exit Function
    If gRUN(r) = 0 Then Exit Function
    low = PexRUserPrio(r, gRUP(r, 1))
    For i = 2 To gRUN(r)
        pk = PexRUserPrio(r, gRUP(r, i))
        If pk > low Then low = pk
    Next i
    If low <= prio Then Exit Function
    k = 0
    For i = 1 To gRUN(r)
        If PexRUserPrio(r, gRUP(r, i)) = low Then
            If k = 0 Then
                k = i
            ElseIf gRUT(r, i) > gRUT(r, k) Then
                k = i
            End If
        End If
    Next i
    v = gRUP(r, k)
    ev = gRPreEnd(r)
    If Not gQOn(v, ev) Then
        PexStop "the event '" & PexEventName(ev) & "', which ends a use of '" & nm & _
            "', is not pending for the patient who would lose the unit"
    End If
    endsAt = gQT(v, ev)
    If Not (endsAt < PEX_INF And endsAt > gTime) Then Exit Function
    gQOn(v, ev) = False
    PexRFree r, v, False
    PexRPreempt = PexRBlock(r, p, -2 * prio, gTime, nm)
    PexRBlock r, v, -2 * low + 1, gTime, nm
    gRPrio(r, v) = Empty
    gRWPrio(r, v) = low
    gRLeft(r, v) = endsAt - gTime
End Function

' release: PExEasy's release of one unit of r, the patient's unit or else a
' place in the queue. When the patient had a unit and others wait, the next
' in line gets the event resumeEv at the current time (0: none); on a
' pre-emptive resource a patient who lost a unit resumes instead, and on a
' resource whose units change at set times units still to be lost go first
' and a unit is passed on only if one is free.
Private Sub PexRelease(ByVal r As Long, ByVal resumeEv As Long)
    Dim p As Long, wasUsing As Boolean
    p = gPatient
    wasUsing = gRUsing(r, p) > 0
    PexRFree r, p, False
    If gRResume(r) > 0 Or gRPreEnd(r) > 0 Then
        If gRPreEnd(r) > 0 Then
            gRPrio(r, p) = Empty
            gRWPrio(r, p) = Empty
            gRLeft(r, p) = Empty
            If Not wasUsing Then PexRFree r, p, True
        End If
        If gRResume(r) > 0 Then PexRLose r
        If wasUsing Then PexRGive r, resumeEv, gTime, ""
    ElseIf wasUsing And resumeEv > 0 And gRValid(r) > 0 Then
        PexQPush PexRFirst(r), resumeEv, gTime
    End If
End Sub

' Free units of r for the patients first in line, at time t: a patient who
' lost a unit resumes at once, its event that ends a use set for the time it
' still needed; any other gets the event resumeEv (0: none) and takes the
' unit itself.
Private Sub PexRGive(ByVal r As Long, ByVal resumeEv As Long, ByVal t As Double, _
        ByVal nm As String)
    Dim nxt As Long, pr As Double
    Do While gRSize(r) - gRUsed(r) > 0 And gRValid(r) > 0
        nxt = PexRFirst(r)
        If nxt = 0 Then Exit Sub
        If gRPreEnd(r) = 0 Then
            If resumeEv > 0 Then PexQPush nxt, resumeEv, t
            Exit Sub
        End If
        If IsEmpty(gRLeft(r, nxt)) Then
            If resumeEv > 0 Then PexQPush nxt, resumeEv, t
            Exit Sub
        End If
        pr = gRWPrio(r, nxt)
        PexRBlock r, nxt, -2 * pr + 1, t, nm
        PexQPush nxt, gRPreEnd(r), t + gRLeft(r, nxt)
        gRPrio(r, nxt) = pr
        gRWPrio(r, nxt) = Empty
        gRLeft(r, nxt) = Empty
    Loop
End Sub

' The units r still has to lose that are free now go (the engine's
' remove_resource() of free units, with its clean-up of the queue): a fall
' of units takes no unit in use.
Private Sub PexRLose(ByVal r As Long)
    Dim gone As Long
    gone = gRPend(r)
    If gRSize(r) - gRUsed(r) < gone Then gone = gRSize(r) - gRUsed(r)
    If gone > 0 Then
        gRSize(r) = gRSize(r) - gone
        PexRCheck r
        gRPend(r) = gRPend(r) - gone
    End If
End Sub

' The changes of units at the plan's k-th time, made before the patients'
' events at that time and outside them: a rise first keeps units still to be
' lost, a fall takes free units and the units in use as they are released;
' then free units go to the patients in line.
Private Sub PexPlanApply(ByVal k As Long)
    Dim j As Long, r As Long, pending As Long, have As Long, want As Long, kept As Long
    Dim t As Double
    t = gPlTimes(k)
    For j = 1 To gPlN
        If gPlT(j) = t Then
            r = gPlR(j)
            pending = gRPend(r)
            have = gRSize(r) - pending
            want = gPlU(j)
            If want <> have Then
                If want > have Then
                    kept = pending
                    If want - have < kept Then kept = want - have
                    gRPend(r) = pending - kept
                    If want - have - kept > 0 Then gRSize(r) = gRSize(r) + (want - have - kept)
                Else
                    gRPend(r) = pending + have - want
                    PexRLose r
                End If
                PexRGive r, gRResume(r), t, ""
            End If
        End If
    Next j
End Sub

' The time of the next pending event of any patient in t: False when none is
' pending (entries no longer valid are dropped).
Private Function PexQPeek(ByRef t As Double) As Boolean
    Do While gHN > 0
        If gQOn(gHP(1), gHE(1)) Then
            If gQV(gHP(1), gHE(1)) = gHV(1) Then Exit Do
        End If
        PexQDrop
    Loop
    If gHN = 0 Then Exit Function
    t = gHT(1)
    PexQPeek = True
End Function

' The model's tables (survey C38), read from the sheet Live tables, so that a
' table changed there changes the simulation: every table's keys and values
' in order, each group of rows (a table, or one value of its second key)
' from gTGStart(g) for gTGLen(g) rows; table t's groups are gTFirst(t) on.
Private Sub PexTabStart(ByVal nTables As Long, ByVal nGroups As Long, ByVal nRows As Long)
    gTNGroups = 0
    gTNRows = 0
    If nTables = 0 Then Exit Sub
    ReDim gTKey(1 To nRows)
    ReDim gTVal(1 To nRows)
    ReDim gTGStart(1 To nGroups)
    ReDim gTGLen(1 To nGroups)
    ReDim gTGBy(1 To nGroups)
    ReDim gTFirst(1 To nTables)
    ReDim gTNG(1 To nTables)
    ReDim gTName(1 To nTables)
    ReDim gTByOn(1 To nTables)
End Sub

Private Function PexTabNum(ByVal v As Variant, ByVal t As Long) As Double
    Dim bad As Boolean
    bad = IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Or _
        VarType(v) = vbBoolean
    If Not bad Then bad = Not (v > -PEX_INF And v < PEX_INF)
    If bad Then PexStop "Table '" & gTName(t) & "': keys and values must be finite numbers."
    PexTabNum = CDbl(v)
End Function

Private Sub PexTabGroup(ByVal t As Long, ByVal nm As String, ByVal sheet As String, _
                        ByVal rng As String, ByVal byCell As String)
    Dim v As Variant, n As Long, i As Long, g As Long, r0 As Long, c0 As Long
    gTName(t) = nm
    gTByOn(t) = byCell <> ""
    gTNGroups = gTNGroups + 1
    g = gTNGroups
    If gTNG(t) = 0 Then gTFirst(t) = g
    gTNG(t) = gTNG(t) + 1
    v = Worksheets(sheet).Range(rng).Value
    r0 = LBound(v, 1)
    c0 = LBound(v, 2)
    n = UBound(v, 1) - r0 + 1
    gTGStart(g) = gTNRows + 1
    gTGLen(g) = n
    For i = 1 To n
        gTKey(gTNRows + i) = PexTabNum(v(r0 + i - 1, c0), t)
        gTVal(gTNRows + i) = PexTabNum(v(r0 + i - 1, c0 + 1), t)
        If i > 1 Then
            If gTKey(gTNRows + i) <= gTKey(gTNRows + i - 1) Then
                PexStop "Table '" & nm & "': keys must be strictly increasing."
            End If
        End If
    Next i
    gTNRows = gTNRows + n
    If byCell <> "" Then gTGBy(g) = PexTabNum(Worksheets(sheet).Range(byCell).Value, t)
End Sub

' lookup() and lookup_linear() of table t at x, and at the value of its second
' key `by` for a table with one: the largest key not above x, as R's
' findInterval(), or a straight line between the keys, as R's approx() with
' the last value beyond the last key; below the first key is refused.
Private Function PexLookup(ByVal t As Long, ByVal x As Variant, ByVal by As Variant, _
                           ByVal linear As Boolean) As Double
    Dim g As Long, s As Long, n As Long, i As Long, lo As Long, hi As Long, md As Long
    Dim fx As Double, fb As Double, fname As String, found As Boolean
    If linear Then fname = "lookup_linear(" Else fname = "lookup("
    fname = fname & gTName(t) & ")"
    If IsArray(x) Then
        If PexLength(x) = 1 Then x = x(LBound(x))
    End If
    If IsArray(x) Or IsNull(x) Or IsEmpty(x) Or VarType(x) = vbString Or _
        VarType(x) = vbBoolean Then PexStop fname & ": the value to look up must be a number."
    fx = CDbl(x)
    g = gTFirst(t)
    If IsEmpty(by) Then
        If gTByOn(t) Then PexStop fname & ": the table has a second key; give its value as " & _
            "the third argument."
    Else
        If Not gTByOn(t) Then PexStop fname & ": the table has one key; leave out the " & _
            "third argument."
        If IsArray(by) Then
            If PexLength(by) = 1 Then by = by(LBound(by))
        End If
        If IsArray(by) Or IsNull(by) Or VarType(by) = vbString Or VarType(by) = vbBoolean Then
            PexStop fname & ": the second key must be a number."
        End If
        fb = CDbl(by)
        found = False
        For i = gTFirst(t) To gTFirst(t) + gTNG(t) - 1
            If gTGBy(i) = fb Then
                g = i
                found = True
                Exit For
            End If
        Next i
        If Not found Then PexStop fname & ": the second key has no value " & fb & "."
    End If
    s = gTGStart(g)
    n = gTGLen(g)
    If fx < gTKey(s) Then
        PexStop fname & ": value " & fx & " is below the first key (" & gTKey(s) & ")."
    End If
    lo = 1
    hi = n
    Do While lo < hi
        md = (lo + hi + 1) \ 2
        If gTKey(s + md - 1) <= fx Then lo = md Else hi = md - 1
    Loop
    i = s + lo - 1
    If Not linear Or lo = n Then
        PexLookup = gTVal(i)
    ElseIf fx = gTKey(i) Then
        PexLookup = gTVal(i)
    Else
        PexLookup = gTVal(i) + (gTVal(i + 1) - gTVal(i)) * _
            ((fx - gTKey(i)) / (gTKey(i + 1) - gTKey(i)))
    End If
End Function

' Stocks with a flow (survey C41): a level the patients share, fed by an
' inflow and drained by an outflow in proportion to it, dx/dt = a - b x,
' exactly (PExEasy's .pex_stock_*()).
Private Function PexStockNum(ByVal v As Variant, ByVal msg As String) As Double
    Dim bad As Boolean
    If IsArray(v) Then
        If PexLength(v) = 1 Then v = v(LBound(v))
    End If
    bad = IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString Or _
        VarType(v) = vbBoolean
    If Not bad Then bad = Not (v > -PEX_INF And v < PEX_INF)
    If bad Then PexStop msg
    PexStockNum = CDbl(v)
End Function

Private Function PexStockStart(ByVal v As Variant, ByVal nm As String) As Double
    PexStockStart = PexStockNum(v, "Resource '" & nm & "': the stock's level at the start " & _
        "must be one finite number.")
End Function

Private Function PexStockPath(ByVal x0 As Double, ByVal a As Double, ByVal b As Double, _
                              ByVal dt As Double) As Double
    Dim e As Double
    If b = 0 Then
        PexStockPath = x0 + a * dt
    Else
        e = a / b
        PexStockPath = e + (x0 - e) * Exp(-b * dt)
    End If
End Function

Private Function PexStockTimeTo(ByVal x As Double, ByVal a As Double, ByVal b As Double, _
                                ByVal level As Double) As Double
    Dim t As Double, e As Double, r As Double
    If x = level Then
        PexStockTimeTo = 0
        Exit Function
    End If
    t = PEX_INF
    If b = 0 Then
        If a <> 0 Then t = (level - x) / a
    Else
        e = a / b
        If x <> e Then
            r = (level - e) / (x - e)
            If r > 0 Then t = -Log(r) / b
        End If
    End If
    If Not (t >= 0 And t < PEX_INF) Then t = PEX_INF
    PexStockTimeTo = t
End Function

Private Function PexStockLevel(ByVal r As Long) As Double
    PexStockLevel = PexStockPath(gKLevel(r), gKIn(r), gKOut(r), gTime - gKAt(r))
End Function

Private Function PexStockAdd(ByVal r As Long, ByVal amount As Variant) As Double
    Dim d As Double
    d = PexStockNum(amount, "stock_add(): the amount must be one finite number.")
    gKLevel(r) = PexStockLevel(r) + d
    gKAt(r) = gTime
    PexStockAdd = gKLevel(r)
End Function

Private Function PexStockFlow(ByVal r As Long, ByVal a As Variant, ByVal b As Variant) As Double
    Dim fa As Double, fb As Double, msg As String
    msg = "stock_flow(): the inflow and the outflow rate must each be one finite number."
    fa = PexStockNum(a, msg)
    fb = PexStockNum(b, msg)
    gKLevel(r) = PexStockLevel(r)
    gKAt(r) = gTime
    gKIn(r) = fa
    gKOut(r) = fb
    PexStockFlow = gKLevel(r)
End Function

Private Function PexStockTime(ByVal r As Long, ByVal level As Variant) As Double
    Dim lv As Double
    lv = PexStockNum(level, "time_to_stock(): the level must be one finite number.")
    PexStockTime = PexStockTimeTo(PexStockLevel(r), gKIn(r), gKOut(r), lv)
End Function

' The patients in each batch of r, its formula's value: one whole number, 1
' or more (survey C31).
Private Function PexBatchSize(ByVal v As Variant, ByVal nm As String) As Long
    Dim bad As Boolean
    If IsArray(v) Then
        If PexLength(v) = 1 Then v = v(LBound(v))
    End If
    bad = IsArray(v) Or IsNull(v) Or IsEmpty(v) Or VarType(v) = vbString
    If Not bad Then bad = v < 1 Or v <> Int(v) Or v > 2147483647#
    If bad Then
        PexStop "Resource '" & nm & "': the patients in each batch must be a whole number of " & _
            "at least 1, not " & PexText(v)
    End If
    PexBatchSize = CLng(v)
End Function

' join: the patient joins the batch r; when it holds its size, each of its
' patients has the event ev now, in the order they joined, and the batch is
' empty again; a patient waiting already is not added again
' (PExEasy's .pex_batch_join()).
Private Sub PexJoin(ByVal r As Long, ByVal ev As Long)
    Dim w As Variant, nw() As Long, i As Long
    w = gBWait(r)
    For i = 1 To gBLen(r)
        If w(i) = gPatient Then Exit Sub
    Next i
    ReDim nw(1 To gBLen(r) + 1)
    For i = 1 To gBLen(r)
        nw(i) = w(i)
    Next i
    nw(gBLen(r) + 1) = gPatient
    gBLen(r) = gBLen(r) + 1
    If gBLen(r) >= gBSize(r) Then
        For i = 1 To gBLen(r)
            PexQPush nw(i), ev, gTime
        Next i
        gBLen(r) = 0
        gBWait(r) = Empty
    Else
        gBWait(r) = nw
    End If
End Sub

' book_session(): the patient's place in the first group session of r at or
' after the current time that has one free; that session's time.
Private Function PexBook(ByVal r As Long) As Double
    Dim j As Long, x As Double, cnt As Variant, nw() As Long, i As Long
    x = (gTime - gSFirst(r)) / gSInt(r) - 1E-09
    j = -Int(-x) + 1
    If j < 1 Then j = 1
    cnt = gSCnt(r)
    Do While j <= gSLen(r)
        If cnt(j) < gSSeats(r) Then Exit Do
        j = j + 1
    Loop
    If j > gSLen(r) Then
        ReDim nw(1 To j)
        For i = 1 To gSLen(r)
            nw(i) = cnt(i)
        Next i
        cnt = nw
        gSLen(r) = j
    End If
    cnt(j) = cnt(j) + 1
    gSCnt(r) = cnt
    PexBook = gSFirst(r) + (j - 1) * gSInt(r)
End Function

' leave_queue(): the patient stops waiting for r: 1 when it was in the queue
' without a unit, else 0.
Private Function PexLeave(ByVal r As Long) As Double
    Dim p As Long
    p = gPatient
    If gRVer(r, p) = 0 Or gRUsing(r, p) > 0 Then Exit Function
    PexRFree r, p, True
    PexLeave = 1
End Function

Private Function PexNFree(ByVal r As Long) As Double
    PexNFree = gRSize(r) - gRUsed(r)
End Function

Private Function PexNUsing(ByVal r As Long) As Double
    PexNUsing = gRUsed(r)
End Function

Private Function PexUtil(ByVal r As Long) As Double
    If gRSize(r) = 0 Then PexUtil = 0 Else PexUtil = gRUsed(r) / gRSize(r)
End Function

Private Function PexQSize(ByVal r As Long) As Double
    PexQSize = gRValid(r)
End Function

Private Function PexHadQueue(ByVal r As Long) As Double
    If gRQueued(r, gPatient) Then PexHadQueue = 1 Else PexHadQueue = 0
End Function

' queue_time(): how long the patient has waited in the queue of r (from its
' first place in it), its last wait once it has a unit, or missing.
Private Function PexQTime(ByVal r As Long) As Variant
    Dim v As Variant
    v = gRSt(r, gPatient)
    If IsArray(v) Then
        PexQTime = gTime - v(1)
    ElseIf Not IsEmpty(gRWait(r, gPatient)) Then
        PexQTime = gRWait(r, gPatient)
    Else
        PexQTime = Null
    End If
End Function

' shared_add(): the strategy's shared value of r plus d, kept and returned.
Private Function PexSharedAdd(ByVal r As Long, ByVal d As Variant) As Variant
    gSV(r) = PexArith("+", gSV(r), d)
    PexSharedAdd = gSV(r)
End Function

' Linked patients --------------------------------------------------------------

' The groups of the strategy's patients (item 252), found once per strategy
' at its first group function or signal, as PExEasy's .pex_group_members()
' finds them: the patients whose item of the groups has the same first value,
' in their order; a patient whose value is missing is in no group. Numbers
' are compared as they are (PExEasy compares them as text of 15 significant
' digits, the same for whole numbers below 10^15), text as it is.
Private Sub PexGroups()
    Dim n As Long, p As Long, v As Variant, i As Long, g As Long, cnt As Long
    n = PEX_N_PATIENTS
    ReDim gGrpKind(1 To n)
    ReDim gGrpNum(1 To n)
    ReDim gGrpStr(1 To n)
    ReDim gGrpOf(1 To n)
    ReDim gGrpIdx(1 To n)
    cnt = 0
    For p = 1 To n
        If p = gPatient Then
            v = PexGroupLive()
        Else
            v = gPt(p, PEX_GROUP_SLOT)
        End If
        If IsArray(v) Then
            If PexLength(v) = 0 Then
                v = Null
            Else
                v = v(LBound(v))
            End If
        End If
        If IsNull(v) Or IsEmpty(v) Then
            gGrpKind(p) = 0
        ElseIf VarType(v) = vbString Then
            gGrpKind(p) = 2
            gGrpStr(p) = v
        Else
            gGrpKind(p) = 1
            gGrpNum(p) = CDbl(v)
        End If
        If gGrpKind(p) > 0 Then
            cnt = cnt + 1
            gGrpIdx(cnt) = p
        End If
    Next p
    ' The patients in the order of their values, then of their numbers (a heap
    ' sort); each run of one value is a group.
    For i = cnt \ 2 To 1 Step -1
        PexGrpDown i, cnt
    Next i
    For i = cnt To 2 Step -1
        p = gGrpIdx(1)
        gGrpIdx(1) = gGrpIdx(i)
        gGrpIdx(i) = p
        PexGrpDown 1, i - 1
    Next i
    ReDim gGrpFirst(1 To cnt + 1)
    ReDim gGrpLen(1 To cnt + 1)
    g = 0
    For i = 1 To cnt
        If i = 1 Then
            g = 1
            gGrpFirst(g) = 1
        ElseIf Not PexGrpSame(gGrpIdx(i - 1), gGrpIdx(i)) Then
            g = g + 1
            gGrpFirst(g) = i
        End If
        gGrpLen(g) = gGrpLen(g) + 1
        gGrpOf(gGrpIdx(i)) = g
    Next i
    gGrpFor = gStrategy
End Sub

' Patient a's value of the item of the groups comes before b's (numbers
' before text), or the same value and a's number is smaller.
Private Function PexGrpBefore(ByVal a As Long, ByVal b As Long) As Boolean
    Dim c As Long
    If gGrpKind(a) <> gGrpKind(b) Then
        PexGrpBefore = gGrpKind(a) < gGrpKind(b)
    ElseIf gGrpKind(a) = 1 Then
        If gGrpNum(a) <> gGrpNum(b) Then
            PexGrpBefore = gGrpNum(a) < gGrpNum(b)
        Else
            PexGrpBefore = a < b
        End If
    Else
        c = StrComp(gGrpStr(a), gGrpStr(b), 0)
        If c <> 0 Then
            PexGrpBefore = c < 0
        Else
            PexGrpBefore = a < b
        End If
    End If
End Function

Private Function PexGrpSame(ByVal a As Long, ByVal b As Long) As Boolean
    If gGrpKind(a) <> gGrpKind(b) Then Exit Function
    If gGrpKind(a) = 1 Then
        PexGrpSame = gGrpNum(a) = gGrpNum(b)
    Else
        PexGrpSame = StrComp(gGrpStr(a), gGrpStr(b), 0) = 0
    End If
End Function

Private Sub PexGrpDown(ByVal i As Long, ByVal n As Long)
    Dim c As Long, t As Long
    Do
        c = 2 * i
        If c > n Then Exit Do
        If c < n Then
            If PexGrpBefore(gGrpIdx(c), gGrpIdx(c + 1)) Then c = c + 1
        End If
        If Not PexGrpBefore(gGrpIdx(i), gGrpIdx(c)) Then Exit Do
        t = gGrpIdx(i)
        gGrpIdx(i) = gGrpIdx(c)
        gGrpIdx(c) = t
        i = c
    Loop
End Sub

' The other patients of the current patient's group still in the simulation
' (not ended) and arrived, in their order (PExEasy's .pex_group_members()),
' into gGrpOthers; their number. After the patient's end its clock is
' infinite, as in PExEasy.
Private Function PexGroupMembers() As Long
    Dim g As Long, i As Long, j As Long, nowT As Double, m As Long
    If Not PEX_SHARED Then
        PexStop "the patients of a group read each other's values only on one clock: set " & _
            "constrained on."
    End If
    If PEX_GROUP_SLOT = 0 Then
        PexStop "the group functions and signals need the item of the groups (Settings, group_item)."
    End If
    If gGrpFor <> gStrategy Then PexGroups
    If gEnd Then
        nowT = PEX_INF
    Else
        nowT = gTime
    End If
    m = 0
    g = gGrpOf(gPatient)
    If g > 0 Then
        If gGrpLen(g) > UBound(gGrpOthers) Then
            ReDim gGrpOthers(1 To gGrpLen(g))
        End If
        For i = gGrpFirst(g) To gGrpFirst(g) + gGrpLen(g) - 1
            j = gGrpIdx(i)
            If j <> gPatient And Not gPEnd(j) Then
                If gPtE(j, 3) <= nowT Then
                    m = m + 1
                    gGrpOthers(m) = j
                End If
            End If
        Next i
    End If
    PexGroupMembers = m
End Function

' group_count(): how many other patients of the group are in the simulation.
Private Function PexGroupCount() As Double
    PexGroupCount = PexGroupMembers()
End Function

' group_sum(), group_mean(), group_min() and group_max() (PExEasy's
' .pex_group_value()) of a value of the other patients of the group still in
' the simulation: place k of the values each keeps, or its time (-1),
' previous time (-2), arrival (-3) or number (-4), or v, the same for every
' patient (0). Of none, a sum is 0 and the others are missing; a missing
' value makes the result missing. Sums keep the error of each addition
' (Neumaier's sum), as near as double precision comes to R's sums in extended
' precision; of one other patient, the sum and the mean are its value.
Private Function PexGroupOf(ByVal fun As String, ByVal k As Long, ByVal nm As String, _
        ByVal v As Variant) As Variant
    Dim m As Long, i As Long, j As Long, x As Variant, vals() As Double, na As Boolean
    Dim s As Double, t As Double
    m = PexGroupMembers()
    If m = 0 Then
        If fun = "sum" Then
            PexGroupOf = 0#
        Else
            PexGroupOf = Null
        End If
        Exit Function
    End If
    ReDim vals(1 To m)
    na = False
    For i = 1 To m
        j = gGrpOthers(i)
        Select Case k
            Case -1: x = gPtE(j, 1)
            Case -2: x = gPtE(j, 2)
            Case -3: x = gPtE(j, 3)
            Case -4: x = CDbl(j)
            Case 0: x = v
            Case Else: x = gPt(j, k)
        End Select
        If IsArray(x) Then
            If PexLength(x) = 1 Then
                x = x(LBound(x))
            Else
                x = Empty
            End If
        End If
        If IsEmpty(x) Or VarType(x) = vbString Then
            PexStop "group_" & fun & "(): " & nm & " must be one number for each patient."
        End If
        If IsNull(x) Then
            na = True
        ElseIf VarType(x) = vbBoolean Then
            vals(i) = -CDbl(x)
        Else
            vals(i) = CDbl(x)
        End If
    Next i
    If na Then
        PexGroupOf = Null
        Exit Function
    End If
    Select Case fun
        Case "sum"
            PexGroupOf = PexGrpSum(vals, m, 0#)
        Case "mean"
            ' R's mean: the sum over the number, then corrected by the mean of
            ' the differences from it.
            s = PexGrpSum(vals, m, 0#) / m
            t = PexGrpSum(vals, m, s)
            PexGroupOf = s + t / m
        Case "min"
            s = vals(1)
            For i = 2 To m
                If vals(i) < s Then s = vals(i)
            Next i
            PexGroupOf = s
        Case Else
            s = vals(1)
            For i = 2 To m
                If vals(i) > s Then s = vals(i)
            Next i
            PexGroupOf = s
    End Select
End Function

' The sum of vals(1 To m) less c each, with the error of each addition kept
' (Neumaier's sum).
Private Function PexGrpSum(vals() As Double, ByVal m As Long, ByVal c As Double) As Double
    Dim i As Long, s As Double, e As Double, x As Double, t As Double
    s = 0#
    e = 0#
    For i = 1 To m
        x = vals(i) - c
        t = s + x
        If Abs(s) >= Abs(x) Then
            e = e + ((s - t) + x)
        Else
            e = e + ((x - t) + s)
        End If
        s = t
    Next i
    PexGrpSum = s + e
End Function

' signal: the event ev for the other patients of the group still in the
' simulation, at the time delay after now, in place of any time they had for
' it (PExEasy's .pex_signal()); after the patient's end, at an infinite time.
Private Sub PexSignal(ByVal ev As Long, ByVal delay As Variant)
    Dim at As Double, m As Long, i As Long, bad As Boolean
    If IsArray(delay) Then
        If PexLength(delay) = 1 Then delay = delay(LBound(delay))
    End If
    bad = IsArray(delay) Or IsNull(delay) Or IsEmpty(delay) Or VarType(delay) = vbString Or _
        VarType(delay) = vbBoolean
    If Not bad Then bad = Not (delay >= 0 And delay < PEX_INF)
    If bad Then PexStop "the delay of a signal must be one number of 0 or more."
    If gEnd Then
        at = PEX_INF
    Else
        at = gTime + delay
    End If
    m = PexGroupMembers()
    For i = 1 To m
        PexQPush gGrpOthers(i), ev, at
    Next i
End Sub
)---"
