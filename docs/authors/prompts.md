# Prompts

Edit SkyrimNet prompt files shipped with this mod.

Contracts: [../reference/json-keys.md](../reference/json-keys.md), [../reference/protocol-tokens.md](../reference/protocol-tokens.md), [../reference/orgasm-narration.md](../reference/orgasm-narration.md).

## Paths

```
SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/prompts/
  helpers/
    sexlab/
  submodules/
    character_bio/
    system_head/
    user_final_instructions/
```

Canonical source is the plugin tree. After editing, run `tools/sync_legacy_skyrimnet_content.py` to copy into `SKSE/Plugins/SkyrimNet/prompts/` for pre-0.25 SkyrimNet.

| File | Role |
|------|------|
| `character_bio/0005_sexlab_variables.prompt` | Arousal / sex-active bio |
| `character_bio/0415_sexlab_appearance.prompt` | Appearance while SexLab-active |
| `character_bio/0416_sexlab_cum.prompt` | Warm / drying cum on mouth, pussy, ass after an orgasm (only with `sexlab.prompt.cum_on_body`, default off) |
| `system_head/0020_sexlab_setting.prompt` | System-head settings |
| `user_final_instructions/0050_sexlab_activity.prompt` | Scene + speaking rules |
| `user_final_instructions/0550_sexlab_narration.prompt` | Direct narration / orgasm gate; victim-speaker ACTION nudge (narration, actions offered, speaker in no live thread) |
| `helpers/sexlab/action_orgy.prompt` | Orgy action helper |
| `helpers/sexlab/none_stop.prompt` | Stop action helper |
| `helpers/sexlab/afterglow.prompt` | Scene afterglow, actor orgasmed (`RenderSlPrompt`; `sl.name`, `sl.total_orgasms`) |
| `helpers/sexlab/afterglow_failed.prompt` | Scene afterglow, expected orgasm missed (`RenderSlPrompt`; `sl.name`) |
| `helpers/sexlab/cum.prompt` | Scene cum clause (`RenderSlPrompt`) |

No `0520_sexlab_dressing_instructions.prompt`.

`0416_sexlab_cum.prompt` has no plugin gate (it renders with `SkyrimNetUDNG.esp` too). `Scene.AddCum` records the places (game-time days per place) in C++ (`Decorators::RecordCum`, co-saved). The prompt gates on the C++ decorators `sexlab_cum_in_prompt(actorUUID) == "1"` (dashboard **Add cum on body descriptions to prompt**, `sexlab.prompt.cum_on_body`, default off) and `sexlab_has_cum(actorUUID) == "1"`, then calls `sexlab_cum(actorUUID)`. It returns `{warm, drying, warm_mouth, drying_mouth}`: warm for the first game hour, drying until `sexlab.cum.duration_hours` (default 4, 0 = off), then cleared; swimming clears it too. A clothed actor seen from outside shows only the mouth.

Scene afterglow and cum are Papyrus-rendered sentences (v0.34.0+), not LLM system prompts. Bind `{{sl.*}}` only. A single actor name is a string (`{{sl.name}}`), not a one-element array. Papyrus builds lowercase JSON via `ObjectToLowerCaseKeyJson`, then `RenderTemplate` + `ParseString`. Empty, error-looking, or leftover-`{{` renders fall back to the previous Papyrus sentence. The `" is orgasming."` gate is Papyrus (`GetIsOrgasming`) — see [../reference/orgasm-narration.md](../reference/orgasm-narration.md).

## Keys vs values

| Kind | Form |
|------|------|
| JSON keys (Skyrim → prompts) | bare lowercase |
| Protocol values | `_wrapped_` |

Keep literals character-for-character or matching breaks.

## Activity flow (`0050`)

1. `sexlab_get_threads(npc.UUID)` (C++, live: see [json-keys.md](../reference/json-keys.md)) or `threads.json` fallback (used whenever the decorator returns no threads). Both list a thread while SexLab is animating, preparing, or mid stage change (`Advancing` / `Refresh`).
2. v0.34.1+: skip a thread unless an actor is in `SexLabAnimatingFaction`, `OStimActorCountFaction`, or `DOMActionMasturbating` (stale DOM masturbate rows after stop).
3. Match speaker by `uuid`; read `speaking_modifiers`, `victim`, etc.
4. Emit context + Speaking Rules when modifiers present.

`contains(speaker.speaking_modifiers, "_pain_")` is case-sensitive.

Verbose logging: when the dashboard **Verbose logging** option (`sexlab.debug.verbose`) is on, the C++ decorator `sexlab_verbose` returns `"1"` and `0050` / `0550` add `[SNSL DEBUG 0050]` / `[SNSL DEBUG 0550]` lines to the prompt: data source, thread count, each actor's `uuid` / `to_number(uuid)` / speaker match / `SexLabAnimatingFaction`, and the `_thread_live` result. Search `openrouter_input.log` for them.

