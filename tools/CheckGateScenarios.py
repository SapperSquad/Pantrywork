#!/usr/bin/env python
"""Validate, and statically PREDICT, the cost-floor gate scenarios on tools/neo-server-1211.

WHY THIS EXISTS
---------------
The twelve gate scenarios are the most expensive test in the project: one clean dedicated-server
boot each, with a hand-assembled mods/ folder. Two things kept going wrong, and both are cheap to
catch without booting:

1. THE JAR LIST ROTTED. It lived only in a comment header, so nothing read it. Between 0.8.0 and
   0.11.0 thirteen pinned versions moved and the header still named the old ones; one scenario (the
   old S7) had lost its reason to exist entirely, because the mod it named as the sole rescuer
   stopped defining the tag. The list now lives in tools/gate-scenarios.json and this script checks
   it against the jars on disk.

2. A STALE ASSERTION COSTS A WHOLE BOOT TO FIND, AND A STALE *NEGATIVE* COSTS NOTHING TO MISS.
   A suite stops being informative in two different ways:
     - a positive goes false -> a visible failure, one boot to find, one per boot (the GameTests
       took three runs to surrender three stale ids, because they stop at the first failure);
     - a closed-gate probe names a tag id that no longer exists in the payload -> it answers
       "Unknown item tag" exactly as before and keeps PASSING, for ever, testing nothing. Two such
       probes in tagtest-neo26-gates.txt and two in tagtest-fabric-gates.txt survived the 0.11.0
       gate-key rename this way. CountSuite cannot see it: "the overlay is closed" and "that tag id
       is not in this pack" are the same answer.
   `--predict` resolves the tag graph for a scenario and evaluates its suites against it, so one run
   reports every disagreement, and `--probes` fails on any `# expect: Unknown item tag` line whose
   tag id is not a real overlay tag in src/generated.

WHAT IT IS NOT
--------------
It is not a substitute for the boots. It reads tag JSON; it cannot see mod load order, data pack
load errors, recipes, crafts, or a mod that refuses to start. A prediction that agrees with the
header is permission to boot, not a result.

THE ONE KNOWN DIVERGENCE FROM THE GAME: tag cycles. Croptopia's `c:doughs -> #c:dough` and
Kaleidoscope's `c:dough -> #c:doughs` reference each other, and the game silently drops whichever
edge it sees second (which is why forge:doughs holds two doughs on 1.20.1 and not six). This
resolver skips a cycling edge too, but which one it skips is its own traversal order, not the
game's. Every cycle it meets is reported under CYCLES; treat membership in a tag named there as
hand-checked, not predicted.

USAGE
    python -I tools/CheckGateScenarios.py                      # validate every scenario
    python -I tools/CheckGateScenarios.py --predict            # validate + predict every suite
    python -I tools/CheckGateScenarios.py --predict S7         # one scenario
    python -I tools/CheckGateScenarios.py --probes             # closed-gate probe ids, ALL suites
    python -I tools/CheckGateScenarios.py --tag c:flour --scenario S7
    python -I tools/CheckGateScenarios.py --stage S7           # the mods/ copy list
Exit 1 if a scenario is unsatisfiable, a prediction disagrees with its suite, or a probe names a
tag id that is not a real overlay tag. Jars are untrusted third-party data: this only unzips and
reads metadata and JSON, and must be run with -I.
"""
import json
import os
import re
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SPEC = os.path.join(HERE, "gate-scenarios.json")

# Provided by the platform or by a jar's own jarjar, never a separate file in jarsDir.
PROVIDED = {"minecraft", "neoforge", "forge", "java", "fabricloader", "fabric", "fabric-api",
            "pantrywork"}


# --------------------------------------------------------------------------- metadata

def _toml_of(z):
    for cand in ("META-INF/neoforge.mods.toml", "META-INF/mods.toml"):
        if cand in z.namelist():
            return cand
    return None


