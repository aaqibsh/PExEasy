# UK spelling (D382) -----------------------------------------------------------
#
# PExEasy writes UK English with -ise and -yse (organise, analyse, modelling,
# colour, centre, licence as a noun). This script finds US spellings in what
# people read: prose in Markdown, comments, roxygen text, messages and labels
# in strings. It leaves code alone: code spans and blocks, identifiers, URLs,
# CSS and HTML, names of functions, arguments and columns, proper names (World
# Health Organization) and lines that cite published works (titles keep their
# spelling). A line that must keep a US spelling carries "uk-spelling: skip".
#
#   Rscript tools/dev/uk_spelling.R check [files]   # list US spellings
#   Rscript tools/dev/uk_spelling.R fix [files]     # change them to UK spelling
#
# With no files, it reads every text file git tracks. tools/dev/checks.R uses
# uk_find() on the lines a branch adds.

# Words ---------------------------------------------------------------------------

.uk_explicit <- local({
  pairs <- c(
    # -yse
    analyze = "analyse", analyzes = "analyses", analyzed = "analysed", analyzing = "analysing",
    analyzer = "analyser", analyzers = "analysers", reanalyze = "reanalyse",
    reanalyzed = "reanalysed", paralyze = "paralyse", paralyzed = "paralysed",
    catalyze = "catalyse", catalyzed = "catalysed", dialyze = "dialyse", hydrolyze = "hydrolyse",
    # -our
    color = "colour", colors = "colours", colored = "coloured", coloring = "colouring",
    colorful = "colourful", colorless = "colourless", colorblind = "colourblind",
    discolored = "discoloured", recolor = "recolour", recolored = "recoloured",
    multicolored = "multicoloured", behavior = "behaviour", behaviors = "behaviours",
    behavioral = "behavioural", behaviorally = "behaviourally", favor = "favour",
    favors = "favours", favored = "favoured", favoring = "favouring", favorable = "favourable",
    favorably = "favourably", unfavorable = "unfavourable", favorite = "favourite",
    favorites = "favourites", honor = "honour", honors = "honours", honored = "honoured",
    honorable = "honourable", humor = "humour", labor = "labour", labors = "labours",
    labored = "laboured", laborer = "labourer", laborers = "labourers", neighbor = "neighbour",
    neighbors = "neighbours", neighboring = "neighbouring", neighborhood = "neighbourhood",
    neighborhoods = "neighbourhoods", rumor = "rumour", flavor = "flavour", flavors = "flavours",
    harbor = "harbour", vapor = "vapour", tumor = "tumour", tumors = "tumours", odor = "odour",
    endeavor = "endeavour", endeavors = "endeavours", armor = "armour", vigor = "vigour",
    rigor = "rigour", splendor = "splendour", candor = "candour", demeanor = "demeanour",
    savior = "saviour", fervor = "fervour", ardor = "ardour", valor = "valour",
    # -re
    center = "centre", centers = "centres", centered = "centred", centering = "centring",
    centerline = "centreline", epicenter = "epicentre", fiber = "fibre", fibers = "fibres",
    theater = "theatre", theaters = "theatres", liter = "litre", liters = "litres",
    milliliter = "millilitre", milliliters = "millilitres", kilometer = "kilometre",
    kilometers = "kilometres", centimeter = "centimetre", centimeters = "centimetres",
    millimeter = "millimetre", millimeters = "millimetres", somber = "sombre",
    specter = "spectre", luster = "lustre", meager = "meagre", maneuver = "manoeuvre",
    maneuvers = "manoeuvres", maneuvered = "manoeuvred", maneuvering = "manoeuvring",
    # -ence
    defense = "defence", defenses = "defences", offense = "offence", offenses = "offences",
    pretense = "pretence",
    # the noun; the verb (licensed, licensing) is spelled so in UK English too
    license = "licence", licenses = "licences",
    # -ogue
    catalog = "catalogue", catalogs = "catalogues", cataloged = "catalogued",
    cataloging = "cataloguing", dialog = "dialogue", dialogs = "dialogues",
    analog = "analogue", analogs = "analogues", prolog = "prologue", epilog = "epilogue",
    # double l
    modeling = "modelling", modeled = "modelled", modeler = "modeller", modelers = "modellers",
    remodeled = "remodelled", labeled = "labelled", labeling = "labelling",
    mislabeled = "mislabelled", relabeled = "relabelled", unlabeled = "unlabelled",
    traveled = "travelled", traveling = "travelling", traveler = "traveller",
    travelers = "travellers", canceled = "cancelled", canceling = "cancelling",
    signaled = "signalled", signaling = "signalling", leveled = "levelled",
    leveling = "levelling", totaled = "totalled", totaling = "totalling",
    tunneled = "tunnelled", tunneling = "tunnelling", channeled = "channelled",
    channeling = "channelling", funneled = "funnelled", fueled = "fuelled",
    fueling = "fuelling", dialed = "dialled", dialing = "dialling", equaled = "equalled",
    equaling = "equalling", rivaled = "rivalled", marveled = "marvelled",
    marvelous = "marvellous", jeweler = "jeweller", jewelry = "jewellery",
    counselor = "counsellor", counselors = "counsellors", counseling = "counselling",
    spiraled = "spiralled", spiraling = "spiralling", paneled = "panelled",
    unraveled = "unravelled", enrollment = "enrolment", enrollments = "enrolments",
    enroll = "enrol", enrolls = "enrols", fulfill = "fulfil", fulfills = "fulfils",
    fulfillment = "fulfilment", skillful = "skilful", skillfully = "skilfully",
    willful = "wilful", installment = "instalment", installments = "instalments",
    distill = "distil", instill = "instil",
    # others
    gray = "grey", grays = "greys", grayed = "greyed", graying = "greying",
    grayish = "greyish", grayscale = "greyscale", aging = "ageing", toward = "towards",
    afterward = "afterwards", judgment = "judgement", judgments = "judgements",
    acknowledgment = "acknowledgement", acknowledgments = "acknowledgements",
    skeptic = "sceptic", skeptics = "sceptics", skeptical = "sceptical",
    skepticism = "scepticism", percent = "per cent",
    # medical
    anemia = "anaemia", anemic = "anaemic", anesthesia = "anaesthesia",
    anesthetic = "anaesthetic", cesarean = "caesarean", diarrhea = "diarrhoea",
    dyspnea = "dyspnoea", edema = "oedema", esophagus = "oesophagus",
    esophageal = "oesophageal", estrogen = "oestrogen", gynecology = "gynaecology",
    hematology = "haematology", hemoglobin = "haemoglobin", hemorrhage = "haemorrhage",
    hemorrhagic = "haemorrhagic", hemophilia = "haemophilia", hemodialysis = "haemodialysis",
    hemolytic = "haemolytic", ischemia = "ischaemia", ischemic = "ischaemic",
    leukemia = "leukaemia", orthopedic = "orthopaedic", pediatric = "paediatric",
    pediatrics = "paediatrics", pediatrician = "paediatrician", septicemia = "septicaemia",
    hypoglycemia = "hypoglycaemia", hyperglycemia = "hyperglycaemia", glycemic = "glycaemic",
    celiac = "coeliac", apnea = "apnoea")
  pairs
})

