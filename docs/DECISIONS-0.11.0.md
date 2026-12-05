# 0.11.0 — the four decisions, and what each one actually cost

`docs/PLAN-0.11.0.md` §Phase 4 put four decisions to SapperSquad and assumed **D1 no, D2 no,
D3 yes**. The answer on 2026-12-02 was **all four in**, as one large release, with the time spent
on verification rather than on scope control: *"i would rather do a big update. i just want the
time and effort spent making sure everything works flawlessly before we publish."*

So this release carries what was planned as 0.11.0 **and** what was planned as 0.12.0.

## How the release is sequenced, and why it is not one regeneration

Landing four changes and regenerating once produces a single diff over ~60 files with four causes
mixed into it, and GATE 2 — "nothing proceeds until every line of `git diff src/generated` is
explained" — becomes unanswerable. Each change therefore gets its own regeneration, its own diff
and its own commit, in this order:

| # | change | jar set | why this order |
|---|---|---|---|
| 0 | `-JarsDir` on both tools | — | makes the rest possible without renaming directories |
| 1 | **control** | 0.10.0 | proves the rig before trusting any diff from it |
| 2 | **D3** already-present rule | 0.10.0 | rule change alone, no jar movement in the diff |
| 3 | jar refresh + Phase 3 floors | 0.11.0 | upstream movement alone, no rule change in the diff |
| 4 | **D1** chocolate + cream | 0.11.0 | new families alone |
| 5 | **D2** AnvilCraft | 0.11.0 | roster addition alone |
| 6 | **D4** version policy | — | prose only |

An intermediate commit's `src/generated` is deliberately **not shippable** — steps 1 and 2 are
generated from the *stale* 0.10.0 jars on purpose, because that is what isolates the rule change.
The release is stamped at the end of the sequence, never from the middle of it.

### Step 0 — `-JarsDir` (tools only)

`GenerateBridges.ps1` and `AuditRoles.ps1` both hard-coded `tools/work/jars`. The plan's own GATE 2
advice ("restore the old jars and re-add them one mod at a time") was therefore a sequence of
directory renames under a running generator. Both scripts now take `-JarsDir`, defaulting to
exactly the old path, so a parked jar set can be generated from and audited against without
touching the live one.

The audit needed it as much as the generator: auditing a payload built from one jar set against
*another* set's tag graph reports **9 cost-floor failures that are pure artefact**. That happened
here and was mistaken for a D3 regression for one run.

### Step 1 — the control run

Reconstructed the 0.10.0 sets from the live jars plus the 17 superseded jars parked in Phase 1
(`tools/work/jars-0100`, 37 jars; `tools/work/jars-1201-0100`, 23 jars — the 0.10.0 counts), then
regenerated both platforms from them:

- `git diff src/generated` — **empty, byte-identical**
- verdicts back on the 0.10.0 baselines exactly: **42 GATE / 91 EXCLUDE / 12 rescued PASS**
  (modern), **19 / 63 / 21** (forge1201)

That is three facts in one run: the jar reconstruction is faithful, the generator is deterministic,
and any later diff from this rig is caused by the one thing that changed. **Nothing downstream is
trustworthy without this step**, and it costs one run.

---

## D3 — close the two platform-divergent semantics — **IN, verified**

The plan described two divergences. Reading the code, only one of them was a divergence.

**The "already present" rule — a real code divergence, now closed.** Follow a reference only when
*every* definer of the referenced tag also defines the parent. It ran on `forge1201` only; 1.21 used
the literal entry list. One site in `GenerateBridges.ps1` (the `$direct` computation). The other
`forge1201` branches were examined and deliberately left: 1.20.1 has no pack overlays at all, so
empty `$gateKeys` and the reduced `pack.mcmeta` are intrinsic platform capability, not judgment.

**Check 8's floor semantics — not a code divergence at all.** The stricter-referrer guard is
already platform-neutral code (`AuditRoles.ps1`, keyed on `$SharedNs`). What was forge1201-only is
the floor *carry-over data* in `platformFloors`, whose stated invariant — "a platform overlay must
only ever tighten a floor" — is what resolved 1.20.1's single hazard edge. There was nothing to
switch on. D3's second half is therefore a **verification**: Check 8 still measures **0 edges on
1.21**, both after the rule change and after the refresh.

