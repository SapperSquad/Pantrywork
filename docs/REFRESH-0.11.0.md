# 0.11.0 Phase 1 — the measurement base, refreshed and diffed

Done 2026-12-02. This is the **GATE 1 record** that `docs/PLAN-0.11.0.md` requires: every refreshed
jar diffed against the one it replaces, per mod, with the expectation written down *before*
regenerating. Going straight to a regeneration produces one large unattributable diff; this file is
what makes GATE 2 checkable, because each line of `git diff src/generated` should trace to a row
below.

Tools built for this pass, both durable:

- `tools/TagDiff.py` — diffs the item-tag graph of two builds of one mod. **Always pass
  `--dialect item` (1.21.x) or `--dialect items` (1.20.1)**; see the Vinery row for why.
- `tools/CheckJarSet.py` — validates a jar directory: duplicate mod ids, and unsatisfied required
  dependencies. **`tools/work/jars` passes with 0 problems. `tools/work/jars-1201` reports 7 and
  exits 1** — every one of them a library that has never been present on that leg, i.e. the known
  §5.3 gap, not a regression from this refresh. Do not treat the Forge set's non-zero exit as a
  failure until those seven are fetched; the seven are enumerated in §5.3 of the plan.

---

## Corrections to the plan, found by measuring

The plan's Phase 1 tables were built from an audit that could not resolve six Modrinth slugs. Five
things were wrong:

1. **Twelve mods were stale on 1.21.1, not eleven. Farm & Charm was seven versions behind**
   (1.1.23 → 1.1.30) and the plan had it in the "could not be checked" bucket. It turned out to be
   **the largest single change in the release** — 53 shared-namespace movements, more than Hearth
   and Harvest and Cultural Delights combined. It is also a `c:flour` definer and has its own test
   flag (`-PnoFarmAndCharm`), so it was the worst possible mod to be unaware of.
2. **Three were stale on the Forge leg, not two.** Oh The Biomes We've Gone shipped 1.8.3 on
   2026-11-28.
3. **Only two roster mods are genuinely absent from Modrinth** — Croptopia and Refurbished Furniture,
   confirmed by twelve direct slug probes plus search, and both already current. Farm & Charm is on
   Modrinth as `lets-do-farm-charm`; the audit's search missed it on relevance ranking, not absence.
   Vinery, Meadow and OTBWG were simply the wrong slugs (`lets-do-vinery`, `lets-do-meadow`,
   `oh-the-biomes-weve-gone`).
4. **Four library floors moved**, which the plan did not anticipate at all — see below.
5. **§5.3 is wrong about Create.** Of the five mods listed as never boot-exercised on 1.20.1 *for
   want of a library*, Create bundles flywheel, Ponder, Registrate and mixinextras via jarjar and
   needs nothing external (`jei` is optional). It has not been booted, but not for the stated
   reason — and **that reason is in the store copy**, so it is a Phase 6 audit item. Of the real
   four, three are a single jar each (Hybrid Delights `hapi`, Refurbished Furniture `framework`,
   Fish of Thieves `yet_another_config_lib_v3`), not the two the plan estimated.

Also worth recording: two version-comparison traps were avoided by reading full version lists rather
than taking the newest-by-date. **End's Delight on 1.20.1 looks stale and is not** — our 2.6.1 is a
beta and the only build tagged `release` is 2.4 from 2024, so a release-filtered "latest" lies.
**Vinery on 1.21.1 was the reverse**: our 1.5.3 was a beta and 1.5.5/1.5.6 are the first releases.
All four Pam's modules are current, so the audit's earlier "1.0.9 → 1.0.0 downgrade" scare is dead.

---

## Libraries: four floors moved, none of them touches the payload

Libraries carry no food tags, so **none of this changes what Phase 2 generates**. It changes whether
Phase 5 can boot. A missing library surfaces much later as an error that points at the library
rather than at the refresh that raised the floor, which is why `CheckJarSet.py` now exists.