def read_meta(path):
    """-> (mod_ids, version, [(depId, range, kind)], bundled_ids) for one jar."""
    z = zipfile.ZipFile(path)
    name = _toml_of(z)
    if not name:
        return [], "", [], []
    txt = z.read(name).decode("utf-8", "replace")
    # strip the [[dependencies.*]] blocks before reading the [[mods]] ids, or a dependency's
    # own modId line is mistaken for a provided mod.
    head = re.split(r"\[\[dependencies\.", txt)[0]
    ids = re.findall(r'(?m)^\s*modId\s*=\s*"([^"]+)"', head)
    ver = ""
    m = re.search(r'(?m)^\s*version\s*=\s*"([^"]+)"', head)
    if m:
        ver = m.group(1)
    if ver.startswith("${"):
        # Gradle substitutes the version into the MANIFEST at build time, not into the .toml, so
        # TerraBlender's toml reads "${file.jarVersion}" literally while the real 4.1.0.8 sits in
        # META-INF/MANIFEST.MF. Reading the placeholder as a version made BYG's dependency on it
        # look unsatisfied, which is a false failure on a set that boots.
        try:
            mf = z.read("META-INF/MANIFEST.MF").decode("utf-8", "replace")
            mm = re.search(r"(?mi)^Implementation-Version:\s*(\S+)", mf)
            if mm:
                ver = mm.group(1)
        except Exception:
            pass
    deps = []
    for blk in re.split(r"\[\[dependencies\.", txt)[1:]:
        dep = re.search(r'(?m)^\s*modId\s*=\s*"([^"]+)"', blk)
        if not dep:
            continue
        rng = re.search(r'(?m)^\s*versionRange\s*=\s*"([^"]+)"', blk)
        ty = re.search(r'(?m)^\s*type\s*=\s*"([^"]+)"', blk)
        # `mandatory = true` is the legacy Forge spelling and is still honoured; Cook's
        # Collection uses it for its farmersdelight requirement and nothing else here does.
        mand = re.search(r"(?m)^\s*mandatory\s*=\s*(\w+)", blk)
        req = re.search(r"(?m)^\s*required\s*=\s*(\w+)", blk)
        if ty:
            kind = ty.group(1)
        elif mand:
            kind = "required" if mand.group(1) == "true" else "optional"
        elif req:
            kind = "required" if req.group(1) == "true" else "optional"
        else:
            kind = "optional"
        deps.append((dep.group(1), rng.group(1) if rng else "", kind))
    bundled = []
    if "META-INF/jarjar/metadata.json" in z.namelist():
        try:
            for j in json.loads(z.read("META-INF/jarjar/metadata.json")).get("jars", []):
                a = j.get("identifier", {}).get("artifact")
                if a:
                    bundled.append(a)
        except Exception:
            pass
    return ids, ver, deps, bundled


def vparts(v):
    return [int(x) if x.isdigit() else -1 for x in re.split(r"[.\-+]", v)[:4]]


def in_range(ver, rng):
    """Enough Maven range support for the floors these jars actually declare.

    A BARE (unbracketed) range such as "1.21.1-1.3.2" is a SOFT recommendation in Maven and is
    satisfied by any version - Hybrid Delights declares FD that way. Treating it as a hard pin
    reported a false failure on the first run of CheckJarSet.py, so it is accepted here too.
    """
    if not rng or not rng[0] in "[(":
        return True
    body = rng[1:-1]
    lo_inc, hi_inc = rng[0] == "[", rng[-1] == "]"
    if "," not in body:
        return vparts(ver) == vparts(body)
    lo, hi = [s.strip() for s in body.split(",", 1)]
    if lo:
        c = (vparts(ver) > vparts(lo)) or (lo_inc and vparts(ver) == vparts(lo))
        if not c:
            return False
    if hi:
        c = (vparts(ver) < vparts(hi)) or (hi_inc and vparts(ver) == vparts(hi))
        if not c:
            return False
    return True


# --------------------------------------------------------------------------- tag graph

TAGPATH = re.compile(r"data/([a-z0-9_.-]+)/tags/item/(.+)[.]json$")


