#include <algorithm>
#include <cctype>
#include <cmath>

#include "TaskPost.h"
#include <cstdint>
#include <nlohmann/json.hpp>
#include <string>
#include <unordered_set>
#include <vector>

#include "ActionCatalog.h"
#include "ActorLocker.h"
#include "AnimationDB.h"
#include "BondageCatalog.h"
#include "Config.h"
#include "CorpsePatch.h"
#include "JsonUtil.h"
#include "Hud.h"
#include "Profiler.h"
#include "RE/Skyrim.h"
#include "RE/V/VirtualMachine.h"
#include "SKSE/SKSE.h"
#include "StrategyDecision.h"
#include "WebUI.h"
#include "WebUI_Log.h"


// Defined in PublicAPI.h (included once from Config.cpp).
extern "C" {
extern uint64_t (*PublicFormIDToUUID)(uint32_t formId);
extern std::string (*PublicGetActorNameByUUID)(uint64_t uuid);
}

namespace PapyrusBindings_WebUI
{
    namespace
    {
        /// configureTargetMenu plus a loader so Custom/punish use C++-shipped scenes/*.json.
        /// PrismaUI cannot fetch ../../../SKSE/... from the overlay HTML.
        std::string ConfigureTargetMenuScript(const nlohmann::json& catalog)
        {
            return "configureTargetMenu(" + SafeDump(catalog) + ");"
                   "(function(){"
                   "var S=(typeof TARGET_CATALOG!=='undefined'&&TARGET_CATALOG&&(TARGET_CATALOG.sceneSettings||TARGET_CATALOG.scenesettings))||{};"
                   "window.SCENE_SETTINGS=S;"
                   "if(typeof ssAdoptSceneSettings==='function')ssAdoptSceneSettings(S);"
                   "if(typeof ssLoadSetting!=='function'||ssLoadSetting._fromCatalog)return;"
                   "var orig=ssLoadSetting;"
                   "ssLoadSetting=async function(n){"
                   "n=String(n||'').trim();"
                   "if(!n)n='default';"
                   "var C=(typeof ssSceneSettingsCatalog==='function'&&ssSceneSettingsCatalog())||window.SCENE_SETTINGS||{};"
                   "if(C&&C[n])return C[n];"
                   "return orig.apply(this,arguments);"
                   "};"
                   "ssLoadSetting._fromCatalog=true;"
                   "})();";
        }

        std::uint32_t ParseFormIdJson(const nlohmann::json& v)
        {
            if (v.is_number()) {
                std::int64_t n = 0;
                if (v.is_number_float())
                    n = static_cast<std::int64_t>(v.get<double>());
                else
                    n = v.get<std::int64_t>();
                return static_cast<std::uint32_t>(n);
            }
            if (v.is_string()) {
                const auto s = v.get<std::string>();
                if (s.empty())
                    return 0;
                try {
                    return static_cast<std::uint32_t>(std::stoll(s, nullptr, 0));
                } catch (...) {
                    return 0;
                }
            }
            if (v.is_object()) {
                for (auto it = v.begin(); it != v.end(); ++it) {
                    std::string k = it.key();
                    for (auto& c : k) {
                        if (c >= 'A' && c <= 'Z')
                            c = static_cast<char>(c - 'A' + 'a');
                    }
                    if (k == "formid" || k == "form_id" || k == "_form_id" || k == "target")
                        return ParseFormIdJson(it.value());
                }
            }
            return 0;
        }

        std::uint32_t FormIdFromHint(const nlohmann::json& hint)
        {
            if (!hint.is_object())
                return 0;
            std::uint32_t fid = 0;
            for (auto it = hint.begin(); it != hint.end(); ++it) {
                std::string k = it.key();
                for (auto& c : k) {
                    if (c >= 'A' && c <= 'Z')
                        c = static_cast<char>(c - 'A' + 'a');
                }
                if (k == "target" || k == "formid" || k == "form_id" || k == "_form_id") {
                    fid = ParseFormIdJson(it.value());
                    if (fid)
                        return fid;
                }
            }
            return 0;
        }

        void SendBondageChunks(RE::Actor* target, const nlohmann::json& hint,
            const nlohmann::json& groupsIn, bool wornFromApi, const char* source)
        {
            auto state = BondageCatalog::BuildState(target, hint, groupsIn, wornFromApi);
            nlohmann::json groups = nlohmann::json::array();
            if (state.contains("groups") && state["groups"].is_array())
                groups = state["groups"];

            nlohmann::json header = nlohmann::json::object();
            if (state.contains("target"))
                header["target"] = state["target"];
            else
                header["target"] = 0;
            header["source"] = source ? source : "";
            nlohmann::json headerGroups = nlohmann::json::array();
            std::size_t device_n = 0;
            for (const auto& g : groups) {
                nlohmann::json hg = nlohmann::json::object();
                if (g.is_object() && g.contains("name"))
                    hg["name"] = g["name"];
                else
                    hg["name"] = "";
                if (g.is_object() && g.contains("equippedId"))
                    hg["equippedId"] = g["equippedId"];
                else
                    hg["equippedId"] = "";
                hg["devices"] = nlohmann::json::array();
                headerGroups.push_back(std::move(hg));
                if (g.is_object() && g.contains("devices") && g["devices"].is_array())
                    device_n += g["devices"].size();
            }
            header["groups"] = std::move(headerGroups);
            const auto headerDump = SafeDump(header);
            const auto tid = target ? target->GetFormID() : 0u;
            webui_log::info("Bondage_Configure {} target={:08X} groups={} devices={} bytes={}", source ? source : "",
                tid, header["groups"].size(), device_n, headerDump.size());
            WebUI_Invoke(std::string("bondageConfigure(") + headerDump + ");");

            for (std::size_t i = 0; i < groups.size(); ++i) {
                const auto& g = groups[i];
                nlohmann::json chunk = nlohmann::json::object();
                chunk["index"] = i;
                chunk["devices"] = (g.is_object() && g.contains("devices") && g["devices"].is_array())
                    ? g["devices"]
                    : nlohmann::json::array();
                const auto dumped = SafeDump(chunk);
                webui_log::info("Bondage_Configure {} chunk {}/{} devices={} bytes={}", source ? source : "",
                    i + 1, groups.size(), chunk["devices"].size(), dumped.size());
                WebUI_Invoke(std::string("bondageConfigureDevices(") + dumped + ");");
            }
        }
    }
    namespace
    {
        /// Handle, not RE::Actor*: the actor can be unloaded or deleted while the overlay is closed.
        RE::ActorHandle Target_Current;
    }
    std::string FocusKind;
    std::int32_t YesNo_Creator_Sid = -1;
    bool YesNo_OverlayWasOpen = false;
    bool EditTagsPlayer = true;
    bool EditTagsNonPlayer = false;
    bool SceneCreatorOpenedForPending = false;

    int ActorSexLabGender(RE::Actor* actor)
    {
        if (!actor)
            return 0;
        const auto* base = actor->GetActorBase();
        const int female = base && base->GetSex() == RE::SEX::kFemale ? 1 : 0;
        return actor->HasKeywordString("ActorTypeNPC") ? female : 2 + female;
    }
    bool TargetMenuSessionActive = false;
    bool SkipSceneCreatorOnce = false;
    bool OpenSceneCreatorOnce = false;

    void ClearSceneCreatorPending()
    {
        SceneCreatorOpenedForPending = false;
    }

    RE::Actor* TargetCurrent()
    {
        auto* actor = Target_Current.get().get();
        return (actor && !actor->IsDeleted()) ? actor : nullptr;
    }

    void SetTargetCurrent(RE::Actor* actor)
    {
        Target_Current = actor ? actor->GetHandle() : RE::ActorHandle{};
    }

    void ClearTargetMenuSession()
    {
        TargetMenuSessionActive = false;
        Target_Current.reset();
        FocusKind.clear();
    }

    void ClearOnGameLoad()
    {
        ClearTargetMenuSession();
        SceneCreatorOpenedForPending = false;
        SkipSceneCreatorOnce = false;
        OpenSceneCreatorOnce = false;
        YesNo_Creator_Sid = -1;
        YesNo_OverlayWasOpen = false;
    }

    bool ConsumeSkipSceneCreator(RE::StaticFunctionTag*)
    {
        const bool skip = SkipSceneCreatorOnce;
        SkipSceneCreatorOnce = false;
        return skip;
    }

    bool ConsumeOpenSceneCreator(RE::StaticFunctionTag*)
    {
        const bool open = OpenSceneCreatorOnce;
        OpenSceneCreatorOnce = false;
        return open;
    }

    void LastStage_Show(RE::StaticFunctionTag*, std::int32_t index, std::int32_t advanceKey, RE::BSFixedString nextName,
        std::vector<RE::BSFixedString> lines)
    {
        std::vector<std::string> text;
        text.reserve(lines.size());
        for (const auto& line : lines) {
            text.emplace_back(line.c_str() ? line.c_str() : "");
        }
        Hud::LastStageShow(static_cast<int>(index), advanceKey > 0 ? static_cast<std::uint32_t>(advanceKey) : 0,
            nextName.empty() ? std::string() : std::string(nextName.c_str()), text);
    }

    void LastStage_Hide(RE::StaticFunctionTag*)
    {
        Hud::LastStageHide();
    }

    void LastStage_SetMid(RE::StaticFunctionTag*, bool mid)
    {
        Hud::LastStageSetMid(mid);
    }

    std::int32_t LastStage_Index(RE::StaticFunctionTag*)
    {
        return Hud::LastStageIndex();
    }

    RE::Actor* LastStage_DrivenActor(RE::StaticFunctionTag*)
    {
        return Hud::LastStageDrivenActor();
    }

    void DispatchManagerMethodIntInt(const char* method, std::int32_t a, std::int32_t b);

    void LastStage_Request(RE::StaticFunctionTag*, std::int32_t sid, RE::Actor* caller, RE::BSFixedString castNames,
        bool playerInScene, RE::BSFixedString optionsJson)
    {
        const RE::FormID id = caller ? caller->GetFormID() : 0;
        const char* names = castNames.c_str();
        const char* options = optionsJson.c_str();
        StrategyDecision::RequestLastStage(sid, id, playerInScene, names ? names : "", options ? options : "",
            [sid](int line) { DispatchManagerMethodIntInt("LastStage_OnDecision", sid, line); });
    }

