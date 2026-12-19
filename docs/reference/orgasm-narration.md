# Orgasm narration contract

Canonical gate used by `0550_sexlab_narration.prompt`.

## Gate

```inja
contains(_direct_narration, " is orgasming.") or contains(_direct_narration, " are orgasming") or contains(_direct_narration, " forced to orgasm")
```

These three substrings must stay exact on the whole direct-narration string. The not-orgasming, recovering and denied forms must contain none of them.

## One message per orgasm moment

The LLM cannot answer an endless prompt, so every orgasm moment produces **one** DirectNarration (DN).
- **All actors, every check.** When anyone orgasms (natural, forced, safety net, allow, DOM melt, external SexLab), every other actor rolls once (enjoyment + random(0, `random_bonus`) must reach 100), and passers join them. In the second-to-last stage, when the lead's orgasm reaches their target (the scene jumps), everyone still out rolls again with `stage_spike` added to the roll, so a final-stage orgasm happens now, in this message. A fail there is final for the scene. At a gate pass, others at `sexlab.enjoyment.group_join_final` (default 90) or more join. This skips DOM slaves and actors who are denied, edging or cooling down. They all go into the same message.
- **Grouped sentences.** Each actor is in exactly one state. Names in a state are joined as `A` / `A and B` / `A, B, and C`.
- **Budget.** `sexlab.narration.max_chars` (default 350) limits the DN. Lower-priority parts that don't fit go into one `RegisterEvent("sexlab update", …)` sent after the DN (`Scene.SendOrgasmOverflow`).

| State | When | One actor | Group | Priority |
|-------|------|-----------|-------|----------|
| Forced orgasm | WebUI forced request (`RequestOrgasm(…, true, "webui")`) | `Nina is forced to orgasm by Bob. ` | `Nina and Ann are forced to orgasm by Bob. ` | always DN |
| DOM melt | `OrgasmCustom` with DOM's text | `<melt text>. Nina is orgasming. ` | one `<melt text>` with `Nina and Ann`, then `Nina and Ann are orgasming. ` | always DN |
| Orgasming | fired in this group | `Nina is orgasming. ` / `Nina is orgasming again. ` | `Nina and Ann are orgasming. ` / `… are orgasming again. ` | always DN |
| Denied | not fired, `deny_orgasm` 1 | `<lead-in>Nina was denied an orgasm by Bob. ` | `<lead-in>Nina and Ann were denied an orgasm by Bob. ` | always DN |
| Recovering | not fired, orgasmed earlier this scene | `Nina is recovering from her orgasm. ` | `Nina and Ann are recovering from their orgasms. ` | budget |
| Not orgasming | everyone else | `<lead-in>Nina is not orgasming right now. ` | `<lead-in>Nina and Ann are not orgasming right now. ` | budget |

**Lead-in** (`Scene.EnjoymentBand` / `BandLeadIn`, live enjoyment from `Scene.LiveEnjoyment`). Denied and not-orgasming actors are grouped by band, so each band gets its own sentence (lowest first; denied is grouped by denier and then by band):

| Enjoyment | Lead-in |
|-----------|---------|
| 0–30 | *(none)* |
| 31–60 | `Though aroused, ` |
| 61–89 | `Although close, ` |
| 90+ | `Although on the edge, ` |

**Order** (`Scene.OrgasmMessagesToNarration`):
1. Always in the DN: allow prefix, then forced, DOM melt, orgasming and denied.
2. While the budget allows, in this order: cum (`AddCum`), recovering / not orgasming / DOM `HandleOrgasmDenied`.

The tentacles line is added once.

- **Allow prefix.** `deny_orgasm` 1 → 0 calls `OrgasmEngine.AllowOrgasm(actor, denier)`, which unblocks the actor and checks every actor at once.
  - The allowed actor takes the normal orgasm test at once (enjoyment + the mini-game random bonus ≥ 100, or a pending request; not cooling / edging / out after the final roll). Everyone else fires only at 100. Whoever fires (plus the group join) gets the normal orgasm DN, starting with `"<denier> allowed <actor> to orgasm. "`.
  - Otherwise the plain event `"<denier> permits <actor> to orgasm."` is sent (every source: HUD, Description Editor, LLM action).
  - Deny sends the event `"<denier> forbids <actor> from orgasming without permission."`
