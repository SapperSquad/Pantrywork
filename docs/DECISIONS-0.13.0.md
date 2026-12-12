# 0.13.0 — the roster round

SapperSquad, 2026-12-11: *"just start working on .13. lets add another round to the mod
before we do a big update."* 0.13.0 is roster growth and nothing else; `docs/PLAN-1.0.md`
holds the big update, and the reason this release comes first is in its appendix — roster
additions create gates, and gates have to settle **before** the 1.0 contract freeze.

## Where the ask came from

One CurseForge comment, **GudwigVonBalda, 2026-12-10**, asking for five mods: Twilight
Forest, Stardew Delight, Hearty Delight, Delightful, My Nether's Delight.

## How these were measured

`tools/ScanCandidate.py` (**new this release**), run over eight jars fetched into
`tools/work/jars-eval-0130/` — outside every scan path, same as `jars-eval`. It reports the
three columns `docs/TAXONOMY.md`'s roster table actually has: **outbound** (does the jar file
its food into the canonical `foods/*` axis or only a private dialect), **inbound** (do its own
recipes read tags Pantrywork writes, or hard-coded item ids no data pack can reach), and
**hazards**. It makes no judgment and writes nothing into the payload — costs and floors are
still derived by hand from the recipes, because a floor is a judgment about fairness.

It exists because the AnvilCraft, Pam's and Concoction! measurements were each re-derived from
scratch into prose that nothing could re-check, and one AnvilCraft claim is now true of the old
jar and false of the new one.

### Provenance

| jar | source | SHA-1 |
|---|---|---|
| `MyNethersDelight-1.21.1-1.10.4.1.jar` | Modrinth `O53VhQoZ` / `SGFJBL5q` | `9c54439d…ff35` **verified against Modrinth's declared hash** |
| `mynethersdelight-3.2.0-fabric+1.21.1.jar` | Modrinth `uIOfYdnw` / `tuozm7xl` | `400a3d6f…45fe` verified |
| `MyNethersDelight-1.20.1-1.10.4-backport.1.jar` | Modrinth `O53VhQoZ` / `pOBasFQT` | `66131338…9de6` verified |
| `Delightful-1.20.1-3.8.1.jar` | Modrinth `JtSnhtNJ` / `HbEQIqIu` | `4fff8803…647a` verified |
| `stardew_delight-1.0.2-neoforge-1.21.1.jar` | Modrinth `39K6xgYF` / `pljzKRqE` | `3428d19c…02d2` verified |
| `twilightforest-1.21.1-4.8.3345-universal.jar` | CurseForge `227639` / file `7797302` | `9cfd4154…b580` computed |
| `heartydelight-neoforge-1.21.1-0.3.2.jar` | CurseForge `1847765` / file `10094345` | `d4dfd28e…e192` computed |
| `heartydelight-forge-1.20.1-0.3.2.jar` | CurseForge `1847765` / file `10094344` | `2773164b…f5af` computed |

**`edge.forgecdn.net` returns 403 for both CurseForge projects above; `mediafilez.forgecdn.net`
serves them.** Same path shape (`files/<id div 1000>/<id mod 1000>/<name>`). Worth knowing before
assuming a CurseForge fetch is blocked — `edge` is the host the 0.12.0 verification notes name,
and it is not universal.

## The measurement

Modern leg (payload writes **134** item tags), Forge 1.20.1 leg (**109**):

