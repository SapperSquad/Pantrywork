# Phase 5 — the live suites (0.11.0)

Companion to `docs/DECISIONS-0.11.0.md` (D1–D4, the payload decisions) and
`docs/REFRESH-0.11.0.md` (GATE 1, the jar refresh). Those two are about **paper**:
arithmetic, static gates, diffs. This one is about **booting it**.

SapperSquad's brief for the release: *"i would rather do a big update. i just want the
time and effort spent making sure everything works flawlessly before we publish."*
Phase 5 is where that effort goes.

---

## 1. Three defects found BEFORE a single boot succeeded

Each one would have made a passing boot meaningless. They are listed first because the
order matters: none of the suite results below could be trusted until all three were fixed.

### 1.1 build.gradle had drifted 13 jars behind the measurement base

The Phase 1 refresh moved 13 jars to new versions in `tools/work/jars`. `build.gradle`
still named the old filenames, and **nothing compared the two.**

Gradle's `runtimeOnly files('…/foo.jar')` does **not** fail when the path does not exist.
The entry is silently dropped, FML never discovers the mod, and `runServer` boots happily
without it. `CountSuite.ps1` then scores an assertion against a missing mod's item as
*expected* (the `item replace` errors with "Unknown item", so nothing is asserted) rather
than as *failed*. **A dev boot missing thirteen mods would have read as a clean run.**

Fixed by re-pinning all 13, adding AnvilCraft (D2), and bumping
`farmers_delight_version` 1.21.1-1.3.2 → 1.3.4 to match the jar the payload was generated
from. `tools/CheckDevClasspath.py` is the new instrument: it proves every pinned path
exists, that no mod is pinned at two versions, and that the maven-resolved Farmer's
Delight is the same one the jar set holds. Mutation-tested against all four faults
including a reconstruction of this exact bug.

Three dependency facts the refresh had introduced, each read out of a `mods.toml`:

| fact | consequence |
|---|---|
| `letsdo-foundation` is a NEW hard dep of Vinery (≥1.0.7), Meadow and Farm & Charm (≥1.1.0) | added; none of the three required it at 0.10.0 |
| Fish of Thieves 21.1.3.1 swapped Cloth Config for `yet_another_config_lib_v3` (≥3.8) | added. **Cloth Config is now required by nothing** — kept because it has always booted here, not because anything needs it |
| Cultural Delights 0.19.8 DROPPED its `cookscollection` hard dep | Cook's stays on its own merits: it owns `cookscollection:cooking_oil`, which is costed |

Also measured, and it narrows the release harness: **NexusLib 1.2.2 raised its floor to
`[21.1.243,)`**, so Bountiful Fares now joins Cultural Delights (`[21.1.247,)`) in being
unable to boot `tools/neo-server-1211` at all, which is pinned to 21.1.241 on purpose.

### 1.2 Cultural Delights 0.19.8 now BREAKS Cook's Collection

The first boot that got past Gradle died before Minecraft started:

```
Mod culturaldelights is incompatible with cookscollection any
```

CD 0.18.x **required** `cookscollection`. CD 0.19.8 declares
`type = "incompatible", modId = "cookscollection", versionRange = "*"`. A hard pre-load
FATAL, no world created. The two can never be loaded together again.

**Neither existing instrument saw it.** An `incompatible` block is not a required
dependency, so `CheckJarSet.py` called the set clean — and so did a required-dependency
scan written during the investigation. Only booting found it. `CheckJarSet.py` now has a
third check, `MUTUALLY EXCLUSIVE MODS`.

It binds the **boot** only. The generator and `AuditRoles.ps1` read jars from disk and
never load them, so the payload still bridges both mods and `tools/work/jars` keeps both
jars on purpose.

So the 0.8.0 addon suite split, one suite per boot:

```
gradlew runServer                      -> Cultural Delights -> tools/tagtest-kaleido.txt
gradlew runServer -PnoCulturalDelights -> Cook's Collection -> tools/tagtest-cooks.txt
```

CD takes the default because it is much the bigger payload contributor (four ½ cuts in
gate `_7`, `raw_calamari` in `_13`, `corn_dough` in `_9`, rescuer on `_8`, plus the D1
oil and salt costs). Cook's is not optional either: it **keys gate `_4`**, which nothing
else can open. The matching negative — that `_4` does not exist without Cook's — is
asserted by kaleido's "must stay UNKNOWN" block, so between the two boots the gate is
proven both ways, which is the standing rule for every gate.

### 1.3 Gradle's own build state

Three different tasks (`generateModMetadata`, `processResources`, `compileJava`) failed in
turn with "Failed to clean up stale outputs" / "Unable to delete directory". Clearing
`.gradle/buildOutputCleanup` and then `build/` wholesale fixed it. Nothing to do with the
payload — recorded only so the next person does not go hunting. `dist/` already held every
jar in `build/libs`, so nothing was lost.

