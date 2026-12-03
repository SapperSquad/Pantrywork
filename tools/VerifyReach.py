"""Prove that a shrinking payload diff lost no REACH, only attribution.

Why this exists
---------------
When the "already present" rule makes Pantrywork stop injecting an item, the claim is that the
target tag already reaches that item through its own definers' references, so no recipe loses an
ingredient. GenerateBridges.ps1 decides that itself, so asking it to confirm its own decision is
circular. This is a second implementation: it reads the jars directly, builds its own item-tag
graph and resolves reachability on its own, so agreement between the two means something.

It answers exactly one question, for every item a payload diff removed:

    is this item still reached by that tag, following only references whose EVERY definer
    also defines the parent tag?

A "no" is a LOST BRIDGE - the dangerous class in PLAN GATE 2 - and exits 1.

Usage
-----
    git diff src/generated > d.diff
    git status --porcelain src/generated | grep '^ D' | sed 's/^...//' \
      | while read f; do echo "### DELETED $f"; git show "HEAD:$f"; done > deleted.txt
    python -I tools/VerifyReach.py "tools/work/jars;tools/work/jars-26x" d.diff deleted.txt

Deleted files must be passed separately: a deletion's content is not in `git diff` in a form
that can be read back, and its `+++` line is /dev/null (see trap 1).

Three traps in reading a git diff programmatically, all of which produced false alarms here
before being fixed (recorded in docs/DECISIONS-0.11.0.md, D3):

 1. A DELETED file's `+++` line is `/dev/null`, so keying the current filename off `+++ b/...`
    leaves it stale and files that file's removals under the PREVIOUS file's tag. Key off the
    `diff --git a/<path>` header, which every file has, and skip /dev/null targets.
 2. JSON's last array entry has no trailing comma, so removing it re-punctuates the line above
    and git reports a SURVIVING item as both - and +. A removal is (- ids) MINUS (+ ids), per
    file - never a scan of - lines alone.
 3. Platform dialect. 1.21 reads data/<ns>/tags/item/ (singular); 1.20.1 Forge reads tags/items/
    (plural) under forge:. Reading both at once silently unions two vocabularies - the same trap
    tools/TagDiff.py has a --dialect flag for.
"""
import io, json, os, re, sys, zipfile
from collections import defaultdict

TAGRE = re.compile(r"^data/([^/]+)/tags/(item|items)/(.+)\.json$")
ID    = re.compile(r'"id"\s*:\s*"([^"]+)"')


def build_graph(jardirs, ns, seg):
    """bare tag path -> [entries], and bare tag path -> {definer mod ids}"""
    entries, definers = defaultdict(list), defaultdict(set)
    for d in jardirs:
        if not os.path.isdir(d):
            raise SystemExit("no such jar dir: " + d)
        for fn in sorted(os.listdir(d)):
            if not fn.endswith(".jar"):
                continue
            with zipfile.ZipFile(os.path.join(d, fn)) as z:
                mid = _modid(z) or fn
                for n in z.namelist():
                    m = TAGRE.match(n)
                    if not m or m.group(2) != seg or m.group(1) != ns:
                        continue
                    try:
                        j = json.loads(z.read(n).decode("utf-8-sig", "replace"))
                    except Exception:
                        continue
                    vals = [_norm(v) for v in (j.get("values") or [])]
                    entries[m.group(3)].extend([v for v in vals if v])
                    definers[m.group(3)].add(mid)
    return entries, definers


def _modid(z):
    for n in ("META-INF/neoforge.mods.toml", "META-INF/mods.toml", "fabric.mod.json"):
        try:
            raw = z.read(n).decode("utf-8", "replace")
        except KeyError:
            continue
        if n.endswith(".json"):
            try:
                return json.loads(raw).get("id")
            except Exception:
                pass
        else:
            m = re.search(r'^\s*modId\s*=\s*"([^"]+)"', raw, re.M)
            if m:
                return m.group(1)
    return None


def _norm(v):
    if isinstance(v, str):
        return v
    if isinstance(v, dict):
        return v.get("id")
    return None


