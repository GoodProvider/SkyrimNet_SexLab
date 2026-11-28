Scriptname SkyrimNet_SexLab_Scene_Creator extends SkyrimNet_SexLab_Scene_Interface

Import SkyrimNet_SexLab_Utilities
Import SkyrimNet_SexLab_Scene_Interface

SexLabFramework Property sexlab Auto
Faction OStimActorCountFaction = None 

; ----------------------------------
; Actors and Victims 
; ----------------------------------
int Property num_actors = 0 Auto
Actor[] Property actors Auto

Actor[] Property victims Auto 

; --------------------------------------------
; Buttons 
; --------------------------------------------
int BUTTON_YES = 0
int BUTTON_YES_RANDOM = 1
int BUTTON_NO_SILENT = 2
int BUTTON_NO = 3

; --------------------------------------------
; speaker and target 
; --------------------------------------------
Actor speaker
Actor target

int[] victim_mask
int[] assailant_mask
int[] Property no_orgasm_mask Auto
int[] Property no_stripping_mask Auto

int no_orgasm_default_current = 0
int no_stripping_default_current = 0
String Property speaking_modifiers_default_current = "_pleasure_" AUTO

String[] Property speaking_modifiers AUTO

String pending_rejection = ""
; "No, explain": "<player> rejects <requester>'s request for <intent>, because " + reason.
String pending_reject_prefix = ""
bool start_scene_pending = false
; The scene starts as a clean (2026-11-15): a Clean cock / Clean pussy action (Scene_Manager.Clean_TakePending) or the
; Scene Creator's clean word (_clean). FinishStartScene hands it to the scene (SetStartClean).
Actor clean_giver = None
Actor clean_receiver = None
String clean_part = ""
; "clean" or "prepare" (2026-11-16).
String clean_kind = "clean"
; The Scene Creator rows' intents (_chain_intents, retained JC array; 0 none): FinishStartScene hands them to the scene.
int pending_chain_intents = 0
; The clean came from a Clean cock / pussy action (Setup): a commit's empty _clean keeps it unless _clean_off (the player
; turned the word off). 2026-11-15 log: the dialog's commit sent _clean:{} and the action started plain sex.
bool clean_from_action = false
; True after Scene Creator was opened for this creator; blocks a second open.
; Copied onto SkyrimNet_SexLab_Scene when FinishStartScene binds the SexLab thread.
bool Property scene_creator_menu_called = false Auto
; TargetMenu Start with the Animation Selector toggle on: open the selector and skip Yes/No.
bool Property force_open_selector = false Auto
; WebUI "override animation settings". Off: no_orgasm/no_stripping/speaking masks are ignored and
; the scene uses each animation's own defaults (Scene.Setup / SyncAnimationDefaults).
bool Property position_override = false Auto
String[] pending_registries = None
int num_pending_registries = 0
; WebUI "last stage:" (loop / end / npc): what follows the chain's last animation (Scene.SetChain).
String pending_last_stage = "npc"

String no_orgasm_names = ""
String no_stripping_names = "" 

String method = ""

; --------------------------------------------
; event_hook
; --------------------------------------------
String event_hook = ""

; --------------------------------------------
; Tags 
; --------------------------------------------
int num_tags = 0 
String[] tags = None 

int num_tags_suppress = 0
String[] tags_suppress = None

; AnimDB synonym clusters for tag lookups: "broad" | "strict" | "none" (WebUI synonyms pulldown).
String synonyms_mode = "broad"

; Active non-default scene setting (scenes/<name>.json). C++ applies its tags_any / tags_prefer /
; exclude_settings / tags_suppress_unless_bound to every AnimDB query (filter key `_setting`).
String scene_setting_name = ""
; Setting "strict": the AnimDB peel never drops suppress tags (step 3).
bool setting_strict = false
; Setting has tags_any / tags_prefer / exclude_settings: query AnimDB even with no tags/suppress.
bool setting_has_filter = false

; -------------------------------------
; Actor Locks 
; -------------------------------------
int actorLock = 0
float actorLockTimeout = 0.00069444444 ;  1 day / (24 hours  * 60 minutes )  

Function Trace(String func, String msg="", Bool notification=False)
    String body = "sid:"+sid+" "+msg
    String logged = SkyrimNet_SexLab_WebUI.TraceLog("SkyrimNet_SexLab_Scene_Creator", func, body)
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

Function DbgReturn(String func, String reason="")
    if debug_mode
        if reason != ""
            Trace(func, "--- return "+reason)
        else
            Trace(func, "--- return")
        endif
    endif
EndFunction

Function DbgEnd(String func)
    if debug_mode
        Trace(func, "--- end")
    endif
EndFunction

Function DbgMsg(String func, String msg)
    if debug_mode
        Trace(func, "--- "+msg)
    endif
EndFunction


String Function GetString() 
    String tags_string = JoinStrings(tags,num_tags)
    String tags_suppress_string = JoinStrings(tags_suppress, num_tags_suppress)
    return "intent: "+intent\
          +" actors: ["+actor_names+"]"\
          +" victims: ["+victim_names+"]"\
          +" assailants: ["+assailant_names+"]"\
          +" no_orgasm: ["+no_orgasm_names+"]"\
          +" no_stripping: ["+no_stripping_names+"]"\
          +" tags:"+tags_string\
          +" suppress_tags:"+tags_suppress_string\
          +" style:"+style\
          +" event_hook:"+event_hook\
          +" speaking_modifiers: "+speaking_modifiers
EndFunction 

Function Initialize(int _sid, SkyrimNet_SexLab_Scene_Manager _manager, bool _is_generic = false) 
    debug_mode = False
    parent.Initialize(_sid, _manager, _is_generic) 
    sexlab = manager.sexlab
    EnsureActorsArraysLargeEnough(2) 
    OStimActorCountFaction = manager.OStimActorCountFaction
    if !tags 
        tags = new String[10]
        tags_suppress = new String[10]
    endif 
EndFunction 

; -------------------------------------------------------
; Setup 
; -------------------------------------------------------

Bool Function Setup(String _intent, Actor[] _actors, Actor _speaker, Actor _target, String _tags="", String setting_name="")
    DbgEnter("Setup", "intent:"+_intent+" actors:["+JoinActors(_actors)+"] speaker:"+GetDisplayName(_speaker)+" target:"+GetDisplayName(_target)+" tags:"+_tags+" setting_name:"+setting_name)
    Bool links_ok = Setup_CheckLinks()
    if !links_ok
        DbgReturn("Setup", "Setup_CheckLinks failed")
        return False
    endif
    if !_actors
        DbgReturn("Setup", "actors is None")
        return False
    endif

    ; TryClaim already set SETUP; set it here before latent GetPlayer if called without TryClaim.
    status = STATUS_SETUP

    intent = _intent
    speaker = _speaker
    target = _target

    EnsureActorsArraysLargeEnough(_actors.length) 

    Actor player = Game.GetPlayer() 
    num_actors = 0 
    num_victims = 0 
    has_player = False 
    player_is_victim = False

    no_orgasm_default_current = 0
    no_stripping_default_current = 0
    speaking_modifiers_default_current = speaking_modifiers_default


    int i = 0
    int count = _actors.length
    while i < count 
        Actor akActor = _actors[i]
        if akActor != None 
            actors[num_actors] = akActor
            no_orgasm_mask[num_actors] = no_orgasm_default_current
            no_stripping_mask[num_actors] = no_stripping_default_current

            if player == akActor
                has_player = True 
            endif 
            speaking_modifiers[num_actors] = SkyrimNet_SexLab_AnimDb.SpeakingDefaultFromOrgasmExpected(1 - no_orgasm_default_current)
            num_actors += 1 
        endif 
        i += 1 
    endwhile 

    if num_actors < 1
        DbgReturn("Setup", "no valid actors")
        return False
    endif

    status = STATUS_ACTIVE
    num_tags = 0
    num_tags_suppress = 0
    synonyms_mode = "broad"
    scene_setting_name = ""
    setting_strict = false
    setting_has_filter = false
    style = STYLE_NORMALLY
    scene_creator_menu_called = false
    force_open_selector = false
    position_override = false
    start_scene_pending = false
    Clean_Set(None, None, "")
    clean_from_action = false
    if num_actors == 2
        String pending_part = manager.Clean_TakePending(actors[0], actors[1])
        if pending_part != ""
            Clean_Set(manager.pending_clean_giver, manager.pending_clean_receiver, pending_part, manager.pending_clean_kind)
            clean_from_action = clean_part != ""
        endif
    endif

    if SkyrimNet_SexLab_AnimDb.AnimDb_CsvHasTag(_tags, "tentacles") || SkyrimNet_SexLab_AnimDb.AnimDb_CsvHasTag(_tags, "tentacle")
        if setting_name == ""
            setting_name = "pleasure_pain"
        endif
    endif
    ; Kissing switches to the kissing setting, except under platonic, which suppresses kissing
    ; (its strict filter then finds nothing instead of playing a kiss).
    if SkyrimNet_SexLab_AnimDb.AnimDb_CsvHasTag(_tags, "kissing") && setting_name != "nonsexual_platonic"
        setting_name = "nonsexual_kissing"
    endif

    LoadSetting("default")
    if setting_name != ""
        LoadSetting(setting_name) 
    endif 

    SetMethod(_tags)
    if _tags != ""
        String[] parts = StringUtil.Split(_tags, ",")
        ; Narration "method" uses first tag only (CSV can be multi-tag).
        if parts && parts.length > 0 && parts[0] != ""
            SetMethod(parts[0])
        endif
        int ti = 0
        while parts && ti < parts.length
            String t = parts[ti]
            if t != ""
                AddTag(t)
            endif
            ti += 1
        endwhile
    endif
    SetNames() 
    Trace("Setup", GetString())
    DbgEnd("Setup")
    return True
EndFunction 

Bool Function Setup_CheckLinks()
    Bool links_ok = true

    if manager == None
        links_ok = false
    endif

    if sexlab == None
        links_ok = false
    endif

    return links_ok
EndFunction


; --------------------------------------------
; Release 
; --------------------------------------------
Function Release()
    DbgEnter("Release")
    UnlockAllActorLock() 
    num_actors = 0
    num_tags = 0
    num_tags_suppress = 0
    synonyms_mode = "broad"
    scene_setting_name = ""
    setting_strict = false
    setting_has_filter = false
    event_hook = ""
    speaker = None
    target = None
    method = ""
    no_orgasm_names = ""
    no_stripping_names = ""
    scene_creator_menu_called = false
    force_open_selector = false
    position_override = false
    start_scene_pending = false
    Clean_Set(None, None, "")
    clean_from_action = false
    parent.Release()
    DbgEnd("Release")
EndFunction

; First open of Scene Creator for this creator session. Load/Save refresh bypasses this.
Bool Function TryOpenSceneCreatorMenu()
    if scene_creator_menu_called
        Trace("TryOpenSceneCreatorMenu", "already called for sid:"+sid+", skipping")
        return False
    endif
    scene_creator_menu_called = true
    start_scene_pending = true
    SkyrimNet_SexLab_WebUI.SceneCreator_Open(BuildWebUIState())
    return True
EndFunction

