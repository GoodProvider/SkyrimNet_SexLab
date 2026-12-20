# Changelog

## [0.37.13](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.13) — since [0.37.12](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.12)

### Hotkeys
- **Menu hotkey on Delete and similar keys (2026-12-19):** a Start Sex / Edit Stage hotkey set to Delete, Insert, Home, End, PgUp, PgDn, an arrow, Num /, right Ctrl, right Alt or Pause did nothing, because the mod listened for another key (Delete: Num .; Num /: the main /). `ApplyMenuHotkey`, `WriteHotkeyMap` and the Papyrus native `VkToDxScanCode` now share `MenuHotkeyVkToDx` (`Config.cpp`), built on the HUD keys' `HotkeyVkToDx`. A menu hotkey saved as Enter now means Num Enter, like every other hotkey.

## [0.37.12](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.12) — since [0.37.11](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.11)

### NPC strategy
- **NPC minigame actions (2026-12-13):** a new dashboard category.
  - A master toggle, **Allow NPCs to play the mini-game** (`sexlab.npc_minigame.enabled`), then one toggle each for **NPCs pick strategies** (`sexlab.minigame.decision_strategy`, moved from Mini-game), **Stuck stage punish** (`.stage_punish`), and the Punish, Aid, Deny Orgasm and Allow Orgasm actions (`.punish_action`, `.aid_action`, `.deny_orgasm_action`, `.allow_orgasm_action`).
  - With strategy picks off, or the master off, every NPC plays Arouse all and the HUD shows no strategy (`OrgasmEngine::NpcPicks()`).
  - **Stuck stage punish** ("Bob punishes Nina by punching Nina, because Nina is not pleasing Bob enough") is now **off** by default. **Stuck stage: punish after** (`sexlab.enjoyment.stage_punish_after`) moved next to it.
- **Keep-talking summary (2026-12-13):** NPC lines ("DoDo focused on mutual pleasure.") only appear while NPCs pick strategies; when they can't, it was never their choice. The player's line now covers every press since the last summary, in present tense, and is left out when they didn't play: "Bob focuses on DoDo's pleasure.", "Bob resists his orgasm, while focusing on DoDo's pleasure.", "Bob holds back everyone's orgasm."
- **Clean and prepare strategies (2026-12-13):** during a clean everyone is Passive (was Non-sexual), including anyone following a request or order; requests and orders end when a clean begins or ends, and everyone returns to their default after it. During a prepare ("Mary prepares Bob"), Mary focuses on Bob's pleasure and Bob on his own. Cuddles stay Non-sexual.
- **Cuddles are non-sexual (2026-12-13):** when nobody in the scene can orgasm any more (a cuddle), every NPC switches to Non-sexual, including anyone following a request or order; requests and orders end. When sex resumes, everyone returns to their default.
- **One strategy line (2026-12-13):** every scene narrates strategies as one line for the whole cast ("Thorald keeps things non-sexual. DoDo keeps things non-sexual."), sent once things settle for a moment (0.75 s), and only when at least one strategy changed since the last line.
- **Requests switch at once (2026-12-13):** an NPC asked, ordered or punished into a strategy switches immediately. Their reply can still refuse, which switches them back. With SkyrimNet's AI turned off, the request simply applies (it had waited for a reply that never came; `StrategyDecision::AiOff()`).

### Options list
- **Options list wait, now 10 s and a setting (2026-12-16):** the choice list gives you **Options list wait (seconds)** (`sexlab.hud.list_wait_seconds`, dashboard, Scene HUD, 3-60, default 10, was a fixed 3) after it opens and after each Num - / Num + press. Then the Num / list before the final stage hides, and the last-stage list starts its highlighted line once nobody is talking, also when you never moved (`Scene_Manager.LastStage_OnIdle`). If you leave it on End scene, the scene ends. The wait starts over after a pause or an open menu.
- **Num \* starts the line at once (2026-12-16):** on both lists, also right after a move.
- **Time to read the options (2026-12-13):** the last-stage list ignores Enter, Num 6 and Space for 3 seconds after it comes up and after each Num - / Num + move, so a quick press doesn't pick a line you haven't read.
- **Final stage held for the list (2026-12-13, 2026-12-15):** the scene could end under the last-stage list when the stage turned, when a victim scene jumped to its final stage, or a few seconds after the list came up (mostly with Global AI off); the Description Editor then turned into a new Scene Creator with another actor. The stage now stays held, and if a scene does end under the editor, the WebUI closes.

### Punish and Aid
- **Punish hits (2026-12-16):** no upper limit any more (was 10), and the box starts at 5 (was 1). Your last number is still kept.
- **Aid amount follows the body part (2026-12-16):** with Injury Engine, **Heal up to** opens on the points the selected part needs and changes with the part. A healed part shows 0 and "Nothing to heal here." (it used to ask for 1 more point); a part only sore from its first time shows 1 and says so. The channel heal counts Injury Engine torture points.
- **Punish and Aid open on the latest part (2026-12-13):** the body part list starts with the damaged parts, the one hit or healed most recently first, then the parts healed this scene, newest first (a slap heals in about 2 s, so a healed face sits under a damaged pussy), then head to toe (face, lips, throat, arms, body, back, nipples, pussy / cock, ass, legs). Aid preselects the top part (it opened on body). Punish keeps your pick for the rest of the scene; a new scene starts over at the top.

### Narration
- **Faster / slower is narrated (2026-12-18):** Num + / Num - in a scene now says "Bob picks up the pace to forceful." when nobody is talking, and otherwise is remembered as an event (`DirectNarration_Optional`). It was a 30 s note for the AI only, so nothing was heard.
- **Victim scenes say who does what (2026-12-13):** the start reads "Bob initiates: Bob rapes DoDo. DoDo lays on back …" ("Bob and Mary rape DoDo.", "Bob rapes Mary and DoDo."), the end "Bob finishes raping DoDo." (was "Bob finish sexual activities DoDo."). Cuddles and cleans are forced: "Bob forces Mary to cuddle.", "Bob forces Mary to clean Bob's cock." Kissing, comforting and showing affection keep their own verb ("Bob kisses Mary.").
- **Victim start without the repeat (2026-12-13):** "Bob and Thorald rape DoDo. DoDo is receiving anal sex from Bob." The old "Bob is sexually assaulting DoDo." is gone from the start, and "rape" is no longer capitalized.
- **Switches in victim scenes name who forces it (2026-12-13):** a new animation reads "Bob forces DoDo to cuddle, Bob moves behind DoDo …", "Bob and Mary rape Tom, …" or "Bob and Mary force DoDo to clean Bob's cock.", naming every assailant (was "Bob normally changes to …").
- **Orgasm that ends the play (2026-12-13):** when an orgasm jumps the scene to its last stage, the last stage's description goes out first as an event (only when it differs from the stage before), then the orgasm narration right after it. The orgasm narration had waited up to 30 s.
- **"Bob is orgasming. again."** now reads "Bob is orgasming again."
- **First times read as fact (2026-12-13):** Lover's Ledger first times and intersex lines are part of the start narration again, instead of a separate "Bob (to DoDo): [sexlab start info] …" message. Only when the start would go over the narration length are they sent on their own, without names attached.

### Animation Selection and Description Editor
- **Described animations first (2026-12-13):** when the mod picks an animation on its own (scene start, next animation, clean, prepare), it picks one with a description whenever one fits (`AnimationDB::QueryTopNAnims`).
- **Animation Selection opens on "described" (2026-12-13):** the has-description filter defaults to described. Your own choice stays for the session. When no animation is described, the list falls back to any.
- **List lines reset has description (2026-12-15):** when the options or last-stage list opens the editor, has description starts on described (any when nothing is described), whatever you picked earlier. An earlier "undescribed" could leave the cuddle list empty. Your pick is back the next time you open the menus yourself.
- **Empty animation list (2026-12-13):** when your own filters (has description, the description or name field, favorites only) leave the list empty, a panel two rows down, centered, says what removing them would add ("Removing has description: undescribed will add 1 animation") with a **remove** button that clears them.
- **Cuddle ignores gender (2026-12-13):** picking cuddle turns the gender match off, since nobody orgasms. A woman and two men now find the 3-person spooning cuddle (it was listed only for two women and a man).
- **After a prepare (2026-12-13):** adding a "prepare Bob" animation moves the Intent pulldown on to what comes next: vaginal (a woman and a man) or anal (two men).
- **Description Editor (2026-12-13):** the selection always has a current animation when it isn't empty. An animation you add becomes current; removing the current one makes the next one current.
- **Remove actors (2026-12-13):** the actor tables of the Scene Creator and the Description Editor have a **−** button in a new first column. In the Description Editor it takes an actor out of the running scene: pick an animation for the smaller cast (or let SexLab choose) and close; **+** brings them back before that, and Cancel undoes it. Their HUD row goes as soon as SexLab finishes the cast change.
- **Victim follows the actor (2026-12-13):** moving an actor up or down in the Description Editor's actor table moves their victim mark with them.

### Handler_UDNG crash bug
- Fixed: **Handler_UDNG.esp crash on load (2026-12-13):** the quest's script data (VMAD) had string lengths one too long. The engine read a garbage property name for `SkyrimNet_SexLab_Handler_UDNG_PR` and could abort the game (0xC0000409, no crash log) while loading a save or on `coc` from the main menu, depending on load order. Affects 0.37.10 and 0.37.11. The plugin is rebuilt; `make check-pex` now validates the handler plugins (`python_scripts/check_handler_vmad.py`).

### Install
- **FOMOD page Multi-orgasm Mini Game, three boxes (2026-12-18):** **Vanilla SexLab** (off by default, marker `fomod/minigame_sexlab.txt`, `option_minigame/sexlab/`): `sexlab.enjoyment.engine_disabled`, overrides the other two. **Multi-orgasm mini-game** (on, `minigame_multi.txt`): Orgasm mode, needs Vanilla SexLab unchecked. **NPCs play mini-game** (on, `minigame_npc.txt`): `sexlab.npc_minigame.enabled`, needs the mini-game. Allow mini-game (`option_minigame/play/`) is gone: it only ever mattered together with Allow multi-orgasm. `MCM.MiniGame_FomodApply` compares meanings, not digit strings: `fomod/minigame_applied.txt` is now `v2` + vanilla/mini/npc digits (none yet: `v2011`); older three- and four-digit files are read as before (mini = multi and play).
  - Vanilla SexLab also turns the scene HUD off: the same `PatchConfig` sets `sexlab.hud.enjoyment` and `sexlab.hud.controls` to false (true again when the box is unchecked on a reinstall). The player can turn them back on under Scene HUD.

