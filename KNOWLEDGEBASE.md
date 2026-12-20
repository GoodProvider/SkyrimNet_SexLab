# Knowledgebase

## Choice list wait, Aid's extra point, Punish limit (2026-12-16, built, untested in game)

- **Wait:** `sexlab.hud.list_wait_seconds` is the time to think after the list opens and after each up / down press, then the line starts (last-stage list) or the list hides (mid-scene). The last-stage list used to wait forever unless the player moved, and it ignored Num \* for 3 s after a move, so a press looked like it did nothing until the line started by itself. Decision: an untouched list acts too, but never over waiting dialogue. With Global AI off that means End scene.
- **No editor loop:** the idle uses the deadline path (`LastStage_Commit(true)`): the editor opens once, and closed without a pick the next idle picks on its own. A move allows the editor again.
- **Aid "1 more point":** the points box had a minimum of 1, also on a healed part; Injury Engine healed 0 (`External_Heal … points:0`). A first time also marks the part red until a heal clears it.
- **Punish limit of 10:** read from Injury Engine's `injury_engine.action.max_strikes`, which its manifest no longer has; an old saved value still applied. Don't read another mod's setting without checking that its manifest still has it.

## Cuddle line opened the editor on an empty list: session filter pick (2026-12-15, built, untested in game)

- **Symptom:** the last-stage list's cuddle line opened the Description Editor with no animations. Log: `HandleAnimDbQuery … has_description=2 results=0`, 5 without it.
- **Cause:** the player's earlier has description pick (undescribed) stays for the session, and a player's pick turns the soft fallback to any off.
- **Fix:** `deApplyListPreset` starts each list open on described with the fallback on (`SC.listDesc`). It runs again on every rebind, so it resets once per open only.
- **Not a bug:** an NPC leaving Non-sexual during a cuddle after dialogue ("appears to be resisting giving Bob pleasure") is roleplay (user decision, 2026-12-15).

## Scene ended under the last-stage list: hold taken while the stage was turning (2026-12-15, built, untested in game)

- **Symptom:** Global AI off, victim scene. The list came up at the final jump, the scene ended about 5 s later as cuddle opened the Description Editor, and the editor became a Scene Creator with another actor.
- **Cause:** SexLab 1.6x `GoToStage` sets `Stage` at once, but `PlayStageAnimations` sets `StageTimer` only when the stage starts. `LastStage_Hold` ran in between: its `UpdateTimer` was wiped, and the recorded stage already equaled the new one, so the "stage changed under the hold" check did nothing.
- **Fix:** never take a timer hold while the stage is turning (`ending_hold_pending` or state `Advancing`). The stage's `StageStart` takes it, at its top (`Ending_ClaimFinal`): `Engine_BeginScene` alone took 3 s of a 4 s stage.
- `UpdateTimer` adds to the timer, so a hold must be applied once and released once.

## Stall check ended a continue after an orgasm; stages rushed by presses (2026-12-12, built, untested in game)

Record: [checkpoints/2026-12-12-test-feedback-handoff/checkpoint-02.md](checkpoints/2026-12-12-test-feedback-handoff/checkpoint-02.md).

- **Symptom 1:** after a solo orgasm, the last-stage menu's continue picked `GS_Masturbation03`. The new animation stayed on 1/5 and ended after ~110 s: `no enjoyment increase for 30s ... stall enjoyment=3.3 high=97.0`.
- **Cause 1:** `ClearAfterglow` set enjoyment to 0 but left `StallCheck`'s high-water mark at the pre-orgasm 97, so nothing counted as a new high. **Fix:** the reset zeroes the mark and restarts the clock; a draining afterglow takes the mark down with it. **Rule:** whatever resets enjoyment must reset `stallMark` too.
- **Symptom 2:** HUD-driven presses (+2.4 each), the +5 stage spike and `SexLab added 13` took a solo staff scene from stage 1 to the orgasm in 13 s; stage by enjoyment only waited 4 s per stage.
- **Fix 2:** a forward step waits for the stage's clip to play once (`AniDescriber::StageClipSeconds`, HKX duration via `AnimationDB::GetPlayback`; 4 s fallback, 60 s cap). The orgasm's jump to the final stage is still immediate (user's call). `AnimRow.anim_events` is stripped, so use `GetPlayback` for stage clips.

## Final jump lost under a stage-follow GoToStage (2026-12-12, built, untested in game)

Record: [checkpoints/2026-12-12-test-feedback-handoff/checkpoint-01.md](checkpoints/2026-12-12-test-feedback-handoff/checkpoint-01.md).

- **Symptom:** solo `B_B_FMastStaff` (6 stages): `StageFollowPrimary 4 -> 5/6`, 0.25 s later the orgasm, `Ending_ToFinal GoToStage 5 -> 6`, then `StageStart 5/6` and nothing more: the scene held on 5/6 until Num 6.
- **Cause:** SexLab 1.6x `GoToStage` while an earlier `GoToStage` is still turning the stage: the earlier stage's StageStart wins and the second target is dropped. `thread.Stage` already read 5, so the jump looked sent.
- **Fix:** `Ending_StageStart` re-sends `GoToStage(last)` once while `ending_hold_pending` and the stage is below the last (same animation; non-P+). **Rule:** never assume a GoToStage sent during a stage change lands; check on the next StageStart.

## SkyrimNet memory model refused DOM / non-con content (2026-12-12, SkyrimNet config, not this mod)

Record: [checkpoints/2026-12-12-log-strangeness/checkpoint-03.md](checkpoints/2026-12-12-log-strangeness/checkpoint-03.md).

- **Symptom:** SkyrimNet.log `[error] [MemoryGenerator.cpp:485] Failed to parse LLM response as JSON … last read: 'E'`, then `Failed to generate memory for qualifying segment for actor 0x…`. The debug line after it holds the raw reply: `ERROR: Cannot generate response due to inappropriate content involving non-consensual sexual acts and slavery…`. Other segments returned junk (`Nia / The / Nerd`) or `Empty completion (no content)`.
- **Cause:** the model set for SkyrimNet's `memory` variant (`qwen/qwen3-235b-a22b-2507` here) refuses or breaks on DOM punishment / non-con segments. Those segments get no memory. Nothing in this mod's prompts is involved.
- **Fix:** pick a less filtered model for the `memory` variant in SkyrimNet's LLM config.
- **Also SkyrimNet core noise, not 0050:** `GetActorByUUID … UUID 0` right after `Rendering sub-template: submodules/system_head/0200_scene_context`, with `Building scene context for <speaker> and None`. That is SkyrimNet's own scene-context template rendered with no target. `PapyrusClearTimeline.cpp:61 Timeout waiting for callback from VM` at load is also core and harmless.

## uuid-less actor record in 0050 (2026-12-12, built; no uuid errors in game, skip branch not yet hit)

Record: [checkpoints/2026-12-12-log-strangeness/checkpoint-03.md](checkpoints/2026-12-12-log-strangeness/checkpoint-03.md).

- **Symptom:** while rendering `0050_sexlab_activity`, SkyrimNet.log showed `Argument to to_number must be a string`, then `GetActorByUUID … UUID 0` / `is_in_faction: Invalid actor UUID: 0` (3 per record), then `variable 'actor_record.uuid' not found at line 34:46 / 34:119 / 34:192`.
- **Cause:** a thread actor record had no `uuid` key. Only `Scene.SetActor` (`SkyrimNet_SexLab_Scene.psc`, `SNSL_JMap.setStr(obj, "uuid", …)`) and `Scene_Manager.EnrichActorObjForJson` (DOM threads) write it. So a slot pushed to the prompt before `SetActor` fills it has no uuid, and `to_number(undefined)` gives 0.
- **Fix:** all three `thread.actors` loops in 0050 skip records without `uuid` (`existsIn(actor_record, "uuid")`). With Verbose on, a skipped record logs `[SNSL DEBUG 0050] actor record without uuid skipped`.
- **Rule: SexLab blocks saving only while a scene that includes the player runs.** An NPC-only scene can be saved mid-scene, and SexLab ends that scene on load. For a player scene, never give a repro that loads a mid-scene save: such a save can only come from scene setup or the walk (see "Actor locks restored from the save" and the 0.37.1 walk CTD). To reproduce the 0050 warning live, talk to an NPC near a scene while it is still starting, then again once it is animating.

## Late StageStart re-began an ended engine scene (2026-12-06, built, untested in game)

Record: [checkpoints/2026-12-01-orgasm-seed-cap-handoff/checkpoint-02.md](checkpoints/2026-12-01-orgasm-seed-cap-handoff/checkpoint-02.md).

- **Symptom:** at 09:50:05 `AnimationEnd` (thread in `Advancing`, stage 4) ran `EndScene`. A StageStart already in flight then called `Engine_BeginScene`, which began scene 0 again with the end-of-scene SexLab enjoyment (Coralyn 109 → 100, Bob 93). Both orgasmed on the next tick. Coralyn is a DOM slave and fired under engine rules, because `SetDomSlave` came 0.1 s after `BeginScene`.
- **Fix:** `Scene.engine_ended` blocks `Engine_BeginScene` after `AnimationEnd`. The engine's `kStartGrace` (1 s) also skips a fresh scene's tick so the per-actor flags arrive first.

## Aroused player orgasmed seconds into the scene (2026-12-01, verified in game 2026-12-06)

Record: [checkpoints/2026-12-01-orgasm-seed-cap-handoff/checkpoint-01.md](checkpoints/2026-12-01-orgasm-seed-cap-handoff/checkpoint-01.md).

- **Symptom:** Bob (player, DOM master, not a slave) raped Nia (DOM slave) and orgasmed about 11 s after `BeginScene`, at stage 1/5. The calibrated rate was 1.706/s, with a 58.6 s target.
- **Not DOM:** only Nia logged `dom slave on`. Bob was on normal engine rules.
- **Cause:** `Engine_BeginScene` seeds the engine with `actorAlias.GetEnjoyment()`. SexLab P+ derives BaseEnjoyment from arousal (Bob: 79), and `BeginScene` clamped only to 0–100, so Bob started 13 points from the orgasm.
- **Fix:** `sexlab.enjoyment.seed_max` (default 25) caps the seed in `BeginScene`. The log line is now `jitter … seed X (sexlab Y)`.

## P+ scenes got none of the shipped descriptions (2026-11-29, built, untested in game)

Record: [checkpoints/2026-11-29-p-no-descriptions/01-checkpoint.md](checkpoints/2026-11-29-p-no-descriptions/01-checkpoint.md).

- **Symptom:** On SexLab P+ with the Billyy SLSB patch, every Billyy animation showed up but none had a description. Classic SexLab had them.
- **Cause:** shipped anidata is named `<SLAL id>.json` (`B_B_Amazon.json`). A P+ SLSB row's registry is the scene NanoID (`qszry3ii`) and its name is the display name (`Billyy Amazon`), so `LoadAnimJson` matched neither.
- **Rule:** P+ scene ids ≠ SLAL ids. SLSB keeps the SLAL event names `<id>_A<n>_S<n>` (the `prefix_hash` is separate), so the SLAL id is the first event without that suffix. All 819 Billyy scenes map 1:1.
- **Fix:** `SlsbLoader` sets `_anim_file`; `AnimRow::anim_file` is stored in the `anim_file` column; `LoadAnimJson` tries `<registry>` → `<anim_file>` → `<name>`. The stamp key `@slsb_anim_file` forces one reparse, and the `same` check in `PushAnim` reloads rows stored before the column existed. The Papyrus P+ walk (SLSB registry off) still has no alias.

## Denied DOM melt flashed the HUD (2026-11-28, built, untested in game)

Record: [checkpoints/2026-11-28-denied-orgasm-hud/01-checkpoint.md](checkpoints/2026-11-28-denied-orgasm-hud/01-checkpoint.md).

- **Symptom:** Bob denied Coralyn (DOM slave). Bob's orgasm sent SexLab `OrgasmStart`; DOM's own `handleSexOrgasm` rolled and melted her. The narration said "Coralyn was denied an orgasm", but the HUD flashed, counted it and reset her enjoyment 99 → 0.
- **Cause:** `DOMSlave_Orgasmed` called `NoteExternalOrgasm` before `Scene.OrgasmCustom` checked `deny_orgasm`. The engine's `sceneBlocked` only stops *our* step roll (`share=0`), not DOM's full roll.
- **Fix:** `DOMSlave_Orgasmed` drops the melt when `Scene.IsOrgasmDenied`. DOM is still refractory internally, so `DomStepLabel` shows `orgasm denied` in place of `just orgasmed` while denied.

## No decision: asks / orders / punishments are obeyed; DOM strength (2026-11-27, built, untested in game)

Record: [checkpoints/2026-11-26-review/06-checkpoint.md](checkpoints/2026-11-26-review/06-checkpoint.md).

- **No decision covers many cases:** `RequestComply` / `RequestAnswer` return `kDropped` when SkyrimNet is missing, there is no decisions provider (`g_noRoute`), `decision_strategy` is off or the scene is in Together mode, or the request fails. All of them now take the same no-decision path.
- **Non-DOM:** `ObeyNoDecision` (ask / order) and `NoDecisionFallback` (punish: request key, then order key, then Focused on the punisher) apply the strategy. The result goes to `FinishRequest` as `kChanged`, so "agrees to …" is narrated. Before, an ask did nothing and a punishment ignored its request key.
- **DOM strength means refusal:** `DOM_Mind.WillObey(…, strength, …)` multiplies the *refusal* chance (`DOM_Generator.GetReactionChance = facet × (1 − training) × strength`). Lower = more obedient. Ask 1.0, order 0.75, punishment 0.5. `Handler_DOM.RollOrder` mirrors `SkyrimNet_DOM_Obedience.RollOrder` to pass it, so DOM's API is unchanged.
- **Papyrus arity:** `Effect_DomOrderRoll` takes 4 args (`strength` last). The C++ `DispatchShell` and the `.pex` must ship together, or the roll never answers and the request hangs.

## Narrated rape of the speaker starts nothing (2026-11-25, built, untested in game)

Record: [checkpoints/2026-11-23-ask-before-scene/04-checkpoint.md](checkpoints/2026-11-23-ask-before-scene/04-checkpoint.md), logs `logs/2026-11-25-08-21-08/`.

- **Symptom:** narration "bob rapes nia" with Nia speaking: Nia wrote the rape as happening, no scene (`ParseEmbeddedAction: No ACTION: line found`).
- **Cause:** SkyrimNet's `dialogue_response.prompt` asks for an ACTION line only "if what you say agrees to, starts or does" an action, and `0800_direct_narration` calls the event "completely factual". A victim speaker does none of those, so the model narrates and skips the action. An attacking speaker ("Nia rapes Bob") is fine.
- **Fix:** `0550_sexlab_narration.prompt` adds a line on narration (actions offered, speaker in no live thread): the game starts it only from the speaker's ACTION line, even as the victim.
- **Queued actions die on load:** an embedded action waits for its line to play. Loading a save before then drops it (`ActionQueue: Dropped 1 action(s) … (line never played)`). Wait out the line before judging a pick.

## Attacker became the victim; femdom first (2026-11-25, built, untested in game)

Record: [checkpoints/2026-11-23-ask-before-scene/03-checkpoint.md](checkpoints/2026-11-23-ask-before-scene/03-checkpoint.md), logs `logs/2026-11-25-08-06-05/`.

- **Symptom:** Nia said she would humiliate Bob and assault him. The scene made Nia the victim and Bob (the player) the assailant, so it played no femdom.
- **Cause:** the action LLM picked `SexLab_Sexual_Assault_Speaker` (SkyrimNet.log L7199). That action is "sexual assault **on** the speaker" (`StartScene_Nonconsensual_Two_SpeakerVictim`). The mod mapped the roles correctly. The LLM sees the bracket text as is (`openrouter_input.log` L8106: `— [style] [method] sexual assault on [speaker]`), and `…_Assault_Speaker` reads as "the speaker assaults".
- **Fix:** the descriptions of the 10 paired actions say who attacks and who is the VICTIM ("[Target] does … to [speaker]; [speaker] (you) is the VICTIM, not the attacker"). The names stay the same, so users' action settings still apply.
- **Femdom first:** when every aggressor is female and every victim male, the Scene Creator adds `femdom` (dropped when the first query is empty: `scDropFemdomIfEmpty`), and so does the no-selector pick (`Scene_Creator.TryFemdomFirst`). A woman forcing a woman no longer gets femdom.

## Solo toy scene narrated as partnered sex (2026-11-19, verified in game)

Record: [checkpoints/2026-11-19-wrong-description/checkpoint-01.md](checkpoints/2026-11-19-wrong-description/checkpoint-01.md).

- **Toy / solo anims carry act tags:** a P+ solo masturbation with toys (`F,solo,Masturbation,Toys`) also has `Vaginal` and `Oral`. Any act decision made from tags alone treats it as partnered sex.
- **Rule:** the actor count decides whether acts are partnered, not the tags. `GetDescriptionFromTags` checks solo / masturbation first; `Engine_SetSkills` and the start-narration first-times need 2+ actors.

## Scene ends before it starts; DeD restart loop (2026-11-18, built, untested in game)

Record: [checkpoints/2026-11-14-never-started/checkpoint-02.md](checkpoints/2026-11-14-never-started/checkpoint-02.md).

- **P+ can end a thread before `AnimationStart`:** `sslThreadModel` sends `AnimationStart` only after native animation sync. It ends the thread on `Animation synchronization failed`, `Native actor recovery failed`, `Player weapon sheathing timed out`, or the 30 s setup timeout. Our `StageStart` never runs, so `status` stays `STATUS_SETUP`.
- **Fix:** `Scene.AnimationEnd` skips the finish DN and afterglow when `status != STATUS_ACTIVE`. Before, every cycle said "A and B finish sexual activities. A failed to orgasm."
- **Open:** with Delectatio et Dominium (DeD) enabled, one user's fresh save loops: the thread ends ~6 s in and a new thread with the same actors starts ~4 s later. Disabling DeD stops it. No DeD Papyrus or DLL path ends or starts a foreign scene (source sweep of v0.4.0), so the root cause is still unknown. Wait for the DeD-on logs before adding a Nexus conflict note.

## Clean end said "failed to orgasm"; Prepare; Intent pulldown (2026-11-16, built, untested in game)

- **Symptom:** after a clean's list was stopped, the end line was "Nia and Coralyn finish cleaning Pussy. Nia failed to orgasm." (`checkpoints/2026-11-14-manual-unlock/logs/2026-11-16-08-55-16/SkyrimNet_SexLab.log:1210`). `AnimationEnd` ran `Clean_Clear` first, and the afterglow uses the animation's orgasm slots, not the clean.
- **Fix:** `Scene.MouthEndSentence` reads the live clean or the playing animation's `ai_*` entry before `Clean_Clear`; the end line becomes "<giver> finishes cleaning|preparing <receiver>'s <part>." with no orgasm stash and no afterglow. Parts are lower-cased on arm (`MouthPartWord`).
- **Prepare** is the clean machinery with `clean_kind = "prepare"`: the prepared keeps passive gain, so with three or more stages its stages move by the prepared actor's enjoyment, not by the clean's no-primary hold. Its list is the cast's full list for the player; `LastStage_PrepareAi` limits only `list_ai` (the JEV) to stop plus the sex it leads to, and skips `LastStage_AiLimited`. Never limit the player's list to narrow the NPC: use `list_ai`.
- **Intent pulldown:** a row's intent is stamped by the page when the row joins the list (`info.rowStamps`) and sent as `_chain_intents`; Papyrus `AnimIntent_Note` must not overwrite a stamped act (it keeps it while the intent text matches). A pick's clean / prepare comes from its row, not the pulldown.

## Stage by enjoyment cut straight past stages (2026-11-15, built, untested in game)

- **Symptom:** enjoyment jumped bands after a switch, and the scene cut from stage 1 straight to 3 (`stage follows … 1 -> 3/5`, `Engine_MoveStage stage 1 -> 3/5`). SexLab 1.66 `GoToStage` goes straight to the target.
- **Fix:** `StageFollowPrimary` sends one forward stage at a time, with `kStageStepMinSecs` (4 s) on each. Moves back are unchanged.

## "Clean my cum" picked the wipe, not the scene (2026-11-15, YAML only, untested)

- `sexlab_clean_cum` (narration + `ClearCumPart`, no scene) and `SexLab_Clean_Pussy` (oral scene) were both offered. The player's words matched clean_cum's description literally. The descriptions now split them by method (cloth or hand vs mouth). Decision: no forced routing; the LLM picks.

## Stale OStim flag (2026-11-15, built, untested in game)

- **Symptom:** Bob and Coralyn read `(Ostim)` in the nearby list with no OStim scene, so they could not be added or unlocked. Cause: `OStimActorCountFaction` membership OStim never removed; `ClassifyNearbyActor` maps it to status `ostim`.
- **Fix:** the Scene Creator lists `ostim` rows with the 🔒; `WebUI_ForceUnlock` calls `Locker.ClearOstim`. Verified in game 2026-11-15. Since then it also stops a running OStim thread (`OThread.Stop`) and a foreign SexLab thread.

## SexLab 1.66 untimed stages (2026-11-15)

- `sslThreadController` advances only when `(AutoAdvance || TimedStage) && StageTimer < now`. `UpdateTimer(x)` sets `TimedStage = true`; `ResolveTimers()` sets it back to `Animation.HasTimer(Stage)`. So releasing a hold (`UpdateTimer(-PAUSE_HOLD_SECONDS)` + `ResolveTimers()`) on an untimed stage with AutoAdvance off leaves it stuck forever: our code must hold and step it itself (`NoPrimary_StageStart`, `Stage_Forward`).
- Scene hold flags (`victim_hold_enjoyment`, `victim_hold_noprimary`) must be cleared when a new hold starts: a stale enjoyment flag sent a cuddle's no-primary hold down the release path.

## Tag case from Papyrus (2026-11-15)

- Papyrus list presets send tags as written ("Oral", "Kissing", "Sexual"). JS tag words compare lower case with `includes`, so lower-case at the entry point. AnimDB lower-cases tags itself, so queries were never affected.

## Stale locks, per-cast last-stage lines, Clean, strategy rename (2026-11-14, built, untested in game)

Record: [checkpoints/2026-11-14-manual-unlock/checkpoint-02.md](checkpoints/2026-11-14-manual-unlock/checkpoint-02.md) (first: checkpoint-01).

- **Stale lock:** `ActorLocker` records no owner, so a failed start can leave actors locked, and every later Scene Creator start fails with "no positions". The Scene Creator now lists those actors last with a 🔒; Yes runs `Scene_Manager.WebUI_ForceUnlock` (ends their scene, releases a creator holding them, `Locker.Unlock`). The root cause (which failed start leaves the lock) is not fixed.
- **Choice codes are line indexes now:** the list is built per cast at every `LastStage_Begin`, so never compare `list_index` with fixed act numbers. Use `LastStage_Act(list_index)`. `LINE_NEXT` 100, `LINE_MID` 101, `LINE_FORCE` 102. Hud `kListNextChoice` must match `LINE_NEXT`.
- **Directed lines rely on SexLab's slot habit:** position 0 takes the penis (vaginal / anal receiver, blowjob giver, cunnilingus receiver). `LastStage_OrderedCast` ranks the pick in that order, and `LastStage_ApplyOrder` swaps positions with `thread.ChangePositions` before the switch. Untested on P+.
- **Clean is the no-primary path plus a timer:** `clean_active` makes `Engine_SetSkills` mark everyone not expected, so passive gain stops and `NoPrimary_StageStart` holds the stages; `Victim_Poll` steps them every `sexlab.clean.seconds` (`clean_stage_secs`), and the second-to-last stage ends the clean (`Clean_AtListStage` → `Clean_Finish` → the list). Only a 1-2 stage animation uses the `Clean_Poll` timer. `LastStage_Begin` returns while `clean_active`, and any later switch clears it.
- **Strategy id 7 changed meaning:** it was `tease`, now `deny_others`. The renamed keys keep their old names as `ParseStrategy` aliases. Final names (checkpoint-02): `arouse_all` / `arouse_self` / `arouse_others` / `arouse`; the pre-release `focus_*` names are aliases too.
- **List indexes are stale after a position swap:** `list_giver` / `list_receiver` are slots at build time, and `LastStage_ApplyOrder` swaps slots before the switch. Resolve the actors first (`Clean_Arm` keeps `clean_giver` / `clean_receiver`); `thread.Positions[list_receiver[line]]` after the swap names the other actor.
- **The Description Editor path skipped the list line's setup** (checkpoint-03): `LastStage_Commit` opens the editor when Animation Selection is on, and its pick switched through `ApplyWebUICommit` → `WebUI_SwitchToRegistry`, which never ran `Clean_Arm` / `LastStage_ApplyOrder`. Continue with no pick closed the editor and the list came straight back, which looked like a loop. `list_editor_line` now carries the line into `WebUI_SwitchToRegistry`, and continue waits for a pick. Any new per-line setup must run on both paths.
- **A clean's timer raced a hand-picked switch** (2026-11-15 log): `clean_active` was cleared only in `LastStage_OnSwitched`, at the end of `WebUI_SwitchToRegistry`, seconds after `SetAnimation` began; `Clean_Poll` ran `EndAnimation` in between and SexLab left one actor in the animation. Clear per-animation state (`Clean_EndForSwitch`) before `SetAnimation`, and gate timers on the animation they belong to (`Clean_Owns`).
- **Clean uses the receiver's orgasm** (user rule, 2026-11-15): the editor and the pick filter on the receiver's sex (`male orgasms` for a cock), tag `oral`; Clean_Finish stops before that orgasm stage.
- **Clean never enters the final stage** (user rule): the final stage is the orgasm stage. `Clean_Finish` ends it from the second-to-last stage's hold cap, or at once if a final stage is reached anyway.
- **The overlay seed is the editor's only state on open** (checkpoint-04 test, 10:47 log): `WebUI_MaybeRestoreScenePanel` sends no configure push, so `_list_preset` read only in `configureDescriptionEditor` never applied (queries `orgasm=0`, no tags, playing animation selected). Anything the editor needs at open must be read in `seedSceneInfos` too. And the editor's row clicks commit chain edits (`_chain_only`), which `WebUI_ApplyChain` used to turn into a `list_index` change (7 → 100 → 0) under the open editor, so the pick lost its line and played as a plain switch.
- **`filterAuto` means "downgrade me"** (checkpoint-05 test, 11:08 log L651–695 all `orgasm=0`): `deOpenFilterTab` runs `scArmFilterDowngrade` whenever `SC.filterAuto` is true, so any code that sets `filterBy` and `filterAuto = true` for the no-results fallback (the list preset, the clean word) is reset to gender by the next filter-tab open. Guard the downgrade for those sources.
- **A clean ends with the list, not the scene** (user rule, checkpoint-06): `Clean_Finish` calls `LastStage_Begin`; the AI limit after an orgasm still applies (`LastStage_AiLimited`). The clean words (one per actor, checkpoint-07) are on/off only and are turned off by the oral word, the sexual word or the gender filter; the initiator only changes who cleans. The list after a clean sits on the second-to-last stage, so it needs `list_after_clean` + `SetEndHold` or enjoyment moves the stage on and the list opens again at the final stage.
- **Never change the clean state while rendering** (checkpoint-06 test, 12:10 log L686–742): the Description Editor first renders against the Scene Creator seed cast, so a cast check in `scRenderAvailableTags` turned the list preset's clean off before the rebind. Validate the cast at commit time (`scCleanForCommit`) instead.
- **The creator lists in-scene actors as locked rows too** (status `sexlab`), since the nearby scan can list an actor whose thread is still preparing as `ok`: the creator seeded Coralyn, then she vanished when removed (checkpoint-02 logs, `SkyrimNet_SexLab.log` L310–L379). A `scSeed` JS debug line records the seed pool until that is understood.

## 0050 / 0550 `unresolved reference token 'source'` on SkyrimNet 1.0.0 (2026-11-14, template fixed, untested on 1.0.0)

Record: [checkpoints/2026-11-14-render-error/checkpoint-01.md](checkpoints/2026-11-14-render-error/checkpoint-01.md). Logs: `checkpoints/2026-11-14-render-error/logs/2026-11-14-09-55-34/` (user's SkyrimNet 1-0-0-0, SkyrimNet_SexLab 0.37.0).

- **Symptom:** every `render_mode: full` render of `0050_sexlab_activity` and `0550_sexlab_narration` logs `RenderTemplate: Exception … [json.exception.out_of_range.404] unresolved reference token 'source'`, so the LLM gets no scene context. `transform` renders are fine.
- **Cause:** `{% set sexlab.source = … %}` right after `set sexlab = sexlab_get_threads(npc.UUID)`. nlohmann throws 404 only when the parent is a scalar, so on that install the decorator's JSON reached the template as a string. Our `BuildThreadsJson` always returns an object dump. The dev logs (SkyrimNet 1-1-1-0 / 1-2-0-0) show 98 full renders with no error. Most likely SkyrimNet 1.0.0 does not parse PublicAPI decorator strings in full renders. That is inferred from the versions only; there was no 1.0.0 install to test on.
- **Rule:** never `set x.key` on a decorator or `read_json` result. Keep side values in their own variable (`_sexlab_source`), and gate on `existsIn(x,"threads")`, which is false for a string.
- **Fix:** both templates do that now. A string result falls back to `threads.json` (player view).

## Player kiss stuck on stage 1, dead HUD keys, killed the game (2026-11-13, built, untested in game)

Record: [checkpoints/2026-11-13-loops/checkpoint-01.md](checkpoints/2026-11-13-loops/checkpoint-01.md). Log: `checkpoints/2026-11-13-loops/logs/2026-11-13-09-05-04/log.log` (user's `SkyrimNet_SexLab.log`, 0.37.0, P+ 2.18, Magelight). The user also reported a "black screen". Nothing in this mod draws an opaque layer, so that part is still unexplained.

- **No primary means no stage driver.** When nobody expects an orgasm (nonsexual setting, `no_orgasm`), `PrimaryOf` is 0. That turns off stage by enjoyment, its hold and cap, and `StallCheck` (which also skips every player scene). P+ timers then decide alone. With SexLab's AutoAdvance off, a player thread's untimed stage waits for the key forever. **Rule:** every scene needs something that guarantees it ends. Fix: `IsStageNoPrimary` and `Scene.NoPrimary_StageStart` (see orgasm-engine.md, Primary 5).
- **`IsActorActive` is not a scene check.** `Menu.Hud_OnKey` returned silently on `!IsActorActive` (faction only), while the HUD shows from the engine's scene. Now it also accepts `manager.GetSceneByActor`, and it logs a dropped key.
- **The WebUI can commit the same create twice.** Each `ssStartRandom` chain waits ~1.5 s on actor meta, so a second click runs a second chain, which commits after the hide (`onSceneInfoCommit` ×2, L282 / L315). Only `LockAllActorLock failed` stopped a second thread. With the uncommitted `EndSceneForActor` in `LockActorLock`, a slipped duplicate could end the first scene. Fixes: a JS latch (`ssRandomStartingAt`) and `Scene_Manager.Handoff_IsDuplicate` (same cast in any order + intent within 10 s, while the cast is still in a scene or locked).
- **Magelight Show after our own Hide:** pass `kUIModeFlagReclaim` (`UiEngine::Show`). Without it the queued exit drops the retargeted mode: the view is shown with no UI mode and `StripSwallowedInputEvents` eats every key.

## Fresh save: the scene starts and stops forever; Finish narration each time (2026-11-13, partly fixed, root cause open)

Record: [checkpoints/2026-11-13-forever/checkpoint-02.md](checkpoints/2026-11-13-forever/checkpoint-02.md). Logs: `checkpoints/2026-11-13-forever/logs/2026-11-13-08-45-19/` (user's `SkyrimNet_SexLab.log` only).

- **Symptom:** only on a new game (an old save works). Each SexLab thread ends seconds after it starts, a new thread with the same actors follows, and the Finish DN is sent every cycle.
- **Not ours:** no traced `EndAnimation` of ours fires, and we don't start the follow-up thread (no `Scene_Creator.StartScene`). The source is P+ or another mod; a Papyrus.0.log is needed.
- **Rule:** under heavy Papyrus lag (a new game whose mods are still initializing), a SexLab hook handler can pass the manager's thread-state check, stall on latent calls and resume after the thread ended *and* our AnimationEnd ran. Recheck the thread state at the point that matters, not only at handler entry.
- **Rule:** SexLab 1.66 fires AnimationStart while the controller is in `Advancing` (live states: Prepare, Advancing, Animating, Refresh). A state guard there must accept all four; the first build accepted only animating/prepare and skipped the setup of every 1.66 scene start (own log 2026-11-13, `late start … state:Advancing, ignored`).
- **Fix (ours, built):** `Scene.AnimationStart` returns when the thread has ended (not prepare/advancing/animating/refresh) (log `late start on ended thread … ignored`), and again right before `Engine_BeginScene` (log `thread ended during start`). Before this, the engine logged `began scene N` right after `ended scene N`.
- **Fix (ours, built):** `Scene_Manager.GetSceneByThread` adopts a thread only once per tid (`adopt_started`, real-time stamp, 20 s stale). Other callers wait up to 10 s (log `adoption in progress, waiting`) and return the adopted scene. Before this, 4 racing callers each claimed a creator and ran `Setup` on the same pool scene.

## An actor turned invisible mid-scene; no log records it (2026-11-11, 2026-11-13, 2026-11-15, 2026-12-12, open, probe built)

Record: [checkpoints/invisible/README.md](checkpoints/invisible/README.md). Logs: `checkpoints/invisible/logs/2026-11-11-19-39-26/`, `checkpoints/invisible/logs/2026-11-13-09-16-09/`, `checkpoints/invisible/logs/2026-11-15-15-30-57/`.

- **Symptom:** Coralyn (DOM slave) went invisible mid-scene three times:
  - a solo P+ scene (`B_B_FMast1`, 11-11);
  - a scene with Bob (`B_B_SKiss1`, 11-13);
  - a DOM cleaning scene with Nia (`B_B_LCunn4`, 11-15). This time it was a **slow fade to transparent**, about 3 minutes after Healing Hands, so it points to an alpha fade rather than an overlay strip.
- **Rule:** snapshot logs before relaunching the game. A relaunch overwrites `SkyrimNet_SexLab.log`, `SkyrimNet_DOM.log`, `Injury_Engine.log` and `Magelight.log`. Only Papyrus (`Papyrus.N.log`) and SkyrimNet (`SkyrimNet.<UTC>.log`) rotate.
- **Rule:** no current log (ours, SkyrimNet, Papyrus) shows actor visibility. Our code never checks alpha, 3D or disabled state, and DOM's `SetAlpha` calls don't log. Get the time from the user, then look around it for overlay syncs (SlaveTats / NiOverride), alpha-changing mods and actor resets.
- **Suspect, not proven:** all three times, a SlaveTats sync removing `Makeup Tears N` (`DOMTears`) cleared every overlay slot in reverse order and never logged `Synchronization complete`; Healing Hands visuals (2 effect shaders) hit her seconds later. A NiOverride signature mismatch at load (`GetNodeTransformScaleMode`) is also present both times.
- **Workaround:** DOM MCM "Fix unresponsive or invisible actor" or the DOM fixme hotkey (`DOM_Keys.DOMDoFixMe` → `DOM_Actor.SpecialReset`: Disable, Enable, `SetAlpha(1.0)`). SkyrimNet_DOM's API doesn't expose it.
- **Example 4 (2026-12-12 15:22:51):** solo `GS_Masturbation03`, right after the gate orgasm's jump to 5/5 (`OrgasmStart`). No tears sync and no Healing Hands this time, so those two are not required. Logs: `checkpoints/invisible/logs/2026-12-12-15-44-18/`.
- **Probe (built 2026-12-12):** `VisibilityProbe` logs `Visibility: scene N stage|end at … alpha= disabled= 3d= culled=` for every actor at each stage change and scene end, and `Visibility: scene N changed …` when the 2 s poll sees a change. The next vanish shows which flag flipped and when.

## Solo scene picked the other sex's animation (2026-11-11, built, untested in game)

Plan and status: [checkpoints/invisible/01-checkpoint.md](checkpoints/invisible/01-checkpoint.md).

- **Symptom:** both of Coralyn's solo scenes opened on a male solo (`B_B_MKneelMast1`, `B_B_MLayMast1`).
- **Cause:** `_rank` / `_rank_pos_genders` only ranked (described before gender tier), and the P+ path of `Scene_Creator.QuerySexLabAnimsFromAnimDb` picks one of the top 32 **at random**. The ranking was thrown away and a male row got played.
- **Rule:** a P+ Papyrus picker samples the whole returned list, so anything that must not play has to be filtered out of the list, not just ranked lower.
- **Fix:** `AnimationDB::QueryTopNAnims` drops tier-2 rows when any row fits the cast's genders (log `rank dropped N rows`). When none fit, it keeps them all.

## A DOM slave's orgasm jumped her scene with Bob to the final stage: one actor in two SexLab threads (2026-11-11, built, untested in game)

Plan and status: [checkpoints/2026-11-11-slave-orgasm/01-checkpoint.md](checkpoints/2026-11-11-slave-orgasm/01-checkpoint.md). Log: `checkpoints/2026-11-11-slave-orgasm/logs/2026-11-11-18-46-06/SkyrimNet_SexLab.log`.

- **Symptom:** Coralyn (DOM slave) + Bob, `B_B_CDog`, Bob the stage primary and ending lead. Her DOM melt sent the scene 3 -> 5 (L6852-L6856).
- **Cause:** Coralyn's forced-masturbation thread (sid 0) lost `SexLabAnimatingFaction` after its last-stage animation switch (18:20:13), but it kept animating. The engine dropped it as stale (L~5770, `no longer animating`). The WebUI creator then locked her: `ActorLocker` and `sexlab.IsActorActive` both go by the faction. It started sid 1 with her in it. With one `ActorState` per actor, her `sid` flipped on every `BeginScene`. A melt counted as the primary's finish in scene 0, and `Effect_AdvanceToFinal(actor)` → `GetSceneByActor` landed on scene 1. Stage moves crossed over the same way (L7172 → L7174).
- **Rule:** an actor out of `SexLabAnimatingFaction` / `IsActorActive` false is not proof that it is out of a thread. Check our scenes' thread `Positions` (`Manager.FindSceneByActorInThreadScene`).
- **Rule:** an engine effect for one scene (gate pass, advance, stage move) carries the sid the engine evaluated. Papyrus resolves it by sid (`OrgasmEngine.psc` `SceneForEffect`), never by actor alone.
- **Fix:** `LockActorLock` → `Manager.EndSceneForActor` silently ends the old scene first. The effects carry the sid. `BeginScene` warns `moved from live scene A to scene B: in two threads`.

## Animation chain replaces the loaded-list walk; Scene Creator shrunk (2026-11-11, built, untested in game)

Plan and status: [checkpoints/2026-11-11-chain/checkpoint-01.md](checkpoints/2026-11-11-chain/checkpoint-01.md).

- **Chain is not `thread.Animations`:** `Scene.chain_registries` is a separate ordered list (`SetChain` from the Scene Creator's `_selected_registries`, `WebUI_ApplyChain` from Description Editor commits). A SexLab-started thread holds many candidate animations, so walking `thread.Animations` (the old `LastStage_LoadedNext`) would chain through all of them. A scene without a chain behaves as before (NPC decision).
- **No decision call while the chain decides:** `LastStage_Begin` returns before `LastStage_Request` when `LastStage_ChainNext` has a next or `LastStage_ChainEnds` (mode end). The deadline then commits the preselected line. Check this first if a chained scene still logs a `sexlab/last_stage` request.
- **No last-played time:** AnimDB keeps only `play_counts`. The Scene Creator's opening chain seed picks at random among the matches tied for the lowest `_play_count`.
- **Chain-only commits:** the Description Editor sends `_chain_only: 1`; `ApplyWebUICommit` applies the chain and returns before positions, consent and stage handling. A full SceneInfo commit with an empty `_chain_registries` keeps the scene's chain.
- **List rows ≠ choice codes:** with a chain next the HUD's row 0 is "Next: <name>" (choice `LINE_NEXT` = 6) and the act lines sit one row lower. Only `Hud.cpp` (`RowOfChoice` / `ChoiceOfRow`) converts; Papyrus, `LastStage_Index` and `LastStage_OnMove` / `OnSelect` always use choice codes. A new line or path that passes a row to Papyrus picks the wrong act. Plan: [checkpoint-02.md](checkpoints/2026-11-11-chain/checkpoint-02.md).
- **P+ one-animation loop:** ResetScene to the playing scene is a no-op, so `LastStage_TrySwitch` steps back (`LastStage_Step(-1)`) instead.

## An ordered NPC said "I agree" but JEV had already picked; dialogue events come late (2026-11-10, not yet tested in game)

**Symptom:**
- After an order or a punishment, the target's spoken reply and the strategy decision (JEV) could disagree.

Log: `checkpoints/2026-11-10-features/logs/2026-11-10-09-17-47/`:
- `SkyrimNet_SexLab.log` L532-L550: `onPunishResult verb=order` (08:34:19.636), then `send ... trigger=ordered` 3 ms later, and the answer at 19.864.
- `SkyrimNet.log` L7385-L7398: Coralyn's reply generated at 08:34:21.674, inline thought registered at 21.679, dialogue committed at 21.680.
- The `dialogue` event callback for that reply only fired at 08:35:04 (mod log L558), together with `SpeechComplete`.

**Cause:**
- `RequestAnswer` sent the decision as soon as the order was narrated, before the LLM had replied.
- SkyrimNet's `dialogue` event (`PublicRegisterEventCallback`) fires when the speech **completes**, which can be 40 s+ after the reply is generated. `npc_thoughts` (inline `<internal_thought>`) registers when the reply is generated.

**Fix:**
- Asked / ordered / punished decisions wait for the target's next `npc_thoughts` event (+1 s settle), with a 20 s timeout, then send their own query in place of the reply's dialogue decision (`StrategyDecision::Tick`, `g_awaiting`). `latest_thought` is ranked first in `minigame_strategy.prompt`.
- Don't use a dialogue event as "the reply just happened": it may belong to an earlier line.

**Follow-up (2026-11-10, second test, not yet tested in game):** waiting for the reply worked, but the 9-option re-pick still missed.
Log: `checkpoints/2026-11-10-features/logs/2026-11-10-10-02-07/`.
- The reply **is** in the decision's timeline at release. The response is committed when it is generated (`SkyrimNet.log` L13399: the timeline ends with "Coralyn said: … I will do no such thing"). Stale context was not the cause.
- `AskOrderNarrated` never passed `requestKey` as `orderKey`. Plain ask / order decisions went out with `ordered_key = ""`, and an "obeys" answer still faced the confidence floor.
- The 9-way classifier gave weak or contrary picks (`passive p=0.22`, `p=0.51`, "low confidence, kept current").
- **Fix:** a request with a key (ask, order, punish + order, punish for a refused request) now gets a binary `sexlab/minigame_comply` decision after the reply (`StrategyDecision::RequestComply` / `SendComply`). On comply the key is applied with no confidence floor. Only plain punishments still use `minigame_strategy`.
- **Cap (2026-11-10, verified in game 2026-11-11 for a DOM slave):** a target that refuses punishment after punishment never changes. `sexlab.minigame.max_serial_punishment_rejects` (default 3) counts LLM refusals in a row per target (`ActorState::punishRejects`, `NotePunishAnswer`; a DOM roll doesn't count). After N−1 refusals, the Nth punishment skips the decision (`ForcedGiveIn` → `GiveInLocked`, the same pick as `Submit`), and its narration ends "<name> switches to <choice>." First game test: a DOM slave (position 0) never gave in, counting to 8/3, because `ForcedGiveIn` excluded `dom`; DOM slaves are now included, and both functions share `PunishCapApplies`. Second test: 1/3, 2/3, then the 3rd punishment is obeyed (`gives in after 2 refused punishments -> mutual`), and the counter later resets to 0/3.
- Still open: the dialogue LLM firing `SexLab_AllowOrgasm` while the plain `dialogue` decision answers `passive p=0.51` (`SkyrimNet.log` L26007-L26034, mod log 09:36:48).

## The final-stage hold ran to its max; a partner's bar dropped; necro picked by name (2026-11-07, verified in game)

**Symptom:**
- The final stage (a victim scene's mid jump, and a consensual scene's end list) stayed up long after the drain and the narration ended: 30 s `(max)`, or until the user pressed select.
- Coralyn's bar fell to 0 at her orgasm instead of draining.
- A mid switch with `necro` suppressed played `FB_NecroFemDomCow`.

Log: `checkpoints/2026-11-06-review/logs/2026-11-07-15-31-46/SkyrimNet_SexLab.log`:
- L982 `Ending_Hold`, then L1039 `released … 30.76s (max)`;
- L2256 `Ending_Hold`, then L2314 `LastStage_Commit … deadline:False` (user key; the list was frozen by `ending_holding`);
- L2225–2227: Coralyn's orgasm before Bob's group join;
- L1041 the necro switch.

**Cause:**
- `Ending_Poll` released on the response mark (`ResponseDoneSince`), which didn't fire here (it did on 14:38), and it never looked at the drain.
- `StartOrgasmHold` only held the stage primary.
- The SLAL tags of `FB_NecroFemDomCow` / `FB_BoundFemCowGirl` don't name the act, so the derived tags missed them.

**Fix:**
- Release 2 s after `FinalStageRemaining` reaches 0, once nothing is queued or playing (`NarrationIdle` + `GetSpeechQueueSize`). A timed list then commits at once (`ending_released_drained`).
- Every orgasm below the final stage drains and holds the stage.
- `necro` / `restrained` also match whole name words.

**Traps:** a release condition must not depend only on pairing a speech event to a narration. Per-sentence `SpeechStarted` / `SpeechComplete` ordering is not guaranteed; the debug lines `NarrationTiming: started/complete` show it. `OrgasmHoldSpeaking` still uses `DoneSinceMostRecentStarted` (bounded by `hold_max`).

## The victim's orgasm sent the stage back before the narration (2026-11-07, built, untested in game)

**Symptom:** in a femdom victim scene, Bob (the victim) was the stage primary of the new animation. He orgasmed at 4/5, and the stage fell to 1 1.7 s later, while his orgasm narration was still coming.

Log: `checkpoints/2026-11-06-review/logs/2026-11-07-15-04-38/SkyrimNet_SexLab.log` L1132–1153 (`orgasm 0x14`, then L1146 `stage follows 0x14 enjoyment=0.6 … 4 -> 1/5`). Again at L1497–1498, in the same tick.

**Cause:** `NotePrimaryFinished` skips victim scenes, and `NoteLeadMidFinish` / `NoteEndReached` cover only the ending lead. Any other primary's orgasm reset the bar with nothing holding the stage.

**Fix:** `StartOrgasmHold` uses the Num 4 drain (`afterglowFree`): the bar drains at the afterglow rate while `StageFollowPrimary` waits. At 0 it also waits for the narration's speech to finish (`OrgasmHoldSpeaking`).

**Traps:** any new orgasm path in a stage-by-enjoyment scene must decide who holds the stage. A bare `enjoyment = 0` sends it back within `kStageBackMinSecs`.

## Mid-scene switch before the drain; Num 4 at the jump ended the scene (2026-11-07, built, untested in game)

**Symptom:**
- A victim scene's lead orgasm below the target jumped to the final stage, then a new animation started 1.7 s later with the bar zeroed. The pick was a necro animation for a living cast.
- Num 4 pressed 1.4 s after the jump to the final stage left the list, but the stage stayed final, the list reopened and the scene ended 3 s later.

Log: `checkpoints/2026-11-06-review/logs/2026-11-07-14-48-39/SkyrimNet_SexLab.log`:
- L2300 `mid scene` 14:23:31.65, then `WebUI_SwitchToRegistry ... FB_NecroFemDomCow` 14:23:33.3;
- L3314 `LeaveLastStage`, `TM_StagePrev stage 5 -> 5`, then `status:Frozen` at 14:29:39.9.

**Cause:**
- `Ending_MidPoll` treated "engine not in its last stage" as drained. The Papyrus stage reaches the final one before the engine's `SetStage` does.
- SexLab 1.6x ignores `GoToStage` during its final-stage `OrgasmStart`, and `LastStage_Close` had already pulled the list's timer hold, so SexLab's final timer ran out.

**Fix:**
- Drained = `IsLastStage && FinalStageRemaining <= 0`, waiting while only `IsPrimaryFinished` is true.
- `Back_Arm` / `Back_Poll` re-hold the timer and retry the move for 5 s.
- AnimDB suppresses the new derived `necro` tag for a cast with nobody dead.

**Traps:**
- After a `GoToStage` on 1.6x, check `thread.Stage`: a move can be dropped silently.
- Never release a final-stage timer hold before the stage has actually moved.

## Victim scene end state stayed on the second-to-last stage (2026-11-07, built, untested in game)

**Symptom:** in every victim scene with stages following enjoyment, the end list ran on stage 4/5. The animation and HUD never showed the final stage. A lead orgasm below the target (target 2) sent the stage straight back to 1, with no drain. Log: `checkpoints/2026-11-06-review/logs/2026-11-07-14-04-53/SkyrimNet_SexLab.log` L517 / L1275 / L4059 / L4947 `Ending_EndState … at stage 4/5`, with no `Ending_ToFinal`; L941–954 orgasm, then `4 -> 1/5`, then `orgasms:1/2`.

**Cause:** `Ending_EndState` was written to hold the current stage ("no final-stage jump"). `NotePrimaryFinished` skips victim scenes, so nothing stopped `StageFollowPrimary` from following the lead's reset bar after an orgasm below the target.

**Fix:** `Ending_EndState` calls `Ending_ToFinal` before the list. `NoteLeadMidFinish` sets `primaryFinished` for the lead below its target. The Scene's `ending_mid` goes to the final stage, waits for the drain (`Ending_MidPoll`), then switches to a random animation with the creator's tags.

**Traps:**
- `endHold` and `primaryFinished` both put the engine in the last stage (`InLastStage`), but only `primaryFinished` waits for the final stage. Use `endHold` for "stop here", and `primaryFinished` for "go to the final stage and drain there".
- `SetStage`'s stage spike used to add +5 to a draining bar on the jump. It now skips `afterglow` actors.

## Victim scene: the aggressor at 100 waited for the stage cap (2026-11-07, built, untested in game)

**Symptom:** with stages following enjoyment, a victim scene's aggressor sat at 100 (or was pulled back to 98.3 again and again) on the second-to-last stage until the stage hold cap ran out. The victim, not the aggressor, punished. Log: `checkpoints/2026-11-06-review/logs/2026-11-07-10-07-19/SkyrimNet_SexLab.log`: L525 Frandar at 100, L539–543 `stage hold expired, gate` 69 s later; L1316–1350 Coralyn 100 → 98.3; L1290 `0xff000f16 punishes 0x29000d95` (victim punishes aggressor).

**Cause:** three checks keyed on the wrong scene flag or actor:
- The penultimate gate's stage-by-enjoyment branch skips a primary at the top in a `VictimScene` (the lead's target ends the scene), and the victim-hold branch that watches aggressors at 100 is never reached: `VictimHoldScene()` returns false whenever stages follow enjoyment.
- The `gateHeld` 98 cap exempted aggressors only under `victimHold`, so a non-primary aggressor could never reach 100.
- `StagePunish` always made the stage primary the punisher, and the primary can be the victim (male first).

**Fix:** a `victimScene` flag beside `victimHold`: the gate fires for an expected aggressor at 100 and the cap spares those aggressors. In a victim scene an aggressor punishes a victim. With no strategy decision (AI off) the punished NPC falls back to Focused on the punisher (`NoDecisionFallback`).

**Traps:**
- `VictimHoldScene` and `VictimScene` are different: the first is the timer-mode hold only. Check both when a rule is about victims.
- The stage primary is about the animation's arousal, not the scene's roles; don't use it as "who acts".

## Victim hold clock counted menu time (2026-11-07, built, untested in game)

**Symptom:** a held stage gave up after "77 s" with only about 14 s of play; the stuck-stage punishment never came in the same scene. Log: same file, L396→L397, L533→L534, L1350→L1359: about 65 s gaps with only SkyrimNet's HTTP thread logging (game paused in a menu).

**Cause:** `Victim_Poll` measured `GetCurrentRealTime() - victim_hold_started`. Real time runs in menus, but Papyrus updates (and the engine's `stageElapsed`) don't.

**Fix:** `Victim_HeldTick` adds the step between polls, capped at 2 s (polls run every 1 s), so a menu adds at most 2 s. A negative step (save/load resets the clock) adds nothing, which removed the old negative-time branches.

**Trap:** any Papyrus deadline built on `GetCurrentRealTime` counts menu time; cap the per-poll step or freeze it in menu mode (`Menu_FreezeDeadlines`).

## Skyrim VR: the WebUI opens with a controller chord (2026-11-07, built, untested in a headset)

The DLL is already SE+AE+VR (MinLL/CommonLibVR, below). Magelight places the views on VR (panel lazy-follow, HUD head-locked) and drives the laser by itself (`extern/MagelightUI/docs/VR_PRESENTER.md`). Under PrismaUI there is no VR UI.

- **Opening needs a controller chord.** The menu hotkey is a keyboard key. `UiEngine::BindVrChord` → `BindVRHotkeyCallback` on the webui view (host 0.21.0+, below our 0.30.1 floor), bound only when `QueryCapability("vr") == 1`. Settings `sexlab.editor.vr_button` / `vr_modifier` / `vr_hand` (Grip + A; SkyrimNet_Leashed's panel uses Grip + Stick click), active while `hotkey_enabled` is on. Config can apply before the view exists, so `WebUI_SetMenuVrChord` stores the settings and WebUI init binds them again. B / Y is Magelight's built-in close, so `menu` is not offered. While the view has focus, only its own chord fires (to close).
- **The chord callback runs on the present thread.** It only `PostGameTask`s the body. The body runs inside an SKSE task, so `AddTask` from there is safe.
- **`AddTask` from a main-thread entry point can hang on VR.** SKSE VR drains its task queue on game job threads while holding the queue lock, so an input sink or Papyrus native that calls `AddTask` can wait on a job that waits for the frame (`MagelightUI_API.h` threading contract). `TaskPost::FromEntryPoint` posts from a thread of our own on VR. Only the input-sink UI paths use it so far (`Call_ProcessHotkey`, `Hud::DispatchMenuKey`). The ~60 other `AddTask` sites are an open audit (SkyrimNet_Leashed `checkpoints/2026-11-07-vr-support/`).
- **The main view keeps the text-entry gate** (no `kUIModeFlagNoTextEntry`): it has text fields (Edit Stage Description), and VR's keyboard handles them.
- `Hud.cpp` already uses `CrosshairPickData::GetActiveTarget()`. Don't read its members: the cross-runtime build lays it out with VR's per-device arrays, which are wrong on SE / AE.

## Num 4 in the last stage switched to timers (2026-11-07, built, untested in game)

**Symptom:** after the main actor's orgasm took the scene to its final stage, Num 4 went back one stage on timers (`stages on timers`) instead of leaving the last stage with stages following enjoyment. Log: `checkpoints/2026-11-06-review/logs/2026-11-07-09-19-02/SkyrimNet_SexLab.log`: L2428 `last stage at 5/5`, L2441 Num 4 1.3 s later, L2447 `stages on timers`, L2448 `TM_StagePrev stage 5 -> 4`.

**Cause:** `LastStage_Active` was only true once the end list was up (`list_phase != 0`) or in a victim end state. The engine enters the last stage at the orgasm, but `LastStage_Consider` runs at the end of `StageStart`, seconds later. A key pressed in between took the old `StageStep` path (`Ending_LeaveFinal` → `StageManual_TakeOver`).

**Fix:** native `IsLastStage(sid)`; `LastStage_Active` is true while the engine is in the last stage. Num 4 now also keeps the afterglow draining (`LeaveLastStage` sets `afterglowFree`, before `LastStage_Close`) and moves to the stage for the primary's bar; the stages follow the drain down.

**Traps:**
- Papyrus state that trails the engine (`list_phase`) must not gate keys; ask the engine.
- `LastStage_Close` calls `SetEndHold(false)`, which zeros the afterglow: call `LeaveLastStage` first.
- `StageFollowPrimary` never moves off the final stage (and not while `gateDone` from N−1 on), so leaving it needs an explicit stage move.

## Victim scene stalled minutes per stage after an end-list switch (2026-11-07, built, untested in game)

**Symptom:** an NPC-only victim scene (Coralyn victim, the guard aggressor). After the end list picked a new animation, every stage waited 78–105 s, and the guard sat at 100 enjoyment on the second-to-last stage without orgasming. Log: `checkpoints/2026-11-06-review/logs/2026-11-07-09-19-02/SkyrimNet_SexLab.log`: L4415 `ending lead 0x29000d95 target 2`, then `Victim_Poll ... no orgasm after 104.9s` / `92.3s` / `78.8s`; the guard reached 100 at 09:06:41.

**Cause:** the first animation (cunnilingus) defaulted the guard to no orgasm, so `Ending_PickLead` fell back to the victim. The switch's animation made him orgasm-expected: he became the stage primary and `VictimScene` turned true. In a victim scene the gate ignores a primary at the top (the lead's target ends it), and the lead was still the victim, so nothing ended the stage but the `StageHoldCap`. `Ending_RollTarget` only moved a lead that had 0 orgasms and was no longer expected.

**Fix:** `Ending_RollTarget` (every `StageStart`) moves the lead from a victim to an aggressor who became expected, with target = their count + 1.

**Traps:**
- Orgasm expectations change on every animation (position defaults reseed unless locked). Anything chosen from them at scene start (lead, primary) must be re-checked on an animation change.

## Victim end list came after the stage had dropped to 1 (2026-11-07, built, untested in game)

**Symptom:** a victim scene with stages following enjoyment. The aggressor (also the primary) orgasmed at stage 4, the stage went back to 1, and only then did the end list appear, on stage 1. Log: `checkpoints/2026-11-06-review/logs/2026-11-07-08-14-17/SkyrimNet_SexLab.log`: L488 `stage follows 0x14 enjoyment=0.0 ... 4 -> 1/5`; L508-509 `Ending_EndState` and `end hold true at stage 4/5`, 2.3 s later.

**Cause:** the end hold was set by Papyrus (`Ending_Check` → `Ending_EndState` → `SetEndHold`), which runs after the orgasm group is dispatched. `Fire` had already reset enjoyment to 0, and the next tick's `StageFollowPrimary` sent the stage back. A victim scene never sets `primaryFinished`, so nothing in the engine held the stage.

**Fix:** the engine sets `endHold` itself in `Fire` (`NoteEndReached`) when the ending lead reaches `endingTarget`. `Ending_Check` releases a hold the Scene doesn't take. The orgasming actor's bar also no longer drops to 0 in the last stage: it decays over the final stage's timer (afterglow). See docs/developers/orgasm-engine.md "Last stage (afterglow)".

**Traps:**
- Any hold that must stop a stage move caused by an orgasm has to be set under `g_lock` in the same tick as the orgasm, never from Papyrus.
- `NoteExternalOrgasm` must not set the hold: no `Ending_Check` follows that path, so nothing would release it.
- The engine's `endingTarget` is a copy: re-send it (`Engine_SetEndingTarget`) whenever the Scene changes `ending_target` or `ending_done` (`Ending_Rearm`, `Ending_EndState`, `LastStage_SwitchFailed`).

## Crash after every SexLab P+ scene on P+ 2.15; P+ 2.17+ now required (2026-11-06, built, untested in game)

**Symptom:** the game crashes as a SexLab scene ends, every time. Crash log: `EXCEPTION_ACCESS_VIOLATION` at `SkyrimSE.exe+0ADA8D7` (`mov rcx, [rax+0x10]`) in the player's `hkbStateMachine "RootBehaviorGraph"`. The Papyrus stack is `Debug.SendAnimationEvent` ← `sslActorAlias.SendDefaultAnimEvent` ← `UnlockActor` ← `Clear` ← `OnRequestClear`. Papyrus.0.log is full of `Method PauseTimer not found on sslthreadcontroller`, plus `GetLegacyStageNum` and `GetLegacyStagesCount`. Our log shows `SexLab version:34537568` (0x020F0060 = P+ 2.15). The last line before the crash is `Ending_Watch ... P+ final stage done ... ending the animation ... stage:4/3`. Logs: `checkpoints/2026-11-06-crash/logs/2026-11-06-08-12-17/`.

**Cause:** `sslThreadModel.PauseTimer` / `GetLegacyStageNum` / `GetLegacyStagesCount` exist only from P+ 2.17 (not in 2.12 or 2.15). Without `PauseTimer`, none of our holds hold, so P+ ran its final stage out on its own timer (stage 4 of a 3-node path). Our `Ending_Watch` still believed it owned the stage and called `EndAnimation()` while P+ was already moving on. The alias teardown that followed crashed in the player's behavior graph (`OrgasmEnd` in Papyrus.0.log comes from inside that `EndAnimation`).

**Fix:** require P+ 2.17+. `Utilities.IsSexLabPPlusSupported()` checks plugin version >= `PPlusMinVersion()` (0x02110000). Below it: a MessageBox at load (`Scene_Manager.Setup`), `Timer_SyncHold` is a no-op, `Ending_Hold` / the last-stage list never arm, and neither `Ending_Watch` nor the `PPlus_StageStart` backstops call `EndAnimation`, so P+ ends its own scenes. `AnimDb.ThreadStageNum` / `ThreadStageCount` fall back to `thread.Stage` capped at `GetNumStages`. See docs/developers/sexlab-pplus.md "Minimum version".

**Traps:**
- On P+ 2.12–2.16, never call a bridge function that is missing from the old P+ sources (`C:\Skyrim\dev\mods\SexLab Framework PPLUS - V2.12.0 - 1.6.1170`). Papyrus only logs an error, but anything that depends on the call's effect then works on a false premise.
- Never `EndAnimation` a P+ thread that this mod cannot hold: P+ may be ending or restarting it at the same moment.
- Every `EndAnimation` caller needs the gate, not only the ending ones: `Engine_EndStalled` (stall end, via `LastStage_Stop`) was missed at first. `grep EndAnimation\(` when adding one.

## Orgasm engine co-save no longer restores scenes (2026-11-06, built, untested in game)

**Symptom (from review, not seen in a log):** a scene started within 10 s of a load could pick up a dead scene's enjoyment, gate and orgasm counts and skip its opening strategy decision.

**Cause:** `OrgasmEngine::Load` put every saved scene back in `g_scenes` and set `decisionsStarted`. SexLab ends every scene on load, so those scenes only lived until the 10 s stale drop; a new scene with the same (recycled) thread id and actors was treated as a resume by `BeginScene`.

**Fix:** `Load` reads the record and drops the scenes; only sticky auto play is kept.

**Traps:**
- Same rule as `ActorLocker`: nothing scene-scoped may be restored from the co-save. Keep writing the record (layout v9) or bump `kRecordVersion` if fields change.

## Last-stage switch ran to its final stage with no orgasm (2026-11-05, built, untested in game)

**Symptom:** after the player's orgasm, the last-stage list picked a new animation (`B_B_ASide` → `B_B_CMiss`). The new animation reached 5/5 with nobody at 100. There was no `Victim_Hold` line in it, and each stage logged `not moved by enjoyment: floor`. Just before the switch: a second `gate 0x14 enjoyment=10.8 pass=true`, 11 s after the first orgasm.

**Cause:** the primary's engine orgasm never set `gateDone`, so the gate on reaching the final stage fired the primary again. That orgasm landed during the switch. `Ending_Check` counted it against the new animation and sent `GoToStage 1 -> 5`, which SexLab dropped mid-change. `ending_done` stayed true on stage 1, `Victim_StageStart` held nothing, and SexLab's own timers ended the animation.

**Fix:** `NotePrimaryFinished` sets `gateDone`. `Ending_StageStart` re-arms the ending when a new animation starts below its last stage with `ending_done` set.

**Traps:**
- The re-arm must clear `ending_holding` / `list_held_timer` before `Ending_Rearm`: its `LastStage_ReleaseTimer` pull-back would otherwise land on the new animation's fresh timer and end stage 1 at once.
- Any `GoToStage` sent while the thread is `Advancing` (animation change) can be lost. Don't treat a flag set next to it as proof the stage moved.

## F/F position 1 not expected: victim drove stages, nobody orgasmed (2026-11-03, built, untested in game)

**Symptom:** `B_B_LesDoubleD2`, Coralyn (victim, position 0), Skadi (aggressor, position 1): stages followed the victim, nobody orgasmed, and the scene still reached the final stage. Log: `orgasm expected false` for the aggressor, then `gate skips` for both (`expected=false`, `teased=true`).

**Cause:** with no `orgasm_expected` in the file, `InferOrgasmExpected` only expected position 1 with a penis, so `PrimaryOf` skipped a female aggressor there. The aggressor's own deny then blocked the victim. It shows up in the Description Editor as `no_orgasm` on position 1, which looks like a user choice.

**Fix:** a female position is expected with `doubledildo`, `tribbing` or `scissoring`. One-sided lesbian animations (such as `B_B_LYFingMiss`) deliberately stay position-0-only. Victims rank last in `PrimaryOf`.

**Traps:**
- Changing the inference alone doesn't reach existing users: `PushAnim` skips unchanged rows and a load doesn't re-sync. `ReinferMutualRowsLocked` in `Open` handles this rule; a future rule change needs the same.
- `StallCheck` must compare against a high-water mark: an edge cycle (100 → 99.93 → 100) counts as rising otherwise. A climb back after a calm doesn't count until it passes the old high.
- The stall (30 s) comes before the 60 s `StageHoldCap`, so it can end a scene before the cap's gate would pass an aggressor outright.

## Punishment rarely changed strategy: no named target, confidence gate (2026-11-03, built, untested in game)

- **Symptom:** the `trigger=punished` decision seldom changes strategy. 13 answers across 5 older log snapshots: 4 changed, 5 wanted a change but scored p=0.25 to 0.52 under `decision_min_confidence` (0.6) and were logged `low confidence, kept current`, 4 kept the current option. Also seen on the current build (2026-11-03 22:53): the player punished Skadi for her current strategy, and the answer `focused_p2 p=0.49` was dropped the same way.
- **Likely cause:** the prompt only said "changing it may make it stop", so the model had no specific option to move to. Its probability spread over the options, and the gate then dropped the changes it did pick.
- **Fix:** when the punish reason is the current strategy, the panel orders a specific strategy (`order` → `ordered_key`). Picking the ordered key skips the gate. Punishments without an order (other reasons, auto play, NPCs, the action) keep the gate and can still fail to change strategy.
- **Rule kept:** Punish still sets no engine state by itself, and the LLM still decides. The only forced change remains Submit above 80% torture.

## Gate pass looked like no orgasm: stage waited for a voice, Global AI off (2026-11-03, fixed, untested in game)

- **Symptom:** NPC-only scene, primary at 100, stage stuck for over 20 s with no orgasm. Reported as a position-0 / two-female problem. It wasn't: Coralyn had `no_orgasm: 1`, so position 0 was the correct primary. Log: `gate ... pass=true`, then `no gate voice after 21.6s`.
- **Cause:** a gate pass only starts the rush, and `Fire` needs the final stage. The Scene held the second-to-last stage for the narration's voice, and the Global AI hotkey was off (SkyrimNet.log `Global AI toggled: disabled`), so no voice could come. Scenes with the player in them have no gate, so they looked fine in the same session.
- **Fix:** a gate pass goes to the final stage at once. The bar flashes from the pass until 2 s into the voice (`sexlab.ending.gate_wait_max` caps the wait for it).
- **Reading Global AI:** SkyrimNet has no getter, but `SkyrimNetApi.GetConfigBool("Game", "general.globalAIEnabled", true)` reads its config (`Utilities.GlobalAIEnabled()`). Not yet confirmed in game that this returns the live value: the hotkey doesn't rewrite `SkyrimNet.yaml`. C++ can't read it (`PublicGetPluginConfigValue` only reaches `Plugin_*`), so the AnimEngine dialogue hold runs to its cap with AI off.
- **Do not** use `Victim_Release` before the `GoToStage` here: `GoToStage` resets the timer, and the pull-back could turn the stage by itself. Use `Victim_Drop`.

## Last-stage choice list (2026-11-01, built, untested in game)

**Design:** [checkpoints/last-stage-options/checkpoint-03.md](checkpoints/last-stage-options/checkpoint-03.md). Input and hold fixes: [checkpoint-04.md](checkpoints/last-stage-options/checkpoint-04.md). Select keys, editor, deadline: [checkpoint-05.md](checkpoints/last-stage-options/checkpoint-05.md).

- **W/S/Enter did nothing (fixed, untested):** `KeyHandler::ProcessEvent` never read `_listKeys` or `_listActive`, so the bindings from `BindListKeys` were never used. List keys now run first, and they work with every HUD group off.
- **Scene ended with a switch line selected (legacy; fixed, untested):** `LastStage_Hold` adds no timer hold while `ending_holding` is true, and `Ending_Poll`'s release pulled the only hold, so SexLab's own stage timer ended the scene before `list_deadline`. On release, the list now takes over that hold (`list_held_timer`). A scene paused at the moment of release is not covered.
- **Description Editor never opened (fixed, untested):** `DispatchAnimationMenuExportState` passed a `TESForm*` to `WebUI_ExportAnimationMenuState(sslThreadController)`. Papyrus rejected it (`received incompatible arguments! Received types (sslthreadcontroller)`, with an empty stack), so the only sign in the mod log was `dispatched` with no `WebUI Show` after it. The dispatch now passes no arguments. Do not pass a C++ `TESForm*` to a script-typed Papyrus parameter in `DispatchMethodCall`.
- **Space ended the scene (fixed, untested):** Space is SexLab's Advance key. On the final stage `AdvanceStage` → `GoToStage(Stage + 1)` → `EndAnimation`, with no trace of ours and `status:Frozen` in `AnimationEnd`. While the list is up, Advance and the HUD next key select. During the JEV wait (list not shown yet), Advance still ends the scene.
- **Deadline repeated forever (fixed, untested):** a deadline commit that opened the editor left `list_running` true, so each poll committed again. The deadline now always random-picks or stops; only a key press opens the editor. Check for a repeated commit if `LastStage_Commit` gains another path that leaves the list up.

- On the final stage the scene holds, asks a non-player (JEV prompt `sexlab/last_stage`, not the strategy `RequestAnswer` route), then shows Stop / Cuddle / vaginal / oral / anal beside the HUD. Num - / Num + move, Enter / HUD next / SexLab Advance select, and the deadline selects the current line. No orgasm is required. Cuddle and other nonsexual animations do this too.
- **List keys share the style keys:** up / down are the `slower` / `faster` bindings, not separate ones (Num - / Num + when unset). List keys run first in `KeyHandler::ProcessEvent`, so a press can't reach `OnSpeed`, and the HUD dims the style cells. Auto play doesn't go through `KeyHandler`, so `Hud::PressKey` blocks `slower` / `faster` itself while the list is open. W / S are no longer used.
- **Who sees it:** the player is in the scene, or is driving someone in it. NPC-only scenes still hold and apply the line, with no list. A count on the player (`skyrimnet_sexlab_npc_only_laststage`) allows three of those; the fourth and later stop with no JEV. Player scenes do not increment it. Taking control during counts 1–3 shows the list. The count is once per scene (`list_counted`, cleared in `AnimationEnd`, not in `LastStage_Close`).
- **Caller:** a non-player only. Aggressors (`!thread.IsVictim`) outrank victims; the highest `Positions` index breaks ties. The player is never the caller. No non-player, or a failed answer: Stop, then the list if the player can see it.
- **Switch lines** open at the primary's enjoyment stage. `LastStage_ArmSwitch` clears `ending_done` and, when the lead is already at the orgasm target, raises `ending_target` to that count + 1, so `Ending_Check` does not jump the new animation to its final stage. It does not call `StageManual_TakeOver`. `list_switching` makes `LastStage_Consider` a no-op for the nested `StageStart`.
- **Ask before a player scene** is `sexlab.start.ask_player` (select: `always` default, `never for rape`, `never`; dashboard category **Animation Selection**). It gates only the LLM-action Yes/No in `Scene_Creator.SelectAnimations` (`SkipAskPlayer`). "Rape" means `num_victims > 0`, whoever the victim is. A skip counts as Yes: Scene Creator when `Scene_Creator.PlayerSelectorOn(num_victims)` allows it, else a tag/random pick. Only the Scene Creator's Start starts a scene: Escape (`cancel`) or Close releases, asked or not (an unreleased build started the default pick after a skipped ask; reverted at the user's request). TargetMenu starts never ask.
- **Animation Selector settings** are select `sexlab.tags.player_mode` (`always` default / `never for rape` / `never`; read through the global `Scene_Creator.PlayerSelectorOn(victims)`; unset falls back to the pre-0.37.7 bool `sexlab.tags.player`, true = always, false = never) and bool `sexlab.tags.nonplayer` (default off), dashboard category **Animation Selection**. `never for rape` closes the selector when `num_victims > 0`. C++ `ArmSceneSelector` cannot see victims, so it arms Open for anything but `never` and Papyrus `SelectAnimations` drops `force_open_selector` to random. Scene start and this list both read them. The old `sexlab.tagEdit.playerDialogs` / `nonPlayerDialogs` names are not these toggles. `Action_Stop`'s "will you allow it?" prompt still reads `sexlab.tagEdit.playerDialogs`. Toggle on opens the Description Editor with explicit tags on a key press (the active-mode filter skips `_setting`). Toggle off, or the deadline, is a random AnimDB match. **NPC-only switches are always random**, even when `sexlab.tags.nonplayer` is on: nobody can operate the editor.
- **AnimEngine** has no list. Stop only. The HUD end key still stops the scene.
- **Never suppress `foreplay` or `leadin` in an affection filter:** the two are one synonym cluster, and every non-sexual affection animation in this install has `foreplay`. With them suppressed, Cuddle matched 0 of 572 two-actor human animations: the editor opened empty, and the deadline's random pick had nothing to play. Without them, 16 match (15 for a male + female cast).
- **Cuddle query:** `_setting` `nonsexual` plus suppress `sexual`, `spanking`, `aggressive`. Vaginal and anal are must-tags. Oral is any of `oral` / `blowjob` / `cunnilingus` (`_any_tags`, not `_require_all`: Papyrus ints break that parser).
- **`showPanel` does not force a panel:** `showPanel('description_editor_panel')` only asks for the Scene view, and C++ picks Description Editor or Scene Creator from `Target_Current`. With no target (`ClearTargetMenuSession`), you get the Scene Creator. Set the target first, then call `WebUI_AfterTargetOpen` to sync the pulldown, which otherwise keeps its last actor.
- **Editor Apply counts as a manual stage move:** `ApplyWebUICommit` calls `StageManual_TakeOver` when the editor's stage differs from the thread's, which it does in the same commit as an animation switch. Anything cleared per animation has to be cleared after that, so it happens on the registry change in `Engine_SetStageInputs`, and in `OrgasmEngine::SetStageInputs` for `stageEnjoymentOff` and `primaryFinished`.
- **Don't use `Victim_Drop` or `TogglePause` for a mode change without checking the timer:** `Victim_Drop` assumes `GoToStage` reset the timer, so with no stage move use `Victim_Release`, or the stage hangs. `TogglePause`'s resume pulls the timer back, so after an animation change clear the flags instead, or the pull-back can land on the fresh timer.
- **Leaving the final stage by hand needs a re-arm:** `ending_done`, `ending_holding` and the engine's `primaryFinished` all outlive a step back. A live `ending_holding` re-holds the stage stepped back to, and the other two block stage moves. `Ending_LeaveFinal` runs before `GoToStage` so its pull-back lands on the old timer.
- **The deadline can race the editor's Apply (open, not fixed):** one log has `LastStage_Commit deadline:TRUE switch` picking `ArrokLegUp` about 0.3 s before the editor's `fdRCowgirl`, and both switches ran. The player's pick won only because it ran last. `list_switching` isn't set until `LastStage_ArmSwitch`, after the overlay has closed.
- **A switch can outlast the list's deadline:** `WebUI_SwitchToRegistry` took about 6.6 s in one log, and `LastStage_OnSwitched` runs only at its end, so `list_phase` stays 2 during the switch. `LastStage_Commit` returns on `list_switching`. Without that, the deadline can call `EndAnimation`, which sets `Stage = StageCount`: the log then shows stage 4/4 with no `StageStart` for it.

## Stage by enjoyment: traps when stages wait for enjoyment (2026-11-01, built, untested in game)

**Design:** [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#stage-by-enjoyment).

- **Together would deadlock.** `SceneProgress` stops at each stage boundary, so enjoyment can't cross into the next band while the stage waits for it. This mode uses an animation-wide clock.
- **Orgasm resets enjoyment to 0.** Without `primaryFinished`, the back rule sends the stage to 1 in the moment before the Scene jumps to the final stage.
- **Never `Victim_Release` after a `GoToStage`.** The move already reset the timer, so the release subtracts `PAUSE_HOLD_SECONDS` from the new stage's fresh timer and it advances at once. Use `Victim_Drop` (`StageManual_TakeOver`).
- **A hold applied in `StageStart` survives on 1.6x, stage 1 included.** `sslThreadController` runs `Action("Animating")` (`FireAction` → `PlayStageAnimations` sets `StageTimer`) before `SendThreadEvent("StageStart")`. `thread.Timers` is empty only at the `AnimationStart` `Engine_BeginScene`.
- **`Engine_BeginScene` runs on every `StageStart`,** so per-position data sent from it follows position swaps.
- **On P+, `thread.GoToStage(stage + 1)` can open the player's branch menu at a fork.** Automatic moves use `SkipTo(pplus_path[thread.Stage])`.
- **A DOM slave primary needs its own exemptions (2026-11-09, built, untested in game).** With no other actor expected to orgasm, the stages follow the slave's DOM level. Without guards, `StagePunish` has the slave punish its owner for a stuck stage, and `StallCheck` ends an NPC-only scene after 30 s, because the level sits still and the check skips DOM actors. `stage_hold_max` still moves a stuck stage on, so the final stage can come while orgasm is impossible.

## Magelight ignored the Dashboard UI scale (2026-11-01, fixed, untested in game)

- **Symptom:** Changing `ui_scale` in the SkyrimNet dashboard has no effect on the overlay or HUD under Magelight. No visible error: the `catch` in `loadDashboardUiScale` keeps the current scale. `Magelight.log` has `Refused to connect to http://localhost:8080/config?api=get&name=Dashboard` for views 3 and 4.
- **Cause:** Magelight pages are file-only by default (host 0.30.0+), and this mod never opted in.
- **Fix:** `UiEngine::Init` calls `SetNetworkPolicy(g_mod, NetworkPolicy::LoopbackOnly)` right after `RegisterMod`. It must be the C++ call: this mod is plugin-owned, so Papyrus `SetNetworkPolicy` returns false. A policy change applies on a page's next load, so set it before creating views.
- **Unconfirmed:** Magelight's docs also say a page cannot `fetch()` its own files. `loadTagData` and `ssLoadSetting` in index.html do that. See the DOM repo's `checkpoints/magelight/checkpoint-02.md`.

## Magelight closed the WebUI on Escape; Aid panel shown beside Ask (2026-10-31, fixed, tested in game)

- **Symptom:** Open the Aid panel, press Esc, then open the Ask panel: the Aid panel is still on screen next to it.
- **Cause:** Under Magelight, Escape belongs to the host while the view holds UI mode. Magelight leaves UI mode and hides the view itself (`Magelight.log`: `Escape … -> to the page` then `SetUIMode(false) … 'index' of SkyrimNet_SexLab`), unless the page captured Escape. Game input is suspended in UI mode, so the C++ `KeyHandler` Escape hook (WebUI.cpp) never fires. `handleGlobalEscape()` never runs, and `#aid-panel` stays `display:block` in the hidden view. The next `openPunishPanel` shows both.
- **Fix:** index.html sends `magelight.send('__escapecapture', '1')` when `window.magelight` exists and routes a `keydown` Escape to `handleGlobalEscape()`. The C++ hook skips Escape while Magelight's UI mode is ours. `openPunishPanel` / `openAidPanel` also hide the other solo panels. PrismaUI (no `window.magelight`) keeps the C++ hook.
- **Do not** listen for Escape in the page under PrismaUI: the C++ hook already calls `handleGlobalEscape()`. If PrismaUI also passes the key to the page, it would run twice and close a pulldown and its panel in one press.

## AnimEngine scene: no erection, closed mouth, silent orgasm (2026-10-26, fixed, untested in game)

- **Symptom:** Skadi + Bob (`B_B_KneelBJ4`, AnimEngine). Bob's penis never got erect and missed Skadi's mouth. Bob's orgasm fired in the engine (`orgasm 0x14 source=engine`), but nothing showed or was narrated.
- **Cause:** SexLab's actor alias sends `SOSFastErect` once prepared, `SOSBend<sos>` on every stage sync, and `SOSFlaccid` at release (sslActorAlias.psc:611, 835, 1429). It also opens the mouth for `open_mouth` stages (L1825). AnimEngine replaced that alias and sent none of it. `AnimEngineOrgasm::Narration::OrgasmGroup` was a step-5 stub, and there was no SexLab `DoOrgasm` effect (sound, shake, cum).
- **Fix:** `EnterNode` queues `SOSFastErect` (first stage) and `SOSBend<n>` (SLAL `sos`, SLSB `schlong`) after each stage event, and calls the shell's `SetMouth` when `open_mouth` changes. `Unlock` sends `SOSFlaccid` and closes the mouth. On an orgasm, the shell's `OrgasmEffect` plays the sound and shake and applies cum. `OrgasmGroup` builds the orgasm DN (the orgasm-narration.md sentences and budget) and sends it via the shell's `NarrateOrgasm`.
- **Do not** send the `SexLabOrgasm` ModEvent from `OrgasmEffect`: `Scene_Manager.OrgasmIndividual` listens to it and would narrate the orgasm a second time.

## AnimEngine start overlapped a vanilla Scene and did not strip (2026-10-26, fixed, untested in game)

- **Symptom:** a creator start on Camilla + Lucan (`APFisting`, AnimEngine scene 1) began while they were mid-argument (their vanilla Scene). The walk started during their dialogue, and nobody undressed.
- **Cause:** AnimEngine's start went straight to Approach. It never checked `GetCurrentScene()` or a voice line still playing. SexLab doesn't stop game Scenes either. AnimEngine had no strip step at all; SexLab strips in its own thread (`sslActorAlias.Strip`), which AnimEngine replaces.
- **Fix:** a `Settle` phase waits for `HighProcessData::voiceTimer` to reach 0 (10 s cap), then `Scene.Stop()`s each actor's game Scene. `Begin` strips with `SexLab.StripActor`, and `Unlock` re-dresses with `UnstripActor`. See [anim-engine.md §4](docs/developers/anim-engine.md).

## SexLab P+ scene packs loaded by AnimDB; AnimEngine core (2026-10-25, built, untested in game)

- **What:** `SlsbLoader.cpp` reads `SKSE/SexLab/Registry/Source/*.slsb.json` (behind `anim_engine.slsb_registry`, default off), and `AnimEngine.cpp` plays AnimDB playback graphs (behind `anim_engine.enabled`). Both live in the developer-only `SKSE/Plugins/SkyrimNet_SexLab/sex-graph.json` (Sex Graph WebUI panel), never in the dashboard; `make release` strips the file, so releases always run on SexLab (AE: the Papyrus slot walk fills AnimDB). See [anim-engine.md](docs/developers/anim-engine.md).
- **P+ reads binary `.slr`, built from the `.slsb.json` project files.** Match the two by the `.slr` header `pack_name` (u8 at byte 8 = length), not by filename: `FunnyBizAmp.slr` ↔ `FunnyBiznessAmputee.slsb.json`. The `.slr` stores scene ids and events bare.
- **SLSB FNIS events carry the pack's `prefix_hash`:** the json says `Can_B_BoobJ_A1_S1`, the FNIS list says `xujsCan_B_BoobJ_A1_S1`. Without the prefix every lookup misses (13 659 / 13 659 offline).
- **SLSB `race` is a display name** (`Canine`, `Chaurus Hunter`), while P+ race keys are plural legacy keys (`Dogs`, `Draugrs`). Rows store the display name until in-game parity settles the mapping.
- **Stage tags differ per stage** (acts such as `vaginal`, `blowjob`; 1095 of 1212 scenes), so the row tags are the union over stages.
- **The 1212 SLSB conversion scenes have no branches.** Graph code is exercised by real P+ content only.
- **`SexLab_Builtin.json` is needed on AE:** the AE registry drops every non-SLAL row, so it is the only source of SexLab's 161 built-ins. It ships in `core` (`make release` copies `SKSE/`) and does nothing on P+.
- **`SheatheWeapon` is asynchronous.** It only starts the sheathe animation. `IsWeaponDrawn()` stays true through `kWantToSheathe` / `kSheathing`, and a placement or `IdleForceDefaultState` sent meanwhile cuts the sheathe off. Poll `ActorState::GetWeaponState() == kSheathed` before placing; AnimEngine's Sheathe phase does this, and so does P+ (`BeginPlayerSheatheWait`).
- **A global Papyrus script gets no `OnTranslationComplete`:** SexLab's Snap loop lives in its actor alias. AnimEngine re-sends the shell's `Hold` every second instead.
- **AnimEngine's DoNothing package has no condition.** SexLab's `SexLabDoNothing` only runs for actors in `SexLabAnimatingFaction`, which AnimEngine actors are not in, so our copy (`00081D`) drops the condition. The package override is saved by PapyrusUtil, so every exit path, including the load release, must go through the shell's `Unlock`.
- **A bare XMarker is a bad `SetVehicle` anchor.** `Skyrim.esm` 0x3B has no 3D. The player, placed in front of the NPC, kept sliding back to where they started (first AnimEngine test). SexLab anchors to a Furniture marker (`SexLabBaseMarker`, `WallLeanMarker.nif`) and waits for `Is3DLoaded`; AnimEngine now uses a copy of it (`00081E`).
- **Separate `DispatchStaticCall`s run on separate stacks and can interleave.** Lock and Place, dispatched one after the other, ran out of order with the stage events. Steps that must happen in order go in one shell function (`Begin`), and C++ waits for its return with an `IStackCallbackFunctor`.
- **TranslateTo pin cancels a turn (B_B_SKiss1 test: actors at the right distance, player turned the wrong way):** a new `TranslateTo` replaces the one still running. The first placement glided the player 47 units (0.24 s at 200 u/s) and about 180° (0.5 s at 360°/s). After 0.29 s the root-node `Place` found them within 2 units and started SexLab's hold pin (0.0001°/s), so they stayed turned part way. SexLab's Snap checks distance only, but SexLab hard-sets the angle at the start. Fix: `Begin` hard-sets (`Snap`), and `Place` / `Hold` check the angle (> 3°) before pinning.
- **Re-entering an FNIS sequence needs a sequence exit first. Fixed; verified in game (checkpoint 07: Back 2→1 and 3→2 land, after one retry).**
  - **Symptom (B_B_SKiss1 Previous test, checkpoint 06):** after Back from stage 2 to stage 1, both actors fell to the standing pose, overlapping. `NotifyAnimationGraph` refused S1 for both positions. Every later stage event was refused too, the Next sends and the timed stages alike. End still worked.
  - **Cause:** SLAL stages are an FNIS `s` line (S1) plus `+` lines (S2..Sn). Jump sent `IdleForceDefaultState` and then S1 0.2 s later, while the graph was still in, or leaving, that same sequence. Once the actor was in the default state outside the sequence, every `+` event was refused.
  - **Fix:** a Jump now sends `SexLabSequenceExit1` first. That is SexLab's dummy `s` sequence (`FNIS_SexLab_List.txt:8`), used the same way in `sslActorAlias.psc:855-862` RefreshActor. Then it sends the default state, S1, and Sn. When a stage event is refused, that position is entered again this way, up to 2 times, before the stage is marked unplayable.
  - **Follow-up (checkpoint 07):** the full re-entry snapped both actors into the standing idle, overlapping and facing forward, on every Back. Inside a sequence, a `+` event can be sent directly, backward too; SexLab's `sslActorAlias.psc:739-763` SendAnimation does this. Only S1 needs the exit, and the exit is enough on its own: `SexLabSequenceExit1` → 1 tick → S1, with no default state. Untested in game: whether S1 is accepted right after the exit. If it is refused, the full re-entry is the fallback.
  - **Follow-up (checkpoint 08):** in game, S1 after the exit was still refused, and the full re-entry snapped the actors as before. Each refusal came while the WebUI debug panel was focused and the game was paused; S1 was accepted only after Escape. A `+` event is accepted while paused, but S1 needs the graph to have entered the exit sequence first, and a paused graph does not update. AnimEngine now freezes its queue and stage timer while `UI::GameIsPaused()` (debug line `game paused; event queue frozen`). Untested in game.
  - **Follow-up (checkpoint 09):** the pause was not the cause. With the freeze working, S1 was still refused 0.1 s after the exit, outside any menu. The graph accepts an `s` S1 only from the default state. SexLab cannot blend back to stage 1 either: SendAnimation sends the default state, waits 0.1 s, then sends S1 (`sslActorAlias.psc:742-745`). A return to S1 now uses RefreshActor's timing: `SexLabSequenceExit1` + `AnimObjectUnequip` + `IdleForceDefaultState`, then S1 after 0.2 s. That is one short snap with no refused attempt. A seamless return would need our own FNIS behavior. `+` targets still blend. The pause freeze is kept for honest timers.
- **Walking into place needs no package:** `Actor.PathToReference` is latent and returns on arrival or failure. It must run before the DoNothing override is applied. SexLab instead walks to within 100 units of the center with a faction-rank travel package, then snaps the actor into place.

## SexLab's strip log is cumulative (2026-10-25, verified in game)

- **What:** `sslActorAlias.Strip` logs `Equipment: [...]` after `Equipment = MergeFormArray(Equipment, Stripped)`. A later strip lists every item stripped earlier in the scene, so a second line does not mean the items were still worn. Check `GetWornForm` instead.
- **Cost:** a 32-slot `GetWornForm` sweep in Papyrus took about 1.1 s per actor under scene-start load. Keep sweeps like that out of start paths.
- **Case:** `B_B_CStandA` looked unstripped with the scene registry on. An A/B in game (registry off, registry on, after an AnimEngine scene) showed `body:None` after the start strip each time.

## SLAL packs loaded by AnimDB, not SexLab (2026-10-25, verified in game)

- **What:** on SexLab AE, AnimDB reads `Data/SLAnims/json` and the FNIS lists itself (`SlalLoader.cpp`); the SexLab registry walk is gone. See [anim-engine.md](docs/developers/anim-engine.md).
- **SLAL json has no hkx paths.** The stage `id` is the FNIS event; the hkx comes from the pack's `FNIS_<pack>_List.txt`. Billyy events are `B_B_X_A1_S1` while the file is `B_X_A1_S1.hkx`, so never derive the file name from the event.
- **`strap_on`:** a missing key is false under SLAL (`JMap.getInt`), but SexLab's own `AddPositionStage` default is true, so the built-ins export writes every value.
- **FNIS `s` / `+` lines are one sequence:** a later stage event only plays after S1 was sent (SexLab's `SendAnimation` / `RefreshActor`).
- **The SexLab registry keeps stale anims in the save:** 43 Billyy furniture registrations had no json on disk anymore. The SLAL registry drops them.
- **Shared DB across MO2 profiles:** `animationdb.sql` lives in `overwrite`, so AE (SLAL loader, `source 2`) and P+ (Papyrus walk, or SLSB loader `source 3`) each take over the whole table when they sync.
- **In game (AE profile):** 31 packs, 1246 anims, 13 957 stages, 0 missing FNIS events, equal to the offline mirror; 43 stale rows dropped; reload skips the reparse; a legacy SexLab scene still runs on SLAL-sourced rows.
- **Penetration Physics only sees SexLab-thread scenes:** it scrapes `sslThreadModel`, and its API V1 is listener-only. Its tag files are keyed by animation **name**.

## Dialogue LLM and decision model at cross purposes (2026-10-24, removed)

- **Symptom:** Jev picked an NPC's strategy, and the dialogue LLM fired `SexLab_Arouse` / `SexLab_Calm` (×3) the other way.
- **Fix / rule:** the decision model is the only AI that moves mini-game enjoyment. The two YAMLs and `llm_multiplier` were removed. Do not add LLM actions that move enjoyment or pick a strategy.

## Take control muted the NPC's AI (2026-10-24, fixed, untested in game)

- **Symptom:** after take control of Skadi (solo scene, `SetPlayerDriven 0xfe04c83c true`), Ask / Order listed no strategies. Her stamina never moved, even after she agreed to `selfish`. The Punish panel had no "Skadi appears to …" reason, and the Ask / Order / Punish cell looked disabled.
- **Cause:** `AiDriven` was `!playerDriven` for NPCs, so every strategy gate (presses, decisions, request list, punish reason) skipped the controlled NPC. The HUD punish cell asked `GetPunishInfo(acting NPC)`, which has no target in a solo scene.
- **Fix / rule:** the player joining a scene is not the player replacing the NPC. `AiDriven` is always true for NPCs, and `playerDriven` only marks the HUD anchor (`PunisherScene`, `PlayerScene`). The punish cell uses `GetPunishInfo(player)`. A first attempt (`Decides(st, request)`: answers stored, played after hand-back) was dropped because the user expects the NPC to keep playing.

## Punished slave never changed strategy; timeline always empty (2026-10-24, fixed, untested in game)

- **Symptom:** Bob punished DOM slave Skadi twice "because Skadi appears to be resisting giving Bob pleasure …"; each `trigger=punished` decision kept `deny_p2` (p=0.80). Only an order changed it. SkyrimNet.log: `Set context var 'timeline' = []` in all 38 strategy decisions.
- **Cause:** the devkit's `PublicGetRecentEvents` returns an event's content in `data` (`{"dialogue": "..."}` or a raw string), not `text`. `StrategyDecision.cpp` `BuildTimeline` read `text` and skipped every event, so each punishment looked like the first. The punishment line also never named the option being punished (the current strategy was never shown).
- **Fix:** `EventText` reads `data` (object keys `dialogue` / `text` / `content` / `message` / `msg`, or the string), falling back to `text`; a debug line logs the first raw event. For `trigger=punished` only, `current_key` (`DecisionInput::currentOption`, e.g. `deny_p2`) goes to `minigame_strategy.prompt`, which frames the punishment as about that option.
- **Also:** `strategies.json` used keys `resist` / `forbid` / `focus` (C++ ignores unknown keys), so `deny_self`, `deny_all`, `focused` options reached the LLM as bare keys. Renamed back.

## Every decorator is C++ (2026-10-23, threads verified in game)

- **Why:** SkyrimNet serves Papyrus decorators from an async per-entity cache: empty on a cold start, empty during an in-flight refresh, blocked while a menu pauses the game (entries below). `sexlab_get_threads` also ran a Papyrus loop over every thread on each call.
- **Now:** `SKSE_Source/src/Decorators.cpp` holds the callbacks (registered in `Config.cpp` `RegisterDecorators`, the only file that may include `PublicAPI.h`): `sexlab_get_threads`, `sexlab_activities`, `sexlab_cum`, `sexlab_has_cum`, `sexlab_cum_count`, `sexlab_has_stripped_items`, plus `sexlab_npc_stop_allowed` / `sexlab_verbose` / `sexlab_cum_in_prompt` (config bools as "1"/"0" for prompt and action gates). Callbacks run on SkyrimNet worker threads: they read only mutex-guarded state, the JSON store and OrgasmEngine. LOS (`HasLineOfSight` raycasts) is a main-thread cache filled via `AddTask`.
- **Threads:** Papyrus pushes `thread_obj` (`Scene.PushThread` → `Decorators.Threads_Set`); see [json-keys.md](docs/reference/json-keys.md). `Scene_Manager.SaveThreadsJson` stays as a shim because SkyrimNet_DOM's `SkyrimNet_DOM_Actions.SaveThreadsJson` calls it.
- **Cum:** C++ owns the per-place game-time stamps (co-save record `SCUM`). The old StorageUtil keys `skyrimnet_sexlab_cum_*` are no longer read or written (not migrated: short-lived state).
- **Arguments:** every `PublicRegisterDecorator` callback takes one actor. YAML gates must pass it (`arguments: [currentActor]`), or SkyrimNet logs `CallDecoratorDirect: Function decorator '…' expects 1 arguments, got 0` and the gate fails.
- **YAML `papyrus_util`:** SkyrimNet's `papyrus_util` has no `FormListCount` (`Unknown function 'FormListCount'`). Stripped clothing is mirrored in C++ (`sexlab_has_stripped_items`, co-save `SSTR`); only the TargetMenu's own `EvalCondition` still accepts `FormListCount`.
- **`RenderSlPrompt` templates:** `SkyrimNetApi.RenderTemplate` ignores its variable argument (logs `rendered with N missing variable(s)`). Unbound `{{ sl.x }}` survives as text for the `ParseInja` pass, but `{% if sl.x %}` evaluates on the first pass and renders empty. Keep these templates free of control flow and branch in Papyrus.
- **Removed:** `sexlab_intent`, `sexlab_get_player_los_distance`, `sexlab_ostim_player` (no consumers). The OStim gate stays the global `skyrimnet_sexlab_ostim_player`.

## `key` is not a Papyrus parameter name (2026-10-22)

- **Symptom:** pyro failed `SkyrimNet_SexLab_WebUI.psc(106,32): key is not a variable` on a global function that took `String key` and used it.
- **Cause:** `Key` is a Papyrus form type (`Key extends MiscObject`). A native declaration with a `key` parameter compiles, but using the name in a body does not.
- **Rule:** don't name a Papyrus parameter or local after a form type (`key`, `book`, `spell`, …). The profiler natives use `probe_key`.

## Intersex read as male by Lover's Ledger on SexLab 1.6x (2026-10-19, fixed in Lover's Ledger, untested in game)

- **Report:** Skadi was intersex in Actor Info, but the first-times line in Bob's start DN said "the first time Bob has had sex with a man" (`SkyrimNet_SexLab.log` 09:04:08, `FirstTimesSentence`).
- **Cause:** 1.6x has no futa. `SetGenderChoice` stores the pick in StorageUtil `SkyrimNet_SexLab_ChosenSex` = 2 and calls `TreatAsGender` to the other sex. Lover's Ledger's `HasPenis` / `HasVagina` read only `GetGender`, so a female intersex actor became penis-only.
- **Fix (Lover's Ledger):** `TTLL_SexlabIntegration.IsChosenIntersex` reads that StorageUtil key on AE and counts the actor as both, as P+ futa already was. The first-time wording is now "an intersex partner" (was "a futa"). **Rule:** don't rename `ChosenSexKey()`; Lover's Ledger reads the string directly.

## Start narration a minute late; no keep-talking; receiver read as doer (2026-10-19, fixed, tested in game)

- **Report (Delicious Nuts):** hotkey scene, Hulda + player, with the player giving. There was no dialogue for a long time, then Hulda was described as the one penetrating. The ending narration was fine. Logs: `checkpoints/2026-10-19-no-narration/logs/2026-10-19-08-53-21/`.
- **Late start:** the animation began at 20:19:39 and the start DN went out at 20:20:45 (`SkyrimNet_SexLab.log:668`, `:798`). The StageStarts for stages 2 and 3 still logged `status:Setup` (`:734`, `:768`): the first StageStart was still in its bookkeeping (each Papyrus call took about 0.2 s). **Rule:** narrate first, then do the bookkeeping. `StageStart` claims `STATUS_ACTIVE` at its top and calls `StageStart_NarrateStart`.
- **No silence timer existed.** The only continue was on a stage change with an unchanged description, gated by `NarrationCoolOffAllows` (20 s since *any* audio ended). Bystander chatter in the inn kept that under 20 s, so it was dropped (`:843`).
- **CheckDuplicate stores before the send decision:** `DirectNarration_Optional` dropped the continue but the text was already stored, so each later identical continue was blanked (`:846`, `:907`). A drop now clears the stored text. Silence nudges (`SilenceNudge`: the mini-game summary, or `"continue scene"`) bypass CheckDuplicate on purpose.
- **Tag-fallback wording:** SexLab sorts the receiver to position 0. "<pos0> is having anal sex with <pos1>" made the LLM read position 0 as the doer. Use receiver verbs ("receiving … from").
- **Tongue out:** this mod sets no expressions. It comes from SexLab expressions or an expression mod.
- **Devkit (beta28-rc2):** there is no per-scene continue API, no trigger interval, and no C++ audio or queue query. Own the timer and use `SkyrimNetApi.DirectNarration` with an explicit speaker.

## Ongoing-sex block missing for an NPC-only scene; Verbose logging (2026-10-18, fixed; outcome verified, Advancing path untested)

- **Report:** in Angi + Skadi (NPC-only, Skadi futa, ESL-range FormID `FE04B83C`), `0050_sexlab_activity` rendered nothing in any request during the scene (`openrouter_input.log` 18:47:27–31). There was no `- On the floor, …` line and no Speaking Rules. The same gate rendered for Angi + Bob (17:20) and for an earlier NPC-only Angi + Skadi scene (12:33).
- **Ruled out:** the data. `Get_Threads` returned the thread to SkyrimNet, `threads.json` had it, and there was no decorator cache miss for Skadi. Faction state was ruled out too: the same prompt offered `SexLab_DenyOrgasm` / `Arouse` / `Calm`, so `is_in_faction(currentActor, SexLabAnimatingFaction)` was true. With that data, the only empty path is `_thread_live == false`, meaning `is_in_faction(to_number(actor_record.uuid), …)` was false for both actors. The cause isn't known yet.
- **Tooling added:** dashboard **Verbose logging** (`sexlab.debug.verbose`). When on, `GetThreadsJson` writes `[V]` lines (uuid, formid, live AnimatingFaction per actor), and 0050 / 0550 emit `[SNSL DEBUG]` prompt lines (uuid, `to_number(uuid)`, speaker match, faction, `_thread_live`).
- **Dependency:** 0050 / 0550 call the C++ decorator `sexlab_verbose`. A DLL older than 0.36.1 doesn't register it, and those prompt sections will likely fail to render. Ship the DLL and the prompts together.
- **Update (19:05 session, verbose off):** the block is missing only for the first stretch of each scene. Scene 1 had it missing 19:06:53–19:07:24 and present from 19:08:49. Scene 2 had it missing 19:10:09–19:10:21 and present 19:11:05–19:13:11.
  - **Explained:** SkyrimNet renders from the per-actor async decorator cache *before* refreshing it. The first renders of a scene therefore see `threads:[]`, or a `status:Setup` snapshot, and the `threads.json` fallback can't help either.
  - **Not explained:** 19:07:03–19:07:24, where active thread data with both uuids was already cached. A Verbose-on repro is needed.
- **Race (fixed):** `GetThreadObj(speaker)` wrote `speaker_name` / `speaker_distance` / `speaker_los` into the scene's shared `thread_obj`. Concurrent `sexlab_get_threads` calls (one per nearby actor) interleave, so an actor's result could carry another actor's speaker fields: all three results said "Bob" at 19:07:01. Participants are unaffected because they match by uuid; observers could get the wrong LOS / distance. `GetThreadsJson` now calls `Scene.ApplySpeakerFields(copy, speaker)` on its own copy.
- **Update (19:32 session, Verbose on; `review-logs/2026-10-18_193636`):**
  - **Race fix verified:** each `sexlab_get_threads` batch returned a distinct `speaker_name` (Angi / Skadi / Bob at 19:34:51–52, 19:35:19–20, 19:35:28).
  - **Misses:** 3 of 9 participant renders. All three were at scene start (19:33:02.7, 03.7, 04.7). Each had `source:file threads:0` after SkyrimNet's `cache miss … warmup may not have completed`. The first `Get_Threads` results only landed at 19:33:04.8–05.0.
  - **Why the file was empty:** `threads.json` had no threads at that point. The `AnimationStart` save (19:33:02.670) logged no `[V]` line, so `GetSceneByThread(…, False, False)` dropped the thread: SexLab was most likely in `Advancing` (logged at 19:33:03.506), not `animating`/`prepare`. The `StageStart` save's write landed at 19:33:04.8 / 04.9, just after the 04.685 render. `GetThreadActive` also drops the thread during each stage change (`Advancing` at 19:34:52.127).
  - **Present:** the other 6 renders, 19:34:50–19:35:36. Every one had `source:sexlab_get_threads`, `to_number(uuid) == uuid`, `animating:true` for both actors, and `live:true`. The 19:05 "unexplained" window, where cached data existed but nothing rendered, didn't reproduce. No `_thread_live` or uuid-match failure was seen.
  - **Fix direction:** the scene-start gap only. The thread exists but the file isn't written yet, so treat `Advancing` as live for the JSON dump and write `threads.json` once SexLab reaches `animating`. Possibly add a faction-gated re-read in 0050/0550.
- **Fix (2026-10-18):** the code confirms the skip: `GetSceneByThread(…, False, False)` returns None outside animating / prepare, before `DebugTraceThread` runs, so nothing was logged. `GetThreadsJson` now uses `GetSceneByThread(t, True, False)` and gates on `Scene.GetThreadInScene()` (animating / prepare / advancing / refresh). The `AnimationStart` save therefore writes the thread. No prompt change was needed: 0050 / 0550 already fall back to `threads.json` whenever the decorator returns no threads. The `StageStart` save already rewrites the file once animating. `GetThreadObj` now runs the `CheckAnimationChange` poll only in animating / prepare, so a dump mid-`Advancing` can't start an animation-change restart. Verbose `[V]` lines now show `state:` and also log skipped slots (`kept:FALSE`).
- **Update (21:18 session, v03 pex, Verbose on; `review-logs/2026-10-18_212351`):** the block was present in all 4 participant renders. It rendered from `threads.json` (`source:file threads:1 live:true`) after a scene-start cache miss at 21:18:13.8, and it was correctly absent after AnimationEnd. Every `GetThreadsJson` call listed the thread. **Not proven yet:** the AnimationStart save ran in `Prepare`, which the old code also accepted, so the `Advancing` path is untested. The 21:04 session ran the old pex (built at 21:09).
- **Quirk: the decorator is empty during an in-flight refresh.** While SkyrimNet's async Papyrus decorator refresh is running for an entity ("Async operation already in progress"), `sexlab_get_threads` can return no threads without logging a cache-miss warning, even with thread data cached earlier (21:18:52 / 21:18:54; also 21:04:22–52 on the old pex). 0050 / 0550 then render from `threads.json`, so the file must stay current all scene, not only at the start.
- **Parked:** the 19:07:03–24 window (cached data, no render) didn't recur. Skadi's renders still showed `status:Setup` at 19:35:36 while Angi's showed active, which may mean Skadi's decorator cache is stale. It doesn't block the render, because nothing gates on `status`.

## Futa with TNG, enjoyment runaway, slow P+ starts (2026-10-18)

- **Report** (`bug-logs/futa/`, P+ 2.17.1, SOS + TNG + DW3): a futa NPC + female got a F/F strap-on animation; a futa set as giver landed in the receiver slot; the first scene never ended; a third start never began; the player's start aborted with no message.
- **Futa:** P+ `SexlabRegistry.GetSex` reads SOS factions only, so TNG futa came back female everywhere (`_gender`, AnimDB filter, P+ position sort). Fixed with `Utilities.HasTNGPenis` + `EnsureFutaSex` (TreatAsSex 2, cleared at end). Narration was probably right because it came from the character bio (nothing in this mod could have said futa). SOS futa P+ misses (blacklisted addon, `TreatAsFemale`) is not covered.
- **Enjoyment runaway:** `Mirror_Apply` re-imported its own late writes and ran twice at once per actor; P+ 2.17 does not clamp enjoyment, so `SexLab added` grew to -4110. Fixed with a per-position lock, a 25 cap on folds and a pending-write check (docs/developers/orgasm-engine.md). `Arousal_Floor` re-added the full gap every tick (arousal kept reading 0); now once per gap.
- **Slow starts:** P+ `GetAnimationByRegistry` cost ~1 s per AnimDB row and mostly returned None (~55 s per step). The backlog also delayed scene 0's first-animation seed by ~90 s, which is why Lydia got `no_orgasm:1` mid-scene (creator sid and scene sid are separate pools; there was no collision). Fixed with `GetSetAnimation` (docs/developers/sexlab-pplus.md).
- **Aborts:** `ValidateActor` failures now notify with the reason (`Scene_Creator.ValidateActorReason`; -11 = forbidden / not supported). No creator lock timeout: a stalled creator is still running its own start, and releasing under it would race. Not verified in game.

## Punish / Aid part list: first times need Lover's Ledger (2026-10-18)

- Pussy / ass show as damaged on a first vaginal / anal scene only with TT Lover's Ledger: `Scene.Engine_SetSkills` checks `LoversLedger.FirstGot(actor, "Vaginal" | "Anal")` while the animation has that tag (vaginal: female positions; anal: position 0). No ledger, no first-time marks (the user chose this over SexLab skill stats).
- **2026-10-20:** `FirstGot` = ledger received count 0 **and** SexLab's count (P+ statistic 10 / 11, AE `VaginalCount` / `AnalCount`) ≤ the ledger's given count. The ledger decides, but only once it has been seeded from SexLab (`TTLL_SexlabIntegration.CheckHistory`, or a past lover still queued for the LLM). Ledger canonicalizes "Vaginal" / "Anal" to `vaginalsex` / `analsex` (`synonyms.json`), so those names are right.
- **Rule:** virgin-blood text is ours (`LoversLedger.VirginBloodSentences`, `sexlab.narration.virgin_blood`). Lover's Ledger removed it from `DescribeFirstTimes` (its commit f9ec526); don't expect it in `GetFirstTimes`.
- The flag is sticky in the engine for the scene (`SetFirstTimes` never clears), so the ledger counting the act during the scene does not undo it. If the ledger counted an act before the first `Engine_SetSkills` call, that scene would not be marked. Not verified in game.
- The strategy reason ("Nina appears to …") is computed on panel open from `ObservedPhrase`, not stored as a `PunishRecord`, so it never fills the 8-record cap.

## Necro / corpse scenes end right after they start on SexLab 1.6x (2026-10-17)

- **Symptom:** a FunnyBizness necro animation with a corpse starts, then ends within seconds. The log shows `StageStart stage:1/N state:Animating` and then `AnimationStart stage:N/N state:Ending` with none of our `EndAnimation` traces. `sslThreadController.EndAnimation` sets `Stage = StageCount` before `Ending`, so "stage N/N, Ending" right after the start means SexLab ended the thread.
- **Cause:** SexLab 1.6x / SLSO `sslActorAlias` OnUpdate (Prepare and Animating) calls `Thread.EndAnimation(true)` for `!Is3DLoaded() || IsDisabled() || (IsDead() && Health < 1)`. `ValidateActor` rejects the same corpse with -13. P+ tracks dead actors itself (`_livestatus`) and is not affected.
- **Fix (current):** SkyrimNet_SexLab does not touch a corpse's Health. The optional FOMOD **SexLab 1.66 corpse patch** (`patch_sexlab166/`) replaces `sslActorLibrary.pex` and `sslActorAlias.pex`. Its three `IsDead() && Health < 1.0` checks also require `!SkyrimNet_SexLab_WebUI.IsDeadAllowed()`. `IsDeadAllowed()` is false until C++ `CorpsePatch::Recheck` finds both files' SHA-256 equal to `CorpsePatchHashes.h` (P+ skips the check). `MCM.CorpsePatch_Check` (Setup, plugin config saved) turns the toggle off after unpause and shows a Close dialog naming the file. **Every patch recompile changes the hashes** (a pex embeds its compile time): `make corpse-patch`, then rebuild the DLL. The patch is not for SLSO, which ships its own `sslActorAlias`.
- **2026-10-19 follow-up (floor, since removed):** the 0.36.1 fix never ran for a scene **started by another mod** (we only adopt it, through `GetSceneByThread`), and `StageStart` is too late. The thread ended at `SLSO_StartAnimating`. The other mod had lifted the corpse to about 1, so `ValidateActor` passed, but it still logged `health:1.000000` and was `< 1.0`. Now everything is behind the dashboard toggle **Dead actors can join scenes** (`sexlab.actors.dead_allowed`, default off). The floor is `< 5 → 10` and also runs at `HookAnimationStarting` (`Scene_Manager.CorpseHealth_FloorThread`, before Prepare). Floored corpses are kept in a per-thread StorageUtil form list on the manager (`skyrimnet_sexlab_corpses_tid_N`) and restored at `HookAnimationEnd`, because `thread.Positions` can already be None there. With the toggle on, `ValidateActor` -13 is accepted, and the C++ nearby list / `IsAvailableActor` / `ActorLocker::TryLock` stop rejecting `IsDead()`.
- **2026-10-20 follow-up:** a user (SexLab 1.66 + SLSO) with the floor working (1 → 10 before Prepare) was still cancelled on the first Animating OnUpdate, and their corpse read Health 10 a second later. Our copy of SexLab 1.66.01 passes a corpse at Health 10, and SkyrimNet_SexLab never lowers Health (the OrgasmEngine drains only Stamina / Magicka; `Aid.cpp` logs its Health hit). So the cause is outside SexLab + SkyrimNet_SexLab: their `sslActorAlias` logs `SLGP Prepare:… FINAL TIME`, which none of our sources have. The floor and the short-lived C++ `CorpseWatch` were removed in favour of the patch.

## Actor locks restored from the save (2026-10-16)

- **Symptom:** after loading a save made while a scene was being set up (for a player scene the only kind possible: SexLab blocks saving once a player scene runs; an NPC-only scene can be saved mid-scene), the actors stayed "Name (locked)" and actions / TargetMenu refused them. `ActorLocker::Load` restored the co-saved locks (and re-set the StorageUtil mirror), but SexLab cancels every scene on load, so nothing would ever unlock them.
- **Fix:** `Load` reads the record only to clear each actor's StorageUtil mirror; `g_locked` starts empty. `Scene_Manager.Setup` releases creators still `IsActive()` from the save (their WebUI state is already dropped by `ClearOnGameLoad`).

## Scene Creator dropped its own locked actors (2026-10-11)

- **Symptom:** an NPC action (e.g. sexual assault) → Yes on the gate → Scene Creator opened with an empty Positions table. `Scene_Creator.LockActorLock` had locked both actors before `SceneCreator_Open`. The nearby scan reports them as `status:"locked"`, and `scPruneIneligiblePositions` removed them.
- **Fix:** `ActorLocker` records no owner. The WebUI keeps the form ids from the creator's own `_positions` push (`SceneInfo.ownedFormIds` → `SC.ownedFormIds`), and `scActorSexLabEligible` accepts `locked` only for those actors. An actor locked by a different creator still stays off Positions.

## Force replaced by Punish; action name collision (2026-10-09)

- **Punish sets no engine state.** The HUD key, auto play and the LLM action only build the line (`OrgasmEngine::Punish`) and narrate it with the punisher as source and the punished actor as target. SkyrimNet then picks the target to answer, and that line runs the normal `minigame_strategy` decision (`StrategyDecision::OnDialogueEvent`). Don't re-add a strategy push here; the user wants the LLM to decide the reaction.
- **Action name:** the in-scene action is `SexLab_Scene_Punish`, not `SexLab_Punish`. `Sexlab_Punish.yaml` already exists (out-of-scene spanking / whipping category action), and Windows paths are case-insensitive, so writing `SexLab_Punish.yaml` silently overwrites it.
- **Old co-saves:** `ForcedAction::kPlayStrategy` (removed player Force) is kept only so `Load` can turn it into an unforced actor playing the saved strategy.
- **Hotkey path:** `sexlab.hud.key_punish` (Scene HUD, controls group, so it works without the mini-game). While it still holds its default, `Hud.cpp` reads the old `sexlab.minigame.key_force` (`KeyBinding::legacyPath`).

## Injury Engine soft dependency (2026-10-09)

- Detect with `TESDataHandler::LookupModByName("Injury_Engine.esp")` plus a VM type check that `Injury_Engine_Main` has the global `External_Damage` (`InjuryEngine::Installed`, cached per session). An older Injury Engine without the API counts as not installed.
- `External_TortureText` (silent hit, returns the feeling text as a String; `InjuryEngine::PunishText`) is optional: without it Punish falls back to `External_Damage`, which narrates. Its Papyrus String result reaches C++ through an `IStackCallbackFunctor` on a VM thread, so hop to the game thread (`AddTask`) before using it.
- Torture points per part come from `External_PartPoints` (async, answered on a VM thread). `OpenPanel` waits for every actor's answer before opening Aid / Punish, so a panel opens a frame or two after the key; an Injury Engine without the global opens the panel at once with no bar.
- Call its Papyrus globals with `DispatchStaticCall`; never call its `Take*` / `Sync*` natives (they drain Injury Engine's own queues).
- Read its settings from C++ with `SexLabNet::GetForeignConfigBool("Injury_Engine", ...)` (C++ name without `Plugin_`). Write them only through Injury Engine (`External_SetSexualParts`, which runs `PatchConfig` on `Plugin_Injury_Engine` and applies the value at once). Until 2026-10-15 that patch still wrote the pre-rename `whip.body.include_sexual_parts`, so the Yes held only until the next config load; the patch JSON must follow the `injury_engine.` key rename.

## Gate voice / ending hold paired with another scene's reply (2026-10-08)

**Symptom (`review-logs/2026-10-08_114804`):** two scenes ran at once. Scene C sent its gate DN at 11:36:06.77. Scene B sent its finish DN 0.1 s later. Nia's reply to B's finish (11:36:09.6) moved C to its final stage and then released C's ending hold "(response played)". Skadi's real reply to C came at 11:36:26, after the hold was already released.

**Cause:** `NarrationTiming` paired the first non-player `SpeechStarted` after any `MarkSent`, whichever scene the speaker belonged to. `Completions()` and `ResponseDoneSince(mark)` were global counters.

**Fix:** responses are now tracked per speaker (`SpeakerMark` / `StartedSince` / `DoneSince`). The gate check uses `StartedSince(gateSpeechMark, sc.actors)`, and Papyrus `ResponseStartedSince(sid, mark)` / `ResponseDoneSince(sid, mark)` only count the scene's own actors.

## XAudio2_7 crash: headset removed, not the bridge (2026-10-08)

**Symptom:** `EXCEPTION_ACCESS_VIOLATION` at `XAudio2_7.dll+0034C29` (`mov rax, [rcx]`, rcx = 0) on the audio thread (`BSAudioManagerThread`, `BSXAudio2GameSound` on the stack). No SkyrimNet, SexLab or PrismaUI frame. Seen 2026-09-25, 2026-10-04 00:51 and 2026-10-08 10:33; `+0043F09` on 2026-09-22 is likely the same.

**Cause:** the audio output device (headset) was removed mid-game. Skyrim's XAudio2 2.7 does not recover from a lost device. The next new sound gets a null voice and crashes. On 10-08 that was a SexLab scene's voice/SFX starting while a SkyrimNet TTS clip played.

**Action:** none in this repo. Don't blame recent commits for this signature. The workaround is to save and quit to the menu before unplugging or switching headsets.

## AI-driven mini-game: no ending, response cut off (2026-10-08)

**Symptom (player on auto play, 6 scenes; `review-logs/2026-10-08_102411`):** orgasms came anywhere (stage 1, 3, 4). Female leads (target 2) never reached their second orgasm, so `Ending_Check` never jumped and the final stage ran out with no hold. In one scene the lead orgasmed at 10:13:09.6, the same second as SexLab's final `StageEnd` (Papyrus), and `Ending_Hold` at 10:13:10.6 came after `AnimationEnding` had started: the scene ended 2.3 s later, before the response.

**Cause:** mini-game mode turned off the gate and the safety net (`together = !miniGame`), so the ending depended on the lead happening to hit its rolled target in the last two stages. A hold applied once SexLab's last `StageEnd` has fired is too late: `UpdateTimer` cannot stop `AnimationEnding`.

**Fix:** `SceneAiDriven` scenes (every non-DOM actor `AiDriven`) use the gate (`aiGate`). The lead always passes, and natural orgasms are held at 98 in the last two stages, so the gate's orgasm is the last one. Its existing pipeline (`Gate_Hold` → voice → `Ending_ToFinal` → `Ending_Hold`) holds the final stage from its start.

## Aid spells and weak Force spells are applied, not cast (2026-10-07)

- **Visual cast:** the amounts below stay direct, but `Aid::PlaySpellVisuals` (main thread, after the restore or hit) plays each effect's `castingArt` on the caster (`ApplyArtObject`; spells only), `effectShader` and `hitEffectArt` on the target, and its `kRelease` (caster) / `kHit` (target) `effectSounds` via `BSAudioManager::GetSoundHandle`. They last 3 s for a concentration spell and 2 s otherwise. Nothing is engine-cast, so a self-delivery heal (Healing) visibly lands on another actor, and an attack spell starts no combat. Log line: `Aid: visuals '<spell>' ... art N shaders N sounds N`.

- **Concentration spells:** `CastSpellImmediate` on a concentration spell (Healing, Healing Hands) applies roughly one tick. A self-delivery spell aimed at someone else is also unreliable. `Aid::Apply` therefore restores Health / Stamina directly (`RestoreActorValue`, magnitude × duration, a concentration spell counting as 3 s) and spends `CalculateMagickaCost` × the same seconds. Potions are removed from the caster and restored the same way, so no engine cast plays (see Visual cast). Food, drink and ingredients are Aid "potions" too (`Option::food`); an ingredient counts all its Restore Health / Stamina effects, not only the first as when eaten.
- **Weak Force spells:** a real hostile cast would start combat or add a bounty, and could kill. Force applies the smallest Damage Health magnitude as `DamageActorValue`, capped at health − 1 (`Aid::QueueWeakSpellHit`).
- **Eligibility keys go stale:** `skyrimnet_sexlab_can_aid` is set at `Engine_BeginScene`, so a potion used up mid-scene must refresh it (`LLM_Aid` waits 0.5 s for the game-thread removal, then `ActionKeys_Refresh`). The player's own Aid key (Num Enter) use does not refresh it, because actions never run for the player.

## Next stage falls back to stage 1 (2026-10-07, open)

**Symptom (Revanx91, SexLab 1.6x):** Num6 or Space never gets past stage 1; fine without this mod. Log (`bug-logs/SkyrimNet_SexLab-doesn't-go-next-stage.log`): 9 `TM_StageNext`, only three `OrgasmEngine ... stage 2/5` lines and never 3/5. `OrgasmEngine::SetStage` only logs forward steps, so the thread went 1→2 three times and back to 1 silently. `Pause_Hold ... stage:1` 7 s after a 2/5. Several presses hit `GetThreadActive ... 'Advancing'`; StageStart came ~10 s after `GoToStage` (VM saturated: `GetThread actor:` several times a second, `BeginScene resumed` ~10×/min).

**Known:** the `Advancing` state means 1.6x, not P+ (P+ has no `Advancing`; its `Stage` is `_StageHistory.Length` and `GoToStage(<=1)` is `ResetScene`). In 1.6x only these set `Stage = 1`: `GoToStage(<1)` (Advancing clamps), `AdvanceStage(backwards)` + AdjustStage held, `ChangeActors` (`sslThreadModel` sets `Stage = 1` before `SetAnimation`), `EndLeadIn`. We call `ChangeActors` only from `ApplyWebUICommit`; the overlay was closed. Unproven suspect: `ReloadAnimationDefaults` → `ApplyDressedToActor` → `Strip`/`UnStrip` mid-scene (one at 17:00:11, right after a stage-2 StageStart).

**Done:** stage keys act only in `Animating` (`Actions.StageKeyReady`). Traces: `TraceStageState` ("stage went backwards"), stage before/after on our mutators, `ActorChangeEnd` / `LeadInEnd` hooks, SexLab build at `Scene_Manager.Setup`. **Next:** reporter's traced log + `Papyrus.0.log` to name the reset. Since 2026-10-15 an animation change deliberately `GoToStage(1)`s on 1.6x (`Scene.RestartStageOnAnimationChange`, traced); only an untraced drop to stage 1 is this bug.

## Mini-game orgasms far too early (2026-10-06)

**Symptom:** player + NPC, both normal role, NPC on Mutual. `SetStageTimers` gave targetSecs 88.1, but the NPC orgasmed 30 s in. Log: NPC steps of +5.8 to +10.4 every 2 s, and `SexLab added 10` (or 14) to both actors 2–3 s before every `SetStage`.

**Causes:**
- NPC strategy steps were a fixed `random(4, 8) × skill factor` every 2 s (about 3–5/s per actor), unrelated to scene length.
- SexLab's stage term steps up one mirror before `Engine_SetStage → Mirror_RebaselineAll`. `Mirror_Apply` saw a jump of 3 or more against the old baseline and folded it in as another plugin's change: about +10 per stage on top of our +5 spike.

**Fix:**
- `CalibrateMiniGame`: per-scene rates from the timers, so all-Mutual reaches 87 at the end of the second-to-last stage.
- `Mirror_Apply` ignores a baseline taken at another stage or animation (`sl_mirror_stage` / `sl_mirror_anim`).

## Uncalibrated NPC steps at scene start (2026-10-07)

**Symptom:** NPCs on Mutual reached 51 enjoyment 8 s into a 5-stage scene, orgasmed in stage 2, and never again. Log: `arouse ... +7..12` every 2 s before the scene's first `SetStageTimers` line.

**Cause:** SexLab's `thread.Timers` is empty at the first `Engine_SetStage`, so `Engine_StageSeconds` returns `[]`. `SetStageTimers` set `ratesKnown` and returned early (equal to the empty default, no log), and `StrategyStep` ran fixed `random(4, 8) × skill` steps until real timers arrived.

**Fix:** only a non-empty `SetStageTimers` sets `ratesKnown`; `StrategyStep` also starts `kUntimedGrace` (10 s) after `BeginScene` for scenes that never send timers.

## Arousal floor raises SLA exposure, never lowers (2026-10-06)

- SLO Aroused NG arousal is a sum of effects; `SetActorExposure` changes only the legacy exposure part. `Arousal_Floor` (Scene.psc, called from `Mirror_Apply`) adds `enjoyment - GetActorArousal` to exposure when enjoyment is higher. Exposure then decays per SLA settings; SLA's own post-orgasm drop is untouched.
- Framework looked up once per scene (`sla_checked`, reset in `Engine_BeginScene`) via `SexLabAroused.esm` 0x4290F; OSL Aroused's compat esm uses the same form.

## SLO Aroused NG ignores SexLabOrgasm in Combined mode (2026-10-16)

- `sla_SexlabPlugin.OnSexLabOrgasm` returns unless SexLab `SeparateOrgasms` is on or SLSO is installed. In Combined mode SLO only acts on `HookOrgasmEnd` (ours: `Engine_SetStage` leaving the final stage, or `AnimationEnd`): `FindActorWillOrgasm` (tags, gender, DD chastity) picks who gets `sla_DefaultPlugin.OnOrgasm(actor, timeFactor × 20)`. Engine orgasms that pick misses got no relief.
- Fix (`Scene.SLA_EngineOrgasm`, from `Orgasm_ApplyGroup`): each engine orgasm SLO's pick won't cover gets `OnOrgasm(actor, SexLab enjoyment before ForceOrgasm)` once. Final stage: decided at once with SLO's own `FindActorWillOrgasm`. Earlier stages: pending, decided just before we send `OrgasmEnd` (`SLA_FlushPending(true)`), or at `AnimationEnd` when no hook opened (`SLA_FlushPending(false)`, all relieved).
- Plugin quests fetched by form, not through `slaMainScr` (the ppj resolves `slamainscr` from DD's old SLA source): `sla_defaultplugin` 0x096196, `sla_sexlabplugin` 0x099060 in `SexLabAroused.esm`. Headers in `Headers_Source/sla_*.psc` (`Headers/` is not imported and is gitignored).
- Off for OSL Aroused (`OSLAroused.esp`), SLSO, SeparateOrgasms, P+, engine disabled, or `sexlab.arousal.engine_orgasm_relief` false.
- Not fixed: SLO's pick can still relieve an actor the engine denied. `HookOrgasmEnd` can't be withheld (DOM and others use it).

## Close partner missed the group orgasm (2026-10-06)

**Symptom:** Skadi orgasmed; Bob, at 88.7, was narrated "Although close, Bob is not orgasming right now" and then orgasmed alone 4.8 s later. Log: `group roll 0x14 enjoyment=88.7 roll=+1.4 pass=false`.

**Cause:** the threshold roll `enjoyment + random(0, 10) ≥ 100` can never pass below 90.

**Fix:** `sexlab.enjoyment.group_join` (85): `JoinGroup` joins anyone at or above it outright (log `group join`), and rolls the rest.

## Group orgasm roll was a percent chance (2026-10-06)

**Symptom:** Skadi, giving oral (`orgasm expected false`), orgasmed with Bob. Log: `group roll 0xfe04e83c enjoyment=30.0 roll=7.6 pass=true`.

**Cause:** `JoinGroup` (and the gate and early final roll) used `uniform(0,100) < enjoyment`, so 30 enjoyment meant a 30% chance. The intended rule is a threshold: `enjoyment + random(0, random_bonus) ≥ 100`, plus `stage_spike` for gate/final rolls.

**Fix:** `RollOrgasm` in `OrgasmEngine.cpp` used by all three rolls. Look for `roll=+N` in the log (the random part only).

## Plugin natives waited a frame per call (2026-10-06)

**Symptom:** the WebUI overlay sat on "loading..." before the Description Editor showed a live scene. The log showed 0.9 s from `DispatchMenuNoArg: WebUI_SeedSceneInfos` to `[JS DEBUG] seed after bind`, even with **no** scene running.

**Cause:** every `a_vm->RegisterFunction` in `SKSE_Source/src` omitted the 4th argument `a_callableFromTasklets` (CommonLib default `false`). Such a native waits for the next frame on every call (`RE/N/NativeLatentFunction.h`). The overlay seed and scene pushes are built from hundreds of `SNSL_J*` store calls plus `TraceLog`, so each build cost hundreds of frames. JContainers, which the store replaced, registers its natives as tasklet-callable, which is why the move to the store made it slower.

**Rule:** register a native with `true` when it is thread-safe: it touches only plugin data under its own mutex (`JsonStore` `g_mutex`, `AnimationDB` `g_mutex`) or is a pure function. Leave it `false` when it reads or writes game objects (forms, actors, UI `Invoke`), or for the AnimDB sync / save natives (`AnimDb_PushRow` is the exception: one call per row, so a frame wait per call would add up). Keep Papyrus hot paths (seed, `BuildWebUISceneMenuObject`, Cancel snapshot) free of debug walks such as `DbgAnimList`.

**Orgasm engine (2026-11-06):** 16 read-only `SkyrimNet_SexLab_OrgasmEngine` natives are now `true` (state under `OrgasmEngine` / `NarrationTiming` `g_lock`, only the argument's FormID). `PrimaryOf` reads only the cached `stageGender` (BeginScene seeds it from the base sex on the game thread; `SetStageInputs` overwrites it), so `IsStageAdvancePrimaryEnjoyment`, `CanStageAdvancePrimaryEnjoyment` and `IsVictimHoldScene` are `true` too. Anything that reads actor values, `AnimSpeed`, display names or returns a `LookupByID` actor (`GetStagePrimary`) stays `false`; see the comment above the registrations in `Papyrus_OrgasmEngine.cpp`.

## Lone hug pulled a scene victim out of SexLab (2026-10-07)

**Symptom:** Nia (bystander) ran `SexLab_Nonsexual_General` "hugging" on Nina, the victim in an active SexLab thread with Bob. Nina left the SexLab animation. Log: `lone hug pa_HugA target=Nina speaker=Nia The Nerd`.

**Cause:** action yaml `eligibilityRules` only test `currentActor` (the speaker); SkyrimNet can't test the dynamic `target` param. The lone-hug path plays `pa_HugA` directly and never asks SexLab, which would have rejected a busy actor.

**Rule:** `StartScene_Event` checks every actor with `Actions.ActorUnavailable` (`Scene_Manager.IsBusy` + Scene Creator lock) before the hug idle or `SkyrimNet_SexLab_Action_Start`. Any new path that plays idles or starts scenes on a target must check the target in Papyrus.

## Paired idle with a drawn weapon: player can't attack afterward (2026-10-04)

**Symptom:** after the LLM "single hug" (Nina → Bob/player, `direction: getting`), the player could no longer use the whip. Logs showed no errors. `SkyrimNet_SexLab.log` only had `StartScene_Consensual_Two ... method:Hugging` + `Bob hugs Nina.` and no SexLab thread, and `OnLash` stopped.

**Cause:** a resolved `hug` skips SexLab and plays vanilla `pa_HugA` with `target.playIdleWithTarget(pa_HugA, speaker)` (`Actions.StartScene_Event`). The player still had the whip drawn from the lashing, and the paired idle desynced its weapon state.

**Rule:** before any `playIdleWithTarget` paired idle, stop combat and `SheatheWeapon()` on **both** actors, and wait for `IsWeaponDrawn()` to clear. Use `Actions.CalmForPairedIdle`, which mirrors DOM's `CalmActorFast`, the helper DOM's own hug calls first.

## Cum in the character bio: SexLab-only, game hours, no UDNG gate (2026-10-03)

`0416_sexlab_cum.prompt` reads StorageUtil timestamps written by `Scene.AddCum`, so only SexLab orgasms with a stage CumId (and an actor with a penis in the window) record cum. OStim scenes don't. The timing uses `Utility.GetCurrentGameTime()` (game hours, so waiting or sleeping ages it), not `gameTimeNumeric`, whose units differ between mods. Expiry happens lazily inside the `sexlab_cum` decorator: the keys stay until the bio is next rendered for that actor. Unlike `0415`, it is deliberately not gated on `SkyrimNetUDNG.esp`.

## Gate hold: speech-count race, stale hold across animation/pause/save, double narration (2026-10-03)

**Symptom (code review, not yet seen live):** the gate rush (`Engine_GatePassed` / `Gate_Hold`) could jump to the final stage before its own narration's voice played, get stuck across an animation change, ignore the pause hotkey, double-roll after a save/load mid-hold, and occasionally lose the player's "no continue DN" guard for a gate/non-gate final stage.

**Causes and fixes:**
- `OrgasmEngine::SpeechStarts()` counts every sentence of *any* non-player speech, so a response already playing (e.g. the previous stage's continue narration) could satisfy `gateAwait`'s "the voice started" check before the gate narration's own voice did. Added `NarrationTiming::Completions()` — bumped only when a `MarkSent` narration is actually paired with its first following speech (the existing DN→speech latency pairing) — and switched the gate advance (`OrgasmEngine.cpp` ~944) to compare against that instead.
- `gate_holding` (Scene.psc) was only cleared on reaching the final stage of the *same* animation; a mid-hold animation change left it stuck, so `Gate_Poll`'s timeout later force-advanced the new (wrong) animation. `Ending_StageStart` now drops a stale hold whenever `pending_animation_change` is set.
- `Gate_Poll` measured `Utility.GetCurrentRealTime()` against a stamp that isn't pause-aware or save/load-safe: pausing via the hotkey still let the 20s timeout elapse, and a save/load mid-hold (clock reset) could leave `held` negative for up to the previous session's length. `Gate_Poll` now freezes the countdown while `scene_paused` and treats a negative `held` as expired instead of waiting; `Gate_Release` clamps the same negative case before `UpdateTimer`.
- The engine's co-save (`OrgasmEngine::Save`/`Load`, `kRecordVersion` 3→4) didn't persist `gateDone`/`gateAwait`/per-actor `rushing`, so a reload mid-hold re-rolled the gate for the same actors (plus `JoinGroup` didn't skip `rushing` actors, so a group-join could narrate the same orgasm twice). Both are now persisted/guarded.
- `NarrateOrgasmStash(force_direct=True)` from `Engine_GatePassed` silently dropped `force_direct` when it deferred to the busy window (`orgasm_narrating`), and `GateNarrationSent` was still called immediately regardless. `NarrateOrgasmStash` now returns whether it actually sent; the gate's `force_direct` and the `GateNarrationSent` call both carry through to `FlushOrgasmWindow`.
- `StageStart`'s final-stage branch suppressed the "continue" narration unconditionally, even when no orgasm/finish DN was actually coming (gate off + no one reaches target, or a non-orgasm scene). Now gated on `gate_holding || ending_done || GetHasDescriptionOrgasmExpected(thread)[1]`.

**Also fixed in the same pass:** the YesNo gate dialogue's "Opening Scene Creator…" placeholder could stay stuck when no `SceneCreator_Open` followed Yes (no active creator for the sid, or it was already opened once) — see `WebUI_CloseYesNoIfSolo`. `SceneCreator_Open` had the same PrismaUI Invoke-ordering race `openYesNoSolo` fixed earlier (separate hide/configure/show Invokes aren't guaranteed to land in issue order) — folded into one `openSceneCreatorPanel` JS entry point. `Scene_Creator.LoadSetting` didn't clear `scene_setting_name`/`setting_strict`/`setting_has_filter` when loading "default" after a filtered preset.

**Status:** compiles clean (pyro + the SKSE Debug build); not yet verified in game.

## SexLab 1.6x `SetAnimation` right after `ChangeActors` keeps the old poses (2026-11-02)

**Symptom:** add an actor in the Description Editor and pick `Ace_StandingSpank`: description and narration match the pick, but the actors play SexLab's random `B_B_SpoonA`. `Papyrus.0.log` has `PositionOffsets` lines only for the random animation.

**Cause:** when the actor count changes, `ChangeActors` picks a random animation and calls `SetAnimation`, which enters state `Refresh` and sends `kRefreshActor`. It returns before the aliases finish. In `Refresh`, a second `SetAnimation` changes `thread.Animation`, but `Refresh.ResetPositions` only re-registers an update, so no new refresh goes out. On stage 1 each alias plays its own stale `Animation`, so the poses stay until the next stage's sync.

**Rule:** after `ChangeActors`, wait for the thread to leave `Refresh` before `SetAnimation` (`Scene.WaitForActorChangeRefresh`). SexLab may also re-sort `Positions` by animation, so match per-actor data by form id, not by index (`Scene.WebUI_PositionRowFor`).

**Status:** verified in game by the user.

## SexLab 1.6x `ChangeActors` with the same two actors swapped can crash SexLabUtil (2026-11-30)

**Symptom:** Description Editor ▲ on a live 2-actor scene, no pick, then Done. CTD: `EXCEPTION_ACCESS_VIOLATION` at `SexLabUtil.dll+2CA20` (`movss xmm0,[rdx+0x50]`, rdx = 0) in a native `(Actor, ObjectReference, float) -> bool`. Just before it, Papyrus logs `ActorChangeStart`, `ClearAlias(...) Actor present during alias clear!` for both actors, then `Cannot call SetAngle() on a None object` in `sslActorAlias.SyncLocation`. The stack runs `ApplyWebUICommit` → `ChangeActors` → `RealignActors`.

**Cause:** with the same actor count and no forced animations, `ChangeActors` picks no animation (`aid` -1), so it skips `SetAnimation` and only calls `RealignActors`. The aliases had been cleared under it, so `MarkerRef` was None, and `Snap`'s `IsInPosition(ActorRef, MarkerRef, 75.0)` dereferenced null in the DLL. Why the aliases cleared isn't proven (the mod's log of that session was overwritten). With a forced pick (the `SetAnimation` path) the same reorder survived.

**Rule:** a pure swap of two actors goes through `thread.ChangePositions` (the PgUp / PgDn swap, `Scene.LastStage_ApplyOrder`), never `ChangeActors`. Keep `ChangeActors` for joins and leaves. Logs: `checkpoints/2026-11-29-affection/logs/2026-11-30-09-28-15/`.

**Status:** fix built, not yet tested in game.

## SexLab `AddAnimation` overwrites index 0 (2026-09-29)

**Symptom:** after adding an animation in the Description Editor and reopening, the loaded list still had 3 rows. Log: `WebUI_SwitchToRegistry B_B_CCG idx:0`, while `WebUI_TakeCancelSnapshot anims:4`.

**Cause:** `sslThreadModel.AddAnimation` calls `sslUtility.MergeAnimationLists(PrimaryAnimations, [new])`. It grows the array with a trailing `None`, then writes the new entries from `Output[Count-1]` down to `Output[0]`, overwriting List1's first entries. `[A,B,C]` + D becomes `[D,B,C,None]`. It also only writes `PrimaryAnimations`, which `thread.Animations` hides whenever forced (`CustomAnimations`) are set.

**Rule:** never call `thread.AddAnimation` or `MergeAnimationLists`. Build the array yourself (skip `None`) and apply it with `SetForcedAnimations` if `GetForcedAnimations()` is non-empty, else `SetAnimations`. See `Scene.WebUI_SwitchToRegistry`.

## Live undress no-op after a clothed start: SetNoStripping override (2026-09-27)

**Symptom:** a scene started clothed (`ApplyMajorityClothed ... clothed_majority:1`). The user set both actors to undressed in the Description Editor. `WebUI_ApplyLivePositions` ran and the thread JSON showed `dressed:0 dressed_locked:1`, but nobody stripped.

**Cause:** `sslThreadModel.SetNoStripping` installs an all-false 33-slot `StripOverride` on the alias. `sslActorAlias.Strip()` uses that override whenever its length is 33, so it strips nothing. `OverrideStrip` rejects any array whose length isn't 33, so the override can't be cleared, only replaced.

**Rule:** before a mid-scene `slot.Strip()`, replace the override with SexLab's normal set: `slot.OverrideStrip(thread.Config.GetStrip(is_female, thread.UseLimitedStrip(), thread.IsAggressive, thread.IsVictim(actor)))`. This is done in `Scene.ApplyDressedToActor`. See also "Description Editor dressed toggle used wrong strip API" below.

## `style` parameter shadowed by Scene_Interface property (2026-09-27)

**Symptom:** custom stop reason never narrated ("Bob stops the scene." instead of the reason); `silent` stops still narrated. Log showed `Action_Stop … style: explain:<reason>` reaching `AnimationEnd`.

**Cause:** `Scene_Interface` has `String Property style Auto`. In `Scene.AnimationEnd(Actor speaker, String style)`, `style` resolved to the property (scene style `normally`), not the parameter — pyro compiles it without a warning.

**Rule:** in `SkyrimNet_SexLab_Scene` (and anything extending `Scene_Interface`) never name a parameter/local `style`, `intent`, or another parent property; use e.g. `stop_style`. `AnimationEnd` now takes `stop_style` (default `""` = SexLab end event, finish text only).

## Duplicate intent-less scene on a WebUI-started thread (2026-09-27)

**Symptom:** Cuddle started from TargetMenu; a later stop narrated "Bob and Camilla Valerius finish." (no intent). Log: `CreateCreator intent:  … speaker: None` right after `Scene_Creator.StartScene sid:0`, then `Setup sid:1` and both sid:0 / sid:1 doing `SetPosition` for thread 0; `Action_Stop` → `AnimationEnd sid:1`.

**Cause:** `Creator.StartScene` → `model.StartThread()` takes ~1 s before `CreateSceneByCreator` sets `thread_scene[tid]`. Any `GetSceneByActor` / `GetSceneByThread` in that window saw an animating/prepare thread with no bound scene and adopted it via `CreateCreator("", …)`.

**Fix:** `GetSceneByThread` create branch returns None while any thread actor still has the creator lock (`main.storage_actor_lock_key`, held until `Creator.Release()` after `CreateSceneByCreator`) — `ThreadHasCreatorLockedActor`.

## TargetMenu stop did nothing / explain never opened (2026-09-27)

- **explain:** `window.prompt` (and likely `window.confirm`) does not show anything in PrismaUI (Ultralight), so the handler returned as if cancelled. Text entry goes through the shared `#stop-dialog-overlay` (`stopDialogOpen(owner, onPick, explainOnly)`).
- **stop / silent:** `tmFireStop` used `applySceneMenuDraftToSceneInfo`, which copies the SC draft (`mode`, `scene_sid`) into `selectedSceneInfo()`. When SC was a creator draft, the commit carried `_scene_sid:-1` and `WebUI_OnSceneInfoCommit` silently skipped it. Stops now set `pendingStop` directly on the target actor's live SceneInfo (`tmLiveSceneInfo`).

## Scene view sticky `show_scene_panel` (2026-09-27, reworked 2026-09-28)

- One **Scene** main panel (`scene_panel`) replaces the separate Scene Menu / Description Editor entries: C++ shows the Description Editor when the ControlPanel target is in SexLabAnimatingFaction, else Scene Creator. The old `scene_creator_panel` / `description_editor_panel` keys are aliases.
- C++ `ActionCatalog` `g_showScenePanel` is set by every `SwitchMainPanel` to the Scene view and cleared **only** by the shared main-panel **Close** on it (`onSceneCreatorResult` `_action:"close"` for Scene Creator, `onScenePanelClose` for the Description Editor). `"cancel"` (Escape release of a Papyrus creator), Escape, Cancel and overlay hide/reset leave it set. In-memory only — resets on game restart, not saved.
- While set, `WebUI_MaybeRestoreScenePanel` (hotkey open + ControlPanel actor change) opens the Scene view for any focus actor, but only while the selected main panel is None or Scene: another selected view (Lover's Ledger, Settings, Log, ...) stays on an actor change. With it cleared, the hotkey no longer opens the Description Editor mid-scene (pick **Scene** from the views pulldown once).
- Picking another main panel / None from the pulldown does not clear it — the Scene view returns on the next hotkey open (overlay hide/reset leaves the selection at None) or on a target change while the view is None, by design.
- Scene start/end inside `AnimationStart` / `AnimationEnd` cannot rely on the faction check (it may not have changed yet), so the scene tells C++ which panel to show (`WebUI_RerouteScenePanel(inScene)`).

## Description Editor animation filter lists one animation (2026-09-29)

- An active scene push's `_tags` (`Scene.psc` `JMap.setStr(obj, "_tags", GetTagsString(anim))`) are the **playing animation's** tags, not the include-tag filter. `SceneInfo.mergeFromState` copied them into `info.tags` → `copySceneInfoToSC` → `SC.tags`, and `scBuildFilter` sent `_must_tags` with `_require_all`, so the animDB matched only that animation.
- **Rule:** `mergeFromState` takes `_tags` as filter tags only for creator states; the scene push handler puts active `_tags` on the playing animation's `lastAnims` row.

## Papyrus runs while the WebUI pauses the game (2026-09-28)

**Symptom trap:** "apply this when the game unpauses" cannot be done by sending the commit right away and relying on the pause: the overlay pause stops game time, not the Papyrus VM (seed and commits run while paused). Only SexLab work that needs game time (`GoToStage` → `Advancing`, playback) waits.

**Rule:** hold a deferred change in JS and send it on unpause (Description Editor **play**) or a commit close — the Description Editor's pending animation pick (`DE.pendingSwitch`, `deSendPendingSwitch`) works this way. Cancel then only has to drop it (or restore the Cancel snapshot if it was already sent).

## Description Editor actor-table edits never reach a live scene (2026-09-26)

**Symptom:** Start a scene, open the Description Editor, toggle a live actor's `O` (orgasm) or
`dressed` cell in the actor table, Save. The animation's `_local_/<registry>.json` file is written
correctly, but the running scene's own state does not change, and closing/reopening WebUI shows the
toggle reverted. No speaking-modifier chip added the same way survives either. `SkyrimNet_SexLab.log`
shows `onAnimRegistrySave` → `AnimationDB::SaveAnimLocal` on every save, but no
`skyrimnet_sexlab_scene.SetPosition` trace, which only fires from `WebUI_ApplyLivePositions`.

**Cause:** `deSaveToDisk()` only attaches `_scene_sid` to the save payload (so Papyrus's
`WebUI_OnAnimRegistrySave` will call `sl_scene.WebUI_ApplyLivePositions`) when
`deActiveSceneForRegistry(DE.focusRegistry)` finds a match. Its scene-bound branch required
`picked.activeRegistry === reg`, a strict string compare — `reg` (`DE.focusRegistry`) can carry
AnimDB casing (lowercase, e.g. `ace_headpat`) while a live scene's `activeRegistry` keeps SexLab's
own casing (e.g. `Ace_Headpat`), so the match silently failed and `_scene_sid` was never sent. Every
DE actor-table edit then only ever reached the animation's own DB defaults, never the running scene
— exactly the documented "unbound" behavior, but happening even when the editor was scene-bound.

**Fix:** when `deIsSceneBound()` is true, `deActiveSceneForRegistry` now trusts the explicit pulldown
pick directly and drops the registry-casing check entirely (the user's binding IS the sync target).
Its unbound fallback (browsing the Animations list, no scene pulldown pick) still matches by
registry, now via `deRegEq` instead of `!==`, matching the case-insensitive convention used
everywhere else in this file (`deFindAnim`/`deEnsureFocus` already special-case this).

**Rule:** any DE/Scene Menu code that matches a scene by registry string must go through `deRegEq`
(SexLab casing vs AnimDB's lowercase), never `===`/`!==` directly — and when the user has explicitly
bound to a specific scene via a pulldown, prefer that explicit binding over any registry re-match.

## SkyrimNet "First argument to contains must be an array" (2026-09-26)

**Symptom:** SkyrimNet logs `First argument to contains must be an array` while a scene is running.
`threads.json` shows one actor (a DOM slave, after a load) with no `speaking_modifiers` key at all,
and no `no_orgasm`/`dressed` either; the other actor has `"speaking_modifiers":[]`.

**Cause:** `EnsureActorArraysLargeEnough()` recreates dead `position_objs[i]` as empty maps and relies
on `RestorePosition()` to refill them, but `RestorePosition()` returns early when the actor has no
persisted `tid`. The empty slot is then snapshotted into `thread_obj.actors`, and the prompts'
`set speaker = actor_record` followed by `contains(speaker.speaking_modifiers, ...)` fails.

**Fix:** a recreated slot gets `SetSpeakingObj(i, "")` before `RestorePosition()`. The activity and
narration prompts also set `speaker.speaking_modifiers = []` when it is missing or null.

**Rule:** any prompt field passed to `contains()` must always be an array. Seed it where the object
is created, and guard it in the prompt.

## JSON store handles from a save can alias new objects after a game restart (2026-09-26)

**Symptom:** right after loading a save, the LLM thread JSON is `"Threads":[NULL]`
(`JsonLowerCaseKeys failed, raw={"Counter":..,"Threads":[NULL]}`), and `SkyrimNet_SexLab.log` shows
`dead handle 0x.. (slot=N alive=true gen=1/0 session=2/2)`: the handle's session equals the slot's
but the generation doesn't. Per-position settings behave randomly for the rest of the scene.

**Cause:** the session tag in each handle was meant to make every handle saved into a Papyrus
member fail after a load. But `g_session` started at 1 in every game process and only counted
loads, so the first load of every run was session 2. A save made during session 2 of one run and
loaded as session 2 of the next run carries handles that pass `isExists` as soon as the same
slot/generation is reused. `thread_obj`/`position_objs[i]` then silently pointed at some other
object, which got freed or overwritten. `OnNewSession` also never freed anything, so every load
leaked the previous session's nodes.

**Fix:** `OnNewSession` now empties the store, and picks a session that is never the loaded save's.
The save's session is recorded in the SKSE co-save (`plugin.cpp`, unique ID `SNSX`, record `JSES`).
Sessions start at 32, so saves from older builds (sessions 1, 2, 3...) can't collide either.

**Rule:** a handle-validity scheme for anything persisted in a save must be unique across game
restarts, not just across loads within one run.

## JSON store: a retained handle is copied, not linked, when attached (2026-09-26)

**Symptom:** writes to a Papyrus-held handle never show up in the container it was attached to,
or show up one refresh late. No log line. Seen as `thread_obj.actors` in the LLM thread JSON lagging
one update behind `position_objs`, `orgasm_narrated` silently resetting on the Dom Combined
fallback (possible double narration), and earlier as Scene Creator speaking modifiers never reaching
the Description Editor (`SetSpeakingObj`).

**Cause:** `SNSL_JValue.retain` is not a no-op (its doc comment used to claim it was). In
`AttachChild` (`JsonStore.cpp`), an unowned handle with `retainCount > 0` is **deep-copied** into the
container, not reparented; this is intended for snapshot roots like `last_ended_obj`. Freeing or
clearing a container only *detaches* its retained children, so re-attaching one later copies again.
`position_objs[i]` was retained at creation and then `setObj`'d into `actors_objs`, so `actors_objs`
only ever held copies, and anything that read or wrote through `actors_objs` worked on a copy.
`Release`'s `clear(thread_obj)` + re-`setObj(actors_objs)` and `Initialize`'s legacy
`removeKey(thread_obj, "actors")` scrub did the same to `actors_objs` itself.

**Fix:** `position_objs[i]` is now the only live copy of each slot. `actors_objs` is a snapshot array
refreshed by `RelinkActorsObjs` (end of `AlignActors`, and in `GetThreadObj` after its
`updateactor` loop), and nothing reads or writes through it. `ResetActorsObjs` recreates `actors_objs`
(attach then retain) instead of re-attaching it.

**Rule:** attach first, then retain. Never `setObj`/`addObj` a retained handle and then expect later
writes to it to be visible in the container. If a retained root must appear inside another tree,
treat the embedded value as a snapshot and re-attach it after the last write. Also true for
`StorageUtil`-cached handles: `StorageUtil` survives a save load, so check them with `isExists`
(see `GetObjFromActor`).

## JSON store handles die on every save load (2026-09-25)

**Symptom:** Scene Creator sets an explicit speaking modifier / orgasm choice (visible correct in the
Scene Creator's own setup trace), but it never reaches the Description Editor — `SetPosition` traces
right after show the value already lost (`speaking_modifiers: {}`). `SkyrimNet_SexLab.log` around the
same timestamps is full of `dead handle 0x.. (slot N out of range)` and `AttachChild: attaching a
dead handle .., storing no-value instead`. The LLM thread JSON shows `"Actors":[NULL,NULL]` and
`Get_Threads json:{}`. Three separate lock-flag fixes for this bug (`speaking_locked`, then
`orgasm_locked`) landed and compiled clean but never actually took effect in-game, because the writes
they guarded were themselves landing on dead handles.

**Cause:** the C++ JSON store (`SKSE_Source/src/JsonStore.cpp`, `12c0ca4`) is in-memory only, with no
save-game serialization of its own. `OnNewSession()` (`JsonStore.h:138-141`) runs on every
`kPostLoadGame`/`kNewGame` and deliberately invalidates every handle that a Papyrus member variable
carried through the save (that member variable *is* serialized — it's just an int — so it survives as
a stale, now-meaningless handle). Most retained members in `SkyrimNet_SexLab_Scene.psc` /
`_Scene_Manager.psc` already re-check `SNSL_JValue.isExists(...)` before use and recreate on failure
(`thread_obj`, `actors_objs`, `victim_faction_forms`, `user_anim_defaults`). `position_objs[]` had the
same per-slot `isExists` recreate loop, but it lived inside `EnsureActorArraysLargeEnough()` behind an
early-return: `if position_objs && orgasm_messages && size <= position_objs.length && ...` — true
again as soon as a save reloads into a scene slot that's already the right length, so the recreate
loop never ran and every subsequent write silently no-op'd onto a dead handle for the rest of that
scene's life. `Scene_Manager.psc`'s `last_ended_obj` had no `isExists` check at all, so after a load
it could attach a dead handle into `BuildAllSceneInfosJson()`'s `_scenes` array as a `null` entry —
on the JS side `SceneInfo.keyFromState(null)` resolves to `'new'`, clobbering or corrupting the Scene
Creator draft.

**Fix:** `EnsureActorArraysLargeEnough()` no longer early-returns past the per-slot `isExists` loop —
only the *resize* step is skipped when the arrays are already long enough; the recreate loop always
runs. `last_ended_obj` now checks `isExists` before being attached, and resets to `0` when dead.

**Rule:** any handle a Papyrus **member variable** (something that survives across a save/load, not a
local built and consumed within one function call) holds from this JSON store must be re-validated
with `SNSL_JValue.isExists(...)` immediately before every use, and recreated if dead — never gated
behind a "we already have one of the right shape/size" shortcut, because "already have one" is exactly
the case a stale post-load handle satisfies. Grep `dead handle` / `attaching a dead handle` in
`SkyrimNet_SexLab.log` to confirm this class of bug (since 2026-10-07 `isExists` / `isMap` / `isArray` /
`isFormMap` probe silently, so every logged `dead handle` is a real use); it only reproduces after a save load, not on a
fresh game, so always test lock/persistence fixes against a loaded save.

**2026-10-18:** a user log had about 300 `dead handle … session=17/18` lines after a load, in bursts of
2 reads then 4 accesses on one handle every engine tick. That pattern matches `Mirror_Apply` on the
`GetObjFromActor` handle exactly. `GetObjFromActor` already probes `isExists`, so how the handle got
through is **not yet proven**. `Mirror_Apply` / `ApplySexLabVoice` now re-probe at the use site.
`Resolve` now logs each dead handle **once per session**, and every `SNSL_*` native carries the VM
stack ID (`WithCaller<Fn>` in `Papyrus_Json.cpp`), so that one line also writes the calling Papyrus
stack to `Papyrus.0.log` via `TraceStack`. If the problem returns, read the caller there instead of
inferring it from access patterns.

## The .pex and the .dll deploy in opposite directions (2026-09-23)

**Symptom:** the C++ JSON store (`SNSL_JMap`/`SNSL_JArray`/`SNSL_JValue`/`SNSL_JFormMap`,
`SKSE_Source/src/JsonStore.cpp`) compiled clean, the Papyrus side compiled clean and called the new
natives, but in-game the Description Editor **scene:** pulldown was still empty and
`BuildWebUISceneMenuState`'s trace showed `stage:0/0` — a value that can only come from a native
call silently returning its default. No `JsonLowerCaseKeys: parse failed` at all this time (the old
slow walker wasn't even on the path anymore), and the build finished in 83ms, not ~9s — both signs
the *new* code was running, just with dead natives underneath it.

**Cause:** this repo's `Scripts/Source/` compiles (`compile: pyro`) **into** the repo itself
(`skyrimse.ppj`'s `Output="Scripts"`), which is the git-tracked, MO2-**enabled** mod — so every
Papyrus change reaches the game immediately. But `SKSE_Source/CMakeLists.txt`'s
`MOD_FOLDER_NAME` was `"SkyrimNet SexLab"` (with a space) — a different, MO2-**disabled** release
mod (see the entry below). The DLL build was deploying **out** to a folder nothing loads, while the
`.pex` files were deploying **in** to the folder that does. `SkyrimNet_SexLab.log`'s boot block
only ever registered four Papyrus modules (WebUI/Utilities/API/AnimationDB) — no `Json Papyrus
functions registered` line — because the stale, three-day-old DLL checked into
`SKSE/Plugins/SkyrimNet_SexLab.dll` was what actually loaded. A binary grep confirmed it: the fresh
build artifact contained `SNSL_JMap`; the checked-in one didn't.

**Fix:** `MOD_FOLDER_NAME` is now `"SkyrimNet_SexLab"` (no space) — this repo's own folder, same
place `.pex` files land. `SKSE/Plugins/SkyrimNet_SexLab.dll` is therefore both the live path and
the checked-in shipping copy; expect it to show as modified after every C++ rebuild, exactly like
the `.pex` files do after a Papyrus recompile.

**Rule:** if a change to `SKSE_Source/` doesn't seem to take effect in-game, don't assume the logic
is wrong before checking deployment. Count the `... Papyrus functions registered` lines at the top
of `SkyrimNet_SexLab.log`'s boot block — there is one per `papyrus->Register(...)` call in
`plugin.cpp`; if one is missing, the loaded DLL predates that registration and no amount of C++
logic fixing will help until the deploy target is right. A binary grep for a distinctive string
from the new code (`grep -c "SomeNewSymbol" SKSE/Plugins/SkyrimNet_SexLab.dll`) confirms which
build actually loaded.

## Recompiled Papyrus scripts did not reach the live game — theory refuted (2026-09-22)

**Original (wrong) theory, kept here so a future session doesn't re-chase it:** it looked like the
game was loading a stale, disabled release mod (`C:\Skyrim\dev\mods\SkyrimNet SexLab`, with a
space) instead of this dev repo, because two rounds of fixes retested identically broken.

**Refuted:** checked every `+` (enabled) line in the active profile's
`C:\Skyrim\dev\profiles\SkyrimNet SexLab\modlist.txt` — only `+SkyrimNet_SexLab` (this repo, no
space) ships `Scripts/SkyrimNet_SexLab_Scene.pex`; `-SkyrimNet SexLab` (with space) is **disabled**
and not loaded at all. `C:\Skyrim\dev\overwrite\` (MO2's always-highest-priority folder) had no
stale copy either. The game session that reproduced the bug again booted (`SkyrimNet_SexLab.log`)
**after** the last relevant `compile: pyro` run, so the freshly compiled, actually-fixed script was
what the game loaded — and the bug still reproduced. The fix that round was genuinely live and
still wrong; see "JContainers garbage-collects mid-serialization" below for the real cause.

**MO2 layout reference** (still accurate, kept for any future deployment question):
- MO2 instance root: `C:\Skyrim\dev\`. Mods: `C:\Skyrim\dev\mods\<mod name>\` (dev repo is
  `SkyrimNet_SexLab`, no space).
- Active profile: `SkyrimNet SexLab`, modlist at
  `C:\Skyrim\dev\profiles\SkyrimNet SexLab\modlist.txt` — `+` = enabled, `-` = disabled.
- `C:\Skyrim\dev\overwrite\` — MO2's always-highest-priority virtual mod folder.

## Description Editor dressed toggle used wrong strip API (2026-09-22)

**Symptom:** Toggling **dressed** on a live scene position in the Description Editor and saving
did not change the actor's clothing in-game. `SkyrimNet_SexLab.log` showed
`Outfit_Dress ... style:silently narration:silent` immediately followed by
`UnStoreStrippedItems ... attempting to get stripped items: found none` and
`Outfit_Dress ... has no stripped items` — no error, just a clean no-op.

**Cause:** This mod has **two independent, non-interoperable dress/undress mechanisms**:
1. `main.StoreStrippedItems`/`UnStoreStrippedItems` (`SkyrimNet_SexLab_Main.psc`) +
   `Outfit_Dress`/`Outfit_Undress` (`SkyrimNet_SexLab_Actions.psc:356-387`), which call
   `sexlab.StripActor`/`UnStripActor` and cache the removed forms under our own `StorageUtil`
   key. This pair is for **out-of-scene** actions (Target Menu, chat-triggered "undress me")
   where no SexLab thread is managing the actor.
2. SexLab's own per-thread stripping: `sslActorAlias.Strip()`/`UnStrip()`
   (`SexLabFrameworkAE_v166b/scripts/Source/sslActorAlias.psc:1656-1764`), called automatically
   when a thread's animation starts, storing removed items in the alias's own private
   `Equipment` array. This is what actually undressed the actor for the scene.
`WebUI_ApplyLivePositions` (`Scripts/Source/SkyrimNet_SexLab_Scene.psc`) called mechanism (1)
for a **live scene actor**, whose clothes were stripped by mechanism (2) — mechanism (1)'s cache
was empty by construction, so it correctly detected "nothing to restore" and did nothing.

**Fix / rule:** Code that touches a live scene's clothing must go through
`thread.ActorAlias(actor).Strip()`/`.UnStrip()` (already used elsewhere in `Scene.psc`, e.g.
`:725`, `sslActorAlias actorAlias = thread.ActorAlias(akActor)`) — the same object that owns the
actor's current stripped state — not the standalone `main`/`Outfit_Dress`/`Outfit_Undress` pair,
which stays correct only for actors with no active thread. Note `sslActorAlias.UnStrip()` is a
no-op if `DoRedress` is false for that actor (victim + SexLab MCM "redress victim" off, or
`NoRedress` explicitly set) — that's existing SexLab MCM behavior, not a bug in this mod.

## JContainers garbage-collects mid-serialization, not a VM fault (2026-09-22, corrected 2026-09-23)

An earlier version of this entry ("Papyrus VM silently returns None under overlay pause") blamed
the Papyrus VM itself degrading under load/pause and shipped two guards
(`piece == ""` substitution in the JSON walkers, an empty-`Registry` skip in `BuildInThreadAnims`)
that **never fired across 5 fresh repros** and did not fix the bug. The real cause, found by
reading `JContainers64.log` instead of guessing further:

**Symptom:** Description Editor **scene:** pulldown never offered the live scene.
`SkyrimNet_SexLab.log` showed `JsonLowerCaseKeys: parse failed`, and the raw payload it was fed
contained an uppercase, unquoted `NULL` token repeated dozens of times as bare array elements —
and, in the worst captures, whole keys (`_in_thread_registries`, `_mode`, `_positions`) missing
from the object entirely.

**Cause:** the Papyrus JSON walker (`SkyrimNet_SexLab_Utilities.psc`'s `JMapToJson`/`JArrayToJson`/
`JFormMapToJson`/`JIntMapToJson`) took **~9 seconds** to serialize a ~65-animation scene payload —
hundreds of Papyrus↔native round trips plus repeated string `+=`. JContainers garbage-collects
**unowned** temporary objects on a ~10 second lifetime, and nothing on this build path was ever
retained (`BuildAllSceneInfosJson` even called `JValue.release(root)` with no matching retain). So
JC destroyed the object tree **while the walker was still reading it**. Proof:
`…\SKSE\JContainers64.log` showed `Warning: access to non-existing object with id 0x3064`
repeated (331 times across one session), and the per-object-id warning counts (59, 63, 57, 131)
matched the per-repro count of corrupt elements exactly. A call on a dead JC handle returns a
*None string*, which the Papyrus VM renders as the literal 4-character text `NULL` — which is
**not** `== ""`, so the existing "substitute null for an empty piece" guards could never catch it.
The same dead-handle failure made `JMap.nextKey` return a None string too, silently truncating the
enclosing map — hence the missing keys in the worst captures.

**Fix:** replaced JContainers with a C++ JSON store in this mod's own SKSE plugin
(`SKSE_Source/src/JsonStore.{h,cpp}`, Papyrus-facing as `SNSL_JMap`/`SNSL_JArray`/`SNSL_JValue`/
`SNSL_JFormMap`) for the scene-menu build path. No garbage collector — a node lives until its
owning root is explicitly released — and serialization is one native call (`SNSL_JValue.dump`)
instead of the Papyrus walker, so there is no multi-second window for anything to collect. See
`checkpoints/skse-scene/` for the staged migration (this fixes the reported pulldown bug; the rest
of this mod's ~870 remaining JContainers call sites migrate in later stages, with JContainers and
the new store coexisting via small JSON-string bridges until the last file moves over).

**Second victim, `GetThreadsJson` (2026-10-18):** a user (0.35.2 and 0.36.1) got a third-party
"JMapValueToJson … stuck in a recursion loop" dialog about 15 times in a row, then a crash a few
minutes later. `Get_Threads json:` in `SkyrimNet_SexLab.log` held **another mod's data**
(`{"Area":"face","name":"Sob 2","section":"Tears","texture":"drool\\sob2.dds","Threads":{…}`),
with our `counter` missing, and `Papyrus.0.log` showed `StackFrameOverFlow` in
`JMapToJson → … → JArrayToJson → … → JMapToJson`. The cause was the same as above, with a worse outcome:
`GetThreadsJson` held an unretained JC root and array across its slow scene loop. JC collected them
and handed the ids to another mod. `setObj(obj, "threads", threads_array)` then linked that mod's
objects into a cycle, and `JValue.release(obj)` (with no matching retain) freed that mod's data. Moved
to the JSON store. The JC walker now caps depth at 32. **Rules:** never `JValue.release` a JC object
you did not `retain`. Never hold an unretained JC handle across anything slow (SexLab calls, loops
over scenes, P+ legacy getters). Prefer the JSON store for anything you build yourself.

## WebUI script aborts at load: TDZ from hidePanel (2026-09-20)

**Symptom:** TargetMenu **Custom** no longer opened the Scene Selector; no panel logic after ~line 7286 of `index.html` existed.

**Cause:** `hidePanel('description_editor_panel')` runs **during script load**. `concealMainPanel` called `deSetLocked`, which read `let deLockTimer` declared ~1800 lines later → `ReferenceError` (temporal dead zone) → the whole inline script aborted, so `ssCustom`, `configureSceneCreator`, DE code and the `window.on*` handlers were never defined. A parse-only check (`new Function`) does not catch this.

**Fix / rule:** Anything reachable from load-time `hidePanel` / `concealMainPanel` / `revealMainPanel` must not touch `let`/`const` declared later in the script (use `var` or function declarations). Verify by *executing* the page (headless Chrome with `window.onerror` capture), not just parsing it.

## Description Editor scene pulldown anim-only / empty names (2026-09-19)

**Symptom:** Live Nina+Bob AP Anal scene; DE **scene:** option showed only **AP Anal**; names row hidden.

**Cause:** `BuildWebUISceneMenuState` used `Actor[] positions = None` then `positions = thread.Positions`. Papyrus cannot assign `None` to `Actor[]` (`Cannot cast from None to Actor[]` / mismatched `::temp410`). Seed still returned `_mode: active` with anim name and **empty `_positions`**. JS `deSceneOptionLabel` fell back to anim-only; `deRenderNames` hid the row.

**Fix:** Do not initialize `Actor[]` to `None`. Read `thread.Positions` only when truthy; if empty, still emit slots from `position_objs` (`name` / uuid / formid). Trace `positions` count + names on seed. Overlay: option label `Nina, Bob: AP Anal`; header `Description: AP Anal`; names row `names: … tags: ` chips (Tags section removed). Pyro-compile Scene (+ Menu for `WebUI_ConfigureFocusScene`).

## WebUI mouse freeze / text fields (2026-09-19)

**Symptom:** WebUI open blocks the mouse cursor; hard to click or type in Description Editor textareas.

**Cause:** `KeyHandler::ProcessEvent` returned `kStop` for the whole `InputEvent` batch while the overlay was visible. Skyrim delivers keyboard, mouse-move, and mouse buttons in one linked list per frame; `kStop` prevented downstream sinks (including cursor handling) from seeing mouse events.

**Fix:** While visible, run Escape/menu callbacks, **unlink** SKSE keyboard `kButton` and `kChar` only (block mod `RegisterForKey`), always return `kContinue`. PrismaUI mouse and text input use Win32; stripping SKSE keyboard does not block HTML field typing.

## Description Editor empty animation list (2026-09-19)

**Symptom:** Description Editor opens but the Animations table is empty (or clipped below the filter).

**Cause:** DE open did not arm filter downgrade or seed positions like Scene Menu. Default `gender` filter with `_actor_count: 0` and 0/0 gender totals matched no AnimationDB rows (`actor_count` optional treated `0` as set). `SC.filterBy` was already `gender`, so `scArmFilterDowngrade` never ran. In-thread stub rows were wiped on 0-result queries. CSS gave every `.de-section` `flex: 0 0 auto` inside `overflow: hidden`, clipping the anim list. In-scene hotkey only restored DE when `g_animationPanelPreferredOpen` (last selected main panel).

**Fix:** DE open calls `scArmFilterDowngrade`, seeds/enriches positions on creator/`new`, omits `_actor_count`/gender match when no positions. `MatchesFilter` ignores `actor_count ≤ 0`. Anim queries merge `_also_registries` via `GetByRegistry`. DE anim section fixed 50% height. `WebUI_MaybeRestoreAnimationPanel` always opens DE when focus is SexLab-animating. `SceneInfo.hasActor` uses `formIdU32` for ESL FormIDs.

## Description Editor Bob, Bob names / scene pulldown (2026-09-19)

**Symptom:** Names row showed **Bob, Bob** for a Nina+Bob scene, or Target+Player when browsing with no target.

**Cause:** DE used Target/Player fallbacks without live `thread.Positions`; `DE_FALLBACK_NAMES[1]` is literally `"Bob"`. Stale SceneInfo when overlay stayed open through AnimationStart (no Papyrus configure). No explicit scene pick — focus-based SceneInfo bind alone did not lock the in-thread animation.

**Fix:** DE **scene:** pulldown (None + active scenes labeled `pos0, pos1: anim`). Scene selected → hide Filter/Animations, names from scene positions, current = `activeRegistry`. None → show browse list; names Target+Player only with valid target, else Alice–Pat only. `WebUI_ConfigureFocusScene` before DE hotkey restore; `WebUI_ConfigureIfOverlayVisible` on AnimationStart/StageStart; `seedSceneInfos` merges live fields into existing `scene:sid` entries; animation-menu positions include `_form_id`. Placeholder names skip collisions with already-used names.

## AniDescriber HKX fill on hold (2026-09-17)

Runtime missing-stage fill is **authored anidata → earlier authored stage (Papyrus) → `GetDescriptionFromTags`**. `AnimationDB::GetStageDescription` does not call AniDescriber. No `Debug.Notification("Missing descriptions, inferring")`. AniDescriber / `HkxAnim` compile into the DLL with `SKYRIMNET_ANIDESCRIBER_HKX=0` (does not restore `anim_events`). Source stays in tree for offline spline work.

**Historical quirks (when HKX is resumed):** empty `anim_events` after schema ALTER → `AnimDb_NeedsEventBackfill` forces rebuild. XPMSE dual skeleton: pick NPC set (`bones_m` ≫ 18), not Ragdoll (~18). Debug `std::clamp` abort on inverted knot bounds in `ReadSplineVector` — guarded to fail clean (`hkx_sample_fail`). Spline decoder still returns `hkx_sample_fail`; tag narration expected until fixed offline.

## Start Sex hotkey DX 0 / unbound VkToDxScanCode (2026-09-15)

Enabled hotkey did nothing after `main`→`skse` merge. Papyrus: `Unbound native function "VkToDxScanCode"`. SKSE: `WebUI_SetHotkey dx=0x0 enabled=true` then `WebUI menu hotkey disabled`. No `ProcessHotkey`.

**Cause:** Dashboard `type:hotkey` stores VK (`220` = backslash). MCM `ApplyHotkey` converts with native `VkToDxScanCode` then `WebUI_SetHotkey` (DX). The loaded DLL had not registered that native, so Papyrus stored `0`. `WebUI_SetMenuHotkey` treats DX `0` as disable — it will also **unregister** a C++ bind. C++ `ApplyMenuHotkey` still read retired keys `sexlab.controls.editStageHotkey*`; manifest is `sexlab.editor.hotkey_enabled` / `sexlab.editor.hotkey`. `Config.h` / `Config.cpp` were missing from the tree so SKSE could not rebuild.

**Fix:** Restore Config. `ApplyMenuHotkey` reads `sexlab.editor.hotkey*`, leftover saved `43` → VK `220`, `MapVirtualKeyA` → `WebUI_SetMenuHotkey`. MCM: if `VkToDxScanCode` returns `0`, fallback DX `43` (`0x2B`) and do not call `WebUI_SetHotkey(0, true)`. Rebuild Release DLL. Expect `WebUI menu hotkey registered dx=0x2b` and no unbound native.

## Leash TargetMenu panel (2026-09-02)

- TargetMenu **leash** is `panel: leash`. SkyrimNet_Leashed ships the option JSON (`0700_leashed_panel.json`, `requiresPlugin: SkyrimNet_Leashed.esp`) **and** the panel script (`panelScript`). As of 0.35.2 the core overlay has no leash renderer, and `onLeashStatus` was removed. The old `0700_sexlab_leash.json` (stale `SkyrimNet_Leash.esp`) and `0700_leash.json` (unhandled `type: handoff`) were removed (2026-09-28).
- An older Leashed without `panelScript` shows "Unknown panel: leash". Leashed and SexLab 0.35.2+ must be updated together.
- Extension panels read mod state through `papyrusQuery` → C++ `onPapyrusQuery` (generic `script.fn(Actor)` String call), not through bespoke C++ bridges. Contract: [docs/reference/extension-panels.md](docs/reference/extension-panels.md).
- A panel script that loads but never calls `registerTargetPanel` for its kind is not re-run, because top-level `let`/`const` would throw on a second run. Only a failed `<script>` load is retried.

## AddActor -11 ForbiddenFaction after Edit Tags (2026-09-14)

Threesome Setup/locks/Yes/Edit Tags succeeded (35 Oral 3-actor anims). After the UI, `NewThread` + `AddActor(Nina)` failed. Papyrus: `ValidateActor(Nina) -- FALSE -- They are flagged as forbidden from animating` then `FATAL ... not a valid target for animation`. Edit Tags is not the failure — AddActor runs after the menu.

**Cause:** SexLab `ForbiddenFaction` (ValidateActor **-11**). A prior `CanAnimate` miss **adds** that faction; later checks hit “flagged as forbidden” first. MCM/manual forbid uses the same faction.

**Fix:** `EnsureSexLabActorsValid` before `SelectAnimations` and again before `NewThread`: `IsForbidden` → `AllowActor`, then `ValidateActor`. Still `< 0` aborts with name+code (no Yes/Edit Tags on a doomed start). AddActor failure logs `ValidateActor` again. If race/`CanAnimate` is the real reason, SexLab re-forbids and the code is no longer a sticky -11.

## Overlapping Action_Start shares creator sid:0 (2026-09-14)

SkyrimNet can queue the same start action twice (two LLM selections). Both `ModEvent`s run `CreateCreator`; `IsActive()` was still false until `Setup` finished latent `Game.GetPlayer()` and set `STATUS_ACTIVE`. Both claimed sid:0. The loser `Release()`d the shared creator (`num_actors = 0`, names/tags cleared). The winner called `StartThread` with no actors.

**Symptom:** `SexLab_Start_Giving` (or any start) logs Setup with actors, then `StartScene` with empty actors/tags. Papyrus: `SEXLAB - FATAL - Thread[0] - No valid actors available for animation`.

**Log trap:** `LockActorLock` `"X is locked"` used to mean **already locked** (failure). Success had no info trace.

**Fix:** `TryClaim()` sets `STATUS_SETUP` with no natives before `Setup`; second start gets the next pool slot. `StartScene` aborts before `NewThread` if `num_actors < 1`. `LockActorLock` sets StorageUtil immediately; `"already locked"` vs `"locked"`.

## Action eligibility cannot use Papyrus decorators (2026-09-14)

Category parents (`ShowComfort`, `ExpressPhysicallyNonsexually`, `Sexlab_Punish`, `SexLab_Sexual_Activities_One`/`Two`/`Three`) gated on Papyrus `sexlab_ostim_player == 0`. Eligibility `CallDecoratorDirect` does **not** live-call 1-arg Papyrus decorators: missing `arguments` logs `expects exactly 1 argument (EntityUUID), got 0`; with `currentActor` it logs `cache miss … returning empty`. Empty ≠ `0`, so the AND group fails and the whole tree (comfort / sex / punish / affection) stays hidden. Prompt-cache calls that pass an actor still return `'0'`.

**Symptom:** embedded eligible actions are only top-level native ones (`change_outfit`, DD lock/unlock, WAITHERE, DOM slave pack). Not Nina-specific.

**Fix:** native `get_global_value` / `skyrimnet_sexlab_ostim_player` on those six parents. `MCM.ApplyPluginConfig` `SetValue`s that global from `sexlab.ostim.player`. (The `sexlab_ostim_player` prompt decorator was removed on 2026-10-23.) Refresh Actions in Game Data Explorer.

## Hotkey SkyMessage: GetThreadByActor arity (2026-09-14)

Start Sex hotkey fired (`OnKeyDown` DX 43) but SkyMessage did not open when the crosshair target was already in SexLab. Papyrus: `Expected 2, got 1` for `GetThreadByActor(Actor akActor, bool any_state)` from `Menu.ProcessHotkey`. The VM never entered the function, so the log showed `failed to find thread` even though the SexLab thread existed.

**Cause:** `GetThreadByActor` gained `any_state`; Papyrus defaults are compile-time at the call site. `Menu.pex` still made a 1-arg call. Same trap: `Stages.EditDescriptions` / `SetOrgasmExpected` calling `GetSceneByThread(thread)` after that function gained two extra args.

**Fix:** cross-script callers pass every arg (`GetThreadByActor(target, true)` while `IsActorActive`; `GetSceneByThread(thread, false, true)`). Recompile callers after any signature change.

## MO2: installed release vs dev folder (2026-09-13)

Profiles can enable the packaged mod (`SkyrimNet SexLab`, space) while the git workspace (`SkyrimNet_SexLab`, underscore) is disabled. Compiling this repo then does **not** affect the running game.

**Symptom:** Dom melt DN works, but Combined last-stage still emits a second `" is orgasming."` for the slave (pre-`orgasm_narrated` / pre-window build). Or melt waits until the next StageStart (~tens of seconds) instead of flushing after `sexlab.orgasm.delay`.

**Tell from the log:** after a melt, expect `Combined stash`, `ArmOrgasmWindow`, then `OnUpdate` / `FlushOrgasmWindow`. Absence of those traces means the installed release `.pex` is loaded, not this repo.

**Fix:** enable the MO2 entry that maps to `C:\Skyrim\dev\mods\SkyrimNet_SexLab` (this workspace) and disable the installed-release folder for that profile.

## JValue.toJsonString is JC 4.2.13.1+ only (2026-09-13)

`JValue.toJsonString` landed in JContainers SE 4.2.13.1. Older `JValue.pex` (Wabbajack lists, Nefaram) logs `Static function toJsonString not found` and returns None; `ObjectToLowerCaseKeyJson` then fed `""` to `JsonLowerCaseKeys` and every decorator dumped `{}`. Papyrus cannot guard a missing native — the compiled `.pex` must not call it. Walk JMap/JArray/JFormMap/JIntMap in `JValueToJsonString`, then `JsonLowerCaseKeys`. Do not `writeToFile` a shared temp path (decorator spam + races).

## DOM masturbation is a synthetic thread, not SexLab (2026-09-13)

DOM solo masturbation is behaviour `masturbate` (idles / `DOMActionMasturbating`), not a SexLab `ThreadSlots` scene. `0050_sexlab_activity.prompt` presents it via `handler_dom.GetThreads()` merged in `GetThreadsJson`. DOM bio `0055` skips `masturbating.` on purpose so 0050 owns description + `_pleasure_` speaking rules.

SkyrimNet **blocks Papyrus decorators when any menu pauses the game** (`ExecuteDecorator: Blocking VM call … because game is paused`). That is not `isTimePaused`. `0050` then falls back to `threads.json`. (Since 2026-10-23 our decorators are C++, so this no longer applies to them; see the top entry.) `DOMOnBehaviourChange` is a queued ModEvent sent after `EnterWait()`, so the next paused prompt can still see the start dump. Skip a thread in `0050` / `0550` unless an actor is in `SexLabAnimatingFaction`, `OStimActorCountFaction`, or `DOMActionMasturbating`. Sibling start/stop actions dump `threads.json` synchronously; `Handler_DOM` still refreshes on behaviour change for wheel-menu / NPC stops.

Sibling `SkyrimNet_DOM_API.GetThreads` walks `DOM02.actorAliases` / `GetMaxActorCount` (same as capture scan). `GetActorCount` / `actorArray` lag until `UpdateActorArray`. Skip when `IsBusy` so a live SexLab scene is not double-listed.

## YAML `>` is not a comparison operator (2026-09-13)

Unquoted `comparisonOperator: >` is a YAML folded block scalar, so SkyrimNet stores a blank operator. `SEXLAB_STOP` then logs `blank comparisonOperator; the rule always evaluates false` and EligibilityChecker `Unknown comparison operator ''` on every pass — Stop never becomes eligible while animating. Quote it: `comparisonOperator: ">"`. `<` and `==` can stay unquoted; quoting `>` (and `<` for consistency) is required.

## Dom player-orgasm tease is not slave climax (2026-09-13)

`DOM_Mind` sends `{name} squirms under your grasp as your orgasm submerges you` when the **player** climaxes. That is not a Dom slave orgasm. `Handler_DOM.DOMSlave_Orgasmed` must refuse it (no `OrgasmCustom` / DN). Sibling Dom Events skips it in `OnNotifcationSkip` and only routes melt phrasing to the handler. Oral `orgasm_expected [0, 1]` plus Combined skip of `dom_slave` already omit the giver; do not let the tease override that.

## Dom slave orgasms despite orgasm_expected 0 (2026-09-20)

**Symptom:** `B_B_FFMLaySrv` (`orgasm_expected [0,1,1]`, Nina `no_orgasm:1`): log `DOMSlave_Orgasmed --- OrgasmCustom for Nina`, flush `Nina is orgasming.`, `total_orgasm` 0→1.

**Cause:** DOM registers `HookOrgasmStart_DOM<id>ORGASM` / `SexLabOrgasmSeparate` and rolls its own orgasm (`DOM_Mind.handleSexOrgasm` → `IsOrgasmingAfterArousal`). SexLab `DisableOrgasm` does not apply, and DOM has no per-scene disable; `should_be_noorgasm` only shifts the chance (can raise it). `Scene.OrgasmCombined` / `OrgasmIndividual` honored `no_orgasm`, `OrgasmCustom` did not.

**Fix:** `Scene.OrgasmCustom` returns early when `no_orgasm==1`. DOM's internal state still counts the orgasm.

## OrgasmEngine: DOM slave stuck at 100%, never orgasms (2026-09-29)

**Symptom:** Nina (`dom_slave:1`) reaches 100% on the HUD but never orgasms. The log shows no `OrgasmEngine: orgasm` and no DOM melt.

**Cause:**
- The engine blocked every DOM slave (`SetSceneBlocked(… || IsDOMSlave)`) so that DOM could decide.
- DOM only rolls a sex orgasm inside SexLab's orgasm hook (`handleSexOrgasmEvent` → `handleSexOrgasm`).
- The engine runs with `DisableAllOrgasms`, so that hook never fires and DOM never rolls.

**Fix:** DOM slaves are now DOM-driven (`SetDomSlave`) instead of blocked.
- Engine gains (passive, Arouse, Calm) go to DOM's `arousal_factor` through `Effect_DomSync` → `Handler_DOM.AddArousal`.
- After each rise, if `CouldOrgasm`, the engine calls `mind.handleSexOrgasm`. DOM decides.
- The HUD bar is DOM's `arousal_factor` in steps of 100 (`SetDomStep`): the fill is the position inside the step and the label comes from DOM's real state. An earlier bar of score plus the scene's arousal reached 128% while `is_aroused_for` was 0, so nothing could happen. `is_aroused_for` above 0 is what allows an orgasm, and below `arousal_factor` 100 DOM's rolls for it exit at once (lust potions excepted). A scene adds only about 1 per step and 0.6 per Arouse press, so most slaves stay at "orgasm impossible". `enjoyment` is still the score (`OrgasmMeter`) plus `domProgress` + Arouse - Calm, for the engine and the SexLab mirror. The score uses only the acts played (`PlayedBase`), as DOM's rolls do. The text over the bar end is `OrgasmProbability`, the chance the roll succeeds with the random terms averaged out. DOM's `block_orgasm` and `abuse_type` are private variables, so they cannot be read (`sex_is_non_consensual` stands in for `abuse_type`).
- A DOM slave's `enjoyment` is `Handler_DOM.DomLevel`, from DOM's real state. Score plus scene arousal reached 100 at arousal 22 with orgasm impossible, so prompts said "on the verge of orgasm". Arousal points cannot replace it: `is_aroused_for` is the gate, and one slave orgasmed at 37 arousal after being impossible at 98. `speaker.arousal` was never set for anyone (always -1); it is now the level for DOM slaves only.
- A melt calls `NoteExternalOrgasm(slave, "dom")`.
- Do not bring back the block, and do not let the engine `Fire` DOM slaves except through a forced WebUI request.

## Start Sex hotkey live-reload (2026-09-13)

Dashboard `sexlab.editor.hotkey_enabled` / `sexlab.editor.hotkey` used to apply only from `MCM.Setup` (load) and `OnConfigOpen`. Enabling the hotkey in the SkyrimNet dashboard did not `RegisterForKey`, so SkyMessage never opened until MCM or reload. `SkyrimNet_OnPluginConfigSaved` (SKSE `SendModEvent`: `eventName`, `strArg`, `numArg`, `sender`) now calls `ApplyPluginConfig`. Pre-VK saves stored DX `43` for backslash; `ApplyHotkey` treats `43` as VK `220`. Do not enable this hotkey on the same key as SkyrimNet_Leashed’s panel (both default `\\`).

## SkyrimNet Beta 25 content plugin (2026-09-12)

Beta 25 does not read `prompts/`, `config/triggers/`, or `config/actions/`. Canonical LLM content is `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/` (`manifest.json` `id` must equal the folder name). The same actions and prompts are also copied to `config/actions/` and `prompts/` so pre-0.25 SkyrimNet still loads them (`tools/sync_legacy_skyrimnet_content.py`; do not edit those copies by hand). Prompt paths inside the plugin are unchanged (`prompts/helpers/sexlab/…`, submodules). Action YAML filename (before `.yaml`) must equal the in-file `name` (case-insensitive); keep `name` casing. Settings schema stays at `config/plugins/SkyrimNet_SexLab/manifest.yaml` (`schema.fields` + `defaultValue`; `plugin.name` SkyrimNet_SexLab, `sexlab.*` keys) — that is not a content-plugin folder. Papyrus reads `Plugin_SkyrimNet_SexLab` via `GetConfig*` / `PatchConfig`. Ostim framework is `sexlab.ostim.player`; do not write `skyrimnet_sexlab_ostim_player`. Do not ship into `library/`. Upstream: SkyrimNet `docs/modding/MIGRATING_TO_BETA25.md`.

## SexLab P+ scene hop vs end (2026-09-10)

P+ `AdvanceFromTimer` does not end a player thread on the last stage when `ThreadWaitsForOrgasm()` is true (internal enjoyment + `HighEnjOrgasmWait` / `PlayerMustOrgasm` / `DomMustOrgasm`). It calls `FindSimilarSceneStage()` over `GetPlayingScenes()` (the `SetAnimations` list) and `ResetScene`s; if that list is empty it restarts the current scene. Vanilla still ends at `Stage > StageCount`.

**Do not** `SetAnimations` the full `GetAnimationsByTags` dump. Empty tags → skip lookup so SexLab picks internally (`SelectAnimations` and `SelectAnimationsDialog` both return `manager.empty`). On P+, cap a tagged match list to one random animation, and switch animations with `ResetScene` (`Scene.PPlus_SwitchScene`), never by growing the playing set. Do not use `UpdateTimer` on P+ at all — it sets `_ForceAdvance` (a pushed-out timer still advances once it drains); hold with `PauseTimer` (`Scene.Timer_SyncHold`).

**2026-10-14 (full P+ support, [docs/developers/sexlab-pplus.md](docs/developers/sexlab-pplus.md)):** the ending no longer returns the final stage to P+'s timer: it stays paused and `Ending_Watch` calls `EndAnimation()` at the stage's remaining time. `Scene.PPlus_StageStart` ends a thread that P+ restarted from a sink whose timer ran out, and the 120 s cap now counts from the first sink, not from the animation start (it cut normal multi-stage scenes before the orgasm engine finished). P+ `ChangeActors` ends and restarts the thread on the same object: `Scene_Manager.AnimationEnd` keeps the scene (`ActorChange_KeepScene`) and the WebUI commit's other edits replay at the restart (P+ may re-sort the actors, so the replay never calls `ChangeActors` again). P+ `EnjBasedSkipToLastStage` can also `SkipTo` the sink on its own (solo / duo); the engine just sees the final stage.

MCM workaround: Climax type End/Legacy, or disable High Enj Orgasm Wait / Player Must Orgasm.

## Scene initiator vs victim (2026-08-30)

`Scene.initiator` is the speaker by default (WebUI Scene Creator: the **initiator** pulldown → `_initiator_form_id` → creator `speaker`; default player, else position 0). If the thread has victims (`num_victims > 0`), a victim is never initiator: keep the current initiator only when they are not a victim; otherwise pick the first non-victim from positions 1…n then 0 (or None). Used for `"X initiates: …"` on first StageStart. Do not recompute on AlignActors / live SetVictim.

## BondagePanel / Devious Devices NG (2026-09-15)

- **Core SkyrimNet_SexLab does not require DD.** SexLab scenes, outfit, leash, and other TargetMenu panels load with no `DeviousDevices.dll`. BondagePanel / Handler_UDNG **does** require Devious Devices NG (`DeviousDevices.dll`) plus Assets.esm and Integration.esm. Legacy DD without NG is not supported for this panel.
- TargetMenu **bondage** is `panel: bondage` (`SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/{Actor,Scene}/options/0600_sexlab_bondage.json` — identical copies, so it is listed both out of and during a scene). Catalog `requiresPlugin`: `Devious Devices - Assets.esm`; `requiresDll`: `DeviousDevices.dll` (row omitted if the DLL is not loaded). FOMOD optional “Devious Devices bondage”; Recommended when Assets **and** Integration are active. `make release` moves this JSON and `bondage/group-devices.json` into `handler_udng/` — see **Optional SKSE files / FOMOD split**.
- Handler `Setup_CheckLinks` fails (no BondagePanel) without Assets/Integration/`DeviousDevices` SKSE plugin / `zadLibs`. That does **not** fail the main quest.
- SKSE `SkyrimNet_SexLab.dll` never imports `DeviousDevices.dll`. `LoadAPI` / `GetProcAddress("GetAPI")` runs only on the BondagePanel path (first `bondageConfigure`). Vendor header: `SKSE_Source/lib/DeviousDevicesNG/API.h` (`DD_APIVERSION 2`). Do not include `DeviceReader.h` / `Export.h`.
- **Live catalog:** C++ `g_API->GetDatabase()` inventory+rendered pairs (skip `zad_QuestItem` / unlocked). **No `unit.lockable` / `zad_Lockable` filter:** DD NG sets `lockable` from that keyword, and standard plugs and vaginal piercings lack it (the belt holds them), so filtering on it hid every soul gem / inflatable plug (2026-11-28). Devices are grouped by `unit.kwd`. Papyrus `PushBondageState` sends only `{target}` (number or string FormID). **ESL FormIDs are signed Papyrus ints** (`-33195884` = `0xFE057894`); C++ must `static_cast<uint32_t>` and match `Target` case-insensitively or `LookupByID` is 0, `GetWornDevices` never runs, and pulldowns stay `none`. JS payload is slim `{id,name}` + `equippedId`. **Do not** one-shot `Invoke` the full catalog (408KB object-literal never ran). **File first:** `Bondage_Configure` sends a small object-literal header (`bondageConfigure({...})`, same as `configureTargetMenu`) plus per-group `bondageConfigureDevices({...})` chunks from `group-devices.json`, then overlays `GetDatabase` when ready (`source: api`). Do **not** `PrismaUI->InteropCall`. Do **not** `TM_BondageRefresh` on ControlPanel actor focus unless BondagePanel is open (that flooded PrismaUI with ~27 Invokes + `onNotify` acks and TargetMenu never painted). JS paints `BONDAGE_GROUP_ORDER` body-area rows immediately (`none` until devices arrive); `bondageSortedGroups` ignores empty `ab.groups` (`[]` is truthy). Ack: one deferred `bondageGot source=… groups=N` per header (no per-chunk HUD/listener spam). Apply (`TM_BondageFinish`) iterates the payload's group keys and resolves each `plugin:0xhex` id via `GetFormFromFile`; `group-devices.json` only supplies optional rendered/keyword hints and never limits which devices can be changed (it lacks devices the API catalog has, e.g. some armbinders). Keep `ActorBondage.current` / `original` across catalog replace; empty `''` original is not a snapshot (re-seed from `equippedId`). Device `id` = `plugin:0xlocal` hex. **Start** sends `{current, original}` from JS `ActorBondage`; Finish skips unchanged groups.
- BondagePanel top aligns with ControlPanel (`.target-bondage-panel`). Each group is a stacked 75% `--text-base` **body-area** label (`bondageGroupName`) above nested pulldowns (`none` + material → color → leftover name, **≤20** items per menu; menus top-aligned with `#control-panel`, left edge = parent panel right + `--space-md`). Head-to-foot: Blindfold, Gag, Hood, Collar, Piercing Nipple, Body, Arms, Belt, Piercing Vaginal, Plug Vaginal, Plug Anal, Legs, Boots, Suit (`BONDAGE_GROUP_ORDER`).
- **ActorBondage** (JS class + Handler JFormMap original snapshot): seed original+current from worn the first time an actor is ControlPanel-current this overlay session. Later `TM_BondageRefresh` must not clobber `current`. Pulldowns write `ActorBondage.current` only (no Papyrus). `bondageConfigure` always rebuilds the device list from `current` (not worn) when the panel is open. **Start** (not Done) sends `currentJson` → `TM_BondageFinish` applies `ChangeDevice` per payload group (id-resolved, not limited to the JC file); failures raise a notification, narrates original vs wanted unless `silently`/`silent`, `ReleaseAll`, `WebUI_CloseOverlay`. **Cancel** closes BondagePanel only (Map kept so reopen shows pending `current`). Hide/Escape: `bondageReleaseAll()` + `TM_BondageOnWebUIClosed` **ReleaseAll only** — do not restore devices (the actor was never mutated until Start).
- `zadLibs` / device Forms live **only** on `SkyrimNet_SexLab_Handler_UDNG` (optional ESP). Do **not** put `zadLibs` on the main quest — the VM will not bind the type when DD is absent. Runtime: `GetFormFromFile(0x00F624, "Devious Devices - Integration.esm")`. Apply still uses `zadLibs.LockDevice` / `SwapDevices` / `UnLockDevice`.
- Compile import: `@ModsFolder\Devious Devices for SE-AE-VR\Scripts\Source` plus `PapyrusSourcesDD\SRC_SLA` (`slautilscr` on `zadLibs`). That tree’s `zadLibs.psc` is Headliner-stubbed; shipped DD `.pex` is used at runtime. Do not clone `PapyrusSourcesDD` into this repo / `Makefile` `dd:`.
- LLM lock/unlock stays in SkyrimNet_UDNG. `TM_BondageApply` can remain for other callers; BondagePanel must not use it.
- **DD animation tags** (`sexlab.tags.filter_by_devious_devices`, 2026-10-01): C++ `BondageCatalog::WornAnimationTags` uses only a worn-armor `HasKeywordString("zad_Devious…")` scan — no `DeviousDevicesAPI`, no `zadLibs`, no DD ESP lookup — so it is safe in the core DLL and finds nothing when DD is absent. Rendered devices are the worn armor and carry the `zad_Devious*` keywords.
- **Optional tags vs `AnimationDB::ResolveTags`:** `ResolveTags` returns the *largest* matching subset, so `"vaginal,armbinder,bound"` can resolve to `"armbinder,bound"` and silently drop the method (Papyrus `Setup` narrates `parts[0]` as the method). Append optional tags (DD) with `AnimationDB::AppendMatchingTags(ResolveTags(method), extra, n)` instead.

## Scene Menu Start Control Panel new → Handoff (2026-08-16)

- Control Panel → Scene Menu → connection **new** seeds a provisional session (`_creator_sid:0`, `_from_target_menu:0`) with **no pooled** `Scene_Creator`. C++ Start then dispatches `WebUI_OnSceneCreatorResult(0, json)` because only `_from_target_menu` selects `WebUI_OnSceneCreatorHandoff`.
- `GetCreatorBySid(0)` misses → used to return with no Trace; SexLab never started. Result now Traces and falls through to Handoff (`CreateCreator` + `FinishStartScene`).
- Do **not** set `_from_target_menu` on Control Panel new — JS disables Load/Save presets when that flag is true. TargetMenu Custom keeps the flag; sid 0 is also a valid YesNo pool slot so C++ cannot infer provisional from sid alone.
- Same provisional seed in `Menu.WebUI_SeedSceneInfos` / `BuildAllSceneInfosJson` when there is no active `Scene_Creator` (`'new'` SceneInfo).

## Anidata schema 3.0 (2026-08-12)

- Contract: `docs/developers/anidata-schema.md` (+ accept/emit schemas under `docs/developers/schemas/`).
- Lookup: `<registry>.json` first, then display-name fallback (warn). Pack `_local_` last. No silent same-registrar merge.
- Port: `tools/port_anidata_v3.py --data-root <mods>` renames unambiguous display-name files; unmatched stay on display-name fallback.
- Stage change narration: `transitions["from-to"]` replaces `"Scene changes to "+desc` in `Scene.StageStart` when present.
- Rebuild AnimDB after upgrading so new SQLite columns / JSON packs are ingested.

## Nonsexual gender fallback / keep suppress (2026-08-10)

- **Policy / AnimDB none peel** (query-time; creator chips unchanged): after SexLab `GetAnimationsByTags` misses, (1) gender/position off with full must+suppress → (2) peel must-tags other than first (tail→front, keep `tags[0]`) → (3) peel suppress end→front with `tags[0]` → (4) drop front must-tag keeping full suppress (skip unconstrained 0+0). Never SexLab-random when original tags/suppress were set (`FinishStartScene` aborts).
- **`manager.empty` trap:** Scene Manager allocates `empty` as `sslBaseAnimation[2]` for identity compares. Never treat `anims.length > 0` alone as a hit — use `anims != manager.empty` (and `!= cancel`). Peel used to return after step1 miss because the sentinel looked non-empty.
- F/F + `nonsexual` often yields **0** from SexLab; AnimDB `_creature: exclude` + no gender/position finds F/M nonsexual while holding suppress as long as the peel allows.
- Callers: `SelectAnimations`, `ResolveAnimationsFromTags`, `SelectAnimationsDialog` final start.
- **SceneStart Custom:** C++ loads `scenes/*.json` into the TargetMenu catalog (`sceneSettings`). Overlay `ssLoadSetting` uses that cache (PrismaUI cannot fetch `../../../SKSE/...`). Custom applies **`default` then** `settingName` onto SceneInfo (speaking `""` clears `_pleasure_`; do not coerce empty through `filter(Boolean)` / `JArray.asStringArray`). Scene Menu setting pulldown stays **`none`** after Custom. Rapes / raped-by TargetMenu rows use `punish_pleasure_pain_rape`. Fallback hardcode still matches `nonsexual.json`. `filterByOnce='none'` for nonsexual/affection methods, otherwise Scene Creator default `gender`.
- **`SelectAnimationsDialog`:** probe/final miss never clears creator tags/suppress; peel is query-only then return to editor if still empty.

## Scene Menu filter-by downgrade (2026-08-10)

- Filter strictness in `MatchesFilter`: `positions` (per-slot `_pos_genders` + `_pos_race_keys`) ⊂ `gender` (aggregate counts, any arrangement) ⊂ `none` (`_actor_count` + tags + creature). Relaxing along that order can only gain animations.
- Each Scene Menu open arms the chain; `animDbQueryResult` steps one mode looser whenever the anim query returns zero and fallbacks remain. Tags query re-issues with the relaxed filter so available tags match the list.
- **Ordering trap:** in creator mode `scEnrichActorMeta()` resolves genders/race keys **after** the first query, so the opening `gender` pass runs on placeholder `_gender: 0`. Without re-arming on the `'e'` meta result the chain burns down to `none` before real genders exist. Re-arm from `SC.filterStart`, not the default mode, or the cuddle `none` seed flips back to `gender`.
- `animDbQueryResult` drops anim payloads whose `_request_id` != `'a' + SC.animQueryId`; C++ echoes the id verbatim and only `scRefreshAnims` issues `a`-prefixed queries, so a stale empty reply can no longer consume a chain step.
- Chain relaxes the **mode only** — actor count, tag chips, creature require/exclude, and **has description** still apply at `none`, so an empty list remains possible.

## StartScene tags CSV + SceneStartPanel (2026-08-13)

- Papyrus `StartScene_*` take **`tags`** (comma-separated), return **`Bool`**. Empty tags → skip AnimDB, still start. Non-empty → `AnimDb_ResolveTags` (sanitize + largest front-preferring subset, always lowercase); fail → False, no ModEvent.
- `AnimDb_CsvHasTag(csv, tag)` for membership checks (kissing → setting, etc.).
- YAML AI params stay named **`method`** (single value); ActionDispatch maps `method`↔`tags` positionally.
- TargetMenu inactive start rows share **`panel: scene_start`** (sex, affection, platonic, punish, masturbation, rapes). `panelDefaults` seed `participant2` / `participant3` / `victim` (player | currentActor | none) / intent / direction (default `random`) / method / style / setting; Target is always cast and the subject is the player only when **with** is the player. Root **Custom** (`type: scene_creator`, `0100_custom.json`) toggles Scene Creator on the creator SceneInfo (`new`) without applying a preset. **Start** probes `AnimDb_ResolveTags` — hit → close WebUI + existing `StartScene_One/Two/Three` (JS picks; Object `to victim` → TargetVictim / Nonconsensual_Three); miss → `onNotify`, stay open. Action-panel **Custom** closes SceneStartPanel, applies **`default` then** C++-shipped `scenes/{setting}.json` from the TargetMenu catalog (`sceneSettings`; PrismaUI cannot fetch `../../../SKSE/...`) (`tags_suppress`, `tags`, `array_defaults` / per-position `no_stripping`/`no_orgasm`/`speaking_modifiers`) onto creator SceneInfo `new`, shows Scene Creator with the setting pulldown on **`none`** (`SC.filterByOnce = 'none'` only for nonsexual/affection methods, otherwise `gender`). When Scene Creator is already visible, clicking cuddle/sex/etc. reapplies that row's `panelDefaults` (including default-then-setting overlay) to SceneInfo `new` instead of opening the Parameters panel. Nearby refresh still fills Include with all in-range actors except `child`/`dead`.
- Layout: Subject; `none|and` + optional third actor; direction (giving/getting vs fucking/fucked in filters method); Object relation `with|to victim|none` + Object actor; intent (custom opens IntentPanel); style; Scene Setting. UI intents `show affection` / `comfort` map to Papyrus `showing affection` / `comforting`. Hug-giver @ SexLab pos1 when intent is those labels **or** method is `cuddling|kissing|hug` (`StartScene_Event` + Custom JS). Selectable pool gates: only player → Object disabled; player+one → `and`/third disabled. **Custom** stays enabled whenever Subject is set (missing Object / third / duplicates still open Scene Creator); **Start** keeps the stricter cast gates.
- Third is `participate` only (never a second victim). Solo + assault/punish uses `StartScene_Nonconsensual_One`.

## Parameters Position formId on Start (2026-08-08)

- Position 0/1 pulldowns write `{ type: "Actor", formId }` into `paramDict` (target/speaker). Custom/scene-seed already used `ResolveActorDictEntry`.
- **Bug:** `ExecuteAction` / `ExecutePapyrusOption` ignored `formId` and always `ResolveSource` (player/focus) — picking Toy had no effect on Start.
- **Fix:** Both paths resolve Actor dict via `ResolveActorDictEntry` first, then fall back to `source`.
- **Also:** `ExecutePapyrusOption` must apply UI params **after** `defaultsParameters` (same as `ExecuteAction`). Defaults-last wiped Cuddle `speaker`/`target` formIds back to `playerActor`/`currentActor`.

## TargetMenu cascade label+pulldown rows (2026-08-23)

- Parameters, scene start (Cuddle), outfit, bondage, and stop put confirm buttons as the **first row** of the cascade panel (`Custom`/`Start`, `Cancel`/`Start` on BondagePanel, silent/stop/explain). The left TargetMenu option already names the panel (no title+buttons header).
- `.labeled-fields` is a 2-col grid (`max-content` + pulldown). Child `.dyn-field` uses `display: contents` so pulldown left edges align down the column. Bondage groups are stacked (75% label + 1em-indented pulldown), not this grid. `#right-dynamics` still scrolls; menus stay `position: fixed` so they are not clipped.

## TargetMenu Parameters pulldown clip (2026-08-08)

- `#right-dynamics { overflow-y: auto }` makes `overflow-x: visible` ineffective (CSS forces both axes). Right-opening `.pulldown-menu` children were clipped while Start/Custom (outside the scroller) still worked.
- Fix: `createPulldown` opens menus with `position: fixed` + `getBoundingClientRect` (`positionOpenPulldownMenu`); clear on close. Affects all action→Parameters paths (comfort/affection/punish/sex/masturbation/outfit), not cascade/papyrus option rows.

## Scratch files `z-*.*` (standing rule)

Always **ignore** files matching `z-*.*` (e.g. `z-plan.md`). Local scratch / notes only — not product docs or agent source of truth.

## Optional SKSE files / FOMOD split (standing rule)

- **One source of truth:** optional-handler files that the game reads at runtime live under `SKSE/Plugins/SkyrimNet_SexLab/` in the repo (Actor `options/`, `bondage/group-devices.json`, etc.). Do not keep a second copy under `optional/handler_udng/`.
- **Split at release:** `make release` copies `SKSE` into `core`, then **moves** those files into `handler_udng/` (same Data-relative paths) so Nexus FOMOD can install them only with the handler ESP. Dev/MO2 overlay uses the repo tree as-is.
- **Setting-only FOMOD options:** FOMOD **First vaginal or anal sex causes soreness and bleeding** installs marker `option_virgin_blood/SKSE/Plugins/SkyrimNet_SexLab/fomod/virgin_blood.txt` (kept out of the repo SKSE tree so the dev overlay doesn't trigger it). `MCM.VirginBlood_FomodApply` (in `Setup`) `PatchConfig`s `sexlab.narration.virgin_blood` true once, then writes `fomod/virgin_blood_applied.txt` (global, not per save) so a player who turns it off is not overridden.
- **FOMOD page Multi-orgasm Mini Game:** `option_minigame/page/...` (`requiredInstallFiles`) always installs `fomod/minigame_page.txt`; three boxes, each adding a marker: Vanilla SexLab `minigame_sexlab.txt` (off by default), Multi-orgasm mini-game `minigame_multi.txt` (on), NPCs play mini-game `minigame_npc.txt` (on). `MCM.MiniGame_FomodApply` (Setup, before `ApplyPluginConfig`) parses both the markers and `fomod/minigame_applied.txt` into vanilla / mini / npc booleans and `PatchConfig`s only what changed: `sexlab.enjoyment.engine_disabled`, `sexlab.enjoyment.mode` (both in one `enjoyment` object) and `sexlab.npc_minigame.enabled` (written even with the mini-game off; the engine ignores it then); a Vanilla SexLab change also writes `sexlab.hud.enjoyment` and `sexlab.hud.controls` (false when checked, true when unchecked), so the scene HUD is off with SexLab in charge. The applied file is `v2` + three digits (none yet: `v2011`, the dashboard defaults). Legacy files: three digits multi/play/npc (mini = multi and play) or four with the old Switch back to SexLab box last; an earlier build's page had a separate Allow mini-game box (`minigame_play.txt`), now gone.
- **HUD with the mini-game off:** `g_miniGame` = `IsMiniGameMode() && !IsOrgasmEngineDisabled()`. Off unbinds calm / arouse / aid (`kBindings` `miniGame`), mouse and Shift target, and ignores the Num 0 auto play toggle in the player's own scene; hud.html draws calm, arouse, aid and *auto* dimmed (`.ctl.dim`, title "needs Orgasm mode = Multi-Orgasm Mini-game") instead of hiding them (2026-12-18). The HUD has no magicka / stamina bars at all since 2026-12-18 (C++ still sends `magicka` / `stamina` / `payer`, unused); the focus column and keys 1-4 stay while `sexlab.hud.controls` is on, because Num 1 deny acts on the focus. The ask panel gets no strategy requests (`GetRequestOptions`). Clicking through with the defaults never overrides an upgrading user's dashboard.

## ControlPanel actor focus + active TargetMenu (2026-08-07)

- ControlPanel bottom `#control-actor-pulldown` owns focus for TargetMenu / Scene Menu / AnimationPanel. `#target-name` and Scene/Animation **scene** pulldowns removed. OStimNet framework pulldown (`#framework-row`) sits on ControlPanel above the actor row.
- Nearby list (C++ `PopulateNearbyActors`): default radius **1600** game units (~22 m; pulldown 100–1600). Only actors inside radius are listed; `Target_Current` is pinned even outside radius. Scene Menu Positions reads this JSON — not “everyone in the cell.” Log line includes `distSkip` + first 8 skipped names/distances when actors fail the radius check. Sort: player first; then status `sexlab` → `ok` → ineligible (`child`/`cmbt`/`ostim`/`dead`/`load`); then distance. Labels crop name to 10 + status suffix. Scene Menu Positions unselected rows = `selectable` and status `ok|sexlab` (ineligible stay off that table). Soft Sex Menu pool = `selectable && status==ok`.
- Hotkey **always toggles** overlay visibility: visible → C++ `WebUI_Visibility_Hide` (no Papyrus); hidden → `Open_WebUI_Target` (+ `WebUI_AfterTargetOpen` default pick). Close does not require the same focus actor. MultiTarget retired for this path. When focus is SexLab-animating, `WebUI_MaybeRestoreAnimationPanel` always opens Description Editor (not gated on last main-panel choice).
- Active panels: `stop` (speaker + silent/stop/explain → SceneInfo), `stage` / `position` (**Done** → SceneInfo), `animation` (AnimationPanel name picker; **Done** → SceneInfo).

## Active TargetMenu `type: papyrus` (2026-08-06, Actor/Scene split 2026-08-16)

- Mid-scene TargetMenu options under `webui/TargetMenu/Scene/options/*.json` use **`type: papyrus`** (no `name`, no YAML / `actions_index`). JS `onAction({action:"papyrus",...})` → C++ `ExecutePapyrusOption` → `SkyrimNet_SexLab_Actions.TM_*`. Actor (not animating) options live in `webui/TargetMenu/Actor/options/`. Catalog pick is ControlPanel focus `SexLabAnimatingFaction` — no per-option faction eligibility on Scene JSON. Actor **`panel: outfit`**: sentence `position_1` / style (`forcefully|normally|gently|silently`) / undresses|dresses / `position_0`; Start → `TM_Outfit`; no Custom; silently skips SkyrimNet narration.
- TargetMenu `eligibilityRules` are evaluated by C++ `ActionCatalog::EvalCondition`, not SkyrimNet: `papyrus_util` supports only `FormListCount` (`skyrimnet_sexlab_storage_items` only), `HasIntValue` and `GetFloatValue` on `currentActor`; anything else is false (option hidden). Add a branch there before using a new function in catalog JSON. YAML gates go through SkyrimNet and accept `"player"` as the actor argument; SkyrimNet's `papyrus_util` there has no `FormListCount` (use `sexlab_has_stripped_items`).
- SexLab cum overlays have no per-place clear: `ClearCum` wipes all, so `Decorators.ClearCumPart` re-applies the remaining places with `AddCum(vaginal, oral, anal)`.
- Storage: Animation JSON durable; AnimDB cache; Scene overlay this-thread only. Save (`TM_SaveAnimationSettings` / AnimationPanel Save) → SQL + JSON (`orgasm_expected`, `speaking_modifiers`, `clothed`). Victim/deny never durable; deny saves as expected=`1`. Full speaking token CSV is persisted (not token `[0]` only).
- Anim switch: `SeedOverlayFromAnimDb` — per-registry `user_anim_defaults` win, else AnimDB, else orgasm→speaking helper (`1`→`_pleasure_`, `0`→`""`).
- Stage start: `Scene.ApplyAnimDbSpeaking` (from `StageStart`) copies AnimDB speaking (stage-aware, as shown in the Description Editor) over Creator/setting speaking. `TM_ApplySpeaking` sets `speaking_locked` on the position so live edits survive stages; `SeedOverlayFromAnimDb` / `TM_SaveAnimationSettings` clear it. `no_orgasm` is untouched.
- Live Scene panels (`panel` on option JSON): `stop` / `stage` / `position` edit a panel draft; confirm (silent/stop/explain or **Done**) writes the selected SceneInfo. `animation` opens AnimationPanel; **Done** writes `activeRegistry`. SexLab `TM_*` / `ApplyWebUICommit` run on overlay commit, not live.

## Debug SKSE DLL + PublicGetPluginConfigValue CTD (2026-08-05, harden 2026-08-16)

- **Symptom:** CTD on load / `kDataLoaded` — Crash Logger `EXCEPTION_ACCESS_VIOLATION` in `SkyrimNet_SexLab.dll` during `std::string` teardown (`std::exchange`).
- **Stack:** `plugin.cpp` → `Config::ApplyFromConfig` → `ApplyMenuHotkey` → `EditStageHotkeyEnabled` → `GetValue` → SkyrimNet `PublicGetPluginConfigValue` (returns `std::string` by value across DLL). Same AV later from `PublicGetActorNameByUUID` in WebUI.
- **Cause:** Debug-built `SkyrimNet_SexLab.dll` (~7.96 MB, `/MTd`) against Release SkyrimNet (`/MD`) — `std::string` layout mismatch. Stack shows `0xCCCCCCCC` fill and path `sexlab.controls.editStageHotkeyEnabled`. AV is on return/destructor; memcpy / `.c_str()` after the call cannot help.
- **Also:** `CMake: Build SKSE (Debug)` used to copy over `SKSE/Plugins/` (2026-08-16 2:39 PM overwrote a 2:17 PM Release; again 2026-10-25 16:04 a "compile check" Debug build replaced the deployed Release). Since 2026-10-25 the CMake POST_BUILD copy skips Debug (`$<IF:$<CONFIG:Debug>,echo,copy_if_different>`). Which build loaded: `SkyrimNet_SexLab.log` has `RegisterDecorators: Debug build, SkyrimNet decorators skipped` only for Debug.
- **Fix:** `_DEBUG` skips all SkyrimNet exports that return `std::string` (`CrossDllStdStringSafe` in `Config.h`) and uses hardcoded fallbacks. Ship / test config with `CMake: Build SKSE (Release)` (~2.66 MB).
- **Decorators too (2026-10-25):** `RegisterDecorators` hands SkyrimNet `std::function<std::string(RE::Actor*)>`; SkyrimNet frees the Debug-layout string with its own CRT. Symptom: **no Crash Logger log**; the game closes ~5 s after loading a save (first prompt render). The Windows Application event log shows `ntdll.dll` `0xc0000374` (heap corruption, a fail-fast that skips Crash Logger) at offset `0x118095`. Fix: `RegisterDecorators` returns early when `!CrossDllStdStringSafe()`. A Debug DLL is still only for compile checks, not in-game tests (no decorators, config fallbacks only).
- **Crash logs (this machine):** `%USERPROFILE%\OneDrive\Documents\my games\Skyrim Special Edition\SKSE\crash-*.log` (OneDrive Documents).

## Plugin config / control store (2026-08-04)

- **Source of truth:** `SKSE/Plugins/SkyrimNet/config/plugins/SkyrimNet_SexLab/manifest.yaml` (`schema.fields`). New settings always go in the manifest; MCM may mirror utilities only.
- **IDs:** C++ `PublicGetPluginConfigValue("SkyrimNet_SexLab", path, def)`; Papyrus `SkyrimNetApi.GetConfig*("Plugin_SkyrimNet_SexLab", path, def)`.
- **Practical split:** C++ owns plugin-config hotkey (`sexlab.editor.hotkey_enabled` / `sexlab.editor.hotkey` VK→DX via `MapVirtualKeyA`), WebUI Settings panel, and syncing `skyrimnet_sexlab_public_sex_accepted` / `hide_hermaphrodites` / `ostim_player` globals on load. MCM can also enable/remap the same KeyHandler via DX `WebUI_SetHotkey`. Papyrus only `GetConfig*` at Menu / Utilities / Scene / Creator / Manager call sites. No plugin `PatchConfig`.
- **ControlPanel framework toggle** still writes the ostim_player **global** for live eligibility; next load re-syncs from control store.
- **Settings main panel:** `webui/MainPanels/1000_settings.json` → `settings_panel` (rebuild → closes the WebUI and calls `RebuildDatabase`; counts line + 200% mismatch warning; version from `info.json`, docs URL text, Open SkyrimNet dashboard). MCM shows redirect text + rebuild + last-rebuild timestamp.
- **Log main panel:** `webui/MainPanels/0900_log_panel.json` → `log_panel`. Source: `SKSE::log::log_directory()` + `SkyrimNet_SexLab.log`. JS regex filter; follow-tail until user scrolls away. Rebuild no longer switches here (the walk needs the game unpaused, so the WebUI closes).
- **No Prisma deep-link** to Plugins → SkyrimNet_SexLab; `TriggerToggleDashboard()` only toggles the SkyrimNet dashboard. **ShellExecute** for GitHub docs is unreliable in-game — show the URL as text instead.

## AnimationDB creature / race-key filter (2026-08-02)

- Scene Creator sets `_creature: require|exclude` from SexLab classification only (`GetGender` 2/3 + `sslCreatureAnimationSlots.GetRaceKey`). Do **not** treat non-creature as “human.”
- **Filter by pulldown** (`gender` / `none` / `positions`, default `gender`): `none` and `gender` apply `_creature` require/exclude without forcing `_position_match`. `gender` sends `_gender_match` + aggregate `_males`/`_females`/`_male_creatures`/`_female_creatures`. `positions` uses `_position_match` + `_pos_genders`; when any creature is present also `_pos_race_keys` (exact lowercase match vs AnimationDB `pos_race_keys`). Dog → only `"Dogs"` (primary GetRaceKey), not `creatures.json` display names.
- **`_gender: 0` is male, not unknown.** Scene Menu must not default unresolved positions to `0` (that queried male,male for a female+male cast). Use `null` until C++ nearby `gender` (`GetSex`) or Papyrus `GetGender` meta arrives; skip `_gender_match` / `_position_match` until every position is resolved. Persist enriched genders onto SceneInfo so `copySceneInfoToSC` does not wipe them. Match meta by `formIdU32`. Anim count shows cast letters (`F M`).
- Anim list sort: selected/active → has-description → gender-position string (`FFM` from `_pos_genders`, 0/2→M 1/3→F).
- Positions carry `_race_key` from Papyrus `BuildWebUIState` / `GetRaceKeyForActor`. TargetMenu C++ open and nearby-add enrich via `onResolveActorMeta` → `WebUI_OnResolveActorMeta` → `actorAnimMetaResult`.
- WebUI `ParseFilterJson` must accept `_creature`, `_pos_race_keys`, `_gender_match`, `_males`, `_females`, `_male_creatures`, `_female_creatures` (parity with Papyrus AnimationDB parse).

## AnimDB no auto-rebuild on load (2026-08-21)

- Load opens SQLite only (`AnimDb_Open`). Do **not** call `StartSync(False)` from `Main.Setup`.
- After SexLab is enabled, compare `AnimDb_TotalCount` vs human+creature `Slotted`. Match → no prompt. Mismatch → `Trace` + notification `SkyrimNet SexLab # animations doesn't match`, then SkyMessage **above everything** (`ShowArray_NonBlocking`, poll `OnUpdate` — do not latent-block `OnPlayerLoadGame`).
- Empty DB: body `AnimDB is empty`, buttons **Build AnimDB** / **Close**. Non-empty mismatch: `AnimDB has N, SexLab has M`, buttons **Rebuild AnimDB** / **Close**. Close / ESC does nothing. Build/Rebuild → `StartSync(True)` (MCM / Settings still use `RebuildDatabase`).
- Load prompt skips an explained gap (slot + DB counts unchanged since the last completed sync). WebUI and the first-hotkey dialog are **strict** (`AnimDb.IsAligned`: rows == slots). `IsAligned` pushes the SexLab count via `WebUI_SetSexLabAnimCount`; C++ adds live `AnimationDB::TotalCount()` and `countMismatch` to `configureSettingsPanel`, which also runs on every overlay show. Mismatch → Settings 200% warning + ControlPanel title replaced by **Rebuild DB**. An empty DB is always a mismatch (**Build DB**), even before Papyrus has reported the SexLab count; on a new game SexLab is often not enabled yet, so `IsAligned` never ran and the panel showed `0 / ?` with no warning. `ProcessHotkey` now calls `AnimDb.PushSexLabCount` (no `Enabled` gate) on every open.
- First hotkey per save (`hotkey_db_checked`): mismatch → `ShowMismatchPrompt(True)` instead of opening the overlay. Skipped without setting the flag while `CanCheckAlignment()` is false (walk running, prompt open, SexLab not enabled): a prompt poll would replace the walk's pending `RegisterForSingleUpdate`.

## AnimationDB + PrismaUI scene panels (2026-08-01)

- **DB file**: `Data/SKSE/Plugins/SkyrimNet_SexLab/animationdb.sql` (SQLite via vcpkg `unofficial-sqlite3`). Registry / tags / race keys stored lowercase for matching; PK = SexLab `registry`. Display `name` (and `animations/(name).json`) keep SexLab casing.
- **Ingest**: Papyrus `SkyrimNet_SexLab_AnimDb` walks `GetBySlot` in batches (not SexLab `GetByTags` — 125-cap lossy). C++ `InferOrgasmExpected` seeds `pos_no_orgasm` / speaking mods; stage descriptions from `animations/**/*.json` (`_local_` last wins). Rebuild is player-opt-in (load prompt / MCM / Settings), not automatic.
- **YesNo / SceneCreator are async**: PrismaUI cannot block like SkyMessage. `SelectAnimations` returns `manager.ui_pending`; C++ JS listeners dispatch `Scene_Manager.WebUI_OnYesNoResult` / `WebUI_OnSceneCreatorResult` → `ContinueAfterYesNo` / `ContinueAfterSceneCreator` → `FinishStartScene`.
- **Close other PrismaUI views before our Show; never Focus over them**: the SkyrimNet dashboard is also order 101. Focusing our view while it had focus, then Unfocus + Hide, left the dashboard shown with no focus and the game paused (no cursor / Escape / console). PrismaUI has no view list and ids change each session, so `ForeignViews()` reads them from `PrismaUI.log` (`View [<id>] creation requested for path: file:///views/<path>`; last id per path). `WebUI_Visibility_Show`: if another view has focus or the dashboard is shown, `CloseForeignViews` runs `SkyrimNetApi.TriggerToggleDashboard()` (only when `!IsHidden || HasFocus`, never blind, so SkyrimNet keeps its own state) and `Unfocus` + `Hide` on any other focused view (unfocused overlays left alone). A 250 ms watcher then shows ours once nothing else has focus (dashboard-hidden wait capped at 3 s). If focus is still held at 3 s, it notifies "SexLab: request waiting - close the open menu" and keeps waiting. Dropped on save load. If `PrismaUI.log` is unreadable, only the focus wait remains.
- **Yes always opens SceneCreatorMenu**; **Yes (Random)** skips editor; NPC–NPC opens creator when config `sexlab.tagEdit.nonPlayerDialogs` is on. Escape on YesNo = No (Silent).
- **TargetMenu Custom / Start**: root panel only; each pulldown + Parameters are sibling panels in a row **above** Scene Creator. Action click opens Parameters (no immediate start). **Custom** / **Start** close the cascade then fire; Custom opens Scene Creator (`_from_target_menu`, `_creator_sid:0`); Start on SC → `WebUI_OnSceneCreatorHandoff`. **Start** always `ExecuteAction` then **closes WebUI** (clear session + hide; PrismaUI `Focus(..., pauseGame=true)` must not stay focused or SexLab `StartThread` fails). Scene Creator **Start** also closes WebUI even when TargetMenu session is still active (Custom path). For scene-start actions sets `SkipSceneCreatorOnce` → `ConsumeSkipSceneCreator` → `scene_creator_menu_called` so Papyrus skips Scene Creator **and** YesNo (Yes/Random). SceneStartPanel **Start** (`action:"papyrus"` + `closeWebUI` + `StartScene_*`, not `Refused`) sets the same flag; outfit/live papyrus rows do not. Tag Edit MCM no longer intercepts TargetMenu Start.
- **Cuddle tags**: LLM/general method `cuddle` → `cuddling` (`RemapTag` / `Actions` / C++ `RemapMethod`). Dedicated cuddle actions keep UI method `sitting|laying` for narration but `Setup` adds SexLab tag `cuddling` (not sitting/laying — those are position tags and miss Ace cuddle packs).
- **`scene_creator_menu_called`**: once per creator / SexLab thread; `TryOpenSceneCreatorMenu` gates Papyrus first-open; Load/Save refresh still calls `SceneCreator_Open` directly. TargetMenu Custom may re-`configureSceneCreator` while TargetMenu stays open (`TargetMenuSessionActive`; HideAllPanels spares TargetMenu until Cancel). **Do not** keep TargetMenu open across Start — paused overlay blocks SexLab.
- **Scene Creator anim list**: query cap is 125 (SexLab `GetList`). Do **not** embed `JSON.stringify(anim)` in each row `onclick` — with 125 rows that freezes CEF during `configureSceneCreator` and the panel never paints. Keep rows in `SC.lastAnims` and pass an index. Rendered as a 5-column table (genders / modifiers / name / num stages / description); WebUI `AnimRowToJson` includes `_stage_descriptions` so the description column can substitute `{{sl.actors.N}}` from Scene Creator positions. **Layout:** `#scene-creator-panel` fills `#main-panel-host`; `.sc-anims-section` is a fixed **50%** of the panel; only `#sc-anims-list` scrolls.
- **Scene settings pulldown:** Names and JSON bodies come from C++ `LoadSceneSettings` (`scenes/*.json`) on **both** TargetMenu and ControlPanel catalogs. A DLL whose ActionCatalog log line has no `N scene settings` count will leave the pulldown as only `none` and Custom/punish cannot overlay speaking. JS `ssAdoptSceneSettings` copies that object into `SCENE_SETTINGS` / `window.SCENE_SETTINGS` and refreshes the pulldown. Open still resets the pulldown to **`none`**. Picking a file applies `default.json` then that file without changing actors. **Save** dialogs write via Papyrus even when `creator_sid` is 0.
- **Victim mask:** After WebUI V toggles, call `RebuildVictimsFromMask` — never `SetNames`/`SetMasks` (those rebuild the mask from `victims[]` and wipe UI).
- **AnimationMenu:** hotkey opens TargetMenu + ControlPanel focus; Animation main panel restores only if preferred-open and focus is SexLab-animating. AnimationPanel is an in-thread **name picker** (filter + scrollable list, no 10-cap); **Done** writes SceneInfo. Stage/stop live in the Description Editor; positions swap with the HUD PosUp / PosDn keys (PgUp / PgDn). TargetMenu Scene keeps only dress / undress / bondage / save json. Escape cancels the overlay without committing SceneInfo.
- **Scene Menu dual-mode (2026-08-02 / 2026-08-07):** UI label Scene Menu; scene focus from ControlPanel actor (no duplicate scene pulldown). Active: A/N + Update (SexLab anim list cap **128** via `sslUtility.PushAnimation`). Tags stay UI filters — pool mutates only on Update.
- **Legacy**: `SkyrimNet_SexLab_Stages` is an empty stub for save compatibility; all callers use AnimDb.

## Caprica rejects formal param name `scriptName` (2026-07-29)

Caprica fails natives that declare a parameter named `scriptName` with `no viable alternative at input 'String'` (even a one-arg stub). Callers are unaffected (positional). Use a different formal name (e.g. `sName`) and document the slot in a comment — see `SkyrimNet_SexLab_API.RegisterTargetMenuOption`.

## TargetMenuRegistry external options (2026-07-29)

`SkyrimNet_SexLab_API.RegisterTargetMenuOption(Form quest, …)` appends runtime actions to the WebUI Target Menu (end of `options` + `actions` in `BuildUICatalog`). Stores the quest **FormID** (not EditorID) — EditorID lookup often fails for optional handler ESPs and `FindQuest` would fall back to the main quest. Cleared on `kPostLoadGame` / `kNewGame`; handlers must re-register in `Setup` with `self as Form`. Click dispatches via `ExecuteAction` with a single `target` Actor arg.

**Preferred (2026-08-02, dest 2026-08-16 / bondage 2026-08-21):** optional handlers ship filesystem `webui/TargetMenu/Actor/options/*.json` with `plugin` + `questFormId` + `scriptName` + `executionFunctionName` (+ optional `requiresPlugin`). Bondage is Actor and Scene `options/0600_sexlab_bondage.json` (`panel: bondage` → Handler_UDNG `TM_Bondage*`). Live under the repo SKSE tree; `make release` moves it into FOMOD `handler_udng/` (see **Optional SKSE files / FOMOD split**). `RegisterTargetMenuOption` is legacy (Actor catalog only).

## ControlPanel / MainPanels (2026-08-02, rename 2026-08-16)

Left column: ControlPanel (`#control-panel`: **mode pulldown** + **views** label + indented main_panel pulldown + OStimNet framework pulldown + **target** label + indented **actor focus pulldown**) above TargetMenu (10% top/left). Right: one main panel (10% top/bottom/right) from the **active mode** `MainPanels/` (`builtin`, `papyrus`, `data_table`, `actor_detail`). Pulldown → `onMainPanelChange` → `SwitchMainPanel`. Catalog invoke: `configureControlPanel`. Actor focus → `onControlActorChange` → `ApplyControlActorFocus` / `WebUI_OnControlActorFocus` (catalog refresh only) + JS `selectSceneInfoForActor`. `WebUI_Visibility_Show` pushes `setFrameworkToggle` and `WebUI_SeedSceneInfos`.

### ControlPanel modes + foreign hosts (2026-09-15)

- **Mode registry:** only `Data/SKSE/Plugins/SkyrimNet_SexLab/webui/ControlPanel/*.json` plus built-in `sexlab`. SexLab git does not vendor third-party JSON. `requiresPlugin` omits missing ESPs. `catalogRoot` loads that plugin’s own `TargetMenu/Actor` + `MainPanels` (not SexLab’s `webui/`). `SwitchControlMode` closes the current main panel, runs previous `closeFunction`, swaps catalogs, runs `openFunction`. Session remembers the last mode across overlay hide.
- **Pause:** overlay still `Focus(view, true)`. TargetMenu execute must `closeWebUI: true` or SexLab `StartThread` / other-mod packages stall. Foreign panel `openFunction` and config toggles stay `closeWebUI: false`.
- **Sentinel target:** pulldown entries with `id` and no FormID. Optional sentinel `mainPanel` / mode `rowClickMainPanel` drive `SwitchMainPanel`; omit them to leave the current panel. `Target_Current` is null; `FocusKind` holds the id. `webui_focus_kind` eligibility; `ExecutePapyrusOption` allows None target. `Target_Menu_Refresh` is valid with a sentinel. Do not treat player focus as group.
- **Foreign panels:** `data_table` / `actor_detail` paint HTML from `WebUI_PushMainPanelData`. Payload must include `plugin` / `scriptName` / `applyFunction` — JS has no plugin-name fallbacks. Cap table rows — a huge Invoke stalls PrismaUI. ESL FormIDs from Papyrus are signed; JS `formIdU32` / C++ accept signed-or-string `formId` on row click. Do not mix table and detail in one payload.
- **TargetMenu `panel: fields` (2026-09-18):** Start + labeled selects from `panelFields`/`panelDefaults`. `applyOnChange` fires on pick. `opensText` options show inline text; Ok adds to the pulldown (session-only). Live Push: `WebUI_PushCascadeChoices` → `setCascadeChoices` (`panel:"fields"` or button `options[]`). Catalog openers without static `panelFields` fire Papyrus first. DOM punish method `rape` embeds `scene_start` without Custom; Start → mind record then SexLab Nonconsensual.

- **SceneInfo (2026-08-22):** JS class + `sceneInfoByKey` (`'new'` + `scene:<sid>`). Seed on Show. Panel drafts copy SceneInfo on open. Start/Done/Update/Stop write into SceneInfo; Cancel does not. Overlay Cancel/Escape → `WebUI_Visibility_HideWithoutCommit` (drop dirty). Hotkey / Scene Start / TargetMenu Start → `flushSceneInfos` → `WebUI_OnSceneInfoCommit` then Hide. Do not live-call `TM_*` from Scene panels during the session.

- **Escape peel (2026-08-23):** Escape closes the highest UI layer first (open pulldowns → IntentPanel Cancel → YesNo silent → Sex menu → TargetMenu cascade/Parameters → main panel to ControlPanel **None**). Leftover TargetMenu/ControlPanel hides the overlay without SceneInfo commit. **Since 2026-09-27 Scene Menu is skipped by the peel:** Escape with Scene Menu open closes the overlay (a YesNo-origin creator without TargetMenu is still released with `_action:"cancel"` first). Root Custom closes an open Parameter panel before toggling Scene Creator.

- **Pause toggle (2026-08-22, revised 2026-09-20):** Overlay opens `Focus(view, true)`. The ControlPanel toggle was removed so live threads cannot drift from SceneInfo; the Description Editor play/pause button now unpauses on purpose (actors must move to test a stage). It re-focuses via `Unfocus` + `Focus(view, paused)`; a repeat `Focus` alone did not unpause. Log tail is file I/O. AnimDB rebuild that needs Papyrus updates waits until close.

- **ControlPanel missing after Start (2026-08-16):** Scene Creator / papyrus Start hide `#control-panel`. Same-actor `Target_Menu_Open` used to only `configureTargetMenu` + Show, skipping `showPanel`. Overlay came back with TargetMenu/ControlPanel still `display:none`. Fix: `WebUI_Visibility_Show` invokes `showControlPanel()`; same-actor open also `showPanel('target_menu_panel')`.

- **Scene Menu appear/disappear loop (2026-08-03):** Do **not** call `requestSceneConnectionChange` from `revealMainPanel`. Connection reload → `SceneCreator_Open` (`showPanel` → `onMainPanelChange` → `SwitchMainPanel` → reveal) loops. Soft path: bind selected SceneInfo (`mainPanelDidOpen` / `configureSceneCreator` merge, no HideAll/showPanel). `SwitchMainPanel` invokes `mainPanelDidOpen()` once on **key change** only. `showPanel` for SC/AM is idempotent when already selected.

## SKSE native params must use engine types (2026-07-25)

CommonLib `RegisterFunction` derives the Papyrus signature from C++ types (`RE::TESForm*` → `Form`, `RE::Actor*` → `Actor`, etc.) and refuses to bind if the `.pex` differs. Declaring a specific script type on a native (e.g. `sslThreadController`) causes: `Native static function … does not match existing signature … Function will not be bound.`

**Fix**: Use engine types in the Papyrus stub that match C++ — e.g. `Sex_Menu_Open(Form thread, bool has_player)` with `RE::TESForm*`. Callers may still pass `sslThreadController` (it is a Quest/Form).

## ModEvent PushForm actors must be received as Form (2026-07-25)

SexLab/SLSO `SexLabOrgasm` uses `ModEvent.PushForm(eid, ActorRef)`. Handlers that declare the first parameter as `Actor` fail type-check for unique NPCs whose **attached script** is an Actor subclass — e.g. vanilla `WIDeadBodyCleanupScript` on Camilla (`CamillaValeriusREF`). Papyrus reports `received incompatible arguments! Received types (WIDeadBodyCleanupScript,int,int) instead!` and the event never runs (orgasm narration dropped for that NPC).

**Fix**: Receive `Form`, then `akForm as Actor` (same pattern as this mod’s `Action_Stop` / `MenuOpen`). `WIDeadBodyCleanupScript` is often on living uniques — it is cleanup-on-death, not “already dead.”

## PrismaUI view path (2026-07-24)

`CreateView("SkyrimNet_SexLab/index.html")` loads from **`Data/PrismaUI/views/`**, not from `SKSE/Plugins/`. This mod ships the overlay at `PrismaUI/views/SkyrimNet_SexLab/index.html` (restored from commit `a8c9440`). **`make release` copies `PrismaUI/` into FOMOD `core`** so it installs under Data. Missing that file → valid-looking C++ open path (hotkey / `Target_Menu_Open`) but **no visible UI**. Do **not** `Show`/`Focus` until `g_domReady` — `Focus(view, true)` pauses the game; Escape is JS `handleGlobalEscape` which never runs if DomReady never fires (player stuck paused). C++ Escape and a refused open `Unfocus`/`Hide` instead. Papyrus `Open_WebUI_Target` notifies when `Target_Menu_Open` returns false. C++ Invokes use panel ids `target_menu_panel` / `sex_menu_panel`; the HTML maps those via `showPanel` / `hidePanel` adapters onto `#target-panel` / `#sex-menu-panel`.

**Display scale (2026-08-07):** Matches SkyrimNet dashboard scaling system. Design tokens are **px** (`--text-base: 15px`, `--space-*`, `--radius`, `--target-min: 44px`); global scale is `document.body.style.zoom = clamp(ui_scale,0.75–1.5) * resolutionBaseline()` where baseline is `1` at ≤~1080p height else `(innerHeight/1080)*0.85` (up-only; never shrinks from resolution). User `ui_scale` from `GET {__SN_BASE__||http://localhost:8080}/config?api=get&name=Dashboard`. Fit without crop: `#left-column` / target panels use `max-height` + `overflow-y: auto` (same pattern as SkyrimNet’s `.main` scroll). Re-applies on resize and Settings configure.

**Menu hotkey (2026-08-04, toggle 2026-08-16, DomReady guard 2026-08-21, keys 2026-09-15):** Plugin config `sexlab.editor.hotkey_enabled` + `sexlab.editor.hotkey` (VK→DX). MCM also has Enable + KeyMap (DX) → `WebUI_SetHotkey`. Escape stays always registered; if DomReady never fired, Escape is C++ `WebUI_Visibility_Hide` (Unfocus), not queued JS. Hotkey hides immediately when the overlay is visible (any actor); otherwise `Menu.ProcessHotkey` → `Open_WebUI_Target`. Same-actor reopen rebuilds catalog, `showPanel('target_menu_panel')`, and Show (ControlPanel included). Do not dispatch `AfterTargetOpen` on close. Do not Show/Focus until `g_domReady`. `WebUI_SetHotkey(0, true)` disables the KeyHandler — never pass DX 0 when enabled.

## WebUI target menu catalog (2026-07-28, outfit/actionSwitch 2026-07-31, split layout 2026-07-31)

Target panel UI is driven by:
- `Data/SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/Actor/defaults.json` — `{ "defaultsParameters": { ... } }` (legacy root key `defaults` still accepted).
- `Data/SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/Actor/options/*.json` — start-scene + outfit when focus is **not** in SexLabAnimatingFaction.
- `Data/SKSE/Plugins/SkyrimNet_SexLab/webui/TargetMenu/Scene/options/*.json` — live-scene group editors when focus **is** animating.
- `Data/SKSE/Plugins/SkyrimNet_SexLab/webui/actions_index.json` — generated from SkyrimNet action YAMLs (`tools/generate_actions_index.py`); `{ "actions": [...] }` only (no `by_category`).

**Order = lexicographic filename** (numeric prefixes). All JSON keys lowercase. Pulldowns / switches nest via `options[]`; each `action` needs `name` (SkyrimNet id) + `label` (WebUI display only). Optional `parameters` on `action`/`pulldown` overrides defaults. C++ loads both trees and `BuildUICatalog` picks Actor vs Scene.

**Actor sources** in `defaultsParameters`: prefer `playerActor` (player) and `currentActor` (menu focus). `ActionDispatch::ResolveSource` also accepts legacy `player` / `target` / `focus`.

**`actionSwitch`**: `options[]` of `action` children, each with SkyrimNet-shaped `eligibilityRules`. C++ evaluates in order, takes the **first** true branch, logs the winner. No match → emit disabled/greyed row using switch `label` or first child’s `label`. Menu focus is `currentActor` for `FormListCount` / strip storage.

**Outfit roles**: Papyrus `Outfit_Dress` / `Outfit_Undress(Speaker, Target, style, narration)` — Speaker performs, Target’s outfit changes; StorageUtil key `skyrimnet_sexlab_storage_items` is on **Target**. Narration `silent` → `RegisterEvent`. Style `silently`/`silent` skips both DirectNarration and RegisterEvent. TargetMenu dress/undress is papyrus `panel: outfit` → `TM_Outfit` (not YAML Start); FormListCount eligibility picks the undress vs dress left-row label; execute uses `HasStrippedItems` on selected position_0. Hotkey opens via `Menu.Open_WebUI_Target` (passes `HasStrippedItems`). LLM YAML files are `outfit_dress.yaml` / `outfit_undress.yaml` under `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/actions/` (filename equals `name`).

Regenerate the index after editing action YAMLs (`tools/generate_actions_index.py` reads `external/goodprovider.sexlab/actions`). C++ `ActionCatalog` loads at WebUI init and **reloads on every `kPostLoadGame` / `kNewGame`** (`WebUI_SetGameReady`); Start merges dictionary onto YAML `parameterMapping` and `DispatchMethodCall`s `scriptName`/`executionFunctionName`. Do not change SkyrimNet YAML schema — only action content within existing fields.

Guideline: if a pulldown would have only one child, promote that child to a top-level `action`.

## TargetMenu hierarchical param store (2026-08-02)

Do **not** remember dynamic fields under flat `sns_tm_param:<name>` — shared names (`method`, `direction`) leaked across actions (e.g. comfort `hugging` onto fucking). JS builds a parent-linked tree from the catalog (synthetic root `id=0`; DFS creation ids; `path = parent.path + '.' + label`). Values live at `sns_tm_node:{id}.{path}.{key}` (empty path → `sns_tm_node:0.style`). Global `parameter` options (e.g. `style`) read/write the **root**. Action dynamics initialize fill-if-absent by walking parents for an **allowed** YAML pipe match (style synonyms `gently↔gentle`, `normally↔normal`, `forcefully↔forceful`), else first pipe / full non-pipe description; then store on that action node. `configureTargetMenu` clears legacy `sns_tm_param:*`.

## SexLab position slots and speaker_position (2026-07-23)

In this mod's sex / punish animations, **position_0 is submissive** and **position_1 is dominant**:
- position_0 gives oral to position_1; position_1 receives oral from position_0.
- position_1 fucks into position_0; position_0 is fucked by position_1.
- Punish scene JSON puts `_pain_` (and whipping `_gagged_`) on index 0.

The **Speaker is always the subject** of LLM-facing sentences. `speaker_position` places the Speaker into that slot:
- `StartScene_Nonconsensual_Two_TargetVictim` → speaker at **pos1** (target is victim).
- `StartScene_Nonconsensual_Two_SpeakerVictim` → speaker at **pos0** (speaker is victim).
- Consensual direction tokens (Speaker as subject): `fucking` / `fuck a` / `fucking a` / service `getting` → pos1; `fucked in` / service `giving` → pos0.
- **Cuddling intents** (`cuddling` / `showing affection` / `comforting`): opposite of oral — `giving` → pos1 (hug giver / male slot); `getting` → pos0.

## Intent start/finish mirror (2026-07-23)

`GetIntentMessage(START)` → `"A and B start <intent>."`; `GetIntentMessage(END)` → `"A and B finish <intent>."` (same actors + same static intent phrase). Intent is not always sexual — examples: `sexual activities`, `showing physical affection`, `physically comforting each other`, `physically punishing`, `sexual assault`, `cuddling`. YAML `intent` values must be static phrases that fit both templates.

## Orgasm totals via GetIsOrgasming (2026-07-24)

`Scene.GetIsOrgasming(Actor, total_orgasms=-1)` is the single place that both bumps per-actor totals (`StorageUtil` + `total_orgasm`) and returns the `" is orgasming."` prompt-gate clause. Call sites: `OrgasmCombined` (stash), `OrgasmIndividual` (SLSO absolute `num_orgasms`), `OrgasmCustom` (always increment; append only if substring missing). When `thread.Animation` has tag `tentacles`, `GetIsOrgasming` appends tentacles flavor on that orgasming actor only — do **not** force-orgasm all positions from `AnimationEnd`. `OrgasmMessagesToNarration` must not increment again on flush. "again" uses the post-update `GetTotalOrgasms` count (not the pre-increment `-1` local).

## Scene pool generic fallback (2026-07-26)

`GetSceneInactive` may bind `sl_scene_generic` only when `!GetThreadActive()`. Concurrent 11th+ scenes refuse allocate (`None`) rather than overwrite a live generic — avoids CK pool expansion. `Scene.Release` always `UnsetThread_scene(tid)` including generic.

## Creator.Setup returns Bool (2026-07-26)

`Scene_Creator.Setup` returns `False` on link/empty-actor failure (no `STATUS_ACTIVE`). `CreateCreator` returns `None` when Setup fails or pool exhausted; all callers must gate on `None` (Action_Start, Menu multitarget, CreateSceneWithoutCreator, GetSceneByThread).


## Pyro / UIExtensions import (2026-07-24)

`skyrimse.ppj` imports `@ModsFolder\UIExtensions\scripts\Source`. If that folder is empty, Caprica fails with `unable to locate script UIExtensions`. Restore real UIExtensions sources there (stubs only for compile smoke tests).

## Orgasm stash / AnimationEnd pipeline (2026-09-13)

1. `OrgasmCombined` / Combined `OrgasmCustom` stash into `orgasm_messages`.
2. **No Dom slave in thread:** `thread.UpdateTimer(4.0)`; next `StageStart` flushes via `OrgasmMessagesToNarration()` into one DirectNarration.
3. **Dom slave in thread:** do **not** `UpdateTimer` (P+ `_ForceAdvance` hops) and do **not** consume the stash on StageStart. `ArmOrgasmWindow` → `RegisterForSingleUpdate(sexlab.orgasm.delay)` (default 5s), restarted on every Combined/Custom event but capped at **2× delay** from `orgasm_window_started_at`. Scene `OnUpdate` waits out `IsInMenuMode`, then `FlushOrgasmWindow` (`AlignActors` then one DirectNarration of every `" is orgasming."` clause). Immediate `OrgasmHelper` on melt would be overwritten by a later player climax DN.
4. `SetStyleDialog` skips its DirectNarration while `orgasm_messages_set` (style is already in scene JSON).
5. `AnimationEnd`: leftover stash is prepended to the finish DirectNarration (must include `" is orgasming."`). Do not RegisterEvent-only leftover — 0550 gates on DirectNarration. Then `Release` (UnregisterForUpdate). SeparateOrgasms afterglow unchanged. Do not narrate ongoing activity at end.
6. `AnimationStart` (STATUS_SETUP): flush a pending stash before clearing — do not drop a melt that raced AnimationEnd→next start.
7. Handler delayed melt: after 1s, retry `manager.OrgasmCustom` if the scene is back; only DirectNarrate when still unreachable (keeps scene totals / Combined window in sync).

**Symptom (2026-09-13):** Dom HUD `Nina's brain melts…`, `total_orgasm` 0→1, no `" is orgasming."` DN; 0550 never gated. SexLab hotkey SkyMessage was open; Combined stash waited on StageStart/`UpdateTimer`; style DN (`Bob changes from 'forcefully' to 'gently'`) took the slot.

**Symptom (2026-09-13 later):** Melt DN correct (`Nina is orgasming`, total 0→1). Last-stage Combined then flushed `Nina is orgasming. Bob is orgasming.` even though DOM skipped the player-tease HUD and Nina’s total stayed 1.

**Cause:** `OrgasmMessagesToNarration` Combined slave fallback treated lifetime `total_orgasm > 0` as “orgasming now”. Also: MO2 profile was loading the installed release without `ArmOrgasmWindow` / `orgasm_narrated`.

**Fix:** Position JMap `orgasm_narrated` records how many orgasms were already spoken. Flush marks it when emitting a stash clause. Fallback only if `GetTotalOrgasms > orgasm_narrated`. Already-spoken slave gets `" is not orgasming right now."` (not denied). Enable the git workspace mod in MO2 when testing.

**Symptom (2026-09-13 StageEnd melt):** DOM HUD `Nina melt orgasm` between `HookStageEnd` and `HookStageStart`. `Get_Threads` stayed `total_orgasm: 0`. StageStart sent `continue activity`. No `"brain melts"` DN.

**Cause:** `GetThreadByActor` / `GetSceneByThread` require SexLab state `animating` or `prepare`. During StageEnd the controller is often neither, so `OrgasmCustom` aborts. Separately, first-stage melt flushed via `RegisterEvent` then `DirectNarration` of the same sentence; `CheckDuplicate` emptied the DN (0550 gates on DN only).

**Fix:** `GetSceneByActor` scans `thread_scene` (and `sl_scenes`) when the state filter misses. `OrgasmCustom` uses `GetThreadByActor(any_state)` + `GetSceneByThread(any_state, create_if_missing=false)`. Handler delays the melt 1s if scene is still None, then retries `OrgasmCustom` before falling back to DirectNarration. StageStart RegisterEvents the stage desc only, then DirectNarrates the orgasm sentence.

## Actor lock key (2026-07-23)

Creator locks live in C++ `ActorLocker` (co-save `ALCK`); `TryLock` / `Unlock` mirror StorageUtil `skyrimnet_sexlab_scene_actor_lock` for SkyrimNet action YAML and TargetMenu eligibility (not `skyrimnet_sexlab_actor_lock`).

## Punish-rape setting_name must match scene file (2026-07-22)

`sexlab_punish_rape_target.yaml` / `sexlab_punish_rape_target_by_target.yaml` must use `setting_name: punish_pleasure_pain_rape` (file `scenes/punish_pleasure_pain_rape.json`). A swapped token order (`punish_pain_pleasure_rape`) fails to load the scene. Hotkey Menu.psc uses the correct name. See review-checkpoint `Y-RapeSettingName`.

## SkyrimNet action YAML practice (2026-07-18)

Full authoring guide: [docs/authors/actions.md](docs/authors/actions.md).

Actions live in `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/actions/`. The YAML filename must equal the in-file `name`. Executable YAMLs dispatch to `SkyrimNet_SexLab_Actions` via positional `parameterMapping` — order and types must match the Papyrus signature; mapping `name` is LLM-facing only.

- **Hard limit: max 8 `parameterMapping` entries** per action YAML (SkyrimNet). Threesome actions already use all 8; do not add a 9th — fold into an existing dynamic, use `setting_name`, or a fixed-role Papyrus wrapper.
- `static` requires `value`; `dynamic` requires `description` (not `value`).
- Prefer Papyrus slot names in mappings (`method`, not `type`; `how` for outfit).
- Action `name` must be unique across all YAMLs.
- Fixed-role nonconsensual two-actor scenes use `StartScene_Nonconsensual_Two_TargetVictim` / `_SpeakerVictim`. Dynamic victim uses `StartScene_Nonconsensual_Two` with an explicit `victim` mapping. Do not pass obsolete `speaking_victim`.
- Eligibility rule groups that exist should set `logicalOperator` and `required: true` (`required: false` is ignored by SkyrimNet).
- Category parents: only `name` / `description` / `customCategory` / `enabled` / eligibility — no `description_` field; keep PARAMS JSON valid.

Upstream schema: [WORKFLOW_ACTIONS.md](https://github.com/MinLL/SkyrimNet-GamePlugin/blob/main/docs/modding/WORKFLOW_ACTIONS.md).

## StageStart scene-change must not wipe orgasm narration (2026-07-17)

**Symptom**: `OrgasmCombined` stashes `"bob is orgasming. "` and sets `orgasm_messages_set`, but final DirectNarration is only `"Scene changes to …"` + cum — no `" is orgasming."`, so `0550_sexlab_narration.prompt` never gates.

**Cause**: In `Scene.StageStart`, after building `narration` from `orgasm_messages`, `desc != description_last` did `narration = "Scene changes to "+desc`, which replaced the orgasm/denied block. `orgasm_happened` stayed true (cum still appended); only the orgasm text was lost.

**Fix**: When the stage description changes, lead with `"Scene changes to "+desc` and **append** any existing orgasm narration instead of assigning over it. Non-orgasm ChangePosition path (empty narration) is unchanged.

## EnsureActorArraysLargeEnough must check both arrays (2026-07-16)

**Symptom**: `OrgasmCombined` — `Cannot access an element of a None array` on `orgasm_messages[i]`.

**Cause**: `EnsureActorArraysLargeEnough` early-returned when only `position_objs` was large enough. After save/load (or when `orgasm_messages` was added later), `position_objs` can be restored while `orgasm_messages` stays None.

**Fix**: Early-return only when **both** `position_objs` and `orgasm_messages` exist and meet `size`. `OrgasmCombined` also calls `EnsureActorArraysLargeEnough(num_actors)` before indexing (same pattern as `OrgasmCustom`).

## Papyrus string literals do not treat `\n` as newline (2026-07-15)

`"\n"` / `"\r\n"` in Papyrus source are backslash + letter(s), not control characters. Use `StringUtil.AsChar(10)` (LF) and `StringUtil.AsChar(13)` (CR). This project already does that in `Stages.psc` / `MCM.psc` via a `newline` field.

Text bound for SkyrimNet's Inja parser goes through `SkyrimNet_SexLab_Utilities.ParseInja`, which runs the native `InjaPrepare` (backslash+`n` -> LF) before `SkyrimNetApi.ParseString`. Never call `SkyrimNetApi.ParseString` directly. The JSON variable value is not rewritten: `
` there is a valid JSON escape.

## SexLab orgasm narration trigger (2026-07-14)

**Prompt**: `SKSE/Plugins/SkyrimNet/external/goodprovider.sexlab/prompts/submodules/user_final_instructions/0550_sexlab_narration.prompt` uses `contains(_direct_narration, " is orgasming.")`.

**Contract**:
- Orgasming actors’ clauses in Combined/custom narration must include `" is orgasming."`.
- Non-orgasming / denied clauses must not (e.g. Combined and Separate `<lead-in>name+" is not orgasming right now. "` / `<lead-in>name+" was denied an orgasm by <denier>. "` with the enjoyment lead-in `Scene.BandLeadIn` — "Though aroused, " / "Although close, " / "Although on the edge, " — `HandleOrgasmDenied`, “did not orgasm”, afterglow “failed to orgasm”). Combined flush and `OrgasmIndividual` name every non-orgasming actor; do not use a generic “only listed actors” sentence. Actors with scene totals > 0 get `" is recovering from her orgasm. "` via `Scene.NotOrgasmingClause`.
- Dom custom path: `Handler_DOM.DOMSlave_Orgasmed` → `Scene_Manager.OrgasmCustom` appends `". "+name+" is orgasming."` before Scene stashes/sends. Required for the prompt gate.
- Dom Combined fallback: when `_dom_slave`, `orgasm_expected==1`, totals > 0, and custom message empty, Scene still appends `name+" is orgasming. "` so the prompt gate fires if Dom feed raced past Combined.
- Dom feed: sibling `SkyrimNet_DOM_Events.OnNotificationSent` (Ext3 on) routes **melt** phrasing (`brain melts` / `mind melts` / `overwhelmed by orgasm` / `submerged by orgasm`, not `your orgasm`) to `DOMSlave_Orgasmed`. Do not match bare `"orgasm"`. The player-climax tease (`squirms under your grasp as your orgasm submerges you`) is skipped in Dom `OnNotifcationSkip` and again in `Handler_DOM.DOMSlave_Orgasmed` (no OrgasmCustom / DN). Prefer notifications over `DOMOnOrgasm` (faster; leave Orgasm unregistered). Dom `SexLab_AnimationStart` may `DisableOrgasm` on Dom actors so SexLab hooks alone will not narrate them. If Ext3 is off: Dom melt HUD can fire while DN denies the slave or narrates other actors only — see SkyrimNet_DOM KNOWLEDGEBASE “Dom melt without DirectNarration”.

**SeparateOrgasms**: Manager skips Dom on `SexLabOrgasm`; `Scene.OrgasmCustom` must use `config.SeparateOrgasms` and call `OrgasmHelper` immediately when Separate is on; Combined stashes into `orgasm_messages` and, with a Dom slave, arms the Scene `OnUpdate` window instead of StageStart/`UpdateTimer`.

## Scene pool / GetSceneInactive None (2026-07-12)

**Symptom**: `Cannot call SetThread() on a None object` in `GetSceneInactive` after `Failed to find inactive sl_scene using generic`, even with **no active SexLab animations** (pool should be free).

**Causes**:
1. Property rename `scenes`/`scene_generic` → `sl_scenes`/`sl_scene_generic`: Auto property fills are **baked into saves**. Old saves keep empty new-name properties; `creators` (unchanged name) still works. Runtime pool looks empty → fallback to None generic → crash.
2. `sl_scene_generic` Auto property unresolved → fallback `SetThread` crashed (no None guard).
3. `STATUS_*` were `Auto` (not `AutoReadOnly`). Saves can corrupt constants so `IsActive()` stays true forever.
4. `Initialize` did not reset `status` / clear stale `thread`.

**Fixes**: `RebuildScenePool()` via `GetFormFromFile` every Setup; None-guard + generic recovery; `STATUS_*` → `AutoReadOnly`; reset `status`/`thread` on Initialize; reclaim by `GetThreadActive()` (not status alone).

## DOM / external thread scene bind race (2026-07-27)

**Symptom**: Native DOM SexLab threads log `[SkyrimNet_SexLab_Stages.GetStageDescription] thread is None` shortly after `SetPosition` during scene auto-create. SkyrimNet prompts may lack activity/description for that thread.

**Cause**: `GetSceneInactive` published `thread_scene[tid]` before `SetThread(thread)`. A reentrant `GetSceneByThread` (from `SaveThreadsJson` / decorators during first-frame Setup) saw `GetThread() == None`, failed reference equality, and `Release()`'d the scene mid-Setup. `SetPosition` could still finish; later `GetDescription` ran with `thread == None`.

**Fixes**: `SetThread` before `thread_scene[tid]` in `GetSceneInactive`; `GetSceneByThread` treats `thread_scene[tid]` as authoritative (rebind when `bound == None` or `bound.tid` matches — do **not** require `IsActive()`, because Setup only sets `STATUS_SETUP` at the end); `EnsureSceneForThread` on `HookAnimationStart` / `HookStageStart`; thread guards in `Scene.AnimationStart` / `GetDescription` / `GetThreadObj`. Release only on tid mismatch.

## Scene narration prompts (2026-09-09)

Only afterglow and cum go through `RenderSlPrompt` (`helpers/sexlab/afterglow.prompt`, `helpers/sexlab/cum.prompt`). That helper is `SkyrimNetApi.RenderTemplate` then `ParseString` with namespace `sl` JSON (same as Stages `ParseString`). Empty, error-looking, or leftover-`{{` renders fall back to the previous Papyrus sentence. A single name is string `sl.name` (`{{sl.name}}`), not a one-element array. All other scene DirectNarration strings are inline Papyrus. The `" is orgasming."` 0550 gate is still emitted by `GetIsOrgasming`; that function still bumps totals before wording.

## Description Editor actor table (2026-09-20)

Scene-pick anim rows are stubs: `_in_thread_anims` (`Scene.psc`) carries only `_registry/_name/_tags`, so `_pos_no_orgasm` / `_pos_speaking_modifiers` / `_position_count` are absent. The Description Editor fetches the DB row with `onAnimDbQuery {_type:"anim", _registry}` (stub detected by `_position_count == null`). `info.positions[i]._no_orgasm/_speaking` are live scene values, not anim defaults.

**Registry casing**: `AnimationDB` stores and returns registries lowercase (`_registry` in `onAnimDbQuery` replies), while scene-derived registries (`info.activeRegistry`, `_in_thread_anims`) keep SexLab casing (`B_B_3pFFMMis`). Joining a DB reply to a scene row must compare case-insensitively (`deRegEq`); a strict `===` silently dropped the row and the actor table never rendered.

## Description Editor stage step vs game pause (2026-09-20)

**Symptom**: after ◀/▶ while the overlay pauses the game, later steps show the notification `dropped (thread not active)`; `SkyrimNet_SexLab.log` has `GetThreadActive: thread is not animating or prepare 'Advancing'`.

**Cause**: vanilla SexLab `GoToStage` sets `Stage` and enters state `Advancing`, which finishes via `RegisterForSingleUpdate` (game time) → `Animating` + `StageStart`. With `Focus(view, pauseGame=true)` game time is frozen, so the thread stays `Advancing` and `GetThreadActive()` rejects every commit. `thread.stage` changes synchronously, so a push right after `GoToStage` looks like the thread reported back but it has not.

**Fix**: JS auto-unpauses for a step and re-pauses on the `_stage_started` push sent from `Scene.StageStart`; the `ApplyWebUICommit` push only moves the row.

## Hotkey during stage change: no scene in overlay (2026-10-08)

**Symptom**: the hotkey opens the overlay with no scene (`seed after bind pick=none inThread(0)=[]`) while a SexLab scene is running. Switching actors in the ControlMenu does not bring it back. `SkyrimNet_SexLab.log` has `GetThreadActive: thread is not animating or prepare 'Advancing'` right after `ProcessHotkey`.

**Cause**: the same freeze as the 2026-09-20 entry above, hit on overlay open. The hotkey landed mid stage-change and the overlay pause froze the thread in `Advancing` until close. `BuildAllSceneInfosJson` / `WebUI_TakeCancelSnapshots` filtered on `GetThreadActive()` (`animating`/`prepare` only), so the scene was left out of the one-time seed. `GetSceneInactive` used the same check, so a slot whose thread was `Advancing` counted as free and could be reclaimed by a new scene.

**Fix**: `Scene.GetThreadInScene()` also accepts `advancing`/`refresh`. Listing and occupancy checks use it: `GetSceneInactive`, `BuildSceneConnectionsJson`, `WebUI_TakeCancelSnapshots`, `BuildAllSceneInfosJson`, `WebUI_OnSceneConnectionChange`, and `Menu.WebUI_ConfigureFocusScene`. `GetThreadActive()` stays the commit gate. `Menu.ProcessHotkey` → `WaitForStageChange` waits up to about 3s, game still unpaused, for the target's thread to reach `animating` before it opens the overlay.

## WebUI click-lockout from timer-driven pause toggle (2026-09-22)

**Symptom**: after a Description Editor autosave, the whole overlay stopped responding to clicks — cursor still moved, Escape still closed the overlay — but nothing was clickable. `SkyrimNet_SexLab.log` showed zero entries for the rest of that session: no click ever reached a native JS listener again.

**Cause**: a `deSaveToDisk()` change unpaused the game for a live "dressed" toggle save, then re-paused via a bare `setTimeout(deRepauseAfterStep, 500)`. Every other caller of the `onGamePauseSet` → C++ `Unfocus(g_view)` + `Focus(g_view, paused)` pair (`WebUI.cpp:976-988`) fires it from a real click (the pause button) or from a real click whose re-pause then waits on an actual completion push (`deStageStep` → `_stage_started`, see the entry above) — the 20s timer there is only ever a fallback, expected to be pre-empted by the push almost every time. This new call site had no completion signal to wait on (`Outfit_Dress`/`Outfit_Undress`/`WebUI_ApplyLivePositions` push nothing back to JS — `Target_Menu_Refresh` is unrelated and gated on TargetMenu focus, not Description Editor state) and no antecedent user-input-event in the timer callback's JS turn. That untested combination — native `Unfocus`+`Focus` fired from a bare timer with nothing else in flight — is the prime suspect for PrismaUI/CEF losing click hit-testing while OS-level cursor movement and the separate `KeyHandler` Escape sink kept working.

**Fix / rule**: reverted — `deSaveToDisk()` no longer touches pause state; the dressed-toggle live-apply just attaches `_scene_sid`, same as before. Going forward: never call `onGamePauseSet` from a bare timer. Either gate the re-pause on a real completion push (mirror `_stage_started`), or don't automate the pause toggle for an action that has no completion signal — let the user drive the existing manual pause button instead.

## Description Editor scene pulldown empty: `_in_thread_anims` JSON corruption (2026-09-22)

**Symptom**: a live scene (confirmed valid server-side — `BuildWebUISceneMenuObject` reports correct `positions`/`names`/`stage`) is not offered as an option in the Description Editor's "scene:" pulldown. Pre-existing, intermittent/data-dependent; unrelated to any change made the same day.

**Cause**: `WebUI_SeedSceneInfos` (`Menu.psc:140`) → `manager.BuildAllSceneInfosJson()` (`Scene_Manager.psc:928`, loop at `:954-963`) → `ObjectToLowerCaseKeyJson(root)` (`Scene_Manager.psc:968`) → native `JsonLowerCaseKeys` fails to parse the aggregate JSON it was handed → `ObjectToLowerCaseKeyJson` (`Utilities.psc:763-773`) downgrades **the entire payload**, not just the bad field, to `"{}"` on any parse failure → JS `seedSceneInfos({})` → `sceneInfoByKey` gets zero active entries → `deListActiveSceneKeys()` returns `[]` → pulldown never lists the scene. This also silently defeats live-apply saves that resolve their scene via `deActiveSceneForRegistry`'s no-pick fallback, since it iterates the same empty list.

A diagnostic `Trace` added to `ObjectToLowerCaseKeyJson` (dumping the raw pre-lowercase JSON on failure instead of swallowing it) captured an exact repro: the `_in_thread_anims` array (built in `BuildWebUISceneMenuObject`, `Scene.psc:2477-2504`, from `thread.Animations`) has a well-formed run of anim entries, then one entry missing its `_registry`/`_tags` fields (only `_name` present), then ~48 literal unquoted **uppercase** `NULL` tokens as raw array elements — not valid JSON, and not a string this codebase's own manual JSON walker (`Utilities.psc:635-694`) ever writes (audited: every path there returns valid JSON or lowercase `"null"`; grepping `Scripts/Source` for `"NULL"` finds nothing). Root mechanism not yet confirmed — leading theory is `thread.Animations` (SexLab's own array) containing trailing invalid/`None` entries past a real count, with some property getter on them (`.Registry`, `GetTagsString`) failing in a way that isn't going through this codebase's `JsonQuote`/`JsonForm`. See `checkpoints/skse-scene/v3-checkpoint.md` §0 for the full capture and suggested next instrumentation step.

**Fix**: not yet fixed — diagnostic only, landed to unblock the next debugging session with a precise repro instead of a guess.

## JsonStore handles went negative: session >= 32 (2026-09-26)

**Symptom**: Description Editor showed clothed `0,0` / orgasm `1,1` for an animation whose `_local_` file says `clothed [1,1]`, `orgasm_expected [0,0]`; actors stripped at scene start; DE Save wrote the file correctly but never re-dressed actors, and reopening the DE showed `0,0 / 1,1` again. Log: one actor's `RestorePosition` repeated many times in a single scene.

**Cause**: `JsonStore.cpp` started sessions at 32. The session sits in handle bits 31..26, so session >= 32 sets bit 31 and every handle is a negative int32. Papyrus guards handles with `> 0` / `< 1` (~40 sites): `EnsureActorArraysLargeEnough` recreated `position_objs[i]` on every call (losing state, re-running `RestorePosition`), and `SeedOverlayFromAnimDb` / `WebUI_ApplyLivePositions` skipped every `position_objs[i] > 0` write.

**Fix / rule**: sessions are restricted to 16..31 (`kLastSession = kSessionMask >> 1`) with a `static_assert` that the largest handle fits in a positive int32. Handles must always be in `(0, INT32_MAX]`; never widen the session/gen/slot layout into bit 31.

## Style sets passive enjoyment rate, not animation speed (2026-11-13)

**Rule**: scene style (gently / normally / forcefully) only scales mini-game / DOM passive enjoyment gain: `OrgasmEngine::kSpeedLevels` = 0.8 / 1.0 / 1.1. It never changes animation playback speed (the `sexlab.speed.*` settings are gone). Papyrus `Scene.ApplyStyleLevel` pushes the level per actor (`SetStyleLevel`) because it runs **before** `Engine_BeginScene`; `BeginScene` copies the first actor's entry into `SceneState.styleLevel`, and a later `SetStyleLevel` on the front actor updates it live. HUD Num −/+ move `levelOffset` on top of the style (passive only); a style change resets it. The section below is historical: `AnimSpeed` still exists as a public native, unused by style.

## Style-driven animation speed (2026-09-27, superseded 2026-11-13)

SexLab 1.6x has no playback-speed API. `AnimSpeed.cpp` hooks `UpdateAnimation` (vfunc `0x7D`) on the `Character` and `PlayerCharacter` vtables and scales `a_delta` for actors in a FormID map (empty map → no lock, pass-through). **Rule**: this changes speed only. SexLab stage timers, the orgasm window and voices run on Papyrus real time and must stay untouched — never pair a style change with `UpdateTimer` / `AdvanceStage`. Every position in a thread gets the same multiplier (`Scene.ApplyStyleSpeed`), or paired animations drift apart. Speeds are set at `AnimationStart` and on `Scene.SetStyle` / `SetStyleDialog` / `ChangeStyle`, cleared at `AnimationEnd` / `Release`, and the whole map is cleared on load / new game. VR: vfunc index not verified (SE ≠ VR).

## SkyrimNet CppAPI include path (2026-09-27)

SkyrimNet's `PublicAPI.h` now lives in `c:\Skyrim\dev\mods\SkyrimNet devkit\CppAPI`. `SKSE_Source/CMakeLists.txt` includes `"../../SkyrimNet devkit/CppAPI"` (quoted — the folder name has a space). The old `../../SkyrimNet/CppAPI` no longer exists; `skyrimnet beta25 rc6\CppAPI` and `SkyrimNet Tester\CppAPI` are stale copies — do not point the build at them.

## DirectNarration while the game is paused (2026-09-27)

**Symptom**: changing style in the Description Editor narrated, but SkyrimNet logged `DialogueManager::GenerateResponse: NPC Nina failed to generate a response`. SkyrimNet.log showed every Papyrus decorator refused with `Blocking VM call for decorator … because game is paused` — the overlay pauses the game (Focus pauseGame), so the follow-up speaker had no decorator data.

**Rule**: never call `SkyrimNetApi.DirectNarration` directly; use `SkyrimNet_SexLab_Utilities.SendDirectNarration` (the `DirectNarration` / `DirectNarration_Optional` wrappers already do). While paused (`WebUI_IsGamePaused()` or `UI::GameIsPaused()`), native `QueueDirectNarration` stores it in `NarrationQueue.cpp`; a watcher posts a game-thread check every 250 ms and, once unpaused, joins the queue (sentence-joined, exact repeats dropped, first source/target, purge if any asked) into one `DirectNarration_Flush`. Load / new game clears the queue.

## New SKSE .cpp needs a CMake reconfigure (2026-09-27)

`CMakeLists.txt` collects `src/*.cpp` with `file(GLOB …)` at configure time. A new source file links as "unresolved external" until CMake reconfigures — touch `CMakeLists.txt` (or rerun the configure preset) before `cmake --build`.

## OrgasmEngine: real scenes run 2-3.5x their stage timers (2026-10-01)

**Symptom:** with the mini-game off, actors orgasmed every ~50 s (player 4x in one scene).

**Cause:** the passive base rate is `100 / targetSecs` from SexLab's stage timers, but held stages (narration, LLM pacing, pause) made scenes last ~200-285 s against a 58-88 s target. Passive gain also kept running while paused.

**Fix:** defaults `passive_mult` 0.4 / `aggressor_mult` 0.45 / `victim_mult` 0.3 / `jitter_max` 1.1; no gain while `sc.paused`. With those rates the final-stage safety net (needs 90) then skipped everyone (38-86), so orgasms are now decided by the gate before the final stage (chance = enjoyment %), the lead's orgasm target (`sexlab.ending.*`) and +5 per stage advance. Rule: tune rates against observed real scene length, not stage timers; don't gate the ending orgasm on a hard enjoyment threshold.

## OrgasmEngine owns orgasms; SexLab trigger off (2026-09-29)

- **Engine:** `SKSE_Source/src/OrgasmEngine.cpp` decides every orgasm. `Scene.Engine_BeginScene` calls `thread.DisableAllOrgasms(true)`.
- **Firing:** the engine uses `thread.ForceOrgasm`, which is `DoOrgasm(true)` and bypasses `NoOrgasm` / `DisableOrgasms`.
  - It still runs SexLab's cum, sound, the `SexLabOrgasm` event and the `QuitEnjoyment` reset.
  - It keeps SexLab's 5 s "excessive" guard.
  - **SLSO swallows it (2026-10-14, Radiant Prostitution read 0 orgasms):** SLSO's guard `|RealTime[0] - LastOrgasm| < 5` applies even to `DoOrgasm(true)`. SLSO's game spell with `game_edging` on, in a 2-actor scene, calls `HoldOut(3)` once SexLab enjoyment passes 95 (our mirror puts it there), moving `LastOrgasm` to ~now. Our fire then sends no `SexLabOrgasm` (no cum, nothing for mods that count it), and `ownOrgasmsInFlight` stays raised. Fix: `Scene.SexLabForceOrgasm` uses SLSO's `sslActorAlias.Orgasm(-2)` (resets the guard, then `DoOrgasm(true)`) via native `SLSOForceOrgasm` (`DispatchMethodCall`; our compile headers are vanilla SexLab, which has no `Orgasm()`). Rule: never call `thread.ForceOrgasm` directly; use `SexLabForceOrgasm`.
- **Engine disabled (`sexlab.enjoyment.engine_disabled`, 2026-10-14):** `DisableAllOrgasms` is set from the flag in `Engine_BeginScene` only, so toggling mid-scene leaves that thread as it started (engine off + SexLab's trigger still off = no orgasms but forced ones). Applies from the next scene. Our hooks are skipped too, or DOM would roll twice.
- **Thread hooks kept, at SexLab's timing:** the thread-wide switch stops SexLab sending `OrgasmStart` / `OrgasmEnd` itself.
  - `Scene.Engine_SetStage` sends `OrgasmStart` once, on entering the final stage of a non-LeadIn animation. It sends `OrgasmEnd` on leaving that stage, or at `AnimationEnd` (`orgasm_hook_open`).
  - They are **not** sent per orgasm: an early partner orgasm would use up DOM's once-per-scene hook roll.
  - Other mods still get `HookOrgasmStart` / `HookOrgasmEnd`; our own `Manager.OrgasmCombined` ignores them for engine-managed scenes.
- **DOM always rolls once per scene:** DOM hooks `HookOrgasmStart_DOM<id>ORGASM`. If that never fires, `handleSexEndEvent` calls `handleSexOrgasm` at AnimationEnd (`had_handle_orgasm`). `SexLabOrgasmSeparate` only comes from SLSO.
- **Timed enjoyment rate:** the engine's base rate is `100 / (stages 1..N-1 + 0.9 × final)` seconds from the thread's stage timers (`GetTimer` rule). It is a fixed rate, so pausing, repeating stages or speeding up add enjoyment. The role keys are multipliers now, under new names: `sexlab.enjoyment.passive_mult` / `aggressor_mult` / `victim_mult`. The old absolute `*_rate` values would have been misread as multipliers.
- **sslThreadController `StageTimer` / `TimedStage` are private script variables** (not properties), so other scripts can't read or set them. For the pause hotkey, use the public `UpdateTimer(sec)` (sets `TimedStage = true`, `StageTimer += sec`) and `ResolveTimers()` (resets `TimedStage = Animation.HasTimer(Stage)`). `GoToStage` → `PlayStageAnimations` resets `StageTimer`, so a hold must be re-applied at StageStart.
- **A released final stage can still never end** (2026-10-08, `review-logs/2026-10-08_114804`): the controller advances only on `(AutoAdvance || TimedStage) && StageTimer < now` in its own `OnUpdate`. After `Ending_Poll`'s release a player scene got no `StageEnd` at all, and the private timer state can't be read to say why. `Ending_Watch` ends the animation `FinalStageRemaining + 15 s` after the release. Its trace logs the readable inputs (`thread.AutoAdvance`, `HasTimer`, `IsInMenuMode`, state). Also, SexLab 1.66 `sslActorAlias` sets a player thread's `AutoAdvance = Config.AutoAdvance`; with that off, `ResolveTimers()` on an untimed stage leaves it waiting for the advance key.
- **`thread.positions` in `AnimationEnd`:** SexLab resets the ending thread concurrently, so `thread.positions` can turn unreadable partway through the handler ("Cannot get the length of a non-array"). Read it once into a local at entry.
- **Pause key DX:** `MapVirtualKey(VK_PAUSE)` returns no scancode. `HotkeyVkToDx` maps it to DIK_PAUSE 0xC5 explicitly.
- **Num Enter DX:** Num Enter and main Enter are both `VK_RETURN`, so the dashboard can't tell them apart. `HotkeyVkToDx` puts `VK_RETURN` in the extended list (0x80 | 0x1C = 0x9C, DIK_NUMPADENTER): Enter always binds Num Enter, and main Enter can't be bound. Aid defaults to it.
- **DOM compile headers:** `SkyrimNet_DOM/Headers_Source/DOM/` stubs (imported by `skyrimse.ppj`) only declare what we call. Add a member there (copied from `extern/Source_DOM`) before using it from Handler_DOM, or Pyro reports "not a property".
- **DOM has no fixed orgasm threshold:** `IsOrgasmingAfterArousal` succeeds when `RandomFloat()` (0..1) is below a computed, unclamped `chance`, and the rolled value is a local that can't be read. The HUD's % is an estimate: it takes the best act modifier whether or not the act was played, and leaves out `handleSexOrgasm`'s virginity doublings and `× 0.3` not-aroused penalty. The light `StepRoll` scales only the act base by `share`, so the additive bonuses apply in full on every step. `sexlab.hud.dom_enjoyment` lists these values in game.
- **Why thread-wide:** a per-actor `DisableOrgasm` would be re-enabled by the existing `DisableOrgasm(a, false)` call sites. Those now route through `Scene.SetOrgasmDisabled`, which also sets the engine block.
- **Enjoyment trap:** SexLab's `CalcReaction` uses the **absolute** enjoyment, so a large negative `BaseEnjoyment` reads as strong. The engine's mirror (`AdjustEnjoyment(ours − GetEnjoyment())`) never targets below 0.
- **HUD view:** `hud.html` is shown but never `Focus`ed, so it does not pause the game or take input. Keys come through `KeyHandler` HUD keys, not the page.
- **Key codes:** mouse buttons are DX 256 (LMB), 257 (RMB) and 258 (MMB). Arrows, Home, End, PgUp/PgDn, Ins and Del need the 0x80 extended bit; `MapVirtualKey` VSC omits it (End = 0xCF, not 0x4F). Numpad keys are the plain scancodes (Num 1 = 0x4F, Num 7 = 0x47) and DirectInput reports them the same with NumLock on or off; the scene keys default to them.
- **Menu hotkey on Delete did nothing (user report, 2026-12-19, v0.37.0 to 0.37.12):** the menu key had its own two VK to DX conversions without the 0x80 bit, so Delete registered as 0x53 (Num .) and Num / as 0x35 (main /). Log signs: `ApplyMenuHotkey: ... vk=46 dx=0x53`, then `KeyHandler: key dx=0xd3 has no binding` (once per session). Both now use `MenuHotkeyVkToDx`. Convert every dashboard hotkey through `HotkeyVkToDx`, never plain `MapVirtualKey`. Delete confirmed in game 2026-12-19.
- **Unconfirmed in-game:** a PrismaUI view shown but not focused, used as a live HUD. Also unlinking mouse `ButtonEvent`s to stop attacks — confirm neither affects the overlay cursor (HUD keys are inactive while the overlay is visible). SE only; VR untested.
- **Other plugins using SexLab directly:** the engine still watches `SexLabOrgasm`. Our own orgasms are told apart by an in-flight counter (`ConsumeOwnOrgasm`); anything else is recorded (`NoteExternalOrgasm`) and narrated once. An outside `AdjustEnjoyment` is detected at mirror time as a jump of 3 or more from the last value we set (`sl_mirror_set`) and added to the engine.
- **Unconfirmed drift:** the detection assumes SexLab's own drift between mirrors (at most 3 s apart) stays under 3. The unskilled time term is about 0.2/s. The skilled `CalcEnjoyment` drift is not verified — watch for false "external SexLab change" traces.
- **Orgasm expected vs. denied:** `no_orgasm` (not expected, from AnimDB or the scene) only zeroes passive gain (`SetOrgasmExpected`) and gates SexLab voice below 50. It does not block. `deny_orgasm` is the only scene block (`SetSceneBlocked`). It is set by the player (HUD PgDn, Description Editor 🔒) or an aggressor NPC (LLM `SexLab_DenyOrgasm`), survives animation changes, and is independent of `no_orgasm`. Before this split, "-" only blocked the orgasm, so enjoyment still climbed to 100.

## One orgasm DN per moment: group join, allow, budget (2026-09-30)

- **Group:** every orgasm (engine, forced, safety net, allow, DOM melt, external SexLab) makes everyone else at `sexlab.enjoyment.group_join` (95) or more orgasm too: `OrgasmEngine::JoinGroup`, one `Effect_OrgasmGroup`. (2026-10-03: replaced by a roll, chance = enjoyment %, plus the early final roll; `group_join` removed.)
- **Gate strings are now three:** `" is orgasming."`, `" are orgasming"` (grouped "A and B are orgasming.") and `" forced to orgasm"` (WebUI force: "Nina is forced to orgasm by Bob."). They must stay in sync with `0550_sexlab_narration.prompt` (both copies). Not-orgasming wording changed to "isn't / aren't orgasming right now", and denied to "is denied orgasm by <deny_by>"; neither may hit a gate string.
- **Allow must be atomic:** unblocking with `SetSceneBlocked(false)` and then checking lets the 250 ms tick fire first, without the "allows ... to orgasm." prefix. `OrgasmEngine::AllowOrgasm` unblocks and fires under one lock.
- **Papyrus `Key` is a type:** a local `String key` fails with "cannot name a variable or property the same as a known type or script". Use `melt_key`.
- **Arrays to Papyrus:** `RE::MakeFunctionArguments` packs `std::vector<RE::Actor*>` / `std::vector<std::int32_t>` as Papyrus arrays. Avoid `std::vector<bool>` (proxy elements); send int 0/1.
- **Budget:** `sexlab.narration.max_chars` (350). Overflow goes out as one `RegisterEvent` after the DN and never holds a gate string, so `CheckDuplicate` cannot blank the DN.

## AnimDB tag synonyms; no SexLab.GetAnimationsByTags (2026-10-01)

- **Row tags are not sanitized:** `AnimRow::tags` are only `ToLower`'d. `SanitizeTag`'s aliases (`pussy` → `vaginal`, `ass` → `anal`) apply only to query input. Synonym members must be loaded with lowercase and trim **only**. Running them through `SanitizeTag` would turn the cluster's `pussy` into `vaginal`, and the 17 `pussy`-tagged rows would stop matching.
- **Never cluster DD restraint tags together** (`yoke`, `armbinder`, `hogtied`), not even in broad. `AppendMatchingTags` adds worn-device tags to keep only animations playable in that device; a yoke = armbinder cluster would hand an armbinder wearer yoke animations. Also keep `hug` apart from `cuddling`: `resolved == "hug"` plays the hug idle (`Actions.psc`).
- **Papyrus default args are compiled into the caller:** adding `String synonyms = "broad"` to the `AnimDb_ResolveTags` native means every **caller's** `.pex` must be recompiled (`Actions.psc`). Otherwise the old pex passes 2 args to a 3-arg native and fails at runtime. Pyro's incremental build only recompiles changed sources, so touch the callers.
- **SexLab literal lookup removed:** `GetAnimationsByTags` ignores synonyms, and with `require=false` and no tags it returns every N-actor animation (the P+ enjoyment-wait loop). All Scene_Creator tag selection is `SelectAnimationsFromAnimDb` (full query, then peel), with `_rank` (+ `_rank_pos_genders`) so the cap of 32 keeps the best matches (described → cast-gender fit → least played → random) rather than the alphabetical first 32. Since 2026-11-11, rows with gender tier 2 are dropped when any row fits (see "Solo scene picked the other sex's animation" at the top).

## Scene settings filter TargetMenu starts (2026-10-02)

- **Random Start is filtered by the scene setting alone.** The scene-start panel opens with method `random`; `ssStartRandom` sends only the setting's tags/suppress. Before `tags_any`, sex/rapes matched all 411 two-actor animations and cuddle/punish matched oral sex, kisses and GS poses. Every TargetMenu setting must name its intent with `tags_any` (or `exclude_settings` / `tags_prefer`).
- **Tag suppress is too blunt to express "not an affection animation".** Suppressing `cuddling`/`hug`/`spooning` drops sex animations like Hugging Fuck / Leito Spooning and still lets kissing-only animations through. `exclude_settings: nonsexual,nonsexual_platonic` drops exactly what those settings would pick.
- **Broad suppress widens too:** `oral` → `mouth`, so `nonsexual` now also drops *Leito Kissing* (tagged `mouth`). `holding` clusters with `carry`, so never suppress `carry` in a cuddle setting (it would drop CuddleFromBehind / StandingHolding).
- **No 2-actor platonic spooning exists:** *Ace Spooning* and *Ace LyingCuddle* are tagged `kissing`, and AnimDB has no stage tags for them, so "no kissing" removes them whole.
- **`exclude_settings` files need positive tags:** an excluded setting with no `tags` / `tags_any` is ignored (it would exclude everything); C++ logs a warning.
- **Papyrus `strict` is read with `JMap.getInt`** (JContainers stores JSON `true` as 1). `setting_has_filter` lets a start with no tags still query AnimDB when the setting has `tags_any` / `tags_prefer` / `exclude_settings`; `tags_suppress_unless_bound` alone never forces a query, so untagged LLM starts keep SexLab's own pick.
- **Kissing switch:** `Setup` forces `nonsexual_kissing` for a kissing tag except under `nonsexual_platonic`. LLM General/Cuddle actions pass `nonsexual_male_position_1` and still need the switch for the `_kissing_` speaking token.

## Final-stage narration: Bob and Bob, split orgasm DNs (2026-10-03)

**Symptom:** Nina + player Bob. `continue activity that includes Bob and Bob`; then `Nina is orgasming. again. Bob is recovering…` and `Bob is orgasming. … Nina is recovering…` as two DNs, then `Nina and Bob finish` as a third.

**Causes:**
- `Scene.Setup sender:Bob receiver:Bob`: the WebUI initiator pulldown (`Creator.ApplyWebUIState`) sets `speaker` to an actor who can already be the creator's `target`. `Setup` now falls back to `FirstOtherPosition(sender)` when `receiver == sender`.
- Gate skipped Nina (`count=1`, repeat) and Bob failed his roll. In the final stage Bob fired, and Nina (~90) stayed below `group_join` 95, so she fired alone 2.2 s later. Fix: `group_join_final` (80) for the final stage and the gate join.
- Final-stage `StageStart` sent `continue activity` 56 ms before Bob fired. Fix: no continue DN in the final stage.
- The two groups' `NarrateOrgasmStash` ran at the same time; `OrgasmMessagesToNarration` yields on JMap / native calls, so each consumed the other's slots (crossed recovering lines). Fix: `orgasm_narrating` guard → window.
- The finish came 7.8 s after the orgasm. Fix: final-stage orgasms use the window, and `OrgasmWindow_HoldForFinish` keeps it for `AnimationEnd` when the stage ends inside the cap.

## Scene endings: gate race, response hold, sticky auto play (2026-10-08)

- Snapshot `review-logs/2026-10-08_112127`. The final-stage hold waited for SkyrimNet's whole speech queue: with two scenes talking it ran 7–45 s, and its release added the held time to the stage (59 s in one scene). **Rule:** hold until the orgasm DN's own paired response ends (`NarrationTiming::ResponseDoneSince`, the speaker's `SkyrimNet_SpeechComplete`), at most 30 s, and release without adding the held time.
- Gate lead = the DN→speech median (1.6 s), but tick → `Gate_Hold` took 1.7 s, so SexLab turned the stage first. **Rule:** the gate fires `lead + 2 s` early. A hold applied as the stage turns is lost to SexLab's new stage timer: `Ending_StageStart` applies it again once per (animation, stage).
- Auto play was per scene, and the player started as Passive (nothing allowed before auto play) with the prompt saying "keep the current approach": 18 of 18 player turns chose passive. Auto play is now sticky (co-save v8) and starts on the role default.
- An aggressor's early orgasm ended gate scenes ("ending after dialogue") and then lost its hold. In gate scenes every aggressor expected to orgasm now passes the gate outright.

## PrismaUI modals: own full-screen layer, hide imperatively (2026-10-03)

- LLM player start with the WebUI closed showed only the ControlPanel, no Confirm dialogue. Logs: `YesNo_Open … overlay_was_open=false` (solo path), no JS / Papyrus errors.
- `#yesno-panel` had been made `position:fixed` + `transform` while still inside `#overlay-panels` (`position:absolute; overflow-y:auto`, otherwise empty, so 0×0). It never showed in PrismaUI. **Rule:** a modal goes in its own `inset:0` sibling under `#ui-shell` (`#yesno-overlay`, `#stop-dialog-overlay`), never as a fixed child of a scroll container.
- **Separate `PrismaUI->Invoke` calls are not applied in issue order** (async; seen across the hidden→Show switch). `YesNo_Open` sent `WebUI_HideAllPanels` (`hidePanel('yesno_panel')`, `clearYesNoSolo()`) before `showYesNoSolo()`, yet 150 ms after solo a JS probe found the solo class gone and `#main-panel-host` back. One run showed the dialogue, the next hid it (`yesno-panel=none`). **Rule:** a state change that must not interleave goes out as **one** Invoke calling a JS entry point (`openYesNoSolo(cfg)` / `openYesNoOnTop(cfg)`), never as a sequence of hide/show Invokes.
- Also: `WebUI_Visibility_Show` re-shows the ControlPanel. The solo path uses `WebUI_Visibility_Show(false)`, and `showControlPanel()` no-ops while `body.yesno-solo` is set.

## DirectNarration → speech latency (2026-10-02)

- **`SkyrimNet_SpeechStarted` is the playback signal.** SkyrimNet's `ModEventSender` sends it as its streaming text processor flips `hasStartedPlayback=true` (TTS for the first sentence starting), not when the LLM's first chunk arrives. Example: DN 06.372 → first LLM chunk 07.210 → SpeechStarted 07.494. `SkyrimNet_SpeechComplete` pairs with it. `sender` is the **speaker**, who can differ from the DN source (DN source Bob → Nina speaks).
- One DN can produce several SpeechStarted events (narrator line, then dialogue line); only the first counts as the response.
- **SpeechStarted fires per sentence, SpeechComplete once per response.** Track "speaking" as a flag, never a Started−Complete counter (a counter only climbs, flagging every sample busy).
- The player's own voiced line sends SpeechStarted with `sender=0x00000014`; it must not stop the DN timer.
- `sender` is the placed reference: `TESForm::GetName()` returns empty for it; use `As<RE::Actor>()->GetDisplayFullName()`.
- Measured 2026-10-02 (4 DNs, OpenRouter + pocket_tts): 0.74–1.20 s from our send to SpeechStarted. 15–35 ms of that is the Papyrus hop (`QueueDirectNarration` → `SkyrimNetApi.DirectNarration`); LLM first chunk → SpeechStarted is 0.1–0.5 s.
- `NarrationTiming` listens on `SKSE::GetModCallbackEventSource()`. The sink runs on SkyrimNet's sender thread, so its state is mutex-guarded and it only reads `TESForm::GetName()`.
- The start stamp is in the DLL, not Papyrus: `QueueDirectNarration` returning false (Papyrus then calls `SkyrimNetApi.DirectNarration`), or `NarrationQueue::Flush` for paused narrations.

## Final-stage orgasm narrated twice (2026-10-03)

- **Symptom:** one engine group (Bob fires, Nina joins) produced two DNs: `Bob is orgasming. … Nina is recovering from her orgasm.`, then 5 s later `Nina is orgasming. Bob is recovering from his orgasm.`
- **Tell from the log:** the first DN has no `NarrateOrgasmStash` trace. It came from `StageStart` (final stage just entered), not from the window.
- **Cause:** `Orgasm_ApplyGroup` yields in its `ForceOrgasm` loop and arms the window only after the loop. A slow `StageStart` saw `orgasm_messages_set` with the window closed, and took Bob's slot before Nina's was stashed. The window then flushed Nina alone.
- **Fix:** `orgasm_group_pending` is set over the stash loop until the window is armed or the DN is sent. `StageStart` holds the stash (`hold_stash`, read once) while it, `orgasm_window_open` or `orgasm_narrating` is set, and marks `orgasm_narrating` while it builds. See [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md).

## CommonLibSSE moved to MIT MinLL/CommonLibVR (2026-10-08)

- `SKSE_Source/lib/CommonLibSSE-NG` is now a **vendored copy** (no submodule, no `.gitmodules`) of `MinLL/CommonLibVR` v4.39.5 (`550cc4f`, MIT) plus OpenVR in `extern/openvr`; see `VENDORED.md` there. Same pin as `extern/vcpkg-ports/commonlibsse-ng-fork`. It replaces alandtse v11.0.0 (GPL-3.0, not compatible with the Skyrim EULA). SE/AE 1.7.99/1.7.104 supported. `SKSE_SUPPORT_XBYAK` is forced OFF in `SKSE_Source/CMakeLists.txt`. Plugin source needed no changes; Debug and Release build clean.
- The "submodule" bump notes below are historical. To bump, re-extract the new MinLL archive over the folder and update `VENDORED.md` and the port's `portfile.cmake` together.

## `{{sl.actors.N}}` reached SkyrimNet raw: non-pyro compiler kept `\"` literally (2026-10-08)

- **Symptom:** narration read `Bob initiates: {{sl.actors.0}} ...`; SkyrimNet.log warned `variable 'sl.actors.0' not found` (Inja only reports it; substitution is ours). `AnimDb_SubstituteActors` logged `actors_json parse failed ... json='[\"Nina\",\"Bob\"]'`, names=0.
- **Cause:** the 19:07 `Scripts/*.pex` (committed in 82bac2c) came from a different compiler (string table carries docstrings / `conditional` / `hidden`) that stores `"\""` as backslash+quote. Every Papyrus-built JSON (31 `\"` sites) broke. Not the CommonLib swap.
- **Fix:** rebuild with `compile: pyro` (`--no-incremental-build` when pex is newer than source). Check: `grep -ac '\\"' Scripts/*.pex` must be 0. `AnimDb_SubstituteActors` now warns on parse failure and on tokens left after substitution.
- **Recurred 2026-10-10** (pex in `19b3bbd` / `062b432`: AnimDb, MCM, Menu, Scene, Utilities). `compile: papyrus` (`c:/Skyrim/tools/papyrus-compiler/papyrus.exe`) and `compile: skyrim` were both `isDefault` build tasks, so Ctrl+Shift+B could pick the wrong compiler. **`compile: pyro` is now the only default build task.** `ParseActorNames` (Papyrus_AnimationDB.cpp) retries `actors_json` with `\"` unescaped and warns `pex not built with pyro`. Stage descriptions survive a bad build; other Papyrus JSON does not, so still rebuild with pyro.
- **Superseded 2026-10-16:** `compile: papyrus` (now with `Headers_Source` on the header path) was tested and works. It is the standard Papyrus task and the only default build task. The P+ bridge still builds with `compile: pyro (P+ bridge)`. After compiling, `grep -ac '\\"' Scripts/*.pex` should still be 0 for every file; if not, the escape bug is back. **Open:** the 2026-10-16 09:38 papyrus.exe build still fails this check (AnimDb 2, MCM 1, Menu 2, Scene 1, Utilities 2; e.g. Scene's `,\"_stage_started\":1}`).
- **Reverted 2026-10-17 (AnimDB empty on 0.36.0):** the papyrus.exe pex shipped in 0.36.0. Every `AnimDb_PushAnimBatch` logged `parse failed`, `EndSync rows=0`, and the walk still said "ready" (user logs on SexLab P+ 2.18.1; 1.6x is equally affected). **`compile: pyro` is the default build task again**, at `C:/Skyrim/tools/Pyro/pyro.exe`; the joelday extension (2026.x) no longer bundles pyro, and the old task path was dead. **`make check-pex`** (`python_scripts/check_pex_escapes.py`) gates `make release`. `AnimDb_PushAnimBatch` retries a failed batch once with `\"` unescaped and logs where the parse broke. Investigation: `checkpoints/pplus_animdb/checkpoint_v01.md`.

## CommonLibSSE-NG pin and Skyrim 1.7.x (2026-10-04, superseded)

- `SKSE_Source/lib/CommonLibSSE-NG` is a submodule of `https://github.com/alandtse/CommonLibSSE-NG.git` (branch `ng`; the old `alandtse/CommonLibVR` URL redirects there). It's pinned to tag **v11.0.0** (`94faaed`), which supports 1.7.99 / Address Library format 5. It was on v4.10.0+1 (`293e038`) before.
- **The plugin needs no runtime list.** `add_commonlibsse_plugin` emits `VersionIndependence::AddressLibrary` + `StructCompatibility::Independent`, so a CommonLib bump is all it takes to support a new runtime. Players still need the Address Library build for their runtime.
- **License:** CommonLib v5+ is GPL-3.0-or-later with the Skyrim Modding Exception (was MIT).
- After cloning or bumping: `git submodule update --init --recursive` (nested `extern/openvr`). Plain `git submodule update` from the superproject resets the checkout to the **recorded** pointer. To bump, `git checkout <tag>` inside the submodule, then stage the pointer.
- Before a bump, grep `SKSE_Source/src` + `include` for symbols named in upstream `BREAKING CHANGE:` commit notes (`git log --format=%B <old>..<new> | grep -A8 'BREAKING CHANGE'`). For v4.10→v11 none applied (package, HitData, BSShaderAccumulator, BSGraphics::State frame fields, MagicTarget::GetActiveEffectList, VR layouts).
- The only engine hook is `AnimSpeed.cpp` `UpdateAnimation` at vtable `0x7D` on `VTABLE_Character` / `VTABLE_PlayerCharacter`. Actor.h still has it at `07D` in v11 (AE1799 `VersionShift` touches PlayerCharacter data only). Recheck it on every bump.

## SkyrimNet beta26 rc4: PublicAPI.h needs a header the zip omits (2026-10-04)

- **Symptom:** `Config.cpp` fails with `cannot open include file 'PublicAPIDiaryQuery.h'`.
- **Cause:** beta26 rc4's `PublicAPI.h` (API v12) includes `PublicAPIDiaryQuery.h`, but `skyrimnet-beta26-rc4.zip` and `skyrimnet-devkit-beta26-rc4.zip` ship only `PublicAPI.h` and `PublicAPIMemoryQuery.h`.
- **Fix:** `SKSE_Source/include/PublicAPIDiaryQuery.h` is a minimal stand-in (`DiaryOrder`, `DiaryQuery`, `DiaryQueryToJSON`). `include/` precedes the devkit path, so it wins. Delete it once upstream ships the real header.
- **Compat:** the symbols this plugin uses (`PublicGetVersion`, `PublicFormIDToUUID`, `PublicGetActorNameByUUID`, `PublicGetPluginConfigValue`) and the Papyrus API we call are unchanged from rc7; v11/v12 only add functions. `PublicGetRecentEvents` / dialogue history JSON changed (`text` -> `data`, `speaker` is a role, `npcName` added); we don't call them.

## SexLab leaves the camera pinned after TFC off and never restores first person (2026-10-04)

- **Symptom:** after toggling SexLab's free camera off mid-scene the camera is locked behind the player; after a scene started in first person the camera stays third person.
- **Cause:** SexLab keeps the player AI-driven (`SetPlayerAIDriven`) and calls `ForceThirdPerson` at scene setup without saving the previous mode.
- **Fix:** `Hud.cpp` free-cam edge -> `Hud_OnKey("camera_lock")`; `Scene_Manager.AnimationStarting` saves the camera state and `AnimationEnd` restores it. Untested in game: whether look/orbit works while AI-driven.

## Orgasm modes and NPC strategies (2026-10-06)

- **Mode key:** `sexlab.enjoyment.mode` (select) replaces `sexlab.minigame.enabled`. The manifest select has its own default (Mini-game), so an old save with the bool off comes up in Mini-game mode; the bool (default true) is only read when the mode is unset. Read it in C++ through `SexLabNet::IsMiniGameMode()` (engine + HUD) and in Papyrus through `OrgasmEngine.IsMiniGameEnabled()` after `ReloadConfig` (MCM `ApplyPluginConfig` reloads the engine before `ApplyMiniGameActions`).
- **Eligibility without a custom decorator** (superseded 2026-10-07: strategy actions removed, see below): strategy actions used `papyrus_util HasIntValue currentActor skyrimnet_sexlab_strategy_<key>`. Saves from that time keep stale `skyrimnet_sexlab_strategy_*` StorageUtil keys on actors; nothing reads them now.
- **Papyrus identifiers:** `none` (= `None`) and `key` are rejected as variable / parameter names by the compiler.
- **Together curve:** lockstep. One linear curve for everyone (no bonus) and newcomers seeded at the scene's common level with `curveP` = scene progress: actors at the same level on the same `curveP` get the same share each tick, so they stay equal. Closing a share of the gap (not adding a fixed amount) is what makes carried-over, external and post-animation-change enjoyment still land on 100 at the end of the second-to-last stage. The final-stage finish only lifts actors held at 98, so the curve never causes a repeat orgasm.
- Untested in game: the select pulldown round-trip through `PatchConfig`.

## Strategy decisions through SkyrimNet's decision model (2026-10-07)

- **What:** the `SexLab_Strategy_*` actions are gone. `StrategyDecision.cpp` sends one `PublicSendCustomDecisionToLLM` request per NPC (template `decisions/sexlab/minigame_strategy`): every NPC when the scene is ready for NPC steps, and the speaker after each `dialogue` / `dialogue_npc` / `dialogue_background` event. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#strategy-decisions).
- **Threading rule:** SkyrimNet runs event callbacks and decision callbacks on its ThreadPool. Copy the strings and `SKSE::GetTaskInterface()->AddTask`; never touch `RE::` or the engine's game-side state there (OStimNet's callbacks do, see `guides/ostimnet-agent-calls.md` gotcha 1).
- **Stale answers:** the snapshot carries `sid` + `generation`; `BeginScene` bumps the generation when the roster changes, so a late answer for an ended scene or a reused SexLab thread id is dropped.
- **Option keys are ours:** target strategies are `<key>_p<slot>` and resolve through the snapshot's slot map, so nothing depends on the model copying names.
- **Headers/ is git-ignored:** `Headers/SkyrimNet_SexLab_Actions.psc` / `_OrgasmEngine.psc` stubs were edited by hand for the removed and changed functions (same output as `python_scripts/headers_build.py`).
- **Confirmed in game (Jev, 2026-10-07 log):** requests go out and answer in about 0.2–0.4 s. `answers.strategy.choice` and `.confidence` are present. `dialogue` events reach the speaker's request. Answers mostly confirm the current strategy (p 0.78–0.98).
- **Confidence floor:** one answer changed Mutual → Selfless at p=0.44, so changes now need `sexlab.minigame.decision_min_confidence` (0.6). A "kept" answer is never floored.
- **Second in-game run (Jev, 2026-10-07 20:46 log):** 21 requests, 21 answers in 0.2–0.42 s; 15 kept, 1 changed (p=0.86), 5 floored (p 0.46–0.51). After a player Force, once the fear window ends the request offers only AcceptForce / Selfish / Reject and Jev keeps AcceptForce (p=1.00). The floor also held back the model's reaction to narration: after "Nina is overwhelmed and can only seek their own pleasure." (deny orgasm), three answers leaned Selfish at about 0.5. If that should go through, lower `decision_min_confidence`.
- **Not every strategy change is the model:** stage/scene setting changes call `ApplyStrategy` directly (e.g. to `nonsexual` and back). Only changes next to a `StrategyDecision: … (changed)` line came from the model.
- Still untested in game: `BGSRelationship::GetRelationship` for leveled actors (template-base fallback).

## Reading Shift in SKSE: device state, not GetAsyncKeyState (2026-10-07)

- **Why:** with NumLock on, Windows injects a fake Shift-up before a Shift+numpad key, so `GetAsyncKeyState(VK_SHIFT)` reads released during Shift+Num 8 / Num 9.
- **Use:** `BSInputDeviceManager::GetKeyboard()->GetRuntimeData().curState[dik] & 0x80` (DirectInput state; `RUNTIME_DATA_ACCESSOR` covers the SE/VR offset). `Hud::ShiftHeld` reads LShift 0x2A / RShift 0x36.
- **Link trap:** calling `BSWin32KeyboardDevice::IsPressed` pulls `BSWin32KeyboardDevice.obj` / `BSKeyboardDevice.obj` from CommonLibSSE.lib, whose device virtuals and destructors are unresolved (LNK2001 / LNK1120). Read `curState` inline instead.

## Scene Creator nearby add stuck pending (2026-10-07)

- **Symptom:** in a 2-actor Scene Creator, clicking a third nearby actor (Nina) did nothing. After removing position 2 the click logged nothing at all. Log: `WebUI_OnResolveActorMeta` with no `HandleResolveDeviousTags`, then `HandleAnimDbQuery actor_count=2` about 190 ms later. The reply landed on `actorAnimMetaResult`'s generic branch, not the `'n'` branch that pushed the pending entry.
- **Cause:** the add waited in `SC.pendingNearby` for a reply carrying its exact `'n<k>'` id. The id round-trips through a Papyrus `String` / BSFixedString, which is case-insensitive and pooled, so an exact echo is not guaranteed. The stale entry also failed the duplicate check (`pendingAdds.some(...)`), blocking that actor for the session. No Papyrus error is logged.
- **Fix / rule:** push the position at once and enrich afterwards (`'m<k>'`), matching reply rows by form id, as `scEnsurePositionSeed` does. Do not make JS state depend on Papyrus echoing a string id verbatim. Untested in game: the exact form the id came back in.

## JsonLowerCaseKeys cannot change case (2026-10-24)

- **Symptom:** DOM's `actor_profile` payload reached JS with `Name`, `Label`, `Text`, `Lo`, `Hi` keys, while other keys (`panel`, `title`, `value`) were lowercase. Every lookup on the capitalized keys read `undefined`, so that text drew blank. No error is logged.
- **Cause:** `ObjectToLowerCaseKeyJson` passes the raw JSON (a live Papyrus String) to `JsonLowerCaseKeys`, which returns `RE::BSFixedString(lowered)`. The string pool is case-insensitive, and the lowered text differs from the raw only by case, so the pool returns the raw entry with its original casing. JMap keys keep whatever casing the pool first saw (`Name` from some other script).
- **Rule:** until the native returns a string that is not a case-only variant of its input (e.g. a trailing `\n`), consumers must not trust key casing. `renderActorProfile` runs `apLowerKeys`. The "stable casing" claim in `docs/reference/json-keys.md` holds only for keys whose pooled spelling is already lowercase. Untested: whether Inja (`RenderSlPrompt`) and `objectFromPrototype` consumers are affected the same way.
- **Also hit AnimDB filters (2026-11-08):** a human 4-actor scene's last-stage switch picked `FalmerGangbang4P`. Papyrus sent `_creature: "exclude"`, but `AnimDb_QueryTopNAnims` logged `creature=-` and returned creature rows, while the WebUI panel (JS-built JSON) filtered correctly. SexLab's `sslConfigMenu.pex` holds the literal `_Creature`, so the key's casing depends on which script reaches the pool first. The raw filter JSON was not logged; the casing was established by elimination.
- **Rule for C++:** a native that parses Papyrus-built JSON must not use case-sensitive key lookups on the raw parse. Normalize first with `LowerCaseKeys` (`JsonUtil.h`), as `ParseFilter` in `Papyrus_AnimationDB.cpp` does.

## DN bursts: one spoken reply; NPC-only orgasm DNs became events (2026-10-08)

- **Symptom:** NPC-only scene (Nina victim + Nia The Nerd initiator, `no_orgasm`, 5 stages) had no orgasm or finish reaction. Nina orgasmed at stage 4/5; the orgasm, stage 4 change, arouse, stage 5 change, strategy line and finish all went out within ~16 s, all as events.
- **Cause 1:** `DirectNarration_Optional` needs ≥ `sexlab.narration.cooldown` (20 s) since the last audio ended. Ongoing dialogue keeps that near 0 (87 ms at the orgasm, 7.8 s at the finish), so in NPC-only scenes the orgasm and finish were `RegisterEvent` (`Orgasm`, `End`) and 0550 never gated.
- **Cause 2:** the ending lead was the initiator, who was not expected to orgasm, so the second-to-last-stage jump never fired and the stage-4 orgasm and stage-5 change were separate narrations.
- **Rule:** SkyrimNet speaks one reply per burst of DirectNarrations; later DNs cancel or downgrade earlier ones. Merge related narrations into one DN and send the rest as events. Do not send optional DNs right after an orgasm DN (`Scene.OrgasmDNRecent`).
- **Fix:** orgasm and orgasm/afterglow finish DNs in NPC-only scenes use `DirectNarration_Nearby` (distance only). The finish is always at least `RegisterEventForce("end")`. The lead must be expected to orgasm (`Ending_PickLead`). The jump's final `StageStart` sends the change and the orgasm as one DN (`stage_fold_pending`). Contract: [docs/reference/orgasm-narration.md](docs/reference/orgasm-narration.md).
- **Follow-up run (09:09):** Nia orgasmed 2 s before stage 4/5 ended: orgasm DN at 23.28, then stage 5's change as an event at 25.28. In the 08:04 run the orgasm landed during StageStart's yields and beat its change. Now both fold into the next StageStart's DN (`stage_fold_pending`), and the change keeps budget priority over the recovering / not-orgasming parts.
- **Open:** the finish had no afterglow (no `afterglow` render). `AnimationEnd` now traces `afterglow positions:… engine_managed:…` to name the missing input. Untested in game.

## Take-control key: auto play and driving an NPC (2026-10-08)

- **What:** `sexlab.hud.key_auto_play` (Num 0 since 2026-11-27; Num = 2026-11-26, Num / 2026-11-25; was `sexlab.hud.key_take_control`, Num \*, until 2026-11-25). In the player's scene it toggles auto play (`ActorState::autoPlay`); outside one it takes or releases control of the crosshair NPC (`playerDriven`, Hud `g_anchor`). `AiDriven(st)` replaced the engine's player checks. See [docs/developers/orgasm-engine.md](docs/developers/orgasm-engine.md#take-control-and-auto-play).
- **Two bindings for one key:** HUD keys only fire while the HUD is up, and a crosshair NPC scene has no HUD until control is taken. The key is also a global `KeyHandler::Register` callback. `KeyHandler::ProcessEvent` skips `_callbacks` for a key the HUD consumed, so it never fires twice.
- **Papyrus dispatch arity:** C++ always passes all three `Hud_OnKey(control, focus, anchor)` arguments (`None` actors when unused) rather than relying on Papyrus default parameters through `DispatchMethodCall`.
- **No TransformNarration in SkyrimNet:** the player's auto-play "speak" HUD key used `SkyrimNetApi.TransformDialogue("<player> replies")`; that call was removed, so the key is now a no-op in Papyrus (`Hud_OnKey`). `TriggerPlayerDialogue()` is the alternative if a spoken line is wanted again.
- **Decision keys must be safe ids:** spell names have spaces, so Force methods go out as `spell_<n>` and map back to the name. Aid / Force / deny options are `aid_<n>`, `force_<n>`, `deny_p<slot>`.
- **Player is the doer while joined (2026-11-27: players call it join; HUD "with *npc*" / *leave*):** HUD arouse / calm / deny / ask / order / punish / aid act as the player and charge the player (stamina / magicka), never the driven NPC; the NPC is only the scene context.
- **Join narration gaps fixed (2026-11-27, untested in game):** the player's presses never reached the silence-nudge summary (`NotePlay` returned for the untracked player); now they go on the `playerDriven` scene (`SceneState::playerArouseAt` / `playerCalmAt`) and `GetMiniGameSummary` names the player. Speed named the NPC (`Hud.cpp` Tick `NameOf(acting)`), now "<player> has <npc> pick up the pace". End named the NPC (`Menu.psc` `SceneStop_Target(anchor, anchor)`), now `SceneStop_Target(player, anchor)`. AnimEngine deny passed the NPC as `by`, now the player.
- **HUD showed Num 5 for auto (2026-11-27):** the dashboard saved `key_auto_play: 12` (`VK_CLEAR`, Num 5's code with NumLock off). `HotkeyVkToDx(12)` = 0x4C, so the label was right. Rebind with NumLock on (96). The untracked player reaches that scene through `PunisherScene`'s `playerDriven` fallback, and gets skill 0 / base cost in `ArouseLocked` / `CalmLocked`.
- **Sticky auto play:** `g_autoPlaySticky` (co-save v8) re-enables the player's `autoPlay` in later scenes until Num / turns it off. Per-scene `autoPlay` / `playerDriven` are not saved; `playerDriven` ends with the scene. `Hud::Reset` clears the anchor.
- Untested in game: the whole feature, `GetKeyNameTextA` giving "Num *" for DX 0x37 (now the options key), whether conditional `[ question ]` blocks (`{% if %}`) render in the decision template, and how often Jev answers `speak` yes or presses a key.

## Options key: the choice list mid-scene (2026-11-25, untested in game)

- **What:** Num \* (`sexlab.hud.key_options`) asks the scene's NPC for a line of the last-stage list while the animation keeps playing (`Scene.Options_Request`). The list comes up on the pick, and Num \* (cell *next*) starts it. Auto play / take control moved to Num / under a **new** config path (`key_auto_play`), not a `legacyPath`: carrying a saved 106 forward would put both keys on Num \*.
- **No hold, no deadline:** `list_mid` skips `LastStage_Hold`, and `LastStage_SwitchFailed` doesn't re-hold it. `LastStage_Consider` must exempt it before its "not final → close" branch, or the next StageStart closes the list. On the final stage it becomes the last-stage list (`LastStage_MidToLast`). `LastStage_Begin` checks `list_options` first, because `Ending_EndState` calls Begin directly and would otherwise rebuild the list and ask again.
- **Fallback is -1, not 0:** `RequestLastStage` returns -1 on failure so the options list can highlight its first non-stop line. `LastStage_OnDecision` maps -1 to 0 for the normal list.
- **mid_scene is a number:** JContainers has no bool, so Papyrus sends `"mid_scene": 1`. `nlohmann::json::value<bool>` throws on a number, which would drop the whole options JSON, so C++ accepts bool / number / "true".
- **Remap (2026-11-26):** auto play → Num = (VK 146 / DX 0x8D, `key_auto_play`), options → Num / as a show / hide toggle (`Hud::OnOptions` → `Options_Request` or `Options_Close`), and a new **start** key Num \* (`sexlab.hud.key_start`) that is only a list key: `RebindKeys` skips it, so with no list it does nothing. The options key is no longer a list key, so while a list is up it still reaches `OnOptions`. Hiding during the ask clears `g_optionsPending` at once and `Options_Close` calls `LastStage_Close` (phase 1 → 0, late answer ignored). The paths stayed: the 2026-11-25 defaults were never released.
- **Windows numpad default (2026-11-27):** auto play moved to Num 0 (VK 96 / DX 0x52) and the HUD grid follows a Windows numpad (/ * - on top, + beside 9, Enter beside 3, wide Num 0 under 1-2). The path stays `key_auto_play`: it is unreleased since 0.37.6, so only dev saves hold 146, and those must be reset in the dashboard. Num = had no key on most Windows keyboards (R3/R8).
- **Keypad = is 0x59, not 0x8D (2026-11-27):** the dashboard's Num = (VK 146 `VK_OEM_NEC_EQUAL`) maps to `DIK_NUMPADEQUALS` 0x8D, the NEC PC-98 code. A real keypad `=` (USB HID 0x67, Mac and external keypads) reaches Skyrim as scancode 0x59, so the press matched nothing. The log had no `take control` line at all, not even `ignored`. `KeyHandler` `KeyCode` reads 0x59 as 0x8D in `HudCode` and in the global `_callbacks` path. The main-row `=` (0x0D) is a separate key and is not aliased. `KeyHandler: key dx=… has no binding` (once per code, WebUI closed) names the code of any other key that does nothing. Untested in game.
- **Only the start key selects mid-scene:** `BindListKeys` leaves Enter, `next` (Num 6) and Advance out while `g_listMid`, so the stage keys still work. The slower / faster keys still move the list, so speed is locked while it's up.

## Scene Creator listed actors already in a scene (2026-10-08)

**Symptom:** Bob and Nia started a scene from Scene Creator; reopening Scene Creator listed both in the Actor table.
**Cause:** the nearby scan marked SexLab-animating actors `status:"sexlab", selectable:true` (for the Control Panel pulldown) and `scActorSexLabEligible` accepted `ok || sexlab`. The creator lock was a StorageUtil key that C++ could not read, and the Papyrus filter `Menu.WebUI_PushAvailableNearby` is never called.
**Fix:** lock moved to C++ `ActorLocker` (co-save `ALCK`, Papyrus surface `SkyrimNet_SexLab_Locker`). `ClassifyNearbyActor` reports `locked`; Scene Creator takes `status:"ok"` only; the pulldown keeps `sexlab` / `locked` selectable, labelled `(SexLab)` / `(locked)`.
**Follow-up:** the player still appeared as a selected Position: `scNearbyPool()` (seed for `scEnsurePositionSeed`) added `playerActor` / `targetActor` unconditionally, and draft positions were never re-checked. Now the pool takes `status:"ok"` only (`scFormIdEligible`), and `scPruneIneligiblePositions()` drops ineligible creator positions on every seed pass (skipped until the first nearby scan).

## Derived `sexual` tag (2026-10-08)

- AnimDB adds `sexual` from `sex_tags.json` in `LoadSynonyms()`, which runs after `LoadAllRowsLocked` at open and after EndSync. That pass upserts the changed rows, so the DB stores the tag. The sync path applies it **before** the unchanged-row compare; otherwise every row would look changed.
- The tag is only added. Removing a tag from `sex_tags.json` needs a forced AnimDB rebuild to drop `sexual`.
- TargetMenu options with `creatorTags` / `creatorSuppress` only replace SC tags / suppress while Scene Creator is open. Options without those fields still re-seed the whole creator (`ssApplySceneStartDefaultsToCreator`).

## The vaginal word follows its own count (2026-11-11, not tested in game)

The vaginal tag word starts white, but only while it matches at least one animation. `scCheckVaginalCount` runs on the latest tag query result (`animDbQueryResult`, request id = `SC.tagQueryId`). With an auto word (`vaginalAuto`, not touched), a count of 0 moves it to grey, and a count above 0 moves it back to white. Then it queries again. It cannot flip back and forth: the tag query counts how many matching rows carry `vaginal`, and adding `vaginal` to the must tags keeps exactly those rows, so the count is the same under white and grey. A click on the word (`vaginalTouched`) or a red word stops the auto rule, as does a live scene (`SC.mode === 'active'`) or a last-stage list preset.

## The Description Editor can't empty the chain (2026-11-11, not tested in game)

In the Description Editor, a click on the current animation removes it from the chain, except when it is the only chained animation (`deClickAnimRow`). The scene script would ignore an empty list: `WebUI_ApplyChain` (Scene.psc) only calls `SetChain` when `_chain_registries` is non-empty, so an empty commit keeps the old chain. The page would also put the playing animation back, because `deChainFor` seeds an empty chain with `activeRegistry`. A current animation that has left the chain stays current (it is still playing, or still the pending pick), and `LastStage_ChainNext` returns "" for it. A second click puts it back in the chain.

## Why the bound word is not the `bound` tag (2026-11-02)

The animation row's **bound** word covers yoke, armbinder, cuffs, rope, chains and hogtied through a derived tag, `restrained`. The page shows that tag as `bound`, so a literal `bound` chip (worn DD, or picked from the available list) looks the same as the word's chip but matches only the literal tag and does not light the word. The other routes break something:
- Clustering them in `synonyms-*.json`, or deriving `bound` from them: worn-device tags must match literally, and `BondageCatalog::WornAnimationTags` emits `bound` for other heavy bondage, so that cast would get yoke animations.
- `_any_tags` from the page: `any_tags` is one flat group shared with a scene setting's `tags_any`, so `consensual` plus the word would match any oral animation, and a Scene Creator start with nothing selected would ignore it.

## Scene start narrated twice (2026-10-16)

**Symptom:** at scene start a `sexlab update` event ("Angi Start.<desc>") came right before the start DN / event ("Angi initiates: <desc>").
**Cause:** `Scene.AnimationStart` sent its own `RegisterEvent("sexlab update", GetIntentMessage(INTENT_STAGE_START) + GetDescription())`, and the StageStart that always follows narrates the start (first start) or the change (`pending_animation_change`). `CheckDuplicate` only blanks identical text, so it did not catch it.
**Fix:** `AnimationStart` sends nothing. StageStart owns start / change narration.

## TargetMenu OStim row (2026-10-17)

- `0120_ostim.json` is gated only by `requiresPlugin: TT_OStimNet.esp`. Unlike the SexLab scene-start rows, it has **no** `get_global_value skyrimnet_sexlab_ostim_player == 0` rule: it is listed whatever the framework toggle says. That is on purpose, so do not add the rule.
- Actors reach `TM_StartScene_OStim` as **strings** (`cast` CSV and `victim_fid`). `ExecutePapyrusOption` resolves an absent Actor arg to player (or target for `victim`), so an optional Actor param in `parameterMapping` would silently add the player or the target to the cast. JS sends signed int32 FormIDs (`| 0`) so that Papyrus `as int` parses FE/FF ids.
- OStimNet does its own scene search by **its** intents (platonic, romantic, lustful, transactional, dom, aggressive) and OStim action types. `Actions.OStim_Intent` maps the SexLab intents. Method `sexual` and affection leaves on 3 or more actors go through as "any action".
- The compile-time stub is `Headers_Source/OstimNet/TTON_OStimIntegration.psc`. If OStimNet changes `StartOstimSex` / `StartOStimCaring`, update the stub (installed copy: `C:\Skyrim\dev\mods\OStimNet`).

## Bondage device ids named the override patch (2026-10-17)

**Symptom:** picking a DD/UD device did nothing. Log: `ChangeDevice --- cannot resolve wanted device Synthesis - Unforgiving Devices.esp:0x13354`.
**Cause:** CommonLib `TESForm::GetFile()` defaults to index -1, the **last** override file, not the plugin that defines the form. The `plugin:0xhex` id paired the patch name with the original local id, so `Game.GetFormFromFile` returned None.
**Rule:** use `GetFile(0)` when building a `plugin:id` reference (`BondageCatalog.cpp` `OriginFile`, `JsonStore.cpp` `MakeFormRef`).

## Username privacy (standing rule)

Never commit the Windows username. Use `%USERPROFILE%` in paths. See AGENTS.md Standing rules.

## NPCs walking out of scenes: SkyrimNet package hold (2026-10-20)

**Symptom:** an NPC with a sandbox package walks away mid-scene.
**Cause:** SexLab `sslActorAlias.LockActor` adds the `DoNothing` ActorUtil override at priority **100**, plus `SetRestrained` / `SetDontMove`. A SkyrimNet-registered package at the same priority (SeverActions `CampSandbox` is registered at 100) or one re-applied by `ReinforcePackages` can still win.
**Rule:** `Scene_Manager.HoldScenePackages` calls `SkyrimNetApi.HoldPackages(actor, "SkyrimNet_SexLab")` at scene start. `ReleaseIdlePackageHolds` gives the packages back once the actor is no longer animating (scene end and `Setup` on load; holds survive saves). Do not unregister and re-register packages ourselves. A hold does **not** cover another mod's PapyrusUtil ActorUtil overrides; a `held:0` trace means the package was not a SkyrimNet one.

## Punish panel → SkyrimNet_DOM reason (2026-10-23)

The Punish panel lands Injury Engine hits through `External_TortureText`, which takes no cause, so Injury Engine's `Injury_Engine_Torture` event can't carry the reason. `OrgasmEngine::PunishNarrated` therefore dispatches `SkyrimNet_DOM_API.PanelPunished(by, target, reason, isStrategy)` in the game-thread task before `PunishText`, and only when `SkyrimNet_DOM.esp` is loaded and `SkyrimNet_DOM_API` exposes `PanelPunished` (`DomPanelPunishedAvailable`, cached; see the 2026-10-25 crash below). `isStrategy` is true for a held `PunishRecord` whose type is not `external`, or for the AI actor's observed strategy line. DOM-seeded reasons are `external` (`AddPunishReason`).

## Punished decision line ≠ punishment narration (2026-10-24)

The punished actor's strategy decision gets `PunishDecisionLine` (`"<act>. <feeling>, because <reason>."`, painful part first, reason last), not the narrated `plan.line` (`"<act>, because <reason>. <feeling>"`). `ContinuePunish` then calls `InjuryEngine::PartPoints`: above 80% of the target's total torture points it sends no decision: `Submit` narrates `"<target> can't take it any more and submits!"` and sets the punished request's strategy, else the newest refused order (then request) in `reasons`, else selfless (2+ actors) / selfish (solo), and clears that request's reasons. A punished / ordered decision already in flight can still land after it (`generation` changes only with the roster). On the older Injury Engine path (no `External_TortureText`, hit through `External_Damage`) the points may lag one hit behind. Without `External_PartPoints` there is no cue and the decision goes out right away.

## Crash: optional-mod Papyrus dispatch to a missing function (2026-10-25)

**Symptom:** `EXCEPTION_ACCESS_VIOLATION` (`mov rax,[rcx]`, rcx=0) on the game thread right after a Punish panel commit, with SkyrimNet_DOM not installed. The crash log's `RBX` was `FunctionArguments<void,Actor*,Actor*,BSFixedString,bool>`, which identifies the call: `OrgasmEngine::NotifyDomPunishReason` → `SkyrimNet_DOM_API.PanelPunished`.

**Cause (not proven):** a player's report (DOM not loaded per their log). Disassembly puts the fault inside the VM's `DispatchStaticCall` (`SkyrimSE.exe+1447D3E`), called from `NotifyDomPunishReason` after the old guard `GetScriptObjectType("SkyrimNet_DOM_API")` passed, which does not prove DOM or the function is present. Why the VM hits a null is unknown; the same empty-callback dispatch works for scripts that exist (`InjuryEngine`, `NarrationQueue`). Mitigation: the esp + function gate below. On this machine, with DOM installed, the Punish panel path did not crash; the crashes seen there were the Debug DLL (see "Debug SKSE DLL").

**Rule:** gate every call into an optional mod on (1) `TESDataHandler::LookupModByName("<plugin>.esp")` and (2) the function listed in `type->GetGlobalFuncIter()` / `GetNumGlobalFuncs()`, cached once per session (pattern: `InjuryEngine::Installed` / `HasGlobal`, and `OrgasmEngine` `DomPanelPunishedAvailable`). Build `MakeFunctionArguments` only after the check so a skipped call leaks nothing. A crash log's `RBX`/`RCX` `FunctionArguments<...>` type names the dispatch by its argument signature.

**Agent workflow:** the agent builds and verifies the SKSE plugin as **Release** (`cmake --build --preset build-release` from `SKSE_Source`, then copy `SKSE_Source/build/release/Release/SkyrimNet_SexLab.dll` to `SKSE/Plugins/`, the same as the `CMake: Build SKSE (Release)` task); the user tests in game. A Debug DLL crashes in game (heap corruption, see "Debug SKSE DLL").

## Creature genders and race keys in AnimDB filters (2026-11-07)

**Symptom:** a wolf in the Scene Creator showed as `M`/`F` and gender-mode filtering listed horse / troll animations; scenes started from Papyrus never used creature animations from AnimDB.
**Cause:** C++ seeded genders from `TESNPC::GetSex()` only (creatures read as humans until the Papyrus meta reply); gender mode sent only mc / fc counts, no species; `Scene_Creator` / `Scene.LastStage_PickRegistry` hard-coded `_creature: exclude`.
**Rules:**
- Creature = no `ActorTypeNPC` keyword (`PapyrusBindings_WebUI::ActorSexLabGender`, same test as AnimEngine). Papyrus `SexLabGender` stays authoritative: with SexLab's creature-gender option off, every creature is 2 (mc), so a female creature only matches mc slots.
- SexLab files one race under several race keys (a wolf: `Wolves` and `Canines`); animations name one of them per position. Match against the full set (`GetAllRaceKeys`), never one `GetRaceKey` value. AnimDB `_creatures` carries the set.
- SexLab 1.6x `GetGender` inside a running thread reported the werewolf player as human (0) while it said creature before the scene (2026-11-07: last stage picked `B_B_CGAnal`, the DE listed human rows). AnimDB-facing casts use `Utilities.CastGender` (no `ActorTypeNPC` + a SexLab race key on `Actor.GetRace()` = creature), not `SexLabGender`. Read race keys from `Actor.GetRace()` first: a transformed player's race lives on the actor.

## SexLab P+ position sexes are masks (2026-11-28, built, untested in game)

**Symptom (player report, P+ 2.17.1):** after a full AnimDB rebuild (1578 rows, nothing skipped) the Scene panel listed 0–2 solo animations and 26 for a female creature against 125 for a male one. A scene started some other way showed in the list only while it played.
**Cause:** `GetPositionSexA` returns the sexes a position allows. `PPlus.PositionGenders` folded the mask into one 1.6x gender: Male|Female and Female|Futa became male (0), CrtMale|CrtFemale became male creature (2). The exact gender filters then rejected female casts. The playing scene still showed because `HandleAnimDbQuery` adds `_also_registries` without filtering.
**Rule:** never fold a P+ position mask into a single gender for matching. Keep `_pos_any_sex` beside `_pos_genders`; either-sex positions match on human vs creature only. Rows built before the fix need one **Rebuild AnimDB**. See [sexlab-pplus.md](docs/developers/sexlab-pplus.md) "Position sexes".

## SkyrimNet speech events: one SpeechStarted per sentence, one SpeechComplete per response (2026-11-07)

**Symptom:** after an NPC orgasm, arouse was refused "(afterglow)" for 60 s; `orgasm hold ended after 60.1s`.
**Cause:** the log showed `started seq=41`, `started seq=42`, `complete`. `NarrationTiming` stored the completed response's first sentence (41) and compared it with the latest sentence (42), so "done" never passed and every hold ran to `hold_max`.
**Rule:** "response done" compares against the last sentence started before its `SpeechComplete` (`Speaker::lastDoneEnd`), never the first.

## AnimDB walk and saves (2026-11-08, built, untested in game)

**Symptom (player report, 0.37.1, P+ 2.19):** CTD loading a save made during the walk. RBX held 10,259, the exact length of a half-built batch JSON string stored in the save; RAX held text from offset 333 of that string. A later save in the same session still held the string after the walk had finished.
**Not proven:** why the engine crashes, the safe string length (the `SkyrimSE.exe` code is encrypted on disk), or that this string is the only trigger.
**Rule:** do not grow long strings in Papyrus locals across a walk or other long job; a save can capture them. The walks send fields through `AnimDb_PushRow`. Saves that already hold the string are not repaired.
**Resuming:** C++ sync state is per process (`g_sync_gen` starts at 0) but Papyrus walk state is in the save. A walk resumed without `BeginSync` makes `EndSync` delete every earlier row, so `CheckAlignmentOnLoad` restarts it, and `walk_epoch` stops any restored stack.
**New games:** `last_registry_owner` is per save but AnimDB is global, so `-1` alone must not force a rebuild of a filled DB. `last_sync_*` are per save too, so a new game can show the count prompt for a gap that an older save had already explained.

## Prompt object literals are JSON only (2026-11-09)

**Symptom:** every `minigame_strategy` decision failed: `Failed to parse template ... [json.exception.parse_error.101] ... last read: '"UUID": fo'`, then `rendered empty` and `template_failed`.
**Cause:** `{% set x = {"UUID": focus_uuid} %}`. A `{...}` expression in a template is parsed as literal JSON, so a bare variable inside it is a syntax error. SkyrimNet's own uses hold constants only (`{"stable_split": true}`).
**Rules:**
- A parse error fails the whole template for every actor, so an `{% if %}` guard around the bad line does not contain it. Missing variables and functions only warn at render time.
- Build objects with dotted `set` on a new name: `{% set a.b = value %}`.
- `render_template(name, object)` and `render_subcomponent(name, mode, object)` exist. Passing a variable as `render_template`'s object works: 12 of 13 decisions in the 2026-11-09 14:35 session rendered 0551 with it (see `checkpoints/2026-08-dom-enjoyment/checkpoint-07.md`).

## WebUI flex lists squeezed to one row in VR (2026-11-09, built, untested in game)

**Symptom:** an external VR user saw the Description Editor's animation filter list shrink until one row showed, with no way to resize it.
**Cause:** `#de-anims-list` was `flex:1 1 auto; min-height:0` inside a panel with `overflow:hidden`. In a short view (Magelight VR, or a high `ui_scale`) the tag chips, filter block and loaded list take the height first, so the list could shrink to zero. `resolutionBaseline()` never goes below 1, so a small viewport is not scaled down.
**Rule:** a list the user must scroll needs a real `min-height`, and its panel should scroll (`overflow-y:auto`, parents `flex-shrink:0`) rather than clip. Ask VR reporters to turn on Verbose logging: the `[UI layout]` lines give the viewport, zoom and every panel rect.

## MainPanels can be gated by eligibilityRules (2026-11-13, built, untested in game)

Before this, MainPanels only honoured `requiresPlugin` / `requiresDll` / `requiresFile`; `eligibilityRules` were TargetMenu-only, so a view could not follow a setting. `ActionCatalog::PassesMainPanelGate` now runs the rules in `BuildMainPanelsCatalog` and `FindMainPanelByKey`. They run at catalog build (every overlay open), not on a target change, so actor decorators (`currentActor`) are wrong there: use `plugin_config_bool` / `get_global_value`, and let the panel's `openFunction` push `empty` for an unsuitable target. `plugin_config_bool` reads another plugin's setting by its config folder name (`SkyrimNet_DOM`), not the Papyrus `Plugin_<name>` form.

**Gated-off while open (2026-11-13, fixed):** `FindMainPanelByKey` applies the gate, so once DOM Debug mode went off the selected key no longer resolved: `ClearMainPanelSelection` cleared it without `CloseMainPanelEntry`, `selected` still carried it, and `#actor-form-panel` stayed up. Close paths now look up ungated (`FindMainPanelByKey(key, false)`), `BuildMainPanelsCatalog` drops a gated-out selection, and `configureControlPanel` hides foreign hosts with no valid selection. **Rule:** a gate must never hide an entry from the code that closes it.

## Ultralight pulldowns: no scrollbar on a capped menu (2026-11-13)

`.pulldown-menu` is capped at 50vh with `overflow-y:auto`, but Ultralight draws no scrollbar, so a long list looks like it ends at the cap (DOM's 21 moods "stopped at loyal"). `actor_form` selects with more than 10 options open as a 3-column grid (`af-pulldown-wide`) and `positionOpenPulldownMenu` slides the menu up to fit. Inside a main panel, `position:fixed` is offset by the panel (≈90 px in headless Edge), so the code corrects by the measured `getBoundingClientRect().top - style.top`. **Rule:** no list the user must reach may depend on a hidden scroll.

## Victim scene with the ending off never reached the last stage (2026-11-14)

In a victim scene that stages by enjoyment, the primary's orgasm does not finish the scene (`NotePrimaryFinished` / `Stage_PrimaryFinished` skip victim scenes); only the ending lead's target does (`NoteEndReached` / `Ending_EndReached`). With `sexlab.ending.enabled: false` both were off, so the orgasm hold ran out and the stage fell 3 → 1, again and again. `Ending_Forced()` (stage by enjoyment + victim) now makes `Ending_Enabled()` true and `Ending_Target()` 1, so the lead's first orgasm goes to the last stage and the end list comes up. The mid path (lead below a target > 1) also shows the list now, with a "Next: …" line (`LINE_NEXT`) preselected, before it switches animation. **Rule:** a gate that turns off a scene's only way to finish has to be forced on for that scene type.

## Solo forced scene had no stop path (2026-11-14, verified in game)

**Symptom:** a DOM slave told "masturbate" got SkyrimNet_SexLab's `SexLab_Masturbation_Forced`; "you may stop" never stopped it (SkyrimNet.log: only 10 eligible actions, no Stop, "No ACTION: line found"). See SkyrimNet_DOM `checkpoints/2026-11-14-masturbation-stop-bug/`.
**Cause:** `StartScene_Nonconsensual_One` passes `victim=speaker`. `SEXLAB_STOP` required `SkyrimNet_SexLab_Faction_Victim < 0`, which assumes an aggressor NPC who can stop instead; a solo scene has none. DOM's own stop actions need `DOMActionMasturbating`, which only DOM's masturbate sets.
**Fix (2026-11-15, did not work):** `SEXLAB_STOP` rule 2 was `victim < 0 OR sexlab_scene_actor_count == 1`. The "verified in game" above was wrong: Stop was never eligible in any archived log (see "PublicAPI decorators in action eligibility", 2026-12-07); the DOM case was ended by DOM's own stop.
**Fix (2026-12-07, built, untested):** native conditions only. `ReconcileVictimFactions` sets the victim faction rank to 1 when the victim is alone in the scene, else 0; rule 2 is `get_faction_rank SkyrimNet_SexLab_Faction_Victim != 0` (not a victim, or alone). **Rule:** every scene an action can start needs some actor who is eligible to stop it.

## PublicAPI decorators in action eligibility (2026-12-07)

**Symptom:** `SEXLAB_STOP` was in 0 of 617 `ActionSurface ... eligible actions` lines across every archived log (2026-12-07 session: 0 of 95; Nia, a victim alone in a forced solo scene, told "good now stop", answered "I stop", and the user had to stop the scene by hand). Canary: `outfit_undress` (`sexlab_has_stripped_items == 0`) and `outfit_dress` (`== 1`) are also 0/617, while `sexlab_clean_cum` (`sexlab_cum_count != 0`) is 617/617, even before any scene.
**Cause (inferred):** in SkyrimNet's action eligibility, a decorator registered with `PublicRegisterDecorator` reads as empty (actions load at 08:36:50, the decorators register at 08:36:54; no eligibility error is logged). Empty is neither 0 nor 1, so `==` always fails and `!=` always passes. Same shape as "Action eligibility cannot use Papyrus decorators".
**Fix:** `SEXLAB_STOP` uses native `get_faction_rank` only; "Allow NPCs to stop a scene" off unregisters it (`MCM.ApplyStopAction`, like the rape actions; re-enable needs save + reload). **Open:** `outfit_dress` / `outfit_undress` (never offered) and `sexlab_clean_cum` (always offered) still use PublicAPI decorators. **Rule:** eligibility rules use native decorators (`get_faction_rank`, `is_in_faction`, `get_global_value`, …); keep `sexlab_*` decorators for prompts. Our own `ActionCatalog` evaluator (WebUI) computes them correctly, so the WebUI is no evidence that SkyrimNet sees the same.

## Papyrus turns the string "none" into "None" (2026-11-15, built, untested in game)

**Symptom:** the cuddle list line's Description Editor filter stayed on gender; the log showed `"filter":"orgasm_None"`.
**Cause:** Papyrus keeps one case-insensitive string table, and the keyword `None` wins, so `"orgasm_" + "none"` comes out as `orgasm_None`. JS lookups are case-sensitive.
**Fix:** JS lower-cases Papyrus-sent mode strings before a lookup (`deApplyListPreset`). Watch any Papyrus string that could equal a keyword (`none`, `true`, `false`).

## Intent belongs to each animation in the selected list (2026-11-15, built, untested in game)

**Symptom:** after a clean switched to another animation (list line, editor, chain), the end narration still said "finish cleaning Pussy"; a second "clean her pussy" during the clean re-queried and switched to a dildo animation.
**Cause:** `intent` was one scene-wide string, and the clean was tied to one registry, so nothing remembered what each animation was for.
**Fix:** `Scene.AnimIntent_*` stores the intent and clean per registry when it joins the list, restores them whenever that animation plays again, and drops them when it leaves the chain (`SetChain`). `Clean_FromAction` returns when the same clean already plays. See `docs/developers/webui.md` (Description Editor animation switch).

## Touched grey bound blocked red rape; intent picks left old words (2026-11-17, built, untested in game)

**Symptom:** after the player clicked bound and left it grey, the rape word cycled only white ↔ grey. Picking `vaginal` after `oral to X` left oral white.
**Cause:** the rape skip-red rule used `scBoundEnabled`, which counts `SC.boundTouched` (a grey bound the player chose means "no bound filter", correct for `_bound`, wrong for "this scene is bound"). The Intent pulldown took back only the words its last pick had added (`SC.intentAdded`), which a reopen cleared and which never covered words already white (auto defaults, the player's).
**Fix:** `scBoundActive` (bound white or worn) for the rape rule. Every pick resets all of `SC_INTENT_WORDS` before setting its own and marks sexual / vaginal touched. See `docs/developers/webui.md` (Intent pulldown).

## A chain with repeats needs a stored position (2026-11-17, built, untested in game)

**Symptom:** the player wants the same animation in the list more than once, each time with its own intent (Zyn licking: oral to Coralyn, then prepare Nia).
**Cause:** the chain was a set. `Scene.SetChain` dropped repeats, `LastStage_ChainNext` found the playing entry with `ChainIndexOf` (first match, so `A,B,A,C` went back to B after the second A), and intents were one per registry (`AnimIntent_Set` overwrote, `AnimIntent_OnNewAnimation` skipped A→A).
**Fix:** `chain_pos` (the playing entry), `chain_switch_pos` (the entry a pending switch plays) and per-entry `ce_*` intents. `ChainSyncPos` runs on every switch or new animation, and `ChainEntryToIntent` copies the entry into the registry table so the existing `AnimIntent_*` readers find the right one. The WebUI keeps `info.chainStamps[i]` (each with its `reg`) and sends `_index` / `_chain_pos`. Never derive the chain position from `ChainIndexOf` alone. See `docs/developers/webui.md` (Repeat entries).

## Act words come back from Papyrus capitalized (2026-11-17, built, untested in game)

**Symptom:** after the Description Editor opened on a Scene Creator scene, every chain commit sent `_act:"Vaginal"`, `_intent:""`, and the scene lost its intent text (`AnimIntent_FromChainJson ... act:Vaginal intent:`).
**Cause:** Papyrus strings are pooled and case-insensitive, so `ce_acts[i] = "vaginal"` can come back as `"Vaginal"` in `_chain_intents`. The WebUI compares act words case-sensitively (`SC_DIRECTED_ACTS.includes`, `SC_INTENT_PAPYRUS[act]`), so the stamp got no directed key and no intent text.
**Fix:** `scStampsFromChainIntents` lowercases `_act`. Any act / part / keyword string read back from Papyrus must be lowercased before a case-sensitive JS compare.

## Narrated verb capitalized: "Bob and Thorald Rape DoDo." (2026-12-13, built, untested in game)

**Symptom:** the victim start sentence of a scene with two assailants read "Bob and Thorald the Whiterun Guard Rape DoDo." (one assailant: "rapes", fine).
**Cause:** the same case-insensitive string pool: the literal `"rape"` in `VictimSentence` is pooled with another script's `Rape` (a tag or a label), and the pool keeps the casing it saw first. Text going to narration has no lowercase step after it.
**Fix:** `VictimVerb` takes its verb words with a leading space (`" rape"`), a string nobody else pools, and joins them without adding one. A bare one-word literal that also exists as a tag, keyword or label (rape, kiss, clean, vaginal, …) can come back capitalized: in narration text, keep it inside a longer literal.

## Array compared to None broke every intent lookup (2026-11-18, built, untested in game)

**Symptom:** intent stamps vanished. `AnimIntent_Apply` was never logged, a Scene Creator scene's intent read "", and C on a repeat entry left `intent:` empty. Papyrus.0.log: `Cannot cast from None to String[]` at `AnimIntent_Find` / `AnimIntent_Ensure` / `AnimIntent_FromChainJson` / `ChainEntryToIntent` / `ChainIntentsStateArray`, every scene since 2026-11-16.
**Cause:** `if ai_regs == None` and `ce_acts != None`. Papyrus can't compare an array to None. The failed cast made `AnimIntent_Find` return -1 and skipped the `ce_*` writes. The log review missed it because it only grepped the SexLabNet log.
**Fix:** truthiness (`if !ai_regs`, `if ce_acts`), as papyrus-rules.md says. **Rule:** a log review also greps Papyrus.0.log for `Cannot cast from None` with a `SkyrimNet_SexLab` frame.

## Scene Creator starts with an empty intent (2026-11-18)
 Scene Creator hands the scene `intent:"`. The first animation's stamp (chain entry 0) must set the intent at StageStart (`AnimIntent_Apply`), and `AnimIntent_Note` must not overwrite a stamp with "". Otherwise the HUD and the narration have no intent text.

## A long pulldown scrolls out of sight in game (2026-11-18)

`.pulldown-menu` caps at 50vh and scrolls. At the in-game zoom (1.7) about 14 rows fit, and the player doesn't see that it scrolls: the Intent pulldown's `clean X` rows looked missing. Long option lists use the full-height branch of `positionOpenPulldownMenu` (`af-pulldown` / `intent-pulldown`).

## A position-0 pin breaks "any sex" oral (2026-11-18, built, untested in game)

**Symptom:** `oral to Coralyn` with gender grey listed no blowjobs.
**Cause:** a directed pick pins its receiver to position 0, and a pussy's receiver is position 0 in a cunnilingus. In a blowjob, position 0 is the mouth, which has no orgasm, so pinning the orgasming receiver there leaves no seating. `AnimIntent_Seat` used the same position rule at a start or chain step.
**Fix:** no pin for an oral, clean or prepare pick while gender is grey (`scSeatFirstFor`), so the orgasm words alone seat the pair. `AnimIntent_Seat` seats an oral by the orgasm slot (`SeatByMatrix`, by sex first, then any sex) before it falls back to the position rule.

## OStim ports re-save SLAL HKX (2026-11-29)

OStim ports (Billyy, Leito, Anubs, Nibbles) play the SLAL HKX: one OStim scene per SLAL stage (`<stem>_<stage>_<actor>.hkx`). The actors are reordered: Billyy 3p puts the female last, SLAL puts her first. Most ports re-save each file, inserting a few bytes near the header that shift every offset, so md5 works for the Billyy ports but fails for Anubs, Leito and Nibbles. About 97% of the zero-delimited chunks still match, against about 20% (packfile boilerplate) for unrelated files. `tools/ostimnet_to_anidata.py` matches on that ([docs/developers/ostimnet-anidata.md](docs/developers/ostimnet-anidata.md)). The Billyy AllnOne port renames scenes (`BillyyExt_B_B_<SLAL id>_<stage>`, `BillyyExt_B_Billyy_*`), so OStimNet keys (`Billyy<id>-<stage>`) reach it by name. Pronoun-based actor ordering agrees with the hash only about 35% of the time ("A lies on his back with B over him"), so don't use it.

## Hand-built handler ESPs: VMAD wstrings have no NUL (2026-12-13)

`SkyrimNet_SexLab_Handler_UDNG.esp` is generated by `python_scripts/rebuild_handler_udng_esp.py`, not by Spriggit or the CK. In 0.37.10 and 0.37.11 its VMAD string lengths counted a trailing NUL: the quest script was `1e 00` + name + `00`, and the alias script was `21 00` for a 32-character name, so the length swallowed the status byte. The engine then read status `01`, property count 1792, and garbage property names. Formatting the "property … cannot be initialized" warning with such a name overflowed `sprintf_s` and fail-fasted the game (0xC0000409, no CrashLogger log) on a save load or on `coc` from the main menu. Whether it crashed depended on memory layout.

**Rule:** a VMAD wstring is a uint16 length plus the bytes, with **no** terminator. EDID, FULL and ALID are zstrings (with a NUL). Hand-built plugins must pass `verify_vmad` (`python_scripts/check_handler_vmad.py`). `make check-pex`, and therefore `make release`, runs it on both handler ESPs.