; --------------------------------------------
; Start with Thread
; --------------------------------------------
SkyrimNet_SexLab_Scene Function StartScene() 
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Creator.StartScene", -1)
    DbgEnter("StartScene")
    bool e_c = manager.empty == manager.cancel
    Trace("StartScene", "manager.empty == manager.cancel: "+e_c)    
    SetNames() 

    Trace("StartScene",GetString()) 

    if num_actors < 1 || !actors
        Trace("StartScene","no actors, aborting before NewThread")
        Release()
        DbgReturn("StartScene", "None")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return None
    endif

    if !EnsureSexLabActorsValid()
        Trace("StartScene","actors not valid for SexLab, aborting before SelectAnimations")
        Release()
        DbgReturn("StartScene", "None")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return None
    endif

    ; Select animations before NewThread so cancel/UI never claims a SexLab Making slot.
    sslBaseAnimation[] animations = SelectAnimations() 
    if animations == manager.ui_pending
        start_scene_pending = true
        DbgReturn("StartScene", "ui_pending")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return None
    endif
    if animations == manager.cancel
        Trace("StartScene","SelectAnimations returned cancel")
        Release() 
        DbgReturn("StartScene", "None")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return None
    endif

    SkyrimNet_SexLab_Scene prof_ret = FinishStartScene(animations)
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
    return prof_ret
EndFunction

; True when AnimEngine (sex-graph.json anim_engine.enabled) started the scene; the creator is then released, AnimEngine owns
; the actors. No-orgasm / no-strip masks are not passed yet (scene-migration.md §8 step 3).
bool Function StartAnimEngine(sslBaseAnimation[] animations)
    if !SkyrimNet_SexLab_AnimEngine.AnimEngine_Enabled()
        return False
    endif
    if animations == manager.empty || !animations || animations.length == 0
        Trace("StartAnimEngine", "no animation list, SexLab picks")
        return False
    endif
    String[] regs = Utility.CreateStringArray(animations.length)
    int i = 0
    while i < animations.length
        if animations[i]
            regs[i] = animations[i].Registry
        endif
        i += 1
    endwhile
    Actor[] acts = PapyrusUtil.ActorArray(num_actors)
    i = 0
    while i < num_actors
        acts[i] = actors[i]
        i += 1
    endwhile
    Actor[] vics = PapyrusUtil.ActorArray(num_victims)
    i = 0
    while i < num_victims
        vics[i] = victims[i]
        i += 1
    endwhile
    ; Same clothed choice as the SexLab path: the creator mask with override on, else the candidates' AnimDB majority.
    int[] majority
    if !position_override
        majority = SkyrimNet_SexLab_AnimDb.AnimDb_ClothedMajority(regs, num_actors)
    endif
    Actor[] nostrip = PapyrusUtil.ActorArray(0)
    i = 0
    while i < num_actors
        bool clothed = False
        if position_override
            clothed = no_stripping_mask[i] == 1
        elseif majority && i < majority.length
            clothed = majority[i] == 1
        endif
        if clothed
            nostrip = PapyrusUtil.PushActor(nostrip, actors[i])
        endif
        i += 1
    endwhile
    int ae_id = SkyrimNet_SexLab_AnimEngine.AnimEngine_StartFromCreator(acts, regs, vics, nostrip)
    Trace("StartAnimEngine", "AnimEngine scene:"+ae_id, ae_id < 0)
    return ae_id >= 0
EndFunction

SkyrimNet_SexLab_Scene Function FinishStartScene(sslBaseAnimation[] animations)
    DbgEnter("FinishStartScene")
    ; Tags/suppress drive anim type — empty list must not SexLab-random into something else.
    if (num_tags > 0 || num_tags_suppress > 0 || setting_has_filter) && (animations == manager.empty || !animations || animations.length == 0)
        Trace("FinishStartScene", "no animations with tags/suppress active — aborting (no SexLab random)", True)
        Release()
        DbgReturn("FinishStartScene", "None")
        return None
    endif

    ; AnimEngine replaces SexLab here: the chosen animations' registries play without a SexLab thread.
    ; No AnimDB match (or SexLab-random with no list) falls through to SexLab.
    if StartAnimEngine(animations)
        ; AnimEngine now holds the actor locks: Release must not unlock them.
        num_actors = 0
        Release()
        DbgReturn("FinishStartScene", "AnimEngine")
        return None
    endif

    if !EnsureSexLabActorsValid()
        Trace("FinishStartScene","actors not valid for SexLab, aborting before NewThread")
        Release()
        DbgReturn("FinishStartScene", "None")
        return None
    endif

    DbgMsg("FinishStartScene", "sexlab.NewThread()")
    sslThreadModel model = sexlab.NewThread()
    DbgMsg("StartScene", "sexlab.NewThread() returned model="+model)
    if model == None
        Trace("StartScene","Failed to create model")
        Release()
        DbgReturn("StartScene", "None")
        return None 
    endif

    ; If no animation list is provided (empty), SexLab randomly selects.
    ; Unsafe when tags/suppress are set — gated above.
    DbgMsg("StartScene", "model.SetAnimations count="+animations.length)
    if animations != manager.empty && animations.length > 0
        model.SetAnimations(animations) 
    endif 

    ; -----------------------------------------
    ; Add Actors and Victims 
    ; -----------------------------------------
    int i = 0
    bool failed = False
    while i < num_actors && !failed
        DbgMsg("StartScene", "model.AddActor "+actors[i].GetDisplayName())
        if model.AddActor(actors[i]) < 0
            int code = sexlab.ValidateActor(actors[i])
            Trace("StartScene","AddActor failed on actor:"+actors[i].GetDisplayName()+" ValidateActor:"+code)
            failed = True
        else
            ; Override off: the animation's defaults are applied once SexLab picks it (Scene.Setup).
            if no_orgasm_mask[i] == 1 && position_override
                Trace("StartScene","no orgasm for "+actors[i].GetDisplayname())
                DbgMsg("StartScene", "model.DisableOrgasm "+actors[i].GetDisplayname())
                model.DisableOrgasm(actors[i], true) 
            endif 
            if no_stripping_mask[i] == 1 && position_override
                Trace("StartScene","no stripping for "+actors[i].GetDisplayname())
                DbgMsg("StartScene", "model.SetNoStripping "+actors[i].GetDisplayname())
                model.SetNoStripping(actors[i])
            endif 
        endif 
        i += 1 
    endwhile 

    i = 0 
    while i < num_victims && !failed
        DbgMsg("StartScene", "model.SetVictim "+victims[i].GetDisplayName())
        model.SetVictim(victims[i])
        i += 1
    endwhile
    ; P+: IsAggressive is the "Aggressive" context, which SetVictim does not add.
    if !failed && num_victims > 0 && IsSexLabPPlus()
        SkyrimNet_SexLab_PPlus.SetConsent(model as Quest, false)
    endif

    if failed
        ; Unlock SexLab Making slot claimed by NewThread (not Creator.Release).
        model.Initialize()
        Release() 
        DbgReturn("StartScene", "None")
        return  None 
    endif 

    ; Realign parallel masks if SexLab reordered positions
    RealignActorMasksFromPositions(model.positions)

    ; Override off: start each actor in the clothed state most candidates share, so SexLab does not
    ; strip only for the first animation's defaults (Scene.SyncAnimationDefaults) to re-dress them.
    if !position_override && animations != manager.empty && animations.length > 0
        ApplyMajorityClothed(model, animations)
    endif

    if num_actors == 1
        DbgMsg("StartScene", "sexlab.GetGender "+actors[0].GetDisplayName())
        int gender = SexLabGender(sexlab, actors[0])
        DbgMsg("StartScene", "sexlab.GetGender returned "+gender)
        bool has_penis = (gender != 1 && gender != 3)
        if has_penis 
            addTag("M")
        else 
            addTag("F")
        endif 
    endif 

    if event_hook != "" 
        DbgMsg("StartScene", "model.SetHook "+event_hook)
        model.SetHook(event_hook)
    endif 

    String tags_string = JoinStrings(tags, num_tags)
    String tags_suppress_string = JoinStrings(tags_suppress, num_tags_suppress)
    Trace("StartScene","intent:"+intent\
        +" actors: ["+actor_names+"]"\
        +" victims: ["+victim_names+"]"\
        +" assailants: ["+assailant_names+"]"\
        +" no_orgasm: ["+no_orgasm_names+"]"\
        +" no_stripping: ["+no_stripping_names+"]"\
        +" tag:"+tags_string\
        +" suppressed:"+tags_suppress_string\
        +" style:"+style\
        +" event_hook:"+event_hook)

    DbgMsg("StartScene", "model.StartThread()")
    sslThreadController thread = model.StartThread() 
    DbgMsg("StartScene", "model.StartThread() returned thread="+thread)
    if thread == None 
        Trace("StartScene","StartThread returned None, releasing sl_scene.sid")
        model.Initialize()
        Release() 
        DbgReturn("StartScene", "None")
        return None
    endif
    ; Diagnostics: every thread this mod starts is logged, so an "adopting foreign tid" line is never ours.
    Trace("StartScene", "StartThread tid:"+thread.tid+" actors:"+thread.Positions.length)

    SkyrimNet_SexLab_Scene sl_scene = manager.CreateSceneByCreator(self, thread)
    if sl_scene == None
        Trace("StartScene","CreateSceneByCreator returned None, ending orphan thread")
        thread.EndAnimation(true)
        Release()
        DbgReturn("StartScene", "None")
        return None
    endif
    sl_scene.scene_creator_menu_called = scene_creator_menu_called
    sl_scene.SetStartTags(tags_string, tags_suppress_string)
    sl_scene.SetStartClean(clean_giver, clean_receiver, clean_part, clean_kind)
    sl_scene.SetChain(pending_registries, num_pending_registries, pending_last_stage)
    if pending_chain_intents != 0
        sl_scene.AnimIntent_FromChainJson(pending_chain_intents)
        pending_chain_intents = JValue.release(pending_chain_intents)
    endif
    Release()
    DbgReturn("FinishStartScene", "sl_scene")
    return sl_scene 
EndFunction

; Per position, counts candidate animations whose AnimDB default is clothed vs undressed; clothed
; wins only on a strict majority (tie -> undressed, i.e. SexLab strips as usual).
Function ApplyMajorityClothed(sslThreadModel model, sslBaseAnimation[] animations)
    String[] regs = Utility.CreateStringArray(animations.length)
    int j = 0
    while j < animations.length
        if animations[j]
            regs[j] = animations[j].Registry
        endif
        j += 1
    endwhile
    int[] majority = SkyrimNet_SexLab_AnimDb.AnimDb_ClothedMajority(regs, num_actors)
    int i = 0
    while i < num_actors && majority && i < majority.length
        Trace("ApplyMajorityClothed", actors[i].GetDisplayName()+" clothed_majority:"+majority[i]+" candidates:"+animations.length)
        if majority[i] == 1
            model.SetNoStripping(actors[i])
        endif
        i += 1
    endwhile
EndFunction

; Snapshot per-actor masks, then rewrite actors[] and masks to match SexLab positions order.
Function RealignActorMasksFromPositions(Actor[] positions)
    DbgEnter("RealignActorMasksFromPositions", "positions:"+positions.length)
    int old_num = num_actors
    Actor[] old_actors = PapyrusUtil.ActorArray(old_num)
    int[] old_no_orgasm = Utility.CreateIntArray(old_num)
    int[] old_no_stripping = Utility.CreateIntArray(old_num)
    String[] old_speaking = Utility.CreateStringArray(old_num)
    int i = 0
    while i < old_num
        old_actors[i] = actors[i]
        old_no_orgasm[i] = no_orgasm_mask[i]
        old_no_stripping[i] = no_stripping_mask[i]
        old_speaking[i] = speaking_modifiers[i]
        i += 1
    endwhile

    num_actors = positions.length
    EnsureActorsArraysLargeEnough(num_actors)
    i = 0
    while i < num_actors
        actors[i] = positions[i]
        no_orgasm_mask[i] = no_orgasm_default_current
        no_stripping_mask[i] = no_stripping_default_current
        speaking_modifiers[i] = speaking_modifiers_default_current
        int j = 0
        while j < old_num
            if old_actors[j] == actors[i]
                no_orgasm_mask[i] = old_no_orgasm[j]
                no_stripping_mask[i] = old_no_stripping[j]
                speaking_modifiers[i] = old_speaking[j]
                j = old_num
            else
                j += 1
            endif
        endwhile
        i += 1
    endwhile
    SetNames()
    DbgEnd("RealignActorMasksFromPositions")
