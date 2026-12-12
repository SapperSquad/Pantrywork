#!/usr/bin/env python
"""Verify the staged release jars against the source tree and against each other.

WHY THIS EXISTS
---------------
Every release so far has done this by hand and recorded the result as prose in CLAUDE.md
("151 payload files each, 0 missing / 0 extra / 0 differing, no gametest classes, authors
SapperSquad, 24 optional AFTER deps..."). That is the right set of checks and the wrong place
for them: a hand pass is re-derived from scratch each time, cannot be re-run after a late
rebuild, and has no way to fail. 0.11.0 ships FIVE legs from one payload, which is four
opportunities for them to disagree.

WHAT IT PROVES, and why each one is here rather than trusted:

1. ONE PAYLOAD, FIVE JARS. The whole design is that every loader gets the same data. The
   modern/26.x jars must be byte-identical to each other and to the source tree over the
   payload, minus exactly the two dev-only paths `-Prelease` strips. A jar silently missing
   `pack.mcmeta` or a `pantrywork_gate_*` directory loses every gated entry and boots clean.

2. THE FORGE LEG IS A DIFFERENT DIALECT, DELIBERATELY. 1.20.1 wants `data/<ns>/tags/items/`
   (plural) and `forge:`; 1.21 wants `tags/item/` (singular) and `c:`. Shipping the wrong one
   loads fine and does nothing - that failure is mutation-proven in the Forge suite, which goes
   39 failed / 11 passed when the dialect is swapped. So this refuses a forge jar carrying the
   singular path, and refuses a modern jar carrying the plural one.

3. NO DEV-ONLY CONTENT. The test recipe is live tooling for the crafter suites and the gametest
   classes and arena template are test scaffolding. CLAUDE.md has carried "REMOVE before any
   release" about the recipe since 0.1.0, which is the kind of instruction that gets forgotten
   exactly once.

4. THE DECLARED VERSION, PER LEG, FROM THE LOADER'S OWN METADATA FILE. `mod_version` in
   gradle.properties is a separate edit from the `-Version` passed to publish.ps1, and a jar
   built at the wrong version uploads and installs silently. publish.ps1 checks this too; by
   then the jars are already staged.

5. THE ONLY AUTHOR IS SapperSquad, AND NO JAR CARRIES AN EMAIL ADDRESS. Standing policy.
   This is deliberately written as a POSITIVE check - "authors is exactly SapperSquad, and no
   entry anywhere in the archive contains an email-shaped string" - rather than as a search for
   the names being kept out. A checker that has to be handed the private strings has to store
   them, print them on failure, and name them in whatever command line invokes it, which
   defeats the policy it is enforcing. It greps every entry, not just the metadata, because a
   stray string in any resource ships just as far.

USAGE
    python -I tools/CheckReleaseJars.py                 # build/libs, version from gradle.properties
    python -I tools/CheckReleaseJars.py dist/0.11.0
    python -I tools/CheckReleaseJars.py build/libs 0.11.0
Exit 1 on any mismatch. Reads only; stages nothing.
"""
import hashlib
import json
import os
import re
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

# (classifier, metadata file, dialect, label, expected food-mod roster size)
#
# The roster size is the count of OPTIONAL/AFTER dependencies that are food mods - platform ids
# excluded. It is a shipped claim, not a detail: tools/GenPromo.java throws if FOOD_MOD_COUNT
# disagrees with gallery 4's roster, and the store copy states it in prose. 0.11.0 moved it from
# 24 to 25 on 1.21.1 and 21 to 22 on Forge (D2, AnvilCraft) and NEITHER template had been
# updated - both jars still claimed the old count while the payload bridged six AnvilCraft items.
# None is expected on 26.x: AnvilCraft's newest 26.x builds are alpha snapshots, not releases.
# 0.13.0 moved 25 -> 27 on 1.21.1 (My Nether's Delight, Twilight Forest) and 22 -> 23 on Forge
# (My Nether's Delight only - no Twilight Forest 1.20.1 jar is in tools/work/jars-1201). The 26.x
# count deliberately stays 12: the shared modern payload DOES carry both mods' entries on that leg
# and they are all required=false, so a 26.x pack that has them resolves them - but no 26.x build
# of either has been MEASURED, and a roster number is a shipped claim. Hearty Delight is in neither
# list on purpose: it contributes nothing to the payload and ships as tested compat.
# The Fabric jars declare no food mods at all (only fabricloader, fabric-api and minecraft),
# which is how they have always shipped.
LEGS = [
    ("",               "META-INF/neoforge.mods.toml", "modern", "neoforge 1.21.1", 27),
    ("fabric",         "fabric.mod.json",             "modern", "fabric 1.21.x", 0),
    ("fabric-mc26",    "fabric.mod.json",             "modern", "fabric 26.x", 0),
    ("neoforge-mc26",  "META-INF/neoforge.mods.toml", "modern", "neoforge 26.x", 12),
    ("forge-mc1201",   "META-INF/mods.toml",          "forge1201", "forge 1.20.1", 23),
]
PLATFORM_IDS = {"minecraft", "neoforge", "forge", "fabricloader", "fabric-api", "java"}

