# PExEasy documents as Word files (.docx), with base R only -----------------
#
# The report, its short summary and the methods file are written as HTML with
# a few tags (pex_report(), pex_methods()). The same HTML becomes the parts of
# a Word document, zipped with the deflate data and checksums of R's gzip
# connections; the diagrams' SVG is drawn again as PNG images (D212).

# The width of the text on an A4 page with margins of one inch, in inches and
# in twentieths of a point.
.pex_docx_width_in <- 6.27
.pex_docx_width_tw <- 9026L

.pex_xml_head <- "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"

# The format of a document that `fn` writes: `format` itself, else the one
# the extension of `file` names (.html or .htm, .docx), else `default`.
.pex_doc_format <- function(format, file, allowed, default, fn) {
  if (is.null(format)) {
    f <- if (is.character(file) && length(file) == 1L && !is.na(file)) file else ""
    format <- if (grepl("\\.html?$", f, ignore.case = TRUE)) {
      "html"
    } else if (grepl("\\.docx$", f, ignore.case = TRUE)) {
      "docx"
    } else {
      default
    }
  }
  if (!is.character(format) || length(format) != 1L || is.na(format) ||
      !format %in% allowed) {
    q <- paste0("\"", allowed, "\"")
    stop(fn, "(): 'format' must be ", paste(q[-length(q)], collapse = ", "), " or ",
         q[length(q)], ".", call. = FALSE)
  }
  format
}

# Named character references of the HTML that PExEasy writes, as the
# characters they stand for; numeric references are read as numbers.
.pex_html_entities <- c(
  amp = "&", lt = "<", gt = ">", quot = "\"", apos = "'", nbsp = "\u00a0",
  ensp = "\u2002", emsp = "\u2003", thinsp = "\u2009", minus = "\u2212",
  times = "\u00d7", middot = "\u00b7", hellip = "\u2026", prime = "\u2032",
  ne = "\u2260", le = "\u2264", ge = "\u2265", asymp = "\u2248", plusmn = "\u00b1",
  infin = "\u221e", prop = "\u221d", notin = "\u2209", radic = "\u221a",
  sum = "\u2211", prod = "\u220f", int = "\u222b", lfloor = "\u230a",
  rfloor = "\u230b", alpha = "\u03b1", beta = "\u03b2", gamma = "\u03b3",
  delta = "\u03b4", epsilon = "\u03b5", theta = "\u03b8", kappa = "\u03ba",
  lambda = "\u03bb", mu = "\u03bc", pi = "\u03c0", rho = "\u03c1", sigma = "\u03c3",
  tau = "\u03c4", phi = "\u03c6", omega = "\u03c9", Gamma = "\u0393",
  Delta = "\u0394", Lambda = "\u039b", Pi = "\u03a0", Sigma = "\u03a3",
  Phi = "\u03a6", Omega = "\u03a9")

# Text of HTML with its character references replaced by their characters;
# references that are not known stay as written.
.pex_html_decode <- function(x) {
  m <- gregexpr("&(#[0-9]{1,7}|#x[0-9a-fA-F]{1,6}|[A-Za-z]+);", x, perl = TRUE)
  regmatches(x, m) <- lapply(regmatches(x, m), function(ref) {
    name <- substr(ref, 2L, nchar(ref) - 1L)
    out <- unname(.pex_html_entities[name])
    hex <- startsWith(name, "#x")
    dec <- startsWith(name, "#") & !hex
    code <- rep(NA_integer_, length(name))
    code[hex] <- strtoi(substring(name[hex], 3L), 16L)
    code[dec] <- strtoi(substring(name[dec], 2L), 10L)
    num <- hex | dec
    out[num] <- vapply(code[num], function(k) {
      # Code points that XML cannot hold stay as written.
      if (is.na(k) || k < 32L || (k >= 55296L && k <= 57343L) || k > 1114111L) {
        return(NA_character_)
      }
      intToUtf8(k)
    }, character(1))
    out[is.na(out)] <- ref[is.na(out)]
    out
  })
  x
}

# Text for the XML of a Word document: escaped, without the characters that
# XML 1.0 cannot hold (the control characters, and U+FFFE and U+FFFF, D417).
# The two are written as characters, which marks the pattern as UTF-8, so that
# it reads in UTF-8 whatever the text (\\x{FFFE} does not read for text in
# ASCII).
.pex_docx_text <- function(x) {
  .pex_xml(gsub("[\\x01-\\x08\\x0B\\x0C\\x0E-\\x1F\uFFFE\uFFFF]", "", enc2utf8(x), perl = TRUE))
}

