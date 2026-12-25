# PowerPoint slides of a model's key results (D323) --------------------------------

#' PowerPoint slides of a model's key results
#'
#' Writes a PowerPoint file (.pptx) with a model's key results, for a meeting
#' or as the first draft of a presentation: a title slide; the model in brief
#' (its type, the strategies and the comparator, the time horizon and the
#' discount rates, the perspective and the threshold); the base-case results
#' as [pex_submission_tables()] lays them out; what they mean, in the words of
#' the results' summary; the efficiency frontier; with a PSA, the
#' cost-effectiveness plane and the acceptability curve; with a one-way
#' analysis, its tornado diagram; and with scenarios, their ICERs. Plots are
#' images, tables are PowerPoint tables. The file is written in base R.
#'
#' @param model A `pex_model`.
#' @param file Path of the `.pptx` file to write.
#' @param results The model's results from [pex_run()]; run when `NULL`.
#' @param psa,dsa,scenarios Results of [pex_run_psa()], [pex_run_dsa()] and
#'   [pex_run_scenarios()] on this model, or `NULL`.
#' @param intervention The strategy of the plane, the tornado diagram and the
#'   scenarios; the first strategy that is not the comparator by default.
#' @return `file`, invisibly.
#' @seealso [pex_report()], [pex_submission_tables()], [pex_lay_summary()]
#' @examples
#' file <- tempfile(fileext = ".pptx")
#' pex_slides(pex_example("hiv"), file)
#' @export
pex_slides <- function(model, file, results = NULL, psa = NULL, dsa = NULL, scenarios = NULL,
                       intervention = NULL) {
  fn <- "pex_slides"
  model <- .pex_read_model(model, fn)
  if (!is.character(file) || length(file) != 1L || is.na(file) || !nzchar(file)) {
    stop(fn, "(): 'file' must be the path of a file, as one piece of text.", call. = FALSE)
  }
  writeBin(.pex_slides_raw(model, results, psa, dsa, scenarios, intervention), file)
  invisible(file)
}