# Exactly what `-Prelease` strips (build.gradle processResources / fabricPayload / neoJar26).
DEV_ONLY = ("data/pantrywork/recipe/test/", "data/pantrywork/structure/")

FORBIDDEN = ("com/pantrywork/gametest/",)

# An email-shaped string in a shipped jar is a policy failure by default. Nothing in the
# payload has ever needed one; if an upstream dependency legitimately embeds a contact
# address, add it here with a reason rather than loosening the pattern.
EMAIL = __import__("re").compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+[.][A-Za-z]{2,}")
ALLOWED_EMAILS = ()


def payload_entries(z):
    """-> {name: sha1} for everything that IS the shipped data payload."""
    out = {}
    for n in z.namelist():
        if n.endswith("/"):
            continue
        if n.startswith("data/") or n == "pack.mcmeta" or n.startswith("pantrywork_gate_"):
            out[n] = hashlib.sha1(z.read(n)).hexdigest()
    return out


def src_payload(dialect):
    """The same set, read off disk, so a jar can be compared to its own source."""
    out = {}
    if dialect == "forge1201":
        roots = [(os.path.join(ROOT, "src", "generated", "forge1201"), "")]
    else:
        roots = [(os.path.join(ROOT, "src", "main", "resources"), ""),
                 (os.path.join(ROOT, "src", "generated", "resources"), "")]
    for base, _pfx in roots:
        if not os.path.isdir(base):
            continue
        for d, _dirs, files in os.walk(base):
            for f in files:
                p = os.path.join(d, f)
                rel = os.path.relpath(p, base).replace("\\", "/")
                if not (rel.startswith("data/") or rel == "pack.mcmeta"
                        or rel.startswith("pantrywork_gate_")):
                    continue
                if any(rel.startswith(x) for x in DEV_ONLY):
                    continue
                with open(p, "rb") as fh:
                    out[rel] = hashlib.sha1(fh.read()).hexdigest()
    return out


def declared_version(z, meta):
    txt = z.read(meta).decode("utf-8-sig", "replace")
    if meta.endswith(".json"):
        return json.loads(txt).get("version", "?")
    head = re.split(r"\[\[dependencies\.", txt)[0]
    m = re.search(r'(?m)^\s*version\s*=\s*"([^"]+)"', head)
    return m.group(1) if m else "?"


def roster(z, meta):
    """The food mods this jar declares as optional AFTER deps. Platform ids excluded.

    `mandatory = false` is the legacy Forge spelling and the only one the 1.20.1 template uses;
    reading just `type = "optional"` would report that leg's roster as zero.
    """
    txt = z.read(meta).decode("utf-8-sig", "replace")
    if meta.endswith(".json"):
        j = json.loads(txt)
        ids = list(j.get("suggests", {}) or {}) + list(j.get("recommends", {}) or {})
        return [i for i in ids if i not in PLATFORM_IDS]
    out = []
    for blk in re.split(r"\[\[dependencies\.", txt)[1:]:
        d = re.search(r'modId\s*=\s*"([^"]+)"', blk)
        opt = (re.search(r'(?m)^\s*type\s*=\s*"optional"', blk)
               or re.search(r"(?m)^\s*mandatory\s*=\s*false", blk)
               or re.search(r"(?m)^\s*required\s*=\s*false", blk))
        if d and opt and d.group(1) not in PLATFORM_IDS:
            out.append(d.group(1))
    return out