| candidate | leg | items | tag files | canonical `foods/*` | dialect | own recipes: tag slots vs exact ids | reads landing in OUR tags |
|---|---|---|---|---|---|---|---|
| **Hearty Delight** 0.3.2 | modern | 63 | 7 (1 conv) | `c:foods/soup` only | **0** | 133 vs 133 | **80, in 13 tags** |
| **Delightful** 3.8.1 | forge1201 | 179 | 261 (**171** conv) | 3 meat leaves | **168** | 1584 vs 2887 | **133, in 9 tags** |
| **My Nether's Delight** 1.10.4.1 | modern | 114 | 64 (27 conv) | **22 leaves** | 5 | 95 vs 320 | 36, in 13 tags |
| My Nether's Delight (backport) | forge1201 | 116 | 72 (25 conv) | **NONE** | 25 | 110 vs 433 | 10, in 2 tags |
| Hearty Delight 0.3.2 | forge1201 | 63 | 5 (**0** conv) | NONE | 0 | 133 vs 219 | 16, in 3 tags |
| **Twilight Forest** 4.8.3345 | modern | 983 | 143 (41 conv) | 6 leaves | 35 | 223 vs 664 | **0, in 0 tags** |
| Toasty's Stardew Delight 1.0.2 | modern | 30 | 4 (2 conv) | **NONE** | 2 | 22 vs 72 | 13, in 4 tags |

## Verdicts

### 1. Hearty Delight — **ADD.** The best fit of the five, and it is not the biggest.

**80 tag reads landing in 13 tags we write** — `c:crops/onion` 25, `c:drinks/milk` 18, `c:eggs`
9, `c:foods/dough` 6, `c:foods/raw_beef` 5 — on a **133 tag / 133 exact-id** split, the healthiest
ratio in the set. Every one of those onion slots is a recipe that starts accepting Croptopia's or
Cultural Delights' onion the moment Pantrywork is installed. That is immediate, visible player
value, which is the thing this mod is for.

There is outbound work too, and it is the easy kind: **63 items in 7 tag files, only one of them
conventional.** Its 60 dishes and 3 feasts are essentially untagged, so the soups, roasts and bakes
can join the canonical leaves rather than sitting in a private namespace.

Costs **one jar** — `farmersdelight` is its only required dependency. Ships on **every leg we
publish**: Fabric 1.20.1 / 1.21.1 / 26.1–26.3, NeoForge 1.21.1, Forge 1.20.1.

*The honest caveat:* **267 downloads**, published 2026-12-06. Tiny audience today. It earns its slot
on fit and on cost, not on reach.

### 2. Delightful — **ADD, and it is the Forge leg's biggest win to date.**

**171 `forge:` tag files and 168 dialect tags** — by a wide margin the most prolific `forge:`
tagger this project has scanned. Inbound is substantial too: **133 reads in 9 of our tags**
(`forge:eggs` 42, `forge:cheese` 30, `forge:dough` 23, `forge:salt` 17), and it even reads
`rusticdelight:cooking_oil`, one of the three tags we author by hand.

**It half-closes the chocolate gap.** `docs/TAXONOMY.md`'s "Known gap: chocolate and cream are
unbridged on every platform" lists four mods shipping chocolate under four tags with zero
references between them. Delightful defines **`forge:chocolate`** — and `forge:cheese` with
`mild`/`spicy`/`sweet` leaves under it. That is a dialect worth joining on its own merits.

3.82M downloads, and it declares ~90 optional dependencies covering most of our existing roster,
so it is already built to be the 1.20.1 delight ecosystem's hub.

**Forge leg only — no 1.21.1 build exists.** Which is exactly why keeping that leg was the right
call three days ago.

### 3. My Nether's Delight — **ADD**, but for the opposite reason to the one expected.

5.57M + 1.76M downloads and it covers every leg, so reach was the assumed argument. The jar says
otherwise, and says something more interesting:

- **On 1.21.1 it is already an excellent citizen** — **22 canonical `c:foods/*` leaves**, five
  dialect tags of which three are not even food (`storage_blocks`, `stripped_logs`). There is
  almost nothing to bridge outbound. Inbound is modest: 36 reads in 13 tags, on a 95-vs-320 split
  (77% of its ingredient slots are exact ids no data pack can ever reach).
- **On 1.20.1 the same mod is dialect-only** — 25 `forge:` tags and **zero** canonical leaves.
  Real outbound bridging, on the leg where it is needed.