# A run of text with the formatting `fmt` (counts of open b, i, sub, sup
# and code tags), inside the link `link` (a relationship id) unless NULL.
.pex_docx_run <- function(text, fmt, link = NULL) {
  props <- paste(c(
    if (!is.null(link)) "<w:rStyle w:val=\"Hyperlink\"/>",
    if (fmt[["code"]] > 0L) {
      "<w:rFonts w:ascii=\"Consolas\" w:hAnsi=\"Consolas\" w:cs=\"Consolas\"/>"
    },
    if (fmt[["b"]] > 0L) "<w:b/>",
    if (fmt[["i"]] > 0L) "<w:i/>",
    if (fmt[["sub"]] > 0L) {
      "<w:vertAlign w:val=\"subscript\"/>"
    } else if (fmt[["sup"]] > 0L) {
      "<w:vertAlign w:val=\"superscript\"/>"
    }), collapse = "")
  run <- paste0("<w:r>", if (nzchar(props)) paste0("<w:rPr>", props, "</w:rPr>"),
                "<w:t xml:space=\"preserve\">", .pex_docx_text(text), "</w:t></w:r>")
  if (is.null(link)) return(run)
  paste0("<w:hyperlink r:id=\"", link, "\" w:history=\"1\">", run, "</w:hyperlink>")
}

.pex_docx_par <- function(style, runs, jc = NULL) {
  paste0("<w:p><w:pPr><w:pStyle w:val=\"", style, "\"/>",
         if (!is.null(jc)) paste0("<w:jc w:val=\"", jc, "\"/>"), "</w:pPr>",
         paste(runs, collapse = ""), "</w:p>")
}

# A table of `rows`, each a list of its cells' paragraphs (`cells`) and
# whether it is a header row (`header`), across the width of the page, with a
# paragraph after it (Word joins tables that touch). Each column is at
# least as wide as its longest word, and the rest of the width goes to
# columns of longer text (up to 40 characters).
.pex_docx_table <- function(rows) {
  rows <- Filter(\(r) length(r$cells) > 0L, rows)
  if (length(rows) == 0L) return(character(0))
  n <- max(vapply(rows, \(r) length(r$cells), 0L))
  chars <- words <- matrix(0, length(rows), n)
  for (k in seq_along(rows)) {
    text <- .pex_html_decode(gsub("<[^>]*>", "", rows[[k]]$cells))
    chars[k, seq_along(text)] <- nchar(text)
    words[k, seq_along(text)] <- vapply(strsplit(text, "\\s+"), \(w) max(0L, nchar(w)), 0L)
  }
  # About 100 twentieths of a point a character at 9 points, and the cell's
  # margins.
  least <- apply(words, 2L, max) * 100 + 200
  wish <- pmax(least, pmin(apply(chars, 2L, max), 40) * 100 + 200)
  total <- .pex_docx_width_tw
  widths <- if (sum(wish) <= total) {
    wish * total / sum(wish)
  } else if (sum(least) <= total) {
    least + (wish - least) * (total - sum(least)) / sum(wish - least)
  } else {
    least * total / sum(least)
  }
  widths <- floor(widths)
  border <- function(side, size, color) {
    sprintf("<w:%s w:val=\"single\" w:sz=\"%d\" w:space=\"0\" w:color=\"%s\"/>", side, size,
            color)
  }
  props <- paste0("<w:tblPr><w:tblW w:w=\"5000\" w:type=\"pct\"/><w:tblBorders>",
                  border("top", 8L, "808080"), border("bottom", 8L, "808080"),
                  border("insideH", 4L, "D9D9D9"), "</w:tblBorders>",
                  "<w:tblLayout w:type=\"autofit\"/><w:tblCellMar>",
                  "<w:left w:w=\"80\" w:type=\"dxa\"/><w:right w:w=\"80\" w:type=\"dxa\"/>",
                  "</w:tblCellMar></w:tblPr>")
  grid <- paste0("<w:tblGrid>", paste0(sprintf("<w:gridCol w:w=\"%d\"/>", widths), collapse = ""),
                 "</w:tblGrid>")
  trs <- vapply(rows, function(r) {
    shade <- if (r$header) "<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"F2F2F2\"/>"
    # Rows stay whole on a page; header rows repeat on every page.
    paste0("<w:tr><w:trPr><w:cantSplit/>", if (r$header) "<w:tblHeader/>", "</w:trPr>",
           paste0("<w:tc><w:tcPr><w:tcW w:w=\"", widths[seq_along(r$cells)],
                  "\" w:type=\"dxa\"/>", shade, "</w:tcPr>", r$cells, "</w:tc>", collapse = ""),
           "</w:tr>")
  }, character(1))
  c(paste0("<w:tbl>", props, grid, paste(trs, collapse = ""), "</w:tbl>"),
    .pex_docx_par("Normal", character(0)))
}

