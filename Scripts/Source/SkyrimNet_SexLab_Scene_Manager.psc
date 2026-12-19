Scriptname SkyrimNet_SexLab_Scene_Manager extends Quest 

Import SkyrimNet_SexLab_Utilities

SkyrimNet_SexLab_Main Property main Auto
SkyrimNet_SexLab_AnimDb Property animdb Auto

SexLabFramework Property sexlab Auto
sslThreadSlots Property threadSlots Auto
sslActorLibrary Property actorLib Auto

Faction Property OStimActorCountFaction = None Auto

; sl_scene_generic is returned when there are no more sl_scenes available
; If a sl_scene is not found, sl_scene_generic is returned
; to make sure a description is always possible
SkyrimNet_SexLab_Scene Property sl_scene_generic = None Auto
SkyrimNet_SexLab_Scene[] Property sl_scenes Auto

; We use Form so we can use CreateFormArray if we need to increase the size 
Form[] thread_scene
SkyrimNet_SexLab_Scene_Creator[] Property creators Auto

; -------------------------------------
Faction Property SkyrimNet_SexLab_Faction_Victim Auto

; -------------------------------------
; Group Info Object 
; -------------------------------------
int Property group_info = 0 Auto

; ---------------------------------------
; Location of the Scenes 
; ---------------------------------------
String SCENES_FOLDER = "Data/SKSE/Plugins/SkyrimNet_SexLab/scenes/"

; --------------------------------------------
; Since returning a None array cause an error
; we set the empty
; --------------------------------------------
sslBaseAnimation[] Property empty = None Auto
sslBaseAnimation[] Property cancel = None Auto
sslBaseAnimation[] Property ui_pending = None Auto

Function Trace(String func, String msg="", Bool notification=False)
    String logged = SkyrimNet_SexLab_WebUI.TraceLog("SkyrimNet_SexLab_Scene_Manager", func, msg)
    if notification
        Debug.Notification(msg)
    endif 
EndFunction

Function Setup() 
    Bool links_ok = Setup_CheckLinks()
    if !links_ok
        return
    endif

    Trace("Setup","")
    ; Bug reports: which SexLab build (1.6x vs P+, SLSO) the log came from.
    Trace("Setup", "SexLab version:"+SexLabUtil.GetVersion()+" plugin:"+SKSE.GetPluginVersion("SexLabUtil") \
        +" P+:"+SkyrimNet_SexLab_Utilities.IsSexLabPPlus()+" P+ supported:"+SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported() \
        +" SLSO:"+(Game.GetModByName("SLSO.esp") != 255))
    if SkyrimNet_SexLab_Utilities.IsSexLabPPlus() && !SkyrimNet_SexLab_Utilities.IsSexLabPPlusSupported()
        String found = SkyrimNet_SexLab_Utilities.PPlusVersionString(SkyrimNet_SexLab_Utilities.SexLabPluginVersion())
        Trace("Setup", "WARN SexLab P+ "+found+" is older than 2.17: scene holds and the LLM ending are off")
        Debug.MessageBox("SkyrimNet SexLab needs SexLab P+ 2.17 or newer (found "+found+"). Scene holds and the LLM ending are off until you update.")
    endif
    ; Auto fills bake into saves. Renaming scenes→sl_scenes / scene_generic→
    ; sl_scene_generic leaves the new names empty on old saves while creators
    ; (unchanged) still work — rebuild every Setup from known FormIDs.
    if !RebuildScenePool()
        Trace("Setup","RebuildScenePool failed, aborting", true)
        return
    endif

    ; Used to check if an actor is controled by OStim
    if Game.GetModByName("Ostim.esp") != 255
        OStimActorCountFaction = Game.GetFormFromFile(0xECA, "Ostim.esp") as Faction
        Trace("Setup","Found Ostim.esp, OStimActorCountFaction set to "+OStimActorCountFaction)
    else 
        OStimActorCountFaction = None 
    endif 

    if !cancel 
        cancel = new sslBaseAnimation[1]
        cancel[0] = None 
    endif 
    if !empty 
        empty = new sslBaseAnimation[2]
        empty[0] = None 
        empty[1] = None 
    endif 
    if !ui_pending 
        ui_pending = new sslBaseAnimation[1]
        ui_pending[0] = None 
    endif 
    bool empty_equals_cancel = empty == cancel
    Trace("Initialize", "empty == cancel: "+empty_equals_cancel)

    ; is_generic=true permanently marks the fallback Scene when the pool is exhausted
    sl_scene_generic.Initialize(-1, self, true) 

    int i = sl_scenes.length - 1
    while 0 <= i 
        if sl_scenes[i] == None
            Trace("Setup","sl_scenes["+i+"] is None, aborting", true)
            return
        endif
        sl_scenes[i].Initialize(i, self, false)
        i -= 1 
    endwhile  

    i = creators.length - 1 
    while 0 <= i 
        if creators[i] == None
            Trace("Setup","creators["+i+"] is None, aborting", true)
            return
        endif
        creators[i].Initialize(i, self)
        ; SexLab cancels scenes on load; a creator still claimed in the save can never finish.
        if creators[i].IsActive()
            Trace("Setup","releasing stale creators["+i+"]")
            creators[i].Release()
        endif
        i -= 1
    endwhile 

    if !thread_scene
        Trace("Setup","creating thread_scene map")
        thread_scene = new form[32]
    endif
    ; Adoption guard (GetSceneByThread); cleared each load, entries are real-time stamps.
    adopt_started = new float[32]

    ; Reload the group_tags in case they where changed each time.
    if group_info == 0
        group_info = JValue.readFromFile("Data/SKSE/Plugins/SkyrimNet_Sexlab/group_tags.json")
        JValue.retain(group_info)
    else
        int group_info_new = JValue.readFromFile("Data/SKSE/Plugins/SkyrimNet_Sexlab/group_tags.json")
        JValue.releaseAndRetain(group_info, group_info_new)
        group_info = group_info_new
    endif
    RegisterEventsActions()
    RegisterEventsSexLab()

    ; SexLab always starts with no active threads; rewrites threads.json from the prior session
    PushDomThreads()
    ; A hold survives saves: give back packages of NPCs whose scene died with the old session.
    ReleaseIdlePackageHolds()
EndFunction 

Bool Function Setup_CheckLinks()
    Bool links_ok = true

    if main == None
        links_ok = false
    endif

    animdb = (self as Quest) as SkyrimNet_SexLab_AnimDb
    if animdb == None
        links_ok = false
    endif

    if SexLab == None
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

; --------------------------------------------------------------------
; Create Creator 
; --------------------------------------------------------------------
SkyrimNet_SexLab_Scene_Creator Function CreateCreator(String intent, Actor[] actors, Actor speaker, Actor target, String tags="", String setting_name="")
    Trace("CreateCreator","intent: "+intent+" actors: "+JoinActorsToJson(actors)+" speaker: "+GetDisplayName(speaker)+" target: "+GetDisplayName(target)+" tags: "+tags+" setting_name: "+setting_name)
    int i = 0
    int num_creators = creators.length 
    while i < num_creators
        if creators[i].TryClaim()
            if creators[i].Setup(intent, actors, speaker, target, tags, setting_name)
                return creators[i]
            endif
            creators[i].Release()
            Trace("CreateCreator", "Setup failed for creators["+i+"], trying next slot")
        endif 
        i += 1 
    endwhile
    Trace("CreateCreator", "no inactive creator available (or all Setup failed)")
    return None
EndFunction

; --------------------------------------------------------------------
; Get Scene 
; --------------------------------------------------------------------
SkyrimNet_SexLab_Scene Function CreateSceneByCreator(SkyrimNet_SexLab_Scene_Creator creator, sslThreadController thread) 
    if creator == None || thread == None
        Trace("CreateSceneByCreator", "creator or thread is None, aborting")
        return None
    endif
    SkyrimNet_SexLab_Scene sl_scene = GetSceneInactive(thread)
    if sl_scene == None
        Trace("CreateSceneByCreator", "GetSceneInactive returned None, aborting")
        return None
    endif
    if !sl_scene.Setup(creator)
        Trace("CreateSceneByCreator", "Setup failed, releasing scene")
        sl_scene.Release()
        return None
    endif
    return sl_scene 
EndFunction 

SkyrimNet_SexLab_Scene Function CreateSceneWithoutCreator(sslThreadController thread) 
    if thread == None
        Trace("CreateSceneWithoutCreator", "thread is None, aborting")
        return None
    endif
    SkyrimNet_SexLab_Scene_Creator creator = CreateCreator("", thread.Positions, None, None, "", "")
    if creator == None
        Trace("CreateSceneWithoutCreator", "CreateCreator returned None, aborting")
        return None
    endif
    SkyrimNet_SexLab_Scene sl_scene = CreateSceneByCreator(creator, thread)
    ; Setup copied all values out of the creator; free the pool slot so it is not leaked.
    creator.Release()
    return sl_scene
EndFunction 

; --------------------------------------
; These will get a sl_scene if they can find it or return sl_scene_generic 
; create_if_missing=False: read-only lookup (no allocate/Setup/Release) for JSON/decorators
; --------------------------------------
SkyrimNet_SexLab_Scene Function GetSceneByThread(sslThreadController thread, Bool any_state=False, Bool create_if_missing=True)
    if !any_state
        String s = (thread as sslThreadModel).GetState()
        if s != "animating" && s != "prepare"
            return None 
        endif 
    endif 

    int tid = thread.tid
    if tid < thread_scene.length && thread_scene[tid] != None 
        SkyrimNet_SexLab_Scene sl_scene = thread_scene[tid] as SkyrimNet_SexLab_Scene
        ; thread_scene[tid] is authoritative during Setup (status still INACTIVE until
        ; Setup ends). Keep/rebind on tid match or bound None; never Release solely for
        ; INACTIVE or transient GetThread() == None. Release only on tid mismatch.
        if sl_scene != None
            sslThreadController bound = sl_scene.GetThread()
            if bound == None || bound.tid == thread.tid
                if bound != thread
                    sl_scene.SetThread(thread)
                endif
                return sl_scene
            endif
            Trace("GetSceneByThread", "stale thread_scene["+tid+"] bound to tid:"+bound.tid+", releasing sid:"+sl_scene.sid)
            if !create_if_missing
                return None
            endif
            thread_scene[tid] = None
            sl_scene.Release()
        endif
    endif 

    if !create_if_missing
        return None
    endif

    ; A creator is still inside StartThread for these actors and binds the thread itself
    ; (CreateSceneByCreator). Adopting it here made a second, intent-less scene on the same thread.
    if ThreadHasCreatorLockedActor(thread)
        Trace("GetSceneByThread", "tid:"+tid+" actors creator-locked (scene starting), not adopting")
        return None
    endif

    ; One adoption per tid. AnimationStart, StageStart and GetThread callers race here for a thread we
    ; did not start; each used to claim its own creator and Setup the same pool scene (4x under lag).
    ; The check-and-set below is plain array/variable work with no call in between, so no other
    ; Papyrus thread can run on this script between the read and the write.
    float adopt_now = Utility.GetCurrentRealTime()
    Adopt_EnsureSize(tid)
    float adopt_t = adopt_started[tid]
    if adopt_t > 0.0 && adopt_now - adopt_t < ADOPT_STALE
        Trace("GetSceneByThread", "tid:"+tid+" adoption in progress, waiting")
        float waited = 0.0
        while Adopt_Busy(tid) && waited < ADOPT_WAIT_MAX
            Utility.WaitMenuMode(0.1)
            waited += 0.1
        endwhile
        return GetSceneByThread(thread, any_state=True, create_if_missing=False)
    endif
    adopt_started[tid] = adopt_now

    ForeignStart_Note(thread)
    SkyrimNet_SexLab_Scene_Creator creator = CreateCreator("", thread.Positions, None, None, "", "")
    if creator == None
        Adopt_Set(tid, 0.0)
        Trace("GetSceneByThread", "CreateCreator returned None, aborting")
        return None
    endif
    SkyrimNet_SexLab_Scene sl_scene = CreateSceneByCreator(creator, thread)
    ; Setup copied all values out of the creator; free the pool slot so it is not leaked.
    creator.Release()
    Adopt_Set(tid, 0.0)
    if sl_scene == None
        Trace("GetSceneByThread", "CreateSceneByCreator returned None, aborting")
        return None
    endif
    return sl_scene