**That makes MND the fourth mod that disagrees with itself across the legs, and the sharpest case
yet:** a good citizen on modern and a private dialect on Forge. The standing rule applies in full
— *a fact measured from one leg's jar is a fact about that jar, not about the mod* — and the
roster table must name the jar, not the mod.

Two further findings worth keeping:

- **Its nether meats are identity leaves nobody else on the roster has**: `c:foods/raw_hoglin` /
  `cooked_hoglin`, `raw_ghast`, `raw_strider`, `magma_cube`, `giant_tentacles`. Those want routing
  into the `raw_meat` / `cooked_meat` families and into the hand-authored `origins:meat` diet
  predicate — a carnivore Origin should be able to eat a hoglin.
- **The Fabric build keeps the mod id `mynethersdelight`**, so it needs **no `modAliases` entry**,
  unlike `croptopia-refabricated`. Its Fabric jar ships 55 singular *and* 13 plural tag paths, and
  defines six fewer canonical leaves than the NeoForge jar — a third within-mod disagreement.

Requires only `farmersdelight`; the other three deps (`minersdelight`, `brewinandchewin`,
`farmersrespite`) are declared `type="optional"`.

### 4. Twilight Forest — **it does not need us and we gain nothing from it.** Narrow bridge, or decline.

215,043,190 CurseForge downloads is the only argument for it, and it is a real one. Everything else
points the other way:

- It **already files its food canonically**: `c:foods/berry`, `cooked_meat`, `jerky`, `raw_meat`,
  `soup`, `edible_when_placed`.
- **Zero of its 223 tag reads land in any tag Pantrywork writes.** Its conventional tags are
  materials, not food — `c:ingots/fiery`, `ingots/ironwood`, `ingots/steeleaf`,
  `ingots/knightmetal`, `gems/carminite`. It is an adventure mod with a food corner, the same shape
  as AnvilCraft's tech corner, and its corner is already tagged correctly.
- It costs **27 MB and 983 item models** on the dev classpath.

The only work with any value is the **reverse** direction: routing its meats into the dialect tags
(Pam's `c:rawbeef` and friends) so Pam's and Croptopia recipes accept hydra chop and meef, plus its
`c:foods/jerky` leaf, which is a genuinely new identity on the roster. That is the reverse-bridge
shape we already ship.

**This one is SapperSquad's call**, because it is a judgment about scope and not about data: a
narrow reverse-bridge for reach, or a polite decline on the grounds that the mod is already doing
the right thing. Recommendation: **narrow reverse-bridge**, because 215M downloads reaches more
players than the rest of the roster combined and the work is bounded.

### 5. Toasty's Stardew Delight — **DECLINE, on the record.**

**68 downloads.** 30 item models, 4 tag files, and **nothing in the canonical axis at all** — its
only two conventional tags are `c:foods` (the catch-all, which tells a bridge nothing) and
`c:eggs/void`. Inbound is 13 reads in 4 tags.

Declining is the right answer, and the measurement is what makes it a polite answer rather than a
brush-off: there is nothing here for a bridge to join yet. If it grows a real dialect it can be
reconsidered — the scan takes one command now.

**A side finding from this jar: the jar is the authority on dependencies, not the store page.**
Modrinth reports Stardew Delight as requiring `farmers-delight`; its own
`neoforge.mods.toml` declares only `neoforge` and `minecraft` required, with `jei` optional.

## Roster arithmetic, if all of the above lands

| leg | now | after | added |
|---|---|---|---|
| 1.21.1 / Fabric 1.21.x / modern | 25 | **28** | Hearty Delight, My Nether's Delight, Twilight Forest |
| 26.x | 12 | **15** | Hearty Delight, My Nether's Delight, Twilight Forest |
| Forge 1.20.1 | 22 | **25** | Hearty Delight, My Nether's Delight, Delightful |

**The 26.x line needs care.** Both 26.x jars share one payload and one roster number, but the
builds are not symmetrical: Hearty Delight ships Fabric 26.1-26.3 and **no NeoForge 26.x**, My
Nether's Delight Refabricated is **Fabric-only** on 26.x (the Forge/NeoForge project stops at
1.21.1), and only Twilight Forest has NeoForge 26.1.2 / 26.2 / 26.3. So the `-neoforge-mc26` jar
would name two mods that have no NeoForge 26.x build — **harmless for optional AFTER deps**, and
the existing 26.x toml already does exactly this for Pam's, Farm & Charm and Meadow.