# A paragraph that holds the image of relationship `rid`, number `id` in the
# document, `width` by `height` inches.
.pex_docx_picture <- function(rid, id, name, width, height, alt) {
  cx <- round(width * 914400)
  cy <- round(height * 914400)
  alt <- .pex_docx_text(alt)
  sprintf(paste0(
    "<w:p><w:pPr><w:pStyle w:val=\"Normal\"/><w:jc w:val=\"center\"/></w:pPr><w:r><w:drawing>",
    "<wp:inline distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\">",
    "<wp:extent cx=\"%.0f\" cy=\"%.0f\"/><wp:docPr id=\"%d\" name=\"Picture %d\" descr=\"%s\"/>",
    "<wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect=\"1\"/></wp:cNvGraphicFramePr>",
    "<a:graphic><a:graphicData uri=\"http://schemas.openxmlformats.org/drawingml/2006/picture\">",
    "<pic:pic><pic:nvPicPr><pic:cNvPr id=\"%d\" name=\"%s\" descr=\"%s\"/><pic:cNvPicPr/>",
    "</pic:nvPicPr><pic:blipFill><a:blip r:embed=\"%s\"/><a:stretch><a:fillRect/></a:stretch>",
    "</pic:blipFill><pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"%.0f\" cy=\"%.0f\"/>",
    "</a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>",
    "</a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>"),
    cx, cy, id, id, alt, id, name, alt, rid, cx, cy)
}

# Width and height in pixels of a PNG image, from its IHDR chunk.
.pex_png_size <- function(png) {
  b <- as.numeric(png[17:24])
  c(sum(b[1:4] * 256^(3:0)), sum(b[5:8] * 256^(3:0)))
}