### What it moved

Generated from the 0.10.0 jars, so this is the rule change and nothing else:

| | 0.10.0 | after D3 | plan predicted |
|---|---|---|---|
| files written (modern) | 111 | **108** | — |
| files touched | — | **29** (26 modified, 3 deleted) | 62 |
| GATE | 42 | **42** | 33 |
| EXCLUDE | 91 | **83** | — |
| rescued PASS | 12 | **5** | 3 |
| forge1201 (all three) | 19 / 63 / 21 | **unchanged** | unchanged ✓ |

**The plan's prediction was wrong in every number it gave.** It is corrected in
`docs/FORGE-1201.md` rather than left to mislead the next reader. Forge not moving is the
load-bearing check: it already had the rule, so a change in its payload would have meant the edit
did something other than what it claimed.

### Proving "attribution, not reach"

The claim the change rests on is that no item loses reach — every item we stop injecting is one the
target tag already reaches through its own definers' references. The generator computes that itself,
so asking it is circular. A second implementation (`tools/VerifyReach.py`) reads the jars directly,
builds its own `c:`-namespace singular-dialect graph and resolves reachability independently:

```
(tag, removed item) pairs checked: 233
  STILL REACHED under the every-definer rule : 233
  NOT reached (would be a LOST BRIDGE)       : 0
```

**233 / 233, zero lost bridges.** Additions: the diff shows 11 `+` lines with ids and **all eleven
are items that also appear on a `-` line** — re-punctuation, not content. So the change is purely
subtractive: 233 attribution removals, 0 additions, 3 files emptied and deleted
(`c:butter`, `c:rawchicken`, `c:rawpork` — each held only already-reached items).

That verifier reported false positives three times before it was right, and each was its own bug,
not a finding. They are worth recording because all three are traps in reading a `git diff`
programmatically:

1. **`+++ /dev/null`.** A deleted file's `+++` line is `/dev/null`, so keying the current filename
   off `+++ b/...` leaves it stale and files the deleted file's removals under the *previous* tag.
   It produced `c:rawbeef <- minecraft:chicken`, which is how it got caught: the pair was
   semantically impossible. Key off `diff --git a/<path>` instead, which every file has.
2. **JSON's missing trailing comma.** Removing the last entry of a `"values"` array re-punctuates
   the line above it, so git reports a *surviving* item as both `-` and `+`. Scanning `-` lines
   alone called 11 still-present items lost. A removal is `(- ids) minus (+ ids)`, per file.
3. Both of the above at once, which is why the first fix only took the count from 13 to 11.

The lesson is the project's existing one, from `tools/CheckJarSet.py`: a checker that is wrong five
times out of five gets ignored, which is worse than having none. Each alarm was investigated
against the report rather than accepted — and the report is what showed the items were still being
injected (`c:stock += farmersdelight:bone_broth`), which is what exposed bug 2.

### Gates

Both platforms, audited against their matching jar set, every check at zero:

```
seed/sapling violations : 0      non-food via Pantrywork  : 0
missing required refs   : 0      dilution via Pantrywork  : 0
shim containment leaks  : 0      third-mod dependence     : 0
cost-floor failures     : 0      stricter-referrer edges  : 0
```

`AuditRoles.ps1` exit 0 on modern and on forge1201. **Paper only** — the live suites are Phase 5,
and in-game tag membership is the ground truth for a change that claims not to alter reach.

---

## The refresh + Phase 3 judgment — GATE 2 PASSED

Generated from the refreshed jars, so this diff is upstream movement plus the floors and costs that
movement forced. The generator fail-closes, so Phase 3 could not be deferred: it refused to run at
all until every new definer had a floor and every new candidate a cost. Its 18 refusals *were* the
Phase 3 worklist, and **nothing in it was unpredicted** — every item matched a REFRESH-0.11.0.md
finding.

### Costs derived, not assumed

Three of the five uncosted items already had vetted costs in `platformFloors.forge1201.items`, but
the schema warns a recipe can differ between mod versions, so each was re-derived from the 1.21
jars. All three chains turned out identical to the 1.20.1 ones, so the promotion to base is
measured rather than copied:

| item | cost | basis |
|---|---|---|
| `hearthandharvest:cheese_slice` | 1/4 milk_bucket | 1000 mB milk + salt -> wheel -> knife -> 4 slices |
| `hearthandharvest:goat_cheese_slice` | 1/4 milk_bucket | same chain on 1000 mB goat milk |
| `hearthandharvest:raisin_cookie` | 1/4 wheat | 2 wheat + raisins -> 8; raisins are fruit, not a flourable grain |
| `culturaldelights:cooking_oil` | 4 olive | glass bottle + 4 `minecraft:sunflower` -> 1 |
| `culturaldelights:salt` | 1/2 salt_source | `salt_spike` worldgen block drops 2 salt |
| `culturaldelights:rustic_loaf_slice` | 0.592 wheat | 2x FD `wheat_dough` (1.083, a REQUIRED dep) + 2 trace sides -> loaf -> 4 slices |

Two needed a false lead cleared first. Salt's obvious recipe is a `salt_block <-> 4 salt` round
trip, which is storage and prices nothing; the real origin is the mined `salt_spike`. And I
suspected `minecraft:sunflower` might not exist on 1.21.1, which would have made cooking oil
unobtainable and unfit to bridge — vanilla's own `en_us.json` settles it: `block.minecraft.sunflower`
is there, and has been since 1.7.2.

**Three of the six land on an existing comparator at a ratio of exactly 1.00** — the cheese slice
against `meadow:cheese_slice`, the raisin cookie against `minecraft:cookie`, the loaf slice against
`cookscollection:rustic_loaf_slice` — each derived independently, from a different mod's recipes.
That agreement is the best evidence available that the cost model is coherent.

### The headline, confirmed

`c:cheese` and `c:cheeses` now carry `hearthandharvest:cheese_slice` and `goat_cheese_slice`
**ungated, in the base file**. The §3.1 divergence — H&H cheese bridging on 1.20.1 but not on 1.21 —
is closed. Hand-predicted PASS against every floor before generating, and it came out that way.

### Two defects found by reading the diff, which no guard would have caught

**1. Hops in the cabbage tags.** `GenerateBridges.ps1` listed `foods/leafy_green` as both a SOURCE
and a target of the `cabbage` category, on a stated assumption: FD fills it alone and fills it with
exactly `#c:foods/cabbage`, making the two synonyms. hearthandharvest 1.4.3 falsified that — it also
defines `c:foods/leafy_green`, as exactly `[hearthandharvest:hops]`. Read as a cabbage source, that
put hops into `c:cabbage`, `c:crops/cabbage` and `c:foods/cabbage`. **No guard catches it**: hops is
a real food and clears the floor at 1 produce, so the cost, dilution and non-food checks all pass
it. Fixed by making `foods/leafy_green` emit-only — containment is one-way, every cabbage IS a leafy
green but not the reverse.

It was **already live on the published 1.20.1 build**: the Forge leg's diff shows hops leaving
`forge:cabbage` and `forge:crops/cabbage`. So this is a shipped bug fixed, not one averted. Same
shape as the 0.8.0 "Farmer's Delight has cheese" finding — an assumption baked in, later falsified
upstream, caught only by re-reading rather than re-running.

**2. A floor that overrode a standing judgment.** Farm & Charm 1.1.30 begins defining
`c:foods/bread`, and the only member its file lists is `farm_and_charm:farmers_bread` at 0.065 wheat
— 5.4x below the cheapest real floor here and 46x below vanilla bread. Taken as a floor by the
model's own rule it makes Farm & Charm a near-universal rescuer on bread, and **the first thing it
rescued was farmers_bread itself**. `AuditRoles.ps1` has carried `never = farm_and_charm:farmers_bread`
on `c:foods/bread` since before that mod defined the tag, and the dilution guard caught the
contradiction on the first audit.

The judgment stands, so the mod declares `none` instead — the same shape as the `pamhc2foodextended`
entries on `c:cheese` and `c:milk`. **This costs zero reach**: Farm & Charm lists farmers_bread in
its own `c:foods/bread`, so the item reaches the tag on upstream authority whether we author that
path or not. Declining to author it keeps Pantrywork from diluting a canonical tag 5.4x. Revisiting
the `never` row is a separate decision and does not belong in a regeneration release.

### The platform legs genuinely diverged, and that is D4 working

