# GenForge1201Suites.py - generate the Forge 1.20.1 probe datapack and both 1.20.1 suites.
#
#   python tools/GenForge1201Suites.py solo
#   python tools/GenForge1201Suites.py compat --candidates          # phase 1, writes existence.txt
#   python tools/GenForge1201Suites.py compat --final <existence.out>  # phase 2, writes the suite
#   python tools/GenForge1201Suites.py compat --check               # header vs the jar set, exit 1 on drift
#
# WHY THIS EXISTS, AND WHY IT IS PYTHON
# -------------------------------------
# Every other tool here is PowerShell (plus two .java). This one is Python because it does
# nothing but read zip entries and resolve a JSON tag graph, and the project already has a
# second language precedent (tools/GenPromo.java). Python 3.12 is installed on this machine.
# If that ever stops being true, the logic is ~150 lines and ports cleanly - but DO port it
# rather than hand-editing the suites, because both suite files say "re-derive, do not edit".
#
# WHY THE 1.20.1 SUITES CANNOT LOOK LIKE tagtest.txt
# --------------------------------------------------
# `execute if items` and minecraft:crafter are both 1.21 features. On 1.20.1 the only way to
# ask "is this item in this tag" without a player is a predicate, so this script emits one
# predicate per probed tag into tools/testpack-1201 (a test instrument - it is NEVER shipped
# and holds no tag of its own), and the suite sets each item into an armor stand's mainhand
# and asks `execute as ... if predicate`.
#
# Every assertion is phrased so the expected answer is "Test passed": positives with `if`,
# negatives with `unless`. That is not cosmetic - inside an `execute as` fork 1.20.1 SWALLOWS
# the "Test failed" message, so a failed assertion answers nothing at all. tools/CountSuite.ps1
# already counts a missing answer as failed, so the suites stay sound; but it means a suite
# written with `# expect:` annotations would silently classify wrong. Do not add them here.
#
# WHAT IS DERIVED AND WHAT IS DECLARED
# ------------------------------------
# Expectations come from the shipped payload's own tag closure (solo) or from the merged tag
# graph of the jars actually in the harness mods/ folder (compat). Two things are declared by
# hand, both with their reason in the output: SOLO_PINNED and KNOWN_ABSENT. Everything else is
# measured. The compat scenario additionally runs a one-off runtime existence pass, because the
# merged graph names items from mods that are not in the boot, and `item replace` with an
# unknown item would leave the previous item in the hand and silently test the wrong thing.
# The jar COUNTS printed in the compat header are derived as well - boot_roster() says why that
# had to stop being a literal.
import zipfile
import json
import os
import io
import re
import sys
import collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRV = os.path.join(ROOT, 'tools', 'forge-server-1201')
MODS = os.path.join(SRV, 'mods')
MCJAR = os.path.join(SRV, 'libraries', 'net', 'minecraft', 'server',
                     '1.20.1-20230612.114412', 'server-1.20.1-20230612.114412-srg.jar')
JARS_1201 = os.path.join(ROOT, 'tools', 'work', 'jars-1201')
SCENARIOS = os.path.join(ROOT, 'tools', 'gate-scenarios.json')
FORGE_TOML = os.path.join(ROOT, 'src', 'forge1201', 'templates', 'META-INF', 'mods.toml')
PACK = os.path.join(ROOT, 'tools', 'testpack-1201')
PRED = os.path.join(PACK, 'data', 'pwtest', 'predicates')
BUILT = os.path.join(ROOT, 'build', 'libs')

ROLES = ['starch', 'protein', 'dairy', 'garnish', 'liquid_base', 'sweetener']

# Canonical tags the SOLO suite asserts: the ones that hold a vanilla item with no mod present.
SOLO_CANON = ['forge:foods/bread', 'forge:foods/cooked_chicken', 'forge:foods/fruit',
              'forge:foods/raw_fish', 'forge:foods/raw_beef', 'forge:foods/raw_chicken',
              'forge:foods/raw_mutton', 'forge:foods/raw_pork', 'forge:foods/vegetable',
              'forge:foods/milk', 'forge:drinks', 'forge:drinks/milk', 'forge:crops/grain']

