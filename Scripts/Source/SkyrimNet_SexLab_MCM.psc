Scriptname SkyrimNet_SexLab_MCM extends SKI_ConfigBase

SkyrimNet_SexLab_Main Property main Auto
SkyrimNet_SexLab_AnimDb Property animdb Auto
SkyrimNet_SexLab_Scene_Manager Property manager Auto
SkyrimNet_SexLab_Actions Property actions Auto
SkyrimNet_SexLab_Menu Property menu Auto

; Kept for Menu.psc framework labels / global wrapper (C++ syncs control store → global).
GlobalVariable Property skyrimnet_sexlab_ostim_player Auto
int Property sexlab_ostim_player
    int Function Get()
        return skyrimnet_sexlab_ostim_player.GetValueInt()
    EndFunction
    Function Set(int value)
        skyrimnet_sexlab_ostim_player.SetValue(value)
    EndFunction
EndProperty

GlobalVariable Property sexlab_public_sex_accepted Auto
GlobalVariable Property skyrimnet_sexlab_hide_hermaphrodites Auto

String page_options = "options"
String[] Property sexlab_ostim_options Auto
bool Property udng_found = false Auto
bool Property leashed_found = false Auto

; DX scancode hotkey (SkyUI KeyMap). Live override via WebUI_SetHotkey.
bool hot_key_toggle = False
int sex_edit_key = 43 ; backslash \
bool rape_actions_unregistered = False

string newline = ""

String PLUGIN_CONFIG = "Plugin_SkyrimNet_SexLab"

Function Trace(String func, String msg, Bool notification=False) global
    String logged = SkyrimNet_SexLab_WebUI.TraceLog("SkyrimNet_SexLab_MCM", func, msg)
    if notification
        Debug.Notification(logged)
    endif
EndFunction

Function Setup()
    Bool links_ok = Setup_CheckLinks()
    if !links_ok
        return
    endif

    if !sexlab_ostim_options
       sexlab_ostim_options = new String[2]
       sexlab_ostim_options[0] = "SexLab"
       sexlab_ostim_options[1] = "Ostim"
    endif

    if Game.GetModByName("Devious Devices - Assets.esm") != 255
        udng_found = True
    else
        udng_found = False
    endif

    leashed_found = Game.GetFormFromFile(0x800, "SkyrimNet_Leashed.esp") != None
    Trace("Setup", "leashed_found: "+leashed_found)

    UnRegisterForModEvent("SkyrimNet_OnPluginConfigSaved")
    RegisterForModEvent("SkyrimNet_OnPluginConfigSaved", "OnPluginConfigSaved")

    ; Before ApplyPluginConfig: the engine reloads with the patched mode.
    MiniGame_FomodApply()
    ApplyPluginConfig()
    VirginBlood_FomodApply()
    CorpsePatch_Check()
    Trace("Setup", "complete hotkey enabled="+hot_key_toggle+" dx="+sex_edit_key)
EndFunction

Bool Function Setup_CheckLinks()
    Bool links_ok = true

    if main == None
        main = (self as Quest) as SkyrimNet_SexLab_Main
        if main == None
            links_ok = false
        endif
    endif

    if animdb == None
        animdb = (self as Quest) as SkyrimNet_SexLab_AnimDb
        if animdb == None
            links_ok = false
        endif
    endif

    if manager == None
        manager = (self as Quest) as SkyrimNet_SexLab_Scene_Manager
        if manager == None
            links_ok = false
        endif
    endif

    if actions == None
        actions = (self as Quest) as SkyrimNet_SexLab_Actions
        if actions == None
            links_ok = false
        endif
    endif

    if menu == None
        menu = (self as Quest) as SkyrimNet_SexLab_Menu
        if menu == None
            links_ok = false
        endif
    endif

    return links_ok
EndFunction

