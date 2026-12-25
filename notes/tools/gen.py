import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from data_meta import AREAS, FEATURES, TOOLS  # noqa: E402
from data_status_2 import S  # noqa: E402

OUT_CSV = os.path.join(HERE, "..", "tools-comparison.csv")
OUT_MD = os.path.join(HERE, "..", "tools-comparison.md")
REPORT_TEXT = os.path.join(HERE, "report_text.py")

STATUS = {"Y": "Yes", "P": "Partial", "N": "No", "?": "Not verified"}
FEAT_IDS = [f[0] for f in FEATURES]
FEAT = {f[0]: f for f in FEATURES}

# ---- validate
problems = []
for t in TOOLS:
    data = S.get(t["key"])
    if data is None:
        problems.append("no data for " + t["key"])
        continue
    for fid, (code, src, note) in data.items():
        if fid not in FEAT:
            problems.append(f"{t['key']}: unknown feature {fid}")
        if code not in STATUS:
            problems.append(f"{t['key']} {fid}: bad code {code}")
        if code != "?" and not src.startswith("http"):
            problems.append(f"{t['key']} {fid}: missing source")
        if code == "?" and src:
            problems.append(f"{t['key']} {fid}: Not verified with a source")
        if "\n" in note or "," in note and False:
            pass
if problems:
    print("\n".join(problems))
    sys.exit(1)


def cell(tkey, fid):
    return S[tkey].get(fid, ("?", "", ""))


# ---- CSV
with open(OUT_CSV, "w", newline="", encoding="utf-8") as fh:
    w = csv.writer(fh, quoting=csv.QUOTE_MINIMAL, lineterminator="\n")
    w.writerow(["tool", "area", "feature", "status", "source", "note"])
    for t in TOOLS:
        for fid in FEAT_IDS:
            code, src, note = cell(t["key"], fid)
            w.writerow([t["name"], AREAS[fid[0]], FEAT[fid][2], STATUS[code], src, note])

# ---- Markdown pieces
exec(open(REPORT_TEXT, encoding="utf-8").read())  # defines HEAD, METHOD, CAVEATS, OUTSCOPE


def md_table(area):
    fids = [f for f in FEAT_IDS if f[0] == area]
    head = "| Tool | " + " | ".join(FEAT[f][1] for f in fids) + " |"
    sep = "|---|" + "|".join(":-:" for _ in fids) + "|"
    rows = [head, sep]
    for t in TOOLS:
        cells = []
        for f in fids:
            code = cell(t["key"], f)[0]
            cells.append(code)
        rows.append("| " + t["row"] + " | " + " | ".join(cells) + " |")
    key = "Key: " + "; ".join(f"**{FEAT[f][1]}** {FEAT[f][2]}" for f in fids) + "."
    return "\n".join(rows) + "\n\n" + key + "\n"


def profiles():
    out = []
    for i, t in enumerate(TOOLS, 1):
        out.append(f"**{i}. {t['name']}** ({t['group']}). Version checked: {t['version']}.\n")
        out.append(f"- License and price: {t['license']}")
        out.append(f"- Platform: {t['platform']}")
        out.append(f"- Interface: {t['interface']}")
        out.append(f"- Model types: {t['models']}")
        out.append(f"- Main documentation: <{t['docs']}>\n")
    return "\n".join(out)


def counts():
    rows = ["| Tool | Yes | Partial | No | Not verified |", "|---|--:|--:|--:|--:|"]
    for t in TOOLS:
        c = {"Y": 0, "P": 0, "N": 0, "?": 0}
        for f in FEAT_IDS:
            c[cell(t["key"], f)[0]] += 1
        rows.append(f"| {t['row']} | {c['Y']} | {c['P']} | {c['N']} | {c['?']} |")
    return "\n".join(rows) + "\n"


area_titles = {
    "A": "### A. Model structures\n",
    "B": "### B. Inputs and evidence\n",
    "C": "### C. Analyses\n",
    "D": "### D. Outputs and reporting\n",
    "E": "### E. Interface and practicalities\n",
}

parts = [HEAD, METHOD, "## 2. Tool profiles\n", profiles(), MATRIX_INTRO]
for a in "ABCDE":
    parts.append(area_titles[a])
    parts.append(md_table(a))
parts.append(COUNTS_INTRO)
parts.append(counts())
parts.append(CAVEATS)
parts.append(OUTSCOPE)

with open(OUT_MD, "w", encoding="utf-8") as fh:
    fh.write("\n".join(parts).rstrip() + "\n")

print("tools:", len(TOOLS), "features:", len(FEATURES), "rows:", len(TOOLS) * len(FEATURES))
