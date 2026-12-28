# The mechanical steps of the second tools survey (PROTOCOL.md).
#
#   python3 -I build.py pool [inventory_dir]   copy the inventories here, pool
#                                              their features, draw the sample
#   python3 -I build.py build                  join the agents' mappings into the
#                                              merge log, exclusions and matrix
#
# Everything a person judged is in the agents' files under work/ and in the
# final CSV files; this script only joins and counts them.
import collections
import math
import csv
import glob
import json
import os
import random
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
INV = os.path.join(HERE, "inventories")
WORK = os.path.join(HERE, "work")
SEED = 20261226
# Inventoried by the omissions search and excluded at step 1 (tool-selection.md).
EXCLUDED = {"python", "matlab", "shiny"}
GROUPS = {
    "g1": ["model structures", "computing and performance"],
    "g2": ["inputs and parameters"],
    "g3": ["evidence and survival analysis", "budget impact and population", "other"],
    "g4": ["deterministic sensitivity", "probabilistic analysis", "value of information"],
    "g5": ["results and outcomes", "reporting and export"],
    "g6": ["interface and workflow", "collaboration, versioning and governance",
           "validation and quality assurance", "licensing, cost and support",
           "learning resources"],
}
AREA_GROUP = {a: g for g, areas in GROUPS.items() for a in areas}
MARKS = ["Yes", "Partial", "No", "Not documented"]


def read_csv(path):
    with open(path, encoding="utf-8", newline="") as h:
        return list(csv.DictReader(h))


def write_csv(path, rows, fields):
    with open(path, "w", encoding="utf-8", newline="") as h:
        w = csv.DictWriter(h, fieldnames=fields, extrasaction="ignore",
                           quoting=csv.QUOTE_NONNUMERIC, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)


def inventories():
    out = []
    for f in sorted(glob.glob(os.path.join(INV, "*.json"))):
        slug = os.path.basename(f)[:-5]
        if not slug.startswith("_"):
            out.append((slug, json.load(open(f, encoding="utf-8"))))
    return out


def clean(x):
    return str(x if x is not None else "").replace("\r", " ").replace("\n", " ").strip()


def pool(source=None):
    if source:
        os.makedirs(os.path.join(INV, "excluded"), exist_ok=True)
        for f in glob.glob(os.path.join(source, "*.json")):
            json.load(open(f, encoding="utf-8"))  # refuses a file that does not parse
            slug = os.path.basename(f)[:-5]
            shutil.copy(f, os.path.join(INV, "excluded") if slug in EXCLUDED else INV)
    os.makedirs(WORK, exist_ok=True)
    rows, limits, tools = [], [], []
    for slug, d in inventories():
        tools.append({"slug": slug, "tool": clean(d.get("tool", slug)),
                      "version": clean(d.get("version")), "kind": clean(d.get("kind")),
                      "licence_price": clean(d.get("licence_price")),
                      "platforms": clean(d.get("platforms")),
                      "maintainer": clean(d.get("maintainer")),
                      "date_read": clean(d.get("date_read")),
                      "n_features": len(d.get("features", [])),
                      "n_sources": len(d.get("sources", [])),
                      "n_limits": len(d.get("limits", [])),
                      "n_to_test": len(d.get("to_test", []))})
        for i, x in enumerate(d.get("features", []), 1):
            r = {k: clean(x.get(k)) for k in ("name", "description", "area", "how", "status",
                                              "source_url", "evidence")}
            r.update(key=f"{slug}:{i}", tool=slug, group=AREA_GROUP.get(r["area"], "g3"))
            rows.append(r)
        for i, x in enumerate(d.get("limits", []), 1):
            limits.append({"key": f"{slug}:L{i}", "tool": slug, "what": clean(x.get("what")),
                           "source_url": clean(x.get("source_url"))})
    write_csv(os.path.join(WORK, "pool.csv"), rows,
              ["key", "tool", "group", "area", "name", "description", "how", "status",
               "source_url", "evidence"])
    write_csv(os.path.join(WORK, "limits.csv"), limits, ["key", "tool", "what", "source_url"])
    write_csv(os.path.join(WORK, "tools.csv"), tools, list(tools[0].keys()))
    for g in GROUPS:
        write_csv(os.path.join(WORK, f"pool_{g}.csv"), [r for r in rows if r["group"] == g],
                  ["key", "area", "name", "description", "how", "status"])
    rng = random.Random(SEED)
    sample = []
    for t in tools:
        own = [r for r in rows if r["tool"] == t["slug"] and r["status"] != "marketing"]
        sample += rng.sample(own, min(2, len(own)))
    write_csv(os.path.join(WORK, "verify-sample.csv"), sample,
              ["key", "tool", "name", "description", "status", "source_url", "evidence"])
    by_group = collections.Counter(r["group"] for r in rows)
    print(f"{len(tools)} tools, {len(rows)} features, {len(limits)} limits, "
          f"{len(sample)} sampled; by group {dict(sorted(by_group.items()))}")