def _add_json(index, label, ns, path, raw):
    try:
        data = json.loads(raw.decode("utf-8-sig"))
    except Exception:
        return
    index.setdefault("%s:%s" % (ns, path), []).append(
        (label, data.get("values", []), bool(data.get("replace"))))


def scan_jar(index, path, label):
    try:
        z = zipfile.ZipFile(path)
    except Exception:
        return
    for n in z.namelist():
        m = TAGPATH.match(n)
        if m:
            _add_json(index, label, m.group(1), m.group(2), z.read(n))
    # Nested jars DO load, and a bundled library can carry tags. NeoForge nests under
    # META-INF/jarjar/ (anvillib, Registrate); Fabric nests under META-INF/jars/, and that is
    # where every `c:` convention tag on a Fabric harness comes from - Fabric API itself has
    # none at its top level, they are inside fabric-convention-tags-v1/v2.
    for n in z.namelist():
        if (n.startswith("META-INF/jarjar/") or n.startswith("META-INF/jars/")) \
                and n.endswith(".jar"):
            try:
                import io
                inner = zipfile.ZipFile(io.BytesIO(z.read(n)))
            except Exception:
                continue
            for q in inner.namelist():
                m = TAGPATH.match(q)
                if m:
                    _add_json(index, label + "!" + os.path.basename(n), m.group(1), m.group(2),
                              inner.read(q))


def scan_tree(index, root, label):
    for base, _dirs, files in os.walk(root):
        for f in files:
            if not f.endswith(".json"):
                continue
            p = os.path.join(base, f).replace("\\", "/")
            m = TAGPATH.search(p)
            if m:
                with open(p, "rb") as fh:
                    _add_json(index, label, m.group(1), m.group(2), fh.read())


def jar_mod_ids(path):
    """Mod ids a jar provides, on either loader."""
    try:
        z = zipfile.ZipFile(path)
    except Exception:
        return []
    out = []
    name = _toml_of(z)
    if name:
        txt = z.read(name).decode("utf-8", "replace")
        head = re.split(r"\[\[dependencies\.", txt)[0]
        out += re.findall(r'(?m)^\s*modId\s*=\s*"([^"]+)"', head)
    if "fabric.mod.json" in z.namelist():
        try:
            j = json.loads(z.read("fabric.mod.json").decode("utf-8-sig"))
            if j.get("id"):
                out.append(j["id"])
            for p in j.get("provides", []):
                out.append(p)
        except Exception:
            pass
    return out


def overlay_rescuers(loader="neoforge"):
    """-> {directory: set(modids)} read from the GENERATED pack.mcmeta.

    Read rather than hardcoded, so a gate-key change renumbers here automatically. The overlay
    NUMBERS are not stable across releases (they are assigned in sorted gate-key order, so
    AnvilCraft joining at 0.11.0 shifted five of them); the tag ids inside are what suites assert.
    """
    p = os.path.join(ROOT, "src", "generated", "resources", "pack.mcmeta")
    with open(p, encoding="utf-8") as fh:
        meta = json.load(fh)
    out = {}
    if loader == "fabric":
        # The Fabric conditions name each loader's modAliases as well (croptopia-refabricated
        # beside croptopia), so a Fabric harness must be judged against THIS list, not the
        # NeoForge one, or an aliased build looks like a closed gate.
        for e in meta.get("fabric:overlays", {}).get("entries", []):
            out[e["directory"]] = set(e.get("condition", {}).get("values", []))
        return out
    for e in meta.get("neoforge:overlays", {}).get("entries", []):
        mods = set()
        def walk(c):
            if isinstance(c, dict):
                if c.get("modid"):
                    mods.add(c["modid"])
                for v in c.get("values", []):
                    walk(v)
        for c in e.get("neoforge:conditions", []):
            walk(c)
        out[e["directory"]] = mods
    return out