# The HTML of a report or methods file (lines of the tags that PExEasy
# writes: headings, paragraphs, lists, tables, links, images, diagrams and
# the inline tags of equations) as the bytes of a Word document titled
# `title`. Other tags are left out, with their text.
.pex_docx <- function(html, title) {
  html <- enc2utf8(paste(html, collapse = "\n"))
  tokens <- regmatches(html, gregexpr("(?s)<svg\\b.*?</svg>|<[^>]*>|[^<]+", html,
                                      perl = TRUE))[[1L]]
  rel_type <- "http://schemas.openxmlformats.org/officeDocument/2006/relationships/"
  attr_of <- function(tag, name) {
    m <- regmatches(tag, regexec(paste0("\\s", name, "=\"([^\"]*)\""), tag))[[1L]]
    if (length(m) == 2L) .pex_html_decode(m[2L]) else ""
  }
  body <- character(0)
  rels <- character(0)
  media <- list()
  # The paragraph being written (its style, alignment and runs), the counts
  # of open inline tags, the open link, and the rows and cells of a table.
  par <- NULL
  fmt <- c(b = 0L, i = 0L, sub = 0L, sup = 0L, code = 0L)
  link <- NULL
  rows <- list()
  cells <- character(0)
  header <- FALSE
  in_cell <- FALSE
  cell_fmt <- c(b = 0L, code = 0L)
  close_par <- function() {
    if (is.null(par)) return(invisible())
    xml <- .pex_docx_par(par$style, par$runs, par$jc)
    if (in_cell) cells <<- c(cells, xml) else body <<- c(body, xml)
    par <<- NULL
  }
  open_par <- function(style, jc = NULL) {
    close_par()
    par <<- list(style = style, jc = jc, runs = character(0))
  }
  new_rel <- function(type, target, external = FALSE) {
    id <- paste0("rId", 10L + length(rels))
    rels <<- c(rels, paste0("<Relationship Id=\"", id, "\" Type=\"", rel_type, type,
                            "\" Target=\"", .pex_docx_text(target), "\"",
                            if (external) " TargetMode=\"External\"", "/>"))
    id
  }
  picture <- function(png, width, alt) {
    close_par()
    k <- length(media) + 1L
    name <- paste0("image", k, ".png")
    media[[paste0("word/media/", name)]] <<- png
    size <- .pex_png_size(png)
    width <- min(width, .pex_docx_width_in)
    body <<- c(body, .pex_docx_picture(new_rel("image", paste0("media/", name)), k, name,
                                       width, width * size[2L] / size[1L], alt))
  }
  for (tok in tokens) {
    if (!startsWith(tok, "<")) {
      # Spaces and line breaks of HTML are one space, none at the start of a
      # paragraph; text outside paragraphs starts one.
      text <- gsub("[ \t\r\n]+", " ", tok)
      if (is.null(par)) {
        if (!nzchar(trimws(text))) next
        open_par("Normal")
      }
      if (length(par$runs) == 0L) text <- sub("^ ", "", text)
      if (nzchar(text)) par$runs <- c(par$runs, .pex_docx_run(.pex_html_decode(text), fmt, link))
      next
    }
    if (startsWith(tok, "<svg")) {
      vb <- as.numeric(strsplit(attr_of(tok, "viewBox"), "[ ,]+")[[1L]])
      picture(.pex_svg_png(tok), vb[3L] / 96, attr_of(tok, "aria-label"))
      next
    }
    tag <- tolower(sub("(?s)^<(/?[A-Za-z0-9]+).*$", "\\1", tok, perl = TRUE))
    cls <- attr_of(tok, "class")
    switch(
      tag,
      h1 = open_par("Title"),
      h2 = open_par("Heading1"),
      h3 = open_par("Heading2"),
      h4 = open_par("Heading3"),
      p = open_par(switch(cls, meta = , empty = "Note", eq = "Equation", "Normal")),
      li = open_par("ListBullet"),
      caption = open_par("Caption"),
      "/h1" = , "/h2" = , "/h3" = , "/h4" = , "/p" = , "/li" = , "/caption" = , ul = ,
      "/ul" = , div = , "/div" = close_par(),
      table = {
        close_par()
        rows <- list()
      },
      tr = {
        cells <- character(0)
        header <- FALSE
      },
      th = , td = {
        close_par()
        in_cell <- TRUE
        header <- header || tag == "th"
        cell_fmt <- c(b = as.integer(tag == "th"), code = as.integer(cls == "code"))
        fmt[names(cell_fmt)] <- fmt[names(cell_fmt)] + cell_fmt
        open_par("TableText", if (cls == "num") "right")
      },
      "/th" = , "/td" = {
        close_par()
        in_cell <- FALSE
        fmt[names(cell_fmt)] <- pmax(0L, fmt[names(cell_fmt)] - cell_fmt)
        cell_fmt[] <- 0L
      },
      "/tr" = rows[[length(rows) + 1L]] <- list(cells = cells, header = header),
      "/table" = {
        close_par()
        body <- c(body, .pex_docx_table(rows))
        rows <- list()
      },
      br = {
        if (is.null(par)) open_par("Normal")
        par$runs <- c(par$runs, "<w:r><w:br/></w:r>")
      },
      b = , strong = fmt[["b"]] <- fmt[["b"]] + 1L,
      i = , em = fmt[["i"]] <- fmt[["i"]] + 1L,
      sub = fmt[["sub"]] <- fmt[["sub"]] + 1L,
      sup = fmt[["sup"]] <- fmt[["sup"]] + 1L,
      code = fmt[["code"]] <- fmt[["code"]] + 1L,
      "/b" = , "/strong" = fmt[["b"]] <- max(0L, fmt[["b"]] - 1L),
      "/i" = , "/em" = fmt[["i"]] <- max(0L, fmt[["i"]] - 1L),
      "/sub" = fmt[["sub"]] <- max(0L, fmt[["sub"]] - 1L),
      "/sup" = fmt[["sup"]] <- max(0L, fmt[["sup"]] - 1L),
      "/code" = fmt[["code"]] <- max(0L, fmt[["code"]] - 1L),
      # Only links to web pages and mail addresses open; others stay text.
      a = {
        href <- attr_of(tok, "href")
        link <- if (grepl("^(https?:|mailto:)", href)) new_rel("hyperlink", href, TRUE)
      },
      "/a" = link <- NULL,
      img = {
        src <- attr_of(tok, "src")
        prefix <- "data:image/png;base64,"
        if (startsWith(src, prefix)) {
          png <- jsonlite::base64_dec(substring(src, nchar(prefix) + 1L))
          width <- suppressWarnings(as.numeric(attr_of(tok, "width")))
          picture(png, if (is.na(width)) .pex_docx_width_in else width / 96,
                  attr_of(tok, "alt"))
        }
      },
      NULL)
  }
  close_par()
  ns <- paste0(" xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\"",
               " xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"",
               " xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/",
               "wordprocessingDrawing\"",
               " xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\"",
               " xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"")
  document <- paste0(
    .pex_xml_head, "<w:document", ns, "><w:body>", paste(body, collapse = ""),
    "<w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/><w:pgMar w:top=\"1440\" ",
    "w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" w:header=\"708\" w:footer=\"708\" ",
    "w:gutter=\"0\"/></w:sectPr></w:body></w:document>")
  package_rel <- "http://schemas.openxmlformats.org/package/2006/relationships"
  types <- "application/vnd.openxmlformats-officedocument.wordprocessingml."
  parts <- list(
    "[Content_Types].xml" = paste0(
      .pex_xml_head,
      "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">",
      "<Default Extension=\"rels\" ContentType=\"application/",
      "vnd.openxmlformats-package.relationships+xml\"/>",
      "<Default Extension=\"xml\" ContentType=\"application/xml\"/>",
      "<Default Extension=\"png\" ContentType=\"image/png\"/>",
      "<Override PartName=\"/word/document.xml\" ContentType=\"", types,
      "document.main+xml\"/>",
      "<Override PartName=\"/word/styles.xml\" ContentType=\"", types, "styles+xml\"/>",
      "<Override PartName=\"/word/numbering.xml\" ContentType=\"", types,
      "numbering+xml\"/>",
      "<Override PartName=\"/docProps/core.xml\" ContentType=\"application/",
      "vnd.openxmlformats-package.core-properties+xml\"/></Types>"),
    "_rels/.rels" = paste0(
      .pex_xml_head, "<Relationships xmlns=\"", package_rel, "\">",
      "<Relationship Id=\"rId1\" Type=\"", rel_type, "officeDocument\" ",
      "Target=\"word/document.xml\"/>",
      "<Relationship Id=\"rId2\" Type=\"", package_rel, "/metadata/core-properties\" ",
      "Target=\"docProps/core.xml\"/></Relationships>"),
    "docProps/core.xml" = paste0(
      .pex_xml_head,
      "<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/package/2006/",
      "metadata/core-properties\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\" ",
      "xmlns:dcterms=\"http://purl.org/dc/terms/\" ",
      "xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\">",
      "<dc:title>", .pex_docx_text(title), "</dc:title><dc:creator>PExEasy</dc:creator>",
      "<dcterms:created xsi:type=\"dcterms:W3CDTF\">",
      format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), "</dcterms:created>",
      "</cp:coreProperties>"),
    "word/document.xml" = document,
    "word/styles.xml" = .pex_docx_styles,
    "word/numbering.xml" = .pex_docx_numbering,
    "word/_rels/document.xml.rels" = paste0(
      .pex_xml_head, "<Relationships xmlns=\"", package_rel, "\">",
      "<Relationship Id=\"rId1\" Type=\"", rel_type, "styles\" Target=\"styles.xml\"/>",
      "<Relationship Id=\"rId2\" Type=\"", rel_type, "numbering\" ",
      "Target=\"numbering.xml\"/>", paste(rels, collapse = ""), "</Relationships>"))
  .pex_zip_raw(c(lapply(parts, \(x) charToRaw(enc2utf8(x))), media))
}

