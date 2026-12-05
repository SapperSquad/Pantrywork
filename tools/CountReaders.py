#!/usr/bin/env python3
"""How many recipes actually CONSUME each tag Pantrywork writes into?

    python tools/CountReaders.py                 # every tag the payload writes, ranked
    python tools/CountReaders.py c:flour c:dough # just these

WHY THIS EXISTS. "A tag nothing consumes is a no-op for players", so reader counts are
what justify a bridge, and they get quoted in the changelog and on the store pages. They
were being derived ad hoc, once, by hand - and two of them were wrong by a wide margin and
reached both live store pages at 0.11.0:

    c:flour      claimed 292 reader recipes, actually 94
    c:chocolates claimed  34, actually 5  (and the derived "61 recipes across two mods"
                 for the chocolate family was therefore 32)

No jar set in tools/work produces those numbers, and neither does any other plausible
definition - consuming-side only, item ids as well as tags, or the whole family unioned.
They were not measurements. Two other hand-derived counts in the same document, c:cream 36
and c:chocolatebar 27, reproduce here EXACTLY, which is how this tool was validated before
being believed: it agrees where the docs were right and disagrees where they were wrong.

DEFINITION, stated because the number is meaningless without it: a reader is a recipe file
whose CONSUMING side - every key except result/results/type/category/group - mentions the
tag. Advancement files (they carry both "criteria" and "parent") are excluded; they are not
recipes. One recipe reading a tag in three slots counts once, and --slots reports the slot
total separately, since those are different questions.

A tag is matched in BOTH reference forms - the object form {"tag": "c:flour"} and the
string form "#c:flour". The first cut matched only the object form, which silently read
ZERO for c:foods/flour when AnvilCraft plainly has two recipes on it; AnvilCraft's codec
takes "items": "#c:foods/flour". Caught 2026-12-05 by checking the tool against a count
cost-floors.json already stated. Sweeping every payload tag both ways moves seven of 111
on the modern leg (c:milk +4, c:foods/flour +2, and +1 each on c:foods/dough,
c:foods/raw_beef, c:foods/raw_chicken, c:foods/raw_fish, c:foods/raw_mutton) and NONE on
the Forge 1.20.1 leg. The published 94 and 32 are unaffected - they are the same both
ways - as are c:dough 132, c:crops/onion 120, c:cream 36 and c:chocolatebar 27.
"""
import argparse
import collections
import glob
import json
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_JARS = os.path.join(ROOT, "tools", "work", "jars")
NON_CONSUMING = ("result", "results", "type", "category", "group")


def load_recipes(jardir):
    out = []
    for jp in sorted(glob.glob(os.path.join(jardir, "*.jar"))):
        nm = os.path.basename(jp)
        try:
            z = zipfile.ZipFile(jp)
        except Exception:
            continue
        with z:
            for n in z.namelist():
                if not re.match(r"^data/[^/]+/recipes?/.+\.json$", n):
                    continue
                try:
                    d = json.loads(z.read(n).decode("utf-8", "replace"))
                except Exception:
                    continue
                if isinstance(d, dict) and "criteria" in d and "parent" in d:
                    continue
                if not isinstance(d, dict):
                    continue
                consuming = json.dumps({k: v for k, v in d.items()
                                        if k not in NON_CONSUMING})
                out.append((nm, consuming))
    return out


def payload_tags(ns="c"):
    """Every <ns> tag the shipped payload writes, base + gate overlays."""
    tags = set()
    for root in (os.path.join(ROOT, "src", "main", "resources"),
                 os.path.join(ROOT, "src", "generated", "resources")):
        for dirpath, _, files in os.walk(root):
            p = dirpath.replace("\\", "/")
            m = re.search(rf"/data/{ns}/tags/items?$", p)
            if not m:
                m = re.search(rf"/data/{ns}/tags/items?/(.+)$", p)
            if f"/data/{ns}/tags/item" not in p:
                continue
            base = p.split(f"/data/{ns}/tags/item", 1)[1].lstrip("s").lstrip("/")
            for f in files:
                if f.endswith(".json"):
                    leaf = (base + "/" + f[:-5]).strip("/")
                    tags.add(f"{ns}:{leaf}")
    return tags


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tags", nargs="*", help="tags to count; default = every tag the payload writes")
    ap.add_argument("--jars", default=DEFAULT_JARS)
    ap.add_argument("--slots", action="store_true", help="also report slot totals")
    ap.add_argument("--top", type=int, default=25)
    a = ap.parse_args()

    recipes = load_recipes(a.jars)
    print(f"{len(recipes)} recipes from {os.path.basename(a.jars)}\n")

    tags = a.tags or sorted(payload_tags())
    rows = []
    for t in tags:
        # BOTH reference forms: the object form {"tag": "c:flour"} and the string
        # form "#c:flour". Matching only the first silently missed AnvilCraft entirely.
        needles = (f'"{t}"', f'"#{t}"')
        hits = [(nm, sum(s.count(n) for n in needles)) for nm, s in recipes
                if any(n in s for n in needles)]
        if not hits and a.tags:
            rows.append((t, 0, 0, {}))
            continue
        if not hits:
            continue
        by = collections.Counter()
        for nm, c in hits:
            by[nm.split("-")[0].split("_")[0][:20]] += 1
        rows.append((t, len(hits), sum(c for _, c in hits), dict(by.most_common(3))))

    rows.sort(key=lambda r: -r[1])
    shown = rows if a.tags else rows[:a.top]
    w = max((len(r[0]) for r in shown), default=10)
    hdr = f"  {'tag':<{w}}  recipes" + ("   slots" if a.slots else "") + "   top readers"
    print(hdr)
    print("  " + "-" * (len(hdr) - 2))
    for t, r, s, by in shown:
        line = f"  {t:<{w}}  {r:>7}" + (f"   {s:>5}" if a.slots else "")
        print(line + f"   {by}")
    if not a.tags:
        print(f"\n  ({len(rows)} of the payload's tags have at least one reader; showing top {a.top})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