def build_index(spec, scen):
    """Everything a dedicated server would load for this scenario, as a tag index."""
    index = {}
    notes = []
    scan_tree(index, os.path.join(ROOT, "src", "main", "resources", "data"), "pantrywork(base)")
    scan_tree(index, os.path.join(ROOT, "src", "generated", "resources", "data"),
              "pantrywork(generated)")
    gen = os.path.join(ROOT, "src", "generated", "resources")
    applied, closed = [], []
    for d, mods in sorted(overlay_rescuers().items()):
        if mods & set(scen["mods"]):
            applied.append(d)
            scan_tree(index, os.path.join(gen, d), "overlay:" + d)
        else:
            closed.append(d)
    for p in spec["harness"]["platformJars"]:
        scan_jar(index, os.path.join(ROOT, p), "platform:" + os.path.basename(p))
    for j in scen["jars"]:
        scan_jar(index, os.path.join(ROOT, spec["jarsDir"], j), j)
    for tag, srcs in index.items():
        for label, _v, repl in srcs:
            if repl:
                notes.append("replace:true on %s from %s (union below is approximate)" % (tag, label))
    return index, applied, closed, notes


def members(index, tag, cycles, _path=None):
    """Transitive item ids of a tag. A cycling edge is skipped and recorded."""
    if tag not in index:
        return None
    _path = _path or []
    if tag in _path:
        cycles.add(" -> ".join(_path[_path.index(tag):] + [tag]))
        return set()
    out = set()
    for _label, vals, _repl in index[tag]:
        for v in vals:
            vid = v if isinstance(v, str) else v.get("id", "")
            if not vid:
                continue
            if vid.startswith("#"):
                sub = members(index, vid[1:], cycles, _path + [tag])
                if sub:
                    out |= sub
            else:
                out.add(vid)
    return out


# --------------------------------------------------------------------------- suites

SLOT = "block 8 -60 8 container.0"
RE_REPLACE = re.compile(r"item replace\s+block 8 -60 8 container\.0\s+with\s+"
                        r"([a-z0-9_.-]+:[a-z0-9_./-]+)")
RE_ASSERT = re.compile(r"execute (if|unless) items\s+block 8 -60 8 container\.0\s+#([a-z0-9_.:/-]+)\s*$")


def predict_suite(index, path):
    """-> (rows, counts) where a row is (lineno, verdict, text, detail)."""
    rows = []
    cur = None
    expect_unknown = False
    cycles = set()
    n_pass = n_fail = n_exp = n_skip = 0
    with open(path, encoding="utf-8") as fh:
        for i, raw in enumerate(fh, 1):
            line = raw.strip()
            if line.startswith("# expect:"):
                expect_unknown = "Unknown item tag" in line
                continue
            if not line or line.startswith("#"):
                continue
            m = RE_REPLACE.search(line)
            if m:
                cur = m.group(1)
                continue
            m = RE_ASSERT.search(line)
            if not m:
                if line.startswith("execute"):
                    n_skip += 1
                    rows.append((i, "SKIP", line, "not a plain tag assertion on the chest slot"))
                continue
            mode, tag = m.group(1), m.group(2)
            got = members(index, tag, cycles)
            if got is None:
                verdict = "EXPECTED" if expect_unknown else "FAIL"
                detail = "tag id is not in this pack -> 'Unknown item tag'"
                if verdict == "FAIL":
                    detail += " (unannotated: CountSuite scores this FAILED)"
            elif expect_unknown:
                verdict = "FAIL"
                detail = ("tag RESOLVES here (%d members) but the line is annotated "
                          "'# expect: Unknown item tag'" % len(got))
            else:
                is_in = cur in got
                ok = is_in if mode == "if" else not is_in
                verdict = "PASS" if ok else "FAIL"
                detail = "%s %s %s" % (cur, "IN" if is_in else "NOT IN", tag)
            if verdict == "PASS":
                n_pass += 1
            elif verdict == "EXPECTED":
                n_exp += 1
            else:
                n_fail += 1
            if verdict != "PASS":
                rows.append((i, verdict, line, detail))
            expect_unknown = False
    return rows, (n_pass, n_fail, n_exp, n_skip), cycles