Every one of those numbers moves in the summary, in gallery 4's `FOOD_MOD_COUNT`, in the mod list
and in the `neoforge.mods.toml` optional-AFTER-dep lists. `FOOD_MOD_COUNT` must equal the 1.21.1
count or the promo render throws.

## Not from this comment, still owed

- **Matcha Flavored** — asked 2 months ago, answered "I'll look into it", still unresolved. A
  CurseForge-only lookup; worth folding into this release since the scanner now makes it one command.
- **Four comments ask for things that already ship** — MrCrayfish's Refurbished (0.7.0), the other
  Pam's modules (0.9.0) and Forge 1.20.1 twice (0.10.0). That is a **discoverability gap in the
  store copy**, not a compat gap, and it belongs with Pillar E of the 1.0 plan.

---

# What the cost model demands (measured 2026-12-11)

The generator fail-closes on an item with no cost, a judged tag a scanned jar defines without a
declared floor, and a Pantrywork entry in a tag `cost-floors.json` does not know. So the real size
of 0.13.0 is the intersection of each new jar's tags with the **142 judged tags** (modern) and
**78** (`platformFloors.forge1201`, also `c:`-keyed — the `forge:` spelling is derived at
generation time, so a jar's `forge:x` has to be mapped to `c:x` before comparing).

## `c:foods/soup` stays moot, and that saves 27 cost rows

`c:foods/soup` carries `{"moot": "no recipe in the scanned jars consumes it"}` — and all three
modern candidates file soups into it: Hearty Delight 12, My Nether's Delight 3, Twilight Forest 2.
A moot verdict is a measurement about the roster, so roster growth can expire it. **Checked
directly: none of the six new jars reads a soup or stew tag at all.** The verdict holds and those
27 soups need no costs.

Worth keeping as a rule: **a `moot` is only true of the jar set that was scanned when it was
written.** Re-check every `moot` tag against a new jar's recipe reads, not just its tag files.

## Modern leg — small and tractable

| jar | judged tags defined | cost rows needed |
|---|---|---|
| Hearty Delight | 1 (`c:foods/soup`, moot) | **0** |
| My Nether's Delight | 11 | **12** |
| Twilight Forest | 4 | **11** |

My Nether's Delight: `strider_egg`, `slices_of_bread`, `toasts`, `golden_egg`,
`enchanted_golden_egg`, `ghast_dough`, `ghasta`, `strider_slice`, `minced_strider` (+ 3 moot soups).
Twilight Forest: `raw_venison`, `raw_meef`, `cooked_venison`, `cooked_meef`, `hydra_chop`, and the
four `c:foods` catch-all members (`gelatinous_slime_drop`, `gelatinous_maze_slime_drop`,
`berry_medley`, `maze_wafer`) (+ 2 moot soups).

That is the whole modern cost surface: **23 rows, every one derivable from the jar's own recipes.**

## Delightful is not what its tag count suggested, and this changes the plan

Delightful defines **16 of the 78** Forge judged tags and brings **86 uncosted items** — but they
are overwhelmingly **not its own items**:

| tag | members | uncosted | whose items |
|---|---|---|---|
| `c:cookies` | 36 | 32 | `farmersrespite`, `abnormals_delight`, `delightful` … |
| `c:raw_fishes` | 17 | 17 | `stardew_fishing` (×many), `tide`, `undergarden` |
| `c:eggs` | 13 | 13 | `minecraft:turtle_egg`, `sullysmod`, `naturalist` |
| `c:fruits` | 8 | 8 | `ars_nouveau` pods, others |
| `c:cooked_fishes` | 5 | 5 | `tide`, `undergarden`, `deep_aether`, `biomemakeover` |
| `c:crops/corn` | 3 | 3 | `culturaldelights`, `hearthandharvest`, `corn_delight` |

**Delightful is a compat hub.** Its ~90 optional dependencies are not decoration — it actively
files *other* mods' items into conventional tags, for about eighteen mods whose jars are not in any
Pantrywork scan set. Those items cannot be costed: there is no recipe to read, because the jar
isn't there. And audit check 7 re-derives the verdict for every item on a resolved Pantrywork path
**including upstream chains**, which is exactly how Food Extended's tofish was caught.

**Two hazards inside that table, both of the kind only jar-reading finds:**

- **`minecraft:turtle_egg` in `forge:eggs`.** Turtle eggs are not food. If Pantrywork joins
  `forge:eggs` to the canonical egg family, turtle eggs become substitutable in every egg recipe on
  the Forge roster. Same class as `create:honeyed_apple` and the melon/pumpkin blocks that audit
  check 4 exists to stop.
- **`mynethersdelight:ghasta` — pasta — is filed in `c:raw_fishes` on Forge and `c:foods/raw_fish`
  on modern**, alongside `strider_slice`. A strider is not a fish and pasta certainly is not. We
  cannot remove it (a data pack cannot subtract a member from a tag its own mod publishes), but we
  must not propagate it into the canonical fish family. **The 0.9.0 tofish machinery already
  handles this**: `pantrywork:bridged/raw_fishes` enumerates rather than live-refs, so an
  enumeration simply omits it. It needs a deliberate exclusion plus a negative assertion, not new
  machinery.

### The precedent says treat Delightful as inbound-only

This project has already ruled on exactly this shape, twice:

- 0.9.0: **"A mod that lists only items it does not own states no floor."** Food Extended
  re-declared twelve tags whose sole member was a Food Core item; counting it made Food Extended a
  redundant rescuer and pushed `c:flour`'s overlay path to 238 chars, breaking `-SelfTest`.
- `Test-FloorDefiners` exists because **a fictional floor self-rescues its own items for free.**

So the recommended shape for Delightful is **inbound-only**: keep all **133 reads in 9 of our tags**
(`forge:eggs` 42, `forge:cheese` 30, `forge:dough` 23, `forge:salt` 17) — which is where its player
value actually is, since those are the slots that start accepting our roster's ingredients — and do
**not** join the dialect tags where it injects foreign items. That costs **0 of the 86 rows**,
avoids the turtle-egg hazard entirely, and keeps `forge:chocolate` available as a 1.0 question
rather than a 0.13.0 blocker.

The alternative — bridging its dialect properly — means adding eighteen mods' jars to the Forge
scan set to derive costs that are currently underivable. That is a roster expansion several times
the size of this release, and it belongs nowhere near a release meant to be *one round*.

**This is a decision for SapperSquad**, because it trades Delightful's outbound half (168 dialect
tags, including the chocolate gap) for a release that can actually ship.

