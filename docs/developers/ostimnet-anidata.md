# OStimNet → anidata converter

`tools/ostimnet_to_anidata.py` turns OStimNet's per-scene descriptions
(`extern/OStimNet/SKSE/Plugins/OStimNet/animationsDescriptions/*.json`) into anidata 3.0 files in
`SKSE/Plugins/SkyrimNet_SexLab/animations/OStimNet/<SLAL id>.json`. Stdlib only.

## Run

```
python tools/ostimnet_to_anidata.py --dry-run --replace-v1 --report out.csv   # counts + CSV, writes nothing
python tools/ostimnet_to_anidata.py --dry-run --preview-dir <dir>              # write files elsewhere to inspect
python tools/ostimnet_to_anidata.py --replace-v1                               # real run
```

| Arg | Default |
|-----|---------|
| `--slal-root` (repeatable) | `c:/Skyrim/dev/mods`, repo `animations/`. Finds `<pack>/SLAnims/json` ≤ 4 levels down |
| `--ostim-root` (repeatable) | same. Finds `<pack>/SKSE/Plugins/OStim` (FOMOD option folders count as packs) |
| `--replace-v1` | replace hand-authored "v1" files (below) |
| `--accept-fuzzy`, `--force-tier-c` | write name-heuristic results (off: they fail the gate) |

Rerun after adding a pack. The first run sketches ~42k SLAL HKX (~1.5 min). Later runs use
`tools/.cache/hkx_sketch.json` (gitignored) and take ~15 s. Reruns are idempotent.

## How a scene maps

OStim ports reuse the SLAL HKX: one OStim scene per SLAL stage, actors reordered. The port re-saves each file, so a
few inserted bytes shift every offset and md5 fails. The tool splits each HKX on zero runs, hashes the chunks, drops
chunks common to many files (packfile boilerplate), and keeps a bottom-48 sketch. A port HKX matches the SLAL HKX
sharing ≥ 70% of its sketch. Unrelated files share none.

| Tier | Rule |
|------|------|
| A | every actor HKX of the scene hits one SLAL id + stage; the hit positions give the permutation |
| A-alias | same, but the scene was found by name (`Billyy3pacowspit` → `BillyyExt_B_B_3pACowSpit`, `…Af<X>` → `…<X>A`) |
| B | unmatched stage whose matched siblings agree on id, permutation and stage offset |
| C | name + pronoun heuristic; gated on ≥ 90% agreement with tier A on Billyy (currently ~35%, so never written) |

`{{scenedata.actors.N}}` becomes `{{sl.actors.perm[N]}}`. A check compares each OStim actor's `intendedSex` with
the SLAL position type it lands on. Base scenes beat `Af` / adapted / swapped variants on the same stage.

## Existing packs

Any SLAL id already in another `animations/<author>/` folder is skipped, unless that file is **v1-style**: a stage
whose description is empty or has no `{{…}}` placeholder. With `--replace-v1`, a v1 file is `git rm`'d when
OStimNet (tier A/B) covers every stage it has. Its `clothed`, `orgasm_expected`, `speaking_modifiers`, `tags` and
`transitions` carry into the new file.