EndFunction

; --------------------------------------------
; 
; --------------------------------------------

Function EnsureActorsArraysLargeEnough(int size) 
    DbgEnter("EnsureActorsArraysLargeEnough", "size:"+size)
    actors = EnsureActorsLargeEnough(actors, size) 
    victim_mask = EnsureIntsLargeEnough(victim_mask, size) 
    assailant_mask = EnsureIntsLargeEnough(assailant_mask, size) 
    no_orgasm_mask = EnsureIntsLargeEnough(no_orgasm_mask, size, no_orgasm_default_current) 
    no_stripping_mask = EnsureIntsLargeEnough(no_stripping_mask, size, no_stripping_default_current) 
    speaking_modifiers = EnsureStringsLargeEnough(speaking_modifiers, size, speaking_modifiers_default_current) 
    DbgEnd("EnsureActorsArraysLargeEnough")
EndFunction

; ---------------------------------
; Set Up Names 
; ---------------------------------
Function ShiftActorsLeft() 
    DbgEnter("ShiftActorsLeft")
    if num_actors < 2
        DbgReturn("ShiftActorsLeft", "void")
        return 
    endif 
    
    Actor temp = actors[0] 
    int temp_no_orgasm = no_orgasm_mask[0]
    int temp_no_stripping = no_stripping_mask[0]
    String temp_speaking = speaking_modifiers[0]
    int i = 0 
    while i+1 < num_actors
        actors[i] = actors[i+1]
        no_orgasm_mask[i] = no_orgasm_mask[i+1]
        no_stripping_mask[i] = no_stripping_mask[i+1]
        speaking_modifiers[i] = speaking_modifiers[i+1]
        i += 1 
    endwhile 
    actors[i] = temp 
    no_orgasm_mask[i] = temp_no_orgasm
    no_stripping_mask[i] = temp_no_stripping
    speaking_modifiers[i] = temp_speaking
    SetNames() 
    DbgEnd("ShiftActorsLeft")
EndFunction

Function SetMasks()
    DbgEnter("SetMasks")
    int i = 0 
    while i < num_actors 

        ; Victim and Assailant 
        bool found = False 
        int j = 0
        while j < num_victims 
            if actors[i] == victims[j]
                found = true 
            endif 
            j += 1 
        endwhile 
        if found 
            victim_mask[i] = 1 
            assailant_mask[i] = 0 
        else 
            victim_mask[i] = 0 
            assailant_mask[i] = 1
        endif 
        i += 1 
    endwhile 
    DbgEnd("SetMasks")
EndFunction 

Function SetNames() 
    DbgEnter("SetNames")
    SetMasks()
    actor_names = JoinActors(actors, num_actors)
    actor_names_json = JoinActorsToJson(actors, num_actors)

    victim_names = JoinActorsMasked(actors, victim_mask, num_actors)
    assailant_names = JoinActorsMasked(actors, assailant_mask, num_actors)

    no_orgasm_names = JoinActorsMasked(actors, no_orgasm_mask, num_actors)
    no_stripping_names = JoinActorsMasked(actors, no_stripping_mask, num_actors)
    DbgEnd("SetNames")
EndFunction

; Rebuild victims[] / assailant_mask from victim_mask (WebUI V toggles).
Function RebuildVictimsFromMask()
    DbgEnter("RebuildVictimsFromMask")
    Actor player = Game.GetPlayer()
    player_is_victim = False
    int count = 0
    int i = 0
    while i < num_actors
        if victim_mask[i] == 1
            count += 1
        endif
        i += 1
    endwhile
    num_victims = count
    if num_victims > 0
        victims = EnsureActorsLargeEnough(victims, num_victims)
    endif
    int j = 0
    i = 0
    while i < num_actors
        if victim_mask[i] == 1
            victims[j] = actors[i]
            if actors[i] == player
                player_is_victim = True
            endif
            assailant_mask[i] = 0
            j += 1
        else
            assailant_mask[i] = 1
        endif
        i += 1
    endwhile
    actor_names = JoinActors(actors, num_actors)
    actor_names_json = JoinActorsToJson(actors, num_actors)
    victim_names = JoinActorsMasked(actors, victim_mask, num_actors)
    assailant_names = JoinActorsMasked(actors, assailant_mask, num_actors)
    no_orgasm_names = JoinActorsMasked(actors, no_orgasm_mask, num_actors)
    no_stripping_names = JoinActorsMasked(actors, no_stripping_mask, num_actors)
    DbgEnd("RebuildVictimsFromMask")
EndFunction

; -------------------------------------------------
; Victim and Assailant setters 
; -------------------------------------------------

Function SetVictim(Actor victim) 
    DbgEnter("SetVictim", "victim:"+GetDisplayName(victim))
    if !victims 
        victims = PapyrusUtil.ActorArray(10)
    endif 
    num_victims = 0 
    player_is_victim = False
    if victim == None 
        Trace("SetVictim","victim is None")
        DbgReturn("SetVictim", "void")
        return
    endif 

    victims[0] = victim
    num_victims = 1 
    if victim == Game.GetPlayer()
        player_is_victim = True
    endif
    SetNames() 
    DbgEnd("SetVictim")
EndFunction 

Function SetVictims(Actor[] _victims) 
    DbgEnter("SetVictims", "victims:["+JoinActors(_victims)+"]")
    num_victims = 0 
    Actor player = Game.GetPlayer() 
    player_is_victim = False
    int i = 0
    int count = _victims.length
    while i < count 
        if _victims[i] != None 
            if _victims[i] == player
                player_is_victim = True 
            endif 
            num_victims += 1 
        else 
            Trace("SetVictims", "victims["+i+"] is None")
        endif
        i += 1 
    endwhile 

    if num_victims == 0 
        Trace("SetVictims","No valid victims found")
    else 
        victims = EnsureActorsLargeEnough(victims, num_victims) 
        i = 0 
        int j = 0 
        while i < count 
            if _victims[i] != None 
                victims[j] = _victims[i]
                j += 1  
            endif
            i += 1 
        endwhile 
        Trace("SetVictim",JoinActorsToJson(victims))
    endif 
    SetNames() 
    DbgEnd("SetVictims")
EndFunction 

Function SetMethod(String _method) 
    DbgEnter("SetMethod", "method:"+_method)
    method = _method
    if method == "oral" || method == "vaginal" || method == "anal"
        method += " sex"
    elseif method == "whip"
        method =  "whipping"
    endif 
    DbgEnd("SetMethod")
EndFunction

; -------------------------
; Tag Functions 
; -------------------------
String Function RemapTag(String tag)
    if tag == "mouth" || tag == "tongue"
        return "oral"
    elseif tag == "pussy"
        return "vaginal"
    elseif tag == "ass"
        return "anal"
    elseif tag == "cuddle"
        return "cuddling"
    endif
    return tag
EndFunction

Function RemapAllTags()
    int i = 0
    while i < num_tags
        tags[i] = RemapTag(tags[i])
        i += 1
    endwhile
EndFunction

function SetTag(String tag) 
    DbgEnter("SetTag", "tag:"+tag)
    num_tags = 0
    AddTag(tag)
    DbgEnd("SetTag")
EndFunction 

function SetTagSuppress(String tag) 
    DbgEnter("SetTagSuppress", "tag:"+tag)
    num_tags_suppress = 0 
    AddTagSuppress(tag)
    DbgEnd("SetTagSuppress")
EndFunction 

function AddTag(String tag) 
    DbgEnter("AddTag", "tag:"+tag)
    tag = RemapTag(tag)
    if tag == "" 
        DbgReturn("AddTag", "void")
        return 
    endif 
    int i = 0 
    while i < num_tags 
        if tags[i] == tag 
            DbgReturn("AddTag", "void")
            return 
        endif 
        i += 1 
    endwhile 
    tags = EnsureStringsLargeEnough(tags, num_tags + 1) 
    tags[num_tags] = tag
    num_tags += 1 
    DbgEnd("AddTag")
EndFunction 
function AddTagSuppress(String tag) 
    DbgEnter("AddTagSuppress", "tag:"+tag)
    if tag == "" 
        DbgReturn("AddTagSuppress", "void")
        return 
    endif 
    int i = 0 
    while i < num_tags_suppress
        if tags_suppress[i] == tag 
            DbgReturn("AddTagSuppress", "void")
            return 
        endif 
        i += 1 
    endwhile 
    tags_suppress = EnsureStringsLargeEnough(tags_suppress, num_tags_suppress + 1) 
    tags_suppress[num_tags_suppress] = tag
    num_tags_suppress += 1 
    DbgEnd("AddTagSuppress")
EndFunction 

; --------------------------------------------
; --------------------------------------------
function SetTags(String[] _tags) 
    DbgEnter("SetTags", "tags:["+JoinStrings(_tags)+"]")
    SetTags_Helper(True,_tags) 
    DbgEnd("SetTags")
endfunction

function SetTagsSuppress(String[] _tags_suppress) 
    DbgEnter("SetTagsSuppress", "tags:["+JoinStrings(_tags_suppress)+"]")
    SetTags_Helper(False,_tags_suppress) 
    DbgEnd("SetTagsSuppress")
endfunction

Function SetTags_Helper(bool is_tags, String[] _tags)
    DbgEnter("SetTags_Helper", "is_tags:"+is_tags+" tags:["+JoinStrings(_tags)+"]")
    int number = 0 
    int i = 0
    int _num_tags = _tags.length
    while i < _num_tags 
        if _tags[i] != "" 
            number += 1 
        endif 
        i += 1 
    endwhile 

    String[] ts = tags 
    if !is_tags
        ts = tags_suppress
    endif 
    if number > 0
        ts = EnsureStringsLargeEnough(ts, number) 
        i = 0
        int j = 0 
        int count = _tags.length
        while i < count
            if _tags[i] != "" 
                if is_tags
                    ts[j] = RemapTag(_tags[i])
                else
                    ts[j] = _tags[i]
                endif
                j += 1 
            endif 
            i += 1 
        endwhile 
    endif 

    if is_tags
        num_tags = number
        tags = ts
    else
        num_tags_suppress = number
        tags_suppress = ts
    endif 
    DbgEnd("SetTags_Helper")
EndFunction 

; ------------------------------------------------------
; Set Style 
; ------------------------------------------------------
Function SetStyle(String _style) 
    DbgEnter("SetStyle", "style:"+_style)
    parent.SetStyle(_style)
    DbgEnd("SetStyle")
EndFunction 
String Function GetStyle() 
    return style
EndFunction

Function SetEventHook(String _event_hook) 
    DbgEnter("SetEventHook", "event_hook:"+_event_hook)
    event_hook = _event_hook 
    DbgEnd("SetEventHook")
EndFunction

; -------------------------------------------------------------------------------
; Get Speaker or Target 
; -------------------------------------------------------------------------------

Actor Function GetSpeaker() 
    DbgEnter("GetSpeaker")
    DbgReturn("GetSpeaker", "speaker")
    return speaker 
EndFunction 

Actor Function GetTarget() 
    DbgEnter("GetTarget")
    DbgReturn("GetTarget", "target")
    return target 
EndFunction

