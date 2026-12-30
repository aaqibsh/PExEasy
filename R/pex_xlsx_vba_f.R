# The live workbook's macro functions (D384, stage 5b): a VBA project written
# in base R for what Excel's own functions cannot compute, the non-central beta
# distribution. The project is a compound file (MS-CFB) holding the VBA
# streams (MS-OVBA); the module's code is also written on the sheet Macro code.

# The macro functions of the module PExEasy, as formulas call them.
.pex_vba_functions <- c("PEX_DNBETA", "PEX_PNBETA", "PEX_QNBETA")

# The module's code: R's dnbeta(), pnbeta() and qnbeta() written in VBA, so
# that the workbook gives PExEasy's values (checked in LibreOffice).
.pex_vba_code <- c(
  "Option Explicit",
  "",
  "' PExEasy's macro functions (D384): the non-central beta distribution, which",
  "' Excel's own functions lack, computed as R's dnbeta(), pnbeta() and qnbeta()",
  "' compute it, so that the workbook gives PExEasy's values.",
  "",
  "Private Const EPS_D As Double = 2.220446049250313E-16",
  "Private Const MIN_D As Double = 2.2250738585072014E-308",
  "",
  "' log(1 + y), accurate for small y.",
  "Private Function Log1p(ByVal y As Double) As Double",
  "    Dim u As Double",
  "    u = 1 + y",
  "    If u = 1 Then",
  "        Log1p = y",
  "    Else",
  "        Log1p = Log(u) * y / (u - 1)",
  "    End If",
  "End Function",
  "",
  "' exp(y) - 1, accurate for small y.",
  "Private Function Expm1(ByVal y As Double) As Double",
  "    Dim u As Double",
  "    u = Exp(y)",
  "    If u = 1 Then",
  "        Expm1 = y",
  "    ElseIf u - 1 = -1 Then",
  "        Expm1 = -1",
  "    Else",
  "        Expm1 = (u - 1) * y / Log(u)",
  "    End If",
  "End Function",
  "",
  "' The log of the gamma function, x above 0: Lanczos's approximation (g = 7,",
  "' nine coefficients, as published by Godfrey), with the reflection formula",
  "' below 1/2.",
  "Private Function LnGamma(ByVal x As Double) As Double",
  "    Dim z As Double, s As Double, t As Double",
  "    If x < 0.5 Then",
  "        LnGamma = Log(3.14159265358979 / Abs(Sin(3.14159265358979 * x))) - LnGamma(1 - x)",
  "        Exit Function",
  "    End If",
  "    z = x - 1",
  "    s = 0.999999999999810",
  "    s = s + 676.520368121885 / (z + 1)",
  "    s = s - 1259.13921672240 / (z + 2)",
  "    s = s + 771.323428777653 / (z + 3)",
  "    s = s - 176.615029162141 / (z + 4)",
  "    s = s + 12.5073432786869 / (z + 5)",
  "    s = s - 0.138571095265720 / (z + 6)",
  "    s = s + 9.98436957801957E-06 / (z + 7)",
  "    s = s + 1.50563273514931E-07 / (z + 8)",
  "    t = z + 7.5",
  "    LnGamma = 0.918938533204673 + (z + 0.5) * Log(t) - t + Log(s)",
  "End Function",
  "",
  "' The continued fraction of the incomplete beta function,",
  "' 1 / (1 + d1 / (1 + d2 / (1 + ...))), by the modified Lentz method.",
  "Private Function BetaFraction(ByVal a As Double, ByVal b As Double, _",
  "                              ByVal x As Double) As Double",
  "    Const TINY As Double = 1E-300",
  "    Dim j As Long, m As Double, dj As Double, f As Double, c As Double",
  "    Dim d As Double, delta As Double",
  "    f = 1",
  "    c = 1",
  "    d = 0",
  "    For j = 1 To 200000",
  "        m = Int(j / 2)",
  "        If j Mod 2 = 1 Then",
  "            dj = -(a + m) * (a + b + m) * x / ((a + 2 * m) * (a + 2 * m + 1))",
  "        Else",
  "            dj = m * (b - m) * x / ((a + 2 * m - 1) * (a + 2 * m))",
  "        End If",
  "        d = 1 + dj * d",
  "        If Abs(d) < TINY Then d = TINY",
  "        c = 1 + dj / c",
  "        If Abs(c) < TINY Then c = TINY",
  "        d = 1 / d",
  "        delta = c * d",
  "        f = f * delta",
  "        If Abs(delta - 1) <= EPS_D Then Exit For",
  "    Next j",
  "    BetaFraction = 1 / f",
  "End Function",
  "",
  "' The regularised incomplete beta function I_x(a, b), with ox = 1 - x.",
  "Private Function IncBeta(ByVal x As Double, ByVal ox As Double, ByVal a As Double, _",
  "                         ByVal b As Double) As Double",
  "    Dim bt As Double",
  "    If x <= 0 Then",
  "        IncBeta = 0",
  "    ElseIf ox <= 0 Then",
  "        IncBeta = 1",
  "    Else",
  "        bt = Exp(LnGamma(a + b) - LnGamma(a) - LnGamma(b) + a * Log(x) + b * Log(ox))",
  "        If x < (a + 1) / (a + b + 2) Then",
  "            IncBeta = bt * BetaFraction(a, b, x) / a",
  "        Else",
  "            IncBeta = 1 - bt * BetaFraction(b, a, ox) / b",
  "        End If",
  "    End If",
  "End Function",
  "",
  "' R's pnbeta_raw(): the lower tail of the non-central beta at x (ox = 1 - x),",
  "' a Poisson mixture of incomplete beta functions summed from 7 standard",
  "' deviations below the mode of the mixing distribution (AS 226 and R84).",
  "Private Function PnbetaRaw(ByVal x As Double, ByVal ox As Double, ByVal a As Double, _",
  "                           ByVal b As Double, ByVal ncp As Double) As Double",
  "    Const ERRMAX As Double = 0.000000001",
  "    Const ITRMAX As Double = 10000",
  "    Dim a0 As Double, lbeta As Double, c As Double, errbd As Double, x0 As Double",
  "    Dim temp As Double, ans As Double, ax As Double, gx As Double, q As Double",
  "    Dim sumq As Double, j As Double, lox As Double",
  "    If x < 0 Or ox > 1 Or (x = 0 And ox = 1) Then",
  "        PnbetaRaw = 0",
  "        Exit Function",
  "    End If",
  "    If x > 1 Or ox < 0 Or (x = 1 And ox = 0) Then",
  "        PnbetaRaw = 1",
  "        Exit Function",
  "    End If",
  "    c = ncp / 2",
  "    x0 = c - 7 * Sqr(c)",
  "    If x0 < 0 Then x0 = 0",
  "    x0 = Int(x0)",
  "    a0 = a + x0",
  "    lbeta = LnGamma(a0) + LnGamma(b) - LnGamma(a0 + b)",
  "    temp = IncBeta(x, ox, a0, b)",
  "    If x < 0.5 Then lox = Log1p(-x) Else lox = Log(ox)",
  "    gx = Exp(a0 * Log(x) + b * lox - lbeta - Log(a0))",
  "    If a0 > a Then",
  "        q = Exp(-c + x0 * Log(c) - LnGamma(x0 + 1))",
  "    Else",
  "        q = Exp(-c)",
  "    End If",
  "    sumq = 1 - q",
  "    ax = q * temp",
  "    ans = ax",
  "    j = x0",
  "    Do",
  "        j = j + 1",
  "        temp = temp - gx",
  "        gx = gx * x * (a + b + j - 1) / (a + j)",
  "        q = q * c / j",
  "        sumq = sumq - q",
  "        ax = temp * q",
  "        ans = ans + ax",
  "        errbd = (temp - gx) * sumq",
  "    Loop While errbd > ERRMAX And j < ITRMAX + x0",
  "    PnbetaRaw = ans",
  "End Function",
  "",
  "' The non-central beta distribution function, as R's pbeta() with ncp.",
  "Public Function PEX_PNBETA(ByVal q As Double, ByVal a As Double, ByVal b As Double, _",
  "                           ByVal ncp As Double, ByVal lower_tail As Boolean, _",
  "                           ByVal log_p As Boolean) As Variant",
  "    Dim ans As Double",
  "    If ncp < 0 Or a <= 0 Or b <= 0 Then",
  "        PEX_PNBETA = CVErr(2036)",
  "        Exit Function",
  "    End If",
  "    If q <= 0 Then",
  "        ans = 0",
  "    ElseIf q >= 1 Then",
  "        ans = 1",
  "    Else",
  "        ans = PnbetaRaw(q, 1 - q, a, b, ncp)",
  "    End If",
  "    If lower_tail Then",
  "        If log_p Then",
  "            If ans <= 0 Then",
  "                PEX_PNBETA = CVErr(2036)",
  "            Else",
  "                PEX_PNBETA = Log(ans)",
  "            End If",
  "        Else",
  "            PEX_PNBETA = ans",
  "        End If",
  "    Else",
  "        If ans > 1 Then ans = 1",
  "        If log_p Then",
  "            If ans >= 1 Then",
  "                PEX_PNBETA = CVErr(2036)",
  "            Else",
  "                PEX_PNBETA = Log1p(-ans)",
  "            End If",
  "        Else",
  "            PEX_PNBETA = 1 - ans",
  "        End If",
  "    End If",
  "End Function",
  "",
  "' The non-central beta density, as R's dbeta() with ncp: the Poisson mixture",
  "' summed from its largest term outwards.",
  "Public Function PEX_DNBETA(ByVal x As Double, ByVal a As Double, ByVal b As Double, _",
  "                           ByVal ncp As Double, ByVal give_log As Boolean) As Variant",
  "    Const EPSD As Double = 0.000000000000001",
  "    Dim kMax As Double, k As Double, ncp2 As Double, dx2 As Double, d As Double",
  "    Dim dd As Double, s As Double, term As Double, pk As Double, q As Double, lt As Double",
  "    If ncp < 0 Or a <= 0 Or b <= 0 Then",
  "        PEX_DNBETA = CVErr(2036)",
  "        Exit Function",
  "    End If",
  "    If x < 0 Or x > 1 Then",
  "        If give_log Then PEX_DNBETA = CVErr(2036) Else PEX_DNBETA = 0",
  "        Exit Function",
  "    End If",
  "    ncp2 = 0.5 * ncp",
  "    dx2 = ncp2 * x",
  "    d = (dx2 - a - 1) / 2",
  "    dd = d * d + dx2 * (a + b) - a",
  "    If dd <= 0 Then",
  "        kMax = 0",
  "    Else",
  "        dd = -Int(-(d + Sqr(dd)))",
  "        If dd > 0 Then kMax = dd Else kMax = 0",
  "    End If",
  "    ' The log density of beta(a + kMax, b) at x, with its values at 0 and 1.",
  "    If x = 0 Or x = 1 Then",
  "        If x = 0 Then s = a + kMax Else s = b",
  "        If s > 1 Then",
  "            If give_log Then PEX_DNBETA = CVErr(2036) Else PEX_DNBETA = 0",
  "            Exit Function",
  "        ElseIf s < 1 Then",
  "            PEX_DNBETA = CVErr(2036)",
  "            Exit Function",
  "        End If",
  "        If x = 0 Then lt = Log(b) Else lt = Log(a + kMax)",
  "    Else",
  "        lt = (a + kMax - 1) * Log(x) + (b - 1) * Log1p(-x) _",
  "             - (LnGamma(a + kMax) + LnGamma(b) - LnGamma(a + kMax + b))",
  "    End If",
  "    If kMax = 0 Then",
  "        pk = -ncp2",
  "    Else",
  "        pk = kMax * Log(ncp2) - ncp2 - LnGamma(kMax + 1)",
  "    End If",
  "    pk = pk + lt",
  "    If x = 0 Then",
  "        If give_log Then PEX_DNBETA = pk Else PEX_DNBETA = Exp(pk)",
  "        Exit Function",
  "    End If",
  "    s = 1",
  "    term = 1",
  "    k = kMax",
  "    Do While k > 0 And term > s * EPSD",
  "        k = k - 1",
  "        q = (k + 1) * (k + a) / (k + a + b) / dx2",
  "        term = term * q",
  "        s = s + term",
  "    Loop",
  "    term = 1",
  "    k = kMax",
  "    Do",
  "        q = dx2 * (k + a + b) / (k + a) / (k + 1)",
  "        k = k + 1",
  "        term = term * q",
  "        s = s + term",
  "    Loop While term > s * EPSD",
  "    If give_log Then PEX_DNBETA = pk + Log(s) Else PEX_DNBETA = Exp(pk + Log(s))",
  "End Function",
  "",
  "' The non-central beta quantile, as R's qbeta() with ncp: bisection of the",
  "' distribution function to a relative width of 1e-15.",
  "Public Function PEX_QNBETA(ByVal p As Double, ByVal a As Double, ByVal b As Double, _",
  "                           ByVal ncp As Double, ByVal lower_tail As Boolean, _",
  "                           ByVal log_p As Boolean) As Variant",
  "    Const ACCU As Double = 0.000000000000001",
  "    Const EPSQ As Double = 0.00000000000001",
  "    Dim ux As Double, lx As Double, nx As Double, pp As Double",
  "    If ncp < 0 Or a <= 0 Or b <= 0 Then",
  "        PEX_QNBETA = CVErr(2036)",
  "        Exit Function",
  "    End If",
  "    If log_p Then",
  "        If p > 0 Then",
  "            PEX_QNBETA = CVErr(2036)",
  "            Exit Function",
  "        End If",
  "        If p = 0 Then",
  "            If lower_tail Then PEX_QNBETA = 1 Else PEX_QNBETA = 0",
  "            Exit Function",
  "        End If",
  "        If lower_tail Then p = Exp(p) Else p = -Expm1(p)",
  "    Else",
  "        If p < 0 Or p > 1 Then",
  "            PEX_QNBETA = CVErr(2036)",
  "            Exit Function",
  "        End If",
  "        If p = 0 Then",
  "            If lower_tail Then PEX_QNBETA = 0 Else PEX_QNBETA = 1",
  "            Exit Function",
  "        End If",
  "        If p = 1 Then",
  "            If lower_tail Then PEX_QNBETA = 1 Else PEX_QNBETA = 0",
  "            Exit Function",
  "        End If",
  "        If Not lower_tail Then p = 0.5 - p + 0.5",
  "    End If",
  "    If p > 1 - EPS_D Then",
  "        PEX_QNBETA = 1",
  "        Exit Function",
  "    End If",
  "    pp = p * (1 + EPSQ)",
  "    If pp > 1 - EPS_D Then pp = 1 - EPS_D",
  "    ux = 0.5",
  "    Do While ux < 1 - EPS_D",
  "        If PnbetaRaw(ux, 1 - ux, a, b, ncp) >= pp Then Exit Do",
  "        ux = 0.5 * (1 + ux)",
  "    Loop",
  "    pp = p * (1 - EPSQ)",
  "    lx = 0.5",
  "    Do While lx > MIN_D",
  "        If PnbetaRaw(lx, 1 - lx, a, b, ncp) <= pp Then Exit Do",
  "        lx = lx * 0.5",
  "    Loop",
  "    Do",
  "        nx = 0.5 * (lx + ux)",
  "        If PnbetaRaw(nx, 1 - nx, a, b, ncp) > p Then ux = nx Else lx = nx",
  "    Loop While (ux - lx) / nx > ACCU",
  "    PEX_QNBETA = 0.5 * (ux + lx)",
  "End Function"
)