    static AnimationDB::FilterSpec ParseFilterJson(const char* json)
    {
        AnimationDB::FilterSpec spec;
        if (!json || !json[0])
            return spec;
        try {
            auto j = nlohmann::json::parse(json);
            if (j.contains("_actor_count") && j["_actor_count"].is_number())
                spec.actor_count = j["_actor_count"].get<int>();
            auto read_tags = [&](const char* k, std::vector<std::string>& out) {
                if (j.contains(k) && j[k].is_array()) {
                    for (const auto& el : j[k]) {
                        if (el.is_string())
                            out.push_back(AnimationDB::ToLower(el.get<std::string>()));
                    }
                }
            };
            read_tags("_must_tags", spec.must_tags);
            read_tags("_suppress_tags", spec.suppress_tags);
            if (j.contains("_require_all") && j["_require_all"].is_boolean())
                spec.require_all = j["_require_all"].get<bool>();
            else if (!spec.must_tags.empty())
                spec.require_all = true;
            if (j.contains("_creature") && j["_creature"].is_string()) {
                auto c = AnimationDB::ToLower(j["_creature"].get<std::string>());
                if (c == "require")
                    spec.creature = 1;
                else if (c == "exclude")
                    spec.creature = 2;
            }
            if (j.contains("_enabled_only") && j["_enabled_only"].is_boolean())
                spec.enabled_only = j["_enabled_only"].get<bool>();
            if (j.contains("_position_match") && j["_position_match"].is_boolean())
                spec.position_match = j["_position_match"].get<bool>();
            if (j.contains("_pos_genders") && j["_pos_genders"].is_array()) {
                for (const auto& el : j["_pos_genders"]) {
                    // 0..3 or "m" / "f" / "mc" / "fc".
                    if (const int g = AnimationDB::ParseGenderToken(el); g >= 0)
                        spec.pos_genders.push_back(g);
                }
            }
            if (j.contains("_pos_intersex") && j["_pos_intersex"].is_array()) {
                for (const auto& el : j["_pos_intersex"])
                    spec.pos_intersex.push_back(el.is_number() && el.get<double>() != 0 ? 1 : 0);
            }
            if (j.contains("_pos_race_keys") && j["_pos_race_keys"].is_array()) {
                for (const auto& el : j["_pos_race_keys"]) {
                    if (el.is_string())
                        spec.pos_race_keys.push_back(AnimationDB::ToLower(el.get<std::string>()));
                }
            }
            if (j.contains("_has_description") || j.contains("has_description"))
                spec.has_description = AnimationDB::ParseHasDescriptionMode(j);
            if (j.contains("_gender_match") && j["_gender_match"].is_boolean())
                spec.gender_match = j["_gender_match"].get<bool>();
            if (j.contains("_orgasm") && j["_orgasm"].is_string())
                spec.orgasm = AnimationDB::ParseOrgasmMode(j["_orgasm"].get<std::string>());
            AnimationDB::ParseCastOrgasm(j, spec);
            if (j.contains("_males") && j["_males"].is_number_integer())
                spec.males = j["_males"].get<int>();
            if (j.contains("_females") && j["_females"].is_number_integer())
                spec.females = j["_females"].get<int>();
            if (j.contains("_intersex") && j["_intersex"].is_number_integer())
                spec.intersex = j["_intersex"].get<int>();
            if (j.contains("_male_creatures") && j["_male_creatures"].is_number_integer())
                spec.male_creatures = j["_male_creatures"].get<int>();
            if (j.contains("_female_creatures") && j["_female_creatures"].is_number_integer())
                spec.female_creatures = j["_female_creatures"].get<int>();
            if (j.contains("_name_contains") && j["_name_contains"].is_string()) {
                std::string s = AnimationDB::ToLower(j["_name_contains"].get<std::string>());
                const auto b = s.find_first_not_of(" \t");
                const auto e = s.find_last_not_of(" \t");
                spec.name_contains = (b == std::string::npos) ? std::string() : s.substr(b, e - b + 1);
            }
            if (j.contains("_favorites_only") && j["_favorites_only"].is_boolean())
                spec.favorites_only = j["_favorites_only"].get<bool>();
            if (j.contains("_synonyms") && j["_synonyms"].is_string())
                spec.synonyms = AnimationDB::ParseSynonymMode(j["_synonyms"].get<std::string>());
            if (j.contains("_shuffle"))
                spec.shuffle = j["_shuffle"].is_boolean() ? j["_shuffle"].get<bool>()
                               : j["_shuffle"].is_number() && j["_shuffle"].get<double>() != 0;
            if (j.contains("_rank"))
                spec.rank = j["_rank"].is_boolean() ? j["_rank"].get<bool>()
                            : j["_rank"].is_number() && j["_rank"].get<double>() != 0;
            if (j.contains("_rank_pos_genders") && j["_rank_pos_genders"].is_array()) {
                for (const auto& el : j["_rank_pos_genders"]) {
                    // 0..3 or "m" / "f" / "mc" / "fc".
                    if (const int g = AnimationDB::ParseGenderToken(el); g >= 0)
                        spec.rank_pos_genders.push_back(g);
                }
            }
            // Scene-setting keys; JS sends `_bound` (from its DD probe), never scanned here (UI thread).
            // The cast's creatures: species (race-key sets) + gender, any filter mode.
            AnimationDB::ParseCreatureKeys(j, spec);
            AnimationDB::ParseSceneFilterKeys(j, spec);
        } catch (...) {
            webui_log::warn("ParseFilterJson failed");
        }
        return spec;
    }

    static nlohmann::json AnimRowToJson(const AnimationDB::AnimRow& row)
    {
        nlohmann::json j;
        j["_registry"] = row.registry;
        j["_name"] = row.name;
        j["_enabled"] = row.enabled;
        j["_favorite"] = AnimationDB::IsFavorite(row.registry);
        j["_play_count"] = AnimationDB::PlayCount(row.registry);
        j["_position_count"] = row.position_count;
        j["_stage_count"] = row.stage_count;
        j["_tags"] = row.tags;
        j["_pos_genders"] = row.pos_genders;
        j["_pos_any_sex"] = row.pos_any_sex;
        j["_pos_no_orgasm"] = row.pos_no_orgasm;
        j["_pos_speaking_modifiers"] = row.pos_speaking_modifiers;
        j["_clothed"] = row.pos_clothed;
        j["_stage_has_description"] = row.stage_has_description;
        nlohmann::json sd = nlohmann::json::object();
        for (const auto& [k, v] : row.stage_descriptions)
            sd[std::to_string(k)] = v;
        j["_stage_descriptions"] = sd;
        nlohmann::json ss = nlohmann::json::object();
        for (const auto& [k, v] : row.stage_speaking)
            ss[std::to_string(k)] = v;
        j["_stage_speaking"] = ss;
        nlohmann::json sc = nlohmann::json::object();
        for (const auto& [k, v] : row.stage_clothed)
            sc[std::to_string(k)] = v;
        j["_stage_clothed"] = sc;
        nlohmann::json st = nlohmann::json::object();
        for (const auto& [k, v] : row.stage_tags)
            st[std::to_string(k)] = v;
        j["_stage_tags"] = st;
        j["_transitions"] = row.transitions.is_object() ? row.transitions : nlohmann::json::object();
        j["_file_tags"] = row.file_tags;
        if (!row.creator.empty())
            j["_creator"] = row.creator;
        return j;
    }

    static void InvokeAnimDbQueryResult(const char* request_id, const nlohmann::json& payload)
    {
        nlohmann::json out = payload;
        out["_request_id"] = request_id ? request_id : "";
        WebUI_Invoke("animDbQueryResult(" + SafeDump(out) + ");");
    }

    void WebUI_HideAllPanels(RE::StaticFunctionTag*)
    {
        if (!TargetMenuSessionActive)
            WebUI_Invoke("hidePanel('target_menu_panel');");
        ActionCatalog::ClearMainPanelSelection();
        WebUI_Invoke("hidePanel('sex_menu_panel');");
        WebUI_Invoke("hidePanel('yesno_panel');");
        WebUI_Invoke("clearYesNoSolo();");
        WebUI_Invoke("hidePanel('scene_creator_panel');");
        WebUI_Invoke("hidePanel('description_editor_panel');");
        WebUI_Invoke("hidePanel('settings_panel');");
        WebUI_Invoke("hidePanel('profile_panel');");
        WebUI_Invoke("hidePanel('log_panel');");
    }

    void WebUI_CloseOverlay(RE::StaticFunctionTag*)
    {
        ClearTargetMenuSession();
        ActionCatalog::ClearMainPanelSelection();
        WebUI_Invoke("hidePanel('control_panel');");
        WebUI_Invoke("hidePanel('target_menu_panel');");
        WebUI_Invoke("hidePanel('sex_menu_panel');");
        WebUI_Invoke("hidePanel('yesno_panel');");
        WebUI_Invoke("hidePanel('scene_creator_panel');");
        WebUI_Invoke("hidePanel('description_editor_panel');");
        WebUI_Invoke("hidePanel('settings_panel');");
        WebUI_Invoke("hidePanel('profile_panel');");
        WebUI_Invoke("hidePanel('log_panel');");
        WebUI_Visibility_Hide();
    }

    static RE::TESQuest* FindMainQuest()
    {
        RE::TESQuest* quest = RE::TESForm::LookupByEditorID<RE::TESQuest>("SkyrimNet_SexLab");
        if (!quest) {
            quest = RE::TESDataHandler::GetSingleton()
                ->LookupForm<RE::TESQuest>(0x800, "SkyrimNet_SexLab.esp");
        }
        return quest;
    }

    void DispatchAnimationMenuExportState(RE::TESForm* thread, RE::TESForm* sl_scene);