---

## 2. The gate overlays renumbered, and one rescuer left

`tagtest-gates.txt` documents 14 gates by number. The numbers are assigned in sorted
gate-key order, so changing the key set renumbers directories. **The table in that file is
now off by one from `_1` onward, and `S7` is no longer possible.** Re-derived from
`src/generated/resources/pack.mcmeta` + the overlay directories:

| now | rescuers | gated | was |
|---|---|---|---|
| `_1` | `anvilcraft\|create` | `bridged/foods_dough` ← Pam's doughitem | `_5` (create only) |
| `_2` | `bountifulfares\|farm_and_charm` | `c:flour` ← H&H flour + corn_meal | `_1` |
| `_3` | `bountifulfares\|farm_and_charm\|pamhc2foodcore` | `c:flour` ← **anvilcraft:flour**, create:wheat_flour | `_2`, **which also had `kaleidoscope_cookery`** |
| `_4` | `cookscollection` | `c:salt` + `c:salts` ← H&H salt | `_3` |
| `_5` | `cookscollection\|croptopia` | `c:salts` ← Pam's saltitem | `_4` |
| `_6`–`_14` | unchanged keys | `_9` gained **anvilcraft:dough** | same numbers |

Two causes: AnvilCraft joining (D2) created a new alphabetically-first key, and
**Kaleidoscope Cookery 1.7.0 moved its flour from `c:flour` to `c:flours/wheat`**, so it
stopped being a `c:flour` *definer* and dropped out of that gate's rescuer list. Its floor
(1 wheat, the strictest on the tag) became fictional and was removed in D1 — correctly,
and note it **loosens** `c:flour` rather than tightening it.

`tagtest-kaleido.txt`'s "GATE IDENTITY (must stay UNKNOWN)" canary **fired on exactly
this**, which is what it is for. It now watches the retired four-rescuer id.

**STILL TO DO:** `tagtest-gates.txt` and `tagtest-gates-s1..s12.txt` have not been
re-cut. Beyond the renumbering, the scenario definitions pin jar versions that all moved
(FD 1.3.2, Meadow 1.4.8, H&H 1.3.4, KC 1.6.0, F&C 1.1.23, OTBWG 2.6.2, OTTYG 5.3.4), and
**S7 is invalid**: it exists to prove gate `_2` open "with Kaleidoscope Cookery as the ONLY
rescuer", and KC is no longer a rescuer there at all.

---

## 3. Dev boot 1 — Cultural Delights leg

NeoForge 21.1.247, JDK 21, fresh world, logs deleted, `Done (1.340s)`.
**11,077 recipes** (9,742 at 0.9.0). All 25 roster mods loaded bar Cook's, by design.

All 16 suites at their documented counts, zero unexplained failures:

| suite | result | | suite | result |
|---|---|---|---|---|
| tagtest | 14/0 | | brewaqua | 24/0 |
| multi | 14/0 | | seedfix | 10/0 |
| reverse | 18/0 | | collisions | 17/0 |
| crafttest-reverse | 4/0 | | **milkshim** | **15/0** |
| crafttest | 4/0 | | feedback | 204/0 |
| addons | 8/0 | | kaleido | 203/0 + 5 expected |
| origins | 11/0 | | nofandc | 18/3 *by design* |
| **letsdo** | **51/0** | | pams | 119/0 |

`milkshim 15/0` is the one the resume point singled out: `c:milk`'s definer swapped
*inside* this release (Farm & Charm 1.1.30 dropped it, Vinery 1.5.6 picked it up at the
identical floor) and it carries the hand-written gate. **Live-proven.**

`nofandc 18/3` is its documented full-boot result — the three open-gate
`unless #c:doughs` lines.

### 3.1 Farm & Charm 1.1.30 taught the release a rule

`letsdo` came in at **45/5** against its documented 50/0. All five traced to Farm & Charm,
none to the payload — GATE 2 had already classified every one of them
(`DECISIONS-0.11.0.md` row 7, and the farmers_bread passage at 204–212). The *suite* was
asserting the 1.1.23 world.

`TagDiff --dialect item`, 1.1.23 → 1.1.30: **47 tags added (39 shared), 3 removed, 21
changed.** Farm & Charm has adopted the `c:foods/*` convention wholesale, and in the same
pass re-curated its old flat tags, de-listing every composite dish from `c:cooked_chicken`,
`c:cooked_pork`, `c:cooked_beef` and `c:cooked_mutton` while keeping simple cuts.

Two failures were upstream **removing a claim**, so Pantrywork rightly stopped bridging:
`stuffed_chicken` out of `c:foods/cooked_chicken` and `c:cookedchicken` (our
`c:cookedchicken` file was emptied and deleted; Pam's two modules still define the tag so
it resolves), and `bacon_with_eggs` out of `c:foods/cooked_pork`. The items still exist —
it is the claim that went away.