# What the About sheet says of the macro functions.
.pex_vba_note <- paste(
  "The model uses the non-central beta distribution, which Excel's own functions lack:",
  "the live sheets call the macro functions PEX_DNBETA, PEX_PNBETA and PEX_QNBETA of this",
  "workbook's VBA module PExEasy (an .xlsm), which compute it as R does.")

# The About sheet's note on the macros of the modules `modules` (stage 6: the
# simulation's module PExEasySim).
.pex_vba_about <- function(modules) {
  paste(c(
    if ("PExEasy" %in% modules) .pex_vba_note,
    if ("PExEasySim" %in% modules) paste(
      "The simulation runs by the macro PEX_RunSimulation of this workbook's VBA module",
      "PExEasySim (an .xlsm), which replays the random numbers of PExEasy's run (the sheets",
      "Random numbers and Simulation)."),
    if ("PExEasyThreshold" %in% modules) paste(
      "The threshold analysis's macro PEX_RunThreshold (module PExEasyThreshold) finds the",
      "thresholds on Live threshold again, as pex_threshold() finds them."),
    if ("PExEasyAccess" %in% modules) paste(
      "The macro PEX_RunAccess (module PExEasyAccess) computes the travel times along the",
      "roads and the people each area sends within the facilities' capacities again, as",
      "pex_access() does, after a change on Live places."),
    "Excel runs the macros once they are enabled for the file; a file from the internet must",
    "first be unblocked (its Properties, Unblock). Where the modules do not load, paste the",
    "code of the sheet Macro code into a new module each (Alt+F11, Insert, Module) and save",
    "the workbook as an .xlsm."), collapse = " ")
}