.pex_docx_style <- function(id, name, ppr = "", rpr = "", type = "paragraph") {
  paste0("<w:style w:type=\"", type, "\" w:styleId=\"", id, "\"><w:name w:val=\"", name,
         "\"/>", if (type == "paragraph") "<w:basedOn w:val=\"Normal\"/><w:next w:val=\"Normal\"/>",
         "<w:qFormat/>", if (nzchar(ppr)) paste0("<w:pPr>", ppr, "</w:pPr>"),
         if (nzchar(rpr)) paste0("<w:rPr>", rpr, "</w:rPr>"), "</w:style>")
}

.pex_docx_styles <- paste0(
  .pex_xml_head,
  "<w:styles xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">",
  "<w:docDefaults><w:rPrDefault><w:rPr>",
  "<w:rFonts w:ascii=\"Calibri\" w:hAnsi=\"Calibri\" w:eastAsia=\"Calibri\" w:cs=\"Calibri\"/>",
  "<w:sz w:val=\"22\"/><w:szCs w:val=\"22\"/><w:lang w:val=\"en-US\"/></w:rPr></w:rPrDefault>",
  "<w:pPrDefault><w:pPr><w:spacing w:after=\"120\" w:line=\"264\" w:lineRule=\"auto\"/>",
  "</w:pPr></w:pPrDefault></w:docDefaults>",
  "<w:style w:type=\"paragraph\" w:default=\"1\" w:styleId=\"Normal\">",
  "<w:name w:val=\"Normal\"/><w:qFormat/></w:style>",
  .pex_docx_style("Title", "Title", "<w:spacing w:after=\"240\"/>",
                  "<w:b/><w:color w:val=\"1F3864\"/><w:sz w:val=\"40\"/><w:szCs w:val=\"40\"/>"),
  .pex_docx_style("Heading1", "heading 1",
                  paste0("<w:keepNext/><w:keepLines/><w:spacing w:before=\"360\" ",
                         "w:after=\"120\"/><w:outlineLvl w:val=\"0\"/>"),
                  "<w:b/><w:color w:val=\"1F3864\"/><w:sz w:val=\"30\"/><w:szCs w:val=\"30\"/>"),
  .pex_docx_style("Heading2", "heading 2",
                  paste0("<w:keepNext/><w:keepLines/><w:spacing w:before=\"240\" ",
                         "w:after=\"80\"/><w:outlineLvl w:val=\"1\"/>"),
                  "<w:b/><w:color w:val=\"1F3864\"/><w:sz w:val=\"26\"/><w:szCs w:val=\"26\"/>"),
  .pex_docx_style("Heading3", "heading 3",
                  paste0("<w:keepNext/><w:keepLines/><w:spacing w:before=\"200\" ",
                         "w:after=\"60\"/><w:outlineLvl w:val=\"2\"/>"),
                  "<w:b/><w:color w:val=\"404040\"/><w:sz w:val=\"23\"/><w:szCs w:val=\"23\"/>"),
  .pex_docx_style("Caption", "caption", "<w:keepNext/><w:spacing w:before=\"160\" w:after=\"60\"/>",
                  "<w:b/><w:color w:val=\"404040\"/><w:sz w:val=\"20\"/><w:szCs w:val=\"20\"/>"),
  .pex_docx_style("Note", "Note", "",
                  "<w:color w:val=\"595959\"/><w:sz w:val=\"20\"/><w:szCs w:val=\"20\"/>"),
  .pex_docx_style("Equation", "Equation",
                  "<w:spacing w:before=\"120\" w:after=\"120\"/><w:jc w:val=\"center\"/>",
                  paste0("<w:rFonts w:ascii=\"Cambria Math\" w:hAnsi=\"Cambria Math\" ",
                         "w:cs=\"Cambria Math\"/><w:sz w:val=\"24\"/><w:szCs w:val=\"24\"/>")),
  .pex_docx_style("TableText", "Table Text",
                  "<w:spacing w:before=\"20\" w:after=\"20\" w:line=\"240\" w:lineRule=\"auto\"/>",
                  "<w:sz w:val=\"18\"/><w:szCs w:val=\"18\"/>"),
  .pex_docx_style("ListBullet", "List Bullet",
                  paste0("<w:numPr><w:numId w:val=\"1\"/></w:numPr><w:spacing w:after=\"60\"/>",
                         "<w:ind w:left=\"360\" w:hanging=\"360\"/>")),
  .pex_docx_style("Hyperlink", "Hyperlink", "",
                  "<w:color w:val=\"0563C1\"/><w:u w:val=\"single\"/>", type = "character"),
  "</w:styles>")