# Words that end like -ize but are spelled so in UK English too.
.uk_ize_keep <- c("size", "sizes", "sized", "sizing", "resize", "resizes", "resized",
                  "resizing", "oversize", "oversized", "downsize", "downsized", "upsize",
                  "outsize", "outsized", "undersize", "undersized", "sizable", "sizeable",
                  "seize", "seizes", "seized", "seizing", "capsize", "capsized", "prize",
                  "prizes", "prized", "maize", "baize", "assize", "belize")

# Names and phrases that keep their spelling wherever they appear.
.uk_keep_phrases <- c(
  "World Health Organization", "Pan American Health Organization",
  "International Organization for Standardization", "Centers for Disease Control",
  "Centers for Medicare", "Medical Center", "Cancer Center", "Center for",
  "Modeling Good Research Practices", "Modeling Network", "Modeling Task Force",
  "General Public License", "MIT License", "Creative Commons", "version 2 of the License",
  "version 3 of the License", "Behavioral Risk Factor",
  "Labor Statistics", "Department of Labor", "Food and Drug Administration",
  "Prescription Drug Program", "Program for Appropriate Technology",
  "Color Universal Design", "selectize", "Selectize", "Vectorize", "colorRampPalette",
  "ISPOR-SMDM Modeling", "Simulation finalized", "vectorized must be", "likely vectorized",
  "Process Analyzer", "Input Analyzer", "Output Analyzer", "Decision Optimizer",
  "Crystal Ball with Optimization", "Decision-Analytic Modeling Package",
  "Health Economic Simulation Modeling", "Download Center",
  "Calculating standardized survival measures",
  "uk-spelling: skip")