# The slides' bytes: each slide a title and its items (bullets, a table, or
# one or two plots with a note), laid out by .pex_pptx_slide().
.pex_slides_raw <- function(model, results, psa, dsa, scenarios, intervention) {
  res <- if (is.null(results)) pex_run(model) else results
  sm <- summary(res)
  tabs <- pex_submission_tables(model, res, psa = psa, dsa = dsa, scenarios = scenarios,
                                intervention = intervention)
  s <- model$settings
  cur <- s$currency
  comp <- .pex_comparator(model)
  others <- setdiff(res$summary$strategy, comp)
  if (is.null(intervention)) intervention <- others[1L]
  money <- function(x) paste(cur, format(round(x), big.mark = ",", trim = TRUE))
  slides <- list()
  add <- function(title, ...) slides[[length(slides) + 1L]] <<- list(title = title,
                                                                    items = list(...))
  bullets <- function(lines) list(kind = "bullets", lines = lines)
  table <- function(df) list(kind = "table", df = as.data.frame(df))
  plot <- function(draw, alt) list(kind = "plot", draw = draw, alt = alt)
  note <- function(text) list(kind = "note", text = text)

  brief <- c(
    paste0(unname(.pex_type_labels[model$type]), " comparing ", .pex_and(res$summary$strategy),
           "; the comparator is ", comp, "."),
    if (model$type %in% c("markov", "psm")) {
      c(paste0(.pex_methods_cycles(s), "."),
        paste0("Costs discounted at ", .pex_methods_rate(s$discount_costs), " a year and ",
               "health effects at ", .pex_methods_rate(s$discount_effects), "."))
    } else if (model$type == "des") {
      paste0("A simulation of ", format(s$patients, big.mark = ","), " patients over ",
             format(signif(s$n_cycles * s$cycle_length, 6)), " years.")
    } else {
      "A decision tree: no time horizon and no discounting."
    },
    paste0("Perspective: ",
           if (identical(s$perspective, "societal")) "societal" else "the payer's", "."),
    paste0("Willingness to pay: ", money(s$wtp), " per QALY."))
  add("The model", bullets(brief))
  for (part in .pex_slide_rows(tabs$base[c(1L, 2L, 4L, 5L, 7L, 8L)])) {
    add("Base-case results", table(part),
        note("Discounted; each strategy against the previous one on the efficiency frontier."))
  }
  add("What the results mean", bullets(sm$interpretation))
  add("Efficiency frontier", plot(function() pex_plot_frontier(res),
                                  "Costs and QALYs of each strategy, with the efficiency frontier"))
  if (!is.null(psa) && length(others)) {
    ce <- pex_ceac(psa, wtp = s$wtp)
    best <- ce[order(-ce$prob), , drop = FALSE][1L, ]
    add(paste0("Probabilistic analysis (", format(psa$n_sim, big.mark = ","), " samples)"),
        plot(function() pex_plot_ce_plane(psa, intervention, comp, s$wtp),
             paste("Cost-effectiveness plane of", intervention, "against", comp)),
        plot(function() pex_plot_ceac(pex_ceac(psa, .pex_wtp_grid(model, NULL, "pex_slides")),
                                      cur),
             "Cost-effectiveness acceptability curves"),
        note(paste0("At ", money(s$wtp), " per QALY, ", best$strategy, " is the most ",
                    "cost-effective in ", round(100 * best$prob), "% of the samples.")))
  }
  if (!is.null(dsa) && length(others)) {
    add(paste0("One-way sensitivity analysis: ", intervention, " against ", comp),
        plot(function() pex_plot_tornado(pex_tornado(dsa, intervention, comp), currency = cur),
             paste("Tornado diagram of the net monetary benefit of", intervention)))
  }
  if (!is.null(tabs$scenarios)) {
    for (part in .pex_slide_rows(tabs$scenarios)) {
      add(paste0("Scenario analyses: ", intervention, " against ", comp), table(part))
    }
  }
  kind <- c(markov = "a Markov cohort model", psm = "a partitioned survival model",
            decision_tree = "a decision tree", des = "a patient-level simulation")
  title <- list(main = model$name,
                sub = c(paste("Key results of", kind[[model$type]]),
                        paste0(format(Sys.Date(), "%d %B %Y"), ", made with PExEasy ",
                               .pex_version())))
  .pex_pptx(title, slides, model$name)
}

# A table in parts of at most 12 rows, one per slide.
.pex_slide_rows <- function(df, n = 12L) {
  if (nrow(df) == 0L) return(list())
  split(df, ceiling(seq_len(nrow(df)) / n))
}

# Inches as EMU, the unit of Office drawings (914,400 an inch).
.pex_emu <- function(inches) sprintf("%.0f", round(inches * 914400))

# The slide's title and a thin line under it.
.pex_pptx_title <- function(text) {
  c(.pex_pptx_text(2L, 0.6, 0.35, 12.1, 0.85, text, size = 28, bold = TRUE, color = "1F4E79"),
    .pex_pptx_rect(3L, 0.6, 1.22, 12.1, 0.03, "0072B2"))
}