- **Denier.** Stored as `deny_by` on the position obj and persisted beside `deny_orgasm`. It is the player (HUD, Description Editor, TargetMenu) or an aggressor NPC (LLM `SexLab_DenyOrgasm` / `SexLab_AllowOrgasm`; see [../authors/actions.md](../authors/actions.md)). An empty value falls back to the player's name.
- **Mini-game lines are not folded.** Arouse/calm presses are not narrated one by one, so nothing races or pads the orgasm DN. `extras` is always empty. The silence nudge carries the latest plays instead ("Bob focuses on Coralyn's pleasure."; see [../developers/orgasm-engine.md](../developers/orgasm-engine.md)).
- **DOM melt grouping.** `Scene.MeltKey` drops the manager's `". <name> is orgasming."` clause and turns the slave's name into `{n}`. Slaves with the same key share one melt sentence.

## Who triggers orgasms

The C++ OrgasmEngine ([../developers/orgasm-engine.md](../developers/orgasm-engine.md)) decides every orgasm in every scene. SexLab's own trigger is off (`thread.DisableAllOrgasms(true)` in `Scene.Engine_BeginScene`).

- **Engine group:** in each tick, per scene, everyone who fires (at 100, forced, safety net) plus the group join → one `Effect_OrgasmGroup` → `Scene.Orgasm_ApplyGroup`. That calls `thread.ForceOrgasm` per actor, stashes each one (`StashOrgasm`), and then:
  - `individual`: narrates now (`NarrateOrgasmStash`), or joins an open window;
  - final stage (unless the dialogue hold is on): always the window. When the window would flush, `OrgasmWindow_HoldForFinish` checks `OrgasmEngine.FinalStageRemaining`. If the stage ends inside the window cap (2× `orgasm_delay` from its start), it waits and `AnimationEnd` folds the stash into the finish DN (`"Bob is orgasming. Nina is orgasming again. … Nina and Bob finish."`). Otherwise it flushes on its own;
  - safety-net-only groups: `ArmOrgasmWindow`.
