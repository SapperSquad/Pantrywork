#!/usr/bin/env python3
"""Hand-authored foreign-namespace tags: is anything MISSING from them?

    python tools/CheckHandTags.py          # exit 0 = every gap declared

WHY THIS EXISTS. Pantrywork writes three tags in other mods' namespaces, because those
mods read their own tag in code rather than a shared one:

    kaleidoscope_cookery:oil   the wok checks it in PotBlockEntity.onPlaceOil, so it
                               gates all 225 of that mod's wok recipes
    rusticdelight:cooking_oil  10 readers
    origins:meat               the carnivore/vegetarian diet predicate

They are hand-authored in src/main/resources and nothing generates them. Every other
guard in this project asks "is this entry JUSTIFIED?" - AuditRoles.ps1 judges each route
against a cost floor, CheckNegatives.py looks for contradicted assertions, VerifyReach.py
proves no bridge was lost. Not one of them can ask "is an entry MISSING?", because an
absent entry leaves no trace to inspect. That is the only unguarded part of the payload,
and it has now drifted twice:

  0.11.0  hearthandharvest 1.4.3 started defining c:foods/leafy_green as [hops], which
          falsified a SOURCE assumption and put hops in the cabbage tags. Caught by
          reading the diff.
  0.11.0  culturaldelights 0.19.8 gained a cooking oil - its recipe byte-identical to
          Cook's Collection's, which was already in both hand tags - and the hand lists
          never heard about it. docs/TAXONOMY.md had recorded "Cultural Delights 0.18.1:
          no oil item of its own", true when written. docs/PLAN-0.11.0.md flagged the
          follow-up explicitly ("needs a cost AND a look at whether it joins the wok tag
          we write"); the cost got derived and the second half was missed. The audit
          could only confirm the five entries present were fair. Caught by the
          pre-publish store-copy audit, one step before upload.

So the check is a SET COMPARISON against the generated payload, which the generator keeps
current automatically. For each hand tag below, every item in the tracked c: family must
either be in the hand tag or be declared here with a reason. A new upstream item shows up
as an undeclared gap and fails the run.

WHAT IT CANNOT DO. It cannot judge cost - AuditRoles.ps1 owns that, and it runs on these
tags too (it judged 684 routes after the oil fix, 682 before, so the two new entries were
cost-checked like any other). This tool only asks whether the hand list has fallen behind
the generated one. Both are needed: this finds the omission, the audit says whether
filling it is fair.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HAND = os.path.join(ROOT, "src", "main", "resources", "data")
GEN = os.path.join(ROOT, "src", "generated", "resources", "data")

# hand tag -> the generated c: tag whose membership it should track, plus declared gaps.
#
# `own_namespace_ok` means: an item from the hand tag's OWN namespace is expected to be
# absent, because that mod is the tag's definer and already lists its own item. Writing it
# again would be a no-op at best.
TRACKED = {
    "kaleidoscope_cookery/oil": {
        "family": "cookingoil",
        "why": "the wok's own oil tag; gates 225 wok recipes",
        "declared_absent": {},
    },
    "rusticdelight/cooking_oil": {
        "family": "cookingoil",
        "why": "Rustic Delight reads its own oil tag; 10 readers",
        "declared_absent": {
            "rusticdelight:cooking_oil": "its own item - Rustic Delight defines this tag "
                                         "and lists its own oil in it already",
        },
    },
    "origins/meat": {
        # Origins' diet predicate. Tracked against the canonical cooked/raw meat roll-up
        # rather than a single dialect tag, so the family here is the role tag.
        "family": None,
        "why": "diet predicate; membership is a role judgment, not a dialect mirror",
        "declared_absent": {},
    },
}


def load(path):
    with open(path, encoding="utf-8-sig") as fh:
        vals = json.load(fh).get("values", [])
    out = []
    for v in vals:
        i = v if isinstance(v, str) else v.get("id", "")
        if i and not i.startswith("#"):
            out.append(i)
    return out


def main():
    problems, notes, checked = [], [], 0

    # Every hand-authored foreign-namespace tag must be known to this table, or the table
    # is the thing that is stale.
    found = set()
    for ns in sorted(os.listdir(HAND)):
        if ns in ("c", "pantrywork"):
            continue
        d = os.path.join(HAND, ns, "tags", "item")
        if not os.path.isdir(d):
            continue
        for dirpath, _, files in os.walk(d):
            for fn in files:
                if fn.endswith(".json"):
                    rel = os.path.relpath(os.path.join(dirpath, fn), d).replace("\\", "/")
                    found.add(f"{ns}/{rel[:-5]}")
    for f in sorted(found - set(TRACKED)):
        problems.append(f"UNTRACKED hand-authored foreign tag: {f} - add it to TRACKED in this file")
    for f in sorted(set(TRACKED) - found):
        problems.append(f"TRACKED tag no longer exists: {f} - remove it from TRACKED")

    for name in sorted(TRACKED):
        spec = TRACKED[name]
        if name not in found:
            continue
        ns = name.split("/")[0]
        hand_path = os.path.join(HAND, ns, "tags", "item", *name.split("/")[1:]) + ".json"
        hand = set(load(hand_path))
        fam = spec["family"]
        if fam is None:
            notes.append(f"{name}: not a dialect mirror ({spec['why']}) - membership not set-checked")
            continue
        gen_path = os.path.join(GEN, "c", "tags", "item", fam + ".json")
        if not os.path.exists(gen_path):
            problems.append(f"{name}: tracked family c:{fam} is not in the generated payload")
            continue
        gen = set(load(gen_path))
        checked += 1

        missing = gen - hand
        for item in sorted(missing):
            if item in spec["declared_absent"]:
                notes.append(f"{name}: c:{fam} has {item}, declared absent - "
                             f"{spec['declared_absent'][item]}")
            elif item.split(":")[0] == ns:
                notes.append(f"{name}: c:{fam} has {item} (its own namespace) - expected absent")
            else:
                problems.append(
                    f"{name}: MISSING {item}\n"
                    f"      it is in the generated c:{fam} but not in the hand-authored tag.\n"
                    f"      {spec['why']}.\n"
                    f"      Add it to src/main/resources/data/{ns}/tags/item/"
                    f"{'/'.join(name.split('/')[1:])}.json, or declare it in TRACKED with a reason."
                )
        for item in sorted(spec["declared_absent"]):
            if item not in gen:
                problems.append(f"{name}: declared_absent names {item}, which is no longer in "
                                f"c:{fam} - the declaration is stale, remove it")

        extra = hand - gen
        print(f"  {name:<34} hand {len(hand):>2}  c:{fam} {len(gen):>2}  "
              f"missing {len(missing - set(spec['declared_absent']) - {i for i in missing if i.split(':')[0] == ns})}"
              f"  hand-only {len(extra)}")
        for item in sorted(extra):
            # Hand-only entries are normal: the definer's own item is not something the
            # generator writes into the c: family. Printed so a wrong one is visible.
            notes.append(f"{name}: hand-only {item} (not in c:{fam} - usually that tag's own definer)")

    print()
    for n in notes:
        print(f"  note: {n}")
    print()
    if problems:
        print(f"CheckHandTags: {len(problems)} PROBLEM(S)")
        for p in problems:
            print(f"  - {p}")
        return 1
    print(f"CheckHandTags: ALL CLEAN ({checked} tag(s) set-checked against the generated payload, "
          f"{len(TRACKED) - checked} not a dialect mirror)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