; -------------------------------------------------------------------------------------
; Load Scene Setting from File 
; -------------------------------------------------------------------------------------
Function LoadSetting(String setting_name) 
    if setting_name == "" 
        Trace("LoadSetting", "setting_name is '', aborting")
        return 
    endif 
    String filename = manager.GetSceneSettingFilename(setting_name)
    if !MiscUtil.FileExists(filename) 
        Trace("LoadSetting",filename+" doesn't exist, aborting")
        return 
    endif  

    int setting_id = JValue.readFromFile(filename)
    if setting_id < 1
        Trace("LoadSetting",filename+" couldn't be parsed, aborting")
        return 
    endif  
    Trace("LoadSetting","loading "+setting_name)

    ; --------------------------------------
    ; Swap the first two positions, most sexlab have female at 0
    ; --------------------------------------
    if JMap.HasKey(setting_id, "male_position") && num_actors > 1
        int position = JMap.getInt(setting_id, "male_position") 
        if position < num_actors 
            int other = 0
            if position == 0 
                other = 1 
            endif 
            DbgMsg("LoadSetting", "sexlab.GetGender position "+actors[position].GetDisplayName())
            int gender = SexLabGender(sexlab, actors[position])
            bool position_male = gender == 0 || gender == 2 
            DbgMsg("LoadSetting", "sexlab.GetGender other "+actors[other].GetDisplayName())
            gender = SexLabGender(sexlab, actors[other])
            bool other_male = gender == 0 || gender == 2 
            ; position is not a male
            if !position_male && other_male
                Actor temp = actors[position]
                actors[position] = actors[other] 
                actors[other] = temp
                Trace("LoadSetting"," male_position caused swap: "+JoinActors(actors,num_actors))
            endif 
        endif 
    endif 

    ; --------------------------------------
    ; String Default 
    ; --------------------------------------
    if method == "" && JMap.HasKey(setting_id, "method") 
        method = JMap.getStr(setting_id, "method") 
    endif 

    if JMap.HasKey(setting_id, "style")
        SetStyle(JMap.getStr(setting_id, "style", style))
    endif

    ; Preserve plugin hooks from presets without clearing an in-memory hook when absent.
    if JMap.HasKey(setting_id, "event_hook")
        event_hook = JMap.getStr(setting_id, "event_hook", event_hook)
    endif

    ; Synonym clusters for this setting's tag lookups (default.json: "broad").
    if JMap.HasKey(setting_id, "synonyms")
        synonyms_mode = JMap.getStr(setting_id, "synonyms", synonyms_mode)
    endif
    ; C++ reads tags_any / tags_prefer / exclude_settings itself from `_setting`; keep only the flags here.
    if setting_name != "default"
        scene_setting_name = setting_name
        setting_strict = JMap.getInt(setting_id, "strict") != 0
        setting_has_filter = JMap.HasKey(setting_id, "tags_any") || JMap.HasKey(setting_id, "tags_prefer") || JMap.HasKey(setting_id, "exclude_settings")
    else
        ; Loading "default" after a filtered preset: drop that preset's flags instead of keeping them.
        scene_setting_name = ""
        setting_strict = false
        setting_has_filter = false
    endif

    ; ------------------------------
    ; Array values 
    ; ------------------------------
    int no_stripping_key = 0 
    int no_orgasm_key = 1 
    int speaking_modifiers_key = 2
    String[] keys = new String[3] 
    int num_keys = keys.length 
    keys[no_stripping_key] = "no_stripping"
    keys[no_orgasm_key] = "no_orgasm"
    keys[speaking_modifiers_key] = "speaking_modifiers"

    ; ------------------------------------
    ; Set Actors Arrays with defaults
    ; ------------------------------------
    int i = 0
    if JMap.HasKey(setting_id, "array_defaults") 
        int default_id = JMap.getObj(setting_id, "array_defaults")
        i = 0
        while i < num_keys 
            if JMap.HasKey(default_id, keys[i]) 
                if i == no_stripping_key || i == no_orgasm_key
                    if i == no_stripping_key
                        no_stripping_default_current = JMap.getInt(default_id, keys[i])
                    elseif i == no_orgasm_key 
                        no_orgasm_default_current = JMap.getInt(default_id, keys[i])
                    endif 
                    int j = 0 
                    while j < num_actors 
                        if i == no_stripping_key 
                            no_stripping_mask[j] = no_stripping_default_current
                        else 
                            no_orgasm_mask[j] = no_orgasm_default_current
                        endif 
                        j += 1 
                    endwhile 
                elseif i == speaking_modifiers_key
                    speaking_modifiers_default_current = JMap.getStr(default_id, keys[i], "")
                    int j = 0 
                    while j < num_actors 
                        speaking_modifiers[j] = speaking_modifiers_default_current
                        j += 1 
                    endwhile 
                endif 
            endif 
            i += 1 
        endwhile 
    endif 

    ; ------------------------------------
    ; Set Actors Arrays with specifics
    ; ------------------------------------
    i = 0 
    while i < num_keys 
        if JMap.HasKey(setting_id, keys[i])
            int array_id = JMap.getObj(setting_id, keys[i])
            if i == no_stripping_key || i == no_orgasm_key
                int[] values = JArray.asIntArray(array_id)
                int num_values = values.length
                EnsureActorsArraysLargeEnough(num_values) 

                ; Start with the values included in setting
                int j = 0 
                while j < num_values 
                    if i == no_stripping_key
                        no_stripping_mask[j] = values[j]
                    elseif i == no_orgasm_key
                        no_orgasm_mask[j] = values[j]
                    endif 
                    j += 1 
                endwhile 
            elseif i == speaking_modifiers_key
                int num_strings = JArray.count(array_id)
                EnsureActorsArraysLargeEnough(num_strings)

                ; Start with the values included in setting.
                ; getStr keeps JSON "" (asStringArray can drop empty slots).
                int j = 0
                while j < num_strings
                    speaking_modifiers[j] = JArray.getStr(array_id, j, "")
                    j += 1
                endwhile 
            endif  
        endif 
        i += 1 
    endwhile 

    if JMap.HasKey(setting_id, "victim")
        int victim_arr = JMap.getObj(setting_id, "victim")
        int[] values = JArray.asIntArray(victim_arr)
        int num_values = values.length
        EnsureActorsArraysLargeEnough(num_values)
        int j = 0
        while j < num_values
            victim_mask[j] = values[j]
            j += 1
        endwhile
        RebuildVictimsFromMask()
    endif

    int tags_key = 0 
    int tags_suppress_key = 1 
    keys = new String[2] 
    num_keys = keys.length 
    keys[tags_key] = "tags"
    keys[tags_suppress_key] = "tags_suppress"
    i = 0
    while i < num_keys
        if JMap.HasKey(setting_id, keys[i]) 
            String[] strings = StringUtil.Split(JMap.getStr(setting_id, keys[i]), ",")
            if !strings
                strings = Utility.CreateStringArray(0)
            endif 
            int num_strings = strings.length 
            if i == tags_key 
                tags = EnsureStringsLargeEnough(tags, num_strings) 
            elseif i == tags_suppress_key 
                tags_suppress = EnsureStringsLargeEnough(tags_suppress, num_strings) 
            endif 

            int j = 0 
            while j < num_strings 
                if i == tags_key 
                    tags[j] = RemapTag(strings[j])
                elseif i == tags_suppress_key 
                    tags_suppress[j] = strings[j]
                endif 
                j += 1 
            endwhile 
            if i == tags_key 
                num_tags = num_strings
            elseif i == tags_suppress_key 
                num_tags_suppress = num_strings
            endif 
        endif 
        i += 1 
    endwhile 

    JValue.release(setting_id) 

    SetNames() 
    String tags_string = JoinStrings(tags,num_tags)
    String tags_suppress_string = JoinStrings(tags_suppress,num_tags_suppress)
    String no_stripping_json = JoinIntsToJson(no_stripping_mask, num_actors)
    String no_orgasm_json = JoinIntsToJson(no_orgasm_mask, num_actors)
    String speaking_modifiers_json = JoinStringsToJson(speaking_modifiers,num_actors)
    Trace("LoadSetting","defaults: no_strip:"+no_stripping_default_current+" no_orgasm:"+no_orgasm_default_current+" speaking_modifier:"+speaking_modifiers_default_current)
    if setting_name != "default"
        Trace("LoadSetting"," no_stripping:"+no_stripping_json+" no_orgasm:"+no_orgasm_json\
            +" tags:["+tags_string+"] suppress:["+tags_suppress_string+"]"+" speaking_modifiers:["+speaking_modifiers_json+"]")
    endif 
    DbgEnd("LoadSetting")
EndFunction 

; SexLab ValidateActor codes (P+ SexLabFramework.ValidateActor doc; 1.6x sslActorLibrary uses the same
; numbers, with -11 also for "not supported for animation" and -19 for a creature without animations).
String Function ValidateActorReason(int code)
    if code == -1
        return "no actor"
    elseif code == -2
        return "race disabled in SexLab"
    elseif code == -10
        return "already in a SexLab animation"
    elseif code == -11
        return "forbidden from or not supported for SexLab animations"
    elseif code == -12
        return "3D not loaded"
    elseif code == -13
        return "dead"
    elseif code == -14
        return "disabled"
    elseif code == -15
        return "flying"
    elseif code == -16
        return "mounted"
    elseif code == -17
        return "creature animations disabled"
    elseif code == -18
        return "creature not supported"
    elseif code == -19
        return "no animations for this creature"
    endif
    return "code "+code
EndFunction

; Clear sticky SexLab ForbiddenFaction, then ValidateActor. Call before UI and before NewThread.
bool Function EnsureSexLabActorsValid()
    DbgEnter("EnsureSexLabActorsValid")
    if sexlab == None
        Trace("EnsureSexLabActorsValid", "sexlab is None")
        DbgReturn("EnsureSexLabActorsValid", "False")
        return False
    endif
    if !actors || num_actors < 1
        Trace("EnsureSexLabActorsValid", "no actors")
        DbgReturn("EnsureSexLabActorsValid", "False")
        return False
    endif
    int i = 0
    while i < num_actors
        Actor akActor = actors[i]
        if akActor == None
            Trace("EnsureSexLabActorsValid", "actors["+i+"] is None")
            DbgReturn("EnsureSexLabActorsValid", "False")
            return False
        endif
        if sexlab.IsForbidden(akActor)
            Trace("EnsureSexLabActorsValid", GetDisplayName(akActor)+" was forbidden, AllowActor")
            sexlab.AllowActor(akActor)
        endif
        EnsureFutaSex(sexlab, akActor)
        int code = sexlab.ValidateActor(akActor)
        ; Dead actors can join scenes: IsDeadAllowed is only true on P+ or with the SexLab 1.66 corpse patch.
        if code == -13 && akActor.IsDead() && SkyrimNet_SexLab_WebUI.IsDeadAllowed()
            Trace("EnsureSexLabActorsValid", GetDisplayName(akActor)+" is dead, allowed by Dead actors can join scenes")
            code = 0
        endif
        if code < 0
            Trace("EnsureSexLabActorsValid", GetDisplayName(akActor)+" ValidateActor:"+code+" ("+ValidateActorReason(code)+")")
            Debug.Notification("SexLab: "+GetDisplayName(akActor)+" can't join - "+ValidateActorReason(code))
            DbgReturn("EnsureSexLabActorsValid", "False")
            return False
        endif
        i += 1
    endwhile
    DbgReturn("EnsureSexLabActorsValid", "True")
    return True
EndFunction

; -------------------------------------------------------------------------------------
; Actor LOck
; -------------------------------------------------------------------------------------

bool Function LockAllActorLock() 
    DbgEnter("LockAllActorLock")
    if !actors
        DbgReturn("LockAllActorLock", "False")
        return False
    endif 
    int i = 0 
    while i < num_actors && LockActorLock(actors[i]) 
        i += 1 
    endwhile 

    if i < num_actors 
        UnlockAllActorLock()
        DbgReturn("LockAllActorLock", "False")
        return False 
    endif 
    DbgReturn("LockAllActorLock", "True")
    return True 
EndFunction 