Two were upstream **overriding a Pantrywork judgment**, and these are the interesting ones:
`roasted_chicken` is in `c:foods/cooked_meat` and `farmers_bread` is in `c:foods/bread`
because Farm & Charm files them there itself — though Pantrywork costs roasted_chicken at
~1/9 of a chicken, far below FD's half-cut floor, and `AuditRoles.ps1` has carried
`never = farm_and_charm:farmers_bread` since the 0.7.0 pass.

> **THE RULE, now written into the suite because it generalises.** A cost floor governs
> only what **Pantrywork** adds. A tag is a union and a mod's own entry cannot be
> withdrawn, so no floor and no `never=` can keep an item out of a tag its own mod
> publishes it into. An assertion about a `c:*` tag is therefore a statement about the
> **game**, not about our judgment. To hold the judgment under test, assert on
> `pantrywork:bridged/*` instead.

So the suite now also carries `execute unless items … #pantrywork:bridged/foods_bread`,
which passes — proving the `never=` still holds everywhere it can be held. 51/0.

### 3.2 Log scan

Zero lines matching `pack.mcmeta`, `overlay`, `pantrywork_gate`, `pantrywork:gated`,
`Failed to load`, `Missing data pack`, `Tried to load invalid`. Two `Couldn't load tag`
lines, and both are the documented **KC-without-Quark** pair — one lands on
`carryon:block_blacklist` and one on `kaleidoscope_cookery:cookery_mod_items`, and both
list only `kaleidoscope_cookery:kalc/quark/*` references. Recipe parse errors: exactly the
documented `brewinandchewin:pizza_from_dough` baseline.

Eight `ERROR` lines in total. Two documented (`pamhc2crops`' unreadable
`minecraft:rabbit_food`, the pizza recipe) plus the KC pair. **Four were not catalogued
anywhere; none is Pantrywork-attributable, and they are recorded here so a future boot can
tell a new error from a known one:**

- `RegisterSpawnPlacementsEvent` — NeoForge nagging that some mod's entity has a spawn
  entry without a registered placement.
- `Failed to decode origins:power_type: No key effect in MapLike[…stacking_effect…]` —
  Origins' own data.
- `Missing translations: fishofthieves:shoal_spawning` — Fish of Thieves' own lang.
- `No key layers in MapLike[{}]` — vanilla reading empty `generator-settings`.

---

## 3.3 Dev boots 2–4

Fresh world, logs deleted, RCON stop and java confirmed exited between each.

| boot | flags | recipes | suites |
|---|---|---|---|
| 2 | `-PnoCulturalDelights` | 10,907 | **cooks 11/0/0** — the new suite's first run, exactly its written expectation |
| 3 | `-PnoFarmAndCharm` | 10,857 | **nofandc 21/0**, **feedback 204/0** |
| 4 | `-PnoCompatMods` | **1,291** | **nofd 5/0** |
| 5 | `runGameTestServer` | 11,079 | **All 7 required tests passed** — after two fixes, below |

Boot 2 came up with the mod set inverted exactly as intended — `cookscollection` present,
`culturaldelights` absent — so gate `_4` is now proven **open** here and **closed** on
boot 1 by kaleido's canary.

Boot 4's 1,291 recipes is the documented figure to the recipe, and `nofd 5/0` is the
proof that matters most for a data-only mod: the whole payload loads with **zero** compat
mods present, which is what `required = false` on every cross-mod entry buys.

`runGameTestServer` consistently loads **2** more recipes than `runServer` on the same
classpath (11,079 vs 11,077) on both of its runs. Only one dev-only recipe exists
(`pantrywork/recipe/test/universal_sandwich.json`) and `runServer` loads it too, so the
extra two are GameTest-framework overhead. Stable, not chased.

### 3.2a The GameTests failed three times, and each failure was a different stale claim

Worth recording because a GameTest **stops at its first failed assertion**, so one run
reveals one problem. All three were stale assertions, none a payload defect:

1. `pamhc2foodcore:doughitem missing from #pantrywork:gated/create/bridged/foods_dough` —
   D2 widened that gate `create` → `anvilcraft_or_create` when AnvilCraft's dough measured
   at exactly Create's 2/3.
2. The flour gate id, masked by (1): `…_or_kaleidoscope_cookery_or_pamhc2foodcore/c/flour`
   → `bountifulfares_or_farm_and_charm_or_pamhc2foodcore/c/flour`, the KC rekey.
3. `farm_and_charm:farmers_bread must NOT be in #c:foods/bread` — **the same finding as
   §3.1, in a second place.** Re-pointed at `bridgedTag("foods_bread")`, and a `bridgedTag`
   helper added beside `gatedTag` with the rule in its javadoc.

