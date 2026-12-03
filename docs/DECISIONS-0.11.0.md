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

## D1 — chocolate and cream families — IN

*(not yet started; see PLAN §Phase 4 D1 and docs/TAXONOMY.md. Two hazards already recorded and
must be honoured: `anvilcraft:cocoa_butter` is a plant fat and must not reach `c:foods/butter`;
`anvilcraft:oil` is machine oil and must never reach the wok tag.)*

## D2 — AnvilCraft onto the roster — IN

*(not yet started. Jars staged at `tools/work/anvilcraft-1106/`, both lines. Moves the mod count
24 → 25 in the summary, gallery 4's `FOOD_MOD_COUNT` and the mod list.)*

## D4 — version policy per leg — decided: **(a) latest per platform**

*(to be written into docs/FORGE-1201.md and both SOURCES.md; see PLAN §1.3.)*