def build():
    pool_rows = {r["key"]: r for r in read_csv(os.path.join(WORK, "pool.csv"))}
    tools = read_csv(os.path.join(WORK, "tools.csv"))
    master = read_csv(os.path.join(HERE, "master-features.csv"))
    ids = [m["id"] for m in master]
    to_id = {r["local_id"]: r["id"] for r in read_csv(os.path.join(WORK, "reconcile.csv"))}
    problems = []
    merge_log, exclusions = [], []
    for g in GROUPS:
        for r in read_csv(os.path.join(WORK, f"map_{g}.csv")):
            p = pool_rows.get(r["key"])
            if p is None:
                problems.append(f"map_{g}: unknown key {r['key']}")
                continue
            if r["local_id"]:
                fid = to_id.get(r["local_id"])
                if fid not in ids:
                    problems.append(f"map_{g}: {r['key']} goes to {r['local_id']}, no master id")
                    continue
                merge_log.append({"master_id": fid, "tool": p["tool"], "key": p["key"],
                                  "tool_feature": p["name"], "status": p["status"],
                                  "how": p["how"], "source_url": p["source_url"],
                                  "evidence": p["evidence"], "link": "main", "words": ""})
            else:
                exclusions.append({"tool": p["tool"], "key": p["key"],
                                   "tool_feature": p["name"], "reason": r["excluded_reason"]})
    seen = collections.Counter([m["key"] for m in merge_log] + [e["key"] for e in exclusions])
    # Other capabilities that a bundled tool feature's own text names
    # (protocol deviation 3): each counts toward its tool's marks.
    main_of = {m["key"]: m["master_id"] for m in merge_log}
    for f in sorted(glob.glob(os.path.join(WORK, "also-covers-*.csv"))):
        for r in read_csv(f):
            if r["key"] not in main_of:
                problems.append(f"{os.path.basename(f)}: {r['key']} is not a mapped tool feature")
                continue
            if r["id"] not in ids:
                problems.append(f"{os.path.basename(f)}: unknown id {r['id']}")
                continue
            if r["id"] == main_of[r["key"]]:
                continue
            p = pool_rows[r["key"]]
            merge_log.append({"master_id": r["id"], "tool": p["tool"], "key": p["key"],
                              "tool_feature": p["name"], "status": p["status"],
                              "how": p["how"], "source_url": p["source_url"],
                              "evidence": p["evidence"], "link": "also",
                              "words": clean(r.get("words"))})
    missing = [k for k in pool_rows if seen[k] == 0]
    twice = [k for k, c in seen.items() if c > 1]
    if missing or twice:
        problems.append(f"{len(missing)} tool features unmapped, {len(twice)} mapped twice")
    limits = {r["key"]: r for r in read_csv(os.path.join(WORK, "limits.csv"))}
    lim_by = collections.defaultdict(list)
    for r in read_csv(os.path.join(WORK, "limits-map.csv")):
        if r["id"]:
            if r["id"] not in ids:
                problems.append(f"limits-map: unknown id {r['id']}")
                continue
            lim_by[(limits[r["key"]]["tool"], r["id"])].append(dict(r, **limits[r["key"]]))
    # Whether each add-on is part of the tool as surveyed (bundle-brief.md).
    part_of = {}
    for f in sorted(glob.glob(os.path.join(WORK, "addons-*.csv"))):
        for r in read_csv(f):
            part_of[r["key"]] = r["part_of_tool"].strip().lower()
    if part_of:
        unjudged = {m["key"] for m in merge_log if m["how"] == "add-on or companion"} - set(part_of)
        if unjudged:
            problems.append(f"{len(unjudged)} add-on features not judged: {sorted(unjudged)[:5]}")
    if problems:
        print("\n".join(problems))
        sys.exit(1)

    def counts_as(m):
        """The status a tool feature counts as (protocol, step 4): one that needs
        the user's own programming, or comes through an add-on that is not part
        of the tool as surveyed, counts as partial."""
        if m["status"] != "documented":
            return m["status"], ""
        if m["how"] == "user must program":
            return "partial", "needs the user's own programming"
        if m["how"] == "add-on or companion" and part_of.get(m["key"]) != "yes":
            return "partial", "through an add-on or companion outside the tool as surveyed"
        return "documented", ""

    for m in merge_log:
        m["counts_as"] = counts_as(m)[0]
        m["part_of_tool"] = part_of.get(m["key"], "") if m["how"] == "add-on or companion" else ""
    rank = {"documented": 0, "partial": 1, "marketing": 2}
    feats = collections.defaultdict(list)
    for m in merge_log:
        feats[(m["tool"], m["master_id"])].append(m)
    matrix = []
    for t in tools:
        for fid in ids:
            got = sorted(feats.get((t["slug"], fid), []),
                         key=lambda m: rank.get(m["counts_as"], 3))
            lim = lim_by.get((t["slug"], fid), [])
            absent = [x for x in lim if x["kind"] == "absent"]
            restricted = [x for x in lim if x["kind"] == "restricted"]
            row = {"tool": t["slug"], "master_id": fid, "source_url": "", "evidence": "",
                   "note": ""}
            if got and got[0]["counts_as"] in ("documented", "partial"):
                best = got[0]
                row.update(mark="Yes" if best["counts_as"] == "documented" else "Partial",
                           source_url=best["source_url"], evidence=best["evidence"])
                if best["counts_as"] == "partial":
                    row["note"] = (counts_as(best)[1]
                                   or "limited or needs manual work (see the tool feature)")
                if restricted:
                    row["note"] = ("restricted: " + restricted[0]["what"]).strip()
            elif absent:
                row.update(mark="No", source_url=absent[0]["source_url"],
                           evidence=absent[0]["what"], note="stated as a limit")
            elif restricted:
                row.update(mark="Partial", source_url=restricted[0]["source_url"],
                           evidence=restricted[0]["what"], note="only in a restricted form")
            else:
                row["mark"] = "Not documented"
                if got:
                    row.update(source_url=got[0]["source_url"], evidence=got[0]["evidence"],
                               note="claimed on marketing pages only")
            matrix.append(row)
    own = []
    for f in sorted(glob.glob(os.path.join(WORK, "pexeasy_*.csv"))):
        own += read_csv(f)
    if own:
        got = collections.Counter(r["master_id"] for r in own)
        bad = [r for r in own if r["mark"] not in ("Yes", "Partial", "No", "Out of scope")]
        if sorted(got) != sorted(ids) or max(got.values()) > 1 or bad:
            print(f"PExEasy's rows: {len(set(ids) - set(got))} ids missing, "
                  f"{sum(c > 1 for c in got.values())} twice, {len(bad)} bad marks")
            sys.exit(1)
        own.sort(key=lambda r: ids.index(r["master_id"]))
        write_csv(os.path.join(HERE, "pexeasy.csv"), own, ["master_id", "mark", "evidence", "note"])
        tools = [{"slug": "pexeasy"}] + tools
        matrix = [{"tool": "pexeasy", "master_id": r["master_id"], "mark": r["mark"],
                   "source_url": "", "evidence": r["evidence"], "note": r["note"]}
                  for r in own] + matrix
    write_csv(os.path.join(HERE, "merge-log.csv"), merge_log,
              ["master_id", "tool", "key", "tool_feature", "status", "how", "part_of_tool",
               "counts_as", "source_url", "evidence", "link", "words"])
    write_csv(os.path.join(HERE, "exclusions.csv"), exclusions,
              ["tool", "key", "tool_feature", "reason"])
    write_csv(os.path.join(HERE, "matrix.csv"), matrix,
              ["tool", "master_id", "mark", "source_url", "evidence", "note"])
    counts = collections.Counter((r["tool"], r["mark"]) for r in matrix)
    n_also = sum(m["link"] == "also" for m in merge_log)
    print(f"{len(ids)} master features; {len(merge_log) - n_also} tool features merged "
          f"(and {n_also} links of bundled features), {len(exclusions)} excluded; "
          f"matrix {len(matrix)} rows")
    for t in tools:
        print(f"  {t['slug']:22s}" + "  ".join(f"{m} {counts[(t['slug'], m)]}"
                                               for m in MARKS + ["Out of scope"]))