After (1) and (2) I stopped discovering these one run at a time and cross-checked **all
nine** `gatedTag(...)` ids against the generated overlays: all nine real, and the 7 gates no
GameTest asserts are the ones the S1–S12 scenario suites own. Then, for (3),
`tools/CheckNegatives.py` was written to find the whole class at once.

### 3.4 Static gates re-run from this state

Both generators reproduce the committed payload **byte-identically** — `git status
src/generated` reports 0 changed files after regenerating both legs — and both audits exit
0 with every one of the eight counters at zero:

| | modern | forge1201 |
|---|---|---|
| `GenerateBridges.ps1` | 109 files, 16 gated in 14 overlays, 44 GATE / 86 EXCLUDE / 4 rescued PASS | 68 files, 21 / 64 / 25 |
| `AuditRoles.ps1` | exit 0, eight counters zero | exit 0, eight counters zero |
| regeneration drift | **0 files** | **0 files** |

Phase 5 has changed **no payload file**: `git diff --name-only` over the whole phase
reports 0 files under `src/generated` and `src/main/resources`. Everything above is
harness, instruments, suites and docs. The bytes the suites exercised are the bytes D1–D4
produced.

---

## 4. OPEN FINDING — `c:flours/wheat` is bridged in neither direction

Not a regression and not a Phase 5 blocker, but the clearest *player-visible* interop hole
the release has turned up, and it wants its own pass.

Kaleidoscope Cookery 1.7.0 moved its flour from `c:flour` to **`c:flours/wheat`**, a
two-level leaf of exactly the shape Pantrywork already handles for Pam's
(`c:<family>/<leaf>`). The generator's flour category discovers definers through
`tags = flour, flours, flour/flour, foods/flour` — `flours/wheat` is not in that list, so:

| direction | effect |
|---|---|
| **KC's flour out** | `kaleidoscope_cookery:flour` is in **no** Pantrywork-bridged tag. It never reaches `c:flour` / `c:flours` / `c:foods/flour`, a family with **99 reader recipes** (94 + 3 + 2), 94 of them on `c:flour` itself. *(Corrected 2026-12-05: this said 106.)* It was in `c:flours` through 0.10.0. |
| **others' flour in** | `c:flours/wheat` has **5 reader recipes** — 3 in **Create 6.0.10** and 2 in KC — and it already holds **three** mods' flours: `create:wheat_flour`, `hearthandharvest:flour` and KC's own, each filed by its own author. The other **six** roster flours never arrive. *(Corrected 2026-12-05: this said 6 readers and "the only item in it is KC's own flour" — both wrong, and both shipped in the 0.11.0 changelog. See 4.1.)* |

Both halves are precisely what Pantrywork exists to fix, and the cost is already measured:
`kaleidoscope_cookery:flour` is costed at 1 wheat ("millstone: 1 wheat → 1").

**Proven in-game**, not inferred — probed on dev boot 2 rather than left as a static claim:

```
kaleidoscope_cookery:flour      #c:flours/wheat  PASS     #c:flour  FAIL
                                #c:flours        FAIL     #c:foods/flour  FAIL
croptopia:flour                 #c:flour         PASS     #c:flours/wheat FAIL
pamhc2foodcore:flouritem                                  #c:flours/wheat FAIL
refurbished_furniture:wheat_flour                         #c:flours/wheat FAIL
anvilcraft:flour                                          #c:flours/wheat FAIL
```

So in a world with Kaleidoscope Cookery and Create installed, KC's flour works in neither
mod's 94 flour recipes, and no other mod's flour works in the 5 recipes that read
`c:flours/wheat`. That is the exact failure Pantrywork is for.

**The safe half of the fix** is to add `flours/wheat` as a *discovery* source, which lets
KC's flour reach the 94-reader tag. It cannot tighten anything: floors come from
definers, and KC still defines no `c:flour`, so it states no floor there.