The Forge generator failed where modern succeeded, with the exact mirror image: on 1.20.1 Farm &
Charm is **1.0.14** against modern's 1.1.30, and 1.0.14 sits on the far side of that mod's move onto
`c:foods/*` — it defines the legacy `forge:bread` / `forge:vegetables` / `forge:cooked_beef` shapes
and no `foods/*` path at all. So four floors that are real on 1.21 are fictional there, and
`forge:milk`, which 1.1.30 drops, is still real there.

Resolved with `platformFloors`, and the per-tag choice is deliberately not uniform, because the
carry-over rule — "a platform overlay must only ever tighten a floor" — cuts both ways depending on
the floor's shape:

| tag | treatment | why |
|---|---|---|
| `c:milk` | floor RESTORED | 1.0.14 still defines `forge:milk`; same item and number as the base floor it replaces |
| `c:foods/bread` <- F&C | `null` | rescuer-shaped (0.065 = loosest constraint, strongest rescuer): keeping a rescuer this leg has not earned is what would make 1.20.1 easier than 1.21. Dropping TIGHTENS |
| `c:foods/cooked_meat` | `null` | same shape (0.228, cheaper than every other floor there) |
| `c:foods/raw_meat` | `null` | 1/3, rescuer-shaped, and duplicated by hearthandharvest's identical 1/3 |
| `c:foods/vegetable` | `null` | arithmetic no-op: rests on the tag default of 1, and neoforge's `minecraft:carrot` floor is also 1 and ALWAYS present |
| `c:foods/bread` <- CD | CARRIED (`unscanned`) | CONSTRAINT-shaped: 0.592 is tighter than the cheapest effective floor (tortilla, 0.35), so dropping it would let items through that 1.21 holds back. Exactly cookscollection's position on the same tag, treated the same way |

One attempt at documenting these inline had to be backed out: `_why_*` comment keys inside a tag's
map are read by the loader as **mod floor specs**, and the generator refused the run. The schema has
no comment slot at that level, so the reasoning lives here instead.

### GATE 2 — every line classified

Final: **modern 105 files, 42 GATE / 82 EXCLUDE / 3 rescued PASS; forge1201 66 files, 19 / 63 / 21.**
21 files modified, 5 deleted, 1 gate-overlay directory replaced.

**21 additions**, all accounted for:

| additions | cause |
|---|---|
| 4 | the cheese headline (§3.1) |
| 5 | the other new costs: raisin cookie, cooking oil x2, salt x2 |
| 8 | **Vinery's dialect migration** — 6 vinery grapes + `croptopia:grape` + `pamhc2crops:grapeitem` came alive in `c:fruits` when 1.5.6 moved nine tags off the 1.20.1 plural path |
| 2 | `culturaldelights:lemon` into `c:fruits` and `c:foods/lemons` (0.19.8 content) |
| 1 | `farm_and_charm:bacon` into `c:raw_pork` (the F&C migration) |
| 1 | the `c:flour` gate-key reference, renamed (below) |

**14 removals**, all explained, and **zero are an unexplained lost bridge**:

| removals | class | cause |
|---|---|---|
| 7 | upstream removed | Farm & Charm 1.1.30 re-curated its own cooked-meat tags, de-listing composite dishes (`potato_with_roast_meat`, `stuffed_chicken`, `goulash`, `chicken_wrapped_in_bacon`, `beef_patty_with_vegetables`, `lamb_with_corn`) and keeping simple cuts. **Verified by reading both jars' tag files side by side**, not inferred from the report. `c:cookedbeef`, `c:cookedchicken` and `c:cookedpork` were emptied and deleted as a result |
| 2 | **our fix** | `hearthandharvest:hops` out of `forge:cabbage` and `forge:crops/cabbage` — defect 1 above, live on the published 1.20.1 build |
| 2 | upstream removed | `kaleidoscope_cookery:flour` out of `c:flours` and `forge:flours`; 1.7.0 stops defining the tag |
| 1 | moved verdict | the `c:flour` gate key shrank from four rescuers to three as Kaleidoscope's fictional floor was removed. `pack.mcmeta` dropped it from the condition on BOTH loaders, and Kaleidoscope correctly REMAINS a rescuer on `c:raw_fishes` and `c:vegetables`, which it still defines |
| 2 | attribution | already-present under the D3 rule |