Function UnLockAllActorLock() 
    DbgEnter("UnLockAllActorLock")
    if !actors 
        DbgReturn("UnLockAllActorLock", "void")
        return 
    endif 
    int i = 0
    while i < num_actors
        UnlockActorLock(actors[i]) 
        i += 1 
    endwhile 
    DbgEnd("UnLockAllActorLock")
EndFunction 

Bool Function IsActorLocked(Actor akActor) 
    DbgEnter("IsActorLocked", "akActor:"+GetDisplayName(akActor))
    DbgReturn("IsActorLocked", "SkyrimNet_SexLab_Locker.IsLocked(akActor)")
    return SkyrimNet_SexLab_Locker.IsLocked(akActor)
EndFunction 

bool Function LockActorLock(Actor akActor) 
    DbgEnter("LockActorLock", "akActor:"+GetDisplayName(akActor))
    if akActor == None 
        Trace("LockActorLock","akActor is None")
        return false
    endif

    ; C++ ActorLocker rejects dead/combat/already locked/SexLab faction/OStim.
    if !SkyrimNet_SexLab_Locker.Lock(akActor)
        Trace("LockActorLock", GetDisplayName(akActor)+" is not lockable")
        return false
    endif

    ; SexLab's own authority (covers the window before AnimatingFaction is applied).
    if sexlab.IsActorActive(akActor)
        Trace("LockActorLock", GetDisplayName(akActor)+" SexLab animation")
        UnlockActorLock(akActor)
        return false 
    endif

    if OstimActorCountFaction != None && akActor.IsInFaction(OStimActorCountFaction)
        Trace("LockActorLock", GetDisplayName(akActor)+" OStim animation")
        UnlockActorLock(akActor)
        return false
    endif

    ; A thread can still hold the actor without the faction (see Manager.EndSceneForActor): end it so the
    ; actor is not in two scenes.
    if manager != None && manager.EndSceneForActor(akActor)
        Trace("LockActorLock", GetDisplayName(akActor)+" left an old scene")
    endif
    Trace("LockActorLock", GetDisplayName(akActor)+" is locked")
    DbgReturn("LockActorLock", "True")
    return true 
EndFunction 

Function UnlockActorLock(Actor akActor) 
    DbgEnter("UnlockActorLock", "akActor:"+GetDisplayName(akActor))
    SkyrimNet_SexLab_Locker.Unlock(akActor)
    DbgEnd("UnlockActorLock")
EndFunction

;---------------------------------------------------------------------------------------------------------------------
;---------------------------------------------------------------------------------------------------------------------

String Function BuildYesNoQuestion()
    Actor player = Game.GetPlayer() 
    String player_name = player.GetDisplayName()
    String question = ""
    pending_rejection = ""
    String intent_method = intent
    ; Skip "by method" when method duplicates intent (e.g. cuddling by cuddling).
    if method != "" && method != intent
        intent_method += " by "+method
    endif
    String requester = ""
    if speaker != None && speaker != player
        requester = speaker.GetDisplayName()
    endif
    if num_victims == 0
        int[] player_mask = Utility.CreateIntArray(num_actors, 1)
        int i = 0
        while i < num_actors
            if actors[i] == player
                player_mask[i] = 0
            endif 
            i += 1
        endwhile
        String names = JoinActorsMasked(actors, player_mask, num_actors)
        question = "Would you like to start "+intent_method+" with "+names+"?"
        pending_rejection = player_name+" refuses to start "+intent_method+" with "+names+"."
        if requester == ""
            requester = names
        endif
    else
        if player_is_victim
            question = "Will you allow "+assailant_names+" to start "+intent_method+" with you?"
            pending_rejection = player_name+" prevents "+assailant_names+" from starting "+intent_method+" with them."
            if requester == ""
                requester = assailant_names
            endif
        else
            question = "Would you like to start "+intent_method+" "+victim_names+"?"
            pending_rejection = player_name+" refuses to start "+intent_method+" "+victim_names+"."
            if requester == ""
                requester = victim_names
            endif
        endif
    endif
    pending_reject_prefix = player_name+" rejects "+requester+"'s request for "+intent_method+", because "
    return question
EndFunction

Function ContinueAfterYesNo(int button)
    DbgEnter("ContinueAfterYesNo", "button:"+button)
    start_scene_pending = false
    if button == BUTTON_NO || button == BUTTON_NO_SILENT
        if button == BUTTON_NO && pending_rejection != ""
            DirectNarration(pending_rejection, Game.GetPlayer(), actors[0])
        endif
        Release()
        DbgEnd("ContinueAfterYesNo")
        return
    endif
    ; Yes opens the selector when sexlab.tags.player_mode allows it. Otherwise resolves from tags.
    if button == BUTTON_YES
        bool open_selector = PlayerSelectorOn(num_victims)
        if open_selector && TryOpenSceneCreatorMenu()
            DbgEnd("ContinueAfterYesNo")
            return
        endif
        if open_selector
            Trace("ContinueAfterYesNo", "SceneCreator already opened, resolving from tags")
        endif
        ; No SceneCreator_Open follows on this path: drop the "Opening Scene Creator..." placeholder.
        SkyrimNet_SexLab_WebUI.WebUI_CloseYesNoIfSolo()
        sslBaseAnimation[] animationsFallback = ResolveAnimationsFromTags()
        SkyrimNet_SexLab_Scene sl_scene_fb = FinishStartScene(animationsFallback)
        if sl_scene_fb == None
            Trace("ContinueAfterYesNo", "FinishStartScene returned None after gated open")
        endif
        DbgEnd("ContinueAfterYesNo")
        return
    endif
    sslBaseAnimation[] animations = ResolveAnimationsFromTags()
    SkyrimNet_SexLab_Scene sl_scene = FinishStartScene(animations)
    if sl_scene == None
        Trace("ContinueAfterYesNo", "FinishStartScene returned None")
    endif
    DbgEnd("ContinueAfterYesNo")
EndFunction

; Gating dialogue "No, explain": narrate the player's reason and release without starting a scene.
Function RejectWithReason(String reason)
    DbgEnter("RejectWithReason", "reason:"+reason)
    start_scene_pending = false
    String text = pending_reject_prefix + reason
    int len = StringUtil.GetLength(reason)
    String last = ""
    if len > 0
        last = StringUtil.Substring(reason, len - 1, 1)
    endif
    if last != "." && last != "!" && last != "?"
        text += "."
    endif
    if pending_reject_prefix != ""
        DirectNarration(text, Game.GetPlayer(), actors[0])
    endif
    Release()
    DbgEnd("RejectWithReason")
EndFunction

Function ContinueAfterSceneCreator(String json)
    DbgEnter("ContinueAfterSceneCreator")
    start_scene_pending = false
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        Release()
        DbgEnd("ContinueAfterSceneCreator")
        return
    endif
    String ui_action = JMap.getStr(obj, "_action", "cancel")
    ; Only Start starts the scene: Escape (cancel) and Close are the player cancelling, asked or not.
    if ui_action != "start"
        JValue.release(obj)
        Trace("ContinueAfterSceneCreator", ui_action+": cancelled")
        Release()
        DbgEnd("ContinueAfterSceneCreator")
        return
    endif
    ApplyWebUIState(obj)
    JValue.release(obj)
    sslBaseAnimation[] animations = ResolveAnimationsFromUI()
    SkyrimNet_SexLab_Scene sl_scene = FinishStartScene(animations)
    if sl_scene == None
        Trace("ContinueAfterSceneCreator", "FinishStartScene returned None")
    endif
    DbgEnd("ContinueAfterSceneCreator")
EndFunction

; Builds the creator state as a JC handle (caller serializes or embeds it).
; The start's clean: both actors in this cast and a part, else none.
Function Clean_Set(Actor giver, Actor receiver, String part, String kind = "clean")
    clean_giver = None
    clean_receiver = None
    clean_part = ""
    clean_kind = "clean"
    if part == "pussy"
        part = "pussy"
    elseif part == "cock"
        part = "cock"
    endif
    if giver == None || receiver == None || giver == receiver || (part != "cock" && part != "pussy")
        return
    endif
    int gi = actors.Find(giver)
    int ri = actors.Find(receiver)
    if gi < 0 || ri < 0 || gi >= num_actors || ri >= num_actors
        return
    endif
    clean_giver = giver
    clean_receiver = receiver
    clean_part = part
    if kind == "prepare"
        clean_kind = "prepare"
    endif
    Trace("Clean_Set", clean_kind+": "+GetDisplayName(giver)+" -> "+GetDisplayName(receiver)+" "+part)
EndFunction

int Function BuildWebUIObject()
    int obj = JMap.object()
    JMap.setStr(obj, "_mode", "creator")
    JMap.setStr(obj, "_connection", "new")
    JMap.setInt(obj, "_creator_sid", sid)
    JMap.setStr(obj, "_intent", intent)
    JMap.setStr(obj, "_style", style)
    JMap.setStr(obj, "_method", method)
    JMap.setStr(obj, "_event_hook", event_hook)
    JMap.setInt(obj, "_num_actors", num_actors)
    int pos_arr = JArray.object()
    int i = 0
    while i < num_actors
        int po = JMap.object()
        JMap.setStr(po, "_name", actors[i].GetDisplayName())
        JMap.setStr(po, "_uuid", UuidToDecimalString(SkyrimNetApi.GetEntityUUID(actors[i])))
        JMap.setInt(po, "_form_id", actors[i].GetFormID())
        JMap.setInt(po, "_dressed", no_stripping_mask[i])
        JMap.setInt(po, "_no_orgasm", no_orgasm_mask[i])
        JMap.setInt(po, "_victim", victim_mask[i])
        JMap.setInt(po, "_dead", actors[i].IsDead() as int)
        JMap.setStr(po, "_speaking", speaking_modifiers[i])
        JMap.setInt(po, "_gender", CastGender(sexlab, actors[i]))
        JMap.setInt(po, "_intersex", IsIntersex(sexlab, actors[i]) as int)
        JMap.setStr(po, "_race_key", GetRaceKeyForActor(sexlab, actors[i]))
        JMap.setStr(po, "_race_keys", GetRaceKeysForActor(sexlab, actors[i]))
        JArray.addObj(pos_arr, po)
        i += 1
    endwhile
    JMap.setObj(obj, "_positions", pos_arr)
    JMap.setInt(obj, "_position_override", position_override as int)
    ; The Scene Creator's clean word starts on (index.html sceneCleanFromState).
    if clean_giver != None && clean_receiver != None && clean_part != ""
        int clean_obj = JMap.object()
        JMap.setInt(clean_obj, "_giver", clean_giver.GetFormID())
        JMap.setInt(clean_obj, "_receiver", clean_receiver.GetFormID())
        JMap.setStr(clean_obj, "_part", clean_part)
        JMap.setStr(clean_obj, "_kind", clean_kind)
        JMap.setObj(obj, "_clean", clean_obj)
    endif
    JMap.setStr(obj, "_tags", JoinStrings(tags, num_tags))
    JMap.setStr(obj, "_tags_suppress", JoinStrings(tags_suppress, num_tags_suppress))
    JMap.setStr(obj, "_synonyms", synonyms_mode)
    JMap.setStr(obj, "_scene_setting", scene_setting_name)
    String[] presets = manager.GetSceneSettings()
    int preset_arr = JArray.object()
    i = 0
    while i < presets.length
        JArray.addStr(preset_arr, presets[i])
        i += 1
    endwhile
    JMap.setObj(obj, "_scene_presets", preset_arr)
    if manager.group_info > 0
        int group_tags = JMap.getObj(manager.group_info, "group_tags", 0)
        if group_tags > 0
            JMap.setObj(obj, "_group_tags", group_tags)
        endif
        int groups = JMap.getObj(manager.group_info, "groups", 0)
        if groups > 0
            JMap.setObj(obj, "_group_order", groups)
        endif
    endif
    return obj
EndFunction

