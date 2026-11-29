# CLAUDE.md

Guidance for Claude Code / Cursor agents on SkyrimNet_SexLab.

**Primary agent doc:** [AGENTS.md](AGENTS.md). **Router:** [llms.txt](llms.txt).

## What this is

SkyrimNet ↔ SexLab bridge.

## Key paths

- Repo: `c:\Skyrim\dev\mods\SkyrimNet_SexLab`
- Source: `Scripts/Source/` → output `Scripts/`; headers `Headers/`; project `skyrimse.ppj`
- LLM plugin: `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/`

## Docs (pointers only)

| Topic | Path |
|-------|------|
| Players | [docs/players/overview.md](docs/players/overview.md) |
| Actions | [docs/authors/actions.md](docs/authors/actions.md) |
| Prompts | [docs/authors/prompts.md](docs/authors/prompts.md) |
| Animations | [docs/authors/animations.md](docs/authors/animations.md) |
| Papyrus | [docs/developers/papyrus.md](docs/developers/papyrus.md) |
| WebUI | [docs/developers/webui.md](docs/developers/webui.md) |
| Papyrus rules | [docs/reference/papyrus-rules.md](docs/reference/papyrus-rules.md) |
| Protocol tokens | [docs/reference/protocol-tokens.md](docs/reference/protocol-tokens.md) |
| JSON keys | [docs/reference/json-keys.md](docs/reference/json-keys.md) |
| Orgasm narration | [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md) |
| SexLab P+ | [docs/developers/sexlab-pplus.md](docs/developers/sexlab-pplus.md) |
| AnimEngine / SLAL registry | [docs/developers/anim-engine.md](docs/developers/anim-engine.md) |
| Scene migration (Papyrus → C++) | [docs/developers/scene-migration.md](docs/developers/scene-migration.md) |
| Scene settings | [docs/reference/scene-settings.md](docs/reference/scene-settings.md) |
| Extension panels | [docs/reference/extension-panels.md](docs/reference/extension-panels.md) |
| Tag synonyms | [docs/reference/tag-synonyms.md](docs/reference/tag-synonyms.md) |
| Bondage devices (BondagePanel tree) | [docs/reference/devices.md](docs/reference/devices.md) |
| Quirks | [KNOWLEDGEBASE.md](KNOWLEDGEBASE.md) |
| Release | [release-guide.md](release-guide.md), [.cursor/skills/release/SKILL.md](.cursor/skills/release/SKILL.md) |
| Dependency API drift | [.cursor/skills/dependancy-drift/SKILL.md](.cursor/skills/dependancy-drift/SKILL.md) |
| Portable doc template | [documentation-guide.xml](documentation-guide.xml) |

Do not duplicate contract text here — edit the canonical `docs/reference/` file.

## Compile / commits / safety / confidence

Same as [AGENTS.md](AGENTS.md): `compile: pyro` + `make check-pex`; commit summary in first 72 chars; Nexus + KNOWLEDGEBASE standing rules; safety hooks; confidence ≥ 90% before game/script/ESP edits; SE ≠ VR.