# A text box of paragraphs.
.pex_pptx_text <- function(id, x, y, w, h, paras, size = 20, bold = FALSE, color = "1F2937",
                           bullets = FALSE, align = "l") {
  ppr <- if (bullets) {
    paste0("<a:pPr marL=\"342900\" indent=\"-342900\" algn=\"", align, "\">",
           "<a:spcBef><a:spcPts val=\"600\"/></a:spcBef><a:buFont typeface=\"Arial\"/>",
           "<a:buChar char=\"&#8226;\"/></a:pPr>")
  } else {
    paste0("<a:pPr algn=\"", align, "\"/>")
  }
  rpr <- paste0("<a:rPr lang=\"en-US\" sz=\"", round(100 * size), "\"",
                if (bold) " b=\"1\"", "><a:solidFill><a:srgbClr val=\"", color,
                "\"/></a:solidFill></a:rPr>")
  body <- paste0("<a:p>", ppr, "<a:r>", rpr, "<a:t>", .pex_docx_text(paras), "</a:t></a:r></a:p>",
                 collapse = "")
  paste0("<p:sp><p:nvSpPr><p:cNvPr id=\"", id, "\" name=\"Text ", id, "\"/>",
         "<p:cNvSpPr txBox=\"1\"/><p:nvPr/></p:nvSpPr><p:spPr>", .pex_pptx_xfrm(x, y, w, h),
         "<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:noFill/></p:spPr>",
         "<p:txBody><a:bodyPr wrap=\"square\" lIns=\"91440\" tIns=\"45720\" rIns=\"91440\" ",
         "bIns=\"45720\"><a:normAutofit/></a:bodyPr><a:lstStyle/>", body, "</p:txBody></p:sp>")
}

# A filled rectangle without an outline.
.pex_pptx_rect <- function(id, x, y, w, h, fill) {
  paste0("<p:sp><p:nvSpPr><p:cNvPr id=\"", id, "\" name=\"Line ", id, "\"/><p:cNvSpPr/>",
         "<p:nvPr/></p:nvSpPr><p:spPr>", .pex_pptx_xfrm(x, y, w, h),
         "<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:solidFill><a:srgbClr val=\"",
         fill, "\"/></a:solidFill><a:ln><a:noFill/></a:ln></p:spPr></p:sp>")
}

.pex_pptx_xfrm <- function(x, y, w, h, tag = "a:xfrm") {
  paste0("<", tag, "><a:off x=\"", .pex_emu(x), "\" y=\"", .pex_emu(y), "\"/><a:ext cx=\"",
         .pex_emu(w), "\" cy=\"", .pex_emu(h), "\"/></", tag, ">")
}

# A table: a dark header row, light bands, numbers aligned right; columns as
# wide as their longest text allows.
.pex_pptx_table <- function(id, x, y, w, df) {
  k <- ncol(df)
  text <- c(list(names(df)), lapply(seq_len(nrow(df)), \(i) vapply(df[i, ], as.character, "")))
  text <- lapply(text, \(r) ifelse(is.na(r), "", r))
  longest <- apply(do.call(rbind, lapply(text, nchar)), 2L, max)
  share <- pmax(longest, 6) / sum(pmax(longest, 6))
  size <- if (k > 6L) 1100L else 1300L
  row_h <- 0.42
  number <- vapply(seq_len(k), function(j) {
    v <- text[-1L]
    v <- vapply(v, `[`, "", j)
    any(nzchar(v)) && all(grepl("^-?[0-9.,]+$|^$", gsub("[^0-9.,-]|^-$", "", v)) |
                            !nzchar(v)) && j > 1L
  }, logical(1))
  cell <- function(t, header, right, band) {
    fill <- if (header) "1F4E79" else if (band) "EEF2F7" else "FFFFFF"
    color <- if (header) "FFFFFF" else "1F2937"
    run <- if (nzchar(t)) {
      paste0("<a:r><a:rPr lang=\"en-US\" sz=\"", size, "\"", if (header) " b=\"1\"",
             "><a:solidFill><a:srgbClr val=\"", color, "\"/></a:solidFill></a:rPr><a:t>",
             .pex_docx_text(t), "</a:t></a:r>")
    } else ""
    line <- function(tag) paste0("<a:", tag, " w=\"6350\"><a:solidFill><a:srgbClr ",
                                 "val=\"BFC7D1\"/></a:solidFill></a:", tag, ">")
    paste0("<a:tc><a:txBody><a:bodyPr/><a:lstStyle/><a:p><a:pPr algn=\"",
           if (right) "r" else "l", "\"/>", run, "<a:endParaRPr lang=\"en-US\" sz=\"", size,
           "\"/></a:p></a:txBody><a:tcPr marL=\"68580\" marR=\"68580\" marT=\"34290\" ",
           "marB=\"34290\" anchor=\"ctr\">", line("lnL"), line("lnR"), line("lnT"),
           line("lnB"), "<a:solidFill><a:srgbClr val=\"", fill, "\"/></a:solidFill></a:tcPr></a:tc>")
  }
  rows <- vapply(seq_along(text), function(i) {
    cells <- vapply(seq_len(k), \(j) cell(text[[i]][j], i == 1L, number[j], i %% 2L == 1L), "")
    paste0("<a:tr h=\"", .pex_emu(row_h), "\">", paste(cells, collapse = ""), "</a:tr>")
  }, "")
  grid <- paste0("<a:gridCol w=\"", .pex_emu(w * share), "\"/>", collapse = "")
  paste0("<p:graphicFrame><p:nvGraphicFramePr><p:cNvPr id=\"", id, "\" name=\"Table ", id,
         "\"/><p:cNvGraphicFramePr><a:graphicFrameLocks noGrp=\"1\"/></p:cNvGraphicFramePr>",
         "<p:nvPr/></p:nvGraphicFramePr>", .pex_pptx_xfrm(x, y, w, row_h * length(text), "p:xfrm"),
         "<a:graphic><a:graphicData uri=\"http://schemas.openxmlformats.org/drawingml/2006/",
         "table\"><a:tbl><a:tblPr firstRow=\"1\" bandRow=\"1\"/><a:tblGrid>", grid,
         "</a:tblGrid>", paste(rows, collapse = ""), "</a:tbl></a:graphicData></a:graphic>",
         "</p:graphicFrame>")
}