Function ApplyPluginConfig()
    if main == None
        return
    endif

    if sexlab_public_sex_accepted
        if SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.prompt.public_sex_accepted", false)
            sexlab_public_sex_accepted.SetValue(1.0)
        else
            sexlab_public_sex_accepted.SetValue(0.0)
        endif
    endif

    if skyrimnet_sexlab_hide_hermaphrodites
        if SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.prompt.hide_hermaphrodites", false)
            skyrimnet_sexlab_hide_hermaphrodites.SetValue(1.0)
        else
            skyrimnet_sexlab_hide_hermaphrodites.SetValue(0.0)
        endif
    endif

    if skyrimnet_sexlab_ostim_player
        if SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "sexlab.ostim.player", 0) != 0
            skyrimnet_sexlab_ostim_player.SetValue(1.0)
        else
            skyrimnet_sexlab_ostim_player.SetValue(0.0)
        endif
    endif

    main.rape_allowed = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.actions.rape_allowed", true)
    main.sex_edit_tags_player = SkyrimNet_SexLab_Scene_Creator.PlayerSelectorOn(0)
    main.sex_edit_tags_nonplayer = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.tags.nonplayer", false)
    main.orgasm_delay = SkyrimNetApi.GetConfigFloat(PLUGIN_CONFIG, "sexlab.orgasm.delay", 5.0)
    main.narration_max_chars = SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "sexlab.narration.max_chars", 350)
    main.voice_follows_speaking = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.voice.follow_speaking", true)
    main.direct_narration_cool_off = SkyrimNetApi.GetConfigFloat(PLUGIN_CONFIG, "sexlab.narration.cooldown", 20.0)
    main.direct_narration_max_distance = SkyrimNetApi.GetConfigFloat(PLUGIN_CONFIG, "sexlab.narration.max_distance", 15.0)
    main.direct_narration_max_distance_default = 15.0
    if animdb
        animdb.hide_help = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.editor.hide_help", false)
    endif

    ApplyRapeActions()
    ApplyStopAction()
    ; Engine first: ApplyMiniGameActions reads the enjoyment mode from it.
    SkyrimNet_SexLab_OrgasmEngine.ReloadConfig()
    ApplyMiniGameActions()
    ApplyHotkey()
    Trace("ApplyPluginConfig", "rape_allowed:"+main.rape_allowed+" cool_off:"+main.direct_narration_cool_off+" hotkey:"+sex_edit_key+" enabled:"+hot_key_toggle)
EndFunction

Function ApplyRapeActions()
    if main.rape_allowed
        if rape_actions_unregistered
            Trace("ApplyRapeActions", "rape re-enabled; save and reload to restore LLM actions")
        endif
        return
    endif
    if rape_actions_unregistered
        return
    endif
    SkyrimNetApi.UnregisterAction("SexLab_Sexual_Assault_Target")
    SkyrimNetApi.UnregisterAction("SexLab_Sexual_Assault_Speaker")
    SkyrimNetApi.UnregisterAction("SexLab_Punish_Rape_Target")
    SkyrimNetApi.UnregisterAction("SexLab_Punish_Rape_Target_By_Target")
    SkyrimNetApi.UnregisterAction("SexLab_Masturbation_Forced")
    rape_actions_unregistered = True
    Trace("ApplyRapeActions", "unregistered rape LLM actions")
EndFunction

; "Allow NPCs to stop a scene" off: unregister SEXLAB_STOP (its eligibility can only use native decorators, so the
; setting cannot be a condition). Turning it back on needs a save + reload, like the rape actions.
bool stop_action_unregistered = False

Function ApplyStopAction()
    if SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.actions.npc_stop_allowed", true)
        if stop_action_unregistered
            Trace("ApplyStopAction", "npc stop re-enabled; save and reload to restore SEXLAB_STOP")
        endif
        return
    endif
    if stop_action_unregistered
        return
    endif
    SkyrimNetApi.UnregisterAction("SEXLAB_STOP")
    stop_action_unregistered = True
    Trace("ApplyStopAction", "unregistered SEXLAB_STOP")
EndFunction

; Orgasm mini-game LLM actions (aid) exist only in the Multi-Orgasm
; Mini-game mode (sexlab.enjoyment.mode). Switching back to it needs a save + reload for the actions.
bool minigame_actions_unregistered = False