# A US word's UK spelling, or NA. `w` is one word as written.
uk_word <- function(w) {
  lw <- tolower(w)
  uk <- unname(.uk_explicit[lw])
  if (is.na(uk) && !lw %in% .uk_ize_keep &&
      grepl("^[a-z]*[a-z]iz(e|es|ed|ing|er|ers|ation|ations|ational|able|ability)$", lw)) {
    uk <- sub("iz(e|es|ed|ing|er|ers|ation|ations|ational|able|ability)$", "is\\1", lw)
  }
  if (is.na(uk)) return(NA_character_)
  if (w == lw) uk
  else if (w == paste0(toupper(substr(lw, 1, 1)), substring(lw, 2))) {
    paste0(toupper(substr(uk, 1, 1)), substring(uk, 2))
  } else NA_character_  # ALL CAPS and camelCase are code or acronyms
}

# Prose ---------------------------------------------------------------------------

# Spans of a line that are code or addresses: inline code, URLs, e-mail,
# Markdown link targets, HTML tags and entities, maths, Rd and roxygen markup.
.uk_mask_patterns <- c(
  "`[^`]*`", "https?://[^[:space:])>\"']+", "www\\.[^[:space:])>\"']+",
  "[[:alnum:]._%+-]+@[[:alnum:].-]+", "\\]\\([^)]*\\)", "<[^<>]*>", "&[a-z]+;",
  "\\$\\$[^$]*\\$\\$", "\\$[^$ ][^$]*\\$", "\\\\(code|link|pkg|env|file|var|eqn|deqn|href|url|linkS4class|dQuote|sQuote|option|samp|kbd|command|method|S3method|S4method)\\{[^}]*\\}",
  "\\[[^]]*\\]\\[[^]]*\\]", "\\[[A-Za-z0-9_.:]+\\(\\)\\]", "\\{[#.][^}]*\\}", "\\{\\{[^}]*\\}\\}",
  "'[A-Za-z_.][A-Za-z0-9_.]*'", "\\\\\"[A-Za-z_.][A-Za-z0-9_.]*\\\\\"",
  "(-webkit-|-moz-)?\\b(background|border|outline|text-decoration|caret|accent|column-rule|flood|lighting|stop|font|fill|stroke)-color\\b",
  "\\bcolor-(scheme|interpolation|adjust|mix|contrast)\\b", "\\b(print|forced)-color-adjust\\b",
  "\\b(text|vertical)-align\\b", "\\b(align|justify|place)-(items|content|self)\\b")

# The words of `x` to change, outside masked spans: a data frame of start,
# length, word and UK spelling (character positions).
.uk_scan <- function(x) {
  none <- data.frame(start = integer(), len = integer(), word = character(), uk = character())
  if (!nzchar(x) || !grepl("[A-Za-z]", x)) return(none)
  if (grepl("uk-spelling: skip", x, fixed = TRUE)) return(none)
  masked <- x
  blank <- function(s, m) {
    if (m[1] == -1) return(s)
    for (i in seq_along(m)) {
      substr(s, m[i], m[i] + attr(m, "match.length")[i] - 1) <-
        strrep(" ", attr(m, "match.length")[i])
    }
    s
  }
  for (p in .uk_mask_patterns) masked <- blank(masked, gregexpr(p, masked, perl = TRUE)[[1]])
  for (p in .uk_keep_phrases) masked <- blank(masked, gregexpr(p, masked, fixed = TRUE)[[1]])
  m <- gregexpr("[A-Za-z]+", masked)[[1]]
  if (m[1] == -1) return(none)
  len <- attr(m, "match.length")
  words <- substring(masked, m, m + len - 1)
  uk <- vapply(words, uk_word, "", USE.NAMES = FALSE)
  keep <- !is.na(uk)
  if (!any(keep)) return(none)
  # Code-like neighbours: identifiers (_ . $ @ :: digits), calls f(), arguments
  # f = , paths, anchors, CSS properties (color:) and hyphenated code (bg-color).
  before <- substring(x, m - 1, m - 1)
  after <- substring(x, m + len, m + len)
  after2 <- substring(x, m + len, m + len + 1)
  prev2 <- substring(x, m - 2, m - 1)
  cssy <- tolower(words) %in% c("color", "colors", "center", "centered", "gray", "grey")
  code <- before %in% c("_", ".", "$", "@", ":", "/", "\\", "#", "=") |
    grepl("[0-9]", before) | after %in% c("_", "(", "/", "=", "[", "{") |
    grepl("^\\.[A-Za-z]", after2) | grepl("^ =[^=]", substring(x, m + len, m + len + 2)) |
    grepl("^:[^ ]", after2) |
    (cssy & (grepl("^: *[#0-9a-z]", substring(x, m + len, m + len + 2)) | prev2 == ": "))
  # Hyphenated names with the prefixes of CSS classes and ids (pex-digitizer).
  tok <- vapply(seq_along(m), function(i) {
    a <- m[i]
    b <- m[i] + len[i] - 1
    while (a > 1 && grepl("[A-Za-z0-9_-]", substr(x, a - 1, a - 1))) a <- a - 1
    while (b < nchar(x) && grepl("[A-Za-z0-9_-]", substr(x, b + 1, b + 1))) b <- b + 1
    substr(x, a, b)
  }, "")
  code <- code | grepl("^(pex|modal|data|bs|btn|nav|form|shiny|card|navbar|dropdown|tab)-", tok)
  keep <- keep & !code
  data.frame(start = m[keep], len = len[keep], word = words[keep], uk = uk[keep])
}