REFRESH-0.11.0.md predicted **"the Forge leg should move only on flour."** It moved on exactly one
file, `forge:flours.json` — correct. Its other two changes come from the hops fix, a cause
introduced during this pass rather than by the refresh.

### Gates

Both platforms, both audits exit 0, all eight checks at zero:

```
seed/sapling violations : 0      non-food via Pantrywork  : 0
missing required refs   : 0      dilution via Pantrywork  : 0
shim containment leaks  : 0      third-mod dependence     : 0
cost-floor failures     : 0      stricter-referrer edges  : 0
```

659 Pantrywork (tag, item) routes judged; 42 GATE verdicts proven conditional on a rescuing mod on
every path. Check 8 at 0 edges on 1.21 after the rule change AND after the refresh — D3's second
half verified twice.

**Still paper only.** Nothing here has been booted. The live suites are Phase 5, and two findings
want in-game confirmation rather than arithmetic: `c:milk`, whose definer swapped inside one release
and which carries the hand-written gate and the `tagtest-milkshim.txt` suite, and the cabbage
family, where the fix changed what a published tag contains.

### One cleanup deliberately NOT done here

`platformFloors.forge1201.items` still carries `hearthandharvest:cheese_slice`, `goat_cheese_slice`
and `raisin_cookie`, now redundant with the identical base costs. Removing them is correct, but it
would mix a cleanup into an attributable diff and it must be done against a byte-identical Forge
payload to prove it changes nothing. Left for its own pass.

---

## D1 — chocolate and cream families — **IN (chocolate shipped; cream moves to D2, measured)**

### Chocolate: shipped, and it is the cheese problem exactly

Four mods ship a plain chocolate bar under three tag spellings with zero references between them.
Re-measured on the refreshed roster, because `docs/TAXONOMY.md` recorded this on the 1.20.1 jars in
November and one thing had changed: **Create now also defines the canonical `c:foods/chocolate`**
(with `create:bar_of_chocolate`), so that name has two independent adopters on modern, not one.

Costs derived from the jars, in a new `cocoa_bean` unit:

| bar | cost | its mod's tag |
|---|---|---|
| `croptopia:chocolate` | **0.3125** | `c:chocolates` |
| `pamhc2foodcore:chocolatebaritem` | **1** | `c:chocolatebar` |
| `create:bar_of_chocolate` | **1.35** | `c:foods/chocolate` |
| `hearthandharvest:chocolate_bar` | **2.45** | `c:foods/chocolate` |

Create's needed two steps chased: heated mixing of sugar + cocoa bean + 250 mB milk gives the
*fluid*, and compacting 250 mB gives the bar. Its other recipe (bar -> fluid) is the reverse of that
and prices nothing — a circular pair that has to be spotted rather than followed.

**The reader count is what justified doing this at all.** A tag nothing consumes is a no-op for
players, so the readers were counted before any data was written:

| tag | recipes that CONSUME it |
|---|---|
| `c:chocolates` | **5** (all Croptopia) — *corrected 2026-12-04, this said 34* |
| `c:chocolatebar` | **27** (Pam's Extended 22, Core 5) — reproduced exactly |
| `c:foods/chocolate` | **0** |
| `c:chocolatebar/chocolatebar` | 0 |
| `c:buckets/chocolate` | 0 |

So `c:foods/chocolate` is judged **moot** and used as a SOURCE only — the same treatment
`c:foods/cheese` already gets, and the two definers' bars flow out of it into the two spellings that
are actually read. 32 recipes across two mods gain sight of each other's chocolate.
**(Corrected 2026-12-04: this read 61, from a `c:chocolates` count of 34 that was never
measured — it is 5. `c:chocolatebar` at 27 was right. See `tools/CountReaders.py`.)**

Result, which matched the hand-prediction made before generating:

```
c:chocolates   += create:bar_of_chocolate, hearthandharvest:chocolate_bar, pamhc2foodcore:chocolatebaritem
c:chocolatebar += create:bar_of_chocolate, hearthandharvest:chocolate_bar
c:chocolatebar : EXCLUDED below the cost floor: croptopia:chocolate   (cost 5/16, floor 1, x3.20 FAIL)
```

The dearer bars reach the cheaper tags and Croptopia's does not reach Pam's. That is the cost floor
working as designed, not an oversight: Croptopia makes four bars from one cocoa bean where Pam's
makes one. On the Forge leg the same bridge lands with Create absent from the union, because
`create-1.20.1-6.0.8` does not define `forge:foods/chocolate` — the legs measuring differently is
D4 again, not a fault.

**The diff is four new files and nothing else** — no existing file modified, no entry removed. A
purely additive change to a published payload is the safest shape there is.

Deliberately excluded, each for a stated reason: Pam's cocoa family (`c:cocoapowder`,
`c:crops/cocoabeans`) is a different step at a different cost — powder is not a bar;
`create:chocolate_bucket` is liquid chocolate, judged moot so it can never join the bar family; and
the ~43 derived dishes on the roster (cake, pie, muffin, pudding, milk, ice cream, Pam's Extended
flavoured bars) are foods *containing* chocolate. Pam's own `c:chocolatebar` holds only the plain
bar, which is also the test: never add an item that mod's own author declined to tag.