String[] Function MiniGameActionNames()
    ; NPC strategies come from the decision model (StrategyDecision), not LLM actions.
    ; SexLab_Arouse / SexLab_Calm were removed: they fought the decision model's strategy.
    ; SexLab_Scene_Punish is not here: it needs no mini-game and works in any managed scene.
    String[] names = new String[1]
    names[0] = "SexLab_Aid"
    return names
EndFunction

Function ApplyMiniGameActions()
    bool enabled = SkyrimNet_SexLab_OrgasmEngine.IsMiniGameEnabled()
    if enabled
        if minigame_actions_unregistered
            Trace("ApplyMiniGameActions", "mini-game re-enabled; save and reload to restore LLM actions")
        endif
        return
    endif
    if minigame_actions_unregistered
        return
    endif
    String[] names = MiniGameActionNames()
    int i = 0
    while i < names.length
        if names[i] != ""
            SkyrimNetApi.UnregisterAction(names[i])
        endif
        i += 1
    endwhile
    minigame_actions_unregistered = True
    Trace("ApplyMiniGameActions", "unregistered mini-game LLM actions")
EndFunction

Function ApplyHotkey()
    hot_key_toggle = SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.editor.hotkey_enabled", false)
    int vk = SkyrimNetApi.GetConfigInt(PLUGIN_CONFIG, "sexlab.editor.hotkey", 220)
    ; Pre-VK default was DX 43 (backslash). Dashboard type:hotkey now stores VK 220.
    if vk == 43
        Trace("ApplyHotkey", "--- leftover DX 43 mapped to VK 220")
        vk = 220
    endif
    sex_edit_key = SkyrimNet_SexLab_Utilities.VkToDxScanCode(vk)
    ; Unbound native returns None → 0. WebUI_SetHotkey(0, true) disables the C++ KeyHandler.
    if sex_edit_key == 0
        Trace("ApplyHotkey", "--- VkToDxScanCode returned 0; fallback DX 43")
        sex_edit_key = 43
    endif
    ; C++ KeyHandler, not Papyrus RegisterForKey.
    SkyrimNet_SexLab_WebUI.WebUI_SetHotkey(sex_edit_key, hot_key_toggle)
    Trace("ApplyHotkey", "--- webui enabled:"+hot_key_toggle+" vk:"+vk+" dx:"+sex_edit_key)
EndFunction

Event OnPluginConfigSaved(string eventName, string strArg, float numArg, Form sender)
    Trace("OnPluginConfigSaved", "--- reloading plugin config")
    ApplyPluginConfig()
    CorpsePatch_Check()
EndEvent

; FOMOD option "First vaginal or anal sex causes soreness and bleeding" installs fomod/virgin_blood.txt. Turn
; sexlab.narration.virgin_blood on once; the applied file (global, not per save) leaves the dashboard to the player after.
Function VirginBlood_FomodApply()
    String folder = "Data/SKSE/Plugins/SkyrimNet_SexLab/fomod/"
    if !MiscUtil.FileExists(folder+"virgin_blood.txt") || MiscUtil.FileExists(folder+"virgin_blood_applied.txt")
        return
    endif
    bool ok = SkyrimNetApi.PatchConfig(PLUGIN_CONFIG, "{ \"sexlab\": { \"narration\": { \"virgin_blood\": true } } }")
    if ok
        MiscUtil.WriteToFile(folder+"virgin_blood_applied.txt", "applied", append=False)
    endif
    Trace("VirginBlood_FomodApply", "virgin_blood -> true ok:"+ok)
EndFunction