.pex_docx_numbering <- paste0(
  .pex_xml_head,
  "<w:numbering xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">",
  "<w:abstractNum w:abstractNumId=\"0\"><w:multiLevelType w:val=\"singleLevel\"/>",
  "<w:lvl w:ilvl=\"0\"><w:start w:val=\"1\"/><w:numFmt w:val=\"bullet\"/>",
  "<w:lvlText w:val=\"\u2022\"/><w:lvlJc w:val=\"left\"/>",
  "<w:pPr><w:ind w:left=\"360\" w:hanging=\"360\"/></w:pPr></w:lvl></w:abstractNum>",
  "<w:num w:numId=\"1\"><w:abstractNumId w:val=\"0\"/></w:num></w:numbering>")

# The files `parts` (a named list of raw vectors, or of lists of raw vectors
# that are written one after the other, named by their paths) as the bytes of
# a zip archive. R's gzip connection deflates each one: its stream (RFC 1952)
# holds the deflate data and the CRC-32 that a zip entry needs, after a header
# of 10 bytes when it has no optional fields. Sizes and offsets of 2 GB or
# more, which need the zip64 format, are refused.
.pex_zip_raw <- function(parts) {
  int <- function(x, size) writeBin(as.integer(x), raw(), size = size, endian = "little")
  tmp <- tempfile(fileext = ".gz")
  on.exit(unlink(tmp))
  entries <- vector("list", length(parts))
  central <- vector("list", length(parts))
  offset <- 0
  for (k in seq_along(parts)) {
    chunks <- if (is.list(parts[[k]])) parts[[k]] else list(parts[[k]])
    size <- sum(as.numeric(lengths(chunks)))
    con <- gzfile(tmp, "wb", compression = 6)
    tryCatch(for (chunk in chunks) writeBin(chunk, con), finally = close(con))
    gz <- readBin(tmp, "raw", file.size(tmp))
    n <- length(gz)
    if (n < 18L || !identical(gz[1:4], as.raw(c(0x1f, 0x8b, 0x08, 0x00)))) {
      stop("R's gzip connection wrote an unexpected header.", call. = FALSE)
    }
    deflated <- gz[11:(n - 8L)]
    if (max(size, offset + length(deflated)) >= 2^31 - 1024) {
      stop("The file is too large: its parts must add up to less than 2 GB.", call. = FALSE)
    }
    path <- charToRaw(enc2utf8(names(parts)[k]))
    # Version 2.0, no flags, deflated, dated 1 January 1980, then the CRC-32
    # (stored little-endian in the gzip trailer too) and the sizes.
    head <- c(int(20L, 2L), int(0L, 2L), int(8L, 2L), int(0L, 2L), int(33L, 2L),
              gz[(n - 7L):(n - 4L)], int(length(deflated), 4L), int(size, 4L),
              int(length(path), 2L), int(0L, 2L))
    entries[[k]] <- c(as.raw(c(0x50, 0x4b, 0x03, 0x04)), head, path, deflated)
    central[[k]] <- c(as.raw(c(0x50, 0x4b, 0x01, 0x02)), int(20L, 2L), head,
                      int(0L, 2L), int(0L, 2L), int(0L, 2L), int(0L, 4L), int(offset, 4L),
                      path)
    offset <- offset + length(entries[[k]])
  }
  directory <- unlist(central, use.names = FALSE)
  c(unlist(entries, use.names = FALSE), directory, as.raw(c(0x50, 0x4b, 0x05, 0x06)),
    int(0L, 2L), int(0L, 2L), int(length(parts), 2L), int(length(parts), 2L),
    int(length(directory), 4L), int(offset, 4L), int(0L, 2L))
}

