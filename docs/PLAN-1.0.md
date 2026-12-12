# Pantrywork 1.0 — what the number should buy

Drafted 2026-12-08, the day 0.12.0 finished publishing.

## SCOPED, 2026-12-08 (SapperSquad)

- **All five pillars are in scope.** A (freeze the contract), B (coverage ledger),
  C (reach), D (content: chocolate, cream, fruit role, Concoction!), E (machine-derived
  numbers). The largest release in the project's history.
- **Forge 1.20.1 keeps being carried** as a first-class leg through 1.x. The cost is known
  and already paid. Every payload item below is therefore **two legs, not one**, and the
  standing rule applies: *a fact measured from one leg's jar is a fact about that jar, not
  about the mod.*
- Version is **1.0.0**. `mod_version` in gradle.properties, and the five published
  `suffix` values in `publish.ps1` do not change.

The phase plan and its dependency reasoning are at the end of this file. The pillar
arguments below are the record of why each one is in.

## The premise

0.1.0 shipped 2026-07-20. Twelve releases in twenty weeks, 39 Modrinth versions, 13,661
Modrinth downloads. The payload has not had a *functional* regression in that time: every
release's defects have been **claims that were false** or **entries that were missing**, never
entries that were wrong. That is the shape of a project whose engine works and whose
bookkeeping is the weak side.

So 1.0 is not "add more mods". The roster is 25 / 12 / 22 across three payloads and the next
mod is a linear increment of work already proven. **1.0 is the release that makes the contract
stable and the coverage honest**, and it is the only release where the breaking half of that is
free.

## Pillar A — Freeze the public contract (the only breaking window you get)

Pack makers and modders can reference four surfaces:

| surface | who reads it | frozen today? |
|---|---|---|
| `pantrywork:food_component/*` (role axis) | pack/mod recipes | stable since 0.1.0 by accident, not promise |
| `pantrywork:bridged/*` (forward-sanitized enumerations) | our own payload, and anyone else | names have moved — `bridged/raw_fishes` kept its name at 0.9.0 **only because eight suites assert it** |
| `pantrywork:gated/<mods>_or_<mods>/c/<tag>` | gate-aware packs, and every gates suite | **not stable, and known fragile** |
| `PantryworkTagKeys` | compile-time modder use | shipped since launch, never versioned |

The gate ids are the live problem, and CLAUDE.md already states the design call without making
it: *"If a gate ever legitimately needs 5+ rescuers, the fix is to shorten the gate key scheme,
which changes tag ids pack makers can reference — a design call, not a mechanical one."* Today
the longest generated path is 216 chars against Windows' 260, so there are **44 chars of
headroom** and a fifth rescuer on `c:flour` already broke `-SelfTest` once.

Two further facts that make this a 1.0 item rather than a someday item:

- 0.11.0 paid for an **expensive gate re-cut** because the overlays renumbered. 0.12.0 was
  cheap precisely because `pantrywork_gate_1..9` did *not* move. That cost is going to recur,
  and every time it does it is a silent break for anyone referencing a gate tag.
- The directory names are already numbered to dodge MAX_PATH, so the id and the directory have
  **different** naming schemes. That is a seam nobody has had to explain to a third party yet.

**What 1.0 would do:** pick the final gate-key scheme, re-cut once, write a compatibility
promise into the store copy and the README (which ids are API, which are internal, what may
move in a 1.x), and add a guard that fails the build if a published id changes without the
promise being edited.

## Pillar B — Close the "missing entry" blind spot for real

This is the project's one recurring structural defect, and it has now been named in four
separate releases:

