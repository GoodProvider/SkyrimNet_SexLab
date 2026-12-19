https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.11

Requires SkyrimNet 0.25.0 or later (built against SkyrimNet beta26 rc4).

## Unreleased

### Narration
- `VictimVerb` takes its verb words with a leading space (`" rapes"`, `" rape"`, …) and joins them without one: a bare `"rape"` literal came back from the case-insensitive string pool as `Rape`. `StageStart` computes `VictimSentence(INTENT_STAGE_START)` first and sets `desc_no_assault` around `GetDescription()`, so `GetDescriptionFromTags` leaves out "X is sexually assaulting Y." while the victim sentence leads.
- `ApplyWebUICommit`: `Engine_BeginScene()` right after `ChangeActors` + `WaitForActorChangeRefresh()`, so the engine (and the HUD rows) drop a removed actor at once instead of at the next `StageStart`.
- `OrgasmEngine.Effect_Narrate` (HUD faster / slower, `sexlab_speed`) sends `DirectNarration_Optional` (event fallback) instead of a 30 s `RegisterShortLivedEvent`, so the change is spoken. A missing target becomes the source.

### Options list
- `Hud.cpp` idle wait (2026-12-16): `g_listIdleAt`, restarted by `RestartListIdle()` when a list opens, on `MoveList`, on a select, on `LastStageSetMid(false)`, and by `Tick` while the WebUI is open or the game is paused. Length `sexlab.hud.list_wait_seconds` (`ApplyConfig`, 3-60, default 10). On expiry `Tick` dispatches `Options_Close` (mid-scene list) or the new `Scene_Manager.LastStage_OnIdle(sid, choice)` every second. Replaces `g_listAutoPending` / `g_listMovedMid`.
- `Scene.LastStage_OnIdle`: returns while the NPC decides, `ending_mid`, `list_switching`, `LastStage_Frozen()`, or dialogue is in flight (speech queue, `NarrationIdle`, orgasm window); else `LastStage_Commit(true)`. `LastStage_OnMove` clears `list_deadline_editor`.
- `Scene.LastStage_Hold` leaves the timer alone while `ending_hold_pending` or the thread is `Advancing` (SexLab resets `StageTimer` after it sets `Stage`). `Ending_ClaimFinal()` at the top of `StageStart` takes the final stage's ending / list hold before `Engine_BeginScene`.
- `LastStage_ThreadOver()` (thread `Ending` / `Frozen` / `Unlocked`) stops `LastStage_Begin` / `LastStage_Commit`. `AnimationEnd` calls `WebUI_CloseOverlay()` instead of rerouting when the editor was open for a list line.
- `Scene.LastStage_Hold` records `list_hold_stage` / `list_hold_anim`; `Ending_StageStart` re-applies `UpdateTimer(PAUSE_HOLD_SECONDS)` when the stage or animation turned under `list_held_timer` (1.6x; P+ keeps `Timer_SyncHold`). `LastStage_ClaimHold(why)` (end of `Ending_StageStart`, `Victim_Release`, `Victim_Drop`): on the final stage, a list hold that `LastStage_Hold` skipped because another hold owned the timer takes it once none does.

