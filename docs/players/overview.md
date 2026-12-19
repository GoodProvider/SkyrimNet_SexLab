# Player overview

SkyrimNet_SexLab bridges SkyrimNet (LLM) and SexLab Framework.

Hotkeys: [hotkeys.md](hotkeys.md). Authoring: [../authors/actions.md](../authors/actions.md). Changelog: [../../CHANGELOG.md](../../CHANGELOG.md).

LLM actions and prompts ship only as plugin `goodprovider.sexlab` (External on the Plugins page), which SkyrimNet 0.25+ loads. The old `prompts/` and `config/actions/` copies are gone since 0.36.0; delete leftover copies there (see [requirements.md](requirements.md)).

## FAQ

### Actions or prompts missing after updating SkyrimNet

On SkyrimNet 0.25+, check **Plugins > Installed Plugins** for `goodprovider.sexlab` with an **External** badge (the shipped `prompts/` and `config/actions/` copies are ignored there). Pre-0.25 uses those copies. **Plugins > Import Old Content** is for personal tweaks, not this mod — an imported copy hides later updates.

### NPCs avoid casual sex

- Public visibility matters; try whisper mode. SkyrimNet can see/hear through walls.
- Match social-world settings to the tone you want.
- SkyrimNet dashboard **Public sex accepted** (`sexlab.prompt.public_sex_accepted`) changes prompt treatment of public sex.
- SkyrimNet dashboard **Add cum on body descriptions to prompt** (`sexlab.prompt.cum_on_body`, default off) adds warm / drying cum on a character's mouth, pussy or ass to their bio after an orgasm. Off: cum is still tracked and can be cleaned, just not described.

### Reporting a bug

- Turn on SkyrimNet dashboard **Debug > Verbose logging** (`sexlab.debug.verbose`), reproduce, then send `SkyrimNet_SexLab.log`, `SkyrimNet.log` and `openrouter_input.log`. It adds `[V]` lines to the SexLab log and `[SNSL DEBUG]` lines to the prompts (the LLM sees them too), so turn it off afterwards. For window size or layout problems (VR especially), the same setting adds `[UI layout]` lines with the screen size, UI scale and every panel's size: open the WebUI, show the problem panel, then send `SkyrimNet_SexLab.log`.

### Too much sex