.uk_apply <- function(x, hits) {
  for (i in rev(seq_len(nrow(hits)))) {
    x <- paste0(substr(x, 1, hits$start[i] - 1), hits$uk[i],
                substring(x, hits$start[i] + hits$len[i]))
  }
  x
}

# A citation line keeps its spelling (titles of published works).
.uk_is_citation <- function(line) {
  grepl(paste0("\\bdoi\\b|\\bISBN\\b|\\bPMID\\b|\\b(19|20)[0-9]{2}[a-z]?\\s*;\\s*[0-9]+|",
               "\\b[0-9]+\\s*\\([0-9]+\\)\\s*[:,]\\s*[0-9]+|\\bet al\\.\\s+[A-Z]|",
               "Med Decis Making|Value (in )?Health\\b|Pharmaco[Ee]conomics\\b|Health Econ\\b|",
               "Stat Med\\b|J R Stat Soc|\\bJournal\\b|",
               "\\b[A-Z][A-Za-z'-]+ [A-Z]{1,3}, [A-Z][A-Za-z'-]+ [A-Z]{1,3}\\b"),
        line, perl = TRUE)
}

# Files ---------------------------------------------------------------------------

# Each function returns a data frame of line, word and uk for the changes in
# a file, and with fix = TRUE writes them.

.uk_skipped <- new.env()
.uk_note_skip <- function(text) {
  h <- .uk_scan(text)
  if (nrow(h)) .uk_skipped$lines <- c(.uk_skipped$lines, paste(h$word, collapse = ", "))
}

.uk_prose_lines <- function(lines, fix, code_line = function(i) FALSE) {
  out <- list()
  for (i in seq_along(lines)) {
    if (code_line(i)) next
    if (.uk_is_citation(lines[i])) {
      .uk_note_skip(lines[i])
      next
    }
    h <- .uk_scan(lines[i])
    if (nrow(h)) {
      out[[length(out) + 1]] <- data.frame(line = i, word = h$word, uk = h$uk)
      if (fix) lines[i] <- .uk_apply(lines[i], h)
    }
  }
  list(lines = lines, hits = do.call(rbind, c(out, list(data.frame(line = integer(),
    word = character(), uk = character())))))
}

# Markdown and R Markdown: prose outside fenced code; inside R chunks, comments.
.uk_md <- function(lines, fix, only = NULL) {
  fence <- grepl("^\\s*(```|~~~)", lines)
  inside <- (cumsum(fence) %% 2 == 1) | fence
  front <- if (length(lines) && lines[1] == "---") {
    end <- which(lines == "---")
    if (length(end) > 1) seq_len(end[2]) else integer()
  } else integer()
  yaml_key <- function(i) i %in% front &&
    !grepl("^\\s*(title|subtitle|description|pagetitle)\\s*:", lines[i])
  # Blocks of CSS or script, and References sections (published titles).
  skip <- logical(length(lines))
  open <- ""
  level <- 0L
  for (i in seq_along(lines)) {
    l <- lines[i]
    if (!nzchar(open) && grepl("^\\s*<(style|script)\\b", l, ignore.case = TRUE) &&
        !grepl("</(style|script)>", l, ignore.case = TRUE)) {
      open <- "tag"
    } else if (open == "tag" && grepl("</(style|script)>", l, ignore.case = TRUE)) {
      skip[i] <- TRUE
      open <- ""
      next
    }
    heading <- regmatches(l, regexpr("^#+(?=\\s)", l, perl = TRUE))
    if (open == "refs" && length(heading) && nchar(heading) <= level) open <- ""
    if (!nzchar(open) && length(heading) &&
        grepl("^#+\\s+(References|Bibliography|Sources|Further reading)\\b", l)) {
      open <- "refs"
      level <- nchar(heading)
      next
    }
    skip[i] <- nzchar(open)
  }
  res <- .uk_prose_lines(lines, fix, function(i) {
    (!is.null(only) && !i %in% only) || inside[i] || yaml_key(i) || skip[i]
  })
  lines <- res$lines
  hits <- res$hits
  chunk <- which(inside & !fence)
  if (!is.null(only)) chunk <- intersect(chunk, only)
  if (length(chunk)) {
    r <- .uk_r_comment_lines(lines, chunk, fix)
    lines <- r$lines
    hits <- rbind(hits, r$hits)
  }
  list(lines = lines, hits = hits)
}

