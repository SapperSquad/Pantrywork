#!/usr/bin/env python3
"""CheckJarSet - validate a tools/work jar directory before regenerating.

Two failures this catches, both of which have real cost, plus one fact it reports:

1. DUPLICATE MOD. GenerateBridges.ps1 reads every *.jar in the directory
   (non-recursive, line 160) and unions their tags. Leaving an old and a new
   build of the same mod side by side therefore measures a mod that does not
   exist - the union of two versions. A refresh that copies the new jar in
   without removing the old one is silent and plausible-looking.

2. UNSATISFIED REQUIRED DEPENDENCY. Libraries carry no food tags, so a missing
   or too-old library does NOT change the generated payload - it only breaks the
   boot matrix, much later, with an error that points at the library rather than
   at the refresh that raised the floor. The 0.11.0 refresh raised four at once
   (ohthetreesyoullgrow 5.3.5, nexuslib 1.2.0, a cloth-config -> YACL swap, and
   a brand-new 'foundation'), none of which was predicted.

3. MUTUALLY EXCLUSIVE MODS (reported, NOT a failure). A jar may declare
   type="incompatible" against another mod, and FML then refuses to load the pair
   at all - "Mod X is incompatible with Y any", a hard pre-load FATAL with no
   world created. Nothing is missing, so checks 1 and 2 cannot see it: at 0.11.0
   both called the set clean while no boot could load it, because Cultural
   Delights 0.19.8 declares cookscollection incompatible for "*" after REQUIRING
   it at 0.18.x. Only booting found it.

   This does NOT affect the exit code. Such a pair belongs in the set on purpose -
   the generator and AuditRoles read jars from disk and never load them, so the
   payload can bridge both mods - and a check that failed for ever would just
   train everyone to ignore this script. What it needs is a BOOT per side; see
   `gradlew runServer -PnoCulturalDelights` and tools/tagtest-cooks.txt.

Usage:
    python -I tools/CheckJarSet.py tools/work/jars [--loader neoforge|forge]

Exit 0 only when there are no duplicates and every required dependency is
present and in range; a mutual exclusion is printed but does not change it.
Jars are untrusted third-party data: this only unzips and reads metadata, and
must be run with -I.
"""
import json, os, re, sys, zipfile

# modIds that are provided by the platform, not by a jar in the directory
PROVIDED = {"minecraft", "neoforge", "forge", "fabricloader", "fabric", "java",
            "fabric-api"}

# Three ways a dependency looks unsatisfied when it is not. Each was a false
# positive on the first run of this script against the 0.11.0 refresh, and a
# checker that is wrong five times out of five gets ignored, which is worse
# than having none:
#   1. jarjar. NeoForge jars embed dependencies under META-INF/jarjar/ and
#      declare them in metadata.json. Create bundles flywheel + ponder +
#      Registrate; Brewin' And Chewin' bundles greenhouseconfig. They are
#      present, just not as separate files in the directory.
#   2. ${file.jarVersion}. Gradle substitutes the version into the MANIFEST at
#      build time, not into the .toml, so TerraBlender's toml reads
#      "${file.jarVersion}" literally while the real 4.1.0.8 sits in
#      META-INF/MANIFEST.MF as Implementation-Version.
#   3. A bare versionRange. Maven (and so NeoForge) reads an unbracketed
#      version such as "1.21.1-1.3.2" as a SOFT requirement - a recommendation
#      that never fails resolution - not as an exact pin. Hybrid Delights
#      declares Farmer's Delight that way and loads fine against 1.3.4.


def vkey(v):
    """Loose version -> comparable tuple. '1.21.1-1.3.4' -> (1,21,1,1,3,4)."""
    parts = re.findall(r"\d+", v or "")
    return tuple(int(p) for p in parts[:8]) or (0,)