| release | what was missing | what should have caught it |
|---|---|---|
| 0.9.0 | `rawtofishitem` had a judgment naming it and **no cost row**; a tag `default: 1` let it pass in silence | nothing — a default fails OPEN, the only place in the cost model that does |
| 0.11.0 | `culturaldelights:cooking_oil` absent from the hand-authored wok tag while the generator bridged it correctly | nothing, until `CheckHandTags.py` was written for it |
| 0.12.0 | KC's flour sat in **no bridged tag at all** for a whole release | nothing — `--predict` was ALL CLEAN *because* the entries were asserted nowhere |
| standing | chocolate, cream and fruit-role are unbridged on every platform | a doc paragraph |

CLAUDE.md states the root cause in one sentence: **"Every other guard asks whether an entry
that IS present is justified; none can ask whether one is MISSING, because an absence leaves
nothing to inspect."** `CheckHandTags.py` solved it for exactly three tags by requiring every
gap to be *declared with a reason*.

**What 1.0 would do:** generalize that from 3 tags to the whole payload — a **coverage ledger**.
Enumerate every food item in every scanned jar on every leg, and bucket each one:

1. bridged (reaches a canonical tag through us), or
2. deliberately excluded, with the cost-floor verdict or judgment that excludes it, or
3. upstream-only, with the reason it is not ours to route

...and fail the build on an item in none of the three. That turns every future gap from
"nobody noticed for a release" into "the generator stopped." It is the single highest-value
engineering item on this list, and it is the one that actually deserves the 1.0 badge.

## Pillar C — Reach, chosen deliberately instead of by inheritance

Measured from Modrinth, 2026-12-08:

| loader | downloads | share | MC versions tagged |
|---|---|---|---|
| Fabric | 7,736 | 57% | 1.21.1–1.21.11 **and** 26.1.2 / 26.2 |
| NeoForge | 5,499 | 40% | **1.21.1 alone**, and 26.1.2 / 26.2 |
| Forge | 426 | 3% | 1.20.1 |

The single most-downloaded file in the project is **`0.8.0+mc26-fabric`, 2,368** — the 26.x
Fabric leg outruns everything else. And both 26.x legs are tagged on **2 of the 6 live 26.x
releases**: Modrinth currently lists 26.1, 26.1.1, 26.1.2, 26.2, **26.3 and 26.4**, and we
carry two of them. That is the sharpest reach finding here: the best-performing file in the
project is tagged on a third of its own version line.

Three questions, each answerable with a boot rather than an opinion:

1. **Does the NeoForge 1.21.1 payload work on 1.21.2–1.21.11?** `neo_version_range=[21.1.0,)`
   already *permits* it; the stores say 1.21.1 only. Fabric is broad-tagged on the same
   evidence standard (booted on three, tagged on eleven). Either NeoForge should match that
   standard or the Fabric breadth should be defended — right now the two legs apply different
   rules to the same question. Second-biggest loader, ten version tags at stake.
2. **26.3 / 26.4 on both 26.x legs.** Needs a harness per version, and the 26.x roster is 12
   mods, so the compat surface is small. Cheapest real reach on the board.
3. ~~Is Forge 1.20.1 worth carrying into 1.x?~~ **DECIDED 2026-12-08: it keeps being carried.**
   It costs a whole second payload generation, its own harness, its own 50/358 suites, its own
   `platformFloors` table and a 32-error baseline, and it returns 3% of Modrinth downloads — but
   757 on the CurseForge file, and 1.20.1 packs are long-lived. The consequence to hold onto:
   **every content item in Pillar D has to be bridged in `forge:` spellings too**, and
   `docs/TAXONOMY.md` already has the 1.20.1 chocolate table ready for it.

Near-free adjacency: the Fabric jars declare `fabric.mod.json`, so a **Quilt** loader tag costs
a tag and a boot.

## Pillar D — Content: close the three gaps that are already written up

Not strictly needed for 1.0, but these are the only *known* holes in the thing the mod claims
to do, and shipping 1.0 with a documented hole in the headline feature is odd.

- **Chocolate.** "The cheese problem untouched" — four roster mods ship chocolate under four
  tags with **zero** references between them. Hazard already measured:
  `anvilcraft:cocoa_butter` is a plant fat and must not reach `c:foods/butter`.