# A picture of relationship `rid`.
.pex_pptx_picture <- function(id, rid, x, y, w, h, alt) {
  paste0("<p:pic><p:nvPicPr><p:cNvPr id=\"", id, "\" name=\"Picture ", id, "\" descr=\"",
         .pex_docx_text(alt), "\"/><p:cNvPicPr><a:picLocks noChangeAspect=\"1\"/>",
         "</p:cNvPicPr><p:nvPr/></p:nvPicPr><p:blipFill><a:blip r:embed=\"", rid, "\"/>",
         "<a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr>",
         .pex_pptx_xfrm(x, y, w, h), "<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom>",
         "</p:spPr></p:pic>")
}

# A plot drawn into PNG bytes, `width` by `height` inches; a plot that fails
# shows its message.
.pex_plot_png <- function(draw, width, height) {
  path <- tempfile(fileext = ".png")
  on.exit(unlink(path))
  grDevices::png(path, width = width, height = height, units = "in", res = 150)
  tryCatch(draw(), error = function(e) {
    graphics::plot.new()
    graphics::text(0.5, 0.5, paste(strwrap(conditionMessage(e), 60), collapse = "\n"))
  }, finally = grDevices::dev.off())
  readBin(path, "raw", file.size(path))
}

# A slide's XML and its pictures: the title, then bullets, a table, or one or
# two plots side by side, and a note at the foot.
.pex_pptx_slide <- function(slide) {
  shapes <- .pex_pptx_title(slide$title)
  pictures <- list()
  id <- 3L
  plots <- Filter(\(it) it$kind == "plot", slide$items)
  for (it in slide$items) {
    id <- id + 1L
    shape <- switch(it$kind,
      bullets = .pex_pptx_text(id, 0.6, 1.5, 12.1, 5.4, it$lines, size = 20, bullets = TRUE),
      table = .pex_pptx_table(id, 0.6, 1.6, 12.1, it$df),
      note = .pex_pptx_text(id, 0.6, 6.55, 12.1, 0.6, it$text, size = 14, color = "4B5563"),
      plot = {
        k <- length(pictures) + 1L
        two <- length(plots) == 2L
        w <- if (two) 6 else 9
        h <- if (two) 4.5 else 5
        x <- if (two) 0.55 + (k - 1L) * 6.2 else (13.333 - w) / 2
        pictures[[k]] <- .pex_plot_png(it$draw, w, h)
        .pex_pptx_picture(id, paste0("rId", k + 1L), x, 1.45, w, h, it$alt)
      })
    shapes <- c(shapes, shape)
  }
  list(xml = .pex_pptx_sld(shapes), pictures = pictures)
}

