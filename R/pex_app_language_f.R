# Other languages for the app (D231): the menus, card titles, sections,
# buttons, dialog titles and tips are translated in the browser by pex-app.js,
# from the dictionary of their English texts in inst/pexeasy/www/pex-i18n.js.
# R's own texts (results, messages, notes, reports, methods) stay in English.

# The languages offered, by code, each named in its own language. pex-app.js
# and pex-i18n.js list the same codes.
.pex_languages <- c(en = "English", es = "Espa\u00f1ol", fr = "Fran\u00e7ais",
                    pt = "Portugu\u00eas")

# The list of languages at the top of the page. It has no id, so Shiny does
# not make it an input: pex-app.js keeps the choice in the browser.
.pex_language_switch <- function() {
  shiny::tags$select(
    class = "form-select form-select-sm pex-language", `aria-label` = "Language",
    title = "Language",
    lapply(names(.pex_languages),
           \(code) shiny::tags$option(value = code, .pex_languages[[code]])))
}
