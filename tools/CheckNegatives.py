#!/usr/bin/env python
"""Find negative assertions that UPSTREAM has made false.

THE RULE THIS ENFORCES
----------------------
A `c:` tag is a UNION. Any mod can add to it, and a mod's own entry cannot be
withdrawn by anybody. So a cost floor, or an `AuditRoles.ps1` never=, governs only
what PANTRYWORK adds - it can never keep an item out of a tag the item's own mod
publishes it into.

That makes a negative assertion about a `c:` tag a statement about the GAME, not
about Pantrywork's judgment, and an upstream release can falsify it while nothing
here changes. To test the judgment instead, assert on `pantrywork:bridged/*`.

This script finds every such assertion that has already gone false. It bit twice in
0.11.0, both from the same cause - Farm & Charm 1.1.30 adopting the c:foods/*
convention and filing farmers_bread in its own c:foods/bread:

  * tools/tagtest-letsdo.txt went 50/0 -> 45/5 on the first live run
  * PantryworkGameTests.costFloorGatesAndExclusions failed, and because a GameTest
    stops at its first failure it took three runs to find all of them

One run of this script finds them all at once, with no server. Expect more over
time: upstream mods are steadily adopting the convention Pantrywork was written to
paper over.

WHAT IT SCANS
-------------
  1. src/main/java/com/pantrywork/gametest/PantryworkGameTests.java
         assertNotInTag(helper, modItem(helper, "mod:item"), commonTag("path"))
  2. tools/tagtest*.txt and tools/crafttest*.txt
         item replace ... with <mod:item>
         execute unless items ... #c:<path>
     Commented-out lines are skipped, so a scoped-out block is not reported.

A finding is NOT automatically a bug in the payload - usually the payload is right
and the ASSERTION is stale. Fix it by re-pointing the assertion at the bridged tag,
or by flipping it and recording why.

USAGE
    python -I tools/CheckNegatives.py                     # modern leg
    python -I tools/CheckNegatives.py tools/work/jars-1201 forge1201
Exit 1 if any negative assertion is contradicted, else 0.
"""
import json
import os
import re
import sys
import zipfile


def load_tag_index(jars_dir, dialect):
    """-> {tag_path: [(jar_filename, [item ids])]} for the c:/forge: namespace."""
    ns = 'forge' if dialect == 'forge1201' else 'c'
    seg = 'items' if dialect == 'forge1201' else 'item'
    pattern = re.compile(r'data/%s/tags/%s/(.+)[.]json$' % (ns, seg))
    index = {}
    for fn in sorted(os.listdir(jars_dir)):
        if not fn.lower().endswith('.jar'):
            continue
        try:
            z = zipfile.ZipFile(os.path.join(jars_dir, fn))
        except Exception:
            continue
        for name in z.namelist():
            m = pattern.match(name)
            if not m:
                continue
            try:
                data = json.loads(z.read(name).decode('utf-8'))
            except Exception:
                continue
            vals = [v if isinstance(v, str) else v.get('id', '?')
                    for v in data.get('values', [])]
            index.setdefault(m.group(1), []).append((fn, vals))
    return index, ns


def scan_gametest(path):
    """-> [(source, item, tag)]"""
    if not os.path.isfile(path):
        return []
    with open(path, encoding='utf-8') as fh:
        txt = fh.read()
    out = []
    for item, tag in re.findall(
            r'assertNotInTag\(\s*helper,\s*modItem\(\s*helper,\s*"([^"]+)"\s*\),'
            r'\s*commonTag\("([^"]+)"\)', txt):
        out.append((os.path.basename(path), item, tag))
    return out


def scan_suite(path, ns):
    """-> [(source, item, tag)] - tracks the item the chest currently holds.

    `ns` MUST match the dialect being checked. The two legs use different shared
    namespaces - c: on 1.21.x, forge: on 1.20.1 - and a suite is written for one leg
    only. Reading `#c:` out of a suite and then looking it up in the forge: index
    produced twelve confident false positives on the first run of this script, all of
    them modern-leg suites being judged against 1.20.1 jars. A checker that is wrong
    twelve times out of twelve gets ignored, which is worse than not having one.
    """
    out = []
    current = None
    base = os.path.basename(path)
    tag_re = re.compile(r'execute unless items\s+.*?#%s:([a-z0-9_./-]+)\s*$' % ns)
    with open(path, encoding='utf-8') as fh:
        for raw in fh:
            line = raw.strip()
            if not line or line.startswith('#'):
                continue        # comment, or a deliberately scoped-out block
            m = re.search(r'item replace\s+.*?\swith\s+([a-z0-9_.-]+:[a-z0-9_./-]+)', line)
            if m:
                current = m.group(1)
                continue
            m = tag_re.search(line)
            if m and current and ':' in current:
                out.append((base, current, m.group(1)))
    return out


def main(argv):
    jars_dir = argv[1] if len(argv) > 1 else os.path.join('tools', 'work', 'jars')
    dialect = argv[2] if len(argv) > 2 else 'modern'
    if not os.path.isdir(jars_dir):
        print("FATAL  no such directory: %s" % jars_dir)
        return 1

    index, ns = load_tag_index(jars_dir, dialect)

    claims = []
    # The Java GameTests are modern-only: they run on runGameTestServer, which is the
    # 1.21.1 dev classpath, and they address tags as commonTag(...) == c:. Scanning them
    # against the 1.20.1 jars would compare a c: assertion to a forge: index.
    if dialect != 'forge1201':
        claims.extend(scan_gametest(os.path.join(
            'src', 'main', 'java', 'com', 'pantrywork', 'gametest',
            'PantryworkGameTests.java')))
    tools = 'tools'
    if os.path.isdir(tools):
        for fn in sorted(os.listdir(tools)):
            if re.match(r'(tagtest|crafttest).*\.txt$', fn):
                claims.extend(scan_suite(os.path.join(tools, fn), ns))

    contradicted = []
    for source, item, tag in claims:
        owner = item.split(':', 1)[0]
        hits = [jar for jar, vals in index.get(tag, []) if item in vals]
        if hits:
            contradicted.append((source, item, tag, hits, owner))

    print("%s (%s dialect, %s: namespace): %d negative assertions scanned"
          % (jars_dir, dialect, ns, len(claims)))
    if not claims:
        print("  NOTE: zero is expected on the forge1201 leg and is not a scanner failure.")
        print("  1.20.1 has no `execute if items` - that command arrived in 1.21 - so the")
        print("  Forge suites carry no `unless items #forge:...` lines at all and assert")
        print("  through the predicates in tools/testpack-1201 instead. If that ever changes,")
        print("  this scanner needs a predicate reader; until then there is nothing to check.")
    print()
    print("== CONTRADICTED BY UPSTREAM")
    if not contradicted:
        print("  none")
    for source, item, tag, hits, owner in contradicted:
        own = " (its OWN mod)" if any(owner in h for h in hits) else ""
        print("  !! %-26s asserts %s NOT in %s:%s" % (source, item, ns, tag))
        print("     but it IS, via %s%s" % (", ".join(hits), own))
        print("     -> re-point at pantrywork:bridged/*, or flip it and say why")
    print()
    print("SUMMARY  %d of %d contradicted" % (len(contradicted), len(claims)))
    return 1 if contradicted else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