- **Cream.** Thinner but real: Pam's `cream/cream`, AnvilCraft's `cream`, nothing joins them.
- **Fruit has no role.** `c:foods/fruit` is identity-bridged and maps to no role tag, because
  `garnish` is deliberately savory. Croptopia's ~40 fruits and Vinery's grapes are roleless.
  This is an open *design* decision, pinned by an assertion in the Let's Do suite — widening
  `garnish` or adding a `fruit` role both change a shipped mod's semantics.
- **Concoction!** — parked in `tools/work/jars-eval/`, outside every scan path, pending a
  decision. `docs/CONCOCTION-REPORT.md` says the valuable half of the player's complaint is
  exactly what Pantrywork does; the recipe half is unfixable (591 exact-item slots vs 315 tag
  reads).
- **Matcha Flavored** — compat request, still unresolved, needs a CurseForge lookup.

## Pillar E — Make every shipped number machine-derived

"A count that lives in prose cannot be checked" is 0.12.0's lesson, and it has already cost
four claims that were false when published: `c:flour` 292 vs 94, `c:chocolates` 34 vs 5, "84
tag files" (arithmetic that never described any jar), and "Farmer's Delight has cheese" (live
on both pages from 0.1.0 to 0.8.0).

`CountReaders.py` and `ExtractStoreCopy.py` exist. What does not exist is the link between
them: **one figure in the store copy still has no derivation anywhere in the repo — the "70
reverse bridges".**

**What 1.0 would do:** have the generator emit a facts file (roster counts per leg, tag-file
counts, reader counts, reverse-bridge count, gate count), and have `ExtractStoreCopy.py` refuse
to emit store copy whose numbers disagree with it. Then the store-copy audit stops being a
human reading prose against jars once a release.

## Housekeeping this cycle should absorb

Each of these is already written up as "wants its own pass", and a 1.0 cycle is where they
belong rather than wedged into a feature release:

- `platformFloors.forge1201.items` still carries three now-redundant entries; removing them
  must be proven against a byte-identical Forge payload.
- **Cloth Config is required by nothing** in the modern jar set since Fish of Thieves moved to
  YACL. Dropping it is a jar-set change needing its own regeneration pass.
- `dist/0.10.0/` only ever got the forge jar; the three 1.21.x/26.x jars were never staged.
- Four CurseForge comments are owed replies — three asked for things that have already shipped.
- CurseForge gallery uploads still need a human (no `input[type=file]` in the Add media dialog,
  three releases running). Worth one attempt at a different route before 1.0, since a 1.0 will
  almost certainly move gallery art.

## The phase plan, and why this order

All five pillars are in. The ordering is not a preference — three of the dependencies are hard,
and getting them backwards is exactly what made the 0.11.0 gate re-cut expensive.

**The three hard constraints:**

1. **The gate re-cut (A) must come after every payload change (C and D).** Adding a chocolate
   bridge or a new scanned jar can create a gate, and a new gate renumbers overlays. Freezing
   the ids first and then adding content breaks the freeze in the same release.
2. **Jar-set and reach changes (C) must come before payload generation (D).** The generator
   fail-closes on an undeclared floor, so a new jar or a new leg changes costs, floors and
   gates. Settle which jars are scanned before deriving anything from them.
3. **E can only be finished last.** Every number it checks — roster counts, tag-file counts,
   reader counts, the reverse-bridge count — only settles after C, D and A have moved.

### Phase 1 — The coverage ledger, report-only (Pillar B)

Build it **first**, and run it before changing any payload. Two reasons, and the second is the
important one:

- It is the capstone guard, and writing it against a payload that is *already shipped and
  verified* means any disagreement it reports is a real finding, not noise from work in flight.
