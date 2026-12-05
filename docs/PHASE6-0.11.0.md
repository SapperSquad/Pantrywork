# Phase 6 — copy, art, and the audit that found a payload bug (0.11.0)

Phase 5 ended with everything verified and nothing published. Phase 6 is the store pass: audit the
prose against the jars, write the changelog, refresh the art, publish. The audit is listed first in
`docs/PLAN-0.11.0.md` for a reason — the 0.8.0 pass found three claims that had been false on both
live pages since 0.1.0 — and this time it found a fourth, plus a defect in the payload itself.

**Nothing is uploaded.** Everything below is staged and verified; the upload needs an explicit go.

---

## 1. The audit found a payload bug, not just bad prose

### 1.1 What was wrong

`culturaldelights:cooking_oil` was missing from both hand-authored foreign-namespace oil tags.

| tag | role | had CD's oil? |
|---|---|---|
| `c:cookingoil` (generated) | Pam's shared oil name | **yes** |
| `c:olive_oils` (generated) | Croptopia's, and the **tightest oil floor in the project** | **yes** |
| `kaleidoscope_cookery:oil` (hand) | the wok checks it in code; **gates all 225 wok recipes** | **no** |
| `rusticdelight:cooking_oil` (hand) | 10 readers | **no** |

Cost cannot explain it. CD's oil recipe is byte-identical to Cook's Collection's —
`crafting_shapeless`, glass bottle + 4 `minecraft:sunflower` → 1 — and Cook's oil is already in both
hand tags, recorded in `docs/TAXONOMY.md` as "the dearest of the five". An item tied with the
dearest admitted member cannot fail a floor. The generator agreed independently: it admitted CD's
oil to `c:olive_oils`, which only the 4-sunflower recipe clears.

The Forge leg is correctly unaffected — `culturaldelights-0.16.7` ships **no cooking oil at all**,
so there was nothing to miss there. D4 again, not a fault.

### 1.2 How it got missed, which is the part worth keeping

It was a **planned item that was half-done**. `docs/PLAN-0.11.0.md:183`:

> `culturaldelights:cooking_oil` → now in `c:cooking_oil`. **This is the wok family** — the tag that
> gates all 225 of Kaleidoscope's wok recipes. Needs a cost **and a look at whether it joins the wok
> tag we write**.

The cost was derived (4 olive, `DECISIONS-0.11.0.md`). The second half never happened, and nothing
downstream could notice, because:

**Every guard in this project asks whether an entry that IS present is justified. None can ask
whether one is MISSING.** `AuditRoles.ps1` judges each route against a cost floor; `CheckNegatives.py`
looks for contradicted assertions; `VerifyReach.py` proves no bridge was lost. An absent entry
leaves nothing for any of them to inspect. The three hand-authored foreign-namespace tags are the
only part of the payload no generator refreshes, so they are the only place this can happen — and
`TAXONOMY.md:148` had recorded "Cultural Delights 0.18.1 — **no oil item of its own**", true when
written and falsified by 0.19.8.

That is the same shape as this release's hops fix one layer out: there an upstream *source*
assumption was falsified, here an upstream *member list* was. Two in one release is a pattern, not
bad luck.

### 1.3 The fix, and the new guard

Two lines, one per hand tag. Then `GenerateBridges.ps1 -Platform forge1201` re-mirrors the hand
layer into `src/generated/forge1201` (it rewrites that layer every run, so the Forge copies followed
automatically). Verdicts came back **21 GATE / 64 EXCLUDE / 25 rescued PASS** — identical to the
pre-fix baseline, which proves the generator is deterministic and nothing but the hand layer moved.
`git diff src/generated/forge1201` is exactly the two mirrored lines; the modern generated tree is
untouched.

`AuditRoles.ps1` went **682 → 684** routes judged, +2, with 44 GATE unchanged and all eight counters
at zero. So the two new entries were cost-checked like any other — the audit *does* cover these
tags; it simply cannot report an absence.

**`tools/CheckHandTags.py` is new.** For each hand-authored foreign-namespace tag it set-compares
membership against the generated `c:` family it mirrors, and fails on any gap that is not declared
in the file with a reason (the `KNOWN_ABSENT` pattern the Forge suite generator already uses). It is
**mutation-proven**: run against the payload as it stood before the fix, it names both missing
entries, points at the file to edit, and exits 1.

```
kaleidoscope_cookery/oil: MISSING culturaldelights:cooking_oil
    it is in the generated c:cookingoil but not in the hand-authored tag.
    the wok's own oil tag; gates 225 wok recipes.
```