EndFunction

; --- Foreign restart diagnostics (observe only; never ends a thread) ---
; A thread this mod did not start is adopted. Log its hooks / tags (they usually name the mod that
; started it) and spot a loop: the same actors start again soon after each of our scenes ends.
String last_end_key = ""
float last_end_real = 0.0
int foreign_restart_count = 0
bool foreign_restart_warned = false
float FOREIGN_RESTART_WINDOW = 15.0
int FOREIGN_RESTART_WARN_AT = 3

; Clean cock / Clean pussy action outside a scene (Actions.CleanScene): the clean the next creator for exactly this
; pair starts with (Scene_Creator.Setup takes it). Expires after CLEAN_PENDING_SECONDS.
Actor Property pending_clean_giver Auto Hidden
Actor Property pending_clean_receiver Auto Hidden
String pending_clean_part = ""
; "clean" or "prepare" (Actions.PrepareScene, 2026-11-16).
String Property pending_clean_kind = "clean" Auto Hidden
float pending_clean_at = 0.0
float CLEAN_PENDING_SECONDS = 60.0

Function Clean_NotePending(Actor giver, Actor receiver, String part, String kind = "clean")
    pending_clean_giver = giver
    pending_clean_receiver = receiver
    pending_clean_part = part
    pending_clean_kind = kind
    pending_clean_at = Utility.GetCurrentRealTime()
    Trace("Clean_NotePending", kind+": "+GetDisplayName(giver)+" -> "+GetDisplayName(receiver)+" "+part)
EndFunction

; The pending clean's part when a and b are its giver and receiver (either order) and it has not expired; "" else.
; Taking it clears it (pending_clean_giver / _receiver stay readable for the caller until the next note).
String Function Clean_TakePending(Actor a, Actor b)
    if pending_clean_part == "" || a == None || b == None
        return ""
    endif
    String part = pending_clean_part
    bool pair = (a == pending_clean_giver && b == pending_clean_receiver) || (b == pending_clean_giver && a == pending_clean_receiver)
    bool fresh = Utility.GetCurrentRealTime() - pending_clean_at <= CLEAN_PENDING_SECONDS
    if !fresh
        pending_clean_part = ""
        return ""
    endif
    if !pair
        return ""
    endif
    pending_clean_part = ""
    Trace("Clean_TakePending", GetDisplayName(pending_clean_giver)+" cleans "+GetDisplayName(pending_clean_receiver)+" "+part)
    return part
EndFunction

; Sorted actor FormIDs, e.g. "20,108242". Empty for no actors.
String Function ActorSetKey(Actor[] actors)
    if !actors || actors.length == 0
        return ""
    endif
    int n = actors.length
    int[] ids = Utility.CreateIntArray(n)
    int i = 0
    while i < n
        if actors[i]
            ids[i] = actors[i].GetFormID()
        endif
        i += 1
    endwhile
    ; Insertion sort (a handful of actors).
    i = 1
    while i < n
        int v = ids[i]
        int j = i - 1
        while j >= 0 && ids[j] > v
            ids[j + 1] = ids[j]
            j -= 1
        endwhile
        ids[j + 1] = v
        i += 1
    endwhile
    String set_key = ""
    i = 0
    while i < n
        if i > 0
            set_key += ","
        endif
        set_key += ids[i]
        i += 1
    endwhile
    return set_key
EndFunction

; Manager.AnimationEnd: remember which actors just ended and when.
Function ForeignStart_RecordEnd(sslThreadController thread)
    if thread == None
        return
    endif
    String set_key = ActorSetKey(thread.Positions)
    if set_key != ""
        last_end_key = set_key
        last_end_real = Utility.GetCurrentRealTime()
    endif
EndFunction

; GetSceneByThread, just before adopting a thread this mod did not start.
Function ForeignStart_Note(sslThreadController thread)
    String set_key = ActorSetKey(thread.Positions)
    float since = -1.0
    if last_end_real > 0.0
        since = Utility.GetCurrentRealTime() - last_end_real
    endif
    String hooks = PapyrusUtil.StringJoin(thread.GetHooks(), ",")
    String tags = PapyrusUtil.StringJoin(thread.GetTags(), ",")
    Trace("GetSceneByThread", "adopting foreign tid:"+thread.tid+" state:"+(thread as sslThreadModel).GetState()+" hooks:["+hooks+"] tags:["+tags+"] actors:"+JoinActorsToJson(thread.Positions)+" since_last_end:"+since)
    if set_key != "" && set_key == last_end_key && since >= 0.0 && since < FOREIGN_RESTART_WINDOW
        foreign_restart_count += 1
    else
        foreign_restart_count = 0
    endif
    if foreign_restart_count >= FOREIGN_RESTART_WARN_AT && !foreign_restart_warned
        foreign_restart_warned = true
        Trace("GetSceneByThread", "another mod restarted a SexLab scene with the same actors "+foreign_restart_count+" times in a row (hooks:["+hooks+"])")
        Debug.Notification("SkyrimNet SexLab: another mod keeps restarting SexLab scenes (hooks: "+hooks+")")
    endif
EndFunction

; Per-tid adoption start time (real seconds, 0 = none). Not saved: a stale entry expires after
; ADOPT_STALE so an aborted adoption can't block the tid.
float[] adopt_started
float ADOPT_WAIT_MAX = 10.0
float ADOPT_STALE = 20.0

bool Function Adopt_Busy(int tid)
    if !adopt_started || tid < 0 || tid >= adopt_started.length
        return false
    endif
    float t = adopt_started[tid]
    return t > 0.0 && Utility.GetCurrentRealTime() - t < ADOPT_STALE
EndFunction

Function Adopt_Set(int tid, float t)
    Adopt_EnsureSize(tid)
    if 0 <= tid
        adopt_started[tid] = t
    endif
EndFunction

; Grows only past 32 tids (Setup allocates 32), so concurrent growth is not a practical concern.
Function Adopt_EnsureSize(int tid)
    if !adopt_started
        adopt_started = new float[32]
    endif
    if tid >= adopt_started.length
        float[] resized = Utility.CreateFloatArray(tid + 10)
        int i = 0
        while i < adopt_started.length
            resized[i] = adopt_started[i]
            i += 1
        endwhile
        adopt_started = resized
    endif
EndFunction


Bool Function ThreadHasCreatorLockedActor(sslThreadController thread)
    if thread == None || main == None
        return False
    endif
    Actor[] actors = thread.Positions
    int i = 0
    while i < actors.length
        if actors[i] && SkyrimNet_SexLab_Locker.IsLocked(actors[i])
            return True
        endif
        i += 1
    endwhile
    return False
EndFunction

SkyrimNet_SexLab_Scene Function GetSceneByThreadId(int tid, bool any_state=False, Bool create_if_missing=True)
    if sexlab == None 
        Trace("GetSceneBythreadId","Sexlab is None, aborting")
        return None
    endif 
    sslThreadController thread = SexLab.GetController(tid)
    if thread == None 
        Trace("GetSceneBythreadId", "thread is None, aborting")
        return None 
    endif 
    return GetSceneByThread(thread, any_state, create_if_missing) 
EndFunction 

; Bind or create a scene for an external / DOM-started SexLab thread (HookAnimationStart path).
SkyrimNet_SexLab_Scene Function EnsureSceneForThread(sslThreadController thread)
    return GetSceneByThread(thread, any_state=False, create_if_missing=True)
EndFunction

; ----------------------------------------
; Rebuild pool/creator refs from plugin FormIDs. Required after property renames
; (scenes→sl_scenes, scene_generic→sl_scene_generic): Auto fills bake into saves,
; so old saves keep empty new-name properties while creators still work.
bool Function RebuildScenePool()
    String plugin = "SkyrimNet_SexLab.esp"
    ; Scene_00..09 local IDs (matches ESP / Spriggit fill order)
    int[] scene_ids = new int[10]
    scene_ids[0] = 0x80C
    scene_ids[1] = 0x802
    scene_ids[2] = 0x809
    scene_ids[3] = 0x80A
    scene_ids[4] = 0x80B
    scene_ids[5] = 0x80D
    scene_ids[6] = 0x80E
    scene_ids[7] = 0x80F
    scene_ids[8] = 0x810
    scene_ids[9] = 0x811

    Trace("RebuildScenePool", "rebuilding sl_scenes from GetFormFromFile")
    sl_scenes = new SkyrimNet_SexLab_Scene[10]
    int i = 0
    while i < 10
        sl_scenes[i] = Game.GetFormFromFile(scene_ids[i], plugin) as SkyrimNet_SexLab_Scene
        if sl_scenes[i] == None
            Trace("RebuildScenePool", "scene FormID "+scene_ids[i]+" is None", true)
            return false
        endif
        i += 1
    endwhile

    Trace("RebuildScenePool", "rebuilding sl_scene_generic from GetFormFromFile")
    sl_scene_generic = Game.GetFormFromFile(0x812, plugin) as SkyrimNet_SexLab_Scene
    if sl_scene_generic == None
        Trace("RebuildScenePool", "sl_scene_generic FormID 0x812 is None", true)
        return false
    endif

    bool need_creators = !creators || creators.length != 10
    if !need_creators
        i = 0
        while i < 10 && !need_creators
            if creators[i] == None
                need_creators = true
            endif
            i += 1
        endwhile
    endif
    if need_creators
        Trace("RebuildScenePool", "rebuilding creators from GetFormFromFile")
        creators = new SkyrimNet_SexLab_Scene_Creator[10]
        i = 0
        while i < 10
            creators[i] = Game.GetFormFromFile(0x813 + i, plugin) as SkyrimNet_SexLab_Scene_Creator
            if creators[i] == None
                Trace("RebuildScenePool", "creator FormID "+(0x813 + i)+" is None", true)
                return false
            endif
            i += 1
        endwhile
    endif
    return true
EndFunction