**The other half needs judgment, not a one-liner.** Emitting into `c:flours/wheat` means
asserting the emitted item *is wheat flour*, and the family is not uniformly wheat —
`hearthandharvest:corn_meal` sits in `c:flour` and is not. KC's own flour is also the
strictest floor on that tag at 1 wheat, so most candidates (Farm & Charm's ¼) would GATE
or EXCLUDE anyway.

Deliberately **not** done inside Phase 5: it is a payload change, so it needs its own
regeneration, its own GATE 2 diff on both legs, and a re-run of the suites above. Doing it
mid-matrix would have invalidated the boot it was found on.

### 4.1 Why the in-game probe did not catch the wrong half (2026-12-05)

"The only item in it is KC's own flour" was false when it was written, and it shipped in the
0.11.0 changelog. `c:flours/wheat` is defined by **three** mods in the very jar set this release
measured - `create:wheat_flour` (Create 6.0.10), `hearthandharvest:flour` (H&H 1.4.3) and
`kaleidoscope_cookery:flour` (KC 1.7.0) - each in a plain `data/c/tags/item/flours/wheat.json`
with `replace: false`, no overlay, nothing conditional.

**The probe above could not have caught it, because its subject list was derived from the claim
it was testing.** Every item probed against `#c:flours/wheat` was a flour Pantrywork proposed to
ADD - Croptopia's, Pam's, Refurbished Furniture's, AnvilCraft's - and all four correctly returned
FAIL. Not one item already believed to be in the tag was probed. One line,
`create:wheat_flour #c:flours/wheat`, would have returned PASS and killed the claim on the spot.
A probe that only asks about the items your hypothesis predicts will fail can only ever confirm
the hypothesis.

It should also have read as implausible on its face: the same table says **Create reads this tag
in 3 recipes**, and a mod that reads a flour tag nearly always files its own flour in it.

Two numbers in the same section were also wrong and are corrected above: the tag has **5**
readers, not 6 (Create 3, not 4), and the shared-flour family has **99**, not 106. The 5 was
already written correctly in the prose two paragraphs below the table, which disagreed with the
table and was not reconciled.

**What it changes for half two.** The floor set on `c:flours/wheat` is not KC alone: Create 2/3,
Hearth and Harvest 1/2, KC 1, so the binding floor is KC's 1 and an entrant needs cost >= 0.667.
The answer survives unchanged - `anvilcraft:flour` (2/3, exactly x1.50) and
`refurbished_furniture:wheat_flour` (3.35) are still the only two roster flours that are both
affordable and provably wheat - but it survives for different reasons than the ones recorded here,
and the "narrow category" design has to be re-derived against a union that already contains
Create's and H&H's flours.

---

## 5. What is still owed

The dev side is **done**: 5 boots (4 server + GameTests), 18 suites, every count at its
documented value, both static gates clean, zero payload drift. What remains is the release
side, which is the larger half of the matrix.

- ~~Re-cut `tagtest-gates.txt` + `s1..s12`~~ — **DONE, section 7.**
- **The release-harness matrix**: `tools/neo-server-1211` (21.1.241 — cannot take Cultural
  Delights *or*, now, Bountiful Fares), the two 26.x harnesses, the five Fabric harnesses,
  the no-Fabric-API boot, and the Forge 1.20.1 leg via `tools/forge-server-1201` +
  `tools/boot-forge1201.ps1` (needs JDK 21, not the machine default).
- Those harnesses' `mods/` folders still hold 0.10.0-era jars and `pantrywork-0.9.0`.

---

## 6. New instruments from this phase

- **`tools/CheckDevClasspath.py`** — §1.1. Proves `build.gradle`'s pinned jar paths exist,
  that no mod is pinned twice, and that `farmers_delight_version` resolves the same Farmer's
  Delight the jar set holds. Mutation-tested on all four faults.
- **`CheckJarSet.py`'s third check, `MUTUALLY EXCLUSIVE MODS`** — §1.2. Reports any
  `incompatible`/`discouraged` declaration whose target is present, honouring a
  version-scoped range.
- **`tools/CheckNegatives.py`** — written because the same cause (upstream adopting
  `c:foods/*`) falsified assertions in **two** places, and the GameTest's
  stop-at-first-failure behaviour made it a three-run hunt. One run finds the whole class,
  with no server: it scans the Java GameTests and every `tagtest*`/`crafttest*` suite for
  negative assertions on a shared-namespace tag, and reports any where the item's **own
  mod** now files it there — which no floor and no `never=` can undo.

  Mutation-tested against the real bug: restoring the pre-fix `tagtest-letsdo.txt` makes it
  name both `roasted_chicken`/`c:foods/cooked_meat` and `farmers_bread`/`c:foods/bread`,
  attribute each to `letsdo-farm_and_charm-neoforge-1.1.30.jar`, and exit 1.

  **Its own first run was wrong, and that is recorded in its docstring.** It reported 12
  confident contradictions on the forge1201 leg and all 12 were false positives: it read
  `#c:` out of modern-leg suites and looked them up in the `forge:` index. Fixed by making
  the namespace follow the dialect and skipping the modern-only Java tests on that leg.
  `CheckJarSet.py` already carries the same warning — a checker that is wrong twelve times
  out of twelve gets ignored, which is worse than not having one.

  Both legs now exit 0. The forge leg legitimately scans **zero**: 1.20.1 has no
  `execute if items` — that command arrived in 1.21 — so those suites assert through
  `tools/testpack-1201` predicates instead, and the tool prints that explanation rather
  than a bare zero that would look like a scanner failure.

---

## 7. The gate re-cut

### 7.1 Less of it was the renumbering than the banner assumed

The STALE banner led with the overlay renumbering, and that turned out to be the least of it.
Overlay numbers are re-assigned in sorted gate-key order on every generator run, so they move
whenever the gate set changes — but **the suites assert tag ids, never numbers**, and only
**two of the sixteen ids** actually changed:

| was | is now | why |
|---|---|---|
| `gated/create/bridged/foods_dough` | `gated/anvilcraft_or_create/bridged/foods_dough` | D2 widened the rescuer set |
| `gated/bountifulfares_or_farm_and_charm_or_kaleidoscope_cookery_or_pamhc2foodcore/c/flour` | `gated/bountifulfares_or_farm_and_charm_or_pamhc2foodcore/c/flour` | KC 1.7.0 stopped defining `c:flour` |

Those two ids appear in **six places across four files** — and two of those files,
`tagtest-neo26-gates.txt` and `tagtest-fabric-gates.txt`, are not part of the gate matrix at
all. A re-cut scoped to `s1..s12` would have missed them. Twenty-one comment lines carried
stale gate *numbers*, which mislead a reader but break nothing.

### 7.2 S7 could not be re-pinned, only replaced

The old S7 existed to prove the flour gate open **with Kaleidoscope Cookery as the only
rescuer**. KC is not a rescuer there at all any more, so re-pinning its jar version would have
produced a boot whose result contradicted its own header.

Of that gate's three remaining rescuers, Bountiful Fares cannot boot this harness (NexusLib
1.2.2 needs neoforge >= 21.1.243) and Farm & Charm would drag in architectury + foundation and
open gates `_2` and `_9` as well. **The new S7 is Create + AnvilCraft + Pam's Food Core.**