# A diagram of pex_diagram_svg() drawn again with base graphics into a PNG,
# for documents that show no SVG: the elements and styles that the diagrams
# use (rectangles, circles, lines, paths of lines and curves, and text), one
# unit of the SVG a pixel at 96 per inch.
.pex_svg_png <- function(svg, res = 192) {
  attr_of <- function(tag, name) {
    m <- regmatches(tag, regexec(paste0("\\s", name, "=\"([^\"]*)\""), tag))[[1L]]
    if (length(m) == 2L) m[2L] else NA_character_
  }
  num <- function(tag, name) as.numeric(attr_of(tag, name))
  # Styles by class, from rules such as ".a,.b{fill:#fff;stroke:#000}".
  css <- regmatches(svg, regexpr("(?s)<style>.*?</style>", svg, perl = TRUE))
  rules <- if (length(css)) regmatches(css, gregexpr("[^{}>]+\\{[^}]*\\}", css))[[1L]]
  styles <- list()
  for (rule in rules) {
    props <- strsplit(sub(".*\\{(.*)\\}$", "\\1", rule), ";", fixed = TRUE)[[1L]]
    props <- stats::setNames(trimws(sub("^[^:]*:", "", props)), trimws(sub(":.*$", "", props)))
    for (sel in sub("^\\.", "", trimws(strsplit(sub("\\{.*$", "", rule), ",")[[1L]]))) {
      if (nzchar(sel)) styles[[sel]] <- c(styles[[sel]], props)
    }
  }
  style_of <- function(tag, key) {
    cls <- attr_of(tag, "class")
    v <- if (is.na(cls) || is.null(styles[[cls]])) NA_character_ else unname(styles[[cls]][key])
    if (is.na(v)) attr_of(tag, key) else v
  }
  col_of <- function(v) if (is.na(v) || v == "none") NA_character_ else v
  draw <- function(el) {
    type <- sub("(?s)^<([a-z]+).*$", "\\1", el, perl = TRUE)
    fill <- col_of(style_of(el, "fill"))
    stroke <- col_of(style_of(el, "stroke"))
    lwd <- suppressWarnings(as.numeric(style_of(el, "stroke-width")))
    if (is.na(lwd)) lwd <- 1
    lty <- if (is.na(style_of(el, "stroke-dasharray"))) 1 else 2
    if (type == "rect") {
      x <- num(el, "x")
      y <- num(el, "y")
      w <- num(el, "width")
      h <- num(el, "height")
      # Corners are square without rx, as in SVG.
      r <- min(if (is.na(num(el, "rx"))) 0 else num(el, "rx"), w / 2, h / 2)
      # Corners clockwise from the top left, each a quarter circle of radius r.
      corner <- function(cx, cy, from) {
        a <- seq(from, from + pi / 2, length.out = 8L)
        cbind(cx + r * cos(a), cy + r * sin(a))
      }
      p <- rbind(corner(x + r, y + r, pi), corner(x + w - r, y + r, 1.5 * pi),
                 corner(x + w - r, y + h - r, 0), corner(x + r, y + h - r, pi / 2))
      graphics::polygon(p, col = fill, border = stroke, lwd = lwd, lty = lty)
    } else if (type == "circle") {
      a <- seq(0, 2 * pi, length.out = 61L)
      graphics::polygon(num(el, "cx") + num(el, "r") * cos(a),
                        num(el, "cy") + num(el, "r") * sin(a),
                        col = fill, border = stroke, lwd = lwd, lty = lty)
    } else if (type == "line") {
      graphics::segments(num(el, "x1"), num(el, "y1"), num(el, "x2"), num(el, "y2"),
                         col = stroke, lwd = lwd, lty = lty)
    } else if (type == "path") {
      p <- .pex_svg_path(attr_of(el, "d"))
      if (p$closed) {
        graphics::polygon(p$x, p$y, col = fill, border = stroke, lwd = lwd, lty = lty)
      } else {
        graphics::lines(p$x, p$y, col = stroke, lwd = lwd, lty = lty)
      }
    } else if (type == "text") {
      s <- sub("(?s)^<text\\b[^>]*>(.*)</text>$", "\\1", el, perl = TRUE)
      s <- .pex_html_decode(gsub("<[^>]*>", "", gsub("(?s)<title>.*?</title>", "", s,
                                                    perl = TRUE)))
      if (!nzchar(s)) return(invisible())
      font <- style_of(el, "font")
      px <- suppressWarnings(as.numeric(
        if (is.na(font)) style_of(el, "font-size") else sub("^\\s*([0-9.]+)px.*$", "\\1", font)))
      cex <- (if (is.na(px)) 12 else px) * 0.75 / graphics::par("ps")
      anchor <- style_of(el, "text-anchor")
      adj <- if (identical(anchor, "middle")) 0.5 else if (identical(anchor, "end")) 1 else 0
      x <- num(el, "x")
      y <- num(el, "y")
      # Labels on arrows have a white ground, as the SVG's outline of text.
      if (!is.na(style_of(el, "paint-order"))) {
        w <- graphics::strwidth(s, cex = cex)
        h <- abs(graphics::strheight("Xg", cex = cex))
        graphics::rect(x - adj * w - 2, y + 0.35 * h, x + (1 - adj) * w + 2, y - 1.05 * h,
                       col = "white", border = NA)
      }
      col <- col_of(style_of(el, "fill"))
      graphics::text(x, y, s, adj = c(adj, 0), cex = cex,
                     col = if (is.na(col)) "black" else col)
    }
  }
  vb <- as.numeric(strsplit(attr_of(svg, "viewBox"), "[ ,]+")[[1L]])
  els <- regmatches(svg, gregexpr("(?s)<(rect|circle|line|path)\\b[^>]*>|<text\\b[^>]*>.*?</text>",
                                  svg, perl = TRUE))[[1L]]
  path <- tempfile(fileext = ".png")
  on.exit(unlink(path))
  grDevices::png(path, width = vb[3L] / 96, height = vb[4L] / 96, units = "in", res = res)
  tryCatch({
    graphics::par(mar = c(0, 0, 0, 0))
    graphics::plot.new()
    graphics::plot.window(c(vb[1L], vb[1L] + vb[3L]), c(vb[2L] + vb[4L], vb[2L]),
                          xaxs = "i", yaxs = "i")
    for (el in els) draw(el)
  }, finally = grDevices::dev.off())
  readBin(path, "raw", file.size(path))
}