def reach(tag, entries, definers, ns, owners=None, owned_only=False, visited=None):
    if visited is None:
        visited = set()
    out = set()
    if tag in visited or tag not in entries:
        return out
    visited.add(tag)
    for e in entries[tag]:
        e = e.split(" ")[0].strip()
        if e.startswith("#"):
            ref = e[1:]
            key = ref[len(ns) + 1:] if ref.startswith(ns + ":") else ref
            if owned_only:
                ro = definers.get(key)
                # EVERY definer of the referenced tag must also define the parent. Overlap is
                # not enough: following a reference only SOME definers write makes our skip
                # depend on a third mod staying installed, which is how 0.6.0 broke Croptopia
                # dough in Pam's recipes when Farm & Charm was uninstalled.
                if not ro or not ro.issubset(owners or set()):
                    continue
            out |= reach(key, entries, definers, ns, owners, owned_only, visited)
        else:
            out.add(e)
    return out


def removals(diff_path, deleted_path, tagpath_re):
    minus, plus, cur, skip = {}, {}, None, False
    for line in io.open(diff_path, encoding="utf-8", errors="replace"):
        m = re.match(r"^diff --git a/(\S+) b/(\S+)$", line.strip())
        if m:
            mm = tagpath_re.match(m.group(1))
            cur, skip = (mm.group(1) if mm else None), False
            continue
        if line.startswith("+++ ") and line.strip().endswith("/dev/null"):
            skip = True                       # trap 1
            continue
        if not cur or skip or line.startswith("---") or line.startswith("+++"):
            continue
        mm = ID.search(line)
        if not mm:
            continue
        if line.startswith("-"):
            minus.setdefault(cur, set()).add(mm.group(1))
        elif line.startswith("+"):
            plus.setdefault(cur, set()).add(mm.group(1))
    out = [(t, i) for t, gone in minus.items()
                  for i in sorted(gone - plus.get(t, set()))]   # trap 2
    added = [(t, i) for t, got in plus.items()
                    for i in sorted(got - minus.get(t, set()))]
    cur = None
    if deleted_path:
        for line in io.open(deleted_path, encoding="utf-8", errors="replace"):
            m = re.match(r"^### DELETED (\S+)$", line.strip())
            if m:
                mm = tagpath_re.match(m.group(1))
                cur = mm.group(1) if mm else None
                continue
            if not cur:
                continue
            mm = ID.search(line)
            if mm:
                out.append((cur, mm.group(1)))
    return sorted(set(out)), sorted(set(added))


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    jardirs = [p for p in re.split(r"[;:](?![\\/])", sys.argv[1]) if p]
    diff_path = sys.argv[2]
    deleted_path = sys.argv[3] if len(sys.argv) > 3 else None
    platform = sys.argv[4] if len(sys.argv) > 4 else "modern"
    ns, seg = ("forge", "items") if platform == "forge1201" else ("c", "item")
    tagpath_re = re.compile(
        r"^src/generated/" +
        (r"forge1201/data/forge/tags/items/" if platform == "forge1201"
         else r"resources/data/c/tags/item/") + r"(.+)\.json$")

    entries, definers = build_graph(jardirs, ns, seg)
    gone, added = removals(diff_path, deleted_path, tagpath_re)

    bad, ok = [], 0
    for tag, item in gone:
        owners = definers.get(tag, set())
        if item in reach(tag, entries, definers, ns, owners, owned_only=True):
            ok += 1
        else:
            loose = item in reach(tag, entries, definers, ns)
            bad.append((tag, item, loose))

    print(f"platform {platform}  ({ns}:, tags/{seg})   jar dirs: {', '.join(jardirs)}")
    print(f"tags loaded: {len(entries)}")
    print(f"(tag, removed item) pairs checked: {len(gone)}")
    print(f"  STILL REACHED under the every-definer rule : {ok}")
    print(f"  NOT reached (would be a LOST BRIDGE)       : {len(bad)}")
    for tag, item, loose in bad:
        print(f"    !! {ns}:{tag} <- {item}   (reached ignoring ownership: {loose})")
    print(f"genuine ADDITIONS (new reach we authored): {len(added)}")
    for tag, item in added:
        print(f"    + {ns}:{tag} <- {item}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