# Display names and groups of the tools, for the comparison page.
TOOLS = {
    "pexeasy": ("PExEasy", "PExEasy"),
    "treeage": ("TreeAge Pro Healthcare", "Commercial desktop"),
    "excel": ("Microsoft Excel (with VBA)", "Commercial desktop"),
    "risk_decisiontools": ("@RISK and DecisionTools Suite", "Excel add-in"),
    "crystal_ball": ("Oracle Crystal Ball", "Excel add-in"),
    "dice": ("DICE simulation (in Excel)", "Excel-based framework"),
    "simul8": ("Simul8", "General-purpose simulation"),
    "anylogic": ("AnyLogic", "General-purpose simulation"),
    "arena": ("Arena", "General-purpose simulation"),
    "amua": ("Amua", "Free desktop GUI"),
    "openmarkov": ("OpenMarkov", "Free desktop GUI"),
    "silverdecisions": ("SilverDecisions", "Free web GUI"),
    "hero3": ("hēRo3 (with hēRomod)", "Commercial web platform"),
    "basecase": ("BaseCase", "Commercial web platform"),
    "heemod": ("heemod", "R package"),
    "hesim": ("hesim", "R package"),
    "dampack": ("dampack", "R package"),
    "rdecision": ("rdecision", "R package"),
    "warden": ("WARDEN", "R package"),
    "simmer": ("simmer", "R package"),
    "voi": ("voi", "R package"),
    "survhe": ("survHE", "R package"),
    "flexsurv": ("flexsurv with flexsurvcure", "R package"),
    "bcea": ("BCEA and BCEAweb", "R package and web app"),
    "ipdfromkm": ("IPDfromKM", "R package and web app"),
    "savi": ("SAVI", "Free web app"),
    "darth": ("DARTH tools", "R packages and tutorials"),
}