`origins:meat` is tracked but deliberately **not** set-checked: it is a diet predicate, a role
judgment rather than a dialect mirror. The tool says so rather than silently skipping it, and it
also fails if a new hand-authored foreign tag appears that the table does not know about.

### 1.4 Re-verification

All five jars were rebuilt. An entry-level diff against the pre-fix cut shows **`+0 -0 ~2`** on each
— only the two oil tags changed, nothing added or removed, on all five legs.

| boot | result |
|---|---|
| dev full, Cultural Delights leg (11,077 recipes) | **`tagtest-kaleido` 207/0+5**, up from 203 — the four new assertions; feedback 204/0, pams 119/0, reverse 18/0, tagtest 14/0 |
| neo-1211 solo | neo26 5/0 + nofd 4/1 (the cake line, by design) |
| neo-1211 S6 | 39/0+5, unchanged |
| Forge solo | **50/0** |
| Forge compat | **348/0**, 32-error baseline, 0 naming us |

Log scans clean; the only `Couldn't load tag` lines are the documented Kaleidoscope-without-Quark
pair. The other twenty Phase 5 boots were **not** repeated, and the reason is stated rather than
assumed: the added id is Cultural Delights', CD cannot run on any of those harnesses, and the entry
is `required: false`, so no assertion on them can move. The static checks re-run against the
rebuilt jars confirm it — `CheckNegatives` 0 of 362, `--predict` ALL CLEAN, `CheckReleaseJars`
ALL CLEAN.

The new assertions live in `tagtest-kaleido.txt` because **Cultural Delights cannot boot the release
harness** (floor 21.1.247 against a deliberate 21.1.241 pin), which is the established treatment for
gates the release harnesses cannot reach. Note the related constraint recorded in that suite: CD
0.19.8 declares Cook's Collection `incompatible`, so the two are proved on separate dev boots.

---

## 2. The prose audit

### 2.1 A fourth claim that was false when published

> "74 of those mods' own dialect tags gain the other mods' equivalent items **(84 tag files in all,
> the other ten being canonical `c:foods/*` leaves…)**"

The **dialect half was measured correctly every time** — 72 at 0.8.0 and 74 at 0.9.0 match the jars
exactly, under the definition "dialect tag files carrying at least one concrete item id". The
parenthetical is arithmetic: 74 + 10. No shipped jar has ever matched it.

| | 0.1.0 | 0.7.0 | 0.8.0 | 0.9.0 | 0.11.0 |
|---|---|---|---|---|---|
| `c:` tag files, **claimed** | — | — | 82 | 84 | — |
| `c:` tag files, **actual** | 49 | 103 | **111** | **113** | **111** |
| dialect, with items (the claimed number) | 24 | 68 | **72** ✓ | **74** ✓ | **70** |
| canonical `c:foods/*` files | 22 | 31 | 35 | 35 | **36** |