- **Gate (`sexlab.ending.gate`, no LeadIn; Together mode, or a mini-game scene where nobody is under the player's control — then the lead and every aggressor expected to orgasm always pass, a victim follows its aggressor (Focus on it: passes; Deny it or Deny others: kept out; else rolls), earlier orgasms count, and nobody else orgasms in the last two stages outside the gate or a forced request):** just before the final stage (early by the measured DN→speech time plus 2 s), each actor who hasn't orgasmed rolls once (enjoyment + random(0, `random_bonus`) + `stage_spike` must reach 100). The passers are stashed and narrated **at once** as one DirectNarration (`Scene.Engine_GatePassed`, direct even in NPC-only scenes; an open orgasm window is folded in). Anyone else at `group_join_final` or more (repeat orgasms too) joins the pass. Their `ForceOrgasm` follows as a `gate` group when the bars fill in the final stage, with no second narration (`Orgasm_ApplyGroup` skips stash and DN for source `gate`). The final stage starts at once, without waiting for the voice (the passers' HUD bars flash from the pass until 2 s into the voice, at most `sexlab.ending.gate_wait_max`), and is held until the response to the orgasm narration has played (its speaker's `SkyrimNet_SpeechComplete`), at most `sexlab.ending.dialogue_hold_max` (30 s, never more). The lead reaching their orgasm target (`sexlab.ending.target_*`) does the same jump and hold, but only from the second-to-last stage. The lead is the initiator when they are expected to orgasm; otherwise it is the first actor who is (`Scene.Ending_PickLead`, re-picked while the lead has no orgasm yet). When that orgasm makes the jump (`Scene.Ending_WillJump`), `Orgasm_ApplyGroup` jumps **first** (`Ending_Check` before SexLab's `ForceOrgasm` loop, 2026-11-14), so the final stage loads while the orgasm effects and narration run; the final stage's `StageStart` then sends that stage's description as an **event** (`"Scene changes to <desc>"`, only when the description changed; `stage_level` decides event / short-lived / nothing) and the stash right after it as its **own** orgasm DN (with no event, the DN goes out at once), never folded into one (`jump_narrate` / `jump_event_sent`, 2026-12-13). When that `StageStart` ran before the stash was ready, `Orgasm_ApplyGroup` sends the DN at once; when the stash already sits in the window, `StageStart` flushes it 0.1 s after the event, and `OrgasmWindow_HoldForFinish` never holds it. A lost jump falls back to the window (`OrgasmWindow_HoldForStage`, then `FlushOrgasmWindow`). Gate groups (`source` `gate`) are unchanged. **Victim hold** (Multi-Orgasm Mini-game, a victim and an aggressor expected to orgasm): the second-to-last stage is held until an aggressor orgasms, at most `sexlab.ending.victim_hold_max` (120 s). Without the gate, that orgasm's group (everyone else rolls the early final roll into it) is one DN folded into the final stage's change; with the gate, an aggressor reaching 100 fires the gate instead of the stage timer. An aggressor's earlier orgasm no longer ends the scene.
- **Safety net (gate off or no timers, final stage, no LeadIn):** at 90% of the final stage's timer, each non-DOM actor at 90 or more who hasn't orgasmed, isn't blocked or edging, and wasn't calmed in that stage fires as a non-individual group (stash + window). Actors below 90 don't orgasm; the afterglow says `failed to orgasm` when one was expected.
- **External orgasms** (DOM melt `NoteExternalOrgasm(slave, "dom")`, another plugin's SexLab orgasm `"sexlab"`):
  - The caller stashes that actor (`OrgasmCustom` / `OrgasmIndividual`) and arms the window.
  - The engine's group join for it arrives as a non-individual group in the same window, so both are one DN.
- `Orgasm_ApplyGroup` sends no thread hooks. `Scene.Engine_SetStage` sends `OrgasmStart` on entering the final stage, and `OrgasmEnd` on leaving it or at `AnimationEnd`, as SexLab does.
- `Scene_Manager.OrgasmIndividual` (SexLab's `SexLabOrgasm`) returns early for the engine's own orgasms (`ConsumeOwnOrgasm`). `ForceOrgasm` still sends that event, and it must not narrate a second time.
- The Description Editor / TargetMenu orgasm button sends `RequestOrgasm(actor, force=true, "webui")`. It skips every gate, including `deny_orgasm`, and narrates exactly once, in the forced row.
- Denied at 100: `0550_sexlab_narration.prompt` tells an actor with `deny_orgasm` 1 and `enjoyment` ≥ 100 that their mind is consumed by a need to cum.
- The engine blocks DOM slaves, because DOM rolls its own orgasms.

## Rules

- Dom: `Handler_DOM.DOMSlave_Orgasmed` → `Scene_Manager.OrgasmCustom` appends `". "+name+" is orgasming."`. `Scene.OrgasmCustom` strips it again into the melt key; the builder re-adds the slave in the orgasming sentence.
- `Scene.OrgasmCustom` returns without stash / total bump / DN when the actor's `deny_orgasm==1`. `Handler_DOM.DOMSlave_Orgasmed` drops a denied melt earlier, before `NoteExternalOrgasm`, so the engine (HUD flash, count, enjoyment reset, group join) never records it either. `no_orgasm` (not expected) no longer blocks: it only stops passive gain.
  - DOM rolls its own orgasm (`DOM_Mind.IsOrgasmingAfterArousal`) and ignores SexLab `DisableOrgasm`. Its `should_be_noorgasm` only shifts the odds, so the bridge must gate what it reports.
  - Exception: `ignore_no_orgasm=true` (Description Editor orgasm button, `Scene.WebUI_ForceOrgasm`) narrates anyway.
- The Dom player-orgasm tease (`squirms under your grasp` / `your orgasm submerges you`) is **not** a slave climax. `DOMSlave_Orgasmed` must return without `OrgasmCustom` or DN.
- `StashOrgasm` bumps the actor's total (absolute for SLSO). It never downgrades a forced or melt slot to a plain orgasm within the same window. `orgasm_messages[i]` stays non-empty for every stashed slot (`OrgasmCombined` checks `== ""`).
- Dom Combined fallback: if an orgasm is expected and the totals increased since the last orgasm DN (`orgasm_narrated`) but the custom text raced empty, the slave still goes into the orgasming sentence. A slave with no orgasm at all gets DOM's `HandleOrgasmDenied` text (budget part).
- Combined + Dom last-stage: do **not** DirectNarrate a melt immediately.
  - `OrgasmCustom` / `OrgasmCombined` / `OrgasmIndividual` stash and (re)start a Scene `OnUpdate` window (`sexlab.orgasm.delay`, default 5 s), so every climax is counted. Then one DN holds every orgasm clause.
  - StageStart must not consume the stash while that window is open.
  - The style-change DN is skipped while the stash is pending.
- Window cap: `ArmOrgasmWindow` records `orgasm_window_started_at` on first arm. Later events may restart the timer, but never past **2×** `orgasm_delay` from that start; then it flushes immediately.
- `NarrateOrgasmStash` is not re-entrant: `OrgasmMessagesToNarration` yields on external calls, and two groups narrating at once interleave on the shared slot arrays (crossed sentences, 2026-10-03). A second caller while `orgasm_narrating` is set arms the window instead.
- `StageStart` does not take the stash while `Orgasm_ApplyGroup` is still stashing its group (`orgasm_group_pending`, set before the `ForceOrgasm` loop and cleared after the window is armed or the DN is sent), or while another caller is narrating. It reads the hold once (`hold_stash`). Before this, a final-stage StageStart that yielded in the middle of a group took only the first actor's slot. That gave two DNs, "Bob is orgasming. … Nina is recovering" followed by "Nina is orgasming." (2026-10-03).
- Final-stage `StageStart` sends no `continue activity` DN (the orgasm / finish DN follows); a scene change there is `RegisterEventForce` only.
- `NarrateOrgasmStash` (used by `FlushOrgasmWindow`) calls `AlignActors()` before `OrgasmMessagesToNarration`, so names and `orgasm_narrated` match `thread.positions`. If `thread` is None, `ClearOrgasmStash` clears the stash without narrating.
- `AnimationStart` (first start / STATUS_SETUP path): if a stash is still pending, flush it before clearing.
- `AnimationEnd` folds a leftover stash into the end DN, keeping room for the intent sentence. The afterglow goes into the overflow event when it doesn't fit.
- **Clean / prepare end** (2026-11-16): when a clean or prepare plays, or the playing animation was one (its list opened, then the scene stopped), `Scene.MouthEndSentence` (read before `Clean_Clear`) replaces the end intent: `Coralyn finishes cleaning Nia's pussy.` / `Bob finishes preparing Nia's pussy.` The orgasm stash is still taken (cleared) but dropped, with its overflow, and no afterglow ("failed to orgasm") is built.
- A melt during StageEnd / mid-stage-change must still reach `OrgasmCustom`. `GetSceneByActor` / `OrgasmCustom` fall back to `thread_scene` (any state). If the scene is still None, Handler delays 1 s and retries `OrgasmCustom`; it only DirectNarrates (same gate) when the scene is still unreachable.
- **Scene that never started** (2026-11-18): when SexLab ends a thread before its first `StageStart` (`status != STATUS_ACTIVE`: P+ sync / recovery / sheathe failure, or another mod), `AnimationEnd` builds no afterglow and, without an `Action_Stop` speaker, sends no finish DN, end event or orgasm overflow. An `Action_Stop` narrates only its stop line. Trace: `thread ended before it started animating`.
- **NPC-only scenes.** Orgasm DNs (`NarrateOrgasmStash`, `StageStart`) and a finish DN that carries an orgasm or afterglow use `Utilities.DirectNarration_Nearby`: direct whenever the player is within `sexlab.narration.max_distance`, skipping the cooldown / last-audio checks of `DirectNarration_Optional`; farther away they are events. A plain finish stays optional. If nothing goes out (dedupe), the finish is always `RegisterEventForce("end", …)`, so the LLM knows the scene is over.
- **One DN per burst.** SkyrimNet speaks one reply per burst of DNs; later DNs cancel or downgrade earlier ones. An orgasm that lands while `StageStart` builds its narration (`stage_starting`), or within `orgasm_delay` − 1 s of the stage's timer ending (`Scene.StageRemaining`; not in the final stage, paused or held), sets `stage_fold_pending` and arms the window. The next `StageStart` takes the stash after building its change and sends **one** DN: `<change>. <orgasm>`. The change has budget priority (`OrgasmMessagesToNarration(reserve)`); recovering / not-orgasming / arouse parts go to the overflow event. SexLab's stage turn often lands after `orgasm_delay`, so while the fold is pending the window does not flush (`Scene.OrgasmWindow_HoldForStage`, 0.5 s polls) until the window cap (2× `orgasm_delay` from its start); only if that StageStart never comes does the window flush the orgasm alone. While an orgasm DN is pending or went out within `orgasm_delay` (`Scene.OrgasmDNRecent`), a scene change is an event.
- Orgasm flush is **DirectNarration**, not RegisterEvent-only. StageStart must not `RegisterEvent` the same orgasm sentence immediately before the DN: `CheckDuplicate` stores that string and blanks the DN, so 0550 never gates. The overflow event never holds a gate string.
- **Narration level settings** (`sexlab.narration.*_level`, select `Direct` / `Event` / `ShortEvent` / `Silent`, default `Direct`): a cap, never an upgrade. `Utilities.NarrationLevel(path)` gives 3 / 2 / 1 / 0; below 3 the site calls `Utilities.NarrateBelowDirect(level, type, msg, …, force)` (2 `RegisterEvent` / `RegisterEventForce`, 1 `RegisterShortLivedEvent` 30 s with id `type_sourceFormID_targetFormID`, 0 nothing). At 3 every site keeps its old route (Optional / Nearby / event fallbacks), except the NPC-only start: `DirectNarration` (no cooldown) when `Scene.PlayerSeesScene()` (`NarrationNearby(sender)` and the player has LOS to a position), else `DirectNarration_Optional("start")`. Settings: `start_level` (StageStart first start; its add-on info — the virgin-blood sentences (`LoversLedger.VirginBloodSentences`, setting `sexlab.narration.virgin_blood`, default off), then intersex positions and Lover's Ledger first times — is appended to the start text; when that would pass `NarrationMaxChars()` the intersex / first-times part goes as a forced `"sexlab start info"` event with no source / target, at `start_level` capped at Event), `stage_level` (scene change, continue activity is skipped below Direct), `orgasm_level` (`StageStart` orgasm block, `NarrateOrgasmStash` incl. `force_direct`, `SendOrgasmOverflow`), `end_level` (`AnimationEnd`), `position_level` (`HotkeyChangePositions`; the old `sexlab.hud.pos_narration` false still means silent), `style_level` (`NarrateStyleChange`), `minigame_level` (`OrgasmEngine.Effect_StrategyChanged` / `Effect_NarrateDirect` / `Effect_NarrateOptional`). Not capped: the player's HUD Aid and Ask / Order / Punish panels (the player is the source and is named, also while controlling an NPC in a scene the player is not in) (`onAidResult`, the Aid consent answer, `onPunishResult`) narrate through `OrgasmEngine::NarratePlayer` → `Effect_NarratePlayer` → `Utilities.DirectNarration(…, purge_dialogue=true)`: SkyrimNet's speech queue is purged and the line is always a DirectNarration. Injury Engine is told not to narrate (`External_Heal` / `External_Damage` `narrate=false`) so the line is sent once.
- `orgasm_level` below Direct: no DN, so the 0550 gate never sees the orgasm and nobody is prompted to react to it. Nothing waits for a voice: no `thread.UpdateTimer(orgasm_delay)`, no `ending_response_mark`, `Engine_GatePassed` skips `GateNarrationSent`, and `Ending_HoldMax()` returns 0. A stage change folded into the orgasm DN goes out on its own at `stage_level`.
- Global AI off (`Utilities.GlobalAIEnabled()`): the DN is still sent, but nothing waits for a voice: no `thread.UpdateTimer(orgasm_delay)`, no `GateNarrationSent`, and `Ending_HoldMax()` returns 0.

If you change the gate in the prompt, update every Papyrus site that builds an orgasm sentence (`Scene.OrgasmMessagesToNarration`, `Handler_DOM` unreachable-scene fallback).

## Example (Papyrus)

[`Scripts/Source/SkyrimNet_SexLab_Scene.psc`](../../Scripts/Source/SkyrimNet_SexLab_Scene.psc), `OrgasmMessagesToNarration`:

```papyrus
must += NamesClause(forced_names, forced_n, "is forced to orgasm by "+player_name+".", "are forced to orgasm by "+player_name+".")
must += melts
must += NamesClause(orgasm_names, orgasm_n, "is orgasming.", "are orgasming.")
must += denied   ; BandLeadIn(band) + "was denied an orgasm by <denier>." per (denier, band)
; per enjoyment band, lowest first:
others += BandLeadIn(band_i) + NamesClause(band_names, band_n, "is not orgasming right now.", "are not orgasming right now.")
```