### Mini-game off
- **Always Orgasm Together rises in lockstep (2026-12-18):** everyone starts at 0 (a late joiner at the scene's current level, on its progress) and `ApplyTogetherCurve` is one linear curve for all, so every bar shows the same value up to the shared orgasm. The SexLab bonus no longer bends the Together curve; the dashboard setting **Together curve strength** (`sexlab.enjoyment.together_k_range`) is removed, and **Starting enjoyment cap** applies to the mini-game only. Orgasm mode now says it has no effect while Disable OrgasmEngine is on.
- **HUD follows the mini-game (2026-12-18):** with `g_miniGame` off (Orgasm mode Always Orgasm Together, or `sexlab.enjoyment.engine_disabled`), the Num 0 cell is hidden in the player's own scene (`takeControlLabel` ""; `OnTakeControl` ignores the auto play toggle there, log `Hud: auto play ignored (mini-game off)`); joined to an NPC scene it still reads *leave*. The focus column and keys 1-4 now follow `g_miniGame || sexlab.hud.controls` (state `focusOn`, hotkey map group `controls` when the mini-game is off), because Num 1 deny acts on the focus.
- **Ask panel (2026-12-18):** `OrgasmEngine::GetRequestOptions` returns no strategy requests with the mini-game off (`ApplyRequestNow` refused them anyway). Punish, free-text asks and first times are unchanged.
- **Dimmed, not hidden (2026-12-18):** with the mini-game off, calm, arouse, aid and the own-scene Num 0 cell (*auto*) stay on the HUD grid, dimmed, with a "needs Orgasm mode = Multi-Orgasm Mini-game" tooltip; their keys stay unbound. With **Show scene controls** off the grid still hides.
- **Dashboard text:** every Mini-game and NPC minigame actions setting now starts "Needs Orgasm mode = Multi-Orgasm Mini-game."; Orgasm mode and Disable OrgasmEngine name the HUD parts they drop. The Ask / Order / Punish key says only asking and ordering need the mini-game.

### HUD
- **No magicka / stamina bars (2026-12-18):** the actor rows and the payer row (controlling an NPC) lose their resource bars; the enjoyment bar takes their width (300 px). Skyrim's own meters still show as stamina / magicka are spent, and calm / arouse still strike through when unaffordable.

### Dashboard
- **Regrouped (2026-12-18):** category **Enjoyment** is renamed **Orgasm Engine** (both of its blocks, now one) and sits after **Controls**, followed by **Scene HUD**, then **Editor**. Its first three settings: **Disable OrgasmEngine, switch back to SexLab** (now says every other Orgasm Engine setting has no effect while it is on), **Orgasm mode**, **Stages follow enjoyment**. **Display DOM slave enjoyment** moved to **Debug**. **Enjoyment budget for strategy play** (`sexlab.minigame.enjoyment_budget`) moved from **Mini-game** to **NPC minigame actions**, after **NPCs pick strategies**. Paths and defaults are unchanged, so saved settings keep their values.

### Scene Creator
- **Start always lit (2026-12-18):** with an empty chain, Start adds a random animation from the current list (`scChainOp(a, 'add', -1)`, so it re-seats the actors and copies its defaults like a click) and starts it; with an empty list it does nothing.

### Actions and Papyrus
- New native `SkyrimNet_SexLab_OrgasmEngine.NpcActionAllowed(String key)`. `ActionKeys_Refresh` gates `skyrimnet_sexlab_can_aid` / `skyrimnet_sexlab_can_punish` with it and sets the new keys `skyrimnet_sexlab_can_deny_orgasm` / `skyrimnet_sexlab_can_allow_orgasm`, which `SexLab_DenyOrgasm.yaml` / `SexLab_AllowOrgasm.yaml` now require.
- New `SkyrimNet_SexLab_Scene_Manager.LastStage_OnIdle(Int sid, Int choice)`, called by the HUD when the list wait runs out.

## [0.37.11](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.11) — since [0.37.10](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.10)

### Scenes
- **Final stage skipped after an orgasm (2026-12-12):** a stage-follow move (`Engine_MoveStage` GoToStage) still turning when the orgasm's ending jump (`Ending_ToFinal` GoToStage(last)) went out swallowed the jump; the scene held on the second-to-last stage until Num 6. `Ending_StageStart` now re-sends the jump once (`ending_jump_retried`, trace `final jump lost`). SexLab 1.6x only (P+ uses SkipToSink).
- **Swap kept the old description (2026-12-12):** a two-actor swap (Description Editor ▲ + Done, last-stage order, PgUp / PgDn) now rebuilds the thread object (`PushThread`), so the prompt's description and names follow the new order at once instead of at the next stage.
- **Solo default strategy (2026-12-12):** a one-actor scene starts on Arouse self (was Passive: the normal default Arouse all needs a partner). Group scenes keep the role defaults (normal: Arouse all).
- **Stage dwell (stage by enjoyment) (2026-12-12):** each stage plays its clip once (HKX duration, longest position; 4 s when unknown) before the next step forward. Presses had taken a solo staff scene from stage 1 to the orgasm in 13 s. The orgasm's jump to the final stage is unchanged.
- **Continue after an orgasm ended the scene (2026-12-12):** picking another animation from the last-stage menu reset enjoyment to 0, but the stall check kept the old high (97) and ended the scene after 30 s. The high now resets with the enjoyment.

### NPC actions and dialogue
- **NPC Stop never offered (2026-12-07):** `SEXLAB_STOP` used PublicAPI decorators in eligibility, which SkyrimNet reads as empty (0 of 617 surfaces in all logs). Now native `get_faction_rank` on the victim faction (rank 1 = victim alone); the setting off unregisters the action.
- **Agreed instructions ignored (2026-12-07):** dialogue decisions now wait for the line's own thought, see the instruction the line answers ("Bob said to Nia: …"), and follow it when the answer agrees. The standing order's giver can replace it; an agreed change becomes a standing request.
- **uuid errors in dialogue prompts (2026-12-12):** `0050_sexlab_activity.prompt` skips `thread.actors` records without a `uuid` (a slot snapshotted before `SetActor`), which had logged `actor_record.uuid not found` / `Invalid actor UUID`. Verbose logs `[SNSL DEBUG 0050] actor record without uuid skipped`.

### Mini-game
- **Standing orders (2026-12-06):** an agreed order / request (comply, give-in, DOM roll) is kept as the actor's standing order. Dialogue and plain-punishment decisions only leave it at `sexlab.minigame.order_break_confidence` (default 0.9; 0 = off); a break adds "<name> disobeyed <by>'s order to …" as a punish reason. The strategy decision push and `minigame_strategy.prompt` show the standing order. Before, a slave ordered to Arouse self was back on Passive / Deny self within ~40–70 s (30 s hold, then a p=0.66 dialogue answer).
- **Unrelated punishments (2026-12-06):** a plain punishment whose reason is not the strategy (DOM's "showed disrespect") no longer tells the decision it is punished for the current strategy (it switched an obeying slave to Passive at p=0.83), and no longer counts toward `max_serial_punishment_rejects`.
- **Punish menu (2026-12-07):** the current strategy's reason is first and preselected.
- **Punish reason from another mod (2026-12-01):** `SkyrimNet_SexLab_OrgasmEngine.SetReasonPicker(Actor, String modEvent)` lets a mod (SkyrimNet_DOM's wheel) pick the punish panel's **custom** reason: the entry hides the panel and sends the mod event (strArg = object FormID); `SkyrimNet_SexLab_WebUI.Punish_Reopen(String reason)` reopens the panel on the kept values.

### Orgasm engine
- **Starting enjoyment cap (2026-12-06):** new manifest float `sexlab.enjoyment.seed_max` (default 25). `BeginScene` clamps the SexLab seed (arousal-derived in P+) to it, so an aroused actor no longer starts near 80 and orgasms at stage 1. Log `jitter … seed X (sexlab Y)`; the config line adds `seed_max=`.
- **Late StageStart re-began an ended scene (2026-12-06):** `Scene.psc` sets `engine_ended` in `AnimationEnd` just before `OrgasmEngine.EndScene`; `Engine_BeginScene` returns while it is set (trace `--- skipped: scene ended`). `Tick` also skips a scene for 1 s after a fresh `BeginScene` (`kStartGrace`), so `SetDomSlave` / `SetSceneBlocked` land before any orgasm test.

### WebUI
- **Rape word (2026-12-12):** turning rape white stops filtering the rape-related tags (`rape_tags.json`: aggressive, forced, ...) and spanking, sexual, cuddle and loving: red ones go grey, nothing turns red. Also when the victim default turns it white.
- **Selected list vs filter (2026-12-12):** chain / in-thread animations the filter does not match show only in the selected list on top, not among the matches below, and no longer count in "animations N/M" (`_pinned` rows from `_also_registries`).
- **Scene creator empty (2026-12-07):** an empty opening query drops rape, then bound, then sexual (before the gender downgrade).
- **cuddle filter word (2026-11-30):** new derived AnimDB tag `cuddle` (`cuddle_tags.json`: cuddle, cuddling, cuddles, spooning, spoon, snuggle, snuggling, snuggles, cuddlefrombehind, also as a whole name word; `AnimationDB.cpp` `kCuddleTag`). The fixed words now read sexual, vaginal, oral, anal, **cuddle**, bound, rape, necro. The broad `cuddling` synonym cluster also holds spooning / spoon / snuggle(s/ing) / cuddles.
- **loving filter word (2026-11-30):** new derived AnimDB tag `loving` (`loving_tags.json`: loving, romance, romantic, lovemaking, sensual, intimate, passionate, lovingkiss, also as a whole name word; `AnimationDB.cpp` `kLovingTag`). SexLab's built-in packs tag their romantic animations `Loving`. The fixed words now read sexual, vaginal, oral, anal, cuddle, **loving**, bound, rape, necro. The broad `loving` synonym cluster also holds romantic / lovemaking / sensual / intimate / passionate.
- **Cuddle intent (2026-11-30):** turns cuddle white and sexual, bound, rape, necro, aggressive and spanking red. The next pick puts the extra words and their auto defaults back (`SC_CUDDLE_SUPPRESS`, `SC.intentExtra`).
- **Intent pulldown grid (2026-11-30):** row 1 is sexual / cuddle / kissing / custom; each following row is one act (prepare, vaginal, oral, anal, clean), one column per actor in cast order (`scIntentGrid`, `SC_INTENT_ACT_ROWS`).
- **Description Editor actor arrows (2026-11-30):** the Actor table's ▲▼ now show in a live scene during and after an animation pick too (`DE.animChanged` removed). A reorder re-renders the Intent pulldown columns. The commit reorders first, then switches the animation.
- **Lap pillow is cuddle (2026-11-30):** `cuddle_tags.json` adds `lappillow` (Ace_LapPillow).
- **Description Editor reorder during a pick (2026-11-30):** ▲▼ now reorder the pick's seating (`DE.pendingSwitch.order`). The pick goes out in one commit with the new order (ChangeActors, then the switch). Before, a second stale commit switched the scene back to the old animation.
- **Description / tags column (2026-11-30):** the animation tables' description header is a pulldown (description / tags), with a substring filter field under it in the filter row.
- **Reorder crash fix (2026-11-30):** with SexLab 1.6x, a Description Editor ▲▼ that only swaps the same two actors now uses `thread.ChangePositions` (the PgUp / PgDn swap, `LastStage_ApplyOrder`) instead of `ChangeActors`. `ChangeActors` crashed in `SexLabUtil.dll` (`IsInPosition` with a None marker) after its aliases were cleared. Creature pairs keep their order.
- **Last-stage list `*` (2026-11-30):** the selected line shows `*` (the next key starts it), next to `-` above and `+` below (`hud.html` `listMarker`).
- **Cuddle line uses the cuddle intent (2026-11-30):** opening the editor from the list's cuddle line applies the Intent pulldown's cuddle pick (preset `intent: "cuddle"`, `deApplyListPreset`). The automatic pick requires the derived `cuddle` tag and suppresses sexual, restrained, rape, necro, aggressive and spanking. If nothing matches, it falls back to the old `nonsexual` filter (`cuddle_wide`).

### Diagnostics
- **Visibility probe (2026-12-12):** the SexLab log records each actor's alpha / disabled / 3D-loaded / culled state at every stage and scene end (`Visibility:`), and any change in between (2 s poll), for the invisible-actor bug.

## [0.37.10](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.10) — since [0.37.9](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.9)

### Animations (untested)
- **Descriptions from OStimNet (2026-11-29):** new pack `animations/OStimNet/`: 340 anidata 3.0 files named `<SLAL id>.json`, generated from OStimNet's per-scene descriptions for the Billyy, Leito, Anubs and Nibbles SLAL animations (credit: the OStimNet authors). OStim ports play the SLAL HKX, so each OStim scene is matched to its SLAL stage and actor by the HKX bytes. Hand-authored packs win, except v1-style files (a stage with an empty description or no `{{…}}` placeholder) that OStimNet covers in full; those are replaced, keeping their `clothed`, `orgasm_expected`, `speaking_modifiers`, `tags` and `transitions`. Animations with a description, on the same 1614-animation load order: **265 → 573** (Billyy 175 → 284, Anubs 3 → 111, Leito 12 → 58, Nibbles 1 → 40; simulated for 0.37.9, matches the in-game table for 0.37.10). Untested: the in-game stage-editor check on the generated ids.
- **GoodProvider anidata (2026-11-29):** new and updated files (e.g. `b_b_4pgang7`, `b_b_cg2squatt2`, `b_billyy_alchemyworkbenchfuck`, `werewolfmissionary`, `zynlesbian`). Conflict fixes for descriptions that never reached the AnimDB: `4uDIK Cowgirl.json` had case-conflicting `Stage n` / `stage n` keys; a description-less `Ace SittingApproach.json` beat `ace_sittingapproach.json`; the Yamaha `B_B_SpoonA.json` beat the GoodProvider one (removed; its `orgasm_expected` moved over); `Billyy Armbinder Rev Cowgirl.json` had no `version`.

### WebUI
- **Animator table (2026-11-29):** Settings › Animation database shows `Animator | Described | Total` per animator, ending in a Total row. The animator is the first word of the animation name (case-folded; one-animation groups fold into Other); described means any stage has a description (`AnimationDB::RowHasAnyDescription`, same as the Scene Creator `described` filter); disabled rows count. `AnimationDB::AnimatorCounts()`, `cfg.animators` in `InvokeConfigureSettingsPanel`, `renderAnimatorTable()`. In game: 573 described of 1614.

### Build
- `tools/ostimnet_to_anidata.py` (stdlib only) regenerates the OStimNet pack; see [docs/developers/ostimnet-anidata.md](docs/developers/ostimnet-anidata.md). Cache in `tools/.cache/` (gitignored); top-level `animations/` (raw pack input) is now ignored.

## [0.37.9](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.9) — since [0.37.8](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.8)

### SexLab P+ (untested)
- **Descriptions for SLSB scenes (2026-11-29):** on SexLab P+ with an SLSB-converted SLAL pack (e.g. the Billyy SLSB patch), every scene showed up but none had a description; classic SexLab had them. Shipped anidata is named `<SLAL id>.json` (`B_B_Amazon.json`), while a P+ SLSB row's registry is the scene NanoID and its name the display name, so `LoadAnimJson` matched neither. `SlsbLoader` now sets `_anim_file` to the SLAL id from the scene's first event (SLSB keeps SLAL event names `<id>_A<n>_S<n>`, so `B_B_Amazon_A1_S1` → `B_B_Amazon`), stored in the new AnimDB `anim_file` column; `LoadAnimJson` tries `<registry>` → `<anim_file>` → `<name>`. The source stamp `@slsb_anim_file` forces one SLSB reparse, and rows stored before the column existed reload their anidata once. The Papyrus P+ walk (C++ SLSB registry off) still sets no `_anim_file`.

### Docs
- `docs/authors/animations.md` (anidata file naming for P+ scenes) and `docs/developers/sexlab-pplus.md` (the `<anim_file>.json` lookup) cover the SLAL id fallback.

## [0.37.8](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.8) — since [0.37.7](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.7)

### DOM slaves
- **Stages follow DOM (2026-11-28):** when a DOM slave is the stage primary, the animation shows where DOM stands. While orgasm is impossible, the slave's level (its way to DOM arousal 100, level 0–25) moves the stages from 1 up to the third-to-last. The scene goes to the second-to-last stage in a single move two passive arousals before she can become aroused, or when DOM says orgasm is possible. Becoming aroused and the melt roll can happen in the same step, so waiting for "possible" let her melt before that stage played. The melt goes to the final stage. Before, the level used the plain enjoyment bands, so an unaroused slave reached stage 3/5, and the 60 s stage cap could push NPC-only scenes to the final stage while orgasm was impossible. The cap is now off for a DOM primary (`OrgasmEngine.cpp` `StageFollowPrimary`, `StageHoldCap`). The passive arousal rate doesn't change.
- **Orgasm-expected acts without a V/A/O tag (2026-11-28):** a DOM slave in an orgasm-expected position whose animation has no Vaginal / Anal / Oral tag (e.g. APFisting) never came: DOM has no act base for it, so every step roll exited `no act base`. `Scene.Engine_SetSkills` now records the position's `orgasm_expected` (`Handler_DOM.SetSceneExpected`, stub in `Handler_DOM_Interface`), and `PlayedBase` then uses the lowest of DOM's vaginal / anal / oral multipliers. DOM's `had*Sex` flags are not touched.

### Bondage panel
- **Plugs listed (2026-11-28):** Plug Vaginal / Plug Anal now list soul gem, inflatable and the other standard plugs from every DD mod, and Piercing Vaginal lists its devices. A worn plug now shows as equipped. Before, only the Pears of Anguish showed. The catalog skipped every device without DD's `zad_Lockable` keyword, and plugs and piercings don't have it because the belt holds them in (`BondageCatalog.cpp` `GroupsFromDatabase` / `GroupsFromArmorScan`). The `GetDatabase` log line now also gives a per-group count.

### Injury Engine
- **Whip actions off with Injury Engine (2026-11-28):** `SexLab_Punish_Whipping_Oral_Target` ("Whip") and `SexLab_Punish_Whipping_Oral_Speaker` ("Whip (by target)") gain the eligibility rule `get_global_value injury_engine_installed != 1`. Injury_Engine.esp's GLOB `injury_engine_installed` (0x82B) is a constant 1, so with Injury Engine loaded NPCs torture through its `TortureBegins` actions instead; without it the global is missing and the actions stay on.

### Docs
- New [docs/reference/devices.md](docs/reference/devices.md): every device BondagePanel lists from its file catalog, as the nested pulldowns show it, plus how the live catalog differs. `docs/developers/orgasm-engine.md` covers the DOM stage bands, `StageHoldCap` for a DOM primary and the act base fallback.

## [0.37.7](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.7) — since [0.37.6](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.6)

### Options key and hotkeys
- **HUD aid row (2026-11-27):** *aid* (Num Enter) moved to the bottom row beside *ask* (Num .), since they mirror each other: `Num 0 | Num . | Num Enter`. The row above is now deny / end / free camera.
- **No decision = obey (2026-11-27):** with no SkyrimNet decision (SkyrimNet off, no decisions provider, strategy decisions off, a failed request), an asked / ordered / punished NPC now switches to the requested strategy (asks used to do nothing; a punishment picked the order key or Focused, ignoring the punished-for request). It is narrated "agrees to …". A Diary of Mine slave rolls DOM obedience instead, now also for asks and plain punishments, and obeys more often the firmer the request: ask strength 1.0, order 0.75, punishment 0.5 (`Effect_DomOrderRoll` gained a `strength` arg; `Handler_DOM.RollOrder` passes it to `WillObey`).
- **Join an NPC scene (2026-11-27):** Num 0 at an NPC-only scene is now called joining. The HUD reads "with *npc*" and *leave* (was "as *npc*" / *release*), and the dashboard key is **Auto play / join key**. Narration names the player: arouse / calm presses now reach the silence-nudge summary ("Bob focused on Nina's pleasure"; before, they were dropped), speed reads "Bob has Nina pick up the pace", end reads "Bob stops …" (both named the NPC), and AnimEngine deny / allow names the player.
- **Windows numpad layout (2026-11-27):** auto play / take control `key_auto_play` default is now VK 96 (**Num 0**, DX 0x52); every Windows keypad has it, unlike Num =. Same config path (unreleased since 0.37.6), so a saved 146 stays on Num = until it is reset in the dashboard. The HUD grid follows a Windows numpad: top row options (Num /), start (Num \*), slower (Num -) with the list's *up* beside it; then calm, arouse, faster (Num +) with *down* beside it; prev / pause / next; deny / end / free camera / aid (Num Enter); bottom row a wide *auto* cell (Num 0) and *ask* (Num .). No other default key changed.
- **Remap (2026-11-26):** auto play / take control `key_auto_play` default VK 146 (**Num =**, DX 0x8D; most PC keyboards lack it, so rebind); options `key_options` default VK 111 (**Num /**), now a toggle: no list → `Options_Request`; mid-scene list up or the NPC still deciding → `Scene.Options_Close` (hide, stage kept; a late answer is ignored); a last-stage list can't be hidden (cell dimmed). New **start key** `sexlab.hud.key_start` (VK 106, **Num \***): a list key only (`BindListKeys`), selects on any list; its HUD cell sits over *up* and shows only while a list is up. The options cell reads *options* / *…* / *hide*. The bullets below give the 2026-11-25 keys.
- Auto play / take control moved from Num \* to **Num /**: new dashboard setting `sexlab.hud.key_auto_play` (VK 111, Num /) replaces `sexlab.hud.key_take_control` (a saved custom key must be set again). The HUD cell moved to the top row over Num 8.
- New **options key** `sexlab.hud.key_options` (VK 106, Num \*, cell over Num 9). Mid-scene, `Scene.Options_Request` asks the NPC (`last_stage.prompt` with `mid_scene`) for a line of the choice list while the animation keeps playing: no stage hold, no deadline. The list comes up on the pick, and the cell reads *next*. Num \* starts the line, Num -/+ move, Num 4 closes it, and Num 6 / Enter / Space keep their jobs (`Hud` `g_listMid`, native `LastStage_SetMid`). On the final stage it becomes the last-stage list on the same line (`LastStage_MidToLast`), with no new decision. Num \* also selects on the last-stage list.
- Letting go of a driven NPC (the auto play / take control key) while its options list is up or still deciding now closes the list (`LastStage_Poll` / `LastStage_OnDecision`: `list_mid && !LastStage_SeesList()` → `LastStage_Close`). Before, it turned into an NPC-only list and committed the NPC's pick at once: the animation switched, or a stop pick ended the scene. A re-driven list also lost its mid-scene HUD mode.
- A key bound to Num = now works on keypads that have a real **=** key (USB / Mac keypads). DirectInput reports that key as scancode 0x59, not `DIK_NUMPADEQUALS` 0x8D, so nothing fired: no take control, no HUD. `KeyHandler` (`WebUI.cpp` `KeyCode`) now reads 0x59 as 0x8D for every binding. With the WebUI closed, it also logs `KeyHandler: key dx=… has no binding` once per unbound key, so a key that does nothing shows its code in the log.
- `StrategyDecision::RequestLastStage` returns -1 (was 0, stop) on every failure. The options list then highlights its first non-stop line; the last-stage list still maps it to stop.

### Ask before a scene
- New dashboard select `sexlab.start.ask_player` (Animation Selection): `always` (default), `never for rape`, `never`. `Scene_Creator.SkipAskPlayer` gates `YesNoDialog` in `SelectAnimations`; `never for rape` skips when `num_victims > 0`. A skip acts like Yes: `TryOpenSceneCreatorMenu` when `PlayerSelectorOn(num_victims)`, else `BUTTON_YES_RANDOM` (AnimDB by tags / SexLab picks).
- Only the Scene Creator's Start starts a scene: `ContinueAfterSceneCreator` releases on any other `_action` (Escape `cancel`, `close`), asked or not.

### Animation Selector setting
- `sexlab.tags.player` (bool) is replaced by select `sexlab.tags.player_mode`: `always` (default), `never for rape`, `never`. Global `Scene_Creator.PlayerSelectorOn(victims)` replaces every Papyrus read (`ContinueAfterYesNo`, `SelectAnimations`, `SelectAnimationsDialog`, `Scene.LastStage_SelectorOn`, `Menu.Open_WebUI_Target`, MCM). C++ `ArmSceneSelector` arms Open for anything but `never`; `SelectAnimations` drops `force_open_selector` to random when `never for rape` meets `num_victims > 0`. Unset falls back to the old bool (true = always, false = never).

### Femdom first
- Every aggressor female and every victim male (was: every aggressor female, any victim): the Scene Creator adds `femdom` (`scApplyFemdomDefault`). `scDropFemdomIfEmpty` drops it when the first query after the add is empty (`femdomProbe`); `femdomNoMatch` keeps it out until the cast stops wanting it.
- Default pick with no selector: `Scene_Creator.TryFemdomFirst` (`WantsFemdom`, `CastGender` 1 / 0) queries the full tags plus `femdom` first, in `ResolveAnimationsFromTags` and the `SelectAnimations` tag fallback. A hit keeps the tag; no match drops it and the pick goes on as before.

### DOM slaves
- DOM rolls its own orgasm (e.g. on SexLab's `OrgasmStart` when the partner orgasms) and ignores the deny. The narration already dropped such a melt, but the HUD still flashed, counted the orgasm and reset enjoyment. `Handler_DOM.DOMSlave_Orgasmed` now drops a denied melt before `NoteExternalOrgasm` (new `Scene.IsOrgasmDenied`), and the DOM step label reads `orgasm denied` instead of `just orgasmed` while the deny holds.
- DOM slaves can orgasm in SexLab again when DOM's own act flags are stuck off. New `Handler_DOM.SyncSceneActs` (stub in `Handler_DOM_Interface`), called from `Scene.Engine_SetSkills` per DOM slave at scene start and on each animation change: it clears `DOM_Mind.SetOStimDriven(false)` and ORs the scene's vaginal / anal / oral acts into DOM's `had*Sex` flags. `StepRoll` traces its `cannot orgasm` / `no act base` exits.

### Prepare list
- After a prepare the player sees the full last-stage list; only the NPC is limited. `LastStage_BuildLines` no longer returns early: it builds the cast's normal lines, then `LastStage_PrepareAi` (was `LastStage_PrepareLines`) sets `list_ai` to stop + the prepare's vaginal (and anal for a cock) keys, appending a prepare line the full list left out (anatomy, creature pair). The `LastStage_AiLimited` pass is still skipped after a prepare. Before, a cock prepare showed the player only End scene / Start vaginal / Start anal.

### Cum on body descriptions toggle
- New dashboard bool **Add cum on body descriptions to prompt** (`sexlab.prompt.cum_on_body`, Prompt, **default off**). `0416_sexlab_cum.prompt` now also gates on the new C++ decorator `sexlab_cum_in_prompt` (`Config.cpp` `RegisterDecorators`). Behaviour change: the warm / drying cum bio lines are hidden until this is turned on. Cum tracking, expiry (`sexlab.cum.duration_hours`), the orgasm narration cum clause and Clean Cum (action and TargetMenu) are unchanged.

### Who is the victim
- The 10 speaker-victim / target-victim actions (`SexLab_Sexual_Assault_*`, `SexLab_Punish_Rape_Target[_By_Target]`, `SexLab_Punish_Spanking[_Victim_Nude]_*`, `SexLab_Punish_Whipping_Oral_*`) name the victim and the attacker in `description`. Before, "sexual assault on [speaker]" made the LLM pick `SexLab_Sexual_Assault_Speaker` for an attacking speaker, so the attacker became the victim. Names, labels and functions are unchanged.
- `0550_sexlab_narration.prompt`: on a `direct_narration` with embedded actions offered and the speaker in no live thread, add a line saying a narrated sex act or assault involving the speaker starts only from their ACTION line, even as the victim. The base prompt asks for an ACTION only when the speaker "agrees to, starts or does" it, so a narrated rape of the speaker started nothing.

### SexLab P+ missing animations (untested)
- P+ `GetPositionSexA` is a mask of the sexes a position allows. `PPlus.PositionGenders` folded Male|Female and Female|Futa into male and CrtMale|CrtFemale into male creature, so gender-matched queries dropped most solo and female-creature rows (player log: 1578 rows, solo `gender_match` 0–2 results, `fc` 26 vs `mc` 125). Female|Futa now maps to female. The new `PPlus.PositionAnySex` fills a new AnimDB row field `pos_any_sex` (column added by `MigrateSchema`, `_pos_any_sex` in row JSON). `PosGenderFits`, `SlotsOf`, `SeatForMatrix` and `OrgasmFits` treat those positions as either gender (human vs creature only). The WebUI seating (`scOrderForAnim` fills them last, `scMatrixOrder`) does the same, and the AnimDB row gender column shows `*` / `C*`. `SlsbLoader` has the same mapping.
- `AnimDb_PushRow` native gained a trailing `int[] pos_any_sex` (1.6x walk passes None). Rows built before this need **Rebuild AnimDB**; a non-forced resync also refreshes them, because `pos_any_sex` is part of the unchanged-row check.

## [0.37.6](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.6) — since [0.37.5](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.5)

### Solo scenes
- `Scene.GetDescriptionFromTags`: `solo = num_actors < 2 || dom_name == ""`. The masturbation branch runs before the act chain when the scene is solo or tagged `masturbation`: "X is masturbating[ with a toy]." solo, "X is masturbating in front of Y." with a second actor. The partner chain always appends `dom_name`. Before, a P+ toy anim tagged `F,solo,Masturbation,Toys,Vaginal,Oral` read "X is receiving vaginal sex from."
- `Scene.Engine_SetSkills`: `SetSceneActs` and the Lover's Ledger `vaginal` / `anal` first-times run only with 2+ positions; `StageStart_NarrateStart` calls `LoversLedger.FirstTimes` only with 2+ positions.

## [0.37.5](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.5) — since [0.37.4](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.4)

### Intent pulldown
- `index.html`: `scRenderIntentPulldown` / `scIntentOptions` / `scApplyIntent` (`SC.intentSel`, `info.intentSel`) in Animation Selection, the Scene Creator and the Description Editor. Options: sexual, kissing, cuddle, `vaginal:<fid>` (pussy only), `anal:<fid>`, `oral:<fid>`, `prepare:<fid>`, `clean:<fid>`, custom. `SC_INTENT_WORDS` / `scIntentWordsReset` clear the other intent words on a pick; `scIntentAfterWordClick` moves the pick only for intent words and GenderPanel words; `scIntentDefault()` is sexual unless `SC.suppress` has sexual.
- The menu is a grid of 8 rows (`.intent-pulldown`); `scIntentGrid` places each option so one act's group stays in one column (`decorateDisplay` on `createPulldown`).
- Position-0 pin: `scSeatFirst` / `scSeatFirstFor` (directed acts; a cock's oral / clean / prepare pins the giver; none for oral / clean / prepare while gender is grey). The pick sets gender white with a `grey-keep` downgrade step. AnimDB: `CastOrgasm::first` (`_first`), `FilterSpec::cast_any_sex` (`_cast_any_sex`), `SeatForMatrix(row, cast, anySex)`, new native `AnimDb_SeatForMatrixEx(registry, sexes, orgasms, first, anySex)`. DE picks send `_seat_first` / `_seat_any_sex`.
- Per-entry intent: `info.chainStamps[i]`, `_chain_intents: [{_index, _registry, _act, _intent, _giver, _receiver, _part}]` and `_chain_pos` on chain commits, picks and Scene Creator starts; `chainEdit` keeps repeat entries. Scene: `ai_regs` / `ai_intents` / `ai_acts` / `ai_givers` / `ai_receivers` / `ai_parts` (old saves backfilled in `AnimIntent_Ensure`), `AnimIntent_Note` / `AnimIntent_Apply` / `AnimIntent_Seat` / `AnimIntent_FromChainJson`; state pushes `_anim_intents`. `SetChain` keeps repeats (128 slots, `ce_*` arrays, `chain_pos`, `ChainPlayingIndex`, `ChainSyncPos`, `ChainEntryToIntent`); `LastStage_ChainNext` / `ChainEnds` walk from the playing entry.
- HUD: `OrgasmEngine::SetSceneIntent` / `SceneIntentOf` (`SceneState::intent`), native `SkyrimNet_SexLab_OrgasmEngine.SetSceneIntent`, HUD JSON `intent`; `hud.html` labels the stage row with it. `Scene.Engine_PushIntent` runs on stage inputs, clean mode, intent notes and both `_intent` commits.
- The per-actor clean tag words are gone from `scRenderAvailableTags`; the animation table header `genders` → `orgasm`.

### Clean
- New actions `SexLab_Clean_Cock` ("Clean or prepare cock") / `SexLab_Clean_Pussy` → `Actions.CleanScene(speaker, target, part, style)`. In a shared scene it calls `Scene.Clean_FromAction` (no-op when the same clean already plays); otherwise `Scene_Manager.Clean_NotePending` + `StartScene_Event` (tags blowjob / cunnilingus, setting `no_penis`), picked up by `Scene_Creator.Setup` (`Clean_TakePending`, 60 s).
- Scene: `Clean_ArmActors` / `Clean_Begin` / `Clean_Poll` / `Clean_Finish` / `Clean_Clear` / `Clean_EndForSwitch`, `Clean_FromCommit` (WebUI `_clean`), `SetStartClean` (Scene Creator start). Nobody is expected to orgasm; while a clean owns the animation the no-primary hold steps every `sexlab.clean.seconds` (int, default 10). `Clean_AtListStage` is `Stage >= 3` (3+ stages); `Clean_Finish` sets `SetEndHold(true)` and opens the last-stage list (`list_after_clean`, floored at 2 × the stage length) instead of ending the scene.
- New native `SkyrimNet_SexLab_OrgasmEngine.SetSceneCleaning` (`SceneState::cleaning`): HUD JSON `cleaning`, `StepSceneSpeed` ignores pace presses, the HUD / `StrategyDecision` key lists drop slower / faster.
- Narration: `Clean_StartSentence()` at the start; `AnimationEnd` uses `MouthEndSentence` for a clean / prepare (orgasm stash dropped, no afterglow). See `docs/reference/orgasm-narration.md`.
- Clean queries and the clean preset suppress `dildo`. `sexlab_clean_cum` is described as wiping with a cloth or hand and points to Clean pussy / Clean cock for the mouth.

### Prepare
- New actions `SexLab_Prepare_Cock.yaml` / `SexLab_Prepare_Pussy.yaml` (`Actions.PrepareScene` / `MouthScene`). Scene `clean_kind` ("clean" / "prepare") through `Clean_ArmActors`, `SetStartClean`, `Clean_FromCommit` (`_kind`), `Clean_FromAction`, `Scene_Manager.Clean_NotePending(..., kind)` and `Scene_Creator.Clean_Set(..., kind)`.
- The prepared actor keeps passive gain. `Clean_Finish` sets `list_after_prepare` / `prep_*`; `LastStage_PrepareLines` builds stop + vaginal (pussy) or vaginal / anal (cock); `LastStage_OptionsJson` adds `prepared`, which `StrategyDecision::RequestLastStage` passes to `sexlab/last_stage.prompt`.
- New native `SkyrimNet_SexLab_OrgasmEngine.SetScenePreparing` (`IsScenePreparing`, speed lock as a clean); HUD JSON `preparing`.

### Last stage
- Lines are built per cast (`Scene.LastStage_BuildLines`: `list_keys` / `list_labels` / `list_acts` / `list_parts` / `list_giver` / `list_receiver`). Choice codes are line indexes; `LINE_NEXT` 6 → 100, `LINE_MID` 101, `LINE_FORCE` 102. Natives changed: `WebUI.LastStage_Show(index, advance_key, next_name, String[] lines)`, `WebUI.LastStage_Request(sid, caller, castNames, playerInScene, String optionsJson)`; `Hud::LastStageShow(..., lines)`, `kListNextChoice` 100.
- `StrategyDecision::RequestLastStage(..., optionsJson, done)`: context `options` / `victim_name` / `aggressor_name`; `last_stage.prompt` words each option (victim framing for stop / cuddle / clean). At the orgasm limit the NPC may pick only stop / cuddle / clean.
- Directed lines: `LastStage_OrderedCast` / `LastStage_ApplyOrder` (`thread.ChangePositions`) before the switch; oral / clean seat by `SeatByMatrix(reg, OrgasmsFor(receiver))`.
- Description Editor from a line: `LastStage_PresetJson` (tags, `filter`, clean fields), `deApplyListPreset` (lower-cases Papyrus values), `deListNeedsPick` greys continue until a pick; `list_editor_line` makes the pick run `Clean_Arm` + `LastStage_ApplyOrder`. `LastStage_Commit(true)` opens the editor once per list when Animation Selection is on.
- Player scenes: `LastStage_Snapshot` / `LastStage_Poll` set no list deadline while `LastStage_SeesList`.
- `Orgasm_ApplyGroup`: when `Ending_WillJump`, `Ending_Check` runs before the `SexLabForceOrgasm` loop.

### Animation filter
- The gender pulldown became `scRenderGenderButton` + `#gender-panel`: `SC.filterBy` is the match (`none` / `gender` / `positions`), `SC.orgasmBy` `{fid: 1|0}` (grey absent). AnimDB `_orgasm: "cast"` with `_cast_orgasm: [{_sex, _orgasm}]` (`_orgasm` 1 / 0 / -1); `AnimationDB::SeatForMatrix` decides `OrgasmFits`. New native `AnimDb_SeatForMatrix(registry, Int[] sexes, Int[] orgasms)`. Scene `SeatByMatrix`, `OrgasmsFor`, `OrgasmsFromMatrix` (`_orgasm_matrix` in `ApplyWebUICommit`).
- Gender grey sends `_cast_any_sex` with any matrix; `AnimIntent_Seat` seats an oral with `anySex` before the position rule.
- Futa: `MatchesFilter` needs every human intersex for `allfuta` / `futaall`, at least one for `futa` (`FutaFits` / `FutaCastOf`); `RankGenderTier(row, cast, intersex)`; rank queries send `_intersex`.
- `LastStage_OrgasmMode` cuddle `none` now applies. `scBoundActive` (white or worn) replaces `scBoundEnabled` for the rape skip-red rule.

### Scene Creator and Description Editor
- Animation tables get a `col-cur` column (`curCellHtml` / `animMakeCurrent`) with `C` on every non-current row. Scene Creator: the first chain entry is current; `scChainOp(..., 'current')` moves an entry to the top (`chainEdit` op `front`). Description Editor: a row click adds without making it current; `deMakeCurrent` adds an unlisted row and makes it current.
- Scene Creator: the opening random seed (`SC.chainSeeded`) is gone; `Scene_Creator.ResolveAnimationsFromUI` hands SexLab only the chain's first animation.
- Description Editor: `deClickAnimRow` removes a listed row and adds any other; a pick of a listed animation takes its stored intent; `DE.animChanged` hides the Actor table's ▲▼.

### Mini-game strategies
- Keys renamed: `mutual` → `arouse_all`, `selfish` → `arouse_self`, `selfless` → `arouse_others`, `focused` → `arouse` (`ParseStrategy` keeps the old names as aliases). `tease` dropped; id 7 is `deny_others` (`Strategy::kDenyOthers`, also in `OrgasmEngineAPI.h`). `strategies.json` `order` / `choice` lead with "arouse". Manifest default strategy options renamed.
- One-orgasm defaults: `DefaultStrategy(sc, st, target&)` gives `arouse_self` to the `SoleExpected` actor and `arouse` on them to every other non-victim; re-defaults on an `AnyExpected` / `SoleExpected` change (`kRedefaultQuietSecs` 5 s).

### Stages
- `OrgasmEngine::StageFollowPrimary` steps forward one stage at a time, each step after `kStageStepMinSecs` (4 s) on the current stage.
- `StageHoldCap`: 0 for a player scene (`hasPlayer` or a `playerDriven` actor) with a primary; with no primary, the stage's own timer when it has one (was at least `stage_hold_max`).
- `Victim_StageStart` / `Victim_Poll`: a no-primary stage gets its `NoPrimary_StageStart` hold again when stages stop following enjoyment (1.66 with AutoAdvance off left it stuck).

### Victim scenes
- `Ending_Forced` / `Ending_Enabled` / `Ending_Target` force target 1 for a victim scene staged by enjoyment, so `sexlab.ending.enabled: false` no longer loops 3 → 1. The mid path shows the last-stage list ("Next: ..." preselected) before switching.
- `SEXLAB_STOP`: rule 2 is `SkyrimNet_SexLab_Faction_Victim < 0 OR sexlab_scene_actor_count == 1`. New C++ decorator `sexlab_scene_actor_count` (`Decorators::SceneActorCount`), also in WebUI `EvalCondition`.

### Locked actors
- New `Scene_Manager.WebUI_ForceUnlock(Actor) global` (ends our scene, releases a creator, `AnimEngine_End`, `Locker.Unlock`; returns `ok` / `error:<why>`) and `FindCreatorByActor`. It also ends a foreign SexLab thread and a running OStim thread (`OActor.GetSceneID` + `OThread.Stop`, only with `OStim.esp`).
- New native `SkyrimNet_SexLab_Locker.ClearOstim(Actor)`: removes a stale `OStimActorCountFaction` membership.
- Scene Creator `scLockedNearbyActors` lists `locked` / `sexlab` / `ostim` actors last (`tr.pos-locked`); the 🔒 opens `confirmDialogOpen`. Control Panel `renderControlActorPulldown` shows the 🔒 and asks to unlock.

### Scene that never started (untested)
- `Scene.AnimationEnd`: a thread SexLab ends before its first `StageStart` (`status != STATUS_ACTIVE`; P+ sync / recovery / sheathe failure, or another mod ending it) gets no finish DN, no afterglow ("failed to orgasm") and no orgasm overflow. An `Action_Stop` still narrates its stop line alone. Trace: `thread ended before it started animating`.

### Bug Fixes
- `Actions.StartScene_Event`: `IsCunnilingusOnly(tags)` puts the giver at SexLab pos1 and the receiver at pos0.

### Build
- New compile header `Headers_Source/OStim/OThread.psc`; `OActor.psc` gains `GetSceneID`.

## [0.37.4](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.4) — since [0.37.3](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.3)

### Scene style
- Style (gently / normally / forcefully) no longer changes animation playback speed. It scales passive enjoyment gain (Mini-game mode and DOM slaves) by `OrgasmEngine::kSpeedLevels` = 0.8 / 1.0 / 1.1. See `docs/developers/orgasm-engine.md`.
- New natives `SkyrimNet_SexLab_OrgasmEngine.SetStyleLevel` / `ClearStyleLevel`, kept per actor in `g_styleLevels` because `Scene.ApplyStyleLevel` runs before `Engine_BeginScene`; the scene takes its first actor's entry. `Scene.ApplyStyleSpeed` / `ClearStyleSpeed` / `GetStyleSpeed` → `ApplyStyleLevel` / `ClearStyleLevel` / `GetStyleLevel`. `SceneState.speedScale` → `styleLevel` + `levelOffset`; `NearestSpeedLevel` removed.
- HUD Num − / Num + (`StepSceneSpeed`) step the passive level only: gentle (80%) / normal (100%) / forceful (110%).
- The "Animation speed" dashboard settings (`sexlab.speed.*`) are removed from `manifest.yaml`.

### Last stage
- `hud.html` last-stage list: each line has a `.last-key` marker column. The line above the selection shows `keys.list_up`, the line below `keys.list_down` (`listKeyShort`: "Num -" / "Num +" → "-" / "+"). `lastStageSelect` moves the markers from the cached `lastListKeys`. Only the text dims (`.last-text`), so the markers stay at full opacity.

### Scenes restarting (untested)
- `Scene_Manager.GetSceneByThread`: before adopting a thread this mod did not start, `ForeignStart_Note` traces its tid, state, hooks, tags, actors and seconds since our last scene ended (`ForeignStart_RecordEnd` in `AnimationEnd`). When the same actor set restarts within 15 s of an end 3 times in a row, it traces and shows once "SkyrimNet SexLab: another mod keeps restarting SexLab scenes (hooks: …)". Observe only; it never ends a thread.

### SkyrimNet 1.0.0 bug (untested)
- Fixed: `0050_sexlab_activity` / `0550_sexlab_narration` used `{% set sexlab.source %}`, which threw json 404 `unresolved reference token 'source'` on every full render when `sexlab_get_threads` arrived as a string (SkyrimNet 1-0-0-0), so NPCs got no scene context. The source is now `_sexlab_source`, and the fallback to `threads.json` is gated on `existsIn(sexlab,"threads")`. `docs/players/requirements.md` recommends SkyrimNet 1.1.1+.

### WebUI
- `ActionCatalog.cpp`: MainPanels honour `eligibilityRules` (`PassesMainPanelGate` in `BuildMainPanelsCatalog` / `FindMainPanelByKey`). New decorator `plugin_config_bool` (`[configFolder, path]`, via `GetForeignConfigBool`).
- New foreign MainPanel type `actor_form` (`IsForeignHostType`; `index.html` `#actor-form-panel`, `renderActorForm`, `afSave` / `afReset`): slider / number / toggle / select / text / readonly fields; Save sends only the changed ids as one JSON string to `applyFunction(speaker, target, "save", json)` with `closeWebUI: true`. First user: SkyrimNet_DOM's DOMSlaveDebug view.
- `setMainPanelData`: dispatch keys (`questFormId`, `scriptName`, `applyFunction`) also accepted lowercase.
- Fixed: a MainPanel gated off while open (e.g. DOM Debug mode turned off) stayed on screen. `FindMainPanelByKey(key, gated)`; close paths look up ungated; `BuildMainPanelsCatalog` drops and closes a gated-out selection; `configureControlPanel` hides the foreign hosts when nothing valid is selected.
- `actor_form` selects with more than 10 options open as a 3-column grid that fits the screen (`af-pulldown-wide`, `positionOpenPulldownMenu`); Ultralight draws no scrollbar, so the 50vh cap hid DOM's moods past `loyal`.

## [0.37.3](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.3) — since [0.37.2](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.2)

### DOM slaves
- A Diary of Mine slave's enjoyment bar shows the slave's DOM arousal in steps of 100: the fill is the position inside the current step, and the text on the bar names the step, from "orgasm impossible" to "orgasm very likely" (`Handler_DOM.DomLevel` / `DomStepLabel` / `StepProbability` replace `OrgasmMeter` as the bar source; `hud.html` step bar). It pulses from 94 once DOM could really orgasm; the % on the bar is the chance of the next roll.
- New setting "Display DOM slave enjoyment" (`sexlab.hud.dom_enjoyment`, default off): a list in the upper right while a DOM slave has sex, also in scenes without the player, with each non-zero value in DOM's orgasm decision, the roll's range and the threshold (`Handler_DOM.PushEnjoymentBreakdown`). See `docs/players/hotkeys.md`.
- Stages: a DOM slave leads the stage only after every other expected actor (`OrgasmEngine::PrimaryOf`), and a slave primary gets no stuck-stage punishment or stall end.
- Prompts: the speaker's arousal is the live DOM level for DOM slaves (`Decorators.cpp`), `decisions/sexlab/aid_accept`, `last_stage` and `minigame_strategy` get DOM's final instructions, and `0550_sexlab_narration` no longer calls a slave under level 25 aroused.
- "Enjoyment budget for strategy play": a DOM slave's share follows their DOM arousal (before, DOM slaves were exempt).
- Refusing to change strategy gives Diary of Mine the punishment reason "refusing to have sex". This covers refusing an ask or an order (including DOM's own obedience roll, which decides when SkyrimNet's decisions are off), and keeping the strategy after being punished for it. The reason is added once while it is still open, and it joins the Punish panel at once as "<slave> refused to comply with the sexual demands of <superior>" (`Effect_DomRefusedSex` → `Handler_DOM.AddRefusedSexReason` → `SkyrimNet_DOM_API.AddPunishmentReason`).
- DOM slaves count towards "Maximum serial punishment rejects" (see Mini-game).

### Animation chain
- The Scene Creator and the Description Editor's Animation Selection tab (renamed from "animation filter") list the scene's chain of animations at the top of the table. Click a row to add or remove an animation and use ▲ / ▼ to reorder. In the Description Editor, the current animation is blue; clicking it removes it from the chain, and clicking any other animation makes it current. The Scene Creator opens with one random animation from the least-played matches. All / None and the Description Editor's "SexLab current animations" list are gone.
- New **last animation** pulldown: what the last stage of the chain's last animation does. **end** stops the scene, **loop** makes the first animation the next one, **NPC choice** (default) asks the NPC as before.
- Last stage follows the chain: while there is a next animation (under **loop**, the first one after the last), it is the end list's top line, "Next: <animation name>", always selected for you, so the list's timeout plays it, and the NPC is not asked (`LastStage_ChainNext`). The other lines work as before. Scenes started outside the Scene Creator have a chain only after you edit it in the Description Editor.
- Fixed: Ctrl+clicking several animations in the Description Editor only used the last one. A plain click picks one animation, Ctrl+click adds more (Ctrl+click again removes one), and every pick is highlighted. On Start they all join SexLab's animation list (`_add_registries`, `WebUI_AddRegistryToThread`) and the last one plays. With no chain next, a last-stage list line that starts a new animation plays the next pick that hasn't played yet, including the list's timeout, NPC-only scenes and the victim-scene switch (`LastStage_LoadedNext`).

### Animation filter
- Scene Creator takes less room: the Positions title, range, override and Save share one row; the actor tables show four actors before they scroll, and the animation table gets the rest.
- Filter tags are plain text with counts, such as "sexual (76)", in the same white (must have) / red (must not have) / grey (no filter) colours as the animation-row words. Click a tag to cycle it. White and red tags come first, then the rest by count. The separate tags and suppress rows are gone.
- The tag words sexual, vaginal, oral, anal, bound, rape and necro sit on their own line under the filter field, with counts, and are always shown. They start as: sexual and vaginal white, oral and anal grey, bound, rape and necro red (bound, rape and necro still follow the cast: heavy bondage, a victim, a corpse). Vaginal stays white only while it matches at least one animation, so a male-only cast starts with it grey.
- The animation tables' `sort:` pulldown opens on `freq asc`: the animations started least often come first. `default` is still in the list.
- The animation list keeps at least eight rows. When the window is too short (common in VR), the Description Editor scrolls instead of squeezing the list down to one row.

### Mini-game
- Ask, order and punish: the target's strategy decision waits for the target's spoken reply and follows it, with the target's newest thought counting most (`latest_thought`). Before, the decision ran before the reply, so an NPC could say "I agree" and then pick a different strategy. The reply sends no separate dialogue decision. If no reply comes, it decides after 20 seconds.
- Ask, order, a punishment that orders a strategy, and a punishment for a refused request: after the reply, the decision model is asked one yes/no question, "does this reply comply with the request?" (new template `decisions/sexlab/minigame_comply`). On "comply" the requested strategy is applied with no confidence floor and "<name> agrees to …" is narrated; on "refuse" the strategy stays and "<name> refuses …" is narrated. Plain punishments still use the full strategy decision.
- The punishment is narrated at once and no longer ends with "<name> chooses to ...".
- New setting "Maximum serial punishment rejects" (`sexlab.minigame.max_serial_punishment_rejects`, default 3, 0 = never). When an NPC has refused that many punishments minus one in a row, the next punishment skips the decision model, and the NPC gives in as part of its narration: "<punishment>. Nina switches to <strategy>." The strategy is the punished request, else the newest refused order or request, else pleasing the others (alone: her own pleasure), the same as giving in to torture. A comply or a strategy change resets the count.

### SexLab P+ (untested)
- Several animations picked with Ctrl+click: P+ plays only the last one (`ApplyWebUICommit` ignores `_add_registries` on P+).
- A chain of one animation under **loop** steps back a stage on P+ (`LastStage_TrySwitch`), since `ResetScene` to the playing scene does nothing.
- The gender fit for tag picks (Bug Fixes) also keeps P+'s random pick in gender.

### Bug Fixes
- Fixed: a scene where nobody is expected to orgasm (a kiss or a cuddle) could stay on its first stage forever with SexLab's auto advance off. With "Stages follow enjoyment" on, each stage now moves on after `sexlab.enjoyment.stage_hold_max` (or the stage's own timer if longer), and the last stage ends the scene after the same time (`NoPrimary_StageStart`). Pick stages by hand, or press Num 5 for timers, and SexLab's timers take over as before.
- Fixed: the HUD stage keys (Num 4 / 5 / 6, end) did nothing when SexLab no longer listed you as animating while your scene still ran. The keys now work whenever the scene exists, and a dropped key is logged (`Hud_OnKey dropped`).
- Fixed: clicking a random start twice in the target menu could start the same scene twice ~1.5 s apart. The second click is ignored while the first one is still picking animations, and a duplicate create for the same cast within 10 s is dropped (`duplicate create ignored`).
- Fixed: when the game is very busy (common in a new game while mods are still starting up), a scene SexLab had already ended could be reopened by a late start event, keeping the orgasm engine running with no animation (`ThreadStillRunning`). A scene we didn't start could also be set up several times at once; `Scene_Manager.GetSceneByThread` now adopts each thread once (other callers wait up to 10 s). Scenes ending seconds after they start on a new game are still being looked into: please send Papyrus.0.log.
- Fixed: a woman's solo scene could pick a male masturbation animation (and the other way round). Animations picked by tag for a scene start or a mid-scene switch now leave out any whose positions don't fit the cast's genders, as long as some do.
- Fixed: a DOM slave's orgasm could send her scene to the last stage while her partner was still leading it. This happened when she was still caught in an earlier scene (for example a forced masturbation whose last stage switched animation) and a new scene was started with her. Starting a new scene with someone now quietly ends any earlier scene still holding them, and orgasms and stage changes always go to the right scene.
- Fixed (Magelight): opening the WebUI right after closing it could leave it shown without control of the game, and then every key was swallowed. The WebUI now reclaims its own pending release.

### WebUI
- Verbose logging adds `[UI layout]` lines to `SkyrimNet_SexLab.log`: UI engine, VR, screen size, UI scale and each panel's size (`UiEngine::LogViewLayout`). Turn it on when reporting window size problems.
- Settings: "Stages follow enjoyment" moved to the top of the Enjoyment section.

### AniDescriber
- `HkxAnim`: track sub-types read the static and spline bits per component from Havok's real track flags; spline knots are evaluated with a manual clamp; `mask_size` is read from the animation. New `HKXANIM_DIAG` diagnostic build option.

## [0.37.2](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.2) — since [0.37.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.1)

### Diary of Mine 8.5.6d
- Fixed: `SkyrimNet_SexLab_Handler_DOM`: DOM arousal math and the step roll read `FACET_Sensuality` and `MOD_Daring`, which DOM removed. They now use `PRISM_Sensuality` and `MOD_SocialBoldness`, the values DOM itself uses in `IncreaseArousal` and at scene start.
- `skyrimse.ppj` imports `Leash Framework\Source\Scripts`. Without it `Handler_DOM` failed to compile while Pyro still exited 0, leaving a stale `.pex`.

### AnimDB
- A load that finds an interrupted walk starts it again (not forced). Before, the resumed walk had no `BeginSync`, so `EndSync` would have deleted the rows pushed before the save.
- A new game no longer forces a rebuild when AnimDB already has rows (`last_registry_owner` -1 adopts the current owner; an empty DB still builds).
- Walk rows are stored 64 to a SQLite transaction instead of syncing to disk per write. `BeginWalk` can no longer run twice from `OnSexLabEnabled` and the poll. `FinishSourceOrDone` logs `elapsed_s=`.
- Fixed: human casts no longer get creature animations from the last-stage switch or the Scene Creator's tag lookup. The Papyrus string pool could turn the filter key `_creature` into `_Creature`, and `ParseFilter` then ignored it (a human 4-actor scene switched to `FalmerGangbang4P`). `ParseFilter` now lowercases every filter key.

### SexLab P+ (untested)
- Fixed: a save made during a P+ walk kept a 10,259-byte batch string and crashed on load. The Papyrus walks no longer build row or batch JSON: `AnimDb_PushRow` takes each row as fields and replaces `AnimDb_PushAnimBatch`. Saves that already hold such a string are not repaired.

## [0.37.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.1) — since [0.37.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.0)

### Creatures
- AnimDB filter key `_creatures` (gender + SexLab race-key set per creature, optional `_pos`) seats a cast's creatures in matching creature positions (`CreaturesFit`). Species applies in every filter mode, gender under gender / position match. `_pos_genders` and `_rank_pos_genders` also take `m` / `f` / `mc` / `fc`. Contract: [docs/reference/tag-synonyms.md](docs/reference/tag-synonyms.md).
- C++ seeds creature genders 2 / 3 from the `ActorTypeNPC` keyword (`ActorSexLabGender`) before the Papyrus meta reply; the reply adds `_race_keys` (`GetRaceKeysForActor`, all of `GetAllRaceKeys`).
- WebUI: `MC` / `FC` labels in the animation table and cast label (`scGenderLabel`); `scApplyCreatures` sends `_creatures` in every filter mode and `ssRandomFilter` never loosens it.
- `Scene_Creator.QuerySexLabAnimsFromAnimDb` and `Scene.LastStage_PickRegistry` no longer hard-exclude creatures: a creature cast sends `_creature: require` + `_creatures` (`CreatureWantsJArray`).
- `Utilities.CastGender`: the gender for AnimDB-facing casts (`CreatureWantsJArray`, race-key helpers, actor meta reply, Scene Creator seed and query, last-stage `_rank_pos_genders`, `BuildWebUISceneMenuState`). When SexLab 1.6x says human but the actor has no `ActorTypeNPC` and its current race has a SexLab race key, it returns 2 (3 with creature genders on) and traces `CastGender … sexlab:g -> c`. Race keys come from `Actor.GetRace()` first (`ActorRaceForKeys`). The scene-menu seed now sends `_race_key` / `_race_keys`.
- Logs: `HandleAnimDbQuery … creatures=`, `AnimDb_QueryTopNAnims creature= creatures= actor_count= results= first=` (`AnimationDB::CreaturesLogText`), `LastStage_PickRegistry line: results: creatures: picked:`.

### Orgasm engine
- `NarrationTiming::DoneSinceMostRecentStarted` compares against the response's last sentence (`Speaker::lastDoneEnd`). SkyrimNet sends one `SpeechStarted` per sentence but one `SpeechComplete` per response, so the old first-sentence compare never passed: orgasm-hold afterglows (and the other "response played" checks) ran to `hold_max`.
- The `Hud: … refused` log no longer claims "cost"; OrgasmEngine logs the reason.

## [0.37.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.0) — since [0.36.6](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.6)

### Stages follow enjoyment
- **Stages follow one actor's enjoyment** with the engine on (`sexlab.enjoyment.stage_advance_primary_enjoyment`, default on), forward and back: N stages give N−1 equal bands, and the primary's orgasm goes to the final stage. Details: [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#stage-by-enjoyment).
- **Primary** (`PrimaryOf`): expected to orgasm and not a DOM slave; male first, then female (positions 1, 2+, then 0); a `femdom` animation puts females first. `BeginScene` seeds `stageGender` from the base sex, so `PrimaryOf` never reads the actor.
- New settings `sexlab.enjoyment.stage_punish_after` (15 s; a saved value stays), `stage_hold_max` (60 s, or the stage's own timer if longer) and `stall_end_after` (30 s, 0 = never: an NPC-only scene ends when nobody reaches a new enjoyment high for that long; `StallCheck`, `Scene.Engine_EndStalled`).
- `sexlab.ending.target_*` no longer applies in these scenes; moves ignore SexLab's `AutoAdvance` off.
- **HUD**: `prev` / `next` greyed while active (`stageAuto`). Num 5 cycles enjoyment → timers → paused → enjoyment and reads *timer*, *pause* or *enjoy*; *enjoy* moves straight to the stage for the primary's enjoyment (`stageSnap`). A manual stage move (HUD, WebUI menu, editor) puts stages on timers (`StageManual_TakeOver`); a new animation returns to following enjoyment.
- Menu time is not counted toward a held stage's limit. The enjoyment bars are interpolated in `hud.html`.
- New natives: `SetStageInputs`, `StageInputsKnown`, `IsStageAdvancePrimaryEnjoyment`, `CanStageAdvancePrimaryEnjoyment`, `GetStagePrimary`, `StageHoldCap`, `DisableStageAdvancePrimaryEnjoyment`; effect `Effect_MoveStage`.

### Last stage and endings
- **Orgasm check**: a passed check moves to the last stage at once (`Scene.Engine_GatePassed`); the bar flashes until 2 s into the voice reply, and `sexlab.ending.gate_wait_max` only caps the flash. With SkyrimNet's AI off nothing waits for a voice (`Utilities.GlobalAIEnabled`).
- **Last-stage list** beside the HUD: Stop, Cuddle after sex, Start vaginal / oral / anal sex. Num - / Num + move the line; Enter, the HUD next key (Num 6) and SexLab's Advance key (Space) select it; the deadline selects the current line. A non-player is asked first (JEV `sexlab/last_stage`; a failed answer selects Stop); NPC-only scenes apply the choice with no list and stop after three. A switch line clears `ending_done` and raises the orgasm target when the lead already met it (`Ending_Rearm`, `Engine_SetEndingTarget`).
- New settings `sexlab.tags.player` (default on) and `sexlab.tags.nonplayer` (default off): open the Animation Selector for a new animation, or a switch from the list the player can see; off picks at random. Selecting a switch line opens the Description Editor on the player (or the driven NPC); `Animation_Menu_Open` gained a `focus` argument, `LastStage_Show` an `advance_key` argument.
- **Afterglow**: an orgasm that starts or comes during the last stage keeps the bar (`ActorState::afterglow`) and drains it at `sexlab.ending.afterglow_seconds` (new, default 10) per 100, not tied to the stage timer; Num 5 doesn't stop it. Afterglow actors get no gain, steps or orgasm test; `ArouseLocked` refuses them. `FinalStageRemaining` returns `AfterglowRemaining`; `LastStage_TimedLeft` floors at `LIST_MIN_SECONDS` (4).
- **Orgasm hold**: an orgasm below the final stage (`StartOrgasmHold`, from `Fire` and `NoteExternalOrgasm`, any actor) keeps the bar draining at the afterglow rate; with stage by enjoyment the stage waits until 0 and a line that started after the orgasm has finished (`OrgasmHoldSpeaking`, capped by `hold_max`).
- **Release when drained and quiet**: `Scene.Ending_Poll` releases once `FinalStageRemaining <= 0` has held 2 s, `GetSpeechQueueSize() == 0`, the orgasm window is closed and the new native `OrgasmEngine.NarrationIdle()` (`NarrationTiming::Idle() && NarrationQueue::Empty()`) is true. `(max)` stays as the cap. A `(drained)` release commits a timed list line on the next poll.
- **Num 4 in the last stage** (`LastStage_Step`, active whenever `IsLastStage`): `LeaveLastStage` marks the drain `afterglowFree` and returns stage 1; `StageFollowPrimary` waits while any bar is `afterglowFree`. On SexLab 1.6x a `GoToStage` during the final `OrgasmStart` is retried every 0.5 s for up to 5 s with the timer held (`Back_Arm` / `Back_Poll`).
- New natives `IsEndHold`, `IsLastStage`, `IsPrimaryFinished`, `NarrationIdle` (tasklet-callable), `SetEndHold`, `LeaveLastStage` (frame-synced).
- Fixed: a switch from the list let the new animation run to its last stage with no orgasm, and gave the aggressor a second orgasm; a second animation stayed on timers (`stage_manual` / `primaryFinished` now cleared on an animation change).
- Fixed: Cuddle (`nonsexual` setting, suppress `sexual`, `spanking`, `aggressive`) found nothing because it also suppressed `foreplay` / `leadin`.

### Victim scenes
- `VictimScene` (a victim and a non-DOM aggressor expected to orgasm): stages still follow `PrimaryOf`, but the primary's orgasm no longer finishes the scene. `Ending_PickLead` prefers an expected non-victim.
- The ending lead reaching `endingTarget` sets `endHold` in `Fire` (`NoteEndReached`); `Scene.Ending_EndState` calls `Ending_ToFinal()` (1.6x `GoToStage`, P+ `SkipToSink`) before `LastStage_Begin()`, so the end list runs on the final stage.
- The lead's orgasm below `endingTarget` (`NoteLeadMidFinish`): the Scene (`Ending_MidReached`) jumps to the final stage; once drained, `LastStage_TrySwitch` starts line 5 (the creator's tags, passed by `Scene.SetStartTags`), then lines 2–4 in random order; nothing playable after 3 tries → `LastStage_Step(-1)`.
- The aggressor's orgasm fires at 100 enjoyment; a female aggressor's bar no longer stops below 100.
- Only an aggressor punishes a stuck victim scene, and only a victim not pleasing them. With AI decisions off, a punished NPC turns to pleasing the punisher.
- With a victim and only women as aggressors, the Scene Creator adds `femdom`.

### Animation filter
- **Shared animation row** (Scene Creator and Description Editor): Start, subject, style, *sexual*, *bound*, *rape*, *necro*, sort, description, synonyms, All, None (no All / None in the editor). Each word cycles white (in `SC.tags`) → red (`SC.suppress`) → grey; an explicit click keeps the player's choice.
- *sexual* starts white. *rape* starts red, white once someone is victim (`scApplyRapeDefault`). *bound* starts red unless `SC.boundWorn`; white also sends `_bound`. While bound is enabled (`scBoundEnabled()`), `rape` is never suppressed (grey, not white: bound != rape, no derived tag).
- New derived tag `restrained` (`restraint_tags.json`: yoke, armbinder, cuffs, rope, chains, hogtied); shown as `bound`. Bound animations are suppressed unless someone wears a heavy bondage device, even with DD tags off. Papyrus queries with `restrained` or `bound` in `_must_tags` count as bound.
- New derived tag `necro` (`necro_tags.json`: necro, necrophilia, corpse, dead). `AnimationDB::AsksNecro` / `SuppressUnlessDead`: `Papyrus_AnimationDB` suppresses `necro` unless a filter `_form_ids` actor `IsDead()` or the query asks for it, so every Papyrus picker is covered. Positions payloads carry `_dead`; `scApplyNecroDefault` mirrors rape. Untested with a dead actor.
- `necro` / `restrained` also match whole words of the row's name and registry (`NameWords`); `LoadSynonyms` re-applies derived tags to stored rows at startup.
- New derived tag `rape` (`rape_tags.json`: rape, aggressive, forced, fbrape, assault, …). See [docs/reference/tag-synonyms.md](docs/reference/tag-synonyms.md).
- **Sort and play counts**: `sort:` pulldown (default, freq asc / desc, name asc / desc) and a `freq` column. AnimDB `play_counts` table (survives resync), native `AnimDb_RecordPlay`, row key `_play_count`; `SeedRegistry` records one play per new animation. `default` sort: described → gender → least played → random. Scene starts send `_rank` + `_rank_pos_genders`; `QueryTopNAnims` keeps the top 32 in that order.
- `InferOrgasmExpected`: a female position expects an orgasm in 2-position `doubledildo` / `tribbing` / `scissoring` animations (`ReinferMutualRowsLocked` updates rows once; a file's `orgasm_expected` stays). A position not expected to orgasm shows `-` and matches either gender.
- Description Editor: header "animation name: tags"; an animation change narrates "`<subject> <style> changes to <description>`" (`_change_by`); a style change and a pick give one narration (`DE.heldStyle`, `_narrate_style`); the Actor table previews a pending pick's slots and defaults.

### Mini-game
- Plays are recorded per presser (`NotePlay`); the new native `GetMiniGameSummary(actor)` turns them into "A focused on B's pleasure." / "A resisted her orgasm." etc., and `Utilities.SilenceNudge` sends that instead of "continue scene". Removed: per-move narration (`g_narrateDue`, `NarrateKey`, `FlushNarrations`) and `sexlab.minigame.narrate_window`.
- New setting `sexlab.minigame.enjoyment_budget` (default on): a strategy press must leave `max × (1 − enjoyment / 100)` stamina / magicka (`OverBudget`). NPCs and auto play only; HUD keys, DOM slaves and the plugin API are not limited.
- Removed the unused `sexlab.minigame.fear_cooldown` setting.

### Punish
- When the punish reason is the target's current strategy, the panel adds ", and orders them to <strategy>" (`currentReason`, `order` in `onPunishResult`). `PunishNarrated` / `StrategyDecision::RequestAnswer` take an optional `orderKey`; `minigame_strategy.prompt` gets `ordered_key`. An answer picking it skips `decision_min_confidence`.

### Aid
- `sortPartsByDamage` ranks a first time as one point; `aidMostDamagedPart` takes the first damaged, non-dimmed part. New `OrgasmEngine::ClearFirstTime` (pussy / ass) from `Aid::Apply` and `Aid::StartChannel` (health); a healed flag keeps `SetFirstTimes` from setting it again.
- Punish panel: `renderPartPulldown(..., byPlace)` lists parts head to legs (`sortPartsByPlace`).

### SexLab P+ (untested)
- **P+ 2.17+ required** (`Utilities.IsSexLabPPlusSupported()`, `PPlusMinVersion()` = 0x02110000). On 2.15, `Ending_Watch`'s `EndAnimation` raced P+'s own end into a crash (`SkyrimSE.exe+0ADA8D7`, `SendDefaultAnimEvent`).
- Below 2.17: MessageBox at load; no holds (`Timer_SyncHold`), ending hold or last-stage list; no `EndAnimation` from `Ending_Watch` / `PPlus_StageStart` / `Engine_EndStalled`. `AnimDb.ThreadStageNum` falls back to `thread.Stage`. See [docs/developers/sexlab-pplus.md](docs/developers/sexlab-pplus.md).

### Magelight UI
- `UiEngine` prefers **Magelight UI v4** (`RequestApi4()`, host ≥ 0.30.1) and falls back to PrismaUI V1. Both read `Data/PrismaUI/views/SkyrimNet_SexLab/`. See [docs/developers/webui.md](docs/developers/webui.md#ui-engine-magelight--prismaui).
- Under Magelight, `SetNetworkPolicy(LoopbackOnly)` lets pages read the Dashboard `ui_scale`.
- Fixed: under Magelight, Escape never reached `handleGlobalEscape()`; the page now captures Escape (`__escapecapture`), and the Aid / Ask / Aid-offer panels are mutually exclusive.

### Skyrim VR (untested)
- `UiEngine::BindVrChord` binds Magelight `BindVRHotkeyCallback` when `QueryCapability("vr") == 1`; new settings `sexlab.editor.vr_button` / `vr_modifier` / `vr_hand` (default Grip + A, either hand), active with `sexlab.editor.hotkey_enabled`. The callback posts `ToggleMenuFromHotkey`.
- New `include/TaskPost.h` `TaskPost::FromEntryPoint`: on VR, posts from its own thread (an `AddTask` from a main-thread entry point can hang); used by `Call_ProcessHotkey` and `Hud::DispatchMenuKey`.

### Bug Fixes
- Fixed: a crash when punishing from the Punish panel without SkyrimNet_DOM or with an older DOM (`PanelPunished` gated on the ESP and global function).
- Fixed: the Description Editor's animation filter tab could open with gender `any`; it opens on `gender` unless the player picked a mode this session.
- Fixed: an added actor could not be marked victim; commits match rows by form id (`WebUI_PositionRowFor`). `ApplyWebUICommit` waits for SexLab's post-`ChangeActors` refresh (`WaitForActorChangeRefresh`, SexLab 1.6x).
- Fixed: orgasm engine co-save `Load` reads `'ORGE'` (v9) but restores no scene, so a new scene reusing a thread id no longer resumes the dead one. Sticky auto play still loads.
- Fixed: `Scene.OnUpdate` in menu mode (`Menu_FreezeDeadlines`) adds menu time to the P+ actor-change wait and the ending watch.

### AnimEngine (developer only)
- Experimental AnimEngine (plays AnimDB playback data without SexLab's thread), `SlalLoader` / `SlsbLoader`, `anim_playback` table, scene registry (`Scenes::Registry`) and `AnimEngineOrgasm` bridge. SexLab runs every scene unless the developer-only `SKSE/Plugins/SkyrimNet_SexLab/sex-graph.json` turns it on; `make release` removes that file, and the **Sex Graph** panel (`MainPanels/1050_sex_graph.json`, `requiresFile`) is hidden without it. Design: [docs/developers/anim-engine.md](docs/developers/anim-engine.md).
- New ESP records `00081D` (`SkyrimNet_SexLab_AE_DoNothing`) and `00081E` (`SkyrimNet_SexLab_AE_Marker`), and script `SkyrimNet_SexLab_AnimEngine`.
- AnimDB registry owner change (walk / SLAL / SLSB) rebuilds once on load (`last_registry_owner`).

### Build
- CommonLibSSE via the SkyrimNet vcpkg port; headers moved to `SKSE_Source/include/`; Devious Devices NG API header corrected.
- Debug DLLs skip `RegisterDecorators` (`CrossDllStdStringSafe`) and are no longer copied into `SKSE/Plugins`.
- Read-only orgasm-engine natives (`GetEnjoyment`, `FinalStageRemaining`, `IsLastStage`, …) are tasklet-callable, so the Scene poll no longer waits a frame per call.

## [0.36.6](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.6) — since [0.36.5](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.5)

### Aid
- **Any food, drink or ingredient that restores health or stamina can be used as Aid**, the same as a potion (soups, stews, cheese, mead, Histcarp, Purple Mountain Flower…). "Nina consumes Bob's Vegetable Soup."
- **Aid panel always opens on the most damaged body part** (Injury Engine), instead of the part used last. Potions still start on drink.
- **Aid and Punish can target the throat**. With Injury Engine installed, the throat is its lungs (drowning damage).
- **New ModEvent `SkyrimNet_SexLab_AidStart`** (sender = target, strArg `"<spell|potion>|<caster FormID>"`, numArg = health) so SkyrimNet_DOM can react to Aid heals. See `docs/developers/orgasm-engine.md` ModEvents.

### NPC strategy
- **NPCs never ran out of stamina** in the mini-game: one move every 2 s cost less than Skyrim regenerates, so an NPC on Selfish (or any other strategy) stayed at full. NPCs now play like someone at the mouse. Every second they make a rapid burst of 5 to 10 presses, 0.1 s apart, each paid like yours (stamina to arouse, magicka to calm). When they can't pay, they catch their breath for 2 s and start again. Passive and Non-sexual still make no presses. The setting **NPC strategy step interval** is removed.
- **NPCs no longer argue with themselves in the mini-game**: the LLM actions Arouse and Calm are removed (`SexLab_Arouse.yaml`, `SexLab_Calm.yaml`). NPCs used them in dialogue and pulled against the strategy SkyrimNet's decision model had picked. Strategy presses now decide alone how an NPC arouses or calms. The setting **LLM mini-game strength** is removed.
- **The decision model now sees the scene**: its timeline was always empty (`StrategyDecision.cpp` read the wrong event field). It now gets recent speech and events.
- **Three strategies had no description** for the AI ("deny self", "deny all", "focus"): fixed (`strategies.json` keys now match the strategy keys).

### Controlling a scene you aren't in
- **You act, not the NPC you control**: after taking control of an NPC (Num \*), Arouse, Calm, Deny, Ask, Order, Punish and Aid are your own actions, and the narration names you ("Bob arouses Nina…", "Bob punishes Nina by…"). Arouse costs your stamina and Calm your magicka; the HUD shows your bars under the scene's actors.
- **Aid works while controlling**: Num Enter opens the Aid panel with you as caster, for any actor in that scene.
- **The NPC you control keeps playing**: taking control no longer stops the NPC's own strategy. It keeps pressing (its stamina and magicka bars move), decides as usual, and answers Ask and Order, which now list its strategies. An agreed strategy starts right away. The Punish panel offers its current strategy as a reason ("Skadi appears to …").
- **Ask / Order / Punish key enabled in a solo scene you control**: the key looked disabled because nobody else was in the scene. You are the punisher, so the NPC is a valid target.
- **Your HUD Aid, Ask, Order and Punish cut in**: the lines NPCs were about to say are dropped and your action is always narrated directly (`OrgasmEngine::NarratePlayer`), whatever the Mini-game narration level or cooldown. NPC answers and NPC-chosen actions are unchanged.

### Punish
- **A punishment's strategy change sticks**: an NPC punished into a new strategy (e.g. passive → selfish) no longer switches back seconds later because of their own reaction dialogue. The new strategy holds for 30 s unless another punishment or order changes it.
- **Punishment narration says what the punished actor chose**: "Bob punishes Nina by pinching Nina's nipples, because Nina refused Bob's order to … Nina chooses to focus on her own pleasure." The line is narrated once SkyrimNet's decision model has answered. New `choice` wording per strategy in `strategies.json`.
- **Tortured past 80% (Injury Engine), the punished actor gives in**: no AI choice, "Skadi can't take it any more and submits!" is narrated and they take the strategy they were last ordered (or asked) to. With no order: Selfless, or Selfish when alone in the scene.
- **Punished NPCs never learned from it**: an NPC's strategy choice never saw what had happened in the scene, so every punishment looked like the first. It now sees recent speech and events, and is told which behaviour it is being punished for (`current_key`).
- **Punish panel lists DOM reasons**: at scene start `Handler_DOM.SeedPunishReasons` adds a DOM slave's open punishment reasons (through SkyrimNet_DOM). Before the hit, `PunishNarrated` passes the chosen reason to SkyrimNet_DOM (`SkyrimNet_DOM_API.PanelPunished`, only when SkyrimNet_DOM is installed), so the Injury Engine torture counts as that DOM punishment.

### DOM slaves
- **Mini-game bar fill is the non-random roll score**: `Handler_DOM.OrgasmMeter` sums every non-random term of DOM's orgasm roll. The new text over the bar end, `Handler_DOM.OrgasmProbability`, is the chance the next roll succeeds (random terms averaged out; 0 when not aroused or refractory). The HUD shows it as a percentage.
- **Arouse on an aroused slave fills `is_aroused_for` first** (up to DOM's plateau max); only the rest raises `arousal_factor`.
- **New WebUI choice list** `SkyrimNet_SexLab_WebUI.Choice_Open(json)`: a solo, scrollable list of papyrus options (`{ title, options }`) with Close / Esc. SkyrimNet_DOM uses it for torture reasons.
- **New generic `actor_profile` main panel** (charted profile host: pills, bar groups, radars, recommendations, events, lines). First user: DOM Info (`SkyrimNet_DOM`). A foreign main panel re-opens when the ControlPanel target changes. See `docs/developers/webui.md`.

### Target menu
- **New target menu option "hug"**: a quick hug (the short hug animation, not a SexLab scene). Shown only when the target is not in a scene or locked by the Scene Creator.
- **Removed the target menu option "platonic"**. Its scene setting `nonsexual_platonic` is still available in Scene Creator.

### Description Editor
- **Add actors to a running scene**: the actor table lists nearby actors who can join (`deAddableNearbyActors`). **+** adds one (up to 5 actors), **✕** takes an added actor back off. After adding, Continue and the stage buttons are off and the animation tab opens; pick an animation that fits the new group, then Continue.
- **Animation table filter row** in Scene Creator and the Description Editor's animation filter tab. Right under the column headers are a ★ favorites-only toggle, the gender pulldown (moved from the Filter column) and a name filter. Description Editor rows can now be starred too.
- **Scene Creator row above the table** now reads `Start by <initiator> <style>`, then the animation and selected counts and **All** / **None**. The "All / Selected only" pulldown is removed.

### Prompts
- **Scene data in prompts is now live**: every SkyrimNet_SexLab decorator runs in the SKSE plugin instead of Papyrus. Prompts no longer miss the scene at its start or while a menu has the game paused, and building them no longer costs Papyrus time.
- **Cum on actors is kept by the SKSE plugin** (saved with the game). Cum recorded before this update is not carried over.
- Removed unused decorators `sexlab_intent`, `sexlab_get_player_los_distance` and `sexlab_ostim_player`. New decorators `sexlab_has_cum`, `sexlab_cum_count` and `sexlab_has_stripped_items`.
- Fixed: **afterglow template was never used**: scene endings always fell back to the built-in sentence. `helpers/sexlab/afterglow.prompt` (orgasmed) and the new `afterglow_failed.prompt` (failed to orgasm) now render.

### Bug Fixes
- Fixed: **NPC aggressors can deny your orgasm**: an NPC's Deny Orgasm (and Allow Orgasm) was silently refused when the victim was you, so the 🔒 never appeared on the HUD. It now applies to you like any other victim.
- Fixed: **Clean Cum, Dress and Undress were never offered to NPCs**: their gates called decorators SkyrimNet rejects. They now work. Undress state from before this update is picked up the next time the target menu opens on that actor.
- Fixed: **animation descriptions with broken name tokens** (`{{sla.ctors.0}}` and similar) showed raw braces in prompts: FB_LoversDoggy, 4uDIK Reverse Cowgirl, B_B_FMast2, b_b_kneff, B_B_LayAnal, B_B_LFing1 and MNCleitoCaninencboundmfc.

### Profiling
- **WebUI Profile main panel** (`webui/MainPanels/1100_profile.json`) drives a run: Start Calibration → Start Profiling → Stop Profiling. Backed by `SKSE_Source/src/Profiler.cpp` (span recorder, `SNSL_PROF` timers, `[Profiler] run:` markers) and `python_scripts/profile_report.py` (`ingest`, `report`, `compare`). See `docs/developers/webui.md`.

### Build
- `KNOWLEDGEBASE.md` gains "JsonLowerCaseKeys cannot change case". The SKSE DLL and `.pex` files are rebuilt.

## [0.36.5](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.5) — since [0.36.4](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.4)

### WebUI
- **Lock-up when a scene request came in with the SkyrimNet dashboard open**: our dialogue took focus from the dashboard (both PrismaUI views at order 101). After Accept, no view had focus and the game stayed paused, with no cursor, Escape, console or menus. Now the dashboard and any other focused PrismaUI view are closed before the dialogue opens, and the dialogue never takes focus from another view. If a view will not let go, it shows "SexLab: request waiting - close the open menu" and opens once it does. Show / Hide log PrismaUI focus state.

## [0.36.4](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.4) — since [0.36.3](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.3)

### Lover's Ledger
- **Virgin blood was gone**: Lover's Ledger dropped its virgin-blood sentences and their setting, so `FirstTimesParts()[1]` was always empty. New dashboard bool `sexlab.narration.virgin_blood` ("Virgin blood on first vaginal / anal", Narration, default off). `LoversLedger.VirginBloodSentences` adds "This is <name>'s first time having vaginal|anal sex; there is some bleeding and their pussy|ass is a little sore." to the start text (vaginal: female positions; anal: position 0). `FirstTimesParts` → `FirstTimes` (first-times event only).
- **New FOMOD option** "First vaginal or anal sex causes soreness and bleeding" (off by default): turns the virgin-blood dashboard setting on once at first load; it can be turned off again in the dashboard.
- **First-time check waits for the ledger's SexLab seeding**: `LoversLedger.FirstGot` (replaces `NeverGot`) needs the ledger's received count at 0 and SexLab's count no higher than the ledger's, so SexLab history the ledger hasn't backfilled yet is not a first. The `Engine_SetSkills` damaged pussy / ass marks use it too.
- Aligned with Lover's Ledger's SexLab integration refactor: no API change. New header stubs `TTLL_SexlabIntegration.IsPPlus`, `TTLL_SexlabPPlus.GetCount`.

### Dead actors can join scenes (untested)
- **SkyrimNet_SexLab no longer changes a corpse's Health.** The 0.36.1 `Utilities.CorpseHealth_Floor` / `CorpseHealth_Restore` (and their calls in `Scene_Creator.StartScene`, `Scene.StageStart`, `Scene.AnimationEnd`) are gone. Necro scenes started by another mod were still cancelled with the floor, and a user with the floor working (1 → 10 before Prepare) was still cancelled by their `sslActorAlias` variant (`checkpoints/necro-animations/04-checkpoint.md`).
- **New optional FOMOD patch "SexLab 1.66 corpse patch"** (`patch_sexlab166/`, project `skyrimse-sexlab166.ppj`, `make corpse-patch`): SexLab 1.66.01 `sslActorLibrary.ValidateActor` (-13) and both `sslActorAlias` OnUpdate checks add `&& !SkyrimNet_SexLab_WebUI.IsDeadAllowed()` to `IsDead() && Health < 1.0`. Toggle off, or SkyrimNet_SexLab removed, acts as stock. Not usable with SLSO (it replaces `sslActorAlias`).
- **Install check**: C++ `CorpsePatch::Recheck` SHA-256s `Data/Scripts/sslActorAlias.pex` / `sslActorLibrary.pex` against the generated `CorpsePatchHashes.h`. `IsDeadAllowed()` is false until they match (P+ needs no patch). Papyrus native `SkyrimNet_SexLab_WebUI.CorpsePatchMismatch(pplus)` runs from `MCM.Setup` and `SkyrimNet_OnPluginConfigSaved`. With the toggle on and a mismatch, `MCM.CorpsePatch_TurnOff` waits for unpause, `PatchConfig`s the toggle off and shows "The file <file> does not match the patched .pex file, this feature is not possible." with a Close button.
- Dashboard description of `sexlab.actors.dead_allowed` updated to point at the patch.

### Scenes (untested)
- **NPCs walked out of scenes**: SexLab's `DoNothing` ActorUtil override is priority 100, so a SkyrimNet-registered package at the same priority (e.g. SeverActions `CampSandbox`, priority 100) could win. `Scene_Manager.HoldScenePackages` calls `SkyrimNetApi.HoldPackages(actor, "SkyrimNet_SexLab")` for every non-player position on `HookAnimationStarting` and again on `HookAnimationStart` (P+ ChangeActors). `ReleaseIdlePackageHolds` calls `ReleaseHeldPackages` for each listed actor no longer `IsActorActive` (or dead) on `HookAnimationEnd` and in `Setup` (a hold survives saves). Held actors are kept in the StorageUtil form list `SkyrimNet_SexLab_PackageHold`. Other mods' ActorUtil overrides are not covered.
- `apanal.json`: "there hands" → "their hands", "feet in the hair" → "feet in the air".

### Build
- `make check-pex` also checks `patch_sexlab166/Scripts` and fails when `CorpsePatchHashes.h` is stale (`python_scripts/corpse-patch-hashes.py --check`). New target `make corpse-patch` and VS Code task "compile: pyro (SexLab 1.66 patch)"; rebuild the DLL after.
- `make release` packs `patch_sexlab166/Scripts` and `option_virgin_blood` into the 7z for the two new FOMOD options.

## [0.36.3](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.3) — since [0.36.2](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.2)

### Scene narration
- **Start narration came about a minute late** (report in `checkpoints/2026-10-19-no-narration`): the first `StageStart` reached its start branch only after its bookkeeping (SyncAnimationDefaults, Engine, Ending, voices, P+…), 66 s after the animation began. The stage 2 and 3 StageStarts still saw `status:Setup`. `StageStart` now claims `STATUS_ACTIVE` first and sends the start through the new `StageStart_NarrateStart` before any bookkeeping. An orgasm stash taken there goes out as the same StageStart's orgasm DN. Log: `StageStart_NarrateStart start DN after Xs`.
- **New keep-talking nudge**: setting `sexlab.narration.silence_seconds` (Narration, default 8, 0 = off). `Scene.SilenceTick` runs on the 2 s animation poll. Once SkyrimNet has nothing queued, no audio ended within that time, and the mod sent no DN within it, a non-player actor is sent `"continue scene"` (`Utilities.SilenceAllows` / `SilenceNudge`, which skip CheckDuplicate). The speaker rotates. It is skipped while a start / stage / orgasm / ending narration is pending, below Direct stage narration, and for NPC-only scenes the player can't see. A stage change with an unchanged description uses the same nudge, replacing `ContinueActivity`.
- **Dropped continues blanked every retry**: `CheckDuplicate` stored the text before `DirectNarration_Optional` dropped it. A drop now clears the stored text.
- **Tag-fallback descriptions read position 0 as the doer** ("Hulda is having anal sex with Prisoner", while Hulda was the receiver). Anal and vaginal now read "receiving … from", cunnilingus has its own "receiving cunnilingus from" (it said "giving a blowjob to"), and the generic fallback reads "being fucked by".

### Scene start messages
- **Start DN too long**: the whole Lover's Ledger first-times text was appended to it. `StageStart_NarrateStart` now first sends a `"sexlab start info"` event with `Scene.IntersexSentence()` ("<Name> is intersex." per `IsIntersex` position) plus the first times. The event follows `start_level` capped at Event and is forced, so CheckDuplicate cannot blank the start. Only the virgin-blood sentences stay on the start text.
- `LoversLedger.FirstTimesSentence` → `FirstTimesParts` (`[0]` first times, `[1]` sentences containing " is a little sore and is bleeding", the text Lover's Ledger `FirstTimes.cpp` writes when `loversledger.first_time.virgin_blood` is on).

### Dead actors can join scenes
- **Necro scenes started by another mod were still cancelled on SexLab 1.6x**: we only adopt such a thread (`GetSceneByThread`), so the 0.36.1 floor in `StartScene` never ran, and `StageStart` comes after `sslActorAlias` has already ended the thread. The other mod had lifted the corpse to about 1 Health, which passed `ValidateActor` but was still `< 1.0` (`checkpoints/necro-animations/02-checkpoint.md`).
- New dashboard bool `sexlab.actors.dead_allowed` ("Dead actors can join scenes", Actions, default off), read live: C++ `SexLabNet::IsDeadAllowed`, Papyrus native `SkyrimNet_SexLab_WebUI.IsDeadAllowed()`.
- With it on: the TargetMenu nearby list (`ClassifyNearbyActor`), `IsAvailableActor`, `ActorLocker::TryLock`, `Menu.IsAvailableActor` and `MultiTarget_Menu_Selection` accept dead actors, and `Scene_Creator.EnsureSexLabActorsValid` accepts `ValidateActor` -13 for a corpse. LLM action eligibility is unchanged.
- `Utilities.CorpseHealth_Floor` only runs with the toggle on, and it now lifts a corpse under Health 5 to 10 (was under 1 to 2). `Scene_Manager` `HookAnimationStarting` floors every dead position (`CorpseHealth_FloorThread`) and keeps them in a per-thread StorageUtil form list. `HookAnimationEnd` restores that list (`CorpseHealth_RestoreThread`).

### Actor Info layout
- The header (source title, name, gender) showed as a left column: `#actor-info-panel` is shown as `display:flex` with no `flex-direction`. It now sets `flex-direction: column`, so the header spans the top and the facts sit below it.

### Build
- `.gitignore` now ignores `bug-logs`, `extern` and `checkpoints`.

## [0.36.2](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.2) — since [0.36.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.1)

### Victim scene ending
- **Victim scenes wait for the aggressor**: in the Multi-Orgasm Mini-game, a scene with a victim holds its second-to-last stage until an aggressor orgasms. That orgasm runs the orgasm check for everyone (the early final roll, one DN) and jumps to the final stage. Gate scenes (engine plays everyone): aggressors are no longer capped at 98 there, and an aggressor reaching 100 fires the gate instead of the stage timer. New native `OrgasmEngine.IsVictimHoldScene` / `VictimHoldExpired`; Scene `Victim_Hold` / `Victim_Release` / `Victim_Poll` / `Victim_StageStart`.
- New setting `sexlab.ending.victim_hold_max` (Scene ending, 120 s, 0 = no limit): after it the scene goes on as before (gate scenes run their gate).
- **Removed**: an NPC aggressor reaching their orgasm target at any stage no longer ends the animation in scenes under the player's control (`ending_end_after`).

### NPC-only ending hold
- `Scene.Ending_HoldMax()` halves `sexlab.ending.dialogue_hold_max` (after the `ENDING_HOLD_CAP` clamp) when `!thread.HasPlayer`, so NPC-only scenes hold the final stage for the orgasm dialogue at most half as long (15 s at the default 30). Early release on response played / speech queue empty is unchanged.

### Actor Info view
- **ControlPanel view "Actor Info"** (MainPanels `0800_actor_info.json`, `panel: actor_info_panel`, always listed) replaces the Lover's Ledger view (`0800_lovers_ledger.json` removed). `Menu.WebUI_ActorInfoOpen` pushes `SkyrimNet_SexLab_ActorInfo.BuildPanelJson(target)`: a header with the source title, name and a gender pulldown, then the facts. With TT Lover's Ledger: `LoversLedger.LedgerJson` (renamed from `BuildPanelJson`: summary counts, top 10 actions did / got, up to 25 lovers by score; clicking a lover makes them the target). Otherwise "SexLab Facts" / "SexLab P+ Facts" from `sslActorStats` (sex count, with the player, last partner and days ago, sexuality, purity, skill titles). JS `renderActorInfo`.
- The view refreshes when the ControlPanel target changes (`Menu.WebUI_OnControlActorFocus`) and stays open: `WebUI_MaybeRestoreScenePanel` only switches to the Scene view when the selection is None or Scene.
- **Gender pulldown** (male / female / intersex): `Menu.WebUI_ActorInfoApply` → `Utilities.SetGenderChoice` stores StorageUtil int `SkyrimNet_SexLab_ChosenSex` and writes it to SexLab (P+ `TreatAsSex` / `ClearForcedSex`; 1.6x `TreatAsGender` / `ClearForcedGender`, intersex = the other sex). OStim is not changed ("OStim uses the body's sex"). Creatures are read-only.
- Builtin MainPanels entries can now carry `plugin` / `questFormId` / `scriptName` / `openFunction` / `closeFunction` (`ActionCatalog::DispatchEntryFunction`, shared with the `papyrus` type).
- New native `Utilities.ActorFromBase(ActorBase)`: Lover's Ledger returns lovers as NPC bases, but its lover getters need a reference Actor. Compile-only header `Headers_Source/LoversLedger/TTLL_Store.psc`. See `checkpoints/lover/checkpoint-v00.md`.

### Futa / intersex
- **TNG futa on P+**: P+ `SexlabRegistry.GetSex` reads SOS factions only, so a female with a The New Gentleman genital addon came back female (F/F strap-on animations, receiver slot). New `Utilities.HasTNGPenis` (`TNG_PapyrusUtil.GetActorAddon`, header stub `Headers_Source/TNG_PapyrusUtil.psc`, guarded by `TheNewGentleman.esp`); `SexLabGender` returns 0 and `IsFuta` true for her. `Scene_Creator.EnsureSexLabActorsValid` calls `Utilities.EnsureFutaSex` (`TreatAsSex 2`, marked with StorageUtil `SkyrimNet_SexLab_ForcedFuta`) before animation selection; `Scene.AnimationEnd` → `ClearFutaSex` clears only marked overwrites. A gender picked in Actor Info is kept. SOS futa that P+ misses is not covered.
- **AnimDB intersex matching**: Scene Creator and Scene send `_intersex` per position; `AnimationDB` lets an intersex actor fill a male or female position (`pos_intersex`, `intersex` count; the human slots still add up to the human cast).
- `Utilities.GenderChoice` / `IsIntersex`: the player's Actor Info pick, else intersex when SexLab's gender and the body disagree, else the body.

### OStim TargetMenu
- **OStim row in the TargetMenu**: new Actor option `0120_ostim.json` (`panel: scene_start`, new key `framework: "ostim"`, `requiresPlugin: TT_OStimNet.esp`). It is listed whenever OStimNet is loaded, whatever `sexlab.ostim.player` says. The panel uses the standard with / and / victim / method / intent / style rows. It has no scene setting row and never touches AnimDB or the Scene Creator.
- `index.html`: `ssIsOStim` / `ssIsCreatorScenePanel` / `ssStartOStim`. Start, the `random` leaf and any method leaf fire `Actions.TM_StartScene_OStim` with the cast as a signed FormID CSV (subject first) plus `victim_fid`, so C++ never defaults an absent actor to player/target.
- `Actions.TM_StartScene_OStim`: victim → sub; otherwise direction (`getting` / `fucked in`) decides whether the subject is dom or sub. Two actors with an affection intent or method → `TTON_OStimIntegration.StartOStimCaring`; otherwise `StartOstimSex` (method `sexual` → any action). `OStim_Intent` maps intents to OStimNet's (comfort → platonic, affection → romantic, sexual activities → lustful, sexual assault → aggressive, punish → dom). New header stub `Headers_Source/OstimNet/TTON_OStimIntegration.psc`.

### Aid panel potions
- **Aid panel remembers** subject, target, spell / potion, part, custom part text and typed points between opens (Use or Cancel), where still offered (`AID_LAST`, like the Punish panel).
- **Potions get `drink`** (default part for a potion). A stamina-only potion offers drink / lips / ass / pussy / penis; other potions drink plus the body parts.
- **Consent**: drink or lips on an NPC asks the decision model (new `prompts/decisions/sexlab/aid_accept.prompt`, `StrategyDecision::RequestAidAccept`; no provider = accepted). An NPC offering the player a drink opens a Yes / No dialogue (`openAidOffer` / `onAidOfferResult`). Refused: "Amy refused Bob's stamina potion." is narrated and kept as a punish reason; the potion stays.
- **Scene-aware lines**: ass / pussy / lips / penis with a matching act tag (anal / vaginal / oral, new native `OrgasmEngine.SetSceneActs` from `Scene.Engine_SetSkills`) and a partner: "Bob gently puts the stamina potion on Bob's dick and it is thrust into Amy's pussy." and the effect is split half to giver, half to receiver. Without: "… pushes the potion's lip up Amy's ass." / "… pours the potion on Bob's penis.", full effect to the receiver. Style word from the scene speed (gentle / forceful).
- **Aid spell on an undamaged part / full target**: `AdvanceChannel` no longer stops "full" before the first tick. That tick casts as normal (magicka, `PlaySpellVisuals`, `InjuryEngine::Heal` narration), then the channel stops.

### Punish panel
- **Custom reason no longer punishes**: OK / Enter in the custom reason box (`punishReasonDialogOk`) closes it and selects the typed reason; the Punish button starts it.
- **Strategy as a reason**: `OrgasmEngine::GetPunishReasons` appends an AI actor's current strategy as others see it, `<name> <observed>` ("Nina appears to be focused on her own enjoyment"), while the mini-game is on. Listed after held reasons, so a refused request stays the default.
- **Part pulldown by damage** (Punish and Aid, shared `renderPartPulldown`): `sortPartsByDamage` keeps drink / body on top, then damaged parts by torture points, then the rest, custom last. Damaged parts are red (`.part-damaged`); hovering one shows its torture bar and points to the right (`#part-damage-pop`).
- **First times (Lover's Ledger only)**: `Scene.Engine_SetSkills` calls new native `OrgasmEngine.SetFirstTimes(actor, vaginal, anal)` when the animation is Vaginal (female positions) / Anal (position 0) and `TTLL_Store.GetActionCount(actor, false, "Vaginal" | "Anal")` is 0 (new `LoversLedger.NeverGot`). Sticky for the scene, not saved. Hud payloads (Punish and Aid) carry `firstTimes: ["pussy", "ass"]`; those parts sort and show as damaged ("first time") even at 0 points.

### Verbose logging
- New dashboard option **Debug > Verbose logging** (`sexlab.debug.verbose`, default off). C++ `Config::ApplyLogLevel` sets the SKSE log to debug level (applied at load and on dashboard save). New natives `SkyrimNet_SexLab_WebUI.IsVerbose` / `DebugLog` and `Utilities.DebugTrace` write `[V]` lines only while it is on. `Scene_Manager.GetThreadsJson` logs every SexLab thread with each actor's formid, uuid and live `SexLabAnimatingFaction` state. `Decorators.Get_Threads` logs a one-line summary unless verbose (it was the full JSON on every call).
- New C++ decorator `sexlab_verbose`. `0050_sexlab_activity` / `0550_sexlab_narration` add `[SNSL DEBUG]` lines to the prompt with what the `_thread_live` gate saw. Added to trace a missing ongoing-sex block in an NPC-only scene (Angi + Skadi).
- Fix: `sexlab_get_threads` results could carry another actor's `speaker_name` / `speaker_distance` / `speaker_los`. Concurrent per-actor decorator calls wrote them into the scene's shared `thread_obj`. `GetThreadsJson` now re-applies them to its own copy (`Scene.ApplySpeakerFields`). Observers could get the wrong LOS / distance; participants match by uuid and were unaffected.
- Fix: the ongoing scene was missing from NPC dialogue for the first ~2 s of a scene. SkyrimNet's decorator cache was still cold, and `threads.json` was empty because the `AnimationStart` save ran while SexLab was `Advancing`, which `GetThreadsJson` skipped. `GetThreadsJson` now looks scenes up in any state and lists them via `GetThreadInScene` (animating / prepare / advancing / refresh). `GetThreadObj` polls `CheckAnimationChange` only while animating / prepare. The verbose `[V]` line adds `state:` and also logs skipped slots.

### Scene start messages (untested)
- `Scene_Creator.EnsureSexLabActorsValid`: a `ValidateActor` failure notifies "SexLab: <name> can't join - <reason>" (`ValidateActorReason`, e.g. -11 forbidden / not supported, -13 dead) and logs the code with its reason.

### Recursion warning bug (untested)
- **"JMapValueToJson … stuck in a recursion loop" dialog, repeating, then a crash**: `Scene_Manager.GetThreadsJson` (every `sexlab_get_threads` decorator call) built its root and `threads` array in JContainers without retaining them. During the slow per-thread loop, JC garbage-collected both and reused the ids for another mod's objects (a tears/drool overlay mod in the report). Our `setObj` then linked them into a cycle, the Papyrus walker recursed to the 1000-frame limit, and the unmatched `JValue.release(obj)` freed the other mod's data. Now built on the JSON store (`SNSL_JMap`/`SNSL_JArray`, `SNSL_JValue.dump` + `JsonLowerCaseKeys`). DOM threads (still JC) are retained and released as a pair and bridged per thread.
- The JC walker (`Utilities.JValueToJsonString` and helpers) takes a `depth` argument and returns `null` past 32 levels with one trace, so a cycle can no longer overflow the stack.
- **Post-load `dead handle … session=N/N+1` spam**: `Scene.Mirror_Apply` and `ApplySexLabVoice` re-probe the actor's position handle with `isExists` before using it. `JsonStore` logs each dead handle once per session, and the SNSL natives now take the VM stack ID, so that line also traces the calling Papyrus stack into `Papyrus.0.log`.

### Enjoyment runaway bug
- **Mirror**: `Scene.Mirror_Apply` re-imported its own late writes and could run twice at once per actor; P+ 2.17 does not clamp enjoyment, so `SexLab added` reached -4110. Now one `Mirror_Apply` per position at a time (`Mirror_ApplyLocked`, `mirror_busy_at`, 5 s stale guard), external moves fold only when 3 to 25 away (`MIRROR_EXTERNAL_MAX`), and a write that has not landed (`sl_mirror_pre`) is waited on for up to `MIRROR_WAIT_TICKS` mirrors. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md).
- `Scene.Arousal_Floor` adds each gap once (`sla_floor_last`) instead of re-adding the full gap every tick.

### Slow P+ start bug (untested)
- **P+ animation lookup**: `SexLabFramework.GetAnimationByRegistry` on P+ runs `SyncBackEnd` twice per call and only finds ids already in the alias cap: about 1 s of Papyrus per AnimDB row, mostly None, so a 32-row step took ~55 s and backed up the VM (delaying other scenes' seeds). New `Utilities.ResolveAnimation` → P+ bridge `ResolveAnimation` (`GetSetAnimation`, creature slots when a position is a creature); 1.6x unchanged (humans, then creatures). `QuerySexLabAnimsFromAnimDb` resolves one random row on P+ (the playing set is capped at one), falling forward on a miss. See [docs/developers/sexlab-pplus.md](docs/developers/sexlab-pplus.md).

### Build
- `DEBUG-DELETE(pplus-animdb)` instrumentation removed; the `\"` unescape retry and the `EndSync` error (now keyed on `g_rows.empty()`) stay.

## [0.36.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.1) — since [0.36.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.0)

### AnimDB bug
- **AnimDB fix**: on 0.36.0 every `AnimDb_PushAnimBatch` logged `parse failed` and the DB stayed at 0 rows on both SexLab P+ and 1.6x. Cause: `Scripts/*.pex` built with `compile: papyrus` (papyrus.exe) keep `"\""` as backslash+quote. Five scripts were affected: AnimDb, MCM, Menu, Scene and Utilities. All pex files are rebuilt with pyro. `compile: pyro` is the default task again, now at `C:/Skyrim/tools/Pyro/pyro.exe`.
- New `make check-pex` (`python_scripts/check_pex_escapes.py`), a dependency of `make release`.
- `AnimDb_PushAnimBatch`: logs the parse error with byte and nearby text, retries once with `\"` unescaped, and `EndSync` logs an error when every batch failed. `FinishSourceOrDone` notifies when 0 rows are stored and logs `not_stored=` (was `duplicates=`).
- Temporary instrumentation is tagged `DEBUG-DELETE(pplus-animdb)` (Papyrus_AnimationDB.cpp, AnimationDB.cpp/.h, AnimDb.psc, PPlus.psc and the header stubs): batch/row counters on a second `EndSync` line, native `AnimDb_LastSyncFailures`, `SkyrimNet_SexLab_PPlus.SceneDebug`, `AllSceneIds` count traces, the first batch's JSON head, and skipped-id traces.

### Dead Actor bug (untested)
- **Necro / corpse scenes ended right after starting (SexLab 1.6x)**: `sslActorAlias` OnUpdate calls `EndAnimation(true)` for an actor that `IsDead() && Health < 1`. New `Utilities.CorpseHealth_Floor` / `CorpseHealth_Restore` (StorageUtil float `skyrimnet_sexlab_corpse_health`) raise a corpse to Health 2 before `AddActor` (and again at each `StageStart`) and restore it in `Scene.AnimationEnd` or when the start fails. No-op on P+. Temporary instrumentation is tagged `NECRO-DBG` (`Utilities.NecroDbg` / `NecroDbgSnapshot`, a `HookAnimationEnding` handler in Scene_Manager, snapshots in Scene_Creator.StartScene, Scene.StageStart / AnimationStart / AnimationEnd / SetPosition). See `checkpoints/necro-animations/checkpoint-v01.md`.

## [0.36.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.36.0) — since [0.35.2](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.35.2)

### Injury Engine
- **Injury Engine** (optional soft dependency, renamed from SkyrimNet_Whipped; no fallback to the old names). `InjuryEngine.h/.cpp` detects `Injury_Engine.esp` + `Injury_Engine_Main.External_Damage` (Papyrus native `InjuryEngineInstalled`). Punish wounds the chosen part via `External_Damage` / `External_TortureText` (silent hit, returns the feeling text appended to the line; `InjuryEngine::PunishText`); Aid heals via `External_Heal`. Body parts: body, face, lips, nipples, back, left / right arm, left / right leg, pussy, cock, ass, custom. Sexual parts are dimmed while `injury_engine.body.include_sexual_parts` is off; picking one asks "Do you wish to enable torture sexual parts?" → `External_SetSexualParts`
- **Torture spells**: `Aid::PunishSpells` replaces `WeakAttackSpells` in `Hud::OnPunish`, `OrgasmEngine::PunishNarrated` and the player turn. With Injury Engine it returns `Aid::TortureSpells` (Flames / Frostbite / Sparks torture, SPEL 0x816–0x818): the ones the player knows; all three for an NPC when `injury_engine.action.require_whip` is off (`InjuryEngine::RequireWhip`). `Aid::PunishSpellDisplayName` drops " (torture)"
- **Torture bar**: `Hud.cpp` `OpenPanel` asks `External_PartPoints` (`InjuryEngine::PartPoints`, async) for every panel actor and opens once all answers are in; actors carry `injury` (`total`, `max`, `parts` by `InjuryEngine::PartTerm`). The Aid panel opens on the most damaged part (`aidMostDamagedPart`). Older Injury Engine: no bar
- Punish **Hits** box (1 to Injury Engine's max lashes, `injuryengineMaxStrikes` via `GetForeignConfigInt`)

### SexLab P+
- **SexLab P+ support**: AnimDB fills from P+, scenes end after the orgasms instead of looping (`Ending_Watch` calls `EndAnimation()`), pause and stage keys work, animation switches use `ResetScene` (`Scene.PPlus_SwitchScene`). Bridge `Scripts/Source_PPlus/SkyrimNet_SexLab_PPlus.psc` built with `skyrimse-pplus.ppj` (task "compile: pyro (P+ bridge)"). See [docs/developers/sexlab-pplus.md](docs/developers/sexlab-pplus.md)

### Force/Punish/Ask/Order
- **Force replaced by Punish.** `SexLab_Force` (`LLM_Force`) is removed; new **`SexLab_Scene_Punish`** (`Actions.LLM_Punish`: `speaker`, `target` = anyone else in the scene incl. the player, `method`, `part`, `reason`). Gate: StorageUtil `skyrimnet_sexlab_can_punish` (in a managed scene with someone else in it, set by `OrgasmEngine.ActionKeys_Refresh`). Not in `MCM.MiniGameActionNames`: it needs no mini-game. Named `SexLab_Scene_Punish` because `Sexlab_Punish.yaml` (out-of-scene spanking / whipping) already exists. See [docs/authors/actions.md](docs/authors/actions.md)
- **Ask / Order / Punish panel** (HUD, replaces the Force panel; subject / verb / object). `OrgasmEngine::AskOrderNarrated` (Papyrus `OrgasmEngine.AskOrder`) narrates "Bob orders Nina to <order>.", runs the target's decision (`StrategyDecision::RequestAnswer`, triggers `asked` / `ordered` / `punished`) and narrates "Nina agrees to|refuses Bob's request to <order>." (DirectNarration when the player is in or controls the scene, else `DirectNarration_Optional` via new `Effect_NarrateOptional`). Refusals (and reasons other mods add with `AddPunishReason`) are kept per actor as `PunishRecord`. `GetPunishReasonPhrases` → `GetRequestOptions` / `GetPunishReasons`; `onPunishResult` carries `verb`, `subject`, `object`. **no reason** and **custom** are always offered. The panel reopens with the last picks when they still fit
- **Punish sets no strategy**: the line ("Bob punishes Nina by pinching Nina's nipples, because <reason>.") is narrated with the punished actor as target; the decision that follows decides the reaction. Method is slap / pinch / punch / pull, a weak attack spell (Novice / Apprentice Damage Health) or a typed verb
- **HUD keys**: Ask / Order / Punish on **Num .** (VK 110, `sexlab.minigame.key_force`, dashboard "Ask / order / punish hotkey"; `Hud.cpp` path `sexlab.hud.key_punish` falls back to it), drawn in a new bottom row under Num 3; **Aid** moves from Num 0 to **Num Enter** (VK 13; `HotkeyVkToDx` treats `VK_RETURN` as extended, DX 0x9C). Top row keeps only Num *. Saved keys keep working

### Aid
- **Aid channel**: `Aid::StartChannel` keeps a healing spell going at its normal rate until the requested points are restored, the caster is out of magicka or the target is full; Aid panel adds "Heal up to _ points" (default Healing Hands) and caster / target pickers

### NPC strategy
- **strategies.json is the strategy list** (`SKSE/Plugins/SkyrimNet_SexLab/strategies.json`, read by `ReloadConfig`): `passive`, `mutual`, `selfish`, `selfless`, `deny_self`, `deny_all`, `deny`, `tease`, `focused`, `nonsexual` with label, phrase, option, observed and `order` texts. Removed `together`, `greedy`, `forcedorgasm`, `acceptforce`, `reject`, `cumquick`, the forced state (`forcedBy`, `forcedAction`, `ReleaseForced`, `GetForcedBy`, `SetForceMethod`) and victim-only strategies: every strategy is open to every role. Old co-save strategies are not restored
- **Mental break removed**: `ActorState::broken`, `UpdateBroken`, `IsMentallyBroken` (C++ and Papyrus), the `SkyrimNet_SexLab_MentalBreak` mod event, the HUD `broken` flag, `sexlab.minigame.mental_break` / `break_drain`
- **Decision prompts**: `minigame_strategy.prompt` / `minigame_player_turn.prompt` ask which strategy the NPC decides to start using, from one `timeline` (`BuildTimeline`: recent `PublicGetRecentEvents` as "X said:", "X thought:", narrations, events) instead of `recent_dialogue`. Current approach, partner approaches, forced / broken text, scene progress and the punishments block are no longer sent
- `0050_sexlab_activity.prompt`: `enjoyment` is described as closeness to orgasm, not arousal
- **API break** (`OrgasmEngineAPI.h`): `Strategy` values follow `strategies.json`; `IOrgasmEngineV1::IsMentallyBroken` and `EngineEventType::kMentalBreak` removed

### Disable OrgasmEngine
- **`sexlab.enjoyment.engine_disabled`** (new): SexLab / SLSO own enjoyment and orgasms. `Settings::engineOff` forces `miniGame` false; the tick fires only forced requests and skips gain / strategies / gate / safety net / group join; `NoteExternalOrgasm` skips `JoinGroup`; `Arouse` / `Calm` return false; `Effect_Mirror` becomes a 1 s pull (`Scene.Mirror_Apply` → `SetEnjoyment(…, "sexlab")`). `Engine_BeginScene` sets `DisableAllOrgasms(false)`; applies from the next scene. New natives `SexLabNet::IsOrgasmEngineDisabled`, `OrgasmEngine.IsEngineDisabled`. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#engine-disabled)
- **SLSO orgasm count fix**: SLSO's edging (`HoldOut`) moved `LastOrgasm`, so its 5 s guard swallowed our `DoOrgasm(true)`: no `SexLabOrgasm` event, no cum, nothing for mods that count orgasms (Radiant Prostitution). `Scene.SexLabForceOrgasm` works around it

### SLO Arouse
- **SLO Aroused NG orgasm relief in Combined mode**: SLO ignores `SexLabOrgasm` without SeparateOrgasms / SLSO and guesses orgasms itself at `HookOrgasmEnd`. `Scene.SLA_EngineOrgasm` (from `Orgasm_ApplyGroup`) calls `sla_DefaultPlugin.OnOrgasm` for engine orgasms that SLO's `FindActorWillOrgasm` won't cover. New `sexlab.arousal.engine_orgasm_relief` (true, Enjoyment). Off for OSL Aroused, SLSO, SeparateOrgasms, P+ and engine disabled. See KNOWLEDGEBASE

### Bug Fixes
- **Actor locks released on load**: SexLab cancels every scene on load, so `ActorLocker::Load` no longer restores co-saved locks; it clears their StorageUtil mirror (`skyrimnet_sexlab_scene_actor_lock`) instead. `Scene_Manager.Setup` releases any creator still `IsActive()` from the save
- **Animation change restarts stage 1** (SexLab 1.6x; `SetAnimation` keeps the current stage): `Scene.ApplyRestartStageOnAnimationChange` (`GoToStage(1)` while `Animating`, else `pending_stage_restart` until the next `StageStart`) runs from `CheckAnimationChange`, `NoteSeededRegistry` (Scene Menu) and `StageStart`; `WebUI_SwitchToRegistry` may `GoToStage(1)` before `SetAnimation`. P+ unchanged. Traced as `RestartStageOnAnimationChange`

### WebUI
- **Animation favorites**: new `favorites` table in AnimDB (survives resync). Scene Creator animation list has a header-less first column (☆ / ★, click toggles via `onAnimFavoriteSet`) and a **favorites** off/on filter (`_favorites_only`); rows carry `_favorite`
- WebUI Description Editor animation filter tab: **Start** (`#de-btn-start`, `deStartPick`) sends the pending pick (`deSendPendingSwitch`), unpauses and closes; enabled only while `dePendingActive()`. The switch goes through `WebUI_SwitchToRegistry`, which restarts at stage 1
- Scene Creator keeps actors locked by its own scene: the WebUI tracks form ids from the creator's own `_positions` (`SceneInfo.ownedFormIds` → `SC.ownedFormIds`) and accepts `status:"locked"` only for those. An NPC-initiated scene (e.g. sexual assault → Yes) opened with an empty Positions table. Scene Creator **Start** is disabled until an animation is selected
- **Clean Cum**: new action **`sexlab_clean_cum`** (`Actions.CleanCum`: `speaker`, `target`, `part` `mouth|pussy|ass|all`, `style` `roughly|normally|gently`; gate `papyrus_util FormListCount player skyrimnet_sexlab_cum_actors != 0`) and TargetMenu option `0510_clean_cum.json` (Actor and Scene; `TM_CleanCum`, style *silently* skips narration). `Decorators.ClearCumPart` clears one place from the bio and re-applies the rest of the SexLab overlay (`AddCum`); RegisterEvent narration
- **BondagePanel Start fix**: `TM_BondageFinish` iterated `group-devices.json` (83 Arms devices) while the panel lists the DD NG API catalog (233), so a worn device missing from the file was neither unlocked nor narrated. It now iterates the payload's `current` / `original` group keys; `ChangeDevice` resolves ids via `ArmorFromWantedId`, logs every group change and notifies on failure. `TM_BondageApply` also locks by id. Removed `SetGroupToId`, `UnlockWornInGroup`, `OriginalIdForGroup`, `OriginalIdAt`, `CurrentIdForGroup`
- **Legacy pre-Beta-25 copies removed**: `SKSE/Plugins/SkyrimNet/config/actions/*.yaml` and `SKSE/Plugins/SkyrimNet/prompts/…` are gone; actions and prompts ship only in the `external/goodprovider.sexlab/` content plugin

### Narration
- **No duplicate start narration**: `Scene.AnimationStart` no longer sends `RegisterEvent("sexlab update", <intent> + <description>)`; the StageStart that follows sends the one start (or change) DN / event. `CheckDuplicate` missed it because the texts differed ("Angi Start." vs "Angi initiates: ")
- **Watched NPC scene start is always Direct**: `StageStart` sends the NPC-only start as `DirectNarration` (skips the cooldown / speech-queue checks, sets `direct_narration_last_time`) when new `Scene.PlayerSeesScene()` holds (`NarrationNearby(sender)` and `SexLab_Thread_LOS(player)`); otherwise `DirectNarration_Optional("start")` as before. `start_level` below Direct still caps it
- **Narration levels** (new, top of the Narration category): `sexlab.narration.start_level`, `stage_level`, `orgasm_level`, `end_level`, `position_level`, `style_level`, `minigame_level` (strategy / request) each cap a narration at Direct (default, old routes) / Event (`RegisterEvent`) / ShortEvent (30 s short-lived event) / Silent; never upgraded. Orgasm below Direct skips the voice waits (stage extension, gate hold, final-stage dialogue hold). `position_level` replaces `sexlab.hud.pos_narration` (old false still means silent). Helpers `Utilities.NarrationLevel` / `NarrateBelowDirect`
- Auto play: removed the `TransformDialogue` call (the `speak` HUD key no longer makes SkyrimNet write a player line)

### Inja
- **Inja line breaks**: new native `InjaPrepare` (`Papyrus_Utilities.cpp`) turns a literal backslash+`n` (how `compile: papyrus` stores the Papyrus newline escape) into LF; Papyrus `Utilities.ParseInja` runs it, then `SkyrimNetApi.ParseString`, and `RenderSlPrompt` uses it. JSON variable values are not rewritten. Never call `SkyrimNetApi.ParseString` directly. See [docs/developers/papyrus.md](docs/developers/papyrus.md)
- `ParseActorNames` retries `actors_json` with `\"` unescaped and warns once (`pex not built with pyro`): raw `{{sl.actors.N}}` reached SkyrimNet from a mis-compiled pex

### Build
- New compile headers `Headers_Source/sla_PluginBase.psc`, `sla_DefaultPlugin.psc`, `sla_SexlabPlugin.psc`, `Headers_Source/SexLabPPlus/`. `compile: papyrus` adds `-h Headers_Source` and is the default build task

### Docs
- New [docs/developers/sexlab-pplus.md](docs/developers/sexlab-pplus.md); hotkeys, webui, orgasm-engine, actions, papyrus, requirements updated

## [0.35.2](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.35.2) — since [0.35.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.35.1)

### Actions / scenes
- **`sex_tags.json`** (new, `SKSE/Plugins/SkyrimNet_SexLab/`): AnimDB adds the `sexual` tag to every animation that has any of the listed tags (`LoadSexTagsFile` / `ApplySexualTagLocked`, loaded in `LoadSynonyms`; applied before the unchanged-row check during sync).
- `nonsexual*` scene settings: `tags_suppress` now uses `sexual` instead of the long list of sex tags. `NONSEXUAL_SUPPRESS_FALLBACK` is `sexual`.
- WebUI TargetMenu: the **sex** option and category are now **sexual**, with a single leaf `sexual` (legacy `pussy`/`vaginal`/… map to it). New option fields `creatorTags` / `creatorSuppress`: while Scene Creator is open, picking such an option only sets the creator's tag and suppress chips (sexual: `sexual` / -, affection: - / `sexual`, platonic: - / `kissing,sexual`). **Custom** opens a fresh creator with the `sexual` chip.
- Papyrus hotkey menu: **sex** is now **sexual** (`method="sexual"`). Affection skips the method prompt and uses the `nonsexual` setting, and so does multi-target affection.
- Lone hug narration is always "<speaker> hugs <target>." The `direction: getting` swap was dropped: Nina calling a hug with `getting` narrated "Bob hugs Nina."
- `StartScene_Event` refuses (returns False, no narration) when the speaker, target or third actor is busy: in a SexLab / OStim scene, dead, in combat (`Scene_Manager.IsBusy`), or holding the Scene Creator lock (new `Actions.ActorUnavailable`). Yaml eligibility only checks the speaker, so a bystander's lone hug (`pa_HugA` idle, which bypasses SexLab) on a scene victim pulled her out of the SexLab animation

### Orgasm / narration
- **Arouse / Calm narrations are short-lived events**: `Effect_Narrate` now calls `SkyrimNetApi.RegisterShortLivedEvent` (eventId `<type>_<source>_<target>`, 30 s TTL) instead of `DirectNarration_Optional`, and `EmitGroup` flushes pending ones the same way instead of folding them into the orgasm DN (`extras` always empty).
- **Gate voice mark before the DN**: `GateNarrationSent(sid, mark)` takes the `NarrationMark()` from just before the gate DN instead of after it. A voice could start 45 ms after the late mark (2026-10-08 logs); one starting earlier was missed and the gate waited `gate_wait_max` (20 s).
- **Stage fold waits for StageStart**: a stash pending to fold into the next stage DN no longer flushes alone at `orgasm_delay` (`Scene.OrgasmWindow_HoldForStage`, up to the 2× cap). In the 2026-10-08 logs the window flushed 0.15 s after StageStart began, giving two messages.
- **Take-control key** (`sexlab.hud.key_take_control`, default Num * (VK 106, DX 0x37), controls group; HUD *auto* / *control* cell in a new top row above Num -). Bound in the HUD keys and, outside the HUD, as an unconsumed `KeyHandler::Register` callback (ignored while a menu or the WebUI is open).
  - **Auto play** (pressed in the player's own scene): `OrgasmEngine::SetAutoPlay` sets the player's new `ActorState::autoPlay`; the new `AiDriven(st)` (NPC: `!playerDriven`, player: `autoPlay`) replaces the player checks in `StrategyAllowed`, `StrategyStep`, the default migration, `ApproachOf`, `GetStrategyDecisionInput`, `SceneNpcs`, `GetStrategyText` and the HUD strategy label, so the engine plays the player's strategy like an NPC's. NPC Greedy / ForcedOrgasm still never force the player. Per-scene `autoPlay` ends with the scene; **sticky** preference (`g_autoPlaySticky`, co-save v8) turns it back on in later scenes until Num * turns it off.
  - **Player turn** (`StrategyDecision.cpp`, new template `prompts/decisions/sexlab/minigame_player_turn.prompt`, both prompt folders): when auto play turns on, at scene start and after each line anyone in the player's scene speaks, one decision request asks `strategy` (choice), `speak` (noul, not after the player's own line), `hotkey` (choice: none / previous / next / pos_up / pos_down / slower / faster / pause / `deny_p<slot>` / `allow_p<slot>` / end / aid / force, only what the HUD offers now) and, when offered, the dialog answers `aid_option` + `aid_part` and `force_option` + `force_method` + `force_part`. The key goes through `Hud::PressKey` (same path as the HUD), Aid through `Aid::Apply`, Force through the new `OrgasmEngine::HudForce`; then `speak` p ≥ 0.5 dispatches `Menu.Hud_OnKey("speak")` → `SkyrimNetApi.TransformDialogue("<player> replies")`. Floors: `decision_min_confidence` for a key, 0.8 for `end`; at most one key and one line per 5 s; one request in flight, later lines coalesced.
  - **Take control of an NPC** (pressed with no scene of the player's, crosshair on an actor in a managed scene): `OrgasmEngine::SetPlayerDriven` stops that NPC's strategy steps and decisions, and the HUD shows that scene "as <npc>". Every key acts as the NPC: arouse / calm paid from its stamina / magicka, speed, pause, stage, swap, end and deny on its scene (`Menu.Hud_OnKey(control, focus, anchor)`, `Scene.ToggleDenyOrgasm(actor, denier)`), Force as the NPC (panel reads "<npc> forces …"); Aid is hidden. Focus defaults to the first actor that isn't the controlled one. A press releases; so do the scene ending or the player's own scene starting. No SexLab thread control (N) is used.
  - Engine: `GetActorScene` / `StepSceneSpeed` / `GetSceneSpeedLevel` / `IsScenePaused` / `GetSceneStage` / `GetForceInfo` take an anchor actor (the `*Player*` versions wrap them), `SceneIdOf`, `GetDecisionMinConfidence`; `PlayerAggressorScene` → `AggressorScene(forcer)`.
- **Aid key** (`sexlab.minigame.key_aid`, default Num 0, mini-game only; HUD *aid* cell under Num 1, greyed out without options via `Aid::HasOptions`, checked at most once a second). Opens the WebUI Aid panel (`openAidPanel` / `onAidResult`): "<player> <option> on <scene actor>". New `Aid.cpp` lists healing / stamina spells (beneficial Value Modifier effects on Health / Stamina, base list + `addedSpells`) and potions. A spell's restore is applied directly (magnitude × duration; a concentration spell counts as 3 s of casting) and its magicka cost spent; unaffordable spells are disabled. A potion is removed from the caster. Narrated with `Effect_NarrateDirect`
- **Weak spells as Force methods**: the Force panel lists the player's Novice / Apprentice Damage Health spells after the presets. Picking one narrates "<forcer> hits <victim> with <spell>; the pain, and the fear of another, force <victim> to …" (the pain and fear compel obedience, not the spell; "cowed by the pain of <spell> and the fear of another") and queues a health hit of the spell's smallest magnitude, never below 1 health (no cast: no combat, no bounty)
- **Visible Aid / Force spells**: `Aid::PlaySpellVisuals` plays the spell's or potion's own effects after the direct restore or hit: each MGEF's `castingArt` on the caster (spells), `effectShader` and `hitEffectArt` on the target, and `kRelease` / `kHit` sounds (3 s for a concentration spell, else 2 s). Still no engine cast. `Aid::QueueWeakSpellHit` now takes the forcer and spell
- **Aid / Force body part** (HUD only): both panels add a body-part pulldown (`BODY_PARTS` body / pussy / ass / nipples / custom text) sent as `location` in `onForceResult` / `onAidResult`. Narration only: `Aid::Apply(…, location)` reads "casts <spell> on <actor>'s <part>" / "pours a <potion> on …" ("her / his own <part>" on self); `PlayerForce(…, location)` → `ForceLocked` targets "<victim>'s <part>" and appends " to the <part>" to the method noun. HUD presets are now `slap` / `pinch` / `punch` / `pull` (new `kLocatedForceMethods`; cover mouth dropped). "body" or no location keeps the old lines; the `SexLab_Force` action passes none, so its old preset keys (`kForceMethods`) are unchanged.
- **`SexLab_Aid` / `SexLab_Force` actions** (both action folders, `actions_index.json` regenerated): NPC mirrors of the Aid and Force keys, `Actions.LLM_Aid` / `LLM_Force`. `PlayerForce` is now a wrapper over `OrgasmEngine::Force(forcer, …)` (any non-victim forcer, non-player victim). New natives `Aid`, `Force`, `HasAidOptions`, `CanForce`. Eligibility via StorageUtil `skyrimnet_sexlab_can_aid` / `skyrimnet_sexlab_can_force` (`OrgasmEngine.ActionKeys_Refresh` from `Engine_BeginScene` and after an aid, `ActionKeys_Clear` at scene end). Both added to `MCM.MiniGameActionNames`
- **Strategy decisions** replace the `SexLab_Strategy_*` actions. New `StrategyDecision.cpp` asks SkyrimNet's decision model (`PublicSendCustomDecisionToLLM`, public API v12) with the new decision template `prompts/decisions/sexlab/minigame_strategy.prompt`: every NPC when the scene is ready for NPC steps (replacing the role defaults, which stay as the fallback), and the speaker after each `dialogue` / `dialogue_npc` / `dialogue_background` event. Context: the engine's facts and allowed options (`GetStrategyDecisionInput`; target strategies as `<key>_p<slot>`), Skyrim relationship rank to each partner (`BGSRelationship`), plus profiles, the act (`sexlab_get_threads`) and recent events pulled by the template. Answers apply through `ApplyStrategyDecision` (stale-dropped by scene `generation`). One request in flight per NPC, later lines coalesced. New `sexlab.minigame.decision_strategy` (true). `no_decisions_route` warns once and keeps the defaults. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#strategy-decisions)
  - Confidence floor: a strategy change needs `answers.strategy.confidence` ≥ new `sexlab.minigame.decision_min_confidence` (0.6; no confidence reported = no floor). A first in-game run changed a strategy on p=0.44. `ApplyStrategyDecision` now returns `DecisionResult` (changed / kept / dropped / low confidence / unknown), and the answer log line names it; a late answer for an ended scene logged "kept" before.
  - Strategy changes no longer show a `Debug.Notification`. Decision-made changes are not narrated; they register a short-term `sexlab_strategy` event with how the change looks to others ("Lydia appears to be focused on her own enjoyment.", new `kStrategies[].observed`). `Effect_StrategyChanged(actor, target, msg, observed, narrate)`; `SetStrategy` gains a `StrategySource`
  - Removed: the 14 `SexLab_Strategy_*` actions (both action folders, `actions_index.json` regenerated), `Actions.MiniGame_Strategy` / `MiniGame_StrategyForce` / `MiniGame_StrategySelf`, `Effect_StrategyEligibility` and the engine's eligibility masks. The MCM mini-game action list is Arouse / Calm only
  - 0050: the speaker's "Your current approach" line now ends "Speak and act in line with that approach."
- **Mini-game calibration** (orgasms came far too early: an NPC on Mutual orgasmed 30 s into an 88 s scene). `CalibrateMiniGame` sets each scene's passive and NPC-step rates once, from the first main animation's timers, so every NPC on Mutual reaches `sexlab.enjoyment.mutual_target` (87) at the end of the second-to-last stage, stage spikes included. New `sexlab.enjoyment.passive_share` (0.3) splits that budget between passive gain and strategy moves. Role multipliers now only set roles relative to each other in the mini-game; `npc_step_min/max` only set the step's random spread in timed scenes. NPC steps wait for the stage timers. Player scenes: NPC steps cover one actor, so the player has to play. DOM slaves, Together mode and untimed scenes are unchanged. Co-save `'ORGE'` v7. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#mini-game-calibration)
- **Ending gate in AI-driven mini-game scenes** (logs: orgasms landed anywhere; a female lead's second orgasm rarely came, so the ending never fired; a final-stage orgasm at SexLab's last `StageEnd` started `Ending_Hold` after `AnimationEnding`, so the response was cut). New `SceneAiDriven(sc)`: every non-DOM actor `AiDriven` (NPCs, player on auto play). Such scenes now use the `sexlab.ending.gate` gate (`aiGate`): earlier orgasms no longer skip it, the ending lead passes without a roll (cooldown ignored in the second-to-last stage), a pending request passes, others roll. From the second-to-last stage on, non-rushing actors are capped at 98 and skip the natural orgasm test (forced still fires), so the gate's orgasm is the scene's last: narrated at the end of stage N-1, which is held until its voice, then the final stage is held (`Ending_Hold`) until the response has played. Player-controlled mini-game scenes are unchanged. Log `ai_gate=` / `ending_lead=` on `gate` lines
- **Scene endings, from a log review** (`review-logs/2026-10-08_112127`):
  - **Sticky auto play**: `SetAutoPlay` sets `g_autoPlaySticky` (co-save `'ORGE'` v8); `BeginScene` turns the player's `autoPlay` on before the role default. Turning it on now always replaces the placeholder Passive with the role default (a forced player keeps an allowed strategy). `minigame_player_turn.prompt` (both folders): on `auto_play` / `scene_start` it asks for a fitting approach instead of keeping the current one, and Passive only fits someone reluctant, exhausted or uninterested (18 of 18 player turns chose passive)
  - **Aggressor in the gate**: every aggressor expected to orgasm passes the gate outright (cooldown and earlier orgasms ignored). A victim follows the aggressor's strategy: ForcedOrgasm passes it, Tease keeps it out of the gate and the join, else it rolls. In gate scenes (new native `IsGateScene`) an early aggressor orgasm no longer ends the scene
  - **Final-stage hold ends with the response**: `NarrationTiming` tracks the paired response's `SkyrimNet_SpeechComplete`; new natives `NarrationMark` / `ResponseDoneSince`. `Ending_Poll` releases once that response has played (the speech-queue test only without a paired response), and release no longer adds the held time. `sexlab.ending.dialogue_hold_max` default and max 45/120 → 30 (Papyrus caps at 30). A stage change under the hold applies it again
  - **Gate dispatch margin**: the gate fires `lead + 2 s` before the stage ends, so `Gate_Hold` lands before SexLab advances
- **Final stage stuck after the hold release** (`review-logs/2026-10-08_114804`: a player-aggressor scene on B_B_ACG sat on stage 5/5 after `Ending_Poll released final stage`, no SexLab `StageEnd` ever; cause not visible, `StageTimer` / `TimedStage` are private). `Ending_Poll` now starts `Ending_Watch`: still on the same stage and animation `FinalStageRemaining + 15 s` (`ENDING_WATCH_GRACE`) after the release, it calls `thread.EndAnimation()`. The pause key holds the watch. Release and watch log `auto:` (`thread.AutoAdvance`) `timed:` (`HasTimer`) `menu:` `state:` `stage:` to name the cause next time. `FlushOrgasmWindow` re-registers the poll while watching
- **`AnimationEnd` Papyrus errors**: SexLab's ending reset could leave `thread.positions` unreadable partway through (`Cannot get the length of a non-array`, the afterglow trace logged `positions:-1`), so `ActionKeys_Clear` never ran at scene end. `AnimationEnd` reads `thread.positions` once at entry. `exhausted_actors = None` ("Cannot cast from None to Actor[]") is now an empty array
- **SexLab stage-term leak fixed**: `Scene.Mirror_Apply` keys its baseline by stage and animation (`sl_mirror_stage`, `sl_mirror_anim`), so SexLab's own +10 stage step is no longer folded in as an external change (`SexLab added 10` before every stage change)
- **Arousal floor** (SLO Aroused NG / OSL Aroused, optional): `Scene.Mirror_Apply` calls `Arousal_Floor`, which raises `slaFrameworkScr` exposure so arousal is at least enjoyment. Raise only; locked actors skipped. New `sexlab.arousal.floor_enjoyment` (true, Enjoyment category)
- New `sexlab.enjoyment.group_join` (85): when someone orgasms, others at this enjoyment or more join them outright, in one narration. Below it the `enjoyment + random(0, random_bonus) ≥ 100` roll still applies (it never passed under 90)
- **Fatigue stages**: crossing regen 90 / 40 / 0 narrates (DirectNarration) "<name> is breathing hard." / "is tired." / "is exhausted." Regen goes down to -10 (`kRegenFloor`); below 0 it drains stamina even from full
- Mini-game presses weaker: `arouse_amount` 3 → 2.4, `calm_amount` 4 → 3.2 (now float settings), `npc_step_min/max` 5/10 → 4/8. Forced actors arouse / calm at 50%. Existing saved config values are kept
- **Regen decay calibrated per scene**: `ApplyStageTimers` sets `regenRate = (100 − regen_at_orgasm) / targetSecs`, new `sexlab.stamina.regen_at_orgasm` (45), so a Mutual NPC's orgasm cost leaves it tired (about 35) and -10 comes at about 1.6× the scene's expected length. `regen_decay` (35 → 40 per min) now only applies to scenes without timers. No regen loss while no actor expects orgasm, until the actor's enjoyment reaches 50
- **NPC steps wait for real timers**: SexLab's `thread.Timers` is empty at the first `Engine_SetStage`, and that empty `SetStageTimers` used to start uncalibrated steps (+7..12 every 2 s for 5–9 s; one 5-stage scene orgasmed in stage 2). Steps now start on the first non-empty timers, or 10 s after `BeginScene` for a scene that never sends any
- New strategy **Non-sexual** (`kNonSexual` = 11, `SexLab_Strategy_NonSexual` in both action folders, shell `StrategyId`, MCM mini-game action list): the default while no actor expects orgasm; NPCs on a default switch to / from it when that changes
- **Sex is hard work**: per-actor stamina regen decays during sex (`sexlab.stamina.fatigue` / `regen_at_orgasm` 45 / `regen_decay` 40 per min / `orgasm_cost` 10, new **Stamina** settings category). A non-victim reaching regen -10 ends the scene ("is too tired to continue"). The end narration and 0550 report breathing hard / tired / exhausted on the same 90 / 40 / 0 tiers. Native `GetStaminaRegen`, shell `Effect_Exhausted`, `Scene_Manager.EndExhausted`, position obj `stamina_regen`, co-save `'ORGE'` v6. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#sex-is-hard-work-stamina-regen). **Disabled for now**: the four `sexlab.stamina.*` settings (and the Stamina category) are removed from the manifest and no longer read; `staminaFatigue` defaults off. Code, natives, Papyrus and 0550 are kept (inert: `GetStaminaRegen` returns 100)
- **Shift retargets arouse / calm**: while Shift is held, a mini-game arouse / calm press (keys or mouse) goes to the actor after the HUD focus in the list, wrapping (1→2, 2→1); focus does not change. `Hud::OnArouseOrCalm` reads Shift from the game's keyboard device state (`BSWin32KeyboardDevice` `curState`). The HUD marks that row with `⇧` (`hudUpdate` field `shiftTarget`)
- HUD strategy tags are short names (arouse all / arouse self / arouse others / finish together / hold back / force orgasm / give in). Forced actors show `⛓️` + what they actually do. Strategy changes no longer show a notification
- Two modes, `sexlab.enjoyment.mode` (select; replaces the `sexlab.minigame.enabled` bool, which is only read when the mode is unset; manifest default and unset fallback are Multi-Orgasm Mini-game), also an MCM **Orgasm mode** menu option that writes the same key (`PatchConfig`). See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#modes-and-the-sexlab-bonus)
  - SexLab bonus per actor, computed in C++ from SexLab's `StartAnimating` formula (relationship rank, Lewd/Pure by victim / aggressor / normal, partner act skill): new native `SetBonusInputs`, sent by `Scene.Engine_SetBonusInputs` from `Engine_SetSkills`. Settings `sexlab.enjoyment.bonus_scale` / `bonus_clamp` / `together_k_range` / `minigame_bonus_mult`
  - **Always Orgasm Together**: enjoyment follows `1 − (1 − p)^k` over stages 1..N−1 (stage clock `stageElapsed`, k from the bonus), capped at 98 until the final stage; the gate passes every expected actor without a roll; no stage spike. Replaces the passive rate (DOM slaves keep it)
  - **Multi-Orgasm Mini-game**: passive rate × `(1 + minigame_bonus_mult × bonus)`; no gate, no safety net
  - NPC strategies (chosen by strategy decisions, below): natives `SetStrategy` / `GetStrategy` / `GetStrategyText` / `GetForcedBy`, shell `StrategyId`, `Effect_StrategyChanged`. Steps every `sexlab.minigame.npc_interval` by `random(npc_step_min, npc_step_max)`; role defaults `sexlab.minigame.default_strategy_normal` / `_aggressor` / `_victim`. Greedy / ForcedOrgasm force the target (AcceptForce, or the `sexlab_strategy_rejectforce` category). Broken actors arouse themselves
  - Player **Force** key (`sexlab.minigame.key_force`, default Num .; HUD cell under Num 3 while the player is an aggressor, greyed out without a non-player victim). Opens the WebUI Force panel (`openForcePanel` / `onForceResult`): victim, strategy (`GetPlayerForceInfo`: the victim's own allowed strategies, default selfless), method (slap / pinch / punch / pull / custom text, plus a body-part pulldown; see **Aid / Force body part**). `PlayerForce` sets AcceptForce with `ForcedAction::kPlayStrategy` (saved as `3 + strategy`, no co-save bump) and the fear cooldown `sexlab.minigame.fear_cooldown` (default 2 s; AcceptForce only, no rejectforce). Narrated through new `Effect_NarrateDirect`
  - Greedy / ForcedOrgasm carry a force method (native `SetForceMethod`); AcceptForce / RejectForce narration names it
  - 0050 activity prompt shows each actor's strategy (position obj `strategy`); scene HUD tag
  - Co-save `'ORGE'` v5 (stage clock; bonus, curve progress, strategy, target, forcer). C++ API `IOrgasmEngineV2` (`SetStrategy` / `GetStrategy`)
- Group, gate and final-stage orgasm rolls are thresholds, not percent chances: `enjoyment + random(0, random_bonus) [+ stage_spike for gate/final] ≥ 100` (`RollOrgasm`). Was `uniform(0,100) < enjoyment`, so an oral giver at 30 enjoyment joined her partner's orgasm. The final roll drops its passive-gain top-up. `random_bonus` moves to the Enjoyment settings category (same key).
- Passive gain, cooldowns, edging, stale-scene and narration windows run on an unpaused engine clock (`Now()` advances only by the tick `dt`, which is 0 while the game or WebUI is paused). The tick `dt` clamp drops from 1.0 s to 0.5 s so a save/load hitch credits little

### Papyrus
- **`ActorLocker` (C++) + `SkyrimNet_SexLab_Locker.psc`** own creator locks (co-save `ALCK`); `TryLock` / `Unlock` also mirror `StorageUtil` `skyrimnet_sexlab_scene_actor_lock` so SkyrimNet action YAML and TargetMenu eligibility stay in sync. `Lock` / `Unlock` / `IsLocked` / `LockAll` (all-or-nothing) / `UnlockAll`; `Lock` rejects dead / combat / already locked / SexLab AnimatingFaction / OStim. `Scene_Creator.LockActorLock` etc. are thin wrappers; `Actions`, `Menu`, `Scene_Manager` lock checks call `SkyrimNet_SexLab_Locker.IsLocked`.
- **Scene Creator actor table: eligible only.** Actors in a SexLab scene or held by the locker no longer appear (`scActorSexLabEligible` accepts `status:"ok"` only). The nearby scan reports locked actors as `status:"locked"`; `IsAvailableActor` rejects them.
- **Control Panel pulldown labels**: in-scene actors read `Name (SexLab)` (was the cropped `(sexla)`), locked ones `Name (locked)`; both stay selectable. Greyed-out reasons are spelled out by `NearbyReasonLabel` (C++) / `NEARBY_REASON_LABELS` (JS): `Ostim`, `Child`, `Dead`, `Combat`, `Unloaded`; the `status` field stays lowercase.
- The first time the menu hotkey is pressed on a save, a mismatch shows a "There is likely a problem" dialog offering to rebuild, instead of opening the overlay (`AnimDb.IsAligned`, `hotkey_db_checked`). The check waits while a rebuild or prompt is in progress or SexLab isn't enabled. The load-time prompt keeps its explained-gap exemption
- AnimDB loaded fewer animations than SexLab slotted (2588 of 2844) with no explanation. The sync now traces per-reason skip counts (null, unregistered, empty registry) with the first 10 names, and the SKSE side warns on duplicate registries and failed upserts. `EndSync` logs `duplicate_registries` / `upsert_failures`
- The "animations doesn't match" prompt no longer repeats when SexLab's slot count and the DB row count are unchanged since the last completed sync (an explained gap); any slot-count change re-prompts
- Stage keys (HUD next / previous, `TM_GoToStage`, AnimationMenu prev/next) only call `GoToStage` while the thread is in `Animating`; presses that land during `Advancing` / `Frozen` / `Refresh` are ignored and traced (`Actions.StageKeyReady`). Report: next stage kept falling back to stage 1 on SexLab 1.6x
- Stage diagnostics: `Scene.TraceStageState` on every StageStart / AnimationStart (stage, last stage, thread state, registry, LeadIn; flags "stage went backwards"), stage before/after on every `GoToStage` / `SetAnimation` / `ChangeActors` we call, trace-only `HookActorChangeEnd` / `HookLeadInEnd` handlers, and the SexLab build (version, P+, SLSO) at `Scene_Manager.Setup`

### SKSE / WebUI
- CommonLibSSE license: `SKSE_Source/lib/CommonLibSSE-NG` is now a vendored MIT copy of `MinLL/CommonLibVR` v4.39.5 (was the GPL-3.0 alandtse submodule v11.0.0). No plugin code changes.
- WebUI TargetMenu hover hold: `tmBindHoverDrill` records the column (`tmColumnKey`) of a hover-opened panel and holds it `TM_HOLD_MS` (1 s); hovers in other columns wait out the hold, siblings in the same column switch at 150 ms, clicks bypass it, closing the menu clears it. Stops cascade flicker while moving the mouse to a child panel. Cascade navigation (field hover, branch drill, leaf fold, ‹ back) now calls `ssRefreshFieldCascade` (columns + `cascade-open` only) instead of `renderPapyrusPanel`, so the parameter panel isn't rebuilt under the mouse.
- `AnimDb_SubstituteActors` warns when `actors_json` fails to parse or `{{sl.actors.` tokens are left after substitution (logs names count, JSON and description)
- `SNSL_JValue.isExists` / `isMap` / `isArray` / `isFormMap` no longer log `dead handle` (a save load logged about 66 such errors from `Scene.Initialize`'s re-validation). A `dead handle` line now always means a real read or write on a stale handle
- **Scene Creator nearby add fixed**: clicking a nearby actor (Nina, as a third actor) did nothing, and after a slot freed up the actor still could not be added. Since M25 an add waited in `SC.pendingNearby` for an `onResolveActorMeta` reply carrying its `'n<k>'` id. The reply came back on the generic branch, so the entry was never pushed and the duplicate check blocked the actor for the session. `scSelectNearby` now pushes the position at once and sends an `'m<k>'` enrich request. `actorAnimMetaResult` matches gender / race key / name by form id. `pendingNearby` is removed
- WebUI Settings panel shows the AnimDB animation count next to SexLab's slot count, with a 200% red warning to rebuild whenever they differ (strict compare)
- When the counts differ, the ControlPanel title (mode pulldown) is replaced by a red **Rebuild DB** button
- New game with no AnimDB: the WebUI showed no warning and no **Rebuild DB** button, and the counts read `0 / ?`, because the SexLab count was only pushed once SexLab was enabled. An empty DB now always counts as a mismatch (Settings warning "Animation database is empty", ControlPanel **Build DB**), and the menu hotkey pushes the SexLab slot count on every open (`AnimDb.PushSexLabCount`)
- Every WebUI rebuild button (ControlPanel, Settings) closes the WebUI and starts the rebuild; Settings no longer switches to the Log panel
- The ControlPanel title is plain text "SkyrimNet SexLab" when no extra control modes (`ControlPanel/*.json`) are installed; the mode pulldown only appears with two or more modes
- AnimDB tag cleanup on upsert uses a bound statement (a registry containing `'` broke it)
- Overlay open and scene pushes were slow because every plugin native waited a frame per call (registered without `callableFromTasklets`). Thread-safe natives now register with it: the `SNSL_JValue` / `SNSL_JMap` / `SNSL_JArray` store (not the form-keyed calls), `JsonLowerCaseKeys` / `JsonQuote` / `UuidToDecimalString` / `VkToDxScanCode`, `TraceLog`, and the read-only AnimDB queries. Sync / save natives are unchanged
- Each scene push builds the scene state once (`BuildWebUISceneMenuState`, now carrying `_registry` / `_anim_name` / `_tags`) and sends it to both the Scene Menu and the Description Editor; `BuildWebUIAnimationMenuState` delegates to it. Removed the per-open `DbgAnimList` debug traces from `BuildInThreadAnims`, `WebUI_TakeCancelSnapshot` and `ApplyWebUICommit`
- Description Editor actor table (O / dressed / V / speaking) now shows and edits only the live scene, applied at once via `onSceneAnimUpdate` → `Scene.WebUI_OnAnimUpdate` → `WebUI_ApplyLivePositions`. It no longer reads AnimDB rows for it. Only **Save** writes the values to the JSON / AnimDB; stage text still autosaves. `WebUI_OnAnimRegistrySave` is disk-only (dropped its `_scene_sid` live-apply branch)
- New Description Editor **Load** button (right of Save): `ClearUserAnimDefaults` + `ReloadAnimationDefaults(false)` reloads the animation's AnimDB defaults into the scene, re-dressing included
- While an animation pick is pending, the actor table shows the live values read-only (no AnimDB defaults preview); the pick's stage text is still previewed
- Cancel snapshot also restores victim status (silently) and re-strips an actor dressed since the overlay opened; actor-table edits and Load mark it dirty
- Leash panel moved out of the core overlay into SkyrimNet_Leashed. New extension-panel API: option JSON `panelScript` loads a script from `PrismaUI/views/SkyrimNet_SexLab/` that calls `registerTargetPanel(kind, {render, onOpen, skipHeader})`; `papyrusQuery(script, fn, formId)` → C++ `onPapyrusQuery` calls `script.fn(Actor) Global` returning String. Replaces `onLeashStatus` / `leashStatusResult`. See [docs/reference/extension-panels.md](docs/reference/extension-panels.md)

## [0.35.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.35.1) — since [0.35.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.35.0)

### Actions / scenes
- Lone hug (`StartScene_Event` resolved `hug` → `pa_HugA` `playIdleWithTarget`) now stops combat and sheathes both actors first (new `Actions.CalmForPairedIdle`, mirrors DOM `CalmActorFast`) and waits up to 1.5 s for the sheathe. A paired idle played while the player held a drawn weapon (whip) left the player unable to attack afterward. The path now logs a `lone hug pa_HugA` trace

### Orgasm / narration
- Removed the HUD deny key's Transform (`sexlab.hud.deny_transform` setting, `TransformDialogue` call, `ToggleDenyOrgasm` `from_hotkey` and `SetDenyOrgasm` `transform` params). Deny / allow orgasm are plain events for every source: "<denier> forbids <actor> from orgasming without permission." / "<denier> permits <actor> to orgasm."

### SKSE / WebUI
- Aligned with SkyrimNet beta26 rc4 (PublicAPI v12). Every API symbol this plugin uses is unchanged. The rc4 `PublicAPI.h` includes `PublicAPIDiaryQuery.h`, which neither rc4 zip ships, so `SKSE_Source/include/PublicAPIDiaryQuery.h` is a local stand-in (delete it once upstream ships the real file)
- CommonLibSSE-NG submodule bumped from v4.10.0 to v11.0.0 (`alandtse/CommonLibSSE-NG`, branch `ng`) for Skyrim 1.7.x / 1.7.99 (Address Library format 5). `.gitmodules` URL now uses the repo's current name (was `CommonLibVR`). CommonLib is GPL-3.0-or-later with the Skyrim Modding Exception from v5 on
- TargetMenu Scene catalog: removed `0100_stop`, `0200_stage`, `0300_position`, `0400_animation` and their dead panel JS (`tmRenderStopPanel` / `tmRenderStagePanel` / `tmRenderPositionPanel`, cast-draft helpers, `tmCastDraft`). The Description Editor covers stop / stage / actor order / animation. Manual (non-MO2) upgrades should delete those four files
- Description Editor **continue scene** closes the WebUI (`requestWebUIHide(true)`) after sending its DirectNarration
- New HUD scene keys **PosUp** / **PosDn** (`sexlab.hud.key_pos_up` PgUp, `sexlab.hud.key_pos_down` PgDn) in a new column left of Num 7 / Num 4; the HUD controls grid is now 5 x 3. `Menu.Hud_OnKey pos_up|pos_down` → `Scene.HotkeyChangePositions` (SexLab `ChangePositions`, then `AlignActors`). New `sexlab.hud.pos_narration` (**Narrate position changes**, on) narrates "The scene changes to <stage description>" with the new roles
- Camera: `Hud.cpp` `Tick` edge-detects `IsInFreeCameraMode()` true to false mid-scene and calls `Menu.Hud_OnKey("camera_lock")` (ForceThirdPerson if first person, `EnablePlayerControls` look/camswitch only). `Scene_Manager` records `Game.GetCameraState()` on `HookAnimationStarting` (before SexLab forces third person) and on `HookAnimationEnd`, once the player has no active thread, turns TFC off and restores first/third person (`RestoreCameraAfterScene`).
- `sexlab.minigame.mouse` (**Allow right mouse to arouse and left mouse to calm**) now defaults to on (manifest `defaultValue` + `Hud.cpp` fallback). A value already saved in settings.yaml is kept

## [0.35.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.35.0) — since [0.34.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.34.1)

### Actions / scenes
- `nonsexual_male_position_0/1/2` now match `nonsexual`: `strict`, `tags_any` cuddling/hug/spooning/kissing/headpat/handholding/lappillow, and the full sex-act suppress list. LLM `SexLab_Nonsexual_Cuddle` / `SexLabComfortCuddle` send `sitting|laying` as the method tag; with no `tags_any` and a non-strict setting, the posture alone (or the step-3 fallback that peels suppress tags) picked sex animations
- New LLM action `SexLab_Change_Style` (speaker + `forcefully|normally|gently`) changes the style of the speaker's live scene, with one DirectNarration
- New LLM mini-game actions `SexLab_Arouse` / `SexLab_Calm` and `SexLab_AllowOrgasm` / `SexLab_DenyOrgasm` (`speaker` + dynamic `target`, eligible while the speaker is in `SexLabAnimatingFaction`; `MCM.ApplyMiniGameActions` unregisters them while the mini-game is off). See [docs/authors/actions.md](docs/authors/actions.md)
- New `SexLab_Nonsexual_Cuddle`; `SexLab_Nonsexual_Accepted` renamed `SexLab_Nonsexual_General`
- LLM outfit actions `change_outfit` / `change_outfit_target` replaced by `outfit_dress` / `outfit_undress` (`Outfit_Dress` / `Outfit_Undress`); helper `helpers/sexlab/none_change_outfit` removed
- Dual-ship LLM actions and prompts: canonical `external/goodprovider.sexlab/` plus pre-0.25 copies at `config/actions/` and `prompts/` (`tools/sync_legacy_skyrimnet_content.py`)
- Scene settings gain `tags_any` (at least one), `tags_prefer` (soft OR), `tags_suppress_unless_bound` (only while nobody wears DD heavy bondage), `exclude_settings` (drop animations another setting would pick), `synonyms` (default `broad`; widens every tag key, suppress included), `strict` (the fallback never drops suppress / `tags_any` / `exclude_settings`) and `gender_match`. C++ `AnimationDB::ApplySceneSetting` applies them on every query that carries `_setting` (Papyrus `QuerySexLabAnimsFromAnimDb`, TargetMenu random/resolve, `ExecuteAction`, Scene Creator draft filter); `ResolveTags` / `AppendMatchingTags` take the setting as a base so a method leaf never resolves to tags the setting then empties. See [docs/reference/scene-settings.md](docs/reference/scene-settings.md)
- TargetMenu review: on Start (method random) only the scene setting filtered, so sex and rapes drew from all 411 two-actor animations and cuddle/punish from pools full of sex animations. New `consensual` (sex), `nonsexual` rewritten as **affection** (was *cuddle*), new **platonic** option + `nonsexual_platonic` (no kissing), `punish_spanking*` strict + any gender, `punish_pleasure_pain_rape` = everything but affection/platonic, preferring aggressive. `default.json`: `synonyms: broad`, `tags_suppress_unless_bound: armbinder,yoke,cuffs,bound`. Punish option `methodSettings` sends **whip** to `punish_whipping_oral`, which sets new key `assume_bound` so its DD-only whip animations are never gated
- `AnimDb_CsvHasTag` matches through strict clusters (`kiss` = `kissing`). The kissing → `nonsexual_kissing` switch skips `nonsexual_platonic`
- Tag synonyms: `synonyms-strict.json` (true equivalents) and `synonyms-broad.json` (default; adds families) in `SKSE/Plugins/SkyrimNet_SexLab/` group tags into clusters. A must or suppress tag matches every animation tagged with any member of its cluster. The clusters were curated from all 274 tags in the 531-animation AnimDB. Mode parameter `_synonyms` (`broad|strict|none`) on AnimDB filters, `AnimDb_ResolveTags(…, synonyms = "broad")` and `onAnimDbResolveTags`. Reloaded at `kDataLoaded`, on every game load, and on AnimDB sync/rebuild. See [docs/reference/tag-synonyms.md](docs/reference/tag-synonyms.md)
- Scene starts no longer call `SexLab.GetAnimationsByTags` (literal tags only). All tag-based selection goes through AnimDB (`SelectAnimationsFromAnimDb`, formerly `SelectAnimationsAnimDbNoneFallback`) with a new `_shuffle` filter key, so starts pick a random 32 matches instead of the alphabetically first 32
- Live scenes now apply the animation's speaking modifiers (as shown in the Description Editor, per stage) at every `StageStart`, so a position with orgasm not expected / empty speaking no longer keeps the creator's `_pleasure_`. Live speaking edits stay until Save or an animation switch
- Scenes started without "override animation settings" now begin each actor in the clothed state most candidate animations share (new `AnimDb_ClothedMajority` native; tie → undressed), so an all-dressed animation set (hug, kiss) no longer strips then re-dresses at the first stage
- Stop auto-rebuilding AnimDB on load. If counts differ from SexLab after SexLab is ready, notify `SkyrimNet SexLab # animations doesn't match` and show a SkyMessage (empty → Build/Close; mismatch → Rebuild/Close)

### Orgasm / narration
- Slower default enjoyment: `sexlab.enjoyment.passive_mult` 1.0 → 0.4, `aggressor_mult` 1.15 → 0.45, `victim_mult` 0.8 → 0.3, `jitter_max` 1.2 → 1.1. Logs showed scenes running 2–3.5× their stage timers (narration / LLM pacing), so actors orgasmed every ~50 s. Saved configs keep their old values; reset the **Enjoyment** settings to pick up the new defaults
- Pausing the stage advance (pause key) no longer stops passive enjoyment gain; it continues as normal. The pause still holds the stage timer and the final-stage safety-net clocks
- New **Scene ending** settings (`sexlab.ending.*`). The lead (aggressor with a victim, else the initiator) gets a target orgasm count at scene start (male 1-1, female 1-2, ranges configurable); reaching it jumps the scene to the final stage (`Scene.Ending_Check` → `GoToStage`)
- The final stage is then held until the orgasm dialogue has played (SkyrimNet speech queue empty + audio ended), at most `sexlab.ending.dialogue_hold_max` (45 s)
- Orgasm gate replaces the final-stage safety net for timed scenes (`sexlab.ending.gate`): each actor who hasn't orgasmed rolls once, chance = enjoyment %, `lead` seconds before the second-to-last stage ends (or on reaching the final stage first). `lead` = `NarrationTiming::EstimateSeconds` (median of the last 20 clean DN->speech samples; `sexlab.ending.gate_lead_default` 5 s until 3 exist). A pass sends the combined orgasm DN at once (`Effect_GatePassed` -> `Scene.Engine_GatePassed`, DirectNarration even in NPC-only scenes), holds the stage, and rushes the bar to 98 by the expected voice. The first non-player `SkyrimNet_SpeechStarted` after the DN (`GateNarrationSent` mark, `NarrationTiming::SpeechStarts`) pushes the final stage (`Effect_AdvanceToFinal`); the rush finishes within 1 s there and fires at 97 as a `gate` group (ForceOrgasm only, no second DN). No voice by `sexlab.ending.gate_wait_max` (20 s): advances anyway. All fail: no orgasm. Logs showed the old net (needs 90) skipping everyone at 38-86
- Each stage advance adds `sexlab.enjoyment.stage_spike` (5) enjoyment
- New `sexlab.enjoyment.group_join_final` (80): the group-join threshold in the final stage and for the gate (anyone that close, repeat orgasms too, rushes with a gate passer into the same DN). New native `FinalStageRemaining(sid)`
- Final-stage narration: orgasms go through the orgasm window and fold into the `… finish` DN when the stage ends inside the window cap (`Scene.OrgasmWindow_HoldForFinish`); no `continue activity` DN at final-stage StageStart (a scene change is an event); `NarrateOrgasmStash` re-entrancy guard (concurrent groups crossed their sentences)
- Group join is now a roll: when anyone orgasms, every other actor rolls once (chance = enjoyment %). `sexlab.enjoyment.group_join` removed
- Early final roll: in the second-to-last stage, when the lead's orgasm (after the group roll) reaches their target, everyone still out rolls again with the passive enjoyment left until the scene ends (rest of that stage + the final stage), so they finish in the same DN. A fail means no more orgasms this scene (forced still works). New native `SetEndingTarget(sid, lead, target)`
- The lead's target jumps to the final stage only from the second-to-last stage; earlier, the scene runs on
- An aggressive NPC lead reaching their target, at any stage, holds the stage until the orgasm dialogue has played, then ends the animation
- `sexlab.enjoyment.group_join_final` default 80 → 90 (now only the gate-pass join)
- Orgasm narration: the not-orgasming and denied sentences scale with live enjoyment. 0–30 `Nina is not orgasming right now.`, 31–60 `Though aroused, …`, 61–89 `Although close, …`, 90+ `Although on the edge, …`. Denied now reads `<lead-in>Nina was denied an orgasm by Bob.` Actors are grouped per band (`Scene.EnjoymentBand` / `BandLeadIn`)
- `Scene.Setup`: receiver falls back to the first other position when it equals sender (WebUI initiator pulldown gave "Bob and Bob")
- A scene stopped by someone (Stop dialog, TargetMenu stop, LLM `SEXLAB_STOP`) now narrates who stopped it before the finish text: "Bob gently stops showing affection. Bob and Camilla Valerius finish showing affection." (`forcefully` / `gently` shown, `normally` omitted). A custom / explain stop adds the reason: "Bob stops the scene, because <reason>. Bob and Camilla Valerius finish." Natural scene ends are unchanged
- Fixed custom (explain) stop text being ignored and silent stops still narrating: `Scene.AnimationEnd`'s `style` parameter was shadowed by the scene's `style` property, so it always saw the scene style (e.g. `normally`)
- Scenes with a victim but no intent now narrate "Camilla Valerius and Bob start / finish." instead of "Bob finish Camilla Valerius."
- Fixed a scene started from the WebUI sometimes getting a second, intent-less scene on the same SexLab thread (a lookup during `StartThread` adopted the thread before the creator bound it), so a stop could narrate "Bob and Camilla Valerius finish." with no intent. `GetSceneByThread` no longer adopts a thread while its actors are creator-locked
- DirectNarrations made while the game is paused (WebUI overlay or a pausing menu) are queued in the DLL and sent as one joined DirectNarration once the game unpauses. Fixes NPC responses failing ("failed to generate a response") after WebUI actions such as the Description Editor style pulldown, because SkyrimNet cannot run Papyrus decorators while paused
- DirectNarration → first speech latency is logged (`NarrationTiming.cpp`). The DLL stamps each DirectNarration it hands to SkyrimNet and stops the clock on SkyrimNet's `SkyrimNet_SpeechStarted` mod event. Each sample is one `NarrationTiming: DN->speech` line in `SkyrimNet_SexLab.log` with the speaker, the message and running clean-sample mean / median / p90 / min / max. Samples sent while speech was already playing (`busy`) or with more narrations sent before the speech (`overlapped`) are counted but kept out of the stats; no speech within 60 s counts as `missed`
- SexLab moans now follow speaking modifiers: an actor moans only while its modifiers include `_pleasure_` or `_pain_`; no modifiers, `_gagged_`, or `_kissing_` force the actor silent (`thread.SetVoice(..., ForceSilent)`). Re-applied at scene setup, every `StageStart`, live speaking edits, and after a load. Dashboard toggle **SexLab moans follow speaking modifiers** (`sexlab.voice.follow_speaking`, default on). See [docs/reference/protocol-tokens.md](docs/reference/protocol-tokens.md#sexlab-voice)
- `Scene.OrgasmCustom` drops a DOM melt when the actor's `no_orgasm` is 1 (`orgasm_expected` 0): no stash, no `total_orgasm` bump, no `" is orgasming."`. DOM rolls its own orgasm and ignores SexLab `DisableOrgasm`
- New character-bio submodule `0416_sexlab_cum.prompt` (`sexlab_cum` decorator, recorded by `Scene.AddCum`): warm cum on mouth / pussy / ass for the first game hour, then drying until `sexlab.cum.duration_hours` (default 4); cleared by swimming. No plugin gate (renders with UDNG); a clothed actor seen from outside shows only the mouth

### Papyrus
- New C++ JSON store (`SKSE_Source/src/JsonStore.cpp`, Papyrus `SNSL_JMap` / `SNSL_JArray` / `SNSL_JValue` / `SNSL_JFormMap`, same signatures as JContainers) for the scene-menu build path and per-position / animation-default state in `Scene`, `Scene_Manager` and `Scene_Creator` (including `user_anim_defaults`). No garbage collector and one-call serialization, so the Description Editor no longer gets `NULL` text or dropped keys from JContainers collecting objects mid-walk. JContainers is still required by the rest of the scripts
- `SetActor` keeps `total_orgasm` / `orgasm_narrated` when the actor is already bound to the scene (animation change, O toggle and WebUI edits no longer reset them). `TM_SetClothed` uses SexLab Strip / UnStrip for scene actors; `Outfit_Dress` / `Outfit_Undress` only outside a scene. Live victim toggles refresh factions, victim / assailant flags and names (`RefreshVictimRoles`)
- `0050_sexlab_activity.prompt`: Inja literal `True` → `true` (creature scenes). Narration max distance reads `sexlab.narration.max_distance`. Stop → explain: typed narration reaches `AnimationEnd`

### SKSE / WebUI
- TargetMenu **bondage** is in the Scene catalog too (`TargetMenu/Scene/options/0600_sexlab_bondage.json`, copy of the Actor one; FOMOD installs both). `WebUI_MaybeRestoreScenePanel` now opens the Scene view whenever the focus is in SexLab (Description Editor), not only with `show_scene_panel`. Removed the Scene-root **Editor** row (`0050_editor.json`) and the JS `scene_editor` type
- LLM-started scene gating dialogue (`YesNo_Open`) is now a centered modal. WebUI open: shown on top (`showYesNoDialog`), answers leave the view as it was (`YesNo_OverlayWasOpen`). WebUI closed: dialogue only (one Invoke `openYesNoSolo(cfg)` before `WebUI_Visibility_Show(false)`; separate hide/show Invokes arrived out of order and sometimes hid the dialogue; hides the ControlPanel / main panels inline and makes `showControlPanel` a no-op until `clearYesNoSolo`; the dialogue lives in its own `#yesno-overlay` layer because a fixed panel inside `#overlay-panels` rendered invisible); Yes keeps it as an "Opening Scene Creator…" placeholder until `SceneCreator_Open`; Yes (Random) / No (Silent) / No close the WebUI. New **No, explain** (button 4): textarea + Accept / Cancel; Accept → `Manager.WebUI_OnYesNoExplain` → `Creator.RejectWithReason` DirectNarration "<player> rejects <requester>'s request for <intent>, because <reason>.", no scene. Buttons top-aligned
- New `sexlab.minigame.mouse` (**Allow right mouse to arouse and left mouse to calm**, off): with the mini-game on, RMB arouses and LMB calms the HUD focus actor alongside the numpad keys. Fixed HUD keys (DX 257 / 256), swallowed while the HUD is up; listed in `hotkey-map.json` as `arouse_mouse` / `calm_mouse`
- Scene style now sets animation playback speed: gently 0.75×, normally 1.0×, forcefully 1.4× (dashboard **Animation speed**: `sexlab.speed.enabled`, `sexlab.speed.gently|normally|forcefully`). Speed only: stage length, orgasm timing and voices are unchanged. Native `UpdateAnimation` hook in `SkyrimNet_SexLab.dll` (`AnimSpeed.cpp`); Papyrus `SkyrimNet_SexLab_Utilities.SetAnimSpeed` / `ClearAnimSpeed` / `GetAnimSpeed`
- The WebUI style control also changes speed live. The style hotkey (`sexlab.style.hotkey*`, `]`) was removed; the HUD slower / faster keys cover it
- Scene keys default to the numpad, laid out like the HUD grid: calm Num 8, arouse Num 9, deny Num 1, slower Num -; previous Num 4, pause Num 5, next Num 6, end Num 2, faster Num +. Num 3 stays SexLab's free camera (shown in the HUD, not bound); Num 7 is left to SkyrimNet. Manifest `defaultValue`s and `Hud.cpp` `kBindings` changed; `\` (menu) unchanged. Saved dashboard keys are not migrated
- HUD controls are a fixed 4 x 3 grid laid out like the numpad (`hud.html`): `(Num 7) calm arouse <slower>` / `prev pause next <faster>` / `deny end free📷`, each cell one equal-width box with the key above its label. Every cell carries all labels its column can show as hidden sizers, so column widths never change; the 📷 is drawn at 0.75em. Labels name what a press does: pause / play; slower / faster show the speed level they step to (`Hud.cpp` sends `slower` / `faster`, `""` → dimmed `—` at either end) in place of the old `Paused` tag and speed readout. `keys.free` is SexLab's free camera (Num 3) and `keys.skyrimnet` is Num 7 (dimmed, no label), display only. `freeCam` (`PlayerCamera::IsInFreeCameraMode`) switches the Num 3 label to *lock*
- Speed levels cut to three: gentle 0.75, normal 1.0, forceful 1.25 (`OrgasmEngine::kSpeedLevels`). Papyrus `GetSpeedLevel` is now 0 gentle, 1 normal, 2 forceful
- New `Data/SKSE/Plugins/SkyrimNet_SexLab/hotkey-map.json`, written by `Config::WriteHotkeyMap` on game start, load and dashboard save, lists every live binding (control, dashboard path, VK, DX, key name, enabled)
- New dashboard toggle **Devious devices are added to tags** (`sexlab.tags.filter_by_devious_devices`, default on): when cast members wear DD heavy bondage, every TargetMenu scene start adds `armbinder` / `yoke` / `cuffs` / `bound` through one pipeline. C++ `BondageCatalog::WornAnimationTags` does a worn keyword scan with no DD dependency. The paths that use it:
  - Method leaf / Start and DOM punish rape: `onAnimDbResolveTags {_form_ids}` → `AnimationDB::AppendMatchingTags`, which keeps the method first.
  - Random: `requestDeviousTags` → `_must_tags`.
  - Scene Creator / Description Editor filter: include tags the player can remove, and removed tags stay removed for the session.
  - YAML action Start: `ExecuteAction`.

  Tags with no matching animation are dropped before any other filter loosening
- One **Scene** view replaces the separate Scene Menu and Description Editor views: it shows the Description Editor when the ControlPanel target is in a SexLab scene, otherwise the Scene Creator, and switches when the target changes or the target's scene starts or ends. The Description Editor's **scene:** pulldown (None / Any / ended scene) is gone; it always edits the target's scene. The view stays open across hotkey presses until you press **Close** (`show_scene_panel`, was `show_scene_creator`)
- Every main panel (Scene, Log, Settings, mode panels) has a **Close** button in the same top-right spot; it returns the view to None and keeps the WebUI open. Scene Creator's own Close button is gone
- The ControlPanel main-panel pulldown now shows **None** whenever no main panel is shown (e.g. after starting a scene from Scene Creator or closing the animation menu)
- Description Editor Save / Cancel / Close buttons are now vertically aligned
- Scene HUD is now two parts: the stage row and actor enjoyment rows (**Show enjoyment bars**) and the controls row (everything else). Fixed the HUD disappearing with **Show enjoyment bars** off
- **Escape** now closes the WebUI and applies your changes, like the hotkey. It no longer closes just the main panel
- Description Editor **Cancel** closes the WebUI and puts each live scene back the way it was when you opened the WebUI: animation list, playing animation, stage, style, each actor's orgasm / speaking / dressed settings, re-dressing anyone undressed since. Stage text already saved stays saved
- Description Editor bottom tabs: **stage descriptions** (the stage table, default) and **animation filter**, whose top row puts the Scene Creator tag / suppress / gender / description filters and a **name** filter (part of the animation name, matched in the DLL) on the left and **SexLab current animations** (the scene's loaded list, scrolling to the filters' height, at least five rows) on the right, with the filtered animations full width below. Clicking a loaded or filtered animation makes it the editor's current animation at once (previewing its stages and actor defaults) and switches the scene to it when the game unpauses (**play**, hotkey, Escape or Save). A filtered animation is added to SexLab's loaded list first
- Fixed adding an animation from the Description Editor replacing the first animation in SexLab's loaded list, so after a reopen the list seemed to be missing the new animation. SexLab's `AddAnimation` overwrote index 0; the list is now rebuilt with the new animation appended. This also works when the scene uses a forced animation list
- Fixed the Description Editor **animation filter** list showing only the playing animation: the scene's pushes put that animation's tags into the include-tag filter, so the animDB query required all of them
- Animation changes mid-scene reload the new animation's orgasm and speaking modifiers, and only ever undress: an actor undressed by one animation stays undressed when the next animation defaults to clothed
- TargetMenu scene-start panel: every field is now a **pulldown_cascade** — shows the current value and opens cascade columns (hover drill, like the TargetMenu) to change it. The **method** row is a direction → method tree that reads `random`: picking a method starts the scene and closes the WebUI; `random` (or Start) has AnimDB pick 3 related animations (one random plus the two sharing the most tags) for the cast and scene setting
- TargetMenu scene-start panel (sex, affection, punish, masturbation, rapes) reorganized: `[Start] style` / **with** / **and** / **victim** / **method** / **intent** / **scene setting**. Subject / Object / relation rows and the Custom button are gone. Target is always in the scene; if **with** is the player the player is the subject, otherwise Target is. **victim** lists only the scene's actors (default Target for rapes / punish, none otherwise); any victim starts a nonconsensual scene. The method cascade's direction column adds **random** (default), which lists every method and picks a direction the method allows. The **raped by** option is removed (use rapes and set the victim)
- SKSE build: SkyrimNet `PublicAPI.h` include path is now `mods/SkyrimNet devkit/CppAPI`
- Description Editor: the Actor table has a new first column with an **orgasm** button per actor (live scenes only). It runs SexLab `ForceOrgasm` on that actor and narrates it once: through the normal SexLab orgasm event when that event would narrate (SeparateOrgasms on, orgasm expected, not a DOM slave), otherwise through `OrgasmCustom`. A press narrates even when orgasm is set to not expected
- Description Editor: new **Stop** button right of Save (shown for a live scene) opens a **Stop scene** dialog: forcefully / normally / gently / silently stop the picked scene and close the WebUI; **custom** opens **Explain why** (text + Submit / Cancel) to stop with your own narration; Cancel just closes the dialog
- TargetMenu → Scene → stop: **stop** / **silent** did nothing when the Scene Creator draft wasn't bound to the live scene (the stop was committed for scene -1 and dropped); they now stop the target's live scene. **explain** now opens the **Explain why** dialog (`window.prompt` doesn't work in PrismaUI, so nothing opened)
- Description Editor: new **style** pulldown left of Save (live scenes only). Changing it sets the scene's style (and animation speed) and sends one "changes from 'x' to 'y'" DirectNarration
- Scene Creator layout: title is now "Scene Creator" with the style pulldown beside Start / Cancel; the range pulldown moved under the actor table; the activity field and the scene-setting preset pulldown / Save dialogs are removed. New **Save** next to "override animation settings" writes the actor table's dressed / O / modifiers to the selected animation (`onAnimRegistrySave`, stage descriptions untouched); disabled unless override is on and exactly one animation with a matching position count is selected
- Scene Creator: the animation list starts with one animation selected; click selects just that row (click again to deselect), Ctrl+click adds rows. Each added animation reorders actors to match its position genders when possible and sets the dressed / O / modifiers columns from its defaults
- Menu hotkey mid-scene with the crosshair on a non-participant (e.g. a DOM mistress) now focuses the player, so the Description Editor opens instead of staying on TargetMenu
- Menu hotkey always toggles ControlPanel: hide immediately when the overlay is visible (any focus actor); open TargetMenu only when hidden
- Ship `PrismaUI/views/SkyrimNet_SexLab/index.html` in the FOMOD zip (`make release` copies `PrismaUI/` into `core`)
- Do not Show/Focus the overlay until DomReady; Escape Unfocus/Hide if the view never loaded (missing HTML no longer pauses the game with a blank overlay)
- Description Editor: with an active scene picked, ◀ previous / next ▶ move the live scene stage and `copy previous` copies the prior stage text; names are buttons that insert `{{sl.actors.N}}` into the active stage; tags on their own right-aligned row; Save now closes the WebUI
- Description Editor: stage nav and tags sit in a bottom-aligned panel beside the actor table (tags above the nav buttons); the names row is gone and actor-table names are buttons that insert `{{sl.actors.N}}`; hint line below both panels; new play/pause button between previous and next toggles the game pause (`onGamePauseSet` → PrismaUI `Unfocus` + `Focus(view, pauseGame)`; resets to paused on Show/Hide), hint moved under the actor table; every action button autosaves dirty descriptions to disk without closing; new **continue scene** button sends DirectNarration "The scene changes to …" with the active stage's description (`onSceneNarrate`)
- Description Editor: the SexLab thread is the source of truth for the stage. ◀/▶ send a relative `_stage_step` (resolved on `thread.stage`); right after `GoToStage` (which sets `thread.stage` synchronously) Papyrus pushes `thread.stage` to the editor, and `StageStart` (also when the game advances on its own) first pushes `thread.stage` as a light `_stage_only` update that moves the active row/nav without reloading stage text; commits dropped while the thread is Advancing, or that change nothing, resync the editor; `BuildWebUISceneMenuState` traces `stage:N/M`
- Description Editor: fixed ◀/▶ while the game is paused stranding the SexLab thread in `Advancing` (later clicks then showed a "dropped (thread not active)" notification). A step now auto-unpauses and re-pauses at `StageStart`; the nav stays greyed until the thread reaches `StageStart` (`_stage_started`); dropped commits are logged only, no on-screen notification
- Description Editor: opening on an active scene no longer rebuilds the scene state up to three times. Stage rows come from one `AnimDb_GetStagesJson` native call instead of 2+ natives per stage (with an O(stages²) backward walk), `AnimationDB::GetStageDescription` / `GetTransition` no longer copy the whole `AnimRow`, and the hotkey open no longer dispatches `WebUI_ConfigureFocusScene` (the overlay-Show seed already carries the scene)
- Description Editor: new per-actor **Actor table** (`#`, name, `O`, speaking modifiers) edits the animation's `orgasm_expected` / `speaking_modifiers`; Save writes them only when edited (`WebUI_OnAnimRegistrySave` now persists `speaking_modifiers`), scene picks load the row via new `onAnimDbQuery` `_type:"anim"`; the **names:** row now sits directly above the stage table
- Description Editor Actor table: **clothed / unclothed** column (anidata `clothed`, saved with orgasm-expected and speaking modifiers), orgasm column shows **O** (expected) or **-**, and actors can be swapped between positions
- New **synonyms** pulldown in the Scene Creator and Description Editor animation filters (shared state, resets to `broad` on close). Scene Creator starts pass the mode to Papyrus (`_synonyms` → `Scene_Creator.synonyms_mode`)
- Scene Creator stays open until closed, starts with one animation selected, adds the selected animation's tags to its filter, and **override animation settings** (`overwrite_toggle`) is off by default
- Third-party ControlPanel modes: JSON dropped into `SKSE/Plugins/SkyrimNet_SexLab/webui/ControlPanel/` is loaded as a ControlPanel mode (`ActionCatalog::LoadControlModes`; mode pulldown, `data_table` / `actor_detail` panels). Papyrus `SkyrimNet_SexLab_WebUI.PushMainPanelData` / `GetFocusActor` / `GetFocusKind`
- DLL hardening: TargetMenu focus actor kept as an `ActorHandle` and cleared on load / new game; non-UTF-8 game strings no longer throw on JSON dump (`SafeDump`); every PrismaUI listener runs guarded and one bad TargetMenu option file is skipped instead of breaking the menu; JSON store writes go through a `.tmp` + move
- WebUI lost-edit fixes: Scene Menu Stop / Update and TargetMenu Stage / Position Done commit at once, so Escape no longer drops them; the Description Editor saves before an animation switch, a focus change and Escape; Scene Creator nearby adds fill only their own row and count toward the 5-actor limit

### Animations
- AniDescriber defaults to tags; HKX inference is disabled (missing stage descriptions fall back to tag text). See [docs/developers/anidescriber.md](docs/developers/anidescriber.md)
- Token stage JSON under `SKSE/Plugins/SkyrimNet_SexLab/animations/` refreshed: several files renamed to their SexLab animation ids (e.g. `Billyy Amazon.json` → `B_B_Amazon.json`), unused Billyy chair / facefuck entries removed

### Install / MCM
- Plugin `manifest.json` / settings `plugin.version` **0.35.0**
- UDNG handler package now carries `webui/TargetMenu/Actor|Scene/options/0600_sexlab_bondage.json` and `bondage/group-devices.json` so the FOMOD entries resolve
- TargetMenu **leash** option and its prompts moved to the SkyrimNet_Leashed plugin (`0700_leash.json` / `0700_sexlab_leash.json` removed)

### Docs
- Hotkeys and numpad layout: [docs/players/hotkeys.md](docs/players/hotkeys.md)
- Tag synonyms: [docs/reference/tag-synonyms.md](docs/reference/tag-synonyms.md); scene setting keys: [docs/reference/scene-settings.md](docs/reference/scene-settings.md)
- Orgasm engine, scene ending and gate: [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md); narration bands: [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md)
- WebUI Scene view, Description Editor and ControlPanel drop-ins: [docs/developers/webui.md](docs/developers/webui.md)

## [0.34.1](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.34.1) — since [0.34.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.34.0)

### Orgasm / narration
- Combined + Dom last-stage: stash into `orgasm_messages` and `ArmOrgasmWindow` (`sexlab.orgasm.delay`, default 5s, cap **2×** from `orgasm_window_started_at`) so player and slave climaxes share one DirectNarration. StageStart does not consume the stash while the window is open. Contract: [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md)
- Position JMap `orgasm_narrated`: Combined fallback only if `GetTotalOrgasms > orgasm_narrated`; already-spoken totals get `" is not orgasming right now."`
- `DOMSlave_Orgasmed` skips player-orgasm teases (`squirms under your grasp` / `your orgasm submerges you`)
- Melt with no scene: Handler delays 1s then retries `OrgasmCustom`; DirectNarrates only if still unreachable. `FlushOrgasmWindow` calls `AlignActors()` first; `AnimationStart` flushes a pending stash before clear
- `0050_sexlab_activity.prompt` / `0550_sexlab_narration.prompt`: skip a thread unless an actor is in `SexLabAnimatingFaction`, `OStimActorCountFaction`, or `DOMActionMasturbating`

### Papyrus
- `EnsureSexLabActorsValid` before Yes/Edit Tags and before `NewThread`: `IsForbidden` → `AllowActor`, then `ValidateActor`; abort with name+code if still `< 0`. `AddActor` failure logs `ValidateActor` again (sticky `ForbiddenFaction` -11 after tag UI)
- `CreateCreator` `TryClaim()` marks the pool slot `SETUP` before latent `Setup` / `Game.GetPlayer()` so two overlapping `Action_Start` events cannot share sid:0; `StartScene` aborts before `NewThread` when `num_actors < 1`. `LockActorLock` sets StorageUtil immediately (`"already locked"` vs `"locked"`)
- DOM solo `masturbate` is a synthetic thread via `handler_dom.GetThreads()` in `GetThreadsJson`; `OnBehaviourChange` (`DOMOnBehaviourChange`) dumps `threads.json` on masturbate start/stop
- `OrgasmCustom` / `GetSceneByActor`: `GetThreadByActor(any_state)` + `thread_scene` fallback when animating/prepare miss
- `GetIntentMessage`: empty `intent` no longer emits `"Nina and Bob finish ."`
- `ObjectToLowerCaseKeyJson` walks JMap/JArray/JFormMap/JIntMap (`JValueToJsonString`); do not call `JValue.toJsonString` (JC 4.2.13.1+)
- `MCM.ApplyPluginConfig` `SetValue`s `skyrimnet_sexlab_ostim_player` from `sexlab.ostim.player` so eligibility can read the global
- `Menu.ProcessHotkey` calls `GetThreadByActor(target, true)`; `Stages.EditDescriptions` / `SetOrgasmExpected` call `GetSceneByThread(thread, false, true)` after those callees gained extra args

### Actions / scenes
- `SEXLAB_STOP.yaml`: `comparisonOperator` values quoted (`">"` / `"<"`)
- Category parents `ShowComfort`, `ExpressPhysicallyNonsexually`, `Sexlab_Punish`, `SexLab_Sexual_Activities_One`/`Two`/`Three`: eligibility uses native `get_global_value` / `skyrimnet_sexlab_ostim_player` (Papyrus `sexlab_ostim_player` cache-misses and hid the tree)

### Install / MCM
- Plugin `manifest.json` / settings `plugin.version` **0.34.1**. Dashboard **Orgasm delay** (`sexlab.orgasm.delay`) waits after the last orgasm (player or Dom slave) before one combined Direct Narration

### Docs
- Orgasm window / `orgasm_narrated` / tease skip / delayed melt: [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md)
- Live-thread faction skip: [docs/authors/prompts.md](docs/authors/prompts.md)
- Eligibility / caller arity: [docs/authors/actions.md](docs/authors/actions.md), [docs/reference/papyrus-rules.md](docs/reference/papyrus-rules.md)
- KNOWLEDGEBASE: Combined window, DOM masturbation synthetic thread, MO2 installed-release vs workspace, overlapping `Action_Start` empty `StartThread`, `AddActor` ForbiddenFaction -11 after Edit Tags, Papyrus eligibility cache-miss, `GetThreadByActor` arity

## [0.34.0](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.34.0) — since [0.31.5](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.31.5)

### Actions / scenes
- Ship LLM actions and prompts as SkyrimNet Beta 25 external plugin `goodprovider.sexlab` (`SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/`). Plugin `manifest.json`: `id` goodprovider.sexlab, `type` bundle, `version` 0.34.0, `min_skyrimnet_version` 0.25.0; `mods` requires `SkyrimNet_SexLab.esp`. Action YAML filenames now equal in-file `name` (e.g. `SexLab_Start_Giving.yaml`); `name` values unchanged
- `change_outfit.yaml` / `SEXLAB_STOP.yaml`: `render_template` paths `helpers/sexlab/none_change_outfit` and `helpers/sexlab/none_stop` (helpers moved off `helpers/sexlab_*`)
- Removed unused helpers `action_rape_target_start`, `action_raped_by_target_start`, `default_sex_life`

### Orgasm / narration
- Afterglow / cum clauses via `RenderSlPrompt` (`helpers/sexlab/afterglow.prompt`, `cum.prompt`); empty, `Error*`, inja exception, or leftover `{{` falls back to the previous Papyrus sentence. Bind `{{sl.*}}` only (`{{sl.name}}` is a string)
- Combined flush (`OrgasmMessagesToNarration`) and `OrgasmIndividual` name every non-orgasming actor with `" is not orgasming right now."` — must not match the `" is orgasming."` gate. Contract: [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md)
- `afterglow.prompt`: totals under 1 and `expected == 1` → “failed to orgasm”; else “finished having orgasmed N times”

### Papyrus
- `SelectAnimations` / `SelectAnimationsDialog`: `num_tags == 0 && num_tags_suppress == 0` skips `GetAnimationsByTags` and returns `manager.empty` (SexLab picks internally)
- `PickOneAnimation`: on P+, a tagged match list longer than one is capped to one random animation
- `Scene.StageStart`: P+ `DURATION_CAP_SECONDS` 120s real-time → `thread.EndAnimation()` (enjoyment-wait cannot loop a single SLSB graph). Do not use `UpdateTimer` as an end mechanism on P+
- `MCM`: options moved to SkyrimNet plugin settings; MCM is a pointer page. `ApplyPluginConfig` reads `Plugin_SkyrimNet_SexLab`. Listens for `SkyrimNet_OnPluginConfigSaved` so a dashboard save re-registers the Start Sex hotkey without MCM open or reload. `ApplyHotkey` logs enabled/vk/dx; leftover saved `43` (old DX backslash) maps to VK `220`. `leashed_found` from `GetFormFromFile(0x800, "SkyrimNet_Leashed.esp")`; `EventSend_LeashedOpen` hides WebUI then `SkyrimNet_Leashed_OpenPanel`
- `Decorators.Ostim_Player`: reads `sexlab.ostim.player` (YAML/WebUI eligibility `decoratorName: sexlab_ostim_player`)
- `Menu.Target_Menu_Selection`: cancel/negative button returns immediately; `bondage` / `leash` run only when their index is not `-1`. SexLab/Ostim toggle uses `GetConfigInt` / `PatchConfig` `sexlab.ostim.player` (no `sexlab_ostim_player` global)

### SKSE / WebUI
- `target_options.json`: `type: handoff` option `leash` (`requiresPlugin: SkyrimNet_Leashed.esp`, `modEvent: SkyrimNet_Leashed_OpenPanel`)
- `WebUI.cpp` / `Papyrus_WebUI.cpp`: handoff hides this overlay and `DispatchMethodCall` `EventSend_LeashedOpen`; DLL rebuilt

### Animations
- P+ playing set: empty tags skip lookup; tagged hits capped to one via `PickOneAnimation` (avoids `FindSimilarSceneStage` hopping). Details: [docs/developers/papyrus.md](docs/developers/papyrus.md)

### Install / MCM
- Requires SkyrimNet **0.25.0+**. Plugin should appear under Installed Plugins with an **External** badge. Settings schema stays at [`config/plugins/SkyrimNet_SexLab/manifest.yaml`](SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_SexLab/manifest.yaml) (`schema.fields` + `defaultValue`, `plugin.version` 0.34.0, 12 `sexlab.*` keys). Dashboard hid SexLab when the old list/`default` shape loaded as 0 fields. Start Sex hotkey is `type: hotkey` default **backslash** (`\`, VK 220). Change options in the SkyrimNet dashboard, not the MCM.
- SkyMessage target menu **leash** button when `SkyrimNet_Leashed.esp` is loaded (does not require Leashed’s own hotkey)

### Docs
- KNOWLEDGEBASE: P+ scene hop vs end (`AdvanceFromTimer` / `GetPlayingScenes`); Beta 25 `goodprovider.sexlab` layout; settings schema at `config/plugins/SkyrimNet_SexLab/` only
- `helpers/sexlab/` prompt paths; orgasm denied clause; leash on [docs/players/hotkeys.md](docs/players/hotkeys.md)
- Author/player/dev paths point at `external/goodprovider.sexlab/`

## [0.31.5](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.31.5) — since [0.31.4](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.31.4)

### Papyrus / scenes
- `PickNonVictimInitiator()` in `Scene.Setup`: if `num_victims > 0`, initiator is never a victim (keep current if non-victim; else positions 1…n then 0). First-stage `"X initiates: …"` only
- `GetSceneInactive`: `SetThread` before publishing `thread_scene[tid]`
- `GetSceneByThread`: `thread_scene[tid]` is authoritative during Setup (no `IsActive()` requirement); rebind when `GetThread()` is None or tid matches; Release only on tid mismatch
- `EnsureSceneForThread` from `AnimationStart` / `StageStart` (DOM / external SexLab threads)
- `thread == None` guards in `AnimationStart`, `GetDescription`, `GetThreadObj`

### Prompts
- `0050_sexlab_activity.prompt` (v0.31.5+): `_pain_` / `_pleasure_` vocalizations are “one to two” (dropped every-N-words); distracted cap 9 words (was 8); narration-enabled cap 20 words (was 12) and “Narration should move the action forward”; dropped consecutive-vocalization ban

### SKSE / WebUI
- `Papyrus_WebUI.cpp`: SkyrimNet PublicAPI via `extern` function pointers instead of `#include "PublicAPI.h"`; DLL rebuilt

## [0.31.4](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.31.4) — since [0.31.3](https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.31.3)

### Actions / scenes
- Ship `scenes/no_penis.json` (`tags_suppress`: vaginal, anal) for giving actions that already pass `setting_name: no_penis`

### SKSE / SkyrimNet
- Add plugin manifest `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_SexLab/manifest.yaml` with `sexlab.orgasm.delay` (orgasm delay seconds)

### Docs
- Migrate author/developer docs to `docs/` (players, authors, developers, reference); add `llms.txt` agent router; rewrite `release-guide.xml` / `documentation-guide.xml`; shorten `README.md`
- Root `guides/` removed in favor of `docs/`