def in_range(ver, rng):
    """Maven-ish range check. Returns (ok, why)."""
    if not rng or rng in ("?", "*"):
        return True, "any"
    r = rng.strip()
    if r[0] not in "[(" and not re.match(r"^(<=|>=|<|>)", r):
        # bare version = Maven SOFT requirement, never fails resolution
        return True, f"soft requirement {r} (bare version), have {ver}"
    # bare '<1.2.14' / '>=1.0' style
    m = re.match(r"^(<=|>=|<|>)\s*(.+)$", r)
    if m:
        op, b = m.group(1), vkey(m.group(2))
        a = vkey(ver)
        ok = {"<": a < b, "<=": a <= b, ">": a > b, ">=": a >= b}[op]
        return ok, f"{ver} {op} {m.group(2)}"
    if not (r[0] in "[(" and r[-1] in "])"):
        return True, f"unparseable range {r}, not enforced"
    lo_inc, hi_inc = r[0] == "[", r[-1] == "]"
    body = r[1:-1]
    if "," not in body:
        return vkey(ver) == vkey(body), f"{ver} == {body}"
    lo, hi = body.split(",", 1)
    a = vkey(ver)
    if lo.strip():
        b = vkey(lo)
        if not (a >= b if lo_inc else a > b):
            return False, f"{ver} below {r}"
    if hi.strip():
        b = vkey(hi)
        if not (a <= b if hi_inc else a < b):
            return False, f"{ver} above {r}"
    return True, f"{ver} in {r}"


def bundled(z):
    """modIds shipped INSIDE the jar via jarjar -> {artifact-ish name: version}."""
    out = {}
    for e in z.namelist():
        if e.lower().endswith("jarjar/metadata.json"):
            try:
                md = json.loads(z.read(e).decode("utf-8", "replace"))
            except Exception:
                continue
            for d in md.get("jars", []):
                art = (d.get("identifier") or {}).get("artifact") or ""
                ver = (d.get("version") or {}).get("artifactVersion") or "?"
                # 'flywheel-neoforge-1.21.1' -> 'flywheel'; keep both forms.
                # The derived base key must never clobber a higher version: a
                # bundle can hold both 'greenhouseconfig' 2.2.3 and
                # 'greenhouseconfig_toml' 1.1.0, and both reduce to the same
                # base, so last-write-wins reported 1.1.0 and failed a floor
                # that was actually met.
                base = re.split(r"[-_]", art)[0].lower()
                out[art.lower()] = ver
                if base not in out or vkey(ver) > vkey(out[base]):
                    out[base] = ver
    return out


def manifest_version(z):
    """Implementation-Version from META-INF/MANIFEST.MF, or None."""
    if "META-INF/MANIFEST.MF" not in z.namelist():
        return None
    t = z.read("META-INF/MANIFEST.MF").decode("utf-8", "replace")
    m = re.search(r"^Implementation-Version:\s*(.+)$", t, re.M)
    return m.group(1).strip() if m else None