# The points of an SVG path of the absolute commands M, L, Q, C and Z, each
# with its own letter (as the diagrams write them), curves as 24 straight
# pieces; `closed` when it ends with Z.
.pex_svg_path <- function(d) {
  tok <- strsplit(trimws(d), "[ ,]+")[[1L]]
  x <- y <- numeric(0)
  closed <- FALSE
  t <- seq(0, 1, length.out = 25L)[-1L]
  k <- 1L
  while (k <= length(tok)) {
    cmd <- tok[k]
    n <- switch(cmd, M = 2L, L = 2L, Q = 4L, C = 6L, Z = 0L, NA_integer_)
    if (is.na(n) || k + n > length(tok) || (length(x) == 0L && cmd != "M")) {
      stop("A diagram has a path that cannot be drawn: ", d, call. = FALSE)
    }
    v <- as.numeric(tok[k + seq_len(n)])
    x0 <- x[length(x)]
    y0 <- y[length(y)]
    if (cmd %in% c("M", "L")) {
      x <- c(x, v[1L])
      y <- c(y, v[2L])
    } else if (cmd == "Q") {
      x <- c(x, (1 - t)^2 * x0 + 2 * (1 - t) * t * v[1L] + t^2 * v[3L])
      y <- c(y, (1 - t)^2 * y0 + 2 * (1 - t) * t * v[2L] + t^2 * v[4L])
    } else if (cmd == "C") {
      x <- c(x, (1 - t)^3 * x0 + 3 * (1 - t)^2 * t * v[1L] + 3 * (1 - t) * t^2 * v[3L] +
               t^3 * v[5L])
      y <- c(y, (1 - t)^3 * y0 + 3 * (1 - t)^2 * t * v[2L] + 3 * (1 - t) * t^2 * v[4L] +
               t^3 * v[6L])
    } else {
      closed <- TRUE
    }
    k <- k + n + 1L
  }
  list(x = x, y = y, closed = closed)
}
