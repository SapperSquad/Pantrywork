# Decisions, 0.12.0

The first change of this release is the open finding 0.11.0 shipped rather than hid:
`docs/PHASE5-0.11.0.md` §4, *"`c:flours/wheat` is bridged in neither direction"*.

---

## D1. `c:flours/wheat`, both halves

Kaleidoscope Cookery 1.7.0 moved its flour out of `c:flour` into the two-level leaf
`c:flours/wheat`, which the generator did not source. From 0.11.0, therefore:

- **KC's flour sat in no Pantrywork-bridged tag at all** — it reached none of `c:flour` (94
  readers), `c:flours` (3) or `c:foods/flour` (2).
- **No other mod's flour reached the leaf**, which five recipes read (Create 3, KC 2).

### D1a. Half one: source the leaf

Adding the wheat leaves as discovery **sources** cannot tighten anything — floors are declared
per emit target from that target's own definers, and KC defines none of the three shipped
targets. Hand-predicted before generating; the generator agreed on every line.

| target | strictest floor | verdict |
|---|---|---|
| `c:flours` | create ⅔, F&C ¼, H&H ½ | **ungated** |
| `c:foods/flour` | anvilcraft ⅔ | **ungated** |
| `c:flour` | croptopia 2, Pam's 1, BF ½, F&C ¼ | **GATED** (3 rescuers) |

**The first cut of this missed the Forge leg, and how it missed is the lesson.** The legs spell
the leaf differently — modern KC uses `c:flour`**`s`**`/wheat`, 1.20.1 KC uses
`forge:flour/wheat`, singular. Sourcing only the plural path fixed modern and left 1.20.1 exactly
as broken, and the Forge payload diff came back **empty**, which reads as "correctly unaffected"
and was really the bug surviving untouched. Both leaves are named now; each is a no-op on the leg
that does not use it, so naming both is free.

### D1b. Half two: emit into the leaf, and why it needed its own category

The `flour` category emits its whole union, and **that union is not uniformly wheat**: Pam's
`flouritem` is "1 `c:flour_plants`" (potato, apple, acorn and twenty more), Croptopia's is "2
flourable grain", Bountiful Fares' is "1 wheat **or maize**". Emitting that union into a wheat
leaf would assert something false.

**The cost floor cannot catch it**, and this is the point worth keeping: Croptopia's flour costs
2 and Pam's 1 against the leaf's strictest floor of 1, so both are *dearer* than the bar and
would sail straight through. Price is not identity.

So half two is a separate, narrow category whose **sources are the two wheat leaves themselves**.
Its union is therefore the identity filter — upstream has already curated these tags to wheat,
and every member is provably wheat by its own recipe:

| item | recipe | cost (wheat) |
|---|---|---|
| `create:wheat_flour` | milling wheat | ⅔ |
| `hearthandharvest:flour` | cutting board, 1 wheat → 2 | ½ |
| `kaleidoscope_cookery:flour` | millstone, 1 wheat → 1 | 1 |
| `anvilcraft:flour` | `item_crush` of `#c:crops/wheat` | ⅔ |
| `refurbished_furniture:wheat_flour` | bowl + 3 wheat + sea salt | 3.35 |

Hearth and Harvest draws the line for us in its own files: **flour goes in the leaf, corn_meal
stays in the parent `c:flours`.** That is upstream curation doing the work a denylist would
otherwise have to, and it is why this design is possible at all — the generator has no
per-target denylist.

The one `extra` is `refurbished_furniture:wheat_flour`, which sits in no shared tag (the same
reason the `flour` category has to name it) and whose name and recipe both say wheat.

**Both leaves are emitted into although each is dead on one leg**, because the legs spell it the
other way round: on 1.21 `c:flours/wheat` has the 5 readers and `c:flour/wheat` has 0; on 1.20.1
`forge:flour/wheat` has the 5 and `forge:flours/wheat` has 0. One category serves both legs, so
the unread spelling on each leg is the price of the read one — the same reciprocity already
recorded for `c:foods/flour`.

### D1c. Result — hand-predicted first, generator agreed four for four

| leg | target | delivered |
|---|---|---|
| modern | `c:flours/wheat` | `anvilcraft:flour`, `refurbished_furniture:wheat_flour` |
| modern | `c:flour/wheat` | `create:wheat_flour`, `hearthandharvest:flour`, `kaleidoscope_cookery:flour`, `refurbished_furniture:wheat_flour` |
| forge | `forge:flours/wheat` | `anvilcraft:flour`, `create:wheat_flour`, `kaleidoscope_cookery:flour`, `refurbished_furniture:wheat_flour` |
| forge | `forge:flour/wheat` | `refurbished_furniture:wheat_flour`; **`hearthandharvest:flour` GATED → dropped** |

`anvilcraft:flour` at ⅔ against Kaleidoscope's floor of 1 is **exactly ×1.50**, the tolerance
line itself. The comparison is `floor <= 1.5 * cost + 1e-9`, so it passes — stated here because
a tolerance change in either direction moves this one entry.

### D1d. Floors added

`c:flours/wheat`: create ⅔, hearthandharvest ½, kaleidoscope_cookery 1.
`c:flour/wheat`: anvilcraft ⅔.

Platform overlay for forge1201, which follows the standing rule that **an overlay may only ever
tighten**:

- `c:flours/wheat` — create and kaleidoscope_cookery **carried over as `unscanned`**, not nulled.
  Neither defines `forge:flours/wheat` (both use `forge:flour/wheat` on that line), but KC's is
  the strictest floor on the tag, so nulling it would let items through on 1.20.1 that 1.21
  holds back.
- `c:flour/wheat` — create and kaleidoscope_cookery **added**, because both genuinely define
  `forge:flour/wheat` there. Declared on the platform layer rather than the base, since declaring
  them on 1.21 would be a fictional floor of exactly the kind that stopped the 0.11.0 generator.

### D1e. `KNOWN_ABSENT` now carries a note per entry

Two Forge entries are GATE-dropped by this work — `forge:flour` ← `kaleidoscope_cookery:flour`
(half one) and `forge:flour/wheat` ← `hearthandharvest:flour` (half two) — and they are dropped
for **different reasons**. The list shared one note until now, and that note was dough-specific
prose, so a flour assertion would have printed a paragraph about Croptopia's dough floor.
`GenForge1201Suites.py` now holds `DOUGH_NOTE`, `FLOUR_NOTE` and `FLOUR_WHEAT_NOTE`, and the
entries are 3-tuples.

---

## D2. The version is 0.12.0 from here

Bumped the moment the payload changed. `tools/boot-forge1201.ps1` prefers
`dist\<version>\…-forge-mc1201.jar` over `build\libs` — by design, so a release boot proves the
artifact that ships — which means that while the version still read 0.11.0, **every Forge boot
would have tested the released jar instead of the change**. The bump is what makes the boots mean
anything.