String Function BuildWebUIState()
    int obj = BuildWebUIObject()
    String json = ObjectToLowerCaseKeyJson(obj)
    JValue.release(obj)
    return json
EndFunction

Function ApplyWebUIState(int obj)
    if obj == 0
        return
    endif
    if JMap.hasKey(obj, "_style")
        SetStyle(JMap.getStr(obj, "_style", style))
    endif
    if JMap.hasKey(obj, "_intent")
        intent = JMap.getStr(obj, "_intent", intent)
    endif
    if JMap.hasKey(obj, "_tags")
        String[] parts = StringUtil.Split(JMap.getStr(obj, "_tags", ""), ",")
        if !parts
            parts = Utility.CreateStringArray(0)
        endif
        num_tags = parts.length
        tags = EnsureStringsLargeEnough(tags, num_tags)
        int ti = 0
        while ti < num_tags
            tags[ti] = RemapTag(parts[ti])
            ti += 1
        endwhile
    endif
    if JMap.hasKey(obj, "_tags_suppress")
        String[] parts = StringUtil.Split(JMap.getStr(obj, "_tags_suppress", ""), ",")
        if !parts
            parts = Utility.CreateStringArray(0)
        endif
        num_tags_suppress = parts.length
        tags_suppress = EnsureStringsLargeEnough(tags_suppress, num_tags_suppress)
        int ti = 0
        while ti < num_tags_suppress
            tags_suppress[ti] = parts[ti]
            ti += 1
        endwhile
    endif
    if JMap.hasKey(obj, "_synonyms")
        synonyms_mode = JMap.getStr(obj, "_synonyms", "broad")
    endif
    ; The clean word (index.html): an empty object turns a pending clean off.
    if JMap.hasKey(obj, "_clean")
        int clean_obj = JMap.getObj(obj, "_clean")
        Actor cg = None
        Actor cr = None
        String cp = ""
        String ck = "clean"
        if clean_obj
            cg = Game.GetFormEx(JMap.getInt(clean_obj, "_giver", 0)) as Actor
            cr = Game.GetFormEx(JMap.getInt(clean_obj, "_receiver", 0)) as Actor
            cp = JMap.getStr(clean_obj, "_part", "")
            ck = JMap.getStr(clean_obj, "_kind", "clean")
        endif
        if cg == None && clean_from_action && clean_part != "" && JMap.getInt(obj, "_clean_off", 0) == 0
            Trace("ApplyWebUIState", "empty _clean kept: the action's clean stands")
        else
            Clean_Set(cg, cr, cp, ck)
            clean_from_action = false
        endif
    endif
    if JMap.hasKey(obj, "_scene_setting")
        ReadSettingFlags(JMap.getStr(obj, "_scene_setting", ""))
    endif
    if JMap.hasKey(obj, "_position_override")
        position_override = JMap.getInt(obj, "_position_override", 1) != 0
    endif
    if JMap.hasKey(obj, "_positions")
        int pos_arr = JMap.getObj(obj, "_positions")
        int count = JArray.count(pos_arr)
        Actor[] resolved = PapyrusUtil.ActorArray(count)
        int[] new_dressed = Utility.CreateIntArray(count)
        int[] new_no_orgasm = Utility.CreateIntArray(count)
        int[] new_victim = Utility.CreateIntArray(count)
        String[] new_speaking = Utility.CreateStringArray(count)
        int valid = 0
        int i = 0
        while i < count
            int po = JArray.getObj(pos_arr, i)
            Actor ak = None
            if po > 0
                int form_id = JMap.getInt(po, "_form_id", 0)
                if form_id != 0
                    ak = Game.GetFormEx(form_id) as Actor
                endif
                if ak == None
                    String uuid_dec = JMap.getStr(po, "_uuid", "")
                    ; Match against current actors by decimal UUID
                    int j = 0
                    while j < num_actors && ak == None
                        if actors[j] != None
                            String cur = UuidToDecimalString(SkyrimNetApi.GetEntityUUID(actors[j]))
                            if cur != "" && cur == uuid_dec
                                ak = actors[j]
                            endif
                        endif
                        j += 1
                    endwhile
                endif
                if ak == None
                    String uuid_raw = JMap.getStr(po, "_uuid", "")
                    if uuid_raw != ""
                        ak = SkyrimNetApi.GetActorByUUID(uuid_raw)
                    endif
                endif
            endif
            if ak != None
                resolved[valid] = ak
                if po > 0
                    new_dressed[valid] = JMap.getInt(po, "_dressed", no_stripping_default_current)
                    new_no_orgasm[valid] = JMap.getInt(po, "_no_orgasm", no_orgasm_default_current)
                    new_victim[valid] = JMap.getInt(po, "_victim", 0)
                    new_speaking[valid] = JMap.getStr(po, "_speaking", speaking_modifiers_default_current)
                else
                    new_dressed[valid] = no_stripping_default_current
                    new_no_orgasm[valid] = no_orgasm_default_current
                    new_victim[valid] = 0
                    new_speaking[valid] = speaking_modifiers_default_current
                endif
                valid += 1
            else
                Trace("ApplyWebUIState", "missing actor at index:"+i+" form_id:"+JMap.getInt(po, "_form_id", 0), True)
            endif
            i += 1
        endwhile
        EnsureActorsArraysLargeEnough(valid)
        num_actors = valid
        i = 0
        while i < valid
            actors[i] = resolved[i]
            no_stripping_mask[i] = new_dressed[i]
            no_orgasm_mask[i] = new_no_orgasm[i]
            victim_mask[i] = new_victim[i]
            speaking_modifiers[i] = new_speaking[i]
            i += 1
        endwhile
        ; Do not SetNames() here -- it calls SetMasks(), which would recompute victim_mask from
        ; the stale victims[] array and clobber the value just committed above from the WebUI.
        ; RebuildVictimsFromMask() below refreshes the same name strings without that side effect.
    endif
    if JMap.hasKey(obj, "_event_hook")
        String hook = JMap.getStr(obj, "_event_hook", "")
        if hook != ""
            event_hook = hook
        endif
    endif
    if JMap.hasKey(obj, "_selected_registries")
        int reg_arr = JMap.getObj(obj, "_selected_registries")
        num_pending_registries = JArray.count(reg_arr)
        pending_registries = EnsureStringsLargeEnough(pending_registries, num_pending_registries)
        int i = 0
        while i < num_pending_registries
            pending_registries[i] = JArray.getStr(reg_arr, i, "")
            i += 1
        endwhile
    else
        num_pending_registries = 0
    endif
    ; _selected_registries is the Scene Creator chain, in play order; _chain_intents its rows' intents.
    if JMap.hasKey(obj, "_chain_intents")
        if pending_chain_intents != 0
            pending_chain_intents = JValue.release(pending_chain_intents)
        endif
        pending_chain_intents = JValue.retain(JMap.getObj(obj, "_chain_intents"))
    endif
    pending_last_stage = JMap.getStr(obj, "_last_stage", "npc")
    ; Rebuild victims from V column — do not SetNames/SetMasks (would wipe UI mask).
    RebuildVictimsFromMask()
    ; WebUI initiator pulldown -> speaker (Scene.initiator, "X initiates: ..."); must be in the cast.
    int initiator_form_id = JMap.getInt(obj, "_initiator_form_id", 0)
    if initiator_form_id != 0
        Actor initiator_actor = Game.GetFormEx(initiator_form_id) as Actor
        if initiator_actor != None && actors.Find(initiator_actor) >= 0 && actors.Find(initiator_actor) < num_actors
            speaker = initiator_actor
            Trace("ApplyWebUIState", "initiator:"+initiator_actor.GetDisplayName())
        endif
    endif
EndFunction

; Scene setting chosen in the WebUI without reloading its arrays: only the C++ filter flags.
Function ReadSettingFlags(String setting_name)
    scene_setting_name = ""
    setting_strict = false
    setting_has_filter = false
    if setting_name == "" || setting_name == "default"
        return
    endif
    String filename = manager.GetSceneSettingFilename(setting_name)
    if !MiscUtil.FileExists(filename)
        Trace("ReadSettingFlags", filename+" doesn't exist")
        return
    endif
    int setting_id = JValue.readFromFile(filename)
    if setting_id < 1
        Trace("ReadSettingFlags", filename+" couldn't be parsed")
        return
    endif
    scene_setting_name = setting_name
    setting_strict = JMap.getInt(setting_id, "strict") != 0
    setting_has_filter = JMap.HasKey(setting_id, "tags_any") || JMap.HasKey(setting_id, "tags_prefer") || JMap.HasKey(setting_id, "exclude_settings")
    JValue.release(setting_id)
    Trace("ReadSettingFlags", setting_name+" strict:"+setting_strict+" has_filter:"+setting_has_filter)
EndFunction

Function LoadPresetFromWebUI(String setting_name)
    DbgEnter("LoadPresetFromWebUI", "name:"+setting_name)
    if setting_name != ""
        LoadSetting(setting_name)
        SetNames()
    endif
    SkyrimNet_SexLab_WebUI.SceneCreator_Open(BuildWebUIState())
    DbgEnd("LoadPresetFromWebUI")
EndFunction

Function SavePresetFromWebUI(String json)
    DbgEnter("SavePresetFromWebUI")
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        DbgEnd("SavePresetFromWebUI")
        return
    endif
    ApplyWebUIState(obj)
    String setting_name = JMap.getStr(obj, "_scene_preset", "")
    JValue.release(obj)
    if setting_name == ""
        Trace("SavePresetFromWebUI", "empty preset name", True)
        DbgEnd("SavePresetFromWebUI")
        return
    endif
    SaveSetting(setting_name)
    SkyrimNet_SexLab_WebUI.SceneCreator_Open(BuildWebUIState())
    DbgEnd("SavePresetFromWebUI")
EndFunction

Function SaveSetting(String setting_name)
    if setting_name == ""
        Trace("SaveSetting", "setting_name is '', aborting")
        return
    endif
    String filename = manager.GetSceneSettingFilename(setting_name)
    int setting_id = JMap.object()
    if style != "" && style != "normally"
        JMap.setStr(setting_id, "style", style)
    endif
    if method != ""
        JMap.setStr(setting_id, "method", method)
    endif
    ; Preserve plugin hook so reloads keep SetHook wiring.
    if event_hook != ""
        JMap.setStr(setting_id, "event_hook", event_hook)
    endif
    if num_tags > 0
        JMap.setStr(setting_id, "tags", JoinStrings(tags, num_tags))
    endif
    if num_tags_suppress > 0
        JMap.setStr(setting_id, "tags_suppress", JoinStrings(tags_suppress, num_tags_suppress))
    endif
    int no_strip_arr = JArray.objectWithSize(num_actors)
    int no_org_arr = JArray.objectWithSize(num_actors)
    int speak_arr = JArray.objectWithSize(num_actors)
    int i = 0
    while i < num_actors
        JArray.setInt(no_strip_arr, i, no_stripping_mask[i])
        JArray.setInt(no_org_arr, i, no_orgasm_mask[i])
        JArray.setStr(speak_arr, i, speaking_modifiers[i])
        i += 1
    endwhile
    JMap.setObj(setting_id, "no_stripping", no_strip_arr)
    JMap.setObj(setting_id, "no_orgasm", no_org_arr)
    JMap.setObj(setting_id, "speaking_modifiers", speak_arr)
    int victim_arr = JArray.objectWithSize(num_actors)
    i = 0
    while i < num_actors
        JArray.setInt(victim_arr, i, victim_mask[i])
        i += 1
    endwhile
    JMap.setObj(setting_id, "victim", victim_arr)
    JValue.writeToFile(setting_id, filename)
    JValue.release(setting_id)
    Trace("SaveSetting", "wrote "+filename)
EndFunction

