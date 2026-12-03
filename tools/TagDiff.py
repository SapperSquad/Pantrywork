#!/usr/bin/env python3
"""TagDiff - diff the item-tag graph of two builds of the same mod.

GATE 1 of a jar-refresh release (see docs/PLAN-0.11.0.md): before regenerating,
every refreshed jar is diffed against the one it replaces so that each later
change in src/generated has a named cause. Going straight to a regeneration
produces one large unattributable diff.

Usage:
    python -I tools/TagDiff.py OLD.jar NEW.jar [--quiet-private] [--dialect item|items]

Reads BOTH tag path dialects, because the two platforms disagree:
    1.21.x  ->  data/<ns>/tags/item/**.json    (singular)
    1.20.1  ->  data/<ns>/tags/items/**.json   (plural)
A tag written under the wrong dialect for its platform is silently dead, so the
report says which dialect each side used.

--dialect restricts the comparison to ONE path dialect, which is what the
generator actually sees: GenerateBridges.ps1 reads singular tags/item on
'modern' and plural tags/items on 'forge1201' (one $TagSeg, never both). Always
pass it. Without it the two dialects are unioned, and a mod that MOVES a tag
between dialects then reports no movement at all - which is wrong twice over,
because a tag in the dialect its platform does not read is dead in-game too, so
relocating one both kills and creates a bridge. Vinery 1.5.3 -> 1.5.6 is the
worked example: nine tags moved plural -> singular, unioned diff "+0 -0 ~0",
dialect-scoped diff nine tags arriving from nowhere.

Shared namespaces (c:, forge:, minecraft:) are the ones Pantrywork can bridge
through; a change there moves the payload. Private tags (the mod's own
namespace) only matter when the generator references them, so they are reported
separately and can be hidden with --quiet-private.

The jars are untrusted third-party data: this script only unzips and parses
JSON, and must be run with -I so nothing is imported from their directory.
"""
import json, sys, zipfile, posixpath, re

SHARED = ("c", "forge", "minecraft")


def norm_entry(e):
    """Tag entries are either "ns:id", "#ns:tag", or {id:..., required:bool}."""
    if isinstance(e, str):
        return e
    if isinstance(e, dict):
        i = e.get("id", "?")
        return i if e.get("required", True) else f"{i}(optional)"
    return repr(e)


def load(path, only_dialect=None):
    """-> (tags{name:set(entries)}, dialects{singular|plural:count}, meta{})

    only_dialect = 'item' or 'items' restricts to the one path dialect the
    target platform's generator reads; None unions both (see --dialect).
    """
    tags, dialects, meta = {}, {"item": 0, "items": 0}, {}
    with zipfile.ZipFile(path) as z:
        for n in z.namelist():
            # metadata we care about: loader floors and declared deps
            if n in ("META-INF/neoforge.mods.toml", "META-INF/mods.toml",
                     "fabric.mod.json"):
                try:
                    meta[n] = z.read(n).decode("utf-8", "replace")
                except Exception:
                    pass
            m = re.match(r"^data/([^/]+)/tags/(items?)/(.+)\.json$", n)
            if not m:
                continue
            ns, dialect, rest = m.group(1), m.group(2), m.group(3)
            dialects[dialect] += 1
            if only_dialect is not None and dialect != only_dialect:
                continue
            name = f"{ns}:{rest}"
            try:
                d = json.loads(z.read(n).decode("utf-8", "replace"))
            except Exception as ex:
                tags.setdefault(name, set()).add(f"<<unparseable: {ex}>>")
                continue
            ent = {norm_entry(e) for e in (d.get("values") or [])}
            if d.get("replace"):
                ent.add("<<replace:true>>")
            # a tag can be split across data dirs; union rather than overwrite
            tags.setdefault(name, set()).update(ent)
    return tags, dialects, meta


def floors(meta):
    """Pull loader/minecraft version ranges + required deps out of the metadata."""
    out = []
    for fname, text in meta.items():
        if fname.endswith(".toml"):
            cur = {}
            for line in text.splitlines():
                line = line.strip()
                mm = re.match(r'^\[\[dependencies\.[^\]]+\]\]', line)
                if mm:
                    if cur.get("modId"):
                        out.append(cur)
                    cur = {}
                    continue
                for key in ("modId", "versionRange", "mandatory", "type"):
                    k = re.match(rf'^{key}\s*=\s*"?([^"\n]*)"?', line)
                    if k:
                        cur[key] = k.group(1).strip().strip('"')
            if cur.get("modId"):
                out.append(cur)
    return out


