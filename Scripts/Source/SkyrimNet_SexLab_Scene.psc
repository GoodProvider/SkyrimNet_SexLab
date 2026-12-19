Scriptname SkyrimNet_SexLab_Scene extends SkyrimNet_SexLab_Scene_Interface

Import SkyrimNet_SexLab_Utilities
import SkyrimNet_SexLab_Scene_Interface
Import JContainers

SexLabFramework Property sexlab Auto
sslThreadSlots Property threadSlots Auto
sslActorLibrary Property actorLib Auto

Faction Property SkyrimNet_SexLab_Faction_Victim Auto

; all arrays should be Handled by EnsureActorArraysLargeEnough
; Actor list is always thread.positions — do not cache a parallel Actor[].
int[] position_objs
int actors_objs
; JArray of Forms we granted SkyrimNet_SexLab_Faction_Victim. Tracked so an actor
; who leaves the scene mid-run (position swap / reshuffle) still gets the faction
; cleared. thread.positions stays authoritative for the participant list.
int victim_faction_forms
; Stores the Orgasm messages for Combined flush (StageStart, or Scene OnUpdate
; when a DOM slave is in the thread so last-stage melt can join the player).
String[] orgasm_messages
; Per slot, what orgasm_messages[i] holds (ORGASM_KIND_*). DOM melt: the text with the name as {n}.
int[] orgasm_kinds
; Pending parts of the one orgasm message: "<allower> allowed <allowed> to orgasm. " and folded
; arouse / calm narrations. orgasm_overflow: parts that did not fit the budget (sent as an event).
String orgasm_prefix = ""
String orgasm_extras = ""
String orgasm_overflow = ""
; Sex is hard work: non-victims whose exhaustion ends the scene (Scene_Manager.EndExhausted).
Actor[] exhausted_actors
bool orgasm_messages_set = false
bool orgasm_window_open = false
; NarrateOrgasmStash is building / sending: a second caller arms the window instead (slot arrays are shared).
bool orgasm_narrating = false
; Orgasm_ApplyGroup is stashing its group (window not armed yet): StageStart must not take a partial stash.
bool orgasm_group_pending = false
; Thread hook OrgasmStart sent on entering the final (non-LeadIn) stage; OrgasmEnd not yet sent.
bool orgasm_hook_open = false
; Pause hotkey: the stage is held with thread.UpdateTimer(PAUSE_HOLD_SECONDS) (StageTimer and
; TimedStage are private to sslThreadController). paused_stage/paused_anim: the stage last held.
bool scene_paused = false
float pause_started_at = 0.0
int paused_stage = 0
sslBaseAnimation paused_anim = None
float Property PAUSE_HOLD_SECONDS = 100000.0 AutoReadOnly
; The end list's deadline is never shorter than this (the player needs time to read and pick).
float Property LIST_MIN_SECONDS = 4.0 AutoReadOnly
; Scene ending (sexlab.ending.*): the lead (initiator; the aggressor with a victim; skipped when not
; expected to orgasm) has a target orgasm count; reaching it jumps to the final stage, which is held
; until the orgasm dialogue has played.
Actor ending_actor = None
int ending_target = 0
bool ending_done = false
; Victim scene with stage by enjoyment: the lead (an aggressor) reached the target, so the scene jumps to the final
; stage and the end list is up there (Ending_EndState). Cleared by LastStage_Close.
bool ending_end_state = false
; Victim scene with stage by enjoyment: the lead orgasmed below the target. Final stage, no end list; once the drain
; reaches 0 a random new animation starts at stage 1 (Ending_MidPoll). Cleared on the switch, Num 4 or the end.
bool ending_mid = false
; The creator's tags and suppressed tags (comma lists), for the mid-scene switch's animation pick (SetStartTags).
String start_tags = ""
String start_suppress = ""
; Mid-scene switch attempts that did not start a new animation (Ending_MidPoll gives up after a few).
int list_mid_tries = 0
; Ending_MidPoll: when the mid flow began (the drain never counts before LIST_MIN_SECONDS) and its wait trace.
float list_mid_started = 0.0
bool list_mid_wait_logged = false
; Num 4 in the last stage while SexLab ignores GoToStage (its final-stage OrgasmStart, 2026-11-07 log): the stage to
; go back to, retried from OnUpdate until back_until with the final stage's timer held. 0 = none.
int back_pending = 0
int back_from = 0
int back_tries = 0
float back_until = 0.0
float back_next_at = 0.0
bool ending_holding = false
bool ending_hold_pending = false
; Ending_StageStart re-sent a lost final jump once (reset by Ending_ToFinal / the ending resets).
bool ending_jump_retried = false
float ending_hold_started = 0.0
float ending_orgasm_at = 0.0
; Ending_Poll: when the final stage's drain first read 0 (0.0 = not yet), the waiting state last logged, and a
; release on the drain (the end list then commits at once, LastStage_TimedLeft).
float ending_drained_at = 0.0
String ending_wait_log = ""
bool ending_released_drained = false
; Victim hold (OrgasmEngine.IsVictimHoldScene): the second-to-last stage is held until an aggressor
; orgasms (Ending_Check jumps to the final stage; gate scenes hand it to the gate), at most
; sexlab.ending.victim_hold_max seconds (0 = no cap).
bool victim_holding = false
bool victim_hold_timer = false
bool victim_hold_expired = false
; Held play time: real-time steps between polls, each capped (Victim_HeldTick), so a menu pause adds next to nothing.
float victim_hold_held = 0.0
float victim_hold_last = 0.0
int victim_hold_stage = 0
sslBaseAnimation victim_hold_anim = None
; Stage by enjoyment (OrgasmEngine.IsStageAdvancePrimaryEnjoyment) reuses the victim hold on every stage below the
; final: the engine moves the stage (Engine_MoveStage) and the cap is OrgasmEngine.StageHoldCap.
; stage_manual: the player moved the stage by hand or pressed the stage-mode key, so timers until that key or a new
; animation. Kept here because the engine saves none of this: Engine_SetStageInputs re-sends it.
; stage_inputs_registry: the animation of the last send; a change returns the scene to enjoyment.
bool victim_hold_enjoyment = false
; Stages set to follow enjoyment, but nobody expected to orgasm (IsStageNoPrimary): the hold forwards the stage at
; StageHoldCap, and the final stage ends through Ending_Watch at the same cap. Nothing else moves such a scene.
bool victim_hold_noprimary = false
bool stage_manual = false
String stage_inputs_registry = ""
; NarrationMark() taken just before the last orgasm DN went out: the final-stage hold ends once its response
; has played (ResponseDoneSince). -1: none yet.
int ending_response_mark = -1
; Stage / animation the ending hold's UpdateTimer was applied to: a stage change resets SexLab's timer, so
; Ending_StageStart applies it again.
int ending_hold_stage = 0
sslBaseAnimation ending_hold_anim = None
; The hold cap (sexlab.ending.dialogue_hold_max) never goes past this.
float Property ENDING_HOLD_CAP = 30.0 AutoReadOnly
; After the final-stage hold is released, SexLab's own timer ends the stage. If it is still on that
; stage ENDING_WATCH_GRACE s past its remaining timer, Ending_Watch ends the animation (2026-10-08: a
; player scene sat on its final stage after the release, no StageEnd ever came).
bool ending_watching = false
float ending_watch_deadline = 0.0
float ending_watch_released = 0.0
int ending_watch_stage = 0
sslBaseAnimation ending_watch_anim = None
float Property ENDING_WATCH_GRACE = 15.0 AutoReadOnly
; OnUpdate in menu mode: real time of the last menu tick (0 = not in a menu). Menu time is added to the
; actor-change wait and the ending watch, so a long menu cannot run those real-time deadlines out.
float menu_tick_at = 0.0
; Last-stage choice. phase: 0 idle, 1 waiting on the NPC decision, 2 choosing (list, or an NPC-only deadline).
; The HUD view does not survive a save; these do, and OnPlayerLoadGame reopens the list.
int list_phase = 0
int list_index = 0
; End-list choice codes: a line index (LastStage_BuildLines, 0 stop); LINE_NEXT the chain's next animation (the list's
; top line "Next: <name>"); LINE_MID the victim mid-scene switch (the scene's tags); LINE_FORCE an undirected act
; (list_force_act, Ending_MidPoll's fallback).
int Property LINE_NEXT = 100 AutoReadOnly
int Property LINE_MID = 101 AutoReadOnly
int Property LINE_FORCE = 102 AutoReadOnly
int Property LIST_MAX_LINES = 16 AutoReadOnly
; The list's lines (2026-11-14), built per cast at each LastStage_Begin. act: stop / cuddle / vaginal / oral / anal /
; clean / continue. giver / receiver: position index (-1 none). part: cock / pussy (oral, clean). ai: the NPC may pick.
int list_count = 0
String[] list_keys
String[] list_labels
String[] list_acts
String[] list_parts
int[] list_giver
int[] list_receiver
bool[] list_ai
String list_force_act = ""
; Clean (2026-11-14): oral that cleans the receiver's part; no orgasm expected (no passive gain). Its stages move
; every sexlab.clean.seconds; after stages 1 and 2 the last-stage list opens on stage 2 (2026-11-18). A 1-2 stage animation
; ends after three of those instead (clean_left).
bool clean_active = false
float clean_stage_secs = 10.0
; The list opened by Clean_Finish: it holds its (not final) stage and the engine's stage moves (SetEndHold).
bool list_after_clean = false
; The clean's animation (Clean_Begin). Another animation playing means the clean is over (Clean_Owns).
String clean_anim = ""
; Prepare (2026-11-16): the clean machinery with clean_kind "prepare": the preparer gives oral and never orgasms, the
; prepared keeps passive gain; the HUD reads "preparing". After its second stage a list opens: stop plus the sex the
; preparing leads to (list_after_prepare; LastStage_BuildLines).
String clean_kind = "clean"
bool list_after_prepare = false
Actor prep_giver = None
Actor prep_receiver = None
String prep_part = ""
; Per-animation intent (2026-11-15): an animation gets the intent (and clean) current when it joins the selected
; list; playing it again restores that intent, until it leaves the list (AnimIntent_*). Parallel arrays, ai_count used.
; 2026-11-16: the editor's Intent pulldown stamps them (_chain_intents); ai_acts: clean / prepare / oral / anal /
; vaginal / kissing / cuddle / sexual / custom / "" (giver / receiver / part set for the directed ones).
String[] ai_regs
String[] ai_intents
String[] ai_acts
Actor[] ai_givers
Actor[] ai_receivers
String[] ai_parts
int ai_count = 0
; The registry AnimIntent last applied or noted (Engine_SetStageInputs applies on a change).
String ai_last_reg = ""
; The coming switch decides its animation's intent itself (list line, Clean action, Description Editor pick):
; LastStage_OnSwitched notes it instead of restoring the stored one.
bool ai_explicit = false
; ApplyWebUICommit: the pick's commit changed the intent text.
bool ai_commit_intent_changed = false
; The Description Editor commit seated the cast by its orgasm matrix (_orgasm_actor): the switch keeps that order.
bool seat_done_for_switch = false
; LastStage_Query's "cast" orgasm mode: the one actor who orgasms (LastStage_OrgasmMode, Clean_FromAction).
Actor list_query_orgasm_actor = None
; The deadline opened the Description Editor for this list once; the next deadline random-picks (LastStage_Commit).
bool list_deadline_editor = false
; LastStage_OnIdle: the last logged reason it waits.
String list_idle_log = ""
float clean_left = 0.0
float clean_tick_at = 0.0
Actor clean_receiver = None
String clean_part = ""
; Who cleans. Giver / receiver / part are taken from the picked line before LastStage_ApplyOrder swaps positions
; (Clean_Arm; clean_pending until the switch lands), so the indexes in list_giver / list_receiver are not reused.
Actor clean_giver = None
bool clean_pending = false
; The clean's one sentence went out ("Mary cleans Bob's cock with her mouth."); later stages narrate nothing.
bool clean_narrated = false
; The scene starts as a clean (SetStartClean: the Scene Creator's clean word or a Clean cock / pussy action);
; the first animating StageStart begins it (2026-11-15: begun in AnimationStart, before SexLab's Setup ended, stage 1
; sat held).
bool clean_at_start = false
; ApplyWebUICommit carried _clean (the editor's clean word decided): the editor-line pick skips Clean_Arm(line).
bool clean_commit_decided = false
bool list_ui = false
bool list_npc_only = false
bool list_counted = false
bool list_timed = false
bool list_running = false
float list_left = -1.0
float list_deadline = 0.0
String list_anim = ""
; StageStart's start description: the victim sentence leads it, so GetDescriptionFromTags drops its assault sentence.
bool desc_no_assault = false
bool list_holding = false
bool list_held_timer = false
; The stage / animation list_held_timer was put on (LastStage_Hold): a stage turn under it (the options list kept as
; the final jump lands, 2026-12-13) gets a fresh SexLab timer, so Ending_StageStart holds the new stage too.
int list_hold_stage = 0
sslBaseAnimation list_hold_anim = None
bool list_switching = false
bool list_prepared = false
; Options key (2026-11-25): list_options = the list came from Options_Request (an LLM failure falls back to the first
; non-stop line, not stop); list_mid = it is up mid-scene (no stage hold, only the options key selects). Reaching the
; final stage turns it into the last-stage list (LastStage_MidToLast): list_mid clears, list_options stays.
bool list_options = false
bool list_mid = false
String list_preset_json = ""
; The list line the Description Editor was opened for (LastStage_OpenEditor); -1 none. Its pick arms a clean and puts
; the cast in the line's order (WebUI_SwitchToRegistry), as LastStage_TrySwitch does for a direct switch.
int list_editor_line = -1
; Real time of LastStage_OpenEditor: commits are ignored while the editor opens (LastStage_Commit).
float list_editor_opened_at = 0.0
; LastStage_Query's `_orgasm` filter ("male" / "female" / "none"; "" off), set only around one query.
String list_query_orgasm = ""
bool list_saved_done = false
int list_saved_target = 0
bool list_saved_valid = false
; The next StageStart takes the orgasm stash and sends its scene change and the orgasm as one DN: the
; lead's orgasm jumps to the final stage, StageStart was building its narration, or the stage was about
; to end (the window flushes the stash if that StageStart never comes).
bool stage_fold_pending = false
; StageStart is building its narration (cleared once it decides on the stash).
bool stage_starting = false
; Real-time stamp of the current stage's StageStart (StageRemaining).
float stage_started_at = 0.0
; Real-time stamp of the last orgasm DN: optional DNs right after it would only cancel its reply.
float orgasm_dn_at = 0.0
; Orgasm stash taken by StageStart_NarrateStart, sent by the same StageStart as the orgasm DN.
String start_orgasm_narration = ""
; Silence nudge: index into thread.Positions of the next speaker (SilenceTick rotates it).
int silence_turn = 0
; Legacy: the gate used to hold the second-to-last stage for its voice. Nothing sets this now, but a save made
; mid-hold on an older version restores it, and Gate_Poll / Gate_Release still release it. gate_hold_timer:
; UpdateTimer applied.
bool gate_holding = false
bool gate_hold_timer = false
float gate_hold_started = 0.0
; Real-time stamp when the Combined DOM window first armed; ArmOrgasmWindow
; will not extend past 2x orgasm_delay from this start.
float orgasm_window_started_at = 0.0
; A gate narration arrived while NarrateOrgasmStash was busy: the deferred flush must still go out
; as a DirectNarration (never Optional) and tell the engine once it actually sends.
bool gate_pending_force = false
bool gate_pending_notify = false
; An orgasm jumped the scene to its final stage (Orgasm_ApplyGroup): the final StageStart sends the stage's
; description as an event first, then the orgasm DN follows at once (2026-12-13).
bool jump_narrate = false
; The final stage's event went out: the jump's orgasm stash goes out now (no window, no finish hold).
bool jump_event_sent = false

String storage_prefix = "skyrimnet_sexlab_scene"
String storage_obj_key = "skyrimnet_sexlab_scene_actor_position_obj"
String storage_total_orgasms_key = "skyrimnet_sexlab_scene_total_orgasms"
String storage_orgasm_narrated_key = "skyrimnet_sexlab_scene_orgasm_narrated"
int thread_obj = 0 ; Thread_obj will be reused 
String[] played_registries
int played_registries_count = 0
; Animation chain (Scene Creator / Description Editor): the order the scene plays its animations. At an animation's
; last stage the next one is the end list's preselected top line, no NPC decision (LastStage_ChainNext). last_stage_mode
; (the WebUI "last animation" pulldown), at the last stage of the chain's last animation: 0 NPC choice (the decision
; call), 1 end the scene, 2 loop (the first animation is the next).
String[] chain_registries
int chain_count = 0
int last_stage_mode = 0
; Repeats (2026-11-17): the same registry may be in the chain more than once, each entry with its own intent. chain_pos
; is the playing entry (never just ChainIndexOf, which finds the first); chain_switch_pos the entry a pending switch
; plays (the chain's next, an editor pick); chain_next_pos the entry LastStage_ChainNext last returned. ce_*: each
; entry's intent from the editor's _chain_intents, parallel to chain_registries (ce_acts "" = none).
int chain_pos = -1
int chain_switch_pos = -1
int chain_next_pos = -1
String[] ce_intents
String[] ce_acts
Actor[] ce_givers
Actor[] ce_receivers
String[] ce_parts
; Per-registry user-edited animation defaults (Scene/AnimPanel). Wins over AnimDB on anim switch until Save.
int user_anim_defaults = 0

; -------------------------------------------
; Intent
; -------------------------------------------
int Property INTENT_STAGE_START = 0 AutoReadOnly
int Property INTENT_STAGE_ONGOING = 1 AutoReadOnly
int Property INTENT_STAGE_END = 2 AutoReadOnly

float Property orgasm_delay = 5.0 Auto
; Vanilla default stage timers sum to ~89s. P+ enjoyment-wait can hop/restart
; instead of ending; cap LLM scenes so they still finish.
float Property DURATION_CAP_SECONDS = 120.0 AutoReadOnly
float animating_started_at = 0.0
; Real time of the last Setup (diagnostics: how long the thread ran before AnimationEnd).
float setup_real_at = 0.0

; SexLab P+ (IsSexLabPPlus): the scene is a graph. The orgasm engine gets a linear view of it:
; SkyrimNet_SexLab_PPlus.ProjectedPath (history + longest path to a sink), recomputed per active scene|stage|history.
String[] pplus_path
String pplus_path_key = ""
; Previous StageStart was a sink (its timer secs): a lower stage after its timer ran out is P+'s own
; enjoyment-wait restart (ThreadWaitsForOrgasm), which this mod ends instead.
bool pplus_was_sink = false
float pplus_sink_secs = 0.0
int pplus_sink_stage = 0
float pplus_sink_started = 0.0
; Set before this mod's own ResetScene / ChangeActors: the next StageStart's lower stage is expected.
bool pplus_expected_reset = false
; First time this thread reached a sink: the P+ duration cap counts from here.
float pplus_sink_reached_at = 0.0

; -------------------------------------------
; Who send the messages to SkyrimNet 
; -------------------------------------------
Actor sender = None 
Actor receiver = None 

; Initiator is the actor who initiated the scene
Actor initiator = None

; --------------------------------------------
; Track Scene
; --------------------------------------------
bool Property tracking = False Auto

; True if Scene Creator was already shown for this SexLab thread (once-per-thread gate).
bool Property scene_creator_menu_called = False Auto

; --------------------------------------------
; Description of the scene
; --------------------------------------------
String description_last = ""
int stage_last = 0

; --------------------------------------------
; Thread
; --------------------------------------------
sslThreadController thread
; Profiler sl_thread cache (thread.tid); -1 until SetThread or the first probe fills it.
int prof_tid = -1

; --------------------------------------------
; Fallback / generic scene flag
; Permanent once set via Initialize(..., _is_generic=true).
; Never clear on Release — this Scene is the pool fallback when no
; inactive sl_scenes remain, so every active thread can still get a description.
; --------------------------------------------
bool is_generic

Function Trace(String func, String msg="", Bool notification=False)
    String body = "sid:"+sid+" "+msg
    String logged = SkyrimNet_SexLab_WebUI.TraceLog("SkyrimNet_SexLab_Scene", func, body)
    if notification
        Debug.Notification(body)
    endif
EndFunction

bool debug_mode = false
Function DbgEnter(String func, String msg="")
    if debug_mode 
        if msg != ""
            Trace(func, "--- enter "+msg)
        else
            Trace(func, "--- enter")
        endif
    endif
EndFunction

Function DbgReturn(String func, String msg="")
    if debug_mode 
        if msg != ""
            Trace(func, "--- return "+msg)
        else
            Trace(func, "--- return")
        endif
    endif
EndFunction

Function DbgEnd(String func, String msg="")
    if debug_mode 
        if msg != ""
            Trace(func, "--- end "+msg)
        else
            Trace(func, "--- end")
        endif
    endif
EndFunction

Function DbgMsg(String func, String msg="")
    if debug_mode 
        if msg != ""
            Trace(func, "--- "+msg)
        else
            Trace(func, "---")
        endif
    endif
EndFunction


String Function GetString() 
    return " actors: ["+actor_names+"]"\
          +" victims: ["+victim_names+"]"\
          +" assailants: ["+assailant_names+"]"\
          +" style:"+style
EndFunction 

; _is_generic: pass true only for sl_scene_generic from Scene_Manager.
; This flag is permanent for the instance lifetime — do not clear on Release.
Function Initialize(int _sid, SkyrimNet_SexLab_Scene_Manager _manager, bool _is_generic = false) 
    debug_mode = False
    DbgEnter("Initialize", "sid:"+_sid+" is_generic:"+_is_generic)
    parent.Initialize(_sid,_manager, _is_generic) 
    EnsureActorArraysLargeEnough(2)
    sexlab = manager.sexlab
    threadSlots = manager.threadSlots
    actorLib = manager.actorLib
    SkyrimNet_SexLab_Faction_Victim = manager.SkyrimNet_SexLab_Faction_Victim
    is_generic = _is_generic
    ; Drop stale thread from prior save/session — status was reset by parent.Initialize.
    thread = None
    animating_started_at = 0.0
    StorageUtil.ClearAllPrefix(storage_prefix)

    if thread_obj < 1 || !SNSL_JValue.isExists(thread_obj)
        thread_obj = SNSL_JMap.object()
        SNSL_JValue.retain(thread_obj)
    endif

    ; Recreate rather than re-attach: actors_objs is retained, so setObj-ing it back into a
    ; thread_obj that lost it would store a deep copy (see ResetActorsObjs).
    if actors_objs < 1 || !SNSL_JValue.isExists(actors_objs) || SNSL_JMap.getObj(thread_obj, "actors") != actors_objs
        ResetActorsObjs(0)
    endif
    if victim_faction_forms < 1 || !SNSL_JValue.isExists(victim_faction_forms)
        victim_faction_forms = SNSL_JArray.object()
        SNSL_JValue.retain(victim_faction_forms)
    endif
    DbgEnd("Initialize")
EndFunction

; -----------------------------

Bool Function Setup(SkyrimNet_SexLab_Scene_Creator creator)
    if creator != None
        DbgEnter("Setup", "creator present")
    else
        DbgEnter("Setup")
    endif
    AnimIntent_Clear()
    engine_ended = false
    Bool links_ok = Setup_CheckLinks()
    if !links_ok
        DbgReturn("Setup", "False")
        return False
    endif
    if thread == None 
        Trace("Setup","thread is none, aborting")
        DbgReturn("Setup", "False")
        return False
    endif 

    Actor[] positions = thread.positions
    if !positions
        DbgReturn("Setup", "False")
        return False
    endif
    int num_actors = positions.length
    DbgMsg("Setup", "thread.positions count="+num_actors)
    EnsureActorArraysLargeEnough(num_actors) 
    orgasm_messages_set = false
    orgasm_window_open = false
    orgasm_narrating = false
    orgasm_group_pending = false
    orgasm_hook_open = false
    scene_paused = false
    Ending_Reset()
    orgasm_window_started_at = 0.0
    UnregisterForUpdate()

    int i = 0 
    ; Assign interface property (not a local) before SetPosition/SetActor so assailant flags work.
    num_victims = 0 
    if num_actors != SNSL_JArray.count(actors_objs)
        ResetActorsObjs(num_actors)
    endif

    ReconcileVictimFactions()

    if creator != None 
        has_player = creator.has_player
        intent = creator.intent 
        style = creator.style
        ; initiator from Creator.GetSpeaker() (may be None); target only feeds receiver.
        initiator = creator.GetSpeaker()
        sender = initiator
        receiver = creator.GetTarget()
        if sender == None
            if num_actors == 1
                sender = positions[0]
            elseif num_actors >= 2
                sender = positions[1]
            endif
        endif
        if receiver == None && num_actors >= 2
            receiver = positions[0]
        endif
        position_override = creator.position_override
        i = 0
        while i < num_actors
            if i < creator.num_actors && position_override
                SetPosition(i, positions[i], creator.no_orgasm_mask[i], creator.speaking_modifiers[i])
                SNSL_JMap.setInt(position_objs[i], "dressed", creator.no_stripping_mask[i])
                ; Scene Creator's explicit choices hold for the starting animation, matching
                ; TM_ApplySpeaking's lock semantics -- otherwise StageStart's
                ; ApplyAnimDbSpeaking() clobbers speaking from the registry's per-stage default on
                ; the very next stage transition. Switching animation drops all three locks and
                ; reloads that animation's defaults (SyncAnimationDefaults).
                SNSL_JMap.setInt(position_objs[i], "speaking_locked", 1)
                SNSL_JMap.setInt(position_objs[i], "orgasm_locked", 1)
                SNSL_JMap.setInt(position_objs[i], "dressed_locked", 1)
                SetUndressedFlag(positions[i], creator.no_stripping_mask[i] == 0)
            else
                SetPosition(i, positions[i], 0, creator.speaking_modifiers_default_current)
                SNSL_JMap.setInt(position_objs[i], "dressed", 0)
                SetUndressedFlag(positions[i], true)
            endif
            i += 1 
        endwhile 
    else 
        intent = INTENT_DEFAULT
        style = STYLE_DEFAULT
        initiator = None
        sender = None
        receiver = None
        i = 0 
        has_player = false
        Actor player = Game.GetPlayer()
        while i < num_actors
            SetPosition(i, positions[i], 0, speaking_modifiers_DEFAULT)
            if positions[i] == player
                has_player = true
            endif
            i += 1 
        endwhile 
        if num_actors == 1 
            sender = positions[0]
            receiver = None 
        else 
            sender = positions[1]
            receiver = positions[0]
        endif
    endif
    ; WebUI initiator pulldown can make the speaker the creator's target: never narrate "Bob and Bob".
    if num_actors >= 2 && (receiver == None || receiver == sender)
        receiver = FirstOtherPosition(sender)
    endif
    ApplySexLabVoices()
    if num_actors > 1 && num_victims > 0
        DbgMsg("Setup", "thread.GetVictim()")
        Actor victim = thread.GetVictim()
        DbgMsg("Setup", "thread.GetVictim() returned "+victim)
        if victim != None && sender == victim
            sender = receiver
            receiver = victim
        endif
    endif
    PickNonVictimInitiator()
    setup_real_at = Utility.GetCurrentRealTime()
    Trace("Setup", "initiator:"+GetDisplayName(initiator)+" sender:"+GetDisplayName(sender)+" receiver:"+GetDisplayName(receiver))

    if !is_generic
        status = STATUS_SETUP
    else 
        status = STATUS_ACTIVE 
    endif 
    if animating_started_at <= 0.0
        animating_started_at = Utility.GetCurrentRealTime()
    endif
    SetNames()
    PersistPositions()
    ; New scene: the starting animation is the baseline for SyncAnimationDefaults.
    seeded_registry = ""
    pending_animation_change = false
    animation_change_from = ""
    animation_change_by = ""
    animation_change_style_from = ""
    pending_stage_restart = false
    ; Once per scene, not per stage: relief pending from earlier stages waits for OrgasmEnd / AnimationEnd.
    SLA_ReliefBegin()
    if !position_override
        ; No Scene Creator values: the first SyncAnimationDefaults (AnimationStart's
        ; PushThread, or StageStart) seeds the starting animation's defaults. Not here: the
        ; thread is still preparing, and SexLab's own stripping would undo ApplyDressedToActor.
        seed_first_animation = true
    elseif thread.animation
        SeedRegistry(thread.animation.Registry)
    endif
    DbgEnd("Setup")
    return True
EndFunction 

Bool Function Setup_CheckLinks()
    Bool links_ok = true

    if manager == None
        links_ok = false
    endif

    if main == None
        links_ok = false
    endif

    if animdb == None
        links_ok = false
    endif

    if sexlab == None
        links_ok = false
    endif

    if threadSlots == None
        links_ok = false
    endif

    if actorLib == None
        links_ok = false
    endif

    return links_ok
EndFunction

; When the thread has victims, keep initiator only if they are not a victim.
; Otherwise pick the first non-victim from positions 1..n then 0, or None.
Function PickNonVictimInitiator()
    DbgEnter("PickNonVictimInitiator")
    if thread == None || num_victims < 1
        DbgReturn("PickNonVictimInitiator", "no victims")
        return
    endif
    if initiator != None
        DbgMsg("PickNonVictimInitiator", "thread.IsVictim "+initiator.GetDisplayName())
        if !thread.IsVictim(initiator)
            DbgReturn("PickNonVictimInitiator", "keep "+GetDisplayName(initiator))
            return
        endif
    endif
    initiator = None
    Actor[] positions = thread.positions
    if !positions
        DbgReturn("PickNonVictimInitiator", "no positions")
        return
    endif
    int n = positions.length
    int i = 1
    while i < n && initiator == None
        Actor a = positions[i]
        if a != None
            DbgMsg("PickNonVictimInitiator", "thread.IsVictim "+a.GetDisplayName())
            if !thread.IsVictim(a)
                initiator = a
            endif
        endif
        i += 1
    endwhile
    if initiator == None && n > 0
        Actor a = positions[0]
        if a != None
            DbgMsg("PickNonVictimInitiator", "thread.IsVictim "+a.GetDisplayName())
            if !thread.IsVictim(a)
                initiator = a
            endif
        endif
    endif
    DbgEnd("PickNonVictimInitiator", GetDisplayName(initiator))
EndFunction

; Reconcile SkyrimNet_SexLab_Faction_Victim membership with the current
; thread.positions. Adds the faction to current victims, removes it from current
; non-victims, and clears it from any previously-tracked actor who has left the
; scene. Keeps victim_faction_forms holding exactly the current victims and sets
; the num_victims interface property. Safe to call from Setup and AlignActors.
; Faction rank: 1 when the victim is alone in the scene, else 0 (SEXLAB_STOP.yaml).
Function ReconcileVictimFactions()
    DbgEnter("ReconcileVictimFactions")
    if thread == None 
        DbgEnd("ReconcileVictimFactions")
        return 
    endif 
    if victim_faction_forms < 1 || !SNSL_JValue.isExists(victim_faction_forms)
        victim_faction_forms = SNSL_JArray.object()
        SNSL_JValue.retain(victim_faction_forms)
    endif

    Actor[] positions = thread.positions
    int num_actors = positions.length

    ; Drop tracked actors who are no longer a current victim (departed or role changed).
    int t = SNSL_JArray.count(victim_faction_forms) - 1
    while 0 <= t
        Actor tracked = SNSL_JArray.getForm(victim_faction_forms, t) as Actor
        bool still_victim = false 
        if tracked != None 
            int p = 0 
            while p < num_actors && !still_victim 
                if positions[p] == tracked && thread.IsVictim(tracked) 
                    still_victim = true 
                endif 
                p += 1 
            endwhile 
        endif 
        if !still_victim 
            if tracked != None && tracked.IsInFaction(SkyrimNet_SexLab_Faction_Victim) 
                tracked.RemoveFromFaction(SkyrimNet_SexLab_Faction_Victim) 
            endif 
            SNSL_JArray.eraseIndex(victim_faction_forms, t)
        endif
        t -= 1
    endwhile

    ; Apply faction to current actors and track new victims.
    num_victims = 0 
    int i = 0 
    while i < num_actors 
        Actor akActor = positions[i] 
        if akActor != None 
            DbgMsg("ReconcileVictimFactions", "thread.IsVictim "+akActor.GetDisplayName())
            if thread.IsVictim(akActor) 
                num_victims += 1 
                akActor.AddToFaction(SkyrimNet_SexLab_Faction_Victim) 
                ; Rank 1 = victim alone in the scene (solo forced masturbation), 0 = victim with others.
                ; SEXLAB_STOP is eligible at rank != 0: nobody else is there to stop a solo scene.
                if num_actors == 1
                    akActor.SetFactionRank(SkyrimNet_SexLab_Faction_Victim, 1)
                else
                    akActor.SetFactionRank(SkyrimNet_SexLab_Faction_Victim, 0)
                endif
                if SNSL_JArray.findForm(victim_faction_forms, akActor) < 0
                    SNSL_JArray.addForm(victim_faction_forms, akActor)
                endif
            else 
                if akActor.IsInFaction(SkyrimNet_SexLab_Faction_Victim) 
                    akActor.RemoveFromFaction(SkyrimNet_SexLab_Faction_Victim) 
                endif 
            endif 
        endif 
        i += 1 
    endwhile 
    DbgEnd("ReconcileVictimFactions")
EndFunction 

; Teardown only — reset/release all state except sid and is_generic.
; AlignActors must not tear down; only Release owns resource cleanup.
Function Release()
    DbgEnter("Release")
    engine_ended = false
    SkyrimNet_SexLab_Decorators.Threads_Remove(sid)
    UnregisterForUpdate()
    ClearStyleLevel()
    seeded_registry = ""
    position_override = true
    seed_first_animation = false
    pending_animation_change = false
    animation_change_from = ""
    animation_change_by = ""
    animation_change_style_from = ""
    pending_stage_restart = false
    SLA_ReliefBegin()
    orgasm_window_open = false
    orgasm_hook_open = false
    scene_paused = false
    Ending_Reset()
    orgasm_window_started_at = 0.0
    int i = 0
    int num_actors = 0
    if thread != None
        num_actors = thread.positions.length
    endif
    while i < num_actors
        Actor akActor = thread.positions[i]
        if akActor != None
            if akActor.IsInFaction(SkyrimNet_SexLab_Faction_Victim)
                akActor.RemoveFromFaction(SkyrimNet_SexLab_Faction_Victim)
            endif 
            StorageUtil.UnsetIntValue(akActor, storage_obj_key)
            StorageUtil.UnsetIntValue(akActor, storage_total_orgasms_key)
            StorageUtil.UnsetIntValue(akActor, storage_orgasm_narrated_key)
            ClearPersistedPosition(akActor)
        endif
        if position_objs && i < position_objs.length && position_objs[i] > 0
            int speaking_obj = SNSL_JMap.getObj(position_objs[i], "speaking_modifiers")
            if speaking_obj > 0
                SNSL_JValue.release(speaking_obj)
            endif
            SNSL_JMap.clear(position_objs[i])
        endif
        i += 1
    endwhile
    ; Clear the victim faction from every tracked grant (covers actors who left the
    ; scene and so are no longer in thread.positions), then empty the tracker.
    if victim_faction_forms > 0 && SNSL_JValue.isExists(victim_faction_forms)
        int vf = SNSL_JArray.count(victim_faction_forms) - 1
        while 0 <= vf
            Actor va = SNSL_JArray.getForm(victim_faction_forms, vf) as Actor
            if va != None && va.IsInFaction(SkyrimNet_SexLab_Faction_Victim)
                va.RemoveFromFaction(SkyrimNet_SexLab_Faction_Victim)
            endif
            vf -= 1
        endwhile
        SNSL_JArray.clear(victim_faction_forms)
    endif
    ; Also clear leftover position_objs slots beyond current thread size
    if position_objs
        while i < position_objs.length
            if position_objs[i] > 0
                int speaking_obj = SNSL_JMap.getObj(position_objs[i], "speaking_modifiers")
                if speaking_obj > 0
                    SNSL_JValue.release(speaking_obj)
                endif
                SNSL_JMap.clear(position_objs[i])
            endif
            i += 1
        endwhile
    endif
    ; Clear pending orgasm messages so a reused pool scene never inherits stale
    ; entries (OrgasmCombined only writes a slot when orgasm_messages[i] == "").
    ClearOrgasmStash()
    orgasm_window_open = false
    orgasm_hook_open = false
    scene_paused = false
    Ending_Reset()
    orgasm_window_started_at = 0.0
    animating_started_at = 0.0

    ; A reused pool scene must not apply the previous cast's per-registry edits or played list.
    if user_anim_defaults > 0 && SNSL_JValue.isExists(user_anim_defaults)
        SNSL_JMap.clear(user_anim_defaults)
    endif
    played_registries_count = 0
    chain_count = 0
    chain_pos = -1
    chain_switch_pos = -1
    chain_next_pos = -1
    last_stage_mode = 0

    sender = None 
    receiver = None 
    initiator = None
    tracking = False
    scene_creator_menu_called = False
    start_tags = ""
    start_suppress = ""
    Back_Clear()

    if thread_obj > 0 && SNSL_JValue.isExists(thread_obj)
        ; clear detaches the retained actors_objs; ResetActorsObjs frees it and attaches a fresh one.
        SNSL_JMap.clear(thread_obj)
        ResetActorsObjs(0)
    endif

    if thread != None
        ; Always clear thread_scene[tid], including generic — otherwise a reused
        ; generic leaves a stale tid→generic map until a later mismatch force-Release.
        manager.UnsetThread_scene(thread.tid)
        thread = None 
    else 
        Trace("Release","Thread is None, continuing cleanup") 
    endif 
    ; parent resets interface fields except sid; is_generic is intentionally preserved
    parent.Release()
    DbgEnd("Release")
EndFunction

Function EnsureActorArraysLargeEnough(int size)
    DbgEnter("EnsureActorArraysLargeEnough", "size:"+size)
    ; Resize only when too small (orgasm_messages must also be present -- save/load or older code
    ; can restore position_objs while orgasm_messages stays None, leaving Combined crashing). Do
    ; NOT early-return past the per-slot isExists loop below just because both arrays are already
    ; the right length: the JSON store invalidates every SNSL handle held in a Papyrus member
    ; variable on every save load (JsonStore.h OnNewSession), so a same-length position_objs loaded
    ; from a save is full of dead handles that must be recreated here, not skipped. See
    ; KNOWLEDGEBASE "JSON store handles die on every save load".
    if !position_objs || !orgasm_messages || size > position_objs.length || size > orgasm_messages.length
        position_objs = EnsureIntsLargeEnough(position_objs, size, 0 )
        orgasm_messages = EnsureStringsLargeEnough(orgasm_messages, size, "")
    endif
    if !orgasm_kinds || size > orgasm_kinds.length
        orgasm_kinds = EnsureIntsLargeEnough(orgasm_kinds, size, 0)
    endif
    int i = 0
    while i < size
        ; position_objs[i] is a retained root and the only live copy of the slot's metadata.
        ; It is never attached anywhere by reference: RelinkActorsObjs gives actors_objs a
        ; deep-copy snapshot of it, so all reads/writes must go through position_objs.
        if position_objs[i] < 1 || !SNSL_JValue.isExists(position_objs[i])
            if position_objs[i] > 0 && thread != None && status == STATUS_ACTIVE
                ; Diagnostic: a live scene's slot should only die across a save load.
                Trace("EnsureActorArraysLargeEnough", "recreating dead slot "+i+" old handle:"+position_objs[i])
            endif
            position_objs[i] = SNSL_JMap.object()
            SNSL_JValue.retain(position_objs[i])
            ; Prompts call contains(speaker.speaking_modifiers, ...), which errors on a missing key.
            ; RestorePosition bails for actors without a persisted tid, so seed an empty array first.
            SetSpeakingObj(i, "")
            ; After a load: restore before anything (SeedOverlayFromAnimDb, SetPosition) reads it.
            if thread != None && i < thread.positions.length
                RestorePosition(i, thread.positions[i])
                ApplySexLabVoice(i)
            endif
        endif
        i += 1
    endwhile
    DbgEnd("EnsureActorArraysLargeEnough")
EndFunction

; Frees actors_objs and attaches a fresh array of `size` under thread_obj.actors.
; Attach BEFORE retain (see SetSpeakingObj for why): a fresh, unretained array attaches by
; reference; retaining first would make setObj deep-copy it instead.
Function ResetActorsObjs(int size)
    if actors_objs > 0 && SNSL_JValue.isExists(actors_objs)
        SNSL_JValue.release(actors_objs)
    endif
    actors_objs = SNSL_JArray.objectWithSize(size)
    SNSL_JMap.setObj(thread_obj, "actors", actors_objs)
    SNSL_JValue.retain(actors_objs)
EndFunction

; Refreshes thread_obj.actors from position_objs. Each setObj stores a deep-copy snapshot
; (position_objs are retained roots) and frees the previous one, so call this after the
; last position_objs write and before thread_obj is dumped.
Function RelinkActorsObjs(int size)
    int i = 0
    while i < size && i < position_objs.length
        SNSL_JArray.setObj(actors_objs, i, position_objs[i])
        i += 1
    endwhile
EndFunction

; ----------------------------------------
; Animation change: locks (speaking/orgasm/dressed) only hold within one animation. Switching to
; a different animation drops them and reloads that animation's defaults.
; -----------------------------------------
String seeded_registry = ""   ; registry whose defaults position_objs currently reflect
; Scene Creator "override animation settings". Off: the WebUI's per-actor dressed/orgasm/speaking
; values are ignored and every animation, including the first, uses its own defaults.
bool position_override = true
; Set by Setup() when position_override is off, so SyncAnimationDefaults seeds the first
; registry instead of only recording it.
bool seed_first_animation = false

; Set when an animation change was detected and not yet narrated. StageStart consumes it and
; sends optional DirectNarration "Scene changes to '<new stage description>'".
bool pending_animation_change = false
String animation_change_from = ""
; Description Editor switch: the subject pulldown's name. The narration becomes
; "<name> <style> changes to <new stage description>".
String animation_change_by = ""
; Style a Description Editor pick also changed from: its line merges into the switch narration.
String animation_change_style_from = ""
; 1.6x animation switch while SexLab is Advancing (SetAnimation clamped the stage): restart at the next StageStart.
bool pending_stage_restart = false

; Call from anywhere that may observe a changed thread.animation outside StageStart (poll, hooks,
; menus). Reloads the new animation's defaults now, and queues StageStart through a mod event
; (asynchronous: this can run inside RefreshThreadObj, mid-push, where narrating directly would be
; wrong). StageStart itself calls SyncAnimationDefaults directly.
Function CheckAnimationChange()
    String from_desc = description_last
    if SyncAnimationDefaults()
        if !ApplyRestartStageOnAnimationChange(from_desc)
            QueueAnimationChangeStage(from_desc)
        endif
        Engine_SetSkills()
        Engine_SetStage()
    endif
EndFunction

; SexLab 1.6x SetAnimation keeps the current stage; a new animation starts at stage 1. P+ switches go
; through ResetScene, which already starts at the root. True when GoToStage(1) was issued or deferred.
bool Function ApplyRestartStageOnAnimationChange(String from_desc)
    if IsSexLabPPlus() || thread == None || ending_done || thread.Stage <= 1
        return false
    endif
    pending_animation_change = true
    animation_change_from = from_desc
    if (thread as sslThreadModel).GetState() == "animating"
        Trace("RestartStageOnAnimationChange", "animation change: stage "+thread.Stage+" -> 1")
        ; Not a "stage went backwards" in TraceStageState, and no stage-pair transition lookup.
        stage_last = 0
        thread.GoToStage(1)
        return true
    endif
    Trace("RestartStageOnAnimationChange", "defer stage "+thread.Stage+" -> 1 state:"+(thread as sslThreadModel).GetState())
    pending_stage_restart = true
    return true
EndFunction

; Called every few seconds by Scene_Manager's poll (OnUpdate). SexLab's SetAnimation sends no
; event (SL Tools' animation list uses it), so polling is the only reliable detection. Returns
; True while this scene is animating, so the manager knows to keep polling.
bool Function PollAnimationChange()
    if thread == None || (thread as sslThreadModel).GetState() != "animating"
        return false
    endif
    ; CheckAnimationChange (in RefreshThreadObj), and keeps sexlab_get_threads current between
    ; events (orgasm counts, strapons, WebUI edits).
    PushThread()
    SilenceTick()
    return true
EndFunction

; Silence nudge (every animation poll): an actor of an active scene keeps talking once SkyrimNet has
; been quiet for sexlab.narration.silence_seconds. Skipped while a start / stage / orgasm / ending
; narration is pending, below Direct stage narration, or for an NPC-only scene out of the player's sight.
Function SilenceTick()
    if status != STATUS_ACTIVE || stage_starting || gate_holding || ending_done || OrgasmDNRecent()
        return
    endif
    if NarrationLevel("sexlab.narration.stage_level") < 3
        return
    endif
    if !has_player && !PlayerSeesScene()
        return
    endif
    SilenceNudge_IfQuiet()
EndFunction

; Sends the nudge when SilenceAllows; the speaker rotates over the non-player positions.
Function SilenceNudge_IfQuiet()
    if thread == None
        return
    endif
    float silence = SkyrimNetApi.GetConfigFloat("Plugin_SkyrimNet_SexLab", "sexlab.narration.silence_seconds", 8.0)
    if silence <= 0.0
        return
    endif
    Actor[] positions = thread.Positions
    int n = positions.length
    if n == 0
        return
    endif
    Actor player = Game.GetPlayer()
    Actor speaker = None
    int speaker_idx = 0
    int tries = 0
    while tries < n && speaker == None
        int idx = (silence_turn + tries) % n
        if positions[idx] != None && positions[idx] != player
            speaker = positions[idx]
            speaker_idx = idx
        endif
        tries += 1
    endwhile
    if speaker == None
        return
    endif
    if !SilenceAllows(speaker, silence)
        return
    endif
    silence_turn = speaker_idx + 1
    SilenceNudge(speaker, FirstOtherPosition(speaker))
EndFunction

Function QueueAnimationChangeStage(String from_desc)
    pending_animation_change = true
    animation_change_from = from_desc
    int handle = ModEvent.Create("SkyrimNet_SexLab_AnimationChanged")
    if handle
        ModEvent.PushInt(handle, thread.tid)
        ModEvent.Send(handle)
    endif
EndFunction

; Records reg as the seeded animation; a new one adds a play to its AnimDB count (WebUI "freq").
Function SeedRegistry(String reg)
    if reg != "" && reg != seeded_registry
        SkyrimNet_SexLab_AnimDb.AnimDb_RecordPlay(reg)
    endif
    seeded_registry = reg
EndFunction

; Reloads the new animation's defaults if thread.animation changed since the last call. Returns
; True on a change. The first registry of a scene is only recorded, so Setup's (Scene Creator)
; choices stand for the starting animation.
bool Function SyncAnimationDefaults()
    if thread == None || thread.animation == None
        return false
    endif
    String reg = thread.animation.Registry
    if reg == seeded_registry
        return false
    endif
    bool first = seeded_registry == ""
    SeedRegistry(reg)
    if first && !seed_first_animation
        return false
    endif
    seed_first_animation = false
    Trace("SyncAnimationDefaults", "animation "+reg+" first:"+first+", reloading its defaults")
    ReloadAnimationDefaults()
    ; The first animation is not a change: nothing to narrate.
    return !first
EndFunction

; Drops every position lock and reapplies the current animation's defaults to the actors.
; undress_only (animation changes): dressing only goes toward undressed -- an actor the new animation
; wants dressed but who is already undressed stays undressed (flag rewritten to match).
Function ReloadAnimationDefaults(bool undress_only = true)
    if thread == None || thread.animation == None
        return
    endif
    ClearPositionLocks()
    SeedOverlayFromAnimDb()
    ; SeedOverlayFromAnimDb only sets the dressed flag; make the actors match it.
    Actor[] positions = thread.positions
    int i = 0
    while positions && i < positions.length && i < position_objs.length
        if positions[i] && position_objs[i] > 0
            bool want_dressed = SNSL_JMap.getInt(position_objs[i], "dressed", 0) == 1
            if want_dressed && undress_only && StorageUtil.HasIntValue(positions[i], storage_undressed_key)
                SNSL_JMap.setInt(position_objs[i], "dressed", 0)
            else
                ApplyDressedToActor(positions[i], want_dressed)
            endif
        endif
        i += 1
    endwhile
    PersistPositions()
EndFunction

; Strips or re-dresses akActor to match a dressed flag. Uses the thread's own tracked strip state
; (sslActorAlias.Strip/UnStrip), not main.Store/UnStoreStrippedItems -- that cache is only ever
; populated by the standalone Outfit_Dress/Outfit_Undress actions, never by the scene's own
; automatic per-thread stripping. See KNOWLEDGEBASE "Description Editor dressed toggle used wrong
; strip API (2026-09-22)".
Function ApplyDressedToActor(Actor akActor, Bool clothed)
    if thread == None || akActor == None
        return
    endif
    sslActorAlias slot = thread.ActorAlias(akActor)
    if slot
        Trace("ApplyDressedToActor", akActor.GetDisplayName()+" clothed:"+clothed+" stage:"+thread.Stage)
        if clothed
            slot.UnStrip()
        else
            ; SetNoStripping left an all-false StripOverride; replace it with SexLab's normal strip
            ; set (OverrideStrip can't clear it -- length must be 33).
            Bool is_female = akActor.GetLeveledActorBase().GetSex() == 1
            Bool[] strip = thread.Config.GetStrip(is_female, thread.UseLimitedStrip(), thread.IsAggressive, thread.IsVictim(akActor))
            ; P+ GetStrip (BitsToBool) returns 32 entries when the weapon bit is off; OverrideStrip ignores
            ; anything but 33. The 33rd entry is the weapon: false.
            if strip.length == 32
                strip = Utility.ResizeBoolArray(strip, 33, false)
            endif
            slot.OverrideStrip(strip)
            slot.Strip()
        endif
        SetUndressedFlag(akActor, !clothed)
    endif
EndFunction

; In-scene strip state for the WebUI TargetMenu/Scene dress|undress eligibilityRules
; (HasIntValue). Separate from position_objs "dressed", which TargetMenu dress/undress must not
; touch. Set by Setup (SexLab's own start strip) and ApplyDressedToActor; cleared at scene end.
String storage_undressed_key = "skyrimnet_sexlab_scene_undressed"

Function SetUndressedFlag(Actor akActor, Bool undressed)
    if akActor == None
        return
    endif
    if undressed
        StorageUtil.SetIntValue(akActor, storage_undressed_key, 1)
    else
        StorageUtil.UnsetIntValue(akActor, storage_undressed_key)
    endif
EndFunction

; For callers that already applied the user's choices for the new animation (Description Editor
; commit): record it without reseeding, but still narrate the change like a stage start.
Function NoteSeededRegistry(String reg)
    bool changed = seeded_registry != "" && reg != seeded_registry
    SeedRegistry(reg)
    if changed
        if !ApplyRestartStageOnAnimationChange(description_last)
            QueueAnimationChangeStage(description_last)
        endif
    endif
EndFunction

Function ClearPositionLocks()
    int i = 0
    while position_objs && i < position_objs.length
        if position_objs[i] > 0 && SNSL_JValue.isExists(position_objs[i])
            SNSL_JMap.setInt(position_objs[i], "speaking_locked", 0)
            SNSL_JMap.setInt(position_objs[i], "orgasm_locked", 0)
            SNSL_JMap.setInt(position_objs[i], "dressed_locked", 0)
        endif
        i += 1
    endwhile
EndFunction

; ----------------------------------------
; Per-position settings that survive a save load
;
; position_objs live in the in-memory JSON store and are recreated empty after a load. The
; user-set fields below are mirrored per actor in StorageUtil (saved with the game) and
; restored when EnsureActorArraysLargeEnough recreates a dead slot. The prefix must NOT start with storage_prefix: Initialize's
; ClearAllPrefix(storage_prefix) runs on every load. Handler_DOM reads no_orgasm via
; Scene_Manager.IsNoOrgasmPersisted.
; -----------------------------------------
String persist_prefix = "skyrimnet_sexlab_pos_"

; Call at the end of any function that writes no_orgasm/dressed/deny_orgasm/speaking_modifiers
; or their *_locked flags. Only persists slots whose actor is bound to its position obj, so a
; not-yet-restored slot after a load can't overwrite the saved values with defaults.
Function PersistPositions()
    if thread == None || !position_objs
        return
    endif
    int n = thread.positions.length
    int i = 0
    while i < n && i < position_objs.length
        Actor a = thread.positions[i]
        int obj = position_objs[i]
        if a != None && SNSL_JValue.isExists(obj) && StorageUtil.GetIntValue(a, storage_obj_key, 0) == obj
            StorageUtil.SetIntValue(a, persist_prefix+"tid", thread.tid)
            StorageUtil.SetIntValue(a, persist_prefix+"no_orgasm", SNSL_JMap.getInt(obj, "no_orgasm"))
            StorageUtil.SetIntValue(a, persist_prefix+"deny_orgasm", SNSL_JMap.getInt(obj, "deny_orgasm"))
            StorageUtil.SetStringValue(a, persist_prefix+"deny_by", SNSL_JMap.getStr(obj, "deny_by"))
            StorageUtil.SetIntValue(a, persist_prefix+"dressed", SNSL_JMap.getInt(obj, "dressed"))
            StorageUtil.SetIntValue(a, persist_prefix+"orgasm_locked", SNSL_JMap.getInt(obj, "orgasm_locked"))
            StorageUtil.SetIntValue(a, persist_prefix+"speaking_locked", SNSL_JMap.getInt(obj, "speaking_locked"))
            StorageUtil.SetIntValue(a, persist_prefix+"dressed_locked", SNSL_JMap.getInt(obj, "dressed_locked"))
            StorageUtil.SetStringValue(a, persist_prefix+"speaking", SpeakingCsvFromIndex(i))
        endif
        i += 1
    endwhile
EndFunction

; Restores akActor's persisted settings into position_objs[i] if they belong to this thread.
Function RestorePosition(int i, Actor akActor)
    if thread == None || akActor == None || StorageUtil.GetIntValue(akActor, persist_prefix+"tid", -1) != thread.tid
        return
    endif
    int obj = position_objs[i]
    SNSL_JMap.setInt(obj, "no_orgasm", StorageUtil.GetIntValue(akActor, persist_prefix+"no_orgasm", 0))
    SNSL_JMap.setInt(obj, "deny_orgasm", StorageUtil.GetIntValue(akActor, persist_prefix+"deny_orgasm", 0))
    SNSL_JMap.setStr(obj, "deny_by", StorageUtil.GetStringValue(akActor, persist_prefix+"deny_by", ""))
    SNSL_JMap.setInt(obj, "dressed", StorageUtil.GetIntValue(akActor, persist_prefix+"dressed", 0))
    SNSL_JMap.setInt(obj, "orgasm_locked", StorageUtil.GetIntValue(akActor, persist_prefix+"orgasm_locked", 0))
    SNSL_JMap.setInt(obj, "speaking_locked", StorageUtil.GetIntValue(akActor, persist_prefix+"speaking_locked", 0))
    SNSL_JMap.setInt(obj, "dressed_locked", StorageUtil.GetIntValue(akActor, persist_prefix+"dressed_locked", 0))
    SetSpeakingObj(i, StorageUtil.GetStringValue(akActor, persist_prefix+"speaking", ""))
    Trace("RestorePosition", GetDisplayName(akActor)+" index:"+i+" no_orgasm:"+SNSL_JMap.getInt(obj, "no_orgasm")+" dressed:"+SNSL_JMap.getInt(obj, "dressed"))
EndFunction

Function ClearPersistedPosition(Actor akActor)
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"tid")
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"no_orgasm")
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"deny_orgasm")
    StorageUtil.UnsetStringValue(akActor, persist_prefix+"deny_by")
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"dressed")
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"orgasm_locked")
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"speaking_locked")
    StorageUtil.UnsetIntValue(akActor, persist_prefix+"dressed_locked")
    StorageUtil.UnsetStringValue(akActor, persist_prefix+"speaking")
    SetUndressedFlag(akActor, false)
EndFunction

; ----------------------------------------
; actor_objs Functions 
;
; -----------------------------------------

Function SetPosition(int index, Actor akActor, int no_orgasm, String speaking_modifiers) 
    DbgEnter("SetPosition", "start index:"+index+" akActor:"+GetDisplayName(akActor)+" no_orgasm:"+no_orgasm+" speaking_modifiers:"+speaking_modifiers)
    EnsureActorArraysLargeEnough(index + 1)

    int obj = position_objs[index]
    SNSL_JMap.setInt(obj, "no_orgasm", no_orgasm)
    int speaking_obj = SetSpeakingObj(index, speaking_modifiers)
    SetActor(index, akActor)
    Trace("SetPosition", "end index:"+index+" name: "+akActor.GetDisplayName()+" no_orgasm: "+SNSL_JMap.getInt(obj, "no_orgasm")+" speaking_modifiers: "+SNSL_JValue.dump(speaking_obj))
Endfunction

; Writes the CSV tokens into position_objs[index].speaking_modifiers; returns the JArray.
int Function SetSpeakingObj(int index, String speaking_modifiers)
    int obj = position_objs[index]
    ; Split up speaking modifiers
    String[] strings = StringUtil.Split(speaking_modifiers,",")
    int count = strings.length
    int num_strings = 0
    int i = 0
    while i < count
        if strings[i] != ""
            num_strings += 1
        endif
        i += 1
    endwhile

    int speaking_obj = SNSL_JMap.getObj(obj, "speaking_modifiers")
    if speaking_obj < 1 || SNSL_JArray.count(speaking_obj) != num_strings
        if speaking_obj > 0
            SNSL_JValue.release(speaking_obj)
        endif
        speaking_obj = SNSL_JArray.objectWithSize(num_strings)
        ; Attach BEFORE retain: a freshly-created, unretained array is attached by reference
        ; (fast path). Retaining first would make MapSetObj see it as "unowned but explicitly
        ; retained" and deep-copy it on attach instead -- the string writes below would then land
        ; on the orphaned original, leaving the copy actually embedded in `obj` permanently empty.
        ; This is exactly what silently dropped Scene Creator's speaking modifiers before the
        ; Description Editor ever saw them. See KNOWLEDGEBASE "JSON store handles die on every
        ; save load" for the related class of store-migration bug.
        SNSL_JMap.setObj(obj, "speaking_modifiers",speaking_obj)
        SNSL_JValue.retain(speaking_obj)
    endif
    i = 0
    int w = 0
    while i < count
        if strings[i] != ""
            SNSL_JArray.setStr(speaking_obj, w, strings[i])
            w += 1
        endif
        i += 1
    endwhile
    return speaking_obj
EndFunction

; Push the animation's speaking (as shown in the Description Editor, stage-aware) into the
; live overlay. Positions with a live edit (speaking_locked) are left alone.
Function ApplyAnimDbSpeaking()
    if thread == None || thread.animation == None || !position_objs
        return
    endif
    String[] speaking = animdb.GetSpeakingModifiers(thread)
    int i = 0
    while i < speaking.length && i < position_objs.length
        if position_objs[i] > 0 && SNSL_JMap.getInt(position_objs[i], "speaking_locked", 0) != 1
            SetSpeakingObj(i, speaking[i])
        endif
        i += 1
    endwhile
EndFunction

String Function SpeakingCsvFromIndex(int i)
    String speaking = ""
    if !position_objs || i < 0 || i >= position_objs.length || position_objs[i] < 1
        return speaking
    endif
    int speaking_obj = SNSL_JMap.getObj(position_objs[i], "speaking_modifiers")
    if speaking_obj < 1
        return speaking
    endif
    int sc = SNSL_JArray.count(speaking_obj)
    int si = 0
    while si < sc
        String tok = SNSL_JArray.getStr(speaking_obj, si, "")
        if tok != ""
            if speaking != ""
                speaking += ","
            endif
            speaking += tok
        endif
        si += 1
    endwhile
    return speaking
EndFunction

; SexLab moans only for _pleasure_ / _pain_; every other speaking state (empty, _gagged_,
; _kissing_) is ForceSilent. Call after the speaking overlay is written.
Function ApplySexLabVoice(int i)
    if main == None || !main.voice_follows_speaking || thread == None
        return
    endif
    Actor[] positions = thread.positions
    if !positions || i < 0 || i >= positions.length || positions[i] == None
        return
    endif
    Actor a = positions[i]
    String csv = SpeakingCsvFromIndex(i)
    bool voiced = StringUtil.Find(csv, "_pleasure_") >= 0 || StringUtil.Find(csv, "_pain_") >= 0
    ; Not expected to orgasm: the animation does not arouse them, silent until enjoyment reaches 50.
    int obj = GetObjFromActor(a)
    if voiced && obj > 0 && SNSL_JValue.isExists(obj) && SNSL_JMap.getInt(obj, "orgasm_expected", 1) == 0 && Voice_BelowGate(a)
        voiced = false
    endif
    sslBaseVoice v = thread.GetVoice(a)
    ; Silenced before SexLab picked a voice leaves Voice none; pick one when un-silencing.
    if voiced && v == None && sexlab != None
        v = sexlab.PickVoice(a)
    endif
    thread.SetVoice(a, v, !voiced)
    Trace("ApplySexLabVoice", GetDisplayName(a)+" speaking:"+csv+" voiced:"+voiced)
EndFunction

bool Function Voice_BelowGate(Actor a)
    return SkyrimNet_SexLab_OrgasmEngine.IsManaged(a) && SkyrimNet_SexLab_OrgasmEngine.GetEnjoyment(a) < VOICE_GATE_ENJOYMENT
EndFunction

Function ApplySexLabVoices()
    if thread == None
        return
    endif
    int n = thread.positions.length
    int i = 0
    while i < n
        ApplySexLabVoice(i)
        i += 1
    endwhile
EndFunction

bool Function SetActor(int i, Actor akActor)
    DbgEnter("SetActor", "i:"+i+" "+GetDisplayName(akActor))
    if i < 0
        DbgReturn("SetActor", "False")
        return False
    endif
    if akActor == None 
        DbgReturn("SetActor", "False")
        return False 
    endif
    int obj = position_objs[i]
    ; actors_objs is refreshed by RelinkActorsObjs (AlignActors / RefreshThreadObj), not here.

    ; SetPosition re-runs SetActor on anim change / WebUI / TargetMenu edits. Keep the orgasm counts
    ; when the actor is already bound to this scene (same or moved slot). Read them per actor from
    ; StorageUtil, not the old obj: in a slot swap the other actor may already have overwritten it.
    int total_orgasms = 0
    int orgasm_narrated = 0
    int prev_obj = StorageUtil.GetIntValue(akActor, storage_obj_key, 0)
    if prev_obj > 0 && position_objs.Find(prev_obj) >= 0
        total_orgasms = StorageUtil.GetIntValue(akActor, storage_total_orgasms_key, 0)
        orgasm_narrated = StorageUtil.GetIntValue(akActor, storage_orgasm_narrated_key, 0)
    endif
    StorageUtil.SetIntValue(akActor, storage_obj_key, obj)
    StorageUtil.SetIntValue(akActor, storage_total_orgasms_key, total_orgasms)
    StorageUtil.SetIntValue(akActor, storage_orgasm_narrated_key, orgasm_narrated)
    SNSL_JMap.setStr(obj, "uuid", GetUUID(akActor))
    SNSL_JMap.setStr(obj, "formid", akActor.GetFormID())
    SNSL_JMap.setStr(obj, "name", akActor.GetDisplayName())

    int gender = akActor.GetLeveledActorBase().GetSex() ; actorLib.GetGender(akActor)
    DbgMsg("SetActor", "sexlab.GetGender "+akActor.GetDisplayName())
    int gender_sexlab = SexLabGender(main.sexlab, akActor)
    DbgMsg("SetActor", "sexlab.GetGender returned "+gender_sexlab)
    ; P+ futa: penis on top of the base sex's body.
    bool futa = IsFuta(akActor)
    int has_penis = 0
    if futa || gender != 1 || (gender_sexlab != 1 && gender_sexlab != 3)
        has_penis = 1
    endif
    int has_pussy = 0
    if gender == 1 || gender_sexlab == 1 || gender_sexlab == 3
        has_pussy = 1
    endif

    ; 1.6x GetTrans 0 = female treated as male. P+ GetTrans is configSex-1 (1 for a natural futa), so
    ; there the futa check stands in.
    int is_hermaphrodiate = 0
    if IsSexLabPPlus()
        is_hermaphrodiate = futa as int
    elseif actorLib.GetTrans(akActor) == 0
        is_hermaphrodiate = 1
    endif 


    SNSL_JMap.setInt(obj, "has_penis", has_penis)
    SNSL_JMap.setInt(obj, "has_pussy", has_pussy)
    SNSL_JMap.setInt(obj, "is_hermaphrodiate", is_hermaphrodiate)
    SNSL_JMap.setStr(obj, "creature_description", GetCreatureDescriptions(akActor))

    SNSL_JMap.setStr(obj,"notice_level","nothing")
    if status == STATUS_ACTIVE
        SNSL_JMap.setStr(obj,"notice_level","active")
    endif
    SNSL_JMap.setInt(obj,"total_orgasm",total_orgasms)
    SNSL_JMap.setInt(obj,"orgasm_narrated",orgasm_narrated)
    SNSL_JMap.setInt(obj,"arousal", -1)
    DbgMsg("SetActor", "thread.IsVictim "+akActor.GetDisplayName())
    if thread.IsVictim(akActor)
        SNSL_JMap.setInt(obj, "victim", 1)
        SNSL_JMap.setInt(obj, "assailant", 0)
    elseif num_victims > 0
        SNSL_JMap.setInt(obj, "victim", 0)
        SNSL_JMap.setInt(obj, "assailant", 1)
    else
        SNSL_JMap.setInt(obj, "victim", 0)
        SNSL_JMap.setInt(obj, "assailant", 0)
    endif

    DbgMsg("SetActor", "thread.ActorAlias "+akActor.GetDisplayName())
    ; OrgasmEngine's live enjoyment (0-100); SexLab's is mirrored from it.
    int enjoyment = 0
    if status == STATUS_ACTIVE
        if SkyrimNet_SexLab_OrgasmEngine.IsManaged(akActor)
            enjoyment = SkyrimNet_SexLab_OrgasmEngine.GetEnjoyment(akActor) as int
        else
            sslActorAlias actorAlias = thread.ActorAlias(akActor)
            if actorAlias != None
                enjoyment = actorAlias.GetEnjoyment()
            endif
        endif
    endif
    SNSL_JMap.setInt(obj, "enjoyment", enjoyment)

    if main.handler_dom.IsDOMSlave(akActor)
        SNSL_JMap.setInt(obj, "dom_slave", 1)
        ; The prompts' arousal: DomLevel, the same value as enjoyment. Decorators.cpp overlays the live one.
        SNSL_JMap.setInt(obj, "arousal", enjoyment)
    else
        SNSL_JMap.setInt(obj, "dom_slave", 0)
    endif


    DbgReturn("SetActor", "True")
    return True
EndFunction

String Function GetUUID(Actor akActor)
    if akActor == None
        return ""
    endif
    return UuidToDecimalString(SkyrimNetApi.GetEntityUUID(akActor))
EndFunction

int Function GetObjFromActor(Actor akActor) 
    DbgEnter("GetObjFromActor", "akActor:"+GetDisplayName(akActor))
    int obj = StorageUtil.GetIntValue(akActor, storage_obj_key, 0)
    ; StorageUtil survives a save load but SNSL handles do not: a dead handle here would make
    ; callers read no_orgasm etc. as 0. Fall back to the actor's live position slot.
    if obj > 0 && !SNSL_JValue.isExists(obj)
        obj = 0
        if thread != None && position_objs
            int i = thread.positions.Find(akActor)
            if i >= 0 && i < position_objs.length && SNSL_JValue.isExists(position_objs[i])
                obj = position_objs[i]
            endif
        endif
    endif
    DbgReturn("GetObjFromActor", obj)
    return obj
EndFunction

bool Function UpdateActor(int i , Actor akActor) 
    DbgEnter("UpdateActor", "i:"+i+" akActor:"+GetDisplayName(akActor))
    bool changed = False 
    int obj = position_objs[i]
    ; Slot changed if this actor is not bound to this position's metadata obj
    ; Raw StorageUtil value, not GetObjFromActor: its dead-handle fallback would hide a stale
    ; binding that must still count as a mismatch so SetActor re-derives this slot.
    if StorageUtil.GetIntValue(akActor, storage_obj_key, 0) != position_objs[i]
        SetActor(i, akActor)
        changed = True
        int total_orgasms = StorageUtil.GetIntValue(akActor, storage_total_orgasms_key, 0) 
        SetTotalOrgasms(akActor, total_orgasms)
        obj = position_objs[i]
    elseif status == STATUS_ACTIVE && obj > 0
        SNSL_JMap.setStr(obj, "notice_level", "active")
    endif
    int wearing_strapon = 0
    if thread.IsUsingStrapon(akActor)
        wearing_strapon = 1
    endif
    if obj > 0
        SNSL_JMap.setInt(obj, "wearing_strapon", wearing_strapon)
    endif

    DbgReturn("UpdateActor", "changed")
    return changed 
EndFunction 

Function AlignActors() 
    DbgEnter("AlignActors")
    DbgMsg("AlignActors", "thread.positions.length")
    int size = thread.positions.length 
    EnsureActorArraysLargeEnough(size) 
    int i = 0 
    bool changed = False 
    if size != SNSL_JArray.count(actors_objs)
        ResetActorsObjs(size)
        changed = True
    endif
    while i < size
        if UpdateActor(i, thread.positions[i])
            changed = True
        endif
        i += 1
    endwhile
    RelinkActorsObjs(size)
    ; Do not tear down leftover slots here — only Release owns teardown.

    ; Positions may have changed; reconcile victim faction so departed actors are cleared.
    ReconcileVictimFactions()

    if changed 
        SetNames()
    endif 
    DbgEnd("AlignActors")
EndFunction 

; ------------------------------------
; Get Names 
; ------------------------------------

Function SetNames() 
    DbgEnter("SetNames")
    DbgMsg("SetNames", "thread.positions")
    actor_names = JoinActors(thread.positions)
    victim_names = GetNames("victim")
    assailant_names = GetNames("assailant")
    hermaphrodiate_names = GetNames("is_hermaphrodiate") 
    strapon_names = GetNames("wearing_strapon")
    DbgEnd("SetNames")
EndFunction 

; How many positions have key_ == 1 in their position obj ("victim", "assailant").
int Function CountKey(String key_)
    if thread == None || !thread.positions
        return 0
    endif
    int n = thread.positions.length
    if n > position_objs.length
        n = position_objs.length
    endif
    int matched = 0
    int i = 0
    while i < n
        if SNSL_JMap.getInt(position_objs[i], key_, 0) == 1
            matched += 1
        endif
        i += 1
    endwhile
    return matched
EndFunction

String Function GetNames(String key_)
    DbgEnter("GetNames", "key_:"+key_)
    String names = ""
    int matched = 0
    int i = 0 
    int num_actors = thread.positions.length
    while i < num_actors
        if SNSL_JMap.getInt(position_objs[i], key_, 0) == 1
            matched += 1
        endif
        i += 1
    endwhile

    i = 0
    int seen = 0
    while i < num_actors
        if SNSL_JMap.getInt(position_objs[i], key_, 0) == 1
            if seen > 0
                if seen + 1 == matched
                    names += " and "
                else
                    names += ", "
                endif
            endif
            names += SNSL_JMap.getStr(position_objs[i], "name")
            seen += 1
        endif 
        i += 1 
    endwhile 
    DbgReturn("GetNames", "names")
    return names 
EndFunction

String Function GetCreatureDescriptions(Actor akActor) 
    DbgEnter("GetCreatureDescriptions", "akActor:"+GetDisplayName(akActor))
    String desc = "" 
    Race r = akActor.GetRace() 
    if sslCreatureAnimationSlots.HasRaceType(r) 
        String name = akActor.GetDisplayName()
        String race_name = r.GetName() 
        desc += name+" is a "+race_name+". "
        int j = JArray.count(main.race_to_description) - 1 
        while 0 <= j 
            int creature = Jarray.getObj(main.race_to_description, j) 
            Race creature_race = JMap.getForm(creature,"form_") as Race 
            if creature_race == r 
                desc += JMap.getStr(creature, "description_")
                j = -1 
            else 
                j -= 1 
            endif 
        endwhile 
    endif 
    DbgReturn("GetCreatureDescriptions", "desc:"+desc)
    return desc 
EndFunction

; --------------------------------------------
; Get Functions 
; --------------------------------------------

int Function GetTotalOrgasms(Actor akActor)
    DbgEnter("GetTotalOrgasms", "akActor:"+GetDisplayName(akActor))
    DbgReturn("GetTotalOrgasms", "StorageUtil.GetIntValue(akActor, storage_total_orgasms_key, 0)")
    return StorageUtil.GetIntValue(akActor, storage_total_orgasms_key, 0)
EndFunction

String Function PossessivePronoun(Actor akActor)
    if akActor != None
        int sex = akActor.GetLeveledActorBase().GetSex()
        if sex == 1
            return "her"
        elseif sex == 0
            return "his"
        endif
    endif
    return "their"
EndFunction

; "A" / "A and B" / "A, B, and C".
String Function JoinNames(String[] names, int count)
    if count <= 0
        return ""
    elseif count == 1
        return names[0]
    elseif count == 2
        return names[0]+" and "+names[1]
    endif
    String s = ""
    int i = 0
    while i < count - 1
        s += names[i]+", "
        i += 1
    endwhile
    return s+"and "+names[count - 1]
EndFunction

; One sentence for a state: "<A> <single> " or "<A and B> <plural> ". Empty when count is 0.
String Function NamesClause(String[] names, int count, String single, String plural)
    if count <= 0
        return ""
    elseif count == 1
        return names[0]+" "+single+" "
    endif
    return JoinNames(names, count)+" "+plural+" "
EndFunction

; Sex is hard work: one sentence per tier of OrgasmEngine stamina regen. >= 90: nothing; 41-89 breathing
; hard; 1-40 tired; 0 to -10 exhausted. Actors in exhausted_actors are "too tired to continue".
String Function FatigueText()
    if thread == None
        return ""
    endif
    int n = thread.positions.length
    String[] gave_out = Utility.CreateStringArray(n)
    String[] breath = Utility.CreateStringArray(n)
    String[] tired = Utility.CreateStringArray(n)
    String[] spent = Utility.CreateStringArray(n)
    int c_gave_out = 0
    int c_breath = 0
    int c_tired = 0
    int c_spent = 0
    int i = 0
    while i < n
        Actor a = thread.positions[i]
        String name = GetDisplayName(a)
        int regen = SkyrimNet_SexLab_OrgasmEngine.GetStaminaRegen(a) as int
        if exhausted_actors && exhausted_actors.Find(a) >= 0
            gave_out[c_gave_out] = name
            c_gave_out += 1
        elseif regen <= 0
            spent[c_spent] = name
            c_spent += 1
        elseif regen <= 40
            tired[c_tired] = name
            c_tired += 1
        elseif regen < 90
            breath[c_breath] = name
            c_breath += 1
        endif
        i += 1
    endwhile
    String msg = NamesClause(gave_out, c_gave_out, "is too tired to continue.", "are too tired to continue.")
    msg += NamesClause(spent, c_spent, "is exhausted.", "are exhausted.")
    msg += NamesClause(tired, c_tired, "is tired.", "are tired.")
    msg += NamesClause(breath, c_breath, "is breathing hard.", "are breathing hard.")
    return msg
EndFunction

Function SetExhausted(Actor[] actors)
    exhausted_actors = actors
EndFunction

; OrgasmEngine's live enjoyment (0-100), or SexLab's for unmanaged actors.
int Function LiveEnjoyment(Actor a)
    if a == None
        return 0
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsManaged(a)
        return SkyrimNet_SexLab_OrgasmEngine.GetEnjoyment(a) as int
    endif
    if thread != None
        sslActorAlias actorAlias = thread.ActorAlias(a)
        if actorAlias != None
            return actorAlias.GetEnjoyment()
        endif
    endif
    return 0
EndFunction

; Enjoyment band for the not-orgasming / denied lead-ins: 0 (<=30), 1 (<=60), 2 (<90), 3 (90+).
int Function EnjoymentBand(int e)
    if e <= 30
        return 0
    elseif e <= 60
        return 1
    elseif e < 90
        return 2
    endif
    return 3
EndFunction

String Function BandLeadIn(int band)
    if band == 1
        return "Though aroused, "
    elseif band == 2
        return "Although close, "
    elseif band == 3
        return "Although on the edge, "
    endif
    return ""
EndFunction

String Function ReplaceAll(String s, String find, String rep)
    if s == "" || find == ""
        return s
    endif
    int flen = StringUtil.GetLength(find)
    String out = ""
    int p = StringUtil.Find(s, find)
    while p >= 0
        out += StringUtil.Substring(s, 0, p) + rep
        s = StringUtil.Substring(s, p + flen)
        p = StringUtil.Find(s, find)
    endwhile
    return out + s
EndFunction

Function SetTotalOrgasms(Actor akActor, int total_orgasms)
    DbgEnter("SetTotalOrgasms", "akActor:"+GetDisplayName(akActor)+" total_orgasms:"+total_orgasms)
    if akActor == None 
        Trace("SetTotalOrgasms","akActor is None")
        DbgReturn("SetTotalOrgasms", "void")
        return 
    endif 
    StorageUtil.SetIntValue(akActor, storage_total_orgasms_key, total_orgasms) 
    int obj = GetObjFromActor(akActor)
    if obj > 0
        SNSL_JMap.setInt(obj, "total_orgasm", total_orgasms)
    endif
    DbgEnd("SetTotalOrgasms")
EndFunction 

; orgasm_kinds: what a stash slot holds. The builder (OrgasmMessagesToNarration) groups by kind.
int Property ORGASM_KIND_NONE = 0 AutoReadOnly    ; empty, or legacy verbatim text
int Property ORGASM_KIND_ORGASM = 1 AutoReadOnly  ; "<names> is/are orgasming."
int Property ORGASM_KIND_AGAIN = 2 AutoReadOnly   ; "<names> is orgasming again." / "are orgasming again."
int Property ORGASM_KIND_FORCED = 3 AutoReadOnly  ; "<names> is/are forced to orgasm by <player>."
int Property ORGASM_KIND_MELT = 4 AutoReadOnly    ; DOM melt: orgasm_messages[i] = text with {n} for the name

; Stashes an orgasm for slot i and updates the actor's orgasm total.
; total_orgasms < 0: +1 from current. total_orgasms >= 0: set absolute (SLSO).
; A melt / forced slot is not downgraded to a plain orgasm by a later stash in the same window.
Function StashOrgasm(int i, Actor akActor, int kind, String text = "", int total_orgasms = -1)
    if akActor == None || i < 0
        return
    endif
    EnsureActorArraysLargeEnough(i + 1)
    if total_orgasms < 0
        SetTotalOrgasms(akActor, GetTotalOrgasms(akActor) + 1)
    else
        SetTotalOrgasms(akActor, total_orgasms)
    endif
    int recorded = GetTotalOrgasms(akActor)
    if kind == ORGASM_KIND_ORGASM && recorded > 1
        kind = ORGASM_KIND_AGAIN
    endif
    int old = orgasm_kinds[i]
    if (old == ORGASM_KIND_MELT || old == ORGASM_KIND_FORCED) && (kind == ORGASM_KIND_ORGASM || kind == ORGASM_KIND_AGAIN)
        kind = old
        text = orgasm_messages[i]
    endif
    if kind != ORGASM_KIND_MELT
        ; Non-empty marker so slot checks (orgasm_messages[i] == "") still see the stash.
        text = GetDisplayName(akActor)+" is orgasming. "
    endif
    orgasm_kinds[i] = kind
    orgasm_messages[i] = text
    orgasm_messages_set = true
    Trace("StashOrgasm", GetDisplayName(akActor)+" slot:"+i+" kind:"+kind+" total:"+recorded+" text:"+text)
EndFunction

Function ClearOrgasmStash()
    if orgasm_messages
        int m = 0
        while m < orgasm_messages.length
            orgasm_messages[m] = ""
            m += 1
        endwhile
    endif
    if orgasm_kinds
        int k = 0
        while k < orgasm_kinds.length
            orgasm_kinds[k] = 0
            k += 1
        endwhile
    endif
    orgasm_prefix = ""
    orgasm_extras = ""
    orgasm_messages_set = false
EndFunction

; DOM melt text -> stash key: drops the manager's ". <name> is orgasming." clause and replaces the
; slave's name with {n}, so slaves with the same melt text merge into one sentence.
String Function MeltKey(Actor akActor, String msg)
    String name = GetDisplayName(akActor)
    int p = StringUtil.Find(msg, name+" is orgasming.")
    if p >= 0
        msg = StringUtil.Substring(msg, 0, p)
    endif
    int len = StringUtil.GetLength(msg)
    while len > 0 && (StringUtil.GetNthChar(msg, len - 1) == " " || StringUtil.GetNthChar(msg, len - 1) == ".")
        len -= 1
    endwhile
    if len <= 0
        return ""
    endif
    return ReplaceAll(StringUtil.Substring(msg, 0, len), name, "{n}")
EndFunction

Function SetThread(sslThreadController _thread) 
    if _thread != None
        DbgEnter("SetThread", "tid:"+_thread.tid)
    else
        DbgEnter("SetThread")
    endif
    thread = _thread
    if _thread != None
        prof_tid = _thread.tid
    else
        prof_tid = -1
    endif
    DbgEnd("SetThread")
EndFunction 
sslThreadController Function GetThread()
    DbgEnter("GetThread")
    if thread == None 
        Trace("GetThread","Thread is None | "+GetString())
    endif 
    DbgReturn("GetThread", "thread")
    return thread
EndFunction

; Prefer Initialize(..., _is_generic=true). This only sets true; never clear is_generic.
Function SetGeneric() 
    is_generic = True 
EndFunction 
bool Function IsGeneric() 
    DbgReturn("IsGeneric", "is_generic")
    return is_generic
EndFunction 

; --------------------------------------------
; Get a Status message for the sl_scene (start, are, finish) 
; --------------------------------------------
String Function GetIntentMessage(int intent_stage = -1) 
    DbgEnter("GetIntentMessage", "intent_stage:"+intent_stage)
    ; Victim scene: who does what to whom ("Bob finishes raping DoDo.", "Bob forces Mary to clean Bob's cock.").
    String victim_text = VictimSentence(intent_stage)
    if victim_text != ""
        DbgReturn("GetIntentMessage", "victim sentence")
        return victim_text
    endif
    String verb = "are"
    if intent_stage == INTENT_STAGE_START 
        verb = "start"
    elseif intent_stage == INTENT_STAGE_END 
        verb = "finish"
    endif
    ; Start / ongoing carry the pace: "Bob and Alice are forcefully ..." (normal: no adverb).
    if intent_stage != INTENT_STAGE_END
        String adverb = GetSpeedAdverb()
        if adverb != ""
            verb += " "+adverb
        endif
    endif
    ; DOM / empty-intent creators must not emit "Nina and Bob finish ."
    String fallback = ""
    ; Empty intent with victims: "Bob finish Camilla." read wrong, so fall through to "Camilla and Bob finish."
    if num_victims > 0 && intent != ""
        fallback = assailant_names+" "+verb+" "+intent+" "+victim_names+"."
        DbgReturn("GetIntentMessage", "with victims")
    else
        if intent != ""
            fallback = actor_names+" "+verb+" "+intent+"."
        else
            fallback = actor_names+" "+verb+"."
        endif
        DbgReturn("GetIntentMessage", "actors only")
    endif
    return fallback
EndFunction 
    
bool Function GetThreadActive() 
    DbgEnter("GetThreadActive")
    if thread == None 
        DbgReturn("GetThreadActive", "false")
        return false 
    endif 
    DbgMsg("GetThreadActive", "thread.GetState()")
    String s = (thread as sslThreadModel).GetState() 
    DbgMsg("GetThreadActive", "thread.GetState() returned "+s)
    if s != "animating" && s != "prepare"
        Trace("GetThreadActive", "thread is not animating or prepare `"+s+"'")
        DbgReturn("GetThreadActive", "false")
        return false 
    endif 
    ; Ghost / stuck slot: state still animating but no actors left
    if !thread.Positions || thread.Positions.length == 0
        Trace("GetThreadActive", "thread has no positions")
        DbgReturn("GetThreadActive", "false")
        return false
    endif
    DbgReturn("GetThreadActive", "true")
    return true
EndFunction

; Listing / occupancy check: like GetThreadActive but also true mid stage-change (Advancing,
; Refresh). Those finish on game time, so they stay stuck while the overlay pauses the game.
; GetThreadActive stays the commit gate.
bool Function GetThreadInScene()
    if thread == None
        return false
    endif
    String s = (thread as sslThreadModel).GetState()
    if s != "animating" && s != "prepare" && s != "advancing" && s != "refresh"
        return false
    endif
    if !thread.Positions || thread.Positions.length == 0
        return false
    endif
    return true
EndFunction

; --------------------------------------------
; OrgasmEngine shell (C++ owns enjoyment + orgasms; see docs/developers/orgasm-engine.md)
; --------------------------------------------

; Per-actor orgasm on/off. SexLab's own trigger is off for the whole thread (DisableAllOrgasms);
; keep SexLab's per-actor flag in step and tell the engine. DOM slaves are DOM-driven: the engine
; raises DOM's arousal and DOM rolls its own orgasm (Handler_DOM, docs/developers/orgasm-engine.md).
Function SetOrgasmDisabled(Actor akActor, bool disabled)
    if akActor == None
        return
    endif
    if thread != None
        thread.DisableOrgasm(akActor, disabled)
    endif
    SkyrimNet_SexLab_OrgasmEngine.SetSceneBlocked(akActor, disabled)
    SkyrimNet_SexLab_OrgasmEngine.SetDomSlave(akActor, main.handler_dom.IsDOMSlave(akActor))
EndFunction

; Registers (or re-syncs) this scene with the engine. Re-entrant: the engine keeps existing actors' state.
Function Engine_BeginScene()
    if thread == None || !thread.Positions
        return
    endif
    ; A StageStart racing AnimationEnd re-began the ended engine scene with the end-of-scene enjoyment (2026-12-06
    ; log: seeds 100 / 93, both orgasmed on the next tick, the DOM slave before SetDomSlave). Setup / Release clear it.
    if engine_ended
        Trace("Engine_BeginScene", "--- skipped: scene ended")
        return
    endif
    ; sexlab.enjoyment.engine_disabled: SexLab's own trigger decides orgasms again.
    thread.DisableAllOrgasms(!SkyrimNet_SexLab_OrgasmEngine.IsEngineDisabled())
    Actor[] positions = thread.Positions
    int n = positions.length
    int[] roles = Utility.CreateIntArray(n)
    float[] seeds = Utility.CreateFloatArray(n)
    bool any_victim = false
    int i = 0
    while i < n
        if positions[i] != None && thread.IsVictim(positions[i])
            any_victim = true
        endif
        i += 1
    endwhile
    i = 0
    while i < n
        Actor a = positions[i]
        if a != None
            if thread.IsVictim(a)
                roles[i] = 2
            elseif any_victim
                roles[i] = 1
            endif
            sslActorAlias actorAlias = thread.ActorAlias(a)
            if actorAlias != None
                seeds[i] = actorAlias.GetEnjoyment() as float
            endif
        endif
        i += 1
    endwhile
    sla_checked = false
    SkyrimNet_SexLab_OrgasmEngine.BeginScene(sid, positions, roles, seeds, has_player)
    i = 0
    while i < n
        Actor a = positions[i]
        if a != None
            int obj = GetObjFromActor(a)
            ; Only the player's deny blocks; not expected (no_orgasm) just stops passive gain (Engine_SetSkills).
            bool blocked = obj > 0 && SNSL_JMap.getInt(obj, "deny_orgasm") == 1
            SkyrimNet_SexLab_OrgasmEngine.SetSceneBlocked(a, blocked)
            Bool domSlave = main.handler_dom.IsDOMSlave(a)
            SkyrimNet_SexLab_OrgasmEngine.SetDomSlave(a, domSlave)
            if domSlave
                main.handler_dom.SeedPunishReasons(a) ; DOM's open reasons in the Punish panel
            endif
            ; SexLab_Aid / SexLab_Scene_Punish eligibility (roles are known now).
            SkyrimNet_SexLab_OrgasmEngine.ActionKeys_Refresh(a)
        endif
        i += 1
    endwhile
    ; Skills first: they set orgasm_expected, which the lead pick reads.
    Engine_SetSkills()
    Ending_RollTarget()
    Engine_SetEndingTarget()
    Engine_SetStage()
EndFunction

; Skill for the current act (by animation tag) and lewd - pure, per actor. Start and animation change only.
Function Engine_SetSkills()
    if thread == None || thread.Animation == None || sexlab == None
        return
    endif
    String skill_name = "Foreplay"
    int act_skill = 0
    if AnimHasTag("Vaginal")
        skill_name = "Vaginal"
        act_skill = 1
    elseif AnimHasTag("Anal")
        skill_name = "Anal"
        act_skill = 2
    elseif AnimHasTag("Oral") || AnimHasTag("Blowjob") || AnimHasTag("Cunnilingus")
        skill_name = "Oral"
        act_skill = 3
    endif
    Actor[] positions = thread.Positions
    ; Solo scenes have no partnered acts: toy anims carry Vaginal / Oral tags (2026-11-19: a solo toy
    ; masturbation set acts vaginal and Sina's first time vaginal).
    bool partnered = positions.length > 1
    if positions.length > 0
        bool act_vaginal = partnered && AnimHasTag("Vaginal")
        bool act_anal = partnered && AnimHasTag("Anal")
        bool act_oral = partnered && (AnimHasTag("Oral") || AnimHasTag("Blowjob"))
        SkyrimNet_SexLab_OrgasmEngine.SetSceneActs(positions[0], act_vaginal, act_anal, act_oral)
        ; DOM slaves: DOM's act flags drive its orgasm rolls (Handler_DOM.SyncSceneActs).
        int k = 0
        while k < positions.length
            if positions[k] != None && main.handler_dom.IsDOMSlave(positions[k])
                main.handler_dom.SyncSceneActs(positions[k], act_vaginal, act_anal, act_oral)
            endif
            k += 1
        endwhile
    endif
    Engine_SetBonusInputs(positions, act_skill)
    ; Not expected to orgasm (AnimDB orgasm_expected 0, or the scene's no_orgasm): no passive gain,
    ; mini-game only. Missing: expected.
    int[] orgasm = animdb.GetOrgasmExpected(thread)
    ; Lover's Ledger first times (Punish / Aid panel parts): vaginal for a female position, anal for the
    ; receiving position (0). LoversLedger.FirstGot (ledger count 0, once seeded from SexLab) while the act is on
    ; means this scene is the first; the flag is sticky in the engine, so a later call after the ledger counts it
    ; does not clear it.
    bool ledger = SkyrimNet_SexLab_LoversLedger.IsInstalled()
    bool vaginal = ledger && partnered && AnimHasTag("Vaginal")
    bool anal = ledger && partnered && AnimHasTag("Anal")
    int i = 0
    while i < positions.length
        Actor a = positions[i]
        if a != None
            if vaginal || anal
                bool first_vaginal = vaginal && a.GetLeveledActorBase().GetSex() == 1 && SkyrimNet_SexLab_LoversLedger.FirstGot(a, "Vaginal")
                bool first_anal = anal && i == 0 && SkyrimNet_SexLab_LoversLedger.FirstGot(a, "Anal")
                if first_vaginal || first_anal
                    SkyrimNet_SexLab_OrgasmEngine.SetFirstTimes(a, first_vaginal, first_anal)
                endif
            endif
            int lewd = sexlab.Stats.GetLewdLevel(a) - sexlab.Stats.GetPureLevel(a)
            SkyrimNet_SexLab_OrgasmEngine.SetActorSkills(a, sexlab.GetSkillLevel(a, skill_name), lewd)
            int obj = GetObjFromActor(a)
            bool expected = !orgasm || orgasm.length <= i || orgasm[i] == 1
            if obj > 0 && SNSL_JMap.getInt(obj, "no_orgasm") == 1
                expected = false
            endif
            ; Clean: no orgasm, no passive gain. Prepare: the preparer only; the prepared keeps passive gain.
            if clean_active
                expected = clean_kind == "prepare" && a == clean_receiver
            endif
            SkyrimNet_SexLab_OrgasmEngine.SetOrgasmExpected(a, expected)
            if obj > 0
                SNSL_JMap.setInt(obj, "orgasm_expected", expected as int)
            endif
            ; DOM slave: an expected position with no Vaginal / Anal / Oral tag still gets a step roll base.
            if main.handler_dom.IsDOMSlave(a)
                main.handler_dom.SetSceneExpected(a, expected)
            endif
        endif
        i += 1
    endwhile
    Engine_SetStageInputs()
EndFunction

; Stage by enjoyment: what the engine's primary pick needs. Engine_BeginScene runs on every StageStart, so position
; swaps and animation changes arrive here; Victim_Poll sends it again after a load.
Function Engine_SetStageInputs()
    if thread == None || thread.Animation == None || sexlab == None
        return
    endif
    Actor[] positions = thread.Positions
    int[] genders = Utility.CreateIntArray(positions.length)
    int i = 0
    while i < positions.length
        genders[i] = SkyrimNet_SexLab_Utilities.SexLabGender(sexlab, positions[i])
        i += 1
    endwhile
    String registry = thread.Animation.Registry
    if stage_inputs_registry != "" && stage_inputs_registry != registry
        StageMode_NewAnimation()
    endif
    ; A chain step, hotkey or SexLab move to another animation: its own intent and clean come back.
    if status == STATUS_ACTIVE
        AnimIntent_OnNewAnimation(registry)
    endif
    stage_inputs_registry = registry
    SkyrimNet_SexLab_OrgasmEngine.SetStageInputs(sid, positions, genders, AnimHasTag("Femdom"), registry)
    if stage_manual
        SkyrimNet_SexLab_OrgasmEngine.DisableStageAdvancePrimaryEnjoyment(sid)
    endif
    Engine_PushIntent()
EndFunction

; SexLab's starting-enjoyment inputs per actor (sslActorAlias StartAnimating): skills of the actor and of
; the partner SexLab bases them on (the player when present, else the next position), and the present
; relationship ranks. Creatures are unskilled (empty arrays). The engine applies SexLab's formula.
Function Engine_SetBonusInputs(Actor[] positions, int act_skill)
    Actor player = Game.GetPlayer()
    float[] unskilled = Utility.CreateFloatArray(0)
    int n = positions.length
    int i = 0
    while i < n
        Actor a = positions[i]
        if a != None
            Actor partner = a
            if a != player && positions.Find(player) >= 0
                partner = player
            elseif n > 1
                partner = positions[(i + 1) % n]
            endif
            float[] own = unskilled
            float[] other = unskilled
            if partner != None && a.HasKeywordString("ActorTypeNPC") && partner.HasKeywordString("ActorTypeNPC")
                own = sexlab.Stats.GetSkillLevels(a)
                other = sexlab.Stats.GetSkillLevels(partner)
            endif
            int low = thread.GetLowestPresentRelationshipRank(a)
            int high = thread.GetHighestPresentRelationshipRank(a)
            SkyrimNet_SexLab_OrgasmEngine.SetBonusInputs(a, own, other, low, high, act_skill)
        endif
        i += 1
    endwhile
EndFunction

Function Engine_SetStage()
    if thread == None || thread.Animation == None
        return
    endif
    ; SexLab's stage term steps on a stage change: not another plugin's doing.
    Mirror_RebaselineAll()
    int count = Engine_StageCount()
    SkyrimNet_SexLab_OrgasmEngine.SetStageTimers(sid, Engine_StageSeconds(), thread.LeadIn)
    ; Thread hooks at SexLab's timing (its own are off with DisableAllOrgasms): OrgasmStart once on
    ; entering the final non-LeadIn stage, OrgasmEnd on leaving it (or at AnimationEnd). DOM makes
    ; its one full roll from this OrgasmStart. P+ sends both itself (climax stages, scene end), and so
    ; does SexLab with the engine disabled (DisableAllOrgasms off).
    bool final_stage = thread.Stage >= count && !thread.LeadIn
    if IsSexLabPPlus() || SkyrimNet_SexLab_OrgasmEngine.IsEngineDisabled()
        ; no synthesized hooks
    elseif final_stage && !orgasm_hook_open
        orgasm_hook_open = true
        Trace("Engine_SetStage", "OrgasmStart hook stage:"+thread.Stage+"/"+count)
        thread.SendThreadEvent("OrgasmStart")
    elseif !final_stage && orgasm_hook_open
        orgasm_hook_open = false
        Trace("Engine_SetStage", "OrgasmEnd hook stage:"+thread.Stage+"/"+count)
        SLA_FlushPending(true)
        thread.SendThreadEvent("OrgasmEnd")
    endif
    SkyrimNet_SexLab_OrgasmEngine.SetStage(sid, thread.Stage, count)
    Engine_PushIntent()
EndFunction

; The HUD's stage row reads the scene's intent (2026-11-18). Sent on every stage and wherever intent changes; the engine
; ignores unchanged text, and a scene it doesn't know yet (Engine_SetStage sends it again).
Function Engine_PushIntent()
    SkyrimNet_SexLab_OrgasmEngine.SetSceneIntent(sid, intent)
EndFunction

; Seconds per stage of the current animation, by sslThreadController.GetTimer's rule (TimedStage is
; Animation.HasTimer(stage)). Empty when SexLab has no timers: the engine uses its fallback rate.
float[] Function Engine_StageSeconds()
    if IsSexLabPPlus()
        PPlus_RefreshPath()
        return SkyrimNet_SexLab_PPlus.StageSeconds(thread as Quest, pplus_path, thread.Timers)
    endif
    sslBaseAnimation anim = thread.Animation
    float[] timers = thread.Timers
    int count = anim.StageCount()
    if count < 1 || timers.length < 1
        return Utility.CreateFloatArray(0)
    endif
    float[] secs = Utility.CreateFloatArray(count)
    int last = timers.length - 1
    int s = 1
    while s <= count
        if anim.HasTimer(s)
            secs[s - 1] = anim.GetTimer(s)
        elseif s < last
            secs[s - 1] = timers[s - 1]
        elseif s >= count || last < 1
            secs[s - 1] = timers[last]
        else
            secs[s - 1] = timers[last - 1]
        endif
        s += 1
    endwhile
    return secs
EndFunction

; Stage count the orgasm engine works with: the animation's stages, or on P+ the projected path's length (equal
; to thread.Stage exactly at a sink).
int Function Engine_StageCount()
    if thread == None
        return 0
    endif
    if IsSexLabPPlus()
        PPlus_RefreshPath()
        return pplus_path.length
    endif
    if thread.Animation == None
        return 0
    endif
    return thread.Animation.StageCount()
EndFunction

; P+: recompute the projected path when the active scene, stage or history length changed.
Function PPlus_RefreshPath()
    String scene_id = SkyrimNet_SexLab_PPlus.ActiveScene(thread as Quest)
    String path_key = scene_id+"|"+SkyrimNet_SexLab_PPlus.ActiveStage(thread as Quest)+"|"+thread.Stage
    if path_key == pplus_path_key && pplus_path
        return
    endif
    pplus_path_key = path_key
    pplus_path = SkyrimNet_SexLab_PPlus.ProjectedPath(thread as Quest)
    Trace("PPlus_RefreshPath", "scene:"+scene_id+" stage:"+thread.Stage+"/"+pplus_path.length+" path:"+pplus_path)
EndFunction

; P+: every hold (pause key, gate, ending, final-stage watch) is one PauseTimer. UpdateTimer sets
; _ForceAdvance there, so a pushed-out timer still advances the stage once it drains. P+'s own scene HUD
; focus calls PauseTimer(false); the 1 s polls call this again to keep a hold. No-op on 1.6x.
Function Timer_SyncHold()
    ; P+ < 2.17 has no PauseTimer (unsupported): no holds there.
    if thread == None || !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        return
    endif
    SkyrimNet_SexLab_PPlus.PauseTimer(thread as Quest, scene_paused || gate_holding || victim_holding || ending_holding || ending_watching || list_holding)
EndFunction

; --------------------------------------------
; Scene ending (sexlab.ending.*). The lead's orgasm target is rolled once per scene; reaching it
; (Orgasm_ApplyGroup) jumps to the final stage. The engine's gate passes just before the final stage
; (Engine_GatePassed: DN now, then straight to the final stage; the engine flashes the bar meanwhile). The
; final stage is then held (UpdateTimer, like the pause key) until the orgasm dialogue has played.
; --------------------------------------------
Function Ending_Reset()
    bool pplus = IsSexLabPPlus()
    bool was_holding = ending_holding || gate_holding || victim_holding || ending_watching || list_holding
    LastStage_Close()
    if !pplus && ending_holding && thread != None && !scene_paused
        thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
    if !pplus && gate_holding && gate_hold_timer && thread != None
        thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
    if !pplus && victim_holding && victim_hold_timer && thread != None
        thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
    victim_holding = false
    victim_hold_timer = false
    victim_hold_expired = false
    victim_hold_held = 0.0
    victim_hold_last = 0.0
    victim_hold_stage = 0
    victim_hold_anim = None
    victim_hold_enjoyment = false
    victim_hold_noprimary = false
    jump_narrate = false
    jump_event_sent = false
    stage_manual = false
    stage_inputs_registry = ""
    gate_holding = false
    gate_hold_timer = false
    gate_hold_started = 0.0
    ending_actor = None
    ending_target = 0
    ending_done = false
    ending_end_state = false
    ending_mid = false
    ending_holding = false
    ending_hold_pending = false
    ending_jump_retried = false
    ending_hold_started = 0.0
    ending_orgasm_at = 0.0
    ending_drained_at = 0.0
    ending_wait_log = ""
    ending_released_drained = false
    ending_response_mark = -1
    ending_hold_stage = 0
    ending_hold_anim = None
    ending_watching = false
    ending_watch_deadline = 0.0
    ending_watch_released = 0.0
    ending_watch_stage = 0
    ending_watch_anim = None
    stage_fold_pending = false
    stage_starting = false
    orgasm_dn_at = 0.0
    pplus_path_key = ""
    pplus_was_sink = false
    pplus_sink_secs = 0.0
    pplus_sink_stage = 0
    pplus_sink_started = 0.0
    pplus_sink_reached_at = 0.0
    pplus_expected_reset = false
    actor_change_pending = false
    actor_change_ended = false
    if pending_commit_obj != 0
        JValue.release(pending_commit_obj)
        pending_commit_obj = 0
    endif
    if pplus && was_holding
        Timer_SyncHold()
    endif
EndFunction

float Function Ending_HoldMax()
    if NarrationLevel("sexlab.narration.orgasm_level") < 3 || !GlobalAIEnabled()
        ; Orgasm narration below Direct, or Global AI off: no orgasm dialogue to hold for.
        return 0.0
    endif
    float hold_max = SkyrimNetApi.GetConfigFloat("Plugin_SkyrimNet_SexLab", "sexlab.ending.dialogue_hold_max", ENDING_HOLD_CAP)
    if hold_max > ENDING_HOLD_CAP
        hold_max = ENDING_HOLD_CAP
    endif
    ; NPC-only scene: half the final-stage hold.
    if thread != None && !thread.HasPlayer
        hold_max = hold_max * 0.5
    endif
    return hold_max
EndFunction

; Lead not expected to orgasm (AnimDB orgasm_expected 0 or no_orgasm) never reaches its target, so
; the ending jump could never fire: prefer the initiator, else the first actor expected to orgasm.
bool Function Ending_IsExpected(Actor a)
    if a == None
        return false
    endif
    int obj = GetObjFromActor(a)
    return obj <= 0 || SNSL_JMap.getInt(obj, "orgasm_expected", 1) == 1
EndFunction

Actor Function Ending_PickLead()
    Actor lead = initiator
    ; A scene with a victim ends on an aggressor: prefer an expected non-victim (the initiator first).
    bool has_victim = false
    Actor first_other = None
    int v = 0
    while v < thread.Positions.length
        Actor a = thread.Positions[v]
        if a != None
            if thread.IsVictim(a)
                has_victim = true
            elseif first_other == None && Ending_IsExpected(a)
                first_other = a
            endif
        endif
        v += 1
    endwhile
    if has_victim
        if lead != None && thread.Positions.Find(lead) >= 0 && !thread.IsVictim(lead) && Ending_IsExpected(lead)
            return lead
        endif
        if first_other != None
            return first_other
        endif
    endif
    if lead != None && thread.Positions.Find(lead) >= 0 && Ending_IsExpected(lead)
        return lead
    endif
    int i = 0
    while i < thread.Positions.length
        if Ending_IsExpected(thread.Positions[i])
            return thread.Positions[i]
        endif
        i += 1
    endwhile
    if lead == None || thread.Positions.Find(lead) < 0
        lead = thread.Positions[0]
    endif
    return lead
EndFunction

Function Ending_RollTarget()
    if thread == None || !thread.Positions
        return
    endif
    if ending_actor != None
        ; Expectations change after the roll (SetPosition no_orgasm, animation change): move the
        ; target to an expected actor while the lead has not orgasmed yet.
        if !ending_done && !Ending_IsExpected(ending_actor) && SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) == 0
            Actor lead = Ending_PickLead()
            if lead != ending_actor && Ending_IsExpected(lead)
                Trace("Ending_RollTarget", "--- lead "+GetDisplayName(ending_actor)+" not expected to orgasm, now "+GetDisplayName(lead)+" target:"+ending_target)
                ending_actor = lead
            endif
        elseif !ending_done && thread.Positions.Find(ending_actor) >= 0 && thread.IsVictim(ending_actor)
            ; A victim scene ends on an aggressor. The lead fell to the victim while no aggressor was expected (the
            ; animation's defaults); an animation change made one expected: the ending moves to them, one more orgasm
            ; than they have. Otherwise the stages follow the aggressor while the end waits on the victim's target.
            Actor lead = Ending_PickLead()
            if lead != None && lead != ending_actor && !thread.IsVictim(lead) && Ending_IsExpected(lead)
                int target = SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(lead) + 1
                Trace("Ending_RollTarget", "--- lead "+GetDisplayName(ending_actor)+" (victim) -> "+GetDisplayName(lead)+" (aggressor now expected) target:"+target)
                ending_actor = lead
                ending_target = target
            endif
        endif
        return
    endif
    ending_actor = Ending_PickLead()
    if ending_actor == None
        return
    endif
    String which = "female"
    int def_hi = 2
    if sexlab != None && SexLabGender(sexlab, ending_actor) == 0
        which = "male"
        def_hi = 1
    endif
    int lo = SkyrimNetApi.GetConfigInt("Plugin_SkyrimNet_SexLab", "sexlab.ending.target_"+which+"_min", 1)
    int hi = SkyrimNetApi.GetConfigInt("Plugin_SkyrimNet_SexLab", "sexlab.ending.target_"+which+"_max", def_hi)
    if lo < 0
        lo = 0
    endif
    if hi < lo
        hi = lo
    endif
    ending_target = Utility.RandomInt(lo, hi)
    Trace("Ending_RollTarget", GetDisplayName(ending_actor)+" ("+which+") target:"+ending_target)
EndFunction

; Stage by enjoyment, victim scene, "Orgasm targets end the scene" off: the stages follow the primary but only the
; lead's target jumps to the final stage (not the primary's orgasm, Stage_PrimaryFinished), so with the targets off
; the scene never reached it: each orgasm reset the bar and the stage fell back (2026-11-14 log: Bob 3 -> 1, twice,
; no end list). There the lead's every orgasm ends the scene, as the primary's does in other scenes.
bool Function Ending_Forced()
    return SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid) && SkyrimNet_SexLab_OrgasmEngine.IsVictimScene(sid)
EndFunction

bool Function Ending_Enabled()
    return SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.ending.enabled", true) || Ending_Forced()
EndFunction

; The lead's target in force: the roll, or 1 when the targets are off and the scene is Ending_Forced (0: off).
int Function Ending_Target()
    if SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.ending.enabled", true)
        return ending_target
    endif
    if Ending_Forced()
        return 1
    endif
    return 0
EndFunction

; The engine's early final roll needs the lead and target (0 once the ending is done or off).
Function Engine_SetEndingTarget()
    int target = Ending_Target()
    if ending_done || ending_actor == None || !Ending_Enabled()
        target = 0
    endif
    SkyrimNet_SexLab_OrgasmEngine.SetEndingTarget(sid, ending_actor, target)
EndFunction

; Victim hold scene, second-to-last stage, and an aggressor (not a victim) is in this orgasm group: the
; group (the engine's final roll included) ends the wait and jumps to the final stage, whatever the target.
bool Function Victim_AggressorFinished(Actor[] actors)
    if ending_done || thread == None || thread.Animation == None || thread.LeadIn || !actors
        return false
    endif
    if !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.ending.enabled", true)
        return false
    endif
    if thread.Stage != Engine_StageCount() - 1 || !SkyrimNet_SexLab_OrgasmEngine.IsVictimHoldScene(sid)
        return false
    endif
    int i = 0
    while i < actors.length
        if actors[i] != None && thread.Positions.Find(actors[i]) >= 0 && !thread.IsVictim(actors[i])
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

; Stage by enjoyment: the primary is in this orgasm group, and the ending has not run yet. Victim scene: never (the
; lead's target opens the end list, Ending_EndReached).
bool Function Stage_PrimaryFinished(Actor[] actors)
    if ending_done || thread == None || thread.Animation == None || thread.LeadIn || !actors
        return false
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsVictimScene(sid)
        return false
    endif
    Actor primary = SkyrimNet_SexLab_OrgasmEngine.GetStagePrimary(sid)
    return primary != None && actors.Find(primary) >= 0
EndFunction

; Ending_Check will jump to the final stage for this group (an aggressor finished the victim hold, or the
; lead at target in the second-to-last stage or later, not yet in the final stage; stage by enjoyment: only the
; primary, from any stage). No side effects.
bool Function Ending_WillJump(Actor[] actors)
    if Stage_PrimaryFinished(actors)
        return thread.Stage < Engine_StageCount()
    endif
    ; Stage by enjoyment: a victim scene's lead at the target (end state) or below it (mid last stage) jumps.
    if SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid)
        if thread == None || thread.Stage >= Engine_StageCount()
            return false
        endif
        return Ending_LeadAtTarget(actors) || Ending_MidReached(actors)
    endif
    if Victim_AggressorFinished(actors)
        return true
    endif
    if ending_done || ending_actor == None || ending_target <= 0 || thread == None || thread.Animation == None || thread.LeadIn
        return false
    endif
    if !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.ending.enabled", true)
        return false
    endif
    if actors.Find(ending_actor) < 0 || SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) < ending_target
        return false
    endif
    int stages = Engine_StageCount()
    return thread.Stage >= stages - 1 && thread.Stage < stages
EndFunction

; Stage by enjoyment, victim scene: the lead (an aggressor, Ending_PickLead) is in this group and reached the target.
; The stages follow the primary (the animation says who is aroused); the scene ends on the lead.
bool Function Ending_EndReached(Actor[] actors)
    if !Ending_LeadInGroup(actors)
        return false
    endif
    int count = SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor)
    if count < Ending_Target()
        Trace("Ending_Check", "victim scene: "+GetDisplayName(ending_actor)+" orgasms:"+count+"/"+Ending_Target())
        return false
    endif
    return true
EndFunction

; Ending_EndReached without its trace (Ending_WillJump: no side effects).
bool Function Ending_LeadAtTarget(Actor[] actors)
    return Ending_LeadInGroup(actors) && SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) >= Ending_Target()
EndFunction

; Stage by enjoyment, victim scene: the lead (an aggressor) is in this group, the ending is on and not done yet.
bool Function Ending_LeadInGroup(Actor[] actors)
    if ending_done || ending_actor == None || Ending_Target() <= 0 || thread == None || thread.Animation == None || thread.LeadIn || !actors
        return false
    endif
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        return false
    endif
    if !SkyrimNet_SexLab_OrgasmEngine.IsVictimScene(sid) || thread.IsVictim(ending_actor)
        return false
    endif
    if !Ending_Enabled()
        return false
    endif
    return actors.Find(ending_actor) >= 0
EndFunction

; Stage by enjoyment, victim scene: the lead orgasmed below the target and the engine ended the stage moves for it
; (NoteLeadMidFinish: IsPrimaryFinished). The scene goes to the final stage, drains, then a new animation.
bool Function Ending_MidReached(Actor[] actors)
    if ending_mid || !Ending_LeadInGroup(actors)
        return false
    endif
    if SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) >= Ending_Target()
        return false
    endif
    return SkyrimNet_SexLab_OrgasmEngine.IsPrimaryFinished(sid)
EndFunction

; The end state: jump to the final stage (Ending_ToFinal; held there) and show the end list; Num 6 / Enter / Space
; picks a line. The engine already holds the stage moves (NoteEndReached, at the orgasm); SetEndHold(true) is a no-op
; then. The list runs until the lead's afterglow drains to 0 at the fixed rate (FinalStageRemaining), at least
; LIST_MIN_SECONDS.
Function Ending_EndState()
    Trace("Ending_EndState", GetDisplayName(ending_actor)+" reached target "+SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor)+"/"+Ending_Target()+" at stage "+thread.Stage+"/"+Engine_StageCount()+", end list")
    ending_mid = false
    ending_end_state = true
    SkyrimNet_SexLab_OrgasmEngine.SetEndHold(sid, true)
    Engine_SetEndingTarget()
    Victim_Release()
    ; Sets ending_done; the final stage's StageStart holds its fresh timer (ending_hold_pending).
    Ending_ToFinal()
    LastStage_Begin()
EndFunction

; After an orgasm group (the engine's group roll already ran, so a lead who joined counts). Victim hold:
; an aggressor in the group in the second-to-last stage jumps to the final stage. Otherwise the lead
; reached the target: final stage + dialogue hold, from the second-to-last stage only. Stage by enjoyment: the
; primary's first orgasm goes to the final stage from any stage, and the lead's target no longer applies.
Function Ending_Check(Actor[] actors)
    if Stage_PrimaryFinished(actors)
        Trace("Ending_Check", "stage by enjoyment: primary orgasmed at stage "+thread.Stage+"/"+Engine_StageCount()+", final stage")
        Victim_Release()
        Ending_ToFinal()
        return
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid)
        if Ending_EndReached(actors)
            Ending_EndState()
        elseif Ending_MidReached(actors)
            ; The engine marked the lead's orgasm below the target (NoteLeadMidFinish): last stage, then a new animation.
            Trace("Ending_Check", "victim scene: "+GetDisplayName(ending_actor)+" orgasms "+SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor)+"/"+ending_target+" at stage "+thread.Stage+"/"+Engine_StageCount()+", last stage then a new animation")
            ending_mid = true
            Victim_Release()
            Ending_ToFinal()
            ; Already on the final stage (a gate's orgasm there): no StageStart follows to begin it.
            if IsFinalStage()
                LastStage_Begin()
            endif
        elseif !ending_end_state && SkyrimNet_SexLab_OrgasmEngine.IsEndHold(sid)
            ; The engine held the stage the moment the lead reached the target; no end state here (ending off, P+ < 2.17).
            Trace("Ending_Check", "engine end hold without an end state: released")
            SkyrimNet_SexLab_OrgasmEngine.SetEndHold(sid, false)
        endif
        return
    endif
    if Victim_AggressorFinished(actors)
        Trace("Ending_Check", "victim hold: aggressor orgasmed at stage "+thread.Stage+"/"+Engine_StageCount()+", final stage")
        Victim_Release()
        Ending_ToFinal()
        return
    endif
    if ending_done || ending_actor == None || ending_target <= 0 || thread == None || thread.Animation == None || thread.LeadIn
        return
    endif
    if !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.ending.enabled", true)
        return
    endif
    if actors.Find(ending_actor) < 0
        return
    endif
    int count = SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor)
    if count < ending_target
        Trace("Ending_Check", GetDisplayName(ending_actor)+" orgasms:"+count+"/"+ending_target)
        return
    endif
    int stages = Engine_StageCount()
    if thread.Stage < stages - 1
        Trace("Ending_Check", GetDisplayName(ending_actor)+" reached target "+count+"/"+ending_target+" at stage "+thread.Stage+"/"+stages+", not second-to-last: no jump")
        return
    endif
    Trace("Ending_Check", GetDisplayName(ending_actor)+" reached target "+count+"/"+ending_target+", final stage")
    Ending_ToFinal()
EndFunction

; Engine gate passed (in the second-to-last stage, early by the measured DN -> voice time; or on
; reaching the final stage first): narrate the passers now as one direct DN and go to the final stage at once,
; never waiting for the voice. Their orgasms follow as a "gate" group (ForceOrgasm only) once their bars fill in
; the final stage. The engine flashes their bars from the pass until 2 s into the voice (GateNarrationSent);
; no voice expected: it isn't told, and the flash ends soon after the orgasm.
; hold_stage: the pass came in the second-to-last stage.
Function Engine_GatePassed(Actor[] actors, bool hold_stage)
    if thread == None || thread.Animation == None || !actors
        return
    endif
    EnsureActorArraysLargeEnough(thread.positions.length)
    Actor first = None
    int i = 0
    while i < actors.length
        Actor a = actors[i]
        int slot = -1
        if a != None
            slot = thread.positions.Find(a)
        endif
        if slot >= 0
            StashOrgasm(slot, a, ORGASM_KIND_ORGASM)
            if first == None
                first = a
            endif
        else
            Trace("Engine_GatePassed", GetDisplayName(a)+" not in thread.positions")
        endif
        i += 1
    endwhile
    if first == None
        return
    endif
    Trace("Engine_GatePassed", "count:"+actors.length+" hold:"+hold_stage+" stage:"+thread.Stage+"/"+Engine_StageCount())
    ; Anything waiting in the orgasm window goes out in this same DN.
    if orgasm_window_open
        UnregisterForUpdate()
        orgasm_window_open = false
        orgasm_window_started_at = 0.0
        if ending_holding
            RegisterForSingleUpdate(1.0)
        endif
    endif
    bool sent = NarrateOrgasmStash(first, FirstOtherPosition(first), force_direct=True)
    int orgasm_level = NarrationLevel("sexlab.narration.orgasm_level")
    bool global_ai = GlobalAIEnabled()
    if orgasm_level >= 3 && global_ai
        if sent
            ; ending_response_mark was taken just before the DN, so a fast voice still counts.
            SkyrimNet_SexLab_OrgasmEngine.GateNarrationSent(sid, ending_response_mark)
        else
            ; NarrateOrgasmStash was busy: the window will flush this force_direct and notify the
            ; engine once it actually goes out (FlushOrgasmWindow).
            gate_pending_notify = true
        endif
    else
        Trace("Engine_GatePassed", "--- no voice expected (orgasm_level:"+orgasm_level+" global_ai:"+global_ai+"), flash ends after the orgasm")
    endif
    if hold_stage
        ; GoToStage below resets the timer: not Victim_Release, whose pull-back could turn the stage on its own.
        Victim_Drop("gate passed")
        Engine_AdvanceToFinal()
    else
        Victim_Release()
        if !ending_done && !thread.LeadIn
            Ending_ToFinal()
        endif
    endif
EndFunction

Function Gate_Release()
    if !gate_holding
        return
    endif
    gate_holding = false
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif gate_hold_timer && thread != None
        ; A save/load mid-hold resets GetCurrentRealTime(): a negative gap would push the timer far
        ; out instead of releasing it; treat it as "no time held" instead.
        float held = Utility.GetCurrentRealTime() - gate_hold_started
        if held < 0.0
            held = 0.0
        endif
        thread.UpdateTimer(held - PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
    gate_hold_timer = false
EndFunction

; Only for a save made mid-hold on an older version (see gate_holding): go on once the wait has run out.
Function Gate_Poll()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.Gate_Poll", prof_tid)
    if !gate_holding
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Timer_SyncHold()
    if scene_paused
        ; Freeze the countdown while paused (the hotkey pause, not a save/load); re-check next tick.
        gate_hold_started += 1.0
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    float held = Utility.GetCurrentRealTime() - gate_hold_started
    float wait_max = SkyrimNetApi.GetConfigFloat("Plugin_SkyrimNet_SexLab", "sexlab.ending.gate_wait_max", 20.0)
    ; held < 0: a save/load reset the real-time clock mid-wait; stop waiting instead of holding for
    ; up to the old gate_hold_started's worth of real seconds.
    if held >= 0.0 && held < wait_max
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Trace("Gate_Poll", "no gate voice after "+held+"s")
    Engine_AdvanceToFinal()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; Victim hold: the second-to-last stage of a victim scene waits for an aggressor's orgasm. Free mini-game:
; Ending_Check jumps on it. Gate scene: the engine runs the gate once an aggressor reaches 100 and
; Engine_GatePassed takes the hold over.
Function Victim_Hold()
    if victim_holding || thread == None
        return
    endif
    victim_holding = true
    victim_hold_expired = false
    victim_hold_held = 0.0
    victim_hold_last = Utility.GetCurrentRealTime()
    victim_hold_stage = thread.Stage
    victim_hold_anim = thread.Animation
    ; The pause key already holds the stage; its resume restores the timer.
    victim_hold_timer = !scene_paused
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif victim_hold_timer
        thread.UpdateTimer(PAUSE_HOLD_SECONDS)
    endif
    Trace("Victim_Hold", "holding stage:"+thread.Stage+"/"+Engine_StageCount()+" by_enjoyment:"+victim_hold_enjoyment+" no_primary:"+victim_hold_noprimary+" gate:"+SkyrimNet_SexLab_OrgasmEngine.IsGateScene(sid))
    ; An open orgasm window keeps its own update; its flush re-registers the poll (FlushOrgasmWindow).
    if !orgasm_window_open
        RegisterForSingleUpdate(1.0)
    endif
EndFunction

; Back to the stage's own timer without the held time: the stage ends at the later of its timer and the hold.
Function Victim_Release()
    if !victim_holding
        return
    endif
    victim_holding = false
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif victim_hold_timer && thread != None
        thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
    victim_hold_timer = false
    LastStage_ClaimHold("victim hold released")
EndFunction

; Adds the play time since the last poll to the hold and returns it. A step is capped at 2 s (polls run every 1 s), so
; a menu pause, during which polls do not run, adds at most that; a negative step (a save/load reset the real-time
; clock) adds nothing.
float Function Victim_HeldTick()
    float now = Utility.GetCurrentRealTime()
    float step = now - victim_hold_last
    victim_hold_last = now
    if step > 2.0
        step = 2.0
    elseif step < 0.0
        step = 0.0
    endif
    victim_hold_held += step
    return victim_hold_held
EndFunction

; The stage moved under the hold (manual advance, animation change): GoToStage already reset its timer.
Function Victim_Drop(String why)
    if !victim_holding
        return
    endif
    Trace("Victim_Drop", "--- "+why+", dropping the victim hold")
    victim_holding = false
    victim_hold_timer = false
    Timer_SyncHold()
    LastStage_ClaimHold("victim hold dropped")
EndFunction

; StageStart: drop a hold the stage moved out from under, and hold the second-to-last stage of a victim
; scene once per (animation, stage). Stepping back before it re-arms the hold, as the engine re-arms its gate.
; Stage by enjoyment: every stage below the final holds, with a fresh clock on each entry. No timers needed, so the
; first stage holds too (SexLab has set its timer before this StageStart, so the hold is not lost).
Function Victim_StageStart()
    if thread == None || thread.Animation == None
        return
    endif
    if victim_holding && (thread.Stage != victim_hold_stage || thread.Animation != victim_hold_anim)
        Victim_Drop("stage changed")
    endif
    if !victim_holding
        ; Victim_Drop leaves both set; a stale enjoyment flag made a cuddle's no-primary hold release into an untimed
        ; stage (2026-11-15 14:38 log, Ace_LapPillow stuck on stage 1 with AutoAdvance off).
        victim_hold_noprimary = false
        victim_hold_enjoyment = false
    endif
    if Clean_AtListStage()
        Clean_Finish("past stage 2")
        return
    endif
    int count = Engine_StageCount()
    ; A clean always holds and steps on its own clock, whatever the engine reports for this stage (2026-11-15 12:46
    ; log: stage 3/5 of a clean got no hold and SexLab moved on after 1.6 s).
    if Clean_Owns()
        NoPrimary_StageStart(count)
        return
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid)
        if !victim_holding && !gate_holding && !ending_done && !thread.LeadIn && count >= 2 && thread.Stage < count
            victim_hold_enjoyment = true
            Victim_Hold()
        endif
        return
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsStageNoPrimary(sid)
        NoPrimary_StageStart(count)
        return
    endif
    if thread.Stage < count - 1
        victim_hold_stage = 0
        victim_hold_anim = None
        return
    endif
    if victim_holding || gate_holding || ending_done || thread.LeadIn || count < 2 || thread.Stage != count - 1
        return
    endif
    if victim_hold_stage == thread.Stage && victim_hold_anim == thread.Animation
        return
    endif
    if !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.ending.enabled", true)
        return
    endif
    if !SkyrimNet_SexLab_OrgasmEngine.IsVictimHoldScene(sid)
        return
    endif
    victim_hold_enjoyment = false
    Victim_Hold()
EndFunction

; No primary (IsStageNoPrimary: a nonsexual scene, nobody expected to orgasm): the engine moves nothing and StallCheck
; skips it, so with SexLab's AutoAdvance off an untimed stage waited for the advance key forever (2026-11-13 log, P+
; kiss stuck on stage 1). Below the final stage: hold, and Victim_Poll forwards at StageHoldCap. Final stage: end the
; animation through Ending_Watch at StageHoldCap. StageHoldCap 0 (stage_hold_max off): SexLab's timers as before.
Function NoPrimary_StageStart(int count)
    if victim_holding || gate_holding || ending_done || ending_holding || ending_watching || thread.LeadIn || count < 2
        return
    endif
    float cap = SkyrimNet_SexLab_OrgasmEngine.StageHoldCap(sid)
    ; A clean holds and steps on its own clock (Victim_Poll), stage hold cap or not.
    if cap <= 0.0 && !Clean_Owns()
        return
    endif
    if thread.Stage < count
        victim_hold_noprimary = true
        Victim_Hold()
        return
    endif
    float now = Utility.GetCurrentRealTime()
    ending_watching = true
    ending_watch_released = now
    ending_watch_deadline = now + cap
    ending_watch_stage = thread.Stage
    ending_watch_anim = thread.Animation
    Timer_SyncHold()
    Trace("NoPrimary_StageStart", "nobody expected to orgasm: final stage "+thread.Stage+"/"+count+", ending in "+cap+"s")
    if !orgasm_window_open
        RegisterForSingleUpdate(1.0)
    endif
EndFunction

; Stage by enjoyment: the engine moves the stage to the primary's band (one edge per call on P+; it sends again until
; the stage arrives). Forward on P+ follows the projected path, so a fork opens no branch menu for the player. The new
; stage's StageStart holds it again.
Function Engine_MoveStage(int stage)
    if thread == None || thread.Animation == None || thread.LeadIn || ending_done || gate_holding
        return
    endif
    if stage == thread.Stage || !SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid)
        return
    endif
    String state_ = (thread as sslThreadModel).GetState()
    if state_ != "animating"
        Trace("Engine_MoveStage", "ignored, thread state '"+state_+"' stage:"+thread.Stage+" want:"+stage)
        return
    endif
    Trace("Engine_MoveStage", "stage "+thread.Stage+" -> "+stage+"/"+Engine_StageCount())
    Victim_Drop("stage follows enjoyment")
    if !IsSexLabPPlus()
        thread.GoToStage(stage)
    elseif stage < thread.Stage
        pplus_expected_reset = true
        thread.GoToStage(thread.Stage - 1)
    else
        Stage_Forward()
    endif
EndFunction

; NPC-only scene with no enjoyment increase (OrgasmEngine StallCheck): end where it is, skipping the gate and final
; stage. The engine sends again a few seconds later if the thread isn't animating yet. AnimationEnd narrates as usual.
Function Engine_EndStalled()
    if thread == None
        return
    endif
    String state_ = (thread as sslThreadModel).GetState()
    if state_ != "animating"
        Trace("Engine_EndStalled", "ignored, thread state '"+state_+"' stage:"+thread.Stage)
        return
    endif
    ; P+ < 2.17: our EndAnimation races P+'s own end into a crash (KNOWLEDGEBASE 2026-11-06). P+ owns the end.
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        Trace("Engine_EndStalled", "P+ older than 2.17: not ending the animation, P+ owns the end")
        return
    endif
    Trace("Engine_EndStalled", "--- no enjoyment increase, ending at stage:"+thread.Stage+"/"+Engine_StageCount())
    Victim_Drop("no enjoyment increase")
    LastStage_Stop()
EndFunction

; One stage forward along the engine's stage count. False at the end of it.
bool Function Stage_Forward()
    int stage = thread.Stage
    if stage >= Engine_StageCount()
        return false
    endif
    if IsSexLabPPlus()
        SkyrimNet_SexLab_PPlus.SkipTo(thread as Quest, pplus_path[stage])
    else
        thread.GoToStage(stage + 1)
    endif
    return true
EndFunction

; Cap: sexlab.ending.victim_hold_max (0 = none). Gate scene: ask the engine for its gate and keep holding
; for the handover (Engine_GatePassed); nobody passing releases a few seconds later.
; Stage by enjoyment: cap StageHoldCap, the gate from the second-to-last stage only, and past the cap the stage
; advances outright (a released timer would wait for the key on an untimed stage with AutoAdvance off).
Function Victim_Poll()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.Victim_Poll", prof_tid)
    if !victim_holding || thread == None
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    if thread.Animation != victim_hold_anim || thread.Stage != victim_hold_stage
        Victim_Drop("stage changed")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Timer_SyncHold()
    if victim_hold_enjoyment
        ; After a load the engine has none of its stage inputs.
        if !SkyrimNet_SexLab_OrgasmEngine.StageInputsKnown(sid)
            Engine_SetStageInputs()
        endif
        if !SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid)
            Trace("Victim_Poll", "stages no longer follow enjoyment, releasing stage:"+thread.Stage)
            victim_hold_enjoyment = false
            victim_hold_noprimary = false
            Victim_Release()
            ; Nobody expected now (a nonsexual animation): a released untimed stage would never move, so let
            ; NoPrimary_StageStart hold it and step at StageHoldCap.
            Victim_StageStart()
            SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
            return
        endif
    elseif victim_hold_noprimary
        if !SkyrimNet_SexLab_OrgasmEngine.StageInputsKnown(sid)
            Engine_SetStageInputs()
        endif
        ; A clean keeps its hold (Victim_StageStart holds it whatever the engine reports).
        if !Clean_Owns() && !SkyrimNet_SexLab_OrgasmEngine.IsStageNoPrimary(sid)
            ; Someone became expected (stages follow them now), or timers took over (manual move, Num 5).
            Trace("Victim_Poll", "no-primary hold no longer applies, releasing stage:"+thread.Stage)
            victim_hold_noprimary = false
            Victim_Release()
            Victim_StageStart()
            SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
            return
        endif
    endif
    if scene_paused
        ; Freeze the countdown while paused (the hotkey pause); re-check next tick.
        victim_hold_last = Utility.GetCurrentRealTime()
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    float cap = SkyrimNetApi.GetConfigFloat("Plugin_SkyrimNet_SexLab", "sexlab.ending.victim_hold_max", 120.0)
    if victim_hold_enjoyment || victim_hold_noprimary
        cap = SkyrimNet_SexLab_OrgasmEngine.StageHoldCap(sid)
    endif
    ; A clean's stages move every clean_stage_secs (stages 1 and 2; the list opens when stage 2's runs out).
    if victim_hold_noprimary && Clean_Owns()
        cap = clean_stage_secs
    endif
    float held = Victim_HeldTick()
    if cap <= 0.0 || held < cap
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    bool ask_gate = !victim_hold_noprimary && (!victim_hold_enjoyment || thread.Stage == Engine_StageCount() - 1)
    if ask_gate && SkyrimNet_SexLab_OrgasmEngine.IsGateScene(sid) && (!victim_hold_expired || held < cap + 3.0)
        if !victim_hold_expired
            victim_hold_expired = true
            Trace("Victim_Poll", "no orgasm after "+held+"s, asking the gate")
            SkyrimNet_SexLab_OrgasmEngine.VictimHoldExpired(sid)
        endif
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    if victim_hold_enjoyment || victim_hold_noprimary
        String state_ = (thread as sslThreadModel).GetState()
        if state_ != "animating"
            RegisterForSingleUpdate(1.0)
        else
            if victim_hold_noprimary && Clean_Owns() && (thread.Stage >= 2 || thread.Stage >= Engine_StageCount() - 1)
                ; Clean / prepare (2026-11-18): stage 1, stage 2, then the list holds stage 2 (also: the next stage is
                ; the orgasm stage).
                victim_hold_noprimary = false
                Victim_Drop("clean: second stage done")
                Clean_Finish("first two stages")
                SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
                return
            endif
            if victim_hold_noprimary
                Trace("Victim_Poll", "no primary: stage "+thread.Stage+"/"+Engine_StageCount()+" held "+held+"s (cap "+cap+"), advancing")
            else
                Trace("Victim_Poll", "no orgasm after "+held+"s, advancing stage:"+thread.Stage)
            endif
            victim_hold_noprimary = false
            Victim_Drop("stage hold cap")
            Stage_Forward()
        endif
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Trace("Victim_Poll", "no aggressor orgasm after "+held+"s, releasing stage:"+thread.Stage)
    Victim_Release()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; A gate pass, an engine jump (Effect_AdvanceToFinal) or an old save's Gate_Poll: release any legacy gate hold and
; go to the final stage (plus the dialogue hold); the engine's rush fires a gate pass's orgasm there.
Function Engine_AdvanceToFinal()
    Gate_Release()
    if thread == None || thread.Animation == None || thread.LeadIn
        return
    endif
    int count = Engine_StageCount()
    Trace("Engine_AdvanceToFinal", "stage:"+thread.Stage+"/"+count)
    if ending_done && thread.Stage >= count
        return
    endif
    Ending_ToFinal()
EndFunction

Function Ending_ToFinal()
    ending_done = true
    ending_jump_retried = false
    ending_orgasm_at = Utility.GetCurrentRealTime()
    ending_drained_at = 0.0
    ending_wait_log = ""
    ending_released_drained = false
    int count = Engine_StageCount()
    if thread.Stage < count
        ending_hold_pending = true
        if IsSexLabPPlus()
            ; GoToStage(count) is one edge on P+: skip straight to this path's sink.
            Trace("Ending_ToFinal", "P+ SkipToSink "+thread.Stage+" -> "+count)
            if !SkyrimNet_SexLab_PPlus.SkipToSink(thread as Quest, pplus_path)
                ending_hold_pending = false
                Ending_Hold()
            endif
        else
            Trace("Ending_ToFinal", "GoToStage "+thread.Stage+" -> "+count)
            thread.GoToStage(count)
        endif
    else
        Ending_Hold()
    endif
EndFunction

; Top of StageStart (1.6x), before the slow bookkeeping: take the final stage's holds at once. Ending_StageStart ran 3 s
; into a 4 s stage on 2026-12-15. The calls there stay for what this skips (another animation, a victim / gate hold).
Function Ending_ClaimFinal()
    if thread == None || IsSexLabPPlus() || thread.Animation == None || thread.LeadIn || pending_animation_change
        return
    endif
    if !ending_hold_pending && !list_holding
        return
    endif
    if victim_holding || gate_holding || thread.Stage < Engine_StageCount()
        return
    endif
    if ending_hold_pending
        Ending_Hold()
    endif
    LastStage_ClaimHold("final stage started")
EndFunction

Function Ending_StageStart()
    ; A new animation on a stage below its last while the ending is done: a final jump (GoToStage) sent during the
    ; animation change was lost. Re-arm, or Victim_StageStart holds nothing and SexLab's timers end the animation.
    if pending_animation_change && ending_done && thread != None && thread.Animation != None && thread.Stage < Engine_StageCount()
        Trace("Ending_StageStart", "--- new animation on stage "+thread.Stage+"/"+Engine_StageCount()+", final jump lost: re-arming the ending")
        ; The new animation reset SexLab's timer: drop the old final-stage holds without a pull-back onto it.
        ending_holding = false
        list_held_timer = false
        Ending_Rearm()
    endif
    ; Same animation, stage below its last while the final jump is pending: a stage-follow GoToStage
    ; (Engine_MoveStage) was still turning when Ending_ToFinal sent GoToStage(count), and its StageStart won
    ; (2026-12-12: B_B_FMastStaff 4 -> 5, jump 5 -> 6 lost, held on 5/6). Send the jump again, once.
    if ending_hold_pending && !ending_jump_retried && !pending_animation_change && !IsSexLabPPlus() && thread != None && thread.Animation != None && !thread.LeadIn && thread.Stage < Engine_StageCount()
        ending_jump_retried = true
        Trace("Ending_StageStart", "--- final jump lost (stage turned under it), GoToStage "+thread.Stage+" -> "+Engine_StageCount())
        thread.GoToStage(Engine_StageCount())
        return
    endif
    Victim_StageStart()
    ; A new animation started while the gate hold was active: the engine already dropped gateAwait /
    ; rushing on this SetStage (stage < stageCount-1), so the old hold is stale. Drop it without
    ; touching this animation's fresh timer or forcing it to its final stage.
    if gate_holding && pending_animation_change
        Trace("Ending_StageStart", "--- animation changed mid gate-hold, dropping the stale hold")
        gate_holding = false
        gate_hold_timer = false
        gate_hold_started = 0.0
    endif
    ; SexLab (or a manual advance) reached the final stage before the gate voice: GoToStage already
    ; reset the held timer; hold the final stage for the dialogue instead.
    if gate_holding && thread != None && thread.Animation != None && thread.Stage >= Engine_StageCount()
        gate_holding = false
        gate_hold_timer = false
        if !ending_done && !thread.LeadIn
            Ending_ToFinal()
            return
        endif
    endif
    if ending_hold_pending && thread != None && thread.Animation != None && thread.Stage >= Engine_StageCount()
        Ending_Hold()
    endif
    ; The hold was applied as the stage turned: SexLab's new stage timer dropped it. Hold this stage too.
    if ending_holding && !scene_paused && thread != None && (thread.Stage != ending_hold_stage || thread.Animation != ending_hold_anim)
        ending_hold_stage = thread.Stage
        ending_hold_anim = thread.Animation
        if IsSexLabPPlus()
            Timer_SyncHold()
        else
            thread.UpdateTimer(PAUSE_HOLD_SECONDS)
        endif
        Trace("Ending_StageStart", "--- stage changed under the ending hold, holding stage:"+thread.Stage)
    endif
    ; Same for the list hold (2026-12-13: the options list was kept at 15:07:01, before stage 5's StageStart; the new
    ; stage's timer ended the scene 7 s later with the list still up, Global AI off so no ending hold). 1.6x only: P+
    ; holds through Timer_SyncHold.
    if list_held_timer && !IsSexLabPPlus() && !scene_paused && !ending_holding && thread != None && (thread.Stage != list_hold_stage || thread.Animation != list_hold_anim)
        list_hold_stage = thread.Stage
        list_hold_anim = thread.Animation
        thread.UpdateTimer(PAUSE_HOLD_SECONDS)
        Trace("Ending_StageStart", "--- stage changed under the list hold, holding stage:"+thread.Stage)
    endif
    LastStage_ClaimHold("stage start")
EndFunction

; The list is held but another hold owned the timer when LastStage_Hold ran (2026-12-13 checkpoint-08 test: the
; victim hold had stage 7, the final jump dropped it, and stage 9's own timer ended the scene under the list). Take
; the timer once no other hold has it. 1.6x only: P+ holds through Timer_SyncHold.
Function LastStage_ClaimHold(String why)
    if !list_holding || list_held_timer || list_phase == 0 || thread == None || IsSexLabPPlus()
        return
    endif
    ; The final stage only: below it a victim / gate hold can start again on the next StageStart.
    if scene_paused || ending_holding || gate_holding || victim_holding || thread.Animation == None || thread.Stage < Engine_StageCount()
        return
    endif
    thread.UpdateTimer(PAUSE_HOLD_SECONDS)
    list_held_timer = true
    list_hold_stage = thread.Stage
    list_hold_anim = thread.Animation
    Trace("LastStage_ClaimHold", "--- "+why+": the list takes the stage hold, stage:"+thread.Stage)
EndFunction

Function Ending_Hold()
    ending_hold_pending = false
    float hold_max = Ending_HoldMax()
    if hold_max <= 0.0 || ending_holding
        return
    endif
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        ; P+ < 2.17: no PauseTimer, so the final stage cannot be held, and ending it ourselves raced P+'s own
        ; end into a crash (KNOWLEDGEBASE). P+ ends the scene on its own timer.
        Trace("Ending_Hold", "P+ older than 2.17: no final-stage hold, P+ ends the scene")
        return
    endif
    ending_holding = true
    ending_hold_started = Utility.GetCurrentRealTime()
    ending_drained_at = 0.0
    ending_wait_log = ""
    ending_released_drained = false
    ending_hold_stage = thread.Stage
    ending_hold_anim = thread.Animation
    ; The pause key already holds the stage; its resume restores the timer.
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif !scene_paused
        thread.UpdateTimer(PAUSE_HOLD_SECONDS)
    endif
    Trace("Ending_Hold", "holding final stage:"+thread.Stage+" max:"+hold_max)
    if !orgasm_window_open
        RegisterForSingleUpdate(1.0)
    endif
EndFunction

; Release 2 s after the final stage's drain reached 0 (FinalStageRemaining; unknown or untimed counts as drained),
; once nothing is in flight: the orgasm window closed, SkyrimNet's speech queue empty and no narration of this mod
; sent-but-unspoken, playing or queued (NarrationIdle). Or at sexlab.ending.dialogue_hold_max (at most
; ENDING_HOLD_CAP). The old "response played" release (ResponseDoneSince) never fired on 2026-11-07 and ignored
; the drain: both holds ran to the max.
Function Ending_Poll()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.Ending_Poll", prof_tid)
    if !ending_holding || thread == None
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Timer_SyncHold()
    float now = Utility.GetCurrentRealTime()
    float held = now - ending_hold_started
    float hold_max = Ending_HoldMax()
    ; held < 0: a save/load reset the real-time clock mid-hold; release instead of holding on.
    bool release = held >= hold_max || held < 0.0
    String why = "max"
    float next_poll = 1.0
    if !release
        float remaining = SkyrimNet_SexLab_OrgasmEngine.FinalStageRemaining(sid)
        if remaining <= 0.0
            if ending_drained_at <= 0.0
                ending_drained_at = now
                Trace("Ending_Poll", "drained after "+held+"s, waiting for quiet")
            endif
            int queue = SkyrimNetApi.GetSpeechQueueSize()
            bool narration_idle = SkyrimNet_SexLab_OrgasmEngine.NarrationIdle()
            float drained = now - ending_drained_at
            if drained >= 2.0 && queue == 0 && narration_idle && !orgasm_window_open
                release = true
                why = "drained"
            else
                next_poll = 0.5
                String wait = "queue:"+queue+" idle:"+narration_idle+" window:"+orgasm_window_open
                if drained >= 2.0 && wait != ending_wait_log
                    ending_wait_log = wait
                    Trace("Ending_Poll", "waiting: drained "+drained+"s "+wait)
                endif
            endif
        endif
    endif
    if !release
        RegisterForSingleUpdate(next_poll)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ending_released_drained = why == "drained"
    ending_holding = false
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        Trace("Ending_Poll", "P+ older than 2.17: released after "+held+"s ("+why+"), P+ ends the scene")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    if IsSexLabPPlus()
        ; P+: never hand the final stage back to its own timer -- at its end P+ checks ThreadWaitsForOrgasm and
        ; restarts the graph. Keep it held (ending_watching) and end the animation at the stage's remaining
        ; time (Ending_Watch): the later of its timer and the response, as on 1.6x.
        float left = SkyrimNet_SexLab_OrgasmEngine.FinalStageRemaining(sid)
        if left < 0.0
            left = 0.0
        endif
        ending_watching = true
        ending_watch_released = now
        ending_watch_deadline = now + left
        ending_watch_stage = thread.Stage
        ending_watch_anim = thread.Animation
        Timer_SyncHold()
        Trace("Ending_Poll", "P+ released final stage after "+held+"s ("+why+"), ending in "+left+"s")
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ; Back to the stage's own timer, without the held time: the final stage ends at the later of its timer
    ; and the response.
    if !scene_paused
        if list_holding
            ; The list owns the ending: it keeps this hold and drops it on close.
            list_held_timer = true
        else
            thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
            thread.ResolveTimers()
        endif
    endif
    Trace("Ending_Poll", "released final stage after "+held+"s ("+why+") list:"+list_holding+" "+Ending_TimerState())
    float remaining = SkyrimNet_SexLab_OrgasmEngine.FinalStageRemaining(sid)
    if remaining < 0.0
        remaining = 0.0
    endif
    ending_watching = true
    ending_watch_released = now
    ending_watch_deadline = now + remaining + ENDING_WATCH_GRACE
    ending_watch_stage = thread.Stage
    ending_watch_anim = thread.Animation
    RegisterForSingleUpdate(1.0)
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; SexLab advances on (AutoAdvance || TimedStage) && StageTimer < now; StageTimer / TimedStage are
; private, so log what is readable.
String Function Ending_TimerState()
    if thread == None || thread.Animation == None
        return "auto:? timed:? menu:"+Utility.IsInMenuMode()
    endif
    if IsSexLabPPlus()
        return "auto:"+thread.AutoAdvance+" fixed:"+SkyrimNet_SexLab_PPlus.ActiveFixedLength(thread as Quest)+" menu:"+Utility.IsInMenuMode()+" state:"+thread.GetState()+" stage:"+thread.Stage+"/"+Engine_StageCount()
    endif
    return "auto:"+thread.AutoAdvance+" timed:"+thread.Animation.HasTimer(thread.Stage)+" menu:"+Utility.IsInMenuMode()+" state:"+thread.GetState()+" stage:"+thread.Stage+"/"+thread.Animation.StageCount()
EndFunction

; Safety net after the final-stage release: the stage should end at its own timer.
Function Ending_Watch()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.Ending_Watch", prof_tid)
    if !ending_watching
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ; The list or the JEV wait owns the ending. Do not EndAnimation while it is active.
    if list_phase != 0
        Timer_SyncHold()
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    if thread == None || thread.Animation == None || thread.Stage != ending_watch_stage || thread.Animation != ending_watch_anim || thread.GetState() != "Animating"
        ending_watching = false
        ending_watch_anim = None
        ; P+: the watch was holding the stage; a manual move releases it.
        Timer_SyncHold()
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Timer_SyncHold()
    float now = Utility.GetCurrentRealTime()
    if scene_paused || now < ending_watch_released
        ; Pause key: the player holds the stage on purpose. now < released: a load reset the clock.
        ending_watch_released = now
        ending_watch_deadline = now + ENDING_WATCH_GRACE
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    if now < ending_watch_deadline
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ending_watching = false
    ending_watch_anim = None
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        Trace("Ending_Watch", "P+ older than 2.17: not ending the animation, P+ owns the end")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    if IsSexLabPPlus()
        Trace("Ending_Watch", "P+ final stage done "+(now - ending_watch_released)+"s after release, ending the animation "+Ending_TimerState())
    else
        Trace("Ending_Watch", "final stage stuck "+(now - ending_watch_released)+"s after release, ending the animation "+Ending_TimerState())
    endif
    thread.EndAnimation()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; --------------------------------------------
; Pause / resume (HUD pause key). StageTimer / TimedStage are private to sslThreadController, so the
; stage is held by pushing its timer far out (UpdateTimer) and released by pulling it back by the
; unpaused remainder; ResolveTimers restores TimedStage = Animation.HasTimer(Stage).
; --------------------------------------------
bool Function IsPaused()
    return scene_paused
EndFunction

Function TogglePause()
    if thread == None || thread.Animation == None
        return
    endif
    scene_paused = !scene_paused
    if scene_paused
        paused_stage = 0
        paused_anim = None
        Pause_Hold()
    elseif IsSexLabPPlus()
        Timer_SyncHold()
        Trace("TogglePause", "P+ resumed stage:"+thread.Stage)
    else
        float held = SexLabUtil.GetCurrentGameRealTime() - pause_started_at
        thread.UpdateTimer(held - PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
        Trace("TogglePause", "resumed stage:"+thread.Stage+" held:"+held)
    endif
    SkyrimNet_SexLab_OrgasmEngine.SetScenePaused(sid, scene_paused)
EndFunction

; The player's stage-mode key (HUD Num 5): stages follow enjoyment ("timer") -> timers running ("pause") -> timers
; paused ("enjoy") -> enjoyment. In the last stage it is pause / play for the timer and the end list only (the afterglow
; keeps draining). Where enjoyment isn't available (the primary has orgasmed, no primary, ending done) it is plain
; pause / play. Auto play's pause key stays TogglePause. Keep in step with Hud.cpp's StageModeLabel and OnAnimKey.
Function StageMode_Cycle()
    if thread == None || thread.Animation == None
        return
    endif
    if LastStage_Active()
        TogglePause()
        return
    endif
    bool can_enjoy = !ending_done && SkyrimNet_SexLab_OrgasmEngine.CanStageAdvancePrimaryEnjoyment(sid)
    if scene_paused
        TogglePause()
        if can_enjoy
            StageMode_Enjoy()
        endif
    elseif can_enjoy && SkyrimNet_SexLab_OrgasmEngine.IsStageAdvancePrimaryEnjoyment(sid)
        StageMode_Timers()
    else
        TogglePause()
    endif
EndFunction

; To timers with no stage move, running. The hold pushed SexLab's timer out; the pull-back leaves out the held time, so
; the stage gets the rest of its own timer instead of moving at once on an expired one. Victim_Drop
; (StageManual_TakeOver) would leave it pushed out: it relies on GoToStage having reset it.
Function StageMode_Timers()
    stage_manual = true
    SkyrimNet_SexLab_OrgasmEngine.DisableStageAdvancePrimaryEnjoyment(sid)
    if victim_hold_enjoyment
        victim_hold_enjoyment = false
        if victim_holding
            victim_holding = false
            if IsSexLabPPlus()
                Timer_SyncHold()
            elseif victim_hold_timer && thread != None
                float held = Victim_HeldTick()
                thread.UpdateTimer(held - PAUSE_HOLD_SECONDS)
                thread.ResolveTimers()
            endif
            victim_hold_timer = false
        endif
    endif
    Trace("StageMode_Timers", "stage:"+thread.Stage+"/"+Engine_StageCount()+", timers running")
EndFunction

Function StageMode_Enjoy()
    stage_manual = false
    SkyrimNet_SexLab_OrgasmEngine.EnableStageAdvancePrimaryEnjoyment(sid)
    Victim_StageStart()
    Trace("StageMode_Enjoy", "stage:"+thread.Stage+"/"+Engine_StageCount())
EndFunction

; A new animation returns to enjoyment and drops a pause. No TogglePause: a new animation resets SexLab's stage timer
; (see Pause_Hold), so its pull-back could land on the fresh timer and end the stage early.
Function StageMode_NewAnimation()
    Trace("StageMode_NewAnimation", "manual:"+stage_manual+" paused:"+scene_paused+" "+stage_inputs_registry+" -> "+thread.Animation.Registry)
    stage_manual = false
    if scene_paused
        scene_paused = false
        paused_stage = 0
        paused_anim = None
        if IsSexLabPPlus()
            Timer_SyncHold()
        endif
        SkyrimNet_SexLab_OrgasmEngine.SetScenePaused(sid, false)
    endif
EndFunction

; Holds the current stage. Once per (animation, stage): a new stage resets SexLab's timer, a
; repeated StageStart for the same stage (animation-change queue) must not stack another hold.
Function Pause_Hold()
    if !scene_paused || thread == None
        return
    endif
    if IsSexLabPPlus()
        ; PauseTimer persists across stages; re-assert it (P+'s HUD focus can clear it).
        Timer_SyncHold()
        return
    endif
    if paused_anim == thread.Animation && paused_stage == thread.Stage
        return
    endif
    paused_anim = thread.Animation
    paused_stage = thread.Stage
    pause_started_at = SexLabUtil.GetCurrentGameRealTime()
    thread.UpdateTimer(PAUSE_HOLD_SECONDS)
    Trace("Pause_Hold", "holding stage:"+thread.Stage)
EndFunction

; SexLab's forced orgasm (cum, sound, SexLabOrgasm, build-up reset). SLSO drops even a forced DoOrgasm
; within 5 s of its LastOrgasm, which its edging HoldOut moves to ~now when enjoyment passes 95: no
; SexLabOrgasm, so mods counting it (Radiant Prostitution) saw 0. SLSO's Orgasm(-2) resets that first.
Function SexLabForceOrgasm(Actor a)
    if thread == None || a == None
        return
    endif
    if Game.GetModByName("SLSO.esp") != 255
        sslActorAlias actorAlias = thread.ActorAlias(a)
        if actorAlias != None && SkyrimNet_SexLab_OrgasmEngine.SLSOForceOrgasm(actorAlias)
            return
        endif
        Trace("SexLabForceOrgasm", GetDisplayName(a)+" SLSO dispatch failed, thread.ForceOrgasm")
    endif
    thread.ForceOrgasm(a)
EndFunction

; Engine -> Effect_OrgasmGroup: everyone who orgasmed together (trigger + group join at 95).
; SexLabForceOrgasm runs SexLab's cum/sound/SexLabOrgasm and resets its build-up for each.
; individual: narrate the group now as one DN; else (safety net / joiners of an external orgasm) or
; while a window is open: stash and let the window flush one DN.
; allower: deny 1 -> 0 -> "<allower> allowed <allowed> to orgasm. " leads the message.
Function Orgasm_ApplyGroup(Actor[] actors, int[] forced, bool individual, String source, Actor allower, Actor allowed, String extras)
    if thread == None || !actors
        Trace("Orgasm_ApplyGroup", "no thread or actors")
        return
    endif
    DbgEnter("Orgasm_ApplyGroup", "count:"+actors.length+" individual:"+individual+" source:"+source+" allower:"+GetDisplayName(allower))
    EnsureActorArraysLargeEnough(thread.positions.length)
    ; This group ends the play (final stage / end list): switch first (2026-11-14), then SexLab's orgasms and the
    ; narration run while the final stage loads. The engine already counted these orgasms, so Ending_Check sees them.
    bool jumped_early = false
    if Ending_WillJump(actors)
        Trace("Orgasm_ApplyGroup", "--- ending jump: final stage before the orgasm effects")
        ; Set before the jump: the final StageStart may run during the loop below. It sends the final stage's
        ; description as an event, then this group's orgasm DN (2026-12-13).
        ; Already on the final stage (a victim aggressor's orgasm there): no StageStart follows.
        if source != "gate" && !IsFinalStage()
            jump_narrate = true
            jump_event_sent = false
        endif
        Ending_Check(actors)
        jumped_early = true
    endif
    ; The loop may yield (ForceOrgasm): a StageStart in between must not narrate half the group.
    if source != "gate"
        orgasm_group_pending = true
    endif
    Actor first = None
    int i = 0
    while i < actors.length
        Actor a = actors[i]
        int slot = -1
        if a != None
            slot = thread.positions.Find(a)
        endif
        if slot >= 0
            ; SexLab's trigger stays disabled (DisableAllOrgasms); we run SexLab's orgasm ourselves. The
            ; thread hooks OrgasmStart / OrgasmEnd follow SexLab's stage timing (Engine_SetStage).
            ; Enjoyment before SexLab's orgasm resets it (SLO relief size).
            bool sla_relief_on = SLA_ReliefActive()
            int sla_enjoyment = 100
            if sla_relief_on
                sslActorAlias actorAlias = thread.ActorAlias(a)
                if actorAlias != None
                    sla_enjoyment = actorAlias.GetEnjoyment()
                endif
            endif
            SexLabForceOrgasm(a)
            Mirror_Rebaseline(a)
            if sla_relief_on
                SLA_EngineOrgasm(a, sla_enjoyment)
            endif
            ; Gate rush: stashed and narrated at the pass (Engine_GatePassed).
            if source != "gate"
                int kind = ORGASM_KIND_ORGASM
                if forced && i < forced.length && forced[i] == 1
                    kind = ORGASM_KIND_FORCED
                endif
                StashOrgasm(slot, a, kind)
            endif
            if first == None
                first = a
            endif
        else
            Trace("Orgasm_ApplyGroup", GetDisplayName(a)+" not in thread.positions")
        endif
        i += 1
    endwhile
    if first == None
        orgasm_group_pending = false
        DbgEnd("Orgasm_ApplyGroup")
        return
    endif
    if source == "gate"
        if !jumped_early
            Ending_Check(actors)
        endif
        DbgEnd("Orgasm_ApplyGroup")
        return
    endif
    if allower != None && allowed != None
        orgasm_prefix = GetDisplayName(allower)+" allowed "+GetDisplayName(allowed)+" to orgasm. "
    endif
    if extras != ""
        if orgasm_extras != ""
            orgasm_extras += " "
        endif
        orgasm_extras += extras
    endif
    ; Final stage: window too, so a near end folds it into the finish DN (OnUpdate). The dialogue hold
    ; (ending_holding) waits on this narration, so it goes out at once there.
    ; An early ending jump (jump_narrate): the final StageStart sends the stage's description as an event (only
    ; when it changed), then this stash as the orgasm DN. When that StageStart already ran, the DN goes out now.
    String fold_reason = ""
    bool jump_now = false
    if jumped_early && jump_event_sent
        ; The final StageStart already sent its event before this stash was ready: the DN goes out now.
        jump_now = true
    elseif jumped_early && jump_narrate
        ; The final StageStart sends its event, then takes this stash (StageStart_HoldStash's fold) as the DN.
        fold_reason = "final stage jump"
    elseif jumped_early
        fold_reason = ""
    elseif stage_starting
        fold_reason = "stage starting"
    else
        float remaining = StageRemaining()
        if remaining >= 0.0 && remaining < GetOrgasmDelay() - 1.0
            fold_reason = "stage ending in "+remaining+"s"
        endif
    endif
    if jump_now
        Trace("Orgasm_ApplyGroup", "--- final stage event already sent: orgasm DN now")
        Actor jump_target = allower
        if jump_target == None || jump_target == first
            jump_target = FirstOtherPosition(first)
        endif
        NarrateOrgasmStash(first, jump_target)
    elseif fold_reason != ""
        ; The next StageStart sends its scene change and this orgasm as one DN (a final stage jump: the change
        ; as an event, then this orgasm as the DN).
        Trace("Orgasm_ApplyGroup", "--- "+fold_reason+": stash folds into the next stage DN")
        stage_fold_pending = true
        ArmOrgasmWindow()
    elseif !individual || orgasm_window_open || (IsFinalStage() && !ending_holding)
        ArmOrgasmWindow()
    else
        Actor target = allower
        if target == None || target == first
            target = FirstOtherPosition(first)
        endif
        NarrateOrgasmStash(first, target)
    endif
    ; Cleared only now: the window is open or the stash went out (NarrateOrgasmStash).
    orgasm_group_pending = false
    if !jumped_early
        Ending_Check(actors)
    endif
    DbgEnd("Orgasm_ApplyGroup")
EndFunction

bool Function IsFinalStage()
    return thread != None && thread.Animation != None && !thread.LeadIn && thread.Stage >= Engine_StageCount()
EndFunction

; --------------------------------------------
; Last-stage choice (beside the HUD). The lines follow the cast (LastStage_BuildLines): stop, cuddle, the directed
; sex / clean lines for two humans, continue for one actor or a group. The NPC may pick only list_ai lines.
; The stage is held from the moment it becomes final. The list opens after the NPC decision, on the
; returned line. NPC-only scenes (no player, nobody driving) keep the hold and apply the line on the
; deadline; after three of those, later ones end with no decision.
; --------------------------------------------
Actor Function LastStage_Caller()
    if thread == None
        return None
    endif
    Actor[] positions = thread.Positions
    Actor player = Game.GetPlayer()
    Actor best = None
    int best_i = -1
    bool best_victim = false
    int i = 0
    while i < positions.length
        Actor a = positions[i]
        if a != None && a != player
            bool victim = thread.IsVictim(a)
            if best == None || (best_victim && !victim) || (best_victim == victim && i > best_i)
                best = a
                best_i = i
                best_victim = victim
            endif
        endif
        i += 1
    endwhile
    return best
EndFunction

String Function LastStage_CastNames()
    if thread == None
        return ""
    endif
    Actor[] positions = thread.Positions
    String names = ""
    int i = 0
    while i < positions.length
        if positions[i] != None
            if names != ""
                names += ", "
            endif
            names += GetDisplayName(positions[i])
        endif
        i += 1
    endwhile
    return names
EndFunction

bool Function LastStage_Driving()
    if thread == None
        return false
    endif
    Actor driven = SkyrimNet_SexLab_WebUI.LastStage_DrivenActor()
    return driven != None && thread.Positions.Find(driven) >= 0
EndFunction

bool Function LastStage_SeesList()
    return thread != None && (thread.HasPlayer || LastStage_Driving())
EndFunction

; The Description Editor opens on whoever sees the list: the player, else the NPC they drive.
Actor Function LastStage_EditorActor()
    if thread != None && thread.HasPlayer
        return Game.GetPlayer()
    endif
    return SkyrimNet_SexLab_WebUI.LastStage_DrivenActor()
EndFunction

bool Function LastStage_SelectorOn()
    if thread != None && (thread.HasPlayer || LastStage_Driving())
        return SkyrimNet_SexLab_Scene_Creator.PlayerSelectorOn(num_victims)
    endif
    return SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tags.nonplayer", false)
EndFunction

bool Function LastStage_Frozen()
    return list_phase == 1 || ending_holding || scene_paused || Utility.IsInMenuMode() || SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
EndFunction

int Function LastStage_CountNpcOnly()
    Actor player = Game.GetPlayer()
    int n = StorageUtil.GetIntValue(player, "skyrimnet_sexlab_npc_only_laststage", 0) + 1
    StorageUtil.SetIntValue(player, "skyrimnet_sexlab_npc_only_laststage", n)
    return n
EndFunction

int Function LastStage_NpcOnlyCount()
    return StorageUtil.GetIntValue(Game.GetPlayer(), "skyrimnet_sexlab_npc_only_laststage", 0)
EndFunction

Function LastStage_Hold()
    list_holding = true
    if thread == None
        return
    endif
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif ending_hold_pending || (thread as sslThreadModel).GetState() == "Advancing"
        ; The stage is turning: GoToStage has set thread.Stage already, but SexLab resets its stage timer only when the
        ; stage starts, which wipes a hold taken now (2026-12-15: the scene ended under the list). The stage's StageStart
        ; takes it (Ending_ClaimFinal / LastStage_ClaimHold).
        Trace("LastStage_Hold", "stage "+thread.Stage+" is turning, its StageStart takes the hold")
    elseif !scene_paused && !list_held_timer && !ending_holding && !gate_holding && !victim_holding
        thread.UpdateTimer(PAUSE_HOLD_SECONDS)
        list_held_timer = true
        list_hold_stage = thread.Stage
        list_hold_anim = thread.Animation
    endif
    RegisterForSingleUpdate(1.0)
EndFunction

Function LastStage_DropListHold()
    list_holding = false
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif list_held_timer && thread != None && !scene_paused && !ending_holding && !gate_holding && !victim_holding
        thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
    list_held_timer = false
EndFunction

; Switch: drop the list hold and the ending hold together, one pull unless pause / gate / victim owns the timer.
Function LastStage_ReleaseTimer()
    bool pull = list_held_timer || (ending_holding && !scene_paused && !list_held_timer)
    list_holding = false
    list_held_timer = false
    ending_holding = false
    if IsSexLabPPlus()
        Timer_SyncHold()
    elseif pull && thread != None && !scene_paused && !gate_holding && !victim_holding
        thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
        thread.ResolveTimers()
    endif
EndFunction

; The end list's time left: the engine's (last stage: until the afterglow drains to 0), at least LIST_MIN_SECONDS.
; -1 when the final stage has no timer. 0 once the ending hold released on the drain: it already waited 2 s past
; the drain and the narration, so the list commits its line now.
float Function LastStage_TimedLeft()
    float left = SkyrimNet_SexLab_OrgasmEngine.FinalStageRemaining(sid)
    if left < 0.0
        return -1.0
    endif
    if ending_released_drained
        return 0.0
    endif
    if left < LIST_MIN_SECONDS
        left = LIST_MIN_SECONDS
    endif
    ; After a clean nobody orgasmed, so there is no afterglow to drain: give the player two clean stage lengths to
    ; pick (2026-11-15: the 4 s minimum was too quick).
    if list_after_clean && left < clean_stage_secs * 2.0
        left = clean_stage_secs * 2.0
    endif
    return left
EndFunction

Function LastStage_Snapshot()
    float left = LastStage_TimedLeft()
    ; The player is in the scene or drives an actor (2026-11-18): no deadline, the list waits for their pick (a driven
    ; NPC's list committed "stop" on the 10 s afterglow while the partner sat at 99).
    if LastStage_SeesList()
        left = -1.0
    endif
    if left >= 0.0 && thread != None && thread.AutoAdvance
        list_timed = true
        list_left = left
    else
        list_timed = false
        list_left = -1.0
    endif
    list_running = false
    list_deadline = 0.0
EndFunction

; SexLab's Advance key (Space) selects while the list is up: on the final stage it would end the scene.
; The chain's next animation (LastStage_ChainNext) is the list's top line "Next: <name>" (choice LINE_NEXT). Without
; one, a LINE_NEXT selection falls back to stop.
Function LastStage_ShowList(int index)
    String next_name = ""
    String reg = LastStage_ChainNext()
    if reg != ""
        sslBaseAnimation anim = ResolveAnimation(sexlab, reg)
        if anim
            next_name = anim.Name
        endif
        if next_name == ""
            next_name = reg
        endif
    elseif ending_mid
        ; Mid scene: the top line is Ending_MidPoll's own switch (line 5: the scene's tags, then an act).
        next_name = "New animation"
    elseif list_index == LINE_NEXT
        list_index = 0
    endif
    if index == LINE_NEXT && next_name == ""
        index = 0
    endif
    SkyrimNet_SexLab_WebUI.LastStage_Show(index, ((SexLab as Quest) as sslSystemConfig).AdvanceAnimation, next_name, LastStage_Labels())
EndFunction

; ---- Lines (2026-11-14) ----

; The labels of the lines, sized to list_count, for the HUD.
String[] Function LastStage_Labels()
    int n = list_count
    if n < 0
        n = 0
    endif
    String[] out = Utility.CreateStringArray(n)
    int i = 0
    while i < n
        out[i] = list_labels[i]
        i += 1
    endwhile
    return out
EndFunction

; Penis / pussy as Scene.SetActor reads them (P+ futa has both).
bool Function LastStage_HasPenis(Actor a)
    if a == None
        return false
    endif
    int gender = a.GetLeveledActorBase().GetSex()
    int gs = SexLabGender(sexlab, a)
    return IsFuta(a) || gender != 1 || (gs != 1 && gs != 3)
EndFunction

bool Function LastStage_HasPussy(Actor a)
    if a == None
        return false
    endif
    int gs = SexLabGender(sexlab, a)
    return a.GetLeveledActorBase().GetSex() == 1 || gs == 1 || gs == 3
EndFunction

Function LastStage_AddLine(String key_, String label, String act, int giver_pos, int receiver_pos, String part)
    if list_count >= LIST_MAX_LINES
        return
    endif
    list_keys[list_count] = key_
    list_labels[list_count] = label
    list_acts[list_count] = act
    list_parts[list_count] = part
    list_giver[list_count] = giver_pos
    list_receiver[list_count] = receiver_pos
    list_ai[list_count] = true
    list_count += 1
EndFunction

; "<act>_p<giver>_p<receiver>", 1-based positions like the strategy keys.
String Function LastStage_Key(String act, int giver_pos, int receiver_pos)
    return act+"_p"+(giver_pos + 1)+"_p"+(receiver_pos + 1)
EndFunction

; Some actor reached their orgasm limit: the lead's target is met (Ending_Target).
bool Function LastStage_AiLimited()
    if ending_actor == None
        return false
    endif
    int target = Ending_Target()
    return target > 0 && SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) >= target
EndFunction

; The list for this cast. "X to Y": X does it to Y.
; 1 actor: End scene, Continue masturbating. 3+: End scene, Cuddle, Continue orgy. A creature in a pair: the old
; undirected lines. Two humans: End scene, Start cuddle together, vaginal (Y has a pussy; "together" when only one way
; works), oral and anal both ways, clean cock X to Y (Y has a penis), clean pussy X to Y (Y has a pussy).
; ai: everything until someone reaches their orgasm limit; then only stop / cuddle / clean, and in a victim scene only
; the victim cleaning a non-victim. After a prepare the player still sees every line; only ai narrows
; (LastStage_PrepareAi).
Function LastStage_BuildLines()
    list_count = 0
    list_force_act = ""
    list_keys = Utility.CreateStringArray(LIST_MAX_LINES)
    list_labels = Utility.CreateStringArray(LIST_MAX_LINES)
    list_acts = Utility.CreateStringArray(LIST_MAX_LINES)
    list_parts = Utility.CreateStringArray(LIST_MAX_LINES)
    list_giver = Utility.CreateIntArray(LIST_MAX_LINES, -1)
    list_receiver = Utility.CreateIntArray(LIST_MAX_LINES, -1)
    list_ai = Utility.CreateBoolArray(LIST_MAX_LINES, false)
    LastStage_AddLine("stop", "End scene", "stop", -1, -1, "")
    if thread == None
        return
    endif
    Actor[] positions = thread.Positions
    int n = positions.length
    if n == 1
        LastStage_AddLine("continue", "Continue masturbating", "continue", 0, 0, "")
    elseif n > 2
        LastStage_AddLine("cuddle", "Cuddle", "cuddle", -1, -1, "")
        LastStage_AddLine("continue", "Continue orgy", "continue", -1, -1, "")
    elseif n == 2 && (CastGender(sexlab, positions[0]) >= 2 || CastGender(sexlab, positions[1]) >= 2)
        LastStage_AddLine("cuddle", "Cuddle after sex", "cuddle", -1, -1, "")
        LastStage_AddLine("vaginal", "Start vaginal sex", "vaginal", -1, -1, "")
        LastStage_AddLine("oral", "Start oral sex", "oral", -1, -1, "")
        LastStage_AddLine("anal", "Start anal sex", "anal", -1, -1, "")
    elseif n == 2
        ; a: position 1 (SexLab's usual male slot), b: position 0, so M+F reads "Bob to Mary" first.
        int a = 1
        int b = 0
        String name_a = GetDisplayName(positions[a])
        String name_b = GetDisplayName(positions[b])
        bool penis_a = LastStage_HasPenis(positions[a])
        bool penis_b = LastStage_HasPenis(positions[b])
        bool pussy_a = LastStage_HasPussy(positions[a])
        bool pussy_b = LastStage_HasPussy(positions[b])
        LastStage_AddLine("cuddle", "Start cuddle together", "cuddle", -1, -1, "")
        if pussy_b && pussy_a
            LastStage_AddLine(LastStage_Key("vaginal", a, b), "Start vaginal "+name_a+" fucks "+name_b, "vaginal", a, b, "pussy")
            LastStage_AddLine(LastStage_Key("vaginal", b, a), "Start vaginal "+name_b+" fucks "+name_a, "vaginal", b, a, "pussy")
        elseif pussy_b
            LastStage_AddLine(LastStage_Key("vaginal", a, b), "Start vaginal together", "vaginal", a, b, "pussy")
        elseif pussy_a
            LastStage_AddLine(LastStage_Key("vaginal", b, a), "Start vaginal together", "vaginal", b, a, "pussy")
        endif
        String oral_part_b = "pussy"
        if penis_b
            oral_part_b = "cock"
        endif
        String oral_part_a = "pussy"
        if penis_a
            oral_part_a = "cock"
        endif
        LastStage_AddLine(LastStage_Key("oral", a, b), "Start oral "+name_a+" to "+name_b, "oral", a, b, oral_part_b)
        LastStage_AddLine(LastStage_Key("oral", b, a), "Start oral "+name_b+" to "+name_a, "oral", b, a, oral_part_a)
        LastStage_AddLine(LastStage_Key("anal", a, b), "Start anal "+name_a+" to "+name_b, "anal", a, b, "")
        LastStage_AddLine(LastStage_Key("anal", b, a), "Start anal "+name_b+" to "+name_a, "anal", b, a, "")
        if penis_a
            LastStage_AddLine(LastStage_Key("clean_cock", b, a), "Clean cock "+name_b+" to "+name_a, "clean", b, a, "cock")
        endif
        if pussy_a
            LastStage_AddLine(LastStage_Key("clean_pussy", b, a), "Clean pussy "+name_b+" to "+name_a, "clean", b, a, "pussy")
        endif
        if penis_b
            LastStage_AddLine(LastStage_Key("clean_cock", a, b), "Clean cock "+name_a+" to "+name_b, "clean", a, b, "cock")
        endif
        if pussy_b
            LastStage_AddLine(LastStage_Key("clean_pussy", a, b), "Clean pussy "+name_a+" to "+name_b, "clean", a, b, "pussy")
        endif
    endif
    ; After a prepare the ai lines are its own; the orgasm-limit narrowing is skipped as before.
    if LastStage_PrepareAi()
        return
    endif
    if !LastStage_AiLimited()
        return
    endif
    bool victims = num_victims > 0
    int i = 0
    while i < list_count
        String act = list_acts[i]
        bool ok = act == "stop" || act == "cuddle" || act == "clean"
        if ok && act == "clean" && victims
            ok = thread.IsVictim(positions[list_giver[i]]) && !thread.IsVictim(positions[list_receiver[i]])
        endif
        list_ai[i] = ok
        i += 1
    endwhile
EndFunction

; After a prepare (list_after_prepare, 2026-11-16): the player keeps the full list (2026-11-23); the JEV (list_ai) gets
; only stop plus the sex it leads to. A prepared pussy: vaginal, the preparer fucks the prepared. A prepared cock:
; vaginal, the prepared fucks the preparer, and anal, the prepared to the preparer. Only the prepared part counts;
; whether an animation fits the pair is the query's call, so a line the full list left out (anatomy, a creature pair's
; undirected lines) is added. False (ai as built) when the pair is no longer the two-actor cast.
bool Function LastStage_PrepareAi()
    if !list_after_prepare || thread == None || prep_giver == None || prep_receiver == None
        return false
    endif
    Actor[] positions = thread.Positions
    int g = positions.Find(prep_giver)
    int r = positions.Find(prep_receiver)
    if positions.length != 2 || g < 0 || r < 0 || g == r
        return false
    endif
    String name_g = GetDisplayName(prep_giver)
    String name_r = GetDisplayName(prep_receiver)
    bool cock = prep_part == "cock"
    String key_v = LastStage_Key("vaginal", g, r)
    String key_a = ""
    if cock
        key_v = LastStage_Key("vaginal", r, g)
        key_a = LastStage_Key("anal", r, g)
    endif
    bool has_v = false
    bool has_a = false
    int i = 0
    while i < list_count
        if list_keys[i] == key_v
            has_v = true
            list_ai[i] = true
        elseif key_a != "" && list_keys[i] == key_a
            has_a = true
            list_ai[i] = true
        else
            list_ai[i] = list_acts[i] == "stop"
        endif
        i += 1
    endwhile
    if !has_v
        if cock
            LastStage_AddLine(key_v, "Start vaginal "+name_r+" fucks "+name_g, "vaginal", r, g, "pussy")
        else
            LastStage_AddLine(key_v, "Start vaginal "+name_g+" fucks "+name_r, "vaginal", g, r, "pussy")
        endif
    endif
    if cock && !has_a
        LastStage_AddLine(key_a, "Start anal "+name_r+" to "+name_g, "anal", r, g, "")
    endif
    Trace("LastStage_PrepareAi", "prepare "+name_g+" -> "+name_r+" "+prep_part+": "+list_count+" lines, ai "+LastStage_AiCount())
    return true
EndFunction

; How many lines the NPC may pick.
int Function LastStage_AiCount()
    int n = 0
    int i = 0
    while i < list_count
        if list_ai[i]
            n += 1
        endif
        i += 1
    endwhile
    return n
EndFunction

; StrategyDecision.RequestLastStage options: {"options":[{line,key,act,giver,receiver,part}],"victim","aggressor"}.
String Function LastStage_OptionsJson()
    int obj = JMap.object()
    int arr = JArray.object()
    Actor[] positions
    if thread != None
        positions = thread.Positions
    endif
    int i = 0
    while i < list_count
        if list_ai[i]
            int o = JMap.object()
            JMap.setInt(o, "line", i)
            JMap.setStr(o, "key", list_keys[i])
            JMap.setStr(o, "act", list_acts[i])
            String giver_name = ""
            String receiver_name = ""
            if positions && list_giver[i] >= 0 && list_giver[i] < positions.length
                giver_name = GetDisplayName(positions[list_giver[i]])
            endif
            if positions && list_receiver[i] >= 0 && list_receiver[i] < positions.length
                receiver_name = GetDisplayName(positions[list_receiver[i]])
            endif
            JMap.setStr(o, "giver", giver_name)
            JMap.setStr(o, "receiver", receiver_name)
            JMap.setStr(o, "part", list_parts[i])
            JArray.addObj(arr, o)
        endif
        i += 1
    endwhile
    JMap.setObj(obj, "options", arr)
    String victim = ""
    String aggressor = ""
    if positions && num_victims > 0
        int k = 0
        while k < positions.length
            if positions[k] != None
                if thread.IsVictim(positions[k])
                    if victim == ""
                        victim = GetDisplayName(positions[k])
                    endif
                elseif aggressor == ""
                    aggressor = GetDisplayName(positions[k])
                endif
            endif
            k += 1
        endwhile
    endif
    JMap.setStr(obj, "victim", victim)
    JMap.setStr(obj, "aggressor", aggressor)
    ; After a prepare: what was prepared (the decision prompt says why only these lines are offered).
    String prepared = ""
    if list_after_prepare && prep_giver != None && prep_receiver != None
        prepared = GetDisplayName(prep_giver)+" just prepared "+GetDisplayName(prep_receiver)+"'s "+prep_part+" with "+PossessivePronoun(prep_giver)+" mouth"
    endif
    JMap.setStr(obj, "prepared", prepared)
    ; Options key mid-scene: the prompt asks what they want next while the scene plays (JContainers: 1, no bool).
    if list_mid
        JMap.setInt(obj, "mid_scene", 1)
    endif
    String json = ObjectToLowerCaseKeyJson(obj)
    JValue.release(obj)
    return json
EndFunction

; The act of a choice code: a line's act, "next" (LINE_NEXT), "scene" (LINE_MID), list_force_act (LINE_FORCE), "".
String Function LastStage_Act(int line)
    if line == LINE_NEXT
        return "next"
    elseif line == LINE_MID
        return "scene"
    elseif line == LINE_FORCE
        return list_force_act
    elseif line >= 0 && line < list_count
        return list_acts[line]
    endif
    return ""
EndFunction

bool Function LastStage_IsLine(int choice)
    return (choice >= 0 && choice < list_count) || choice == LINE_NEXT
EndFunction

; The cast in the order a directed line needs (two actors): SexLab's position 0 takes the penis. Vaginal / anal: the
; receiver; oral / clean of a cock: the giver; oral / clean of a pussy: the receiver. Other lines: as they stand.
Actor[] Function LastStage_OrderedCast(int line)
    Actor[] positions = thread.Positions
    Actor[] cast = PapyrusUtil.ActorArray(positions.length)
    int i = 0
    while i < positions.length
        cast[i] = positions[i]
        i += 1
    endwhile
    if positions.length != 2 || line < 0 || line >= list_count || list_giver[line] < 0 || list_receiver[line] < 0
        return cast
    endif
    String act = list_acts[line]
    int first = list_receiver[line]
    if (act == "oral" || act == "clean") && list_parts[line] == "cock"
        first = list_giver[line]
    elseif act != "vaginal" && act != "anal" && act != "oral" && act != "clean"
        return cast
    endif
    cast[0] = positions[first]
    cast[1] = positions[1 - first]
    return cast
EndFunction

; An oral / clean line's receiver (the one who orgasms in its matrix); None for other lines.
Actor Function LastStage_LineReceiver(int line)
    if thread == None || line < 0 || line >= list_count
        return None
    endif
    String act = list_acts[line]
    if act != "oral" && act != "clean"
        return None
    endif
    Actor[] positions = thread.Positions
    int r = list_receiver[line]
    if r < 0 || r >= positions.length
        return None
    endif
    return positions[r]
EndFunction

; Two actors: swap SexLab's positions (as PgUp / PgDn) when position 0 is not want[0]. False when the swap did not take.
bool Function LastStage_ApplyOrder(Actor[] want)
    if thread == None || want.length != 2 || thread.Positions.length != 2 || thread.Positions[0] == want[0]
        return true
    endif
    thread.ChangePositions(false)
    bool ok = thread.Positions[0] == want[0]
    Trace("LastStage_ApplyOrder", "pos0 "+GetDisplayName(want[0])+" swapped:"+ok)
    if ok
        ; The prompt's description and names (thread_obj) read the slots: rebuild them now, not at the next stage.
        PushThread()
    endif
    return ok
EndFunction

; The act of the chain's next animation, for LastStage_NoteIntent: vaginal, anal, oral (Engine_SetSkills' tag order),
; else cuddle. "" when the chain has no next animation.
String Function LastStage_ChainAct()
    String reg = LastStage_ChainNext()
    if reg == ""
        return ""
    endif
    sslBaseAnimation anim = ResolveAnimation(sexlab, reg)
    if AnimTag(anim, "Vaginal")
        return "vaginal"
    elseif AnimTag(anim, "Anal")
        return "anal"
    elseif AnimTag(anim, "Oral") || AnimTag(anim, "Blowjob") || AnimTag(anim, "Cunnilingus")
        return "oral"
    endif
    return "cuddle"
EndFunction

; Options key (Hud OnOptions, 2026-11-25): mid-scene, the NPC picks a line of the choice list while the animation keeps
; playing (no stage hold, no deadline). The list comes up on that line and the options key starts it; Num 4 closes it.
; On the final stage this is the normal last-stage list (LastStage_Begin).
Function Options_Request()
    if thread == None || thread.Animation == None || back_pending != 0 || list_phase != 0 || clean_active || !LastStage_SeesList()
        Trace("Options_Request", "ignored: phase:"+list_phase+" clean:"+clean_active+" back:"+back_pending)
        SkyrimNet_SexLab_WebUI.LastStage_SetMid(false)
        return
    endif
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        SkyrimNet_SexLab_WebUI.LastStage_SetMid(false)
        return
    endif
    if IsFinalStage()
        Trace("Options_Request", "final stage: last-stage list")
        SkyrimNet_SexLab_WebUI.LastStage_SetMid(false)
        LastStage_Begin()
        return
    endif
    LastStage_BuildLines()
    list_anim = thread.Animation.Registry
    list_options = true
    list_mid = true
    list_ui = true
    list_npc_only = false
    SkyrimNet_SexLab_WebUI.LastStage_SetMid(true)
    Actor caller = LastStage_Caller()
    list_phase = 1
    if caller == None || LastStage_AiCount() <= 1
        Trace("Options_Request", "no npc decision (caller:"+GetDisplayName(caller)+" ai:"+LastStage_AiCount()+"): fallback line")
        LastStage_OnDecision(-1)
        return
    endif
    SkyrimNet_SexLab_WebUI.LastStage_Request(sid, caller, LastStage_CastNames(), thread.HasPlayer, LastStage_OptionsJson())
    ; 0.5, not 1.0: this replaces any pending update, and the scene's fast ticks (orgasm window, Num 4 move) use 0.5
    ; (2026-11-26 review R5).
    RegisterForSingleUpdate(0.5)
    Trace("Options_Request", "asking"+GetDisplayName(caller)+" lines:"+list_count+" ai:"+LastStage_AiCount()+" stage:"+thread.Stage)
EndFunction

; Options key pressed again (Hud OnOptions, 2026-11-26): hide the mid-scene list, or drop the ask while the NPC is
; still deciding (a late answer is ignored: list_phase is 0). The stage stays. A last-stage list is not touched.
Function Options_Close()
    if list_mid && list_phase != 0
        Trace("Options_Close", "options list closed, phase:"+list_phase+" stage:"+thread.Stage)
        LastStage_Close()
    else
        Trace("Options_Close", "nothing to close: mid:"+list_mid+" phase:"+list_phase)
        SkyrimNet_SexLab_WebUI.LastStage_SetMid(list_mid)
    endif
EndFunction

; The options list reached the final stage: it becomes the last-stage list on the same line, without a new decision.
; Hold the stage as LastStage_Begin does; the deadline rules apply from here (none while the player sees the list).
Function LastStage_MidToLast()
    if list_ui && list_phase == 2
        int live = SkyrimNet_SexLab_WebUI.LastStage_Index()
        if live >= 0
            list_index = live
        endif
    endif
    list_mid = false
    SkyrimNet_SexLab_WebUI.LastStage_SetMid(false)
    LastStage_Hold()
    if list_phase == 2
        LastStage_Snapshot()
        if list_ui
            LastStage_ShowList(list_index)
        endif
    endif
    Trace("LastStage_MidToLast", "options list kept on the final stage, line:"+list_index+" phase:"+list_phase)
EndFunction

; SexLab is ending this scene or has ended it: nothing can be switched any more.
bool Function LastStage_ThreadOver()
    if thread == None
        return true
    endif
    String s = (thread as sslThreadModel).GetState()
    return s == "Ending" || s == "Frozen" || s == "Unlocked"
EndFunction

Function LastStage_Begin()
    if thread == None || thread.Animation == None || back_pending != 0
        return
    endif
    if LastStage_ThreadOver()
        Trace("LastStage_Begin", "the scene has ended, no list")
        if list_phase != 0
            LastStage_Close()
        endif
        return
    endif
    ; The options list is up for this animation (Ending_EndState / Consider reached the final stage): keep it.
    if list_options && list_phase != 0 && !ending_mid && list_anim == thread.Animation.Registry
        if list_mid
            LastStage_MidToLast()
        endif
        return
    endif
    ; P+ < 2.17: the list cannot hold the stage and its stop path ends the animation itself (races P+'s end).
    if IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        return
    endif
    ; A playing clean ends on its own (Clean_Poll); Clean_Finish clears it and then begins the list.
    if clean_active
        return
    endif
    bool mid = ending_mid
    if list_phase != 0
        ; Clean_Finish set the prepare's lines up just before: the close must not drop them.
        bool keep_prep = list_after_prepare
        Actor keep_g = prep_giver
        Actor keep_r = prep_receiver
        String keep_part = prep_part
        LastStage_Close()
        list_after_prepare = keep_prep
        prep_giver = keep_g
        prep_receiver = keep_r
        prep_part = keep_part
    endif
    LastStage_BuildLines()
    list_anim = thread.Animation.Registry
    LastStage_Hold()
    ; Victim scene, the lead below its target: no NPC decision. Ending_MidPoll switches to a new animation once the
    ; drain reaches 0 (at least LIST_MIN_SECONDS). The player sees the list meanwhile, its top line "Next: <chain
    ; next or a new animation>" preselected, and can pick another line before the switch (2026-11-14: the list must
    ; always come up before a next animation).
    if mid
        ending_mid = true
        list_ui = LastStage_SeesList()
        list_npc_only = !list_ui
        list_phase = 2
        list_index = LINE_MID
        if list_ui
            list_index = LINE_NEXT
            LastStage_ShowList(list_index)
        endif
        list_mid_tries = 0
        list_mid_started = Utility.GetCurrentRealTime()
        list_mid_wait_logged = false
        Trace("LastStage_Begin", "mid scene: no list, a new animation after the drain")
        return
    endif
    list_ui = LastStage_SeesList()
    list_npc_only = !list_ui
    if list_npc_only
        int n = 0
        if !list_counted
            list_counted = true
            n = LastStage_CountNpcOnly()
        else
            n = LastStage_NpcOnlyCount()
        endif
        if n > 3
            list_phase = 2
            list_index = 0
            LastStage_Snapshot()
            Trace("LastStage_Begin", "npc-only cap "+n+": end")
            return
        endif
    endif
    ; Chain: the next animation is already chosen, so the NPC is not asked. Its top line (LINE_NEXT) is preselected
    ; and the deadline (or the player) plays it; the chain's last animation under "end" preselects stop.
    String chain_next = LastStage_ChainNext()
    if chain_next != "" || LastStage_ChainEnds()
        list_phase = 2
        list_index = 0
        if chain_next != ""
            list_index = LINE_NEXT
        endif
        LastStage_Snapshot()
        if list_ui
            LastStage_ShowList(list_index)
        endif
        Trace("LastStage_Begin", "--- chain next:"+chain_next+" line:"+list_index+" mode:"+LastStageModeName()+" (no npc decision)")
        return
    endif
    Actor caller = LastStage_Caller()
    if caller == None
        list_phase = 2
        list_index = 0
        LastStage_Snapshot()
        if list_ui
            LastStage_ShowList(list_index)
        endif
        Trace("LastStage_Begin", "no npc caller, stop")
        return
    endif
    ; Only stop left for the NPC (one actor past their orgasm limit): nothing to ask.
    if LastStage_AiCount() <= 1
        list_phase = 2
        list_index = 0
        LastStage_Snapshot()
        if list_ui
            LastStage_ShowList(list_index)
        endif
        Trace("LastStage_Begin", "npc may only stop: stop, no decision")
        return
    endif
    list_phase = 1
    SkyrimNet_SexLab_WebUI.LastStage_Request(sid, caller, LastStage_CastNames(), thread.HasPlayer, LastStage_OptionsJson())
    Trace("LastStage_Begin", "asking "+GetDisplayName(caller)+" ui:"+list_ui+" lines:"+list_count+" ai:"+LastStage_AiCount()+" limited:"+LastStage_AiLimited())
EndFunction

Function LastStage_Close()
    list_options = false
    list_mid = false
    ending_mid = false
    ending_released_drained = false
    list_phase = 0
    list_ui = false
    list_npc_only = false
    list_running = false
    list_deadline = 0.0
    list_preset_json = ""
    list_editor_line = -1
    list_deadline_editor = false
    list_prepared = false
    list_switching = false
    list_saved_valid = false
    if list_holding || list_held_timer
        LastStage_DropListHold()
    endif
    if ending_end_state
        ending_end_state = false
        list_after_clean = false
        SkyrimNet_SexLab_OrgasmEngine.SetEndHold(sid, false)
    elseif list_after_clean
        list_after_clean = false
        SkyrimNet_SexLab_OrgasmEngine.SetEndHold(sid, false)
    endif
    list_after_prepare = false
    prep_giver = None
    prep_receiver = None
    prep_part = ""
    SkyrimNet_SexLab_WebUI.LastStage_Hide()
EndFunction

Function LastStage_Poll()
    if list_phase == 0
        return
    endif
    if ending_mid
        Ending_MidPoll()
        return
    endif
    ; Options list (list_mid): the player let go of the NPC they drove (or the scene lost its viewer). Close it; the
    ; NPC's mid-scene pick must not commit on its own (2026-11-26 review R1). The stage stays.
    if list_mid && !LastStage_SeesList()
        Trace("LastStage_Poll", "options list closed: player no longer sees it, phase:"+list_phase)
        LastStage_Close()
        return
    endif
    if list_npc_only && list_phase == 2 && !list_ui && LastStage_SeesList() && LastStage_NpcOnlyCount() <= 3
        list_ui = true
        list_npc_only = false
        LastStage_ShowList(list_index)
    elseif list_ui && !LastStage_SeesList()
        SkyrimNet_SexLab_WebUI.LastStage_Hide()
        list_ui = false
        list_npc_only = true
    endif
    if list_ui && list_phase == 2
        int live = SkyrimNet_SexLab_WebUI.LastStage_Index()
        if live >= 0
            list_index = live
        endif
    endif
    if LastStage_Frozen()
        if list_running
            float remain = list_deadline - Utility.GetCurrentRealTime()
            if remain < 0.0
                remain = 0.0
            endif
            list_left = remain
            list_running = false
            list_deadline = 0.0
        endif
        RegisterForSingleUpdate(1.0)
        return
    endif
    if list_phase != 2
        RegisterForSingleUpdate(1.0)
        return
    endif
    ; The player took control of an actor after the snapshot: the deadline goes (LastStage_Snapshot).
    if list_timed && LastStage_SeesList()
        list_timed = false
        list_running = false
        list_left = -1.0
        Trace("LastStage_Poll", "player sees the list: no deadline")
    endif
    if !list_timed
        if list_npc_only && !list_ui
            LastStage_Commit(true)
            return
        endif
        RegisterForSingleUpdate(1.0)
        return
    endif
    float now = Utility.GetCurrentRealTime()
    if !list_running
        ; (Re)start after the snapshot or a freeze (pause, menu, NPC deciding): the afterglow kept draining, so read
        ; the engine again; never under LIST_MIN_SECONDS.
        float fresh = LastStage_TimedLeft()
        if fresh >= 0.0
            list_left = fresh
        endif
        list_running = true
        list_deadline = now + list_left
    endif
    list_left = list_deadline - now
    if now >= list_deadline
        LastStage_Commit(true)
        return
    endif
    RegisterForSingleUpdate(1.0)
EndFunction

; Victim scene, the lead below its target (ending_mid): the final stage holds while the lead's bar drains, then a
; random new animation starts at stage 1: the scene's own tags first (LINE_MID), then vaginal / oral / anal in a random
; order (LINE_FORCE). Nothing playable, or the switch failed three times: back to stage 1 as Num 4 does.
Function Ending_MidPoll()
    if list_switching || LastStage_Frozen() || !IsFinalStage()
        RegisterForSingleUpdate(1.0)
        return
    endif
    ; Drained only once the engine is in its last stage and the bar reached 0. Right after the jump the Papyrus
    ; stage is final before the engine's is, so "not in the last stage" there is not a drain (2026-11-07 log: the
    ; switch 1.7 s after the jump).
    bool engine_last = SkyrimNet_SexLab_OrgasmEngine.IsLastStage(sid)
    float remaining = SkyrimNet_SexLab_OrgasmEngine.FinalStageRemaining(sid)
    if !engine_last && !SkyrimNet_SexLab_OrgasmEngine.IsPrimaryFinished(sid)
        ; Cleared by another route (Num 4, a hand-picked animation): nothing left to drain here.
        Trace("Ending_MidPoll", "the engine left the last stage: no switch")
        LastStage_Close()
        return
    endif
    ; The list (player): the selected line is the choice; the top line (LINE_NEXT) is this poll's own switch.
    int choice = LINE_NEXT
    if list_ui
        int live = SkyrimNet_SexLab_WebUI.LastStage_Index()
        if live >= 0
            choice = live
        endif
    endif
    if !engine_last || remaining > 0.0 || Utility.GetCurrentRealTime() - list_mid_started < LIST_MIN_SECONDS
        if !list_mid_wait_logged
            list_mid_wait_logged = true
            Trace("Ending_MidPoll", "waiting: engine last stage:"+engine_last+" remaining:"+remaining+" ui:"+list_ui)
        endif
        RegisterForSingleUpdate(1.0)
        return
    endif
    if list_ui && choice == 0
        Trace("Ending_MidPoll", "drained: stop picked on the list")
        LastStage_Stop()
        return
    endif
    if list_ui && choice >= 1 && choice < list_count && list_mid_tries == 0
        list_mid_tries = 1
        list_index = choice
        if LastStage_TrySwitch()
            Trace("Ending_MidPoll", "drained: new animation, picked line "+choice)
            return
        endif
        Trace("Ending_MidPoll", "drained: picked line "+choice+" no match, the scene's tags")
        list_mid_tries = 0
    endif
    list_mid_tries += 1
    if list_mid_tries <= 3
        list_index = LINE_MID
        if LastStage_TrySwitch()
            Trace("Ending_MidPoll", "drained: new animation with the scene's tags ("+start_tags+")")
            return
        endif
        String[] acts = new String[3]
        acts[0] = "vaginal"
        acts[1] = "oral"
        acts[2] = "anal"
        int first = Utility.RandomInt(0, 2)
        int i = 0
        while i < 3
            list_force_act = acts[(first + i) % 3]
            list_index = LINE_FORCE
            if LastStage_TrySwitch()
                Trace("Ending_MidPoll", "drained: new animation, "+list_force_act)
                return
            endif
            i += 1
        endwhile
    endif
    Trace("Ending_MidPoll", "drained: no new animation (try "+list_mid_tries+"), back to stage 1")
    LastStage_Step(-1)
EndFunction

; Scene Creator: the tags it started with (comma lists), for Ending_MidPoll's pick.
Function SetStartTags(String tags_csv, String suppress_csv)
    start_tags = tags_csv
    start_suppress = suppress_csv
EndFunction

; "loop" / "end" / anything else (npc) -> last_stage_mode.
int Function LastStageModeFromString(String mode)
    if mode == "end"
        return 1
    elseif mode == "loop"
        return 2
    endif
    return 0
EndFunction

String Function LastStageModeName()
    if last_stage_mode == 1
        return "end"
    elseif last_stage_mode == 2
        return "loop"
    endif
    return "npc"
EndFunction

int Function ChainIndexOf(String reg)
    int i = 0
    while i < chain_count
        if chain_registries[i] == reg
            return i
        endif
        i += 1
    endwhile
    return -1
EndFunction

; Scene Creator start / WebUI commit: the chain in play order (blank entries dropped, repeats kept since 2026-11-17,
; at most 128) and what follows its last animation ("loop" / "end" / "npc"). The entries' intents start empty
; (AnimIntent_FromChainJson fills them); chain_pos is the playing animation's first entry (the WebUI's _chain_pos
; overrides it, WebUI_ApplyChain).
Function SetChain(String[] regs, int count, String mode)
    chain_count = 0
    if count > 128
        count = 128
    endif
    chain_registries = new String[128]
    ce_intents = new String[128]
    ce_acts = new String[128]
    ce_givers = new Actor[128]
    ce_receivers = new Actor[128]
    ce_parts = new String[128]
    int i = 0
    while i < count
        String reg = regs[i]
        if reg != ""
            chain_registries[chain_count] = reg
            chain_count += 1
        endif
        i += 1
    endwhile
    chain_pos = -1
    chain_switch_pos = -1
    if thread != None && thread.Animation != None
        chain_pos = ChainIndexOf(thread.Animation.Registry)
    elseif chain_count > 0
        ; Scene Creator start (no animation yet): the first animation is entry 0 (ChainSyncPos).
        chain_switch_pos = 0
    endif
    last_stage_mode = LastStageModeFromString(mode)
    Trace("SetChain", "--- "+chain_count+" animations, pos:"+chain_pos+", last stage:"+LastStageModeName())
    AnimIntent_Prune()
EndFunction

; The playing animation's chain entry: chain_pos while it names it, else its first entry; -1 when not chained.
int Function ChainPlayingIndex()
    if thread == None || thread.Animation == None || chain_count == 0
        return -1
    endif
    String reg = thread.Animation.Registry
    if chain_pos >= 0 && chain_pos < chain_count && chain_registries[chain_pos] == reg
        return chain_pos
    endif
    return ChainIndexOf(reg)
EndFunction

; reg plays now: chain_pos follows it (the pending switch's entry when it names reg, else the current entry while it
; still names reg, else reg's first entry). True when chain_pos changed.
bool Function ChainSyncPos(String reg)
    int before = chain_pos
    if chain_switch_pos >= 0 && chain_switch_pos < chain_count && chain_registries[chain_switch_pos] == reg
        chain_pos = chain_switch_pos
    elseif !(chain_pos >= 0 && chain_pos < chain_count && chain_registries[chain_pos] == reg)
        chain_pos = ChainIndexOf(reg)
    endif
    chain_switch_pos = -1
    if chain_pos != before
        Trace("ChainSyncPos", reg+" entry "+before+" -> "+chain_pos)
        return true
    endif
    return false
EndFunction

; Entry k's intent into the registry table (AnimIntent_*), so the playing entry's intent is the one applied. The
; playing clean / prepare stays the scene's own.
Function ChainEntryToIntent(int k)
    if k < 0 || k >= chain_count || !ce_acts || ce_acts[k] == ""
        return
    endif
    String reg = chain_registries[k]
    if clean_active && clean_anim == reg
        return
    endif
    AnimIntent_Set(reg, ce_intents[k], ce_acts[k], ce_givers[k], ce_receivers[k], ce_parts[k])
EndFunction

; Description Editor commit keys: _last_stage, _chain_registries when non-empty (an empty list keeps the chain), and
; _chain_intents (AnimIntent_FromChainJson).
Function WebUI_ApplyChain(int obj)
    if JMap.hasKey(obj, "_last_stage")
        last_stage_mode = LastStageModeFromString(JMap.getStr(obj, "_last_stage", "npc"))
    endif
    int arr = JMap.getObj(obj, "_chain_registries")
    int n = 0
    if arr
        n = JArray.count(arr)
    endif
    if n > 0
        String[] regs = Utility.CreateStringArray(n)
        int i = 0
        while i < n
            regs[i] = JArray.getStr(arr, i, "")
            i += 1
        endwhile
        SetChain(regs, n, LastStageModeName())
    endif
    ; The rows' intents (the editor's Intent pulldown when each joined), after the prune SetChain ran.
    if JMap.hasKey(obj, "_chain_intents")
        AnimIntent_FromChainJson(JMap.getObj(obj, "_chain_intents"))
    endif
    ; _chain_pos (2026-11-17): the editor's entry. When it names the playing animation and no other pick rides the
    ; commit, it is the playing entry now and its intent applies (C on another entry of the playing animation).
    ; Otherwise it is the entry the pick's switch plays (ChainSyncPos).
    int pos = JMap.getInt(obj, "_chain_pos", -1)
    if pos >= 0 && pos < chain_count && thread != None && thread.Animation != None
        String playing = thread.Animation.Registry
        String picked = JMap.getStr(obj, "_active_registry", "")
        if chain_registries[pos] == playing && (picked == "" || picked == playing)
            if pos != chain_pos
                chain_pos = pos
                ChainEntryToIntent(pos)
                AnimIntent_Apply(playing)
                if clean_pending && !clean_active
                    Clean_Begin()
                endif
                Trace("WebUI_ApplyChain", "playing entry "+pos+" intent:"+intent)
            else
                ChainEntryToIntent(pos)
            endif
        else
            chain_switch_pos = pos
        endif
    elseif chain_pos >= 0
        ChainEntryToIntent(chain_pos)
    endif
    ; The list is up: its top line follows the edit and a chained next is the selection again. Not while the editor
    ; is open for a line: its pick belongs to that line (2026-11-15 log: chain edits moved list_index 7 -> 0 and
    ; the clean pick played as a plain switch).
    if list_phase == 2 && !list_switching && !ending_mid && list_editor_line < 0
        if LastStage_ChainNext() != ""
            list_index = LINE_NEXT
        elseif list_index == LINE_NEXT
            list_index = 0
        endif
        if list_ui
            LastStage_ShowList(list_index)
        endif
        Trace("WebUI_ApplyChain", "list up: line "+list_index)
    endif
EndFunction

Function LastStage_AddCsv(int arr, String csv)
    if csv == ""
        return
    endif
    String[] parts = StringUtil.Split(csv, ",")
    int i = 0
    while i < parts.length
        LastStage_AddStr(arr, parts[i])
        i += 1
    endwhile
EndFunction

Function LastStage_Commit(bool from_deadline)
    ; list_switching: the choice is made and the switch can take seconds. The deadline must not end the new animation.
    if list_phase != 2 || list_switching
        return
    endif
    if LastStage_ThreadOver()
        Trace("LastStage_Commit", "line:"+list_index+" the scene has ended, list closed")
        if list_ui
            Debug.Notification("The scene has already ended.")
        endif
        LastStage_Close()
        return
    endif
    ; The editor is opening: LastStage_Frozen holds the list only once the overlay shows. 2026-11-15 log: a second
    ; deadline 1.1s after the open random-picked under the editor, and a select reopened it.
    if list_editor_line >= 0 && Utility.GetCurrentRealTime() - list_editor_opened_at < 5.0
        Trace("LastStage_Commit", "line:"+list_editor_line+" deadline:"+from_deadline+" editor opening, ignored")
        return
    endif
    if list_ui
        int live = SkyrimNet_SexLab_WebUI.LastStage_Index()
        if live >= 0
            list_index = live
        endif
    endif
    if list_index <= 0
        Trace("LastStage_Commit", "line:"+list_index+" deadline:"+from_deadline+" stop")
        LastStage_Stop()
        return
    endif
    ; Mid scene: the top line is the victim-scene switch (LINE_MID), not a chain-only pick.
    if ending_mid && list_index == LINE_NEXT
        list_index = LINE_MID
    endif
    ; The chain's next line (LINE_NEXT) plays that animation, no editor (LastStage_PickRegistry). The act lines keep
    ; their usual paths, chain or not.
    ; NPC-only (list_ui false) always random-picks, even when sexlab.tags.nonplayer is on:
    ; nobody is there to operate the Description Editor. With the list on screen and Animation Selection on, the
    ; deadline opens the editor too (2026-11-15: a deadline clean must not skip the selection); the open overlay
    ; freezes the list (LastStage_Frozen), and a deadline after the editor came back without a pick random-picks.
    bool editor_ok = !from_deadline || !list_deadline_editor
    if editor_ok && list_ui && LastStage_SelectorOn() && list_index != LINE_NEXT && list_index != LINE_MID
        if from_deadline
            list_deadline_editor = true
        endif
        Trace("LastStage_Commit", "line:"+list_index+" deadline:"+from_deadline+" editor")
        LastStage_OpenEditor()
        return
    endif
    Trace("LastStage_Commit", "line:"+list_index+" deadline:"+from_deadline+" switch")
    if !LastStage_TrySwitch()
        Trace("LastStage_Commit", "line:"+list_index+" no match")
        Debug.Notification("No matching animation.")
        if from_deadline
            LastStage_Stop()
        endif
    endif
EndFunction

Function LastStage_Stop()
    LastStage_Close()
    if thread != None
        thread.EndAnimation()
    endif
EndFunction

Function LastStage_AddStr(int arr, String tag)
    if tag != ""
        JArray.addStr(arr, tag)
    endif
EndFunction

; The chain's animation after the playing one (Scene Creator / Description Editor order), skipping entries SexLab
; cannot resolve. "" when the playing animation is not in the chain, or it is the last and the mode is not loop.
; Loop wraps to the first; a one-animation chain returns the playing animation (LastStage_TrySwitch replays it).
String Function LastStage_ChainNext()
    if thread == None || sexlab == None || chain_count == 0
        return ""
    endif
    if thread.Animation == None
        return ""
    endif
    ; The playing entry (repeats: chain_pos, never only the first match). chain_next_pos: the entry returned.
    chain_next_pos = -1
    int i = ChainPlayingIndex()
    if i < 0
        return ""
    endif
    int k = i + 1
    while k < chain_count
        if ResolveAnimation(sexlab, chain_registries[k]) != None
            chain_next_pos = k
            return chain_registries[k]
        endif
        k += 1
    endwhile
    if last_stage_mode == 2
        k = 0
        while k <= i
            if ResolveAnimation(sexlab, chain_registries[k]) != None
                chain_next_pos = k
                return chain_registries[k]
            endif
            k += 1
        endwhile
    endif
    return ""
EndFunction

; The playing animation ends the chain and "last animation" is end: stop without asking the NPC.
bool Function LastStage_ChainEnds()
    if last_stage_mode != 1 || chain_count == 0 || thread == None
        return false
    endif
    if thread.Animation == None
        return false
    endif
    if ChainPlayingIndex() < 0
        return false
    endif
    return LastStage_ChainNext() == ""
EndFunction

String Function LastStage_PickRegistry()
    if thread == None || sexlab == None
        return ""
    endif
    String act = LastStage_Act(list_index)
    if act == "" || act == "stop"
        return ""
    endif
    ; The chain's next line, and LINE_MID (victim-scene switch), take the chain's next animation. The act lines tag-pick.
    if act == "next" || act == "scene"
        String chained = LastStage_ChainNext()
        if chained != ""
            ; The switch plays that entry (repeats: ChainSyncPos on the switch).
            chain_switch_pos = chain_next_pos
            Trace("LastStage_PickRegistry", "line:"+list_index+" chain next:"+chained+" entry:"+chain_next_pos)
            return chained
        endif
        if act == "next"
            Trace("LastStage_PickRegistry", "line:"+list_index+" no chain next")
            return ""
        endif
        ; LINE_MID (Ending_MidPoll): the Scene Creator's tags; a scene it did not start has none, so the act lines follow.
        if start_tags == ""
            return ""
        endif
    endif
    Actor[] cast = LastStage_OrderedCast(list_index)
    if act == "oral" || act == "clean"
        ; Blowjob for a cock, cunnilingus for a pussy; then any oral animation without the other one.
        String part = ""
        if list_index >= 0 && list_index < list_count
            part = list_parts[list_index]
        endif
        String want = ""
        String other = ""
        if part == "cock"
            want = "blowjob"
            other = "cunnilingus"
        elseif part == "pussy"
            want = "cunnilingus"
            other = "blowjob"
        endif
        String omode = LastStage_OrgasmMode(list_index)
        if want != ""
            String picked = LastStage_QueryPreferOrgasm(act, cast, want, "", omode)
            if picked != ""
                return picked
            endif
        endif
        return LastStage_QueryPreferOrgasm(act, cast, "oral", other, omode)
    endif
    String omode_line = LastStage_OrgasmMode(list_index)
    String picked_line = LastStage_QueryPreferOrgasm(act, cast, "", "", omode_line)
    if picked_line == "" && act == "cuddle"
        ; No cuddle-tagged animation for this cast: the older, wider non-sexual filter.
        picked_line = LastStage_QueryPreferOrgasm("cuddle_wide", cast, "", "", omode_line)
    endif
    return picked_line
EndFunction

; Who the line's animation should have orgasm (the AnimDB `_orgasm` filter): "none" for cuddle; oral and clean
; "cast", the matrix with only the receiver orgasming (list_query_orgasm_actor; works for same-sex pairs too); "" for
; anything else. Clean takes an oral animation built around the receiver's orgasm and plays only the stages before it
; (2026-11-15).
String Function LastStage_OrgasmMode(int line)
    if line < 0 || line >= list_count || thread == None
        return ""
    endif
    String act = list_acts[line]
    if act == "cuddle"
        return "none"
    endif
    if act != "oral" && act != "clean"
        return ""
    endif
    Actor[] positions = thread.Positions
    int g = list_giver[line]
    int r = list_receiver[line]
    if g < 0 || r < 0 || g >= positions.length || r >= positions.length
        return ""
    endif
    list_query_orgasm_actor = positions[r]
    return "cast"
EndFunction

; LastStage_Query with the `_orgasm` filter first; without it when that finds nothing.
String Function LastStage_QueryPreferOrgasm(String act, Actor[] cast, String oral_tag, String oral_suppress, String omode)
    if omode != ""
        list_query_orgasm = omode
        String picked = LastStage_Query(act, cast, oral_tag, oral_suppress)
        list_query_orgasm = ""
        if picked != ""
            return picked
        endif
    endif
    return LastStage_Query(act, cast, oral_tag, oral_suppress)
EndFunction

; AnimDB pick for an act with the cast in this order (gender rank per position). oral_tag / oral_suppress: the oral
; and clean acts' tag and the tag to keep out. A random playable result other than the playing animation; "" for none.
String Function LastStage_Query(String act, Actor[] cast, String oral_tag, String oral_suppress)
    int filter = JMap.object()
    JMap.setInt(filter, "_actor_count", cast.length)
    ; Creature cast: only animations whose creature positions take these species (and genders: mc / fc).
    int creature_arr = CreatureWantsJArray(sexlab, cast, False)
    if creature_arr
        JMap.setStr(filter, "_creature", "require")
        JMap.setObj(filter, "_creatures", creature_arr)
    else
        JMap.setStr(filter, "_creature", "exclude")
    endif
    JMap.setStr(filter, "_synonyms", "broad")
    JMap.setInt(filter, "_rank", 1)
    if list_query_orgasm == "cast"
        ; The orgasm matrix: only list_query_orgasm_actor orgasms (AnimDB SeatForMatrix). Creatures: no matrix.
        int matrix = JArray.object()
        bool humans = list_query_orgasm_actor != None
        int m = 0
        while m < cast.length && humans
            if cast[m]
                int cg = CastGender(sexlab, cast[m])
                if cg >= 2
                    humans = false
                else
                    String sex = "male"
                    if IsIntersex(sexlab, cast[m])
                        sex = "intersex"
                    elseif cg == 1
                        sex = "female"
                    endif
                    int entry = JMap.object()
                    JMap.setStr(entry, "_sex", sex)
                    JMap.setInt(entry, "_orgasm", (cast[m] == list_query_orgasm_actor) as int)
                    JArray.addObj(matrix, entry)
                endif
            endif
            m += 1
        endwhile
        if humans
            JMap.setStr(filter, "_orgasm", "cast")
            JMap.setObj(filter, "_cast_orgasm", matrix)
        else
            JValue.release(matrix)
        endif
    elseif list_query_orgasm != ""
        JMap.setStr(filter, "_orgasm", list_query_orgasm)
    endif
    int cast_arr = JArray.object()
    int gender_arr = JArray.object()
    int i = 0
    int intersex_count = 0
    while i < cast.length
        if cast[i]
            JArray.addInt(cast_arr, cast[i].GetFormID())
            JArray.addInt(gender_arr, CastGender(sexlab, cast[i]))
            if IsIntersex(sexlab, cast[i])
                intersex_count += 1
            endif
        endif
        i += 1
    endwhile
    JMap.setObj(filter, "_form_ids", cast_arr)
    JMap.setObj(filter, "_rank_pos_genders", gender_arr)
    ; Futa rows (tag futa / allfuta) rank as misfits without futa in the cast (C++ RankGenderTier).
    JMap.setInt(filter, "_intersex", intersex_count)
    int suppress = JArray.object()
    if act == "cuddle"
        ; The Intent pulldown's cuddle pick (index.html scApplyIntent): the derived cuddle tag (cuddle_tags.json), with
        ; sexual and SC_CUDDLE_SUPPRESS off. Nothing found: cuddle_wide (LastStage_PickRegistry).
        int must_cuddle = JArray.object()
        LastStage_AddStr(must_cuddle, "cuddle")
        JMap.setObj(filter, "_must_tags", must_cuddle)
        LastStage_AddStr(suppress, "sexual")
        LastStage_AddStr(suppress, "restrained")
        LastStage_AddStr(suppress, "rape")
        LastStage_AddStr(suppress, "necro")
        LastStage_AddStr(suppress, "aggressive")
        LastStage_AddStr(suppress, "spanking")
    elseif act == "cuddle_wide"
        JMap.setStr(filter, "_setting", "nonsexual")
        LastStage_AddStr(suppress, "sexual")
        LastStage_AddStr(suppress, "spanking")
        LastStage_AddStr(suppress, "aggressive")
    elseif act == "vaginal" || act == "anal"
        int must = JArray.object()
        LastStage_AddStr(must, act)
        JMap.setObj(filter, "_must_tags", must)
    elseif act == "oral" || act == "clean"
        int any = JArray.object()
        LastStage_AddStr(any, oral_tag)
        JMap.setObj(filter, "_any_tags", any)
        LastStage_AddStr(suppress, oral_suppress)
        ; A clean is a mouth on the part: no toys (2026-11-15: a clean switched to B_B_LesMDil1).
        if act == "clean"
            LastStage_AddStr(suppress, "dildo")
        endif
    elseif act == "scene"
        int must_tags = JArray.object()
        LastStage_AddCsv(must_tags, start_tags)
        JMap.setObj(filter, "_must_tags", must_tags)
        LastStage_AddCsv(suppress, start_suppress)
    elseif act == "continue" && cast.length == 1
        int must_solo = JArray.object()
        LastStage_AddStr(must_solo, "masturbation")
        JMap.setObj(filter, "_must_tags", must_solo)
    elseif act == "continue" && start_tags != ""
        int must_group = JArray.object()
        LastStage_AddCsv(must_group, start_tags)
        JMap.setObj(filter, "_must_tags", must_group)
        LastStage_AddCsv(suppress, start_suppress)
    elseif act == "continue"
        int any_group = JArray.object()
        LastStage_AddStr(any_group, "vaginal")
        LastStage_AddStr(any_group, "anal")
        LastStage_AddStr(any_group, "oral")
        JMap.setObj(filter, "_any_tags", any_group)
    endif
    ; Mid-scene fallback lines keep the creator's suppressed tags (bound off stays off).
    if ending_mid && act != "scene"
        LastStage_AddCsv(suppress, start_suppress)
    endif
    JMap.setObj(filter, "_suppress_tags", suppress)
    String filter_json = ObjectToLowerCaseKeyJson(filter)
    JValue.release(filter)
    String result = SkyrimNet_SexLab_AnimDb.AnimDb_QueryTopNAnims(filter_json, 32)
    if result == "" || result == "[]"
        Trace("LastStage_Query", "line:"+list_index+" act:"+act+" "+oral_tag+" orgasm:"+list_query_orgasm+" results:0")
        return ""
    endif
    int arr = JValue.objectFromPrototype(result)
    if arr == 0
        Trace("LastStage_Query", "line:"+list_index+" bad result")
        return ""
    endif
    int count = JArray.count(arr)
    if count <= 0
        Trace("LastStage_Query", "line:"+list_index+" act:"+act+" results:0")
        JValue.release(arr)
        return ""
    endif
    String cur = ""
    if thread.Animation
        cur = thread.Animation.Registry
    endif
    int start = Utility.RandomInt(0, count - 1)
    String picked = ""
    int n = 0
    while n < count && picked == ""
        int row = JArray.getObj(arr, (start + n) % count)
        String reg = JMap.getStr(row, "_registry", "")
        if reg != "" && reg != cur && ResolveAnimation(sexlab, reg) != None
            picked = reg
        endif
        n += 1
    endwhile
    JValue.release(arr)
    if picked == ""
        Trace("LastStage_Query", "line:"+list_index+" act:"+act+" results:"+count+" none playable")
    else
        Trace("LastStage_Query", "line:"+list_index+" act:"+act+" "+oral_tag+" orgasm:"+list_query_orgasm+" results:"+count+" creatures:"+(creature_arr != 0)+" picked:"+picked)
    endif
    return picked
EndFunction

bool Function LastStage_TrySwitch()
    String reg = LastStage_PickRegistry()
    if reg == ""
        return false
    endif
    ; A directed line ("oral Sue to Mary"): put the cast in the order the pick was ranked for before it plays.
    list_editor_line = -1
    if list_index >= 0 && list_index < list_count
        Clean_Arm(list_index)
        ; Oral / clean: the receiver in the orgasm position the pick has for them; else the line's order.
        Actor seat_receiver = LastStage_LineReceiver(list_index)
        if seat_receiver == None || !SeatByMatrix(reg, OrgasmsFor(seat_receiver))
            LastStage_ApplyOrder(LastStage_OrderedCast(list_index))
        endif
    endif
    ; One-animation loop on P+: ResetScene to the playing scene is a no-op, so step back instead.
    if IsSexLabPPlus() && thread.Animation && thread.Animation.Registry == reg
        Trace("LastStage_TrySwitch", "--- P+ loop of one animation: back a stage")
        LastStage_Step(-1)
        return true
    endif
    list_switching = true
    if !WebUI_SwitchToRegistry(reg, true)
        LastStage_SwitchFailed()
        return false
    endif
    return true
EndFunction

String Function LastStage_PresetJson()
    int obj = JMap.object()
    int any = JArray.object()
    int suppress = JArray.object()
    int require_all = 0
    String act = LastStage_Act(list_index)
    if act == "cuddle"
        ; The editor applies the Intent pulldown's cuddle pick (index.html deApplyListPreset): its words, not a list here.
        JMap.setStr(obj, "intent", "cuddle")
    elseif act == "vaginal" || act == "anal"
        LastStage_AddStr(any, act)
        require_all = 1
    elseif act == "clean"
        ; The orgasm filter (only the receiver orgasms) narrows it; the oral tag keeps the list wide (2026-11-15). The
        ; editor's clean word starts on with this giver / receiver (index.html deApplyListPreset). No toys.
        LastStage_AddStr(any, "oral")
        LastStage_AddStr(suppress, "dildo")
        Actor[] cast_now = thread.Positions
        int cg = list_giver[list_index]
        int cr = list_receiver[list_index]
        if cg >= 0 && cr >= 0 && cg < cast_now.length && cr < cast_now.length
            JMap.setInt(obj, "clean", 1)
            JMap.setInt(obj, "clean_giver", cast_now[cg].GetFormID())
            JMap.setInt(obj, "clean_receiver", cast_now[cr].GetFormID())
            JMap.setStr(obj, "clean_part", list_parts[list_index])
        endif
    elseif act == "oral"
        String part = ""
        if list_index >= 0 && list_index < list_count
            part = list_parts[list_index]
        endif
        if part == "cock"
            LastStage_AddStr(any, "blowjob")
        elseif part == "pussy"
            LastStage_AddStr(any, "cunnilingus")
        else
            LastStage_AddStr(any, "oral")
            LastStage_AddStr(any, "blowjob")
            LastStage_AddStr(any, "cunnilingus")
        endif
    elseif act == "continue" && thread != None && thread.Positions.length == 1
        LastStage_AddStr(any, "masturbation")
        require_all = 1
    elseif act == "continue"
        LastStage_AddCsv(any, start_tags)
        LastStage_AddCsv(suppress, start_suppress)
        require_all = 1
    endif
    JMap.setObj(obj, "any", any)
    JMap.setObj(obj, "suppress", suppress)
    JMap.setInt(obj, "require_all", require_all)
    ; The Animation Selection gender pulldown: the line's orgasm mode (falls back to gender, then any, when empty).
    ; "cast": the "<receiver> orgasm" entry (index.html orgasm_actor_<formid>).
    String omode = LastStage_OrgasmMode(list_index)
    if omode == "cast" && list_query_orgasm_actor != None
        JMap.setStr(obj, "filter", "orgasm_actor_"+list_query_orgasm_actor.GetFormID())
    elseif omode != ""
        JMap.setStr(obj, "filter", "orgasm_"+omode)
    endif
    String json = ObjectToLowerCaseKeyJson(obj)
    JValue.release(obj)
    return json
EndFunction

Function LastStage_OpenEditor()
    list_preset_json = LastStage_PresetJson()
    list_editor_line = list_index
    list_editor_opened_at = Utility.GetCurrentRealTime()
    WebUI_TakeCancelSnapshot()
    SkyrimNet_SexLab_WebUI.Animation_Menu_Open(thread, self, LastStage_EditorActor())
    Trace("LastStage_OpenEditor", "line:"+list_index)
EndFunction

Function LastStage_NoteIntent()
    String act = LastStage_Act(list_index)
    if act == "next"
        act = LastStage_ChainAct()
    endif
    if act == "cuddle"
        intent = "cuddling"
    elseif act == "vaginal"
        intent = "vaginal sex"
    elseif act == "oral"
        intent = "oral sex"
    elseif act == "anal"
        intent = "anal sex"
    elseif act == "clean" && list_index >= 0 && list_index < list_count
        intent = "cleaning "+list_parts[list_index]
    elseif act == "continue" && thread != None && thread.Positions.length == 1
        intent = "masturbation"
    elseif act == "continue"
        intent = "group sex"
    endif
    Engine_PushIntent()
EndFunction

Function LastStage_ArmSwitch()
    if list_phase == 0
        return
    endif
    list_switching = true
    if list_prepared
        return
    endif
    list_saved_done = ending_done
    list_saved_target = ending_target
    list_saved_valid = true
    list_prepared = true
    Ending_Rearm()
EndFunction

; The scene can reach its ending again. Before the stage moves: the timer pull-back must not land on a fresh timer.
Function Ending_Rearm()
    ending_done = false
    if ending_actor != None && ending_target > 0 && SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) >= ending_target
        ending_target = SkyrimNet_SexLab_OrgasmEngine.GetOrgasmCount(ending_actor) + 1
    endif
    ending_hold_pending = false
    ending_jump_retried = false
    ; A jump still owed its final-stage event: none comes now; the stash's window flushes on its own.
    jump_narrate = false
    jump_event_sent = false
    ending_watching = false
    ending_watch_anim = None
    ; The engine's copy too: its end hold (NoteEndReached) and early final roll read the new target.
    Engine_SetEndingTarget()
    LastStage_ReleaseTimer()
EndFunction

; Stage by enjoyment: the player can step back off the final stage and the normal modes apply again. A list switch has
; re-armed already, and its stage move must not close the list under it.
bool Function Ending_CanLeaveFinal()
    ; End state (victim scene): a stage key leaves it as it leaves the final stage.
    if !list_switching && ending_end_state
        return true
    endif
    return !list_switching && IsFinalStage() && SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.enjoyment.stage_advance_primary_enjoyment", true)
EndFunction

Function Ending_LeaveFinal()
    Trace("Ending_LeaveFinal", "stage:"+thread.Stage+"/"+Engine_StageCount()+" done:"+ending_done)
    LastStage_Close()
    Ending_Rearm()
EndFunction

Function LastStage_OnSwitched()
    Clean_EndForSwitch("switched")
    String reg = ""
    if thread != None && thread.Animation != None
        reg = thread.Animation.Registry
    endif
    ; The entry this switch plays (repeats): its intent is the one the lookups below find.
    ChainSyncPos(reg)
    ChainEntryToIntent(chain_pos)
    bool explicit = ai_explicit
    ai_explicit = false
    ; An armed clean (a clean list line, the editor's clean word, a Clean cock / pussy action) begins on its switch,
    ; list or not. Each animation keeps the intent it joined the list with (AnimIntent_*).
    if list_phase == 0
        if !explicit
            AnimIntent_Apply(reg)
        elseif !clean_pending && !ai_commit_intent_changed
            ; An editor pick of a listed animation, clean word off and intent untouched: its stored intent.
            int ai = AnimIntent_Find(reg)
            if ai >= 0 && !AnimIntent_IsMouth(ai) && ai_intents[ai] != ""
                intent = ai_intents[ai]
            endif
            ; A stamped oral / anal / vaginal to someone: seat the pair, unless the commit's orgasm matrix did.
            if ai >= 0 && !seat_done_for_switch
                AnimIntent_Seat(ai)
            endif
        endif
        ai_commit_intent_changed = false
        if clean_pending
            Clean_Begin()
        endif
        AnimIntent_Note(reg)
        return
    endif
    ; "next" plays the chain's next animation: the intent it joined with, when it has one.
    if LastStage_Act(list_index) == "next" && AnimIntent_Find(reg) >= 0
        AnimIntent_Apply(reg)
    else
        LastStage_NoteIntent()
    endif
    LastStage_Close()
    if clean_pending
        Clean_Begin()
        AnimIntent_Note(reg)
        return
    endif
    AnimIntent_Note(reg)
    Engine_SetStageInputs()
    if IsFinalStage()
        LastStage_Begin()
    endif
EndFunction

; ---- Orgasm matrix seating (2026-11-15) ----

; The "{name} orgasm" matrix: only who orgasms (parallel to thread.Positions; 1 must, 0 must not).
Int[] Function OrgasmsFor(Actor who)
    Actor[] positions = thread.Positions
    Int[] orgasms = Utility.CreateIntArray(positions.length)
    int i = 0
    while i < positions.length
        orgasms[i] = (positions[i] == who) as int
        i += 1
    endwhile
    return orgasms
EndFunction

; The GenderPanel's orgasm words sent with a Description Editor pick (_orgasm_matrix: [{_form_id, _orgasm 1|0}]),
; parallel to thread.Positions: 1 must, 0 must not, -1 either (grey / not listed). None when no actor is set.
Int[] Function OrgasmsFromMatrix(int jarr)
    Actor[] positions = thread.Positions
    int n = positions.length
    Int[] orgasms = Utility.CreateIntArray(n, -1)
    bool any = false
    int count = JArray.count(jarr)
    int k = 0
    while k < count
        int entry = JArray.getObj(jarr, k)
        Actor who = Game.GetFormEx(JMap.getInt(entry, "_form_id", 0)) as Actor
        int idx = -1
        if who != None
            idx = positions.Find(who)
        endif
        if idx >= 0
            orgasms[idx] = (JMap.getInt(entry, "_orgasm", 0) != 0) as int
            any = true
        endif
        k += 1
    endwhile
    if !any
        return None
    endif
    return orgasms
EndFunction

; Seats the cast for reg by an orgasm matrix (orgasms parallel to thread.Positions: 1 must, 0 must not, -1 either):
; orgasm actors in orgasm positions their sex fits (penis / pussy, futa either), no-orgasm ones in no-orgasm positions,
; either ones anywhere their sex fits (AnimDb_SeatForMatrix). True when the cast already sits so or the reorder took;
; false when no seating exists (creature casts are left alone).
; firstActor (2026-11-17, the Intent pulldown's receiver): sits in position 0. anySex: no sex test (gender match grey).
bool Function SeatByMatrix(String reg, Int[] orgasms, Actor firstActor = None, bool anySex = false)
    if thread == None || reg == "" || sexlab == None
        return false
    endif
    Actor[] positions = thread.Positions
    int n = positions.length
    if n < 2 || orgasms.length != n
        return false
    endif
    int[] sexes = Utility.CreateIntArray(n)
    int i = 0
    while i < n
        int g = CastGender(sexlab, positions[i])
        if g >= 2
            return false
        endif
        if IsIntersex(sexlab, positions[i])
            g = 2
        endif
        sexes[i] = g
        i += 1
    endwhile
    int first = -1
    if firstActor != None
        first = positions.Find(firstActor)
    endif
    int[] seat
    if first >= 0 || anySex
        seat = SkyrimNet_SexLab_AnimDb.AnimDb_SeatForMatrixEx(reg, sexes, orgasms, first, anySex)
    else
        seat = SkyrimNet_SexLab_AnimDb.AnimDb_SeatForMatrix(reg, sexes, orgasms)
    endif
    if seat.length != n
        Trace("SeatByMatrix", reg+": no seating fits the orgasm matrix")
        return false
    endif
    Actor[] want = PapyrusUtil.ActorArray(n)
    bool same = true
    i = 0
    while i < n
        want[seat[i]] = positions[i]
        if seat[i] != i
            same = false
        endif
        i += 1
    endwhile
    if same
        return true
    endif
    if n == 2
        return LastStage_ApplyOrder(want)
    endif
    if IsSexLabPPlus()
        Trace("SeatByMatrix", "P+: "+n+" actors are not reordered")
        return false
    endif
    Trace("SeatByMatrix", reg+": reorder "+n+" actors, pos0 "+GetDisplayName(want[0]))
    thread.ChangeActors(want)
    WaitForActorChangeRefresh()
    return true
EndFunction

; ---- Per-animation intent (2026-11-15; acts from the editor's Intent pulldown 2026-11-16) ----

Function AnimIntent_Clear()
    ai_count = 0
    ai_last_reg = ""
    ai_explicit = false
    ai_commit_intent_changed = false
EndFunction

Function AnimIntent_Ensure()
    if !ai_regs
        ai_regs = new String[64]
        ai_intents = new String[64]
        ai_acts = new String[64]
        ai_givers = new Actor[64]
        ai_receivers = new Actor[64]
        ai_parts = new String[64]
        ai_count = 0
    elseif !ai_acts || ai_acts.length != ai_regs.length
        ; A save from before 2026-11-16: no act column. Entries with a giver were cleans.
        ai_acts = Utility.CreateStringArray(ai_regs.length)
        int k = 0
        while k < ai_count
            if ai_givers[k] != None
                ai_acts[k] = "clean"
            endif
            k += 1
        endwhile
    endif
EndFunction

; The entry's index, -1 for none (Papyrus string compares ignore case).
int Function AnimIntent_Find(String reg)
    if reg == "" || !ai_regs
        return -1
    endif
    int i = 0
    while i < ai_count
        if ai_regs[i] == reg
            return i
        endif
        i += 1
    endwhile
    return -1
EndFunction

; A clean / prepare entry: its giver, receiver and part arm the mouth mode (Clean_ArmActors).
bool Function AnimIntent_IsMouth(int i)
    AnimIntent_Ensure()
    if i < 0 || i >= ai_count || ai_givers[i] == None || ai_receivers[i] == None
        return false
    endif
    return ai_acts[i] == "clean" || ai_acts[i] == "prepare"
EndFunction

; "Pussy" / "COCK" -> "pussy" / "cock" (Papyrus == ignores case; the narration must not show the action's case).
String Function MouthPartWord(String part)
    if part == "pussy"
        return "pussy"
    elseif part == "cock"
        return "cock"
    endif
    return part
EndFunction

; Stores reg's intent text, act and actors (c_giver None: undirected). Full table: the oldest entry goes.
Function AnimIntent_Set(String reg, String a_intent, String act, Actor c_giver, Actor c_receiver, String part)
    if reg == ""
        return
    endif
    AnimIntent_Ensure()
    int i = AnimIntent_Find(reg)
    if i < 0
        if ai_count >= ai_regs.length
            AnimIntent_RemoveAt(0)
        endif
        i = ai_count
        ai_count += 1
    endif
    ai_regs[i] = reg
    ai_intents[i] = a_intent
    ai_acts[i] = act
    ai_givers[i] = c_giver
    ai_receivers[i] = c_receiver
    ai_parts[i] = MouthPartWord(part)
EndFunction

Function AnimIntent_RemoveAt(int idx)
    if idx < 0 || idx >= ai_count
        return
    endif
    AnimIntent_Ensure()
    int i = idx
    while i < ai_count - 1
        ai_regs[i] = ai_regs[i + 1]
        ai_intents[i] = ai_intents[i + 1]
        ai_acts[i] = ai_acts[i + 1]
        ai_givers[i] = ai_givers[i + 1]
        ai_receivers[i] = ai_receivers[i + 1]
        ai_parts[i] = ai_parts[i + 1]
        i += 1
    endwhile
    ai_count -= 1
    ai_regs[ai_count] = ""
    ai_intents[ai_count] = ""
    ai_acts[ai_count] = ""
    ai_givers[ai_count] = None
    ai_receivers[ai_count] = None
    ai_parts[ai_count] = ""
EndFunction

; reg takes the scene's current intent, and the clean / prepare when one is armed or playing. An act the editor
; stamped (oral to X, kissing, ...) stays while the intent text is still its own.
Function AnimIntent_Note(String reg)
    if (clean_active || clean_pending) && clean_giver != None && clean_receiver != None && clean_part != ""
        AnimIntent_Set(reg, intent, clean_kind, clean_giver, clean_receiver, clean_part)
    else
        int i = AnimIntent_Find(reg)
        ; The scene has no intent text of its own (a Scene Creator start sends ""; 2026-11-18 log): the stamp's text
        ; becomes the scene's instead of being wiped.
        if i >= 0 && !AnimIntent_IsMouth(i) && ai_acts[i] != "" && (ai_intents[i] == "" || ai_intents[i] == intent || intent == "")
            if intent == "" && ai_intents[i] != ""
                intent = ai_intents[i]
            endif
            ai_last_reg = reg
            Trace("AnimIntent_Note", reg+" keeps act:"+ai_acts[i]+" intent:"+intent)
            Engine_PushIntent()
            return
        endif
        AnimIntent_Set(reg, intent, "", None, None, "")
    endif
    ai_last_reg = reg
    Trace("AnimIntent_Note", reg+" intent:"+intent+" "+clean_kind+":"+clean_part)
    Engine_PushIntent()
EndFunction

; reg plays: its stored intent comes back and a stored clean / prepare is armed (the caller begins it); a directed act
; (oral / anal / vaginal to someone) seats the pair for it. No entry: it takes the current intent (AnimIntent_Note).
Function AnimIntent_Apply(String reg)
    int i = AnimIntent_Find(reg)
    if i < 0
        AnimIntent_Note(reg)
        return
    endif
    ai_last_reg = reg
    if ai_intents[i] != ""
        intent = ai_intents[i]
    endif
    if AnimIntent_IsMouth(i)
        if !(clean_active && clean_anim == reg) && !Clean_ArmActors(ai_givers[i], ai_receivers[i], ai_parts[i], ai_acts[i])
            ; An actor left the cast: no clean / prepare any more.
            ai_acts[i] = ""
            ai_givers[i] = None
            ai_receivers[i] = None
            ai_parts[i] = ""
        endif
    else
        AnimIntent_Seat(i)
    endif
    Trace("AnimIntent_Apply", reg+" intent:"+intent+" act:"+ai_acts[i]+" part:"+ai_parts[i])
    Engine_PushIntent()
EndFunction

; A directed oral / anal / vaginal entry of a two-actor cast: SexLab's position 0 takes the receiver (an oral of a cock:
; the giver), as LastStage_OrderedCast does for a list line.
Function AnimIntent_Seat(int i)
    if thread == None || i < 0 || i >= ai_count || ai_givers[i] == None || ai_receivers[i] == None
        return
    endif
    String act = ai_acts[i]
    if act != "oral" && act != "anal" && act != "vaginal"
        return
    endif
    Actor[] positions = thread.Positions
    if positions.length != 2 || positions.Find(ai_givers[i]) < 0 || positions.Find(ai_receivers[i]) < 0
        return
    endif
    ; An oral (2026-11-18): the receiver takes the animation's orgasm slot when its positions say which one that is,
    ; by sex first, else any sex (an entry picked with gender grey: "oral to Coralyn" on a blowjob). The position
    ; rule below would put a pussy's receiver in a blowjob's mouth slot.
    if act == "oral"
        String oral_reg = ai_regs[i]
        if SeatByMatrix(oral_reg, OrgasmsFor(ai_receivers[i])) || SeatByMatrix(oral_reg, OrgasmsFor(ai_receivers[i]), None, true)
            return
        endif
    endif
    Actor[] want = new Actor[2]
    want[0] = ai_receivers[i]
    want[1] = ai_givers[i]
    if act == "oral" && ai_parts[i] == "cock"
        want[0] = ai_givers[i]
        want[1] = ai_receivers[i]
    endif
    LastStage_ApplyOrder(want)
EndFunction

; Engine_SetStageInputs saw another animation (a chain step, a hotkey, SexLab): restore its intent and clean.
Function AnimIntent_OnNewAnimation(String reg)
    if reg == "" || list_switching
        return
    endif
    ; Repeats (2026-11-17): the same registry as another chain entry is a new animation too.
    bool moved = ChainSyncPos(reg)
    if reg == ai_last_reg && !moved
        return
    endif
    ChainEntryToIntent(chain_pos)
    AnimIntent_Apply(reg)
    if clean_pending && !clean_active
        Clean_Begin()
    endif
EndFunction

; The selected list changed (SetChain): entries that left it go, except the playing animation's.
Function AnimIntent_Prune()
    String cur = ""
    if thread != None && thread.Animation != None
        cur = thread.Animation.Registry
    endif
    int i = ai_count - 1
    while i >= 0
        String reg = ai_regs[i]
        if reg != cur && ChainIndexOf(reg) < 0
            Trace("AnimIntent_Prune", reg+" left the list (intent:"+ai_intents[i]+")")
            AnimIntent_RemoveAt(i)
        endif
        i -= 1
    endwhile
EndFunction

; _chain_intents (the editor's Intent pulldown, stamped on a row when it joined the list):
; [{_registry, _act, _intent, _giver, _receiver, _part}]. Rows without an _act keep what the scene noted. A directed
; act whose actors left the cast keeps its text only.
Function AnimIntent_FromChainJson(int arr)
    if arr == 0
        return
    endif
    ; Scene_Creator.FinishStartScene hands the start's rows over before the thread is bound: no cast check then.
    Actor[] positions
    if thread != None
        positions = thread.Positions
    endif
    int n = JArray.count(arr)
    int k = 0
    while k < n
        int e = JArray.getObj(arr, k)
        String reg = JMap.getStr(e, "_registry", "")
        String act = JMap.getStr(e, "_act", "")
        if reg != "" && act != ""
            Actor g = Game.GetFormEx(JMap.getInt(e, "_giver", 0)) as Actor
            Actor r = Game.GetFormEx(JMap.getInt(e, "_receiver", 0)) as Actor
            String part = JMap.getStr(e, "_part", "")
            if g == None || r == None || g == r || (positions && (positions.Find(g) < 0 || positions.Find(r) < 0))
                g = None
                r = None
                part = ""
                if act == "clean" || act == "prepare"
                    act = "oral"
                endif
            endif
            String text = JMap.getStr(e, "_intent", "")
            ; The entry's own intent (_index, 2026-11-17; an older page: the row order when it names the same reg).
            int idx = JMap.getInt(e, "_index", k)
            if idx >= 0 && idx < chain_count && ce_acts && chain_registries[idx] == reg
                ce_intents[idx] = text
                ce_acts[idx] = act
                ce_givers[idx] = g
                ce_receivers[idx] = r
                ce_parts[idx] = MouthPartWord(part)
            endif
            int i = AnimIntent_Find(reg)
            ; The playing clean / prepare stays the scene's own (the editor's pick commit decides it with _clean).
            if !(i >= 0 && clean_active && clean_anim == reg)
                AnimIntent_Set(reg, text, act, g, r, part)
                Trace("AnimIntent_FromChainJson", reg+" entry:"+idx+" act:"+act+" intent:"+text+" part:"+part)
            endif
        endif
        k += 1
    endwhile
EndFunction

; Scene state: the chain's per-entry intents, the same shape as the editor's _chain_intents
; ([{_index, _registry, _act, _intent, _giver, _receiver, _part}], entries with an act only).
int Function ChainIntentsStateArray()
    int arr = SNSL_JArray.object()
    if !ce_acts
        return arr
    endif
    int i = 0
    while i < chain_count
        if ce_acts[i] != ""
            int o = SNSL_JMap.object()
            SNSL_JMap.setInt(o, "_index", i)
            SNSL_JMap.setStr(o, "_registry", chain_registries[i])
            SNSL_JMap.setStr(o, "_act", ce_acts[i])
            SNSL_JMap.setStr(o, "_intent", ce_intents[i])
            if ce_givers[i] != None && ce_receivers[i] != None
                SNSL_JMap.setInt(o, "_giver", ce_givers[i].GetFormID())
                SNSL_JMap.setInt(o, "_receiver", ce_receivers[i].GetFormID())
                SNSL_JMap.setStr(o, "_part", ce_parts[i])
            endif
            SNSL_JArray.addObj(arr, o)
        endif
        i += 1
    endwhile
    return arr
EndFunction

; Scene state for the Description Editor rows: [{_registry, _intent, _act, _clean, _giver, _receiver, _part}]
; (_clean 1: a clean / prepare row, its kind in _act).
int Function AnimIntent_StateArray()
    AnimIntent_Ensure()
    int arr = SNSL_JArray.object()
    int i = 0
    while i < ai_count
        int o = SNSL_JMap.object()
        SNSL_JMap.setStr(o, "_registry", ai_regs[i])
        SNSL_JMap.setStr(o, "_intent", ai_intents[i])
        SNSL_JMap.setStr(o, "_act", ai_acts[i])
        SNSL_JMap.setInt(o, "_clean", AnimIntent_IsMouth(i) as int)
        if ai_givers[i] != None && ai_receivers[i] != None
            SNSL_JMap.setInt(o, "_giver", ai_givers[i].GetFormID())
            SNSL_JMap.setInt(o, "_receiver", ai_receivers[i].GetFormID())
            SNSL_JMap.setStr(o, "_part", ai_parts[i])
        endif
        SNSL_JArray.addObj(arr, o)
        i += 1
    endwhile
    return arr
EndFunction

; ---- Clean (2026-11-14) ----

; The engine's HUD label / speed lock for the mouth mode: "cleaning" or "preparing" (off: both off).
Function Clean_EngineMode(bool on)
    SkyrimNet_SexLab_OrgasmEngine.SetSceneCleaning(sid, on && clean_kind != "prepare")
    SkyrimNet_SexLab_OrgasmEngine.SetScenePreparing(sid, on && clean_kind == "prepare")
    Engine_PushIntent()
EndFunction

; "cleaning" / "preparing".
String Function Clean_Verb()
    if clean_kind == "prepare"
        return "preparing"
    endif
    return "cleaning"
EndFunction

; The switch to a clean animation played: nobody is expected to orgasm (Engine_SetSkills reads clean_active), so
; passive gain stops and the no-primary path holds the stages; Clean_Poll ends it after sexlab.clean.seconds.
; Prepare: only the preparer is not expected; the prepared keeps passive gain (Engine_SetSkills).
Function Clean_Begin()
    clean_active = true
    clean_pending = false
    clean_stage_secs = SkyrimNetApi.GetConfigInt("Plugin_SkyrimNet_SexLab", "sexlab.clean.seconds", 10) as float
    if clean_stage_secs < 3.0
        clean_stage_secs = 3.0
    endif
    ; Three or more stages: the stages are the clock (Clean_AtListStage). Fewer: three stage lengths.
    clean_left = 0.0
    if Engine_StageCount() < 3
        clean_left = clean_stage_secs * 3.0
    endif
    clean_tick_at = Utility.GetCurrentRealTime()
    clean_anim = ""
    if thread != None && thread.Animation != None
        clean_anim = thread.Animation.Registry
    endif
    if clean_part != ""
        intent = Clean_Verb()+" "+clean_part
    endif
    Engine_SetSkills()
    Clean_EngineMode(true)
    Trace("Clean_Begin",clean_kind+": "+GetDisplayName(clean_giver)+" -> "+GetDisplayName(clean_receiver)+" "+clean_part+" stage:"+thread.Stage+"/"+Engine_StageCount()+" every "+clean_stage_secs+"s timer:"+clean_left+"s")
    RegisterForSingleUpdate(1.0)
EndFunction

Function Clean_Clear()
    if clean_active
        Clean_EngineMode(false)
    endif
    clean_kind = "clean"
    clean_active = false
    clean_pending = false
    clean_narrated = false
    clean_left = 0.0
    clean_tick_at = 0.0
    clean_giver = None
    clean_receiver = None
    clean_part = ""
    clean_anim = ""
EndFunction

; Any switch away from a clean (Description Editor, a chain, a hotkey) ends it before the new animation loads:
; orgasm counts again and its timer can no longer end the scene mid-switch (2026-11-15 log: Clean_Finish ran
; EndAnimation during the SetAnimation of a hand-picked animation and left one actor stuck). A clean line armed for
; this switch (clean_pending) keeps its giver / receiver / part.
Function Clean_EndForSwitch(String why)
    if !clean_active
        return
    endif
    Trace("Clean_EndForSwitch", why+": "+clean_kind+" "+GetDisplayName(clean_receiver)+" "+clean_part+" pending:"+clean_pending)
    Clean_EngineMode(false)
    clean_active = false
    clean_left = 0.0
    if !clean_pending
        Clean_Clear()
    endif
    Engine_SetSkills()
EndFunction

; The clean is active and its animation is still the one playing.
bool Function Clean_Owns()
    if !clean_active || thread == None || thread.Animation == None
        return false
    endif
    return clean_anim == "" || thread.Animation.Registry == clean_anim
EndFunction

; LastStage_TrySwitch, before the position swap: a clean line keeps its giver / receiver / part as actors.
Function Clean_Arm(int line)
    clean_pending = false
    if line < 0 || line >= list_count || LastStage_Act(line) != "clean" || thread == None
        return
    endif
    Actor[] positions = thread.Positions
    int g = list_giver[line]
    int r = list_receiver[line]
    if g < 0 || r < 0 || g >= positions.length || r >= positions.length
        return
    endif
    Clean_ArmActors(positions[g], positions[r], list_parts[line])
EndFunction

; The next switch (or the scene start) plays as a clean (kind "prepare": a prepare) of receiver's part by giver. Both
; must be in the cast.
bool Function Clean_ArmActors(Actor c_giver, Actor c_receiver, String part, String kind = "clean")
    clean_pending = false
    part = MouthPartWord(part)
    if thread == None || c_giver == None || c_receiver == None || c_giver == c_receiver || (part != "cock" && part != "pussy")
        return false
    endif
    if thread.Positions.Find(c_giver) < 0 || thread.Positions.Find(c_receiver) < 0
        Trace("Clean_ArmActors", "not in the cast: "+GetDisplayName(c_giver)+" / "+GetDisplayName(c_receiver))
        return false
    endif
    clean_giver = c_giver
    clean_receiver = c_receiver
    clean_part = part
    clean_kind = Clean_KindWord(kind)
    clean_narrated = false
    clean_pending = true
    Trace("Clean_Arm", clean_kind+": "+GetDisplayName(clean_giver)+" -> "+GetDisplayName(clean_receiver)+" "+clean_part)
    return true
EndFunction

; "clean" unless kind is "prepare".
String Function Clean_KindWord(String kind)
    if kind == "prepare"
        return "prepare"
    endif
    return "clean"
EndFunction

; ApplyWebUICommit's _clean (the editor's Intent pulldown, the pick row's intent): arms the pick's clean or prepare
; (_kind "prepare"), or (an empty object) none.
Function Clean_FromCommit(int clean_obj)
    clean_pending = false
    if clean_obj == 0
        return
    endif
    Actor c_giver = Game.GetFormEx(JMap.getInt(clean_obj, "_giver", 0)) as Actor
    Actor c_receiver = Game.GetFormEx(JMap.getInt(clean_obj, "_receiver", 0)) as Actor
    String part = JMap.getStr(clean_obj, "_part", "")
    if c_giver != None || c_receiver != None || part != ""
        Clean_ArmActors(c_giver, c_receiver, part, JMap.getStr(clean_obj, "_kind", "clean"))
    endif
EndFunction

; Scene_Creator.FinishStartScene: the scene opens with a clean or prepare (AnimationStart begins it). None / "" for none.
Function SetStartClean(Actor c_giver, Actor c_receiver, String part, String kind = "clean")
    clean_at_start = c_giver != None && c_receiver != None && part != ""
    if !clean_at_start
        return
    endif
    clean_giver = c_giver
    clean_receiver = c_receiver
    clean_part = MouthPartWord(part)
    clean_kind = Clean_KindWord(kind)
    clean_narrated = false
    Trace("SetStartClean", clean_kind+": "+GetDisplayName(c_giver)+" -> "+GetDisplayName(c_receiver)+" "+clean_part)
EndFunction

; A Clean / Prepare cock or pussy action between two actors of this scene (Actions.CleanScene / PrepareScene): pick an
; oral animation built around the receiver's orgasm, order the cast, arm the clean (kind "prepare": a prepare), and
; switch. False when nothing fits.
bool Function Clean_FromAction(Actor c_giver, Actor c_receiver, String part, String kind = "clean")
    if thread == None || sexlab == None || list_switching
        return false
    endif
    kind = Clean_KindWord(kind)
    ; Already this clean: nothing to switch (2026-11-15: a repeated "clean Nia's pussy" re-queried and switched the
    ; playing clean to a dildo animation).
    if Clean_Owns() && clean_giver == c_giver && clean_receiver == c_receiver && clean_part == part && clean_kind == kind
        Trace("Clean_FromAction", "already "+Clean_Verb()+": "+GetDisplayName(c_giver)+" -> "+GetDisplayName(c_receiver)+" "+part)
        return true
    endif
    if !Clean_ArmActors(c_giver, c_receiver, part, kind)
        return false
    endif
    part = clean_part
    ; The order LastStage_OrderedCast ranks a clean line in: the giver first for a cock, the receiver first for a pussy.
    Actor[] cast = new Actor[2]
    cast[0] = c_giver
    cast[1] = c_receiver
    if part == "pussy"
        cast[0] = c_receiver
        cast[1] = c_giver
    endif
    if thread.Positions.length != 2
        Trace("Clean_FromAction", "only two-actor scenes: "+thread.Positions.length+" actors")
        Clean_Clear()
        return false
    endif
    String want = "blowjob"
    String other = "cunnilingus"
    if part == "pussy"
        want = "cunnilingus"
        other = "blowjob"
    endif
    ; The orgasm matrix: only the receiver orgasms (same-sex pairs too).
    String omode = "cast"
    list_query_orgasm_actor = c_receiver
    String reg = LastStage_QueryPreferOrgasm("clean", cast, want, "", omode)
    if reg == ""
        reg = LastStage_QueryPreferOrgasm("clean", cast, "oral", other, omode)
    endif
    if reg == ""
        Trace("Clean_FromAction", "no animation for "+GetDisplayName(c_giver)+" "+Clean_Verb()+" "+GetDisplayName(c_receiver)+" "+part)
        Clean_Clear()
        return false
    endif
    ; A list on screen: this switch is its choice (LastStage_OnSwitched closes it and begins the clean).
    if list_phase != 0
        LastStage_ArmSwitch()
    endif
    if !SeatByMatrix(reg, OrgasmsFor(c_receiver))
        LastStage_ApplyOrder(cast)
    endif
    ai_explicit = true
    if !WebUI_SwitchToRegistry(reg, true)
        ai_explicit = false
        Clean_Clear()
        if list_phase != 0
            LastStage_SwitchFailed()
        endif
        return false
    endif
    return true
EndFunction

; "Mary cleans Bob's cock with her mouth." / "Mary prepares Bob's cock with her mouth." "" without a giver / receiver.
String Function Clean_Sentence()
    if clean_giver == None || clean_receiver == None
        return ""
    endif
    String part = clean_part
    if part == ""
        part = "body"
    endif
    String verb = " cleans "
    if clean_kind == "prepare"
        verb = " prepares "
    endif
    return GetDisplayName(clean_giver)+verb+GetDisplayName(clean_receiver)+"'s "+part+" with "+PossessivePronoun(clean_giver)+" mouth."
EndFunction

; The scene-start line of a clean: "Coralyn starts cleaning Bob's cock, by <the animation's stage description>"
; (2026-11-15: replaces the plain clean sentence at a scene start).
String Function Clean_StartSentence()
    if clean_giver == None || clean_receiver == None
        return ""
    endif
    String part = clean_part
    if part == ""
        part = "body"
    endif
    String line = GetDisplayName(clean_giver)+" starts "+Clean_Verb()+" "+GetDisplayName(clean_receiver)+"'s "+part
    String desc = GetDescription()
    if desc == ""
        return line+"."
    endif
    return line+", by "+desc
EndFunction

; OnUpdate: counts down unpaused time; at 0 clears the cleaned part's cum and ends the animation.
Function Clean_Poll()
    if !clean_active
        return
    endif
    if thread == None
        Clean_Clear()
        return
    endif
    if !Clean_Owns()
        Clean_EndForSwitch("another animation plays")
        return
    endif
    if Clean_AtListStage()
        Clean_Finish("past stage 2")
        return
    endif
    ; Three or more stages: no timer, the no-primary hold moves the stages (Victim_Poll, clean_stage_secs).
    if Engine_StageCount() >= 3
        clean_tick_at = Utility.GetCurrentRealTime()
        RegisterForSingleUpdate(1.0)
        return
    endif
    float now = Utility.GetCurrentRealTime()
    if !scene_paused && !Utility.IsInMenuMode() && !SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
        clean_left -= now - clean_tick_at
    endif
    clean_tick_at = now
    if clean_left > 0.0
        RegisterForSingleUpdate(1.0)
        return
    endif
    Clean_Finish("timer")
EndFunction

; A clean / prepare plays stages 1 and 2; Victim_Poll opens the list when stage 2's hold runs out (2026-11-18). A stage
; past 2 (the stage key, or a 3-stage animation's final stage) ends it at once. A two-stage animation: the final stage
; (it ran on the timer); one stage: the timer alone.
bool Function Clean_AtListStage()
    if !Clean_Owns()
        return false
    endif
    int count = Engine_StageCount()
    if count >= 3
        return thread.Stage >= 3
    endif
    return count == 2 && thread.Stage >= count
EndFunction

; The clean is over (timer, out of non-orgasm stages): wipe a cleaned pussy's cum, then the last-stage list holds this
; stage and asks what comes next (2026-11-15: a clean ends without an orgasm, so a scene can go on into sex). Once an
; actor is at their orgasm limit the AI may only stop, cuddle or clean (LastStage_AiLimited). Where the list cannot
; run (P+ < 2.17, no animation) the animation ends as before.
; Prepare (2026-11-16): no cum wiped; the list offers stop plus the sex the preparing leads to (list_after_prepare).
Function Clean_Finish(String why)
    Trace("Clean_Finish", why+": "+clean_kind+" "+GetDisplayName(clean_receiver)+" "+clean_part+" stage:"+thread.Stage+"/"+Engine_StageCount())
    list_after_prepare = false
    if clean_kind == "prepare"
        list_after_prepare = clean_giver != None && clean_receiver != None
        prep_giver = clean_giver
        prep_receiver = clean_receiver
        prep_part = clean_part
    elseif clean_receiver != None && clean_part == "pussy"
        SkyrimNet_SexLab_Decorators.ClearCumPart(clean_receiver, "pussy")
    endif
    if thread == None
        Clean_Clear()
        return
    endif
    ; Not the final stage: the list holds this stage, and the engine's enjoyment moves stop with it (2026-11-15 log:
    ; the list at 2/5 rode on to 5/5 and opened again). The hold goes on before the clean clears: in between the
    ; engine had a primary again and moved the stage by enjoyment (2026-11-15 12:39 log: 4 -> 1/5 before the hold).
    list_after_clean = true
    SkyrimNet_SexLab_OrgasmEngine.SetEndHold(sid, true)
    Clean_Clear()
    Engine_SetSkills()
    LastStage_Begin()
    if list_phase == 0
        Trace("Clean_Finish", "no list: end")
        list_after_clean = false
        list_after_prepare = false
        SkyrimNet_SexLab_OrgasmEngine.SetEndHold(sid, false)
        thread.EndAnimation()
    endif
EndFunction

Function LastStage_SwitchFailed()
    if list_saved_valid
        ending_done = list_saved_done
        ending_target = list_saved_target
        list_saved_valid = false
        Engine_SetEndingTarget()
    endif
    list_prepared = false
    list_switching = false
    if clean_pending && !clean_active
        Clean_Clear()
    endif
    ; The options list mid-scene never held the stage.
    if list_phase != 0 && !list_mid
        LastStage_Hold()
    endif
EndFunction

Function LastStage_Consider()
    ; Num 4's move back is pending (Back_Poll): still on the final stage, but not a new last stage.
    if back_pending != 0 && thread != None && thread.Stage != back_from
        Trace("LastStage_Consider", "back: stage "+back_from+" -> "+thread.Stage)
        Back_Clear()
    endif
    if list_switching || back_pending != 0
        return
    endif
    String reg = ""
    if thread.Animation
        reg = thread.Animation.Registry
    endif
    ; Options list (mid-scene): stays up while the stages move; the final stage keeps it as the last-stage list. A new
    ; animation from elsewhere closes it (its lines were for the old one).
    if list_mid && list_phase != 0
        if list_anim != reg
            LastStage_Close()
        elseif !IsFinalStage()
            return
        else
            LastStage_MidToLast()
            return
        endif
    endif
    ; End state (victim scene): the list stays up on its stage until a pick, Num 4, its timer or a new animation.
    if (ending_end_state || list_after_clean) && list_phase != 0 && list_anim == reg && !IsFinalStage()
        return
    endif
    if !IsFinalStage()
        if list_phase != 0
            LastStage_Close()
        endif
        return
    endif
    if list_phase != 0 && list_anim == reg
        return
    endif
    LastStage_Begin()
EndFunction

Function LastStage_OnDecision(int choice)
    if list_phase != 1
        return
    endif
    ; The player let go of the driven NPC while it decided: drop the options list instead of showing or committing it.
    if list_mid && !LastStage_SeesList()
        Trace("LastStage_OnDecision", "options list dropped: player no longer sees it")
        LastStage_Close()
        return
    endif
    if choice < 0 || choice >= list_count
        ; No answer (AI off, failed, no NPC): the options list starts on its first non-stop line, so a habitual press
        ; does not end the scene; the last-stage list keeps stop.
        choice = 0
        if list_options && list_count > 1
            choice = 1
        endif
    endif
    list_index = choice
    ; A chained animation left (added while the NPC decided): its top line replaces the NPC's choice (even stop).
    if LastStage_ChainNext() != ""
        list_index = LINE_NEXT
    endif
    list_phase = 2
    LastStage_Snapshot()
    if list_ui
        LastStage_ShowList(list_index)
    endif
    Trace("LastStage_OnDecision", "line:"+list_index+" ui:"+list_ui)
EndFunction

Function LastStage_OnMove(int choice)
    if list_phase == 2 && list_ui && LastStage_IsLine(choice)
        list_index = choice
    endif
    ; A new choice gets the editor again when its wait runs out (LastStage_OnIdle).
    list_deadline_editor = false
    ; A running deadline never picks within the dashboard's wait of a move.
    if list_running
        float soonest = Utility.GetCurrentRealTime() + SkyrimNetApi.GetConfigFloat("Plugin_SkyrimNet_SexLab", "sexlab.hud.list_wait_seconds", 10.0)
        if list_deadline < soonest
            list_deadline = soonest
        endif
    endif
EndFunction

Function LastStage_OnSelect(int choice)
    if list_phase != 2 || !list_ui
        return
    endif
    if LastStage_IsLine(choice)
        list_index = choice
    endif
    LastStage_Commit(false)
EndFunction

; The player left the last-stage list alone for sexlab.hud.list_wait_seconds (2026-12-16): start the highlighted line,
; moved to or not, once no dialogue is waiting or playing (Ending_Poll's test). The HUD asks again every second.
; The deadline's path: the editor opens once; closed without a pick, the next idle picks on its own.
Function LastStage_OnIdle(int choice)
    if list_phase != 2 || !list_ui || list_mid || ending_mid || list_switching || LastStage_Frozen()
        return
    endif
    int queue = SkyrimNetApi.GetSpeechQueueSize()
    bool narration_idle = SkyrimNet_SexLab_OrgasmEngine.NarrationIdle()
    if queue != 0 || !narration_idle || orgasm_window_open
        String wait = "queue:"+queue+" idle:"+narration_idle+" window:"+orgasm_window_open
        if wait != list_idle_log
            list_idle_log = wait
            Trace("LastStage_OnIdle", "waiting for dialogue: "+wait)
        endif
        return
    endif
    list_idle_log = ""
    if LastStage_IsLine(choice)
        list_index = choice
    endif
    LastStage_Commit(true)
EndFunction

Event OnPlayerLoadGame()
    if list_phase == 0
        return
    endif
    ; A save from before the per-cast lines (2026-11-14) has none: build them for the open list.
    if list_count == 0
        LastStage_BuildLines()
    endif
    list_running = false
    list_deadline = 0.0
    list_switching = false
    list_prepared = false
    ; The HUD forgot the options list's mode with the save.
    SkyrimNet_SexLab_WebUI.LastStage_SetMid(list_mid)
    if list_phase == 1
        Actor caller = LastStage_Caller()
        if caller == None
            LastStage_OnDecision(-1)
        else
            SkyrimNet_SexLab_WebUI.LastStage_Request(sid, caller, LastStage_CastNames(), thread != None && thread.HasPlayer, LastStage_OptionsJson())
        endif
    endif
    if !list_mid
        LastStage_Hold()
    endif
    if list_ui && list_phase == 2
        LastStage_ShowList(list_index)
    endif
    RegisterForSingleUpdate(1.0)
EndEvent

; Seconds left in the current (non-final) stage from its timer; -1 when unknown, final, LeadIn, paused
; or held (gate / ending hold, pause key).
float Function StageRemaining()
    if thread == None || thread.Animation == None || thread.LeadIn || stage_started_at <= 0.0
        return -1.0
    endif
    if scene_paused || gate_holding || victim_holding || ending_holding || list_holding
        return -1.0
    endif
    int stage = thread.Stage
    if stage < 1 || stage >= Engine_StageCount()
        return -1.0
    endif
    float[] secs = Engine_StageSeconds()
    if secs.length < stage || secs[stage - 1] <= 0.0
        return -1.0
    endif
    float elapsed = Utility.GetCurrentRealTime() - stage_started_at
    if elapsed < 0.0
        return -1.0
    endif
    float remaining = secs[stage - 1] - elapsed
    if remaining < 0.0
        remaining = 0.0
    endif
    return remaining
EndFunction

; StageStart: the stash decision, made once the stage's narration is built. A folded stash (the
; window is closed here) is taken; otherwise a stash still in the window / mid-group / being
; narrated is held for its own DN.
bool Function StageStart_HoldStash()
    stage_starting = false
    if stage_fold_pending && orgasm_messages_set && !orgasm_group_pending && !orgasm_narrating
        stage_fold_pending = false
        UnregisterForUpdate()
        orgasm_window_open = false
        orgasm_window_started_at = 0.0
        if ending_holding || gate_holding || victim_holding
            RegisterForSingleUpdate(1.0)
        endif
        Trace("StageStart", "--- folding the orgasm stash into the stage DN")
        return false
    endif
    bool hold = orgasm_messages_set && (orgasm_window_open || orgasm_group_pending || orgasm_narrating)
    if hold
        Trace("StageStart", "--- holding orgasm stash window:"+orgasm_window_open+" group:"+orgasm_group_pending+" narrating:"+orgasm_narrating)
    endif
    return hold
EndFunction

; reserve: room kept for the scene change sent in front of it.
String Function StageStart_TakeStash(int reserve)
    if orgasm_narrating || orgasm_group_pending
        return ""
    endif
    orgasm_narrating = true
    String narration = OrgasmMessagesToNarration(reserve)
    orgasm_narrating = false
    return narration
EndFunction

; An orgasm DN is pending or went out within orgasm_delay: optional DNs now would only cancel its reply.
bool Function OrgasmDNRecent()
    if orgasm_window_open || stage_fold_pending || orgasm_narrating || orgasm_group_pending
        return true
    endif
    return orgasm_dn_at > 0.0 && Utility.GetCurrentRealTime() - orgasm_dn_at < GetOrgasmDelay()
EndFunction

; msg ending in a sentence stop ("." / "!" / "?"), for joining narrations.
String Function SentenceEnd(String msg)
    int n = StringUtil.GetLength(msg)
    while n > 0 && StringUtil.Substring(msg, n - 1, 1) == " "
        n -= 1
    endwhile
    if n == 0
        return ""
    endif
    msg = StringUtil.Substring(msg, 0, n)
    String last = StringUtil.Substring(msg, n - 1, 1)
    if last == "." || last == "!" || last == "?"
        return msg
    endif
    return msg + "."
EndFunction

Actor Function FirstOtherPosition(Actor akActor)
    if thread == None
        return None
    endif
    int i = 0
    while i < thread.positions.length
        if thread.positions[i] != akActor
            return thread.positions[i]
        endif
        i += 1
    endwhile
    return None
EndFunction

; The value the last mirror wrote into SexLab (position obj "sl_mirror_set"; MIRROR_NONE = no baseline) and
; SexLab's value just before that write ("sl_mirror_pre"), with the stage and animation it was taken at
; ("sl_mirror_stage" / "sl_mirror_anim"). Within one stage SexLab only drifts a little on its own (time
; term), so a move away from what we wrote means another plugin called AdjustEnjoyment: fold it into the
; engine instead of overwriting it. SexLab's stage term jumps (about +10) on a stage or animation change,
; often a mirror before Engine_SetStage rebaselines: a baseline from another stage or animation is stale
; and never folded.
; Some P+ builds apply AdjustEnjoyment late (on their next recalc) or do not clamp it: SexLab still
; reading "sl_mirror_pre" means our write has not landed, so nothing is folded and nothing is re-written
; (that re-imported our own write and doubled corrections into a runaway, -4000 and beyond). A fold
; bigger than MIRROR_EXTERNAL_MAX, or SexLab outside -100..100, is SexLab's own drift, not a plugin: dropped.
int Property MIRROR_EXTERNAL_THRESHOLD = 3 AutoReadOnly
int Property MIRROR_EXTERNAL_MAX = 25 AutoReadOnly
int Property MIRROR_NONE = -100000 AutoReadOnly
; Mirror ticks to wait for a pending write before writing again anyway.
int Property MIRROR_WAIT_TICKS = 3 AutoReadOnly
; One mirror per position at a time (engine ticks can queue while menus pause the VM). Real time it began.
float[] mirror_busy_at
; Not expected to orgasm: SexLab voice stays silent below this enjoyment.
int Property VOICE_GATE_ENJOYMENT = 50 AutoReadOnly

; Forget the baseline where SexLab jumps legitimately (orgasm resets QuitEnjoyment, stage term steps).
Function Mirror_Rebaseline(Actor akActor)
    int obj = GetObjFromActor(akActor)
    if obj > 0
        SNSL_JMap.setInt(obj, "sl_mirror_set", MIRROR_NONE)
        SNSL_JMap.setInt(obj, "sl_mirror_wait", 0)
        SNSL_JMap.setInt(obj, "sla_floor_last", -1)
    endif
EndFunction

Function Mirror_RebaselineAll()
    if thread == None
        return
    endif
    int i = 0
    while i < thread.positions.length
        Mirror_Rebaseline(thread.positions[i])
        i += 1
    endwhile
EndFunction

; Engine -> Effect_Mirror: SexLab's enjoyment follows ours (voices / expressions), after pulling in
; any change another plugin made to SexLab's enjoyment since the last mirror.
Function Mirror_Apply(Actor akActor, int value)
    if thread == None || akActor == None
        return
    endif
    int idx = thread.Positions.Find(akActor)
    if idx < 0
        return
    endif
    float now = Utility.GetCurrentRealTime()
    ; Check and claim with no external call in between: the script instance serializes that.
    if !mirror_busy_at || mirror_busy_at.Length == 0
        mirror_busy_at = new float[8]
    endif
    if idx >= mirror_busy_at.Length
        return
    endif
    if mirror_busy_at[idx] > 0.0 && now - mirror_busy_at[idx] < 5.0
        return
    endif
    mirror_busy_at[idx] = now
    Mirror_ApplyLocked(akActor, value)
    mirror_busy_at[idx] = 0.0
EndFunction

Function Mirror_ApplyLocked(Actor akActor, int value)
    sslActorAlias actorAlias = thread.ActorAlias(akActor)
    if actorAlias == None
        return
    endif
    int current = actorAlias.GetEnjoyment()
    int obj = GetObjFromActor(akActor)
    ; Runs every engine tick; post-load logs showed this obj dead (session mismatch). Re-probe here.
    if obj > 0 && !SNSL_JValue.isExists(obj)
        obj = 0
    endif
    int target = MIRROR_NONE
    int pre = MIRROR_NONE
    int wait = 0
    String anim_key = ""
    if thread.Animation != None
        anim_key = thread.Animation.Registry
    endif
    if obj > 0
        target = SNSL_JMap.getInt(obj, "sl_mirror_set", MIRROR_NONE)
        pre = SNSL_JMap.getInt(obj, "sl_mirror_pre", MIRROR_NONE)
        wait = SNSL_JMap.getInt(obj, "sl_mirror_wait", 0)
        if SNSL_JMap.getInt(obj, "sl_mirror_stage", -1) != thread.Stage || SNSL_JMap.getStr(obj, "sl_mirror_anim", "") != anim_key
            target = MIRROR_NONE
        endif
    endif
    bool pending = false
    if SkyrimNet_SexLab_OrgasmEngine.IsEngineDisabled()
        ; SexLab owns enjoyment: pull its value into the engine (HUD) instead of pushing ours.
        SkyrimNet_SexLab_OrgasmEngine.SetEnjoyment(akActor, current as float, "sexlab")
        value = current
    elseif target != MIRROR_NONE
        if current == pre && pre != target && wait < MIRROR_WAIT_TICKS
            ; Our last write has not landed yet: neither fold it back nor write it twice.
            pending = true
        elseif current >= -100 && current <= 100
            int external = current - target
            int size = external
            if size < 0
                size = -size
            endif
            if size >= MIRROR_EXTERNAL_THRESHOLD && size <= MIRROR_EXTERNAL_MAX
                SkyrimNet_SexLab_OrgasmEngine.AddEnjoyment(akActor, external as float, "sexlab")
                value = SkyrimNet_SexLab_OrgasmEngine.GetEnjoyment(akActor) as int
                Trace("Mirror_Apply", GetDisplayName(akActor)+" external SexLab change "+external+" -> engine "+value)
            elseif size > MIRROR_EXTERNAL_MAX
                Trace("Mirror_Apply", GetDisplayName(akActor)+" SexLab moved "+external+" (over "+MIRROR_EXTERNAL_MAX+"), not folded")
            endif
        else
            Trace("Mirror_Apply", GetDisplayName(akActor)+" SexLab enjoyment "+current+" out of range, pulling back to "+value)
        endif
    endif
    if pending
        if obj > 0
            SNSL_JMap.setInt(obj, "sl_mirror_wait", wait + 1)
        endif
        return
    endif
    int delta = value - current
    if delta != 0
        actorAlias.AdjustEnjoyment(delta)
    endif
    if obj > 0
        SNSL_JMap.setInt(obj, "sl_mirror_pre", current)
        SNSL_JMap.setInt(obj, "sl_mirror_set", value)
        SNSL_JMap.setInt(obj, "sl_mirror_wait", 0)
        SNSL_JMap.setInt(obj, "sl_mirror_stage", thread.Stage)
        SNSL_JMap.setStr(obj, "sl_mirror_anim", anim_key)
        ; Not expected: re-voice when enjoyment crosses the gate either way.
        if SNSL_JMap.getInt(obj, "orgasm_expected", 1) == 0
            int above = (value >= VOICE_GATE_ENJOYMENT) as int
            if SNSL_JMap.getInt(obj, "voice_gate", -1) != above
                SNSL_JMap.setInt(obj, "voice_gate", above)
                ApplySexLabVoice(thread.Positions.Find(akActor))
            endif
        endif
    endif
    Arousal_Floor(akActor, value, obj)
EndFunction

; ---- SLO Aroused NG / OSL Aroused (optional): arousal never below enjoyment ----
; Raise only: arousal above enjoyment is left alone; below it, exposure is raised by the gap. Each raise is
; remembered on the position obj ("sla_floor_last"): while enjoyment stays at or under the last value we
; raised to, nothing more is added. Some setups (P+ writing its own arousal stat) read 0 again right after,
; and re-adding the full gap every tick grew exposure without bound.
slaFrameworkScr sla_fw = None
bool sla_checked = false
; Set by AnimationEnd once OrgasmEngine.EndScene ran; Engine_BeginScene then ignores late StageStarts.
bool engine_ended = false

Function Arousal_Floor(Actor akActor, int enjoyment, int obj = 0)
    if !sla_checked
        sla_checked = true
        if Game.GetModByName("SexLabAroused.esm") != 255 && SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.arousal.floor_enjoyment", true)
            sla_fw = Game.GetFormFromFile(0x4290F, "SexLabAroused.esm") as slaFrameworkScr
        endif
    endif
    if sla_fw == None || akActor == None || sla_fw.IsActorArousalLocked(akActor)
        return
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsEngineDisabled()
        return
    endif
    int last = -1
    if obj > 0
        last = SNSL_JMap.getInt(obj, "sla_floor_last", -1)
        if enjoyment <= last
            return
        endif
    endif
    int current = sla_fw.GetActorArousal(akActor)
    if enjoyment > current
        int gap = enjoyment - current
        if last > current
            ; Already raised up to "last" once; add only the new part of the gap.
            gap = enjoyment - last
        endif
        sla_fw.SetActorExposure(akActor, sla_fw.GetActorExposure(akActor) + gap)
        Trace("Arousal_Floor", GetDisplayName(akActor)+" arousal "+current+" -> "+enjoyment)
    endif
    if obj > 0
        SNSL_JMap.setInt(obj, "sla_floor_last", enjoyment)
    endif
EndFunction

; ---- SLO Aroused NG (optional): orgasm relief for engine orgasms in Combined mode ----
; SLO acts on SexLabOrgasm only with SeparateOrgasms or SLSO. Otherwise it waits for HookOrgasmEnd
; (ours, Engine_SetStage / AnimationEnd) and relieves whoever its FindActorWillOrgasm picks. Engine
; orgasms that pick misses get sla_DefaultPlugin.OnOrgasm here, so each gets relief exactly once.
; Engine orgasms stay pending (one per actor) until the OrgasmEnd hook, or AnimationEnd without it.
sla_DefaultPlugin sla_relief = None
sla_SexlabPlugin sla_relief_sexlab = None
bool sla_relief_checked = false
Actor[] sla_relief_pending
int[] sla_relief_enjoyment

Function SLA_ReliefBegin()
    sla_relief_checked = false
    sla_relief = None
    sla_relief_sexlab = None
    sla_relief_pending = PapyrusUtil.ActorArray(0)
    sla_relief_enjoyment = PapyrusUtil.IntArray(0)
EndFunction

bool Function SLA_ReliefActive()
    if !sla_relief_checked
        sla_relief_checked = true
        ; OSL Aroused's compat SexLabAroused.esm has no SLO plugin quests.
        if Game.GetModByName("SexLabAroused.esm") != 255 && Game.GetModByName("OSLAroused.esp") == 255 \
                && Game.GetModByName("SLSO.esp") == 255 && !((SexLab as Quest) as sslSystemConfig).SeparateOrgasms && !IsSexLabPPlus() \
                && !SkyrimNet_SexLab_OrgasmEngine.IsEngineDisabled() \
                && SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.arousal.engine_orgasm_relief", true)
            sla_relief = Game.GetFormFromFile(0x096196, "SexLabAroused.esm") as sla_DefaultPlugin
            sla_relief_sexlab = Game.GetFormFromFile(0x099060, "SexLabAroused.esm") as sla_SexlabPlugin
        endif
        Trace("SLA_Relief", "active:"+(sla_relief != None)+" sexlab_plugin:"+(sla_relief_sexlab != None))
    endif
    return sla_relief != None
EndFunction

; SLO's own OrgasmEnd pick for a, on the current animation.
bool Function SLA_WillCover(Actor a)
    if sla_relief_sexlab == None || thread == None || thread.Animation == None
        return false
    endif
    Actor[] positions = thread.Positions
    int i = positions.Find(a)
    if i < 0
        return false
    endif
    bool[] picks = sla_relief_sexlab.FindActorWillOrgasm(thread, thread.Animation, positions)
    return i < picks.length && picks[i]
EndFunction

Function SLA_Relieve(Actor a, int enjoyment)
    Trace("SLA_Relief", GetDisplayName(a)+" OnOrgasm enjoyment:"+enjoyment)
    sla_relief.OnOrgasm(a, enjoyment as float)
EndFunction

; Orgasm_ApplyGroup: one engine orgasm (enjoyment read before SexLab's reset).
Function SLA_EngineOrgasm(Actor a, int enjoyment)
    if a == None || !SLA_ReliefActive()
        return
    endif
    ; Hook open or not, decided once at the flush, against the animation SLO picks on.
    if !sla_relief_pending
        sla_relief_pending = PapyrusUtil.ActorArray(0)
        sla_relief_enjoyment = PapyrusUtil.IntArray(0)
    endif
    int i = sla_relief_pending.Find(a)
    if i < 0
        sla_relief_pending = PapyrusUtil.PushActor(sla_relief_pending, a)
        sla_relief_enjoyment = PapyrusUtil.PushInt(sla_relief_enjoyment, enjoyment)
    elseif enjoyment > sla_relief_enjoyment[i]
        sla_relief_enjoyment[i] = enjoyment
    endif
    Trace("SLA_Relief", GetDisplayName(a)+" pending (stage "+thread.Stage+")")
EndFunction

; hook_closing: called just before we send OrgasmEnd (SLO picks then); false: no hook will follow.
Function SLA_FlushPending(bool hook_closing)
    if !sla_relief_pending || sla_relief == None
        return
    endif
    int i = 0
    while i < sla_relief_pending.length
        Actor a = sla_relief_pending[i]
        if hook_closing && SLA_WillCover(a)
            Trace("SLA_Relief", GetDisplayName(a)+" SLO covers at OrgasmEnd")
        elseif a != None
            SLA_Relieve(a, sla_relief_enjoyment[i])
        endif
        i += 1
    endwhile
    sla_relief_pending = PapyrusUtil.ActorArray(0)
    sla_relief_enjoyment = PapyrusUtil.IntArray(0)
EndFunction

; --------------------------------------------
; Animation Event Handlers
; --------------------------------------------
; Stage diagnostics: one line per stage / animation start, flagged when the stage went backwards
; (a SexLab restart -- ChangeActors / EndLeadIn / GoToStage(1) -- that no one asked for).
Function TraceStageState(String func)
    if thread == None
        return
    endif
    String reg = ""
    if thread.animation
        reg = thread.animation.Registry
    endif
    int num = SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)
    int count = SkyrimNet_SexLab_AnimDb.ThreadStageCount(thread)
    String msg = "stage:"+num+"/"+count+" last:"+stage_last+" state:"+(thread as sslThreadModel).GetState() \
        +" anim:"+reg+" leadIn:"+thread.LeadIn+" status:"+status
    if IsSexLabPPlus()
        msg += " history:"+thread.Stage+" node:"+SkyrimNet_SexLab_PPlus.ActiveStage(thread as Quest)
    endif
    if stage_last > 0 && num < stage_last && reg == seeded_registry
        msg += " ** stage went backwards **"
    endif
    Trace(func, msg)
EndFunction

; --------------------------------------------
; SexLab P+ ChangeActors: ends the thread (AnimationEnd, state Ending) and starts it again on the same thread
; object (AnimationStart). The SkyrimNet scene is kept across that gap (Scene_Manager.AnimationEnd asks
; ActorChange_KeepScene); if no AnimationStart follows within ACTOR_CHANGE_WAIT, it is torn down as usual.
; --------------------------------------------
bool actor_change_pending = false
bool actor_change_ended = false
float actor_change_at = 0.0
float actor_change_done_at = 0.0
; WebUI commit to replay after the restart (JContainers handle, retained); commit_replaying skips its ChangeActors.
int pending_commit_obj = 0
bool commit_replaying = false
float Property ACTOR_CHANGE_WAIT = 15.0 AutoReadOnly

; Call just before thread.ChangeActors; from_hook: HookActorChangeStart (another mod's ChangeActors, or the
; late echo of ours: ignored while one is pending or just after one finished). No-op on 1.6x.
Function PPlus_BeginActorChange(bool from_hook = false)
    if !IsSexLabPPlus()
        return
    endif
    float now = Utility.GetCurrentRealTime()
    if from_hook && (actor_change_pending || (actor_change_done_at > 0.0 && now - actor_change_done_at < 5.0 && now >= actor_change_done_at))
        return
    endif
    actor_change_pending = true
    actor_change_ended = false
    actor_change_at = now
    pplus_expected_reset = true
    Trace("PPlus_BeginActorChange", "P+ actor change, keeping the scene across the restart")
EndFunction

; Scene_Manager.AnimationEnd: true when this end is a P+ ChangeActors restart (keep the scene, wait for the start).
bool Function ActorChange_KeepScene()
    if !actor_change_pending
        return false
    endif
    float waited = Utility.GetCurrentRealTime() - actor_change_at
    if waited < 0.0 || waited > ACTOR_CHANGE_WAIT
        actor_change_pending = false
        return false
    endif
    actor_change_ended = true
    RegisterForSingleUpdate(1.0)
    return true
EndFunction

; AnimationStart of the restarted thread: the change landed.
Function ActorChange_Started()
    if !actor_change_pending
        return
    endif
    actor_change_pending = false
    actor_change_ended = false
    actor_change_done_at = Utility.GetCurrentRealTime()
    Trace("ActorChange_Started", "P+ thread restarted with "+thread.Positions.length+" actors")
    Consent_Sync()
    if pending_commit_obj != 0
        int obj = pending_commit_obj
        pending_commit_obj = 0
        commit_replaying = true
        ApplyWebUICommit(obj)
        commit_replaying = false
        JValue.release(obj)
    endif
EndFunction

; OnUpdate: the thread ended for a change but never started again.
Function ActorChange_Poll()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.ActorChange_Poll", prof_tid)
    if !actor_change_pending || !actor_change_ended
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    float waited = Utility.GetCurrentRealTime() - actor_change_at
    if waited >= 0.0 && waited < ACTOR_CHANGE_WAIT
        RegisterForSingleUpdate(1.0)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Trace("ActorChange_Poll", "P+ thread did not restart after "+waited+"s, ending the scene")
    actor_change_pending = false
    actor_change_ended = false
    if pending_commit_obj != 0
        JValue.release(pending_commit_obj)
        pending_commit_obj = 0
    endif
    AnimationEnd()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; False when the bound thread has ended (Ending / Frozen / Unlocked). Under heavy Papyrus lag (new game, mods
; still initializing) a HookAnimationStart handler can pass the manager's state check, stall on latent
; calls, and resume after SexLab ended the thread and our AnimationEnd ran: starting then re-opened the
; ended scene in the orgasm engine (began right after ended) with no thread.
; SexLab 1.66 sends AnimationStart while the controller is in Advancing, so every live state counts
; (same set as GetThreadInScene, without its Positions check).
bool Function ThreadStillRunning()
    if thread == None
        return false
    endif
    String s = (thread as sslThreadModel).GetState()
    return s == "animating" || s == "prepare" || s == "advancing" || s == "refresh"
EndFunction

Function AnimationStart()
    TraceStageState("AnimationStart")
    if thread != None && !ThreadStillRunning()
        Trace("AnimationStart", "late start on ended thread tid:"+thread.tid+" state:"+(thread as sslThreadModel).GetState()+", ignored")
        return
    endif
    description_last = ""
    stage_last = 0
    pending_animation_change = false
    animation_change_from = ""
    animation_change_by = ""
    animation_change_style_from = ""
    pending_stage_restart = false
    ; Re-entrant mid-scene AnimationStart must not force STATUS_SETUP (would re-run
    ; first-start/initiator path) or clear orgasm_messages_set while leaving non-empty
    ; slots (flush skips; Combined will not refill). Only reset orgasm stash on first start.
    ; A melt that landed between AnimationEnd and this start must still DN — flush first.
    if status != STATUS_ACTIVE
        status = STATUS_SETUP
        if animating_started_at <= 0.0
            animating_started_at = Utility.GetCurrentRealTime()
        endif
        if orgasm_messages_set
            Trace("AnimationStart", "--- flushing pending orgasm stash before reset")
            FlushOrgasmWindow()
        else
            ClearOrgasmStash()
            orgasm_window_open = false
            orgasm_window_started_at = 0.0
            UnregisterForUpdate()
        endif
    endif
    DbgEnter("AnimationStart")
    if thread == None
        Trace("AnimationStart","thread is None | actors:"+actor_names)
        DbgReturn("AnimationStart", "void")
        return
    endif
    AlignActors()
    ApplyStyleLevel()
    if !ThreadStillRunning()
        Trace("AnimationStart", "thread ended during start (tid:"+thread.tid+"), engine not begun")
        ClearStyleLevel()
        DbgReturn("AnimationStart", "void")
        return
    endif
    Engine_BeginScene()
    ActorChange_Started()
    PushThread()
    ; No narration here: the StageStart that follows sends the start / change (one DN or event).
    ; Scene view showing Scene Creator for a target who just started animating -> Description Editor.
    WebUI_RerouteForFocus(true)
    WebUI_ConfigureIfOverlayVisible()
    DbgEnd("AnimationStart", "sender:"+GetDisplayName(sender)+" receiver:"+GetDisplayName(receiver))
EndFunction

; P+ StageStart bookkeeping. True when it ended the animation:
; - the previous stage was a sink whose timer had run out and the history went back: P+'s own enjoyment-wait
;   (ThreadWaitsForOrgasm) restarted the graph instead of ending; this mod's orgasm engine owns the finish;
; - DURATION_CAP_SECONDS after the thread first reached a sink (backstop for repeated restarts).
; pplus_expected_reset (our ResetScene / ChangeActors) skips the restart check once.
bool Function PPlus_StageStart()
    float now = Utility.GetCurrentRealTime()
    int count = Engine_StageCount()
    ; P+ < 2.17 (unsupported): no EndAnimation backstops; they race P+'s own end (KNOWLEDGEBASE crash).
    bool backstops = SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
    if pplus_expected_reset
        pplus_expected_reset = false
        pplus_was_sink = false
    elseif backstops && pplus_was_sink && thread.Stage < pplus_sink_stage && pplus_sink_secs > 0.0 && now - pplus_sink_started >= pplus_sink_secs - 2.0
        Trace("PPlus_StageStart", "P+ restarted the scene from its sink (stage "+pplus_sink_stage+" -> "+thread.Stage+" after "+(now - pplus_sink_started)+"s), ending the animation")
        thread.EndAnimation()
        return true
    endif
    if backstops && pplus_sink_reached_at > 0.0 && now - pplus_sink_reached_at >= DURATION_CAP_SECONDS
        Trace("PPlus_StageStart", "P+ duration cap: "+(now - pplus_sink_reached_at)+"s since the first sink, ending the animation")
        thread.EndAnimation()
        return true
    endif
    pplus_was_sink = !thread.LeadIn && count > 0 && thread.Stage >= count
    if pplus_was_sink
        pplus_sink_stage = thread.Stage
        pplus_sink_started = now
        pplus_sink_secs = 0.0
        float[] secs = Engine_StageSeconds()
        if secs.length >= count
            pplus_sink_secs = secs[count - 1]
        endif
        if pplus_sink_reached_at <= 0.0
            pplus_sink_reached_at = now
        endif
    endif
    return false
EndFunction

; "<Name> is intersex." for each intersex position; "" when none.
String Function IntersexSentence()
    String out = ""
    Actor[] positions = thread.Positions
    int i = 0
    while i < positions.Length
        if positions[i] != None && IsIntersex(sexlab, positions[i])
            if out != ""
                out += " "
            endif
            out += positions[i].GetDisplayName()+" is intersex."
        endif
        i += 1
    endwhile
    return out
EndFunction

; The scene start (one DN or event), sent by the first StageStart before its bookkeeping. An orgasm stash
; taken here is left in start_orgasm_narration for that StageStart's orgasm DN.
; Add-on info (intersex positions, Lover's Ledger first times) goes first as a "sexlab start info" event
; (start_level, capped at Event; forced so CheckDuplicate cannot blank the start). Only the virgin-blood
; sentences (LoversLedger.VirginBloodSentences, sexlab.narration.virgin_blood) stay on the start text.
Function StageStart_NarrateStart(String desc)
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.StageStart_NarrateStart", prof_tid)
    start_orgasm_narration = ""
    int start_level = NarrationLevel("sexlab.narration.start_level")
    bool hold_stash = StageStart_HoldStash()
    String orgasm_narration = ""
    if !hold_stash
        orgasm_narration = StageStart_TakeStash(0)
    endif
    if animating_started_at > 0.0
        Trace("StageStart_NarrateStart", "start DN after "+(Utility.GetCurrentRealTime() - animating_started_at)+"s")
    endif
    ; Solo scenes are never a first time (2026-11-19: solo toy anim tagged Vaginal).
    String first_times = ""
    if thread.Positions.Length > 1
        first_times = SkyrimNet_SexLab_LoversLedger.FirstTimes(thread.Positions, GetTagsString(thread.animation))
    endif
    String info = IntersexSentence()
    if first_times != ""
        if info != ""
            info += " "
        endif
        info += first_times
    endif
    String blood = SkyrimNet_SexLab_LoversLedger.VirginBloodSentences(thread.Positions, AnimHasTag("Vaginal"), AnimHasTag("Anal"))
    if blood != ""
        if desc != ""
            desc += " "
        endif
        desc += blood
    endif
    if info != ""
        ; Folded into the start text, read as plain fact (2026-12-13: as an event with actors it read
        ; "Bob (to DoDo): [sexlab start info] ..."). Over the narration budget: an event with no actors.
        int prefix_len = 0
        if initiator != None
            prefix_len = StringUtil.GetLength(initiator.GetDisplayName()) + 12
        endif
        int stash_len = 0
        if !hold_stash
            stash_len = StringUtil.GetLength(orgasm_narration)
        endif
        if prefix_len + StringUtil.GetLength(desc) + 1 + StringUtil.GetLength(info) + stash_len <= NarrationMaxChars()
            if desc != ""
                desc += " "
            endif
            desc += info
        else
            int info_level = start_level
            if info_level > 2
                info_level = 2
            endif
            NarrateBelowDirect(info_level, "sexlab start info", info, None, None, force=True)
        endif
    endif
    if hold_stash
        NarrateBelowDirect(start_level, "sexlab update", desc, sender, receiver)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    String narration = desc + orgasm_narration
    if initiator != None
        narration = initiator.GetDisplayName()+" initiates: "+desc
        narration += orgasm_narration
    endif
    if orgasm_narration != ""
        ; Do not RegisterEvent the orgasm sentence — CheckDuplicate would blank the DN that follows.
        if desc != ""
            NarrateBelowDirect(start_level, "sexlab update", desc, sender, receiver)
        endif
        start_orgasm_narration = orgasm_narration
    elseif start_level < 3
        ; sexlab.narration.start_level below Direct: no orgasm here, so narration is just the start.
        NarrateBelowDirect(start_level, "start", narration, sender, receiver)
    elseif has_player
        DirectNarration(narration, sender, receiver)
    elseif PlayerSeesScene()
        ; NPC-only start the player watches: always Direct, skipping the cooldown.
        DirectNarration(narration, sender, receiver)
        if main
            main.direct_narration_last_time = Utility.GetCurrentRealTime()
        endif
    else
        DirectNarration_Optional("start", narration, sender, receiver)
    endif
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

Function StageStart()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.StageStart", prof_tid)
    DbgEnter("StageStart")
    TraceStageState("StageStart")
    ; An orgasm while this builds its narration folds into it (Orgasm_ApplyGroup); cleared once the
    ; stash is taken below.
    stage_starting = true
    stage_started_at = Utility.GetCurrentRealTime()
    Ending_ClaimFinal()
    ; Start narration first: the bookkeeping below can take a minute on a busy Papyrus VM, and later
    ; StageStarts racing this one must not see Setup and narrate the start again.
    bool started_now = false
    if status != STATUS_ACTIVE && thread != None && SexLab != None
        status = STATUS_ACTIVE
        started_now = true
        ; The scene opens with a clean (SetStartClean): begun once SexLab is animating, before the start narration
        ; (intent "cleaning <part>", set by Clean_Begin), which covers it, so later stages add no clean sentence.
        if clean_at_start
            clean_at_start = false
            if Clean_ArmActors(clean_giver, clean_receiver, clean_part, clean_kind)
                Clean_Begin()
                clean_narrated = true
            endif
        endif
        ; A clean opens with "Bob initiates: Bob starts cleaning Coralyn's pussy, by <stage description>", not the animation's own
        ; description (2026-11-15: a cunnilingus animation narrated as cunnilingus).
        ; The first animation's chain entry (repeats: entry 0, not the registry's last stamp) sets the intent: a stamped
        ; act (vaginal / oral / kissing ...) wins over the start's intent, which a Scene Creator start leaves "" (2026-11-18).
        if thread.Animation != None
            String start_reg = thread.Animation.Registry
            ChainSyncPos(start_reg)
            ChainEntryToIntent(chain_pos)
            int start_ai = AnimIntent_Find(start_reg)
            if !clean_active && start_ai >= 0 && ai_acts[start_ai] != "" && !AnimIntent_IsMouth(start_ai)
                AnimIntent_Apply(start_reg)
            else
                AnimIntent_Note(start_reg)
            endif
        endif
        if intent == ""
            intent = INTENT_DEFAULT
            Engine_PushIntent()
        endif
        ; Victim scene: who does what to whom first ("Bob initiates: Bob rapes DoDo. DoDo lays on back ...",
        ; "Bob forces Mary to clean Bob's cock. ..."). A clean with no victim keeps its own start sentence. The victim
        ; sentence replaces the tag description's "Bob is sexually assaulting DoDo." (2026-12-13).
        String victim_start = VictimSentence(INTENT_STAGE_START)
        desc_no_assault = victim_start != ""
        String start_desc = GetDescription()
        desc_no_assault = false
        if victim_start != ""
            if start_desc != ""
                start_desc = victim_start+" "+start_desc
            else
                start_desc = victim_start
            endif
        elseif clean_active && Clean_StartSentence() != ""
            start_desc = Clean_StartSentence()
        endif
        StageStart_NarrateStart(start_desc)
    endif
    AlignActors()
    if pending_stage_restart
        pending_stage_restart = false
        if thread != None && thread.Stage > 1 && !IsSexLabPPlus() && !ending_done
            Trace("RestartStageOnAnimationChange", "deferred: stage "+thread.Stage+" -> 1")
            stage_last = 0
            thread.GoToStage(1)
            stage_starting = false
            DbgReturn("StageStart", "deferred restart at stage 1")
            SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
            return
        endif
    endif
    ; Catches animation changes not yet seen elsewhere; narrated below like a stage change.
    String from_desc = description_last
    if SyncAnimationDefaults()
        Engine_SetSkills()
        if ApplyRestartStageOnAnimationChange(from_desc) && !pending_stage_restart
            ; The stage-1 StageStart that follows narrates the change and runs the rest.
            stage_starting = false
            DbgReturn("StageStart", "restart at stage 1")
            SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
            return
        endif
        ; Deferred restart (not animating yet): run this stage now; the next StageStart restarts.
        pending_animation_change = true
        animation_change_from = from_desc
    endif
    ; Also covers actors joining / leaving (ChangeActors restarts at a stage).
    Engine_BeginScene()
    ; GoToStage reset SexLab's stage timer: keep a paused scene held.
    Pause_Hold()
    Ending_StageStart()
    ApplyAnimDbSpeaking()
    ApplySexLabVoices()
    PushThread()
    if SexLab == None
        Trace("StageStart","sexlab is None | actors:"+actor_names)
        stage_starting = false
        DbgReturn("StageStart", "void")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif
    if thread == None 
        Trace("StageStart","thread is None | actors:"+actor_names)
        stage_starting = false
        DbgReturn("StageStart", "void")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ; thread.stage is the truth (also covers the game advancing on its own): tell the editor before the slow narration work.
    WebUI_PushStage(true)
    if IsSexLabPPlus() && PPlus_StageStart()
        stage_starting = false
        DbgReturn("StageStart", "P+ ended")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif

    String orgasm_narration = ""
    ; Scene change sentence sent in front of the orgasm narration (one DN).
    String orgasm_change = ""
    String desc = GetDescription()
    ; Narration numbering (P+: the active stage's legacy number, not history length).
    int cur_stage = SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)

    ; Send a DN if its a start and includes a player
    ; if not player send DN if allowed by cool off 
    ; GetDescription: stage JSON, else tag fallback (raw GetStageDescription alone leaves initiates: empty)
    bool hold_stash = false
    if started_now
        ; Start narrated at the top; an orgasm stash that arrived since goes out below as an orgasm DN.
        orgasm_narration = start_orgasm_narration
        start_orgasm_narration = ""
        if orgasm_narration == "" && !StageStart_HoldStash()
            orgasm_narration = StageStart_TakeStash(0)
        endif
    ; Late Dom custom msgs may arrive after Combined; flush any leftovers before send/Release
    else
        String narration = ""
        bool change_scene = false
        if pending_animation_change && desc != ""
            ; Animation switched (any route): narrate old animation's stage -> new animation's stage.
            ; No anidata transition lookup: those are per-animation stage pairs.
            ; Victim scene: every assailant forces it (2026-12-13): "Bob forces DoDo to cuddle, Bob moves behind ...",
            ; "Bob and Mary rape Tom, ...".
            String forced = VictimSentence(INTENT_STAGE_START)
            if forced != ""
                narration = SentenceJoin(forced, desc)
                animation_change_style_from = ""
            elseif animation_change_by != ""
                narration = animation_change_by+" "+style+" changes to "+desc
                animation_change_style_from = ""
            else
                narration = "Scene changes to '"+desc+"'"
            endif
            change_scene = true
        elseif desc != "" && description_last != ""
            if desc != description_last
                ; Prefer anidata transitions["from-to"]; else constructed "Scene changes to".
                String transition = ""
                if stage_last > 0 && cur_stage > 0
                    int delta = cur_stage - stage_last
                    if delta == 1 || delta == -1
                        transition = animdb.GetThreadTransition(thread, stage_last, cur_stage)
                    endif
                endif
                if transition != ""
                    narration = transition
                else
                    narration = "Scene changes to "+desc
                endif
                change_scene = true
            else 
                desc = ""
            endif 
        endif
        ; Clean: the switch narrates only "Mary cleans Bob's cock with her mouth."; its later stages narrate no change.
        if clean_pending || clean_active
            if !clean_narrated && Clean_Sentence() != ""
                ; Victim scene: "Bob and Mary force DoDo to clean Bob's cock." (MouthSentence, every assailant).
                String forced_clean = ""
                if num_victims > 0
                    forced_clean = MouthSentence(INTENT_STAGE_START)
                endif
                if forced_clean != ""
                    narration = forced_clean
                else
                    narration = Clean_Sentence()
                endif
                change_scene = true
                clean_narrated = true
            else
                narration = ""
                change_scene = false
            endif
        endif
        ; Decided only now: an orgasm during the yields above was folded into this stage's DN.
        String change_sentence = ""
        if change_scene
            change_sentence = SentenceEnd(narration)
        endif
        ; An orgasm jumped here (Orgasm_ApplyGroup): the final stage's description goes out as an event, then
        ; the orgasm as its own DN, never folded into one (2026-12-13).
        bool jump_stage = jump_narrate && IsFinalStage()
        hold_stash = StageStart_HoldStash()
        if !hold_stash
            ; The change has budget priority over the recovering / not-orgasming parts.
            int reserve = 0
            if change_sentence != "" && !jump_stage
                reserve = StringUtil.GetLength(change_sentence) + 1
            endif
            orgasm_narration = StageStart_TakeStash(reserve)
        endif
        int stage_level = NarrationLevel("sexlab.narration.stage_level")
        if jump_stage
            ; Only a changed description is an event (2026-12-13 checkpoint-05); unchanged: the orgasm DN alone,
            ; still at once (jump_event_sent).
            jump_narrate = false
            Trace("StageStart", "--- final stage jump: stage event:"+(change_sentence != "")+", then the orgasm DN (stash taken:"+(orgasm_narration != "")+" held:"+hold_stash+")")
            if change_sentence != ""
                NarrateBelowDirect(stage_level, "change", change_sentence, sender, receiver, True)
            endif
            jump_event_sent = true
            if hold_stash && orgasm_window_open
                ; The stash waits in the window: flush it right after this event, not after the delay / finish hold.
                stage_fold_pending = false
                RegisterForSingleUpdate(0.1)
            endif
        elseif hold_stash
            if change_scene
                NarrateBelowDirect(stage_level, "change", narration, sender, receiver, True)
            endif
        elseif orgasm_narration != ""
            ; One DN for the change and the orgasm (sent at orgasm_level).
            orgasm_change = change_sentence
        elseif IsFinalStage() && (gate_holding || ending_done || animdb.GetHasDescriptionOrgasmExpected(thread)[1])
            ; An orgasm / finish DN is coming (gate passed, ending reached, or someone expects one):
            ; no continue DN to race it, a scene change is an event.
            if change_scene
                NarrateBelowDirect(stage_level, "change", narration, sender, receiver, True)
            endif
        elseif stage_level < 3
            ; sexlab.narration.stage_level below Direct: no continue nudge, the change as an event / short / nothing.
            if change_scene
                NarrateBelowDirect(stage_level, "change", narration, sender, receiver, True)
            endif
        else
            if !change_scene
                SilenceNudge_IfQuiet()
            elseif OrgasmDNRecent()
                ; An orgasm DN just went out: a DN now would only cancel its reply.
                RegisterEventForce("change", narration, sender, receiver)
            else
                ; A scene change must always yield a DN or an event (dedupe may drop the DN)
                if !DirectNarration_optional("ChangePosition", narration, sender, receiver)
                    RegisterEventForce("change", narration, sender, receiver)
                endif
            endif
        endif
    endif 

    if orgasm_narration != ""
        int orgasm_level = NarrationLevel("sexlab.narration.orgasm_level")
        if orgasm_level < 3
            ; No voice to wait for: no stage extension; the change goes out on its own at stage_level.
            if orgasm_change != ""
                NarrateBelowDirect(NarrationLevel("sexlab.narration.stage_level"), "change", orgasm_change, sender, receiver, True)
            endif
            NarrateBelowDirect(orgasm_level, "orgasm", orgasm_narration, sender, receiver)
        else
            float delay = 5.0
            if main
                delay = main.orgasm_delay
            endif
            ; P+: UpdateTimer also sets _ForceAdvance (advances a manual scene); only extend an auto-advancing one.
            ; Global AI off: the DN still goes out, but no reply will come to extend the stage for.
            if (!IsSexLabPPlus() || thread.AutoAdvance) && GlobalAIEnabled()
                thread.UpdateTimer(delay)
            endif
            if orgasm_change != ""
                orgasm_narration = orgasm_change + " " + orgasm_narration
            endif
            ending_response_mark = SkyrimNet_SexLab_OrgasmEngine.NarrationMark()
            if has_player
                DirectNarration(orgasm_narration, sender, receiver, purge_dialogue=True)
            else
                DirectNarration_Nearby("orgasm", orgasm_narration, sender, receiver)
            endif
            orgasm_dn_at = Utility.GetCurrentRealTime()
        endif
        SendOrgasmOverflow(sender, receiver)
        jump_event_sent = false
    endif
    ; Only advance description_last when desc is a real new description; unchanged
    ; path sets desc="" and must not wipe the prior value (would skip later Scene changes to).
    if desc != ""
        description_last = desc
    endif
    if cur_stage > 0
        stage_last = cur_stage
    endif
    ; The new animation had no description to merge a style change into: it still gets its line.
    if animation_change_style_from != ""
        NarrateStyleChangeFrom(WebUI_StyleSpeaker(), animation_change_style_from)
    endif
    pending_animation_change = false
    animation_change_from = ""
    animation_change_by = ""
    animation_change_style_from = ""

    ; If this thread is being tracked print the thread's status
    if tracking
        bool[] desc_orgasm = animdb.GetHasDescriptionOrgasmExpected(thread)
        String msg = "" 
        if desc_orgasm[0]
            msg = "has description"
        endif
        if desc_orgasm[1]
            if msg != ""
                msg += " and "
            endif 
            msg += "orgasm expected"        
        endif
        Debug.Notification("stage "+cur_stage+" of "+SkyrimNet_SexLab_AnimDb.ThreadStageCount(thread)+" "+msg)
    endif  
    WebUI_ConfigureIfOverlayVisible()
    LastStage_Consider()
    DbgEnd("StageStart")
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; "<speaker> [forcefully|gently] stops <intent>[, because <reason>]. " (no adverb for normally / stop).
; Parameters are stop_style, not style: `style` resolves to the Scene_Interface property (scene style).
String Function StopMessage(Actor speaker, String stop_style, String reason="")
    String how = ""
    if stop_style == "forcefully" || stop_style == "gently"
        how = stop_style+" "
    endif
    String what = intent
    if what == ""
        what = "the scene"
    endif
    String msg = GetDisplayName(speaker)+" "+how+"stops "+what
    if reason != ""
        msg += ", because "+reason
    endif
    return msg+". "
EndFunction

; stop_style (from Action_Stop): silently|silent → no DirectNarration; explain:<reason> → stop text with the
; reason; else stop text. "" (SexLab end event) → finish text only.
Function AnimationEnd(Actor speaker=None, String stop_style="")
    DbgEnter("AnimationEnd", "speaker:"+GetDisplayName(speaker)+" stop_style:"+stop_style)
    ; SexLab ended the thread before its first StageStart (P+ sync / recovery / sheathe failure, or another mod
    ; ending it): no start was narrated, so no finish or afterglow either (2026-11-18, DeD restart loop).
    bool never_started = (status != STATUS_ACTIVE)
    ; A clean / prepare ends with its own line and no orgasm text (2026-11-16 log: "Nia and Coralyn finish cleaning
    ; Pussy. Nia failed to orgasm."). Read before Clean_Clear: the playing animation's entry, or the live clean.
    String mouth_end = MouthEndSentence()
    Clean_Clear()
    ; SexLab resets the ending thread while this runs: thread.positions went None mid-function
    ; (Papyrus "Cannot get the length of a non-array", ActionKeys never cleared). Read it once.
    Actor[] ended_actors
    if thread != None
        ended_actors = thread.positions
    endif
    if !ended_actors
        ended_actors = PapyrusUtil.ActorArray(0)
    endif
    int ck = ended_actors.length - 1
    while 0 <= ck
        ClearFutaSex(SexLab, ended_actors[ck])
        ck -= 1
    endwhile
    ending_watching = false
    ending_watch_anim = None
    list_counted = false
    ; The Description Editor is open for a list line (read before LastStage_Close clears it): it closes with the scene.
    bool list_editor_open = list_editor_line >= 0
    LastStage_Close()
    AlignActors()
    PushThread()

    if SexLab != None && thread != None
        float ran_secs = -1.0
        if setup_real_at > 0.0
            ran_secs = Utility.GetCurrentRealTime() - setup_real_at
        endif
        Trace("AnimationEnd","thread id:"+thread.tid+" status:"+thread.GetState()+" stage:"+thread.Stage+" secs_since_setup:"+ran_secs)
        DbgMsg("AnimationEnd", "thread.GetState()="+thread.GetState())
        DbgMsg("AnimationEnd", "SexLab as sslSystemConfig")
        sslSystemConfig config = (SexLab as Quest) as sslSystemConfig

        UnregisterForUpdate()
        orgasm_window_open = false
        orgasm_window_started_at = 0.0
        stage_fold_pending = false
        stage_starting = false
        stage_started_at = 0.0
        ClearStyleLevel()

        ; Leftover Combined orgasm stash folded into the end DN so 0550 still gates
        ; (RegisterEvent-only leftover is invisible to contains(_direct_narration, ...)).
        String end_intent = GetIntentMessage(INTENT_STAGE_END)
        if mouth_end != ""
            end_intent = mouth_end
        endif
        ; Always taken (it clears the stash); a clean / prepare end drops it.
        String orgasm_narration = OrgasmMessagesToNarration(StringUtil.GetLength(end_intent) + 1)
        if mouth_end != ""
            orgasm_narration = ""
            orgasm_overflow = ""
        endif

        ; Post-activity afterglow (individual orgasms: OrgasmEngine, or SexLab SeparateOrgasms); not ongoing sexual activity
        String afterglow = ""
        bool engine_managed = ended_actors.length > 0 && SkyrimNet_SexLab_OrgasmEngine.IsManaged(ended_actors[0])
        ; Read before EndScene drops the engine state.
        String fatigue = FatigueText()
        exhausted_actors = PapyrusUtil.ActorArray(0)
        if orgasm_hook_open
            orgasm_hook_open = false
            SLA_FlushPending(true)
            thread.SendThreadEvent("OrgasmEnd")
        else
            SLA_FlushPending(false)
        endif
        scene_paused = false
        int k = ended_actors.length - 1
        while 0 <= k
            SkyrimNet_SexLab_OrgasmEngine.ActionKeys_Clear(ended_actors[k])
            k -= 1
        endwhile
        ; A StageStart already in flight must not re-begin the ended scene (Engine_BeginScene).
        engine_ended = !is_generic
        SkyrimNet_SexLab_OrgasmEngine.EndScene(sid)
        Trace("AnimationEnd", "--- afterglow positions:"+ended_actors.length+" position_objs:"+position_objs.length+" engine_managed:"+engine_managed+" separate:"+config.SeparateOrgasms)
        int n_ended = ended_actors.length
        if n_ended > position_objs.length
            n_ended = position_objs.length
        endif
        if (config.SeparateOrgasms || engine_managed) && mouth_end == "" && !never_started
            int[] orgasm_expected = animdb.GetOrgasmExpected(thread)
            int j = n_ended - 1
            while 0 <= j 
                String name = SNSL_JMap.getStr(position_objs[j], "name")
                int total_orgasms = SNSL_JMap.getInt(position_objs[j], "total_orgasm")
                int expected = 0
                if orgasm_expected.length > j && orgasm_expected[j] == 1
                    expected = 1
                endif
                String glow_fallback = ""
                if total_orgasms < 1
                    if expected == 1
                        glow_fallback = name+" failed to orgasm. "
                    endif
                elseif total_orgasms >= 1
                    glow_fallback = name+"'s body is recovering from "+total_orgasms+" orgasms. "
                endif
                if glow_fallback != ""
                    ; RenderTemplate does not bind sl, so the branch lives here, not in the template.
                    String glow_template = "helpers/sexlab/afterglow"
                    if total_orgasms < 1
                        glow_template = "helpers/sexlab/afterglow_failed"
                    endif
                    int glow_obj = JMap.object()
                    JMap.setStr(glow_obj, "name", name)
                    JMap.setInt(glow_obj, "total_orgasms", total_orgasms)
                    JMap.setInt(glow_obj, "expected", expected)
                    afterglow += RenderSlPrompt(glow_template, glow_obj, glow_fallback)
                endif
                j -= 1 
            endwhile
        endif 

        ; Mirror AnimationStart: "A and B finish <intent>."
        String end_message = end_intent
        if orgasm_narration != ""
            end_message = orgasm_narration + " " + end_message
        endif
        if fatigue != ""
            end_message += " " + fatigue
        endif
        if afterglow != ""
            ; Lowest priority of the end DN: over the budget it becomes an event.
            if StringUtil.GetLength(end_message) + 1 + StringUtil.GetLength(afterglow) <= NarrationMaxChars()
                end_message += " "+afterglow
            else
                orgasm_overflow += afterglow
            endif
        endif
        Bool skip_narration = (stop_style == "silently" || stop_style == "silent")
        if never_started
            ; Only a person's explicit stop (Action_Stop) is still narrated, as the stop line alone.
            if speaker == None
                skip_narration = true
                orgasm_overflow = ""
            endif
            Trace("AnimationEnd", "thread ended before it started animating, end narration:"+(!skip_narration)+" stop_style:"+stop_style)
        endif
        if speaker != None && !skip_narration
            ; Stopped by someone (Action_Stop): "Bob gently stops <intent>[, because <reason>]. " + finish text.
            String reason = ""
            if StringUtil.GetLength(stop_style) > 8 && StringUtil.Substring(stop_style, 0, 8) == "explain:"
                reason = StringUtil.Substring(stop_style, 8, StringUtil.GetLength(stop_style) - 8)
            endif
            if never_started
                end_message = StopMessage(speaker, stop_style, reason)
            else
                end_message = StopMessage(speaker, stop_style, reason) + end_message
            endif
        endif
        int d = 0
        while d < n_ended
            String dbg_name = SNSL_JMap.getStr(position_objs[d], "name")
            int dbg_total = SNSL_JMap.getInt(position_objs[d], "total_orgasm")
            DbgMsg("AnimationEnd", dbg_name+" total_orgasms:"+dbg_total) ; debug-total_orgasms
            d += 1
        endwhile
        DbgMsg("AnimationEnd", "end_message:"+end_message+" skip_narration:"+skip_narration) ; debug-total_orgasms
        int end_level = NarrationLevel("sexlab.narration.end_level")
        if !skip_narration && end_level < 3
            ; sexlab.narration.end_level below Direct: the finish as an event / short event / nothing.
            NarrateBelowDirect(end_level, "end", end_message, sender, receiver, True)
            SendOrgasmOverflow(sender, receiver)
        elseif !skip_narration
            if has_player
                DirectNarration(end_message, sender, receiver, purge_dialogue=True)
            else
                ; The LLM must learn the scene is over: an optional DN (direct when it carries an orgasm
                ; or afterglow and the player is nearby), else always an event, even when deduped.
                bool sent = false
                if orgasm_narration != "" || afterglow != ""
                    sent = DirectNarration_Nearby("end", end_message, sender, receiver)
                else
                    sent = DirectNarration_optional("end", end_message, sender, receiver)
                endif
                if !sent
                    RegisterEventForce("end", end_message, sender, receiver)
                endif
            endif
            SendOrgasmOverflow(sender, receiver)
        endif
        orgasm_overflow = ""
    endif

    ; Scene view showing this scene's Description Editor -> Scene Creator (the target is no longer in a scene).
    if list_editor_open && SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
        ; Not the Scene Creator: it would start over with whoever the player looks at (2026-12-15).
        Trace("AnimationEnd", "the editor was open for a list line: closing the WebUI")
        SkyrimNet_SexLab_WebUI.WebUI_CloseOverlay()
    else
        WebUI_RerouteForFocus(false)
    endif

    Release()
    DbgEnd("AnimationEnd")
EndFunction 

; --------------------------------------------
; Orgasm Handlers
; --------------------------------------------

; --------------------------------------------
; AnimationEnd, before Clean_Clear: "Coralyn finishes cleaning Nia's pussy." / "Bob finishes preparing Nia's pussy."
; when a clean or prepare is playing, or the playing animation was one (its list opened, then the scene stopped).
; "" otherwise.
String Function MouthEndSentence()
    return MouthSentence(INTENT_STAGE_END)
EndFunction

; A clean / prepare playing (clean_active, or the playing animation's entry): its sentence for intent_stage, "" when
; none. In a victim scene a victim giver is forced: "Bob forces Mary to clean Bob's cock." / "Bob is forcing Mary to
; clean …" / "Bob finishes forcing Mary to clean …" (assailant_names, CountKey for the verb). Otherwise
; "Mary cleans Bob's cock." / "Mary is cleaning …" / "Mary finishes cleaning Bob's cock."
String Function MouthSentence(int intent_stage)
    Actor g = None
    Actor r = None
    String part = ""
    String kind = ""
    if clean_active && clean_giver != None && clean_receiver != None
        g = clean_giver
        r = clean_receiver
        part = clean_part
        kind = clean_kind
    elseif thread != None && thread.Animation != None
        int i = AnimIntent_Find(thread.Animation.Registry)
        if AnimIntent_IsMouth(i)
            g = ai_givers[i]
            r = ai_receivers[i]
            part = ai_parts[i]
            kind = ai_acts[i]
        endif
    endif
    if g == None || r == None
        return ""
    endif
    part = MouthPartWord(part)
    if part == ""
        part = "body"
    endif
    String verb = "clean"
    if kind == "prepare"
        verb = "prepare"
    endif
    String object = GetDisplayName(r)+"'s "+part
    if num_victims > 0 && assailant_names != "" && thread != None && thread.IsVictim(g)
        return VictimVerb(intent_stage, assailant_names, CountKey("assailant") == 1, " forcing", " forces", " force", "", \
            GetDisplayName(g)+" to "+verb+" "+object)
    endif
    return VictimVerb(intent_stage, GetDisplayName(g), true, " "+verb+"ing", " "+verb+"s", " "+verb, "", object)
EndFunction

; "<lead without its final .>, <desc>": "Bob forces DoDo to cuddle, Bob moves behind DoDo ...". desc "": lead.
String Function SentenceJoin(String lead, String desc)
    if desc == ""
        return lead
    endif
    int n = StringUtil.GetLength(lead)
    if n > 0 && StringUtil.Substring(lead, n - 1, 1) == "."
        lead = StringUtil.Substring(lead, 0, n - 1)
    endif
    return lead+", "+desc
EndFunction

; "<subject> <verb> <rest>." by intent_stage, one: singular subject. Start: "Bob [adverb] rapes DoDo." Ongoing: "Bob is
; [adverb] raping DoDo." / "Bob and Mary are …". End: "Bob finishes raping DoDo." / "Bob and Mary finish …".
; gerund / singular / plural start with a space (" rapes"): Papyrus pools strings case-insensitively, and a bare
; "rape" literal came back as another script's "Rape" (2026-12-13: "Bob and Thorald Rape DoDo."); " rape" is its own
; entry.
String Function VictimVerb(int intent_stage, String subject, bool one, String gerund, String singular, String plural, String adverb, String rest)
    String s = subject
    if intent_stage == INTENT_STAGE_END
        if one
            s += " finishes"
        else
            s += " finish"
        endif
        return s+gerund+" "+rest+"."
    endif
    if intent_stage == INTENT_STAGE_START
        if adverb != ""
            s += " "+adverb
        endif
        if one
            s += singular
        else
            s += plural
        endif
        return s+" "+rest+"."
    endif
    if one
        s += " is"
    else
        s += " are"
    endif
    if adverb != ""
        s += " "+adverb
    endif
    return s+gerund+" "+rest+"."
EndFunction

; Victim scene (num_victims > 0) text for intent_stage, by the intent. Clean / prepare: MouthSentence. Cuddling is
; forced: "Bob forces DoDo to cuddle." Kissing, comforting, showing affection keep their verb: "Bob kisses DoDo."
; Every other (sexual) intent: "Bob rapes DoDo." / "Bob and Mary rape DoDo." / "Bob rapes Mary and DoDo.",
; "Bob is raping DoDo.", "Bob finishes raping DoDo.". "" when not a victim scene or a name list is empty.
String Function VictimSentence(int intent_stage)
    if num_victims < 1 || assailant_names == "" || victim_names == ""
        return ""
    endif
    String mouth = MouthSentence(intent_stage)
    if mouth != ""
        return mouth
    endif
    bool one = CountKey("assailant") == 1
    String adverb = ""
    if intent_stage != INTENT_STAGE_END
        adverb = GetSpeedAdverb()
    endif
    if intent == "cuddling"
        return VictimVerb(intent_stage, assailant_names, one, " forcing", " forces", " force", "", victim_names+" to cuddle")
    elseif intent == "kissing"
        return VictimVerb(intent_stage, assailant_names, one, " kissing", " kisses", " kiss", adverb, victim_names)
    elseif intent == "comforting"
        return VictimVerb(intent_stage, assailant_names, one, " comforting", " comforts", " comfort", adverb, victim_names)
    elseif intent == "showing affection"
        return VictimVerb(intent_stage, assailant_names, one, " showing affection to", " shows affection to", " show affection to", adverb, victim_names)
    endif
    return VictimVerb(intent_stage, assailant_names, one, " raping", " rapes", " rape", adverb, victim_names)
EndFunction

; Captures the orgasm message sent just before the last stage 
; We have a race condition where other HookOrgasmStart listeners 
; may send their messages before we get ours.
; We will there for store all the orgasm messages 
; and send them at the start of the next stage. 
; When a DOM slave is in the thread, do not flush on StageStart and do not
; use thread.UpdateTimer as the clock (P+ _ForceAdvance hops). Arm a Scene
; OnUpdate window so a last-stage melt can join the player in one DN.
; --------------------------------------------
Function OrgasmCombined()
    DbgEnter("OrgasmCombined")
    AlignActors()
    int[] orgasm_expected = animdb.GetOrgasmExpected(thread)
    int i = 0
    int num_actors = thread.positions.length
    EnsureActorArraysLargeEnough(num_actors)
    bool has_dom_slave = ThreadHasDomSlave()
    while i < num_actors
        int obj = position_objs[i]
        bool no_orgasm = SNSL_JMap.getInt(obj, "no_orgasm") == 1
        bool is_dom_slave = SNSL_JMap.getInt(obj,"dom_slave") == 1

        if orgasm_expected[i] == 1 && !no_orgasm && !is_dom_slave && orgasm_messages[i] == ""
            StashOrgasm(i, thread.positions[i], ORGASM_KIND_ORGASM)
        endif
        i += 1
    endwhile
    if orgasm_messages_set
        if has_dom_slave
            Trace("OrgasmCombined", "--- DOM window, skip UpdateTimer")
            ArmOrgasmWindow()
        elseif thread != None && (!IsSexLabPPlus() || thread.AutoAdvance)
            thread.UpdateTimer(4.0)
        endif
    endif

    DbgEnd("OrgasmCombined")
EndFunction

; Used for SLSO.esp / another plugin's SexLab orgasm (invoked from Manager as a Function call)
; from_engine: the OrgasmEngine already decided (a forced request may target a no_orgasm actor).
; Stashes and arms the window: the engine's group join for this orgasm (NoteExternalOrgasm) lands
; in the same window, so both are one DirectNarration.
Function OrgasmIndividual(Actor akActor, int full_enjoyment, int num_orgasms, bool from_engine = false)
    DbgEnter("OrgasmIndividual", "akActor:"+GetDisplayName(akActor)+" full_enjoyment:"+full_enjoyment+" num_orgasms:"+num_orgasms+" from_engine:"+from_engine)
    if akActor == None || thread == None
        Trace("OrgasmIndividual","akActor or thread is None")
        DbgReturn("OrgasmIndividual", "void")
        return
    endif

    String name = GetDisplayName(akActor)
    int obj = GetObjFromActor(akActor)
    if obj > 0 && !from_engine
        ; Only the deny blocks; not expected (no_orgasm) can still orgasm via the mini-game.
        if SNSL_JMap.getInt(obj, "deny_orgasm") == 1
            Trace("OrgasmIndividual",name+" orgasm denied")
            DbgReturn("OrgasmIndividual", "void")
            return
        endif
    endif

    EnsureActorArraysLargeEnough(thread.positions.length)
    int i = thread.positions.Find(akActor)
    if i < 0
        Trace("OrgasmIndividual", name+" not in thread.positions")
        DbgEnd("OrgasmIndividual")
        return
    endif
    ; SLSO sends an absolute count (num_orgasms >= 0).
    StashOrgasm(i, akActor, ORGASM_KIND_ORGASM, "", num_orgasms)
    ArmOrgasmWindow()
    DbgEnd("OrgasmIndividual")
EndFunction

; DOM melt (and the Description Editor button for unmanaged actors). The melt text is stashed as a
; key with {n} for the name, so slaves with the same text merge into one sentence, then the window
; joins it with the player / group joiners into one DirectNarration.
; ignore_no_orgasm: manual trigger (Description Editor orgasm button) narrates even when denied.
Function OrgasmCustom(Actor akActor, String msg, bool ignore_no_orgasm = false)
    DbgEnter("OrgasmCustom", "akActor:"+GetDisplayName(akActor)+" msg:"+msg+" ignore_no_orgasm:"+ignore_no_orgasm)

    ; DOM rolls its own orgasm and ignores SexLab DisableOrgasm; honor deny_orgasm.
    ; Not expected (no_orgasm) no longer blocks: it only stops passive gain.
    int obj = GetObjFromActor(akActor)
    if !ignore_no_orgasm && obj > 0 && SNSL_JMap.getInt(obj, "deny_orgasm") == 1
        Trace("OrgasmCustom", "--- "+GetDisplayName(akActor)+" orgasm denied, dropping")
        DbgEnd("OrgasmCustom")
        return
    endif
    if thread == None
        Trace("OrgasmCustom", "--- thread is None, aborting")
        DbgEnd("OrgasmCustom")
        return
    endif

    EnsureActorArraysLargeEnough(thread.positions.length)
    int i = thread.positions.Find(akActor)
    if i < 0
        Trace("OrgasmCustom", "--- actor not in thread.positions, stash skipped "+GetDisplayName(akActor))
        DbgEnd("OrgasmCustom")
        return
    endif
    String melt_key = MeltKey(akActor, msg)
    if melt_key != ""
        StashOrgasm(i, akActor, ORGASM_KIND_MELT, melt_key)
    else
        StashOrgasm(i, akActor, ORGASM_KIND_ORGASM)
    endif
    Trace("OrgasmCustom", "--- stash "+GetDisplayName(akActor)+" slot:"+i+" key:"+melt_key)
    ArmOrgasmWindow()
    DbgEnd("OrgasmCustom")
EndFunction

; Narration budget (sexlab.narration.max_chars): DirectNarration text past it moves its lowest-priority
; parts into one event (SendOrgasmOverflow).
int Function NarrationMaxChars()
    if main && main.narration_max_chars > 0
        return main.narration_max_chars
    endif
    return 350
EndFunction

; Appends part when it fits the budget, else queues it for the overflow event.
String Function FitOrOverflow(String text, String part, int budget)
    if part == ""
        return text
    endif
    String sep = ""
    if text != "" && StringUtil.GetNthChar(text, StringUtil.GetLength(text) - 1) != " "
        sep = " "
    endif
    if StringUtil.GetLength(text) + StringUtil.GetLength(sep) + StringUtil.GetLength(part) <= budget
        return text + sep + part
    endif
    if orgasm_overflow != ""
        orgasm_overflow += " "
    endif
    orgasm_overflow += part
    return text
EndFunction

; The one orgasm message for everything stashed (see docs/reference/orgasm-narration.md, message table).
; Each actor is in one state; names in a state are joined "A" / "A and B" / "A, B, and C".
; Always in the DN: allow prefix, forced, DOM melt, orgasming, denied. While the budget allows
; (reserve = room the caller needs): cum, recovering / not orgasming, folded arouse / calm.
; The rest is left in orgasm_overflow for SendOrgasmOverflow. "" when nobody orgasmed.
String Function OrgasmMessagesToNarration(int reserve = 0)
    orgasm_overflow = ""
    if thread == None || !orgasm_messages_set || !orgasm_messages
        orgasm_prefix = ""
        orgasm_extras = ""
        return ""
    endif
    orgasm_messages_set = false
    int n = thread.positions.length
    if n > orgasm_messages.length
        n = orgasm_messages.length
    endif
    if n < 1
        orgasm_prefix = ""
        orgasm_extras = ""
        return ""
    endif
    EnsureActorArraysLargeEnough(n)
    int[] orgasm_expected = animdb.GetOrgasmExpected(thread)
    String player_name = GetDisplayName(Game.GetPlayer())

    String[] forced_names = Utility.CreateStringArray(n)
    String[] orgasm_names = Utility.CreateStringArray(n)
    String[] again_names = Utility.CreateStringArray(n)
    String[] denied_names = Utility.CreateStringArray(n)
    String[] denied_by = Utility.CreateStringArray(n)
    int[] denied_band = Utility.CreateIntArray(n)
    String[] recovering_names = Utility.CreateStringArray(n)
    String[] idle_names = Utility.CreateStringArray(n)
    int[] idle_band = Utility.CreateIntArray(n)
    int forced_n = 0
    int orgasm_n = 0
    int again_n = 0
    int denied_n = 0
    int recovering_n = 0
    int idle_n = 0
    Actor recovering_one = None
    String legacy = ""
    String dom_not = ""
    bool orgasm_happened = false
    bool ejaculation_happened = false

    int k = 0
    while k < n
        ; position_objs, not actors_objs: actors_objs holds snapshots, so MarkOrgasmNarrated's
        ; orgasm_narrated write would be lost on the next relink.
        int obj = 0
        if k < position_objs.length
            obj = position_objs[k]
        endif
        Actor a = thread.positions[k]
        String name = SNSL_JMap.getStr(obj, "name")
        if name == ""
            name = GetDisplayName(a)
        endif
        int kind = orgasm_kinds[k]
        bool fired = orgasm_messages[k] != ""
        bool dom_unspoken = false
        if !fired && orgasm_expected.length > k && orgasm_expected[k] == 1 && SNSL_JMap.getInt(obj, "dom_slave") == 1
            ; Dom Combined fallback: custom raced empty this window (unspoken total bump).
            int total = GetTotalOrgasms(a)
            if total < 1
                total = SNSL_JMap.getInt(obj, "total_orgasm")
            endif
            if total > SNSL_JMap.getInt(obj, "orgasm_narrated")
                dom_unspoken = true
            endif
        endif

        if fired || dom_unspoken
            orgasm_happened = true
            ; Totals were bumped when the slot was stashed.
            if SNSL_JMap.getInt(obj, "has_penis") == 1
                ejaculation_happened = true
            endif
            if kind == ORGASM_KIND_FORCED
                forced_names[forced_n] = name
                forced_n += 1
            elseif kind == ORGASM_KIND_NONE && fired
                ; Legacy verbatim text (older stash).
                legacy += orgasm_messages[k]
            elseif kind == ORGASM_KIND_AGAIN || (kind != ORGASM_KIND_ORGASM && GetTotalOrgasms(a) > 1)
                again_names[again_n] = name
                again_n += 1
            else
                orgasm_names[orgasm_n] = name
                orgasm_n += 1
            endif
            ; Melt slots keep their key for the melt pass below.
            if kind != ORGASM_KIND_MELT
                orgasm_messages[k] = ""
                orgasm_kinds[k] = 0
            endif
            MarkOrgasmNarrated(obj, a)
        elseif SNSL_JMap.getInt(obj, "deny_orgasm") == 1
            String by = SNSL_JMap.getStr(obj, "deny_by")
            if by == ""
                by = player_name
            endif
            denied_names[denied_n] = name
            denied_by[denied_n] = by
            denied_band[denied_n] = EnjoymentBand(LiveEnjoyment(a))
            denied_n += 1
        elseif orgasm_expected.length > k && orgasm_expected[k] == 1 && SNSL_JMap.getInt(obj, "dom_slave") == 1 && GetTotalOrgasms(a) < 1 && SNSL_JMap.getInt(obj, "total_orgasm") < 1
            dom_not += main.handler_dom.HandleOrgasmDenied(a)
        elseif GetTotalOrgasms(a) > 0
            recovering_names[recovering_n] = name
            recovering_n += 1
            recovering_one = a
        else
            idle_names[idle_n] = name
            idle_band[idle_n] = EnjoymentBand(LiveEnjoyment(a))
            idle_n += 1
        endif
        k += 1
    endwhile

    ; DOM melts: one sentence per distinct melt text, {n} -> every slave who melted with it.
    String melts = ""
    int m = 0
    while m < n
        if orgasm_kinds[m] == ORGASM_KIND_MELT && orgasm_messages[m] != ""
            String melt_key = orgasm_messages[m]
            String[] melt_names = Utility.CreateStringArray(n)
            int melt_n = 0
            int j = m
            while j < n
                if orgasm_kinds[j] == ORGASM_KIND_MELT && orgasm_messages[j] == melt_key
                    String melt_name = SNSL_JMap.getStr(position_objs[j], "name")
                    if melt_name == ""
                        melt_name = GetDisplayName(thread.positions[j])
                    endif
                    melt_names[melt_n] = melt_name
                    melt_n += 1
                    orgasm_messages[j] = ""
                    orgasm_kinds[j] = 0
                endif
                j += 1
            endwhile
            melts += ReplaceAll(melt_key, "{n}", JoinNames(melt_names, melt_n)) + ". "
        endif
        m += 1
    endwhile

    ; Denied, grouped by who denied them and enjoyment band (BandLeadIn).
    String denied = ""
    int d = 0
    while d < denied_n
        if denied_by[d] != ""
            String denier = denied_by[d]
            int band = denied_band[d]
            String[] group = Utility.CreateStringArray(denied_n)
            int group_n = 0
            int e = d
            while e < denied_n
                if denied_by[e] == denier && denied_band[e] == band
                    group[group_n] = denied_names[e]
                    group_n += 1
                    denied_by[e] = ""
                endif
                e += 1
            endwhile
            denied += BandLeadIn(band) + NamesClause(group, group_n, "was denied an orgasm by "+denier+".", "were denied an orgasm by "+denier+".")
        endif
        d += 1
    endwhile

    String must = orgasm_prefix
    must += NamesClause(forced_names, forced_n, "is forced to orgasm by "+player_name+".", "are forced to orgasm by "+player_name+".")
    must += melts
    must += NamesClause(orgasm_names, orgasm_n, "is orgasming.", "are orgasming.")
    must += NamesClause(again_names, again_n, "is orgasming again.", "are orgasming again.")
    must += legacy
    if orgasm_happened && thread.Animation != None && AnimHasTag("tentacles")
        must += "The tentacles is orgasming and flooding cum both inside and outside. "
    endif
    must += denied

    String others = ""
    if recovering_n == 1
        others += recovering_names[0]+" is recovering from "+PossessivePronoun(recovering_one)+" orgasm. "
    else
        others += NamesClause(recovering_names, recovering_n, "", "are recovering from their orgasms.")
    endif
    ; Not orgasming, one sentence per enjoyment band, lowest first (BandLeadIn).
    int band_i = 0
    while band_i < 4
        String[] band_names = Utility.CreateStringArray(n)
        int band_n = 0
        int b = 0
        while b < idle_n
            if idle_band[b] == band_i
                band_names[band_n] = idle_names[b]
                band_n += 1
            endif
            b += 1
        endwhile
        if band_n > 0
            others += BandLeadIn(band_i) + NamesClause(band_names, band_n, "is not orgasming right now.", "are not orgasming right now.")
        endif
        band_i += 1
    endwhile
    others += dom_not

    String cum = ""
    if ejaculation_happened
        int i = 0
        while i < n
            String cum_msg = AddCum(i, thread.positions[i], thread.positions[i].GetDisplayName())
            if cum_msg != ""
                if cum != "" && StringUtil.GetNthChar(cum, StringUtil.GetLength(cum) - 1) != " "
                    cum += " "
                endif
                cum += cum_msg
            endif
            i += 1
        endwhile
    endif

    String extras = orgasm_extras
    orgasm_prefix = ""
    orgasm_extras = ""
    if !orgasm_happened
        return ""
    endif
    int budget = NarrationMaxChars() - reserve
    String narration = must
    narration = FitOrOverflow(narration, cum, budget)
    narration = FitOrOverflow(narration, others, budget)
    narration = FitOrOverflow(narration, extras, budget)
    return narration
EndFunction

Function MarkOrgasmNarrated(int obj, Actor akActor)
    if obj == 0
        return
    endif
    int spoken = 0
    if akActor != None
        spoken = GetTotalOrgasms(akActor)
    endif
    if spoken < 1
        spoken = SNSL_JMap.getInt(obj, "total_orgasm")
    endif
    SNSL_JMap.setInt(obj, "orgasm_narrated", spoken)
    if akActor != None
        StorageUtil.SetIntValue(akActor, storage_orgasm_narrated_key, spoken)
    endif
EndFunction

bool Function ThreadHasDomSlave()
    if !position_objs || thread == None
        return false
    endif
    int i = 0
    int n = thread.positions.length
    while i < n && i < position_objs.length
        if SNSL_JMap.getInt(position_objs[i], "dom_slave") == 1
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

float Function GetOrgasmDelay()
    float delay = 5.0
    if main
        delay = main.orgasm_delay
    endif
    if delay < 0.5
        delay = 0.5
    endif
    return delay
EndFunction

Function ArmOrgasmWindow()
    float delay = GetOrgasmDelay()
    float now = Utility.GetCurrentRealTime()
    float cap = delay * 2.0
    if !orgasm_window_open || orgasm_window_started_at <= 0.0
        orgasm_window_started_at = now
        orgasm_window_open = true
        RegisterForSingleUpdate(delay)
        Trace("ArmOrgasmWindow", "--- delay:"+delay)
        return
    endif
    float elapsed = now - orgasm_window_started_at
    float remaining = cap - elapsed
    if remaining <= 0.0
        Trace("ArmOrgasmWindow", "--- cap reached elapsed:"+elapsed+" cap:"+cap+", flush now")
        FlushOrgasmWindow()
        return
    endif
    if remaining > delay
        remaining = delay
    endif
    orgasm_window_open = true
    RegisterForSingleUpdate(remaining)
    Trace("ArmOrgasmWindow", "--- delay:"+remaining+" elapsed:"+elapsed+" cap:"+cap)
EndFunction

Function FlushOrgasmWindow()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.FlushOrgasmWindow", prof_tid)
    UnregisterForUpdate()
    if ending_holding || gate_holding || victim_holding || ending_watching
        RegisterForSingleUpdate(1.0)
    endif
    orgasm_window_open = false
    orgasm_window_started_at = 0.0
    ; The ending jump's StageStart did not come in time: the stash goes out on its own.
    stage_fold_pending = false
    if thread == None
        Trace("FlushOrgasmWindow", "--- thread is None, clearing stash")
        ClearOrgasmStash()
        gate_pending_force = false
        gate_pending_notify = false
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    bool force = gate_pending_force
    gate_pending_force = false
    bool sent = NarrateOrgasmStash(sender, receiver, force)
    if sent && gate_pending_notify
        gate_pending_notify = false
        SkyrimNet_SexLab_OrgasmEngine.GateNarrationSent(sid, ending_response_mark)
    endif
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndFunction

; One DirectNarration for everything stashed, then the parts that did not fit as one event.
; force_direct: always a DirectNarration, NPC-only scenes too (gate pass: the voice times the stage).
; Returns true once the narration actually went out (false: deferred to the window, or nothing stashed).
bool Function NarrateOrgasmStash(Actor source, Actor target, bool force_direct = false)
    ; Two groups narrating at once interleave on the slot arrays (external calls yield): the later
    ; one leaves its stash for the window. A deferred force_direct must survive to that flush.
    if orgasm_narrating
        Trace("NarrateOrgasmStash", "--- busy, stash goes to the window")
        gate_pending_force = gate_pending_force || force_direct
        ArmOrgasmWindow()
        return false
    endif
    orgasm_narrating = true
    ; Match StageStart / AnimationEnd: keep actors_objs aligned with positions
    ; before OrgasmMessagesToNarration reads names / orgasm_narrated.
    AlignActors()
    String orgasm_narration = OrgasmMessagesToNarration()
    if orgasm_narration == ""
        orgasm_narrating = false
        Trace("NarrateOrgasmStash", "--- empty stash")
        return false
    endif
    Trace("NarrateOrgasmStash", "--- "+orgasm_narration+" | overflow: "+orgasm_overflow)
    ; The final-stage hold waits for this narration's response (Ending_Poll).
    int orgasm_level = NarrationLevel("sexlab.narration.orgasm_level")
    if orgasm_level < 3
        ; sexlab.narration.orgasm_level below Direct (force_direct too): no voice, so no response mark.
        NarrateBelowDirect(orgasm_level, "orgasm", orgasm_narration, source, target)
    else
        ending_response_mark = SkyrimNet_SexLab_OrgasmEngine.NarrationMark()
        if has_player || force_direct
            DirectNarration(orgasm_narration, source, target, purge_dialogue=has_player)
        else
            DirectNarration_Nearby("orgasm", orgasm_narration, source, target)
        endif
        orgasm_dn_at = Utility.GetCurrentRealTime()
    endif
    SendOrgasmOverflow(source, target)
    orgasm_narrating = false
    jump_event_sent = false
    return true
EndFunction

; Lower-priority orgasm parts (cum, not orgasming, arouse / calm) that did not fit the DN budget.
; Never holds an orgasm gate string, so CheckDuplicate cannot blank the DN it follows.
Function SendOrgasmOverflow(Actor source, Actor target)
    if orgasm_overflow == ""
        return
    endif
    String overflow = orgasm_overflow
    orgasm_overflow = ""
    NarrateBelowDirect(NarrationLevel("sexlab.narration.orgasm_level"), "sexlab update", overflow, source, target)
EndFunction

; Final stage ending within the window's cap (2x orgasm_delay from its start): keep the stash for
; AnimationEnd, which folds it into the finish DN. Past the cap the next OnUpdate flushes.
bool Function OrgasmWindow_HoldForFinish()
    ; jump_event_sent: the final stage's event went out; the jump's orgasm DN follows it at once.
    if !orgasm_window_open || ending_holding || gate_holding || jump_event_sent || !IsFinalStage() || orgasm_window_started_at <= 0.0
        return false
    endif
    float remaining = SkyrimNet_SexLab_OrgasmEngine.FinalStageRemaining(sid)
    if remaining < 0.0
        return false
    endif
    float elapsed = Utility.GetCurrentRealTime() - orgasm_window_started_at
    if elapsed + remaining + 1.0 > GetOrgasmDelay() * 2.0
        return false
    endif
    Trace("OnUpdate", "--- holding orgasm window for finish remaining:"+remaining+" elapsed:"+elapsed)
    RegisterForSingleUpdate(remaining + 1.0)
    return true
EndFunction

; A stash waiting to fold into the next stage DN: SexLab's stage turn often lands after orgasm_delay
; (2026-10-08: flushed 0.15 s after StageStart began). Wait for StageStart, up to the window's cap.
bool Function OrgasmWindow_HoldForStage()
    if !stage_fold_pending || !orgasm_window_open || orgasm_window_started_at <= 0.0
        return false
    endif
    float left = GetOrgasmDelay() * 2.0 - (Utility.GetCurrentRealTime() - orgasm_window_started_at)
    if left <= 0.0
        return false
    endif
    if left > 0.5
        left = 0.5
    endif
    Trace("OnUpdate", "--- holding orgasm window for the stage fold starting:"+stage_starting+" left:"+left)
    RegisterForSingleUpdate(left)
    return true
EndFunction

; OnUpdate menu branch: push the actor-change wait and the ending watch forward by the time since the last menu
; tick (Ending_Watch does the same for the pause key). A load resets real time: a negative step is skipped.
Function Menu_FreezeDeadlines()
    float now = Utility.GetCurrentRealTime()
    if menu_tick_at > 0.0 && now > menu_tick_at
        float dt = now - menu_tick_at
        if actor_change_pending
            actor_change_at += dt
        endif
        if ending_watching
            ending_watch_released += dt
            ending_watch_deadline += dt
        endif
    endif
    menu_tick_at = now
EndFunction

Event OnUpdate()
    if prof_tid < 0 && thread != None
        prof_tid = thread.tid
    endif
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene.OnUpdate", prof_tid)
    if Utility.IsInMenuMode()
        RegisterForSingleUpdate(0.5)
        Trace("OnUpdate", "--- orgasm window waiting on menu")
        Menu_FreezeDeadlines()
        LastStage_Poll()
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    menu_tick_at = 0.0
    if Back_Poll()
        ; Num 4's move is still pending: keep a fast tick; the rest of the poll runs as usual.
        RegisterForSingleUpdate(0.5)
    endif
    if actor_change_ended && !orgasm_window_open && !ending_holding && !gate_holding && !victim_holding && !ending_watching
        ActorChange_Poll()
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ; Shared with the scene-ending dialogue hold poll, the gate voice wait and the victim hold.
    if orgasm_window_open || (!ending_holding && !gate_holding && !victim_holding)
        if !orgasm_messages_set
            orgasm_window_open = false
            orgasm_window_started_at = 0.0
            Trace("OnUpdate", "--- orgasm window empty, skip")
        elseif !OrgasmWindow_HoldForStage() && !OrgasmWindow_HoldForFinish()
            Trace("OnUpdate", "--- flushing orgasm window")
            FlushOrgasmWindow()
        endif
    endif
    if gate_holding
        Gate_Poll()
    endif
    ; An open orgasm window keeps its own timing; its flush re-registers this poll.
    if victim_holding && !orgasm_window_open
        Victim_Poll()
    endif
    if ending_holding
        Ending_Poll()
    elseif ending_watching
        Ending_Watch()
    endif
    Clean_Poll()
    LastStage_Poll()
    if actor_change_ended
        ActorChange_Poll()
    endif
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

;----------------------------------------------------
; Add Cum
;----------------------------------------------------
String Function AddCum(int position, Actor akActor, String name)
    ; Add cum overlay 
    DbgEnter("AddCum", "position:"+position+" akActor:"+GetDisplayName(akActor)+" name:"+name)
    DbgMsg("AddCum", "thread.Animation")
    sslBaseAnimation anim = thread.Animation
    DbgMsg("AddCum", "anim.GetCumId position="+position+" stage="+thread.stage)
    int CumId = 0
    if IsSexLabPPlus()
        CumId = SkyrimNet_SexLab_PPlus.CumId(thread as Quest, position)
    else
        CumId = anim.GetCumId(position, thread.stage)
    endif

    ; -1 - no gender 
    ;  0 - Male (also the default values if the actor is not existing)
    ;  1 - Female
    int gender = akActor.GetLeveledActorBase().GetSex()
    ; 0 - male
    ; 1 - female 
    ; 2 - male creature 
    ; 3 - female creature 
    DbgMsg("AddCum", "sexlab.GetGender "+akActor.GetDisplayName())
    int gender_sexlab = SexLabGender(sexlab, akActor)
    DbgMsg("AddCum", "sexlab.GetGender returned "+gender_sexlab)
    bool has_pussy = gender == 1 || gender_sexlab == 1 || gender_sexlab == 3
    String genital = "" 
    if has_pussy
        genital = "pussy"
    else 
        genital = "penis"
    endif 

    String places = "" 
    if cumId > 0
        if cumId == sslObjectFactory.vaginal()
            places = genital
        elseif cumId == sslObjectFactory.oral()
            places = "mouth"
        elseif cumId == sslObjectFactory.anal()
            places = "ass"
        elseif cumId == sslObjectFactory.VaginalOral()
            if has_pussy
                places = genital+" and mouth"
            else
                places = "mouth"
            endif 
        elseif cumId == sslObjectFactory.VaginalAnal()
            if has_pussy
                places = genital+" and ass"
            else
                places = "ass"
            endif 
        elseif cumId == sslObjectFactory.OralAnal()
            places = "mouth and ass"
        elseif cumId == sslObjectFactory.VaginalOralAnal()
            if has_pussy
                places = genital+", mouth, and ass"
            else
                places = "mouth and ass"
            endif 
        endif
    endif 

    if places != ""
        ; Remember where for the character bio (0416_sexlab_cum.prompt).
        bool on_mouth = cumId == sslObjectFactory.oral() || cumId == sslObjectFactory.VaginalOral() || cumId == sslObjectFactory.OralAnal() || cumId == sslObjectFactory.VaginalOralAnal()
        bool on_pussy = has_pussy && (cumId == sslObjectFactory.vaginal() || cumId == sslObjectFactory.VaginalOral() || cumId == sslObjectFactory.VaginalAnal() || cumId == sslObjectFactory.VaginalOralAnal())
        bool on_ass = cumId == sslObjectFactory.anal() || cumId == sslObjectFactory.VaginalAnal() || cumId == sslObjectFactory.OralAnal() || cumId == sslObjectFactory.VaginalOralAnal()
        SkyrimNet_SexLab_Decorators.RecordCum(akActor, on_mouth, on_pussy, on_ass)
        DbgReturn("AddCum", "cum message")
        String cum_fallback = name+"'s "+places+" is dripping with warm sticky cum. "
        int cum_obj = JMap.object()
        JMap.setStr(cum_obj, "name", name)
        JMap.setStr(cum_obj, "places", places)
        return RenderSlPrompt("helpers/sexlab/cum", cum_obj, cum_fallback)
    endif 
    DbgReturn("AddCum", "empty")
    return "" 
EndFunction  

; --------------------------------------------
; --------------------------------------------
String Function GetDescription()
    DbgEnter("GetDescription")
    if thread == None
        DbgReturn("GetDescription", "")
        return ""
    endif
    String desc = animdb.GetThreadStageDescription(thread)
    if desc == "" 
        desc = GetDescriptionFromTags()
    endif 
    return desc 
EndFunction 

; sexlab_get_threads source (C++, Decorators.cpp): refresh thread_obj and hand it over, or drop it
; once the thread is no longer listed. Advancing / Refresh stay listed, so the scene-start push
; (thread still Advancing) and stage-change pushes keep it.
Function PushThread()
    if GetThreadInScene()
        RefreshThreadObj()
        SkyrimNet_SexLab_Decorators.Threads_Set(sid, thread_obj, thread.Positions)
    else
        SkyrimNet_SexLab_Decorators.Threads_Remove(sid)
    endif
EndFunction

; Live enjoyment / strategy / stamina_regen and the speaker fields are added in C++ per call.
int Function RefreshThreadObj()
    DbgEnter("RefreshThreadObj")
    if thread == None
        DbgReturn("RefreshThreadObj", "thread_obj (no thread)")
        return thread_obj
    endif
    alignactors()
    ; Poll: some plugins switch animation via a bare SetAnimation that sends no SexLab event.
    ; Not mid stage-change (Advancing / Refresh are listed too): StageStart syncs those.
    String sl_state = (thread as sslThreadModel).GetState()
    if sl_state == "animating" || sl_state == "prepare"
        CheckAnimationChange()
    endif

    int i = 0
    int num_actors = thread.positions.length
    bool actor_changed = false
    while i < num_actors
        if updateactor(i, thread.positions[i])
            actor_changed = true
        endif
        i += 1
    endwhile
    ; updateactor wrote position_objs after alignactors' relink; refresh the snapshots.
    RelinkActorsObjs(num_actors)
    if actor_changed
        setnames() 
    endif 

    SNSL_JMap.setint(thread_obj, "active", getthreadactive() as int )
    SNSL_JMap.SetStr(thread_obj, "status",status)
    SNSL_JMap.SetStr(thread_obj, "description", getdescription())
    SNSL_JMap.SetStr(thread_obj, "style", style)
    SNSL_JMap.SetStr(thread_obj, "speed", GetSpeedName())

    int names_arr = SNSL_JArray.object()
    int victims_arr = SNSL_JArray.object()
    i = 0
    while i < num_actors
        Actor akActor = thread.positions[i]
        SNSL_JArray.addstr(names_arr, akActor.getdisplayname())
        dbgmsg("RefreshThreadObj", "thread.isvictim "+akActor.getdisplayname())
        if thread.isvictim(akActor)
            SNSL_JArray.addstr(victims_arr, akActor.getdisplayname())
        endif
        i += 1
    endwhile
    SNSL_JMap.setobj(thread_obj, "names", names_arr)
    SNSL_JMap.setobj(thread_obj, "victims", victims_arr)
    SNSL_JMap.SetStr(thread_obj, "location", getlocation())

    dbgreturn("RefreshThreadObj", "thread_obj")
    return thread_obj
EndFunction

String Function GetLocation()

    DbgEnter("GetLocation")
    DbgMsg("GetLocation", "thread.BedTypeId")
    int bed = thread.BedTypeId

    String loc = "the floor"
    if  bed == 1
        loc = "a bedroll "
    elseif bed == 2
        loc = "a single bed "
    elseif bed == 3
        loc = "a double bed "
    endif 

    String[] on_furniture = new String[21]
    on_furniture[0] = "Table"
    on_furniture[1] = "LowTable"
    on_furniture[2] = "JavTable"
    on_furniture[3] = "Pole"
    on_furniture[4] = "wall"
    on_furniture[5] = "horse"
    on_furniture[6] = "Pillory"
    on_furniture[7] = "PilloryLow"
    on_furniture[8] = "Cage"
    on_furniture[9] = "Haybale"
    on_furniture[10] = "Xcross"
    on_furniture[11] = "WoodenPony"
    on_furniture[12] = "EnchantingWB"
    on_furniture[13] = "AlchemyWB"
    on_furniture[14] = "FuckMachine"
    on_furniture[15] = "chair"
    on_furniture[16] = "wheel"
    on_furniture[17] = "DwemerChair"
    on_furniture[18] = "NecroChair"
    on_furniture[19] = "Throne"
    on_furniture[20] = "Stockade"
    ; Add more if needed

    ; Natural phrasing (with preposition/article) parallel to on_furniture, so the
    ; location reads as e.g. "on a table" instead of the bare tag "Table".
    String[] on_furniture_phrase = new String[21]
    on_furniture_phrase[0] = "on a table"
    on_furniture_phrase[1] = "on a low table"
    on_furniture_phrase[2] = "on a table"
    on_furniture_phrase[3] = "on a pole"
    on_furniture_phrase[4] = "against a wall"
    on_furniture_phrase[5] = "on a horse"
    on_furniture_phrase[6] = "in a pillory"
    on_furniture_phrase[7] = "in a pillory"
    on_furniture_phrase[8] = "in a cage"
    on_furniture_phrase[9] = "on a haybale"
    on_furniture_phrase[10] = "on an X-cross"
    on_furniture_phrase[11] = "on a wooden pony"
    on_furniture_phrase[12] = "at an enchanting table"
    on_furniture_phrase[13] = "at an alchemy table"
    on_furniture_phrase[14] = "on a fuck machine"
    on_furniture_phrase[15] = "on a chair"
    on_furniture_phrase[16] = "on a wheel"
    on_furniture_phrase[17] = "on a Dwemer chair"
    on_furniture_phrase[18] = "on a necromancer chair"
    on_furniture_phrase[19] = "on a throne"
    on_furniture_phrase[20] = "in a stockade"

    DbgMsg("GetLocation", "thread.Animation")
    sslBaseAnimation anim = thread.Animation
    int i = 0
    bool found = false
    while i < on_furniture.Length && !found
        if AnimTag(anim, on_furniture[i])
            loc = on_furniture_phrase[i]
            found = true
        endif
        i += 1
    endwhile

    if !found 
        if AnimTag(anim, "Cage")
            loc = " in a cage"
        elseif AnimTag(anim, "Gallows")
            loc = " in a gallows"
        elseif AnimTag(anim, "coffin")
            loc = " in a coffin"
        elseif AnimTag(anim, "floating")
            loc = " floating in air"
        elseif AnimTag(anim, "tentacles")
            loc = " with tentacles"
        elseif AnimTag(anim, "gloryhole") || AnimTag(anim, "gloryholem")
            loc = " through a gloryhole"
        endif
    endif 

    DbgReturn("GetLocation", "loc")
    return loc+" "
EndFunction 


; The player is within sexlab.narration.max_distance of sender and has LOS to a scene actor.
bool Function PlayerSeesScene()
    return NarrationNearby(sender) && SexLab_Thread_LOS(Game.GetPlayer())
EndFunction

bool Function SexLab_Thread_LOS(Actor akActor)
    DbgEnter("SexLab_Thread_LOS", "akActor:"+GetDisplayName(akActor))
    if thread == None 
        DbgReturn("SexLab_Thread_LOS", "True")
        return True 
    endif 
    int i = 0
    int num_actors = thread.positions.length
    while i < num_actors 
        if akActor == thread.positions[i] || akActor.HasLOS(thread.positions[i])
            DbgReturn("SexLab_Thread_LOS", "true")
            return true
        endif 
        i += 1
    endwhile 
    DbgReturn("SexLab_Thread_LOS", "false")
    return false
endFunction 

; ---- Animation tags / name (SexLab 1.6x or P+) ----
; P+ sslBaseAnimation proxies keep Name / tags empty (and an empty tag list makes HasTag true for every tag): read
; the registry for the proxy's scene id instead.
bool Function AnimTag(sslBaseAnimation anim, String tag) global
    if anim == None
        return false
    endif
    if IsSexLabPPlus()
        return SkyrimNet_SexLab_PPlus.SceneHasTag(anim.Registry, tag)
    endif
    return anim.HasTag(tag)
EndFunction

bool Function AnimHasTag(String tag)
    if thread == None
        return false
    endif
    return AnimTag(thread.Animation, tag)
EndFunction

String[] Function AnimRawTags(sslBaseAnimation anim) global
    if anim == None
        return Utility.CreateStringArray(0)
    endif
    if IsSexLabPPlus()
        return SkyrimNet_SexLab_PPlus.SceneTags(anim.Registry)
    endif
    return anim.GetRawTags()
EndFunction

String Function AnimName(sslBaseAnimation anim) global
    if anim == None
        return ""
    endif
    if IsSexLabPPlus()
        return SkyrimNet_SexLab_PPlus.SceneName(anim.Registry)
    endif
    return anim.Name
EndFunction

String Function GetTagsString(sslBaseAnimation anim) global
    String[] _tags = AnimRawTags(anim)
    int num_tags = _tags.length
    int i = 0
    String tags_string = ""
    while i < num_tags
        tags_string += _tags[i]
        if i < num_tags - 1
            tags_string += ", "
        endif
        i += 1
    endwhile
    return tags_string
EndFunction

; Fills in_thread (registry strings) and in_thread_anims (registry/name/tags objects) from
; thread.Animations. Entries whose Registry reads back empty are skipped rather than emitted
; half-built -- see KNOWLEDGEBASE "Papyrus VM returns None under overlay pause (2026-09-22)".
; in_thread/in_thread_anims are SNSL_JArray handles (C++ JSON store, not JContainers) -- this
; loop can run ~500 VM calls for a live scene, and JContainers garbage-collects unowned temporary
; objects on a ~10s timer, which used to corrupt this exact payload mid-build.
Function BuildInThreadAnims(sslThreadController _thread, int in_thread, int in_thread_anims)
    if !_thread
        return
    endif
    sslBaseAnimation[] anims = _thread.Animations
    String active_reg = ""
    if _thread.animation
        active_reg = _thread.animation.Registry
    endif
    bool has_active = false
    int ai = 0
    int skipped = 0
    int first_skipped = -1
    while anims && ai < anims.length
        if anims[ai]
            String registry = anims[ai].Registry
            if registry != ""
                has_active = has_active || registry == active_reg
                SNSL_JArray.addStr(in_thread, registry)
                int ao = SNSL_JMap.object()
                SNSL_JMap.setStr(ao, "_registry", registry)
                SNSL_JMap.setStr(ao, "_name", AnimName(anims[ai]))
                SNSL_JMap.setStr(ao, "_tags", GetTagsString(anims[ai]))
                SNSL_JArray.addObj(in_thread_anims, ao)
            else
                skipped += 1
                if first_skipped < 0
                    first_skipped = ai
                endif
            endif
        endif
        ai += 1
    endwhile
    if skipped > 0
        Trace("BuildInThreadAnims", "skipped "+skipped+"/"+anims.length+" anims, first at index "+first_skipped)
    endif
    ; P+: a scene played through ResetScene is not in the playing set; list it so the editor shows it.
    if !has_active && active_reg != "" && IsSexLabPPlus()
        SNSL_JArray.addStr(in_thread, active_reg)
        int act = SNSL_JMap.object()
        SNSL_JMap.setStr(act, "_registry", active_reg)
        SNSL_JMap.setStr(act, "_name", AnimName(_thread.animation))
        SNSL_JMap.setStr(act, "_tags", GetTagsString(_thread.animation))
        SNSL_JArray.addObj(in_thread_anims, act)
    endif
EndFunction


String Function GetDescriptionFromTags()
    ; Get the thread that triggered this event via the thread id
    sslBaseAnimation anim = thread.Animation
    ; Get our list of actors that were in this animation thread.
    Actor[] positions = thread.positions
    int num_actors = positions.length
    String sub_name = ""
    String dom_name = ""
    if num_actors > 0 && positions[0] != None
        sub_name = positions[0].GetDisplayName()
    endif
    if num_actors > 1 && positions[1] != None
        dom_name = positions[1].GetDisplayName()
    endif

    String buffer

    If AnimTag(anim, "aggressive") && dom_name != "" && !desc_no_assault
        buffer = dom_name + " is sexually assaulting " + sub_name + ". "
    Else
        buffer = ""
    EndIf
    buffer += sub_name + " is"

    If AnimTag(anim, "rough")
        buffer += " roughly"
    ElseIf AnimTag(anim, "loving")
        buffer += " lovingly"
    EndIf

    If AnimTag(anim, "cowgirl")
        buffer += ", cowgirl position,"
    ElseIf AnimTag(anim, "missionary")
        buffer += ", missionary position,"
    ElseIf AnimTag(anim, "kneeling")
        buffer += ", kneeling position,"
    ElseIf AnimTag(anim, "standing")
        buffer += ", standing position,"
    EndIf

    ; Solo or masturbation first: toy anims also carry act tags (Vaginal / Oral), and a partner verb with no
    ; partner reads "receiving vaginal sex from." (2026-11-19: solo toy masturbation narrated as partnered sex).
    bool solo = num_actors < 2 || dom_name == ""
    If solo || AnimTag(anim, "masturbation")
        buffer += " masturbating"
        If AnimTag(anim, "toys") || AnimTag(anim, "dildo")
            buffer += " with a toy"
        EndIf
        If !solo
            buffer += " in front of " + dom_name
        EndIf
        buffer += ".\n\n"
        return buffer
    EndIf

    ; Position 0 is the receiver: passive verbs, so the LLM does not read sub_name as the one penetrating.
    If AnimTag(anim, "anal")
        buffer += " receiving anal sex from"
    ElseIf AnimTag(anim, "assjob")
        buffer += " having an assjob by"
    ElseIf AnimTag(anim, "boobjob")
        buffer += " giving a boobjob to"
    ElseIf AnimTag(anim, "thighjob")
        buffer += " giving a thighjob to"
    ElseIf AnimTag(anim, "vaginal")
        buffer += " receiving vaginal sex from"
    ElseIf AnimTag(anim, "fisting")
        buffer += " having her pussy fisted by"
    ElseIf AnimTag(anim, "cunnilingus")
        buffer += " receiving cunnilingus from"
    ElseIf AnimTag(anim, "oral") || AnimTag(anim, "blowjob")
        buffer += " giving a blowjob to"
    ElseIf AnimTag(anim, "spanking")
        buffer += " being spanked by"
    ElseIf AnimTag(anim, "fingering")
        buffer += " being fingered by"
    ElseIf AnimTag(anim, "footjob")
        buffer += " giving a footjob to"
    ElseIf AnimTag(anim, "handjob")
        buffer += " giving a handjob to"
    ElseIf AnimTag(anim, "kissing")
        buffer += " kissing with"
    ElseIf AnimTag(anim, "headpat")
        buffer += " having head patted by"
    ElseIf AnimTag(anim, "hugging")
        buffer += " hugging"
    Else
        buffer += " being fucked by"
        Trace("GetDescriptionFromTags", "no matching animation tag")
    EndIf

    buffer += " " + dom_name
    buffer += ".\n\n"
    return buffer
endFunction

; ------------------------------------------------------
; Style -> passive enjoyment rate (OrgasmEngine: gentle 0.8x, normal 1.0x,
; forceful 1.1x). Animation playback speed is never changed.
; ------------------------------------------------------
Function SetStyle(String _style)
    parent.SetStyle(_style)
    ApplyStyleLevel()
EndFunction

; 0 gentle, 1 normal, 2 forceful (OrgasmEngine speed levels).
int Function GetStyleLevel()
    if style == STYLE_GENTLY
        return 0
    elseif style == STYLE_FORCEFULLY
        return 2
    endif
    return 1
EndFunction

; Speed level (OrgasmEngine) of the scene: style level + HUD slower/faster.
; 0 gentle, 1 normal, 2 forceful. No thread: from the style.
int Function GetSpeedLevel()
    if thread != None && thread.positions.length > 0 && thread.positions[0] != None
        return SkyrimNet_SexLab_OrgasmEngine.GetSpeedLevel(thread.positions[0])
    endif
    return GetStyleLevel()
EndFunction

String Function GetSpeedName()
    int level = GetSpeedLevel()
    if level == 0
        return "gentle"
    elseif level == 2
        return "forceful"
    endif
    return "normal"
EndFunction

String Function GetSpeedAdverb()
    int level = GetSpeedLevel()
    if level == 0
        return "gently"
    elseif level == 2
        return "forcefully"
    endif
    return ""
EndFunction

; Every position gets the level: the engine takes the scene's first actor's, whatever the order.
Function ApplyStyleLevel()
    if thread == None
        return
    endif
    int level = GetStyleLevel()
    Actor[] positions = thread.positions
    int i = 0
    while i < positions.length
        if positions[i] != None
            SkyrimNet_SexLab_OrgasmEngine.SetStyleLevel(positions[i], level)
        endif
        i += 1
    endwhile
    Trace("ApplyStyleLevel", "style:"+style+" level:"+level+" actors:"+positions.length)
EndFunction

Function ClearStyleLevel()
    if thread == None
        return
    endif
    Actor[] positions = thread.positions
    int i = 0
    while i < positions.length
        if positions[i] != None
            SkyrimNet_SexLab_OrgasmEngine.ClearStyleLevel(positions[i])
        endif
        i += 1
    endwhile
EndFunction

; LLM action / style hotkey: change style mid-scene with one DirectNarration.
Function ChangeStyle(Actor who, String _style)
    String style_old = style
    if ApplyStyleChange(_style)
        NarrateStyleChangeFrom(who, style_old)
    endif
EndFunction

; Sets the style without narrating. True if it changed.
bool Function ApplyStyleChange(String _style)
    String style_old = style
    SetStyle(_style)
    if style_old == style
        return false
    endif
    ; HUD faster/slower is relative to the style: the offset resets on a style change.
    if thread != None && thread.positions.length > 0
        SkyrimNet_SexLab_OrgasmEngine.ResetSpeedScale(thread.positions[0])
    endif
    return true
EndFunction

Function NarrateStyleChangeFrom(Actor who, String style_old)
    if orgasm_messages_set
        Trace("ChangeStyle", "--- skipping style DN, orgasm window open")
        return
    endif
    NarrateStyleChange(GetDisplayName(who)+" changes from '"+style_old+"' to '"+style+"'")
EndFunction

; Style change narration at sexlab.narration.style_level (Direct: a DirectNarration).
Function NarrateStyleChange(String msg)
    int level = NarrationLevel("sexlab.narration.style_level")
    if level >= 3
        DirectNarration(msg, sender, receiver)
    else
        NarrateBelowDirect(level, "style", msg, sender, receiver)
    endif
EndFunction

Function SetStyleDialog()
    DbgEnter("SetStyleDialog")
    String style_old = style
    parent.SetStyleDialog()
    ApplyStyleLevel()

    if style_old != style
        if thread != None && thread.positions.length > 0
            SkyrimNet_SexLab_OrgasmEngine.ResetSpeedScale(thread.positions[0])
        endif
        if orgasm_messages_set
            Trace("SetStyleDialog", "--- skipping style DN, orgasm window open")
        else
            String name = GetDisplayName(sender)
            if has_player
                name = GetDisplayName(game.GetPlayer())
            endif
            NarrateStyleChange(name+" changes from '"+style_old+"' to '"+style+"'")
        endif
    endif 
    DbgReturn("SetStyleDialog")
endFunction

; No thread argument: a Form from C++ does not bind to an sslThreadController parameter ("incompatible arguments").
Function WebUI_ExportAnimationMenuState()
    SkyrimNet_SexLab_WebUI.Animation_Menu_Show(BuildWebUIAnimationMenuState())
    ; Same order as ProcessHotkey: the pulldown keeps its last actor until this selects the editor's.
    SkyrimNet_SexLab_WebUI.WebUI_AfterTargetOpen(LastStage_EditorActor(), true)
EndFunction

; Same object as the Scene Menu push (BuildWebUISceneMenuObject carries the Description
; Editor fields), so one build serves both views.
String Function BuildWebUIAnimationMenuState()
    if thread == None
        return "{}"
    endif
    return BuildWebUISceneMenuState()
EndFunction

Function WebUI_OnMenuClose(String json)
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        return
    endif
    bool dirty = JMap.getInt(obj, "_dirty", 0) == 1
    if JMap.hasKey(obj, "_style")
        String style_old = style
        SetStyle(JMap.getStr(obj, "_style", style))
        if style_old != style && has_player
            NarrateStyleChange(GetDisplayName(Game.GetPlayer())+" changes from '"+style_old+"' to '"+style+"'")
        endif
    endif
    ; Apply final position state; AnimDb write only when description/orgasm dirty.
    WebUI_ApplyLivePositions(obj)
    if dirty
        WebUI_SaveMenuState(obj)
    endif
    JValue.release(obj)
EndFunction

Function WebUI_OnMenuLiveUpdate(String json)
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        return
    endif
    if JMap.hasKey(obj, "_style")
        SetStyle(JMap.getStr(obj, "_style", style))
    endif
    if JMap.hasKey(obj, "_intent")
        String intent_new = JMap.getStr(obj, "_intent", intent)
        intent = intent_new
        Engine_PushIntent()
    endif
    WebUI_ApplyLivePositions(obj)
    JValue.release(obj)
EndFunction

; A thread actor's row. Commit rows carry _form_id, since SexLab may have re-sorted the actors after the WebUI
; built them. Live-update rows have none and follow thread order.
int Function WebUI_PositionRowFor(int pos_arr, Actor a, int index)
    int first = JArray.getObj(pos_arr, 0)
    if a && first > 0 && JMap.hasKey(first, "_form_id")
        int fid = a.GetFormID()
        int i = JArray.count(pos_arr)
        while i > 0
            i -= 1
            int po = JArray.getObj(pos_arr, i)
            if po > 0 && JMap.getInt(po, "_form_id", 0) == fid
                return po
            endif
        endwhile
    endif
    return JArray.getObj(pos_arr, index)
EndFunction

; apply_values False (Scene Creator override off): only victim changes are applied; the per-actor
; dressed/orgasm/speaking values stay whatever the animation defaults set.
Function WebUI_ApplyLivePositions(int obj, bool apply_values = true)
    if thread == None || !JMap.hasKey(obj, "_positions")
        return
    endif
    Actor[] positions = thread.Positions
    if !positions
        return
    endif
    int pos_arr = JMap.getObj(obj, "_positions")
    int count = JArray.count(pos_arr)
    int n = positions.length
    if count < n
        n = count
    endif
    EnsureActorArraysLargeEnough(n)
    ; -1 = unchanged this call; 0/1 = new victim value, for the post-loop narration pass below.
    int[] victim_changed_new = Utility.CreateIntArray(n, -1)
    Bool any_victim_change = false
    int i = 0
    while i < n
        int po = WebUI_PositionRowFor(pos_arr, positions[i], i)
        if po > 0 && apply_values
            int no_org = JMap.getInt(po, "_no_orgasm", 0)
            int dressed = JMap.getInt(po, "_dressed", 0)
            String speaking = JMap.getStr(po, "_speaking", "")
            SetPosition(i, positions[i], no_org, speaking)
            SNSL_JMap.setInt(position_objs[i], "dressed", dressed)
            ; A live WebUI commit is an explicit user choice, same as Setup()'s Scene-Creator
            ; hand-off and TM_ApplySpeaking -- lock it so StageStart's ApplyAnimDbSpeaking() never
            ; silently reverts it to the registry default on the next stage transition.
            SNSL_JMap.setInt(position_objs[i], "speaking_locked", 1)
            SNSL_JMap.setInt(position_objs[i], "orgasm_locked", 1)
            SNSL_JMap.setInt(position_objs[i], "dressed_locked", 1)
            SetOrgasmDisabled(positions[i], SNSL_JMap.getInt(position_objs[i], "deny_orgasm") == 1)
            Bool clothed = dressed == 1
            ApplyDressedToActor(positions[i], clothed)
            TM_ApplyClothed(positions[i], clothed)
        endif
        if po > 0 && JMap.hasKey(po, "_victim")
            Bool newVictim = JMap.getInt(po, "_victim", 0) == 1
            Bool wasVictim = thread.IsVictim(positions[i])
            thread.SetVictim(positions[i], newVictim)
            if newVictim != wasVictim
                victim_changed_new[i] = newVictim as int
                any_victim_change = true
            endif
        endif
        i += 1
    endwhile
    ; SetPosition above ran SetActor before this call's SetVictim, so victim/assailant are stale.
    if any_victim_change
        RefreshVictimRoles()
    endif
    ; Narrate victim changes only after every SetVictim above has landed, so the aggressor lookup
    ; (the first other non-victim position) sees the fully-applied state, not a partial one.
    i = 0
    while i < n
        if victim_changed_new[i] >= 0
            NarrateVictimToggle(positions[i], victim_changed_new[i] == 1)
        endif
        i += 1
    endwhile
    if apply_values
        ; no_orgasm may have changed: passive gain + voice gate follow.
        Engine_SetSkills()
        ApplySexLabVoices()
        MarkUserDefaultsDirty()
    endif
EndFunction

; After a live thread.SetVictim: victim faction + num_victims, per-position victim/assailant
; (same rule as SetActor), and the victim/assailant name strings. Does not touch `initiator`.
Function RefreshVictimRoles()
    if thread == None
        return
    endif
    ReconcileVictimFactions()
    Actor[] positions = thread.Positions
    int i = 0
    while positions && i < positions.length && i < position_objs.length
        int obj = position_objs[i]
        if positions[i] != None && obj > 0
            if thread.IsVictim(positions[i])
                SNSL_JMap.setInt(obj, "victim", 1)
                SNSL_JMap.setInt(obj, "assailant", 0)
            elseif num_victims > 0
                SNSL_JMap.setInt(obj, "victim", 0)
                SNSL_JMap.setInt(obj, "assailant", 1)
            else
                SNSL_JMap.setInt(obj, "victim", 0)
                SNSL_JMap.setInt(obj, "assailant", 0)
            endif
        endif
        i += 1
    endwhile
    SetNames()
    Consent_Sync()
EndFunction

; P+: thread.IsAggressive is the "Aggressive" context, which SetVictim does not add or remove. Any victim in
; the thread makes it non-consensual. No-op on 1.6x (IsAggressive follows the victims there).
Function Consent_Sync()
    if thread == None || !IsSexLabPPlus()
        return
    endif
    bool any_victim = false
    Actor[] positions = thread.Positions
    int i = 0
    while i < positions.length && !any_victim
        any_victim = positions[i] != None && thread.IsVictim(positions[i])
        i += 1
    endwhile
    if thread.IsAggressive != any_victim
        Trace("Consent_Sync", "P+ consent:"+(!any_victim))
        SkyrimNet_SexLab_PPlus.SetConsent(thread as Quest, !any_victim)
    endif
EndFunction

; TargetMenu victim toggle on a live scene actor.
Function TM_ApplyVictim(Actor akActor, Bool isVictim)
    if thread == None || akActor == None || thread.Positions.Find(akActor) < 0
        return
    endif
    Bool wasVictim = thread.IsVictim(akActor)
    thread.SetVictim(akActor, isVictim)
    RefreshVictimRoles()
    if wasVictim != isVictim
        NarrateVictimToggle(akActor, isVictim)
    endif
EndFunction

; Fired by WebUI_ApplyLivePositions when a live victim toggle (Description Editor's V column)
; actually flips a position's victim status. Aggressor is the first other position that is not
; itself a victim (thread.IsVictim), read fresh -- does not touch the separate `initiator` field,
; which has its own lifecycle and is explicitly not recomputed on a live SetVictim (see
; PickNonVictimInitiator's own doc comment).
Function NarrateVictimToggle(Actor victim, Bool becameVictim)
    if thread == None || victim == None
        return
    endif
    Actor aggressor = None
    Actor[] positions = thread.Positions
    if positions
        int i = 0
        while i < positions.length && aggressor == None
            Actor a = positions[i]
            if a != None && a != victim && !thread.IsVictim(a)
                aggressor = a
            endif
            i += 1
        endwhile
    endif
    if aggressor == None
        Trace("NarrateVictimToggle", "no non-victim aggressor found, skipping narration for "+GetDisplayName(victim))
        return
    endif
    String msg = ""
    if becameVictim
        msg = aggressor.GetDisplayName()+" starts sexually assaulting "+victim.GetDisplayName()+"."
    else
        msg = aggressor.GetDisplayName()+" switches from sexual assault to sex with "+victim.GetDisplayName()+"."
    endif
    DirectNarration(msg, aggressor, victim)
EndFunction

Function WebUI_SaveMenuState(int obj)
    String registry = ""
    if JMap.hasKey(obj, "_registry")
        registry = JMap.getStr(obj, "_registry", "")
    endif
    if registry == "" && thread && thread.animation
        registry = thread.animation.Registry
    endif
    if registry == ""
        return
    endif
    int payload = JMap.object()
    if JMap.hasKey(obj, "_stages")
        int stages_arr = JMap.getObj(obj, "_stages")
        int count = JArray.count(stages_arr)
        int i = 0
        while i < count
            int st = JArray.getObj(stages_arr, i)
            if st > 0
                int stage_no = JMap.getInt(st, "_stage", i + 1)
                String template = JMap.getStr(st, "_template", "")
                if template != ""
                    int stage_obj = JMap.object()
                    JMap.setStr(stage_obj, "description", template)
                    JMap.setObj(payload, "stage "+stage_no, stage_obj)
                endif
            endif
            i += 1
        endwhile
    endif
    ; Persist O / speaking / clothed with the animation.
    if JMap.hasKey(obj, "_positions")
        int pos_arr = JMap.getObj(obj, "_positions")
        int count = JArray.count(pos_arr)
        int orgasm_arr = JArray.objectWithSize(count)
        int speak_arr = JArray.objectWithSize(count)
        int clothed_arr = JArray.objectWithSize(count)
        int i = 0
        while i < count
            int po = JArray.getObj(pos_arr, i)
            int no_org = 0
            int dressed = 0
            String speaking = ""
            if po > 0
                no_org = JMap.getInt(po, "_no_orgasm", 0)
                dressed = JMap.getInt(po, "_dressed", 0)
                speaking = JMap.getStr(po, "_speaking", "")
            endif
            JArray.setInt(orgasm_arr, i, 1 - no_org)
            JArray.setStr(speak_arr, i, speaking)
            JArray.setInt(clothed_arr, i, dressed)
            i += 1
        endwhile
        JMap.setObj(payload, "orgasm_expected", orgasm_arr)
        JMap.setObj(payload, "speaking_modifiers", speak_arr)
        JMap.setObj(payload, "clothed", clothed_arr)
    endif
    String save_json = ObjectToLowerCaseKeyJson(payload)
    JValue.release(payload)
    animdb.SaveAnimLocal(registry, save_json)
    if registry != ""
        ClearUserAnimDefaults(registry)
    endif
EndFunction

Function WebUI_OnMenuPrevNext(int direction)
    if thread == None || thread.animation == None
        return
    endif
    String state_ = (thread as sslThreadModel).GetState()
    if state_ != "animating"
        Trace("WebUI_OnMenuPrevNext", "ignored, thread state '"+state_+"' stage:"+thread.stage)
    else
        StageStep(direction)
    endif
    SkyrimNet_SexLab_WebUI.Animation_Menu_Show(BuildWebUIAnimationMenuState())
EndFunction

; The player moved the stage by hand (HUD keys, WebUI menu, editor): stages stop following enjoyment and timers take
; over until the stage-mode key or a new animation (Engine_SetStageInputs). After the move: GoToStage already reset the stage's timer, so the hold just drops.
Function StageManual_TakeOver()
    stage_manual = true
    SkyrimNet_SexLab_OrgasmEngine.DisableStageAdvancePrimaryEnjoyment(sid)
    if victim_hold_enjoyment || victim_hold_noprimary
        victim_hold_enjoyment = false
        victim_hold_noprimary = false
        Victim_Drop("stage moved by hand")
    endif
EndFunction

; The last stage, stage by enjoyment: the engine is in it (the final stage after the primary's orgasm, or the end hold;
; the end list need not be up yet), the end list is up on the final stage, or a victim scene is in its end state. The
; animation stays there until a pick, Num 4 or the list's deadline, whatever the enjoyment.
bool Function LastStage_Active()
    if list_switching
        return false
    endif
    if ending_end_state
        return true
    endif
    if !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.enjoyment.stage_advance_primary_enjoyment", true)
        return false
    endif
    if SkyrimNet_SexLab_OrgasmEngine.IsLastStage(sid)
        return true
    endif
    return list_phase != 0 && IsFinalStage()
EndFunction

; A stage key in the last stage. Neither key switches stages to timers. Back (Num 4): close the list, re-arm the ending,
; follow enjoyment again from the stage for the primary's bar; whoever orgasmed keeps draining and the stages follow
; the drain down. Forward (Num 6): pick the list's line; before the list is up (an NPC still deciding) it does nothing.
bool Function LastStage_Step(int direction)
    if direction > 0
        if list_phase == 2 && list_ui
            LastStage_Commit(false)
            return true
        endif
        Trace("LastStage_Step", "next ignored: list phase:"+list_phase+" ui:"+list_ui)
        return false
    endif
    int from = thread.Stage
    ; Before LastStage_Close: its SetEndHold(false) would set the drain to 0; LeaveLastStage marks it free first.
    int target = SkyrimNet_SexLab_OrgasmEngine.LeaveLastStage(sid)
    LastStage_Close()
    Ending_Rearm()
    stage_manual = false
    if target < 1
        target = 1
    endif
    if target != from
        if IsSexLabPPlus()
            pplus_expected_reset = true
            SkyrimNet_SexLab_PPlus.SkipToLegacy(thread as Quest, target)
        else
            thread.GoToStage(target)
            if thread.Stage == from
                ; SexLab ignores GoToStage during its final-stage OrgasmStart (2026-11-07 log: Num 4 1.4 s after the
                ; jump, "stage 5 -> 5", then SexLab's final timer ended the scene). Hold the timer and retry.
                Back_Arm(from, target)
            endif
        endif
    endif
    ; Back to stage advancement: a pause drops too. No TogglePause: the move reset SexLab's timer (StageMode_NewAnimation).
    if scene_paused
        scene_paused = false
        paused_stage = 0
        paused_anim = None
        if IsSexLabPPlus()
            Timer_SyncHold()
        endif
        SkyrimNet_SexLab_OrgasmEngine.SetScenePaused(sid, false)
    endif
    Victim_StageStart()
    Trace("LastStage_Step", "back: stage "+from+" -> "+target+", stages wait for the drain")
    return true
EndFunction

; Num 4 left the last stage but SexLab kept the final stage. LastStage_Close already pulled the list's timer hold, so
; SexLab's final timer would end the scene: hold it again and let Back_Poll retry the move for a few seconds.
Function Back_Arm(int from, int target)
    back_pending = target
    back_from = from
    back_tries = 0
    back_until = Utility.GetCurrentRealTime() + 5.0
    back_next_at = Utility.GetCurrentRealTime() + 0.5
    if thread != None && !scene_paused
        thread.UpdateTimer(PAUSE_HOLD_SECONDS)
    endif
    Trace("Back_Arm", "back: SexLab kept stage "+from+", holding it and retrying -> "+target)
    RegisterForSingleUpdate(0.5)
EndFunction

; From OnUpdate. True while a retry is pending (the caller keeps a 0.5 s tick).
bool Function Back_Poll()
    if back_pending == 0
        return false
    endif
    if thread == None || thread.Animation == None
        Back_Clear()
        return false
    endif
    if thread.Stage != back_from
        Trace("Back_Poll", "back: stage "+back_from+" -> "+thread.Stage+" after "+back_tries+" retries")
        Back_Clear()
        return false
    endif
    float now = Utility.GetCurrentRealTime()
    if now >= back_until
        Trace("Back_Poll", "back: SexLab kept stage "+back_from+" after "+back_tries+" retries, gave up")
        Back_Clear()
        if !scene_paused && !ending_holding && !gate_holding && !victim_holding && !list_held_timer
            thread.UpdateTimer(-PAUSE_HOLD_SECONDS)
            thread.ResolveTimers()
        endif
        return false
    endif
    if now >= back_next_at
        back_tries += 1
        back_next_at = now + 0.5
        thread.GoToStage(back_pending)
        if thread.Stage != back_from
            Trace("Back_Poll", "back: stage "+back_from+" -> "+thread.Stage+" on retry "+back_tries)
            Back_Clear()
            return false
        endif
    endif
    return true
EndFunction

Function Back_Clear()
    back_pending = 0
    back_from = 0
    back_tries = 0
    back_until = 0.0
    back_next_at = 0.0
EndFunction

; ---- Stage moves (SexLab 1.6x or P+). Callers check the thread is Animating. ----
; One stage back (direction < 0) or forward. 1.6x: GoToStage(stage +- 1) within the animation. P+: forward
; follows one edge (P+ opens its own branch menu for the player at a fork) and does nothing at a sink; back
; rewinds the played history. False when there is nowhere to go.
bool Function StageStep(int direction)
    if thread == None || thread.Animation == None
        return false
    endif
    ; Options list up mid-scene: Num 4 closes it and the stage stays; Num 6 steps the stage as usual.
    if direction < 0 && list_mid && list_phase != 0
        Trace("StageStep", "options list closed, stage "+thread.Stage+" kept")
        LastStage_Close()
        return true
    endif
    if LastStage_Active()
        return LastStage_Step(direction)
    endif
    int stage = thread.Stage
    if IsSexLabPPlus()
        if direction < 0
            if stage <= 1
                return false
            endif
            if Ending_CanLeaveFinal()
                Ending_LeaveFinal()
            endif
            pplus_expected_reset = true
            thread.GoToStage(stage - 1)
        else
            if SkyrimNet_SexLab_PPlus.NumBranches(thread as Quest) < 1
                return false
            endif
            thread.GoToStage(stage + 1)
        endif
        Trace("StageStep", "P+ direction:"+direction+" history "+stage+" -> "+thread.Stage)
        StageManual_TakeOver()
        return true
    endif
    if direction < 0
        if stage <= 1
            return false
        endif
        if Ending_CanLeaveFinal()
            Ending_LeaveFinal()
        endif
        thread.GoToStage(stage - 1)
    else
        if stage >= thread.Animation.StageCount()
            return false
        endif
        thread.GoToStage(stage + 1)
    endif
    StageManual_TakeOver()
    return true
EndFunction

; Jump to stage n in AnimDb.ThreadStageNum's numbering (1.6x: the stage; P+: the legacy stage number, via
; SkipTo). False when out of range or already there.
bool Function StageGoTo(int n)
    if thread == None || thread.Animation == None
        return false
    endif
    if n < 1 || n > SkyrimNet_SexLab_AnimDb.ThreadStageCount(thread) || n == SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)
        return false
    endif
    bool leave_final = n < SkyrimNet_SexLab_AnimDb.ThreadStageCount(thread) && Ending_CanLeaveFinal()
    if IsSexLabPPlus()
        bool moved = SkyrimNet_SexLab_PPlus.SkipToLegacy(thread as Quest, n)
        if moved
            if leave_final
                Ending_LeaveFinal()
            endif
            StageManual_TakeOver()
        endif
        return moved
    endif
    if leave_final
        Ending_LeaveFinal()
    endif
    thread.GoToStage(n)
    StageManual_TakeOver()
    return true
EndFunction

; P+: play scene_id in place of the active scene (ResetScene: history reset, actors re-sorted). The playing set
; stays one scene: P+'s enjoyment-wait hops between its entries. False when invalid for these actors.
bool Function PPlus_SwitchScene(String scene_id)
    if thread == None || scene_id == ""
        return false
    endif
    pplus_expected_reset = true
    bool ok = SkyrimNet_SexLab_PPlus.ResetScene(thread as Quest, scene_id)
    if !ok
        pplus_expected_reset = false
        Trace("PPlus_SwitchScene", "P+ rejected scene "+scene_id+" for these actors")
    endif
    return ok
EndFunction

Function WebUI_OnMenuStop()
    if thread == None || !thread.Positions || thread.Positions.length < 1
        return
    endif
    Actor player = Game.GetPlayer()
    SkyrimNet_SexLab_Actions actions = (manager as Quest) as SkyrimNet_SexLab_Actions
    if actions
        actions.SceneStop_Target(player, thread.Positions[0], "stop")
    endif
EndFunction
Function NotePlayedRegistry(String registry)
    if registry == ""
        return
    endif
    int i = 0
    while i < played_registries_count
        if played_registries[i] == registry
            return
        endif
        i += 1
    endwhile
    if !played_registries || played_registries.length < played_registries_count + 1
        String[] grown = Utility.CreateStringArray(played_registries_count + 8)
        i = 0
        while i < played_registries_count
            grown[i] = played_registries[i]
            i += 1
        endwhile
        played_registries = grown
    endif
    played_registries[played_registries_count] = registry
    played_registries_count += 1
EndFunction

Bool Function WasRegistryPlayed(String registry)
    int i = 0
    while i < played_registries_count
        if played_registries[i] == registry
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

; Builds the scene state as an SNSL_JValue handle (C++ JSON store, not JContainers -- see
; KNOWLEDGEBASE "Papyrus VM silently returns None under overlay pause"). Caller serializes via
; SNSL_JValue.dump() or embeds it, and owns release if standalone.
int Function BuildWebUISceneMenuObject()
    int obj = SNSL_JMap.object()
    SNSL_JMap.setStr(obj, "_mode", "active")
    SNSL_JMap.setInt(obj, "_scene_sid", sid)
    SNSL_JMap.setStr(obj, "_connection", "scene:"+sid)
    SNSL_JMap.setStr(obj, "_connection_label", GetIntentMessage(INTENT_STAGE_ONGOING))
    SNSL_JMap.setStr(obj, "_intent", intent)
    SNSL_JMap.setStr(obj, "_style", style)
    int pos_arr = SNSL_JArray.object()
    int n = 0
    if thread && thread.Positions
        n = thread.Positions.length
    endif
    if n == 0 && position_objs
        n = position_objs.length
    endif
    String pos_names_dbg = ""
    int i = 0
    while i < n
        int po = SNSL_JMap.object()
        Actor ak = None
        if thread && thread.Positions && i < thread.Positions.length
            ak = thread.Positions[i]
        endif
        String name = ""
        String uuid = ""
        int form_id = 0
        int victim = 0
        int gender = -1
        if ak
            name = ak.GetDisplayName()
            uuid = GetUUID(ak)
            form_id = ak.GetFormID()
            victim = thread.IsVictim(ak) as int
            gender = CastGender(sexlab, ak)
        elseif position_objs && i < position_objs.length && position_objs[i] > 0
            name = SNSL_JMap.getStr(position_objs[i], "name")
            uuid = SNSL_JMap.getStr(position_objs[i], "uuid")
            form_id = SNSL_JMap.getInt(position_objs[i], "formid", 0)
            if form_id == 0
                String form_str = SNSL_JMap.getStr(position_objs[i], "formid")
                if form_str != ""
                    form_id = form_str as int
                endif
            endif
        endif
        if name != ""
            if pos_names_dbg != ""
                pos_names_dbg += ", "
            endif
            pos_names_dbg += name
        endif
        SNSL_JMap.setStr(po, "_name", name)
        SNSL_JMap.setStr(po, "_uuid", uuid)
        SNSL_JMap.setInt(po, "_form_id", form_id)
        int no_org = 0
        int dressed = 0
        String speaking = ""
        if position_objs && i < position_objs.length && position_objs[i] > 0
            no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", 0)
            dressed = SNSL_JMap.getInt(position_objs[i], "dressed", 0)
            speaking = SpeakingCsvFromIndex(i)
        endif
        SNSL_JMap.setInt(po, "_dressed", dressed)
        SNSL_JMap.setInt(po, "_no_orgasm", no_org)
        int deny = 0
        if position_objs && i < position_objs.length && position_objs[i] > 0
            deny = SNSL_JMap.getInt(position_objs[i], "deny_orgasm", 0)
        endif
        SNSL_JMap.setInt(po, "_deny_orgasm", deny)
        SNSL_JMap.setInt(po, "_victim", victim)
        if ak
            SNSL_JMap.setInt(po, "_dead", ak.IsDead() as int)
        endif
        SNSL_JMap.setStr(po, "_speaking", speaking)
        if gender >= 0
            SNSL_JMap.setInt(po, "_gender", gender)
            SNSL_JMap.setInt(po, "_intersex", IsIntersex(sexlab, ak) as int)
            ; Creature species for the Description Editor's AnimDB `_creatures` filter (scPosRaceKeys).
            if gender >= 2
                SNSL_JMap.setStr(po, "_race_key", GetRaceKeyForActor(sexlab, ak))
                SNSL_JMap.setStr(po, "_race_keys", GetRaceKeysForActor(sexlab, ak))
            endif
        endif
        SNSL_JArray.addObj(pos_arr, po)
        i += 1
    endwhile
    SNSL_JMap.setObj(obj, "_positions", pos_arr)
    SNSL_JMap.setInt(obj, "_position_override", position_override as int)
    int in_thread = SNSL_JArray.object()
    String active_reg = ""
    if thread && thread.animation
        active_reg = thread.animation.Registry
        NotePlayedRegistry(active_reg)
        ; Description Editor fields (this object also feeds Animation_Menu_Configure).
        SNSL_JMap.setStr(obj, "_registry", active_reg)
        SNSL_JMap.setStr(obj, "_anim_name", AnimName(thread.animation))
        SNSL_JMap.setStr(obj, "_tags", GetTagsString(thread.animation))
    endif
    SNSL_JMap.setStr(obj, "_active_registry", active_reg)
    ; A clean in progress: the Description Editor keeps its clean word on (index.html configureDescriptionEditor).
    if (clean_active || clean_pending) && clean_giver != None && clean_receiver != None && clean_part != ""
        int clean_json = SNSL_JMap.object()
        SNSL_JMap.setInt(clean_json, "_giver", clean_giver.GetFormID())
        SNSL_JMap.setInt(clean_json, "_receiver", clean_receiver.GetFormID())
        SNSL_JMap.setStr(clean_json, "_part", clean_part)
        SNSL_JMap.setStr(clean_json, "_kind", clean_kind)
        SNSL_JMap.setObj(obj, "_clean", clean_json)
    endif
    ; Per-animation intents (the Description Editor's list rows show them; a clean row restores the clean word).
    SNSL_JMap.setObj(obj, "_anim_intents", AnimIntent_StateArray())
    int in_thread_anims = SNSL_JArray.object()
    if thread
        BuildInThreadAnims(thread, in_thread, in_thread_anims)
        SNSL_JMap.setInt(obj, "_stage", SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread))
        if thread.animation
            int stage_count = SkyrimNet_SexLab_AnimDb.ThreadStageCount(thread)
            SNSL_JMap.setInt(obj, "_stage_count", stage_count)
            ; One native call builds every stage row (was 2+ natives per stage). Already a plain
            ; JSON string, so no bridge needed -- straight into the SNSL store.
            int stages_arr = SNSL_JValue.objectFromPrototype(animdb.GetThreadStagesJson(thread, stage_count))
            if stages_arr
                SNSL_JMap.setObj(obj, "_stages", stages_arr)
            endif
        endif
    endif
    SNSL_JMap.setObj(obj, "_in_thread_registries", in_thread)
    SNSL_JMap.setObj(obj, "_in_thread_anims", in_thread_anims)
    int played = SNSL_JArray.object()
    i = 0
    while i < played_registries_count
        SNSL_JArray.addStr(played, played_registries[i])
        i += 1
    endwhile
    SNSL_JMap.setObj(obj, "_played_registries", played)
    ; The chain (empty: the page starts it as the playing animation) and what follows its last animation.
    int chain = SNSL_JArray.object()
    i = 0
    while i < chain_count
        SNSL_JArray.addStr(chain, chain_registries[i])
        i += 1
    endwhile
    SNSL_JMap.setObj(obj, "_chain_registries", chain)
    ; Repeats (2026-11-17): the playing entry and each entry's intent.
    SNSL_JMap.setInt(obj, "_chain_pos", ChainPlayingIndex())
    SNSL_JMap.setObj(obj, "_chain_intents", ChainIntentsStateArray())
    SNSL_JMap.setStr(obj, "_last_stage", LastStageModeName())
    if manager && manager.group_info > 0
        ; manager.group_info is still a JContainers map (Scene_Manager.psc not migrated this
        ; stage) -- bridge these two small subtrees across with a JSON round-trip.
        int group_tags = JMap.getObj(manager.group_info, "group_tags", 0)
        if group_tags > 0
            int group_tags_snsl = SNSL_JValue.objectFromPrototype(ObjectToLowerCaseKeyJson(group_tags))
            if group_tags_snsl
                SNSL_JMap.setObj(obj, "_group_tags", group_tags_snsl)
            endif
        endif
        int groups = JMap.getObj(manager.group_info, "groups", 0)
        if groups > 0
            int groups_snsl = SNSL_JValue.objectFromPrototype(ObjectToLowerCaseKeyJson(groups))
            if groups_snsl
                SNSL_JMap.setObj(obj, "_group_order", groups_snsl)
            endif
        endif
    endif
    Trace("BuildWebUISceneMenuState", "--- sid:"+sid+" positions:"+n+" names:["+pos_names_dbg+"] active:"+active_reg+" stage:"+SNSL_JMap.getInt(obj, "_stage", 0)+"/"+SNSL_JMap.getInt(obj, "_stage_count", 0))
    if list_preset_json != ""
        int preset = SNSL_JValue.objectFromPrototype(list_preset_json)
        if preset != 0
            SNSL_JMap.setObj(obj, "_list_preset", preset)
        endif
    endif
    return obj
EndFunction

String Function BuildWebUISceneMenuState()
    CheckAnimationChange()
    int obj = BuildWebUISceneMenuObject()
    String json = SNSL_JValue.dump(obj)
    SNSL_JValue.release(obj)
    return json
EndFunction

; Description Editor "continue scene": narrate the (already rendered) active-stage description.
Function WebUI_OnNarrate(String json)
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        return
    endif
    String text = JMap.getStr(obj, "_text", "")
    ; Description Editor style pulldown: style + speed + one style-change DirectNarration.
    String new_style = JMap.getStr(obj, "_style", "")
    ; Description Editor orgasm button: thread position index.
    int orgasm_pos = JMap.getInt(obj, "_orgasm_pos", -1)
    ; Description Editor deny column: thread position index.
    int deny_pos = JMap.getInt(obj, "_deny_pos", -1)
    JValue.release(obj)
    if orgasm_pos >= 0
        WebUI_ForceOrgasm(orgasm_pos)
        return
    endif
    if deny_pos >= 0
        if thread != None && deny_pos < thread.Positions.length
            ToggleDenyOrgasm(thread.Positions[deny_pos])
        endif
        return
    endif
    if new_style != ""
        ChangeStyle(WebUI_StyleSpeaker(), new_style)
        cancel_dirty = true
        return
    endif
    if text == ""
        return
    endif
    DirectNarration("The scene changes to "+text, sender, receiver)
EndFunction

; Who a Description Editor style change is narrated as.
Actor Function WebUI_StyleSpeaker()
    if has_player
        return Game.GetPlayer()
    endif
    return sender
EndFunction

; HUD PosUp / PosDn (PgUp / PgDn): SexLab's swap positions. sexlab.narration.position_level narrates the
; current stage description with the actors in their new roles, worded like "continue scene".
Function HotkeyChangePositions(bool backwards)
    if thread == None
        return
    endif
    Actor[] before = PapyrusUtil.ActorArray(thread.Positions.length)
    int i = 0
    while i < before.length
        before[i] = thread.Positions[i]
        i += 1
    endwhile
    thread.ChangePositions(backwards)
    bool changed = false
    i = 0
    while i < before.length && !changed
        if i >= thread.Positions.length || before[i] != thread.Positions[i]
            changed = true
        endif
        i += 1
    endwhile
    if !changed
        Trace("HotkeyChangePositions", "no change (solo / creature) backwards:"+backwards)
        return
    endif
    AlignActors()
    ; The prompt's description and names (thread_obj) read the slots: rebuild them now, not at the next stage.
    PushThread()
    int level = NarrationLevel("sexlab.narration.position_level")
    ; Saved configs from before position_level: the old bool off means silent.
    if level <= 0 || !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.hud.pos_narration", true)
        return
    endif
    String desc = GetDescription()
    if desc == ""
        return
    endif
    if level >= 3
        DirectNarration("The scene changes to "+desc, sender, receiver)
    else
        NarrateBelowDirect(level, "change", "The scene changes to "+desc, sender, receiver, True)
    endif
EndFunction

; Player orgasm denial toggle (HUD deny key, Description Editor deny column).
; denier: who denies (the HUD passes the player, also while joined to an NPC scene); None: the player.
Function ToggleDenyOrgasm(Actor akActor, Actor denier = None)
    int obj = GetObjFromActor(akActor)
    if obj <= 0
        Trace("ToggleDenyOrgasm", "no obj")
        return
    endif
    SetDenyOrgasm(akActor, SNSL_JMap.getInt(obj, "deny_orgasm") != 1, denier)
EndFunction

; Orgasm denial: the player (HUD / Description Editor / TargetMenu) or an aggressor NPC (LLM actions
; SexLab_DenyOrgasm / SexLab_AllowOrgasm). Scene state, not animation metadata: survives animation
; changes. The denied actor gains enjoyment as normal but cannot orgasm.
; Allow (1 -> 0) tests akActor with the normal orgasm rule and checks every other actor at once
; (OrgasmEngine.AllowOrgasm): when anyone orgasms, the group's normal orgasm DN starts
; "<denier> allowed <actor> to orgasm. "; otherwise the plain allow is narrated.
; The plain deny / allow is always an event ("<denier> forbids <actor> from orgasming without
; permission." / "<denier> permits <actor> to orgasm."), never a DN. from_llm is informational (trace only).
; narrate false: no plain deny / allow event (an orgasm on allow still narrates).
; Returns false when the state already matched (nothing changed).
bool Function IsOrgasmDenied(Actor akActor)
    int obj = GetObjFromActor(akActor)
    return obj > 0 && SNSL_JMap.getInt(obj, "deny_orgasm") == 1
EndFunction

bool Function SetDenyOrgasm(Actor akActor, bool deny, Actor denier, bool from_llm = false, bool narrate = true)
    int obj = GetObjFromActor(akActor)
    if thread == None || akActor == None || obj <= 0
        Trace("SetDenyOrgasm", "no thread / actor / obj")
        return false
    endif
    if denier == None
        denier = Game.GetPlayer()
    endif
    if (SNSL_JMap.getInt(obj, "deny_orgasm") == 1) == deny
        Trace("SetDenyOrgasm", GetDisplayName(akActor)+" already deny:"+deny)
        return false
    endif
    SNSL_JMap.setInt(obj, "deny_orgasm", deny as int)
    String msg = ""
    bool fired = false
    if deny
        SNSL_JMap.setStr(obj, "deny_by", GetDisplayName(denier))
        SetOrgasmDisabled(akActor, true)
        msg = GetDisplayName(denier)+" forbids "+GetDisplayName(akActor)+" from orgasming without permission."
    else
        SNSL_JMap.setStr(obj, "deny_by", "")
        thread.DisableOrgasm(akActor, false)
        SkyrimNet_SexLab_OrgasmEngine.SetDomSlave(akActor, main.handler_dom.IsDOMSlave(akActor))
        ; Unblocks in the engine, tests akActor with the normal orgasm rule and fires anyone else at
        ; 100 (+ the group join) in one step.
        fired = SkyrimNet_SexLab_OrgasmEngine.AllowOrgasm(akActor, denier)
        msg = GetDisplayName(denier)+" permits "+GetDisplayName(akActor)+" to orgasm."
    endif
    PersistPositions()
    PushThread()
    Trace("SetDenyOrgasm", GetDisplayName(akActor)+" deny:"+deny+" by:"+GetDisplayName(denier)+" fired:"+fired+" llm:"+from_llm)
    if fired || !narrate
        ; The group orgasm DN carries the allow prefix.
        return true
    endif
    RegisterEvent("sexlab update", msg, denier, akActor)
    return true
EndFunction

; SexLab ForceOrgasm only sends SexLabOrgasm (never HookOrgasmStart), so the event path narrates only
; with SeparateOrgasms on, a non-DOM-slave actor and no_orgasm off. Otherwise narrate via OrgasmCustom.
Function WebUI_ForceOrgasm(int pos)
    if thread == None || pos < 0 || pos >= thread.Positions.length
        Trace("WebUI_ForceOrgasm", "no thread or bad pos:"+pos)
        return
    endif
    Actor a = thread.Positions[pos]
    if a == None
        Trace("WebUI_ForceOrgasm", "no actor at pos:"+pos)
        return
    endif
    ; The WebUI is all-powerful: a forced request skips every engine gate (no_orgasm, cooldown, edge).
    ; The engine fires on its next tick -> Effect_OrgasmGroup -> Orgasm_ApplyGroup (ForceOrgasm + group join + one narration).
    if SkyrimNet_SexLab_OrgasmEngine.IsManaged(a)
        Trace("WebUI_ForceOrgasm", GetDisplayName(a)+" pos:"+pos+" -> OrgasmEngine forced request")
        SkyrimNet_SexLab_OrgasmEngine.RequestOrgasm(a, true, "webui")
        return
    endif
    Trace("WebUI_ForceOrgasm", GetDisplayName(a)+" pos:"+pos+" not managed, OrgasmCustom")
    SexLabForceOrgasm(a)
    OrgasmCustom(a, "", true)
EndFunction

Function WebUI_OnAnimUpdate(String json)
    if thread == None
        return
    endif
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        return
    endif
    ; Description Editor actor table: live scene values only (Save writes them to disk).
    if JMap.hasKey(obj, "_positions")
        WebUI_ApplyLivePositions(obj, true)
        cancel_dirty = true
    endif
    ; Description Editor Load: back to the animation's AnimDB defaults, re-dressing included.
    if JMap.getInt(obj, "_reload_defaults", 0) == 1 && thread.animation
        ClearUserAnimDefaults(thread.animation.Registry)
        ReloadAnimationDefaults(false)
        Engine_SetSkills()
        ApplySexLabVoices()
        cancel_dirty = true
        WebUI_ConfigureIfOverlayVisible()
    endif
    String next_reg = JMap.getStr(obj, "_next_registry", "")
    JValue.release(obj)
    if next_reg == ""
        return
    endif
    WebUI_SwitchToRegistry(next_reg, true)
EndFunction

; Index of reg in thread.Animations, adding it first when missing (rebuilt list, never thread.AddAnimation).
; -1 when the registry is unknown or the list is full of played animations. SexLab 1.6x only (not P+).
int Function WebUI_AddRegistryToThread(String reg)
    if thread == None || reg == "" || !sexlab
        return -1
    endif
    sslBaseAnimation next_anim = ResolveAnimation(sexlab, reg)
    if next_anim == None
        Trace("WebUI_AddRegistryToThread", "unknown registry:"+reg, true)
        return -1
    endif
    sslBaseAnimation[] cur = thread.Animations
    int idx = -1
    int i = 0
    while cur && i < cur.length
        if cur[i] && cur[i].Registry == reg
            idx = i
        endif
        i += 1
    endwhile
    if idx < 0
        ; Never thread.AddAnimation: SexLab's MergeAnimationLists overwrites index 0 and leaves a None
        ; tail (KNOWLEDGEBASE), and it only writes PrimaryAnimations, which a forced list hides. Rebuild
        ; the list instead: drop None slots, evict at the 128 cap, append the new animation last.
        int len = 0
        if cur
            len = cur.length
        endif
        int kept = 0
        i = 0
        while i < len
            if cur[i]
                kept += 1
            endif
            i += 1
        endwhile
        int evict = -1
        if kept >= 128
            String active_now = ""
            if thread.animation
                active_now = thread.animation.Registry
            endif
            i = 0
            while i < len
                if cur[i] && cur[i].Registry != active_now
                    if !WasRegistryPlayed(cur[i].Registry)
                        evict = i
                        i = len
                    elseif evict < 0
                        evict = i
                    endif
                endif
                i += 1
            endwhile
            if evict < 0
                Trace("WebUI_AddRegistryToThread", "cannot evict at cap", true)
                return -1
            endif
            kept -= 1
        endif
        sslBaseAnimation[] rebuilt = sslUtility.AnimationArray(kept + 1)
        int w = 0
        i = 0
        while i < len
            if cur[i] && i != evict
                rebuilt[w] = cur[i]
                w += 1
            endif
            i += 1
        endwhile
        rebuilt[w] = next_anim
        sslBaseAnimation[] forced = thread.GetForcedAnimations()
        if forced && forced.length > 0
            thread.SetForcedAnimations(rebuilt)
        else
            thread.SetAnimations(rebuilt)
        endif
        cur = thread.Animations
        i = 0
        while cur && i < cur.length
            if cur[i] && cur[i].Registry == reg
                idx = i
            endif
            i += 1
        endwhile
    endif
    if idx < 0
        Trace("WebUI_AddRegistryToThread", "add failed:"+reg, true)
    endif
    return idx
EndFunction

; Makes reg the playing animation: SetAnimation when the thread already has it, else appends it to a
; rebuilt list (at SexLab's 128 cap, evicts an unplayed non-active entry first). reseed: reload the new animation's
; orgasm/speaking defaults, dressing only toward undressed, and narrate the change (CheckAnimationChange).
; Otherwise only record it (NoteSeededRegistry), for callers that already applied their own choices.
bool Function WebUI_SwitchToRegistry(String reg, bool reseed)
    if thread == None || reg == "" || !sexlab
        return false
    endif
    ; The Description Editor's pick for a list line: arm its clean and put the cast in the line's order first.
    if list_editor_line >= 0
        int line = list_editor_line
        list_editor_line = -1
        if list_phase == 2 && line < list_count
            list_index = line
            Trace("WebUI_SwitchToRegistry", "editor pick for line "+line+" ("+list_acts[line]+") clean word:"+clean_commit_decided+" armed:"+clean_pending)
            if !clean_commit_decided
                Clean_Arm(line)
            endif
            if !seat_done_for_switch
                Actor seat_receiver = LastStage_LineReceiver(line)
                if seat_receiver == None || !SeatByMatrix(reg, OrgasmsFor(seat_receiver))
                    LastStage_ApplyOrder(LastStage_OrderedCast(line))
                endif
            endif
        endif
    endif
    seat_done_for_switch = false
    ; A clean playing: over before the new animation loads, not after (its timer polls during SetAnimation).
    Clean_EndForSwitch("switch to "+reg)
    if IsSexLabPPlus()
        ; P+: play the scene with ResetScene; the playing set (thread.Animations) stays the one start scene,
        ; since P+'s enjoyment-wait hops between its entries.
        if thread.animation == None || thread.animation.Registry != reg
            LastStage_ArmSwitch()
            if !PPlus_SwitchScene(reg)
                LastStage_SwitchFailed()
                Trace("WebUI_SwitchToRegistry", "P+ cannot play "+reg+" with these actors", true)
                return false
            endif
        endif
        LastStage_OnSwitched()
        NotePlayedRegistry(reg)
        cancel_dirty = true
        if reseed
            CheckAnimationChange()
        else
            NoteSeededRegistry(reg)
        endif
        Trace("WebUI_SwitchToRegistry", "P+ "+reg+" reseed:"+reseed)
        WebUI_ConfigureIfOverlayVisible()
        return true
    endif
    int idx = WebUI_AddRegistryToThread(reg)
    if idx < 0
        Trace("WebUI_SwitchToRegistry", "add failed:"+reg, true)
        return false
    endif
    ; Before the stage>1 restart: Arm clears ending_done, so a stage>1 animation restarts at 1.
    LastStage_ArmSwitch()
    int anim_count = 0
    if thread.Animations
        anim_count = thread.Animations.length
    endif
    Trace("WebUI_SwitchToRegistry", "SetAnimation idx:"+idx+" stage:"+thread.Stage)
    ; Restart before SetAnimation (1.6x SetAnimation would clamp the stage). The stage-1 StageStart that
    ; GoToStage brings narrates the change, so nothing below may queue a second one.
    String from_desc = description_last
    bool restarted = false
    if !IsSexLabPPlus() && !ending_done && thread.Stage > 1 && (thread as sslThreadModel).GetState() == "animating"
        Trace("RestartStageOnAnimationChange", "WebUI switch: stage "+thread.Stage+" -> 1")
        stage_last = 0
        thread.GoToStage(1)
        restarted = true
    endif
    thread.SetAnimation(idx)
    NotePlayedRegistry(reg)
    cancel_dirty = true
    ; The new animation is set: close the list and start an armed clean now, not after the reseed tail below
    ; (2026-11-15 log: the list stayed up for that tail and a game pause inside it).
    LastStage_OnSwitched()
    if !restarted
        if reseed
            CheckAnimationChange()
        else
            NoteSeededRegistry(reg)
        endif
    else
        bool changed = false
        if reseed
            changed = SyncAnimationDefaults()
            if changed
                Engine_SetSkills()
                Engine_SetStage()
            endif
        else
            changed = seeded_registry != "" && reg != seeded_registry
            SeedRegistry(reg)
        endif
        if changed
            pending_animation_change = true
            animation_change_from = from_desc
        endif
    endif
    Trace("WebUI_SwitchToRegistry", reg+" idx:"+idx+" anims:"+anim_count+" reseed:"+reseed)
    WebUI_ConfigureIfOverlayVisible()
    return true
EndFunction

; -------------------------------------------------
; WebUI Cancel snapshot
;
; Taken when the overlay opens (Menu.WebUI_SeedSceneInfos). WebUI Cancel sends _restore_snapshot and
; the scene goes back to it: animation list, playing animation, stage, style, per-actor orgasm/
; speaking/dressed + locks, and anyone undressed since is re-dressed. Plain script arrays, no JSON
; store handles. cancel_dirty marks that a WebUI change landed since the snapshot (restore is a
; no-op otherwise).
; -------------------------------------------------
bool snap_valid = false
bool cancel_dirty = false
String[] snap_regs
bool snap_forced = false
String snap_active_reg = ""
int snap_stage = 0
String snap_style = ""
String snap_seeded = ""
Actor[] snap_actors
int[] snap_no_orgasm
int[] snap_deny
int[] snap_dressed
int[] snap_undressed
int[] snap_orgasm_locked
int[] snap_speaking_locked
int[] snap_dressed_locked
int[] snap_victim
String[] snap_speaking

Function WebUI_TakeCancelSnapshot()
    snap_valid = false
    cancel_dirty = false
    if thread == None || thread.animation == None
        return
    endif
    sslBaseAnimation[] forced = thread.GetForcedAnimations()
    snap_forced = forced && forced.length > 0
    sslBaseAnimation[] anims = thread.Animations
    int n = 0
    if anims
        n = anims.length
    endif
    snap_regs = PapyrusUtil.StringArray(n)
    int i = 0
    while i < n
        if anims[i]
            snap_regs[i] = anims[i].Registry
        endif
        i += 1
    endwhile
    snap_active_reg = thread.animation.Registry
    snap_stage = SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)
    snap_style = style
    snap_seeded = seeded_registry
    Actor[] positions = thread.positions
    int pn = 0
    if positions
        pn = positions.length
    endif
    snap_actors = PapyrusUtil.ActorArray(pn)
    snap_no_orgasm = PapyrusUtil.IntArray(pn)
    snap_deny = PapyrusUtil.IntArray(pn)
    snap_dressed = PapyrusUtil.IntArray(pn)
    snap_undressed = PapyrusUtil.IntArray(pn)
    snap_orgasm_locked = PapyrusUtil.IntArray(pn)
    snap_speaking_locked = PapyrusUtil.IntArray(pn)
    snap_dressed_locked = PapyrusUtil.IntArray(pn)
    snap_speaking = PapyrusUtil.StringArray(pn)
    snap_victim = PapyrusUtil.IntArray(pn)
    i = 0
    while i < pn
        Actor a = positions[i]
        snap_actors[i] = a
        if a && StorageUtil.HasIntValue(a, storage_undressed_key)
            snap_undressed[i] = 1
        endif
        if a && thread.IsVictim(a)
            snap_victim[i] = 1
        endif
        if position_objs && i < position_objs.length && position_objs[i] > 0
            int po = position_objs[i]
            snap_no_orgasm[i] = SNSL_JMap.getInt(po, "no_orgasm")
            snap_deny[i] = SNSL_JMap.getInt(po, "deny_orgasm")
            snap_dressed[i] = SNSL_JMap.getInt(po, "dressed")
            snap_orgasm_locked[i] = SNSL_JMap.getInt(po, "orgasm_locked")
            snap_speaking_locked[i] = SNSL_JMap.getInt(po, "speaking_locked")
            snap_dressed_locked[i] = SNSL_JMap.getInt(po, "dressed_locked")
            snap_speaking[i] = SpeakingCsvFromIndex(i)
        endif
        i += 1
    endwhile
    snap_valid = true
    Trace("WebUI_TakeCancelSnapshot", "anim:"+snap_active_reg+" stage:"+snap_stage+" anims:"+n+" actors:"+pn)
EndFunction

Function WebUI_RestoreCancelSnapshot()
    if !snap_valid || !cancel_dirty || thread == None
        Trace("WebUI_RestoreCancelSnapshot", "nothing to restore valid:"+snap_valid+" dirty:"+cancel_dirty)
        return
    endif
    ; Animation list + playing animation.
    int n = snap_regs.length
    sslBaseAnimation[] anims = sslUtility.AnimationArray(n)
    int w = 0
    int active_idx = -1
    int i = 0
    while i < n
        sslBaseAnimation a = None
        if snap_regs[i] != ""
            a = ResolveAnimation(sexlab, snap_regs[i])
        endif
        if a
            anims[w] = a
            if snap_regs[i] == snap_active_reg
                active_idx = w
            endif
            w += 1
        endif
        i += 1
    endwhile
    if w > 0 && IsSexLabPPlus()
        ; P+: the playing set was never changed (WebUI_SwitchToRegistry resets the scene instead).
        if snap_active_reg != "" && (thread.animation == None || thread.animation.Registry != snap_active_reg)
            Trace("WebUI_RestoreCancelSnapshot", "P+ scene "+snap_active_reg)
            PPlus_SwitchScene(snap_active_reg)
        endif
    elseif w > 0
        if w != n
            sslBaseAnimation[] trimmed = sslUtility.AnimationArray(w)
            i = 0
            while i < w
                trimmed[i] = anims[i]
                i += 1
            endwhile
            anims = trimmed
        endif
        if snap_forced
            thread.SetForcedAnimations(anims)
        else
            thread.SetAnimations(anims)
        endif
        if active_idx >= 0 && (thread.animation == None || thread.animation.Registry != snap_active_reg)
            Trace("WebUI_RestoreCancelSnapshot", "SetAnimation idx:"+active_idx+" stage:"+thread.Stage)
            thread.SetAnimation(active_idx)
        endif
    endif
    ; Record without reseeding or narrating: the values below are the ones to keep.
    seeded_registry = snap_seeded
    pending_animation_change = false
    animation_change_by = ""
    animation_change_style_from = ""
    pending_stage_restart = false
    if snap_style != "" && snap_style != style
        SetStyle(snap_style)
    endif
    ; Per-actor settings, matched by actor (not slot).
    Actor[] positions = thread.positions
    Bool victim_restored = false
    i = 0
    while i < snap_actors.length
        Actor a = snap_actors[i]
        int p = -1
        if a && positions
            p = positions.Find(a)
        endif
        if p >= 0 && position_objs && p < position_objs.length && position_objs[p] > 0
            int po = position_objs[p]
            SNSL_JMap.setInt(po, "no_orgasm", snap_no_orgasm[i])
            SNSL_JMap.setInt(po, "deny_orgasm", snap_deny[i])
            SNSL_JMap.setInt(po, "dressed", snap_dressed[i])
            SNSL_JMap.setInt(po, "orgasm_locked", snap_orgasm_locked[i])
            SNSL_JMap.setInt(po, "speaking_locked", snap_speaking_locked[i])
            SNSL_JMap.setInt(po, "dressed_locked", snap_dressed_locked[i])
            SetSpeakingObj(p, snap_speaking[i])
            SetOrgasmDisabled(a, snap_deny[i] == 1)
            if snap_undressed[i] == 0 && StorageUtil.HasIntValue(a, storage_undressed_key)
                ApplyDressedToActor(a, true)
            elseif snap_undressed[i] == 1 && !StorageUtil.HasIntValue(a, storage_undressed_key)
                ApplyDressedToActor(a, false)
            endif
            ; Description Editor V column: restore silently (no victim narration).
            if i < snap_victim.length && thread.IsVictim(a) != (snap_victim[i] == 1)
                thread.SetVictim(a, snap_victim[i] == 1)
                victim_restored = true
            endif
        endif
        i += 1
    endwhile
    if victim_restored
        RefreshVictimRoles()
    endif
    Engine_SetSkills()
    ApplySexLabVoices()
    PersistPositions()
    if snap_stage >= 1 && thread.animation && snap_stage != SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)
        Trace("WebUI_RestoreCancelSnapshot", "StageGoTo "+SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)+" -> "+snap_stage)
        StageGoTo(snap_stage)
    endif
    cancel_dirty = false
    Trace("WebUI_RestoreCancelSnapshot", "anim:"+snap_active_reg+" stage:"+snap_stage+" style:"+snap_style)
EndFunction

Function ApplyWebUICommit(int obj)
    if obj == 0
        return
    endif
    ; WebUI Cancel: put the scene back the way it was when the overlay opened.
    if JMap.getInt(obj, "_restore_snapshot", 0) == 1
        WebUI_RestoreCancelSnapshot()
        return
    endif
    if JMap.getInt(obj, "_pending_stop", 0) == 1
        Actor speaker = Game.GetPlayer()
        int spid = JMap.getInt(obj, "_stop_speaker_form_id", 0)
        if spid != 0
            Actor sp = Game.GetFormEx(spid) as Actor
            if sp
                speaker = sp
            endif
        endif
        Actor target = None
        if thread && thread.Positions && thread.Positions.length > 0
            target = thread.Positions[0]
        endif
        if target
            String stop_style = JMap.getStr(obj, "_stop_style", "stop")
            String narration = JMap.getStr(obj, "_stop_narration", "")
            if narration != "" && StringUtil.Find(stop_style, "explain:") != 0
                stop_style = "explain:"+narration
            endif
            SkyrimNet_SexLab_Actions actions = (manager as Quest) as SkyrimNet_SexLab_Actions
            if actions
                actions.SceneStop_Target(speaker, target, stop_style)
            endif
        endif
        return
    endif
    if thread == None
        return
    endif
    WebUI_ApplyChain(obj)
    ; Description Editor chain / last-stage edit: nothing else in the commit.
    if JMap.getInt(obj, "_chain_only", 0) == 1
        return
    endif
    int i = 0
    int pos_arr = JMap.getObj(obj, "_positions")
    int count = JArray.count(pos_arr)
    if count >= 1 && count <= 5
        Actor[] next = PapyrusUtil.ActorArray(count)
        i = 0
        int valid = 0
        while i < count
            int po = JArray.getObj(pos_arr, i)
            Actor a = None
            if po > 0
                int fid = JMap.getInt(po, "_form_id", 0)
                if fid != 0
                    a = Game.GetFormEx(fid) as Actor
                endif
            endif
            if a
                next[valid] = a
                valid += 1
            endif
            i += 1
        endwhile
        if valid >= 1
            if valid != count
                Actor[] trimmed = PapyrusUtil.ActorArray(valid)
                i = 0
                while i < valid
                    trimmed[i] = next[i]
                    i += 1
                endwhile
                next = trimmed
            endif
            bool same = true
            Actor[] cur = thread.Positions
            int cn = 0
            if cur
                cn = cur.length
            endif
            if cn != next.length
                same = false
            else
                i = 0
                while i < cn && same
                    if cur[i] != next[i]
                        same = false
                    endif
                    i += 1
                endwhile
            endif
            if !same && commit_replaying
                ; Replayed after a P+ ChangeActors restart: P+ may have re-sorted the actors; never change again.
                Trace("ApplyWebUICommit", "P+ replay: positions differ only in order, skip ChangeActors")
            elseif !same && IsSexLabPPlus()
                ; P+ ChangeActors ends the thread and starts it again: apply the rest of this commit once the
                ; restarted thread's AnimationStart arrives (ActorChange_Started).
                Trace("ApplyWebUICommit", "P+ ChangeActors, rest of the commit after the restart stage:"+thread.Stage)
                if pending_commit_obj != 0
                    JValue.release(pending_commit_obj)
                endif
                pending_commit_obj = JValue.retain(obj)
                PPlus_BeginActorChange()
                thread.ChangeActors(next)
                return
            elseif !same && next.length == 2 && cn == 2 && cur.Find(next[0]) >= 0 && cur.Find(next[1]) >= 0
                ; Same two actors, swapped: SexLab 1.6x ChangeActors with the same cast only realigns, and its aliases
                ; can lose their markers under it (null MarkerRef in Snap crashed SexLabUtil, 2026-11-30). Swap as
                ; PgUp / PgDn does. A creature pair can't swap (ChangePositions is a no-op): keep the order.
                bool swapped = LastStage_ApplyOrder(next)
                Trace("ApplyWebUICommit", "swap via ChangePositions ok:"+swapped+" pos0:"+GetDisplayName(thread.Positions[0]))
            elseif !same
                Trace("ApplyWebUICommit", "ChangeActors (SexLab restarts at stage 1) stage:"+thread.Stage)
                thread.ChangeActors(next)
                WaitForActorChangeRefresh()
                ; The engine (and the HUD rows it feeds) drops a removed actor now: the next StageStart's
                ; Engine_BeginScene came 48 s later on a busy VM (2026-12-13: Thorald stayed in the HUD).
                Engine_BeginScene()
            endif
        endif
    endif
    ; _narrate_style (Description Editor): this style change is said below, merged into a pick's narration.
    String style_from = ""
    if JMap.hasKey(obj, "_style")
        String style_new = JMap.getStr(obj, "_style", style)
        if JMap.getInt(obj, "_narrate_style", 0) == 1
            String style_was = style
            if ApplyStyleChange(style_new)
                style_from = style_was
                cancel_dirty = true
            endif
        else
            SetStyle(style_new)
        endif
    endif
    ai_commit_intent_changed = false
    if JMap.hasKey(obj, "_intent")
        String intent_new = JMap.getStr(obj, "_intent", intent)
        ai_commit_intent_changed = intent_new != intent
        intent = intent_new
        Engine_PushIntent()
    endif
    ; Commits without the key (Description Editor, older UI) keep the scene's current mode.
    bool override_on = JMap.getInt(obj, "_position_override", position_override as int) != 0
    WebUI_ApplyLivePositions(obj, override_on)
    if !override_on && position_override
        ; Just switched off: drop the user's values and locks, fall back to the animation.
        ReloadAnimationDefaults(false)
        PersistPositions()
    endif
    position_override = override_on
    i = 0
    while i < count
        int po = JArray.getObj(pos_arr, i)
        if po > 0 && override_on
            int fid = JMap.getInt(po, "_form_id", 0)
            Actor a = None
            if fid != 0
                a = Game.GetFormEx(fid) as Actor
            endif
            if a
                Bool isVictim = JMap.getInt(po, "_victim", 0) == 1
                thread.SetVictim(a, isVictim)
                int deny = JMap.getInt(po, "_deny_orgasm", 0)
                String mode = "expect"
                if deny == 1
                    mode = "deny"
                elseif JMap.getInt(po, "_no_orgasm", 0) == 1
                    mode = "not_expected"
                endif
                TM_ApplyOrgasmMode(a, mode)
            endif
        endif
        i += 1
    endwhile
    Consent_Sync()
    int want_stage = JMap.getInt(obj, "_stage", 0)
    int stage_step = JMap.getInt(obj, "_stage_step", 0)
    if IsSexLabPPlus()
        ; P+: a step follows the graph (one edge / history back); an absolute stage is a legacy stage number.
        if thread.animation && (stage_step != 0 || want_stage >= 1)
            bool moved = false
            if stage_step != 0
                moved = StageStep(stage_step)
            else
                moved = StageGoTo(want_stage)
            endif
            Trace("ApplyWebUICommit", "P+ stage want:"+want_stage+" step:"+stage_step+" moved:"+moved+" now:"+SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread))
            if moved
                cancel_dirty = true
            endif
            WebUI_PushStage()
        endif
        want_stage = 0
        stage_step = 0
    endif
    if stage_step != 0 && thread.animation
        ; Relative step resolved on the thread, so a stale editor stage can't misdirect it.
        want_stage = thread.stage + stage_step
        if want_stage < 1
            want_stage = 1
        endif
    endif
    if want_stage >= 1 && thread.animation
        int maxStage = thread.animation.StageCount()
        if want_stage > maxStage && stage_step != 0
            want_stage = maxStage
        endif
        Trace("ApplyWebUICommit", "stage thread:"+thread.stage+" want:"+want_stage+" step:"+stage_step+" max:"+maxStage)
        if want_stage <= maxStage && want_stage != thread.stage
            thread.GoToStage(want_stage)
            StageManual_TakeOver()
            cancel_dirty = true
            Trace("ApplyWebUICommit", "stage now:"+thread.stage)
        endif
        ; GoToStage sets thread.stage synchronously: show it in the editor now, not at StageStart.
        WebUI_PushStage()
    endif
    String active_reg = JMap.getStr(obj, "_active_registry", "")
    if active_reg == ""
        active_reg = JMap.getStr(obj, "_next_registry", "")
    endif
    ; Description Editor Ctrl+click: extra animations join the thread's list; the pick (active_reg) is added
    ; by the switch below. P+ plays one start scene, so there is no list to extend.
    int add_arr = JMap.getObj(obj, "_add_registries")
    int add_count = 0
    if add_arr
        add_count = JArray.count(add_arr)
    endif
    if add_count > 0
        if IsSexLabPPlus()
            Trace("ApplyWebUICommit", "P+: ignoring "+add_count+" added animations (only the pick plays)")
        else
            int ai = 0
            while ai < add_count
                String add_reg = JArray.getStr(add_arr, ai, "")
                if add_reg != "" && add_reg != active_reg
                    WebUI_AddRegistryToThread(add_reg)
                endif
                ai += 1
            endwhile
            Trace("ApplyWebUICommit", "added "+add_count+" animations to the thread list")
        endif
    endif
    if active_reg != "" && (thread.animation == None || thread.animation.Registry != active_reg)
        ; _reseed_defaults (Description Editor switch): the new animation's defaults replace the actors'
        ; orgasm/speaking, dressing only toward undressed. Without it (Scene Menu Update) the user's
        ; values above stand.
        animation_change_by = JMap.getStr(obj, "_change_by", "")
        if style_from != ""
            ; "Scene changes to" would drop the style, so the merged line always names someone.
            if animation_change_by == ""
                animation_change_by = GetDisplayName(WebUI_StyleSpeaker())
            endif
            animation_change_style_from = style_from
        endif
        ; _clean (the editor's clean word, sent with every pick): it decides, also over a clean list line's own arm.
        clean_commit_decided = JMap.hasKey(obj, "_clean")
        if clean_commit_decided
            Clean_FromCommit(JMap.getObj(obj, "_clean"))
        endif
        ; _orgasm_matrix (the GenderPanel's white / red orgasm names) seats the cast for the pick; the pick's
        ; reseeded defaults then follow the seating (SyncAnimationDefaults). _orgasm_actor: the older UI's
        ; "<name> orgasm" (that actor 1, the rest 0).
        seat_done_for_switch = false
        ; No "= None" and no "== None" on an array (papyrus-rules.md): truthiness only.
        Int[] pick_orgasms
        if JMap.hasKey(obj, "_orgasm_matrix")
            pick_orgasms = OrgasmsFromMatrix(JMap.getObj(obj, "_orgasm_matrix"))
        else
            Actor orgasm_actor = Game.GetFormEx(JMap.getInt(obj, "_orgasm_actor", 0)) as Actor
            if orgasm_actor != None && thread.Positions.Find(orgasm_actor) >= 0
                pick_orgasms = OrgasmsFor(orgasm_actor)
            endif
        endif
        ; _seat_first (2026-11-17): the Intent pick's receiver sits in position 0; _seat_any_sex: gender match grey.
        Actor seat_first = Game.GetFormEx(JMap.getInt(obj, "_seat_first", 0)) as Actor
        if seat_first != None && thread.Positions.Find(seat_first) < 0
            seat_first = None
        endif
        if seat_first != None && !pick_orgasms
            pick_orgasms = Utility.CreateIntArray(thread.Positions.length, -1)
        endif
        if pick_orgasms
            seat_done_for_switch = SeatByMatrix(active_reg, pick_orgasms, seat_first, JMap.getInt(obj, "_seat_any_sex", 0) == 1)
        endif
        ai_explicit = true
        WebUI_SwitchToRegistry(active_reg, JMap.getInt(obj, "_reseed_defaults", 0) == 1)
        ai_explicit = false
        ai_commit_intent_changed = false
        seat_done_for_switch = false
        clean_commit_decided = false
        ; The switch begins an armed clean (LastStage_OnSwitched); still pending means it did not land.
        if clean_pending && !clean_active
            Clean_Clear()
        endif
        ; No narration queued (switch failed or nothing changed): a later switch must not use this name.
        if !pending_animation_change
            animation_change_by = ""
            ; Already empty: StageStart ran during the switch and dealt with the style change.
            if animation_change_style_from == ""
                style_from = ""
            endif
            animation_change_style_from = ""
        else
            style_from = ""
        endif
    endif
    ; No pick carried the style change: its own line.
    if style_from != ""
        NarrateStyleChangeFrom(WebUI_StyleSpeaker(), style_from)
    endif
EndFunction

; SexLab 1.6x ChangeActors with a new actor count picks a random animation and returns in state Refresh, with
; its aliases still loading that animation. SetAnimation in Refresh sends no refresh, so the actors would keep
; those poses while thread.animation names the new one. Wait for Animating before anything changes the animation.
Function WaitForActorChangeRefresh()
    float waited = 0.0
    while thread && (thread as sslThreadModel).GetState() == "Refresh" && waited < 20.0
        Utility.WaitMenuMode(0.25)
        waited += 0.25
    endwhile
    ; Let FireAction's RegisterForSingleUpdate land first: ResetPositions' UnregisterForUpdate must cancel it.
    Utility.WaitMenuMode(0.6)
    if thread
        Trace("WaitForActorChangeRefresh", "waited:"+waited+" state:"+(thread as sslThreadModel).GetState())
    endif
EndFunction

; -------------------------------------------------
; TargetMenu helpers
; -------------------------------------------------

Function EnsureUserAnimDefaultsMap()
    if user_anim_defaults < 1 || !SNSL_JValue.isExists(user_anim_defaults)
        user_anim_defaults = SNSL_JMap.object()
        SNSL_JValue.retain(user_anim_defaults)
    endif
EndFunction

Function ClearUserAnimDefaults(String registry)
    EnsureUserAnimDefaultsMap()
    if registry != ""
        SNSL_JMap.removeKey(user_anim_defaults, registry)
    endif
EndFunction

; Snapshot current overlay as user defaults for registry (wins on later anim switch).
Function CacheUserDefaultsForRegistry(String registry)
    if registry == "" || thread == None
        return
    endif
    Actor[] positions = thread.positions
    int n = 0
    if positions
        n = positions.length
    endif
    if n < 1
        return
    endif
    EnsureUserAnimDefaultsMap()
    int payload = SNSL_JMap.object()
    int orgasm_arr = SNSL_JArray.objectWithSize(n)
    int speak_arr = SNSL_JArray.objectWithSize(n)
    int clothed_arr = SNSL_JArray.objectWithSize(n)
    int i = 0
    while i < n
        int no_org = 0
        int dressed = 0
        String speaking = ""
        if position_objs && i < position_objs.length && position_objs[i] > 0
            no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", 0)
            dressed = SNSL_JMap.getInt(position_objs[i], "dressed", 0)
            speaking = SpeakingCsvFromIndex(i)
            if SNSL_JMap.getInt(position_objs[i], "deny_orgasm", 0) == 1
                no_org = 0
            endif
        endif
        SNSL_JArray.setInt(orgasm_arr, i, 1 - no_org)
        SNSL_JArray.setStr(speak_arr, i, speaking)
        SNSL_JArray.setInt(clothed_arr, i, dressed)
        i += 1
    endwhile
    SNSL_JMap.setObj(payload, "orgasm_expected", orgasm_arr)
    SNSL_JMap.setObj(payload, "speaking_modifiers", speak_arr)
    SNSL_JMap.setObj(payload, "clothed", clothed_arr)
    SNSL_JMap.setObj(user_anim_defaults, registry, payload)
EndFunction

; Called after every live per-position edit (WebUI / Target Menu).
Function MarkUserDefaultsDirty()
    if thread && thread.animation
        CacheUserDefaultsForRegistry(thread.animation.Registry)
    endif
    PersistPositions()
EndFunction

Function SeedOverlayFromAnimDb()
    if thread == None || thread.animation == None
        return
    endif
    String registry = thread.animation.Registry
    Actor[] positions = thread.positions
    int n = 0
    if positions
        n = positions.length
    endif
    EnsureActorArraysLargeEnough(n)

    EnsureUserAnimDefaultsMap()
    int cached = 0
    if SNSL_JMap.hasKey(user_anim_defaults, registry)
        cached = SNSL_JMap.getObj(user_anim_defaults, registry)
    endif

    int[] orgasm = animdb.GetOrgasmExpected(thread)
    String[] speaking_arr = animdb.GetSpeakingModifiers(thread)
    int[] clothed_arr = animdb.GetClothed(thread)

    if cached > 0
        int c_org = SNSL_JMap.getObj(cached, "orgasm_expected")
        int c_spk = SNSL_JMap.getObj(cached, "speaking_modifiers")
        int c_cl = SNSL_JMap.getObj(cached, "clothed")
        int i = 0
        while i < n
            int expected = 1
            if c_org > 0 && i < SNSL_JArray.count(c_org)
                expected = SNSL_JArray.getInt(c_org, i, 1)
            elseif orgasm && i < orgasm.length
                expected = orgasm[i]
            endif
            int no_org = 1 - expected
            String speaking = SkyrimNet_SexLab_AnimDb.SpeakingDefaultFromOrgasmExpected(expected)
            if c_spk > 0 && i < SNSL_JArray.count(c_spk)
                speaking = SNSL_JArray.getStr(c_spk, i, speaking)
            elseif speaking_arr && i < speaking_arr.length
                speaking = speaking_arr[i]
            endif
            int dressed = 0
            if c_cl > 0 && i < SNSL_JArray.count(c_cl)
                dressed = SNSL_JArray.getInt(c_cl, i, 0)
            elseif clothed_arr && i < clothed_arr.length
                dressed = clothed_arr[i]
            endif
            if positions[i]
                ; An explicit speaking choice (Setup()/WebUI) must survive an animation change --
                ; only re-derive from AnimDB when nothing has locked this position yet.
                bool locked = position_objs && i < position_objs.length && position_objs[i] > 0 \
                    && SNSL_JMap.getInt(position_objs[i], "speaking_locked", 0) == 1
                bool dressed_locked = position_objs && i < position_objs.length && position_objs[i] > 0 \
                    && SNSL_JMap.getInt(position_objs[i], "dressed_locked", 0) == 1
                bool orgasm_locked = position_objs && i < position_objs.length && position_objs[i] > 0 \
                    && SNSL_JMap.getInt(position_objs[i], "orgasm_locked", 0) == 1
                String applied_speaking = speaking
                if locked
                    applied_speaking = SpeakingCsvFromIndex(i)
                endif
                int applied_no_org = no_org
                if orgasm_locked && position_objs[i] > 0
                    applied_no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", no_org)
                endif
                SetPosition(i, positions[i], applied_no_org, applied_speaking)
                if position_objs && i < position_objs.length && position_objs[i] > 0
                    SNSL_JMap.setInt(position_objs[i], "orgasm_mode", expected)
                    if !dressed_locked
                        SNSL_JMap.setInt(position_objs[i], "dressed", dressed)
                    endif
                    if !locked
                        SNSL_JMap.setInt(position_objs[i], "speaking_locked", 0)
                    endif
                endif
            endif
            i += 1
        endwhile
        PersistPositions()
        return
    endif

    int i = 0
    while i < n
        int expected = 1
        if orgasm && i < orgasm.length
            expected = orgasm[i]
        endif
        int no_org = 1 - expected
        String speaking = SkyrimNet_SexLab_AnimDb.SpeakingDefaultFromOrgasmExpected(expected)
        if speaking_arr && i < speaking_arr.length
            speaking = speaking_arr[i]
        endif
        int dressed = 0
        if clothed_arr && i < clothed_arr.length
            dressed = clothed_arr[i]
        endif
        if positions[i]
            bool locked = position_objs && i < position_objs.length && position_objs[i] > 0 \
                && SNSL_JMap.getInt(position_objs[i], "speaking_locked", 0) == 1
            bool dressed_locked = position_objs && i < position_objs.length && position_objs[i] > 0 \
                && SNSL_JMap.getInt(position_objs[i], "dressed_locked", 0) == 1
            bool orgasm_locked = position_objs && i < position_objs.length && position_objs[i] > 0 \
                && SNSL_JMap.getInt(position_objs[i], "orgasm_locked", 0) == 1
            String applied_speaking = speaking
            if locked
                applied_speaking = SpeakingCsvFromIndex(i)
            endif
            int applied_no_org = no_org
            if orgasm_locked && position_objs[i] > 0
                applied_no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", no_org)
            endif
            SetPosition(i, positions[i], applied_no_org, applied_speaking)
            if position_objs && i < position_objs.length && position_objs[i] > 0
                SNSL_JMap.setInt(position_objs[i], "orgasm_mode", expected)
                if !dressed_locked
                    SNSL_JMap.setInt(position_objs[i], "dressed", dressed)
                endif
                if !locked
                    SNSL_JMap.setInt(position_objs[i], "speaking_locked", 0)
                endif
            endif
        endif
        i += 1
    endwhile
    PersistPositions()
EndFunction

Function TM_ApplyOrgasmMode(Actor akActor, String mode)
    if thread == None || akActor == None
        return
    endif
    Actor[] positions = thread.positions
    int n = 0
    if positions
        n = positions.length
    endif
    int i = 0
    while i < n
        if positions[i] == akActor
            int no_org = 0
            int deny = 0
            if mode == "not_expected"
                no_org = 1
            elseif mode == "deny"
                ; Deny is its own flag: keeps the current expected state.
                no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", 0)
                deny = 1
            endif
            String speaking = SpeakingCsvFromIndex(i)
            if speaking == "" && mode != "not_expected"
                speaking = SkyrimNet_SexLab_AnimDb.SpeakingDefaultFromOrgasmExpected(1)
            elseif mode == "not_expected"
                speaking = SkyrimNet_SexLab_AnimDb.SpeakingDefaultFromOrgasmExpected(0)
            endif
            int old_deny = SNSL_JMap.getInt(position_objs[i], "deny_orgasm", 0)
            SetPosition(i, positions[i], no_org, speaking)
            SNSL_JMap.setInt(position_objs[i], "orgasm_locked", 1)
            if deny == 1
                if old_deny != 1
                    SNSL_JMap.setStr(position_objs[i], "deny_by", GetDisplayName(Game.GetPlayer()))
                endif
                SNSL_JMap.setInt(position_objs[i], "deny_orgasm", 1)
                SetOrgasmDisabled(akActor, true)
            elseif old_deny == 1
                ; 1 -> 0: the allow path checks every actor; silent unless someone orgasms (then the
                ; group DN starts "<player> allowed <actor> to orgasm. ").
                SNSL_JMap.setInt(position_objs[i], "deny_orgasm", 1)
                SetDenyOrgasm(akActor, false, Game.GetPlayer(), false, false)
            else
                SNSL_JMap.setInt(position_objs[i], "deny_orgasm", 0)
                SetOrgasmDisabled(akActor, false)
            endif
            Engine_SetSkills()
            ApplySexLabVoice(i)
            MarkUserDefaultsDirty()
            return
        endif
        i += 1
    endwhile
EndFunction

Function TM_ApplySpeaking(Actor akActor, String speaking)
    if thread == None || akActor == None
        return
    endif
    Actor[] positions = thread.positions
    int n = 0
    if positions
        n = positions.length
    endif
    int i = 0
    while i < n
        if positions[i] == akActor
            int no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", 0)
            SetPosition(i, positions[i], no_org, speaking)
            SNSL_JMap.setInt(position_objs[i], "speaking_locked", 1)
            ApplySexLabVoice(i)
            MarkUserDefaultsDirty()
            return
        endif
        i += 1
    endwhile
EndFunction

Function TM_ApplyClothed(Actor akActor, Bool clothed)
    if thread == None || akActor == None
        return
    endif
    Actor[] positions = thread.positions
    int n = 0
    if positions
        n = positions.length
    endif
    int i = 0
    while i < n
        if positions[i] == akActor
            SNSL_JMap.setInt(position_objs[i], "dressed", clothed as int)
            SNSL_JMap.setInt(position_objs[i], "dressed_locked", 1)
            MarkUserDefaultsDirty()
            return
        endif
        i += 1
    endwhile
EndFunction

Function TM_SaveAnimationSettings()
    if thread == None || thread.animation == None
        return
    endif
    String registry = thread.animation.Registry
    Actor[] positions = thread.positions
    int n = 0
    if positions
        n = positions.length
    endif
    int payload = JMap.object()
    int orgasm_arr = JArray.objectWithSize(n)
    int speak_arr = JArray.objectWithSize(n)
    int clothed_arr = JArray.objectWithSize(n)
    int i = 0
    while i < n
        int no_org = 0
        int dressed = 0
        String speaking = ""
        if position_objs && i < position_objs.length && position_objs[i] > 0
            no_org = SNSL_JMap.getInt(position_objs[i], "no_orgasm", 0)
            dressed = SNSL_JMap.getInt(position_objs[i], "dressed", 0)
            speaking = SpeakingCsvFromIndex(i)
            if SNSL_JMap.getInt(position_objs[i], "deny_orgasm", 0) == 1
                no_org = 0
            endif
        endif
        JArray.setInt(orgasm_arr, i, 1 - no_org)
        JArray.setStr(speak_arr, i, speaking)
        JArray.setInt(clothed_arr, i, dressed)
        i += 1
    endwhile
    JMap.setObj(payload, "orgasm_expected", orgasm_arr)
    JMap.setObj(payload, "speaking_modifiers", speak_arr)
    JMap.setObj(payload, "clothed", clothed_arr)
    String save_json = ObjectToLowerCaseKeyJson(payload)
    JValue.release(payload)
    animdb.SaveAnimLocal(registry, save_json)
    ClearUserAnimDefaults(registry)
    i = 0
    while position_objs && i < n && i < position_objs.length
        if position_objs[i] > 0
            SNSL_JMap.setInt(position_objs[i], "speaking_locked", 0)
            SNSL_JMap.setInt(position_objs[i], "orgasm_locked", 0)
            SNSL_JMap.setInt(position_objs[i], "dressed_locked", 0)
        endif
        i += 1
    endwhile
    PersistPositions()
EndFunction

; Scene start (in_scene) / end with the overlay open: when the ControlPanel target is in this thread,
; flip a selected Scene view to the Description Editor or Scene Creator. Told explicitly because the
; SexLab animating faction may not have changed yet inside these hooks.
Function WebUI_RerouteForFocus(bool in_scene)
    if thread == None || !SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
        return
    endif
    Actor focus = SkyrimNet_SexLab_WebUI.WebUI_GetFocusActor()
    if focus == None || !thread.positions || thread.positions.Find(focus) < 0
        return
    endif
    SkyrimNet_SexLab_WebUI.WebUI_RerouteScenePanel(in_scene)
EndFunction

Function WebUI_ConfigureIfOverlayVisible()
    if !SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
        return
    endif
    ; One build feeds both views; the Animation push only matters to an open Description Editor.
    String scene_state_json = BuildWebUISceneMenuState()
    SkyrimNet_SexLab_WebUI.SceneCreator_Configure(scene_state_json)
    if SkyrimNet_SexLab_WebUI.WebUI_IsMainPanelOpen("description_editor_panel")
        SkyrimNet_SexLab_WebUI.Animation_Menu_Configure(scene_state_json)
    endif
EndFunction

; Stage-only push straight from thread.stage; the Description Editor moves its row/nav without reloading stage text.
; started=true only from StageStart (thread reached Animating); GoToStage alone leaves the thread in Advancing.
Function WebUI_PushStage(Bool started = false)
    if thread == None || !SkyrimNet_SexLab_WebUI.WebUI_IsOverlayVisible()
        return
    endif
    if !SkyrimNet_SexLab_WebUI.WebUI_IsMainPanelOpen("description_editor_panel")
        return
    endif
    String tail = "}"
    if started
        tail = ",\"_stage_started\":1}"
    endif
    SkyrimNet_SexLab_WebUI.Animation_Menu_Configure("{\"_mode\":\"active\",\"_scene_sid\":"+sid+",\"_stage\":"+SkyrimNet_SexLab_AnimDb.ThreadStageNum(thread)+",\"_stage_only\":1"+tail)
EndFunction

Function TM_SetStageDescription(String stageStr, String description)
    if thread == None || thread.animation == None
        return
    endif
    int stage = stageStr as int
    if stage < 1
        return
    endif
    int payload = JMap.object()
    int sd = JMap.object()
    JMap.setStr(sd, stageStr, description)
    JMap.setObj(payload, "stage_descriptions", sd)
    String save_json = ObjectToLowerCaseKeyJson(payload)
    JValue.release(payload)
    animdb.SaveAnimLocal(thread.animation.Registry, save_json)
    String scene_state_json = BuildWebUISceneMenuState()
    SkyrimNet_SexLab_WebUI.SceneCreator_Configure(scene_state_json)
    SkyrimNet_SexLab_WebUI.Animation_Menu_Configure(scene_state_json)
EndFunction