# Solo semantics pinned on purpose: these items DO sit in a canonical forge: tag but reach no
# role tag until the mod owning the intermediate shows up. Asserted so that wiring one up later
# is a deliberate, visible change rather than a drift.
SOLO_PINNED = [
    ('minecraft:cooked_chicken',
     'in forge:foods/cooked_chicken, but the hop to protein runs through forge:foods/cooked_meat,\n'
     "#   which Farmer's Delight defines and a solo boot does not have"),
    ('minecraft:apple',
     'canonicalised into forge:foods/fruit but intentionally not a role component'),
    ('minecraft:wheat',
     'a crop (forge:crops/grain), not a prepared component'),
]

# The COMPAT merged graph says these belong in the tag; this line deliberately does not deliver
# them. Asserted as negatives so the gap is tested rather than implied.
def _note(*lines):
    """One note, written as plain lines. The suite writer puts it in a comment, so
    continuations carry the comment column. Built with chr(10) on purpose: this file has
    been mangled once by a backslash escape that did not survive the tool writing it."""
    return (chr(10) + '#     ').join(lines)


DOUGH_NOTE = _note(
    "GATE-DROPPED ON THIS LINE. forge:doughs carries Croptopia's 2.1-wheat floor and these",
    "doughs all undercut it (FD 1.083, Kaleidoscope 1.013, Pam's 0.6, Create 2/3), so they",
    "are legitimate only alongside Farm & Charm, which declares its own 0.094 floor. 1.21",
    "ships that condition as a pack overlay; pack format 15 has no overlays at all, so on",
    "1.20.1 the four entries are dropped instead (docs/FORGE-1201.md). Upstream compounds",
    "it: Croptopia's forge:doughs -> #forge:dough edge is OPTIONAL and sits in a cycle with",
    "Kaleidoscope's forge:dough -> #forge:doughs, so the game drops that edge in silence.",
    "Net effect, measured: forge:dough holds all six doughs, forge:doughs holds two. This",
    "is a real capability difference between the 1.21 and 1.20.1 jars, not an oversight.",
)

FLOUR_NOTE = _note(
    "GATE-DROPPED ON THIS LINE. Kaleidoscope's flour (1 wheat) undercuts the dearest floors",
    "on forge:flour - Croptopia 2 and Pam's 1 - so on 1.21 it ships behind a gate on any of",
    "five rescuing mods. Pack format 15 has no overlays, so here it is dropped instead.",
    "This is half one of the c:flours/wheat fix: KC 1.7.0 moved its flour out of the shared",
    "flour tags into its own wheat leaf, and sourcing that leaf puts it back - but on this",
    "line only into the targets where it is ungated (forge:flours, forge:foods/flour).",
    "It loses nothing here it had before: KC never reached forge:flour on 1.20.1 either.",
)

FLOUR_WHEAT_NOTE = _note(
    "GATE-DROPPED ON THIS LINE. forge:flour/wheat is the spelling 1.20.1 actually READS - 5",
    "recipes, Create 3 and Kaleidoscope 2 - and its floors are AnvilCraft 2/3, Create 2/3",
    "and Kaleidoscope 1. Hearth and Harvest's flour at 1/2 clears the first two and fails",
    "the third, so 1.21 would ship it behind an anvilcraft-or-create gate and with no",
    "overlays it is dropped. The other entrant on this tag, Refurbished Furniture's wheat",
    "flour at 3.35, PASSES outright and IS delivered here.",
)