; FOMOD page "Multi-orgasm Mini Game" always installs fomod/minigame_page.txt, plus one marker per checked box:
; minigame_sexlab.txt (Vanilla SexLab: sexlab.enjoyment.engine_disabled, and sexlab.hud.enjoyment / sexlab.hud.controls
; the other way, so the scene HUD is off), minigame_multi.txt (Multi-orgasm mini-game:
; sexlab.enjoyment.mode), minigame_npc.txt (NPCs play mini-game: sexlab.npc_minigame.enabled).
; minigame_applied.txt keeps the last applied choice as "v2" + three 0/1 digits: vanilla, mini, npc (none yet: the
; dashboard defaults, vanilla 0 mini 1 npc 1). Older files: three digits multi/play/npc (mini = multi and play, vanilla
; off) or four digits with the old Switch back to SexLab box last.
; Only a box that changed since then is applied, so clicking through with the defaults never overrides the
; dashboard, and a reinstall with other boxes does apply.
Function MiniGame_FomodApply()
    String folder = "Data/SKSE/Plugins/SkyrimNet_SexLab/fomod/"
    if !MiscUtil.FileExists(folder+"minigame_page.txt")
        return
    endif
    bool vanillaNow = MiscUtil.FileExists(folder+"minigame_sexlab.txt")
    bool miniNow = MiscUtil.FileExists(folder+"minigame_multi.txt")
    bool npcNow = MiscUtil.FileExists(folder+"minigame_npc.txt")
    bool vanillaPrev = false
    bool miniPrev = true
    bool npcPrev = true
    String prev = "none"
    if MiscUtil.FileExists(folder+"minigame_applied.txt")
        String saved = MiscUtil.ReadFromFile(folder+"minigame_applied.txt")
        if StringUtil.Substring(saved, 0, 2) == "v2" && StringUtil.GetLength(saved) >= 5
            prev = StringUtil.Substring(saved, 0, 5)
            vanillaPrev = StringUtil.GetNthChar(saved, 2) == "1"
            miniPrev = StringUtil.GetNthChar(saved, 3) == "1"
            npcPrev = StringUtil.GetNthChar(saved, 4) == "1"
        elseif StringUtil.GetLength(saved) >= 3
            prev = saved
            miniPrev = StringUtil.GetNthChar(saved, 0) == "1" && StringUtil.GetNthChar(saved, 1) == "1"
            npcPrev = StringUtil.GetNthChar(saved, 2) == "1"
            vanillaPrev = StringUtil.GetLength(saved) >= 4 && StringUtil.GetNthChar(saved, 3) == "1"
        endif
    endif
    String now = "v2" + MiniGame_Digit(vanillaNow) + MiniGame_Digit(miniNow) + MiniGame_Digit(npcNow)
    if vanillaNow == vanillaPrev && miniNow == miniPrev && npcNow == npcPrev
        if prev != now
            MiscUtil.WriteToFile(folder+"minigame_applied.txt", now, append=False)
        endif
        return
    endif
    ; Orgasm mode and the Vanilla SexLab box both live under "enjoyment": one object for both.
    String enjoy = ""
    if miniNow != miniPrev
        String mode = "Always Orgasm Together at the end"
        if miniNow
            mode = "Multi-Orgasm Mini-game"
        endif
        enjoy = "\"mode\": \"" + mode + "\""
    endif
    if vanillaNow != vanillaPrev
        if enjoy != ""
            enjoy += ", "
        endif
        String engineValue = "false"
        if vanillaNow
            engineValue = "true"
        endif
        enjoy += "\"engine_disabled\": " + engineValue
    endif
    String patch = ""
    if enjoy != ""
        patch = "\"enjoyment\": { " + enjoy + " }"
    endif
    ; Written as checked even with the mini-game off: the engine ignores it then, and turning the mini-game on in
    ; the dashboard later restores this choice.
    if npcNow != npcPrev
        if patch != ""
            patch += ", "
        endif
        String npcValue = "false"
        if npcNow
            npcValue = "true"
        endif
        patch += "\"npc_minigame\": { \"enabled\": " + npcValue + " }"
    endif
    ; Vanilla SexLab turns the whole scene HUD off (bars and controls row); unchecking it turns both back on.
    if vanillaNow != vanillaPrev
        if patch != ""
            patch += ", "
        endif
        String hudValue = "true"
        if vanillaNow
            hudValue = "false"
        endif
        patch += "\"hud\": { \"enjoyment\": " + hudValue + ", \"controls\": " + hudValue + " }"
    endif
    bool ok = SkyrimNetApi.PatchConfig(PLUGIN_CONFIG, "{ \"sexlab\": { " + patch + " } }")
    if ok
        MiscUtil.WriteToFile(folder+"minigame_applied.txt", now, append=False)
    endif
    Trace("MiniGame_FomodApply", "boxes "+prev+" -> "+now+" patch:"+patch+" ok:"+ok)
