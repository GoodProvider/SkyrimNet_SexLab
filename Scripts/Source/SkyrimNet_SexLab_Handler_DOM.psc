Scriptname SkyrimNet_SexLab_Handler_DOM extends SkyrimNet_SexLab_Handler_DOM_Interface 

SkyrimNet_SexLab_Scene_Manager manager 

import SkyrimNet_SexLab_Utilities

String storage_actor_orgasm_total_key = "skyrimnet_sexlab_domactor_orgasm_total"
String storage_actor_orgasm_message_key = "skyrimnet_sexlab_domactor_orgasm_message"
String storage_behaviour_key = "skyrimnet_sexlab_dom_behaviour"
; The last non-zero step share: the size of the next step roll (HUD %, list).
String storage_last_share_key = "skyrimnet_sexlab_dom_last_share"
; Scene.Engine_SetSkills: 1 when the slave's position expects an orgasm in the current animation.
String storage_scene_expected_key = "skyrimnet_sexlab_dom_scene_expected"



int actors_obj = 0


Function Trace(String func, String msg, Bool notification=False)
    String logged = SkyrimNet_SexLab_WebUI.TraceLog("SkyrimNet_SexLab_Handler_DOM", func, msg)
    if notification
        Debug.Notification(msg)
    endif 
EndFunction