### Cream: measured unbridgeable on this roster, and it moves to D2

Cream has the **most readers of the three families — 36 recipes** (Pam's Extended 35, Core 1) — so
it looked like the better prize. It is not bridgeable here, for an arithmetic reason rather than a
taxonomic one.

Only two mods on the roster ship cream at all, once the dishes are set aside (creamed corn, cream of
mushroom, creamy onion soup, sour-cream chips, banana cream pie — all foods containing cream):

- `pamhc2foodcore:creamitem` — mixing bowl + `#c:milk`, so Pam's own cheapest milk, **0.125**
  milk_bucket. It is the single definer of `c:cream`.
- `croptopia:whipping_cream` — `#c:milks` + sugar + `#c:vanilla` -> **4**, on Croptopia's own 1/16
  milk bottle, so **0.015625** milk_bucket. Non-milk sides contribute nothing in this unit, the same
  treatment `croptopia:butter` already gets.

That is **8x below** Pam's floor against a 1.5x tolerance, and Croptopia files its whipping cream in
**no tag at all**, so nothing can rescue it: no self-rescue (its mod defines no cream tag), no
dependency rescue, no platform floor. Verdict EXCLUDE, and the family stays a one-mod tag. Writing a
`c:cream` bridge on this roster would produce an empty file.

**What changes it is D2.** `anvilcraft-neoforge-1.21.1-1.5.5` defines **`c:foods/cream`** with
`anvilcraft:cream` — a second definer, a second spelling, and zero references to Pam's. That is the
cheese shape again, and it only exists once AnvilCraft is on the roster, so cream is handled there
rather than padded into D1. (Note the two AnvilCraft jars differ: `anvilcraft-forge-1.20.1-1.4.0`
defines no cream tag at all, so this is a modern-leg gain.)

## D2 — AnvilCraft onto the roster — **IN, generated and gated**

Roster 24 -> **25**. Staged from `tools/work/anvilcraft-1106/` into both jar sets:
`anvilcraft-neoforge-1.21.1-1.5.5.jar` (modern, 40 jars now) and
`anvilcraft-forge-1.20.1-1.4.0.jar` (forge1201, 24 jars now).

### It was boot-tested before anything else, because its metadata looked wrong

`anvilcraft-neoforge-1.21.1-1.5.5` declares `versionRange="[1.21,1.21.1)"` for minecraft — a Maven
range that **excludes 1.21.1**, with an upstream comment showing they meant "up to the next major".
No other mod in the 39-jar modern roster uses a range that excludes 1.21.1. If it could not load,
adding it would mean generating bridges for a mod no player on that version can run.

So it was booted on `tools/neo-server-1211` (MC 1.21.1 / NeoForge 21.1.241) rather than argued about.
**It loads cleanly**: mod file found, `anvillib` and Registrate resolved from its own jarjar, config
registered, `Done (0.864s)!`, and **0 ERROR lines** in the whole log. The range does not block it.
The concern was unfounded, and it is now settled by observation. The harness was returned to its
previous state afterwards.

It is also **self-contained on both legs** — jarjar carries anvillib + Registrate on modern, and
anvillib + Registrate + mixinextras + cloth-config on 1.20.1 — so `CheckJarSet.py` reports **0
problems** on the modern set and the Forge set stays at its pre-existing 7 (the known §5.3
never-present libraries). Unlike those four, AnvilCraft is boot-testable on both lines.

### What it bought, and the reader counts that justified each piece

| bridge | modern | forge1201 | readers of the target |
|---|---|---|---|
| 3 chocolates -> `c:chocolates` | yes | yes | **5** — *corrected, this said 34* |
| 3 chocolates -> `c:chocolatebar` | yes | yes | **27** |
| `anvilcraft:cream` -> `c:cream` | yes | n/a (1.4.0 has no cream tag) | **36** |
| `anvilcraft:flour` -> `c:flours` | yes | yes | 3 |
| `anvilcraft:flour` -> `c:flour` (GATED) | yes | by its own hand | **94** |

`c:flour` at **94** readers is the third most-read tag in the layer (behind `c:dough` 132 and
`c:crops/onion` 120), and AnvilCraft reaching it is the half of
the original player report that was actually right. The two legs get there differently, which is D4
in miniature: on 1.20.1 the mod **dual-publishes** into `forge:flour` itself, so it needs no help; on
modern it has moved to `c:foods/flour` and **dropped plain `c:flour`**, so `foods/flour` had to be
added as a category source or its flour reached nothing.

### Cream finally pays, and only because of the direction of the cost

D1 measured cream out of the release: `c:cream` was a one-mod tag and the only other cream on the
shelf, `croptopia:whipping_cream` at 0.015625, is 8x below Pam's 0.125 floor with no tag of its own
to rescue it. AnvilCraft changes that because its cream is **dearer**, not cheaper:
`anvilcraft:stamping` of one `minecraft:milk_bucket` -> 4 cream with the bucket returned, so **1/4
milk_bucket**. Dearer than Pam's 1/8, so it passes into `c:cream` — the 36-reader tag.

The traffic is one-way on cost, and the report says so plainly: `c:foods/cream` EXCLUDES both Pam's
`creamitem` (2x too cheap for AnvilCraft's floor) and its silken tofu, and writes nothing.

### The three chocolates, and the one reversible judgment

`anvilcraft:chocolate` 1.15, `:chocolate_black` 1.40, `:chocolate_white` 0.90 cocoa_bean, each
derived from its shaped pattern (`ABA/CDC/ABA` and `AAA/BCB/AAA`, count 4) through the cocoa chain:
stamping one cocoa bean yields butter **and** powder, so the bean splits at 1/2 each; liquor is
2 powder + 1 butter -> 2, so 3/4.

They are named as `extra` because AnvilCraft files them in its `c:foods` **catch-all** and in no
chocolate tag at all, on either line. That is not an author declining to tag them — the test applied
to Pam's flavoured bars in D1 — it is a mod that does not participate in the vocabulary, which is
precisely the case Pantrywork exists for.

**`chocolate_white` carries no cocoa_liquor**, so it is white chocolate in the real sense: cocoa
butter and no cocoa solids. It is included because AnvilCraft treats all three as one family, and it
is flagged here as **the single most reversible judgment in D2** — drop one id from the `extra` list
to exclude it.

### Hazards respected

Both of `docs/TAXONOMY.md`'s recorded hazards hold, and each is now costed with the reason attached
so a later pass cannot lose it:

- **`anvilcraft:cocoa_butter` is not dairy butter.** A plant fat, carrying no tag of its own on
  either line. It is costed (1/2 cocoa_bean) but reaches no butter tag: the butter category's sources
  are `butters`/`butter`/`foods/butter` and it is in none of them. Wrong on identity, not on price.
- **`anvilcraft:oil_bucket` is machine oil.** Filed in `c:buckets/oil` beside the mod's cements. No
  category sources that tag, and the wok oil tag still enumerates named cooking oils by hand.
- Also kept apart: `anvilcraft:cocoa_powder` belongs to Pam's `c:cocoapowder` family — a different
  step at a different cost — and `anvilcraft:creamy_bread_roll` / `:beef_mushroom_stew` are dishes.

### The legs diverged again, and the fix is not uniform

AnvilCraft 1.4.0's complete tag set was dumped rather than sampled: its food tags are the legacy
`forge:dough`, `forge:dough/wheat`, `forge:flour`, `forge:flour/wheat`, `forge:vegetables` (vanilla
potato and carrot), `forge:berries` and the `forge:foods` catch-all — and **no `foods/*` path at
all**. So nine `platformFloors.forge1201` entries were needed, in both directions:

| tag | treatment | why |
|---|---|---|
| `c:dough`, `c:flour`, `c:vegetables` | floor ADDED | real on this leg only — 1.4.0 dual-publishes the legacy spellings |
| `c:foods/cream`, `c:foods/flour` | CARRIED (`unscanned`) | AnvilCraft is the tag's **only** floor; dropping leaves it unfloored, which is the "rescues everything for free" hazard |
| `c:foods/raw_beef`, `_chicken`, `_mutton` | CARRIED (`unscanned`) | constraint-shaped: whole vanilla meat at 1 is the strictest floor there |
| `c:foods/dough` | `null` | arithmetic no-op — 2/3 is **tied with create's identical 2/3**, so it adds neither constraint nor rescue |

### One guard fired, correctly

`AuditRoles.ps1` reported `pamhc2foodcore:doughitem` reaching `c:foods/dough` "without a create
gate". AnvilCraft had joined that rescuer set, widening the gate key `create` ->
`anvilcraft_or_create`, and the guard row still named create alone. Re-derived rather than waved
through, the way the guard's own 0.8.0 Phase C re-cut was: `anvilcraft:dough` is bulging of
`#c:foods/flour`, whose cheapest member through its own mod is its own flour at 2/3 (item_crush, 1
guaranteed + binomial n=1 p=0.5, expected 1.5 — the same expected-yield treatment
`create:wheat_flour` already carries). So the dough is **exactly** create's 2/3, it rescues the item
at the same number, and the widened gate is honest. Row widened to `@('create','anvilcraft')`.

### State

| | modern | forge1201 |
|---|---|---|
| tag files | **109** | **68** |
| verdicts | 44 GATE / 86 EXCLUDE / 4 rescued PASS | 21 / 64 / 25 |
| generator | exit 0 | exit 0 |
| audit | exit 0, all eight checks zero | exit 0, all eight checks zero |

**Still paper only.** Nothing in D1 or D2 has been exercised in game beyond the one load test above.

## D4 — version policy per leg — **DECIDED: (a) latest per platform**

Each leg tracks the newest upstream build for its Minecraft version. The legs therefore differ
legitimately, and that difference is data rather than drift. Written up in full in
`docs/FORGE-1201.md` under "Version policy per leg", and stamped into both
`tools/work/*/SOURCES.md`.

The alternative — pin both legs to the same upstream version where a mod ships for both — was
rejected: it forces the modern leg off current builds for no gain, it is impossible for mods that
build for only one line, and `platformFloors` already handles per-platform differences.

What made it worth stating rather than leaving implicit: the accidental version skew had already
produced a real player-visible bug — H&H cheese bridging on 1.20.1 and not on 1.21, purely because
the 1.21 jar was older. 0.11.0 closed that, and then found three more mods where the legs disagree
about which tags the mod even **defines**:

| mod | modern | 1.20.1 | they disagree about |
|---|---|---|---|
| Farm & Charm | 1.1.30 | 1.0.14 | the whole `c:foods/*` migration — 4 floors fictional on one leg, `forge:milk` real only on the other |
| Create | 6.0.10 | 6.0.8 | whether it defines the canonical `c:foods/chocolate` |
| AnvilCraft | 1.5.5 | 1.4.0 | `c:foods/cream`, `c:foods/flour`, `c:foods/dough` vs plain `c:flour` + `forge:flour` |

The rule that follows, and the one worth carrying forward: **a fact measured from one leg's jar is a
fact about that jar, not about the mod.** `docs/TAXONOMY.md` recorded AnvilCraft as a good citizen
that "dual-publishes its flour into forge:flour and c:flour" — true of the 1.20.1 jar, false of the
modern one, which has moved to `c:foods/flour` and dropped plain `c:flour`. Statements about what a
mod defines should name the jar they were read from, as the floors in `cost-floors.json` already do.

The policy also carries an obligation: "latest per platform" means the legs keep diverging, so the
divergence has to be **re-measured every release** rather than assumed stable. That is what
`tools/TagDiff.py` (with `--dialect`) and the GATE 1 pass exist for.
