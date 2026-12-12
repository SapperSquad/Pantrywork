#!/usr/bin/env python3
"""Measure a roster CANDIDATE jar before believing anything about it.

    python -I tools/ScanCandidate.py tools/work/jars-eval-0130/*.jar
    python -I tools/ScanCandidate.py --payload forge1201 <jars...>

WHY THIS EXISTS. Every roster decision in this project is supposed to start from the jar
and not from the store page or the player's description, and every time it has been done
by hand the measurement ended up as prose in a doc that nothing could re-check. 0.9.0's
Pam's table, 0.11.0's AnvilCraft table and docs/CONCOCTION-REPORT.md are all the same
measurement re-derived from scratch, and the AnvilCraft one has at least one claim that
was true of the old jar and false of the new one.

It answers the questions docs/TAXONOMY.md's roster table actually has columns for:

  OUTBOUND  does the jar file its food into the canonical c:foods/* axis, or only into a
            private dialect? the dialect tag names are what a bridge would have to join.
  INBOUND   do its own recipes read TAGS or exact item ids? a tag read is a slot Pantrywork
            can fill; an exact id is a slot no data pack can ever reach. Food Extended
            earned its roster place entirely on this column.
  HAZARDS   `replace: true` (it would delete other mods' members), the plural/singular
            tags path for the leg, and invalid resource locations (one bad id voids a
            whole tag list - Pam's Crops ships exactly that bug).

It makes NO judgment and writes nothing into the payload. Costs and floors are still
derived by hand from the recipes, because a floor is a judgment about fairness.
"""
import json, os, re, sys, zipfile
from collections import Counter

LOADER_META = ('META-INF/neoforge.mods.toml', 'META-INF/mods.toml', 'fabric.mod.json')
VALID_ID = re.compile(r'^[a-z0-9_.-]+:[a-z0-9_./-]+$')


def payload_tags(root, leg):
    """Every item tag the shipped Pantrywork payload writes, as '<ns>:<path>'."""
    dirs = [os.path.join(root, 'src', 'main', 'resources', 'data')]
    if leg == 'forge1201':
        dirs = [os.path.join(root, 'src', 'generated', 'forge1201', 'data'),
                os.path.join(root, 'src', 'main', 'forge1201', 'data')]
    else:
        dirs.append(os.path.join(root, 'src', 'generated', 'resources', 'data'))
    out = set()
    for d in dirs:
        if not os.path.isdir(d):
            continue
        for ns in os.listdir(d):
            for sub in ('tags/item', 'tags/items'):
                base = os.path.join(d, ns, *sub.split('/'))
                for dirpath, _, files in os.walk(base):
                    for fn in files:
                        if not fn.endswith('.json'):
                            continue
                        rel = os.path.relpath(os.path.join(dirpath, fn), base)
                        out.add('%s:%s' % (ns, rel[:-5].replace(os.sep, '/')))
    return out