- Tune [arousal prompts](https://github.com/GoodProvider/SkyrimNet_SexLab/blob/main/SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/prompts/submodules/character_bio/0005_sexlab_variables.prompt#L12).
- Check social-world settings.
- Review your other mods, they can also start sex animations

### Memory errors when actions fire

SkyrimNet is not seeing Actions functions.

1. Put `SkyrimNet_SexLab.esp` last.
2. SkyrimNet webUI → Tools → Game Data Explorer → search `_sexlab` → Quests → View Scripts → **Refresh** → Actions (function count > 0).

### Narration spammy or silent

- SkyrimNet dashboard **Narration cooldown** — min seconds since last audio before optional Direct Narration.
- SkyrimNet dashboard **Silence before keep-talking** — seconds of SkyrimNet silence before an actor in the scene keeps talking (default 8, 0 = off).
- SkyrimNet dashboard **Virgin blood on first vaginal / anal** (needs Lover's Ledger, default off) — the scene start mentions bleeding and soreness on an actor's first time receiving vaginal or anal sex. The FOMOD option **First vaginal or anal sex causes soreness and bleeding** (off by default) turns it on once at first load.
- SkyrimNet dashboard **Narration max distance** — player distance for optional narration.

## Shipped LLM actions

| Category | What |
|----------|------|
| sex1 / sex2 / sex3 | Masturbation, two-actor, threesome; forceful/normal/gentle; **fucking** vs **giving** (`no_penis`); rape if **Add rape actions** is on |
| nonsexual / comfort | Kiss, hug, cuddle, spoon, headpat; 3-actor nonsexual |
| punish | Spanking, nude spanking, whipping; punish-rape |
| none | Stop; dress/undress (`dresses`/`undresses`, silent OK) |
| mini-game | `SexLab_Aid` (only in the **Multi-Orgasm Mini-game** orgasm mode). NPC strategies, and so how NPCs arouse or calm, are picked by SkyrimNet's decision model, not by actions |

Scene files via `setting_name`: [../reference/scene-settings.md](../reference/scene-settings.md).

**TargetMenu scene starts** (Start with method **random** picks from the option's scene setting alone):

| Option | Picks |
|--------|-------|
| sex | Consensual sex: any sex act, nothing aggressive, no cuddle/kiss animations |
| affection | Romantic but not sexual: cuddle, hug, spoon, kiss, head pat, hold hands. Clothed, no orgasm |
| punish | Spanking for any genders. Whip always uses the whipping animations (they are bondage animations; the target is assumed bound) |
| masturbation | Solo |
| rapes | Anything except affection/platonic animations, aggressive ones first |
| OStim | Only with OStimNet installed. Starts an OStim scene through OStimNet: a victim is the submissive actor; affection methods or intents with two actors start an OStim caring scene. No scene setting |

Bound (bondage) animations are only picked when someone in the scene wears a heavy bondage device (armbinder, yoke, cuffs and so on), whatever the **Devious devices are added to tags** setting says. This covers the menus, NPC scene starts and the last-stage list. A start that asks for bound animations by tag still gets them. SexLab's own pick for a start with no tags is not filtered. If an option finds nothing (for example punish + kissing), you get "No matching animations" instead of a looser pick.

**Locked actors:** a scene that failed to start can leave its actors locked, and then every new scene with them fails ("no positions"). The Scene Creator's actor table lists locked actors, and actors already in a scene, last, greyed, with a 🔒 after the name. They can't be added. Click the 🔒 and answer **Yes** to "Do you wish to unlock {name}? It will end any scene they are in." That ends any scene they are in and unlocks them, and the row becomes a normal one.

**Animation filter words:** in the Scene Creator and Description Editor, the line under the filter field always has the words **sexual**, **vaginal**, **oral**, **anal**, **bound**, **rape** and **necro**, each with how many animations match. Click one to cycle it: white shows only animations with that tag, red hides them, and grey doesn't filter. They start as: sexual and vaginal white (vaginal only if at least one animation matches, so a male-only cast starts with it grey), oral and anal grey, and bound, rape and necro red. **bound** is not red when someone in the cast wears a heavy bondage device, **rape** is white when the cast has a victim, and **necro** is white when someone in the cast is dead. In the Description Editor, the subject and style pulldowns set how an animation change is narrated, such as "Bob forcefully changes to ...".

**Animation chain:** the Scene Creator and the Description Editor's **Animation Selection** tab list the scene's chain at the top of the animation table: the animations it plays, in order. In the Scene Creator, click a row to add the animation to the end of the chain, and click a chained row to remove it. **▲** / **▼** in the second column move it. The Scene Creator opens with an empty chain. **Start** is always lit: with an empty chain it adds a random animation from the list and starts it (with an empty list it does nothing). At each animation's last stage the next one is the end list's top line, "Next: <animation name>", already selected, and the NPC isn't asked. The **last animation** pulldown sets what the last stage of the chain's last animation does: **end** stops the scene, **loop** makes the first animation the next one, and **NPC choice** (default) lets the NPC choose. In the Description Editor the current animation is blue. Click another animation to switch to it (an unchained one joins the chain). Click the current animation to remove it from the chain, and click it again to put it back. The only animation in the chain can't be removed.

**Filter tags:** the Scene Creator's Filter column (and the top of Animation Selection) lists tags as plain text with their animation count, for example `sexual (76)`. Click a tag to cycle it like the animation-row words: white must be there, red must not, grey doesn't filter. White and red tags come first, A–Z, then the grey ones by count.

**Tag synonyms:** an animation tag search also matches that tag's synonyms. For example, `doggy` finds animations tagged `doggystyle`, and `titjob` finds `boobjob`. The Scene Creator and Description Editor animation filters have a **synonyms** pulldown: **broad** (default) matches wider families such as every gallows variant, **strict** only true equivalents, and **none** literal tags. The lists are `SKSE/Plugins/SkyrimNet_SexLab/synonyms-broad.json` and `synonyms-strict.json`. You can edit them, and the edits load when you load a save.

## Settings (SkyrimNet dashboard)

Configure in SkyrimNet under plugin **SkyrimNet_SexLab** (`goodprovider.sexlab`). The MCM only reloads those values.

- Prompt: hide hermaphrodites; public sex accepted
- Rape: add rape actions (off unregisters LLM actions; on needs save/reload)
- Dead actors can join scenes (`sexlab.actors.dead_allowed`, default off): corpses show in the TargetMenu and can be picked. On SexLab 1.66 it needs the installer option **SexLab 1.66 corpse patch** (not with SLSO; not needed on P+). Without the patch it turns itself off when you unpause and tells you which file doesn't match. NPC dialogue actions never pick a corpse
- Tag Edit dialogs; Start Sex / Edit Stage hotkey (default backslash `\`)
- Devious devices are added to tags (`sexlab.tags.filter_by_devious_devices`, default on): when actors wear DD heavy bondage, every TargetMenu scene start (method, random, Custom, DOM punish) adds `armbinder`, `yoke`, `cuffs` or `bound`, and the Scene Creator / Description Editor animation filter starts with them. A tag with no matching animation is dropped; in the Scene Creator / Description Editor you can remove any of them
- Direct Narration: cooldown, max distance
- Display DOM slave enjoyment (`sexlab.hud.dom_enjoyment`, Debug, default off): see [hotkeys.md](hotkeys.md#scene-hud-player-scenes)
- Scene HUD, enjoyment rates, orgasm mini-game: see [hotkeys.md](hotkeys.md#scene-hud-player-scenes). Orgasms are decided by the mod's OrgasmEngine (SexLab's own trigger is off). To let SexLab / SLSO decide again, turn on **Disable OrgasmEngine, switch back to SexLab** (top of the **Orgasm Engine** settings; while on, the other Orgasm Engine settings do nothing); the mod then only narrates SexLab's orgasms
- OstimNet: sex framework 0 SexLab / 1 Ostim (`sexlab.ostim.player`)
- Leash (`SkyrimNet_Leashed.esp`): SkyMessage / Target Menu opens the Leashed panel

## Requirements

Full list: [requirements.md](requirements.md).