def header_counts(path):
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if not line.startswith("#"):
                break
            m = re.search(r"Expected[^0-9]*(\d+)\s*passed\s*/\s*(\d+)\s*failed"
                          r"(?:\s*/\s*(\d+)\s*expected)?", line)
            if m:
                return int(m.group(1)), int(m.group(2)), int(m.group(3) or 0)
    return None


# --------------------------------------------------------------------------- modes

def validate(spec, scens):
    bad = 0
    jars_dir = os.path.join(ROOT, spec["jarsDir"])
    neo = spec["harness"]["neoforge"]
    mc = spec["harness"]["minecraft"]
    for p in spec["harness"]["platformJars"]:
        if not os.path.isfile(os.path.join(ROOT, p)):
            print("  !! platform jar missing: %s" % p)
            bad += 1
    for s in scens:
        print("\n== %s  (%d jars)" % (s["name"], len(s["jars"])))
        present, versions, seen = {}, {}, {}
        ok = True
        for j in s["jars"]:
            fp = os.path.join(jars_dir, j)
            if not os.path.isfile(fp):
                print("  !! JAR MISSING  %s" % j)
                ok = False
                continue
            ids, ver, deps, bundled = read_meta(fp)
            for i in ids:
                if i in seen:
                    print("  !! DUPLICATE MOD  %s in both %s and %s" % (i, seen[i], j))
                    ok = False
                seen[i] = j
                present[i] = j
                versions[i] = ver
            for b in bundled:
                present[b.split("-")[0].lower()] = j + " (jarjar)"
            present.setdefault("_", "")
            for b in bundled:
                present[b.lower()] = j + " (jarjar)"
            for dep, rng, kind in deps:
                if kind == "incompatible":
                    continue
                if kind != "required":
                    continue
                if dep == "neoforge":
                    if not in_range(neo, rng):
                        print("  !! CANNOT BOOT  %s needs neoforge %s, harness is %s"
                              % (ids[0] if ids else j, rng, neo))
                        ok = False
                elif dep == "minecraft":
                    if not in_range(mc, rng):
                        print("  .. note: %s declares minecraft %s and the harness is %s "
                              "(AnvilCraft's excludes 1.21.1 and loads anyway - D2 booted it)"
                              % (ids[0] if ids else j, rng, mc))
            s.setdefault("_meta", {})[j] = (ids, ver, deps, bundled)
        # second pass: inter-jar requirements, now that every id is known
        for j in s["jars"]:
            meta = s.get("_meta", {}).get(j)
            if not meta:
                continue
            ids, _ver, deps, _b = meta
            for dep, rng, kind in deps:
                if kind == "incompatible":
                    if dep in present:
                        print("  !! MUTUALLY EXCLUSIVE  %s refuses to load beside %s"
                              % (ids[0] if ids else j, dep))
                        ok = False
                    continue
                if kind != "required" or dep in PROVIDED:
                    continue
                if dep in present:
                    have = versions.get(dep, "")
                    if have and not in_range(have, rng):
                        print("  !! TOO OLD  %s needs %s %s, set has %s"
                              % (ids[0] if ids else j, dep, rng, have))
                        ok = False
                elif dep.lower() in present:
                    pass  # satisfied from a jarjar bundle
                else:
                    print("  !! MISSING DEP  %s requires %s %s" % (ids[0] if ids else j, dep, rng))
                    ok = False
        declared = set(s["mods"])
        actual = set(k for k in seen)
        if declared != actual:
            if declared - actual:
                print("  !! declared in 'mods' but no jar provides it: %s"
                      % ", ".join(sorted(declared - actual)))
                ok = False
            if actual - declared:
                print("  !! jar provides a mod not declared in 'mods': %s"
                      % ", ".join(sorted(actual - declared)))
                ok = False
        print("  %s" % ("OK" if ok else "PROBLEMS"))
        if not ok:
            bad += 1
    return bad