def page_data():
    """The comparison page's datasets (dev/surveys/tools-survey-2/page/): features,
    tools, every tool's marks (survey) and PExEasy's."""
    master = read_csv(os.path.join(HERE, "master-features.csv"))
    areas = {a["letter"]: a["area"] for a in read_csv(os.path.join(HERE, "areas.csv"))}
    matrix = read_csv(os.path.join(HERE, "matrix.csv"))
    out = os.path.join(HERE, "page")
    os.makedirs(out, exist_ok=True)
    area_of = {m["id"]: f"{m['id'][0]}. {areas.get(m['id'][0], m['area'])}" for m in master}
    # The page joins the marks by the feature's name, so names must be unique.
    n_name = collections.Counter(m["feature"] for m in master)
    name_of = {m["id"]: m["feature"] + (f" ({m['id']})" if n_name[m["feature"]] > 1 else "")
               for m in master}
    write_csv(os.path.join(out, "features.csv"),
              [{"id": m["id"], "code": m["id"], "area": area_of[m["id"]],
                "feature": name_of[m["id"]]} for m in master], ["id", "code", "area", "feature"])
    slugs = ["pexeasy"] + sorted({r["tool"] for r in matrix} - {"pexeasy"},
                                 key=lambda s: list(TOOLS).index(s) if s in TOOLS else 999)
    write_csv(os.path.join(out, "tools.csv"),
              [{"tool": TOOLS.get(s, (s, ""))[0], "group": TOOLS.get(s, (s, "Other"))[1]}
               for s in slugs], ["tool", "group"])
    rows = [{"tool": TOOLS.get(r["tool"], (r["tool"],))[0], "area": area_of[r["master_id"]],
             "feature": name_of[r["master_id"]], "status": r["mark"],
             "source": r["source_url"], "note": (r["evidence"] + (" (" + r["note"] + ")"
                                                                   if r["note"] else "")).strip()}
            for r in matrix]
    fields = ["tool", "area", "feature", "status", "source", "note"]
    write_csv(os.path.join(out, "survey.csv"), [r for r in rows if r["tool"] != "PExEasy"], fields)
    write_csv(os.path.join(out, "pexeasy.csv"), [r for r in rows if r["tool"] == "PExEasy"], fields)
    print(f"page data: {len(master)} features, {len(slugs)} tools, {len(rows)} marks")


def results():
    """The tables of the results (results.md), computed from the matrix."""
    master = read_csv(os.path.join(HERE, "master-features.csv"))
    areas = read_csv(os.path.join(HERE, "areas.csv"))
    matrix = read_csv(os.path.join(HERE, "matrix.csv"))
    feat = {m["id"]: m for m in master}
    letters = [a["letter"] for a in areas]
    name = {s: TOOLS.get(s, (s,))[0] for s in {r["tool"] for r in matrix}}
    marks = collections.Counter((r["tool"], r["mark"]) for r in matrix)
    yes_area = collections.Counter((r["tool"], r["master_id"][0]) for r in matrix
                                   if r["mark"] == "Yes")
    tools = sorted({r["tool"] for r in matrix},
                   key=lambda t: (-marks[(t, "Yes")], -marks[(t, "Partial")], name[t]))
    n = len(master)
    out = ["# Results tables", "",
           "Generated by `build.py report` from `matrix.csv`, `master-features.csv` and "
           "`areas.csv`; do not edit by hand.", "",
           f"## Marks per tool ({n} master features)", "",
           "| Tool | Yes | Partial | No | Not documented | Out of scope | Yes or Partial |",
           "|---|---:|---:|---:|---:|---:|---:|"]
    for t in tools:
        y, p = marks[(t, "Yes")], marks[(t, "Partial")]
        label = f"**{name[t]}**" if t == "pexeasy" else name[t]
        out.append(f"| {label} | {y} | {p} | {marks[(t, 'No')]} | "
                   f"{marks[(t, 'Not documented')]} | {marks[(t, 'Out of scope')]} | "
                   f"{y + p} ({100 * (y + p) / n:.0f}%) |")
    per_area = collections.Counter(m["id"][0] for m in master)
    out += ["", "## Features marked Yes, per tool and area", "",
            "Columns are the areas (" + "; ".join(f"{a['letter']} {a['area']}" for a in areas)
            + "); the second row gives each area's number of master features.", "",
            "| Tool | " + " | ".join(letters) + " |",
            "|---|" + "---:|" * len(letters),
            "| *(features)* | " + " | ".join(str(per_area[x]) for x in letters) + " |"]
    for t in tools:
        label = f"**{name[t]}**" if t == "pexeasy" else name[t]
        out.append(f"| {label} | " + " | ".join(str(yes_area[(t, x)]) for x in letters) + " |")
    by_feat = collections.defaultdict(dict)
    for r in matrix:
        by_feat[r["master_id"]][r["tool"]] = r
    others = [t for t in tools if t != "pexeasy"]
    if "pexeasy" in tools:
        pex = {fid: by_feat[fid]["pexeasy"] for fid in by_feat}
        n_yes = {fid: sum(by_feat[fid][t]["mark"] == "Yes" for t in others) for fid in by_feat}
        out += ["", "## PExEasy's marks per area", "",
                "| Area | Features | Yes | Partial | No | Out of scope |",
                "|---|---:|---:|---:|---:|---:|"]
        for a in areas:
            ids = [fid for fid in pex if fid[0] == a["letter"]]
            c = collections.Counter(pex[f]["mark"] for f in ids)
            out.append(f"| {a['letter']}. {a['area']} | {len(ids)} | {c['Yes']} | "
                       f"{c['Partial']} | {c['No']} | {c['Out of scope']} |")
        rank = sorted(((n_yes[f], f) for f in pex if pex[f]["mark"] in ("No", "Partial")),
                      key=lambda x: (-x[0], x[1]))
        out += ["", "## Features PExEasy lacks or has in part, by how many other tools "
                "document them in full", "",
                "Only those documented in full by at least two other tools; the rest are in "
                "`matrix.csv`.", "",
                "| Id | Feature | PExEasy | Other tools with it in full |", "|---|---|---|---|"]
        for k, f in rank:
            if k < 2:
                break
            who = ", ".join(name[t] for t in others if by_feat[f][t]["mark"] == "Yes")
            out.append(f"| {f} | {feat[f]['feature']} | {pex[f]['mark']} | {k}: {who} |")
        rare = sorted((n_yes[f], f) for f in pex if pex[f]["mark"] == "Yes" and n_yes[f] <= 2)
        out += ["", "## Features PExEasy has in full that at most two other tools document "
                "in full", "", "| Id | Feature | Other tools with it in full |", "|---|---|---|"]
        for k, f in rare:
            who = ", ".join(name[t] for t in others if by_feat[f][t]["mark"] == "Yes") or "none"
            out.append(f"| {f} | {feat[f]['feature']} | {k}: {who} |")
    out += checks(matrix)
    out += updates()
    with open(os.path.join(HERE, "results.md"), "w", encoding="utf-8") as h:
        h.write("\n".join(out) + "\n")
    print(f"results.md: {len(tools)} tools, {n} features")