def main(argv):
    d = argv[1] if len(argv) > 1 else os.path.join("build", "libs")
    ver = argv[2] if len(argv) > 2 else None
    if not ver:
        with open(os.path.join(ROOT, "gradle.properties"), encoding="utf-8") as fh:
            m = re.search(r"(?m)^mod_version\s*=\s*(\S+)", fh.read())
        ver = m.group(1)
    d = os.path.join(ROOT, d)
    print("jars in %s, expecting version %s" % (d, ver))

    bad = 0
    payloads = {}
    for clf, meta, dialect, label, want_roster in LEGS:
        fn = "pantrywork-%s%s.jar" % (ver, ("-" + clf) if clf else "")
        p = os.path.join(d, fn)
        print("\n== %-34s %s" % (fn, label))
        if not os.path.isfile(p):
            print("   !! MISSING")
            bad += 1
            continue
        z = zipfile.ZipFile(p)
        names = z.namelist()
        sha = hashlib.sha1(open(p, "rb").read()).hexdigest().upper()
        print("   SHA-1 %s  %d entries" % (sha, len(names)))

        if meta not in names:
            print("   !! no %s - this jar would install for the wrong loader" % meta)
            bad += 1
            continue
        dv = declared_version(z, meta)
        if dv != ver:
            print("   !! declares version %s, expected %s" % (dv, ver))
            bad += 1
        else:
            print("   version %s" % dv)
        r = roster(z, meta)
        if len(r) != want_roster:
            print("   !! declares %d food mod(s) as optional AFTER deps, expected %d%s"
                  % (len(r), want_roster,
                     "  (anvilcraft absent)" if (want_roster and "anvilcraft" not in r) else ""))
            bad += 1
        else:
            print("   roster %d food mod(s)%s"
                  % (len(r), "" if not r else
                     (", anvilcraft " + ("in" if "anvilcraft" in r else "deliberately OUT"))))

        for f in FORBIDDEN:
            hit = [n for n in names if n.startswith(f)]
            if hit:
                print("   !! %d dev-only entr(ies) under %s" % (len(hit), f))
                bad += 1
        for f in DEV_ONLY:
            hit = [n for n in names if n.startswith(f)]
            if hit:
                print("   !! -Prelease did not strip %s (%d entries)" % (f, len(hit)))
                bad += 1

        pl = payload_entries(z)
        payloads[clf] = (pl, dialect)
        sing = [n for n in pl if "/tags/item/" in n]
        plur = [n for n in pl if "/tags/items/" in n]
        if dialect == "forge1201":
            if sing:
                print("   !! %d SINGULAR tags/item/ path(s) in the Forge jar - 1.20.1 ignores "
                      "them and the mod does nothing" % len(sing))
                bad += 1
            if not plur:
                print("   !! no plural tags/items/ paths at all")
                bad += 1
            fns = len([n for n in pl if n.startswith("data/forge/")])
            print("   %d payload files, %d plural tag path(s), %d in the forge: namespace"
                  % (len(pl), len(plur), fns))
        else:
            if plur:
                print("   !! %d PLURAL tags/items/ path(s) in a 1.21 jar" % len(plur))
                bad += 1
            cns = len([n for n in pl if n.startswith("data/c/")])
            ovl = sorted(set(n.split("/")[0] for n in pl if n.startswith("pantrywork_gate_")))
            print("   %d payload files, %d singular tag path(s), %d in the c: namespace"
                  % (len(pl), len(sing), cns))
            if "pack.mcmeta" not in pl:
                print("   !! no pack.mcmeta - every gated entry is silently lost")
                bad += 1
            if not ovl:
                print("   !! no pantrywork_gate_* overlay directories")
                bad += 1
            else:
                print("   %d overlay director(ies): %s..%s" % (len(ovl), ovl[0], ovl[-1]))

        # authors must be exactly SapperSquad
        mtxt = z.read(meta).decode("utf-8-sig", "replace")
        if meta.endswith(".json"):
            authors = json.loads(mtxt).get("authors", [])
            authors = [a if isinstance(a, str) else a.get("name", "?") for a in authors]
        else:
            authors = re.findall(r'(?m)^\s*authors\s*=\s*"([^"]*)"',
                                 re.split(r"\[\[dependencies\.", mtxt)[0])
        if [a.strip() for a in authors] != ["SapperSquad"]:
            print("   !! authors is %r, expected exactly ['SapperSquad']" % (authors,))
            bad += 1

        # no email-shaped string anywhere in the archive
        found = set()
        for n in names:
            try:
                blob = z.read(n).decode("utf-8", "ignore")
            except Exception:
                continue
            found |= set(EMAIL.findall(blob))
        found -= set(ALLOWED_EMAILS)
        if found:
            print("   !! email-shaped string(s) in the jar: %s" % ", ".join(sorted(found)))
            bad += 1
        else:
            print("   authors SapperSquad, no email anywhere in %d entries" % len(names))

    # --- one payload, several jars ---
    print("\n== payload parity")
    modern = {k: v[0] for k, v in payloads.items() if v[1] == "modern"}
    if len(modern) > 1:
        ref_k = sorted(modern)[0]
        ref = modern[ref_k]
        for k in sorted(modern):
            if k == ref_k:
                continue
            miss = sorted(set(ref) - set(modern[k]))
            extra = sorted(set(modern[k]) - set(ref))
            diff = sorted(n for n in set(ref) & set(modern[k]) if ref[n] != modern[k][n])
            tag = "'%s'" % (k or "(neoforge 1.21.1)")
            print("   %-18s vs %-18s  %d missing / %d extra / %d differing"
                  % (tag, "'%s'" % (ref_k or "(neoforge 1.21.1)"), len(miss), len(extra), len(diff)))
            for n in (miss + extra + diff)[:6]:
                print("       %s" % n)
            if miss or extra or diff:
                bad += 1
    for clf, (pl, dialect) in sorted(payloads.items()):
        src = src_payload(dialect)
        miss = sorted(set(src) - set(pl))
        extra = sorted(set(pl) - set(src))
        diff = sorted(n for n in set(src) & set(pl) if src[n] != pl[n])
        print("   %-18s vs src (%s)        %d missing / %d extra / %d differing"
              % ("'%s'" % (clf or "(neoforge 1.21.1)"), dialect, len(miss), len(extra), len(diff)))
        for n in (miss + extra + diff)[:8]:
            print("       %s" % n)
        if miss or extra or diff:
            bad += 1

    print("\n%s" % ("ALL CLEAN" if bad == 0 else "%d problem(s)" % bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