EndFunction

String Function MiniGame_Digit(bool on)
    if on
        return "1"
    endif
    return "0"
EndFunction

; Dead actors can join scenes needs the SexLab 1.66 corpse patch (FOMOD option) unless P+. Always re-hashes, so
; IsDeadAllowed() sees the result. Toggle on without the patch: CorpsePatch_TurnOff runs as its own mod event so
; the dialog does not hold up Setup.
Function CorpsePatch_Check()
    String bad = SkyrimNet_SexLab_WebUI.CorpsePatchMismatch(SkyrimNet_SexLab_Utilities.IsSexLabPPlus())
    if bad == "" || !SkyrimNetApi.GetConfigBool(PLUGIN_CONFIG, "sexlab.actors.dead_allowed", false)
        return
    endif
    Trace("CorpsePatch_Check", bad+" does not match the patch, turning Dead actors can join scenes off after unpause")
    UnRegisterForModEvent("SkyrimNet_SexLab_CorpsePatchOff")
    RegisterForModEvent("SkyrimNet_SexLab_CorpsePatchOff", "CorpsePatch_TurnOff")
    SendModEvent("SkyrimNet_SexLab_CorpsePatchOff", bad)
EndFunction

; Wait does not advance in menus: this returns once the game unpauses.
Event CorpsePatch_TurnOff(string eventName, string bad, float numArg, Form sender)
    Utility.Wait(0.1)
    bool ok = SkyrimNetApi.PatchConfig(PLUGIN_CONFIG, "{ \"sexlab\": { \"actors\": { \"dead_allowed\": false } } }")
    Trace("CorpsePatch_Check", "dead_allowed -> false ok:"+ok)
    SkyMessage.Show("The file "+bad+" does not match the patched .pex file, this feature is not possible.", "Close")
EndEvent

Event OnConfigOpen()
    Pages = new String[1]
    pages[0] = page_options
    ApplyPluginConfig()
EndEvent

Event OnPageReset(string page)
    PageOptions()
EndEvent

Function PageOptions()
    SetCursorFillMode(TOP_TO_BOTTOM)
    SetCursorPosition(0)

    AddHeaderOption("Settings location")
    AddTextOption("Use SkyrimNet_SexLab WebUI", "Settings panel")
    AddTextOption("  (main panel pulldown → Settings)", "")
    AddTextOption("Or SkyrimNet plugin interface", "SkyrimNet_SexLab")
    AddTextOption("  (SkyrimNet mod menu)", "")

    AddHeaderOption("Enjoyment")
    AddMenuOptionST("EnjoymentMode", "Orgasm mode", EnjoymentModeLabel())

    AddHeaderOption("Start Sex / Edit Stage hotkey")
    AddToggleOptionST("HotKeyToggle", "Enable hotkey", hot_key_toggle)
    AddKeyMapOptionST("SexEditKeySet", "Hotkey", sex_edit_key)

    AddHeaderOption("Animation database")
    String ts = "never"
    if animdb
        ts = animdb.last_rebuild_timestamp
        if ts == ""
            ts = "never"
        endif
    endif
    AddTextOption("Last rebuild", ts)
    AddTextOptionST("RebuildAnimDb", "Rebuild Animation Database", "CLICK")
EndFunction

State HotKeyToggle
    Event OnSelectST()
        hot_key_toggle = !hot_key_toggle
        SetToggleOptionValueST(hot_key_toggle)
        SkyrimNet_SexLab_WebUI.WebUI_SetHotkey(sex_edit_key, hot_key_toggle)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Enables the PrismaUI Start Sex / Edit Stage hotkey.")
    EndEvent
EndState