| mod | what it did | action |
|---|---|---|
| OTBWG 2.6.4 | raised `ohthetreesyoullgrow` to `[5.3.5,)`; we shipped 5.3.4 | → 5.3.6 |
| Bountiful Fares 3.0.13 | raised `nexuslib` to `[1.2.0,)`; we shipped 1.1.5 | → 1.2.2 |
| Fish of Thieves 21.1.3.1 | **swapped** `cloth_config` for `yet_another_config_lib_v3 [3.8,)` | added YACL 3.8.2 |
| Meadow 1.4.11 | **added** a required dep on mod id `foundation` | added [Let's Do] Foundation 1.1.0 |

Two notes. `cloth-config` is now required by nothing and is no longer load-bearing, though it is
kept (it ships no tags and costs nothing). And `foundation` was resolved **by mod id read out of the
jar**, not by title: two Modrinth projects answer to the name, and the one that is not Let's Do has
no 1.21.1 NeoForge build at all.

Cultural Delights 0.19.8 went the other way and **dropped its hard dependencies on Farmer's Delight
and Cook's Collection** — it is now standalone, where 0.18.1 required both. Its NeoForge floor is
unchanged at `21.1.247`, so `neo_version` needs no bump. This also means CD can, for the first time,
be booted without FD present, which is a new scenario the test matrix could exercise.

---

## GATE 1 verdicts — the expectation for each mod

`shared` counts movement in bridgeable namespaces (`c:`, `forge:`, `minecraft:`). Full per-mod
reports are reproducible with `tools/TagDiff.py` against `tools/work/jars-prev-0.10.0/`.

### Expect zero lines in `git diff src/generated` from these six

| mod | shared | why nothing should move |
|---|---|---|
| Farmer's Delight 1.3.2 → 1.3.4 | 0 | confirms the audit's pre-diff: zero tag changes |
| Bountiful Fares 3.0.12 → 3.0.13 | 0 | library floor only |
| Hybrid Delights 1.3.1 → 1.3.4 | 0 | optional-dep ranges normalized only |
| Meadow 1.4.8 → 1.4.11 | 0 | the new `foundation` dep only |
| Fish of Thieves 21.1.2.1 → 21.1.3.1 | 0 | the cloth-config → YACL swap only |
| OTBWG 2.6.2 → 2.6.4 (and 1.8.2 → 1.8.3) | 1 | its one new tag is `minecraft:smelts_to_glass` on sand blocks; we write no `minecraft:` tags |

If any of these six produces a line, something is wrong with the regeneration, not with the mod.

### Expect movement from these six

**Kaleidoscope Cookery 1.6.0 → 1.7.0 — 2 shared, on BOTH legs in step.**
`c:flour` loses `kaleidoscope_cookery:flour`; `c:flours/wheat` appears. The Forge leg mirrors it
exactly (`forge:flour` → `forge:flour/wheat`), which is the good outcome the plan hoped for — the two
platforms stay aligned. Flour floors must be re-derived and check 8 re-run (plan §3.3).

**Vinery 1.5.3 → 1.5.6 — 6 shared, and it would have been invisible.**
The unioned diff reads `+0 -0 ~0`. Dialect-scoped it reads `+9`. 1.5.3 kept nine tags under the
**plural** `tags/items/` path, which on 1.21.1 is silently dead — dead in-game *and* invisible to the
generator, which reads one dialect per platform (`GenerateBridges.ps1:92`). 1.5.6 moved all nine to
singular, so they come alive at once: `c:berries` (cherry, optional), `c:grapes` (8 grapes),
`c:milk` (`minecraft:milk_bucket`), `c:seeds` (8 grape seeds), `c:stripped_logs`, `c:stripped_wood`.
Expect new grape and berry bridges, a `c:milk` definer change (below), and the seed rule to drop the
eight grape seeds — read the generator's "dropped seeds:" line and confirm it does.

**Aquaculture 2.7.21 → 2.7.22 — 7 shared, 2 that matter.**
`c:foods` changed and `c:foods/soup` gains `aquaculture:turtle_soup`. The other five are tools,
chests and beacon payment items — no food bridge. Aquaculture also had one plural-dialect tag in
2.7.21 that is now singular.

**Hearth and Harvest 1.3.4 → 1.4.3 — 19 shared. The headline, confirmed.**
`c:foods/cheese` now exists and holds `hearthandharvest:cheese_slice` and `:goat_cheese_slice` —
exactly as predicted, under the new item name. Plan §3.1's promotion of the two cheese costs from
`platformFloors/forge1201/items` to the global block is the right move; verify the 1/4-milk_bucket
reasoning against the 1.21 recipe before promoting.
**It also carries a lost bridge: `c:nuts` no longer holds `hearthandharvest:peanut`.** H&H removed
it. That is upstream's call, not ours, but it must be said out loud in the changelog, and anything
that was reaching Croptopia's or Pam's nuts through it stops.
New: `c:crops/hops`, `c:foods/leafy_green` (hops — upstream's categorisation, not ours),
`c:storage_blocks/hops`, `c:storage_blocks/feather`. Changed: `c:foods`, `c:foods/cookie`,
`c:foods/pie`, `c:drinks/alcohol`, `c:buckets`, `c:crops`.

**Cultural Delights 0.18.1 → 0.19.8 — 28 shared, 4 that are release content.**
`c:cooking_oil` changed — **this is the wok family that gates all 225 of Kaleidoscope's wok
recipes**, and it is the highest-value tag in the payload. `c:dusts/salt` changed (a fifth salt
contributor). `c:fruits/lemon` and `c:foods/fruit` changed — Croptopia and Pam's both have a lemon,
so this is an immediate three-way bridge and the cheapest new content in the release. New:
`c:foods/ice_cream` (relevant to D1) and `c:foods/bread` with `culturaldelights:rustic_loaf_slice`,
which the plan did not list. The remaining ~21 are beanstalk wood and block tags — no food bridge.

**Farm & Charm 1.1.23 → 1.1.30 — 53 shared. The largest change in the release, and unplanned.**
This is a **wholesale migration from the legacy `c:` vocabulary to the modern `c:foods/*`
convention**, which is precisely the churn Pantrywork exists to absorb.
- Gains: `c:foods` with **40 items**, plus `c:foods/berry`, `/bread`, `/cooked_fish`, `/cooked_meat`,
  `/edible_when_placed`, `/food_poisoning`, `/raw_meat`, `/soup`, `/vegetable`; `c:crops/barley`,
  `/lettuce`, `/oat`, `/strawberry`; `c:seeds/lettuce`, `/tomato`; `c:fertilizers`; eleven
  `c:storage_blocks/*`; and some tool tags.
- **Loses three `c:` tags outright: `c:bones`, `c:milk`, `c:water_bottles`** — each of which was F&C
  declaring a *vanilla* item into a shared tag.
- `c:flour` and `c:dough` both switch from referencing `#c:flours` / `#c:doughs` to listing F&C's own
  item directly. **Both the referrer shape and the definer set change**, so this compounds §3.3.
- **`c:grain` gains `minecraft:wheat`.** A vanilla item is the cheapest possible anchor in a judged
  tag, so this can only *tighten* that floor — the safe direction, but it moves arithmetic.
- `c:grains/wheats` loses barley, corn and oat; `c:cooked_beef` / `_chicken` / `_mutton` / `_pork`
  each lose two prepared dishes; `c:vegetables` loses strawberry; `c:raw_pork` loses bacon. These
  read as upstream fixing genuine miscategorisations (a beef patty with vegetables is not
  "cooked beef", a strawberry is not a vegetable) — **but they are lost bridges and get named as
  such**, not quietly dropped.

---

## Three interactions only visible across mods

Per-mod diffs cannot see these, and each one moves a floor rather than a membership:

1. **`c:milk` swaps definers inside one release.** Farm & Charm stops declaring
   `minecraft:milk_bucket` into `c:milk`; Vinery brings exactly that declaration *alive* in the same
   refresh. Net membership may be unchanged while **the definer set changes — and definers set cost
   floors**. This is the tag with a hand-written gate
   (`gated/pamhc2foodcore/c/milk.json`) and a dedicated suite (`tagtest-milkshim.txt`), so it is the
   one to check first in Phase 2.
2. **`c:flour` is hit twice at once.** Kaleidoscope leaves the tag entirely *and* Farm & Charm
   rewrites how it defines it. Plan §3.3 assumed only the first. Re-derive the whole floor set from
   both, then re-run check 8 — a definer moving between `c:flour` and `c:flours/wheat` is exactly the
   "upstream changing its mind" the guard was built for, and it measured 0 edges when added.
3. **`c:foods` moves in three mods simultaneously** — 40 new Farm & Charm items, plus changes in
   Hearth and Harvest and Aquaculture. Any surprise in the canonical food tag has three possible
   authors; attribute before judging.

---

## What Phase 2 should expect

Baseline to move from: **42 GATE / 91 EXCLUDE / 12 rescued PASS** (modern) and
**19 GATE / 63 EXCLUDE / 21 rescued PASS** (forge1201).

The Forge leg should move only on flour — Kaleidoscope is its only payload-affecting refresh. The
modern leg should move substantially, and the single largest contributor should be Farm & Charm. If
it is not, stop and find out why before going further.