### WebUI
- `SC.listDesc` (2026-12-15; `''` / `default` / `picked`): `deApplyListPreset` sets `SC.hasDescription` to `described` once per open and leaves `scHasDescriptionUser` alone; `scHasDescriptionSoftFallback` runs while it is `default`. The pulldown and the empty-list hint's remove set `picked`; `resetAnimFilters` clears it.
- `PUNISH_DEFAULT_HITS` (5). `aidDefaultPoints` runs on open and on every part / actor / spell change; `aidInjury()` gives the selected part's torture points and `first`; an unhurt part defaults to 0 (2026-12-16). `InjuryEngine::MaxStrikes` and the `injuryengineMaxStrikes` payload key are gone; `kMaxSentHits` (1000) caps only what is sent to Injury Engine's per-hit script loop. `AID.pointsTyped` is gone.
- `onAidResult` has `injuryMax` (whole-body max; 0: `points` is health or stamina). `Aid::StartChannel(…, injuryMax)` then counts torture points: `healthPerPoint` = 0.9 (`kWoundShare`, Injury Engine's `wound_share`) x max health / `injuryMax`, whole points per tick, fraction carried.
- `sortParts`: damaged parts (`partDamaged`) first, stamped newest first (`partLastEventAgo`), then unstamped by damage; then undamaged parts with a hit or heal stamp, newest first; then head to legs. `aidMostDamagedPart` removed; `aidDefaultPart` = drink for a potion, else the first non-dimmed, non-custom sorted part.
- Empty-list hint (`EMPTY_HINT`, `scNoteEmptyHint`, `scStartEmptyHint`, probes `h<n>` → `scOnEmptyHintResult`): removes the player's filters cumulatively in the order has description → description text → name → favorites (`scEmptyHintSteps`, `scWithoutFilters` around `scBuildFilter` and `scFilterAnimsByHasDescription`) until a probe matches; `scEmptyHintRowsHtml` appends two spacer rows and a centered `.empty-hint` row with `.remove_button` (`scApplyEmptyHint`) to `sc-anims-tbody` / `de-anims-tbody`.

- `Scene.VictimSentence(intent_stage)` (victim scenes): `MouthSentence` for a clean / prepare (victim giver: "A forces G to clean R's part"), "forces V to cuddle" for `cuddling`, own verb for kissing / comforting / showing affection, else rape. `VictimVerb` conjugates (singular from `CountKey("assailant")`). `GetIntentMessage` returns it first, and `StageStart` prefixes it to the start description. `MouthEndSentence` = `MouthSentence(INTENT_STAGE_END)`.
- Final-stage jump order: `Orgasm_ApplyGroup` sets `jump_narrate` before `Ending_Check` (not for `gate`, not when already final) and folds the stash (`stage_fold_pending` + window). The final `StageStart` sends the stage event only when the description changed (`change_sentence`; `NarrateBelowDirect(stage_level, "change", ..., True)`), sets `jump_event_sent` either way, then sends the stash as its own DN (no `orgasm_change` fold). Already sent before the stash: `Orgasm_ApplyGroup` narrates at once. Stash held in the window: flushed 0.1 s later; `OrgasmWindow_HoldForFinish` skips while `jump_event_sent`. Flags cleared in `Ending_Reset`, `Ending_Rearm`, after the DN.
- `ORGASM_KIND_AGAIN` text: "is orgasming again." (Scene.psc and `AnimEngineOrgasm.cpp`).
- `StageStart_NarrateStart`: `IntersexSentence` + `LoversLedger.FirstTimes` are appended to `desc` (after the blood sentences) when the start fits `NarrationMaxChars()`; else the `"sexlab start info"` event is sent with no source / target.

### Mini-game
- **NPC minigame actions:** new config `sexlab.npc_minigame.enabled` (master), `.stage_punish` (default false) and `.punish_action` / `.aid_action` / `.deny_orgasm_action` / `.allow_orgasm_action`. `sexlab.minigame.decision_strategy` and `sexlab.enjoyment.stage_punish_after` moved into that category (paths unchanged).
- `OrgasmEngine::NpcPicks()` = mini-game && master && decision_strategy. When it is false:
  - `DefaultStrategy` gives `kMutual` (`kSelfish` / `kPassive` fallback), and `SetStrategyLocked` refuses other strategies for AI actors.
  - Re-defaults are silent, the HUD `strategy` field is empty, and `IsStrategyDecisionEnabled` is false.
- `DefaultStrategy`: `sc.cleaning` → `kPassive` first (both `NpcPicks` modes); `sc.preparing && NpcPicks()` → sole-expected rule (receiver `kSelfish`, others `kFocused` on them) before Non-sexual. Tick re-defaults also on `cleaning` / `preparing` changes (`SceneState::lastCleaning` / `lastPreparing`).
- `StagePunish` is gated on master && `stage_punish`.
- Strategy announcements are buffered per scene (`g_announce`, `Announce(sc, st, prev, prevTarget, narrate)`), flushed by the tick `kAnnounceSettle` (0.75 s, `Now()` clock) after the scene's last change (`FlushAnnounces`): one `Effect_StrategyChanged` for the whole cast (`NpcPicks() && AiDriven`, plus anyone queued) in cast order, sent only when an actor differs from the last line (`g_announceSent[sid]`; never announced: its pre-window strategy). Changed decision-made actors read as `ObservedPhrase`; narrated when any change was narrated, else the short-term event. `g_announceSent` is cleared with `g_announce`.
- Non-sexual edge: `AnyExpected` flips after `kRedefaultQuietSecs` from `beganAt` (a cuddle): handled as the clean edge below (log `standing … ends: non-sexual begins|ends`). every actor, player included, re-defaults (Passive on start, `DefaultStrategy` on end), standing orders are cleared, `StrategyDecision::ClearHold(id)`; the start sets `lastSummaryAt` so pre-clean plays leave the summary. The player's change is not announced.
- Requests switch at once: `ApplyRequestNow(target, key)` (engine-played, non-DOM targets) in `AskOrderNarrated` and the punishment comply path, previous strategy in `g_requestUndo`; `SettleRequest(target, key, Refusal(result))` reverts on kKept / kLowConfidence / kHeldByOrder before `FinishRequest` (and before `NotePunishAnswer`). `OnComplyAnswer` maps comply with the key already current (`in.currentOption`) to kChanged. Plain punishments without a key keep the decision flow.
- `StrategyDecision` AI-off latch: `NoteFailure` code `ai_disabled` sets `g_aiOff`, any successful answer clears it, `Reset` clears it; while set `RequestAnswer` / `RequestComply` answer kDropped at once (no `kReplyTimeout` wait). New `StrategyDecision::AiOff()`.
- `AnimationDB::QueryTopNAnims` rank: undescribed rows are dropped when any described row fits (log `rank dropped N undescribed rows`).
- `Scene.StageStart` animation switch: in a victim scene `SentenceJoin(VictimSentence(INTENT_STAGE_START), desc)`; the clean branch uses `MouthSentence(INTENT_STAGE_START)` when `num_victims > 0`.
- Part history: `InjuryEngine::NoteHit` (Strike / Torture / PunishText) / `NoteHeal` (Heal) / `ForgetHeals` (`DropSceneLocked`) / `PartAgo(id, term, points)` (a rise since the last panel open stamps a hit). `Hud.InjuryOf` adds `hitAgo` / `healAgo` (seconds, -1 none) to each part. WebUI `sortParts` replaces `sortPartsByDamage` / `sortPartsByPlace`; `BODY_PARTS` is head to legs with `body` after the arms; `renderPartPulldown` lost `byPlace`.
- `Hud` diagnostic: `Hud: rows <name>=<enjoyment> … | controlling anchor focus hud list`, at most every 2 s when a bar moved 5+ or the cast changed.
- WebUI: `scHasDescriptionUser` / `scHasDescriptionDefault()` (default `described`, soft: `scHasDescriptionSoftFallback` switches an empty default query to `any`); SC in-thread pinned rows bypass the has-description filter; `scIntentAfterPrepare` / `scIntentFollowPrepare` after a prepare row joins (`scChainOp`, `deChainOp`); `deChainOp` keeps a current entry in a non-empty chain: `add` → `deMakeCurrentIdx(info, len - 1, a)`, any other op leaving none current → entry `min(ci, len - 1)`; `deMakeCurrent` / `deClickAnimRow` no longer pick on their own.
- New native `OrgasmEngine.NpcActionAllowed(key)`. `ActionKeys_Refresh` gates `skyrimnet_sexlab_can_aid` / `can_punish` with it and sets the new keys `skyrimnet_sexlab_can_deny_orgasm` / `can_allow_orgasm`, which `SexLab_DenyOrgasm.yaml` / `SexLab_AllowOrgasm.yaml` now require.
- `GetMiniGameSummary`: AI-driven actors are skipped when `!NpcPicks()`; the player is skipped in the per-actor loop and reported from a per-scene tally filled by `NotePlay` (`SceneState::playerArouseSelf` / `playerCalmSelf` / `playerArouseOthers` / `playerCalmOthers`, replacing `playerArouseAt` / `playerArouseOther` / `playerCalmAt` / `playerCalmOther`), cleared by each summary.
- Punish panel cfg `sceneGeneration` (`OrgasmEngine::SceneGenerationOf`, the scene's `generation`; player-driven: read from the first other actor). `PUNISH_LAST.scene` keeps the part only while it matches; `renderPartPulldown` falls back to the first non-dimmed, non-custom sorted entry (was `body`).
- Options list key guard: `Hud` `g_listSelectAfter` = `Now() + kListReadSecs` (3 s) when a list opens (not on a re-show) and on each `MoveList`; Enter / `next` / Advance log `Hud: list select held (Ns left)` and return. The start key skips it (2026-12-16). `Scene.LastStage_OnMove` pushes a running `list_deadline` to at least now + `sexlab.hud.list_wait_seconds`.
- WebUI: `scCuddleGenderOff` (`filterBy` none, no chain) on a cuddle pick and a cuddle list line. `deMovePos` swaps `DE.posDraft[i/j]._victim`. Actor tables get a first `col-remove` column with `.minus_button`: SC → `scUnselectPos` (bound live scene: `deRemoveActor`); DE → `deRemoveActor` (replaces `deRemoveAddedActor`; live actors go to `info.removed`, `pendingActorChange` covers them, `deAddableNearbyActors` / `deAddActor` bring them back). `SceneInfo.mergeFromState` keeps `positions` while `pendingActorChange`. CSS: `.clean-badge` no longer sits inside the `#sc-positions-table .col-idx / .col-move` selector list.
- FOMOD step **Multi-orgasm Mini Game** (`option_minigame/`, added to the `make release` 7z). `MCM.MiniGame_FomodApply` patches only the boxes that changed since `fomod/minigame_applied.txt` (see KNOWLEDGEBASE "Setting-only FOMOD options").

## 0.37.11

### Scenes
- `Scene.Ending_StageStart` re-sends a final `GoToStage` lost under a stage-follow move (`ending_jump_retried`); a swap (`LastStage_ApplyOrder`, `HotkeyChangePositions`) calls `PushThread()`.
- `OrgasmEngine::RoleDefault`: 1-actor scenes default to `kSelfish`. `ClearAfterglow` resets the stall mark, so a continue after an orgasm no longer hits `Engine_EndStalled`.
- Stage dwell: `HkxAnim::ReadDuration` + `AniDescriber::StageClipSeconds`; `StageFollowPrimary` waits `max(kStageStepMinSecs, min(clip, 60 s))` per stage.

### NPC actions and dialogue
- `SEXLAB_STOP` eligibility is native `get_faction_rank` on the victim faction (PublicAPI decorators read as empty); `npc_stop_allowed` off unregisters it.
- `StrategyDecision` defers dialogue decisions until the line's thought, and follows an agreed instruction (`instruction_by`, `instruction_text`). `0050_sexlab_activity.prompt` skips uuid-less actor records.

### Mini-game
- Standing orders (`ActorState::standing*`, `kHeldByOrder`), broken only at manifest `sexlab.minigame.order_break_confidence` (0.9); plain punishments no longer send `current_key` or count toward `max_serial_punishment_rejects`.
- `SkyrimNet_SexLab_OrgasmEngine.SetReasonPicker(Actor, String modEvent)` and `SkyrimNet_SexLab_WebUI.Punish_Reopen(String)`: another mod picks the punish panel's custom reason. Current-strategy reason first and preselected.

### Orgasm engine
- Manifest `sexlab.enjoyment.seed_max` (25) caps the SexLab starting enjoyment. `engine_ended` and `kStartGrace` (1 s) stop a late StageStart re-beginning an ended scene.

### WebUI
- Derived AnimDB tags `cuddle` / `loving` (`cuddle_tags.json`, `loving_tags.json`), cuddle intent, `scIntentGrid`, description / tags column; `scRapeWhiteEffects`; `_pinned` rows from `_also_registries` stay out of filter counts; `SC.relaxChain` in the scene creator.
- Description Editor reorder: pick + order in one commit (`DE.pendingSwitch.order`); a same-2-actor swap on SexLab 1.6x uses `thread.ChangePositions`, not `ChangeActors` (crash).

### Diagnostics
- New `VisibilityProbe`: `Visibility:` lines with alpha / disabled / 3D / culled per actor at stage change, scene end, and on change (2 s poll).

## 0.37.10

### Animations (untested)
- New `animations/OStimNet/` pack: 340 `<SLAL id>.json` files from OStimNet scene descriptions (Billyy, Leito, Anubs, Nibbles), matched by HKX bytes; hand-authored packs win except fully covered v1-style files. Described animations 265 → 573 of 1614 (Billyy 175 → 284, Anubs 3 → 111, Leito 12 → 58, Nibbles 1 → 40).
- GoodProvider anidata updates; fixed `4uDIK Cowgirl` case-conflicting keys, `Ace SittingApproach` / `ace_sittingapproach` and Yamaha / GoodProvider `B_B_SpoonA` conflicts, missing `version`.

### WebUI
- Settings › Animation database: `Animator | Described | Total` table (`AnimationDB::AnimatorCounts`, `cfg.animators`).

### Build
- `tools/ostimnet_to_anidata.py` regenerates the OStimNet pack ([docs/developers/ostimnet-anidata.md](docs/developers/ostimnet-anidata.md)).

## 0.37.9

### SexLab P+ (untested)
- `SlsbLoader` sets `_anim_file` to the SLAL id from a scene's first event (`B_B_Amazon_A1_S1` → `B_B_Amazon`), stored in the new AnimDB `anim_file` column; `LoadAnimJson` tries `<registry>` → `<anim_file>` → `<name>`, so shipped `<SLAL id>.json` anidata now describes P+ SLSB scenes. Stamp `@slsb_anim_file` forces one reparse.

### Docs
- `docs/authors/animations.md` and `docs/developers/sexlab-pplus.md` cover the SLAL id anidata fallback.

## 0.37.8

### DOM slaves
- With a DOM slave as the stage primary, `OrgasmEngine.cpp` `StageFollowPrimary` spreads DOM level 0–25 over stages 1..N−2, enters N−1 in one move two passive arousals (`domPassiveGain`) before DOM arousal 100 or at chance > 0, and goes to the final stage on the melt. `StageHoldCap` is 0 for a DOM primary.
- An orgasm-expected position with no Vaginal / Anal / Oral tag (e.g. APFisting) now gets an act base: `Handler_DOM.SetSceneExpected` (from `Scene.Engine_SetSkills`) lets `PlayedBase` use the lowest V/A/O multiplier; DOM's `had*Sex` flags are untouched.

### Bondage panel
- `BondageCatalog.cpp` no longer filters on `zad_Lockable` / `unit.lockable`, so standard plugs and vaginal piercings list and show as equipped; `GetDatabase` logs a per-group count.

### Injury Engine
- `SexLab_Punish_Whipping_Oral_Target` / `_Speaker` are off when Injury Engine is installed (`get_global_value injury_engine_installed != 1`); its `TortureBegins` actions whip instead.

### Docs
- New `docs/reference/devices.md` (BondagePanel device tree); `docs/developers/orgasm-engine.md` covers the DOM stage bands and act base fallback.

## 0.37.7

### Options key and hotkeys
- Mid-scene options list (`Scene.Options_Request` / `Options_Close`, `last_stage.prompt` `mid_scene`, `LastStage_SetMid` / `LastStage_MidToLast`) on `sexlab.hud.key_options` (Num /, toggle) and a list-only start key `sexlab.hud.key_start` (Num \*). Auto play / join is `sexlab.hud.key_auto_play` (Num 0, replaces `key_take_control`); `KeyCode` maps DX 0x59 to Num =.
- No SkyrimNet decision now means the NPC obeys the ask / order / punishment; a DOM slave rolls `WillObey` with a strength (ask 1.0, order 0.75, punishment 0.5).

### Ask before a scene
- New select `sexlab.start.ask_player` (`always` / `never for rape` / `never`), gated by `Scene_Creator.SkipAskPlayer`; only Scene Creator Start starts a scene.

### Animation Selector setting
- Select `sexlab.tags.player_mode` replaces bool `sexlab.tags.player`; read through `Scene_Creator.PlayerSelectorOn(victims)`.

### Femdom first
- `femdom` is added for every-female-aggressor / every-male-victim casts (`scApplyFemdomDefault`, `Scene_Creator.TryFemdomFirst`) and dropped when the first query is empty.

### DOM slaves
- A denied slave's DOM melt is dropped before `NoteExternalOrgasm` (`Scene.IsOrgasmDenied`, `Handler_DOM.DOMSlave_Orgasmed`); the step label reads `orgasm denied`. New `Handler_DOM.SyncSceneActs` clears DOM's OStim-driven flag and syncs scene acts into `had*Sex`.

### Prepare list
- `LastStage_BuildLines` builds the full list after a prepare; `LastStage_PrepareAi` limits only `list_ai`.

### Cum on body descriptions toggle
- New bool `sexlab.prompt.cum_on_body` (default off) gates `0416_sexlab_cum.prompt` through decorator `sexlab_cum_in_prompt`.

### Who is the victim
- The 10 assault / punish-victim action descriptions name victim and attacker; `0550_sexlab_narration.prompt` asks for the ACTION line on a narrated act involving the speaker.

### SexLab P+ missing animations (untested)
- New AnimDB field `pos_any_sex` (`PPlus.PositionAnySex`, `AnimDb_PushRow` trailing `int[]`) treats either-sex positions as any gender in matching and seating; Rebuild AnimDB once.

## 0.37.6

### Solo scenes
- `GetDescriptionFromTags`: solo (fewer than 2 actors) or `masturbation` is checked before the act chain, giving "X is masturbating [with a toy] [in front of Y]." Before, a toy anim tagged `Vaginal` read "X is receiving vaginal sex from."
- `Engine_SetSkills`: `SetSceneActs` and the Lover's Ledger first-times only use act tags when the scene has 2+ actors; `StageStart_NarrateStart` skips `LoversLedger.FirstTimes` for solo scenes.

## 0.37.5

### Intent pulldown
- New Intent pulldown (`scRenderIntentPulldown`, columns of 8 via `scIntentGrid`) with a position-0 pin (`_seat_first` / `_seat_any_sex`, native `AnimDb_SeatForMatrixEx`). Each chain entry keeps its own intent (`_chain_intents`, `_chain_pos`; Scene `ai_*` / `ce_*` arrays, repeats allowed); the HUD shows it (`SetSceneIntent`, HUD JSON `intent`).

### Clean
- New `SexLab_Clean_Cock` / `SexLab_Clean_Pussy` actions (`Actions.CleanScene`). A clean has no orgasm, steps every `sexlab.clean.seconds` and ends on the last-stage list (`Clean_Finish`); native `SetSceneCleaning`, HUD JSON `cleaning`.

### Prepare
- New `SexLab_Prepare_Cock` / `SexLab_Prepare_Pussy` actions (`clean_kind` "prepare"). The list offers stop + the sex it leads to (`LastStage_PrepareLines`, `prepared` in `last_stage.prompt`); native `SetScenePreparing`.

### Last stage
- Lines built per cast (`LastStage_BuildLines`); `LastStage_Show` / `LastStage_Request` natives take the lines / options JSON. Directed lines seat the pair first. No list deadline in a player scene.

### Animation filter
- Gender button panel: match + per-actor orgasm (`_orgasm: "cast"`, `_cast_orgasm`, native `AnimDb_SeatForMatrix`). Futa rows need a futa in the cast.

### Scene Creator and Description Editor
- New `C` column (`curCellHtml` / `animMakeCurrent`); the Scene Creator opens with an empty chain and starts on its first entry.

### Mini-game strategies
- Strategies renamed to arouse / deny (`ParseStrategy` keeps old names); `tease` dropped, id 7 is `deny_others`; one-orgasm defaults via `DefaultStrategy`.

### Stages
- `StageFollowPrimary` steps one stage per 4 s; `StageHoldCap` is 0 in a player scene and follows the stage timer with no primary.

### Victim scenes
- Endings off no longer loops a victim scene; `SEXLAB_STOP` lets a lone victim stop (new decorator `sexlab_scene_actor_count`).

### Locked actors
- `Scene_Manager.WebUI_ForceUnlock` (also ends foreign SexLab and OStim threads) and native `Locker.ClearOstim`; 🔒 rows in the Scene Creator and Control Panel.

### Scene that never started (untested)
- `Scene.AnimationEnd` skips the finish DN, afterglow and orgasm overflow when SexLab ends a thread before its first `StageStart`; an `Action_Stop` keeps its stop line.

## 0.37.4

### Scene style
- Style no longer changes animation speed. It scales passive enjoyment gain only: gentle 0.8×, normal 1.0×, forceful 1.1× (`OrgasmEngine::kSpeedLevels`). New natives `SkyrimNet_SexLab_OrgasmEngine.SetStyleLevel` / `ClearStyleLevel`; `Scene.ApplyStyleSpeed` / `ClearStyleSpeed` / `GetStyleSpeed` → `ApplyStyleLevel` / `ClearStyleLevel` / `GetStyleLevel`. Dashboard `sexlab.speed.*` settings removed. HUD Num −/+ step the passive level only.

### Last stage
- `hud.html` last-stage list: a `.last-key` marker column shows `keys.list_up` on the line above the selection and `keys.list_down` on the line below; only the text dims, so the markers stay readable.

### Scenes restarting (untested)
- `Scene_Manager.ForeignStart_Note` traces the hooks, tags and `since_last_end` of each thread this mod adopts but did not start, and warns once (notification) after the same actors restart 3 times within 15 s of our scene ending. Observe only; it never ends a thread.

### SkyrimNet 1.0.0 bug (untested)
- `0050_sexlab_activity` / `0550_sexlab_narration`: no more `{% set sexlab.source %}`, which threw json 404 `unresolved reference token 'source'` when `sexlab_get_threads` arrived as a string (SkyrimNet 1.0.0). Source is now `_sexlab_source`; the `threads.json` fallback is gated on `existsIn(sexlab,"threads")`.

### WebUI
- MainPanels honour `eligibilityRules` (`PassesMainPanelGate`), with a new `plugin_config_bool` decorator; a panel gated off while open now closes.
- New foreign MainPanel type `actor_form` (slider / number / toggle / select / text / readonly fields; Save sends only changed ids to `applyFunction`). Long selects open as a 3-column grid. First user: SkyrimNet_DOM's DOMSlaveDebug view. See `docs/developers/webui.md`.

## 0.37.3

### DOM slaves
- A DOM slave's HUD bar, stage lead and prompts follow Diary of Mine's real state (DOM level steps, step label, roll chance), with an optional breakdown list (`sexlab.hud.dom_enjoyment`). Refusing to change strategy adds DOM's "refusing to have sex" punishment reason.

### Animation chain
- The Scene Creator and Description Editor list the scene's chain of animations; a row click adds or removes one, ▲ / ▼ reorder, and a **last animation** pulldown (end / loop / NPC choice) decides what the chain's last stage does. The last stage offers "Next: <name>" without asking the NPC.
- Fixed: Ctrl+click in the Description Editor picks several animations again; they all join SexLab's list and play in turn at the last stage.

### Animation filter
- Compact Scene Creator layout, tri-state filter tags with counts, a fixed line for the act tag words, `freq asc` as the default sort, and at least eight list rows.

### Mini-game
- Ask / order / punish decisions wait for the target's reply, and a yes/no comply check (`decisions/sexlab/minigame_comply`) decides whether they obeyed. New `sexlab.minigame.max_serial_punishment_rejects` forces a give-in after repeated refusals.

### SexLab P+ (untested)
- P+ plays only the last of several Ctrl+click picks, and a one-animation loop steps back a stage.

### Bug Fixes
- Fixed: no-orgasm scenes stuck on stage 1, dead HUD stage keys, duplicate random starts, late start events reopening ended scenes, wrong-gender tag picks, a DOM slave's orgasm moving the wrong scene, and the Magelight WebUI swallowing keys.

### WebUI
- Verbose logging writes `[UI layout]` lines for window-size reports; "Stages follow enjoyment" moved to the top of Enjoyment.

### AniDescriber
- HKX spline tracks are read using Havok's real track flags.

## 0.37.2

### Diary of Mine 8.5.6d
- Fixed: `Handler_DOM` read `FACET_Sensuality` and `MOD_Daring`, which DOM removed. It now uses `PRISM_Sensuality` and `MOD_SocialBoldness`, the values DOM itself uses.
- `skyrimse.ppj` imports `Leash Framework\Source\Scripts`. Without it `Handler_DOM` failed to compile while Pyro still exited 0, leaving a stale `.pex`.

### AnimDB
- A load that finds an interrupted walk starts it again (not forced). Before, the resumed walk had no `BeginSync`, so `EndSync` would have deleted the rows pushed before the save.
- A new game no longer forces a rebuild when AnimDB already has rows; an empty DB still builds.
- Walk rows are stored 64 to a SQLite transaction, and `BeginWalk` can no longer run twice.
- Fixed: human casts got creature animations from the last-stage switch or the Scene Creator's tag lookup. `ParseFilter` now lowercases every filter key, because the Papyrus string pool could turn `_creature` into `_Creature`.

### SexLab P+ (untested)
- Fixed: a save made during a P+ walk kept a long batch string and crashed on load. The walks now send each row as fields through `AnimDb_PushRow`, which replaces `AnimDb_PushAnimBatch`. Saves that already hold such a string are not repaired.

## 0.37.1

### Creatures
- AnimDB filter key `_creatures` (gender + SexLab race-key set per creature, optional `_pos`) seats a cast's creatures in matching creature positions (`CreaturesFit`); species applies in every filter mode, gender under gender / position match. String genders `m` / `f` / `mc` / `fc` are accepted. C++ seeds creature genders 2 / 3 from the `ActorTypeNPC` keyword (`ActorSexLabGender`) before Papyrus meta; the meta reply adds `_race_keys` (`GetRaceKeysForActor`). Papyrus scene-start and last-stage queries no longer hard-exclude creatures. See `docs/reference/tag-synonyms.md`.
- `Utilities.CastGender`: the gender for AnimDB-facing casts (`CreatureWantsJArray`, race-key helpers, actor meta reply, Scene Creator seed and query, last-stage `_rank_pos_genders`, `BuildWebUISceneMenuState`). When SexLab 1.6x says human but the actor has no `ActorTypeNPC` and its current race has a SexLab race key, it returns 2 (or 3 with creature genders on) and logs `CastGender … sexlab:g -> c`. Race keys come from `Actor.GetRace()` first (`ActorRaceForKeys`). The scene-menu seed now sends `_race_key` / `_race_keys`.
- `AnimDb_QueryTopNAnims` logs `creature= creatures= actor_count= results= first=`. `CreaturesLogText` moved to `AnimationDB`. `LastStage_PickRegistry` traces the pick.

### Orgasm engine
- `NarrationTiming::DoneSinceMostRecentStarted` compares against the response's last sentence (`Speaker::lastDoneEnd`). SkyrimNet sends one `SpeechStarted` per sentence but one `SpeechComplete` per response, so the old first-sentence compare never passed: orgasm-hold afterglows (and the other "response played" checks) ran to `hold_max`. The `Hud: … refused` log no longer claims "cost".

## 0.37.0

### Stages follow enjoyment
- Stages follow one primary actor's enjoyment (male first, then female; femdom puts women first), with a HUD Num 5 cycle between enjoyment, timers and pause, and a stuck-scene end for NPC-only scenes.

### Last stage and endings
- The last stage has an end list (Stop, Cuddle, vaginal, oral, anal), bars drain at one afterglow rate, orgasms below the last stage hold the stage, and the scene releases once every bar is drained and narration is idle (`NarrationIdle`).

### Victim scenes
- The aggressor's orgasms end a victim scene on the final stage; an earlier aggressor orgasm jumps to the last stage and then switches to a new animation.

### Animation filter
- One shared animation row with *sexual*, *bound*, *rape* and *necro* words, new derived tags `restrained` and `necro` (also matched from animation names), bound scenes never suppress rape, and a play-count sort.

### Mini-game
- Per-move narration is replaced by a summary in the keep-talking nudge; strategy presses respect an enjoyment budget.

### Punish
- Punishing an NPC for their current strategy can order a new one.

### SexLab P+ (untested)
- SexLab P+ 2.17+ is required; older P+ gets a load-time message and no holds, fixing a crash at scene end on 2.15.

### Magelight UI
- Magelight UI 0.30.1+ is the preferred UI host (PrismaUI fallback) and follows the Dashboard UI scale.

### Skyrim VR (untested)
- A Grip + A controller chord opens the menu under Magelight in VR.

### Bug Fixes
- Fixed a Punish panel crash without SkyrimNet_DOM, Description Editor victim and filter issues, and stale co-save scenes after a load.

### AnimEngine (developer only)
- Experimental AnimEngine, SLAL / SLSB loaders and scene registry, off unless the developer-only `sex-graph.json` exists.

## 0.36.6

### Aid
- Aid takes any food, drink or ingredient that restores health or stamina
- New mod event `SkyrimNet_SexLab_AidStart` tells SkyrimNet_DOM about Aid heals

### NPC strategy
- NPC strategies press in bursts and pay stamina or magicka; the LLM Arouse / Calm actions are removed

### Controlling a scene you aren't in
- When you take control of an NPC you are the one who acts; the NPC keeps its own strategy

### Punish
- Punishment narration names what the punished actor chose, and torture past 80% makes them submit

### DOM slaves
- The mini-game bar shows DOM's orgasm score and the chance the next roll succeeds; new generic `actor_profile` main panel and a choice-list panel (`Choice_Open`) for SkyrimNet_DOM

### Target menu
- New "hug" option; "platonic" removed

### Description Editor
- Nearby actors can be added to a running scene; the animation table gets a filter row

### Prompts
- All SkyrimNet_SexLab decorators now run in the SKSE plugin; cum is stored there (old cum is not carried over)

### Bug Fixes
- Fixed: NPCs could not deny your orgasm, Clean Cum / Dress / Undress were never offered, and the afterglow template was never used

### Profiling
- New Profile panel and report script for timing Papyrus and SKSE work

## 0.36.5

### WebUI
- `WebUI_Visibility_Show` closes foreign PrismaUI views first: `ForeignViews()` reads view ids from `PrismaUI.log`; `CloseForeignViews()` toggles the dashboard via `SkyrimNetApi.TriggerToggleDashboard` (only when `DashboardOpen()`) and `Unfocus` + `Hide`s other focused views. A 250 ms watcher then calls `WebUI_ShowNow` once no foreign view has focus (dashboard-hidden wait capped at 3 s; "SexLab: request waiting - close the open menu" if focus is held). Fixes the paused-game lock-up after Accept with the dashboard open.

## 0.36.4

### Lover's Ledger
- Lover's Ledger's SexLab refactor (handlers moved from `TTLL_MainController` to `TTLL_SexlabIntegration`) keeps every signature we call. Header stubs gain `TTLL_SexlabIntegration.IsPPlus()` and `TTLL_SexlabPPlus.GetCount(Actor, int)`.
- Lover's Ledger `DescribeFirstTimes` no longer writes virgin blood (`loversledger.first_time.virgin_blood` is gone). `LoversLedger.FirstTimesParts` → `FirstTimes(positions, tags)` (one string, lines joined by " ").
- New config `sexlab.narration.virgin_blood` (bool, default false). `LoversLedger.VirginBloodSentences(positions, vaginal, anal)` is appended to the start `desc` in `Scene.StageStart_NarrateStart`: "This is <name>'s first time having vaginal|anal sex; there is some bleeding and their pussy|ass is a little sore."
- `LoversLedger.FirstGot(a, act)` replaces `NeverGot`: ledger received count 0 **and** `SexLabCount(a, act)` (P+ statistic 10 / 11, AE `VaginalCount` / `AnalCount`) ≤ ledger given count, the "seeded" test of Lover's Ledger `FirstTimes.cpp`. Used by the blood sentences and `Scene.Engine_SetSkills` first-time marks.
- FOMOD option "First vaginal or anal sex causes soreness and bleeding" (`option_virgin_blood/`, added to the `make release` 7z) installs `SKSE/Plugins/SkyrimNet_SexLab/fomod/virgin_blood.txt`. `MCM.VirginBlood_FomodApply` (Setup) sets `sexlab.narration.virgin_blood` true via `PatchConfig` once and writes `fomod/virgin_blood_applied.txt`.

### Dead actors can join scenes (untested)
- `SexLabNet::IsDeadAllowed()` (C++) and `SkyrimNet_SexLab_WebUI.IsDeadAllowed()` (Papyrus) are false until `CorpsePatch::Recheck` finds the patch (or P+).
- Removed: `Utilities.CorpseHealthKey` / `CorpseHealth_Floor` / `CorpseHealth_Restore`, `Scene_Creator.RestoreCorpseHealth`. Nothing in the mod changes a corpse's Health.
- SexLab 1.66 corpse patch: `patch_sexlab166/Source/sslActorAlias.psc` + `sslActorLibrary.psc` (copies of SexLabFrameworkAE 1.66.01 with three `; SkyrimNet_SexLab patch:` edits) → `patch_sexlab166/Scripts`. `make corpse-patch` compiles them and rewrites `SKSE_Source/include/CorpsePatchHashes.h` (`python_scripts/corpse-patch-hashes.py`). A pex embeds its compile time, so rebuild the DLL after every patch compile. `make check-pex` fails on a stale header.
- New global native `SkyrimNet_SexLab_WebUI.CorpsePatchMismatch(Bool pplus)`: first missing / mismatched file, or "". `MCM.CorpsePatch_Check()` (Setup, `OnPluginConfigSaved`) sends mod event `SkyrimNet_SexLab_CorpsePatchOff` to `CorpsePatch_TurnOff`, which runs `Utility.Wait(0.1)`, then `PatchConfig` `sexlab.actors.dead_allowed` false, then `SkyMessage.Show(…, "Close")`.

### Scenes (untested)
- `Scene_Manager.HoldScenePackages(thread)` / `ReleaseIdlePackageHolds()`: SkyrimNet `HoldPackages` / `ReleaseHeldPackages` with owner `"SkyrimNet_SexLab"`, list in StorageUtil `SkyrimNet_SexLab_PackageHold` (form list on None). Hold on `AnimationStarting` + `AnimationStart`; release on `AnimationEnd` and `Setup` for listed actors that are dead or not `SexLab.IsActorActive`.

### Build
- `make release` packs `patch_sexlab166/Scripts` and `option_virgin_blood`; `make check-pex` also checks the patch pex and `CorpsePatchHashes.h`.

## 0.36.3

### Scene narration
- **`Scene.StageStart`** sets `STATUS_ACTIVE` and calls `StageStart_NarrateStart(GetDescription())` before `AlignActors` / `SyncAnimationDefaults`, recording `started_now`. The later branch only hands `start_orgasm_narration` (or a stash that arrived since) to the orgasm DN block. If StageStart now wins the race with `AnimationStart`, AnimationStart skips its Setup reset, because `Setup()` already set `animating_started_at` and the stash is empty for a new scene.
- **Silence nudge**: config `sexlab.narration.silence_seconds` (float, 8, 0 = off). `Scene.PollAnimationChange` → `SilenceTick` → `SilenceNudge_IfQuiet`, which rotates `silence_turn` over the non-player `thread.Positions`. `Utilities.SilenceAllows(source, silence)`: no mod DN within `silence`, `GetSpeechQueueSize() == 0`, `GetTimeSinceLastAudioEnded()` 0 or ≥ `silence`, `NarrationNearby`. `Utilities.SilenceNudge(speaker, partner)` → `SendDirectNarration("continue scene", …)` (no CheckDuplicate). The devkit (beta28-rc2) has no scene-scoped continue API: `TriggerContinueNarration` and continuous mode are global, and CppAPI has no audio or queue query.
- `DirectNarration_Optional`: a `dropped` result clears StorageUtil `sexlab_narration_last_msg` on the source (or the player).
- `GetDescriptionFromTags`: passive receiver verbs for anal, vaginal, cunnilingus and the fallback.

### Scene start messages
- `Scene.StageStart_NarrateStart`: before the start narration it sends `NarrateBelowDirect(min(start_level, 2), "sexlab start info", IntersexSentence() + first times, sender, receiver, force=True)`. Virgin-blood sentences are appended to `desc`, so they ride with the start in every branch (hold stash, orgasm stash, DN / event).
- `SkyrimNet_SexLab_LoversLedger.FirstTimesParts(positions, tags)` returns `String[2]` (first times, blood) and replaces `FirstTimesSentence`. Blood is matched on " is a little sore and is bleeding": keep it in sync with Lover's Ledger `FirstTimes.cpp`.

### Dead actors can join scenes
- Config `sexlab.actors.dead_allowed` (bool, default false): `SexLabNet::IsDeadAllowed()` in C++, `SkyrimNet_SexLab_WebUI.IsDeadAllowed()` (global native) in Papyrus.
- On: the nearby list, `IsAvailableActor` and `ActorLocker::TryLock` stop rejecting `IsDead()`. `Menu.IsAvailableActor` skips `sexlab.IsValidActor` for a corpse, and `EnsureSexLabActorsValid` treats `ValidateActor` -13 as OK.
- `CorpseHealth_Floor` is gated by the toggle and lifts a corpse under 5 Health to 10. `Scene_Manager.CorpseHealth_FloorThread(tid)` runs from `HookAnimationStarting`, so it covers threads other mods start. Floored actors go in StorageUtil form list `skyrimnet_sexlab_corpses_tid_<tid>` on the manager. `CorpseHealth_RestoreThread(tid)` runs from `HookAnimationEnd`.

### Actor Info layout
- `#actor-info-panel` sets `flex-direction: column`, so the header (source title, name, gender) spans the top instead of a left column.

## 0.36.2

### Victim scene ending
- **Victim hold**: `OrgasmEngine::VictimHoldScene(sc)` = mini-game, engine on, timed, no LeadIn, a `Role::kVictim` and a non-DOM `Role::kAggressor` expected to orgasm. The Scene holds the second-to-last stage at its `StageStart` (`Victim_StageStart` → `Victim_Hold`, once per (animation, stage), `UpdateTimer` or P+ `PauseTimer` via `Timer_SyncHold`).
- **Free mini-game**: `JoinGroup`'s early final roll also runs when an aggressor is in the group in the second-to-last stage (log `victim_hold=true`), whatever the ending target. `Ending_Check` / `Ending_WillJump` (`Victim_AggressorFinished`) then release the hold and call `Ending_ToFinal`, so the stash folds into the final-stage DN.
- **Gate scenes**: the `gateHeld` 98 cap skips aggressors, and the gate fires when an aggressor with `CanOrgasmNow` reaches 100, or on `VictimHoldExpired(sid)` (new `SceneState::victimHoldExpired`, not saved, cleared with `gateDone`), instead of `penultElapsed`. `Engine_GatePassed` hands the victim hold to `gate_holding` without touching the timer.
- **Cap**: `Victim_Poll` (1 s, frozen while paused, skipped while the orgasm window is open) reads `sexlab.ending.victim_hold_max` (120, 0 = none). Gate scene: `VictimHoldExpired`, release 3 s later if nobody passed. Else `Victim_Release` (`UpdateTimer(-PAUSE_HOLD_SECONDS)`, no held time). A stage move drops the hold (`Victim_Drop`).
- New natives `IsVictimHoldScene(int sid)` and `VictimHoldExpired(int sid)` on `SkyrimNet_SexLab_OrgasmEngine`.
- **Removed** the no-gate "aggressor ends" rule (`ending_end_after`, `EndAnimation` from `Ending_Poll`).

### NPC-only ending hold
- **`Ending_HoldMax()`** returns half of `sexlab.ending.dialogue_hold_max` (after the `ENDING_HOLD_CAP` clamp) when `!thread.HasPlayer`. It is the only cap source for `Ending_Hold` / `Ending_Poll` on 1.6x and P+, so NPC-only scenes release the final-stage hold at 15 s by default (log `Ending_Hold ... max:15`). The response-played / speech-queue release is unchanged.

### Actor Info view
- **MainPanels `0800_actor_info.json`** (`actor_info_panel`) replaces `0800_lovers_ledger.json`. `SkyrimNet_SexLab_ActorInfo.BuildPanelJson` → `{panel:"actor_info", name, gender, genderEditable, genderNote, source, sourceTitle, ledger | sexlab, empty}`: `ledger` from `LoversLedger.LedgerJson` (renamed from `BuildPanelJson`, the only script that references `TTLL_Store`) when TT Lover's Ledger is loaded, else `sexlab` from `sslActorStats`. JS `renderActorInfo`; `Menu.WebUI_OnControlActorFocus` re-pushes while `WebUI_IsMainPanelOpen("actor_info_panel")`.
- **Gender pulldown**: `fireStatusApply` → `Menu.WebUI_ActorInfoApply(control "gender")` → `Utilities.SetGenderChoice` (StorageUtil `SkyrimNet_SexLab_ChosenSex`; P+ `TreatAsSex` / `ClearForcedSex`, 1.6x `TreatAsGender` / `ClearForcedGender`). OStim has no gender setter.
- Builtins may set `plugin` / `questFormId` / `scriptName` / `openFunction` / `closeFunction`; `OpenMainPanelEntry` / `CloseMainPanelEntry` dispatch them through `DispatchEntryFunction`. `WebUI_MaybeRestoreScenePanel` returns early when a main panel other than Scene is selected (`ActionCatalog::HasMainPanelSelection()`).
- **`Utilities.ActorFromBase(ActorBase)`** (Papyrus_Utilities.cpp): player base → player, otherwise a TESNPC → Actor index from `TESForm::GetAllForms()`, rebuilt on a miss (at most every 5 s). `TTLL_Store.GetAllLovers` returns TESNPC bases while the lover getters take `RE::Actor*`. Compile-only header `Headers_Source/LoversLedger/TTLL_Store.psc`.

### Futa / intersex
- **TNG futa (P+)**: `Utilities.HasTNGPenis` (`TNG_PapyrusUtil.GetActorAddon`, stub `Headers_Source/TNG_PapyrusUtil.psc`); `EnsureFutaSex` (`TreatAsSex 2`, StorageUtil `SkyrimNet_SexLab_ForcedFuta`) in `EnsureSexLabActorsValid`, `ClearFutaSex` in `Scene.AnimationEnd` (marked overwrites only). Bridge stubs `GetSex` / `TreatAsSex` / `ClearForcedSex` in `Headers_Source/SkyrimNet_SexLab_PPlus.psc`.
- **AnimDB**: per-position `_intersex` (Scene Creator, Scene) → `spec.pos_intersex` / `spec.intersex` (Papyrus_AnimationDB.cpp); an intersex position matches male or female rows, and the human slot total must equal the cast.

### OStim TargetMenu
- **TargetMenu OStim row**: `webui/TargetMenu/Actor/options/0120_ostim.json` is a `scene_start` panel with `framework: "ostim"` and `requiresPlugin: TT_OStimNet.esp`. Start calls `SkyrimNet_SexLab_Actions.TM_StartScene_OStim(speaker, target, cast, victim_fid, intent, style, method, direction)`, which starts the scene through OStimNet's `TTON_OStimIntegration.StartOstimSex` / `StartOStimCaring`. Any catalog option can set `framework: "ostim"` to get the same panel without the scene setting row, AnimDB or Scene Creator.

### Aid panel potions
- **Remember**: `AID_LAST` / `aidRemember()` (Use and Cancel) restore subject, target, option (by form id, if still affordable), part (if still in the list and not dimmed), custom part text and typed points. Session only. Fixed in passing: `aidRenderPart` sets `AID.part` itself (`renderPartPulldown` only calls `onPick` when it changes the part).
- **Part lists**: `aidPartsFor(actor, option)`; `renderPartPulldown` takes an optional `partList`. Stamina-only potion: `drink, lips, ass, pussy, penis` (sex-filtered); other potion: `drink` + `bodyPartsFor`. `penis` is sent as `cock`. Sentence reads "… for <actor> to drink." for drink.
- **Scene acts**: native `OrgasmEngine.SetSceneActs(anchor, vaginal, anal, oral)` from `Scene.Engine_SetSkills` (start + animation change); `SceneState.actVaginal/actAnal/actOral` (not saved); `OrgasmEngine::GetSceneActs`.
- **`Aid::Apply`** potion locations `drink` / `lips` / `ass` / `pussy` / `cock` → `PotionLine`: with the matching act and a partner from `GetActorScene` (penis = male base sex) the "puts … on X's dick and it is thrust into Y's …" line and a 0.5 share to receiver and caster (`split`); else "pushes … lip up" / "pours … on penis" with the full effect. Style from `GetSceneSpeedLevel` (gently / forcefully / none). Injury Engine still heals the receiver's share and narrates.
- **Consent**: `Aid::NeedsConsent` (drink / lips on someone else). WebUI.cpp `AidAskConsent`: player receiver of a drink → `openAidOffer({token, question})` / `onAidOfferResult({token, accept})` (Escape = No; lips on the player needs no answer); NPC → `StrategyDecision::RequestAidAccept` with `prompts/decisions/sexlab/aid_accept.prompt` (question `accept`, keys `accept` / `refuse`; no provider / failure = accepted). `AidFinishConsent`: refusal narrates `Aid::RefusalReason` + "." and `AddPunishReason`s it; the potion is not used.
- **Zero-damage Aid spell**: `Aid::AdvanceChannel` skips the `missing < 0.5` "full" stop on the channel's first tick, so one normal cast runs (magicka cost, `PlaySpellVisuals`, `InjuryEngine::Heal` with `narrate`, which heals 0 points but narrates); the channel then stops "full". Before, the channel ended silently with no effect and, with Injury Engine, no narration.

### Punish panel
- **Custom reason**: `punishReasonDialogOk` no longer calls `punishAccept`; it sets `PUNISH.reason` / `reasonCustom`, closes the dialog and re-renders.
- **`GetPunishReasons`** appends `NameOf(actor) + " " + ObservedPhrase(st)` for an `AiDriven` actor while `g_settings.miniGame`, after the held `PunishRecord`s (deduplicated).
- **Part pulldown**: `renderPartPulldown` sorts with `sortPartsByDamage(actor, parts)` (drink / body, damaged by points desc, undamaged, custom). `partDamage` / `partDamaged` combine `injuryFor` and `actor.firstTimes`. `decorateDisplay` adds `.part-damaged` (`var(--danger)`) and, on options, hover handlers for one fixed `#part-damage-pop` (torture-meter markup), hidden by `closeAllPulldowns`.
- **First times**: native `OrgasmEngine.SetFirstTimes(Actor, bool vaginal, bool anal)` → `ActorState.firstVaginal/firstAnal` (sticky OR, reset with the actor's scene, not saved); `OrgasmEngine::GetFirstTimes(FormID)` → `"pussy"` / `"ass"`. Called from `Scene.Engine_SetSkills` only when `LoversLedger.IsInstalled()`; new `LoversLedger.NeverGot(actor, act)` reads `TTLL_Store.GetActionCount(actor, false, act)`. `Hud::OnPunish` / `OnAid` add `firstTimes` to each actor.

### Verbose logging
- Dashboard `sexlab.debug.verbose`: `Config::ApplyLogLevel` (spdlog debug/info, on load and in `ApplyHudConfig`), C++ decorator `sexlab_verbose`, natives `SkyrimNet_SexLab_WebUI.IsVerbose` / `DebugLog`, `Utilities.DebugTrace`. `GetThreadsJson` per-thread `[V]` line (uuid, formid, AnimatingFaction); `Get_Threads` full JSON only when verbose. `0050` / `0550` emit `[SNSL DEBUG]` prompt lines for the `_thread_live` gate.
- `Scene.ApplySpeakerFields(obj, speaker)`: speaker fields are computed in locals; `GetThreadObj` applies them to `thread_obj`, and `GetThreadsJson` re-applies them to its copy. Fixes cross-actor speaker fields from concurrent `sexlab_get_threads` calls.
- `GetThreadsJson`: `GetSceneByThread(t, True, False)` + `GetThreadInScene()` (was the animating/prepare-only lookup + `GetThreadActive()`), so `threads.json` keeps the thread while SexLab is `Advancing` / `Refresh` (scene start, stage changes). `GetThreadObj` skips the `CheckAnimationChange` poll outside animating / prepare. `DebugTraceThread` logs `state:`.

### Scene start messages (untested)
- `Scene_Creator.ValidateActorReason(code)` maps SexLab `ValidateActor` codes to text; `EnsureSexLabActorsValid` notifies and logs it.

### Recursion warning bug (untested)
- **`GetThreadsJson` is off JContainers**: it held an unretained `JMap`/`JArray` across a multi-second loop. JC collected them and handed the ids to another mod, so the thread JSON contained that mod's data, `setObj` created a cycle, and the walker overflowed the Papyrus stack. A third-party recursion detector turned that into a repeating dialog. The function now builds on `SNSL_JMap`/`SNSL_JArray` and serializes with `SNSL_JValue.dump` + `JsonLowerCaseKeys`. The DOM threads array (JC, from SkyrimNet_DOM) is `retain`ed for the duration and bridged per thread with `objectFromPrototype(ObjectToLowerCaseKeyJson(...))`. Rule: never `JValue.release` a JC object you did not `retain`.
- **JC walker depth cap**: `JValueToJsonString(obj, depth = 0)` and the map/array/form-map/int-map helpers pass `depth + 1` per level and return `null` (with a trace) past 32.
- **Dead SNSL handles after a load**: `Mirror_Apply` / `ApplySexLabVoice` check `isExists` on the `GetObjFromActor` handle. `JsonStore::Resolve` logs each dead handle once per session. All `SNSL_*` natives are registered through `WithCaller<Fn>` (`IVirtualMachine*`, `VMStackID` prefix), so the first error for a handle also calls `TraceStack`, which puts the calling script and function in `Papyrus.0.log`.

### Enjoyment runaway bug
- **`Scene.Mirror_Apply`**: one per position at a time (`Mirror_ApplyLocked`, `mirror_busy_at`), external fold only for 3..`MIRROR_EXTERNAL_MAX` (25), wait up to `MIRROR_WAIT_TICKS` while SexLab still reads `sl_mirror_pre`. `Arousal_Floor` tracks `sla_floor_last` so a gap is added once.

### Slow P+ start bug (untested)
- **`Utilities.ResolveAnimation(sexlab, id)`**: P+ → bridge `ResolveAnimation` (`AnimSlots` / `CreatureSlots.GetSetAnimation`), 1.6x → `GetAnimationByRegistry` then `GetCreatureAnimationByRegistry`. Never call `GetAnimationByRegistry` on P+ (`SyncBackEnd` twice per call, ~1 s each). `QuerySexLabAnimsFromAnimDb` resolves one random row on P+.

### Build
- `DEBUG-DELETE(pplus-animdb)` instrumentation removed; the unescape retry and the `EndSync` error (keyed on `g_rows.empty()`) stay.

## 0.36.1

### AnimDB bug
- **AnimDB empty on 0.36.0 (SexLab P+ and 1.6x)**: the 0.36.0 `Scripts/*.pex` were built with `compile: papyrus` (papyrus.exe), which stores the Papyrus literal `"\""` as backslash+quote. Every JSON string built in Papyrus broke, including every `AnimDb_PushAnimBatch` batch, so `EndSync` kept 0 rows. The pex files are rebuilt with pyro, and **`compile: pyro` is the default build task again**. It now uses `C:/Skyrim/tools/Pyro/pyro.exe`; the VS Code extension no longer ships pyro.
- **`make check-pex`** (`python_scripts/check_pex_escapes.py`) fails on any pex with a literal `\"`. `make release` runs it first.
- **`AnimDb_PushAnimBatch`** now logs the parse error, byte offset and nearby text. On a parse failure it retries once with `\"` unescaped, so a bad build still fills the DB. `EndSync` errors when every batch failed to parse.
- `FinishSourceOrDone` notifies "AnimDB build failed" when 0 rows are stored, and its misleading `duplicates=` is renamed `not_stored=`.
- Temporary P+ / AnimDB instrumentation is tagged **`DEBUG-DELETE(pplus-animdb)`**: per-sync batch/row counters, `AnimDb_LastSyncFailures`, `SkyrimNet_SexLab_PPlus.SceneDebug`, first-batch JSON trace, and skipped-id traces. See `checkpoints/pplus_animdb/checkpoint_v01.md`.

### Dead Actor bug (untested)
- **Corpses on SexLab 1.6x**: `sslActorAlias` OnUpdate ends the thread (`EndAnimation(true)`) for an actor that `IsDead() && Health < 1`. `Utilities.CorpseHealth_Floor` raises a corpse to Health 2 before `AddActor` and at each `StageStart`; `CorpseHealth_Restore` puts it back in `Scene.AnimationEnd` (StorageUtil float `skyrimnet_sexlab_corpse_health`). No-op on P+. Temporary instrumentation is tagged **`NECRO-DBG`**; see `checkpoints/necro-animations/checkpoint-v01.md`.

## 0.36.0

### Injury Engine
- **Injury Engine** (optional, formerly SkyrimNet_Whipped): Punish wounds the chosen body part, Aid heals it, and the panels show a torture bar per part. With Injury Engine the spell methods are Flames, Frostbite and Sparks (torture), and a Hits box lands several hits.

### SexLab P+
- **SexLab P+ support**: the animation database fills from P+, scenes end after the orgasms instead of looping, pause and stage keys work, and animation / actor changes keep the scene going. See docs/developers/sexlab-pplus.md.

### Force/Punish/Ask/Order
- **Force is now Ask / Order / Punish** (Num .): ask or order someone in the scene to change how they play; they agree or refuse, and a refusal can be punished. Anyone can punish anyone in any scene, with or without the mini-game. Punish sets no strategy: the punished NPC's decision picks the reaction. NPCs punish with the new `SexLab_Scene_Punish` action; `SexLab_Force` is gone.

### Aid
- **Aid** moves to Num Enter: pick caster and target, and healing spells channel up to a chosen number of points.

### NPC strategy
- **Strategies come from `strategies.json`**: passive, mutual, selfish, selfless, deny self, deny all, deny, tease, focused, nonsexual, open to every role. Together, Greedy, Forced orgasm, Accept force, Hold back, Cum quick, the forced state and mental break are gone. **API break** in `OrgasmEngineAPI.h` (Strategy ids, `IsMentallyBroken`, `kMentalBreak`).
- **Decision prompts** read one timeline of recent speech, thoughts and events instead of the current approach.

### Disable OrgasmEngine
- **Engine off switch** (`sexlab.enjoyment.engine_disabled`): SexLab / SLSO decide enjoyment and orgasms again; the mod only narrates.

### SLO Arouse
- **Arousal and orgasm fixes**: SLO Aroused NG now gets relief for every engine orgasm in Combined mode; SLSO edging no longer swallows our orgasms.

### Bug Fixes
- **Locks cleared on load**: SexLab cancels every scene when a save loads, so actor locks and half-started Scene Creator sessions from the save are released instead of restored.

### WebUI
- **Scenes**: an animation change on SexLab 1.6x restarts at stage 1; animation favorites; Description Editor Start button; Clean Cum option and `sexlab_clean_cum` action; Bondage panel Start handles devices outside `group-devices.json`.
- **Install**: the legacy pre-Beta-25 `config/actions` and `prompts` copies are removed; everything ships in `external/goodprovider.sexlab/`.

### Narration
- **One start narration**: `Scene.AnimationStart` no longer sends a "sexlab update" event with the stage description; the following StageStart's start / change narration is the only one. An NPC-only start the player can see (`Scene.PlayerSeesScene`: within `sexlab.narration.max_distance` and in line of sight) is always a DirectNarration, skipping the cooldown.
- **Narration levels**: start, stage, orgasm, end, position, style and strategy / request narrations can each be Direct, Event, ShortEvent or Silent.

### Inja
- **Inja line breaks**: text sent to SkyrimNet's `ParseString` now goes through `Utilities.ParseInja`, which calls the new native `InjaPrepare` to turn a literal backslash+`n` (how `compile: papyrus` stores a Papyrus newline escape) into a real line break. Do not call `SkyrimNetApi.ParseString` directly.

## 0.35.2

- **Quieter Arouse / Calm**: arousing or calming someone no longer makes anyone speak or adds a line to the orgasm narration; NPCs just briefly know it happened.
- **Simpler sex / affection picks**: animations with any sex act are now tagged *sexual* (the list is in `sex_tags.json`). The TargetMenu's *sex* is now *sexual*, with no sub-choices. *Affection* and *platonic* just leave out sexual animations, and platonic leaves out kissing too. While Scene Creator is open, clicking *sexual*, *affection* or *platonic* sets the creator's tag filters instead of opening their panel. *Custom* opens Scene Creator already filtered to *sexual*.
- **Scene Creator only lists free actors**: actors already in a scene, or just picked for one that is starting, are no longer offered. In the Control Panel they show as *Name (SexLab)* or *Name (locked)*. Nearby actors you can't pick are greyed out with the reason, e.g. *Name (Ostim)*, *Name (Dead)*, *Name (Combat)*.
  - **Scene Creator adding actors**: clicking a nearby actor adds them again. Before, an actor could fail to join (for example as a third actor) and then stay unclickable until the menu was reopened.
- **Take control (Num \*)**: a new key, shown above Num - on the HUD.
  - **Auto play**: in your own scene, press it to let the AI play you (the cell then reads *control*). It picks how you behave, presses the HUD keys for you (stage, speed, pause, deny, end, aid, force, including what to pick in the Aid and Force panels), and after someone speaks it may have you answer. You can still press any key yourself. Press again to take back control. Needs the Multi-Orgasm Mini-game and a SkyrimNet decisions provider.
  - **Control an NPC**: aim at someone in a scene you're not in and press it. The HUD shows that scene "as *name*", and your keys act as that NPC (their stamina and magicka pay). Press again to let go.
- **NPC strategies by the decision model**: in the Multi-Orgasm Mini-game, SkyrimNet's decision model (for example Jev) now picks how each NPC plays: for everyone when a scene starts, and again for an NPC after each line they speak. It weighs the NPC's personality, role, what was just said, how the scene came about, and their Skyrim relationship with each partner. The old strategy actions are gone. Others in the scene may notice a change ("Lydia appears to be focused on her own enjoyment."); there is no popup notification. Needs a **decisions** provider in SkyrimNet; without one, NPCs keep the default strategies. Turn off with **Decision model picks NPC strategies** (Mini-game settings). The model only changes a strategy when it is fairly sure; set how sure with **Decision minimum confidence** (Mini-game settings, default 0.6).
- **Mini-game pacing**: orgasms no longer come in the first half of a scene. Each scene's pace is set from its SexLab stage timers, so when everyone plays Mutual, both partners are close (87%) just before the last stage. Pausing, going back a stage or long dialogue add more, so more orgasms are possible. In your own scenes you have to play your part. New settings **Mini-game Mutual target** and **Mini-game passive share** (Enjoyment).
  - **Orgasm rolls fixed**: partners only climax together when close to the edge (enjoyment plus a small random bonus reaches 100). Before, someone at 30% enjoyment had a 30% chance. **Orgasm roll random bonus** is now under Enjoyment settings.
  - **Paused time**: arousal, orgasm cooldowns and edging no longer advance while the game is paused or a menu is open.
- **Endings when the AI plays everyone**: in the mini-game, when no one is under your control (NPC scenes, or you on auto play), there can still be orgasms along the way, but the last one now comes at the end of the second-to-last stage, and the last stage waits until the reaction to it has been spoken. Uses **Orgasm check before the last stage** (Scene ending settings).
  - The last stage now ends as soon as the reply to the orgasm has been spoken, never more than 30 s later (**Hold last stage for orgasm dialogue**, now 30 s at most).
  - **Auto play stays on** for your later scenes, and across saves, until you press Num \* again. On auto play you no longer always play passive.
  - With a victim, the aggressor always climaxes at the end of the second-to-last stage, even after an earlier orgasm. Whether the victim does depends on the aggressor: forcing an orgasm makes them, teasing holds them back, otherwise it's a roll.
  - Fixed a scene that could stay on its last stage forever after the orgasm reply: it now ends at most 15 s after the last stage's normal time (unless you paused it).
- **Orgasm modes**: new **Orgasm mode** pulldown (Enjoyment settings, and the SkyrimNet_SexLab MCM; changing one changes the other).
  - **Always Orgasm Together at the end**: SexLab's skill, Lewd/Pure, victim/aggressor and relationship rank now matter. A skilled lover or a loved partner gets aroused faster and stays high; an unwilling victim starts slow. Everyone still finishes together at the end.
  - **Multi-Orgasm Mini-game** (default): the same bonus is a constant boost. Nobody is guaranteed an orgasm: several, or none. NPCs play the mini-game themselves using a strategy the AI picks: mutual, selfish, selfless, finish together, tease, passive; victims can reject or try to make it end quickly; aggressors can be greedy or force an orgasm, and a forced partner can give in or resist. Strategies show on the scene HUD.
  - **Enable orgasm mini-game** is replaced by the pulldown. New installs start in Multi-Orgasm Mini-game; a saved choice is kept.
- **Aid and Force keys**:
  - **Aid (Num 0)**: in the mini-game, a new *aid* cell under Num 1 opens a panel: "*You* *spell or potion* on *actor*". Cast one of your healing or stamina spells (it costs its magicka) or use a healing or stamina potion on yourself or anyone in the scene. It is narrated. Greyed out when you have none.
  - **Force (Num .)**: when you are the aggressor, a new *force* cell under Num 3 opens a panel: "You force *victim* to *strategy* by *method*" (slap, pinch, punch, pull, or your own words). It is narrated, and for the **Fear cooldown** (default 2 s) the victim can only give in. Greyed out when the scene has no victim besides you. NPC aggressors who force someone now say how, and giving in or resisting mentions it.
  - **Where in Aid and Force**: both panels add a body-part pulldown (body, pussy, ass, nipples, or your own words). The effect is the same; the narration says where ("Bob casts Healing on Nina's pussy.", "Bob slaps Nina's ass and forces Nina to please him."). *body* keeps the old wording. Force methods are now slap, pinch, punch and pull (cover mouth is gone); the body part says where.
  - **Weak spells in Force**: the Force panel also lists your Novice and Apprentice attack spells (Flames, Sparks, …). The victim takes the spell's smallest damage, never enough to kill, and doesn't turn hostile.
  - **You can see Aid and Force spells**: healing glows, fire / frost / shock flashes, the caster's hand effects and the spell sounds now play on the actors. The spell still never starts a fight.
  - **NPCs aid and force too**: the AI can have an actor heal or restore someone in the scene with their own spells or potions, and have an aggressor force a victim, with the same rules as your keys.
- **Shift in the mini-game**: hold **Shift** while arousing or calming to act on the next actor in the list (1→2, 2→1) without changing your focus, so you can arouse your partner and calm yourself without switching back and forth. The HUD shows ⇧ next to who the press hits.
- **Arousal follows enjoyment** (with SLO Aroused NG or OSL Aroused): during a scene, arousal never stays below enjoyment, so characters read as aroused in conversation. Arousal is only raised, never lowered. Turn off with **Arousal never below enjoyment** (Enjoyment settings).
- **Animation database check**: Settings shows how many animations the database has next to SexLab's count, and warns when they differ. The control panel title turns into a **Rebuild DB** button (**Build DB** on a new game with no database). Either button closes the menu and starts the rebuild.
  - **Mismatch warning on first open**: the first time you press the menu hotkey on a save, a mismatch shows a dialog offering to rebuild. Press the hotkey again to open the menu.
- **Hugs and stage keys**:
  - **Hug narration**: names the right hugger. When Nina hugs you, it says "Nina hugs Bob", not "Bob hugs Nina".
  - **Hugs no longer break scenes**: an NPC can't hug, kiss or start a scene with someone who is already in a SexLab or OStim scene. Before, a bystander hugging a scene partner pulled them out of the animation.
  - **Next / previous stage keys**: a press while SexLab is still switching stages is now ignored instead of acting on the old stage. The log also records more about stage changes, to track down a report of scenes falling back to stage 1.
- **Menus**:
  - **Faster menu**: the menu and the Description Editor open much faster during a scene, and stage changes refresh without lag.
  - **TargetMenu no longer flickers**: a panel opened by hovering now stays open for a second while you move the mouse toward it. Hovering another entry in the same list still switches right away. Moving down a panel's fields no longer makes the panel itself blink.
  - **Simpler title**: the control panel title is plain "SkyrimNet SexLab" unless extra control modes are installed.
  - **Description Editor actors**: the orgasm, dressed, victim and speaking toggles now change only the scene you're in, right away. They're saved as the animation's defaults only when you press **Save**. Stage descriptions still save as you go.
  - **Load button**: new **Load** next to Save puts the scene back to the animation's saved defaults.
- **Leash panel**: now ships with SkyrimNet_Leashed. Update SkyrimNet_Leashed together with this version, or the Leash option shows "Unknown panel: leash".

---- 
## 0.35.1 

- **Position hotkeys**: new **PgUp / PgDn** scene keys swap the actors' roles forward / back (rebindable in the Plugin settings). The hotkey overlay grows a column to show them.
- **Narrate position changes**: new option (on by default) narrates the new stage description with the actors in their new roles.
- **Description Editor**: **continue scene** now closes the WebUI after sending its narration.
- **TargetMenu cleanup**: the Stop / Stage / Position / Animation entries are gone from the in-scene Scene menu; the Description Editor and the new position hotkeys cover them. If you install by hand (not a mod manager), delete the four old files `0100_stop`, `0200_stage`, `0300_position` and `0400_animation` from the TargetMenu Scene folder.
- **Deny / allow orgasm**: the Transform option is gone. Denying and allowing are plain events again: "Bob forbids Nina from orgasming without permission." / "Bob permits Nina to orgasm."
- **Hug fix**: a single hug no longer leaves you unable to attack with your weapon (e.g. a whip) afterward. Both people now put their weapons away before hugging.
- **Newer Skyrim support**: the SKSE plugin is rebuilt for Skyrim 1.7.x / 1.7.99 and works with SkyrimNet beta26 rc4.
- **Camera**: locking the free camera (Num 3) mid-scene returns the normal third-person camera with mouse look enabled, and when a scene ends the camera goes back to the mode it was in when the scene began (first person stays first person).
- **Mouse mini-game**: right mouse now arouses and left mouse calms during mini-game scenes by default. Turn **Allow right mouse to arouse and left mouse to calm** off in the Mini-game settings to go back to keys only.

---- 
## 0.35.0 

- **Prisma Hotkey**: new Prisma hotkey overlay with improved ability to animation and control a scene
- **Scene hotkeys**: when a scene is active the user will be able to effect it using the num lock hotkeys. You can change this mapping in the Plugin seetings. 
    - **hotkey overlay**: there is an optional hotkey overlay which show the current hotkey mapping during a scene
    - **NPCs can play the arousal mini-game** (when the mini-game is on): they can arouse or calm someone, and an aggressor can allow or deny orgasm. Narration now says how close someone was ("Though aroused…", "Although on the edge…").
- **orgasm minigame**: there is now an optional mini-game that allows the user to delay or encourage other actors from orgasming.
- **Style sets animation speed**: gentle, normal and forceful play slower or faster. Change it with slower / faster, the WebUI style control, or let an NPC change it (new LLM action). The old style hotkey is gone.