def main():
    argv = sys.argv[1:]
    quiet_private = "--quiet-private" in argv
    dialect = None
    for i, a in enumerate(argv):
        if a == "--dialect" and i + 1 < len(argv):
            dialect = argv[i + 1]
        elif a.startswith("--dialect="):
            dialect = a.split("=", 1)[1]
    if dialect not in (None, "item", "items"):
        print(f"--dialect must be 'item' or 'items', got {dialect!r}")
        return 2
    args = [a for a in argv if not a.startswith("--") and a != dialect]
    if len(args) != 2:
        print(__doc__)
        return 2
    old_p, new_p = args
    old, od, om = load(old_p, dialect)
    new, nd, nm = load(new_p, dialect)

    print(f"OLD {old_p}")
    print(f"NEW {new_p}")
    print(f"    tag files: old {sum(od.values())} (item={od['item']} items={od['items']})"
          f"  ->  new {sum(nd.values())} (item={nd['item']} items={nd['items']})")
    if dialect is None:
        print("    dialect: BOTH unioned - pass --dialect item|items to see what the "
              "generator reads")
    else:
        print(f"    dialect: {dialect} only (what the generator reads) - "
              f"comparing {len(old)} old vs {len(new)} new tags")
    if (od["item"] > 0) != (nd["item"] > 0) or (od["items"] > 0) != (nd["items"] > 0):
        print("    !! DIALECT CHANGED between builds - singular/plural mismatch is silently dead")

    added = sorted(set(new) - set(old))
    removed = sorted(set(old) - set(new))
    changed = sorted(t for t in (set(new) & set(old)) if new[t] != old[t])

    def is_shared(t):
        return t.split(":", 1)[0] in SHARED

    def show(title, names, body):
        shared = [t for t in names if is_shared(t)]
        private = [t for t in names if not is_shared(t)]
        print(f"\n== {title}: {len(names)} ({len(shared)} shared, {len(private)} private)")
        for t in shared:
            body(t, True)
        if not quiet_private:
            for t in private:
                body(t, False)
        elif private:
            print(f"   [{len(private)} private tags hidden]")

    show("TAGS ADDED", added,
         lambda t, s: print(f" {'*' if s else ' '} + {t}"
                            f"   [{len(new[t])}] {', '.join(sorted(new[t])[:6])}"
                            f"{' ...' if len(new[t]) > 6 else ''}"))
    show("TAGS REMOVED", removed,
         lambda t, s: print(f" {'*' if s else ' '} - {t}"
                            f"   [{len(old[t])}] {', '.join(sorted(old[t])[:6])}"
                            f"{' ...' if len(old[t]) > 6 else ''}"))

    def body_changed(t, s):
        plus = sorted(new[t] - old[t])
        minus = sorted(old[t] - new[t])
        print(f" {'*' if s else ' '} ~ {t}")
        if plus:
            print(f"       +{len(plus)}: {', '.join(plus[:10])}{' ...' if len(plus) > 10 else ''}")
        if minus:
            print(f"       -{len(minus)}: {', '.join(minus[:10])}{' ...' if len(minus) > 10 else ''}")
    show("TAGS CHANGED", changed, body_changed)

    od_, nd_ = floors(om), floors(nm)
    if od_ != nd_:
        print("\n== DECLARED DEPENDENCIES CHANGED")
        for label, d in (("old", od_), ("new", nd_)):
            for e in d:
                req = e.get("type") or ("required" if e.get("mandatory") == "true" else e.get("mandatory", "?"))
                print(f"   {label}: {e.get('modId','?'):<22} {e.get('versionRange','?'):<26} {req}")
    else:
        print("\n== DECLARED DEPENDENCIES: unchanged")

    shared_moved = len([t for t in added + removed + changed if is_shared(t)])
    print(f"\nSUMMARY  +{len(added)} -{len(removed)} ~{len(changed)}"
          f"   shared-namespace movement: {shared_moved}"
          f"   {'<-- PAYLOAD MAY MOVE' if shared_moved else '(payload should not move)'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