def updates():
    """PExEasy's marks after the snapshot (pexeasy-updates.csv): features built
    since it was rated, by the same brief, counted in no other table."""
    path = os.path.join(HERE, "pexeasy-updates.csv")
    if not os.path.exists(path):
        return []
    rows = read_csv(path)
    marks = {r["master_id"]: r["mark"] for r in read_csv(os.path.join(HERE, "pexeasy.csv"))}
    before = collections.Counter(marks.values())
    for r in rows:
        assert marks[r["master_id"]] == r["snapshot_mark"], r["master_id"]
        marks[r["master_id"]] = r["mark"]
    after = collections.Counter(marks.values())
    cats = ["Yes", "Partial", "No", "Out of scope"]
    out = ["## PExEasy after the snapshot", "",
           f"{len(rows)} features rated again after they were built (to "
           f"{max(r['date'] for r in rows)}); not counted in the tables above.", "",
           "| | " + " | ".join(cats) + " |", "|---|" + "---|" * len(cats),
           "| Snapshot | " + " | ".join(str(before[c]) for c in cats) + " |",
           "| With the updates | " + " | ".join(str(after[c]) for c in cats) + " |", "",
           "| Feature | Snapshot | Now | Date | Commit |", "|---|---|---|---|---|"]
    out += [f"| {r['master_id']} {r['feature']} | {r['snapshot_mark']} | {r['mark']} | "
            f"{r['date']} | {r['commit']} |" for r in rows]
    return out + [""]


def exact_ci(k, n, a=0.05):
    """The Clopper-Pearson interval of k successes in n, by bisection."""
    def cdf(x, p):
        return sum(math.comb(n, i) * p ** i * (1 - p) ** (n - i) for i in range(x + 1))

    def solve(ok):
        lo, hi = 0.0, 1.0
        for _ in range(100):
            mid = (lo + hi) / 2
            lo, hi = (lo, mid) if ok(mid) else (mid, hi)
        return (lo + hi) / 2
    lower = 0.0 if k == 0 else solve(lambda p: 1 - cdf(k - 1, p) >= a / 2)
    upper = 1.0 if k == n else solve(lambda p: cdf(k, p) <= a / 2)
    return lower, upper


def share(k, n):
    lo, hi = exact_ci(k, n)
    return f"{k} of {n} ({100 * k / n:.1f}%; 95% interval {100 * lo:.1f}% to {100 * hi:.1f}%)"