# The comment part of lines of R code (after a # outside strings).
.uk_r_comment_lines <- function(lines, idx, fix) {
  out <- list()
  for (i in idx) {
    pos <- .uk_comment_start(lines[i])
    if (is.na(pos)) next
    comment <- substring(lines[i], pos)
    if (.uk_is_citation(comment)) next
    h <- .uk_scan(comment)
    if (nrow(h)) {
      out[[length(out) + 1]] <- data.frame(line = i, word = h$word, uk = h$uk)
      if (fix) lines[i] <- paste0(substr(lines[i], 1, pos - 1), .uk_apply(comment, h))
    }
  }
  list(lines = lines, hits = do.call(rbind, c(out, list(data.frame(line = integer(),
    word = character(), uk = character())))))
}

.uk_comment_start <- function(line) {
  q <- ""
  ch <- strsplit(line, "")[[1]]
  i <- 1L
  while (i <= length(ch)) {
    c <- ch[i]
    if (nzchar(q)) {
      if (c == "\\") i <- i + 1L else if (c == q) q <- ""
    } else if (c %in% c("\"", "'", "`")) {
      q <- c
    } else if (c == "#") {
      return(i)
    }
    i <- i + 1L
  }
  NA_integer_
}

# Roxygen: text after the tag, but not the names that tags take or examples.
.uk_roxygen_line <- function(text, state) {
  body <- sub("^#'\\s?", "", text)
  tag <- regmatches(body, regexpr("^@[A-Za-z]+", body))
  if (length(tag)) {
    state$examples <- tag %in% c("@examples", "@examplesIf", "@usage")
    state$refs <- tag %in% c("@references", "@source")
    if (tag %in% c("@importFrom", "@import", "@export", "@exportS3Method", "@rdname",
                   "@aliases", "@name", "@method", "@keywords", "@useDynLib", "@inheritParams",
                   "@inherit", "@inheritDotParams", "@inheritSection", "@templateVar",
                   "@template", "@docType", "@encoding", "@md", "@noRd", "@include",
                   "@evalRd", "@eval", "@concept", "@order", "@examples", "@examplesIf",
                   "@usage", "@field", "@slot")) {
      return(list(text = NA_character_, state = state))
    }
    if (tag == "@param") {
      # Keep the parameter names: "@param a,b Text".
      head <- regmatches(body, regexpr("^@param\\s+\\S+\\s*", body))
      return(list(text = substring(body, nchar(head) + 1), offset = nchar(head),
                  state = state))
    }
  }
  if (isTRUE(state$refs)) return(list(text = NA_character_, state = state))
  if (isTRUE(state$examples)) {
    pos <- .uk_comment_start(body)
    if (is.na(pos)) return(list(text = NA_character_, state = state))
    return(list(text = substring(body, pos), offset = pos - 1, state = state))
  }
  list(text = body, offset = 0, state = state)
}

# R: comments (roxygen text included) and strings that read as prose. `only`
# limits the work to those lines.
.uk_r <- function(lines, fix, file = "", only = NULL, strings = TRUE) {
  pd <- tryCatch(utils::getParseData(parse(text = lines, keep.source = TRUE), includeText = TRUE),
                 error = function(e) NULL)
  if (is.null(pd)) return(list(lines = lines, hits = .uk_empty()))
  pd <- pd[order(pd$line1, pd$col1), ]
  row_of <- function(id) match(id, pd$id)
  kids_of <- split(seq_len(nrow(pd)), pd$parent)
  ctx <- list(pd = pd, row_of = row_of, kids_of = kids_of)
  tk_rows <- which(pd$terminal & pd$token %in% c("COMMENT", if (strings) "STR_CONST"))
  # Roxygen state runs forward, so work out each comment line's text first.
  rox_rows <- tk_rows[pd$token[tk_rows] == "COMMENT" & startsWith(pd$text[tk_rows], "#'")]
  rox_part <- vector("list", length(lines))
  state <- list(examples = FALSE, refs = FALSE)
  for (r in rox_rows) {
    res <- .uk_roxygen_line(pd$text[r], state)
    state <- res$state
    rox_part[[pd$line1[r]]] <- res
  }
  if (!is.null(only)) tk_rows <- tk_rows[pd$line1[tk_rows] %in% only]
  out <- list()
  for (r in rev(tk_rows)) {
    text <- pd$text[r]
    l1 <- pd$line1[r]
    if (pd$line2[r] != l1) next  # strings across lines: rare, checked by hand
    line <- lines[l1]
    # Where the token starts in the line (columns can count bytes).
    start <- pd$col1[r]
    if (substr(line, start, start + nchar(text) - 1) != text) {
      f <- regexpr(text, line, fixed = TRUE)
      if (f == -1) next
      start <- as.integer(f)
    }
    if (pd$token[r] == "COMMENT") {
      if (startsWith(text, "#'")) {
        rp <- rox_part[[l1]]
        if (is.null(rp) || is.na(rp$text)) next
        lead <- nchar(text) - nchar(sub("^#'\\s?", "", text))
        part <- rp$text
        off <- start - 1 + lead + rp$offset
      } else {
        part <- text
        off <- start - 1
      }
      if (.uk_is_citation(part)) {
        .uk_note_skip(part)
        next
      }
    } else {
      part <- text
      if (!.uk_prose_string(part, ctx, r)) next
      if (.uk_is_citation(part)) {
        .uk_note_skip(part)
        next
      }
      off <- start - 1
    }
    h <- .uk_scan(part)
    if (!nrow(h)) next
    out[[length(out) + 1]] <- data.frame(line = l1, word = h$word, uk = h$uk)
    if (fix) {
      h$start <- h$start + off
      lines[l1] <- .uk_apply(line, h)
    }
  }
  list(lines = lines, hits = do.call(rbind, c(out, list(.uk_empty()))))
}

