#pragma once

#include "PCH.h"

namespace PapyrusBindings_WebUI {
    /// ControlPanel / TargetMenu focus actor; nullptr when unset, unloaded or deleted.
    RE::Actor* TargetCurrent();
    void SetTargetCurrent(RE::Actor* actor);
    /// Empty when focus is an actor; e.g. "all_slaves" for a ControlPanel sentinel.
    extern std::string FocusKind;

    /// Papyrus native: open/toggle the WebUI target menu for an actor.
    /// hasStrippedItems: focus actor has skyrimnet_sexlab_storage_items (for actionSwitch).
    /// editTagsPlayer / editTagsNonPlayer: sexlab.tags.player_mode (victim-free) / sexlab.tags.nonplayer (cached only).
    /// Returns false when the overlay cannot show (no DomReady / invalid view).
    bool Target_Menu_Open(RE::StaticFunctionTag*, RE::Actor* Target_Input, bool hasStrippedItems,
        bool editTagsPlayer, bool editTagsNonPlayer);

    /// Re-resolve actionSwitch / refresh catalog while menu stays open.
    void Target_Menu_Refresh(RE::StaticFunctionTag*, bool hasStrippedItems);

    /// MCM Tag Edit flags last passed to Target_Menu_Open.
    extern bool EditTagsPlayer;
    extern bool EditTagsNonPlayer;
    /// C++ TargetMenu opened Scene Creator; cleared on Start handoff / cancel.
    extern bool SceneCreatorOpenedForPending;
    /// SexLab gender before Papyrus answers: 0 male, 1 female, 2 male creature, 3 female creature. Creature =
    /// no ActorTypeNPC keyword (as AnimEngine). Papyrus SexLabGender (the actor meta reply) overrides it: SexLab's
    /// creature-gender option can map every creature to 2.
    int ActorSexLabGender(RE::Actor* actor);
    /// TargetMenu is open until Cancel / Reset — HideAllPanels spares it.
    extern bool TargetMenuSessionActive;
    /// One-shot: TargetMenu Start should skip Scene Creator for the next Action_Start creator.
    extern bool SkipSceneCreatorOnce;
    /// One-shot: TargetMenu Start should open Scene Creator (skip the Yes/No gate) for the next Action_Start.
    extern bool OpenSceneCreatorOnce;

    void ClearSceneCreatorPending();
    void ClearTargetMenuSession();
    /// kPostLoadGame / kNewGame: ClearTargetMenuSession plus the one-shot Scene Creator / YesNo state.
    void ClearOnGameLoad();
    /// Reads and clears SkipSceneCreatorOnce (Papyrus native).
    bool ConsumeSkipSceneCreator(RE::StaticFunctionTag*);
    /// Reads and clears OpenSceneCreatorOnce (Papyrus native).
    bool ConsumeOpenSceneCreator(RE::StaticFunctionTag*);
    void DispatchManagerMethodStrOnly(const char* method, const std::string& b);

    /// Papyrus native: open the in-scene sex menu panel overlay.
    void Sex_Menu_Open(RE::StaticFunctionTag*, RE::TESForm* thread, bool has_player);

    /// Yes/No confirm before scene creator (creator_sid = Scene_Creator.sid).
    void YesNo_Open(RE::StaticFunctionTag*, RE::BSFixedString question, std::int32_t creator_sid);
    void Choice_Open(RE::StaticFunctionTag*, RE::BSFixedString json);