State SexEditKeySet
    Event OnKeyMapChangeST(int keyCode, string conflictControl, string conflictName)
        Trace("SexEditKeySet", "keyCode: "+keyCode+" conflictControl: "+conflictControl+" conflictName: "+conflictName)
        bool continue = True
        if conflictControl != ""
            String msg
            if conflictName != ""
                msg = "This key is already mapped to:'"+ conflictControl+"'"+ newline\
                    +"(" + conflictName + ")"+newline+newline\
                    +"Are you sure you want to continue?"
            else
                msg = "This key is already mapped to:'" + conflictControl + "'"+newline+"Are you sure you want to continue?"
            endIf
            continue = ShowMessage(msg, true, "$Yes", "$No")
        endif
        if continue
            sex_edit_key = keyCode
            SkyrimNet_SexLab_WebUI.WebUI_SetHotkey(sex_edit_key, hot_key_toggle)
            SetKeymapOptionValueST(sex_edit_key)
        endif
    EndEvent
    Event OnHighlightST()
        SetInfoText( \
            "Crosshair on actor not in sex: start sex."+newline \
          + "Crosshair on actor in sex: stage description editor."+newline \
          + "No crosshair: start sex among nearby eligible actors.")
    EndEvent
EndState

; Same setting as the dashboard pulldown (sexlab.enjoyment.mode): changing either changes the other.
String MODE_TOGETHER = "Always Orgasm Together at the end"
String MODE_MINIGAME = "Multi-Orgasm Mini-game"

String Function EnjoymentModeLabel()
    if SkyrimNet_SexLab_OrgasmEngine.IsMiniGameEnabled()
        return MODE_MINIGAME
    endif
    return MODE_TOGETHER
EndFunction

String[] Function EnjoymentModeOptions()
    String[] options = new String[2]
    options[0] = MODE_TOGETHER
    options[1] = MODE_MINIGAME
    return options
EndFunction

Function ApplyEnjoymentMode(int index)
    if index < 0 || index > 1
        return
    endif
    String mode = EnjoymentModeOptions()[index]
    bool ok = SkyrimNetApi.PatchConfig(PLUGIN_CONFIG, "{ \"sexlab\": { \"enjoyment\": { \"mode\": \"" + mode + "\" } } }")
    Trace("EnjoymentMode", "mode:" + mode + " patched:" + ok)
    ApplyPluginConfig()
    SetMenuOptionValueST(EnjoymentModeLabel())
    if index == 1 && minigame_actions_unregistered
        ShowMessage("Mini-game LLM actions come back after a save and reload.", false)
    endif
EndFunction

State EnjoymentMode
    Event OnMenuOpenST()
        SetMenuDialogOptions(EnjoymentModeOptions())
        int start = 0
        if SkyrimNet_SexLab_OrgasmEngine.IsMiniGameEnabled()
            start = 1
        endif
        SetMenuDialogStartIndex(start)
        SetMenuDialogDefaultIndex(0)
    EndEvent
    Event OnMenuAcceptST(int index)
        ApplyEnjoymentMode(index)
    EndEvent
    Event OnDefaultST()
        ApplyEnjoymentMode(0)
    EndEvent
    Event OnHighlightST()
        SetInfoText(             "Always Orgasm Together: SexLab skill, Lewd/Pure, victim/aggressor and relationship shape how fast enjoyment rises; everyone reaches 100 at the end and orgasms together."+newline           + "Multi-Orgasm Mini-game: the bonus is constant; several orgasms or none. NPCs pick strategies (LLM). Also in the SkyrimNet_SexLab settings.")
    EndEvent
EndState

State RebuildAnimDb
    Event OnSelectST()
        SkyrimNet_SexLab_AnimDb adb = (main as Quest) as SkyrimNet_SexLab_AnimDb
        if adb
            adb.RebuildDatabase()
            ShowMessage("Animation database rebuild started in the background.", false)
        else
            ShowMessage("AnimDb script not found on quest.", false)
        endif
        SetTextOptionValueST("STARTED")
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Force a full rebuild of the AnimationDB from SexLab registered animations.")
    EndEvent
EndState
