"""Turn the first survey's comparison page into the bottom-up survey's page.

python3 -I update_page.py <stored page> <new page> <survey folder>
Reads areas.csv, master-features.csv and work/pool.csv of the survey folder
for the area tabs and the numbers in the text.
"""
import csv
import html
import os
import sys

src, dst, folder = sys.argv[1:4]
s = open(src, encoding="utf-8").read()


def rows(name):
    return list(csv.DictReader(open(os.path.join(folder, name), encoding="utf-8")))


areas = rows("areas.csv")
n_feat = len(rows("master-features.csv"))
n_tool_feat = len(rows("work/pool.csv"))
n_areas = len(areas)


def edit(old, new, count=1):
    global s
    assert s.count(old) == count, (old[:80], s.count(old))
    s = s.replace(old, new)


def edit_between(start, end, new):
    """Replace the text from start up to (not including) end."""
    global s
    i = s.index(start)
    j = s.index(end, i)
    s = s[:i] + new + s[j:]


edit("Health economic modelling tools: what each one does",
     "Health economic modeling tools: what each one documents")
edit("though many of the survey's cells could not be verified.</p>",
     "though a count says how much a tool documents as much as what it can do.</p>")

# Area tabs from the survey's areas.
tabs = ['    <button type="button" class="cmp-tab" data-area="All areas" aria-pressed="true">'
        'All areas</button>']
for a in areas:
    label = f"{a['letter']}. {a['area']}"
    tabs.append(f'    <button type="button" class="cmp-tab" data-area="{html.escape(label)}" '
                f'aria-pressed="false" title="{html.escape(a["description"])}">'
                f'{html.escape(a["area"])}</button>')
edit_between('    <button type="button" class="cmp-tab" data-area="All areas"', "  </div>",
             "\n".join(tabs) + "\n")

# Marks: Not documented replaces Not verified.
edit('<li><span class="cmp-swatch" style="background: var(--cds-chart-muted)"></span>Not verified</li>',
     '<li><span class="cmp-swatch" style="background: var(--cds-chart-muted)"></span>Not documented</li>')
edit('<li><span class="cmp-swatch st-unverified">?</span>Not verified</li>',
     '<li><span class="cmp-swatch st-unverified">?</span>Not documented</li>')
edit("""    'Not verified': { cls: 'st-unverified', glyph: '?' },""",
     """    'Not documented': { cls: 'st-unverified', glyph: '?' },
    'Not verified': { cls: 'st-unverified', glyph: '?' },""")
edit("cmpStatus['Not verified']", "cmpStatus['Not documented']")
edit("d.not_verified + ' not verified'", "d.not_verified + ' not documented'")
edit("description: 'How many features each tool has in full, in part, not, or not verified, "
     "in each area and in all areas.',",
     "description: 'How many features each tool has in full, in part, not, or not documented, "
     "in each area and in all areas.',")

# Card texts.
edit_between('<p class="cmp-sub">Bars count the features', "</p>",
             '<p class="cmp-sub">Bars count the features of the chosen area that each tool '
             "documents in full and in part; the gray part is features not found in the tool's "
             "documentation, which does not mean the tool lacks them. A tool with a large manual "
             "documents more features than a focused package that does fewer things, so the bars "
             "are not a ranking.")
edit("PExEasy's row is its own rating from its functions; every other row comes from the survey "
     "of 25 December 2026.",
     "PExEasy's row is its own rating from its code and documentation; every other row comes from "
     "the tool's own documentation, read on 26 December 2026.")
edit('<p class="cmp-sub">The features PExEasy lacks or has only in part, with the tools that have '
     'each in full.</p>',
     '<p class="cmp-sub">The features PExEasy lacks or has only in part, with the tools that '
     'document each in full, the most widely documented first.</p>')
edit("""    (rows) => rows.filter((r) => r.pexeasy !== 'Yes'),""",
     """    (rows) => rows.filter((r) => r.pexeasy !== 'Yes')
      .sort((a, b) => b.others_yes - a.others_yes || b.others_partial - a.others_partial),""")
edit('<p class="cmp-sub">Features PExEasy has in full that at most two of the 25 surveyed tools '
     'have in full.</p>',
     '<p class="cmp-sub">Features PExEasy has in full that at most two of the 26 surveyed tools '
     'document in full. A feature that no surveyed tool documents is not on the list, so the '
     'survey cannot show what PExEasy alone has.</p>')

# How the survey was made.
method = f"""  <details class="cmp-notes" id="method">
    <summary>How the survey was made, and its limits</summary>
    <p>This survey starts from the tools, not from PExEasy. On 26 December 2026, AI research agents read each of 26 tools' own documentation (manuals, help, reference pages, vignettes, release notes, official feature pages) and peer-reviewed papers about it, and listed every feature it documents, with its source and a quote: {n_tool_feat:,} features in all. Other agents merged features that describe the same capability into a master list of {n_feat} features in {n_areas} areas, leaving out general software capabilities and logging every merge and exclusion; only then was PExEasy rated against the list.</p>
    <p>A tool's cell is Yes when its documentation describes the feature, Partial when only in a limited form or with substantial manual work, programming or an add-on, No when its documentation says it does not have it, and Not documented otherwise, which means the feature was not found in the pages read, not that it is missing. A feature claimed only on marketing pages is Not documented, with a note. In R packages, Yes means a documented function, so the user still writes code.</p>
    <p>Limits: documentation is not behavior, and no tool but PExEasy was run. Rockwell's site refused automated access, so Arena's cells rest on older official documents and papers; hēRo3's user guide is behind a browser check and was not used; BaseCase's support site needs a login. General-purpose tools (Excel, the simulation platforms) can do much more with programming than their documentation of health economic features shows. A re-check of 52 randomly chosen features against their sources found none unsupported.</p>
    <p>PExEasy's row is a self-rating, made against the list by the assistant that built PExEasy, from its code and documentation, by the same rules; infectious disease and transmission models are left out on purpose. The protocol, the agents' briefs, every inventory, the merge log and a list of what a person can check by hand are kept with the survey (dev/surveys/tools-survey-2 in PExEasy's repository).</p>
  </details>
"""
edit_between('  <details class="cmp-notes" id="method">', "</div>\n\n<script>", method)
open(dst, "w", encoding="utf-8").write(s)
print(f"wrote {dst}: {n_areas} areas, {n_feat} features, {n_tool_feat} tool features")