.pex_pptx_ns <- paste0("xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\" ",
                       "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/",
                       "relationships\" xmlns:p=\"http://schemas.openxmlformats.org/",
                       "presentationml/2006/main\"")

.pex_pptx_group <- paste0("<p:nvGrpSpPr><p:cNvPr id=\"1\" name=\"\"/><p:cNvGrpSpPr/><p:nvPr/>",
                          "</p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x=\"0\" y=\"0\"/>",
                          "<a:ext cx=\"0\" cy=\"0\"/><a:chOff x=\"0\" y=\"0\"/>",
                          "<a:chExt cx=\"0\" cy=\"0\"/></a:xfrm></p:grpSpPr>")

.pex_pptx_sld <- function(shapes) {
  paste0(.pex_xml_head, "<p:sld ", .pex_pptx_ns, "><p:cSld><p:spTree>", .pex_pptx_group,
         paste(shapes, collapse = ""), "</p:spTree></p:cSld><p:clrMapOvr>",
         "<a:masterClrMapping/></p:clrMapOvr></p:sld>")
}

# The bytes of a presentation: a title slide and `slides`, 16:9, with one
# master, one blank layout and a plain theme.
.pex_pptx <- function(title, slides, doc_title) {
  first <- .pex_pptx_sld(c(
    .pex_pptx_rect(2L, 0.9, 2.35, 1.6, 0.08, "0072B2"),
    .pex_pptx_text(3L, 0.9, 2.55, 11.5, 1.6, title$main, size = 40, bold = TRUE,
                   color = "1F4E79"),
    .pex_pptx_text(4L, 0.9, 4.2, 11.5, 1.2, title$sub, size = 20, color = "4B5563")))
  built <- c(list(list(xml = first, pictures = list())), lapply(slides, .pex_pptx_slide))
  n <- length(built)
  rel <- "http://schemas.openxmlformats.org/officeDocument/2006/relationships/"
  ct <- "application/vnd.openxmlformats-officedocument.presentationml."
  parts <- list()
  media <- 0L
  slide_parts <- list()
  for (i in seq_len(n)) {
    rels <- paste0("<Relationship Id=\"rId1\" Type=\"", rel, "slideLayout\" ",
                   "Target=\"../slideLayouts/slideLayout1.xml\"/>")
    for (k in seq_along(built[[i]]$pictures)) {
      media <- media + 1L
      parts[[paste0("ppt/media/image", media, ".png")]] <- built[[i]]$pictures[[k]]
      rels <- paste0(rels, "<Relationship Id=\"rId", k + 1L, "\" Type=\"", rel, "image\" ",
                     "Target=\"../media/image", media, ".png\"/>")
    }
    slide_parts[[paste0("ppt/slides/slide", i, ".xml")]] <- built[[i]]$xml
    slide_parts[[paste0("ppt/slides/_rels/slide", i, ".xml.rels")]] <- paste0(
      .pex_xml_head, "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/",
      "relationships\">", rels, "</Relationships>")
  }
  types <- paste0(
    .pex_xml_head, "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/",
    "content-types\"><Default Extension=\"rels\" ContentType=\"application/",
    "vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ",
    "ContentType=\"application/xml\"/><Default Extension=\"png\" ContentType=\"image/png\"/>",
    "<Override PartName=\"/ppt/presentation.xml\" ContentType=\"", ct,
    "presentation.main+xml\"/><Override PartName=\"/ppt/slideMasters/slideMaster1.xml\" ",
    "ContentType=\"", ct, "slideMaster+xml\"/><Override PartName=\"/ppt/slideLayouts/",
    "slideLayout1.xml\" ContentType=\"", ct, "slideLayout+xml\"/><Override PartName=\"",
    "/ppt/theme/theme1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.",
    "theme+xml\"/>",
    paste0("<Override PartName=\"/ppt/slides/slide", seq_len(n), ".xml\" ContentType=\"", ct,
           "slide+xml\"/>", collapse = ""),
    "<Override PartName=\"/docProps/core.xml\" ContentType=\"application/",
    "vnd.openxmlformats-package.core-properties+xml\"/></Types>")
  rels_head <- paste0(.pex_xml_head, "<Relationships xmlns=\"http://schemas.openxmlformats.org/",
                      "package/2006/relationships\">")
  out <- list(
    "[Content_Types].xml" = types,
    "_rels/.rels" = paste0(
      rels_head, "<Relationship Id=\"rId1\" Type=\"", rel, "officeDocument\" ",
      "Target=\"ppt/presentation.xml\"/><Relationship Id=\"rId2\" Type=\"http://schemas.",
      "openxmlformats.org/package/2006/relationships/metadata/core-properties\" ",
      "Target=\"docProps/core.xml\"/></Relationships>"),
    "docProps/core.xml" = paste0(
      .pex_xml_head, "<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/",
      "package/2006/metadata/core-properties\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\" ",
      "xmlns:dcterms=\"http://purl.org/dc/terms/\" ",
      "xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\"><dc:title>",
      .pex_docx_text(doc_title), "</dc:title><dc:creator>PExEasy</dc:creator>",
      "<dcterms:created xsi:type=\"dcterms:W3CDTF\">",
      format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), "</dcterms:created>",
      "</cp:coreProperties>"),
    "ppt/presentation.xml" = paste0(
      .pex_xml_head, "<p:presentation ", .pex_pptx_ns, "><p:sldMasterIdLst>",
      "<p:sldMasterId id=\"2147483648\" r:id=\"rId1\"/></p:sldMasterIdLst><p:sldIdLst>",
      paste0("<p:sldId id=\"", 255L + seq_len(n), "\" r:id=\"rId", seq_len(n) + 2L, "\"/>",
             collapse = ""),
      "</p:sldIdLst><p:sldSz cx=\"12192000\" cy=\"6858000\"/>",
      "<p:notesSz cx=\"6858000\" cy=\"9144000\"/></p:presentation>"),
    "ppt/_rels/presentation.xml.rels" = paste0(
      rels_head, "<Relationship Id=\"rId1\" Type=\"", rel, "slideMaster\" ",
      "Target=\"slideMasters/slideMaster1.xml\"/><Relationship Id=\"rId2\" Type=\"", rel,
      "theme\" Target=\"theme/theme1.xml\"/>",
      paste0("<Relationship Id=\"rId", seq_len(n) + 2L, "\" Type=\"", rel, "slide\" ",
             "Target=\"slides/slide", seq_len(n), ".xml\"/>", collapse = ""),
      "</Relationships>"),
    "ppt/slideMasters/slideMaster1.xml" = paste0(
      .pex_xml_head, "<p:sldMaster ", .pex_pptx_ns, "><p:cSld><p:bg><p:bgPr><a:solidFill>",
      "<a:srgbClr val=\"FFFFFF\"/></a:solidFill><a:effectLst/></p:bgPr></p:bg><p:spTree>",
      .pex_pptx_group, "</p:spTree></p:cSld><p:clrMap bg1=\"lt1\" tx1=\"dk1\" bg2=\"lt2\" ",
      "tx2=\"dk2\" accent1=\"accent1\" accent2=\"accent2\" accent3=\"accent3\" ",
      "accent4=\"accent4\" accent5=\"accent5\" accent6=\"accent6\" hlink=\"hlink\" ",
      "folHlink=\"folHlink\"/><p:sldLayoutIdLst><p:sldLayoutId id=\"2147483649\" ",
      "r:id=\"rId1\"/></p:sldLayoutIdLst><p:txStyles><p:titleStyle><a:lvl1pPr><a:defRPr ",
      "sz=\"4000\"/></a:lvl1pPr></p:titleStyle><p:bodyStyle><a:lvl1pPr><a:defRPr ",
      "sz=\"2000\"/></a:lvl1pPr></p:bodyStyle><p:otherStyle><a:lvl1pPr><a:defRPr ",
      "sz=\"1800\"/></a:lvl1pPr></p:otherStyle></p:txStyles></p:sldMaster>"),
    "ppt/slideMasters/_rels/slideMaster1.xml.rels" = paste0(
      rels_head, "<Relationship Id=\"rId1\" Type=\"", rel, "slideLayout\" ",
      "Target=\"../slideLayouts/slideLayout1.xml\"/><Relationship Id=\"rId2\" Type=\"", rel,
      "theme\" Target=\"../theme/theme1.xml\"/></Relationships>"),
    "ppt/slideLayouts/slideLayout1.xml" = paste0(
      .pex_xml_head, "<p:sldLayout ", .pex_pptx_ns, " type=\"blank\" preserve=\"1\">",
      "<p:cSld name=\"Blank\"><p:spTree>", .pex_pptx_group, "</p:spTree></p:cSld>",
      "<p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>"),
    "ppt/slideLayouts/_rels/slideLayout1.xml.rels" = paste0(
      rels_head, "<Relationship Id=\"rId1\" Type=\"", rel, "slideMaster\" ",
      "Target=\"../slideMasters/slideMaster1.xml\"/></Relationships>"),
    "ppt/theme/theme1.xml" = .pex_pptx_theme)
  out <- c(out, slide_parts, parts)
  .pex_zip_raw(lapply(out, \(x) if (is.raw(x)) x else charToRaw(enc2utf8(x))))
}