    /// Opens the target menu for the given actor and focuses the PrismaUI view.
    /// Overlay already visible → hide (hotkey toggle), any focus actor.
    /// Returns false when the overlay cannot show (no DomReady / invalid view).
    bool Target_Menu_Open(RE::StaticFunctionTag*, RE::Actor* Target_Input, bool hasStrippedItems,
        bool editTagsPlayer, bool editTagsNonPlayer)
    {
        if (!Target_Input) {
            webui_log::warn("Target_Menu_Open called with null Actor.");
            return false;
        }

        if (!WebUI_IsReady()) {
            webui_log::critical(
                "Target_Menu_Open: overlay not ready (missing PrismaUI/views/SkyrimNet_SexLab/index.html?).");
            return false;
        }

        EditTagsPlayer = editTagsPlayer;
        EditTagsNonPlayer = editTagsNonPlayer;

        if (!WebUI_IsHidden()) {
            webui_log::info("Target_Menu_Open: overlay visible — hide");
            WebUI_Visibility_Hide();
            return true;
        }

        if (TargetCurrent() == Target_Input) {
            // Rebuild catalog so eligibilityRules re-evaluate against live focus state.
            if (!ActionCatalog::IsLoaded())
                ActionCatalog::Load();
            auto catalog = ActionCatalog::BuildUICatalog(hasStrippedItems);
            WebUI_Invoke(ConfigureTargetMenuScript(catalog));
            WebUI_Invoke("configureControlPanel(" + SafeDump(ActionCatalog::BuildMainPanelsCatalog()) + ");");
            WebUI_Invoke("showPanel('target_menu_panel');");
            WebUI_Visibility_Show();
            return true;
        }

        Reset_To_Default();
        SetTargetCurrent(Target_Input);
        TargetMenuSessionActive = true;

        if (!ActionCatalog::IsLoaded())
            ActionCatalog::Load();

        const auto targetFormId = Target_Input->GetFormID();
        uint64_t uuid = (PublicFormIDToUUID) ? PublicFormIDToUUID(targetFormId) : 0;
        std::string skyrimNetName = (uuid && SexLabNet::CrossDllStdStringSafe() && PublicGetActorNameByUUID)
            ? PublicGetActorNameByUUID(uuid)
            : "";
        const char* targetName = !skyrimNetName.empty() ? skyrimNetName.c_str() : Target_Input->GetName();
        const char* name = (targetName && targetName[0]) ? targetName : "Unknown";

        webui_log::info(
            "Target_Menu_Open triggered. Target: {} hasStrippedItems={} editTagsPlayer={} editTagsNonPlayer={}",
            name,
            hasStrippedItems,
            editTagsPlayer,
            editTagsNonPlayer);

        auto catalog = ActionCatalog::BuildUICatalog(hasStrippedItems);
        WebUI_Invoke(ConfigureTargetMenuScript(catalog));
        WebUI_Invoke("configureControlPanel(" + SafeDump(ActionCatalog::BuildMainPanelsCatalog()) + ");");
        const std::string uuidStr =
            uuid ? std::to_string(uuid) : std::to_string(static_cast<unsigned>(targetFormId));
        WebUI_Invoke(std::format("setTargetActor('{}', {}, {});", uuidStr, SafeDump(nlohmann::json(name)),
            static_cast<unsigned>(targetFormId)));

        WebUI_Invoke("showPanel('target_menu_panel');");
        WebUI_Visibility_Show();
        return true;
    }

    /// Re-resolve actionSwitch while the target menu stays open on Target_Current.
    void Target_Menu_Refresh(RE::StaticFunctionTag*, bool hasStrippedItems)
    {
        if (!TargetCurrent() && FocusKind.empty()) {
            // LLM / non-WebUI Outfit_* calls refresh harmlessly when menu is closed.
            return;
        }
        if (!ActionCatalog::IsLoaded())
            ActionCatalog::Load();

        webui_log::info("Target_Menu_Refresh hasStrippedItems={}", hasStrippedItems);
        auto catalog = ActionCatalog::BuildUICatalog(hasStrippedItems);
        WebUI_Invoke(ConfigureTargetMenuScript(catalog));
    }

    /// Resets the overlay and shows the sex_menu_panel for an active sex thread.
    void Sex_Menu_Open(RE::StaticFunctionTag*, [[maybe_unused]] RE::TESForm* thread, bool has_player)
    {
        webui_log::info("Sex_Menu_Open triggered. has_player={}", has_player);
        Reset_To_Default();
        WebUI_Invoke("showPanel('sex_menu_panel');");
        WebUI_Visibility_Show();
    }

    void YesNo_Open(RE::StaticFunctionTag*, RE::BSFixedString question, std::int32_t creator_sid)
    {
        YesNo_Creator_Sid = creator_sid;
        YesNo_OverlayWasOpen = !WebUI_IsHidden();
        webui_log::info("YesNo_Open creator_sid={} overlay_was_open={}", creator_sid, YesNo_OverlayWasOpen);
        nlohmann::json cfg;
        cfg["_question"] = question.c_str() ? question.c_str() : "";
        cfg["_creator_sid"] = creator_sid;
        // One Invoke per path: separate Invokes are not applied in issue order, so a WebUI_HideAllPanels
        // clearYesNoSolo / hidePanel('yesno_panel') could land after the dialogue and hide it.
        if (YesNo_OverlayWasOpen) {
            // WebUI already open: dialogue on top, current view untouched.
            WebUI_Invoke("openYesNoOnTop(" + SafeDump(cfg) + ");");
            return;
        }
        // WebUI closed: the dialogue only (JS hides every panel + ControlPanel, then shows it), before Show
        // so the first frame is already the bare dialogue.
        ActionCatalog::ClearMainPanelSelection();
        WebUI_Invoke("openYesNoSolo(" + SafeDump(cfg) + ");");
        WebUI_Visibility_Show(false);
    }

    // Solo choice list (e.g. SkyrimNet_DOM torture reasons): { title, options:[{type:papyrus,...}] }. Same Invoke
    // rules as YesNo_Open: one Invoke per path, so a hide sent earlier can't land after the list.
    void Choice_Open(RE::StaticFunctionTag*, RE::BSFixedString json)
    {
        const char* raw = json.c_str();
        if (!raw || !raw[0])
            return;
        nlohmann::json cfg;
        try {
            cfg = nlohmann::json::parse(raw);
        } catch (...) {
            webui_log::warn("Choice_Open: bad JSON");
            return;
        }
        if (!cfg.is_object())
            return;
        const bool wasOpen = !WebUI_IsHidden();
        webui_log::info("Choice_Open options={} overlay_was_open={}",
            cfg.contains("options") && cfg["options"].is_array() ? cfg["options"].size() : 0, wasOpen);
        if (wasOpen) {
            WebUI_Invoke("openChoiceOnTop(" + SafeDump(cfg) + ");");
            return;
        }
        ActionCatalog::ClearMainPanelSelection();
        WebUI_Invoke("openChoiceSolo(" + SafeDump(cfg) + ");");
        WebUI_Visibility_Show(false);
    }

    // The reason picker mod's answer (OrgasmEngine::SetReasonPicker): reopen the Punish panel on its kept values with
    // this reason ("" = unchanged; a reason the object does not hold shows as a custom one).
    void Punish_Reopen(RE::StaticFunctionTag*, RE::BSFixedString reason)
    {
        const std::string why = reason.c_str() ? reason.c_str() : "";
        webui_log::info("Punish_Reopen reason='{}'", why);
        WebUI_Invoke("reopenPunishPanel(" + SafeDump(nlohmann::json{ { "reason", why } }) + ");");
        WebUI_Visibility_Show(false);
    }