def predict(spec, scens):
    bad = 0
    for s in scens:
        index, applied, closed, notes = build_index(spec, s)
        print("\n== %s  overlays applied: %s" % (s["name"], ", ".join(applied) or "none"))
        for n in notes:
            print("   note: %s" % n)
        for suite in s["suites"]:
            p = os.path.join(HERE, suite)
            if not os.path.isfile(p):
                print("  !! suite missing: %s" % suite)
                bad += 1
                continue
            rows, (np_, nf, ne, ns), cycles = predict_suite(index, p)
            hdr = header_counts(p)
            tag = "%d/%d/%d" % (np_, nf, ne)
            agree = ""
            if hdr:
                # A craft check (`execute if items entity ... contents <item>`) answers
                # "Test passed" and the header counts it, but nothing here can predict a
                # crafter, so it is added as assumed-passing and labelled.
                mine = (np_ + ns, nf, ne)
                agree = ("  header says %d/%d/%d%s"
                         % (hdr[0], hdr[1], hdr[2],
                            "" if mine == hdr else "   <-- DISAGREES"))
                if mine != hdr:
                    bad += 1
            else:
                agree = "  (no 'Expected:' line in header)"
            print("  %-28s predicted %s%s%s" % (suite, tag, agree,
                                                ("  [+%d craft/other line(s) assumed passing]" % ns)
                                                if ns else ""))
            for i, verdict, line, detail in rows:
                print("     %-8s %s:%d" % (verdict, suite, i))
                print("              %s" % line)
                print("              %s" % detail)
            if cycles:
                print("     CYCLES (membership in these is NOT predicted):")
                for c in sorted(cycles):
                    print("       %s" % c)
            if nf:
                bad += 1
    return bad


def probes(spec):
    """Every `# expect: Unknown item tag` probe, over EVERY suite in tools/.

    A probe whose tag id is not a real overlay tag passes for ever while testing nothing. This is
    the only check in the project that can see that, because the game's answer is identical.
    """
    real = set()
    gen = os.path.join(ROOT, "src", "generated", "resources")
    for d in overlay_rescuers():
        idx = {}
        scan_tree(idx, os.path.join(gen, d), d)
        real |= set(idx)
    bad = 0
    retired = 0
    print("\n== real overlay tag ids in src/generated (%d)" % len(real))
    for t in sorted(real):
        print("   %s" % t)
    print("\n== closed-gate probes, every suite in tools/")
    for fn in sorted(os.listdir(HERE)):
        if not re.match(r"(tagtest|crafttest).*\.txt$", fn):
            continue
        with open(os.path.join(HERE, fn), encoding="utf-8") as fh:
            lines = fh.readlines()
        pend = False
        marked = False
        for i, raw in enumerate(lines, 1):
            line = raw.strip()
            if line.startswith("# retired-id:"):
                # A DELIBERATE dead-key canary, not a closed-gate probe. It watches an id the
                # project used to generate and must never generate again, so that a gate set
                # silently moving back onto an old key fails loudly. It cannot carry the marker
                # on the `# expect:` line itself: CountSuite matches that text with StartsWith
                # against the server's answer, so any suffix would break the classification.
                marked = True
                continue
            if line.startswith("# expect:"):
                pend = "Unknown item tag" in line
                continue
            if not line or line.startswith("#"):
                continue
            if pend:
                m = re.search(r"#(pantrywork:gated/[a-z0-9_./-]+)", line)
                if m:
                    tid = m.group(1)
                    if tid in real and marked:
                        print("  !! %s:%d is marked `# retired-id:` but that id is REAL again:"
                              % (fn, i))
                        print("       %s" % tid)
                        print("       -> the gate set moved back onto a retired key; re-cut")
                        bad += 1
                    elif tid in real:
                        pass
                    elif marked:
                        retired += 1
                    else:
                        print("  !! %s:%d probes a tag id that does NOT exist in src/generated:"
                              % (fn, i))
                        print("       %s" % tid)
                        print("       -> it answers 'Unknown item tag' whatever the overlay does.")
                        print("       -> if that is deliberate, mark it `# retired-id: <why>`")
                        bad += 1
                pend = False
            marked = False
    if not bad:
        print("  every closed-gate probe names a real overlay tag id")
    print("  (%d deliberate `# retired-id:` canaries accepted)" % retired)
    return bad