.uk_empty <- function() data.frame(line = integer(), word = character(), uk = character())

# A string reads as prose: a label or a sentence, not code. Arguments that
# take code (class, style, colours, patterns, ids) and strings that look like
# CSS, HTML, regular expressions, paths or identifiers are left alone.
.uk_code_args <- c("class", "id", "style", "href", "src", "type", "inputId", "outputId", "col",
                   "border", "fill", "stroke", "color", "colour", "bg", "fg", "family", "font",
                   "align", "valign", "sep", "collapse", "format", "units", "tz", "encoding",
                   "method", "role", "for", "rel", "target", "lang", "fileext", "split",
                   "what", "classes", "key", "field", "names")
.uk_prose_string <- function(s, ctx, r) {
  inner <- substr(s, 2, nchar(s) - 1)
  if (!grepl("[A-Za-z]", inner)) return(FALSE)
  pd <- ctx$pd
  er <- ctx$row_of(pd$parent[r])            # the string's expression
  cid <- pd$parent[er]                       # what holds it: a call, perhaps
  kids <- ctx$kids_of[[as.character(cid)]]
  pos <- match(er, kids)
  argname <- if (!is.na(pos) && pos > 2 && pd$token[kids[pos - 1]] == "EQ_SUB") {
    pd$text[kids[pos - 2]]
  } else ""
  if (argname %in% .uk_code_args) return(FALSE)
  if (grepl("^[a-z0-9_.:-]+$", inner)) return(FALSE)          # identifiers, CSS classes
  if (grepl("[a-z-]+\\s*:\\s*[^;]+;|^#[0-9a-fA-F]{3,8}$|^<|class=|style=|=\\\"", inner))
    return(FALSE)                                              # CSS and HTML
  if (grepl("^\\^|\\$$|\\\\\\\\[sdwb]|\\[\\[:|\\(\\?", inner)) return(FALSE)  # patterns
  if (.uk_selector(inner)) return(FALSE)                      # CSS selectors
  # Single words count only as capitalised labels ("Hospitalization").
  grepl(" ", inner) || grepl("^[A-Z][a-z]+([ -][A-Za-z]+)*$", inner)
}

# A CSS selector, such as ".pex-digitizer [data-pex-dg]" or "#pex-welcome.show".
.uk_selector <- function(inner) {
  grepl("^[.#\\[]|\\[data-|(^| )[.#][A-Za-z][A-Za-z0-9_-]*", inner) && !grepl("[.!?]$", inner)
}

# JavaScript: comments and strings that read as prose.
.uk_js <- function(lines, fix) {
  out <- list()
  in_block <- FALSE
  for (i in seq_along(lines)) {
    line <- lines[i]
    segs <- .uk_js_segments(line, in_block)
    in_block <- segs$in_block
    hits <- list()
    for (s in rev(seq_len(nrow(segs$seg)))) {
      sg <- segs$seg[s, ]
      text <- substr(line, sg$start, sg$end)
      if (sg$kind == "string") {
        inner <- substr(text, 2, nchar(text) - 1)
        if (!grepl(" ", inner) && !grepl("^[A-Z][a-z]+$", inner)) next
        if (grepl("[a-z-]+\\s*:\\s*[^;]+;|^<|class=|style=", inner)) next
        if (.uk_selector(inner)) next
      }
      if (.uk_is_citation(text)) next
      h <- .uk_scan(text)
      if (!nrow(h)) next
      out[[length(out) + 1]] <- data.frame(line = i, word = h$word, uk = h$uk)
      if (fix) {
        h$start <- h$start + sg$start - 1
        line <- .uk_apply(line, h)
      }
    }
    lines[i] <- line
  }
  list(lines = lines, hits = do.call(rbind, c(out, list(.uk_empty()))))
}