---

# The cost rows (derived 2026-12-11)

`c:foods` is **also** marked moot, so Twilight Forest's four catch-all members
(`gelatinous_slime_drop`, `gelatinous_maze_slime_drop`, `berry_medley`, `maze_wafer`) need no
cost either. With both moot tags accounted for the modern surface is **14 rows, not 23**.

## Twilight Forest — 5 rows, all clean, no gate and no exclusion

Every one is a mob drop, verified in the jar's own loot tables rather than assumed:
`raw_venison` ← `deer.json`, `raw_meef` ← `minotaur.json`, `hydra_chop` ← `hydra.json`.

| item | unit | cost | derivation |
|---|---|---|---|
| `twilightforest:raw_venison` | meat | 1 | deer loot table; raw gathered animal product = 1 base unit (FC2-4) |
| `twilightforest:raw_meef` | meat | 1 | minotaur loot table |
| `twilightforest:hydra_chop` | meat | 1 | Hydra boss loot table. Cost is about content, not rarity — a boss drop is still one whole raw meat |
| `twilightforest:cooked_venison` | meat | 1 | smelting/smoking/campfire of `raw_venison`, 1→1; cooking does not change meat content |
| `twilightforest:cooked_meef` | meat | 1 | same, from `raw_meef` |

All five pass at **x1.00** against the `minecraft:beef` / `minecraft:cooked_beef` floors. That is
the whole Twilight Forest bridge: five rows, no new gate, no exclusion. It is a clean narrow
bridge, which is what made it worth doing at all.