# TRUE when a live sheet calls one of the macro functions.
.pex_vba_used <- function(sheets) {
  pattern <- paste0("(^|[^A-Za-z0-9_.])(", paste(.pex_vba_functions, collapse = "|"), ")\\(")
  for (sh in sheets) {
    if (!is.environment(sh)) next
    for (p in sh$parts) if (any(grepl(pattern, p$formula[!is.na(p$formula)]))) return(TRUE)
  }
  FALSE
}

# Little-endian integers of 2 and 4 bytes, element by element (4 bytes from
# doubles, for values up to 2^32 - 1).
.pex_vba_u16 <- function(x) writeBin(as.integer(x), raw(), size = 2L, endian = "little")
.pex_vba_u32 <- function(x) {
  x <- as.numeric(x)
  lo <- x %% 65536
  as.vector(rbind(matrix(.pex_vba_u16(lo), 2L), matrix(.pex_vba_u16((x - lo) / 65536), 2L)))
}

# The UTF-16 bytes of a name in ASCII, as the compound file and the dir
# stream write names.
.pex_vba_utf16 <- function(s) as.vector(rbind(charToRaw(s), as.raw(0L)))

# MS-OVBA's compressed container: full chunks of 4096 bytes uncompressed, the
# last chunk as literal tokens (a flag byte of 0 before every 8 bytes), which
# fits when it has at most 3640 bytes. A module's code is padded with a
# comment line so that it does.
.pex_vba_compress <- function(x) {
  n <- length(x)
  full <- n %/% 4096L
  out <- list(as.raw(1L))
  for (i in seq_len(full)) {
    out[[length(out) + 1L]] <- c(.pex_vba_u16(0x3FFF), x[(i - 1L) * 4096L + seq_len(4096L)])
  }
  r <- n - full * 4096L
  if (r > 0L) {
    if (r > 3640L) stop("A VBA stream's last chunk is too long.", call. = FALSE)
    rest <- x[full * 4096L + seq_len(r)]
    groups <- split(rest, ceiling(seq_len(r) / 8))
    data <- unlist(lapply(groups, \(g) c(as.raw(0L), g)), use.names = FALSE)
    out[[length(out) + 1L]] <- c(.pex_vba_u16(bitwOr(0xB000L, length(data) - 1L)), data)
  }
  unlist(out, use.names = FALSE)
}