.uk_js_segments <- function(line, in_block) {
  ch <- strsplit(line, "")[[1]]
  seg <- data.frame(start = integer(), end = integer(), kind = character())
  i <- 1L
  n <- length(ch)
  if (in_block) {
    end <- regexpr("*/", line, fixed = TRUE)
    if (end == -1) return(list(seg = data.frame(start = 1L, end = n, kind = "comment"),
                               in_block = TRUE))
    seg <- rbind(seg, data.frame(start = 1L, end = as.integer(end) + 1L, kind = "comment"))
    i <- as.integer(end) + 2L
    in_block <- FALSE
  }
  while (i <= n) {
    c <- ch[i]
    if (c == "/" && i < n && ch[i + 1] == "/") {
      seg <- rbind(seg, data.frame(start = i, end = n, kind = "comment"))
      break
    }
    if (c == "/" && i < n && ch[i + 1] == "*") {
      rest <- substring(line, i + 2)
      end <- regexpr("*/", rest, fixed = TRUE)
      if (end == -1) {
        seg <- rbind(seg, data.frame(start = i, end = n, kind = "comment"))
        in_block <- TRUE
        break
      }
      e <- i + 1L + as.integer(end) + 1L
      seg <- rbind(seg, data.frame(start = i, end = e, kind = "comment"))
      i <- e + 1L
      next
    }
    if (c %in% c("\"", "'", "`")) {
      j <- i + 1L
      while (j <= n && ch[j] != c) j <- j + if (ch[j] == "\\") 2L else 1L
      seg <- rbind(seg, data.frame(start = i, end = min(j, n), kind = "string"))
      i <- j + 1L
      next
    }
    i <- i + 1L
  }
  list(seg = seg, in_block = in_block)
}

# C++ and CSS: comments; C++ strings that read as prose (messages).
.uk_c <- function(lines, fix, strings = TRUE) {
  if (strings) return(.uk_js(lines, fix))
  res <- .uk_js(lines, FALSE)
  out <- .uk_empty()
  in_block <- FALSE
  for (i in seq_along(lines)) {
    segs <- .uk_js_segments(lines[i], in_block)
    in_block <- segs$in_block
    for (s in rev(seq_len(nrow(segs$seg)))) {
      sg <- segs$seg[s, ]
      if (sg$kind != "comment") next
      text <- substr(lines[i], sg$start, sg$end)
      h <- .uk_scan(text)
      if (!nrow(h)) next
      out <- rbind(out, data.frame(line = i, word = h$word, uk = h$uk))
      if (fix) {
        h$start <- h$start + sg$start - 1
        lines[i] <- .uk_apply(lines[i], h)
      }
    }
  }
  list(lines = lines, hits = out)
}

# YAML: comments, and the values of keys that hold text, block scalars
# (| and >) of those keys included.
.uk_yaml <- function(lines, fix) {
  text_key <- paste0("^(\\s*-?\\s*)(title|desc|description|text|label|placeholder|value|name|",
                     "about|summary|subtitle|aria-label)(\\s*:\\s*)(.*)$")
  out <- list()
  block <- NA_integer_  # indentation of the key whose block scalar we are in
  for (i in seq_along(lines)) {
    line <- lines[i]
    indent <- nchar(sub("^(\\s*).*", "\\1", line))
    if (!is.na(block) && nzchar(trimws(line)) && indent <= block) block <- NA_integer_
    parts <- list()
    if (!is.na(block)) {
      if (nzchar(trimws(line))) parts[[1]] <- c(1L, nchar(line))
    } else {
      pos <- .uk_comment_start(line)
      if (!is.na(pos)) parts[[1]] <- c(pos, nchar(line))
      if (grepl(text_key, line)) {
        value <- sub(text_key, "\\4", line)
        if (grepl("^[|>][-+]?\\s*$", value)) {
          block <- nchar(sub("^(\\s*).*", "\\1", line))
        } else {
          vstart <- nchar(sub(text_key, "\\1\\2\\3", line)) + 1L
          vend <- if (is.na(pos)) nchar(line) else pos - 1L
          if (vend >= vstart) parts[[length(parts) + 1]] <- c(vstart, vend)
        }
      }
    }
    for (p in rev(parts)) {
      text <- substr(line, p[1], p[2])
      h <- .uk_scan(text)
      if (!nrow(h)) next
      out[[length(out) + 1]] <- data.frame(line = i, word = h$word, uk = h$uk)
      if (fix) {
        h$start <- h$start + p[1] - 1
        line <- .uk_apply(line, h)
      }
    }
    lines[i] <- line
  }
  list(lines = lines, hits = do.call(rbind, c(out, list(.uk_empty()))))
}