- **It produces the authoritative gap list, which is the input to Phase 3.** "Chocolate, cream
  and fruit-role" is the list of gaps someone happened to write down. The ledger enumerates
  every food item in every jar on both legs and buckets each as bridged / excluded-with-reason /
  upstream-only. That list may well be longer than three, and Phase 3 should be scoped from the
  measurement rather than from the three we know about.

Report-only to start, then fail-closed once the declared-gap table is complete. Mutation-prove
it the way `CheckHandTags.py` was mutation-proven against the pre-fix payload — a guard that has
never been shown to fail is not known to work.

### Phase 2 — Reach and the jar matrix (Pillar C)

Settle the shape of the release before generating from it:

- **26.3 and 26.4 on both 26.x legs.** The cheapest real reach on the board, and the 26.x roster
  is only 12 mods. Needs a harness per version.
- **The NeoForge version-breadth question**, answered by boot rather than opinion: does the
  1.21.1 payload work on 1.21.2–1.21.11, and do the roster mods even exist there? Whatever the
  answer, the two legs must end up applying the *same* evidence standard — the current split
  (Fabric booted on three and tagged on eleven, NeoForge tagged on one) is not defensible as it
  stands.
- **Quilt tag** on the Fabric files — a tag and a boot.
- Fold in the two jar-set debts here, since they are jar-set changes and this is the jar-set
  phase: **drop Cloth Config** (required by nothing since Fish of Thieves moved to YACL) and
  the **`platformFloors.forge1201` cleanup** (must be proven against a byte-identical Forge
  payload, which is only possible *before* Phase 3 moves that payload).

### Phase 3 — Content (Pillar D), scoped from Phase 1's ledger

Both legs, `c:` and `forge:` spellings. Known members:

- **Chocolate** — four mods, four tags, zero references. Respect the measured hazards:
  `anvilcraft:cocoa_butter` is a plant fat and must not reach `c:foods/butter`; `anvilcraft:oil`
  is machine oil and must never reach the wok tag. Pam's cocoa *powder* is a different cost from
  a bar.
- **Cream** — Pam's `cream/cream` plus AnvilCraft's `cream`, nothing joins them. Food Extended's
  silken tofu in `cream/silkentofu` is its own call and stays.
- **Concoction!** — un-park `tools/work/jars-eval/`, take the valuable half (the dialect tags it
  is missing from), and state plainly in the release notes that the recipe half is unfixable:
  591 exact-item ingredient slots against 315 tag reads.
- **Matcha Flavored** — resolve the request; needs a CurseForge lookup.
- **The fruit role is an open design call and is yours, not mine.** Widening `garnish` (today
  deliberately the savory pool) or adding a `fruit` role both change a shipped mod's semantics
  for every pack already depending on it. It is pinned by an assertion in the Let's Do suite, so
  whichever way it goes, that assertion moves. My recommendation: **add a `fruit` role rather
  than widen `garnish`** — widening silently changes what existing recipes match, adding does
  not. Flagging it now, to be answered before this phase starts.

### Phase 4 — Freeze the contract (Pillar A), once the payload is final

- Pick the final gate-key scheme, with the 44-char MAX_PATH headroom and the 5-rescuer case as
  the design constraints, and re-cut **once**.
- **THE SCHEME MUST BE STABLE UNDER ROSTER GROWTH. This is a hard constraint, found
  2026-12-11 while reading the CurseForge comments, and it rules out what we do today.**
  `pantrywork_gate_<n>` is sequentially numbered, so adding one mod that creates one gate
  renumbers every overlay after it. 0.11.0 paid that bill once. If the published ids are frozen
  at 1.0 and the numbering stays sequential, then **no mod can ever be added in 1.x without
  breaking the freeze** — and the comment thread is proof that roster requests never stop
  (five more arrived in one comment, and four of the twelve comments on the page are roster
  asks). The final scheme has to derive each key from its own content — the rescuer set, or a
  hash of it — so that a new gate is a new id and never a renaming of an existing one. Decide
  this *as* the freeze, not after it.
