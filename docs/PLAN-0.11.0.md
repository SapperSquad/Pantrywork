# Pantrywork 0.11.0 — plan

**Working title: "Catching up with the shelf."** Written 2026-12-02 from the wide audit of the
0.10.0 release. 0.10.0 itself is healthy — every gate green, the tree clean, and no dead ids in the
shipped payload for any mod re-checked against current upstream. What follows is staleness, two
real gaps, and one unattended feedback loop.

Unlike 0.10.0 (one file), **this is a four-file release at minimum**: the 1.21.1, both Fabric and
the 26.x NeoForge jars all ship the *same* payload, so refreshing the measurement base moves all
four. The Forge 1.20.1 file moves too if its own jars are refreshed (§1.2). Budget the testing
accordingly — the full 27-boot matrix, not a single harness.

---

## Phase 0 — Do these now; they are not part of the release

Each is live-page damage or an unanswered person, and none of them needs a build.

- [ ] **Replace the CurseForge banner.** The live image still reads *"The food-mod interop layer -
      NeoForge & Fabric"*. The Forge file has been live on that page for 25 days with **673
      downloads**. The busiest storefront currently denies the platform exists. Manual upload —
      steps and the `file_upload` false-positive trap are in `PUBLISHING.md`
      ("0.10.0 CurseForge: replace the banner by hand").
- [ ] **Answer the three people whose requests already shipped.** All on the CurseForge comments
      tab, all replied to with "I'll look into this", all delivered, none told:
      - `AggelosDaldon` — 1.20.1 Forge. Shipped 25 days ago. Their last message was
        "I'll stay tuned!!!!!!!!".
      - `Elvirasvirus` — the other Pam's modules. Shipped in 0.9.0.
      - `user_tecpvhxiaf2ewt24` — "add for forge please". Shipped.