sslBaseAnimation[] Function ResolveAnimationsFromUI()
    if num_pending_registries <= 0
        return ResolveAnimationsFromTags()
    endif
    sslBaseAnimation[] animations = sslUtility.EmptyAnimationArray()
    int i = 0
    while i < num_pending_registries
        String reg = pending_registries[i]
        sslBaseAnimation anim = ResolveAnimation(sexlab, reg)
        if anim != None
            animations = sslUtility.PushAnimation(anim, animations)
            ; A chain plays in order from its first animation (Scene.LastStage_ChainNext moves on). Given them all,
            ; SexLab picked one at random (2026-11-15 log: clean, vaginal, clean started on the last clean, so the
            ; chain had no next).
            if num_pending_registries > 1
                Trace("ResolveAnimationsFromUI", "chain of "+num_pending_registries+": starts with "+reg)
                return animations
            endif
        endif
        i += 1
    endwhile
    if !animations || animations.length == 0
        Trace("ResolveAnimationsFromUI", "no registries resolved — using tag lookup")
        return ResolveAnimationsFromTags()
    endif
    return animations
EndFunction

; No tags/suppress → manager.empty (SexLab picks). Otherwise AnimDB lookup with peel.
sslBaseAnimation[] Function ResolveAnimationsFromTags()
    sslBaseAnimation[] femdom_anims = TryFemdomFirst()
    if HasAnimList(femdom_anims)
        return femdom_anims
    endif
    if num_tags == 0 && num_tags_suppress == 0 && !setting_has_filter
        Trace("ResolveAnimationsFromTags", "no tags; SexLab picks")
        return manager.empty
    endif
    return SelectAnimationsFromAnimDb()
EndFunction

; Women force a man (every non-victim female, every victim male): try femdom first, like the Animation Selector
; (index.html scApplyFemdomDefault). SexLab gender 0 = male, 1 = female; creatures (2+) never match.
bool Function WantsFemdom()
    if num_victims <= 0 || num_victims >= num_actors
        return false
    endif
    int i = 0
    while i < num_actors
        if actors[i] == None
            return false
        endif
        int g = CastGender(sexlab, actors[i])
        if victim_mask[i] != 0
            if g != 0
                return false
            endif
        elseif g != 1
            return false
        endif
        i += 1
    endwhile
    return true
EndFunction

; Default pick (no selector): the full tags plus femdom. A hit keeps femdom in tags (later stage switches use it);
; no match drops it again and returns manager.empty, so the caller picks as before.
sslBaseAnimation[] Function TryFemdomFirst()
    if !WantsFemdom()
        return manager.empty
    endif
    int i = 0
    while i < num_tags
        if tags[i] == "femdom"
            return manager.empty
        endif
        i += 1
    endwhile
    ; Restore the saved count on a miss (not num_tags -= 1): AddTag may skip or remap the tag.
    int saved_tags = num_tags
    AddTag("femdom")
    sslBaseAnimation[] found = QuerySexLabAnimsFromAnimDb(num_tags, num_tags_suppress)
    if HasAnimList(found)
        Trace("TryFemdomFirst", "femdom first: "+found.length)
        return found
    endif
    num_tags = saved_tags
    Trace("TryFemdomFirst", "femdom first: no match, dropped")
    return manager.empty
EndFunction

; sexlab.start.ask_player: "always" (default), "never for rape" (skip when there is a victim), "never".
; Unknown values ask.
bool Function SkipAskPlayer()
    String mode = SkyrimNetApi.GetConfigString("Plugin_SkyrimNet_SexLab", "sexlab.start.ask_player", "always")
    bool skip = mode == "never" || (mode == "never for rape" && num_victims > 0)
    if skip
        Trace("SelectAnimations", "ask_player:"+mode+" victims:"+num_victims+" skipping YesNo")
    endif
    return skip
EndFunction

; sexlab.tags.player_mode: "always" (default), "never for rape" (closed when there is a victim), "never".
; Unset falls back to the pre-0.37.7 bool sexlab.tags.player (true = always, false = never). Unknown values open.
bool Function PlayerSelectorOn(int victims) global
    String mode = SkyrimNetApi.GetConfigString("Plugin_SkyrimNet_SexLab", "sexlab.tags.player_mode", "")
    if mode == ""
        return SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tags.player", true)
    endif
    if mode == "never"
        return false
    endif
    return !(mode == "never for rape" && victims > 0)
EndFunction

; Allows the user to choose to accept the sex act chosen by the LLM.
int function YesNoDialog()
    String question = BuildYesNoQuestion()
    Trace("YesNoDialog","intent:"+intent+" num_victims:"+num_victims)
    SkyrimNet_SexLab_WebUI.YesNo_Open(question, sid)
    return -1
EndFunction

; ------------------------------------------------------------------------
; Animations 
; ------------------------------------------------------------------------

sslBaseAnimation[] Function SelectAnimations()
    DbgEnter("SelectAnimations")
    RemapAllTags()
    if num_victims > 0
        Trace("SelectAnimations"," assailants:"+assailant_names+" victims:"+victim_names)
    else 
        Trace("SelectAnimations"," actors:"+actor_names)
    endif 
    int button = BUTTON_YES_RANDOM
    if has_player
        ; TargetMenu Start, selector off: SkipSceneCreatorOnce → scene_creator_menu_called (random).
        if scene_creator_menu_called
            Trace("SelectAnimations", "SkipSceneCreator: skipping YesNo, treating as Yes/Random")
        elseif force_open_selector && !PlayerSelectorOn(num_victims)
            ; TargetMenu Start armed the selector (C++ cannot see victims); player_mode "never for rape" closes it.
            force_open_selector = false
            Trace("SelectAnimations", "player_mode closes the selector for victims:"+num_victims+", treating as Yes/Random")
        elseif force_open_selector
            force_open_selector = false
            TryOpenSceneCreatorMenu()
            DbgReturn("SelectAnimations", "ui_pending")
            return manager.ui_pending
        elseif SkipAskPlayer()
            ; Same as the Yes button (ContinueAfterYesNo BUTTON_YES), without the question.
            if PlayerSelectorOn(num_victims) && TryOpenSceneCreatorMenu()
                DbgReturn("SelectAnimations", "ui_pending")
                return manager.ui_pending
            endif
            ; Selector off: button stays BUTTON_YES_RANDOM and resolves from tags below.
        else
            button = YesNoDialog()
            if button == -1
                DbgReturn("SelectAnimations", "ui_pending")
                return manager.ui_pending
            endif
            if button == BUTTON_NO || button == BUTTON_NO_SILENT
                DbgReturn("SelectAnimations", "cancel")
                return manager.cancel 
            endif 
        endif
    elseif SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tags.nonplayer", false)
        if TryOpenSceneCreatorMenu()
            DbgReturn("SelectAnimations", "ui_pending")
            return manager.ui_pending
        endif
        Trace("SelectAnimations", "SceneCreator already opened for nonplayer; falling through")
    endif  

    sslBaseAnimation[] animations = manager.empty
    if button != BUTTON_YES_RANDOM
        if (has_player && PlayerSelectorOn(num_victims)) || (SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tags.nonplayer", false) && !has_player)
            animations = SelectAnimationsDialog()
            if animations == manager.cancel
                DbgReturn("SelectAnimations", "cancel")
                return manager.cancel
            endif
        endif 
    endif

    ; YES without tag editor, YES_RANDOM, or dialog returned empty:
    ; look up by tags only when the caller actually supplied tags.
    ; Empty tags must not return every N-actor anim: on P+ that list becomes
    ; GetPlayingScenes() and enjoyment-wait hops forever.
    if animations == manager.empty || !animations || animations.length == 0
        animations = TryFemdomFirst()
    endif
    if animations == manager.empty || !animations || animations.length == 0
        if num_tags == 0 && num_tags_suppress == 0 && !setting_has_filter
            Trace("SelectAnimations", "no tags; SexLab picks")
            DbgReturn("SelectAnimations", "manager.empty")
            return manager.empty
        endif
        DbgMsg("SelectAnimations", "AnimDB lookup actors="+num_actors+" tags="+JoinStrings(tags, num_tags)+" suppress="+JoinStrings(tags_suppress, num_tags_suppress)+" synonyms="+synonyms_mode)
        animations = SelectAnimationsFromAnimDb()
    endif

    ; empty = no forced list; StartScene skips SetAnimations and SexLab randomly selects
    ; unless tags/suppress are set (FinishStartScene aborts instead).
    if animations == manager.empty || !animations || animations.length == 0
        if num_tags > 0 || num_tags_suppress > 0 || setting_has_filter
            Trace("SelectAnimations", "no animations matching tags/suppress", True)
        endif
        DbgReturn("SelectAnimations", "manager.empty")
        return manager.empty
    endif
    if IsSexLabPPlus() && animations.length > 1
        int n = animations.length
        animations = PickOneAnimation(animations)
        Trace("SelectAnimations", "P+ playing set capped to 1 of "+n)
    endif
    DbgReturn("SelectAnimations", "animations")
    return animations  
EndFunction

; True only for a real resolved list. manager.empty is length-2 sentinel — never use length alone.
bool Function HasAnimList(sslBaseAnimation[] anims)
    return anims && anims != manager.empty && anims != manager.cancel && anims.length > 0
EndFunction

; All tag-based animation selection goes through AnimDB (never SexLab.GetAnimationsByTags), so
; synonym clusters (synonyms_mode) apply. filterBy=none peel (query-time; does not mutate tags[] / tags_suppress[]):
; 1) gender/position off — full must + full suppress
; 2) peel must tags other than first (keep tags[0]), full suppress
; 3) peel suppress end→front (must = tags[0] if any)
; 4) drop front must-tag (empty must; suppress already walked — skip if unconstrained)
sslBaseAnimation[] Function SelectAnimationsFromAnimDb()
    DbgEnter("SelectAnimationsFromAnimDb")
    int mustMax = num_tags
    int suppressMax = num_tags_suppress
    if mustMax <= 0 && suppressMax <= 0 && !setting_has_filter
        DbgReturn("SelectAnimationsFromAnimDb", "no tags")
        return manager.empty
    endif

    ; Step 1: full must + full suppress, no gender/position
    Trace("SelectAnimationsFromAnimDb", "step1 full must="+mustMax+" suppress="+suppressMax)
    sslBaseAnimation[] found = QuerySexLabAnimsFromAnimDb(mustMax, suppressMax)
    if HasAnimList(found)
        DbgReturn("SelectAnimationsFromAnimDb", "step1 count="+found.length)
        return found
    endif

    ; Step 2: peel secondary must-tags (tail→front), keep tags[0], full suppress
    int m = mustMax - 1
    while m >= 1
        Trace("SelectAnimationsFromAnimDb", "step2 must="+m+" suppress="+suppressMax)
        found = QuerySexLabAnimsFromAnimDb(m, suppressMax)
        if HasAnimList(found)
            DbgReturn("SelectAnimationsFromAnimDb", "step2 count="+found.length)
            return found
        endif
        m -= 1
    endwhile

    ; Step 3: peel suppress end→front; must = {tags[0]} if present else empty
    int mustKeep = 0
    if mustMax > 0
        mustKeep = 1
    endif
    ; A strict setting never drops its suppress tags.
    int s = suppressMax - 1
    if setting_strict
        Trace("SelectAnimationsFromAnimDb", "step3 skipped: setting "+scene_setting_name+" is strict")
        s = -1
    endif
    while s >= 0
        Trace("SelectAnimationsFromAnimDb", "step3 must="+mustKeep+" suppress="+s)
        found = QuerySexLabAnimsFromAnimDb(mustKeep, s)
        if HasAnimList(found)
            DbgReturn("SelectAnimationsFromAnimDb", "step3 count="+found.length)
            return found
        endif
        s -= 1
    endwhile

    ; Step 4: drop front must-tag; keep full suppress if any (unconstrained skipped).
    ; The setting's tags_any / exclude_settings still apply, so that is not unconstrained either.
    if mustMax > 0 && (suppressMax > 0 || setting_has_filter)
        Trace("SelectAnimationsFromAnimDb", "step4 must=0 suppress="+suppressMax)
        found = QuerySexLabAnimsFromAnimDb(0, suppressMax)
        if HasAnimList(found)
            DbgReturn("SelectAnimationsFromAnimDb", "step4 count="+found.length)
            return found
        endif
    elseif mustMax > 0
        Trace("SelectAnimationsFromAnimDb", "step4 drop front tag; no suppress left — unconstrained skipped")
    endif
    DbgReturn("SelectAnimationsFromAnimDb", "empty")
    return manager.empty