It also closes a standing gap. Gate `_1` needs Create-or-AnvilCraft **and** Pam's on one boot,
which no scenario had, so CLAUDE.md recorded its open half as dev-boot-only. It is now proven
at item level on the shipped jar, so **all fourteen overlays have an open and a closed
item-level proof on the release jar**, up from thirteen.

**S5 gains AnvilCraft for no extra boot.** Gate `_3` gates two items into `c:flour` and Create
alone covered one of them; adding the mod that owns the other completes the closed half, and
brings D2's chocolate and cream bridges their only release-jar coverage.

### 7.3 Three defects found while doing it, none of which would have failed anything

**1. Four closed-gate probes had rotted.** A probe names a tag id and expects
`Unknown item tag`. When the payload stops generating that id **the answer does not change**,
so the probe keeps passing while testing nothing. CountSuite cannot tell the difference: "the
overlay is closed" and "that id is not in this pack" are the same answer. Two in
`tagtest-neo26-gates.txt` and two in `tagtest-fabric-gates.txt`.

`tagtest-kaleido.txt` has five probes of the same shape that are **deliberate** — they watch
retired keys so that a gate set silently moving back onto an old one fails loudly. That intent
was invisible, so it is now explicit: a probe on an id the payload does not generate must carry
a `# retired-id: <why>` comment. The marker cannot go on the `# expect:` line, because
CountSuite matches that text against the server's answer with `StartsWith`.

**2. D3 broke four assertions in three release suites, and D3 is still right.** It deleted
three generated files — `c:butter`, `c:rawchicken`, `c:rawpork` — each holding a single
entry the owning mod already lists. Measured before touching anything: **every recipe reader of
all three tags is a Pam's module**, which defines the tag itself (`c:rawpork` 9 + 46 recipes,
`c:butter` 6 + 50, `c:rawchicken` 6 + 31; `c:butter` has five upstream definers, the others
only Pam's). So where Pam's is absent there is no reader, and **no configuration loses reach**.

But those tags stopped *existing* on a boot without Pam's, and an unannotated negative on an
undefined tag answers `Unknown item tag`, which CountSuite scores **FAILED**. The gate header
has warned about exactly this since 0.8.0. Three suites were affected, all release-side:

| suite | harness | line |
|---|---|---|
| `tagtest-gates-s11.txt` | S11 (no Pam's) | `farm_and_charm:chicken_parts` unless `#c:rawchicken` |
| `tagtest-fabric-fd.txt` | fabric-server-12111 | two lines on `#c:rawpork` |
| `tagtest-neo26-feedback.txt` | neo-server-262 | `croptopia:butter` unless `#c:butter` |

`tagtest-fabric-fd.txt` stated the broken mechanism in its own comment — *"the tag exists here
only through Pantrywork's own file, which still lists the chop"* — and that sentence was false
the moment D3 landed. Each line was removed with the reasoning attached and a pointer to where
the claim is still tested (the dev boot, where Pam's is loaded). Counts: s11 17 → 16,
fabric-fd 9 → 7, neo26-feedback 37 → 36.

**3. The two biggest payload facts of this release had no release-jar coverage.** The H&H
cheese headline and the hops fix are what §3.1-era work produced, and the hops bridge **was
live and wrong on the published 1.20.1 build**. Only a jar that defines `c:foods/leafy_green`
can exercise it and H&H 1.4.3 is the first, so S6 is the only boot that can. Added there with
the newly-costed raisin cookie: nine assertions, 30 → 39.

### 7.4 The jar list is now data

`tools/gate-scenarios.json` holds every scenario's jar set and mod-id set, and the suite
headers point at it instead of repeating it. That is the actual cause of the rot: the list
lived in a comment, so nothing read it, so nothing noticed thirteen versions moving.

`tools/CheckGateScenarios.py` reads it, in four modes:

| mode | what it proves |
|---|---|
| *(default)* | every jar exists, dependency closure, neoforge floors against the harness build, mutual exclusion, no mod pinned twice |
| `--predict` | resolves payload + applicable overlays + that scenario's jars and evaluates **every** assertion, reporting all disagreements in one run |
| `--probes` | every closed-gate probe id against the real overlay tags, `# retired-id:` excepted |
| `--harnesses` | every asserted tag is **defined** somewhere, across all eight non-gate release harnesses |
| `--stage S<N> --version V --apply` | performs the `mods/` swap and prints the staged SHA-1 |

The overlay-to-rescuer map is **read from the generated `pack.mcmeta`**, not hardcoded, so the
next renumbering needs no edit here. Fabric harnesses are judged against the `fabric:overlays`
conditions, which also name each loader's `modAliases` — so the `croptopia-refabricated` alias
is now verified statically rather than only by booting 1.21.10.

**Mutation-proven on five seeded faults**, each one that has happened or is one boot away: a
stale jar version (a reconstruction of the real bug), a mod whose library floor exceeds the
harness (Bountiful Fares via NexusLib), the pair FML refuses (Cultural Delights + Cook's), the
brand-new `foundation` hard dep dropped, and one mod pinned twice. All five caught.

Two false positives had to be cleared first, both already documented in `CheckJarSet.py`'s
header and both re-encountered here: a bare unbracketed `versionRange` is a *soft* Maven
requirement, and TerraBlender states its real version only in `META-INF/MANIFEST.MF` while its
toml reads the literal `${file.jarVersion}`.

### 7.5 Result

All twelve scenarios validate, and **every suite's prediction equals its header**:

| | gates.txt | own file |
|---|---|---|
| S1–S4 | 19/0/7 each | s1 7/0/4, s2 15/0/4, s3 18/0/1, s4 9/0/1 |
| S5–S8 | — | s5 **16/0/6**, s6 **39/0/5**, s7 **21/0/4**, s8 19/0/3 |
| S9–S12 | — | s9 20/0/3, s10 7/0/3, s11 **16/0/3**, s12 27/0/3 |

`--probes` and `--harnesses` both clean. `CheckNegatives.py` scans 362 negative assertions
across both legs with 0 contradicted. **Payload untouched** — `git status` over `src/` is
empty, so the re-cut changed tests only.

**Nothing has been booted.** A prediction that agrees with a header is permission to boot, not
a result: this resolver reads tag JSON and cannot see mod load order, data-pack load errors,
recipes, crafts, or a mod that refuses to start.

---

## 8. The release matrix

Every count below was **predicted statically before the boot that produced it**, with
`tools/CheckGateScenarios.py --predict` on the modern legs and by re-deriving the generated
suites on the Forge leg. Fresh world and cleared logs before each boot, stopped via RCON, java
confirmed exited and 25575 free between boots, every suite classified with `CountSuite.ps1`.

Jars: `dist/0.11.0`, verified by `tools/CheckReleaseJars.py` before any of them was staged -
149 payload files on the four 1.21/26.x legs, byte-identical to each other and to `src`; 108 on
the Forge leg, byte-identical to its own generated tree.

| leg | SHA-1 | roster |
|---|---|---|
| `pantrywork-0.11.0.jar` | `C72D7EAD…` | 25 |
| `-fabric` | `4D3099A2…` | - |
| `-fabric-mc26` | `715B172E…` | - |
| `-neoforge-mc26` | `2457E25E…` | 12 |
| `-forge-mc1201` | `6EDAE1DC…` | 22 |

### 8.1 NeoForge 1.21.1, 13 boots

| boot | suites |
|---|---|
| solo | `tagtest-neo26` 5/0, `tagtest-nofd` 4/1 - the cake line, by design on a release jar |
| S1-S4 | `tagtest-gates` **19/0+7** on each, plus s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1 |
| S5-S8 | s5 **16/0+6**, s6 **39/0+5**, s7 **21/0+4**, s8 19/0+3 |
| S9-S12 | s9 20/0+3, s10 7/0+3, s11 **16/0+3**, s12 27/0+3 |

The bolded four are the re-cut ones and every one came out as re-cut. S5 and S7 are the two
scenarios rebuilt around AnvilCraft; S7's first ever boot proved gate `_1` open at item level,
which no release-jar boot could do before.

### 8.2 Fabric, 6 boots

`fabric-server`, `-12110`, `-2612`, `-262`: `tagtest-fabric` 7/0 + `tagtest-fabric-gates`
**22/0+10** each. `-12111`: `tagtest-fabric-fd` **7/0** (9 before the two `c:rawpork` lines came
out). The two renamed probes answered correctly here, which is what they had stopped doing.

The **no-Fabric-API** boot refused as required: `Mod resolution failed`, `Incompatible mods
found`, `fabric-api` named, **no world directory created**, and the harness restored to 5 jars
afterwards.

### 8.3 NeoForge 26.x, 4 boots

`neo-server-2612`: `neo26-compat` 7/0, `neo26-gates` 7/0+12, solo `neo26` 5/0.
`neo-server-262`: `compat262` 5/0, `neo26-feedback` **36/0** (37 before the `c:butter` line came
out), `neo26-gates` 7/0+12, solo `neo26` 5/0. Both solo boots moved the other mods aside and
restored them.

### 8.4 Forge 1.20.1, and the suites had to be re-derived first

The two Forge suites are **generated artefacts** and were last derived against the 0.10.0
payload - three payload commits earlier (the refresh, D1, D2). `tools/testpack-1201/data` was
deleted and both halves re-derived; the compat half needs a live server for its runtime existence
pass, which rejected **15 of 190** candidate items as belonging to mods not in the boot.

| scenario | result |
|---|---|
| solo | **50/0**, and a log scan clean on all four upstream categories |
| compat | **348/0** over 84 tags, up from 338 assertions at 0.10.0 |
| control | the identical error set with Pantrywork removed |

**Two things the re-derivation found, both stale hand-maintained lists, neither a payload bug:**

**1. `boot-forge1201.ps1` carried an 18-name hardcoded roster, and it had drifted exactly as the
gate headers had.** It still named Kaleidoscope Cookery 1.6.0 after the refresh moved that jar to
1.7.0 - so the compat boot died on a missing file - and it had never gained AnvilCraft or Create,
both of which joined this leg during 0.11.0. A hardcoded list of filenames is a second copy of
the jar set, and the second copy is the one nobody updates. The roster is now **derived**: every
jar in `tools/work/jars-1201` minus the four excluded in `gate-scenarios.json`, each with the
reason it cannot boot. **20 jars**, and those four exclusions are exactly the 7 unsatisfied
dependencies `CheckJarSet.py` reports as this leg's known baseline.

**2. `KNOWN_ABSENT` was one entry short, and the first compat boot came back 347/1 naming it.**
That list declares the gate-dropped entries this line deliberately does not deliver - 1.21 ships
the condition as a pack overlay and **pack format 15 has no overlays at all**, so a GATEd entry
is dropped rather than conditional. It held four doughs; `anvilcraft:dough` is the fifth, in the
same gate (`pantrywork_gate_9`), added by D2 after the list was written. The payload is right -
`forge:doughs` holds `farm_and_charm:dough` and `refurbished_furniture:dough`, and the other two
of the three probed doughs passed - so the fix is a declaration, not a regeneration. The
assertion flipped from positive to negative (337/11 from 338/10), which is the whole point of
that list: the gap is now **tested** rather than implied.

### 8.5 The Forge upstream baseline moved 31 -> 32, and the new one is AnvilCraft's

`-Scenario control` exists to settle this and did: the same 20 jars without Pantrywork produce a
**byte-identical error set**, 32 for 32, nothing unique to either side, and 0 ERROR/FATAL lines
naming us on any of the three scenarios.

The 32nd is `anvilcraft:lase_can_pass_though` - AnvilCraft's own tag, misspelled twice in its own
id, listing references that do not resolve. It is a laser/block tag, not a food tag, no Pantrywork
tag references it, and nothing of ours cascades from it. Treat it as baseline on any Forge 1.20.1
boot carrying AnvilCraft, alongside the documented 16 `pamhc2foodextended` berry/citrus lines, the
6 Pam's recipe parse errors and the 4+5 Cultural Delights empty-file and loot-table errors.

### 8.6 Result

**~27 boots, every suite at the count predicted before it ran.** Log scans clean across the
modern legs - zero hits on `pack.mcmeta`, `overlay`, `pantrywork_gate`, `pantrywork:gated`,
"Failed to load", "Missing data pack" or "Tried to load invalid" - with the only
`Couldn't load tag` lines being the documented Kaleidoscope-without-Quark pair on S9 and S10, and
the Forge leg's 32 proven upstream by its control boot.