# A module's code with CRLF line ends, padded so that its last chunk fits.
.pex_vba_source <- function(lines) {
  txt <- paste0(paste(lines, collapse = "\r\n"), "\r\n")
  r <- nchar(txt, type = "bytes") %% 4096L
  if (r > 3640L) txt <- paste0(txt, "'", strrep(" ", 4096L - r + 97L), "\r\n")
  charToRaw(txt)
}

# MS-OVBA's data encryption of the PROJECT stream's protection values, as
# hexadecimal text, with a fixed seed so that the file is the same each time.
.pex_vba_encrypt <- function(data, project_id, seed) {
  key <- sum(utf8ToInt(project_id)) %% 256L
  plain <- c(rep(seed, bitwAnd(seed, 6L) %/% 2L), as.integer(.pex_vba_u32(length(data))),
             as.integer(data))
  enc <- c(seed, bitwXor(2L, seed), bitwXor(key, seed), integer(length(plain)))
  before <- key
  for (i in seq_along(plain)) {
    enc[3L + i] <- bitwXor(plain[i], (enc[1L + i] + before) %% 256L)
    before <- plain[i]
  }
  paste(sprintf("%02X", enc), collapse = "")
}

# The dir stream (MS-OVBA 2.3.4.2): the project's information, a reference
# to OLE Automation and the modules.
.pex_vba_dir <- function(modules) {
  u16 <- .pex_vba_u16
  u32 <- .pex_vba_u32
  rec <- function(id, payload) c(u16(id), u32(length(payload)), payload)
  libid <- charToRaw(paste0("*\\G{00020430-0000-0000-C000-000000000046}#2.0#0#",
                            "C:\\Windows\\System32\\stdole2.tlb#OLE Automation"))
  info <- c(rec(0x0001, u32(1)), rec(0x0002, u32(0x0409)), rec(0x0014, u32(0x0409)),
            rec(0x0003, u16(1252)), rec(0x0004, charToRaw("VBAProject")),
            rec(0x0005, raw()), u16(0x0040), u32(0), rec(0x0006, raw()), u16(0x003D), u32(0),
            rec(0x0007, u32(0)), rec(0x0008, u32(0)), u16(0x0009), u32(4), u32(1), u16(0),
            rec(0x000C, raw()), u16(0x003C), u32(0))
  refs <- c(rec(0x0016, charToRaw("stdole")), u16(0x003E), u32(12), .pex_vba_utf16("stdole"),
            u16(0x000D), u32(length(libid) + 10L), u32(length(libid)), libid, u32(0), u16(0))
  mods <- c(rec(0x000F, u16(length(modules))), rec(0x0013, u16(0xFFFF)))
  for (m in modules) {
    name <- charToRaw(m$name)
    wide <- .pex_vba_utf16(m$name)
    mods <- c(mods, rec(0x0019, name), rec(0x0047, wide), rec(0x001A, name), u16(0x0032),
              u32(length(wide)), wide, rec(0x001C, raw()), u16(0x0048), u32(0),
              rec(0x0031, u32(0)), rec(0x001E, u32(0)), rec(0x002C, u16(0xFFFF)),
              u16(if (m$document) 0x0022 else 0x0021), u32(0), u16(0x002B), u32(0))
  }
  c(info, refs, mods, u16(0x0010), u32(0))
}