# DESCRIPTION: the Title and Description fields.
.uk_description <- function(lines, fix) {
  field <- cumsum(grepl("^[A-Za-z@/.-]+:", lines))
  names <- sub(":.*", "", lines[grepl("^[A-Za-z@/.-]+:", lines)])
  is_text <- names[field] %in% c("Title", "Description")
  .uk_prose_lines(lines, fix, function(i) !is_text[i])
}

# Which reader a file needs, or NULL for files that are data or generated.
.uk_kind <- function(file) {
  if (grepl("^(man/|NAMESPACE$|tests/testthat/_snaps/|dev/surveys/.*/inventories/)", file) ||
      file %in% c("LICENSE.md", "LICENSE", ".github/CODE_OF_CONDUCT.md", "inst/NEWS-WARDEN.md",
                  "tools/dev/uk_spelling.R") ||
      grepl("\\.(Rd|png|svg|webp|rds|rda|xlsx|json|csv|py)$", file) ||
      file %in% c("R/RcppExports.R", "src/RcppExports.cpp")) return(NULL)
  if (grepl("\\.(md|Rmd|qmd)$", file) || file %in% c("inst/COPYRIGHTS")) return("md")
  # The cross-check's labels are keys of its table and of the validation
  # article's code: they change with the table, at the testing pass.
  if (file == "tools/pex_crossvalidate.R") return("rc")
  if (grepl("\\.[Rr]$", file) || file == "inst/CITATION") return("r")
  if (grepl("\\.js$", file)) return("js")
  if (grepl("\\.(cpp|h)$", file)) return("cpp")
  if (grepl("\\.css$", file)) return("css")
  if (grepl("\\.ya?ml$", file)) return("yaml")
  if (grepl("\\.html$", file)) return("md")
  if (file == "DESCRIPTION") return("description")
  NULL
}

uk_find <- function(file, fix = FALSE, only = NULL) {
  kind <- .uk_kind(file)
  if (is.null(kind)) return(.uk_empty())
  lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
  off <- grepl("uk-spelling: off", lines, fixed = TRUE)
  on <- grepl("uk-spelling: on", lines, fixed = TRUE)
  blocked <- (cumsum(off) - cumsum(on) + on) > 0 | grepl("uk-spelling: skip", lines, fixed = TRUE)
  if (any(blocked)) only <- setdiff(if (is.null(only)) seq_along(lines) else only, which(blocked))
  res <- switch(kind,
    md = .uk_md(lines, fix, only), r = .uk_r(lines, fix, file, only),
    rc = .uk_r(lines, fix, file, only, strings = FALSE),
    js = .uk_js(lines, fix), cpp = .uk_c(lines, fix, strings = TRUE),
    css = .uk_c(lines, fix, strings = FALSE), yaml = .uk_yaml(lines, fix),
    description = .uk_description(lines, fix))
  hits <- res$hits
  if (!is.null(only) && kind %in% c("js", "cpp", "css", "yaml", "description")) {
    hits <- hits[hits$line %in% only, , drop = FALSE]
  }
  if (fix && nrow(hits)) writeLines(res$lines, file, useBytes = TRUE)
  if (nrow(hits)) cbind(file = file, hits) else cbind(file = character(), .uk_empty())
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  mode <- if (length(args)) args[1] else "check"
  if (!mode %in% c("check", "fix")) stop("Use: uk_spelling.R check|fix [files]")
  files <- if (length(args) > 1) args[-1] else system("git ls-files", intern = TRUE)
  files <- files[file.exists(files)]
  hits <- do.call(rbind, lapply(files, function(f) {
    before <- length(.uk_skipped$lines)
    h <- uk_find(f, fix = mode == "fix")
    n <- length(.uk_skipped$lines) - before
    if (n) cat(sprintf("%s: %d citation lines kept as they are (%s)\n", f, n,
                       paste(utils::tail(.uk_skipped$lines, n), collapse = "; ")))
    h
  }))
  if (is.null(hits) || !nrow(hits)) {
    cat("No US spellings found.\n")
  } else {
    cat(sprintf("%s:%d: %s -> %s\n", hits$file, hits$line, hits$word, hits$uk), sep = "")
    cat(nrow(hits), if (mode == "fix") "changes in" else "US spellings in",
        length(unique(hits$file)), "files.\n")
  }
}