    void SceneCreator_Open(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        webui_log::info("SceneCreator_Open");
        ActionCatalog::ClearMainPanelSelection();
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            auto parsed = nlohmann::json::parse(raw);
            dumped = SafeDump(parsed);
            webui_log::info("SceneCreator_Open state bytes={}", dumped.size());
        } catch (const std::exception& e) {
            webui_log::error("SceneCreator_Open: bad state_json ({}); using {{}}", e.what());
        } catch (...) {
            webui_log::error("SceneCreator_Open: bad state_json; using {{}}");
        }
        SceneCreatorOpenedForPending = true;
        // One Invoke: hide/clear/configure/show land in order (the previous WebUI_HideAllPanels +
        // configureSceneCreator + showPanel split across three Invokes could have the hide land after
        // the show, leaving the panel hidden — see openYesNoSolo's comment for the same race).
        WebUI_Invoke(std::format(
            "openSceneCreatorPanel({}, {});", dumped, TargetMenuSessionActive ? "true" : "false"));
        WebUI_Visibility_Show();
    }

    /// Yes from the YesNo gate dialogue is supposed to always be followed by SceneCreator_Open, which
    /// replaces the "Opening Scene Creator..." placeholder it leaves up (YesNo_Open, button 0, WebUI
    /// closed). A few Papyrus paths resolve the scene directly instead (no active creator for the sid,
    /// or the creator already opened once): this closes that stale placeholder instead of leaving it
    /// stuck. No-op when the WebUI was already open before the dialogue (nothing to clean up there).
    void WebUI_CloseYesNoIfSolo(RE::StaticFunctionTag*)
    {
        if (YesNo_OverlayWasOpen)
            return;
        webui_log::info("WebUI_CloseYesNoIfSolo: no Scene Creator followed, closing the placeholder");
        WebUI_Invoke("hidePanel('yesno_panel');");
        WebUI_Invoke("clearYesNoSolo();");
        WebUI_Visibility_Hide();
    }

    void SceneCreator_Configure(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            dumped = SafeDump(nlohmann::json::parse(raw));
        } catch (const std::exception& e) {
            webui_log::error("SceneCreator_Configure: bad state_json ({}); using {{}}", e.what());
        } catch (...) {
            webui_log::error("SceneCreator_Configure: bad state_json; using {{}}");
        }
        WebUI_Invoke(std::string("configureSceneCreator(") + dumped + ");");
    }

    void Bondage_Configure(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        nlohmann::json hint = nlohmann::json::object();
        try {
            hint = nlohmann::json::parse(raw);
        } catch (const std::exception& e) {
            webui_log::error("Bondage_Configure: bad state_json ({}); using {{}}", e.what());
            hint = nlohmann::json::object();
        } catch (...) {
            webui_log::error("Bondage_Configure: bad state_json; using {{}}");
            hint = nlohmann::json::object();
        }

        RE::Actor* target = nullptr;
        const std::uint32_t fid = FormIdFromHint(hint);
        if (fid) {
            if (auto* form = RE::TESForm::LookupByID(fid))
                target = form->As<RE::Actor>();
        }
        webui_log::info("Bondage_Configure hint target={:08X} actor={} json={}", fid, target ? "ok" : "null",
            SafeDump(hint));

        if (BondageCatalog::ApiCatalogReady()) {
            SendBondageChunks(target, hint, BondageCatalog::ApiGroups(), true, "api");
            return;
        }

        SendBondageChunks(target, hint, BondageCatalog::FileGroups(), false, "file");
        auto api = BondageCatalog::ApiGroups();
        if (!api.empty())
            SendBondageChunks(target, hint, api, true, "api");
    }

    void ActorAnimMeta_Result(RE::StaticFunctionTag*, RE::BSFixedString json)
    {
        const char* raw = json.c_str() ? json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            dumped = SafeDump(nlohmann::json::parse(raw));
        } catch (...) {
            webui_log::warn("ActorAnimMeta_Result: bad json");
        }
        WebUI_Invoke(std::string("actorAnimMetaResult(") + dumped + ");");
    }

    void WebUI_SetHotkey(RE::StaticFunctionTag*, std::int32_t dxScanCode, bool enabled)
    {
        webui_log::info("WebUI_SetHotkey dx={:#x} enabled={}", static_cast<uint32_t>(dxScanCode), enabled);
        WebUI_SetMenuHotkey(static_cast<uint32_t>(dxScanCode), enabled);
    }

    void WebUI_SetLastRebuildTimestamp(RE::StaticFunctionTag*, RE::BSFixedString timestamp)
    {
        const char* ts = timestamp.c_str();
        SexLabNet::SetLastRebuildTimestamp(ts ? ts : "");
        SexLabNet::InvokeConfigureSettingsPanel();
    }

    void WebUI_SetSexLabAnimCount(RE::StaticFunctionTag*, std::int32_t sexlabCount)
    {
        SexLabNet::SetSexLabAnimCount(sexlabCount);
        SexLabNet::InvokeConfigureSettingsPanel();
    }

    void Animation_Menu_Open(RE::StaticFunctionTag*, RE::TESForm* thread, RE::TESForm* sl_scene, RE::Actor* focus)
    {
        if (!thread || !sl_scene) {
            webui_log::warn("Animation_Menu_Open: null thread or scene");
            return;
        }
        webui_log::info("Animation_Menu_Open");
        ClearTargetMenuSession();
        // The Scene view resolves from the target: with none, it opens the Scene Creator.
        SetTargetCurrent(focus);
        WebUI_HideAllPanels(nullptr);
        DispatchAnimationMenuExportState(thread, sl_scene);
    }

    void Animation_Menu_Show(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            dumped = SafeDump(nlohmann::json::parse(raw));
        } catch (...) {
            webui_log::warn("Animation_Menu_Show: bad state_json");
        }
        WebUI_Invoke(std::string("configureAnimationMenu(") + dumped + ");");
        WebUI_Invoke("showPanel('description_editor_panel');");
        WebUI_Visibility_Show();
    }

    void Animation_Menu_Configure(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            dumped = SafeDump(nlohmann::json::parse(raw));
        } catch (...) {
            webui_log::warn("Animation_Menu_Configure: bad state_json");
        }
        WebUI_Invoke(std::string("configureAnimationMenu(") + dumped + ");");
    }

    void SceneConnections_Show(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            dumped = SafeDump(nlohmann::json::parse(raw));
        } catch (...) {
            webui_log::warn("SceneConnections_Show: bad state_json");
        }
        WebUI_Invoke(std::string("configureSceneConnections(") + dumped + ");");
    }

    void SceneInfos_Seed(RE::StaticFunctionTag*, RE::BSFixedString state_json)
    {
        const char* raw = state_json.c_str() ? state_json.c_str() : "{}";
        std::string dumped = "{}";
        try {
            dumped = SafeDump(nlohmann::json::parse(raw));
        } catch (...) {
            webui_log::warn("SceneInfos_Seed: bad state_json");
        }
        WebUI_Invoke(std::string("seedSceneInfos(") + dumped + ");");
    }

    /// Formats [script.func] msg, logs it through SKSE, and returns the same string to Papyrus.
    RE::BSFixedString TraceLog(RE::BSScript::IVirtualMachine*, RE::VMStackID stackID, RE::StaticFunctionTag*,
        RE::BSFixedString script_name,
        RE::BSFixedString func, RE::BSFixedString msg)
    {
        const char* script = script_name.c_str() ? script_name.c_str() : "";
        const char* fn = func.c_str() ? func.c_str() : "";
        const char* body = msg.c_str() ? msg.c_str() : "";
        const bool prof = Profiler::Recording();
        const auto t0 = prof ? Profiler::Now() : 0;
        std::string formatted = std::format("[{}.{}] {}", script, fn, body);
        SKSE::log::info("{}", formatted);
        RE::BSFixedString out(formatted);
        if (prof)
            Profiler::Complete(Profiler::kSrcTrace, std::string(script) + "." + fn, t0, Profiler::Now() - t0,
                static_cast<std::uint32_t>(stackID));
        return out;
    }

    // --- Profiler natives (SkyrimNet_SexLab_WebUI.Prof_*). Contract: checkpoints/profile/checkpoint-04.md ---

    std::int32_t Prof_Begin(RE::BSScript::IVirtualMachine*, RE::VMStackID stackID, RE::StaticFunctionTag*,
        RE::BSFixedString source, RE::BSFixedString key, std::int32_t slThread)
    {
        if (!Profiler::Recording())
            return 0;
        const std::string_view src = source.c_str() ? source.c_str() : "";
        const auto s = src == "wait" ? Profiler::kSrcWait : Profiler::kSrcPapyrus;
        return static_cast<std::int32_t>(
            Profiler::Begin(s, key.c_str() ? key.c_str() : "", slThread, static_cast<std::uint32_t>(stackID)));
    }

    void Prof_End(RE::BSScript::IVirtualMachine*, RE::VMStackID stackID, RE::StaticFunctionTag*, std::int32_t id,
        RE::BSFixedString detail)
    {
        if (id == 0)
            return;
        Profiler::End(static_cast<std::uint32_t>(id), detail.c_str() ? detail.c_str() : "",
            static_cast<std::uint32_t>(stackID));
    }

    void Prof_Mark(RE::BSScript::IVirtualMachine*, RE::VMStackID stackID, RE::StaticFunctionTag*,
        RE::BSFixedString key, std::int32_t slThread, RE::BSFixedString detail)
    {
        if (!Profiler::Recording())
            return;
        Profiler::Mark(key.c_str() ? key.c_str() : "", slThread, detail.c_str() ? detail.c_str() : "",
            static_cast<std::uint32_t>(stackID));
    }

    void Prof_CalibMark(RE::BSScript::IVirtualMachine*, RE::VMStackID stackID, RE::StaticFunctionTag*,
        RE::BSFixedString key)
    {
        Profiler::CalibMark(key.c_str() ? key.c_str() : "", static_cast<std::uint32_t>(stackID));
    }

    void Prof_SetRecording(RE::BSScript::IVirtualMachine*, RE::VMStackID, RE::StaticFunctionTag*, bool on)
    {
        Profiler::SetRecordingFromCalibration(on);
    }

    void Prof_EnterProfiling(RE::BSScript::IVirtualMachine*, RE::VMStackID, RE::StaticFunctionTag*)
    {
        Profiler::EnterProfiling();
    }

    void Prof_CalibrateCpp(RE::BSScript::IVirtualMachine*, RE::VMStackID, RE::StaticFunctionTag*, std::int32_t n,
        bool on)
    {
        Profiler::CalibrateCpp(n, on);
    }

    /// sexlab.debug.verbose (dashboard Verbose logging), read live.
    bool IsVerbose_Native(RE::StaticFunctionTag*) { return SexLabNet::IsVerbose(); }

    /// sexlab.actors.dead_allowed (dashboard Dead actors can join scenes), read live.
    bool IsDeadAllowed_Native(RE::StaticFunctionTag*) { return SexLabNet::IsDeadAllowed(); }

    /// Re-hashes the SexLab 1.66 corpse patch pex files: the first missing / mismatched file, or "".
    RE::BSFixedString CorpsePatchMismatch_Native(RE::StaticFunctionTag*, bool pplus)
    {
        return CorpsePatch::Recheck(pplus);
    }

    /// TraceLog that only writes when verbose; tagged [V]. Info level so it shows without the debug level.
    void DebugLog(RE::StaticFunctionTag*, RE::BSFixedString script_name, RE::BSFixedString func,
        RE::BSFixedString msg)
    {
        if (!SexLabNet::IsVerbose())
            return;
        SKSE::log::info("[V] [{}.{}] {}", script_name.c_str() ? script_name.c_str() : "",
            func.c_str() ? func.c_str() : "", msg.c_str() ? msg.c_str() : "");
    }

    namespace
    {
        constexpr float kDefaultNearbyRadius = 1600.f;
        float g_nearbyRadius = kDefaultNearbyRadius;

        constexpr float kAllowedRadii[] = { 1600.f, 2400.f, 3200.f, 4000.f, 4800.f };


        std::string ActorDisplayNameLocal(RE::Actor* actor)
        {
            if (!actor)
                return "Unknown";
            uint64_t uuid = PublicFormIDToUUID ? PublicFormIDToUUID(actor->GetFormID()) : 0;
            if (uuid && SexLabNet::CrossDllStdStringSafe() && PublicGetActorNameByUUID) {
                std::string n = PublicGetActorNameByUUID(uuid);
                if (!n.empty())
                    return n;
            }
            const char* dn = actor->GetDisplayFullName();
            if (dn && dn[0])
                return dn;
            const char* n = actor->GetName();
            return (n && n[0]) ? n : "Unknown";
        }

        struct NearbyClassify {
            std::string status;  // sexlab | ok | reason (<=5)
            bool selectable = false;
            int sortRank = 2;  // 0 sexlab, 1 ok, 2 ineligible
        };

        NearbyClassify ClassifyNearbyActor(RE::Actor* actor)
        {
            NearbyClassify out;
            out.status = "gone";
            out.selectable = false;
            out.sortRank = 2;
            if (!actor || actor->IsDeleted())
                return out;
            if (actor->IsChild()) {
                out.status = "child";
                return out;
            }
            if (actor->IsDead() && !SexLabNet::IsDeadAllowed()) {
                out.status = "dead";
                return out;
            }
            if (actor->IsInCombat()) {
                out.status = "cmbt";
                return out;
            }
            if (auto* ostim = ActorLocker::OstimActorCountFaction()) {
                if (actor->IsInFaction(ostim)) {
                    out.status = "ostim";
                    return out;
                }
            }
            if (auto* anim = ActorLocker::SexLabAnimatingFaction()) {
                if (actor->IsInFaction(anim)) {
                    out.status = "sexlab";
                    out.selectable = true;
                    out.sortRank = 0;
                    return out;
                }
            }
            // Held by a Scene_Creator but not yet animating. Control Panel may still target it.
            if (ActorLocker::IsLocked(actor)) {
                out.status = "locked";
                out.selectable = true;
                out.sortRank = 0;
                return out;
            }
            if (!actor->Is3DLoaded()) {
                out.status = "load";
                return out;
            }
            out.status = "ok";
            out.selectable = true;
            out.sortRank = 1;
            return out;
        }

        std::string CropActorLabelName(const std::string& name, std::size_t maxLen = 10)
        {
            if (name.size() <= maxLen)
                return name;
            return name.substr(0, maxLen);
        }

        /// Display text for a nearby status; `status` itself stays lowercase for JS logic.
        std::string NearbyReasonLabel(const std::string& status)
        {
            if (status == "sexlab") return "SexLab";
            if (status == "ostim") return "Ostim";
            if (status == "child") return "Child";
            if (status == "dead") return "Dead";
            if (status == "cmbt") return "Combat";
            if (status == "load") return "Unloaded";
            if (status == "gone") return "Gone";
            if (status == "locked") return "Locked";
            return status;
        }

        std::string MakeNearbyLabel(const std::string& name, const NearbyClassify& cls)
        {
            const std::string cropped = CropActorLabelName(name);
            if (cls.status == "ok")
                return cropped;
            return cropped + " (" + NearbyReasonLabel(cls.status) + ")";
        }

        bool IsSexLabAnimatingActor(RE::Actor* actor)
        {
            if (!actor)
                return false;
            if (auto* anim = ActorLocker::SexLabAnimatingFaction())
                return actor->IsInFaction(anim);
            return false;
        }

        void PushNearbyJsonEntry(nlohmann::json& nearby, RE::Actor* actor, RE::Actor* distAnchor, bool isPlayer)
        {
            if (!actor)
                return;
            const auto formId = actor->GetFormID();
            uint64_t uuid = PublicFormIDToUUID ? PublicFormIDToUUID(formId) : 0;
            const std::string uuidStr =
                uuid ? std::to_string(uuid) : std::to_string(static_cast<unsigned>(formId));

            float dist = 0.f;
            if (distAnchor)
                dist = actor->GetPosition().GetDistance(distAnchor->GetPosition());

            const std::string name = ActorDisplayNameLocal(actor);
            const NearbyClassify cls = ClassifyNearbyActor(actor);

            nearby.push_back({
                { "name", name },
                { "label", MakeNearbyLabel(name, cls) },
                { "uuid", uuidStr },
                { "formId", static_cast<std::uint32_t>(formId) },
                { "dist", dist },
                { "status", cls.status },
                { "selectable", cls.selectable },
                { "sortRank", cls.sortRank },
                { "isPlayer", isPlayer },
                { "gender", ActorSexLabGender(actor) }
            });
        }

        /// Papyrus script / function names: letters, digits, underscore only.
        bool IsPapyrusIdentifier(const std::string& s)
        {
            if (s.empty() || s.size() > 128)
                return false;
            for (char c : s) {
                if (!(std::isalnum(static_cast<unsigned char>(c)) || c == '_'))
                    return false;
            }
            return true;
        }

        /// Async String result → papyrusQueryResult({requestId, ok, value}) on the main thread.
        class PapyrusQueryCallback : public RE::BSScript::IStackCallbackFunctor
        {
        public:
            explicit PapyrusQueryCallback(std::int64_t a_requestId) : requestId(a_requestId) {}

            void operator()(RE::BSScript::Variable a_result) override
            {
                nlohmann::json out;
                out["requestId"] = requestId;
                out["ok"] = true;
                out["value"] = a_result.IsString() ? std::string(a_result.GetString()) : std::string();
                std::string js = std::string("papyrusQueryResult(") + SafeDump(out) + ");";
                SKSE::GetTaskInterface()->AddTask([js = std::move(js)]() { WebUI_Invoke(js); });
            }
            void SetObject(const RE::BSTSmartPointer<RE::BSScript::Object>&) override {}

            std::int64_t requestId = 0;
        };

        void PapyrusQueryFail(std::int64_t requestId)
        {
            nlohmann::json out;
            out["requestId"] = requestId;
            out["ok"] = false;
            out["value"] = "";
            WebUI_Invoke(std::string("papyrusQueryResult(") + SafeDump(out) + ");");
        }
    }

    bool SetNearbyRadius(float radius)
    {
        for (float allowed : kAllowedRadii) {
            if (std::fabs(radius - allowed) < 0.5f) {
                g_nearbyRadius = allowed;
                return true;
            }
        }
        return false;
    }

    float GetNearbyRadius()
    {
        return g_nearbyRadius;
    }

    /// Soft session checks for the nearby scan. StorageUtil lock + SexLab IsValidActor applied in Papyrus.
    bool IsAvailableActor(RE::Actor* actor)
    {
        if (!actor || actor->IsDeleted())
            return false;
        if (!actor->Is3DLoaded())
            return false;
        if (actor->IsDead() && !SexLabNet::IsDeadAllowed())
            return false;
        if (actor->IsInCombat())
            return false;
        if (auto* anim = ActorLocker::SexLabAnimatingFaction()) {
            if (actor->IsInFaction(anim))
                return false;
        }
        if (auto* ostim = ActorLocker::OstimActorCountFaction()) {
            if (actor->IsInFaction(ostim))
                return false;
        }
        if (ActorLocker::IsLocked(actor))
            return false;
        return true;
    }

    void SetNearbyActorsJson(RE::StaticFunctionTag*, RE::BSFixedString json)
    {
        const char* raw = json.c_str() ? json.c_str() : "[]";
        try {
            auto arr = nlohmann::json::parse(raw);
            if (!arr.is_array()) {
                webui_log::warn("SetNearbyActorsJson: not an array — keeping prior nearby list");
                return;
            }
            if (arr.empty()) {
                // Non-destructive: Papyrus tighten found nobody; keep C++ soft sync list.
                webui_log::warn("SetNearbyActorsJson: empty tighten — keeping prior nearby list");
                return;
            }
            auto* player = RE::PlayerCharacter::GetSingleton();
            nlohmann::json nearby = nlohmann::json::array();
            for (auto& item : arr) {
                if (!item.is_object())
                    continue;
                uint32_t formId = 0;
                if (item.contains("formId") && item["formId"].is_number())
                    formId = item["formId"].get<uint32_t>();
                else if (item.contains("_form_id") && item["_form_id"].is_number())
                    formId = item["_form_id"].get<uint32_t>();
                auto* ak = formId ? RE::TESForm::LookupByID<RE::Actor>(formId) : nullptr;
                if (!ak)
                    continue;
                const bool isPlayer = player && ak == player;
                PushNearbyJsonEntry(nearby, ak, player, isPlayer);
            }
            if (nearby.empty()) {
                webui_log::warn("SetNearbyActorsJson: no resolvable actors — keeping prior nearby list");
                return;
            }
            std::sort(nearby.begin(), nearby.end(), [](const nlohmann::json& a, const nlohmann::json& b) {
                const bool ap = a.value("isPlayer", false);
                const bool bp = b.value("isPlayer", false);
                if (ap != bp)
                    return ap && !bp;
                const int ar = a.value("sortRank", 2);
                const int br = b.value("sortRank", 2);
                if (ar != br)
                    return ar < br;
                return a.value("dist", 0.f) < b.value("dist", 0.f);
            });
            webui_log::info("SetNearbyActorsJson: tightened count={}", nearby.size());
            WebUI_Invoke("setNearbyActors(" + SafeDump(nearby) + ");");
        } catch (...) {
            webui_log::warn("SetNearbyActorsJson: bad JSON — keeping prior nearby list");
        }
    }

    void PopulateNearbyActors(float radius)
    {
        if (radius > 0.f && SetNearbyRadius(radius)) {
            // updated
        } else if (radius > 0.f) {
            webui_log::warn("PopulateNearbyActors: invalid radius {}, keeping {}", radius, g_nearbyRadius);
        }

        auto* player = RE::PlayerCharacter::GetSingleton();
        if (player) {
            const auto formId = player->GetFormID();
            uint64_t playerUUID = PublicFormIDToUUID ? PublicFormIDToUUID(formId) : 0;
            const std::string uuidStr =
                playerUUID ? std::to_string(playerUUID) : std::to_string(static_cast<unsigned>(formId));
            std::string playerName = ActorDisplayNameLocal(player);
            WebUI_Invoke(std::format("setPlayerActor('{}', {}, {}, {});", uuidStr, SafeDump(nlohmann::json(playerName)),
                static_cast<unsigned>(formId), ActorSexLabGender(player)));
        }

        if (!player) {
            WebUI_Invoke("setNearbyActors([]);");
            return;
        }

        const float radiusSq = g_nearbyRadius * g_nearbyRadius;
        const auto playerPos = player->GetPosition();
        std::vector<RE::Actor*> scanned;
        scanned.reserve(64);
        int considered = 0;
        int distSkip = 0;
        std::vector<std::string> distSkipSamples;

        auto addUnique = [&](RE::Actor* actor) {
            if (!actor || actor->IsDeleted())
                return;
            const auto id = actor->GetFormID();
            for (auto* existing : scanned) {
                if (existing && existing->GetFormID() == id)
                    return;
            }
            scanned.push_back(actor);
        };

        // Player always listed (status may grey them).
        addUnique(player);

        if (auto* lists = RE::ProcessLists::GetSingleton()) {
            lists->ForEachHighActor([&](RE::Actor* actor) {
                if (!actor || actor == player)
                    return RE::BSContainer::ForEachResult::kContinue;
                if (actor->IsDeleted())
                    return RE::BSContainer::ForEachResult::kContinue;
                ++considered;
                const float distSq = actor->GetPosition().GetSquaredDistance(playerPos);
                if (distSq > radiusSq) {
                    ++distSkip;
                    if (distSkipSamples.size() < 8) {
                        const float dist = std::sqrt(distSq);
                        distSkipSamples.push_back(
                            std::format("{}@{:.0f}", ActorDisplayNameLocal(actor), dist));
                    }
                    return RE::BSContainer::ForEachResult::kContinue;
                }
                addUnique(actor);
                return RE::BSContainer::ForEachResult::kContinue;
            });
        }

        // Keep current focus in the list even outside radius.
        if (auto* focus = TargetCurrent(); focus && focus != player)
            addUnique(focus);

        nlohmann::json nearby = nlohmann::json::array();
        for (auto* ak : scanned)
            PushNearbyJsonEntry(nearby, ak, player, ak == player);

        std::sort(nearby.begin(), nearby.end(), [](const nlohmann::json& a, const nlohmann::json& b) {
            const bool ap = a.value("isPlayer", false);
            const bool bp = b.value("isPlayer", false);
            if (ap != bp)
                return ap && !bp;
            const int ar = a.value("sortRank", 2);
            const int br = b.value("sortRank", 2);
            if (ar != br)
                return ar < br;
            return a.value("dist", 0.f) < b.value("dist", 0.f);
        });

        std::string distSkipDetail;
        for (std::size_t i = 0; i < distSkipSamples.size(); ++i) {
            if (i)
                distSkipDetail += ", ";
            distSkipDetail += distSkipSamples[i];
        }
        if (distSkip > 0) {
            webui_log::info(
                "PopulateNearbyActors: radius={} considered={} listed={} distSkip={}{}",
                g_nearbyRadius,
                considered,
                scanned.size(),
                distSkip,
                distSkipDetail.empty() ? "" : std::format(" [{}]", distSkipDetail));
        } else {
            webui_log::info(
                "PopulateNearbyActors: radius={} considered={} listed={} distSkip=0",
                g_nearbyRadius,
                considered,
                scanned.size());
        }

        WebUI_Invoke("setNearbyActors(" + SafeDump(nearby) + ");");
    }

    void Call_MultiTarget_Menu_Selection()
    {
        auto* player = RE::PlayerCharacter::GetSingleton();
        if (!player) {
            webui_log::warn("Call_MultiTarget_Menu_Selection: no player");
            return;
        }

        webui_log::info("Call_MultiTarget_Menu_Selection: dispatching Papyrus MultiTarget_Menu_Selection");

        SKSE::GetTaskInterface()->AddTask([player]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("Call_MultiTarget_Menu_Selection: no VM");
                return;
            }

            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("Call_MultiTarget_Menu_Selection: quest SkyrimNet_SexLab not found");
                return;
            }

            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Menu", scriptObject);
            if (!scriptObject) {
                webui_log::error("Call_MultiTarget_Menu_Selection: bound script SkyrimNet_SexLab_Menu not found");
                return;
            }

            auto* args = RE::MakeFunctionArguments(static_cast<RE::Actor*>(player));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString("MultiTarget_Menu_Selection"), args, callback);
            webui_log::info("Call_MultiTarget_Menu_Selection: dispatched");
        });
    }

    void DispatchAnimationMenuExportState(RE::TESForm* thread, RE::TESForm* sl_scene)
    {
        if (!thread || !sl_scene) {
            webui_log::warn("DispatchAnimationMenuExportState: null args");
            return;
        }

        SKSE::GetTaskInterface()->AddTask([sl_scene]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("DispatchAnimationMenuExportState: no VM");
                return;
            }

            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("DispatchAnimationMenuExportState: quest not found");
                return;
            }

            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(sl_scene->GetFormType()), sl_scene);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Scene", scriptObject);
            if (!scriptObject) {
                webui_log::error("DispatchAnimationMenuExportState: Scene script not bound");
                return;
            }

            // No thread argument: a TESForm* does not bind to the script's sslThreadController parameter.
            auto* args = RE::MakeFunctionArguments();
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString("WebUI_ExportAnimationMenuState"), args,
                callback);
            webui_log::info("DispatchAnimationMenuExportState: dispatched");
        });
    }

    static void DispatchManagerMethod(const char* method, std::int32_t a, std::int32_t b)
    {
        SKSE::GetTaskInterface()->AddTask([method, a, b]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("DispatchManagerMethod: no VM");
                return;
            }

            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("DispatchManagerMethod: quest not found");
                return;
            }

            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Scene_Manager", scriptObject);
            if (!scriptObject) {
                webui_log::error("DispatchManagerMethod: Manager script not bound");
                return;
            }

            int arg_a = static_cast<int>(a);
            int arg_b = static_cast<int>(b);
            auto* args = RE::MakeFunctionArguments(std::move(arg_a), std::move(arg_b));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString(method), args, callback);
        });
    }

    static void DispatchManagerMethodStr(const char* method, std::int32_t a, const std::string& b)
    {
        std::string methodName = method ? method : "";
        std::string payload = b;
        SKSE::GetTaskInterface()->AddTask([methodName, a, payload]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("DispatchManagerMethodIntStr: no VM");
                return;
            }

            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("DispatchManagerMethodIntStr: quest not found");
                return;
            }

            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Scene_Manager", scriptObject);
            if (!scriptObject) {
                webui_log::error("DispatchManagerMethodIntStr: Manager script not bound");
                return;
            }

            int arg_a = static_cast<int>(a);
            RE::BSFixedString arg_b(payload.c_str());
            auto* args = RE::MakeFunctionArguments(std::move(arg_a), std::move(arg_b));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString(methodName.c_str()), args, callback);
            webui_log::info("DispatchManagerMethodIntStr: {}", methodName);
        });
    }
    void DispatchManagerMethodIntInt(const char* method, std::int32_t a, std::int32_t b)
    {
        DispatchManagerMethod(method, a, b);
    }

    void DispatchManagerMethodIntStr(const char* method, std::int32_t a, const std::string& b)
    {
        DispatchManagerMethodStr(method, a, b);
    }

    void DispatchManagerMethodStrOnly(const char* method, const std::string& b)
    {
        std::string methodName = method ? method : "";
        std::string payload = b;
        SKSE::GetTaskInterface()->AddTask([methodName, payload]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("DispatchManagerMethodStrOnly: no VM");
                return;
            }
            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("DispatchManagerMethodStrOnly: quest not found");
                return;
            }
            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Scene_Manager", scriptObject);
            if (!scriptObject) {
                webui_log::error("DispatchManagerMethodStrOnly: Manager script not bound");
                return;
            }
            auto* args = RE::MakeFunctionArguments(RE::BSFixedString(payload.c_str()));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString(methodName.c_str()), args, callback);
            webui_log::info("DispatchManagerMethodStrOnly: {}", methodName);
        });
    }

    void HandleAnimDbQuery(const char* value)
    {
        if (!value)
            return;
        try {
            auto j = nlohmann::json::parse(value);
            const std::string request_id = j.value("_request_id", "");
            const std::string query_type = j.value("_type", "tags");
            const std::string filter_raw = j.contains("_filter") ? SafeDump(j["_filter"]) : "{}";
            const int n = j.value("_n", 20);
            auto spec = ParseFilterJson(filter_raw.c_str());

            if (query_type == "anims") {
                nlohmann::json rows = nlohmann::json::array();
                std::unordered_set<std::string> seen;
                for (const auto& row : AnimationDB::QueryTopNAnims(spec, n)) {
                    rows.push_back(AnimRowToJson(row));
                    seen.insert(row.registry);
                }
                if (j.contains("_also_registries") && j["_also_registries"].is_array()) {
                    for (const auto& el : j["_also_registries"]) {
                        if (!el.is_string())
                            continue;
                        const std::string reg = el.get<std::string>();
                        if (reg.empty() || seen.contains(reg))
                            continue;
                        if (auto row = AnimationDB::GetByRegistry(reg)) {
                            if (spec.has_description != 0) {
                                const bool any = AnimationDB::RowHasAnyDescription(*row);
                                if (spec.has_description == 1 && !any)
                                    continue;
                                if (spec.has_description == 2 && any)
                                    continue;
                            }
                            // Pinned: a selected / in-thread row the filter did not return (the UI shows it only in
                            // the selected list on top, never among the filter matches below).
                            auto pinned = AnimRowToJson(*row);
                            pinned["_pinned"] = true;
                            rows.push_back(std::move(pinned));
                        } else if (spec.has_description == 0)
                            rows.push_back(nlohmann::json{ { "_registry", reg }, { "_pinned", true } });
                        seen.insert(reg);
                    }
                }
                webui_log::info(
                    "HandleAnimDbQuery anims id={} actor_count={} gender_match={} orgasm={} creatures={} has_description={} results={} "
                    "total={}",
                    request_id,
                    spec.actor_count ? *spec.actor_count : -1,
                    spec.gender_match,
                    spec.orgasm,
                    AnimationDB::CreaturesLogText(spec),
                    spec.has_description,
                    rows.size(),
                    AnimationDB::TotalEnabledCount());
                nlohmann::json payload;
                payload["_anims"] = rows;
                payload["_total_enabled"] = AnimationDB::TotalEnabledCount();
                InvokeAnimDbQueryResult(request_id.c_str(), payload);
            } else if (query_type == "anim") {
                const std::string reg = j.value("_registry", "");
                nlohmann::json rows = nlohmann::json::array();
                if (!reg.empty()) {
                    if (auto row = AnimationDB::GetByRegistry(reg))
                        rows.push_back(AnimRowToJson(*row));
                }
                webui_log::info("HandleAnimDbQuery anim id={} registry={} found={}", request_id, reg, !rows.empty());
                nlohmann::json payload;
                payload["_anims"] = rows;
                payload["_total_enabled"] = AnimationDB::TotalEnabledCount();
                InvokeAnimDbQueryResult(request_id.c_str(), payload);
            } else {
                nlohmann::json tags = nlohmann::json::array();
                for (const auto& tc : AnimationDB::QueryTopNTags(spec, n)) {
                    tags.push_back({ { "_tag", tc.tag }, { "_count", tc.count } });
                }
                nlohmann::json payload;
                payload["_tags"] = tags;
                payload["_total_enabled"] = AnimationDB::TotalEnabledCount();
                InvokeAnimDbQueryResult(request_id.c_str(), payload);
            }
        } catch (...) {
            webui_log::warn("HandleAnimDbQuery: parse failed");
        }
    }

    namespace
    {
        /// JS `_form_ids` (u32, signed, or double) → form IDs; missing / non-array → empty.
        std::vector<std::uint32_t> ParseFormIds(const nlohmann::json& j)
        {
            std::vector<std::uint32_t> out;
            if (!j.contains("_form_ids") || !j["_form_ids"].is_array())
                return out;
            for (const auto& el : j["_form_ids"]) {
                if (el.is_number_unsigned())
                    out.push_back(el.get<std::uint32_t>());
                else if (el.is_number_integer())
                    out.push_back(static_cast<std::uint32_t>(el.get<std::int64_t>()));
                else if (el.is_number())
                    out.push_back(static_cast<std::uint32_t>(el.get<double>()));
            }
            return out;
        }

        /// Main thread. Unresolvable IDs are skipped.
        std::vector<RE::Actor*> ActorsFromFormIds(const std::vector<std::uint32_t>& formIds)
        {
            std::vector<RE::Actor*> out;
            for (const auto formId : formIds) {
                if (auto* actor = formId ? RE::TESForm::LookupByID<RE::Actor>(formId) : nullptr)
                    out.push_back(actor);
            }
            return out;
        }

        std::string JoinTags(const std::vector<std::string>& tags)
        {
            std::string out;
            for (const auto& t : tags)
                out += out.empty() ? t : "," + t;
            return out;
        }

        void InvokeResolveTagsResult(const std::string& request_id, const std::string& tags, const std::string& resolved)
        {
            nlohmann::json payload;
            payload["_request_id"] = request_id;
            payload["_resolved"] = resolved;
            payload["_ok"] = !resolved.empty() || tags.empty();
            WebUI_Invoke("animDbResolveTagsResult(" + SafeDump(payload) + ");");
        }
    }

    void HandleAnimDbResolveTags(const char* value)
    {
        if (!value)
            return;
        try {
            auto j = nlohmann::json::parse(value);
            const std::string request_id = j.value("_request_id", "");
            const std::string tags = j.value("_tags", "");
            const int actor_count = j.value("_actor_count", 0);
            // `_setting`: resolve against that scene setting so a leaf never resolves to tags it then empties.
            // Without an explicit `_synonyms` the setting's own mode applies (broad when it names none).
            const std::string setting = j.contains("_setting") && j["_setting"].is_string()
                                            ? j["_setting"].get<std::string>() : std::string();
            std::optional<AnimationDB::SynonymMode> explicitMode;
            if (j.contains("_synonyms") && j["_synonyms"].is_string())
                explicitMode = AnimationDB::ParseSynonymMode(j["_synonyms"].get<std::string>());
            if (!j.contains("_form_ids")) {
                std::optional<AnimationDB::FilterSpec> base;
                if (!setting.empty())
                    base = AnimationDB::SceneSettingResolveBase(setting, AnimationDB::AsksBoundCsv(tags));
                const auto mode = explicitMode.value_or(base ? base->synonyms : AnimationDB::SynonymMode::Broad);
                InvokeResolveTagsResult(request_id, tags,
                    AnimationDB::ResolveTags(tags, actor_count, mode, base ? &*base : nullptr));
                return;
            }
            // TargetMenu scene start: append the cast's worn DD tags that still match (main thread for the scan).
            const auto formIds = ParseFormIds(j);
            SKSE::GetTaskInterface()->AddTask([request_id, tags, actor_count, explicitMode, formIds, setting]() {
                const auto cast = ActorsFromFormIds(formIds);
                const auto dd = BondageCatalog::WornAnimationTags(cast);
                const bool bound = BondageCatalog::WearsHeavyBondage(cast) || AnimationDB::AsksBoundCsv(tags);
                std::optional<AnimationDB::FilterSpec> base;
                if (!setting.empty())
                    base = AnimationDB::SceneSettingResolveBase(setting, bound);
                const auto mode = explicitMode.value_or(base ? base->synonyms : AnimationDB::SynonymMode::Broad);
                const auto* pbase = base ? &*base : nullptr;
                std::string resolved = AnimationDB::ResolveTags(tags, actor_count, mode, pbase);
                if (!resolved.empty() && !dd.empty())
                    resolved = AnimationDB::AppendMatchingTags(resolved, dd, actor_count, mode, pbase);
                webui_log::info("HandleAnimDbResolveTags id={} tags={} setting={} dd={} resolved={}",
                    request_id, tags, setting, JoinTags(dd), resolved);
                InvokeResolveTagsResult(request_id, tags, resolved);
            });
        } catch (...) {
            webui_log::warn("HandleAnimDbResolveTags: parse failed");
        }
    }

    void HandleNotify(const char* value)
    {
        if (!value)
            return;
        std::string msg;
        try {
            auto j = nlohmann::json::parse(value);
            msg = j.value("msg", "");
        } catch (...) {
            if (value[0] != '\0' && value[0] != '{')
                msg = value;
            else {
                webui_log::warn("HandleNotify: parse failed");
                return;
            }
        }
        if (msg.empty())
            return;

        if (msg.rfind("bondageGot", 0) == 0) {
            webui_log::info("{}", msg);
            return;
        }

        std::string payload = std::move(msg);
        SKSE::GetTaskInterface()->AddTask([payload]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("HandleNotify: no VM");
                return;
            }
            RE::BSFixedString text(payload.c_str());
            auto* args = RE::MakeFunctionArguments(std::move(text));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            const bool ok = vm->DispatchStaticCall(
                RE::BSFixedString("Debug"),
                RE::BSFixedString("Notification"),
                args,
                callback);
            if (!ok)
                webui_log::warn("HandleNotify: DispatchStaticCall failed");
        });
    }

    void HandlePapyrusQuery(const char* value)
    {
        std::int64_t requestId = 0;
        std::uint32_t formId = 0;
        std::string script;
        std::string fn;
        try {
            auto j = nlohmann::json::parse(value ? value : "");
            if (j.contains("requestId") && j["requestId"].is_number())
                requestId = static_cast<std::int64_t>(j["requestId"].get<double>());
            if (j.contains("formId") && j["formId"].is_number()) {
                if (j["formId"].is_number_unsigned())
                    formId = j["formId"].get<std::uint32_t>();
                else if (j["formId"].is_number_integer())
                    formId = static_cast<std::uint32_t>(j["formId"].get<std::int64_t>());
                else
                    formId = static_cast<std::uint32_t>(j["formId"].get<double>());
            }
            script = j.value("script", "");
            fn = j.value("fn", "");
        } catch (...) {
            webui_log::warn("HandlePapyrusQuery: parse failed");
            return;
        }
        if (!IsPapyrusIdentifier(script) || !IsPapyrusIdentifier(fn)) {
            webui_log::warn("HandlePapyrusQuery: bad script/fn '{}'.'{}'", script, fn);
            PapyrusQueryFail(requestId);
            return;
        }

        SKSE::GetTaskInterface()->AddTask([requestId, formId, script, fn]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            auto* actor = formId ? RE::TESForm::LookupByID<RE::Actor>(formId) : nullptr;
            if (!vm || !actor) {
                PapyrusQueryFail(requestId);
                return;
            }
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback{ new PapyrusQueryCallback(requestId) };
            auto* args = RE::MakeFunctionArguments(static_cast<RE::Actor*>(actor));
            if (!vm->DispatchStaticCall(RE::BSFixedString(script.c_str()), RE::BSFixedString(fn.c_str()), args, callback)) {
                webui_log::warn("HandlePapyrusQuery: DispatchStaticCall {}.{} failed", script, fn);
                PapyrusQueryFail(requestId);
            }
        });
    }

    void HandleResolveDeviousTags(const char* value)
    {
        std::string request_id;
        std::vector<std::uint32_t> formIds;
        try {
            auto j = nlohmann::json::parse(value ? value : "");
            request_id = j.value("_request_id", "");
            formIds = ParseFormIds(j);
        } catch (...) {
            webui_log::warn("HandleResolveDeviousTags: parse failed");
            return;
        }

        SKSE::GetTaskInterface()->AddTask([request_id, formIds]() {
            const auto cast = ActorsFromFormIds(formIds);
            const auto dd = BondageCatalog::WornAnimationTags(cast);
            // _worn: heavy bondage on the cast whatever the DD tag setting (the bound word starts red without it).
            const bool worn = BondageCatalog::WearsHeavyBondage(cast);
            webui_log::info("HandleResolveDeviousTags id={} actors={} tags={} worn={}", request_id, formIds.size(),
                JoinTags(dd), worn);
            nlohmann::json out;
            out["_request_id"] = request_id;
            out["_tags"] = dd;
            out["_worn"] = worn;
            WebUI_Invoke(std::string("deviousTagsResult(") + SafeDump(out) + ");");
        });
    }

    void Call_Open_WebUI_Target(RE::Actor* target)
    {
        if (!target) {
            webui_log::warn("Call_Open_WebUI_Target: null target");
            return;
        }

        SKSE::GetTaskInterface()->AddTask([target]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("Call_Open_WebUI_Target: no VM");
                return;
            }

            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("Call_Open_WebUI_Target: quest not found");
                return;
            }

            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Menu", scriptObject);
            if (!scriptObject) {
                webui_log::error("Call_Open_WebUI_Target: Menu script not bound");
                return;
            }

            auto* args = RE::MakeFunctionArguments(static_cast<RE::Actor*>(target));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString("Open_WebUI_Target"), args, callback);
            webui_log::info("Call_Open_WebUI_Target: dispatched");
        });
    }

    void Call_ProcessHotkey(std::int32_t keyCode)
    {
        // Called from the input sink (main thread) or the VR chord's task: VR-safe post (TaskPost.h).
        TaskPost::FromEntryPoint([keyCode]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("Call_ProcessHotkey: no VM");
                return;
            }

            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("Call_ProcessHotkey: quest not found");
                return;
            }

            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Menu", scriptObject);
            if (!scriptObject) {
                webui_log::error("Call_ProcessHotkey: Menu script not bound");
                return;
            }

            int arg = static_cast<int>(keyCode);
            auto* args = RE::MakeFunctionArguments(std::move(arg));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString("ProcessHotkey"), args, callback);
            webui_log::info("Call_ProcessHotkey: dispatched key={}", keyCode);
        });
    }

    bool IsAvailableActor_Native(RE::StaticFunctionTag*, RE::Actor* actor)
    {
        return IsAvailableActor(actor);
    }

    bool IsSexLabAnimatingFocus(RE::Actor* actor)
    {
        return IsSexLabAnimatingActor(actor);
    }

    void Call_ControlActorFocus(RE::Actor* target)
    {
        if (!target) {
            webui_log::warn("Call_ControlActorFocus: null target");
            return;
        }
        SKSE::GetTaskInterface()->AddTask([target]() {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("Call_ControlActorFocus: no VM");
                return;
            }
            RE::TESQuest* quest = FindMainQuest();
            if (!quest) {
                webui_log::error("Call_ControlActorFocus: quest not found");
                return;
            }
            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "SkyrimNet_SexLab_Menu", scriptObject);
            if (!scriptObject) {
                webui_log::error("Call_ControlActorFocus: Menu script not bound");
                return;
            }
            auto* args = RE::MakeFunctionArguments(static_cast<RE::Actor*>(target));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchMethodCall(scriptObject, RE::BSFixedString("WebUI_OnControlActorFocus"), args, callback);
            webui_log::info("Call_ControlActorFocus: dispatched");
        });
    }

    void ApplyControlActorFocus(std::uint32_t formId)
    {
        if (!formId) {
            webui_log::warn("ApplyControlActorFocus: formId 0");
            return;
        }
        auto* actor = RE::TESForm::LookupByID<RE::Actor>(formId);
        if (!actor) {
            webui_log::warn("ApplyControlActorFocus: actor not found {:08X}", formId);
            return;
        }

        SetTargetCurrent(actor);
        FocusKind.clear();
        TargetMenuSessionActive = true;

        const auto targetFormId = actor->GetFormID();
        uint64_t uuid = (PublicFormIDToUUID) ? PublicFormIDToUUID(targetFormId) : 0;
        std::string skyrimNetName = (uuid && SexLabNet::CrossDllStdStringSafe() && PublicGetActorNameByUUID)
            ? PublicGetActorNameByUUID(uuid)
            : "";
        const char* targetName = !skyrimNetName.empty() ? skyrimNetName.c_str() : actor->GetName();
        const char* name = (targetName && targetName[0]) ? targetName : "Unknown";
        const std::string uuidStr =
            uuid ? std::to_string(uuid) : std::to_string(static_cast<unsigned>(targetFormId));
        WebUI_Invoke(std::format("setTargetActor('{}', {}, {});", uuidStr, SafeDump(nlohmann::json(name)),
            static_cast<unsigned>(targetFormId)));

        Call_ControlActorFocus(actor);
        ActionCatalog::RefreshForeignMainPanel();
        auto catalog = ActionCatalog::BuildUICatalog(false);
        WebUI_Invoke(ConfigureTargetMenuScript(catalog));
    }

    void ApplyControlActorFocusJson(const std::string& payload)
    {
        nlohmann::json j;
        try {
            j = nlohmann::json::parse(payload);
        } catch (...) {
            webui_log::warn("ApplyControlActorFocusJson: bad JSON");
            return;
        }
        const std::string sentinel =
            j.contains("sentinel") && j["sentinel"].is_string() ? j["sentinel"].get<std::string>() : "";
        const std::uint32_t formId = j.contains("formId") ? ParseFormIdJson(j["formId"]) : 0u;
        if (!sentinel.empty()) {
            SetTargetCurrent(nullptr);
            FocusKind = sentinel;
            TargetMenuSessionActive = true;
            webui_log::info("ApplyControlActorFocus: sentinel={}", sentinel);
            auto catalog = ActionCatalog::BuildUICatalog(false);
            WebUI_Invoke(ConfigureTargetMenuScript(catalog));
            const auto panel = ActionCatalog::SentinelMainPanel(sentinel);
            if (!panel.empty())
                ActionCatalog::SwitchMainPanel(panel);
            return;
        }
        ApplyControlActorFocus(formId);
    }

    void ApplyMainPanelRow(const std::string& payload)
    {
        nlohmann::json j;
        try {
            j = nlohmann::json::parse(payload);
        } catch (...) {
            webui_log::warn("ApplyMainPanelRow: bad JSON");
            return;
        }
        std::uint32_t formId = 0;
        if (j.contains("formId")) {
            const auto& v = j["formId"];
            if (v.is_number_unsigned())
                formId = v.get<std::uint32_t>();
            else if (v.is_number_integer())
                formId = static_cast<std::uint32_t>(v.get<std::int64_t>());
            else if (v.is_string()) {
                try {
                    formId = static_cast<std::uint32_t>(std::stoul(v.get<std::string>(), nullptr, 0));
                } catch (...) {
                    formId = 0;
                }
            }
        }
        if (!formId) {
            webui_log::warn("ApplyMainPanelRow: missing formId");
            return;
        }
        ApplyControlActorFocus(formId);
        const auto panel = ActionCatalog::CurrentRowClickMainPanel();
        if (!panel.empty())
            ActionCatalog::SwitchMainPanel(panel);
    }

    void WebUI_PushMainPanelData(RE::StaticFunctionTag*, RE::BSFixedString json)
    {
        const char* raw = json.c_str();
        if (!raw || !raw[0])
            return;
        WebUI_Invoke(std::string("setMainPanelData(") + raw + ");");
    }

    void WebUI_PushCascadeChoices(RE::StaticFunctionTag*, RE::BSFixedString json)
    {
        const char* raw = json.c_str();
        if (!raw || !raw[0])
            return;
        const std::string payload(raw);
        const std::string preview =
            payload.size() > 80 ? payload.substr(0, 80) + "..." : payload;
        webui_log::info("WebUI_PushCascadeChoices: {} bytes preview={}", payload.size(), preview);
        // JSON.parse path — raw object-literal Invoke can silently no-op.
        WebUI_InteropCall("setCascadeChoices", payload);
    }

    RE::Actor* WebUI_GetFocusActor(RE::StaticFunctionTag*)
    {
        return TargetCurrent();
    }

    RE::BSFixedString WebUI_GetFocusKind(RE::StaticFunctionTag*)
    {
        return FocusKind.c_str();
    }

    void WebUI_AfterTargetOpen(RE::StaticFunctionTag*, RE::Actor* preferred, bool preferExplicit)
    {
        const unsigned fid =
            (preferExplicit && preferred) ? static_cast<unsigned>(preferred->GetFormID()) : 0u;
        WebUI_Invoke(std::format("selectControlActorDefault({});", fid));
    }

    void WebUI_MaybeRestoreScenePanel(RE::StaticFunctionTag*)
    {
        auto* target = TargetCurrent();
        if (!target)
            return;
        // A view the user picked (Lover's Ledger, Settings, Log, ...) stays on an actor change.
        if (ActionCatalog::HasMainPanelSelection() && !ActionCatalog::IsMainPanelOpen("scene_panel"))
            return;
        // An in-scene target always opens the Scene view (Description Editor); otherwise only restore it
        // when show_scene_panel is set.
        const bool wasShown = ActionCatalog::IsShowScenePanel();
        if (!IsSexLabAnimatingFocus(target) && !wasShown)
            return;
        // SwitchMainPanel re-resolves an already-selected Scene view, so a target change or a scene
        // start/end flips it between Description Editor and Scene Creator. No WebUI_ConfigureFocusScene:
        // WebUI_SeedSceneInfos already sent every scene's full state on overlay Show, and
        // mainPanelDidOpen binds the panel from that cache.
        webui_log::info("WebUI_MaybeRestoreScenePanel: {} -> Scene",
            wasShown ? "show_scene_panel" : "in-scene auto-open");
        ActionCatalog::SwitchMainPanel("scene_panel");
        // SwitchMainPanel sets show_scene_panel; an in-scene auto-open must not make it sticky.
        if (!wasShown)
            ActionCatalog::SetShowScenePanel(false);
    }

    void WebUI_RerouteScenePanel(RE::StaticFunctionTag*, bool inScene)
    {
        ActionCatalog::RerouteScenePanel(inScene);
    }

    bool WebUI_IsMainPanelOpen(RE::StaticFunctionTag*, RE::BSFixedString panel)
    {
        return ActionCatalog::IsMainPanelOpen(panel.c_str() ? panel.c_str() : "");
    }

    bool WebUI_IsOverlayVisible(RE::StaticFunctionTag*)
    {
        return !WebUI_IsHidden();
    }

    bool Register_WebUI_Functions(RE::BSScript::IVirtualMachine* a_vm)
    {
        if (!a_vm) {
            webui_log::error("Couldn't get Papyrus Virtual Machine.");
            return false;
        }

        constexpr std::string_view scriptName = "SkyrimNet_SexLab_WebUI";

        a_vm->RegisterFunction("Target_Menu_Open", scriptName, Target_Menu_Open);
        a_vm->RegisterFunction("Target_Menu_Refresh", scriptName, Target_Menu_Refresh);
        a_vm->RegisterFunction("Sex_Menu_Open", scriptName, Sex_Menu_Open);
        a_vm->RegisterFunction("YesNo_Open", scriptName, YesNo_Open);
        a_vm->RegisterFunction("Choice_Open", scriptName, Choice_Open);
        a_vm->RegisterFunction("Punish_Reopen", scriptName, Punish_Reopen);
        a_vm->RegisterFunction("SceneCreator_Open", scriptName, SceneCreator_Open);
        a_vm->RegisterFunction("SceneCreator_Configure", scriptName, SceneCreator_Configure);
        a_vm->RegisterFunction("Bondage_Configure", scriptName, Bondage_Configure);
        a_vm->RegisterFunction("Animation_Menu_Open", scriptName, Animation_Menu_Open);
        a_vm->RegisterFunction("Animation_Menu_Show", scriptName, Animation_Menu_Show);
        a_vm->RegisterFunction("Animation_Menu_Configure", scriptName, Animation_Menu_Configure);
        a_vm->RegisterFunction("SceneConnections_Show", scriptName, SceneConnections_Show);
        a_vm->RegisterFunction("SceneInfos_Seed", scriptName, SceneInfos_Seed);
        a_vm->RegisterFunction("WebUI_HideAllPanels", scriptName, WebUI_HideAllPanels);
        a_vm->RegisterFunction("WebUI_CloseOverlay", scriptName, WebUI_CloseOverlay);
        a_vm->RegisterFunction("WebUI_CloseYesNoIfSolo", scriptName, WebUI_CloseYesNoIfSolo);
        a_vm->RegisterFunction("WebUI_SetHotkey", scriptName, WebUI_SetHotkey);
        a_vm->RegisterFunction("WebUI_AfterTargetOpen", scriptName, WebUI_AfterTargetOpen);
        a_vm->RegisterFunction("WebUI_MaybeRestoreScenePanel", scriptName, WebUI_MaybeRestoreScenePanel);
        a_vm->RegisterFunction("WebUI_RerouteScenePanel", scriptName, WebUI_RerouteScenePanel);
        a_vm->RegisterFunction("WebUI_IsOverlayVisible", scriptName, WebUI_IsOverlayVisible);
        a_vm->RegisterFunction("WebUI_IsMainPanelOpen", scriptName, WebUI_IsMainPanelOpen);
        a_vm->RegisterFunction("WebUI_SetLastRebuildTimestamp", scriptName, WebUI_SetLastRebuildTimestamp);
        a_vm->RegisterFunction("WebUI_SetSexLabAnimCount", scriptName, WebUI_SetSexLabAnimCount);
        a_vm->RegisterFunction("ActorAnimMeta_Result", scriptName, ActorAnimMeta_Result);
        a_vm->RegisterFunction("ConsumeSkipSceneCreator", scriptName, ConsumeSkipSceneCreator);
        a_vm->RegisterFunction("ConsumeOpenSceneCreator", scriptName, ConsumeOpenSceneCreator);
        a_vm->RegisterFunction("LastStage_Show", scriptName, LastStage_Show);
        a_vm->RegisterFunction("LastStage_Hide", scriptName, LastStage_Hide);
        a_vm->RegisterFunction("LastStage_SetMid", scriptName, LastStage_SetMid);
        a_vm->RegisterFunction("LastStage_Index", scriptName, LastStage_Index);
        a_vm->RegisterFunction("LastStage_DrivenActor", scriptName, LastStage_DrivenActor);
        a_vm->RegisterFunction("LastStage_Request", scriptName, LastStage_Request);
        a_vm->RegisterFunction("TraceLog", scriptName, TraceLog, true);
        a_vm->RegisterFunction("Prof_Begin", scriptName, Prof_Begin, true);
        a_vm->RegisterFunction("Prof_End", scriptName, Prof_End, true);
        a_vm->RegisterFunction("Prof_Mark", scriptName, Prof_Mark, true);
        a_vm->RegisterFunction("Prof_CalibMark", scriptName, Prof_CalibMark, true);
        a_vm->RegisterFunction("Prof_SetRecording", scriptName, Prof_SetRecording, true);
        a_vm->RegisterFunction("Prof_EnterProfiling", scriptName, Prof_EnterProfiling, true);
        a_vm->RegisterFunction("Prof_CalibrateCpp", scriptName, Prof_CalibrateCpp, true);
        a_vm->RegisterFunction("IsVerbose", scriptName, IsVerbose_Native, true);
        a_vm->RegisterFunction("IsDeadAllowed", scriptName, IsDeadAllowed_Native, true);
        a_vm->RegisterFunction("CorpsePatchMismatch", scriptName, CorpsePatchMismatch_Native);
        a_vm->RegisterFunction("DebugLog", scriptName, DebugLog, true);
        a_vm->RegisterFunction("SetNearbyActorsJson", scriptName, SetNearbyActorsJson);
        a_vm->RegisterFunction("IsAvailableActor", scriptName, IsAvailableActor_Native);
        a_vm->RegisterFunction("WebUI_PushMainPanelData", scriptName, WebUI_PushMainPanelData);
        a_vm->RegisterFunction("WebUI_PushCascadeChoices", scriptName, WebUI_PushCascadeChoices);
        a_vm->RegisterFunction("WebUI_GetFocusActor", scriptName, WebUI_GetFocusActor);
        a_vm->RegisterFunction("WebUI_GetFocusKind", scriptName, WebUI_GetFocusKind);

        webui_log::info("Successfully registered Papyrus functions for {}", scriptName);
        return true;
    }
}