## My Nether's Delight — the chain, and the one judgment in it

Resolved from the jar. **Nothing here is crafted from grain or fish**; every base item is bartered
or looted — `ghasta` and `hoglin_loin` and `strider_rock` from `mnd_piglin_bartering.json` and the
bastion chests, `enchanted_golden_egg` from `mnd_bastion_treasure.json`.

```
ghasta        (piglin bartering / block drop)   -> ghasmati  (cutting, x1)
ghasmati x2 + eggs x2 -> ghast_dough (shapeless, x2)
ghast_dough + 3x #c:foods/dough -> ghast_sourdough (shapeless, x1)
ghast_sourdough -> bread_loaf (smelting, x1) -> slices_of_bread (cutting, x5) -> toasts (x1)
hoglin_loin   (chest/barter)  -> hoglin_sausage  (cutting, x2)
strider_slice (see below)     -> minced_strider  (cutting, x2)
strider_rock  (chest/barter)  -> strider_egg     (cutting, x1)
#c:foods/boiled_egg + gold_ingot -> golden_egg (shaped, x1)
```

**The judgment: `mynethersdelight:ghasta` is a ghast product filed in `c:foods/raw_fish`, and
`strider_slice` is beside it.** A strider is a lava mob and ghasta is pasta; neither contains any
fish. `c:foods/raw_fish`, `c:raw_fishes` and `c:eggs` all carry **`default: 1`** — the fail-OPEN
case the 0.9.0 tofish finding is about, where an uncosted item inherits the price of a whole cod
and passes in silence.

**The mechanism already handles it, and better than expected.** `tools/CostFloor.ps1:143-148`:

> `# cost of an item inside a judged tag: its own entry (unit must match), else the tag default`
> `if ($it.unit -ne $tag.unit) { if ($null -ne $tag.default) { return $null } }`
> `# a costed item of another unit in a produce tag: unknown, never silently defaulted`

So **costing an item in any unit closes the default hole for every other unit** — a cross-unit
item resolves to *unknown*, which fail-closes, rather than taking the default. The tofish fix was
written as one 0-fish row; the rule it relies on is general.

That leaves **which** unit each row carries as the only real decision, and it depends on which
judged tags Pantrywork actually routes each item into — a reachability question, not a fairness
one. `c:foods/pasta` and `c:foods/raw_fish` both hold ghasta by **MND's own hand**, which is
upstream and not ours to undo; what matters is whether any Pantrywork path reaches it.

**That question is answered by running the generator, not by predicting it.** It fail-closes and
names every missing cost and every undeclared floor, which is a complete and checkable answer where
a hand derivation is a guess. Next step: stage a combined jar set and run both generator legs with
`-JarsDir`, and write the rows it actually demands.

### Still to confirm

`mynethersdelight:strider_slice` has **no producing recipe and no loot-table entry in MND's own
jar** — so it is injected into vanilla's strider drops by a global loot modifier or in code. Worth
one more look before costing it; the other eight base items were all located precisely.

---