def read_meta(path):
    """-> (self_id, self_version, [(depId, range, required, kind)], bundled{})"""
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        jj = bundled(z)
        mv = manifest_version(z)
        for n in ("META-INF/neoforge.mods.toml", "META-INF/mods.toml"):
            if n not in names:
                continue
            t = z.read(n).decode("utf-8", "replace")
            # [[mods]] block: first modId/version pair
            ids = re.findall(r'^\s*modId\s*=\s*"([^"]+)"', t, re.M)
            mods_blk = t.split("[[mods]]", 1)[-1]
            sid = (re.search(r'^\s*modId\s*=\s*"([^"]+)"', mods_blk, re.M) or [None, ids[0] if ids else "?"])
            sid = sid.group(1) if hasattr(sid, "group") else (ids[0] if ids else "?")
            sv = re.search(r'^\s*version\s*=\s*"([^"]+)"', mods_blk, re.M)
            sv = sv.group(1) if sv else "?"
            if "${" in sv and mv:
                sv = mv   # Gradle placeholder; real version is in the MANIFEST
            deps = []
            for blk in re.split(r'\[\[dependencies\.[^\]]+\]\]', t)[1:]:
                blk = blk.split("[[", 1)[0]
                d = re.search(r'^\s*modId\s*=\s*"([^"]+)"', blk, re.M)
                if not d:
                    continue
                rg = re.search(r'^\s*versionRange\s*=\s*"([^"]*)"', blk, re.M)
                ty = re.search(r'^\s*type\s*=\s*"([^"]+)"', blk, re.M)
                mand = re.search(r'^\s*mandatory\s*=\s*(\w+)', blk, re.M)
                if ty:
                    req = ty.group(1) == "required"
                elif mand:
                    req = mand.group(1) == "true"
                else:
                    req = True
                kind = ty.group(1) if ty else ("required" if req else "optional")
                deps.append((d.group(1), rg.group(1) if rg else "", req, kind))
            return sid, sv, deps, jj
    return None, None, [], {}


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    d = sys.argv[1]
    jars = sorted(f for f in os.listdir(d) if f.endswith(".jar"))
    present, by_id, problems, embedded = {}, {}, [], {}
    for j in jars:
        sid, sv, deps, jj = read_meta(os.path.join(d, j))
        embedded.update(jj)
        if not sid:
            print(f"  ?? {j}: no NeoForge/Forge metadata (Fabric-only or a library jar)")
            continue
        present[sid] = sv
        by_id.setdefault(sid, []).append((j, sv))
        present.setdefault("__deps__", []).append((sid, j, deps))

    print(f"{len(jars)} jars in {d}; {len(by_id)} distinct mod ids\n")

    print("== DUPLICATE MOD IDS")
    dupes = {k: v for k, v in by_id.items() if len(v) > 1}
    if dupes:
        for k, v in sorted(dupes.items()):
            problems.append(f"duplicate modId {k}")
            print(f"  !! {k}: " + ", ".join(f"{n} (v{ver})" for n, ver in v))
    else:
        print("  none")

    print("\n== UNSATISFIED REQUIRED DEPENDENCIES")
    bad = 0
    for sid, jar, deps in present.get("__deps__", []):
        for dep, rng, req, _kind in deps:
            if not req or dep in PROVIDED or dep == sid:
                continue
            have = present.get(dep) or embedded.get(dep.lower())
            if have is None:
                bad += 1
                problems.append(f"{sid} requires missing {dep} {rng}")
                print(f"  !! {sid:<22} requires {dep:<28} {rng:<22} -> NOT PRESENT")
                continue
            via = " (jarjar)" if dep not in present else ""
            ok, why = in_range(have, rng)
            if not ok:
                bad += 1
                problems.append(f"{sid} requires {dep} {rng}, have {have}")
                print(f"  !! {sid:<22} requires {dep:<28} {rng:<22} -> have {have}{via} ({why})")
    if not bad:
        print("  none")

    # 3. MUTUALLY EXCLUSIVE. A jar may declare type="incompatible" against another
    #    mod; FML then refuses to load the pair at all ("Mod X is incompatible with Y
    #    any"), a hard pre-load FATAL with no world created. This is NOT a dependency
    #    problem - nothing is missing - so neither check above can see it, and both
    #    called the 0.11.0 set clean while no boot could load it: Cultural Delights
    #    0.19.8 declares cookscollection incompatible for "*" after REQUIRING it at
    #    0.18.x. It binds the BOOT only; the generator and AuditRoles read jars from
    #    disk and never load them, so such a pair can legitimately stay in the set.
    print("\n== MUTUALLY EXCLUSIVE MODS (no boot loads the pair; does NOT fail the run)")
    clash = 0
    exclusive = []
    for sid, jar, deps in present.get("__deps__", []):
        for dep, rng, req, kind in deps:
            if kind not in ("incompatible", "discouraged") or dep == sid:
                continue
            have = present.get(dep)
            if have is None:
                continue          # declared against a mod that is not here - fine
            if rng not in ("", "*"):
                ok, _why = in_range(have, rng)
                if not ok:
                    continue      # clash is version-scoped and ours sits outside it
            clash += 1
            shown = rng or "*"
            if kind == "incompatible":
                # NOT appended to `problems`, so this does not fail the run. The pair is
                # kept in the set ON PURPOSE - the generator and AuditRoles read jars from
                # disk and never load them - so making it fatal would mean this script
                # exits 1 for ever, and a checker that always fails is exactly what the
                # header warns against. It is a boot constraint to honour, not a jar to
                # delete.
                exclusive.append("%s is INCOMPATIBLE with %s %s" % (sid, dep, shown))
                print("  !! %-22s INCOMPATIBLE with %-24s %-10s -> have %s;"
                      " they cannot boot together" % (sid, dep, shown, have))
            else:
                print("  ~~ %-22s discourages      %-24s %-10s -> have %s;"
                      " boots, but warns" % (sid, dep, shown, have))
    if not clash:
        print("  none")
    else:
        print("  -> each pair above needs a BOOT carrying one and not the other.")
        print("     Cultural Delights / Cook's Collection is handled by the")
        print("     `gradlew runServer -PnoCulturalDelights` split; see tools/tagtest-cooks.txt.")

    print(f"\nSUMMARY  {len(problems)} problem(s), {len(exclusive)} mutual exclusion(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