# A compound file (MS-CFB, version 3) of `streams`, a named list of raw
# vectors whose names are paths ("PROJECT", "VBA/dir"): the storages come from
# the paths. Streams under 4096 bytes are in the mini stream.
.pex_vba_cfb <- function(streams) {
  u32 <- .pex_vba_u32
  end <- 0xFFFFFFFE
  free <- 0xFFFFFFFF
  none <- 0xFFFFFFFF
  paths <- names(streams)
  storages <- unique(unlist(lapply(strsplit(paths, "/", fixed = TRUE), function(p) {
    if (length(p) > 1L) vapply(seq_len(length(p) - 1L), \(i) paste(p[1:i], collapse = "/"), "")
  })))
  path <- c("", storages, paths)
  type <- c(5L, rep(1L, length(storages)), rep(2L, length(paths)))
  name <- c("Root Entry", sub(".*/", "", path[-1L]))
  parent <- c(NA, ifelse(grepl("/", path[-1L], fixed = TRUE), sub("/[^/]*$", "", path[-1L]), ""))
  n <- length(path)
  data <- c(rep(list(raw()), 1L + length(storages)), unname(streams))
  size <- lengths(data)
  # Each storage's children as a binary tree in the compound file's order:
  # shorter names first, then by their capitals; all black.
  left <- right <- child <- rep(none, n)
  tree <- function(ids) {
    if (!length(ids)) return(none)
    ids <- ids[order(nchar(name[ids]), toupper(name[ids]))]
    mid <- (length(ids) + 1L) %/% 2L
    left[ids[mid]] <<- tree(ids[seq_len(mid - 1L)])
    right[ids[mid]] <<- tree(ids[-seq_len(mid)])
    ids[mid] - 1L
  }
  for (i in which(type != 2L)) child[i] <- tree(which(!is.na(parent) & parent == path[i]))
  small <- type == 2L & size < 4096L
  start <- rep(end, n)
  mini <- raw()
  minifat <- numeric()
  for (i in which(small & size > 0L)) {
    k <- ceiling(size[i] / 64)
    start[i] <- length(minifat)
    minifat <- c(minifat, length(minifat) + seq_len(k - 1L), end)
    mini <- c(mini, data[[i]], raw(k * 64L - size[i]))
  }
  # The sectors after the FAT: directory, mini FAT, mini stream, large streams.
  sectors <- list()
  chain <- function(bytes) {
    k <- max(1L, ceiling(length(bytes) / 512))
    bytes <- c(bytes, raw(k * 512L - length(bytes)))
    first <- length(sectors)
    for (j in seq_len(k)) sectors[[first + j]] <<- bytes[(j - 1L) * 512L + seq_len(512L)]
    first + seq_len(k) - 1L
  }
  dir_chain <- chain(raw(128L * 4L * ceiling(n / 4)))
  minifat_chain <- if (length(minifat)) {
    chain(u32(c(minifat, rep(free, (-length(minifat)) %% 128L))))
  }
  mini_chain <- if (length(mini)) chain(mini)
  big <- list()
  for (i in which(type == 2L & !small)) big[[as.character(i)]] <- chain(data[[i]])
  nfat <- 1L
  while (nfat * 128L < length(sectors) + nfat) nfat <- nfat + 1L
  fat <- rep(free, nfat * 128L)
  fat[seq_len(nfat)] <- 0xFFFFFFFD
  for (ch in c(list(dir_chain, minifat_chain, mini_chain), big)) {
    if (length(ch)) fat[ch + nfat + 1L] <- c(ch[-1L] + nfat, end)
  }
  if (length(mini)) {
    start[1L] <- mini_chain[1L] + nfat
    size[1L] <- length(mini)
  }
  for (i in names(big)) start[as.integer(i)] <- big[[i]][1L] + nfat
  entry <- function(i) {
    wide <- .pex_vba_utf16(name[i])
    c(wide, raw(64L - length(wide)), .pex_vba_u16(length(wide) + 2L), as.raw(type[i]),
      as.raw(1L), u32(c(left[i], right[i], child[i])), raw(20L), raw(16L),
      u32(c(if (type[i] == 1L) 0 else start[i], if (type[i] == 1L) 0 else size[i], 0)))
  }
  unused <- c(raw(66L), raw(2L), u32(c(none, none, none)), raw(36L), u32(c(0, 0, 0)))
  dir <- c(unlist(lapply(seq_len(n), entry)), rep(unused, 4L * ceiling(n / 4) - n))
  for (j in seq_along(dir_chain)) sectors[[dir_chain[j] + 1L]] <- dir[(j - 1L) * 512L + seq_len(512L)]
  header <- c(as.raw(c(0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1)), raw(16L),
              .pex_vba_u16(c(0x003E, 0x0003, 0xFFFE, 9, 6)), raw(6L),
              u32(c(0, nfat, dir_chain[1L] + nfat, 0, 4096,
                    if (length(minifat)) minifat_chain[1L] + nfat else end,
                    length(minifat_chain), end, 0)),
              u32(c(seq_len(nfat) - 1L, rep(free, 109L - nfat))))
  c(header, u32(fat), unlist(sectors, use.names = FALSE))
}