v0.31.5+ length rules in `0050_sexlab_activity.prompt` when `_pain_` / `_pleasure_` (not `_gagged_`): one to two vocalizations (not every N words); 9-word dialogue cap (vocalizations do not count); if narration is enabled and the speaker is active, one narration sentence ≤ 20 words that should move the action forward. Edit that file; do not copy the full prompt here.

## Strategy decision (`decisions/sexlab/minigame_strategy`)

A SkyrimNet **decision template**, not a chat prompt: `[ state … ]` blocks plus one `[ question strategy choice ]` with `[ criteria ]`. The DLL sends it through `PublicSendCustomDecisionToLLM` for one NPC at a time (scene start, after that NPC speaks, and after its LLM reply to being asked, ordered or punished). The question asks which strategy the NPC decides to start using now; it ranks `latest_thought` (the NPC's newest thought), `last_line`, the NPC's other thoughts, and recent events over older ones. A `timeline` state block lists the NPC's recent speech, thoughts, narrations and events, one line each (narration inside speech on its own line). The current strategy and earlier punishments are never shown: asks, orders, refusals and punishments are events in the timeline. Flow and context keys: [../developers/orgasm-engine.md](../developers/orgasm-engine.md#strategy-decisions).

- Keep `{{ o.key }}` exactly as given: the DLL maps the answer back by key (`passive`, `tease_p2`, …).
- One criterion per line; profiles and other multi-line decorators go in a `[ state ]` block.
- The pushed context keys are bare lowercase (`focus_uuid`, `last_line_text`, `partners[].relationship`, …), per [../reference/json-keys.md](../reference/json-keys.md).

## Comply decision (`decisions/sexlab/minigame_comply`)

A decision template with one `[ question comply choice ]` (`comply` / `refuse`). The DLL sends it after an NPC's LLM reply to being asked or ordered to take a strategy, punished with an order, or punished for a refused request. It asks only whether that reply goes along with the request (`request_text`). `latest_thought` outranks speech, and earlier defiance does not count against a reply that gives in. The game applies the requested strategy on `comply` and narrates the agree / refuse line. Keep the `comply` / `refuse` keys as given. Context keys: [../reference/json-keys.md](../reference/json-keys.md); flow: [../developers/orgasm-engine.md](../developers/orgasm-engine.md#strategy-decisions).

## Player turn decision (`decisions/sexlab/minigame_player_turn`)

Auto play (HUD auto play / join key, Num 0, in the player's own scene): one decision template for the player's turn, with the player as the focus. Questions: `strategy` (choice, when `has_strategy`), `speak` (noul, when `ask_speak`), `hotkey` (choice over `hotkeys[]`, `none` first), and the dialog answers `aid_option` / `aid_part` (when `aid_options[]` is not empty) and `punish_option` / `punish_method` / `punish_part` (when `punish_options[]` is not empty). Each question block sits in its own `{% if %}`. The DLL reads answers by these question ids and the pushed keys (`next`, `deny_p2`, `aid_3`, `punish_1`, `spell_1`, `ass`, …), so keep both as given and edit the wording around them. Flow: [../developers/orgasm-engine.md](../developers/orgasm-engine.md#take-control-and-auto-play).

## Orgasm gate (`0550`)

See [../reference/orgasm-narration.md](../reference/orgasm-narration.md). Gate:

```inja
contains(_direct_narration, " is orgasming.")
```

## Coupling

| Source | Consumer |
|--------|----------|
| Scene `speaking_modifiers` | `0050_sexlab_activity.prompt` |
| `threads` / `actors` JSON | activity + narration |
| DirectNarration + `" is orgasming."` | `0550_sexlab_narration.prompt` |
| Scene `RenderSlPrompt` (`afterglow.prompt`, `cum.prompt`) | DirectNarration / RegisterEvent |
| `StrategyDecision.cpp` context JSON + `options[].key` | `decisions/sexlab/minigame_strategy.prompt` |
| `StrategyDecision.cpp` `SendComply` JSON + `comply` / `refuse` | `decisions/sexlab/minigame_comply.prompt` |
| `StrategyDecision.cpp` player turn JSON + question ids + option keys | `decisions/sexlab/minigame_player_turn.prompt` |

## Checklist

- [ ] Keys bare lowercase; values `_wrapped_` where protocol
- [ ] Orgasm gate still `" is orgasming."` (or Papyrus updated with it)
- [ ] Denied orgasm text never includes that substring
- [ ] Narration-enabled smoke test for changed paths
- [ ] `tools/sync_legacy_skyrimnet_content.py` if prompts changed