# Each entry carries its OWN note. They shared one until 0.12.0, and that one was
# dough-specific prose - so the moment a second tag was gate-dropped it would have printed a
# paragraph about Croptopia's dough floor underneath a flour assertion.
KNOWN_ABSENT = [
    ('forge:doughs', 'farmersdelight:wheat_dough', DOUGH_NOTE),
    ('forge:doughs', 'kaleidoscope_cookery:raw_dough', DOUGH_NOTE),
    ('forge:doughs', 'pamhc2foodcore:doughitem', DOUGH_NOTE),
    ('forge:doughs', 'create:dough', DOUGH_NOTE),
    # Added at 0.11.0. AnvilCraft joined the roster in D2 and its dough is the FIFTH entry in
    # the same gate (pantrywork_gate_9, farm_and_charm -> c:doughs on the modern leg), so it is
    # dropped here for the identical reason. This list is hand-declared, so a new roster mod's
    # gated item does not appear in it on its own: the compat boot came back 347/1 naming
    # exactly this item, which is how it was found. A new GATEd entry on a tag that appears
    # here needs a line here too.
    ('forge:doughs', 'anvilcraft:dough', DOUGH_NOTE),
    # Added at 0.12.0 by the c:flours/wheat work. TWO different drops, two different
    # reasons - which is what forced the per-entry notes above.
    ('forge:flour', 'kaleidoscope_cookery:flour', FLOUR_NOTE),
    ('forge:flour/wheat', 'hearthandharvest:flour', FLOUR_WHEAT_NOTE),
    # Added at 0.13.0 by My Nether's Delight, and found the way the AnvilCraft line above says
    # it would be: the compat boot came back 375/1 naming exactly this item. The reason is NOT
    # the AnvilCraft one, though, and the difference is worth keeping. Pantrywork does not put
    # ghast_dough in any dough tag at all - it is EXCLUDED outright, a ghast drop carrying no
    # grain. It reaches forge:dough entirely on My Nether's Delight's own files, and the static
    # merged graph then infers it into forge:doughs across the same optional Croptopia edge the
    # game drops at runtime. So this is the SEVENTH casualty of DOUGH_NOTE's cycle and nothing
    # to do with a gate: measured in the harness, ghast_dough answers `forge:dough` and does
    # not answer `forge:doughs`, exactly like FD's, Kaleidoscope's, Pam's and Create's.
    ('forge:doughs', 'mynethersdelight:ghast_dough', DOUGH_NOTE),
]
# Cases from the design record. Asserted by name so sampling can never drop them.
NAMED = [
    ('forge:fruits', ['croptopia:strawberry', 'farm_and_charm:strawberry'],
     "the third-mod rule: both mods' strawberries land here, and neither arrives via the other"),
    ('forge:cookingoil', None,
     "the 0.8.0 flagship - Kaleidoscope's wok oil tag is what unlocked 225 recipes"),
    ('forge:foods/cheese', None,
     "the store-copy audit case: cheese comes from these mods and NOT from Farmer's Delight"),
    ('forge:dough', None, 'the dialect pair forge:dough / forge:doughs'),
    ('forge:doughs', None, 'the dialect pair forge:dough / forge:doughs'),
    ('forge:raw_fishes', None, "Pam's dialect (rawfish) against the canonical spelling"),
    ('forge:rawfish', None, "Pam's dialect (rawfish) against the canonical spelling"),
]

NONFOOD = ['minecraft:stone', 'minecraft:iron_ingot', 'farmersdelight:iron_knife',
           'croptopia:frying_pan', 'minecraft:wheat_seeds', 'aquaculture:iron_fishing_rod']


def payload_jar():
    cands = [f for f in os.listdir(BUILT) if f.startswith('pantrywork-') and
             f.endswith('-forge-mc1201.jar')]
    if not cands:
        raise SystemExit('No pantrywork-*-forge-mc1201.jar in build/libs - run: gradlew forgeJar1201')
    cands.sort(key=lambda f: os.path.getmtime(os.path.join(BUILT, f)))
    return os.path.join(BUILT, cands[-1])


def load(defs, path_or_zip):
    zf = path_or_zip if isinstance(path_or_zip, zipfile.ZipFile) else zipfile.ZipFile(path_or_zip)
    for n in zf.namelist():
        # 1.20.1 is PLURAL tags/items/. A 1.21-shaped payload (singular tags/item/) is silently
        # dead on this line, which is exactly what the suites' positives are there to catch.
        if '/tags/items/' not in n or not n.endswith('.json'):
            continue
        ns = n.split('data/', 1)[1].split('/', 1)[0]
        tid = '%s:%s' % (ns, n.split('/tags/items/', 1)[1][:-5])
        try:
            d = json.loads(zf.read(n).decode('utf-8-sig'))
        except ValueError:
            continue
        if d.get('replace'):
            defs[tid] = []
        defs.setdefault(tid, []).extend(d.get('values', []))
    return defs


def resolver(defs):
    def resolve(tid, seen=None):
        if seen is None:
            seen = set()
        if tid in seen or tid not in defs:
            return set()
        seen.add(tid)
        out = set()
        for v in defs[tid]:
            i = v if isinstance(v, str) else v.get('id')
            if not i:
                continue
            out |= resolve(i[1:], seen) if i.startswith('#') else {i}
        return out
    return resolve