# The VBA project (vbaProject.bin) of a module named PExEasy with `code`, and
# the workbook's document module ThisWorkbook.
.pex_vba_project <- function(code = list(PExEasy = .pex_vba_code)) {
  id <- "{8D3B5C0E-2F41-4A7B-9C6D-1E2F3A4B5C6D}"
  attr_line <- function(x) paste("Attribute", x)
  modules <- c(
    list(list(name = "ThisWorkbook", document = TRUE, src = .pex_vba_source(attr_line(c(
      'VB_Name = "ThisWorkbook"', 'VB_Base = "0{00020819-0000-0000-C000-000000000046}"',
      "VB_GlobalNameSpace = False", "VB_Creatable = False", "VB_PredeclaredId = True",
      "VB_Exposed = True", "VB_TemplateDerived = False", "VB_Customizable = True"))))),
    lapply(names(code), function(nm) {
      list(name = nm, document = FALSE,
           src = .pex_vba_source(c(paste0('Attribute VB_Name = "', nm, '"'), code[[nm]])))
    }))
  project <- paste0(paste(c(
    paste0('ID="', id, '"'), "Document=ThisWorkbook/&H00000000", paste0("Module=", names(code)),
    'Name="VBAProject"', 'HelpContextID="0"', 'VersionCompatible32="393222000"',
    paste0('CMG="', .pex_vba_encrypt(.pex_vba_u32(0), id, 0x47), '"'),
    paste0('DPB="', .pex_vba_encrypt(as.raw(0L), id, 0x49), '"'),
    paste0('GC="', .pex_vba_encrypt(as.raw(0xFF), id, 0x4B), '"'), "",
    "[Host Extender Info]", "&H00000001={3832D640-CF90-11CF-8E43-00A0C911005A};VBE;&H00000000",
    "", "[Workspace]", "ThisWorkbook=0, 0, 0, 0, C", paste0(names(code), "=0, 0, 0, 0, C")),
    collapse = "\r\n"), "\r\n")
  names_map <- c(unlist(lapply(modules, function(m) {
    c(charToRaw(m$name), as.raw(0L), .pex_vba_utf16(m$name), raw(2L))
  })), raw(2L))
  streams <- list(PROJECT = charToRaw(project), PROJECTwm = names_map,
                  `VBA/_VBA_PROJECT` = as.raw(c(0xCC, 0x61, 0xFF, 0xFF, 0x00, 0x00, 0x00)),
                  `VBA/dir` = .pex_vba_compress(.pex_vba_dir(modules)))
  for (m in modules) streams[[paste0("VBA/", m$name)]] <- .pex_vba_compress(m$src)
  .pex_vba_cfb(streams)
}