; Resolve sl_scene_generic from the property, or FormID 0x812 if still missing.
bool Function ResolveSceneGeneric()
    if sl_scene_generic != None
        return true
    endif
    sl_scene_generic = Game.GetFormFromFile(0x812, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Scene
    if sl_scene_generic == None
        Trace("ResolveSceneGeneric", "GetFormFromFile(0x812) returned None")
        return false
    endif
    Trace("ResolveSceneGeneric", "recovered sl_scene_generic via GetFormFromFile")
    return true
EndFunction

; Claim an inactive pool scene, reclaiming orphans (IsActive but no live thread).
; Falls back to sl_scene_generic; returns None only if generic cannot be resolved.
SkyrimNet_SexLab_Scene Function GetSceneInactive(sslThreadController thread) 
    if thread == None
        Trace("GetSceneInactive", "thread is None, aborting")
        return None
    endif
    ; Old saves may still have empty sl_scenes if Setup has not rebuilt yet this session.
    if !sl_scenes || sl_scenes.length == 0
        Trace("GetSceneInactive", "sl_scenes empty — RebuildScenePool")
        if !RebuildScenePool()
            Trace("GetSceneInactive", "RebuildScenePool failed", true)
            return None
        endif
        int j = 0
        while j < sl_scenes.length
            sl_scenes[j].Initialize(j, self, false)
            j += 1
        endwhile
        if sl_scene_generic != None
            sl_scene_generic.Initialize(-1, self, true)
        endif
    endif
    int i = 0 
    int num_scenes = sl_scenes.length 
    while i < num_scenes
        SkyrimNet_SexLab_Scene candidate = sl_scenes[i]
        if candidate != None
            ; Busy only if a live SexLab thread is attached — status alone is not enough
            ; when saves leave all slots ACTIVE with no animations running.
            if candidate.GetThreadInScene()
                i += 1
            else
                if candidate.IsActive()
                    Trace("GetSceneInactive", "reclaiming orphan sl_scenes["+i+"] sid:"+candidate.sid)
                    candidate.Release()
                endif
                EnsureThreadSceneLargeEnough(thread.tid) 
                candidate.SetThread(thread)
                thread_scene[thread.tid] = candidate
                return candidate
            endif
        else
            i += 1 
        endif
    endwhile
    Trace("GetSceneInactive","Failed to find inactive sl_scene using generic")
    if !ResolveSceneGeneric()
        Trace("GetSceneInactive", "sl_scene_generic is None, aborting")
        return None
    endif
    ; Single shared fallback: do not rebind while it already serves a live thread (no CK pool expand).
    if sl_scene_generic.GetThreadInScene()
        Trace("GetSceneInactive", "sl_scene_generic already active for another thread, refusing allocate")
        return None
    endif
    EnsureThreadSceneLargeEnough(thread.tid)
    sl_scene_generic.SetThread(thread) 
    thread_scene[thread.tid] = sl_scene_generic
    return sl_scene_generic
EndFunction 

; sexlab.scene_registry.enabled: the native registry (Scenes::Registry) answers first; a miss or a stale sid falls
; back to the thread scan. Every hit is also checked against the thread scan and a disagreement is traced, the evidence
; for dropping the fallback later (scene-migration.md §8 step 1).
SkyrimNet_SexLab_Scene Function GetSceneByActor(Actor akActor) 
    if akActor == None 
        Trace("GetSceneByActor","akActor is None, aborting")
        return None 
    endif 
    if !SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.scene_registry.enabled", false)
        return GetSceneByActor_Scan(akActor)
    endif
    int sid = SkyrimNet_SexLab_Registry.Registry_SidOf(akActor)
    SkyrimNet_SexLab_Scene hit = None
    if sid >= 0 && sid < sl_scenes.length && sl_scenes[sid] && sl_scenes[sid].GetThreadInScene()
        if sl_scenes[sid].GetThread().Positions.Find(akActor) >= 0
            hit = sl_scenes[sid]
        endif
    endif
    SkyrimNet_SexLab_Scene scan = GetSceneByActor_Scan(akActor)
    if hit == None
        if scan != None
            Trace("GetSceneByActor", "registry miss: "+GetDisplayName(akActor)+" sid:"+sid+" scan sid:"+scan.sid)
        endif
        return scan
    endif
    if scan != hit
        String scan_sid = "none"
        if scan
            scan_sid = scan.sid
        endif
        Trace("GetSceneByActor", "registry disagrees: "+GetDisplayName(akActor)+" registry sid:"+sid+" scan sid:"+scan_sid)
    endif
    return hit
EndFunction

; The Papyrus pool path: SexLab thread scan (may adopt a foreign thread), then the thread_scene / pool scan.
SkyrimNet_SexLab_Scene Function GetSceneByActor_Scan(Actor akActor)
    sslThreadController thread = GetThreadByActor(akActor) 
    if thread != None
        return GetSceneByThread(thread)
    endif
    SkyrimNet_SexLab_Scene sl_scene = FindSceneByActorInThreadScene(akActor)
    if sl_scene == None
        Trace("GetSceneByActor", "--- no scene for "+GetDisplayName(akActor)+" (thread not animating/prepare)")
    endif
    return sl_scene
EndFunction

sslThreadController Function GetThreadByActor(Actor akActor, bool any_state=False) 
    Trace("GetThread","actor:"+akActor.GetDisplayName())
    sslThreadController[] threads = ThreadSlots.Threads
    if threads.length == -1 
        return None 
    endif 

    int i = threads.length - 1
    while 0 <= i
        String status = (threads[i] as sslThreadModel).GetState()
        if any_state || status == "animating" || status == "prepare"
            Actor[] actors = threads[i].Positions
            int j = actors.length - 1
            while 0 <= j 
                if actors[j] == akActor
                    return threads[i]
                endif 
                j -= 1
            endwhile 
        endif 
        i -= 1
    endwhile
    return None 
EndFunction

; StageEnd can leave the SexLab controller outside animating/prepare while thread_scene is still bound.
SkyrimNet_SexLab_Scene Function FindSceneByActorInThreadScene(Actor akActor)
    if !thread_scene || akActor == None
        return None
    endif
    int i = 0
    int n = thread_scene.length
    while i < n
        SkyrimNet_SexLab_Scene sl_scene = thread_scene[i] as SkyrimNet_SexLab_Scene
        if sl_scene != None
            sslThreadController bound = sl_scene.GetThread()
            if bound != None
                Actor[] actors = bound.Positions
                if actors
                    int j = 0
                    while j < actors.length
                        if actors[j] == akActor
                            Trace("FindSceneByActorInThreadScene", "--- "+GetDisplayName(akActor)+" sid:"+sl_scene.sid+" tid:"+bound.tid)
                            return sl_scene
                        endif
                        j += 1
                    endwhile
                endif
            endif
        endif
        i += 1
    endwhile
    if sl_scenes
        i = 0
        n = sl_scenes.length
        while i < n
            SkyrimNet_SexLab_Scene sl_scene = sl_scenes[i]
            if sl_scene != None
                sslThreadController bound = sl_scene.GetThread()
                if bound != None
                    Actor[] actors = bound.Positions
                    if actors
                        int j = 0
                        while j < actors.length
                            if actors[j] == akActor
                                Trace("FindSceneByActorInThreadScene", "--- sl_scenes "+GetDisplayName(akActor)+" sid:"+sl_scene.sid+" tid:"+bound.tid)
                                return sl_scene
                            endif
                            j += 1
                        endwhile
                    endif
                endif
            endif
            i += 1
        endwhile
    endif
    return None
EndFunction 

;----------------------------------------------------------------------------------------------------
; Thread_Scene Functions 
;----------------------------------------------------------------------------------------------------
Function UnsetThread_Scene(int tid)
    if 0 <= tid && tid < thread_scene.length
        thread_scene[tid] = None 
    endif 
EndFunction

Function EnsureThreadSceneLargeEnough(int tid)
    if tid >= thread_scene.length
        Trace("EnsureThreadSceneLargeEnough","tid:"+tid+" thread_scene.length:"+thread_scene.length)
        int new_size = tid + 10
        Form[] resized = Utility.CreateFormArray(new_size)
        int i = 0
        int num_threads = thread_scene.length
        while i < num_threads 
            resized[i] = thread_scene[i]
            i += 1
        endwhile
        thread_scene = resized
    endif
EndFunction

;----------------------------------------------------------------------------------------------------
; Get SceneSettings
;----------------------------------------------------------------------------------------------------
String Function GetSceneSettingFilename(String setting_name)
    return SCENES_FOLDER+"/"+setting_name+".json"
EndFunction
String[] function GetSceneSettings()
    ; 1. Read all filenames from the directory that end in .json
    String[] files = MiscUtil.FilesInfolder(SCENES_FOLDER)

    
    ; Safety check: Handle empty directory or invalid paths smoothly
    if !files || files.Length == 0
        return Utility.CreateStringArray(0)
    endif
    
    ; 2. Initialize your setting_names array dynamically matching the file count
    ; (Vanilla Papyrus requires compile-time constants for array sizes, SKSE bypasses this)
    String[] setting_names = Utility.CreateStringArray(files.Length)
    
    ; 3. Loop through files, strip the extension, and populate setting_names
    int i = 0
    while i < files.Length
        String currentFile = files[i]
        
        ; Find the starting character index of the ".json" extension
        int extIndex = StringUtil.Find(currentFile, ".json")
        
        if extIndex != -1
            ; Extract everything from the start (index 0) up to the dot
            setting_names[i] = StringUtil.Substring(currentFile, 0, extIndex)
        else
            ; Fallback case if a filename slips through without an extension
            setting_names[i] = currentFile
        endif
        
        i += 1
    endwhile
    
    ; 4. Return the clean array of setting names
    return setting_names
endFunction

SkyrimNet_SexLab_Scene_Creator Function GetCreatorBySid(int creator_sid)
    int i = 0
    while i < creators.length
        if creators[i] && creators[i].IsActive() && creators[i].sid == creator_sid
            return creators[i]
        endif
        i += 1
    endwhile
    return None
EndFunction

SkyrimNet_SexLab_Scene Function GetSceneBySid(int scene_sid)
    if scene_sid >= 0 && scene_sid < sl_scenes.length
        return sl_scenes[scene_sid]
    endif
    return None
EndFunction

; C++ last-stage list: JEV answer, up / down, Enter.
Function LastStage_OnDecision(int scene_sid, int choice)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.LastStage_OnDecision(choice)
    endif
EndFunction

; C++ options key (Hud OnOptions): the scene's NPC picks a line of the choice list mid-scene. unused: 0.
Function Options_Request(int scene_sid, int unused)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.Options_Request()
    else
        SkyrimNet_SexLab_WebUI.LastStage_SetMid(false)
    endif
EndFunction

; C++ options key pressed again (Hud OnOptions): hide the mid-scene list. unused: 0.
Function Options_Close(int scene_sid, int unused)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.Options_Close()
    else
        SkyrimNet_SexLab_WebUI.LastStage_SetMid(false)
    endif
EndFunction

Function LastStage_OnMove(int scene_sid, int choice)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.LastStage_OnMove(choice)
    endif
EndFunction

Function LastStage_OnSelect(int scene_sid, int choice)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.LastStage_OnSelect(choice)
    endif
EndFunction

; The last-stage list's idle wait ran out (Hud Tick; asked again every second while the list is up).
Function LastStage_OnIdle(int scene_sid, int choice)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.LastStage_OnIdle(choice)
    endif
EndFunction

Function WebUI_OnYesNoResult(int creator_sid, int button)
    SkyrimNet_SexLab_Scene_Creator creator = GetCreatorBySid(creator_sid)
    if creator
        creator.ContinueAfterYesNo(button)
    else
        Trace("WebUI_OnYesNoResult", "no active creator for sid:"+creator_sid, true)
        ; No creator to call SceneCreator_Open: drop the "Opening Scene Creator..." placeholder.
        SkyrimNet_SexLab_WebUI.WebUI_CloseYesNoIfSolo()
    endif
EndFunction

; Gating dialogue "No, explain" Accept (C++ onYesNoResult button 4).
Function WebUI_OnYesNoExplain(int creator_sid, String reason)
    SkyrimNet_SexLab_Scene_Creator creator = GetCreatorBySid(creator_sid)
    if creator
        creator.RejectWithReason(reason)
    else
        Trace("WebUI_OnYesNoExplain", "no active creator for sid:"+creator_sid, true)
    endif
EndFunction

Function WebUI_OnSceneCreatorResult(int creator_sid, String json)
    SkyrimNet_SexLab_Scene_Creator creator = GetCreatorBySid(creator_sid)
    if creator
        Trace("WebUI_OnSceneCreatorResult", "sid:"+creator_sid+" creator found")
        creator.ContinueAfterSceneCreator(json)
    else
        ; Control Panel Scene Menu "new" (and other provisional sessions) have
        ; no pooled creator; sid 0 is also a valid pool slot so C++ cannot tell.
        Trace("WebUI_OnSceneCreatorResult", "no active creator for sid:"+creator_sid+" - handoff")
        WebUI_OnSceneCreatorHandoff(json)
    endif
EndFunction

; Duplicate create guard: the WebUI can commit the same "new" scene twice ~1.5 s apart (two random-start
; chains, 2026-11-13 log). The second handoff ran CreateCreator on the cast whose scene had just started. Same cast
; (any order) and intent within HANDOFF_DEDUPE_SECONDS is dropped.
String last_handoff_key = ""
float last_handoff_time = 0.0
float HANDOFF_DEDUPE_SECONDS = 10.0

bool Function Handoff_IsDuplicate(Actor[] actors, String intent)
    int n = actors.length
    int sum = 0
    int lo = 0
    int hi = 0
    int i = 0
    while i < n
        int fid = actors[i].GetFormID()
        sum += fid
        if i == 0 || fid < lo
            lo = fid
        endif
        if i == 0 || fid > hi
            hi = fid
        endif
        i += 1
    endwhile
    String cast_key = n+":"+lo+":"+hi+":"+sum+"|"+intent
    float now = Utility.GetCurrentRealTime()
    float age = now - last_handoff_time
    ; Only while the first create's scene (or its creator) still holds the cast: a quick stop + restart is kept.
    if cast_key == last_handoff_key && age >= 0.0 && age < HANDOFF_DEDUPE_SECONDS && n > 0 \
            && (GetSceneByActor(actors[0]) != None || FindSceneByActorInThreadScene(actors[0]) != None \
                || SkyrimNet_SexLab_Locker.IsLocked(actors[0]))
        Trace("WebUI_OnSceneCreatorHandoff", "duplicate create ignored: "+GetDisplayName(actors[0])+" "+intent+" "+age+"s after the first", true)
        return true
    endif
    last_handoff_key = cast_key
    last_handoff_time = now
    return false
EndFunction

; No pooled creator yet (TargetMenu Custom or Control Panel Scene Menu new): build one from JSON and finish.
Function WebUI_OnSceneCreatorHandoff(String json)
    Trace("WebUI_OnSceneCreatorHandoff", "")
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        Trace("WebUI_OnSceneCreatorHandoff", "bad json", true)
        return
    endif
    String ui_action = JMap.getStr(obj, "_action", "cancel")
    if ui_action != "start"
        JValue.release(obj)
        Trace("WebUI_OnSceneCreatorHandoff", "cancel/ignored action:"+ui_action)
        return
    endif

    int pos_arr = JMap.getObj(obj, "_positions")
    int count = JArray.count(pos_arr)
    if count < 1
        JValue.release(obj)
        Trace("WebUI_OnSceneCreatorHandoff", "no positions", true)
        return
    endif

    Actor[] actors = PapyrusUtil.ActorArray(count)
    int i = 0
    int valid = 0
    while i < count
        int po = JArray.getObj(pos_arr, i)
        Actor ak = None
        if po > 0
            int form_id = JMap.getInt(po, "_form_id", 0)
            if form_id != 0
                ak = Game.GetFormEx(form_id) as Actor
            endif
        endif
        if ak != None
            actors[valid] = ak
            valid += 1
        else
            Trace("WebUI_OnSceneCreatorHandoff", "missing actor at index:"+i+" form_id:"+JMap.getInt(po, "_form_id", 0), true)
        endif
        i += 1
    endwhile
    if valid < 1
        JValue.release(obj)
        Trace("WebUI_OnSceneCreatorHandoff", "no valid actors", true)
        return
    endif
    if valid != count
        Actor[] trimmed = PapyrusUtil.ActorArray(valid)
        i = 0
        while i < valid
            trimmed[i] = actors[i]
            i += 1
        endwhile
        actors = trimmed
    endif

    String intent = JMap.getStr(obj, "_intent", "sexual activities")
    if Handoff_IsDuplicate(actors, intent)
        JValue.release(obj)
        return
    endif
    String tags = JMap.getStr(obj, "_start_tags", "")
    if tags == ""
        tags = JMap.getStr(obj, "_method", "")
    endif
    if tags == ""
        String tags_str = JMap.getStr(obj, "_tags", "")
        if tags_str != ""
            tags = tags_str
        endif
    endif
    String style = JMap.getStr(obj, "_style", "normally")
    Actor speaker = actors[0]
    Actor target = None
    if actors.length >= 2
        target = actors[1]
    endif

    SkyrimNet_SexLab_Scene_Creator creator = CreateCreator(intent, actors, speaker, target, tags, "")
    if creator == None
        JValue.release(obj)
        Trace("WebUI_OnSceneCreatorHandoff", "CreateCreator returned None", true)
        return
    endif

    ; Scene Creator already shown via C++ TargetMenu path.
    creator.scene_creator_menu_called = true

    if style != ""
        creator.SetStyle(style)
    endif

    if !creator.LockAllActorLock()
        JValue.release(obj)
        creator.Release()
        Trace("WebUI_OnSceneCreatorHandoff", "LockAllActorLock failed", true)
        return
    endif

    creator.ApplyWebUIState(obj)
    JValue.release(obj)

    sslBaseAnimation[] animations = creator.ResolveAnimationsFromUI()
    SkyrimNet_SexLab_Scene sl_scene = creator.FinishStartScene(animations)
    if sl_scene == None
        Trace("WebUI_OnSceneCreatorHandoff", "FinishStartScene returned None", true)
    endif
EndFunction

Function WebUI_OnSceneCreatorLoad(int creator_sid, String setting_name)
    SkyrimNet_SexLab_Scene_Creator creator = GetCreatorBySid(creator_sid)
    if creator
        creator.LoadPresetFromWebUI(setting_name)
    endif
EndFunction

Bool Function SceneSettingNameIsValid(String setting_name)
    if setting_name == "" || setting_name == "none"
        return False
    endif
    if StringUtil.Find(setting_name, "/") != -1
        return False
    endif
    if StringUtil.Find(setting_name, "\\") != -1
        return False
    endif
    if StringUtil.Find(setting_name, "..") != -1
        return False
    endif
    return True
EndFunction

Function SaveSceneSettingFromWebUIJson(String json)
    int obj = SNSL_JValue.objectFromPrototype(json)
    if obj == 0
        Trace("SaveSceneSettingFromWebUIJson", "bad json", True)
        return
    endif
    String setting_name = SNSL_JMap.getStr(obj, "_scene_preset", "")
    if !SceneSettingNameIsValid(setting_name)
        Trace("SaveSceneSettingFromWebUIJson", "invalid name:"+setting_name, True)
        SNSL_JValue.release(obj)
        return
    endif
    int setting_id = SNSL_JMap.object()
    String style = SNSL_JMap.getStr(obj, "_style", "")
    if style != "" && style != "normally"
        SNSL_JMap.setStr(setting_id, "style", style)
    endif
    String method = SNSL_JMap.getStr(obj, "_method", "")
    if method != ""
        SNSL_JMap.setStr(setting_id, "method", method)
    endif
    String hook = SNSL_JMap.getStr(obj, "_event_hook", "")
    if hook != ""
        SNSL_JMap.setStr(setting_id, "event_hook", hook)
    endif
    String tags = SNSL_JMap.getStr(obj, "_tags", "")
    if tags != ""
        SNSL_JMap.setStr(setting_id, "tags", tags)
    endif
    String suppress = SNSL_JMap.getStr(obj, "_tags_suppress", "")
    if suppress != ""
        SNSL_JMap.setStr(setting_id, "tags_suppress", suppress)
    endif
    int pos_arr = SNSL_JMap.getObj(obj, "_positions")
    int n = 0
    if pos_arr != 0
        n = SNSL_JArray.count(pos_arr)
    endif
    if n > 0
        int no_strip_arr = SNSL_JArray.objectWithSize(n)
        int no_org_arr = SNSL_JArray.objectWithSize(n)
        int speak_arr = SNSL_JArray.objectWithSize(n)
        int victim_arr = SNSL_JArray.objectWithSize(n)
        int i = 0
        while i < n
            int po = SNSL_JArray.getObj(pos_arr, i)
            int dressed = 0
            int no_org = 0
            String speaking = ""
            int victim = 0
            if po != 0
                dressed = SNSL_JMap.getInt(po, "_dressed", 0)
                no_org = SNSL_JMap.getInt(po, "_no_orgasm", 0)
                speaking = SNSL_JMap.getStr(po, "_speaking", "")
                victim = SNSL_JMap.getInt(po, "_victim", 0)
            endif
            SNSL_JArray.setInt(no_strip_arr, i, dressed)
            SNSL_JArray.setInt(no_org_arr, i, no_org)
            SNSL_JArray.setStr(speak_arr, i, speaking)
            SNSL_JArray.setInt(victim_arr, i, victim)
            i += 1
        endwhile
        SNSL_JMap.setObj(setting_id, "no_stripping", no_strip_arr)
        SNSL_JMap.setObj(setting_id, "no_orgasm", no_org_arr)
        SNSL_JMap.setObj(setting_id, "speaking_modifiers", speak_arr)
        SNSL_JMap.setObj(setting_id, "victim", victim_arr)
    endif
    String filename = GetSceneSettingFilename(setting_name)
    SNSL_JValue.writeToFile(setting_id, filename)
    SNSL_JValue.release(setting_id)
    SNSL_JValue.release(obj)
    Trace("SaveSceneSettingFromWebUIJson", "wrote "+filename)
EndFunction

Function WebUI_OnSceneCreatorSave(int creator_sid, String json)
    SkyrimNet_SexLab_Scene_Creator creator = GetCreatorBySid(creator_sid)
    if creator
        creator.SavePresetFromWebUI(json)
        return
    endif
    SaveSceneSettingFromWebUIJson(json)
EndFunction

Function WebUI_OnAnimationMenuClose(int scene_sid, String json)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.WebUI_OnMenuClose(json)
    endif
EndFunction

Function WebUI_OnAnimationMenuPrevNext(int scene_sid, int direction)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.WebUI_OnMenuPrevNext(direction)
    endif
EndFunction

Function WebUI_OnAnimationMenuStop(int scene_sid, int direction)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.WebUI_OnMenuStop()
    endif
EndFunction

Function WebUI_OnAnimationMenuLiveUpdate(int scene_sid, String json)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.WebUI_OnMenuLiveUpdate(json)
    endif
EndFunction

Function WebUI_PushSceneConnections()
    SkyrimNet_SexLab_WebUI.SceneConnections_Show(BuildSceneConnectionsJson())
EndFunction

String Function BuildSceneConnectionsJson()
    int root = SNSL_JMap.object()
    int arr = SNSL_JArray.object()
    int neu = SNSL_JMap.object()
    SNSL_JMap.setStr(neu, "_id", "new")
    SNSL_JMap.setStr(neu, "_label", "new")
    SNSL_JArray.addObj(arr, neu)
    int i = 0
    while i < sl_scenes.length
        SkyrimNet_SexLab_Scene sl_scene = sl_scenes[i]
        if sl_scene != None && sl_scene.GetThreadInScene()
            int co = SNSL_JMap.object()
            SNSL_JMap.setStr(co, "_id", "scene:"+sl_scene.sid)
            SNSL_JMap.setInt(co, "_scene_sid", sl_scene.sid)
            SNSL_JMap.setStr(co, "_label", sl_scene.GetIntentMessage(sl_scene.INTENT_STAGE_ONGOING))
            SNSL_JArray.addObj(arr, co)
        endif
        i += 1
    endwhile
    SNSL_JMap.setObj(root, "_connections", arr)
    String json = SNSL_JValue.dump(root)
    SNSL_JValue.release(root)
    return json
EndFunction

; Overlay Show: every active scene records the state WebUI Cancel restores.
Function WebUI_TakeCancelSnapshots()
    int i = 0
    while i < sl_scenes.length
        SkyrimNet_SexLab_Scene sl_scene = sl_scenes[i]
        if sl_scene != None && sl_scene.GetThreadInScene()
            sl_scene.WebUI_TakeCancelSnapshot()
        endif
        i += 1
    endwhile
EndFunction

String Function BuildAllSceneInfosJson()
    int root = SNSL_JMap.object()
    int arr = SNSL_JArray.object()
    SkyrimNet_SexLab_Scene_Creator creator = None
    int i = 0
    while i < creators.length && creator == None
        if creators[i] && creators[i].IsActive()
            creator = creators[i]
        endif
        i += 1
    endwhile
    if creator
        ; creator.BuildWebUIObject() is still a JContainers handle (Scene_Creator.psc not
        ; migrated this stage) -- bridge it across with a JSON round-trip.
        int st = creator.BuildWebUIObject()
        if st
            int st_snsl = SNSL_JValue.objectFromPrototype(ObjectToLowerCaseKeyJson(st))
            JValue.release(st)
            if st_snsl
                SNSL_JArray.addObj(arr, st_snsl)
            endif
        endif
    else
        int provisional = SNSL_JMap.object()
        SNSL_JMap.setStr(provisional, "_mode", "creator")
        SNSL_JMap.setStr(provisional, "_connection", "new")
        SNSL_JMap.setInt(provisional, "_creator_sid", 0)
        SNSL_JMap.setInt(provisional, "_from_target_menu", 0)
        SNSL_JMap.setObj(provisional, "_positions", SNSL_JArray.object())
        SNSL_JArray.addObj(arr, provisional)
    endif
    i = 0
    while i < sl_scenes.length
        SkyrimNet_SexLab_Scene sl_scene = sl_scenes[i]
        if sl_scene != None && sl_scene.GetThreadInScene()
            int st = sl_scene.BuildWebUISceneMenuObject()
            if st
                SNSL_JArray.addObj(arr, st)
            endif
        endif
        i += 1
    endwhile
    SNSL_JMap.setObj(root, "_scenes", arr)
    String json = SNSL_JValue.dump(root)
    SNSL_JValue.release(root)
    return json
EndFunction

Function WebUI_OnSceneInfoCommit(String json)
    Trace("WebUI_OnSceneInfoCommit", json)
    int root = JValue.objectFromPrototype(json)
    if root == 0
        return
    endif
    int arr = JMap.getObj(root, "_scenes")
    int n = JArray.count(arr)
    int i = 0
    while i < n
        int info = JArray.getObj(arr, i)
        if info > 0
            if JMap.getInt(info, "_pending_create", 0) == 1
                JMap.setStr(info, "_action", "start")
                String payload = ObjectToLowerCaseKeyJson(info)
                WebUI_OnSceneCreatorResult(JMap.getInt(info, "_creator_sid", 0), payload)
            else
                int scene_sid = JMap.getInt(info, "_scene_sid", -1)
                SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
                if sl_scene && sl_scene.GetThreadActive()
                    sl_scene.ApplyWebUICommit(info)
                elseif sl_scene
                    ; Thread mid-transition: commit dropped; resync the editor to thread.stage.
                    Trace("WebUI_OnSceneInfoCommit", "dropped (thread not active) sid:"+scene_sid)
                    sl_scene.WebUI_PushStage(true)
                endif
            endif
        endif
        i += 1
    endwhile
    JValue.release(root)
EndFunction

Function WebUI_OnSceneConnectionsRefresh(String unused)
    WebUI_PushSceneConnections()
EndFunction

Function WebUI_OnSceneConnectionChange(String json)
    Trace("WebUI_OnSceneConnectionChange", json)
    WebUI_PushSceneConnections()
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        return
    endif
    String conn = JMap.getStr(obj, "_connection", "new")
    if conn == "new" || StringUtil.Find(conn, "scene:") != 0
        SkyrimNet_SexLab_Scene_Creator creator = None
        int i = 0
        while i < creators.length && creator == None
            if creators[i] && creators[i].IsActive()
                creator = creators[i]
            endif
            i += 1
        endwhile
        if creator
            int st = creator.BuildWebUIObject()
            if st
                JMap.setStr(st, "_mode", "creator")
                JMap.setStr(st, "_connection", "new")
                String out = ObjectToLowerCaseKeyJson(st)
                JValue.release(st)
                SkyrimNet_SexLab_WebUI.SceneCreator_Configure(out)
            else
                SkyrimNet_SexLab_WebUI.SceneCreator_Configure(creator.BuildWebUIState())
            endif
        else
            int provisional = JMap.object()
            JMap.setStr(provisional, "_mode", "creator")
            JMap.setStr(provisional, "_connection", "new")
            JMap.setInt(provisional, "_creator_sid", 0)
            JMap.setInt(provisional, "_from_target_menu", 0)
            JMap.setObj(provisional, "_positions", JArray.object())
            String out = ObjectToLowerCaseKeyJson(provisional)
            JValue.release(provisional)
            SkyrimNet_SexLab_WebUI.SceneCreator_Configure(out)
        endif
    else
        String sid_str = StringUtil.Substring(conn, 6)
        int scene_sid = sid_str as int
        SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
        if sl_scene == None || !sl_scene.GetThreadInScene()
            Trace("WebUI_OnSceneConnectionChange", "no active scene sid:"+scene_sid, true)
            JValue.release(obj)
            return
        endif
        ; Soft configure both; do not showPanel (avoids main_panel thrash).
        String scene_state_json = sl_scene.BuildWebUISceneMenuState()
        SkyrimNet_SexLab_WebUI.SceneCreator_Configure(scene_state_json)
        SkyrimNet_SexLab_WebUI.Animation_Menu_Configure(scene_state_json)
    endif
    JValue.release(obj)
EndFunction

Function WebUI_OnSceneAnimUpdate(int scene_sid, String json)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.WebUI_OnAnimUpdate(json)
    endif
EndFunction

Function WebUI_OnSceneNarrate(int scene_sid, String json)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneBySid(scene_sid)
    if sl_scene
        sl_scene.WebUI_OnNarrate(json)
    endif
EndFunction

Function WebUI_OnAnimRegistrySave(String json)
    int obj = JValue.objectFromPrototype(json)
    if obj == 0
        return
    endif
    String registry = JMap.getStr(obj, "_registry", "")
    if registry == ""
        JValue.release(obj)
        return
    endif
    ; Disk only (JSON + AnimDB). Live scene values go through onSceneAnimUpdate, not here.
    int payload = SNSL_JMap.object()
    if JMap.hasKey(obj, "_stages")
        int stages_arr = JMap.getObj(obj, "_stages")
        int count = JArray.count(stages_arr)
        int i = 0
        while i < count
            int st = JArray.getObj(stages_arr, i)
            if st > 0
                int stage_no = JMap.getInt(st, "_stage", i + 1)
                String template = JMap.getStr(st, "_template", "")
                ; Always send the key: an empty description clears the stage (SaveAnimLocal writes "").
                int stage_obj = SNSL_JMap.object()
                SNSL_JMap.setStr(stage_obj, "description", template)
                SNSL_JMap.setObj(payload, "stage "+stage_no, stage_obj)
            endif
            i += 1
        endwhile
    endif
    if JMap.hasKey(obj, "_positions")
        int pos_arr = JMap.getObj(obj, "_positions")
        int count = JArray.count(pos_arr)
        int orgasm_arr = SNSL_JArray.objectWithSize(count)
        int speak_arr = SNSL_JArray.objectWithSize(count)
        int clothed_arr = SNSL_JArray.objectWithSize(count)
        int i = 0
        while i < count
            int po = JArray.getObj(pos_arr, i)
            int no_org = 0
            String speaking = ""
            int dressed = 0
            if po > 0
                no_org = JMap.getInt(po, "_no_orgasm", 0)
                speaking = JMap.getStr(po, "_speaking", "")
                dressed = JMap.getInt(po, "_dressed", 0)
            endif
            SNSL_JArray.setInt(orgasm_arr, i, 1 - no_org)
            SNSL_JArray.setStr(speak_arr, i, speaking)
            SNSL_JArray.setInt(clothed_arr, i, dressed)
            i += 1
        endwhile
        SNSL_JMap.setObj(payload, "orgasm_expected", orgasm_arr)
        SNSL_JMap.setObj(payload, "speaking_modifiers", speak_arr)
        SNSL_JMap.setObj(payload, "clothed", clothed_arr)
    endif
    String save_json = SNSL_JValue.dump(payload)
    SNSL_JValue.release(payload)
    animdb.SaveAnimLocal(registry, save_json)
    JValue.release(obj)
EndFunction

; JS onResolveActorMeta → enrich Scene Creator positions with SexLab gender + race key.
Function WebUI_OnResolveActorMeta(String json)
    int req = SNSL_JValue.objectFromPrototype(json)
    if req == 0
        Trace("WebUI_OnResolveActorMeta", "bad json", true)
        return
    endif
    String request_id = SNSL_JMap.getStr(req, "_request_id", "")
    int form_ids = SNSL_JMap.getObj(req, "_form_ids")
    bool owned_form_ids = false
    if form_ids == 0
        form_ids = SNSL_JArray.object()
        owned_form_ids = true
        int single = SNSL_JMap.getInt(req, "_form_id", 0)
        if single != 0
            SNSL_JArray.addInt(form_ids, single)
        endif
    endif
    int actors_arr = SNSL_JArray.object()
    int i = 0
    int n = SNSL_JArray.count(form_ids)
    while i < n
        int form_id = SNSL_JArray.getInt(form_ids, i)
        Actor ak = None
        if form_id != 0
            ak = Game.GetFormEx(form_id) as Actor
        endif
        int po = SNSL_JMap.object()
        SNSL_JMap.setInt(po, "_form_id", form_id)
        if ak
            int gender = 0
            if sexlab
                gender = CastGender(sexlab, ak)
            endif
            SNSL_JMap.setInt(po, "_gender", gender)
            SNSL_JMap.setInt(po, "_intersex", (sexlab && IsIntersex(sexlab, ak)) as int)
            SNSL_JMap.setStr(po, "_race_key", GetRaceKeyForActor(sexlab, ak))
            ; Every race key of a creature's race (Wolves,Canines): AnimDB `_creatures` species match.
            SNSL_JMap.setStr(po, "_race_keys", GetRaceKeysForActor(sexlab, ak))
            SNSL_JMap.setStr(po, "_name", ak.GetDisplayName())
        else
            SNSL_JMap.setInt(po, "_gender", 0)
            SNSL_JMap.setStr(po, "_race_key", "")
        endif
        SNSL_JArray.addObj(actors_arr, po)
        i += 1
    endwhile
    int out = SNSL_JMap.object()
    SNSL_JMap.setStr(out, "_request_id", request_id)
    SNSL_JMap.setObj(out, "_actors", actors_arr)
    String out_json = SNSL_JValue.dump(out)
    SNSL_JValue.release(req)
    SNSL_JValue.release(out)
    if owned_form_ids
        SNSL_JValue.release(form_ids)
    endif
    SkyrimNet_SexLab_WebUI.ActorAnimMeta_Result(out_json)
EndFunction
   
;----------------------------------------------------------------------------------------------------
; Action Events
;----------------------------------------------------------------------------------------------------
Function RegisterEventsActions() 
    Trace("RegisterEventsActions","")
    UnRegisterForModEvent("SkyrimNet_SexLab_Action_Stop")
    UnRegisterForModEvent("SkyrimNet_SexLab_Action_Start")
    RegisterForModEvent("SkyrimNet_SexLab_Action_Stop", "Action_Stop")
    RegisterForModEvent("SkyrimNet_SexLab_Action_Start", "Action_Start")
    UnRegisterForModEvent("SkyrimNet_SexLab_Action_Style")
    RegisterForModEvent("SkyrimNet_SexLab_Action_Style", "Action_Style")
EndFunction

; LLM SexLab_Change_Style: style (and so animation speed) of the speaker's scene.
Event Action_Style(Form f_speaker, String style)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.Action_Style", -1)
    Actor speaker = f_speaker as Actor
    if speaker == None
        Trace("Action_Style", "speaker is none, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByActor(speaker)
    if sl_scene == None
        Trace("Action_Style", "No sl_scene found for speaker: "+speaker.GetDisplayName())
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Trace("Action_Style", "speaker: "+speaker.GetDisplayName()+" style: "+style)
    sl_scene.ChangeStyle(speaker, style)
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

Event Action_Stop(Form f_speaker,Form f_target, String style)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.Action_Stop", -1)
    Actor speaker = f_speaker as Actor 
    Actor target = f_target as Actor 
    if speaker == None 
        Trace("Action_Stop", "f_speaker is none, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 
    if f_target == None 
        Trace("Action_Stop", "f_target is none, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 
    if target == None 
        Trace("Action_Stop", "target is none, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 

    Trace("Action_Stop", "speaker: "+speaker.GetDisplayName()+" target: "+target.GetDisplayName()+" style: "+style)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByActor(target)
    if sl_scene == None 
        Trace("Action_Stop", "No sl_scene found for target: "+target.GetDisplayName())
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 
    if main == None 
        Trace("Action_Stop", "main is None")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return  
    endif 

    Actor Player = Game.GetPlayer() 
    if sl_scene.has_player
        if speaker != player && SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.tagEdit.playerDialogs", true)
            int yes = 0
            int no = 1
            int no_forcefully = 2
            int no_gently = 3
            int no_silently = 4
            String[] buttons = new String[5]
            buttons[yes] = "Yes"
            buttons[no] = "No"
            buttons[no_forcefully] = "No (forcefully)"
            buttons[no_gently] = "No (gently)"
            buttons[no_silently] = "No (silently)"
            String intent
            String question = speaker.GetDisplayName()+" is trying to stop "+sl_scene.GetIntentMessage(sl_scene.INTENT_STAGE_ONGOING)+", will you allow it?"
            int button = SkyMessage.showArray(question, buttons, getIndex = True) as int 
            if button != yes
                if button == no_silently
                    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
                    return 
                endif 
                String player_style = "" 
                if button == no_forcefully
                    player_style = "forcefully"
                elseif button == no_gently
                    player_style = "gently"
                endif 
                String msg = player.GetDisplayName()+" "+player_style+" refuses "+speaker.GetDisplayName()+"'s attempt to "+style+" stop "\
                    +sl_scene.GetIntentMessage(sl_scene.INTENT_STAGE_ONGOING)+"."
                DirectNarration(msg, speaker)
                SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
                return
            endif 
        endif 
    endif 

    sslThreadController cachedThread = sl_scene.GetThread()
    sl_scene.AnimationEnd(speaker,style)
    threadSlots.StopThread(cachedThread)
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent 


; Sex is hard work (OrgasmEngine.Effect_Exhausted): non-victims at 0 stamina regen and 0 stamina end the scene.
Function EndExhausted(Actor[] actors)
    if !actors || actors.length == 0 || actors[0] == None
        return
    endif
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByActor(actors[0])
    if sl_scene == None
        Trace("EndExhausted", "no scene for "+actors[0].GetDisplayName())
        return
    endif
    Trace("EndExhausted", actors[0].GetDisplayName()+" too tired to continue")
    sslThreadController cachedThread = sl_scene.GetThread()
    sl_scene.SetExhausted(actors)
    sl_scene.AnimationEnd()
    threadSlots.StopThread(cachedThread)
EndFunction

; A new scene takes akActor: end the SkyrimNet scene whose SexLab thread still holds it, silently. Checks the thread's
; Positions, not SexLabAnimatingFaction: after a mid-scene animation switch an actor can lose the faction while its
; thread keeps animating (2026-11-11 log), so IsActorActive and ActorLocker let a second thread take it. True when a
; scene was ended.
bool Function EndSceneForActor(Actor akActor)
    SkyrimNet_SexLab_Scene sl_scene = FindSceneByActorInThreadScene(akActor)
    if sl_scene == None
        return false
    endif
    Trace("EndSceneForActor", GetDisplayName(akActor)+" still in sid:"+sl_scene.sid+", ending it")
    sslThreadController cachedThread = sl_scene.GetThread()
    sl_scene.AnimationEnd(None, "silently")
    threadSlots.StopThread(cachedThread)
    return true
EndFunction

; The active Scene Creator holding akActor (its actors[]), else None.
SkyrimNet_SexLab_Scene_Creator Function FindCreatorByActor(Actor akActor)
    if akActor == None
        return None
    endif
    int i = 0
    while i < creators.length
        SkyrimNet_SexLab_Scene_Creator creator = creators[i]
        if creator && creator.IsActive() && creator.actors && creator.actors.Find(akActor) >= 0
            return creator
        endif
        i += 1
    endwhile
    return None
EndFunction

; Scene Creator lock (2026-11-14): a failed start can leave an actor locked with no owner, so every later start fails
; with "no positions". Ends any scene the actor is in (SkyrimNet scene, C++ AnimEngine scene), releases a creator still
; holding them, then unlocks them. Called from the WebUI through papyrusQuery: "ok", or "error:<why>".
String Function WebUI_ForceUnlock(Actor akActor) global
    if akActor == None
        return "error:no actor"
    endif
    SkyrimNet_SexLab_Scene_Manager manager = Game.GetFormFromFile(0x000800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Scene_Manager
    String name = SkyrimNet_SexLab_Utilities.GetDisplayName(akActor)
    String done = ""
    bool ended_ours = false
    if manager
        if manager.EndSceneForActor(akActor)
            ended_ours = true
            done += " scene"
        endif
        SkyrimNet_SexLab_Scene_Creator creator = manager.FindCreatorByActor(akActor)
        if creator
            creator.Release()
            done += " creator"
        endif
    endif
    int engine_scene = SkyrimNet_SexLab_AnimEngine.AnimEngine_SceneOf(akActor)
    if engine_scene >= 0
        SkyrimNet_SexLab_AnimEngine.AnimEngine_End(engine_scene)
        done += " engine:"+engine_scene
    endif
    ; End whatever else holds them (2026-11-15 decision): a SexLab thread another mod started, a running OStim thread.
    if manager && manager.sexlab && !ended_ours
        int sl_tid = manager.sexlab.FindActorController(akActor)
        if sl_tid >= 0
            sslThreadController sl_thread = manager.sexlab.GetController(sl_tid)
            if sl_thread
                sl_thread.EndAnimation(true)
                done += " sexlab:"+sl_tid
            endif
        endif
    endif
    if Game.GetModByName("OStim.esp") != 255
        int ostim_tid = OActor.GetSceneID(akActor)
        if ostim_tid >= 0 && OThread.IsRunning(ostim_tid)
            OThread.Stop(ostim_tid)
            done += " ostim thread:"+ostim_tid
        endif
    endif
    if SkyrimNet_SexLab_Locker.ClearOstim(akActor)
        done += " ostim cleared"
    endif
    SkyrimNet_SexLab_Locker.Unlock(akActor)
    Debug.Trace("[SkyrimNet_SexLab] WebUI_ForceUnlock "+name+" ended:"+done+" locked:"+SkyrimNet_SexLab_Locker.IsLocked(akActor))
    if SkyrimNet_SexLab_Locker.IsLocked(akActor)
        return "error:still locked"
    endif
    return "ok"
EndFunction

Event Action_Start(String intent, Form f_speaker, Form f_target, Form f_victim, \
    string style, string tags, int speaker_position,\ 
    String event_hook, String setting_name,\ 
    Form f_participate_3)
    SkyrimNet_SexLab_WebUI.Prof_Mark("scene.action_start", -1, intent)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.Action_Start", -1)
    Trace("Action_Start","intent:"+intent)
    Actor speaker = f_speaker as Actor 
    Actor target = f_target as Actor 
    Actor victim = f_victim as Actor 
    Actor participate_3 = f_participate_3 as Actor 

    Trace("Action_Start","intent:"+intent\
        +" speaker:"+GetDisplayName(speaker)+" target:"+GetDisplayName(target)+" victim:"+GetDisplayName(Victim)\
        +" style:"+style+" tags:"+tags+" speaker_position:"+speaker_position+" event_hook:"+event_hook+" setting_name:"+setting_name\
        +" participate_3:"+GetDisplayName(participate_3))

    if speaker == None 
        Trace("StartScene_Event", "speaker is None")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 

    ; ----------------------------
    ; Build the actors array
    ; ----------------------------
    int num_actors = 1 
    if target != None 
        num_actors += 1 
        if participate_3 != None 
            num_actors += 1 
        endif 
    endif 
    Actor[] actors = PapyrusUtil.ActorArray(num_actors)
    if target == None 
        actors[0] = speaker
    else
        if speaker_position == 0 
            actors[0] = speaker 
            actors[1] = target 
        else 
            actors[1] = speaker 
            actors[0] = target 
        endif 
        if participate_3 != None 
            actors[2] = participate_3
        endif 
    endif 

    SkyrimNet_SexLab_Scene_Creator creator = CreateCreator(intent, actors, speaker, target, tags, setting_name)
    ; TargetMenu Start: consume both one-shots even if CreateCreator fails (avoid leak to next scene).
    Bool skipSceneCreator = SkyrimNet_SexLab_WebUI.ConsumeSkipSceneCreator()
    Bool openSceneCreator = SkyrimNet_SexLab_WebUI.ConsumeOpenSceneCreator()
    if creator == None 
        Trace("Action_Start", "CreateCreator returned None, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 
    ; Toggle off: random, no Yes/No. Toggle on: open the selector, no second Yes/No.
    if skipSceneCreator
        creator.scene_creator_menu_called = true
        Trace("Action_Start", "SkipSceneCreatorOnce consumed for sid:"+creator.sid)
    elseif openSceneCreator
        creator.force_open_selector = true
        Trace("Action_Start", "OpenSceneCreatorOnce consumed for sid:"+creator.sid)
    endif 
    if creator.LockAllActorLock()
        ; Can't be set by setting
        if victim != None 
            creator.SetVictim(victim)
        endif 
        if style != ""
            creator.SetStyle(style) 
        endif 
        ; Can overwrite the setting values 
        if event_hook != "" 
            creator.SetEventHook(event_hook) 
        endif 

        Creator.StartScene() 
    else 
        creator.Release()
    endif 
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent 


;----------------------------------------------------------------------------------------------------
; SexLab Events
;----------------------------------------------------------------------------------------------------
Function RegisterEventsSexlab() 
    Trace("RegisterSexlabEvents","")
    ; SexLabFramework sexlab = Game.GetForm

    ; Before SexLab prepares the player (forces third person): remember the camera to restore at the end.
    UnRegisterForModEvent("HookAnimationStarting")
    RegisterForModEvent("HookAnimationStarting", "AnimationStarting")
    UnRegisterForModEvent("HookAnimationStart")
    RegisterForModEvent("HookAnimationStart", "AnimationStart")
    UnRegisterForModEvent("HookStageStart")
    RegisterForModEvent("HookStageStart", "StageStart")
    UnRegisterForModEvent("HookAnimationChange")
    RegisterForModEvent("HookAnimationChange", "AnimationChange")
    ; Our own: Scene.QueueAnimationChangeStage -> run StageStart for an animation switch.
    UnRegisterForModEvent("SkyrimNet_SexLab_AnimationChanged")
    RegisterForModEvent("SkyrimNet_SexLab_AnimationChanged", "AnimationChangedStage")
    ;UnRegisterForModEvent("HookStageEnd")
    ;RegisterForModEvent("HookStageEnd", "SexLab_StageEnd")
    UnRegisterForModEvent("HookAnimationEnd")
    RegisterForModEvent("HookAnimationEnd", "AnimationEnd")
    ; Diagnostics only: SexLab 1.6x ChangeActors / EndLeadIn restart the thread at stage 1.
    UnRegisterForModEvent("HookActorChangeEnd")
    RegisterForModEvent("HookActorChangeEnd", "TraceActorChangeEnd")
    ; SexLab P+ ChangeActors (ours or another mod's) ends and restarts the thread: keep the scene across it.
    UnRegisterForModEvent("HookActorChangeStart")
    RegisterForModEvent("HookActorChangeStart", "ActorChangeStart")
    UnRegisterForModEvent("HookLeadInEnd")
    RegisterForModEvent("HookLeadInEnd", "TraceLeadInEnd")
    UnRegisterForModEvent("HookAnimationEnding") ; drop the removed necro debug hook from older saves

    UnRegisterForModEvent("HookOrgasmStart")
    UnRegisterForModEvent("SexLabOrgasm")
    RegisterForModEvent("SexLabOrgasm", "OrgasmIndividual")
    UnRegisterForModEvent("HookOrgasmStart")
    RegisterForModEvent("HookOrgasmStart", "OrgasmCombined")
EndFunction 

; Game.GetCameraState() when the player's first scene began (-1 = none). SexLab forces third person for the
; scene and never restores first person.
Int scene_camera_state = -1

Event AnimationStarting(int ThreadID, bool HasPlayer)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.AnimationStarting", ThreadID)
    if HasPlayer && scene_camera_state < 0
        scene_camera_state = Game.GetCameraState()
    endif
    if sexlab != None
        HoldScenePackages(SexLab.GetController(ThreadID))
    endif
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

; ----------------------------------------------------------
; SkyrimNet package hold: SexLab's DoNothing override is priority 100, so a SkyrimNet package at
; the same priority (e.g. a mod's camp sandbox) can win and walk the NPC out of the scene.
; HoldPackages stops SkyrimNet applying the actor's packages (kept registered); released when the
; actor is no longer animating. Held actors are listed so release does not depend on thread.positions.
String PACKAGE_HOLD_OWNER = "SkyrimNet_SexLab"
String PACKAGE_HOLD_LIST = "SkyrimNet_SexLab_PackageHold"

Function HoldScenePackages(sslThreadController thread)
    if thread == None
        return
    endif
    Actor[] actors = thread.Positions
    if !actors
        return
    endif
    Actor player = Game.GetPlayer()
    int i = actors.length - 1
    while 0 <= i
        Actor a = actors[i]
        if a != None && a != player
            int held = SkyrimNetApi.HoldPackages(a, PACKAGE_HOLD_OWNER)
            StorageUtil.FormListAdd(None, PACKAGE_HOLD_LIST, a, false)
            a.EvaluatePackage()
            Trace("HoldScenePackages", a.GetDisplayName()+" held:"+held)
        endif
        i -= 1
    endwhile
EndFunction

Function ReleaseIdlePackageHolds()
    int i = StorageUtil.FormListCount(None, PACKAGE_HOLD_LIST) - 1
    while 0 <= i
        Actor a = StorageUtil.FormListGet(None, PACKAGE_HOLD_LIST, i) as Actor
        if a == None || a.IsDead() || sexlab == None || !sexlab.IsActorActive(a)
            if a != None
                int restored = SkyrimNetApi.ReleaseHeldPackages(a, PACKAGE_HOLD_OWNER)
                Trace("ReleaseIdlePackageHolds", a.GetDisplayName()+" restored:"+restored)
            endif
            StorageUtil.FormListRemoveAt(None, PACKAGE_HOLD_LIST, i)
        endif
        i -= 1
    endwhile
EndFunction

; Back to the camera the player had before the scene (TFC off, first person if that was the start mode).
Function RestoreCameraAfterScene()
    Int saved = scene_camera_state
    scene_camera_state = -1
    if saved < 0
        return
    endif
    MiscUtil.SetFreeCameraState(false)
    if saved == 0
        Game.ForceFirstPerson()
    elseif Game.GetCameraState() == 0
        Game.ForceThirdPerson()
    endif
EndFunction

; ----------------------------------------------------------
Event AnimationStart(int ThreadID, bool HasPlayer)
    SkyrimNet_SexLab_WebUI.Prof_Mark("scene.animation_start", ThreadID, "")
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.AnimationStart", ThreadID)
    if sexlab == None
        Trace("AnimationStart","Sexlab is None, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sslThreadController thread = SexLab.GetController(ThreadID)
    if thread == None
        Trace("AnimationStart","Thread is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    SkyrimNet_SexLab_Scene sl_scene = EnsureSceneForThread(thread)
    if sl_scene == None 
        Trace("AnimationStart","Scene is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sl_scene.AnimationStart()
    StartAnimationPoll()
    ; Idempotent: covers P+ ChangeActors restarts and actors added after AnimationStarting.
    HoldScenePackages(thread)
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

; ----------------------------------------------------------
; Animation-change poll: SexLab's SetAnimation (used by SL Tools' animation list) sends no event,
; so every ANIMATION_POLL_SECONDS each animating scene checks whether its animation changed.
; Stops by itself when no scene is animating; restarted by AnimationStart/StageStart.
float ANIMATION_POLL_SECONDS = 2.0

Function StartAnimationPoll()
    RegisterForSingleUpdate(ANIMATION_POLL_SECONDS)
EndFunction

Event OnUpdate()
    bool any_animating = false
    int i = 0
    while i < sl_scenes.length
        if sl_scenes[i] != None && sl_scenes[i].PollAnimationChange()
            any_animating = true
        endif
        i += 1
    endwhile
    if sl_scene_generic != None && sl_scene_generic.PollAnimationChange()
        any_animating = true
    endif
    if any_animating
        RegisterForSingleUpdate(ANIMATION_POLL_SECONDS)
    endif
EndEvent


; ----------------------------------------------------------
Event StageStart(int ThreadID, bool HasPlayer)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.StageStart", ThreadID)
    if sexlab == None
        Trace("StageStart","Sexlab is None, aborting")
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sslThreadController thread = SexLab.GetController(ThreadID)
    if thread == None
        Trace("StageStart","Thread is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    SkyrimNet_SexLab_Scene sl_scene = EnsureSceneForThread(thread)
    if sl_scene == None 
        Trace("StageStart","Scene is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sl_scene.StageStart()
    ; Also covers a scene resumed from a save (no AnimationStart after load).
    StartAnimationPoll()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

; Sent by sslThreadController.ChangeAnimation (SexLab hotkey, SL Tools) after the new animation is
; set. A bare SetAnimation (e.g. SL Tools' animation list) sends nothing; Scene.PollAnimationChange polls
; for that case.
Event AnimationChange(int ThreadID, bool HasPlayer)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.AnimationChange", ThreadID)
    if sexlab == None
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sslThreadController thread = SexLab.GetController(ThreadID)
    if thread == None
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    Trace("AnimationChange", "tid:"+ThreadID+" stage:"+thread.Stage)
    SkyrimNet_SexLab_Scene sl_scene = EnsureSceneForThread(thread)
    if sl_scene == None
        Trace("AnimationChange","Scene is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sl_scene.CheckAnimationChange()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

Event ActorChangeStart(int ThreadID, bool HasPlayer)
    if !IsSexLabPPlus()
        return
    endif
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByThreadId(ThreadID, any_state=True, create_if_missing=False)
    if sl_scene != None
        sl_scene.PPlus_BeginActorChange(from_hook=true)
    endif
EndEvent

Event TraceActorChangeEnd(int ThreadID, bool HasPlayer)
    TraceThreadStage("ActorChangeEnd", ThreadID)
EndEvent

Event TraceLeadInEnd(int ThreadID, bool HasPlayer)
    TraceThreadStage("LeadInEnd", ThreadID)
EndEvent

Function TraceThreadStage(String func, int ThreadID)
    if sexlab == None
        return
    endif
    sslThreadController thread = SexLab.GetController(ThreadID)
    if thread != None
        Trace(func, "tid:"+ThreadID+" stage:"+thread.Stage+" state:"+(thread as sslThreadModel).GetState())
    endif
EndFunction

; An animation switch is handled as a stage start (narrates old stage -> new stage).
Event AnimationChangedStage(int ThreadID)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.AnimationChangedStage", ThreadID)
    if sexlab == None
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sslThreadController thread = SexLab.GetController(ThreadID)
    if thread == None
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    SkyrimNet_SexLab_Scene sl_scene = EnsureSceneForThread(thread)
    if sl_scene == None
        Trace("AnimationChangedStage","Scene is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sl_scene.StageStart()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent


; ----------------------------------------------------------
event AnimationEnd(int ThreadID, bool HasPlayer)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.AnimationEnd", ThreadID)
    ; create_if_missing=False: Action_Stop may already have AnimationEnd+Release; do not allocate a new scene.
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByThreadId(ThreadID, any_state=True, create_if_missing=False)
    if sl_scene == None 
        Trace("AnimationEnd","Scene is None for ThreadID "+ThreadID)
    else 
        sslThreadController[] threads = ThreadSlots.Threads
        int i = threads.length - 1 
        bool found = false
        while 0 <= i && !found
            String s = (threads[i] as sslThreadModel).GetState()
            if s == "animating" || s == "prepare"
                found = true
            endif 
            i -= 1
        endwhile
        if found
            main.active_sex = true
        else 
            main.active_sex = false
        endif
        if sl_scene.ActorChange_KeepScene()
            ; SexLab P+ ChangeActors: the same thread starts again right after this end.
            Trace("AnimationEnd", "P+ ChangeActors restart, keeping scene for ThreadID "+ThreadID)
        else
            ForeignStart_RecordEnd(sl_scene.GetThread())
            sl_scene.AnimationEnd()
        endif
    endif
    if HasPlayer && sexlab != None && !sexlab.IsActorActive(Game.GetPlayer())
        RestoreCameraAfterScene()
    endif
    ReleaseIdlePackageHolds()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

; Function AllowedDeniedOnlyIncrease(Actor[] actors, sslThreadController thread, String status)
    ; if !Game.GetModByName("SexLabAroused.esm")  != 255
        ; return
    ; endif
    ; Store orgasm denied actor's arousal level before sex, It is not allowed to lower 
    ;q = Game.GetFormFromFile(0x800, "SkyrimNet_SexLab.esp") as Quest
    ;SkyrimNet_SexLab_main main = q as SkyrimNet_SexLab_Main
    ;SkyrimNet_SexLab_Stages stages_lib = q as SkyrimNet_SexLab_Stages

    ; int[] orgasm_denied = new int [1] ; stages.GetOrgasmDenied(thread)
    ; int satisifcation_idx = slaInternalModules.RegisterStaticEffect("Orgasm")
; 
    ; int i = orgasm_denied.length - 1
    ; while 0 <= i    
        ; float sat_value = slaInternalModules.GetStaticEffectValue(actors[i], satisifcation_idx)
        ; if orgasm_denied[i] == 1
            ; if status == "start"
                ; StorageUtil.SetFloatValue(actors[i], storage_arousal_key, sat_value)
            ; else
                ; float stored_value = StorageUtil.GetFloatValue(actors[i], storage_arousal_key)
                ; if stored_value < sat_value
                    ; StorageUtil.SetFloatValue(actors[i], storage_arousal_key, sat_value)
                ; elseif stored_value > sat_value
                    ; slaInternalModules.SetStaticArousalValue(actors[i], satisifcation_idx, stored_value)
                    ; Trace("AllowedDeniedOnlyIncrease",actors[i].GetDisplayName()+" orgasm denied, so erasing orgasm satisifaction "+sat_value+" -> "+stored_value)
                ; endif 
            ; endif 
        ; endif 
        ; sat_value = slaInternalModules.GetStaticEffectValue(actors[i], satisifcation_idx)
        ; i -= 1
    ; endwhile
; EndFunction

; ----------------------------------------------------------------------------------------------------
; Orgasm Event Functions 
; This function is not called when flag SLSO, as it has its own orgasm handling
; ----------------------------------------------------------------------------------------------------
Event OrgasmCombined(int ThreadID, bool HasPlayer)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.OrgasmCombined", ThreadID)
    ; Ignore if separate orgasms is on, as it has its own handling
    sslSystemConfig config = (SexLab as Quest) as sslSystemConfig
    if config.SeparateOrgasms 
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return 
    endif 
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByThreadId(ThreadID)
    if sl_scene == None
        Trace("OrgasmCombined","Scene is None for ThreadID "+ThreadID)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    ; OrgasmEngine scenes: this hook is the one Scene.Orgasm_ApplyGroup sent itself (already narrated).
    sslThreadController hook_thread = sl_scene.GetThread()
    if hook_thread != None && hook_thread.Positions.length > 0 && SkyrimNet_SexLab_OrgasmEngine.IsManaged(hook_thread.Positions[0])
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sl_scene.OrgasmCombined()
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent 

; Used for SLSO.esp orgasm handling
; SexLab PushForm sends attached-script type (e.g. WIDeadBodyCleanupScript); receive Form then cast.
Event OrgasmIndividual(Form akForm, int full_enjoyment, int num_orgasms)
    Int prof_id = SkyrimNet_SexLab_WebUI.Prof_Begin("papyrus", "Scene_Manager.OrgasmIndividual", -1)
    Actor akActor = akForm as Actor
    if !akActor
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif

    ; OrgasmEngine scenes: SexLab's own trigger is off, so this is either our ForceOrgasm (already
    ; narrated in Scene.Orgasm_ApplyGroup) or another plugin calling SexLab's orgasm directly. Record the
    ; latter in the engine (reset, count, cooldown, HUD flash, events) and narrate it once. With
    ; sexlab.enjoyment.engine_disabled SexLab's trigger is on, and its orgasms take this same path.
    if SkyrimNet_SexLab_OrgasmEngine.IsManaged(akActor)
        if SkyrimNet_SexLab_OrgasmEngine.ConsumeOwnOrgasm(akActor)
            SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
            return
        endif
        SkyrimNet_SexLab_OrgasmEngine.NoteExternalOrgasm(akActor, "sexlab")
        if main.handler_dom.IsDOMSlave(akActor)
            SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
            return
        endif
        SkyrimNet_SexLab_Scene ext_scene = GetSceneByActor(akActor)
        if ext_scene != None
            ext_scene.Mirror_Rebaseline(akActor)
            ext_scene.OrgasmIndividual(akActor, full_enjoyment, -1, true)
        endif
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif

    sslSystemConfig config = (SexLab as Quest) as sslSystemConfig
    if !config.SeparateOrgasms
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif

    ; DOM handles it's own orgasms
    if main.handler_dom.IsDOMSlave(akActor)
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif 

    SkyrimNet_SexLab_Scene sl_scene = GetSceneByActor(akActor)
    if sl_scene == None
        Trace("OrgasmIndividual","Scene is none for actor: "+akActor.GetDisplayName())
        SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
        return
    endif
    sl_scene.OrgasmIndividual(akActor, full_enjoyment, num_orgasms) 
    SkyrimNet_SexLab_WebUI.Prof_End(prof_id, "")
EndEvent

int Function GettotalOrgasms(Actor akActor)
    SkyrimNet_SexLab_Scene sl_scene = GetSceneByActor(akActor)
    if sl_scene == None 
        return 0 
    endif 
    return sl_scene.GettotalOrgasms(akActor)
EndFunction

; True if akActor's scene position has no_orgasm set, even when the scene can't be reached (e.g.
; right after a load). Key is Scene.psc's persist_prefix + "no_orgasm"; cleared by Scene.Release.
bool Function IsNoOrgasmPersisted(Actor akActor)
    return StorageUtil.GetIntValue(akActor, "skyrimnet_sexlab_pos_no_orgasm", 0) == 1
EndFunction

Function OrgasmCustom(Actor akActor, String msg)
    sslThreadController thread = GetThreadByActor(akActor, true)
    SkyrimNet_SexLab_Scene sl_scene = None
    if thread != None
        sl_scene = GetSceneByThread(thread, true, false)
    endif
    if sl_scene == None
        sl_scene = FindSceneByActorInThreadScene(akActor)
    endif
    if sl_scene == None 
        Trace("OrgasmCustom", "--- scene is None for "+GetDisplayName(akActor)+", aborting")
        return 
    endif 
    Trace("OrgasmCustom", "--- "+GetDisplayName(akActor)+" "+msg)
    sl_scene.OrgasmCustom(akActor, msg + ". "+GetDisplayName(akActor)+" is orgasming.")
EndFunction



; ------------------------------------------------------
; JSON 
; ------------------------------------------------------
; Kept for SkyrimNet_DOM (SkyrimNet_DOM_Actions.SaveThreadsJson after masturbate start / stop).
Function SaveThreadsJson()
    PushDomThreads()
EndFunction

; DOM threads (solo masturbation is not a SexLab thread) for sexlab_get_threads / threads.json.
; Pushed on DOM behaviour changes; C++ adds the speaker fields per call.
Function PushDomThreads()
    if main == None
        Trace("PushDomThreads","main is None")
        return
    endif
    int threads_dom = 0
    if main.handler_dom
        threads_dom = main.handler_dom.GetThreads()
    endif
    int threads_array = SNSL_JArray.object()
    int dom_count = 0
    int dom_kept = 0
    if threads_dom
        ; Still JContainers (SkyrimNet_DOM): retain for the enrich loop and its JSON bridge.
        JValue.retain(threads_dom)
        dom_count = JArray.count(threads_dom)
        int i = dom_count - 1
        while i >= 0
            int thread = JArray.getObj(threads_dom, i)
            if JMap.getStr(thread, "description") != ""
                ; Enrich actors for prompts without SetActor StorageUtil / orgasm side effects
                int actor_objs = JMap.getObj(thread, "actors")
                int j = JArray.count(actor_objs) - 1
                while j >= 0
                    int actor_obj = JArray.getObj(actor_objs, j)
                    Actor a = JMap.getForm(actor_obj, "form") as Actor
                    if a != None
                        EnrichActorObjForJson(actor_obj, a)
                    endif
                    j -= 1
                endwhile
                AddStrIfNotDefined(thread, "location", "floor")
                AddStrIfNotDefined(thread, "style", "normal")
                int thread_snsl = SNSL_JValue.objectFromPrototype(ObjectToLowerCaseKeyJson(thread))
                if thread_snsl
                    SNSL_JArray.addObj(threads_array, thread_snsl)
                endif
                dom_kept += 1
            endif
            i -= 1
        endwhile
        JValue.release(threads_dom)
    endif
    SkyrimNet_SexLab_Decorators.Threads_SetDom(SNSL_JValue.dump(threads_array))
    SNSL_JValue.release(threads_array)
    Trace("PushDomThreads", "dom threads:"+dom_count+" kept:"+dom_kept)
EndFunction

; Prompt-safe actor fields for DOM threads. No StorageUtil / SexLab thread mutation.
Function EnrichActorObjForJson(int actor_obj, Actor akActor)
    if actor_obj == 0 || akActor == None
        return
    endif
    JMap.setStr(actor_obj, "uuid", UuidToDecimalString(SkyrimNetApi.GetEntityUUID(akActor)))
    JMap.setStr(actor_obj, "formid", akActor.GetFormID())
    AddStrIfNotDefined(actor_obj, "name", akActor.GetDisplayName())
    if !JMap.hasKey(actor_obj, "victim")
        JMap.setInt(actor_obj, "victim", 0)
    endif
    if !JMap.hasKey(actor_obj, "arousal")
        JMap.setInt(actor_obj, "arousal", -1)
    endif
    if !JMap.hasKey(actor_obj, "notice_level")
        JMap.setStr(actor_obj, "notice_level", "nothing")
    endif
    if !JMap.hasKey(actor_obj, "creature_description")
        JMap.setStr(actor_obj, "creature_description", "")
    endif
    if !JMap.hasKey(actor_obj, "is_hermaphrodiate")
        JMap.setInt(actor_obj, "is_hermaphrodiate", 0)
    endif
    if !JMap.hasKey(actor_obj, "wearing_strapon")
        JMap.setInt(actor_obj, "wearing_strapon", 0)
    endif
    if !JMap.hasKey(actor_obj, "speaking_modifiers")
        JMap.setObj(actor_obj, "speaking_modifiers", JArray.object())
    endif
    if main != None && main.handler_dom.IsDOMSlave(akActor)
        JMap.setInt(actor_obj, "dom_slave", 1)
    else
        JMap.setInt(actor_obj, "dom_slave", 0)
    endif
EndFunction

Function AddStrIfNotDefined(int obj, String key_, String value)
    if JMap.hasKey(obj, key_)
        return
    endif
    JMap.setStr(obj, key_, value)
EndFunction

String Function GetStyleDialog(String msg) global
    String[] buttons = new String[4]
    buttons[0] = "forcefully"
    buttons[1] = "normally"
    buttons[2] = "gently"
    buttons[3] = "silently"
    return SkyMessage.ShowArray(msg, buttons, getIndex=False) as String
EndFunction

; ----------------------------------------------------------------------------------------------------
; Check if actor is busy
; ----------------------------------------------------------------------------------------------------

bool Function IsBusy(Actor akActor) 
    if akActor == None 
        Trace("IsActorBusy","akActor is None")
        return false
    endif

    if akActor.IsDead() || akActor.IsInCombat() 
        return true 
    endif 

    if sexlab.IsActorActive(akActor) 
        return true 
    endif 

    if OstimActorCountFaction != None && akActor.IsInFaction(OStimActorCountFaction)
        return true 
    endif

    ; AnimEngine scenes are not SexLab threads: only the registry knows them.
    if SkyrimNetApi.GetConfigBool("Plugin_SkyrimNet_SexLab", "sexlab.scene_registry.enabled", false) && SkyrimNet_SexLab_Registry.Registry_IsBusy(akActor)
        return true
    endif

    return false
EndFunction