def checks(matrix):
    """The checks of deviation 6 (checks-brief.md), when their files exist: the
    verdicts, PExEasy's agreement with a blind second rating, and the tools'
    counts of Yes with the checks' rates applied to every tool."""
    files = ["sample-marks", "check-marks", "sample-not-documented", "check-not-documented",
             "sample-blind", "check-blind"]
    paths = {f: os.path.join(HERE, "work", f + ".csv") for f in files}
    if not all(os.path.exists(x) for x in paths.values()):
        return []
    d = {f: read_csv(x) for f, x in paths.items()}
    key = lambda r: (r.get("tool", ""), r["master_id"])
    for a, b in [("sample-marks", "check-marks"), ("sample-not-documented", "check-not-documented"),
                 ("sample-blind", "check-blind")]:
        assert [key(r) for r in d[a]] == [key(r) for r in d[b]], f"{b} does not follow {a}"
    out = ["## Checks of the results (deviation 6)", ""]
    # Check A
    pairs = list(zip(d["sample-marks"], d["check-marks"]))
    seen = [(s, c) for s, c in pairs if c["verdict"] != "page unavailable"]
    out += [f"Check A, {len(pairs)} sampled marks; {len(pairs) - len(seen)} pages unavailable.", "",
            "| Mark | Supported | In part | Not supported |", "|---|---|---|---|"]
    for m in ["Yes", "Partial", "No"]:
        v = collections.Counter(c["verdict"] for s, c in seen if s["mark"] == m)
        out.append(f"| {m} | {v['supports']} | {v['partly']} | {v['does not support']} |")
    v = collections.Counter(c["verdict"] for s, c in seen)
    out += ["", f"Supported: {share(v['supports'], len(seen))}. In part: "
            f"{share(v['partly'], len(seen))}. Not supported: "
            f"{share(v['does not support'], len(seen))}.", ""]
    # Check B
    nd = d["check-not-documented"]
    seen_b = [c for c in nd if c["verdict"] != "documentation unavailable"]
    vb = collections.Counter(c["verdict"] for c in seen_b)
    out += [f"Check B, {len(nd)} sampled Not documented marks; {len(nd) - len(seen_b)} "
            "documentation unavailable. Documented: " + share(vb["documented"], len(seen_b)) +
            ". Documented in part: " + share(vb["partly documented"], len(seen_b)) +
            ". Not found: " + share(vb["not found"], len(seen_b)) + ".", ""]
    # Check C
    first = {r["master_id"]: r["mark"] for r in read_csv(os.path.join(HERE, "pexeasy.csv"))}
    cats = ["Yes", "Partial", "No", "Out of scope"]
    pc = [(first[c["master_id"]], c["mark"], c["master_id"]) for c in d["check-blind"]]
    n = len(pc)
    agree = sum(a == b for a, b, _ in pc)
    ca = collections.Counter(a for a, _, _ in pc)
    cb = collections.Counter(b for _, b, _ in pc)
    pe = sum(ca[c] * cb[c] for c in cats) / n ** 2
    kappa = (agree / n - pe) / (1 - pe)
    out += [f"Check C, {n} features rated again blind. Agreement: {share(agree, n)}; "
            f"Cohen's kappa {kappa:.2f}.", "",
            "| First rating \\ blind rating | " + " | ".join(cats) + " |",
            "|---|" + "---|" * len(cats)]
    tab = collections.Counter((a, b) for a, b, _ in pc)
    for a in cats:
        out.append(f"| {a} | " + " | ".join(str(tab[(a, b)]) for b in cats) + " |")
    out += ["", "Differences: " + (", ".join(f"{i} ({a} first, {b} blind)" for a, b, i in pc
                                             if a != b) or "none") + ".", ""]
    # Robustness: the rates of checks A and B applied to every tool alike
    cnt = collections.defaultdict(collections.Counter)
    for r in matrix:
        cnt[r["tool"]][r["mark"]] += 1
    yes = collections.Counter(c["verdict"] for s, c in seen if s["mark"] == "Yes")
    n_yes = sum(yes.values())
    keep, to_part = yes["supports"] / n_yes, yes["partly"] / n_yes
    doc, part = vb["documented"] / len(seen_b), vb["partly documented"] / len(seen_b)
    doc_hi = exact_ci(vb["documented"], len(seen_b))[1]
    any_hi = exact_ci(vb["documented"] + vb["partly documented"], len(seen_b))[1]
    cases = [
        ("As surveyed", lambda c: (c["Yes"], c["Partial"])),
        ("Point estimates of checks A and B", lambda c: (
            c["Yes"] * keep + c["Not documented"] * doc,
            c["Partial"] + c["Yes"] * to_part + c["Not documented"] * part)),
        (f"No Yes lost; Not documented features documented at {100 * doc_hi:.1f}% and in part "
         f"up to {100 * any_hi:.1f}%", lambda c: (
            c["Yes"] + c["Not documented"] * doc_hi,
            c["Partial"] + c["Not documented"] * (any_hi - doc_hi))),
        (f"Extreme: {100 * any_hi:.1f}% of Not documented features counted in full",
         lambda c: (c["Yes"] + c["Not documented"] * any_hi, c["Partial"]))]
    out += ["Tools' counts with the rates of checks A and B applied to every tool alike "
            "(PExEasy's marks unchanged; the three highest counts of Yes):", "",
            "| Assumption | First | Second | Third |", "|---|---|---|---|"]
    for label, f in cases:
        row = []
        for t, c in cnt.items():
            y, p = (c["Yes"], c["Partial"]) if t == "pexeasy" else f(c)
            row.append((TOOLS.get(t, (t,))[0], y, p))
        row.sort(key=lambda x: -x[1])
        out.append(f"| {label} | " + " | ".join(f"{t}: {y:.0f} Yes, {y + p:.0f} with Partial"
                                                for t, y, p in row[:3]) + " |")
    return out + [""]