# A plain theme: the palette's colors, Calibri, and the formats a theme must
# list.
.pex_pptx_theme <- local({
  fill <- "<a:solidFill><a:schemeClr val=\"phClr\"/></a:solidFill>"
  line <- function(w) paste0("<a:ln w=\"", w, "\">", fill, "</a:ln>")
  colors <- c(dk1 = "000000", lt1 = "FFFFFF", dk2 = "1F2937", lt2 = "F3F4F6",
              accent1 = "0072B2", accent2 = "E69F00", accent3 = "009E73", accent4 = "D55E00",
              accent5 = "CC79A7", accent6 = "56B4E9", hlink = "0563C1", folHlink = "954F72")
  font <- "<a:latin typeface=\"Calibri\"/><a:ea typeface=\"\"/><a:cs typeface=\"\"/>"
  paste0(
    .pex_xml_head,
    "<a:theme xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\" ",
    "name=\"PExEasy\"><a:themeElements><a:clrScheme name=\"PExEasy\">",
    paste0("<a:", names(colors), "><a:srgbClr val=\"", colors, "\"/></a:", names(colors), ">",
           collapse = ""),
    "</a:clrScheme><a:fontScheme name=\"PExEasy\"><a:majorFont>", font, "</a:majorFont>",
    "<a:minorFont>", font, "</a:minorFont></a:fontScheme><a:fmtScheme name=\"PExEasy\">",
    "<a:fillStyleLst>", strrep(fill, 3L), "</a:fillStyleLst><a:lnStyleLst>", line(6350),
    line(12700), line(19050), "</a:lnStyleLst><a:effectStyleLst>",
    strrep("<a:effectStyle><a:effectLst/></a:effectStyle>", 3L), "</a:effectStyleLst>",
    "<a:bgFillStyleLst>", strrep(fill, 3L), "</a:bgFillStyleLst></a:fmtScheme>",
    "</a:themeElements></a:theme>")
})