- Write the compatibility promise — which ids are API, which are internal, what may move inside
  1.x — into the README and the store copy.
- Add the guard that fails the build when a published id changes without that promise being
  edited. Same shape as every other guard here: make the break loud instead of silent.

### Phase 5 — The facts file (Pillar E)

Generator emits roster counts per leg, tag-file counts, reader counts, gate count and the
reverse-bridge count; `ExtractStoreCopy.py` refuses to emit store copy whose numbers disagree.
**This is where "70 reverse bridges" finally gets a derivation**, and where the store-copy audit
stops being a human reading prose against jars once a release.

### Phase 6 — Verification, docs and publish

The full matrix on both legs, plus the debts that are not payload work: `dist/0.10.0`'s three
missing jars, the four owed CurseForge comments, and one honest attempt at a scriptable route for
CurseForge gallery uploads before a release that will certainly move gallery art (roster counts
change in Phase 2 and 3, and `FOOD_MOD_COUNT` is baked into gallery 4).

And the two standing rules that have each been broken once: `tools/changelog-current.md` is a
**different document** from `CHANGELOG.md` and is the one players read — check `head -1` names
the version being published — and every Modrinth change lands on CurseForge in the same pass.

## Appendix — the 0.13.0 question (raised 2026-12-11)

SapperSquad: *"maybe do another .13 before the 1.0 rolls out."* The argument for it is the
dependency logic above, read backwards: roster additions create gates, gates must settle before
the Phase 4 freeze, and 1.0 is already the largest release in the project's history. A 0.13.0
that is **nothing but roster growth** takes the five live player requests off the board using the
exact pattern 0.8.0 and 0.9.0 already proved, and leaves 1.0 to be about the contract and the
guards.

The ask is one comment from **GudwigVonBalda, 2026-12-10**, listing five mods. Measured the same
day, before any of it was believed:

| requested | downloads | loaders | versions on our legs | verdict |
|---|---|---|---|---|
| **My Nether's Delight** + **Refabricated** | 5.57M + 1.76M | Forge, NeoForge / Fabric | 1.20.1, 1.21.1, 1.21.11, 26.1.2, 26.2, **26.3, 26.4** | **The standout.** Biggest of the five and the only one that covers *every* leg we ship, Forge included |
| **Delightful** | 3.82M | Forge, NeoForge | **1.20.1 only** — no 1.21.1 build exists | A **Forge-leg-only** addition, which is newly worth having now that the Forge leg is staying |
| **Twilight Forest — Dungeons & Villages** | 852K | all three | 1.20.1, 1.21.1, 26.1.2 | Odd one out: categories are adventure / worldgen / equipment, **not food**. Same shape as AnvilCraft — a big mod with a food corner. Needs its own measurement pass before a yes |
| **Hearty Delight** | **266**, CurseForge-only | Fabric | **26.3 only** (published 2026-12-06) | 60 FD dishes, brand new. **Blocked on Pillar C**: we do not tag 26.3, so today the bridge cannot even be installed beside it |
| **Toasty's Stardew Delight** | **68** | NeoForge | 1.21.1 | Honest answer: 68 downloads. Cheap if it tags well, but it earns no roster slot on reach |

Two consequences worth carrying into the scoping call:

- **Hearty Delight makes the 26.3 tag a prerequisite, not a nicety.** Pillar C's cheapest item
  turns out to gate a content request, which argues for doing the 26.3/26.4 harnesses in 0.13.0
  rather than waiting for 1.0.
- **Four of the twelve comments ask for something that already ships.** MrCrayfish's Refurbished
  (since 0.7.0), the other Pam's modules (0.9.0) and Forge 1.20.1 twice (0.10.0). That is not a
  compat gap, it is a **discoverability gap in the store copy** — people cannot tell from the
  page what is already in the roster. It belongs with Pillar E.