- [ ] **Answer `vxpepsicola` (MrCrayfish's Furniture).** We have bridged it since 0.7.0 — the jar's
      own metadata reads `displayName = "MrCrayfish's Furniture Mod: Refurbished"`,
      `authors = MrCrayfish`. They almost certainly asked because **the string "MrCrayfish" appears
      zero times in the store copy**; the roster calls it "Refurbished Furniture". Reply, and fix
      the naming in §6.

---

## Phase 1 — Refresh the measurement base

> **DONE 2026-12-02. The measured record, including GATE 1, is `docs/REFRESH-0.11.0.md`.**
> That file supersedes the tables below wherever they disagree, and they do disagree: five of the
> claims in this phase were wrong, because the audit behind them could not resolve six Modrinth
> slugs. Most importantly **twelve mods were stale on 1.21.1, not eleven** — Farm & Charm was seven
> versions behind and turned out to be the largest single change in the release.

**Standing rule this phase exists to serve: measure the jars, do not quote the docs.**

### 1.1 The 1.21.1 set (`tools/work/jars`) — 11 stale ~~11~~ → **12**, see REFRESH-0.11.0.md

Four of these were already stale when 0.10.0 shipped. Verified by comparing our jar against the
latest 1.21.1 NeoForge *release* on Modrinth:

| mod | ours | latest | note |
|---|---|---|---|
| Farmer's Delight | 1.3.2 | **1.3.4** | **zero tag changes** — diffed. Refresh for hygiene, expect no payload movement |
| Bountiful Fares | 3.0.12 | 3.0.13 | not yet diffed |
| Hybrid Delights | 1.3.1 | 1.3.4 | not yet diffed |
| Vinery | 1.5.3 | 1.5.6 | not yet diffed |
| Hearth and Harvest | 1.3.4 | **1.4.3** | diffed — see §3.1, the headline |
| Aquaculture 2 | 2.7.21 | 2.7.22 | not yet diffed |
| Cultural Delights | 0.18.1 | **0.19.8** | diffed — three new bridgeables, §3.2 |
| Meadow | 1.4.8 | 1.4.11 | not yet diffed |
| Kaleidoscope Cookery | 1.6.0 | **1.7.0** | diffed — **drops `c:flour`**, §3.3 |
| Oh The Biomes We've Gone | 2.6.2 | 2.6.4 | not yet diffed |
| Fish of Thieves | 21.1.2.1 | 21.1.3.1 | not yet diffed |

~~Three could not be checked from Modrinth's API~~ — **resolved 2026-12-02.** Only **two** roster
mods are genuinely absent from Modrinth: **Croptopia** and **Refurbished Furniture**, both confirmed
absent by twelve direct slug probes plus search, both looked up on CurseForge, and **both already
current** (4.2.4 and 1.0.22 are the newest 1.21.1 builds). **Farm & Charm is on Modrinth** as
`lets-do-farm-charm` — the audit's search missed it on relevance ranking, not absence — and it was
**seven versions behind at 1.1.23 → 1.1.30**, the biggest change in the release. Vinery, Meadow and
OTBWG were simply the wrong slugs (`lets-do-vinery`, `lets-do-meadow`, `oh-the-biomes-weve-gone`).

Four **library** floors also moved, which this plan did not anticipate: `ohthetreesyoullgrow` 5.3.5
(OTBWG), `nexuslib` 1.2.0 (Bountiful Fares), a `cloth_config` → `yet_another_config_lib_v3` swap
(Fish of Thieves) and a brand-new `foundation` (Meadow). Libraries ship no food tags, so none of it
moves the payload — it only decides whether Phase 5 can boot. `tools/CheckJarSet.py` now catches
this class automatically.

### 1.2 The 1.20.1 Forge set (`tools/work/jars-1201`) — ~~only 2 stale~~ **3 stale**

Built a month ago from fresh jars, so it is mostly current. **Oh The Biomes We've Gone 1.8.2 →
1.8.3** is the third, shipped 2026-11-28 and missed here because the project's slug did not resolve;
its only tag change is `minecraft:smelts_to_glass` on sand, so it moves no payload. Then:

- **Kaleidoscope Cookery 1.6.0 → 1.7.0** — exists on 1.20.1 too, so the `c:flour` change (§3.3)
  lands on **both platforms in the same release**. Good: they stay in step.
- **Fish of Thieves 3.4.0 → 3.4.1** — and FoT is one of the five mods never boot-tested on the
  Forge leg (§5.3), so this is only a data refresh unless that changes.

Cultural Delights, Hearth and Harvest and Farmer's Delight are already at their newest 1.20.1
builds there.

### 1.3 Decide the version policy, because right now it is accidental

The two legs are on *different* versions of the same mods, and nobody chose that — it is an artifact
of when each set was downloaded. It produced a real consequence: H&H cheese bridges on 1.20.1 and
not on 1.21 (§3.1). **Pick one and write it down:**

- **(a) Latest per platform** — each leg tracks the newest build for its MC version. The legs then
  legitimately differ, and `docs/FORGE-1201.md` must keep saying so. This is what we have by
  accident; making it deliberate costs nothing.
- **(b) Match where possible** — pin both legs to the same upstream version when a mod ships one for
  both. Fewer cross-platform surprises, more pinning work, and impossible for mods that only build
  for one line.

Recommendation: **(a)**, stated explicitly, with the per-leg jar versions recorded in each
`SOURCES.md`. The cost-floor model already handles per-platform differences (`platformFloors`), and
(b) would force us off current builds for no gain.

### 1.4 Hygiene

- Record every fetched jar in `tools/work/jars/SOURCES.md` and `jars-1201/SOURCES.md` with size and
  SHA-1 and, this time, **the download URL** — the 0.10.0 pass had to fall back to size+hash because
  URLs were not recorded.
- `tools/work/` is gitignored. **Never commit a third-party jar.**

**GATE 1 — before regenerating:** diff each refreshed jar's item-tag graph against the one it
replaces, per mod, and write the expectation down. Going straight to a regeneration produces one
large unattributable diff; going mod by mod means every later surprise has a named cause. The
`tagdiff` approach used in the audit is the shape: tags added / removed / contents changed, shared
namespaces flagged.

---

## Phase 2 — Regenerate, and read the verdict diff

```
powershell -File tools\GenerateBridges.ps1 -ExtraJarDirs 'tools\work\jars-26x'
powershell -File tools\GenerateBridges.ps1 -Platform forge1201
git diff --stat src/generated
```

The `-ExtraJarDirs` flag is now enforced — a modern run without it throws. Good.

**GATE 2 — nothing proceeds until every line of `git diff src/generated` is explained.** Classify
each change as exactly one of:

1. **A new bridge** — an item that now reaches a tag it could not before. This is release content;
   it needs a line in the changelog.
2. **A lost bridge** — an item that no longer reaches a tag it used to. This is the dangerous class.
   Either upstream removed it (fine, say so) or our own judgment moved (must be justified). A lost
   bridge that nobody noticed is how a player's recipes quietly stop working.
3. **A moved verdict** — GATE ↔ EXCLUDE ↔ PASS. Each needs its floor arithmetic checked.

Expect the counts to move from the 0.10.0 baseline of **42 GATE / 91 EXCLUDE / 12 rescued PASS**
(modern) and **19 GATE / 63 EXCLUDE / 21 rescued PASS** (forge1201).

If the diff is large enough to be unreadable, bisect: restore the old jars and re-add them one mod
at a time. Slower, but attribution is the whole point of this gate.

---

## Phase 3 — The judgment work

### 3.1 Hearth and Harvest's cheese — the headline

**Today H&H cheese bridges on 1.20.1 and not at all on 1.21.** Two causes stack:

- The 1.21 leg reads H&H **1.3.4**, where the cheese sits only in the private
  `hearthandharvest:cheese_slices` tag — in **no shared tag**, so the generator never saw it — and
  the item is named `cheddar_cheese_slice`.
- The two cheese prices derived during the Forge port live under
  `platformFloors/forge1201/items/` and are keyed on the *new* name, `cheese_slice`.

H&H **1.4.3** renames the item to `cheese_slice` and publishes `c:foods/cheese` itself. So:

- [ ] Refresh the jar (§1.1).
- [ ] **Promote `hearthandharvest:cheese_slice` and `:goat_cheese_slice` from
      `platformFloors/forge1201/items` to the global `items` block.** Both are 1/4 milk_bucket with
      the reasoning already written. Check the reasoning still holds against the 1.21 recipe before
      promoting — do not assume the 1.20.1 chain carried over.
- [ ] Confirm the result: H&H cheese reaches `c:cheese` (Pam's dialect) and `c:cheeses`
      (Croptopia's), as it already does on the Forge leg.

Note what upstream did and did not fix: 1.4.3 gets its cheese into the **canonical** tag by itself,
but it still does not reach the two dialect tags. That gap is exactly Pantrywork's job, and it is
worth saying plainly in the changelog rather than claiming credit for the canonical part.

### 3.2 Cultural Delights 0.19.8 — three new bridgeables

- `culturaldelights:cooking_oil` → now in `c:cooking_oil`. **This is the wok family** — the tag that
  gates all 225 of Kaleidoscope's wok recipes. Needs a cost and a look at whether it joins the wok
  tag we write.
- `culturaldelights:salt` → now in `c:dusts/salt`. Salt already has four spellings bridged; this is
  a fifth contributor to an existing family.
- `culturaldelights:lemon` → now in `c:fruits/lemon` and `c:foods/fruit`. **Croptopia and Pam's both
  have a lemon** (`forge:citrusfruits/lemon` on the 1.20.1 side), so this is an immediate three-way
  bridge — the cheapest new-content win in the release.
- Also new: `c:foods/ice_cream` with `culturaldelights:ice_cream`. Pam's has a whole ice-cream
  dialect (`icecreams/*`, seven leaves). Possible new family — see D1.

### 3.3 Kaleidoscope 1.7.0 drops `c:flour` — a definer left a judged tag

1.7.0 removes `c:flour` and adds `c:flours/wheat`. Kaleidoscope was one of five definers of
`c:flour` and carried a **floor of 1 wheat** there, which is on the strict side. Removing a strict
definer can only *loosen* the effective floor, which is the direction that lets underpriced items
through.

- [ ] Re-derive the `c:flour` / `c:flours` floor set from the refreshed jars.
- [ ] Check what the loosening admits. The GATE report currently shows
      `c:flour <- hearthandharvest:corn_meal` and `:flour` gated on *bountifulfares or create or
      farm_and_charm*, with `kaleidoscope_cookery 1 (x2.00 FAIL)` among the failing floors. With
      Kaleidoscope gone from the tag, that arithmetic changes.
- [ ] **Re-run check 8 (the stricter-referrer guard) and treat the result as a finding either way.**
      It measured **0 edges on 1.21 across 193 judged references** when it was added, and the note
      said it was "a guard against upstream changing its mind, not a fix for a standing fault". A
      definer moving between `c:flour` and `c:flours/wheat` is precisely upstream changing its mind.
      If an edge appears, the guard has earned its keep and the release has a story.

### 3.4 New items needing costs

From the diffed mods: H&H's hops, cherry pie, raisin cookie, beer, chocolate cake; Cultural
Delights' lemon, cooking oil, salt, ice cream. More will surface from the seven not yet diffed.
Every one gets a cost read from **its own recipe in the refreshed jar**, never assumed.

Watch the two rules that silently lower a floor: a tag **default** covers an item with no explicit
cost (this is what the 0.9.0 tofish bug rode), and a definer listing only tag **refs** still has a
floor — resolved through **that mod's own files only**.

---

## Phase 4 — Decisions that are SapperSquad's, not the plan's

These change scope materially. The plan assumes **D1 no, D2 no, D3 yes** unless told otherwise;
each is cheap to flip before Phase 2 and expensive after.

**D1 — Does 0.11.0 add the chocolate and cream families?**
Measured and written up in `docs/TAXONOMY.md`. Chocolate is the cheese problem untouched: four mods
ship it in four tags with **zero** cross-references (Pam's `chocolatebar`, Croptopia `chocolates`,
H&H `foods/chocolate`, AnvilCraft's catch-all). H&H 1.4.3 adds a chocolate cake, so it keeps
growing. Cream is thinner but real. Two hazards already recorded: `anvilcraft:cocoa_butter` is a
plant fat and must not reach `c:foods/butter`, and `anvilcraft:oil` is machine oil that must never
reach the wok tag.
*Against including it:* 0.11.0 is already a refresh-and-reconcile release touching four files; a new
family is better as its own story.

**D2 — Does AnvilCraft join the roster?**
163K downloads, ships for **both** 1.20.1 Forge and 1.21.1 NeoForge, already measured, jars staged
at `tools/work/anvilcraft-1106/`. It would be the first candidate covering both live lines, and it
is what makes the chocolate gap visible. But it is a roster change: read its recipes, derive floors
per platform, re-run both generator phases and both suites, and move the count 24 → 25 in the
summary, gallery 4's `FOOD_MOD_COUNT` and the mod list.
*Recommendation:* pair D1 and D2 into a 0.12.0 "chocolate + AnvilCraft" release. They are one story
and 0.11.0 is already full.

**D3 — Close the two platform-divergent semantics now?**
Both were deliberately deferred during the port, with `docs/FORGE-1201.md` saying "do not slip it in
with the port":
- Check 8's floor semantics were left alone on 1.21.
- The "already present" rule (follow a reference only when **every** definer of the referenced tag
  also defines the parent) runs on **forge1201 only**; switching it on for 1.21 rewrites 62 files
  and moves verdicts.

The reason for deferring was that they change a *published* payload's verdicts and should not ride
along invisibly with a port. **0.11.0 is a regeneration release that is already moving those files
and already re-reading every floor — it is the honest moment to close them**, as an explicit
changelog entry rather than a silent change. Leaving them open means the two platforms keep judging
the same item by different rules, which will eventually produce a bug report nobody can reproduce.

**D4 — Version policy per leg.** See §1.3. Recommendation: latest-per-platform, stated.

---

## Phase 5 — Tests

Nothing here is new machinery; it is the existing matrix run against a payload that moved.

### 5.1 Static
- Generator exit 0 on both platforms, byte-stable on a second run.
- `-SelfTest` passes (remember `-ExtraJarDirs`).
- `AuditRoles.ps1` exit 0 in all three modes with **every counter 0**, check 8 included.

### 5.2 Live
- **1.21.1:** the full dev + release matrix — `runServer` with all suites, `-PnoFarmAndCharm`,
  `-PnoCompatMods`, GameTests, `neo-server-1211` solo plus the S1–S12 gate matrix, both 26.x
  harnesses, all five Fabric harnesses, and the no-Fabric-API boot.
- **Forge 1.20.1:** `-Scenario solo` / `compat` / `control`. The suites are **generated** —
  re-derive them (`GenForge1201Suites.py`, two phases for compat) and remember the probe pack is
  copied at boot, so regenerating against a running server leaves the world stale.
- Suite counts will move from 50 / 338. That is expected; what matters is that every delta is
  attributable to a Phase 2 line.

### 5.3 Optional scope: the ~~five~~ **four** never-booted Forge mods
**Corrected 2026-12-02 by measurement — `Create` does not belong on this list.**
`create-1.20.1-6.0.8.jar` bundles flywheel 1.0.5, Ponder 1.0.91, Registrate and mixinextras via
jarjar, and its only other dependency (`jei`) is optional, so it needs **nothing external**. Create
has indeed never been booted here, but not for the reason given — and **that reason is repeated in
the store copy**, which makes it a Phase 6 audit item of exactly the kind the 0.8.0 pass found.

The real four, with floors read from their own metadata:

| mod | needs | jars |
|---|---|---|
| Hybrid Delights | `hapi [1.1.3,)` | 1 |
| Refurbished Furniture | `framework [0.7.15,)` | 1 |
| Fish of Thieves | `yet_another_config_lib_v3 [3.6,)` | 1 |
| Oh The Biomes We've Gone | `terrablender`, `corgilib`, `ohthetreesyoullgrow`, `geckolib` | 4 |

So **three single-jar wins, not two** — seven jars would close the gap entirely, and three of them
buy a mod each. Note the 1.21.1 leg already ships YACL after the Fish of Thieves refresh, so that
one is a copy, not a lookup.

---

## Phase 6 — Copy, art, publish

Standing rules: **store copy ships with the changelog, never code-only**, and **every Modrinth
change lands on CurseForge in the same pass**.

- [ ] **Audit the store prose against the jars.** Not optional — the 0.8.0 pass found three claims
      that had been false on both live pages since 0.1.0.
- [ ] **Name MrCrayfish.** The roster entry becomes **MrCrayfish's Furniture Mod: Refurbished**
      (from the jar's own `displayName`) in the description, and the gallery-4 label in
      `tools/GenPromo.java` changes with it. This answers a real request and makes the page findable
      for the next person who searches it.
- [ ] If the roster count moves (D2), it moves in **three** places together: the summary (re-measure
      against the 256-char Modrinth limit — currently 247), `FOOD_MOD_COUNT` in `GenPromo.java`, and
      the Supported list. The render refuses to disagree with the constant, which is the guard
      working.
- [ ] Regenerate the art. Expect **only** gallery 4 to change, and only if the roster moved — the
      loader line is now derived and guarded, and the other five images are byte-stable.
- [ ] `tools/changelog-current.md` gets the 0.11.0 body; move 0.10.0's aside as
      `tools/changelog-0.10.0.md` the way 0.9.0's was kept.
- [ ] Bump `mod_version`, rebuild **all** affected jars, stage into `dist/0.11.0/`.
- [ ] Dry-run `publish.ps1` first. The jar check will refuse any jar whose declared version or
      loader metadata disagrees with its row. Drop `-Only forge` — this release is four or five
      files, not one.
- [ ] After upload: confirm Fabric API is still a required dependency on both Fabric files on both
      stores, and remember Modrinth's project endpoint is **CDN-cached** — verify with a
      cache-buster or a successful write will look like a failure.

---

## What 0.11.0 is, in one paragraph

The release that catches the measurement base up with the shelf. Eleven roster mods had moved on,
four of them before 0.10.0 even shipped, and the drift had already cost something real: Hearth and
Harvest's cheese — the mod's flagship food — bridges on Forge 1.20.1 and not on 1.21.1, because the
two legs were reading different versions of it. Refreshing the jars fixes that, picks up Cultural
Delights' lemon, cooking oil and salt, and forces a re-derivation of the flour floors after
Kaleidoscope moved out of `c:flour`. It also closes the two places where the 1.21 and 1.20.1 legs
had been judging the same item by different rules, which is the kind of thing that is cheap to fix
in a regeneration release and expensive to explain in a bug report.