bool Function Setup()
    Bool links_ok = Setup_CheckLinks()
    if !links_ok
        return False
    endif

    SkyrimNet_SexLab_Main main = Game.GetFormFromFile(0x000800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Main
    main.handler_dom = self

    Trace("Setup", "Success")

    if actors_obj == 0 
        actors_obj = JArray.object()
        Jvalue.retain(actors_obj)
    endif

    UnRegisterForModEvent("DOMOnBehaviourChange")
    RegisterForModEvent("DOMOnBehaviourChange", "OnBehaviourChange")
    Trace("Setup", "--- registered DOMOnBehaviourChange")

    return True 
endFunction

Bool Function Setup_CheckLinks()
    Bool links_ok = true

    manager = Game.GetFormFromFile(0x000800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Scene_Manager
    if manager == None 
        links_ok = false
    endif 

    ; Light Dom presence check (call sites use SkyrimNet_DOM_API, not a local Actions property)
    if Game.GetModByName("SkyrimNet_DOM.esp") == 255
        links_ok = false
    endif

    SkyrimNet_SexLab_Main main = Game.GetFormFromFile(0x000800, "SkyrimNet_SexLab.esp") as SkyrimNet_SexLab_Main
    if main == None
        links_ok = false
    endif

    return links_ok
EndFunction



; Checks if the actor is a dom slave 

Bool Function IsDOMSlave(Actor akActor)

    if akActor == None

        return false

    endif

    return SkyrimNet_DOM_API.IsDOMSlave(akActor)

EndFunction

Function SeedPunishReasons(Actor akActor)
    if akActor == None
        return
    endif
    SkyrimNet_DOM_API.PanelPunishReasons(akActor)
EndFunction

; OrgasmEngine (Effect_DomRefusedSex): the slave refused to change its strategy -> DOM reason "refusing to have sex".
; Skipped while the reason is still open (DOM dedupes the slot, but the API would repeat its "Reason to Punish" event).
; Then re-seeds the Punish panel so the DOM text shows mid-scene.
Function AddRefusedSexReason(Actor superior, Actor slaveActor)
    String reason = "refusing to have sex"
    DOM_Actor slave = SkyrimNet_DOM_API.GetSlave("SkyrimNet_SexLab_Handler_DOM", "AddRefusedSexReason", slaveActor) as DOM_Actor
    if slave == None || slave.mind == None
        return
    endif
    if SkyrimNet_DOM_API.OpenPunishReasons(slaveActor).Find(reason) >= 0
        Trace("AddRefusedSexReason", slaveActor.GetDisplayName() + " already has '" + reason + "'")
        return
    endif
    SkyrimNet_DOM_API.AddPunishmentReason("SkyrimNet_SexLab_Handler_DOM", "AddRefusedSexReason", superior, slaveActor, slave, reason)
    SkyrimNet_DOM_API.PanelPunishReasons(slaveActor)
    Trace("AddRefusedSexReason", slaveActor.GetDisplayName() + " added '" + reason + "'")
EndFunction



String Function HandleOrgasmDenied(Actor akActor)

    DOM_Actor slave = SkyrimNet_DOM_API.GetSlave("SkyrimNet_SexLab_Handler_DOM", "HandleOrgasmDenied", akActor) as Dom_Actor

    if slave != None && slave.mind != None 


        if slave.mind.arousal_factor > 120
            return akActor.GetDisplayName()+"'s body and mind scream for release, but was denied an orgasm. "
        elseif slave.mind.arousal_factor > 99
            return akActor.GetDisplayName()+"'s body hungers release, but was denied an orgasm. "
        elseif slave.mind.arousal_factor > 80
            return akActor.GetDisplayName()+"'s body yearns for release, but was denied an orgasm. "
        elseif slave.mind.arousal_factor > 50
            return akActor.GetDisplayName()+" is aroused, but did not orgasm. "
        else 
            return akActor.GetDisplayName()+" did not orgasm. "
        endif 

    endif 

    return ""

EndFunction


Function DOMSlave_Orgasmed(Actor slave, String msg)
    if slave == None 
        Trace("DOMSlave_Orgasmed","slave is None, aborting")
        return
    endif
    ; Player-climax tease from DOM_Mind — not a slave orgasm. Do not OrgasmCustom / DN.
    if StringUtil.Find(msg, "squirms under your grasp") >= 0 || StringUtil.Find(msg, "your orgasm submerges you") >= 0
        Trace("DOMSlave_Orgasmed", "--- skip player-orgasm tease for "+GetDisplayName(slave)+": "+msg)
        return
    endif
    if manager == None 
        Trace("DOMSlave_Orgasmed","--- manager is None, aborting")
        return
    elseif !manager.sexlab.IsActorActive(slave) || manager.GetSceneByActor(slave) == None
        ; Scene unreachable (e.g. just after a load): the delayed fallback narrates directly and
        ; would bypass Scene.OrgasmCustom's no_orgasm gate, so check the persisted flag here.
        if manager.IsNoOrgasmPersisted(slave)
            Trace("DOMSlave_Orgasmed", "--- "+GetDisplayName(slave)+" has no_orgasm, dropping delayed melt")
            return
        endif
        DelayMeltNarration(slave, msg)
    else
        ; DOM rolls its own orgasm (e.g. handleSexOrgasm on SexLab's OrgasmStart) and ignores the deny.
        ; Scene.OrgasmCustom drops the narration, so drop it here too, before the engine records it:
        ; otherwise the HUD flashes, counts and resets enjoyment for an orgasm nobody hears about.
        if manager.GetSceneByActor(slave).IsOrgasmDenied(slave)
            Trace("DOMSlave_Orgasmed", "--- "+GetDisplayName(slave)+" orgasm denied, melt not recorded: "+msg)
            return
        endif
        ; OrgasmEngine: count, cooldown, HUD flash, SkyrimNet_SexLab_Orgasm event. DOM's text still narrates.
        if SkyrimNet_SexLab_OrgasmEngine.IsManaged(slave)
            SkyrimNet_SexLab_OrgasmEngine.NoteExternalOrgasm(slave, "dom")
        endif
        Trace("DOMSlave_Orgasmed", "--- OrgasmCustom for "+GetDisplayName(slave)+": "+msg)
        manager.OrgasmCustom(slave, msg)
    endif
EndFunction

Function DelayMeltNarration(Actor slave, String msg)
    ; Store the raw melt text. OnUpdate retries OrgasmCustom (Manager adds the
    ; gate); only the unreachable-scene fallback appends " is orgasming." here.
    Trace("DOMSlave_Orgasmed", "--- delayed melt DN for "+GetDisplayName(slave))
    int total = StorageUtil.GetIntValue(slave, storage_actor_orgasm_total_key, 0)
    if total == 0 
        StorageUtil.SetIntValue(slave, storage_actor_orgasm_total_key, 1)
        StorageUtil.SetStringValue(slave, storage_actor_orgasm_message_key, msg)
        JArray.addForm(actors_obj, slave)
    else
        total += 1
        StorageUtil.SetIntValue(slave, storage_actor_orgasm_total_key, total)
    endif
    RegisterForSingleUpdate(1.0)
EndFunction

Event OnUpdate() 
    Form[] objs = JArray.asFormArray(actors_obj)
    int i = 0 
    int count = objs.Length
    String narration = ""
    Actor sender = None 
    Actor receiver = None 
    while i < count
        Actor slave = objs[i] as Actor
        int total = StorageUtil.GetIntValue(slave, storage_actor_orgasm_total_key, 0)
        String msg = StorageUtil.GetStringValue(slave, storage_actor_orgasm_message_key, "")
        StorageUtil.UnsetIntValue(slave, storage_actor_orgasm_total_key)
        StorageUtil.UnsetStringValue(slave, storage_actor_orgasm_message_key)

        ; Prefer rejoining the SexLab scene so totals / Combined window stay in sync.
        if slave != None && manager != None && manager.sexlab.IsActorActive(slave) && manager.GetSceneByActor(slave) != None
            Trace("OnUpdate", "--- retry OrgasmCustom for "+GetDisplayName(slave))
            manager.OrgasmCustom(slave, msg)
        else
            if sender == None 
                sender = slave
            elseif receiver == None 
                receiver = slave
            endif
            if total > 0 
                msg += " "+GetDisplayName(slave)+" is orgasming. "
                if total > 1 
                    msg += total+" times, over and over again." 
                endif 
            endif
            narration += msg+". "
        endif
        i += 1 
    endwhile 
    JArray.clear(actors_obj)
    if narration != "" 
        DirectNarration(narration, sender, receiver, purge_dialogue=true)
    endif
EndEvent


Bool Function Orgasm_Desired(Actor akActor)

    DOM_Actor slave = SkyrimNet_DOM_API.GetSlave("SkyrimNet_SexLab_Handler_DOM", "Orgasm_Desired", akActor) as Dom_Actor

    return slave != None && slave.mind != None && slave.mind.is_aroused_for > 0

EndFunction


; ------------------------------------------------------------
; OrgasmEngine DOM support. The engine raises DOM's arousal instead of enjoyment; the HUD
; meter is computed from the values DOM_Mind.IsOrgasmingAfterArousal uses; DOM rolls and decides.
; ------------------------------------------------------------

DOM_Mind Function GetMind(Actor akActor, String func)
    if akActor == None
        return None
    endif
    DOM_Actor slave = SkyrimNet_DOM_API.GetSlave("SkyrimNet_SexLab_Handler_DOM", func, akActor) as DOM_Actor
    if slave == None
        return None
    endif
    return slave.mind
EndFunction

Function AddArousal(Actor akActor, float delta)
    DOM_Mind mind = GetMind(akActor, "AddArousal")
    if mind == None || delta == 0.0
        return
    endif
    if delta > 0.0
        ; An aroused slave also tops up is_aroused_for (1 point = 1 tick) to DOM's plateau max. The full delta
        ; always goes to arousal_factor, so one press moves the HUD bar by the same amount in every step.
        int aroused = mind.is_aroused_for
        if aroused > 0
            int plateau_max = (mind.PRISM_Sensuality * 0.5 + mind.submission * 0.5) as int
            if aroused < plateau_max
                float room = (plateau_max - aroused) as float
                float used = delta
                if used > room
                    used = room
                endif
                mind.is_aroused_for = aroused + (used as int)
                Trace("AddArousal", GetDisplayName(akActor)+" aroused_for:"+aroused+"->"+mind.is_aroused_for+" max:"+plateau_max)
            endif
        endif
        mind.IncreaseArousal(delta, mind.MOD_SocialBoldness)
    else
        float af = mind.arousal_factor + delta
        if af < 0.0
            af = 0.0
        endif
        mind.arousal_factor = af
    endif
EndFunction

; The best modifier among the acts played so far; 0 when none.
float Function PlayedBase(DOM_Mind mind, Actor akActor)
    float base = 0.0
    if mind.hadVaginalSex
        base = mind.MOD_Vaginal
    endif
    if mind.hadAnalSex && mind.MOD_Anal > base
        base = mind.MOD_Anal
    endif
    if mind.hadOralSex && mind.MOD_Oral > base
        base = mind.MOD_Oral
    endif
    ; DOM's act multipliers only know the Vaginal / Anal / Oral tags. An orgasm-expected position in another
    ; act (APFisting: Pussy, Fisting) had base 0, so no step roll could land (2026-11-28 log). Use the lowest
    ; of the three; DOM's had*Sex flags stay off, so its training and virginity do not change.
    if base <= 0.0 && SceneExpected(akActor)
        base = mind.MOD_Vaginal
        if mind.MOD_Anal < base
            base = mind.MOD_Anal
        endif
        if mind.MOD_Oral < base
            base = mind.MOD_Oral
        endif
    endif
    return base
EndFunction

bool Function SceneExpected(Actor akActor)
    return akActor != None && StorageUtil.GetIntValue(akActor, storage_scene_expected_key, 0) == 1
EndFunction

; DOM_Mind.IsOrgasmingAfterArousal's additive terms before the arousal multiplier, without its random
; ones, with handleSexOrgasm's act base. share < 1: a step roll's slice of the act (StepRoll).
float Function ScoreBase(DOM_Mind mind, Actor akActor, float share = 1.0)
    float base = PlayedBase(mind, akActor)
    float speed = 0.25
    if mind.DOM01 != None
        speed = mind.DOM01.train_speed_orgasm
        if mind.DOM01.DOMSexlab != None && mind.DOM01.DOMSexlab.separateOrgasmToggle
            base = 1000.0
        endif
    endif
    float chance = base * share * mind.MOD_Orgasm * speed
    if chance > 0.5
        chance = 0.5 + (chance - 0.5) / 20.0
    endif
    if IsMale(akActor)
        chance = chance * 2.0 + 0.1
    endif
    chance += mind.getArousalBonus()
    if mind.WasWarned(20) || mind.WasWarned(21)
        chance += 0.1
    endif
    if mind.whipping_active && (mind.whipping_reason == 20 || mind.whipping_reason == 21)
        chance += 0.1
    endif
    DOM_Actor slave_alias = mind.actor_alias
    if slave_alias != None
        ; DOM reads abuse_type == "sex" (a private variable); not sex_is_non_consensual stands in for it.
        if !slave_alias.canAnimate && !mind.sex_is_non_consensual && slave_alias.has_sex_with_player
            chance += 0.1
            if mind.number_of_sex == 0
                chance += 0.1
            endif
        endif
        if mind.number_of_sex == 0 && slave_alias.has_sex_with_player
            chance += 0.1
        endif
        if mind.number_of_sexformoney == 0 && slave_alias.has_sex_for_money
            chance += 0.1
        endif
    endif
    chance += mind.number_of_orgasm * 0.01
    return chance
EndFunction

; The roll's end terms, applied after the random additions.
float Function ApplyArousalTerms(DOM_Mind mind, float additive)
    float chance = additive * (1.0 + mind.arousal_factor / 1000.0)
    chance += mind.submission / 1000.0
    chance += mind.love_desire / 200.0
    return chance
EndFunction

float Function Clamp01(float value)
    if value > 1.0
        return 1.0
    elseif value < 0.0
        return 0.0
    endif
    return value
EndFunction

; Everything in DOM's roll that is not random, summed: the score the random roll is compared against.
float Function EstimateChance(DOM_Mind mind, Actor akActor)
    return ApplyArousalTerms(mind, ScoreBase(mind, akActor))
EndFunction

; Fills probs / adds (3 slots each) with DOM's should_be_noorgasm additions: probability of each outcome and its addition.
Function ControlOutcomes(DOM_Mind mind, float[] probs, float[] adds)
    probs[0] = 1.0
    adds[0] = 0.0
    if !mind.should_be_noorgasm
        return
    endif
    float sub = mind.submission
    float pSub = Clamp01(sub / 100.0)
    float pLove = Clamp01(mind.love_desire / 100.0)
    float p = pSub
    float hit
    float miss
    if mind.IsDevoted()
        if mind.was_allowed_toorgasm
            if sub >= 100.0
                p = pLove
                hit = 0.35
                miss = 0.25
            else
                hit = 0.2
                miss = 0.15
            endif
        elseif sub >= 100.0
            p = pLove
            hit = -0.35
            miss = -0.25
        else
            hit = -0.2
            miss = -0.15
        endif
    elseif mind.was_allowed_toorgasm
        hit = 0.15
        miss = 0.1
    else
        hit = -0.15
        miss = 0.2
    endif
    probs[0] = p
    adds[0] = hit
    probs[1] = 1.0 - p
    adds[1] = miss
EndFunction

; Probability (0-1) that IsOrgasmingAfterArousal's next roll succeeds: its random additions (orgasm control,
; whipping submissive, rapture oath) averaged over their outcomes; 0 when it cannot roll.
; share 1: the full end-of-act roll. Smaller: a step roll.
float Function RollProbability(DOM_Mind mind, Actor akActor, float share = 1.0)
    if mind.is_aroused_for <= 0 || IsRefractory(mind, akActor)
        return 0.0
    endif
    float base = ScoreBase(mind, akActor, share)

    float[] cP = Utility.CreateFloatArray(3, 0.0)
    float[] cA = Utility.CreateFloatArray(3, 0.0)
    ControlOutcomes(mind, cP, cA)

    float[] wP = Utility.CreateFloatArray(2, 0.0)
    float[] wA = Utility.CreateFloatArray(2, 0.0)
    wP[0] = 1.0
    if mind.whipping_active
        wP[0] = 1.0 - Clamp01(mind.PRISM_Submissivity)
        wP[1] = Clamp01(mind.PRISM_Submissivity)
        wA[1] = 0.1
    endif

    float[] rP = Utility.CreateFloatArray(3, 0.0)
    float[] rA = Utility.CreateFloatArray(3, 0.0)
    rP[0] = 1.0
    if mind.promiseOath == "rapture"
        float pSub = Clamp01(mind.submission / 100.0)
        float pSens = Clamp01(mind.PRISM_Sensuality / 100.0)
        rP[0] = 1.0 - pSub - (1.0 - pSub) * pSens
        rP[1] = pSub
        rA[1] = 0.1
        rP[2] = (1.0 - pSub) * pSens
        rA[2] = 0.2
    endif

    float total = 0.0
    int i = 0
    while i < 3
        int j = 0
        while j < 2
            int k = 0
            while k < 3
                float p = cP[i] * wP[j] * rP[k]
                if p > 0.0
                    total += p * Clamp01(ApplyArousalTerms(mind, base + cA[i] + wA[j] + rA[k]))
                endif
                k += 1
            endwhile
            j += 1
        endwhile
        i += 1
    endwhile
    return Clamp01(total)
EndFunction

float Function OrgasmProbability(Actor akActor)
    DOM_Mind mind = GetMind(akActor, "OrgasmProbability")
    if mind == None
        return 0.0
    endif
    return RollProbability(mind, akActor)
EndFunction

; The chance the next step roll succeeds. share > 0 becomes the size used from now on.
float Function StepProbability(Actor akActor, float share)
    DOM_Mind mind = GetMind(akActor, "StepProbability")
    if mind == None
        return 0.0
    endif
    if share > 0.0
        StorageUtil.SetFloatValue(akActor, storage_last_share_key, share)
    endif
    return RollProbability(mind, akActor, StorageUtil.GetFloatValue(akActor, storage_last_share_key, 0.0))
EndFunction

bool Function IsMale(Actor akActor)
    ActorBase base = akActor.GetLeveledActorBase()
    return base != None && base.GetSex() == 0
EndFunction

; DOM refuses a second orgasm this soon (male: while enraptured; female: first 4 ticks of it).
bool Function IsRefractory(DOM_Mind mind, Actor akActor)
    int enraptured = mind.is_enraptured_for
    if enraptured <= 0
        return false
    endif
    if IsMale(akActor)
        return true
    endif
    int enraptured_max = (mind.MOD_Orgasm * 10.0 + mind.submission * 0.5) as int
    if enraptured_max < 4
        enraptured_max = 4
    endif
    return enraptured > enraptured_max - 4
EndFunction

; The 0-100 level the engine, the SexLab mirror and the prompts read, from DOM's real state and not from arousal
; alone: a slave can orgasm at 37 arousal once aroused, and cannot at 98 before. Bands match the prompts':
; under 25 not aroused, 25-49 can become aroused, 50 and up aroused. Chance 0.5 is the top: the highest band seen in play.
float Function DomLevel(Actor akActor)
    DOM_Mind mind = GetMind(akActor, "DomLevel")
    if mind == None
        return 0.0
    endif
    if IsRefractory(mind, akActor)
        return 15.0
    endif
    if mind.is_aroused_for > 0
        float scaled = RollProbability(mind, akActor) / 0.5
        if scaled > 1.0
            scaled = 1.0
        endif
        return 50.0 + 49.0 * scaled
    endif
    float arousal = mind.arousal_factor
    if arousal >= 100.0
        float over = (arousal - 100.0) / 100.0
        if over > 1.0
            over = 1.0
        endif
        return 25.0 + 24.0 * over
    endif
    if arousal < 0.0
        arousal = 0.0
    endif
    return arousal * 0.24
EndFunction

; An ask / order / punishment to this slave with no decision (SkyrimNet off, decisions off or failed): DOM's obedience
; roll. Mirrors SkyrimNet_DOM_Obedience.RollOrder, but passes strength to WillObey: it scales DOM's refusal chance
; (facet x (1 - training) x strength), so a lower strength obeys more often (ask 1.0, order 0.75, punishment 0.5).
; True when there is nothing to roll against.
Bool Function RollOrder(Actor superior, Actor slave, float strength = 1.0)
    if slave == None || !SkyrimNet_DOM_Obedience.NativeReady()
        return true
    endif
    DOM_Actor da = SkyrimNet_DOM_API.GetSlave("SkyrimNet_SexLab_Handler_DOM", "RollOrder", slave, false) as DOM_Actor
    if da == None || da.mind == None
        return true
    endif
    if superior == None
        superior = Game.GetPlayer()
    endif
    String kind = "masturbate_harder"
    int reason = SkyrimNet_DOM_Native.KindReason(kind)
    int facet = SkyrimNet_DOM_Native.KindFacet(kind)
    int training = SkyrimNet_DOM_Native.KindTraining(kind)
    ; pass all 6 args: defaults are filled at our compile time
    Bool obeyed = da.mind.WillObey(reason, facet, training, strength, false, true)
    if !obeyed
        da.ChooseAnswerNo(superior)
    endif
    Trace("RollOrder", slave.GetDisplayName()+" strength="+strength+" obeyed="+obeyed)
    return obeyed
EndFunction

; The HUD bar's total: DOM's arousal. Each hundred is one step; the bar's height is the position inside the step.
float Function DomArousal(Actor akActor)
    DOM_Mind mind = GetMind(akActor, "DomArousal")
    if mind == None
        return 0.0
    endif
    return mind.arousal_factor
EndFunction

; The step's label, from DOM's real state and not from the hundreds: a lust potion can arouse a slave below 100.
String Function StepLabel(DOM_Mind mind, Actor akActor)
    if IsRefractory(mind, akActor)
        return "just orgasmed"
    endif
    if mind.is_aroused_for <= 0
        if mind.arousal_factor < 100.0
            return "orgasm impossible"
        endif
        return "impossible, can become aroused"
    endif
    float chance = RollProbability(mind, akActor)
    if chance < 0.25
        return "orgasm possible, low"
    elseif chance < 0.5
        return "orgasm possible, moderate"
    elseif chance < 0.75
        return "orgasm likely"
    endif
    return "orgasm very likely"
EndFunction

String Function DomStepLabel(Actor akActor)
    DOM_Mind mind = GetMind(akActor, "DomStepLabel")
    if mind == None
        return ""
    endif
    String label = StepLabel(mind, akActor)
    ; A melt while denied is not recorded (DOMSlave_Orgasmed), but DOM is still refractory from it.
    if label == "just orgasmed" && manager != None
        SkyrimNet_SexLab_Scene sl_scene = manager.GetSceneByActor(akActor)
        if sl_scene != None && sl_scene.IsOrgasmDenied(akActor)
            return "orgasm denied"
        endif
    endif
    return label
EndFunction

Bool Function CouldOrgasm(Actor akActor)
    DOM_Mind mind = GetMind(akActor, "CouldOrgasm")
    if mind == None || IsRefractory(mind, akActor)
        return false
    endif
    if mind.is_aroused_for <= 0 && mind.arousal_factor < 100.0
        return false
    endif
    return EstimateChance(mind, akActor) > 0.0
EndFunction

; ---- DOM enjoyment list (sexlab.hud.dom_enjoyment, docs/developers/webui.md) ----
; Adds a row at n and returns the next index. Row kinds: 0 neutral (gates, inputs), 1 adds to the threshold,
; 2 the roll or a term decided by a random check, 3 text only. All-zero rows are skipped unless always.
int Function BreakdownRow(String[] labels, float[] lows, float[] highs, int[] kinds, int n, String label, float low, float high, int kind, bool always)
    if n >= labels.Length || (low == 0.0 && high == 0.0 && !always)
        return n
    endif
    labels[n] = label
    lows[n] = low
    highs[n] = high
    kinds[n] = kind
    return n + 1
EndFunction

float Function OutcomeLow(float[] probs, float[] adds)
    float lowest = 0.0
    bool found = false
    int i = 0
    while i < probs.Length
        if probs[i] > 0.0 && (!found || adds[i] < lowest)
            lowest = adds[i]
            found = true
        endif
        i += 1
    endwhile
    return lowest
EndFunction

float Function OutcomeHigh(float[] probs, float[] adds)
    float highest = 0.0
    bool found = false
    int i = 0
    while i < probs.Length
        if probs[i] > 0.0 && (!found || adds[i] > highest)
            highest = adds[i]
            found = true
        endif
        i += 1
    endwhile
    return highest
EndFunction

; Read-only: walks the terms of ScoreBase / RollProbability in DOM's order, so the HUD's numbers can be compared
; with everything behind them. Contributions and random terms add up to the threshold range.
Function PushEnjoymentBreakdown(Actor akActor)
    DOM_Mind mind = GetMind(akActor, "PushEnjoymentBreakdown")
    if mind == None
        return
    endif
    String[] labels = new String[40]
    float[] lows = new float[40]
    float[] highs = new float[40]
    int[] kinds = new int[40]
    int n = 0

    ; The bar: these rows add up to the bar total, in arousal points.
    float total = mind.arousal_factor
    float start = StorageUtil.GetFloatValue(akActor, DomLedgerKey("start"), 0.0)
    float prepaid = StorageUtil.GetFloatValue(akActor, DomLedgerKey("prepaid"), 0.0)
    float steps = StorageUtil.GetFloatValue(akActor, DomLedgerKey("steps"), 0.0)
    float aroused = StorageUtil.GetFloatValue(akActor, DomLedgerKey("arouse"), 0.0)
    float calmed = StorageUtil.GetFloatValue(akActor, DomLedgerKey("calm"), 0.0)
    float other = total - start - prepaid - steps - aroused - calmed
    if Math.Abs(other) < 0.005
        other = 0.0
    endif
    n = BreakdownRow(labels, lows, highs, kinds, n, "arousal at scene start", start, start, 1, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "DOM's scene adds, prepaid", prepaid, prepaid, 1, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "scene steps", steps, steps, 1, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "Arouse", aroused, aroused, 1, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "Calm", calmed, calmed, 1, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "DOM and decay", other, other, 1, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "bar total", total, total, 0, true)
    int stepIndex = Math.Floor(total / 100.0)
    float needed = (stepIndex + 1) * 100.0 - total
    n = BreakdownRow(labels, lows, highs, kinds, n, "needed for next step", needed, needed, 0, true)
    n = BreakdownRow(labels, lows, highs, kinds, n, "step " + (stepIndex + 1) + ": " + StepLabel(mind, akActor), 0.0, 0.0, 3, true)

    float base = PlayedBase(mind, akActor)
    float speed = 0.25
    bool separateBase = false
    if mind.DOM01 != None
        speed = mind.DOM01.train_speed_orgasm
        if mind.DOM01.DOMSexlab != None && mind.DOM01.DOMSexlab.separateOrgasmToggle
            base = 1000.0
            separateBase = true
        endif
    endif

    ; Fixed contributions.
    float term = base * mind.MOD_Orgasm * speed
    n = BreakdownRow(labels, lows, highs, kinds, n, "act x orgasm x speed", term, term, 1, false)
    float additive = term
    if additive > 0.5
        term = (0.5 + (additive - 0.5) / 20.0) - additive
        n = BreakdownRow(labels, lows, highs, kinds, n, "soft cap above 0.5", term, term, 1, false)
        additive += term
    endif
    if IsMale(akActor)
        term = additive + 0.1
        n = BreakdownRow(labels, lows, highs, kinds, n, "male", term, term, 1, false)
        additive += term
    endif
    term = mind.getArousalBonus()
    n = BreakdownRow(labels, lows, highs, kinds, n, "mood bonus", term, term, 1, false)
    additive += term
    if mind.WasWarned(20) || mind.WasWarned(21)
        n = BreakdownRow(labels, lows, highs, kinds, n, "warned", 0.1, 0.1, 1, false)
        additive += 0.1
    endif
    if mind.whipping_active && (mind.whipping_reason == 20 || mind.whipping_reason == 21)
        n = BreakdownRow(labels, lows, highs, kinds, n, "whipping reason", 0.1, 0.1, 1, false)
        additive += 0.1
    endif
    DOM_Actor slave_alias = mind.actor_alias
    if slave_alias != None
        ; The same stand-in for DOM's private abuse_type as ScoreBase.
        if !slave_alias.canAnimate && !mind.sex_is_non_consensual && slave_alias.has_sex_with_player
            n = BreakdownRow(labels, lows, highs, kinds, n, "restrained", 0.1, 0.1, 1, false)
            additive += 0.1
            if mind.number_of_sex == 0
                n = BreakdownRow(labels, lows, highs, kinds, n, "restrained, first sex", 0.1, 0.1, 1, false)
                additive += 0.1
            endif
        endif
        if mind.number_of_sex == 0 && slave_alias.has_sex_with_player
            n = BreakdownRow(labels, lows, highs, kinds, n, "first sex with player", 0.1, 0.1, 1, false)
            additive += 0.1
        endif
        if mind.number_of_sexformoney == 0 && slave_alias.has_sex_for_money
            n = BreakdownRow(labels, lows, highs, kinds, n, "first sex for money", 0.1, 0.1, 1, false)
            additive += 0.1
        endif
    endif
    term = mind.number_of_orgasm * 0.01
    n = BreakdownRow(labels, lows, highs, kinds, n, "past orgasms", term, term, 1, false)
    additive += term

    float scale = 1.0 + mind.arousal_factor / 1000.0
    term = additive * (scale - 1.0)
    n = BreakdownRow(labels, lows, highs, kinds, n, "arousal multiplier", term, term, 1, false)
    term = mind.submission / 1000.0
    n = BreakdownRow(labels, lows, highs, kinds, n, "submission", term, term, 1, false)
    term = mind.love_desire / 200.0
    n = BreakdownRow(labels, lows, highs, kinds, n, "love", term, term, 1, false)

    float fixedSum = ApplyArousalTerms(mind, additive)
    float estimate = EstimateChance(mind, akActor)
    if Math.Abs(fixedSum - estimate) > 0.001
        Trace("PushEnjoymentBreakdown", "--- "+GetDisplayName(akActor)+" rows sum "+fixedSum+" but EstimateChance is "+estimate)
    endif

    ; Terms decided by their own random check; scaled by the arousal multiplier as DOM applies it after them.
    float[] controlP = Utility.CreateFloatArray(3, 0.0)
    float[] controlA = Utility.CreateFloatArray(3, 0.0)
    ControlOutcomes(mind, controlP, controlA)
    float[] whipP = Utility.CreateFloatArray(2, 0.0)
    float[] whipA = Utility.CreateFloatArray(2, 0.0)
    whipP[0] = 1.0
    if mind.whipping_active
        whipP[0] = 1.0 - Clamp01(mind.PRISM_Submissivity)
        whipP[1] = Clamp01(mind.PRISM_Submissivity)
        whipA[1] = 0.1
    endif
    float[] raptureP = Utility.CreateFloatArray(3, 0.0)
    float[] raptureA = Utility.CreateFloatArray(3, 0.0)
    raptureP[0] = 1.0
    if mind.promiseOath == "rapture"
        float pSub = Clamp01(mind.submission / 100.0)
        float pSens = Clamp01(mind.PRISM_Sensuality / 100.0)
        raptureP[0] = 1.0 - pSub - (1.0 - pSub) * pSens
        raptureP[1] = pSub
        raptureA[1] = 0.1
        raptureP[2] = (1.0 - pSub) * pSens
        raptureA[2] = 0.2
    endif
    float controlLow = OutcomeLow(controlP, controlA) * scale
    float controlHigh = OutcomeHigh(controlP, controlA) * scale
    float whipLow = OutcomeLow(whipP, whipA) * scale
    float whipHigh = OutcomeHigh(whipP, whipA) * scale
    float raptureLow = OutcomeLow(raptureP, raptureA) * scale
    float raptureHigh = OutcomeHigh(raptureP, raptureA) * scale
    n = BreakdownRow(labels, lows, highs, kinds, n, "whipping submissive", whipLow, whipHigh, 2, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "orgasm control", controlLow, controlHigh, 2, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "rapture oath", raptureLow, raptureHigh, 2, false)

    String blocked = ""
    if mind.is_aroused_for <= 0
        blocked = "blocked: not aroused"
    elseif IsRefractory(mind, akActor)
        blocked = "blocked: just orgasmed"
    endif

    n = BreakdownRow(labels, lows, highs, kinds, n, "roll", 0.0, 1.0, 2, false)
    if blocked == ""
        float rangeLow = fixedSum + controlLow + whipLow + raptureLow
        float rangeHigh = fixedSum + controlHigh + whipHigh + raptureHigh
        if rangeLow != rangeHigh
            n = BreakdownRow(labels, lows, highs, kinds, n, "threshold range", rangeLow, rangeHigh, 1, false)
        endif
    endif
    float threshold = RollProbability(mind, akActor)
    n = BreakdownRow(labels, lows, highs, kinds, n, "full roll chance", threshold, threshold, 1, false)

    ; Most syncs carry no share, so the step rows use the last one seen.
    float lastShare = StorageUtil.GetFloatValue(akActor, storage_last_share_key, 0.0)
    if blocked == "" && lastShare > 0.0 && base > 0.0
        n = BreakdownRow(labels, lows, highs, kinds, n, "last step share", lastShare, lastShare, 0, false)
        float stepThreshold = RollProbability(mind, akActor, lastShare)
        n = BreakdownRow(labels, lows, highs, kinds, n, "next step roll (HUD chance)", stepThreshold, stepThreshold, 1, false)
    endif

    ; Inputs: not added to anything above. Only the acts played count towards the roll.
    n = BreakdownRow(labels, lows, highs, kinds, n, "aroused for", mind.is_aroused_for, mind.is_aroused_for, 0, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "enraptured for", mind.is_enraptured_for, mind.is_enraptured_for, 0, false)
    if mind.hadVaginalSex
        n = BreakdownRow(labels, lows, highs, kinds, n, "vaginal", mind.MOD_Vaginal, mind.MOD_Vaginal, 0, false)
    endif
    if mind.hadAnalSex
        n = BreakdownRow(labels, lows, highs, kinds, n, "anal", mind.MOD_Anal, mind.MOD_Anal, 0, false)
    endif
    if mind.hadOralSex
        n = BreakdownRow(labels, lows, highs, kinds, n, "oral", mind.MOD_Oral, mind.MOD_Oral, 0, false)
    endif
    if separateBase
        n = BreakdownRow(labels, lows, highs, kinds, n, "separate orgasm base", 1000.0, 1000.0, 0, false)
    endif
    n = BreakdownRow(labels, lows, highs, kinds, n, "orgasm mod", mind.MOD_Orgasm, mind.MOD_Orgasm, 0, false)
    n = BreakdownRow(labels, lows, highs, kinds, n, "train speed", speed, speed, 0, false)

    SkyrimNet_SexLab_OrgasmEngine.SetDomBreakdown(akActor, labels, lows, highs, kinds)
EndFunction

; Where this scene's arousal changes are kept for the list's bar rows.
String Function DomLedgerKey(String part)
    return "skyrimnet_sexlab_dom_ledger_" + part
EndFunction

Function AddToDomLedger(Actor akActor, String part, float amount)
    String ledgerKey = DomLedgerKey(part)
    StorageUtil.SetFloatValue(akActor, ledgerKey, StorageUtil.GetFloatValue(akActor, ledgerKey, 0.0) + amount)
EndFunction

; ---- Spread DOM arousal (docs/developers/orgasm-engine.md#dom-slaves) ----
; Arousal DOM added itself that the prepay could not take off yet (arousal_factor was near 0).
; Paid off by later step pushes; carries across scenes.
String storage_dom_debt_key = "skyrimnet_sexlab_dom_debt"

; DOM_Mind.IncreaseArousal's value during sex (sex_active): the arousal_factor change for amount/reason.
float Function DomArousalValue(DOM_Mind mind, Actor akActor, float amount, float reason)
    float m = mind.PRISM_Sensuality / 200.0 + 0.5 + reason / 10.0
    float speed = 0.5
    float trainer_mod = 1.0
    if mind.DOM01 != None
        speed = mind.DOM01.train_speed_arousal
        Actor trainer = None
        if mind.actor_alias != None
            trainer = mind.actor_alias.GetCurrentSexTrainer()
        endif
        if mind.sex_is_non_consensual
            trainer_mod = mind.DOM01.GetPredatorModifier(trainer)
        else
            trainer_mod = mind.DOM01.GetDeceiverModifier(trainer)
        endif
    endif
    float value = amount * m * speed * trainer_mod
    if IsMale(akActor) && mind.is_enraptured_for > 0
        value = value / 10.0
    endif
    return value
EndFunction

; A step push: IncreaseArousal, minus any debt still owed.
Function PushStep(DOM_Mind mind, Actor akActor, float amount, float reason)
    float debt = StorageUtil.GetFloatValue(akActor, storage_dom_debt_key, 0.0)
    if debt <= 0.0
        mind.IncreaseArousal(amount, reason)
        return
    endif
    float value = DomArousalValue(mind, akActor, amount, reason)
    float pay = value
    if pay > debt
        pay = debt
    endif
    mind.arousal_factor = mind.arousal_factor + value - pay
    StorageUtil.SetFloatValue(akActor, storage_dom_debt_key, debt - pay)
EndFunction

Function DomSync(Actor akActor, float miniDelta, float daring, float naivety, bool prepay, bool hasPlayer)
    DOM_Mind mind = GetMind(akActor, "DomSync")
    if mind == None
        return
    endif
    if prepay
        ; DOM adds IncreaseArousal(20, MOD_SocialBoldness) at its scene start and, with the player,
        ; IncreaseArousal(20, MOD_Naivety) at its roll. The steps replace those: take them off now.
        float owed = DomArousalValue(mind, akActor, 20.0, mind.MOD_SocialBoldness)
        if hasPlayer
            owed += DomArousalValue(mind, akActor, 20.0, mind.MOD_Naivety)
        endif
        float debt = StorageUtil.GetFloatValue(akActor, storage_dom_debt_key, 0.0) + owed
        float af = mind.arousal_factor
        float take = debt
        if take > af
            take = af
        endif
        if take < 0.0
            take = 0.0
        endif
        mind.arousal_factor = af - take
        StorageUtil.SetFloatValue(akActor, storage_dom_debt_key, debt - take)
        Trace("DomSync", GetDisplayName(akActor)+" prepay owed:"+owed+" taken:"+take+" debt:"+(debt - take)+" arousal:"+af+"->"+mind.arousal_factor)
        ; The first sync of a scene: the list's bar rows start here.
        StorageUtil.SetFloatValue(akActor, DomLedgerKey("start"), af)
        StorageUtil.SetFloatValue(akActor, DomLedgerKey("prepaid"), -take)
        StorageUtil.SetFloatValue(akActor, DomLedgerKey("steps"), 0.0)
        StorageUtil.SetFloatValue(akActor, DomLedgerKey("arouse"), 0.0)
        StorageUtil.SetFloatValue(akActor, DomLedgerKey("calm"), 0.0)
    endif
    if miniDelta != 0.0
        float miniBefore = mind.arousal_factor
        AddArousal(akActor, miniDelta)
        if miniDelta > 0.0
            AddToDomLedger(akActor, "arouse", mind.arousal_factor - miniBefore)
        else
            AddToDomLedger(akActor, "calm", mind.arousal_factor - miniBefore)
        endif
    endif
    float stepsBefore = mind.arousal_factor
    if daring > 0.0
        PushStep(mind, akActor, daring, mind.MOD_SocialBoldness)
    endif
    if naivety > 0.0
        PushStep(mind, akActor, naivety, mind.MOD_Naivety)
    endif
    if daring > 0.0 || naivety > 0.0
        AddToDomLedger(akActor, "steps", mind.arousal_factor - stepsBefore)
    endif
EndFunction

; Light roll after a rise; about 1/share of these add up to one handleSexOrgasm roll (DOM's
; chance is linear below 0.5). The success branch is handleSexOrgasm's.
Function StepRoll(Actor akActor, bool hasPlayer, float share)
    DOM_Mind mind = GetMind(akActor, "StepRoll")
    if mind == None || share <= 0.0
        return
    endif
    mind.IsArousedAfterSex(mind.MOD_SocialBoldness)
    if !CouldOrgasm(akActor)
        Trace("StepRoll", "--- "+GetDisplayName(akActor)+" cannot orgasm: aroused_for:"+mind.is_aroused_for+" enraptured_for:"+mind.is_enraptured_for+" arousal:"+mind.arousal_factor)
        return
    endif
    float base = PlayedBase(mind, akActor)
    if mind.DOM01 != None && mind.DOM01.DOMSexlab != None && mind.DOM01.DOMSexlab.separateOrgasmToggle
        base = 1000.0
    endif
    if base <= 0.0
        Trace("StepRoll", "--- "+GetDisplayName(akActor)+" no act base: v/a/o="+mind.hadVaginalSex+"/"+mind.hadAnalSex+"/"+mind.hadOralSex+" expected:"+SceneExpected(akActor))
        return
    endif
    Trace("StepRoll", GetDisplayName(akActor)+" base:"+base+" share:"+share+" arousal:"+mind.arousal_factor+" aroused_for:"+mind.is_aroused_for+" player:"+hasPlayer)
    if !mind.IsOrgasmingAfterArousal(base * share)
        return
    endif
    String type = "sex"
    if mind.sex_is_non_consensual
        type = "rape"
    elseif mind.actor_alias != None && mind.actor_alias.has_sex_alone
        type = "masturbate"
    endif
    if mind.actor_alias != None
        mind.actor_alias.SendExternalEventSS("Orgasm", type)
        if mind.DOM01 != None && mind.DOM01.DOM04 != None
            mind.DOM01.DOM04.NotifyOrgasm(mind.actor_alias, type, mind.should_be_noorgasm, mind.was_allowed_toorgasm, mind.sex_is_non_consensual)
        endif
    endif
    Trace("StepRoll", GetDisplayName(akActor)+" orgasm ("+type+")")
EndFunction

; Scene start and every animation change (Scene.Engine_SetSkills). DOM sets hadVaginalSex / hadAnalSex /
; hadOralSex only once, from the first animation's tags, in handleSexStart, and skips even that while its
; houseCARL ostim_driven flag is set. A missed OStim thread end leaves that flag stuck, so every later SexLab
; scene had no act: no step roll (PlayedBase 0) and no handleSexOrgasm roll (chance 0). 2026-11-26 log.
; The actor is in a SexLab thread now, so clear the flag and OR the current acts in (best among the acts played).
Function SyncSceneActs(Actor akActor, bool vaginal, bool anal, bool oral)
    DOM_Mind mind = GetMind(akActor, "SyncSceneActs")
    if mind == None
        return
    endif
    mind.SetOStimDriven(false)
    bool before_v = mind.hadVaginalSex
    bool before_a = mind.hadAnalSex
    bool before_o = mind.hadOralSex
    if vaginal
        mind.hadVaginalSex = true
    endif
    if anal
        mind.hadAnalSex = true
    endif
    if oral
        mind.hadOralSex = true
    endif
    Trace("SyncSceneActs", GetDisplayName(akActor)+" v/a/o "+before_v+"/"+before_a+"/"+before_o+" -> "+mind.hadVaginalSex+"/"+mind.hadAnalSex+"/"+mind.hadOralSex)
EndFunction

; Scene start and every animation change (Scene.Engine_SetSkills), after no_orgasm / clean: whether this
; slave's position expects an orgasm. PlayedBase falls back to the lowest act base when no V/A/O act is on.
Function SetSceneExpected(Actor akActor, bool expected)
    if akActor == None
        return
    endif
    StorageUtil.SetIntValue(akActor, storage_scene_expected_key, expected as int)
    Trace("SetSceneExpected", GetDisplayName(akActor)+" "+expected)
EndFunction

int Function GetThreads()
    return SkyrimNet_DOM_API.GetThreads()
EndFunction

; DOM solo masturbation is not a SexLab thread: push it to sexlab_get_threads / threads.json on
; start/stop (Scene_Manager.PushDomThreads).
Event OnBehaviourChange(Form akRef, String type)
    Actor slave = akRef as Actor
    if slave == None
        Trace("OnBehaviourChange", "akRef is not an Actor, skipping")
        return
    endif
    String current = StorageUtil.GetStringValue(akRef, storage_behaviour_key, "")
    Trace("OnBehaviourChange", GetDisplayName(slave)+" "+current+"->"+type)
    bool refresh = (type == "masturbate") || (current == "masturbate")
    StorageUtil.SetStringValue(akRef, storage_behaviour_key, type)
    if !refresh
        return
    endif
    if manager == None
        Trace("OnBehaviourChange", "manager is None, aborting")
        return
    endif
    manager.PushDomThreads()
    Trace("OnBehaviourChange", "--- pushed DOM threads for "+GetDisplayName(slave)+" type:"+type)
EndEvent



; ------------------------------------------------------------

Function Start_Masturbate(String intent, Actor speaker, Actor superior, String position="")
    SkyrimNet_DOM_API.Start_Masturbate(intent, speaker, superior, position)
EndFunction



Function StartScene_Consensual_Two(String intent, Actor speaker, Actor superior, Actor target, string style="", string method="", String direction="", String setting_name="")
    SkyrimNet_DOM_API.StartScene_Consensual_Two(intent, speaker, superior, target, style, method, direction, setting_name)
EndFunction



; style omitted (ExecuteQuestFunction max 8 args / DOM_API); SexLab always gets style=""
Function StartScene_Nonconsensual_Two(String intent, Actor speaker, Actor superior, Actor target, Actor victim, string method="", String direction="", String setting_name="")
    SkyrimNet_DOM_API.StartScene_Nonconsensual_Two(intent, speaker, superior, target, victim, method=method, direction=direction, setting_name=setting_name)
EndFunction

Function StartScene_Nonconsensual_Two_SpeakerVictim(String intent, Actor speaker, Actor superior, Actor target, string method="", String direction="", String setting_name="")
    SkyrimNet_DOM_API.StartScene_Nonconsensual_Two_SpeakerVictim(intent, speaker, superior, target, method=method, direction=direction, setting_name=setting_name)
EndFunction

Function StartScene_Nonconsensual_Two_TargetVictim(String intent, Actor speaker, Actor superior, Actor target, string method="", String direction="", String setting_name="")
    SkyrimNet_DOM_API.StartScene_Nonconsensual_Two_TargetVictim(intent, speaker, superior, target, method=method, direction=direction, setting_name=setting_name)
EndFunction