    /// Scene creator tag/animation editor (JSON state from Scene_Creator.BuildWebUIState).
    void SceneCreator_Open(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    /// Soft configure Scene Menu without HideAllPanels / showPanel (connection refresh).
    void SceneCreator_Configure(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    /// Push BondagePanel wearing/catalog JSON to JS (bondageConfigure).
    void Bondage_Configure(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    /// Push SexLab gender + race_key enrich result to Scene Creator JS.
    void ActorAnimMeta_Result(RE::StaticFunctionTag*, RE::BSFixedString json);

    /// Active-animation menu hotkey entry; dispatches Papyrus to build payload then show.
    void Animation_Menu_Open(RE::StaticFunctionTag*, RE::TESForm* thread, RE::TESForm* sl_scene, RE::Actor* focus);

    /// Show animation menu panel after Papyrus built state JSON.
    void Animation_Menu_Show(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    /// Soft configure Animation panel without showPanel (connection refresh).
    void Animation_Menu_Configure(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    /// Push scene connection pulldown options to JS.
    void SceneConnections_Show(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    /// Seed JS SceneInfo map from Papyrus (all active threads + creator).
    void SceneInfos_Seed(RE::StaticFunctionTag*, RE::BSFixedString state_json);

    void WebUI_HideAllPanels(RE::StaticFunctionTag*);
    /// Clear TargetMenu session, hide all panels, Unfocus overlay (Handler Done).
    void WebUI_CloseOverlay(RE::StaticFunctionTag*);

    /// MCM: enable/disable C++ menu hotkey and set DX scancode (Escape unchanged).
    void WebUI_SetHotkey(RE::StaticFunctionTag*, std::int32_t dxScanCode, bool enabled);

    /// Papyrus: push last AnimDb rebuild timestamp for Settings panel.
    void WebUI_SetLastRebuildTimestamp(RE::StaticFunctionTag*, RE::BSFixedString timestamp);
    void WebUI_SetSexLabAnimCount(RE::StaticFunctionTag*, std::int32_t sexlabCount);

    /// Papyrus native: format and write a script log line via SKSE::log.
    /// Takes the VM stack id so the profiler's trace span nests under its calling Papyrus span.
    RE::BSFixedString TraceLog(RE::BSScript::IVirtualMachine*, RE::VMStackID stackID, RE::StaticFunctionTag*,
        RE::BSFixedString script_name,
        RE::BSFixedString func, RE::BSFixedString msg);

    /// Registers SkyrimNet_SexLab_WebUI natives on the Papyrus VM.
    bool Register_WebUI_Functions(RE::BSScript::IVirtualMachine* a_vm);

    /// Soft session gate for nearby scan (dead/combat/factions/3D). Papyrus adds StorageUtil + SexLab IsValidActor.
    bool IsAvailableActor(RE::Actor* actor);

    /// True when actor is in SexLab AnimatingFaction.
    bool IsSexLabAnimatingFocus(RE::Actor* actor);

    /// After Target_Menu_Open: pick ControlPanel default and maybe restore Animation panel.
    void WebUI_AfterTargetOpen(RE::StaticFunctionTag*, RE::Actor* preferred, bool preferExplicit);

    /// Target in a SexLab scene → always select the Scene view (Description Editor); otherwise only when
    /// show_scene_panel is set (Scene Creator).
    void WebUI_MaybeRestoreScenePanel(RE::StaticFunctionTag*);
    /// Scene start/end: flip a selected Scene view to Description Editor (inScene) or Scene Creator.
    void WebUI_RerouteScenePanel(RE::StaticFunctionTag*, bool inScene);

    /// True when the selected main panel is `panel` (e.g. "description_editor_panel").
    bool WebUI_IsMainPanelOpen(RE::StaticFunctionTag*, RE::BSFixedString panel);

    /// JS ControlPanel actor pick → set the focus actor + Papyrus sync.
    void ApplyControlActorFocus(std::uint32_t formId);
    /// JS ControlPanel actor/sentinel pick (`formId`, optional `sentinel`).
    void ApplyControlActorFocusJson(const std::string& payload);
    /// JS data_table row click → focus FormID and open Status when present.
    void ApplyMainPanelRow(const std::string& payload);

    void WebUI_PushMainPanelData(RE::StaticFunctionTag*, RE::BSFixedString json);
    void WebUI_PushCascadeChoices(RE::StaticFunctionTag*, RE::BSFixedString json);
    RE::Actor* WebUI_GetFocusActor(RE::StaticFunctionTag*);
    RE::BSFixedString WebUI_GetFocusKind(RE::StaticFunctionTag*);

    /// Pushes player + nearby actors into JS before showing the overlay.
    /// radius < 0 keeps the last range (default 100).
    void PopulateNearbyActors(float radius = -1.f);

    /// Allowed nearby scan radii (MultiTarget-compatible).
    bool SetNearbyRadius(float radius);
    float GetNearbyRadius();

    /// No crosshair actor: dispatch Papyrus MultiTarget_Menu_Selection picker.
    void Call_MultiTarget_Menu_Selection();

    /// Hotkey path: Papyrus Menu.Open_WebUI_Target(actor) with HasStrippedItems.
    void Call_Open_WebUI_Target(RE::Actor* target);

    /// Hotkey path: Papyrus Menu.ProcessHotkey(keyCode).
    void Call_ProcessHotkey(std::int32_t keyCode);

    extern std::int32_t YesNo_Creator_Sid;
    /// True when YesNo_Open found the overlay already visible (dialogue shown on top; answer leaves it open).
    extern bool YesNo_OverlayWasOpen;

    void DispatchManagerMethodIntInt(const char* method, std::int32_t a, std::int32_t b);
    void DispatchManagerMethodIntStr(const char* method, std::int32_t a, const std::string& b);
    void DispatchAnimationMenuExportState(RE::TESForm* thread, RE::TESForm* sl_scene);
    void HandleAnimDbQuery(const char* value);

    /// JS: onAnimDbResolveTags({_request_id, _tags, _actor_count}) → animDbResolveTagsResult
    void HandleAnimDbResolveTags(const char* value);

    /// JS: onNotify({msg}) → RE::DebugNotification
    void HandleNotify(const char* value);

    /// JS: onPapyrusQuery({requestId, script, fn, formId}) → script.fn(Actor) Global returning String
    /// → papyrusQueryResult({requestId, ok, value}). Lets extension panels read mod state.
    void HandlePapyrusQuery(const char* value);

    /// JS: onResolveDeviousTags({_request_id, _form_ids}) → deviousTagsResult({_request_id, _tags})
    /// Worn DD heavy-bondage keywords → animation tags; empty when sexlab.tags.filter_by_devious_devices is off.
    void HandleResolveDeviousTags(const char* value);
}