# ------------------------------------------------- the compat boot roster, DERIVED not typed
# This header used to read "the 18 roster jars" as a literal, and by 0.13.0 it was wrong twice
# over: 22 jars load, and only 19 of those are roster mods. It is the exact defect
# boot-forge1201.ps1 warns about ten lines above its own derived $compatJars - "a hardcoded
# list of filenames is a second copy of the jar set, and the second copy is the one nobody
# updates" - reappearing one layer up, in the generator that WRITES the header. So both
# figures now come from the same two files the boot script reads.
#
# Both figures, because the difference between them is what made the 0.13.0 store copy claim
# "20 of the roster mods": a jar that loads is not the same thing as a mod on the roster.
# Three of the 22 are neither - architectury and epherolib are libraries other jars hard-depend
# on, and heartydelight is present for an inbound-only reason and bridges nothing.
_TOML_VAL = re.compile(r'''=\s*(?:"([^"]*)"|'([^']*)')''')


def _toml_val(line):
    """The first quoted value on a TOML line. Hand-parsed rather than handed to tomllib for
    two measured reasons: the 1.20.1 TEMPLATE is not valid TOML (its tables are headed
    [[dependencies.${mod_id}]] and ${...} is not a legal bare key), and real mods.toml files
    on this shelf put a comment after the value on the same line - Croptopia and EpheroLib
    both ship `modId="croptopia" #mandatory`, which a naive split on = and strip of quotes
    reads as the mod id `croptopia" #mandatory`."""
    m = _TOML_VAL.search(line)
    return None if not m else (m.group(1) if m.group(1) is not None else m.group(2))


def roster_mod_ids():
    """The 1.20.1 roster of record: every optional (mandatory=false) dependency Pantrywork's
    own mods.toml declares. That file is the roster for this leg - the store copy and gallery
    4 are written against the same list - so a mod joining the roster moves this header on its
    own, with nothing here to update."""
    out, block, mid, mandatory = [], None, None, None
    for raw in io.open(FORGE_TOML, encoding='utf-8').read().splitlines():
        t = raw.strip()
        if t.startswith('#'):
            continue
        if t.startswith('[['):
            if block == 'dep' and mid and mandatory == 'false':
                out.append(mid)
            block = 'dep' if t.startswith('[[dependencies') else 'other'
            mid = mandatory = None
        elif block == 'dep':
            if t.startswith('modId'):
                mid = _toml_val(t)
            elif t.startswith('mandatory'):
                # Split a trailing comment off first: `mandatory = false  # optional` would
                # otherwise read as 'false  # optional', drop that mod from the roster count,
                # and print a quietly wrong number - the bug this block exists to stop.
                mandatory = t.split('=', 1)[1].split('#', 1)[0].strip().strip('"\'').lower()
    if block == 'dep' and mid and mandatory == 'false':
        out.append(mid)
    return set(out)


def jar_mod_ids(path):
    """Every modId a jar declares in its own [[mods]] blocks. META-INF/mods.toml is tried
    FIRST because it is the spelling THIS line uses; knowing only the newer
    neoforge.mods.toml is what made every 1.20.1 jar fall back to its filename as its mod id
    in CostFloor.ps1 (docs/FORGE-1201.md). A filename is not a mod id here:
    letsdo-vinery-forge-1.4.41.jar declares `vinery` and
    kaleidoscopecookery-1.7.0-forge+mc1.20.1.jar declares `kaleidoscope_cookery`."""
    ids = []
    with zipfile.ZipFile(path) as zf:
        names = zf.namelist()
        for cand in ('META-INF/mods.toml', 'META-INF/neoforge.mods.toml'):
            if cand not in names:
                continue
            block = None
            for raw in zf.read(cand).decode('utf-8-sig', 'replace').splitlines():
                t = raw.strip()
                if t.startswith('#'):
                    continue
                if t.startswith('[['):
                    block = 'mods' if t.startswith('[[mods]]') else 'other'
                elif block == 'mods' and t.startswith('modId'):
                    v = _toml_val(t)
                    if v:
                        ids.append(v)
            break
    return ids