def harnesses(spec):
    """Prove every tag a suite asserts is DEFINED by something on that harness.

    This is the third way a suite goes quietly wrong, and the gate header has warned about it
    since 0.8.0: "an undefined tag prints 'Unknown item tag' instead of 'Test passed' - a
    failure, never a silent pass." It is not hypothetical. D3 deleted three generated files
    (c:butter, c:rawchicken, c:rawpork) that each held one entry the owning mod already listed.
    No reach was lost - every recipe reader of all three is a Pam's module, which defines them
    itself - but on a harness WITHOUT Pam's those tags stopped existing, and four assertions in
    three release suites were left asserting nothing-shaped-as-failure. Membership is not checked
    here, only definedness, because that needs no platform tag accuracy beyond the id set.
    """
    import glob as _glob
    bad = 0
    for h in spec.get("harnesses", []):
        hdir = os.path.join(ROOT, h["dir"])
        modsdir = os.path.join(hdir, "mods")
        jars = [p for p in sorted(_glob.glob(os.path.join(modsdir, "*.jar")))
                if "pantrywork" not in os.path.basename(p).lower()]
        mods = set()
        for p in jars:
            mods |= set(jar_mod_ids(p))
        index = {}
        scan_tree(index, os.path.join(ROOT, "src", "main", "resources", "data"), "payload")
        scan_tree(index, os.path.join(ROOT, "src", "generated", "resources", "data"), "payload")
        gen = os.path.join(ROOT, "src", "generated", "resources")
        applied = []
        for d, rescuers in sorted(overlay_rescuers(h.get("loader", "neoforge")).items()):
            if rescuers & mods:
                applied.append(d)
                scan_tree(index, os.path.join(gen, d), "overlay:" + d)
        for p in jars:
            scan_jar(index, p, os.path.basename(p))
        plat = []
        for pat in h.get("platformJars", []):
            plat += _glob.glob(os.path.join(ROOT, pat))
        for p in plat:
            scan_jar(index, p, "platform:" + os.path.basename(p))
        have_vanilla = any("minecraft:" == k[:10] for k in index)
        print("\n== %-22s %d mods, %d platform jar(s), overlays: %s"
              % (h["name"], len(mods), len(plat), ", ".join(applied) or "none"))
        if not plat:
            print("   !! no platform jars resolved - cannot judge `c:` definedness here")
            bad += 1
            continue
        for suite in h["suites"]:
            p = os.path.join(HERE, suite)
            if not os.path.isfile(p):
                print("   !! suite missing: %s" % suite)
                bad += 1
                continue
            undef = []
            pend = False
            cur = None
            with open(p, encoding="utf-8") as fh:
                for i, raw in enumerate(fh, 1):
                    line = raw.strip()
                    if line.startswith("# expect:"):
                        pend = "Unknown item tag" in line
                        continue
                    if line.startswith("# retired-id:"):
                        continue
                    if not line or line.startswith("#"):
                        continue
                    m = RE_REPLACE.search(line)
                    if m:
                        cur = m.group(1)
                    m2 = re.search(r"execute (?:if|unless) items\s+block 8 -60 8 container\.0"
                                   r"\s+#([a-z0-9_.:/-]+)\s*$", line)
                    if m2 and not pend:
                        tag = m2.group(1)
                        if tag.startswith("minecraft:") and not have_vanilla:
                            pass
                        elif tag not in index:
                            undef.append((i, tag, cur, line))
                    pend = False
            if undef:
                print("   %s" % suite)
                for i, tag, cur, line in undef:
                    print("     !! %s:%d asserts #%s, which NOTHING defines here" % (suite, i, tag))
                    print("        slot holds %s; the server answers 'Unknown item tag' and"
                          " CountSuite scores it FAILED" % cur)
                    bad += 1
            else:
                print("   %-30s every asserted tag is defined" % suite)
    return bad