# What the build actually found (2026-12-11, after generating both legs)

Everything above this line was derived by reading jars. This section is what the **generator and
the audit** said when they were run, and it overturns four of the predictions. Each one is kept
above rather than edited away, because the gap between them is the useful part.

## 1. Two of the five mods contribute nothing to the payload, and one of them was called the best fit

**Hearty Delight bridges nothing.** It appears exactly once in the generator report — in the list
of mods seen on the shelf. Its only conventional tag is `c:foods/soup`, which is moot, and it files
63 of its items in no `c:` tag at all. The measurement above was right about *what* it does and
wrong about what that means: its value is **80 reads of 13 tags Pantrywork writes**, which is
inbound. Inbound costs no payload and needs no bridge — it works because the canonical tags exist.

That is the same shape as the Delightful verdict, reached independently and then not applied to
Hearty Delight. **The roster number counts mods the payload routes items for** (it is the
optional-AFTER list in each jar's metadata, and gallery 4 renders it as "N mods bridged"), so
neither belongs in it. They ship as *tested compat*, said that way.

| leg | predicted | actual | why |
|---|---|---|---|
| 1.21.1 / modern | 28 | **27** | MND + Twilight Forest. Hearty Delight is compat, not a bridge |
| 26.x | 15 | **12, unchanged** | the shared modern payload *does* carry both mods' entries on that leg, all `required: false`, so a 26.x pack that has them resolves them — but **no 26.x build of either has been measured**, and a roster number is a shipped claim |
| Forge 1.20.1 | 25 | **23** | MND only. No Twilight Forest 1.20.1 jar in the set; Delightful was taken inbound-only |

## 2. Twilight Forest's value is its berries, not its meats — the exact opposite of the argument for it

The case above was "route its meats into the dialect tags so Pam's and Croptopia accept hydra chop
and meef." **That delivers nothing.** `c:foods/raw_meat` and `c:foods/cooked_meat` have no dialect
counterpart in the generator's family table — the meat families are all specific (`raw_pork`,
`raw_beef`, `raw_chicken`, `raw_mutton`) — so a generic raw meat emits nowhere. All five meats are
costed (they anchor the two floors Twilight Forest now defines) and all five go nowhere.

What it actually gained is **nine berries into `c:fruits`**: `blackberry`, `blightberry`,
`blueberry`, `duskberry`, `maloberry`, `raspberry`, `skyberry`, `stingberry`, `torchberries`. Pam's
and Croptopia's fruit recipes accept them now. That is a real, countable win, and nobody predicted
it — the measurement pass looked at the mod's food corner and never asked which of our families its
members could reach.

## 3. The cost surface was 14 predicted rows; the generator demanded 24 and was still blind to 3

The generator fail-closes and names what it needs, which made this tractable: **12 floor
declarations and 12 UNKNOWN items across both legs.** But the fail-closed list is necessary and not
sufficient, and the gap is the project's standing defect in a new place:

**A tag with a `default` stops the generator from asking.** 50 of the modern judged tags carry one.
Three new items landed in a defaulted tag and were priced silently, with no verdict and no report
line:

| item | tag | would have been priced |
|---|---|---|
| `mynethersdelight:ghasta` | `c:rawfish`, `c:fishes`, `c:raw_fishes` | one whole cod |
| `mynethersdelight:strider_slice` | same three | one whole cod |
| `mynethersdelight:ghasmati` | `c:rice` | one whole gathered grain |

The first two are **tofish again, with a new mod** — a ghast's drop and a strider's meat filed in a
fish tag. The third is worse, because the first audit pass missed it too: that pass checked the
tags the new jars *define*, and `c:crops/rice` is a **source**, not a target. The item only became
visible when the audit was re-run **routed through the generator's own family table**, from source
tag to emit target. A tag-definition audit cannot see a routing hazard.

All three are now costed and all three come out EXCLUDED.

## 4. One item could not be expressed at all, and the cost model had to grow

