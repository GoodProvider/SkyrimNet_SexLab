# SkyrimNet_SexLab

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/goodprovider) 

Adds SkyrimNet (LLM) support to SexLab Framework.

- **Players:** [docs/players/overview.md](docs/players/overview.md) · [hotkeys](docs/players/hotkeys.md) · [requirements](docs/players/requirements.md)
- **Authors:** [actions](docs/authors/actions.md) · [prompts](docs/authors/prompts.md) · [animations](docs/authors/animations.md)
- **Developers:** [papyrus](docs/developers/papyrus.md) · [webui](docs/developers/webui.md)
- **Agents:** [AGENTS.md](AGENTS.md) · [llms.txt](llms.txt) · [release-guide.xml](release-guide.xml) · [documentation-guide.xml](documentation-guide.xml) (portable template for other repos)
- **Changelog:** [CHANGELOG.md](CHANGELOG.md) · [CHANGELOG-player.md](CHANGELOG-player.md) · [CHANGELOG-developer.md](CHANGELOG-developer.md)

## Quick start

1. Install requirements ([docs/players/requirements.md](docs/players/requirements.md)). SkyrimNet with narration; 0.25+ uses plugin `goodprovider.sexlab`, older builds use the shipped `prompts/` + `config/actions/` copies.
2. Put `SkyrimNet_SexLab.esp` last; enable narration in SkyrimNet. On 0.25+, plugin `goodprovider.sexlab` should appear under Plugins (External).
3. If Actions fail: Game Data Explorer → `_sexlab` → Refresh (see [FAQ](docs/players/overview.md)).

## Optional animations

SLAL packs with stage descriptions shipped in this mod (the LLM narrates what each stage shows). Counts are animations
with at least one described stage, out of the pack's total, with these versions installed (0.37.10).

| Pack | Described | Total |
|------|---------:|------:|
| Billyy's SLAL Animations 10.8 | 284 | 761 |
| Anubs Animation Pack 02.2023 | 111 | 275 |
| SLAL Animations by Leito v1.6 | 58 | 103 |
| SLAL NibblesAnims | 40 | 65 |

Anubs, Leito, Nibbles and most of the Billyy descriptions come from [OStimNet](https://github.com/tetherball88/OStimNet)'s
scene descriptions. Settings › Animation database shows the live count for your load order.

## Scene keys

These keys work while you control a scene: you are in it, or you joined the crosshair NPC's scene with Num 0 (you stay out of the animation; narration names you). They sit on the numpad and work with NumLock on or off.

```
---------------------------------------------------------
|               | / options | * start       | - slower  |
| 7 (SkyrimNet) | 8 calm    | 9 arouse      | + faster  |
| 4 previous    | 5 pause   | 6 next        |           |
| 1 deny        | 2 end     | 3 free camera | Enter aid |
| 0 auto                    | . ask         |           |
---------------------------------------------------------
```

| command  | key     |
|----------|---------|
| calm     | Num 8   |
| arouse   | Num 9   |
| deny     | Num 1   |
| free camera | Num 3 (SexLab's own key) |
| slower   | Num -   |
| previous | Num 4   |
| pause    | Num 5   |
| next     | Num 6   |
| PosUp (swap roles) | PgUp |
| PosDn (swap back)  | PgDn |
| end      | Num 2   |
| faster   | Num +   |
| auto play / join an NPC scene | Num 0 |
| options (show / hide the choice list; the NPC picks the next act) | Num / |
| start the highlighted line (only while a list is up) | Num * |

Num 7 is left free for SkyrimNet.

- Calm and arouse are mini-game keys. Mini-game keys 1–4 (top row) pick who you act on; hold Shift to act on the next actor instead without changing focus.
- `\` opens Start Sex / Edit Stage at any time once it is enabled in the dashboard.
- Every key except free camera can be rebound in the SkyrimNet dashboard. On game start the mod writes the current bindings to `SKSE/Plugins/SkyrimNet_SexLab/hotkey-map.json`.

More detail: [docs/players/hotkeys.md](docs/players/hotkeys.md).

## Extending

| Task | Doc |
|------|-----|
| New LLM action / scene | [docs/authors/actions.md](docs/authors/actions.md), [docs/reference/scene-settings.md](docs/reference/scene-settings.md) |
| Prompt / speaking tokens | [docs/authors/prompts.md](docs/authors/prompts.md), [docs/reference/protocol-tokens.md](docs/reference/protocol-tokens.md) |
| Stage descriptions | [docs/authors/animations.md](docs/authors/animations.md) |
| Papyrus / SKSE | [docs/developers/papyrus.md](docs/developers/papyrus.md), [docs/developers/webui.md](docs/developers/webui.md) |