def boot_roster():
    """(jars that load, roster mod ids among them, the rest) for -Scenario compat, derived
    exactly the way boot-forge1201.ps1 derives $compatJars: every jar in tools/work/jars-1201
    except the ones tools/gate-scenarios.json excludes, each with its reason."""
    if not os.path.isdir(JARS_1201):
        raise SystemExit('No tools/work/jars-1201 - the compat header counts are derived from '
                         'it. The jars are gitignored and have to be fetched; '
                         'jars-1201/SOURCES.md IS in the repo and says how.')
    excluded = set(json.load(io.open(SCENARIOS, encoding='utf-8'))['forge1201']['excluded'])
    jars = sorted(f for f in os.listdir(JARS_1201)
                  if f.endswith('.jar') and f not in excluded)
    # The same floor the boot script throws on, for the same reason: a roster collapsed to a
    # handful of jars means the directory is wrong, not that the roster shrank.
    if len(jars) < 15:
        raise SystemExit('derived roster is only %d jars - check tools/work/jars-1201' % len(jars))
    roster = roster_mod_ids()
    on, off = [], []
    for f in jars:
        ids = jar_mod_ids(os.path.join(JARS_1201, f))
        hit = [i for i in ids if i in roster]
        (on if hit else off).append(hit[0] if hit else (ids[0] if ids else f))
    return len(jars), sorted(on), sorted(off)


def compat_roster_lines():
    """The compat header's roster paragraph. A function, not inline in gen_compat, so that
    --check can rebuild it WITHOUT the payload jar, the MC jar or the harness mods/ folder -
    those are what make a full re-derive expensive, and none of them affects these lines."""
    njars, on_roster, off_roster = boot_roster()
    lines = [
        '# (mods/ = the forge jar + the %d jars that load on this line, %d of them roster mods%s'
        % (njars, len(on_roster), '.' if not off_roster else ';'),
    ]
    if off_roster:
        lines.append('#  the other %d are not on the roster: %s.'
                     % (len(off_roster), ', '.join(off_roster)))
    lines += [
        "#  Both figures are DERIVED, like boot-forge1201.ps1's own $compatJars, from",
        '#  tools/work/jars-1201 minus the exclusions in tools/gate-scenarios.json, then split',
        '#  against the roster in src/forge1201/templates/META-INF/mods.toml. SOURCES.md says',
        '#  why the other mods are excluded.)',
    ]
    return lines


def check_header():
    """Does the COMMITTED compat suite still agree with the jar set on disk?

    Deriving the figures stopped the header being typed wrong, but it cannot stop it going
    stale: add a jar to tools/work/jars-1201 and boot-forge1201.ps1 picks it up on the very
    next boot, while the suite on disk keeps whatever header it was generated with. That is
    the same "second copy" failure one more step along, and the only thing that closes it is
    a check somebody runs. This is it, and it needs no server and no build - run it after any
    change to the jar set or to gate-scenarios.json.
    """
    want = compat_roster_lines()
    path = os.path.join(ROOT, 'tools', 'tagtest-forge1201-compat.txt')
    if not os.path.isfile(path):
        print('MISSING: %s' % path)
        return 1
    got = []
    for raw in io.open(path, encoding='utf-8').read().splitlines()[1:]:
        if not raw.startswith('#') or raw.rstrip() == '#':
            break
        got.append(raw.rstrip())
    if got == want:
        print('compat header agrees with the jar set on disk:')
        for line in want:
            print('   ' + line)
        return 0
    print('DRIFT: tools/tagtest-forge1201-compat.txt no longer matches the jar set on disk.')
    print('')
    print('  the suite says:')
    for line in got:
        print('    ' + line)
    print('  the jar set says:')
    for line in want:
        print('    ' + line)
    print('')
    print('  Re-derive it - do NOT edit the suite. Two phases, server needed for phase 1:')
    print('    python tools/GenForge1201Suites.py compat --candidates')
    print('    powershell -File tools\\boot-forge1201.ps1 -Scenario compat -KeepRunning')
    print('    powershell -File tools\\rcon.ps1 -File tools\\work\\forge1201-existence.txt'
          ' > out.txt')
    print('    python tools/GenForge1201Suites.py compat --final out.txt')
    return 1


def slug(tid):
    return tid.replace(':', '__').replace('/', '_')