`mynethersdelight:ghasta` is filed in **both** `c:foods/pasta` (wheat) and `c:foods/raw_fish`
(fish). `cost-floors.json` keyed items by a single unit, and `Get-ItemCost` deliberately returns
*unknown* for an item costed in another unit — the rule that makes the tofish fix work. So:

- cost it `wheat 0` → the pasta family is judged, the fish family is **UNKNOWN**, the run stops;
- cost it `fish 0` → the fish family is judged, the pasta family is **UNKNOWN**, the run stops.

Both outcomes are *correct in substance* — a ghast tentacle is 0 of both — and neither was
sayable. So items gained an optional **`alsoCosts`**: one extra cost per further unit, each with
its own `why`, validated against the declared `units` list. It states more and never less; a unit
nobody declared is still unknown rather than defaulted. `ghasta` and `strider_slice` are the first
two users.

## 5. Three guards were wrong before this release touched them

- **`-SelfTest` had been failing on the released 0.12.0 tree.** Reproduced on a clean checkout of
  `d54d2e3` before any 0.13.0 change: `MISSING: data\c\tags\item\rawpork.json`. Pam's
  whole-porkchop floor excludes every bacon on the shelf, so `c:rawpork` had nothing to inject and
  no file was written — and the assertion, which only ever checked that `farmersdelight:bacon` was
  *absent* from that file, had become unfalsifiable. **A file that does not exist contains
  nothing.** It now asserts the EXCLUDE in the report and tolerates the empty tag. (The tag comes
  back in this release anyway: MND's whole hoglin loin is the first pork to pass that floor.)
- **`-SelfTest -Platform forge1201` reported eleven failures that were all false** — Pam's milk
  files, pack overlays, a Fabric alias — because the self-test is a modern-leg instrument and 1.20.1
  has no overlays. It now refuses with one line instead.
- **`c:foods/cooked_pork` still carried live `#c:cookedpork` / `#c:cooked_pork` refs.** MND's 1.20.1
  backport defines `forge:cooked_pork` → `#forge:cooked_hoglin` → `#mynethersdelight:cooked_hoglin`,
  which lists `nethersdelight:hoglin_sirloin` — an item of the *original* Nether's Delight, on no
  shelf of ours. The generator dropped it unvetted; the live ref carried it into the canonical tag
  anyway, uncosted and unjudged. **AuditRoles check 7 caught it as one FAIL UNKNOWN** — the fourth
  time the walk-every-path audit has seen what the generator's candidate list cannot. Enumerated
  now, like its three siblings. The invariant written beside `raw_fishes` at 0.9.0 — *"re-check this
  line if a future jar moves a cheap cut into them"* — named this case two releases early.

Six canonical tags still carry live dialect refs: `butter`, `cheese`, `cooked_beef`, `cooked_fish`,
`cooked_mutton`, `cookie`, `raw_bacon`. Each is the same bet. That belongs in Pillar A of the 1.0
plan, not here.

## 6. The payload delta

**11 files.** Modern: `c:cooked_pork`, `c:raw_pork` and `c:fruits` modified; `c:rawpork`,
`c:cookedpork` and `pantrywork:bridged/foods_cooked_pork` new. Forge: `forge:cookedpork`,
`forge:foods/cooked_pork` and `bridged/foods_raw_pork` modified; `forge:rawpork` and
`bridged/foods_cooked_pork` new. **No new gate**, so `pantrywork_gate_1..9` did not renumber —
the same reprieve 0.12.0 got, and the thing that would otherwise make this an expensive release.

**Green:** both generator legs exit 0 and are byte-stable on a second run; `-SelfTest` PASSED;
`AuditRoles` full and `-Minimal` exit 0 on **both** platforms; gallery 4 re-rendered at 27 and read.

**Not yet done:** suites, the boot matrix, `CHANGELOG.md`, `PUBLISHING.md` store copy, `CLAUDE.md`.