It entered at 0.8.0 (`ba50e0b`), which replaced a bare dialect count with a total it invented, and
0.9.0's own store-copy audit (`0d62935`) maintained it as +2/+2 without re-measuring the
parenthetical. **A number maintained by incrementing is not a measured number.** The replacement
states the shape with all three figures measured and re-derivable: 111 `c:` tags, 75 dialect (70 of
them carrying other mods' items), 36 canonical.

### 2.2 Eleven stale numbers, re-measured

| claim | was | now |
|---|---|---|
| roster (summary, description, art) | twenty-four | **twenty-five** |
| dialect tags gaining items | 74 | **70** |
| 1.20.1 roster | 21 of 24 | **22 of 25** |
| conditional swaps dropped on 1.20.1 | 19 | **21** |
| doughs unified with Farm & Charm | six / two | **seven** / two |
| H&H blueberry readers | five | **seven** |
| Forge compat assertions | 338 across 83 tags | **348 across 84** |
| Forge upstream error baseline | 31 | **32** |
| roster mods in the Forge compat boot | 16 | **20** |
| conditions proven both ways | thirteen of fourteen | **fourteen of fourteen** |
| Refurbished Furniture | never named for its author | **MrCrayfish's Furniture Mod: Refurbished** |

The "19 dropped swaps" figure deserves a note: it was **right** under its own definition, the Forge
generator's GATE verdict count (19 at 0.10.0, 21 now). An independent measurement — gated
(tag, item) pairs on modern that are absent from the Forge jar — gives 38 then and 40 now, which is
a different and equally valid count of the same thing. The generator's number is kept because it is
the one a tool prints.

### 2.3 Verified unchanged — left alone deliberately

- **225 wok recipes** is exact on Kaleidoscope Cookery **1.7.0**: 198 `pot` + 27 `flex_pot`, the
  same split `tools/work/HANDOFF-0.8.0.md` recorded. The mod moved 1.6.0 → 1.7.0 this release and
  the number did not.
- Croptopia's **three** blueberry readers.
- The summary is **247 characters** with "twenty-five" (limit 256) — "twenty-four" is the same
  length, so it did not move.
- All five `PantryworkTagKeys` names still resolve. `BUTTER` is `c:foods/butter`, a source tag
  upstream defines — **not** the `c:butter` D3 deleted. Checked because that deletion made the API
  claim worth re-reading.

### 2.4 One claim retired rather than updated

The Forge section said "seven spellings of cheese, seven of milk, four of onion". The 1.20.1 jars
were refreshed this release, and the original measurement's definition is not recorded — counting
every `forge:` path containing the word gives 9 / 10 / 12, which plainly includes dish tags like
`cheeseburgers` and `onion_rings`, so it is not the definition that produced 7 / 7 / 4. Rather than
publish a number that cannot be reproduced, the sentence now makes the same point with a claim that
was measured here: Hearth and Harvest files its cheese in `forge:foods/cheese`, which **nothing else
on 1.20.1 defines or reads** — its own 8 recipes are the only readers.

---

## 3. Art

`java tools/GenPromo.java` regenerates six images; **only `gallery-4-supported-mods.png` changed**
(CE7A4FD8 → **2ECD7BA9**), which is both the expected outcome and a re-proof that the generator is
deterministic. Gallery 1 still hashes 33EEC10C, the value recorded back at 0.8.0.

Three changes were needed and one guard fired:

- `FOOD_MOD_COUNT` 24 → 25, `NUMBER_WORDS` extended, AnvilCraft added with `C_ANVIL` and its flour
  texture (`tools/work/tex/anvilcraft__flour.png`, extracted this pass). The flour is the icon
  because it is the most valuable thing the mod brings: `c:flour`, 94 readers.
- The grid moved from rows of **8 to rows of 9** (9/9/7). 25 items at 8 per row starts a fourth row
  that overflows the 900px canvas — exactly the overflow the `lowestLabel` guard exists to catch.
  Pitch tightened 182 → 172 so a full row keeps 66px gutters rather than 26; at 26 a wide label,
  being centered on its slot, would have been clipped off the canvas edge.
- **`fitOrFail` stopped the render**: "Oh The Biomes" measures 155px against the new 152px column.
  Fixed by taking the label font 22 → 21pt, which is cheaper than widening the pitch back. The guard
  working is the reason this was caught at build time rather than in a published image.
- **The label is "MrCrayfish's Furniture", not the full name.** The wrapper splits at one space into
  two lines; the jar's full `displayName` needs three at any readable size. The full name is in the
  description, where it belongs. What the audit item actually required was that "MrCrayfish" appear
  *somewhere* on a page with 784 comments, and it now appears in both places.

### 3.1 A stale asset found on CurseForge

The kit's plan table recorded the banner as `6464C0DC`; the file has hashed **`1F1466B4`** since
commit `cb8620e`, which regenerated it at 0.10.0 because the old banner read "NeoForge & Fabric" on
the release that shipped a Forge file. That commit's own notes say "the new banner is live on
Modrinth, old card deleted" — **and stop there.**

So CurseForge still serves a banner claiming two loaders, on a project whose Forge 1.20.1 file has
passed 673 downloads. That is a false claim on a live page, found a release and a half late, by a
hash in a table rather than by anything automatic. The blockers list now carries it: CurseForge gets
**two** images this pass, gallery 4 and the banner.

---

## 4. State

| | |
|---|---|
| `tools/changelog-current.md` | 0.11.0 body written; 0.10.0's moved to `tools/changelog-0.10.0.md` |
| `CHANGELOG.md` | 0.11.0 entry added |
| `PUBLISHING.md` | head, file table, summary, description, Forge section, verification record, gallery plan and blockers all updated for a five-file release |
| `promo/` | gallery 4 regenerated; the other five byte-identical |
| `dist/0.11.0/` | five jars, rebuilt after the oil fix, `CheckReleaseJars` ALL CLEAN |
| static sweep | `CheckReleaseJars` / `CheckHandTags` / `--predict` / `--harnesses` ALL CLEAN, `CheckNegatives` 0 of 362, probes clean (5 declared canaries) |
| `publish.ps1 -DryRun` | clean on all five legs; Fabric API resolves on **exactly** the two Fabric files; the `CURSEFORGE_PROJECT_ID` warning is the documented env-var collision and must not be "fixed" |

---

## 5. PUBLISHED, 2026-12-04

| | Modrinth | CurseForge |
|---|---|---|
| five files | **done** — 34 versions now; every SHA-1 read back and matched against `dist/0.11.0` | **done** — all five auto-tagged with the right MC versions and loaders, sitting in the normal *Under Review* queue |
| Fabric API relation | **required** on exactly the two Fabric files, absent on the other three | sent with each Fabric upload by `publish.ps1` |
| summary | **done**, 247 chars, read back identical | **done**, reads twenty-five |
| description | **done**, PATCHed and read back **byte-identical** to the kit | **done**, replaced and verified after a reload; public page serves it |
| gallery 4 | **done** — new card featured, old one deleted, five images | **done** — uploaded by hand, caption set from here |
| banner | already correct since 0.10.0 | **done** — the two-loader claim is closed |
| source link | already correct | **fixed** — was "not publicly available" |

**The pre-write diff is worth keeping as a practice.** Before touching Modrinth, the live body was
pulled and diffed against the kit: every hunk was one of this release's intended changes and
nothing else, so no drift had accumulated since 0.10.0. That is a cheap check that turns "I hope
the page was clean" into a fact.

### 5.1 Two CurseForge drifts, found only because the same check ran there

**A whole paragraph had been missing since 0.10.0.** Marker-checking the *old* copy against CF
showed three strings absent that were present on Modrinth — all from the Forge verification
paragraph. CF's "Verified, not assumed" section ran its opening paragraph straight into the closer:
the entire Forge 1.20.1 paragraph (the 50 / 338 / 83 / 31 numbers) was never there. 0.10.0's notes
say its description was "saved and verified after a reload", so the save worked and the *content*
was short — a surgical edit that added the release's changed lines and missed a whole new one.

This is the argument against "edit CurseForge surgically" as a blanket rule. The rule exists
because CF stores the body unwrapped and pasting the wrapped kit reflows all 41 paragraphs, hiding
the diff. The better answer is to **generate CF's own shape** — `ExtractStoreCopy.py
--description --unwrapped` — and replace the whole body. Then the diff stays small *and* a gap
cannot survive. Proven safe: wrapped and unwrapped are identical block-for-block, 26 blocks each.

**The Source tab said "The source code is not publicly available"** while Modrinth linked
`github.com/SapperSquad/Pantrywork` (public, HTTP 200). The same drift was recorded on Coinkeep in
October; it had reached this project too. Now GitHub + `SapperSquad/Pantrywork`.

### 5.2 The recorded browser technique had gone stale

**CurseForge replaced react-mde with TipTap/ProseMirror.** There are no `<textarea>` elements on
the Description tab at all now. The working method, and the MUI, hashing and encoding traps that go
with it, are written up in `PUBLISHING.md` under "How the stores were actually driven at 0.11.0".
The headline ones:

- **CF re-encodes uploaded images**, so a live image's SHA-1 never matches `promo/`. The banner came
  back 85,242 bytes against our 250,879. Identify a live image by downloading it and *looking* at
  it — which is how the two-loader banner was confirmed rather than assumed.
- **PS 5.1 `Invoke-RestMethod` decodes Modrinth's JSON as Latin-1**, so a correct page reads back
  as mangled em-dashes and emoji. The first live-vs-kit diff this pass was pure encoding noise
  until it was re-fetched with Python. The same trap corrupted a summary piped through a console,
  which is why `ExtractStoreCopy.py` writes with `-o`.

### 5.3 The CurseForge images, and the captions nobody would have checked

SapperSquad uploaded both by hand — still the only part of either store that needs a person.
Both replaced in place (new attachment ids `2335/694` and `2335/695`, five images total, no stale
card left behind), and each was downloaded from the CDN and **looked at** rather than hashed,
because CF re-encodes on upload. Gallery 4 reads "Twenty-five mods bridged". The banner now reads
**"The food-mod interop layer - NeoForge, Fabric & Forge"**, closing a claim that had been false on
that page since 0.10.0, by then on a project whose Forge 1.20.1 file had reached **757** downloads.

**The captions then needed fixing, which is the part worth recording.** They came up as "25 mods"
and "Banner" against Modrinth's "Twenty-five mods bridged" and "One cheese. Every recipe." —
accurate, but live cross-store drift of exactly the kind the mirror rule exists to prevent, and
invisible unless someone compares the two pages. Both were corrected from here and verified after a
reload; all five captions now match on both stores.

Mechanics, since the recorded ones had moved again: the editor opens on the image you clicked (not
at 1/N as in October) and pages with the circular arrows; the Title input's reported bounding-box
centre is **off by about 22px**, which swallowed two clicks and a typed title before being caught,
so click and then assert `document.activeElement` before typing; select with `ctrl+End` then
`ctrl+shift+Home`, never `ctrl+a` (**reversed the next day - see section 6**); **Apply needs the button's own `.click()` from JS**, after which
it reports "Edit successful" and deliberately leaves the dialog open.

### 5.4 Still owed

Nothing. Both stores are complete and verified, public pages included.
*(As of 2026-12-04. Two numbers in the changelog turned out to be wrong the next day -
see section 6.)*

---

## 6. A correction pass the next day, 2026-12-05

Two numbers in the changelog above were wrong, and both had shipped: `c:flour` readers given as
**292** when the measured figure is **94**, and the chocolate family's **61** recipes when it is
**32**. Neither was ever a measurement. They were caught while scoping the `c:flours/wheat` work,
by writing `tools/CountReaders.py` with a stated definition and validating it first against
`c:cream` (36) and `c:chocolatebar` (27), both of which reproduce exactly, per-mod split included.
The store **description** never carried either number; the **changelog** carried both, on ten live
pages.

### 6.1 The API route was gone

`MODRINTH_TOKEN` now answers `401 invalid_credentials` on every endpoint including `GET /v2/user`
- one day after the same token uploaded five files and PATCHed the description, so it is expired
or rotated rather than unscoped. Both stores were therefore driven by browser. The full technique,
and the three traps below, are written up in `PUBLISHING.md` under "Correcting a published
changelog".

### 6.2 The recorded selection technique had gone stale AGAIN, on both stores

`ctrl+End` then `ctrl+shift+Home` - the 0.11.0 technique, recorded in section 5.3 above - no
longer selects the document on either store, and fails with no error:

| store | editor | what the paste actually did |
|---|---|---|
| Modrinth | CodeMirror 6, markdown | under-selected: a **16,755-char hybrid**, 66 lines for 42, old `**61**` still present |
| CurseForge | TipTap/ProseMirror | selected nothing: **appended**, 52 paragraphs for 26, `292` and `94` both present |

`ctrl+a` works on both and scopes to the focused editor. That was proven, not assumed: `ctrl+a`
then `ctrl+c` in the Modrinth editor copied out exactly that editor's document and nothing of the
page around it.

### 6.3 Both failures were caught before saving, by not trusting the DOM

CodeMirror 6 virtualises: `.cm-content` reported 1,281 characters of `innerText` for a
10,296-character document, and a scroll-and-collect sweep still came back wrong. Copying the
document out and diffing it locally is the only honest read, and it is what caught the hybrid.
ProseMirror does not virtualise, so there a normalised SHA-1 of `innerText` is enough - every
CurseForge file was hashed to `0c841b9d...` before Submit.

### 6.4 Verified

| | result |
|---|---|
| Modrinth, 5 versions | **byte-identical** to `tools/changelog-current.md` via the public API |
| CurseForge, 5 files | all five hashed identical pre-Submit; public pages read back corrected |
| CF render unchanged | an edited file and an untouched one both show **41** `<strong>` and no literal asterisks |
| repo copies | `PUBLISHING.md` changelog head (61 -> 32) and the `DECISIONS` reader table (34 -> 5) |

**CurseForge re-serializes markdown** through its rich editor - `*is*` returns as `_is_`, `- item`
as `*   item`, fourteen of twenty-six lines, +20 characters - so a CF changelog cannot be diffed
byte-for-byte against the kit after one round trip. The render is unchanged, so compare the
rendered page.

**One page lagged.** `www.curseforge.com` kept serving `292` on the Forge 1.20.1 file for a quarter
of an hour after the save, and `?cb=` does not bust it; `legacy.curseforge.com` served the
corrected text immediately, which is how the save was proven real. That page was also the only one
loaded on `www` *before* its edit, as an untouched control - which is what warmed the stale entry.
Read the public page after the edit, not before.