def write_pack(tags):
    # ADDITIVE on purpose: the two scenarios probe overlapping but different tag sets, and they
    # are generated by separate runs, so clearing here would leave whichever suite was generated
    # first without its predicates - every one of its probes would then answer nothing and read
    # as a few hundred failures. A predicate nobody asks for costs nothing. To reset the pack
    # from scratch, delete tools/testpack-1201/data and regenerate BOTH scenarios.
    os.makedirs(PRED, exist_ok=True)
    for tid in sorted(tags):
        body = {'condition': 'minecraft:entity_properties', 'entity': 'this',
                'predicate': {'equipment': {'mainhand': {'tag': tid}}}}
        with io.open(os.path.join(PRED, slug(tid) + '.json'), 'w',
                     encoding='utf-8', newline='\n') as fh:
            fh.write(json.dumps(body, indent=2) + '\n')
    with io.open(os.path.join(PACK, 'pack.mcmeta'), 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(json.dumps({'pack': {
            'description': 'Pantrywork 1.20.1 tag probes (test instrument, never shipped)',
            'pack_format': 15}}, indent=2) + '\n')


HEADER_COMMON = [
    '#',
    '# Mechanism: 1.20.1 has neither `execute if items` nor minecraft:crafter - both are 1.21 -',
    "# so membership is asserted through a predicate on an armor stand's mainhand",
    '# (tools/testpack-1201, copied into world/datapacks by tools/boot-forge1201.ps1 BEFORE the',
    '# world loads; skip that copy and every probe answers nothing). Inside an `execute as` fork',
    '# 1.20.1 swallows "Test failed", so EVERY assertion here is phrased to answer "Test passed":',
    '# positives with `if`, negatives with `unless`. A broken assertion answers nothing at all,',
    '# and tools/CountSuite.ps1 counts a missing answer as failed. Do NOT add `# expect:` lines.',
    '#',
    '# GENERATED by tools/GenForge1201Suites.py - re-derive, do not hand-edit.',
]
SETUP = [
    'forceload add 0 0',
    'kill @e[type=minecraft:armor_stand]',
    'summon minecraft:armor_stand 8 -60 8 {Tags:["pwprobe"],Invulnerable:1b,NoGravity:1b,Marker:1b}',
]
TEARDOWN = ['kill @e[tag=pwprobe]', 'forceload remove 0 0']


def emit(lines, item, tid, positive):
    lines.append('item replace entity @e[tag=pwprobe,limit=1] weapon.mainhand with %s' % item)
    lines.append('execute as @e[tag=pwprobe,limit=1] %s predicate pwtest:%s'
                 % ('if' if positive else 'unless', slug(tid)))


def one_per_ns(items):
    by = collections.OrderedDict()
    for i in sorted(items, key=lambda x: (x.split(':')[0] != 'minecraft', x)):
        by.setdefault(i.split(':')[0], i)
    return list(by.values())


def write_suite(name, lines, npos, nneg, tags):
    out = os.path.join(ROOT, 'tools', name)
    with io.open(out, 'w', encoding='utf-8', newline='\r\n') as fh:
        fh.write('\n'.join(lines) + '\n')
    print('suite: %d assertions (%d positive / %d negative) over %d tags -> tools/%s'
          % (npos + nneg, npos, nneg, len(tags), name))


# ------------------------------------------------------------------ solo
def gen_solo():
    defs = load(load({}, MCJAR), payload_jar())
    resolve = resolver(defs)

    def vanilla(tid):
        return sorted(i for i in resolve(tid) if i.startswith('minecraft:'))

    tags = ['pantrywork:food_component'] + \
           ['pantrywork:food_component/%s' % r for r in ROLES] + SOLO_CANON
    write_pack(tags)

    L = ['# Pantrywork on FORGE 1.20.1, SOLO boot: powershell -File tools\\boot-forge1201.ps1 -Scenario solo',
         '# (mods/ = the forge jar alone).'] + HEADER_COMMON + [
        '#',
        "# Expectations are DERIVED from the shipped payload's tag closure with no other mod",
        '# present. Only the section-5 pins are declared by hand, each with its reason.']
    L += SETUP
    npos = nneg = 0

    L += ['', '# --- 1. ROLE TAGS: the headline promise, an item resolving by role ---']
    for r in ROLES:
        tid = 'pantrywork:food_component/%s' % r
        items = vanilla(tid)
        if not items:
            L.append('# %s holds no vanilla item solo - all of its content arrives via other mods.'
                     % tid)
            continue
        for it in items:
            emit(L, it, tid, True)
            npos += 1

    L += ['', '# --- 2. THE UMBRELLA: every role rolls up into one tag ---']
    for it in vanilla('pantrywork:food_component'):
        emit(L, it, 'pantrywork:food_component', True)
        npos += 1

    L += ['', '# --- 3. CANONICAL forge: TAGS - proves the `forge:` namespace AND the plural',
          '#     data/<ns>/tags/items/ path resolve on this line. A 1.21-shaped payload (`c:` +',
          '#     singular tags/item/) is silently dead here, so these carry the port. ---']
    for tid in SOLO_CANON:
        for it in vanilla(tid):
            emit(L, it, tid, True)
            npos += 1

    L += ['', '# --- 4. PURITY: a non-food must reach no food tag, by any route ---']
    for tid in ['pantrywork:food_component'] + ['pantrywork:food_component/%s' % r for r in ROLES]:
        emit(L, 'minecraft:stone', tid, False)
        nneg += 1
    emit(L, 'minecraft:stone', 'forge:foods/fruit', False)
    nneg += 1

    L += ['', '# --- 5. SOLO SEMANTICS, pinned deliberately (see SOLO_PINNED in the generator) ---']
    for item, why in SOLO_PINNED:
        L.append('# %s: %s' % (item.split(':')[1], why))
        emit(L, item, 'pantrywork:food_component', False)
        nneg += 1

    L += [''] + TEARDOWN
    write_suite('tagtest-forge1201.txt', L, npos, nneg, tags)


# ------------------------------------------------------------------ compat
def gen_compat(phase, existence_out):
    defs = load({}, MCJAR)
    jars = sorted(f for f in os.listdir(MODS) if f.endswith('.jar'))
    for f in jars:
        load(defs, os.path.join(MODS, f))
    resolve = resolver(defs)

    ours = set(load({}, payload_jar()).keys())
    # EVERY tag the payload writes except the role layer (handled by the role/umbrella
    # sections above). A `forge:`-only filter stood here first, and it quietly excluded the
    # three mod-namespaced tags the payload also writes - kaleidoscope_cookery:oil,
    # rusticdelight:cooking_oil and origins:meat. The first of those is the single
    # highest-value bridge in the whole payload: Kaleidoscope's wok checks it before it will
    # cook, so all 225 of its wok recipes sit behind it. Leaving it unasserted meant the one
    # claim the 0.8.0 release was built on had no coverage on this line.
    canon = sorted(t for t in ours if not t.startswith('pantrywork:'))

    probes = []   # (section, item, tag, positive, note)

    def add(sec, item, tid, positive=True, note=None):
        probes.append((sec, item, tid, positive, note))

    for r in ROLES:
        tid = 'pantrywork:food_component/%s' % r
        for it in one_per_ns(resolve(tid)):
            add('role', it, tid)
    for it in one_per_ns(resolve('pantrywork:food_component')):
        add('umbrella', it, 'pantrywork:food_component')
    for tid in canon:
        items = resolve(tid)
        if len({i.split(':')[0] for i in items} - {'minecraft'}) < 2:
            continue
        for it in one_per_ns(items):
            add('canon', it, tid)
    for tid, fixed, note in NAMED:
        for it in (fixed if fixed else one_per_ns(resolve(tid))):
            add('named', it, tid, True, note)
    for it in NONFOOD:
        add('purity', it, 'pantrywork:food_component', False)

    absent = {(t, i) for t, i, _ in KNOWN_ABSENT}
    probes = [p for p in probes if (p[2], p[1]) not in absent]
    for tid, it, why in KNOWN_ABSENT:
        add('gate', it, tid, False, why)

    seen, uniq = set(), []
    for p in probes:
        if (p[1], p[2], p[3]) in seen:
            continue
        seen.add((p[1], p[2], p[3]))
        uniq.append(p)
    probes = uniq
    items_needed = sorted({p[1] for p in probes})

    if phase == '--candidates':
        out = os.path.join(ROOT, 'tools', 'work', 'forge1201-existence.txt')
        with io.open(out, 'w', encoding='utf-8', newline='\r\n') as fh:
            fh.write('\n'.join(SETUP) + '\n')
            for it in items_needed:
                fh.write('item replace entity @e[tag=pwprobe,limit=1] weapon.mainhand with %s\n'
                         % it)
        print('phase 1: %d candidate items, %d probes, %d jars in mods/ -> %s'
              % (len(items_needed), len(probes), len(jars), out))
        print('  run it:  powershell -File tools\\rcon.ps1 -File %s > out.txt' % out)
        return

    bad, cur = set(), None
    for line in io.open(existence_out, encoding='utf-8', errors='replace').read().splitlines():
        if line.startswith('>> item replace'):
            cur = line.rsplit(' with ', 1)[1].strip()
        elif cur and line.strip() and not line.startswith('>> '):
            if 'Replaced a slot' not in line:
                bad.add(cur)
            cur = None
    print('phase 2: server rejected %d of %d candidate items (mods not in this boot)'
          % (len(bad), len(items_needed)))
    for b in sorted(bad):
        print('   absent:', b)

    probes = [p for p in probes if p[1] not in bad]
    tags = sorted({p[2] for p in probes})
    write_pack(tags)
    # The server reads world/datapacks/pwtest, which boot-forge1201.ps1 copies ONCE at boot.
    # Phase 2 necessarily runs against a LIVE server (that is where the existence pass came
    # from), so the pack it just wrote is newer than the world's copy and the suite would come
    # back with a few hundred empty answers. Say so rather than leaving it to be rediscovered.
    print('')
    print('  NOTE: the running server still has the OLD probe pack. Re-boot before trusting the')
    print('        suite:  powershell -File tools\\boot-forge1201.ps1 -Scenario compat')

    sections = [
        ('role', '1. ROLE CONVERGENCE - the headline promise. Each line is a DIFFERENT mod\'s\n'
                 "#     ingredient landing in the same role tag, which is what lets one mod's\n"
                 "#     recipe accept another mod's food."),
        ('umbrella', '2. THE UMBRELLA - every role rolls up into one tag.'),
        ('canon', '3. CANONICAL forge: TAGS WE DEFINE OR INJECT INTO - one item per contributing\n'
                  "#     namespace, so a tag that silently loses a mod's contribution shows up here."),
        ('named', '4. NAMED CASES FROM THE DESIGN RECORD - asserted by name, never sampled.'),
        ('purity', '5. PURITY - a non-food must reach no food tag by any route.'),
        ('gate', '6. GATE DROPS, ASSERTED AS ABSENT.'),
    ]

    L = ['# Pantrywork on FORGE 1.20.1, COMPAT boot: powershell -File tools\\boot-forge1201.ps1 -Scenario compat'
         ] + compat_roster_lines() + HEADER_COMMON + [
        '#',
        '# Expectations are DERIVED from the merged tag graph of the jars in mods/, then filtered',
        '# by a one-off runtime existence pass. Declared by hand: the section-6 gate drops and the',
        '# section-4 named cases.',
        '#',
        '# UPSTREAM NOISE on this boot - 16 TagLoader missing-reference errors (pamhc2foodextended',
        '# referencing pamhc2crops/pamhc2trees items; those two mods have NO Forge 1.20.1 build,',
        '# their only 1.20.x builds declaring javafml loaderVersion [49,) where 1.20.1 supplies 47),',
        "# 6 recipe parse errors from the two Pam's jars, and 4 empty-file + 5 loot-table errors from",
        '# culturaldelights 0.16.7, which ships zero-byte vanilla recipe overrides that 1.20.1 cannot',
        '# read as removals. All 31 are byte-identical on a boot with Pantrywork REMOVED',
        '# (-Scenario control), so none of them is ours.']
    L += SETUP

    npos = nneg = 0
    notes = set()
    for key, title in sections:
        sel = [p for p in probes if p[0] == key]
        if not sel:
            continue
        L += ['', '# --- %s ---' % title]
        last = None
        for _, item, tid, positive, note in sel:
            if note and note not in notes:
                L.append('# %s' % note)
                notes.add(note)
            if tid != last:
                L.append('#   -> %s' % tid)
                last = tid
            emit(L, item, tid, positive)
            if positive:
                npos += 1
            else:
                nneg += 1

    L += [''] + TEARDOWN
    write_suite('tagtest-forge1201-compat.txt', L, npos, nneg, tags)


if __name__ == '__main__':
    args = sys.argv[1:]
    if not args or args[0] not in ('solo', 'compat'):
        raise SystemExit(__doc__ or 'usage: GenForge1201Suites.py solo|compat [--candidates|'
                                    '--final <existence.out>|--check]')
    if args[0] == 'solo':
        gen_solo()
    elif args[1:2] == ['--check']:
        # Deliberately before gen_compat: --check reads neither the payload jar, the MC jar nor
        # the harness mods/ folder, so it runs on a clean checkout with only the jar set staged.
        sys.exit(check_header())
    else:
        if len(args) < 2 or args[1] not in ('--candidates', '--final'):
            raise SystemExit('compat needs --candidates, --final <existence.out> or --check')
        gen_compat(args[1], args[2] if len(args) > 2 else None)