# Documentation the agents could not read, from their reports (26 December
# 2026); the inventories' to_test items say what to check instead.
ACCESS = [
    ("Arena", "rockwellautomation.com and its literature library refused automated access "
     "(HTTP 403): the inventory rests on Rockwell's conference papers (2002, 2003), the Arena "
     "Basic Edition User's Guide (2010) and peer-reviewed papers. Current version, editions and "
     "prices are unconfirmed."),
    ("hēRo3", "The user guide (support.heroapps.io, 84 articles) is behind a browser check and "
     "was not used: the inventory rests on heroapps.io, two public articles and the hēRomod and "
     "herosurv code repositories, so most platform features are marked marketing."),
    ("BaseCase", "support.basecase.com and Certara's support portal need a login."),
    ("TreeAge Pro", "The Zendesk knowledge base refused access (HTTP 403); 2027 R1 features "
     "appear only in its release note."),
    ("@RISK and DecisionTools Suite", "lumivero.com product pages refused access (HTTP 403); "
     "release notes 8.13 and 8.14 moved behind the Lumivero Community."),
    ("Microsoft Excel", "The Microsoft 365 business plan and Excel product pages refused "
     "automated access; consumer prices are recorded instead."),
    ("Oracle Crystal Ball", "No price is published."),
    ("Simul8, AnyLogic", "Prices are given on request only."),
    ("SilverDecisions", "The 2017 CEJOR paper (Springer, HTTP 503)."),
    ("OpenMarkov", "No release notes for version 0.4.3; the old wiki returns 404."),
    ("IPDfromKM", "No NEWS on CRAN; the in-app user guide downloads only inside a live session."),
    ("DICE simulation", "The Springer pages of Caro 2016 and Möller 2017 (HTTP 503), the "
     "SMDM course page (404) and pages that need JavaScript."),
    ("BCEA, voi", "Chapters 1 to 4 of the BCEA book and the voi companion book were not read."),
    ("DARTH tools", "The DES tutorial's code repository was not cloned; its paper was read."),
]


def to_test():
    out = ["# What a person can check by hand",
           "",
           "Generated by `build.py report` from the inventories, the matrix and PExEasy's "
           "marks. Each item says what to check and how; a free trial, a demo or a "
           "logged-in account usually settles it. The judgments the agents found hardest "
           "are in `work/agent-reports.md`.",
           "",
           "## 1. Documentation the agents could not read",
           ""]
    out += [f"- **{t}:** {w}" for t, w in ACCESS]
    out += ["", "## 2. Claims the agents could not confirm", ""]
    for slug, d in inventories():
        items = d.get("to_test", [])
        if not items:
            continue
        out += [f"### {clean(d.get('tool', slug))}", ""]
        for x in items:
            out.append(f"- **{clean(x.get('claim'))}** Why unconfirmed: "
                       f"{clean(x.get('why_unverified'))} How to check: {clean(x.get('how_to_test'))}")
        out.append("")
    return out + checked_sample() + marks_sample()


def checked_sample():
    """The re-checked features that the re-check could not confirm in full."""
    path = os.path.join(WORK, "verification.csv")
    if not os.path.exists(path):
        return []
    pool_rows = {r["key"]: r for r in read_csv(os.path.join(WORK, "pool.csv"))}
    rows = [r for r in read_csv(path) if r["verdict"] != "confirmed"]
    out = ["## 3. Re-checked features not confirmed in full", "",
           "From the re-check of a random sample of the extracted features (two per tool) "
           "against their sources by a separate agent. How to check: open the page and "
           "read whether it supports the whole description.", ""]
    for r in sorted(rows, key=lambda r: (r["verdict"], r["key"])):
        p = pool_rows[r["key"]]
        out.append(f"- **{TOOLS.get(p['tool'], (p['tool'],))[0]}, {clean(p['name'])}** "
                   f"({r['verdict']}): {clean(p['description'])} Note: {clean(r['note'])} "
                   f"Page: {r['checked_url']}")
    return out + [""]