def scan(path, ours):
    z = zipfile.ZipFile(path)
    names = z.namelist()
    r = {'jar': os.path.basename(path), 'size': os.path.getsize(path)}

    # --- identity -------------------------------------------------------------
    meta = [m for m in LOADER_META if m in names]
    r['meta'] = meta
    r['modid'] = r['display'] = r['version'] = '?'
    r['deps'] = []
    if meta:
        txt = z.read(meta[0]).decode('utf-8', 'replace')
        if meta[0].endswith('.json'):
            j = json.loads(txt)
            r['modid'], r['display'], r['version'] = j.get('id', '?'), j.get('name', '?'), j.get('version', '?')
            r['deps'] = sorted(k for k in (j.get('depends') or {}) if k not in ('minecraft', 'java'))
        else:
            def one(k):
                m = re.search(r'(?m)^\s*%s\s*=\s*"([^"]*)"' % k, txt)
                return m.group(1) if m else '?'
            r['modid'], r['display'], r['version'] = one('modId'), one('displayName'), one('version')
            r['deps'] = sorted(set(re.findall(r'(?m)^\s*modId\s*=\s*"([^"]+)"', txt)) - {r['modid'], 'minecraft', 'neoforge', 'forge'})

    # --- items ----------------------------------------------------------------
    r['items'] = len([n for n in names if re.match(r'assets/[^/]+/models/item/.*\.json$', n)])

    # --- tags -----------------------------------------------------------------
    tagfiles, bad, replaces = [], [], []
    ns_count, plural, singular = Counter(), 0, 0
    for n in names:
        m = re.match(r'data/([^/]+)/tags/(items?)/(.+)\.json$', n)
        if not m:
            continue
        ns, kind, rest = m.groups()
        tid = '%s:%s' % (ns, rest)
        tagfiles.append(tid)
        ns_count[ns] += 1
        if kind == 'items':
            plural += 1
        else:
            singular += 1
        try:
            j = json.loads(z.read(n).decode('utf-8', 'replace'))
        except Exception:
            bad.append((tid, 'unparseable JSON'))
            continue
        if j.get('replace') is True:
            replaces.append(tid)
        for e in (j.get('values') or []):
            v = e.get('id') if isinstance(e, dict) else e
            if not isinstance(v, str):
                continue
            probe = v[1:] if v.startswith('#') else v
            if not VALID_ID.match(probe if ':' in probe else 'minecraft:' + probe):
                bad.append((tid, v))
    r.update(tagfiles=len(tagfiles), tag_ns=ns_count.most_common(6),
             plural=plural, singular=singular, replaces=replaces, bad=bad[:8], nbad=len(bad))

    conv = [t for t in tagfiles if t.startswith(('c:', 'forge:'))]
    r['conv'] = len(conv)
    r['canonical'] = sorted(t for t in conv if '/foods/' in t or t.split(':', 1)[1].startswith('foods/'))
    r['dialect'] = sorted(t for t in conv if t not in set(r['canonical']))

    # --- inbound: what its own recipes read -----------------------------------
    tag_slots, item_slots, in_ours = 0, 0, Counter()
    recipes = 0
    for n in names:
        if not re.match(r'data/[^/]+/recipes?/.*\.json$', n):
            continue
        try:
            j = json.loads(z.read(n).decode('utf-8', 'replace'))
        except Exception:
            continue
        recipes += 1
        stack = [j]
        while stack:
            cur = stack.pop()
            if isinstance(cur, dict):
                if 'tag' in cur and isinstance(cur['tag'], str):
                    tag_slots += 1
                    t = cur['tag'].lstrip('#')
                    if t in ours:
                        in_ours[t] += 1
                if 'item' in cur and isinstance(cur['item'], str):
                    item_slots += 1
                stack.extend(cur.values())
            elif isinstance(cur, list):
                stack.extend(cur)
    r.update(recipes=recipes, tag_slots=tag_slots, item_slots=item_slots,
             in_ours=in_ours.most_common(10), in_ours_total=sum(in_ours.values()),
             in_ours_tags=len(in_ours))
    z.close()
    return r


def main(argv):
    leg = 'modern'
    jars = []
    i = 0
    while i < len(argv):
        if argv[i] == '--payload':
            leg = argv[i + 1]; i += 2
        else:
            jars.append(argv[i]); i += 1
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ours = payload_tags(root, leg)
    print('Pantrywork payload (%s leg) writes %d item tags - that is the set an inbound' % (leg, len(ours)))
    print('tag read is checked against.\n')
    for p in jars:
        r = scan(p, ours)
        print('=' * 78)
        print('%s   (%s bytes)' % (r['jar'], format(r['size'], ',')))
        print('  id %s  "%s"  v%s   meta %s' % (r['modid'], r['display'], r['version'], ','.join(r['meta']) or 'NONE'))
        if r['deps']:
            print('  declared deps: %s' % ', '.join(r['deps']))
        print('  %d item models   %d tag files (%d conventional)   path: %d singular / %d plural'
              % (r['items'], r['tagfiles'], r['conv'], r['singular'], r['plural']))
        print('  tag namespaces: %s' % ', '.join('%s=%d' % x for x in r['tag_ns']))
        print('  OUTBOUND canonical foods/* : %s' % (', '.join(r['canonical']) if r['canonical'] else 'NONE - dialect only'))
        d = r['dialect']
        print('  OUTBOUND dialect (%d): %s%s' % (len(d), ', '.join(d[:14]), ' ...' if len(d) > 14 else ''))
        print('  INBOUND  %d recipes: %d TAG slots vs %d exact-item slots' % (r['recipes'], r['tag_slots'], r['item_slots']))
        print('           %d of those tag reads land in %d tags Pantrywork writes%s'
              % (r['in_ours_total'], r['in_ours_tags'], ':' if r['in_ours'] else ''))
        for t, c in r['in_ours']:
            print('             %-42s %d' % (t, c))
        if r['replaces']:
            print('  *** HAZARD replace:true in %d tag(s): %s' % (len(r['replaces']), ', '.join(r['replaces'][:5])))
        if r['nbad']:
            print('  *** HAZARD %d invalid/unreadable tag entr(ies) - one bad id voids a whole list:' % r['nbad'])
            for t, v in r['bad']:
                print('             %-42s %r' % (t, v))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