EndFunction

; mustCount / suppressCount = prefix lengths of tags[] / tags_suppress[] (0 = omit that list).
sslBaseAnimation[] Function QuerySexLabAnimsFromAnimDb(int mustCount, int suppressCount)
    if mustCount < 0
        mustCount = 0
    endif
    if suppressCount < 0
        suppressCount = 0
    endif
    if mustCount > num_tags
        mustCount = num_tags
    endif
    if suppressCount > num_tags_suppress
        suppressCount = num_tags_suppress
    endif
    if mustCount <= 0 && suppressCount <= 0 && !setting_has_filter
        return manager.empty
    endif

    int filter = JMap.object()
    JMap.setInt(filter, "_actor_count", num_actors)
    ; Creature cast: only animations whose creature positions take these species (and genders: mc / fc).
    int creature_arr = CreatureWantsJArray(sexlab, actors, False)
    if creature_arr
        JMap.setStr(filter, "_creature", "require")
        JMap.setObj(filter, "_creatures", creature_arr)
    else
        JMap.setStr(filter, "_creature", "exclude")
    endif
    JMap.setStr(filter, "_synonyms", synonyms_mode)
    ; Top 32 of the matches: described, then cast-gender fit (_rank_pos_genders), then least played, then random.
    ; Rows that don't fit the cast's genders are dropped when any do (C++), so the P+ random pick stays in gender.
    JMap.setInt(filter, "_rank", 1)
    ; Scene setting: C++ adds its tags_any / tags_prefer / exclude_settings, and its
    ; tags_suppress_unless_bound unless the cast (_form_ids) wears heavy-bondage DD.
    String setting_for_query = scene_setting_name
    if setting_for_query == ""
        setting_for_query = "default"
    endif
    JMap.setStr(filter, "_setting", setting_for_query)
    int cast_arr = JArray.object()
    int gender_arr = JArray.object()
    int intersex_count = 0
    int ci = 0
    while ci < num_actors
        if actors[ci]
            JArray.addInt(cast_arr, actors[ci].GetFormID())
            JArray.addInt(gender_arr, CastGender(sexlab, actors[ci]))
            if IsIntersex(sexlab, actors[ci])
                intersex_count += 1
            endif
        endif
        ci += 1
    endwhile
    JMap.setObj(filter, "_form_ids", cast_arr)
    JMap.setObj(filter, "_rank_pos_genders", gender_arr)
    ; Futa rows (tag futa / allfuta) rank as misfits without futa in the cast (C++ RankGenderTier).
    JMap.setInt(filter, "_intersex", intersex_count)

    int must_arr = JArray.object()
    int mi = 0
    while mi < mustCount
        if tags[mi] != ""
            JArray.addStr(must_arr, tags[mi])
        endif
        mi += 1
    endwhile
    JMap.setObj(filter, "_must_tags", must_arr)

    int suppress_arr = JArray.object()
    int si = 0
    while si < suppressCount
        if tags_suppress[si] != ""
            JArray.addStr(suppress_arr, tags_suppress[si])
        endif
        si += 1
    endwhile
    JMap.setObj(filter, "_suppress_tags", suppress_arr)

    String filter_json = ObjectToLowerCaseKeyJson(filter)
    JValue.release(filter)

    String result = SkyrimNet_SexLab_AnimDb.AnimDb_QueryTopNAnims(filter_json, 32)
    if result == "" || result == "[]"
        return manager.empty
    endif

    int arr = JValue.objectFromPrototype(result)
    if arr == 0
        return manager.empty
    endif
    if JArray.count(arr) <= 0
        JValue.release(arr)
        return manager.empty
    endif

    ; P+ plays one animation of the set (SelectAnimations caps it): pick one row at random and resolve
    ; only that one, falling forward on a miss, instead of resolving every row.
    bool pplus = IsSexLabPPlus()
    sslBaseAnimation[] animations = sslUtility.EmptyAnimationArray()
    int count = JArray.count(arr)
    int start = 0
    if pplus
        start = Utility.RandomInt(0, count - 1)
    endif
    int tried = 0
    int n = 0
    while n < count && !(pplus && animations.length > 0)
        int row = JArray.getObj(arr, (start + n) % count)
        String reg = JMap.getStr(row, "_registry", "")
        if reg != ""
            tried += 1
            sslBaseAnimation anim = ResolveAnimation(sexlab, reg)
            if anim != None
                animations = sslUtility.PushAnimation(anim, animations)
            endif
        endif
        n += 1
    endwhile
    JValue.release(arr)

    if !animations || animations.length == 0
        Trace("QuerySexLabAnimsFromAnimDb", "AnimDB rows:"+count+" tried:"+tried+" none resolved in SexLab")
        return manager.empty
    endif
    return animations
EndFunction
 


; ----------------------------------------
; This function returns the list of animations matching the requested animations
; If no animations were selected, it will return an array with a single None value `[None]`
; 
;   anims = SelectAnimationsDialog(sexlab. positions, tag) 
;   if anims == empty
;        thread.SetAnimations(anims)
;   endif 
; ----------------------------------------
sslBaseAnimation[] Function SelectAnimationsDialog() 
    DbgEnter("SelectAnimationsDialog")
    if num_victims > 0
        Trace("SelectAnimationsDialog"," assailants:"+assailant_names+" victims:"+victim_names)
    else 
        Trace("SelectAnimationsDialog"," actors:"+actor_names)
    endif 

    if (has_player && !PlayerSelectorOn(num_victims)) || (!has_player && !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tags.nonplayer", false))
        Trace("SelectAnimationsDialog", "Returning empty | player selector:"+PlayerSelectorOn(num_victims)+" tags.nonplayer:"+SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tags.nonplayer", false))
        DbgReturn("SelectAnimationsDialog", "empty")
        return manager.empty 
    endif 

    String tags_string = JoinStrings(tags, num_tags)
    String tags_suppress_string = JoinStrings(tags_suppress, num_tags_suppress)

    ; the order of the groups
    int group_tags = JMap.getObj(manager.group_info,"group_tags",0)
    if group_tags == 0 
        Trace("SelectAnimationsDialog", "group_tags not found in group_tags.json")
        DbgReturn("SelectAnimationsDialog", "manager.empty")
        return manager.empty
    endif 
    Trace("SelectAnimationDialog e")

    int groups = JMap.getObj(group_tags,"groups",0)
    bool groups_owned = false
    if groups == 0
        groups = JMap.allKeys(group_tags)
        JValue.retain(groups)
        groups_owned = true
    endif 

    int group_count = JArray.count(groups)
    uilistMenu listMenu = uiextensions.GetMenu("UIlistMenu") AS uilistMenu

    while True
        String order_str ="change order>"
        bool finished = false
        Trace("SelectAnimationsDialog","num_tags:"+num_tags)
        while !finished
            String start_label = "<start "+intent+">"
            Trace("SelectAnimationsDialog"," start_label:"+start_label)
            String style_button = "change style: "+style+">"
            listMenu.ResetMenu()

            listMenu.AddEntryItem(actor_names)
            if num_actors > 1 
                listMenu.AddEntryItem(order_str)
            endif 
            listMenu.AddEntryItem(style_button)

            ; build the current tags
            tags_string = JoinStrings(tags,num_tags)
            String tags_label = "tags:"+tags_string
            listMenu.AddEntryItem(tags_label)

            tags_suppress_string = JoinStrings(tags_suppress,num_tags_suppress)
            String tags_suppress_label = "suppress:"+tags_suppress_string
            listMenu.AddEntryItem(tags_suppress_label)

            listMenu.AddEntryItem(start_label)

            ; there is at least one tag that can be removed 
            if 0 < num_tags 
                listMenu.AddEntryItem("<remove")
            endif 

            ; Add groups
            int i =  0
            while i < group_count
                String group = JArray.getStr(groups,i)
                listMenu.AddEntryItem(group)
                i += 1
            endwhile

            ; just give up
            listMenu.AddEntryItem("<cancel>")

            listMenu.OpenMenu()
            String button =  listMenu.GetResultString()
            if JMap.hasKey(group_tags, button)
                button = GroupDialog(group_tags, button)
            endif 

            if button == start_label 
                finished = true
            elseif button == style_button
                SetStyleDialog()
                style_button = style+">"
            elseif button == order_str 
                ShiftActorsLeft() 
            elseif button == "<cancel>"
                if groups_owned
                    JValue.release(groups)
                endif
                DbgReturn("SelectAnimationsDialog", "cancel")
                return manager.cancel
            elseif button == "<remove"
                num_tags -= 1
            elseif button != "-continue-" && button != actor_names && button != tags_label && button != tags_suppress_label
                if button != "" 
                    AddTag(button)
                endif 
            endif 
        endwhile 

        tags_string = JoinStrings(tags, num_tags)
        tags_suppress_string = JoinStrings(tags_suppress, num_tags_suppress)
        if num_tags == 0 && num_tags_suppress == 0 && !setting_has_filter
            if groups_owned
                JValue.release(groups)
            endif
            Trace("SelectAnimationsDialog", "no tags; SexLab picks")
            DbgReturn("SelectAnimationsDialog", "manager.empty")
            return manager.empty
        endif
        DbgMsg("SelectAnimationsDialog", "AnimDB lookup tags="+tags_string+" suppress="+tags_suppress_string+" synonyms="+synonyms_mode)
        sslBaseAnimation[] anims = SelectAnimationsFromAnimDb()
        if HasAnimList(anims)
            if groups_owned
                JValue.release(groups)
            endif
            DbgReturn("SelectAnimationsDialog", "anims")
            return anims 
        else
            Trace("SelectAnimationsDialog","No animations found for: "+tags_string+" (will not strip tags/suppress; edit manually)", True )
        endif 
    endwhile 
    if groups_owned
        JValue.release(groups)
    endif
    DbgReturn("SelectAnimationsDialog", "manager.empty")
    return manager.empty
EndFunction

Function AddGroupTags(uilistMenu listMenu, int group_tags, String group)
    DbgEnter("AddGroupTags", "group:"+group)
    int tags_obj = JMap.getObj(group_tags, group, 0)
    if tags_obj != 0 
        int i = 0
        int count = JArray.count(tags_obj)
        while i < count
            String tag = JArray.getStr(tags_obj, i, "")
            if tag != ""
                listMenu.AddEntryItem(tag)
            endif
            i += 1
        endwhile 
    endif 
    DbgEnd("AddGroupTags")
EndFunction

String Function GroupDialog(int group_tags, String group)
    DbgEnter("GroupDialog", "group:"+group)
    uilistMenu listMenu = uiextensions.GetMenu("UIlistMenu") AS uilistMenu
    listMenu.ResetMenu()
    listMenu.AddEntryItem("<back")
    AddGroupTags(listMenu, group_tags, group) 
    listMenu.OpenMenu()
    String button =  listMenu.GetResultString()
    if button == "<back"
        button = "-continue-"
    endif 
    Trace("GroupDialog","button:"+button)
    DbgReturn("GroupDialog", "button")
    return button
EndFunction 