def draw_samples(per_tool=2, n_pexeasy=30, n_blind=50, n_not_documented=52):
    """The random samples of the checks (seeded), written once to work/ so that
    to-test.md and the agents' checks use the same rows. A sample file that
    exists is kept, so that rerunning the build does not redraw it."""
    matrix = read_csv(os.path.join(HERE, "matrix.csv"))
    master = {m["id"]: m for m in read_csv(os.path.join(HERE, "master-features.csv"))}
    fields = ["tool", "master_id", "feature", "description", "mark", "source_url", "evidence"]

    def rows_of(picks):
        return [{"tool": r["tool"], "master_id": r["master_id"],
                 "feature": master[r["master_id"]]["feature"],
                 "description": master[r["master_id"]]["description"], "mark": r["mark"],
                 "source_url": r["source_url"], "evidence": r["evidence"]} for r in picks]

    path = os.path.join(WORK, "sample-marks.csv")
    if not os.path.exists(path):
        rng = random.Random(SEED)
        by_tool = collections.defaultdict(list)
        for r in matrix:
            if r["tool"] != "pexeasy":
                by_tool[r["tool"]].append(r)
        picks = []
        for tool in sorted(by_tool):
            have = [r for r in by_tool[tool] if r["mark"] in ("Yes", "Partial")]
            no = [r for r in by_tool[tool] if r["mark"] == "No"]
            picks += rng.sample(have, min(per_tool, len(have))) + rng.sample(no, min(1, len(no)))
        write_csv(path, rows_of(picks), fields)
    path = os.path.join(WORK, "sample-pexeasy.csv")
    if not os.path.exists(path):
        rng = random.Random(SEED + 1)
        own = [r for r in matrix if r["tool"] == "pexeasy"]
        write_csv(path, rows_of(sorted(rng.sample(own, min(n_pexeasy, len(own))),
                                       key=lambda r: r["master_id"])), fields)
    path = os.path.join(WORK, "sample-not-documented.csv")
    if not os.path.exists(path):
        rng = random.Random(SEED + 2)
        by_tool = collections.defaultdict(list)
        for r in matrix:
            if r["tool"] != "pexeasy" and r["mark"] == "Not documented":
                by_tool[r["tool"]].append(r)
        picks = [p for tool in sorted(by_tool)
                 for p in rng.sample(by_tool[tool], n_not_documented // len(by_tool))]
        write_csv(path, rows_of(picks), fields)
    path = os.path.join(WORK, "sample-blind.csv")
    if not os.path.exists(path):
        rng = random.Random(SEED + 3)
        ids = sorted(rng.sample(sorted(master), n_blind))
        write_csv(path, [{"master_id": i, "feature": master[i]["feature"],
                          "description": master[i]["description"]} for i in ids],
                  ["master_id", "feature", "description"])


def marks_sample(per_tool=2, n_pexeasy=30):
    """A random sample of the marks, for a person to check against the sources."""
    path = os.path.join(HERE, "matrix.csv")
    if not os.path.exists(path):
        return []
    draw_samples()
    name = {m["id"]: m for m in read_csv(os.path.join(HERE, "master-features.csv"))}
    matrix = read_csv(path)
    out = ["## 4. A random sample of the tools' marks", "",
           f"{per_tool} marks of Yes or Partial per tool, and one No where a tool has any, "
           f"drawn with seed {SEED}. How to check: open the source and read whether it shows "
           "that the tool has the master feature as described (for No, that it lacks it).", ""]
    for r in read_csv(os.path.join(WORK, "sample-marks.csv")):
        out.append(f"- **{TOOLS.get(r['tool'], (r['tool'],))[0]}: {r['feature']}** "
                   f"({r['master_id']}, {r['mark']}). {clean(r['description'])} Evidence: "
                   f"{clean(r['evidence'])} Source: {r['source_url']}")
    own = read_csv(os.path.join(WORK, "sample-pexeasy.csv"))
    if own:
        out += ["", "## 5. A random sample of PExEasy's marks", "",
                f"{n_pexeasy} of PExEasy's marks, drawn with seed {SEED}. PExEasy's marks are "
                "self-assessments; how to check: find the function or app page the evidence "
                "names and try the feature (for No, look for it).", ""]
        notes = {r["master_id"]: r["note"] for r in matrix if r["tool"] == "pexeasy"}
        for r in own:
            out.append(f"- **{r['feature']}** ({r['master_id']}, {r['mark']}). "
                       f"{clean(r['description'])} Evidence: {clean(r['evidence'])}"
                       + (f" Note: {clean(notes[r['master_id']])}" if notes.get(r["master_id"])
                          else ""))
    return out + [""]


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "pool":
        pool(sys.argv[2] if len(sys.argv) > 2 else None)
    elif len(sys.argv) > 1 and sys.argv[1] == "build":
        build()
    elif len(sys.argv) > 1 and sys.argv[1] == "report":
        with open(os.path.join(HERE, "to-test.md"), "w", encoding="utf-8") as h:
            h.write("\n".join(to_test()) + "\n")
        if os.path.exists(os.path.join(HERE, "matrix.csv")):
            page_data()
            results()
    else:
        print(__doc__ or "usage: build.py pool [dir] | build")