def main(argv):
    spec_path = SPEC
    if "--spec" in argv:
        spec_path = argv[argv.index("--spec") + 1]
    with open(spec_path, encoding="utf-8") as fh:
        spec = json.load(fh)
    skip = set()
    for i, a in enumerate(argv):
        if a in ("--spec", "--tag"):
            skip.add(i + 1)
    want = [a for i, a in enumerate(argv) if i >= 1 and not a.startswith("--") and i not in skip]
    flags = [a for a in argv[1:] if a.startswith("--")]
    scens = [s for s in spec["scenarios"] if not want or s["name"] in want]
    if want and not scens:
        print("no such scenario: %s" % ", ".join(want))
        return 1
    if "--tag" in flags or any(a == "--tag" for a in argv):
        i = argv.index("--tag")
        tag = argv[i + 1]
        sc = scens[0]
        index, applied, _c, _n = build_index(spec, sc)
        cycles = set()
        got = members(index, tag, cycles)
        print("%s in %s (overlays: %s)" % (tag, sc["name"], ", ".join(applied) or "none"))
        if got is None:
            print("  TAG NOT IN PACK")
        else:
            for src, vals, _r in index.get(tag, []):
                print("  defined by %s: %s" % (src, [v if isinstance(v, str) else v.get("id")
                                                     for v in vals]))
            print("  %d members:" % len(got))
            for x in sorted(got):
                print("    %s" % x)
        for c in sorted(cycles):
            print("  cycle: %s" % c)
        return 0
    if "--stage" in flags:
        import hashlib
        import shutil
        ver = argv[argv.index("--version") + 1] if "--version" in argv else None
        apply = "--apply" in flags
        if len(scens) != 1:
            print("--stage takes exactly one scenario")
            return 1
        s = scens[0]
        mods = os.path.join(ROOT, spec["harness"]["dir"], "mods")
        pw = (os.path.join(ROOT, "dist", ver, "pantrywork-%s.jar" % ver) if ver else None)
        if ver and not os.path.isfile(pw):
            print("no such release jar: %s" % pw)
            return 1
        srcs = [os.path.join(ROOT, spec["jarsDir"], j) for j in s["jars"]]
        missing = [p for p in srcs if not os.path.isfile(p)]
        if missing:
            for p in missing:
                print("  !! missing %s" % p)
            return 1
        print("%s -> %s" % (s["name"], mods))
        if not apply:
            print("  (dry run; pass --apply to perform it)")
        old = sorted(f for f in os.listdir(mods) if f.lower().endswith(".jar"))
        for f in old:
            print("  - %s" % f)
            if apply:
                os.remove(os.path.join(mods, f))
        for p in ([pw] if pw else []) + srcs:
            print("  + %s" % os.path.basename(p))
            if apply:
                shutil.copy2(p, mods)
        if apply:
            now = sorted(f for f in os.listdir(mods) if f.lower().endswith(".jar"))
            want = sorted([os.path.basename(x) for x in ([pw] if pw else []) + srcs])
            print("  mods/ now holds %d jar(s); %s"
                  % (len(now), "matches the scenario" if now == want else "!! MISMATCH: %s" % now))
            if pw:
                h = hashlib.sha1(open(pw, "rb").read()).hexdigest().upper()
                print("  pantrywork-%s.jar SHA-1 %s" % (ver, h))
            if now != want:
                return 1
        return 0
    rc = 0
    if "--probes" in flags:
        return 1 if probes(spec) else 0
    if "--harnesses" in flags:
        n = harnesses(spec)
        print("\n%s" % ("ALL CLEAN" if n == 0 else "%d problem(s)" % n))
        return 1 if n else 0
    print("harness: %s  neoforge %s  mc %s" % (spec["harness"]["dir"],
                                               spec["harness"]["neoforge"],
                                               spec["harness"]["minecraft"]))
    rc += validate(spec, scens)
    if "--predict" in flags:
        rc += predict(spec, scens)
    print("\n%s" % ("ALL CLEAN" if rc == 0 else "%d problem(s)" % rc))
    return 1 if rc else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
