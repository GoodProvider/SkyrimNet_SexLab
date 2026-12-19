#include "Hud.h"

#include "UiEngine.h"
#include "TaskPost.h"
#include "Aid.h"
#include "AnimEngine.h"
#include "AnimEngineOrgasm.h"
#include "Config.h"
#include "OrgasmEngine.h"
#include "Papyrus_WebUI.h"
#include "StrategyDecision.h"
#include "WebUI.h"
#include "WebUI_Log.h"
#include "InjuryEngine.h"

#include <Windows.h>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <vector>
#include <nlohmann/json.hpp>

namespace Hud
{
    namespace
    {
        constexpr double kSpeedNarrateDelay = 1.5;

        struct KeyBinding
        {
            const char* control;
            const char* path;
            int defaultVk;
            bool miniGame;  // false = controls group
            const char* legacyPath = nullptr;  // older dashboard path, used while path still holds the default
        };

        // Dashboard hotkeys (VK), defaults on a Windows numpad laid out like the HUD grid, plus PgUp / PgDn
        // (pos_up / pos_down) in a column left of it.
        // Num 3 is SexLab's free camera (display only), Num 7 is SkyrimNet's. Focus keys 1-4 are fixed.
        // take_control (Num 0: auto play / join an NPC scene) also works outside the HUD (crosshair NPC scene). It moved
        // from Num * (sexlab.hud.key_take_control) to a new path so a saved Num * does not clash with start.
        // options (Num /): toggles the mid-scene choice list (ask the NPC for a line / hide it).
        // start (Num *): starts the highlighted line; a list key only (BindListKeys), no job without a list.
        constexpr KeyBinding kBindings[] = {
            { "take_control", "sexlab.hud.key_auto_play", VK_NUMPAD0, false },
            { "options", "sexlab.hud.key_options", VK_DIVIDE, false },
            { "start", "sexlab.hud.key_start", VK_MULTIPLY, false },
            { "pos_up", "sexlab.hud.key_pos_up", VK_PRIOR, false },
            { "pos_down", "sexlab.hud.key_pos_down", VK_NEXT, false },
            { "end", "sexlab.hud.key_end", VK_NUMPAD2, false },
            { "previous", "sexlab.hud.key_previous", VK_NUMPAD4, false },
            { "next", "sexlab.hud.key_next", VK_NUMPAD6, false },
            { "slower", "sexlab.hud.key_slower", VK_SUBTRACT, false },
            { "faster", "sexlab.hud.key_faster", VK_ADD, false },
            { "pause", "sexlab.hud.key_pause", VK_NUMPAD5, false },
            { "calm", "sexlab.minigame.key_calm", VK_NUMPAD8, true },
            { "arouse", "sexlab.minigame.key_arouse", VK_NUMPAD9, true },
            { "deny", "sexlab.hud.key_deny", VK_NUMPAD1, false },
            { "punish", "sexlab.hud.key_punish", VK_DECIMAL, false, "sexlab.minigame.key_force" },
            { "aid", "sexlab.minigame.key_aid", VK_RETURN, true },  // Num Enter
        };
        constexpr std::uint32_t kFreeCameraDx = 0x51;  // Num 3
        constexpr std::uint32_t kSkyrimNetDx = 0x47;   // Num 7
        constexpr std::uint32_t kNumMinusDx = 0x4A;    // last-stage list up when slower is unbound
        constexpr std::uint32_t kNumPlusDx = 0x4E;     // last-stage list down when faster is unbound
        constexpr std::uint32_t kMouseCalmDx = 256;    // LMB (sexlab.minigame.mouse)
        constexpr std::uint32_t kMouseArouseDx = 257;  // RMB

        // View state lives in UiEngine (Magelight v4 preferred, PrismaUI V1 fallback).
        std::atomic<bool> g_domReady{ false };
        bool g_shown = false;

        std::mutex g_lock;
        bool g_showEnjoyment = true;
        bool g_showControls = true;
        bool g_showDomEnjoyment = false;
        bool g_miniGame = false;
        bool g_miniGameMouse = true;   // LMB calm / RMB arouse
        std::map<std::string, int> g_keyVk;            // control -> VK (dashboard value)
        std::map<std::string, std::uint32_t> g_keyDx;  // control -> DX
        std::map<std::string, std::string> g_keyLabel;

        // Focus: an actor of the HUD's scene (by FormID so a reorder keeps it).
        RE::FormID g_focus = 0;
        std::vector<RE::FormID> g_sceneActors;
        std::string g_lastPush;

        // Take control: the NPC the player drives with the HUD keys (0: none, the HUD is the player's own scene).
        RE::FormID g_anchor = 0;
        std::uint32_t g_takeControlDx = 0;  // the take_control key's global (outside the HUD) binding

        // Last-stage list. The scene script owns the deadline; this is the highlighted line and whether the view is up.
        bool g_listOpen = false;
        int g_listIndex = 0;          // the highlighted display row (RowOfChoice / ChoiceOfRow)
        std::string g_listNextName;   // the chain's next animation: shown as the top row (choice kListNextChoice)
        std::vector<std::string> g_listLines;  // the scene's lines (Scene.LastStage_BuildLines), choice = line index
        std::uint32_t g_listUp = kNumMinusDx;   // replaced by the slower binding when it is set
        std::uint32_t g_listDown = kNumPlusDx;  // replaced by the faster binding when it is set
        std::uint32_t g_listAdvance = 0;        // SexLab's Advance key, from Papyrus
        bool g_listMid = false;          // the list is the mid-scene options list (Scene.Options_Request)
        bool g_optionsPending = false;   // options pressed, the NPC is deciding (cleared when a list shows or hides)
        // Key guard (2026-12-13): Enter, next and SexLab's Advance key do nothing before this Now() value, set
        // kListReadSecs after the last-stage list appears and after each up / down move: a habitual press must not pick
        // a line nobody read. The start key is never held.
        double g_listSelectAfter = 0.0;
        constexpr double kListReadSecs = 3.0;
        // Idle wait (2026-12-16, sexlab.hud.list_wait_seconds): the time to think after the list opens and after each
        // up / down move. When it runs out (Tick), moved or not: the mid-scene options list (g_listMid) hides
        // (Scene.Options_Close), the last-stage list starts its highlighted line once no dialogue is waiting
        // (Scene.LastStage_OnIdle, asked again every kListIdleRetrySecs). It starts over when the game unpauses or
        // the WebUI closes.
        double g_listWaitSecs = 10.0;
        double g_listIdleAt = 0.0;
        bool g_listIdleLogged = false;
        double g_listTickAt = 0.0;  // the last Tick: a gap means the game was paused
        constexpr double kListIdleRetrySecs = 1.0;
        constexpr double kListTickGapSecs = 2.0;

        // Caller holds g_lock: the idle wait starts over.
        void RestartListIdle();

        // Aid cell: whether the player has an affordable healing / stamina spell or a potion (inventory scan,
        // refreshed at most every kAidCheckInterval seconds).
        constexpr double kAidCheckInterval = 1.0;
        bool g_aidEnabled = false;
        double g_aidCheckedAt = -1.0;

        // Faster/slower narration debounce: net steps since the first press of the burst.
        int g_speedSteps = 0;
        int g_speedLevel = -1;  // level after the last press
        double g_speedLastPress = 0.0;

        double Now()
        {
            using namespace std::chrono;
            static const auto start = steady_clock::now();
            return duration<double>(steady_clock::now() - start).count();
        }

        void RestartListIdle()
        {
            g_listIdleAt = Now() + g_listWaitSecs;
            g_listIdleLogged = false;
        }

        RE::Actor* ActorFor(RE::FormID id)
        {
            return id ? RE::TESForm::LookupByID<RE::Actor>(id) : nullptr;
        }

        std::string NameOf(RE::Actor* actor)
        {
            const char* name = actor ? actor->GetDisplayFullName() : nullptr;
            return name ? name : "";
        }

        RE::TESQuest* FindMainQuest()
        {
            auto* quest = RE::TESForm::LookupByEditorID<RE::TESQuest>("SkyrimNet_SexLab");
            if (!quest) {
                if (auto* dh = RE::TESDataHandler::GetSingleton()) {
                    quest = dh->LookupForm<RE::TESQuest>(0x800, "SkyrimNet_SexLab.esp");
                }
            }
            return quest;
        }

        // Caller holds g_lock. The actor the HUD keys act as: the NPC the player took control of, else the player.
        RE::Actor* ActingLocked()
        {
            RE::Actor* npc = ActorFor(g_anchor);
            return npc ? npc : RE::PlayerCharacter::GetSingleton();
        }

        RE::Actor* Acting()
        {
            std::lock_guard lock(g_lock);
            return ActingLocked();
        }

        void OnAnimKey(const std::string& ctl, RE::Actor* anchor = nullptr);

        // end / previous / next / pause / stage_mode / deny / pos_up / pos_down / speak are SexLab thread operations
        // (speak: the player's auto-play line; pause: auto play's toggle; stage_mode: the player's pause key, which
        // cycles): Papyrus Menu.Hud_OnKey. focus: the HUD focus actor (deny), 0 for the
        // rest. The NPC the player took control of goes along as the anchor (None: the player's own scene).
        // AnimEngine scenes have no SexLab thread: their stage keys go to AnimEngine, deny to AnimEngineOrgasm.
        void DispatchMenuKey(const char* control, RE::FormID focus = 0)
        {
            const std::string ctl = control;
            RE::Actor* acting = Acting();
            if (AnimEngine::SceneOf(acting) >= 0) {
                if (ctl == "end" || ctl == "previous" || ctl == "next" || ctl == "pause" || ctl == "stage_mode") {
                    OnAnimKey(ctl, acting);
                    return;
                }
                // The player denies / allows, also while joined to an NPC's scene (as the SexLab path, Menu.Hud_OnKey).
                RE::Actor* target = focus ? ActorFor(focus) : acting;
                if (ctl == "deny" &&
                    AnimEngineOrgasm::ToggleDeny(target ? target : acting, RE::PlayerCharacter::GetSingleton()))
                    return;
            }
            RE::FormID anchor = 0;
            {
                std::lock_guard lock(g_lock);
                anchor = g_anchor;
            }
            // HUD keys arrive on the input sink (main thread): VR-safe post (TaskPost.h).
            TaskPost::FromEntryPoint([ctl, focus, anchor]() {
                auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
                RE::TESQuest* quest = FindMainQuest();
                if (!vm || !quest) {
                    webui_log::error("Hud: cannot dispatch {} (vm/quest missing)", ctl);
                    return;
                }
                auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(
                    static_cast<RE::VMTypeID>(quest->GetFormType()), quest);
                RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
                vm->FindBoundObject(handle, "SkyrimNet_SexLab_Menu", scriptObject);
                if (!scriptObject) {
                    webui_log::error("Hud: Menu script not bound");
                    return;
                }
                auto* args =
                    RE::MakeFunctionArguments(RE::BSFixedString(ctl.c_str()), ActorFor(focus), ActorFor(anchor));
                RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
                vm->DispatchMethodCall(scriptObject, RE::BSFixedString("Hud_OnKey"), args, callback);
            });
        }

        void SetFocusIndex(std::size_t index)
        {
            std::lock_guard lock(g_lock);
            if (index < g_sceneActors.size()) {
                g_focus = g_sceneActors[index];
                g_lastPush.clear();
            }
        }

        // The game's keyboard state (DirectInput). Not GetAsyncKeyState: with NumLock on, Windows sends a fake
        // Shift-up before a Shift+numpad key. Reads curState inline: BSWin32KeyboardDevice::IsPressed does not
        // link (its .obj pulls in unresolved device virtuals).
        bool ShiftHeld()
        {
            auto* input = RE::BSInputDeviceManager::GetSingleton();
            auto* kb = input ? input->GetKeyboard() : nullptr;
            if (!kb) {
                return false;
            }
            const auto& state = kb->GetRuntimeData().curState;
            return (state[0x2A] & 0x80) != 0 || (state[0x36] & 0x80) != 0;  // LShift / RShift
        }

        // Caller holds g_lock. Shift target: the actor after the focus in the list, wrapping (1->2, 2->1).
        RE::FormID ShiftTargetLocked()
        {
            const auto it = std::find(g_sceneActors.begin(), g_sceneActors.end(), g_focus);
            if (it == g_sceneActors.end()) {
                return g_focus;
            }
            const auto next = static_cast<std::size_t>(it - g_sceneActors.begin() + 1) % g_sceneActors.size();
            return g_sceneActors[next];
        }

        // Arouse / calm the focus actor; with Shift held, the next actor instead (focus unchanged). The player does
        // it and pays, also while controlling an NPC in a scene they aren't in.
        void OnArouseOrCalm(bool arouse)
        {
            RE::Actor* source = nullptr;
            RE::Actor* target = nullptr;
            {
                const bool shift = ShiftHeld();
                std::lock_guard lock(g_lock);
                source = RE::PlayerCharacter::GetSingleton();
                target = ActorFor(shift ? ShiftTargetLocked() : g_focus);
            }
            if (!source || !target) {
                return;
            }
            const bool ok = arouse ? OrgasmEngine::Arouse(source, target, 1.0f)
                                   : OrgasmEngine::Calm(source, target, 1.0f);
            if (!ok) {
                // OrgasmEngine logs why (cost, afterglow, ...) just before.
                webui_log::info("Hud: {} refused", arouse ? "arouse" : "calm");
            }
            std::lock_guard lock(g_lock);
            g_lastPush.clear();
        }

        void OnSpeed(bool faster)
        {
            RE::Actor* acting = Acting();
            const int before = OrgasmEngine::GetSceneSpeedLevel(acting);
            const int level = OrgasmEngine::StepSceneSpeed(acting, faster ? 1 : -1);
            if (level < 0 || level == before) {
                return;
            }
            std::lock_guard lock(g_lock);
            g_speedSteps += faster ? 1 : -1;
            g_speedLevel = level;
            g_speedLastPress = Now();
            g_lastPush.clear();
        }

        // Caller holds g_lock. Default focus: first actor other than the acting one (the player, or the NPC the
        // player took control of) from position 0; the acting actor when solo.
        void ResolveFocus(const std::vector<OrgasmEngine::ActorView>& actors, RE::FormID actingId)
        {
            std::vector<RE::FormID> ids;
            for (const auto& a : actors) {
                ids.push_back(a.id);
            }
            g_sceneActors = std::move(ids);
            if (std::find(g_sceneActors.begin(), g_sceneActors.end(), g_focus) != g_sceneActors.end()) {
                return;
            }
            g_focus = g_sceneActors.empty() ? 0 : g_sceneActors.front();
            for (const auto id : g_sceneActors) {
                if (id != actingId) {
                    g_focus = id;
                    break;
                }
            }
        }

        // Body-part pulldown: the actor's sex (pussy / cock), "" when unknown.
        bool IsFemaleId(RE::FormID id)
        {
            const auto* a = RE::TESForm::LookupByID<RE::Actor>(id);
            const auto* base = a ? a->GetActorBase() : nullptr;
            return base && base->GetSex() == RE::SEX::kFemale;
        }

        void ShowPanel(const char* fn, const nlohmann::json& cfg)
        {
            const std::string payload = cfg.dump(-1, ' ', false, nlohmann::json::error_handler_t::replace);
            WebUI_Invoke(std::string(fn) + "(" + payload + ");");
            WebUI_Visibility_Show(false);
        }

        // Injury Engine's External_PartPoints JSON -> the panel's actor "injury": {total, max, parts: {<term>: {points, max,
        // hitAgo, healAgo}}} (InjuryEngine::PartAgo: seconds since the last hit / the last heal this scene, -1 none).
        // null when empty or unreadable.
        nlohmann::json InjuryOf(RE::FormID id, const std::string& text)
        {
            const auto j = nlohmann::json::parse(text, nullptr, false);
            if (j.is_discarded() || !j.is_object() || !j.contains("parts")) {
                return nullptr;
            }
            nlohmann::json parts = nlohmann::json::object();
            for (const auto& p : j["parts"]) {
                const std::string term = InjuryEngine::PartTerm(p.value("name", ""));
                const int points = p.value("points", 0);
                const auto [hitAgo, healAgo] = InjuryEngine::PartAgo(id, term, points);
                parts[term] = { { "points", points }, { "max", p.value("max", 0) }, { "hitAgo", hitAgo },
                    { "healAgo", healAgo } };
            }
            return { { "total", j.value("total", 0) }, { "max", j.value("max", 0) }, { "parts", std::move(parts) } };
        }

        // Opens a panel on the game thread with Injury Engine's state added (installed / sexual parts on)
        // and, when Injury Engine has External_PartPoints, each actor's torture points per part ("injury"): the panel
        // opens once every actor's points are in (or straight away when none could be asked for).
        void OpenPanel(const char* fn, nlohmann::json cfg)
        {
            SKSE::GetTaskInterface()->AddTask([fn, cfg = std::move(cfg)]() mutable {
                cfg["injuryengine"] = InjuryEngine::Installed();
                cfg["injuryengineSexual"] = cfg["injuryengine"].get<bool>() && InjuryEngine::SexualParts();
                struct Pending
                {
                    std::mutex lock;
                    nlohmann::json cfg;
                    std::size_t left = 0;
                };
                auto pending = std::make_shared<Pending>();
                pending->cfg = std::move(cfg);
                const auto ids = [&]() {
                    std::vector<RE::FormID> out;
                    for (const auto& a : pending->cfg["actors"]) {
                        out.push_back(a.value("id", RE::FormID{ 0 }));
                    }
                    return out;
                }();
                pending->left = ids.size();
                std::size_t asked = 0;
                if (pending->cfg["injuryengine"].get<bool>()) {
                    for (std::size_t i = 0; i < ids.size(); ++i) {
                        const RE::FormID id = ids[i];
                        const bool ok = InjuryEngine::PartPoints(ActorFor(id), [pending, fn, i, id](std::string text) {
                            auto injury = InjuryOf(id, text);
                            std::lock_guard lock(pending->lock);
                            if (!injury.is_null()) {
                                pending->cfg["actors"][i]["injury"] = std::move(injury);
                            }
                            if (--pending->left == 0) {
                                SKSE::GetTaskInterface()->AddTask([pending, fn]() { ShowPanel(fn, pending->cfg); });
                            }
                        });
                        if (!ok) {
                            break;
                        }
                        ++asked;
                    }
                }
                // The actors not asked for count as answered; when that settles the last one, open here (otherwise
                // the last callback opens it).
                const std::size_t skipped = ids.size() - asked;
                std::lock_guard lock(pending->lock);
                pending->left -= skipped;
                if (pending->left == 0 && (skipped > 0 || ids.empty())) {
                    ShowPanel(fn, pending->cfg);
                }
            });
        }

        // Ask / Order / Punish key (anyone in a managed scene): the panel, solo in the WebUI. Every actor of the
        // acting actor's scene can be the subject (default: the acting actor) or the object; each brings its punish
        // spells (Aid::PunishSpells: weak attack or Injury Engine torture) and, as an object, the requests it could be asked
        // for (strategy order phrases), its punishment reasons (held ones, then an AI actor's current strategy) and
        // its first times this scene (firstTimes: "pussy" / "ass", Lover's Ledger).
        // The panel replies through WebUI onPunishResult.
        // While controlling an NPC the player is the default subject and every actor of that scene is listed after.
        void OnPunish()
        {
            RE::Actor* acting = RE::PlayerCharacter::GetSingleton();
            std::vector<OrgasmEngine::PunishTarget> others;
            if (!acting || !OrgasmEngine::GetPunishInfo(acting, others) || others.empty()) {
                webui_log::info("Hud: punish ignored (not in a managed scene / alone)");
                return;
            }
            std::vector<std::pair<RE::FormID, std::string>> everyone{ { acting->GetFormID(), NameOf(acting) } };
            for (const auto& o : others) {
                everyone.emplace_back(o.id, o.name);
            }
            nlohmann::json list = nlohmann::json::array();
            for (const auto& [id, name] : everyone) {
                nlohmann::json spells = nlohmann::json::array();
                for (const auto& sp : Aid::PunishSpells(ActorFor(id))) {
                    spells.push_back(sp.name);
                }
                nlohmann::json requests = nlohmann::json::array();
                for (const auto& r : OrgasmEngine::GetRequestOptions(id)) {
                    requests.push_back({ { "key", r.key }, { "text", r.text } });
                }
                auto* player = RE::PlayerCharacter::GetSingleton();
                list.push_back({ { "id", id }, { "name", name }, { "female", IsFemaleId(id) },
                    { "isPlayer", player && id == player->GetFormID() }, { "spells", std::move(spells) },
                    { "requests", std::move(requests) }, { "reasons", OrgasmEngine::GetPunishReasons(id) },
                    { "currentReason", OrgasmEngine::GetCurrentStrategyReason(id) },
                    { "reasonPicker", !OrgasmEngine::GetReasonPicker(id).empty() },
                    { "firstTimes", OrgasmEngine::GetFirstTimes(id) } });
            }
            nlohmann::json cfg;
            cfg["actors"] = std::move(list);
            cfg["defaultPunisher"] = acting->GetFormID();
            // New scene / cast: the panel drops its remembered part and opens on the list's first entry.
            std::uint64_t generation = 0;
            // While controlling an NPC the player is not in the scene: read it from the first other actor.
            if (!OrgasmEngine::SceneGenerationOf(acting, generation)) {
                OrgasmEngine::SceneGenerationOf(ActorFor(others.front().id), generation);
            }
            cfg["sceneGeneration"] = generation;
            OpenPanel("openPunishPanel", std::move(cfg));
        }

        // Aid key (mini-game): the Aid panel, solo in the WebUI. Every scene actor (player first) can be the subject
        // (default: the player) or the object; each brings its own healing / stamina spells and potions. The panel
        // replies through WebUI onAidResult.
        // While controlling an NPC: the player (caster, not in the scene) and the actors of the controlled scene.
        void OnAid()
        {
            RE::Actor* acting = Acting();
            auto* player = RE::PlayerCharacter::GetSingleton();
            std::vector<OrgasmEngine::ActorView> actors;
            if (!player || !acting || !OrgasmEngine::GetActorScene(acting, actors)) {
                return;
            }
            const auto options = Aid::ListOptions(player);
            if (options.empty()) {
                webui_log::info("Hud: aid ignored (no healing / stamina spell or potion)");
                return;
            }
            const auto optionsJson = [](const std::vector<Aid::Option>& list) {
                nlohmann::json opts = nlohmann::json::array();
                for (const auto& o : list) {
                    opts.push_back({ { "id", o.form }, { "name", o.name }, { "potion", o.potion }, { "count", o.count },
                        { "cost", static_cast<int>(o.cost + 0.5f) }, { "affordable", o.affordable },
                        { "health", o.health > 0.0f }, { "stamina", o.stamina > 0.0f },
                        { "perCast", static_cast<int>((o.health > 0.0f ? o.health : o.stamina) + 0.5f) } });
                }
                return opts;
            };
            // Health the actor is missing: the panel's default points to heal.
            const auto missingHealth = [](RE::Actor* actor) {
                auto* av = actor ? actor->AsActorValueOwner() : nullptr;
                return av ? static_cast<int>(std::max(0.0f, av->GetPermanentActorValue(RE::ActorValue::kHealth) -
                                                                av->GetActorValue(RE::ActorValue::kHealth)) +
                                             0.5f)
                          : 0;
            };
            nlohmann::json cfg;
            nlohmann::json list = nlohmann::json::array();
            list.push_back({ { "id", player->GetFormID() }, { "name", NameOf(player) },
                { "female", IsFemaleId(player->GetFormID()) }, { "isPlayer", true },
                { "missingHealth", missingHealth(player) }, { "options", optionsJson(options) },
                { "firstTimes", OrgasmEngine::GetFirstTimes(player->GetFormID()) } });
            for (const auto& a : actors) {
                if (a.id != player->GetFormID()) {
                    auto* actor = ActorFor(a.id);
                    list.push_back({ { "id", a.id }, { "name", a.name }, { "female", IsFemaleId(a.id) },
                        { "isPlayer", false }, { "missingHealth", missingHealth(actor) },
                        { "options", optionsJson(Aid::ListOptions(actor)) },
                        { "firstTimes", OrgasmEngine::GetFirstTimes(a.id) } });
                }
            }
            cfg["actors"] = std::move(list);
            cfg["defaultSubject"] = player->GetFormID();
            OpenPanel("openAidPanel", std::move(cfg));
        }

        bool BlockingMenuOpen()
        {
            auto* ui = RE::UI::GetSingleton();
            if (!ui) {
                return true;
            }
            return ui->GameIsPaused() || ui->IsMenuOpen(RE::DialogueMenu::MENU_NAME) ||
                   ui->IsMenuOpen(RE::Console::MENU_NAME) || ui->IsMenuOpen(RE::LoadingMenu::MENU_NAME) ||
                   ui->IsMenuOpen(RE::MainMenu::MENU_NAME);
        }

        void Show(bool show)
        {
            if (!g_domReady.load() || !UiEngine::HudIsValid()) {
                return;
            }
            if (show == g_shown) {
                return;
            }
            g_shown = show;
            if (show) {
                UiEngine::HudShow();
            } else {
                UiEngine::HudHide();
            }
        }

        // The upper-right DOM enjoyment list, for hud.html. Values in hundredths so unchanged ones skip the push.
        nlohmann::json DomJson(const std::vector<OrgasmEngine::DomBreakdown>& slaves)
        {
            const auto hundredths = [](float v) { return std::round(v * 100.0f) / 100.0f; };
            nlohmann::json out = nlohmann::json::array();
            for (const auto& slave : slaves) {
                nlohmann::json rows = nlohmann::json::array();
                for (const auto& row : slave.rows) {
                    rows.push_back({ { "label", row.label }, { "low", hundredths(row.low) },
                        { "high", hundredths(row.high) }, { "kind", row.kind } });
                }
                out.push_back({ { "name", slave.name }, { "rows", std::move(rows) } });
            }
            return out;
        }

        // Sends the state to hud.html unless it is the same as the last one sent.
        void PushState(const nlohmann::json& state)
        {
            const std::string payload = state.dump(-1, ' ', false, nlohmann::json::error_handler_t::replace);
            {
                std::lock_guard lock(g_lock);
                if (payload == g_lastPush) {
                    return;
                }
                g_lastPush = payload;
            }
            UiEngine::HudInvokeJS(("hudUpdate(" + payload + ");").c_str());
        }

        RE::Actor* CrosshairActor()
        {
            auto* pick = RE::CrosshairPickData::GetSingleton();
            if (!pick) {
                return nullptr;
            }
            const auto ref = pick->GetActiveTarget().get();
            return ref ? ref->As<RE::Actor>() : nullptr;
        }

        // Lets go of the NPC the player took control of (its strategy played all along).
        void ReleaseControl()
        {
            RE::FormID anchor = 0;
            {
                std::lock_guard lock(g_lock);
                anchor = g_anchor;
                g_anchor = 0;
                g_focus = 0;
                g_lastPush.clear();
            }
            if (anchor != 0) {
                OrgasmEngine::SetPlayerDriven(ActorFor(anchor), false);
                webui_log::info("Hud: left the scene of {:#x}", anchor);
            }
        }

        // Auto play / join key (control take_control). In the player's own scene: auto play on / off. Otherwise:
        // leave the NPC scene the player joined, or join the crosshair actor's managed scene (the player stays out
        // of the animation; the HUD keys act on that scene and narration names the player).
        void OnTakeControl()
        {
            auto* player = RE::PlayerCharacter::GetSingleton();
            std::int32_t sid = 0;
            if (OrgasmEngine::SceneIdOf(player, sid)) {
                // Auto play is strategy picks + the player's turn, both mini-game only (the HUD hides the cell).
                bool miniGame = false;
                {
                    std::lock_guard lock(g_lock);
                    miniGame = g_miniGame;
                }
                if (!miniGame) {
                    webui_log::info("Hud: auto play ignored (mini-game off)");
                    return;
                }
                const bool on = !OrgasmEngine::IsAutoPlay();
                if (OrgasmEngine::SetAutoPlay(on) && on) {
                    StrategyDecision::OnAutoPlay();
                }
                std::lock_guard lock(g_lock);
                g_lastPush.clear();
                return;
            }
            RE::FormID anchor = 0;
            {
                std::lock_guard lock(g_lock);
                anchor = g_anchor;
            }
            if (anchor != 0) {
                ReleaseControl();
                return;
            }
            RE::Actor* target = CrosshairActor();
            if (!target || target == player || !OrgasmEngine::SceneIdOf(target, sid)) {
                webui_log::info("Hud: join ignored (no crosshair actor in a managed scene)");
                return;
            }
            if (!OrgasmEngine::SetPlayerDriven(target, true)) {
                return;
            }
            std::lock_guard lock(g_lock);
            g_anchor = target->GetFormID();
            g_focus = 0;
            g_lastPush.clear();
            webui_log::info("Hud: joined scene {} (with {:#x})", sid, g_anchor);
        }

        // Options key, a toggle. No list: the acting actor's scene asks its NPC for a line of the choice list while
        // the animation plays (Scene.Options_Request). The mid-scene list up, or the NPC still deciding: hide it
        // (Scene.Options_Close). A last-stage list can't be hidden. The start key selects (BindListKeys).
        void OnOptions()
        {
            RE::Actor* acting = Acting();
            std::int32_t sid = 0;
            if (!acting || !OrgasmEngine::SceneIdOf(acting, sid))
                return;
            bool hide = false;
            {
                std::lock_guard lock(g_lock);
                if (g_optionsPending || (g_listOpen && g_listMid)) {
                    hide = true;
                    g_optionsPending = false;
                } else if (g_listOpen) {
                    return;
                } else {
                    g_optionsPending = true;
                }
                g_lastPush.clear();
            }
            webui_log::info("Hud: options {} (scene {})", hide ? "hidden" : "requested", sid);
            PapyrusBindings_WebUI::DispatchManagerMethodIntInt(hide ? "Options_Close" : "Options_Request", sid, 0);
        }

        // AnimEngine scene keys: the anchor's scene (the HUD's acting actor), else the player's, else the newest one
        // (as the debug panel).
        void OnAnimKey(const std::string& ctl, RE::Actor* anchor)
        {
            int id = anchor ? AnimEngine::SceneOf(anchor) : -1;
            if (id < 0)
                id = AnimEngine::SceneOf(RE::PlayerCharacter::GetSingleton());
            if (id < 0) {
                id = AnimEngine::LatestScene();
            }
            bool ok = false;
            if (ctl == "next") {
                ok = AnimEngine::Advance(id);
            } else if (ctl == "previous") {
                AnimEngineOrgasm::OnStageBackFromFinal(id);
                ok = AnimEngine::Back(id);
            } else if (ctl == "pause") {
                ok = AnimEngine::TogglePaused(id);
            } else if (ctl == "stage_mode") {
                // Scene.StageMode_Cycle: enjoyment -> timers running -> timers paused -> enjoyment; the last stage
                // (or no enjoyment possible) is plain pause / play. The tick releases the hold when the scene plays
                // with the mode off.
                const std::int32_t sid = AnimEngineOrgasm::SidOf(id);
                const bool can_enjoy = OrgasmEngine::CanStageAdvancePrimaryEnjoyment(sid);
                if (OrgasmEngine::IsLastStage(sid)) {
                    ok = AnimEngine::TogglePaused(id);
                } else if (OrgasmEngine::IsSceneIdPaused(sid)) {
                    ok = AnimEngine::SetPaused(id, false);
                    if (ok && can_enjoy) {
                        OrgasmEngine::EnableStageAdvancePrimaryEnjoyment(sid);
                        AnimEngineOrgasm::OnStageModeEnjoy(id);
                    }
                } else if (can_enjoy && OrgasmEngine::IsStageAdvancePrimaryEnjoyment(sid)) {
                    OrgasmEngine::DisableStageAdvancePrimaryEnjoyment(sid);
                    ok = true;
                } else {
                    ok = AnimEngine::TogglePaused(id);
                }
            } else if (ctl == "end") {
                ok = AnimEngine::EndScene(id);
            }
            // Scene.StageManual_TakeOver: moved by hand, so timers until the stage-mode key.
            if (ok && (ctl == "next" || ctl == "previous")) {
                OrgasmEngine::DisableStageAdvancePrimaryEnjoyment(AnimEngineOrgasm::SidOf(id));
            }
            webui_log::info("Hud: AnimEngine key {} scene {} -> {}", ctl, id, ok);
        }

        // List rows vs Scene choice codes (the line index: 0 stop, then the scene's lines; kListNextChoice the chain's
        // next animation). With a chain next, row 0 is that line and the scene's lines move down one. Callers hold
        // g_lock.
        constexpr int kListNextChoice = 100;
        constexpr const char* kDefaultLines[] = { "Stop having sex", "Cuddle after sex", "Start vaginal sex",
            "Start oral sex", "Start anal sex" };
        int ListLineCount()
        {
            return g_listLines.empty() ? static_cast<int>(std::size(kDefaultLines)) : static_cast<int>(g_listLines.size());
        }
        int ListRowCount() { return ListLineCount() + (g_listNextName.empty() ? 0 : 1); }
        int RowOfChoice(int choice)
        {
            const int last = ListLineCount() - 1;
            if (g_listNextName.empty())
                return std::clamp(choice, 0, last);
            return choice == kListNextChoice ? 0 : std::clamp(choice, 0, last) + 1;
        }
        int ChoiceOfRow(int row)
        {
            const int last = ListLineCount() - 1;
            if (g_listNextName.empty())
                return std::clamp(row, 0, last);
            return row <= 0 ? kListNextChoice : std::clamp(row - 1, 0, last);
        }

        void NotifyList(int index, bool select)
        {
            RE::Actor* acting = Acting();
            std::int32_t sid = 0;
            if (!acting || !OrgasmEngine::SceneIdOf(acting, sid))
                return;
            PapyrusBindings_WebUI::DispatchManagerMethodIntInt(select ? "LastStage_OnSelect" : "LastStage_OnMove", sid,
                index);
        }

        void MoveList(int delta)
        {
            int index = 0;
            int row = 0;
            {
                std::lock_guard lock(g_lock);
                if (!g_listOpen)
                    return;
                g_listIndex = std::clamp(g_listIndex + delta, 0, ListRowCount() - 1);
                row = g_listIndex;
                index = ChoiceOfRow(row);
                g_listSelectAfter = Now() + kListReadSecs;
                RestartListIdle();
                g_lastPush.clear();
            }
            UiEngine::HudInvokeJS(("lastStageSelect(" + std::to_string(row) + ");").c_str());
            NotifyList(index, false);
        }

        void BindListKeys()
        {
            std::uint32_t up = kNumMinusDx;
            std::uint32_t down = kNumPlusDx;
            std::uint32_t next = 0;
            std::uint32_t advance = 0;
            std::uint32_t start = 0;
            bool mid = false;
            {
                std::lock_guard lock(g_lock);
                const auto boundOr = [](const char* control, std::uint32_t fallback) {
                    const auto it = g_keyDx.find(control);
                    return it != g_keyDx.end() && it->second != 0 ? it->second : fallback;
                };
                up = boundOr("slower", kNumMinusDx);
                down = boundOr("faster", kNumPlusDx);
                g_listUp = up;
                g_listDown = down;
                next = boundOr("next", 0);
                advance = g_listAdvance;
                start = boundOr("start", 0);
                mid = g_listMid;
            }
            constexpr std::uint32_t kEnter = 0x1C;  // main Enter, not the numpad Enter the Aid cell uses
            const auto selectRow = [](bool guarded) {
                int index = 0;
                double wait = 0.0;
                {
                    std::lock_guard lock(g_lock);
                    if (!g_listOpen)
                        return;
                    wait = guarded ? g_listSelectAfter - Now() : 0.0;
                    index = ChoiceOfRow(g_listIndex);
                    if (wait <= 0.0)
                        RestartListIdle();
                }
                if (wait > 0.0) {
                    webui_log::info("Hud: list select held ({:.1f}s left)", wait);
                    return;
                }
                NotifyList(index, true);
            };
            const KeyCallback select = [selectRow]() { selectRow(true); };
            const KeyCallback startSelect = [selectRow]() { selectRow(false); };
            std::map<std::uint32_t, KeyCallback> keys;
            // HUD next and SexLab's Advance select too: on the final stage next does nothing and Advance ends the
            // scene. Stripped with the other list keys, so SexLab does not see them. Up / down win a clash. They are
            // the slower / faster keys: KeyHandler runs list keys first, so those keys do not change the style here.
            // The mid-scene options list: only the start key selects, so Enter, next and Advance keep their jobs
            // while the animation plays on. The options key is not a list key: it reaches OnOptions (hide).
            if (!mid) {
                keys[kEnter] = select;
                if (next != 0)
                    keys[next] = select;
                if (advance != 0)
                    keys[advance] = select;
            }
            if (start != 0)
                keys[start] = startSelect;
            keys[up] = []() { MoveList(-1); };
            if (down != up)
                keys[down] = []() { MoveList(1); };
            KeyHandler::GetSingleton()->SetListKeys(std::move(keys));
        }

        void RebindKeys()
        {
            std::map<std::uint32_t, KeyCallback> keys;
            std::map<std::string, std::uint32_t> dx;
            bool controls = false;
            bool miniGame = false;
            bool mouse = false;
            {
                std::lock_guard lock(g_lock);
                dx = g_keyDx;
                controls = g_showControls;
                miniGame = g_miniGame;
                mouse = g_miniGameMouse;
            }
            for (const auto& b : kBindings) {
                const auto it = dx.find(b.control);
                if (it == dx.end() || it->second == 0) {
                    continue;
                }
                if ((b.miniGame && !miniGame) || (!b.miniGame && !controls)) {
                    continue;
                }
                const std::string ctl = b.control;
                if (ctl == "start") {
                    continue;  // a list key only (BindListKeys)
                }
                KeyCallback cb;
                if (ctl == "take_control") {
                    cb = []() { OnTakeControl(); };
                } else if (ctl == "options") {
                    cb = []() { OnOptions(); };
                } else if (ctl == "calm") {
                    cb = []() { OnArouseOrCalm(false); };
                } else if (ctl == "arouse") {
                    cb = []() { OnArouseOrCalm(true); };
                } else if (ctl == "slower") {
                    cb = []() { OnSpeed(false); };
                } else if (ctl == "faster") {
                    cb = []() { OnSpeed(true); };
                } else if (ctl == "punish") {
                    cb = []() { OnPunish(); };
                } else if (ctl == "aid") {
                    cb = []() { OnAid(); };
                } else if (ctl == "deny") {
                    cb = []() {
                        RE::FormID focus = 0;
                        {
                            std::lock_guard lock(g_lock);
                            focus = g_focus;
                            g_lastPush.clear();
                        }
                        DispatchMenuKey("deny", focus);
                    };
                } else if (ctl == "pause") {
                    cb = []() { DispatchMenuKey("stage_mode"); };
                } else {
                    cb = [ctl]() { DispatchMenuKey(ctl.c_str()); };
                }
                keys[it->second] = std::move(cb);
            }
            if (miniGame || controls) {
                // Fixed focus keys 1-4 (DX 0x02..0x05) select positions 0-3: the mini-game's arouse / calm target and
                // the deny key's (a controls key), so they stay with the mini-game off.
                for (std::size_t i = 0; i < 4; ++i) {
                    keys[static_cast<std::uint32_t>(0x02 + i)] = [i]() { SetFocusIndex(i); };
                }
            }
            if (miniGame) {
                if (mouse) {
                    // LMB calms, RMB arouses (alongside the dashboard keys).
                    keys[kMouseCalmDx] = []() { OnArouseOrCalm(false); };
                    keys[kMouseArouseDx] = []() { OnArouseOrCalm(true); };
                }
            }
            KeyHandler::GetSingleton()->SetHudKeys(std::move(keys));

            // AnimEngine scenes: end / previous / next / pause on the same dashboard keys, whatever
            // sexlab.hud.controls says.
            std::map<std::uint32_t, KeyCallback> animKeys;
            for (const char* ctl : { "end", "previous", "next", "pause" }) {
                const auto it = dx.find(ctl);
                if (it != dx.end() && it->second != 0) {
                    const std::string c = std::string(ctl) == "pause" ? "stage_mode" : ctl;
                    animKeys[it->second] = [c]() { OnAnimKey(c); };
                }
            }
            KeyHandler::GetSingleton()->SetAnimKeys(std::move(animKeys));

            // Take control outside the HUD (the player in no scene): a global binding, not consumed. While the HUD
            // is up its own binding runs instead.
            const auto take = dx.find("take_control");
            const std::uint32_t takeDx = controls && take != dx.end() ? take->second : 0;
            auto* handler = KeyHandler::GetSingleton();
            if (g_takeControlDx != 0 && g_takeControlDx != takeDx) {
                handler->Unregister(g_takeControlDx);
            }
            if (takeDx != 0) {
                handler->Register(takeDx, []() {
                    if (WebUI_IsHidden() && !BlockingMenuOpen()) {
                        OnTakeControl();
                    }
                });
            }
            g_takeControlDx = takeDx;
            BindListKeys();
        }
    }

    std::string DxLabel(std::uint32_t dx)
    {
        switch (dx) {
        case 256:
            return "LMB";
        case 257:
            return "RMB";
        case 258:
            return "MMB";
        // hud.html draws arrows for Up / Down / Left / Right.
        case 0xC8:
            return "Up";
        case 0xD0:
            return "Down";
        case 0xCB:
            return "Left";
        case 0xCD:
            return "Right";
        case 0xCF:
            return "End";
        case 0xC7:
            return "Home";
        case 0xC9:
            return "PgUp";
        case 0xD1:
            return "PgDn";
        case 0xD2:
            return "Ins";
        case 0xD3:
            return "Del";
        case 0xC5:
            return "Pause";
        case 0x53:
            return "Num .";
        case 0x52:
            return "Num 0";
        case 0xB5:
            return "Num /";
        case 0x8D:
        case 0x59:  // keypad = on USB / Mac keypads (KeyHandler reads it as 0x8D)
            return "Num =";
        case 0x9C:
            return "Num Enter";
        default:
            break;
        }
        char buf[64] = {};
        const LONG lparam = static_cast<LONG>((dx & 0x7F) << 16) | ((dx & 0x80) ? (1 << 24) : 0);
        if (dx != 0 && GetKeyNameTextA(lparam, buf, sizeof(buf)) > 0) {
            return buf;
        }
        return "?";
    }

    void Init()
    {
        static std::once_flag once;
        std::call_once(once, []() {
            UiEngine::Init();
            if (!UiEngine::Available()) {
                webui_log::critical("Hud: no UI engine (Magelight or PrismaUI) available");
                return;
            }
            g_domReady = false;
            // Both engines read the same folder: Data/PrismaUI/views/SkyrimNet_SexLab/.
            UiEngine::CreateHudView([]() {
                g_domReady = true;
                webui_log::info("Hud: DomReady");
            });
            if (!UiEngine::HudIsValid()) {
                webui_log::critical("Hud: CreateView failed (missing Data/PrismaUI/views/SkyrimNet_SexLab/hud.html?)");
                return;
            }
            g_shown = false;
            webui_log::info("Hud: view created");
        });
    }

    void ApplyConfig()
    {
        {
            std::lock_guard lock(g_lock);
            g_showEnjoyment = SexLabNet::GetConfigBool("sexlab.hud.enjoyment", true);
            g_showControls = SexLabNet::GetConfigBool("sexlab.hud.controls", true);
            g_showDomEnjoyment = SexLabNet::GetConfigBool("sexlab.hud.dom_enjoyment", false);
            g_miniGame = SexLabNet::IsMiniGameMode() && !SexLabNet::IsOrgasmEngineDisabled();
            g_miniGameMouse = SexLabNet::GetConfigBool("sexlab.minigame.mouse", true);
            g_listWaitSecs = std::clamp(SexLabNet::GetConfigFloat("sexlab.hud.list_wait_seconds", 10.0f), 3.0f, 60.0f);
            g_keyVk.clear();
            g_keyDx.clear();
            g_keyLabel.clear();
            for (const auto& b : kBindings) {
                int vk = SexLabNet::GetConfigInt(b.path, b.defaultVk);
                if (vk == b.defaultVk && b.legacyPath) {
                    vk = SexLabNet::GetConfigInt(b.legacyPath, b.defaultVk);
                }
                const auto dx = SexLabNet::HotkeyVkToDx(vk);
                g_keyVk[b.control] = vk;
                g_keyDx[b.control] = dx;
                g_keyLabel[b.control] = dx ? DxLabel(dx) : "";
            }
            g_lastPush.clear();
            webui_log::info("Hud: config enjoyment={} controls={} minigame={} mouse={} list_wait={:.0f}s",
                g_showEnjoyment, g_showControls, g_miniGame, g_miniGameMouse, g_listWaitSecs);
        }
        RebindKeys();
    }

    nlohmann::json HotkeyMapJson()
    {
        std::lock_guard lock(g_lock);
        nlohmann::json out = nlohmann::json::array();
        for (const auto& b : kBindings) {
            const std::uint32_t dx = g_keyDx.count(b.control) ? g_keyDx.at(b.control) : 0;
            out.push_back({
                { "control", b.control },
                { "path", b.path },
                { "group", b.miniGame ? "minigame" : "controls" },
                { "vk", g_keyVk.count(b.control) ? g_keyVk.at(b.control) : b.defaultVk },
                { "dx", dx },
                { "key", g_keyLabel.count(b.control) ? g_keyLabel.at(b.control) : "" },
                { "enabled", dx != 0 && (b.miniGame ? g_miniGame : g_showControls) },
            });
        }
        // Fixed focus keys 1-4 (DX 0x02..0x05): mini-game or HUD controls (deny acts on the focus).
        for (std::uint32_t i = 0; i < 4; ++i) {
            out.push_back({
                { "control", "focus" + std::to_string(i + 1) },
                { "group", g_miniGame ? "minigame" : "controls" },
                { "fixed", true },
                { "dx", 0x02 + i },
                { "key", std::to_string(i + 1) },
                { "enabled", g_miniGame || g_showControls },
            });
        }
        // Fixed mouse buttons, mini-game + sexlab.minigame.mouse only.
        for (const auto& [ctl, dx] : { std::pair{ "calm_mouse", kMouseCalmDx }, std::pair{ "arouse_mouse", kMouseArouseDx } }) {
            out.push_back({
                { "control", ctl },
                { "path", "sexlab.minigame.mouse" },
                { "group", "minigame" },
                { "fixed", true },
                { "dx", dx },
                { "key", DxLabel(dx) },
                { "enabled", g_miniGame && g_miniGameMouse },
            });
        }
        return out;
    }

    void Reset()
    {
        ReleaseControl();
        {
            std::lock_guard lock(g_lock);
            g_listOpen = false;
            g_listIndex = 0;
            g_listNextName.clear();
            g_listLines.clear();
            g_listMid = false;
            g_optionsPending = false;
        }
        KeyHandler::GetSingleton()->SetListActive(false);
        std::lock_guard lock(g_lock);
        g_focus = 0;
        g_sceneActors.clear();
        g_lastPush.clear();
        g_speedSteps = 0;
        g_speedLevel = -1;
        g_speedLastPress = 0.0;
        g_aidEnabled = false;
        g_aidCheckedAt = -1.0;
    }

    RE::Actor* ActingActor()
    {
        return Acting();
    }

    void PressKey(const std::string& control, RE::FormID focus)
    {
        if (control == "slower" || control == "faster") {
            // The last-stage list has these keys, and the HUD shows the style cells disabled.
            {
                std::lock_guard lock(g_lock);
                if (g_listOpen)
                    return;
            }
            OnSpeed(control == "faster");
            return;
        }
        {
            std::lock_guard lock(g_lock);
            g_lastPush.clear();
        }
        DispatchMenuKey(control.c_str(), focus);
    }

    void Tick()
    {
        // The choice list's idle wait (g_listIdleAt).
        {
            int idleChoice = 0;
            bool idle = false;
            bool mid = false;
            bool first = false;
            double waited = 0.0;
            auto* ui = RE::UI::GetSingleton();
            const bool frozen = !WebUI_IsHidden() || (ui && ui->GameIsPaused());
            {
                std::lock_guard lock(g_lock);
                const double now = Now();
                const bool gap = now - g_listTickAt > kListTickGapSecs;
                g_listTickAt = now;
                if (g_listOpen && (frozen || gap)) {
                    RestartListIdle();
                } else if (g_listOpen && now >= g_listIdleAt) {
                    idle = true;
                    mid = g_listMid;
                    first = !g_listIdleLogged;
                    g_listIdleLogged = true;
                    waited = g_listWaitSecs;
                    idleChoice = ChoiceOfRow(g_listIndex);
                    g_listIdleAt = now + kListIdleRetrySecs;
                }
            }
            if (idle) {
                RE::Actor* acting = Acting();
                std::int32_t sid = 0;
                if (acting && OrgasmEngine::SceneIdOf(acting, sid)) {
                    if (first) {
                        webui_log::info("Hud: {} after {:.0f}s idle (scene {}, choice {})",
                            mid ? "mid-scene list hidden" : "last-stage list asks to start its line", waited, sid,
                            idleChoice);
                    }
                    PapyrusBindings_WebUI::DispatchManagerMethodIntInt(mid ? "Options_Close" : "LastStage_OnIdle", sid,
                        mid ? 0 : idleChoice);
                }
            }
        }
        auto* player = RE::PlayerCharacter::GetSingleton();
        std::vector<OrgasmEngine::ActorView> actors;
        RE::FormID anchorId = 0;
        {
            std::lock_guard lock(g_lock);
            anchorId = g_anchor;
        }
        // Control of an NPC ends with its scene, or when the player's own scene starts.
        if (anchorId != 0) {
            std::int32_t sid = 0;
            RE::Actor* npc = ActorFor(anchorId);
            if (OrgasmEngine::SceneIdOf(player, sid) || !npc || !OrgasmEngine::GetActorScene(npc, actors)) {
                ReleaseControl();
                anchorId = 0;
                actors.clear();
            }
        }
        const bool controlling = anchorId != 0;
        RE::Actor* acting = controlling ? ActorFor(anchorId) : player;
        const bool inScene = controlling || OrgasmEngine::GetPlayerScene(actors);

        bool anyGroup = false;
        bool controlsShown = false;
        bool listOpen = false;
        int listIndex = 0;
        std::string listNextName;
        std::vector<std::string> listLines;
        bool showDom = false;
        {
            std::lock_guard lock(g_lock);
            anyGroup = g_showEnjoyment || g_showControls || g_miniGame;
            controlsShown = g_showControls;
            listOpen = g_listOpen;
            listIndex = g_listIndex;
            listNextName = g_listNextName;
            listLines = g_listLines;
            showDom = g_showDomEnjoyment;
        }
        std::vector<OrgasmEngine::DomBreakdown> domSlaves;
        if (showDom) {
            domSlaves = OrgasmEngine::GetDomBreakdowns();
        }
        const bool menu = BlockingMenuOpen();
        const bool overlayHidden = WebUI_IsHidden();
        // The choice list is not a HUD group: it stays up when enjoyment, controls, and the mini-game are all off.
        const bool hudVisible = inScene && anyGroup && overlayHidden && !menu;
        const bool listVisible = listOpen && inScene && overlayHidden && !menu;
        // The DOM enjoyment list covers any scene, so it can be up with no player scene and no HUD keys.
        const bool domVisible = !domSlaves.empty() && overlayHidden && !menu;
        const bool visible = hudVisible || listVisible || domVisible;
        KeyHandler::GetSingleton()->SetHudActive(hudVisible);
        KeyHandler::GetSingleton()->SetListActive(listVisible);
        // AnimEngine keys: without the HUD, or with it up for an AnimEngine scene that hides the HUD controls (with
        // them shown, the HUD's own end / previous / next / pause route to AnimEngine in DispatchMenuKey).
        const bool aeHud = hudVisible && !controlsShown && AnimEngine::SceneOf(acting) >= 0;
        KeyHandler::GetSingleton()->SetAnimActive((!hudVisible || aeHud) && overlayHidden && !menu &&
                                                  AnimEngine::LatestScene() >= 0);
        Show(visible);

        // Speed narration: one line per burst once the presses stop. Joined to an NPC's scene, the player is named:
        // "<player> has <npc> pick up the pace ...".
        std::string speedMsg;
        RE::Actor* speedSource = acting;
        RE::Actor* speedTarget = nullptr;
        {
            std::lock_guard lock(g_lock);
            if (g_speedSteps != 0 && Now() - g_speedLastPress >= kSpeedNarrateDelay) {
                speedTarget = ActorFor(g_focus);
                const std::string with = speedTarget && speedTarget != acting ? " with " + NameOf(speedTarget) : "";
                const std::string to = g_speedLevel >= 0 && g_speedLevel < OrgasmEngine::kSpeedLevelCount
                                           ? std::string(" to ") + OrgasmEngine::kSpeedLevelNames[g_speedLevel]
                                           : "";
                if (controlling) {
                    speedSource = player;
                    speedMsg = NameOf(player) + " has " + NameOf(acting) +
                               (g_speedSteps > 0 ? " pick up the pace" : " slow the pace") + to + with + ".";
                    speedTarget = acting;
                } else {
                    speedMsg =
                        NameOf(acting) + (g_speedSteps > 0 ? " picks up the pace" : " slows the pace") + to + with + ".";
                }
                g_speedSteps = 0;
            } else if (!inScene) {
                g_speedSteps = 0;
            }
        }
        if (!speedMsg.empty()) {
            OrgasmEngine::Narrate("sexlab_speed", speedMsg, speedSource, speedTarget);
        }

        // SexLab's free camera turned off mid-scene: restore the normal camera (Papyrus Menu.Hud_OnKey).
        // Checked before the visibility early-return so a hidden HUD still catches it. Player's own scene only.
        static bool s_wasFreeCam = false;
        const auto* playerCamera = RE::PlayerCamera::GetSingleton();
        const bool ownScene = inScene && !controlling;
        const bool freeCamNow = ownScene && playerCamera && playerCamera->IsInFreeCameraMode();
        if (s_wasFreeCam && !freeCamNow && ownScene) {
            DispatchMenuKey("camera_lock");
        }
        s_wasFreeCam = freeCamNow;

        if (!visible || !g_domReady.load()) {
            return;
        }

        // Only the DOM list is up: no "groups", so hudUpdate hides the bars and controls.
        if (!hudVisible && !listVisible) {
            PushState({ { "dom", DomJson(domSlaves) } });
            return;
        }

        nlohmann::json j;
        j["dom"] = DomJson(domSlaves);
        {
            std::lock_guard lock(g_lock);
            ResolveFocus(actors, acting ? acting->GetFormID() : 0);
            j["groups"] = { { "enjoyment", g_showEnjoyment }, { "controls", g_showControls },
                { "minigame", g_miniGame } };
            // Focus column: the mini-game's target and deny's (a controls key).
            j["focusOn"] = g_miniGame || g_showControls;
            int focusPos = -1;
            nlohmann::json rows = nlohmann::json::array();
            for (std::size_t i = 0; i < actors.size(); ++i) {
                const auto& a = actors[i];
                if (a.id == g_focus) {
                    focusPos = static_cast<int>(i);
                }
                // DOM slave: the fill is the position inside the current step of 100.
                const float domFill = a.dom ? std::fmod(a.domArousal, 100.0f) : 0.0f;
                rows.push_back({ { "pos", i }, { "name", a.name },
                    // Tenths, so the afterglow drain moves the bar every tick (hud.html smooths it).
                    { "enjoyment", std::round((a.dom ? domFill : a.enjoyment) * 10.0f) / 10.0f }, { "flash", a.flashing },
                    { "near", a.dom ? domFill >= 94.0f && a.domChance > 0.0f : a.enjoyment >= 90.0f }, { "dom", a.dom },
                    { "stepLabel", a.domLabel },
                    { "chance", static_cast<int>(a.domStepChance * 100.0f + 0.5f) }, { "denied", a.denied }, { "strategy", a.strategy },
                    { "magicka", static_cast<int>(a.magicka + 0.5f) },
                    { "stamina", static_cast<int>(a.stamina + 0.5f) } });
            }
            j["focus"] = focusPos;
            // Diagnostic (2026-12-13: Thorald's bar stayed empty while the engine had him at 0 -> 98 after the player
            // joined the NPC scene): the pushed rows, at most every 2 s, when a bar moved 5+ or the cast changed.
            {
                static double s_rowsLogAt = 0.0;
                static std::vector<std::pair<RE::FormID, float>> s_rowsLogged;
                bool changed = s_rowsLogged.size() != actors.size();
                for (std::size_t i = 0; !changed && i < actors.size(); ++i) {
                    changed = s_rowsLogged[i].first != actors[i].id ||
                              std::fabs(s_rowsLogged[i].second - actors[i].enjoyment) >= 5.0f;
                }
                if (changed && Now() - s_rowsLogAt >= 2.0) {
                    s_rowsLogAt = Now();
                    s_rowsLogged.clear();
                    std::string text;
                    for (const auto& a : actors) {
                        s_rowsLogged.emplace_back(a.id, a.enjoyment);
                        text += std::format(" {}={:.1f}{}", a.name, a.dom ? std::fmod(a.domArousal, 100.0f) : a.enjoyment,
                            a.dom ? "(dom)" : "");
                    }
                    webui_log::info("Hud: rows{} | controlling={} anchor={:#x} focus={} hud={} list={}", text,
                        controlling, anchorId, focusPos, hudVisible, listVisible);
                }
            }
            // Shift held (mini-game): the row arouse / calm presses go to instead of the focus.
            int shiftPos = -1;
            if (g_miniGame && ShiftHeld()) {
                const RE::FormID shiftId = ShiftTargetLocked();
                for (std::size_t i = 0; i < actors.size(); ++i) {
                    if (actors[i].id == shiftId) {
                        shiftPos = static_cast<int>(i);
                    }
                }
            }
            j["shiftTarget"] = shiftPos;
            j["actors"] = std::move(rows);
            nlohmann::json keys = nlohmann::json::object();
            for (const auto& [ctl, label] : g_keyLabel) {
                keys[ctl] = label;
            }
            keys["free"] = DxLabel(kFreeCameraDx);
            keys["skyrimnet"] = DxLabel(kSkyrimNetDx);
            keys["list_up"] = DxLabel(g_listUp);
            keys["list_down"] = DxLabel(g_listDown);
            j["keys"] = std::move(keys);
        }
        // Punish cell: always shown, greyed out when nobody else is in the scene. The player punishes (as OnPunish),
        // also while controlling an NPC: every actor of that scene is a target, so a solo scene is enabled too.
        {
            std::vector<OrgasmEngine::PunishTarget> targets;
            const bool punishScene = OrgasmEngine::GetPunishInfo(player, targets);
            j["punish"] = { { "show", true }, { "enabled", punishScene && !targets.empty() } };
        }
        // Aid cell (mini-game; also while controlling an NPC, the player casts): greyed out without an affordable healing / stamina spell or
        // a potion.
        {
            bool miniGame = false;
            {
                std::lock_guard lock(g_lock);
                miniGame = g_miniGame;
            }
            if (miniGame && (g_aidCheckedAt < 0.0 || Now() - g_aidCheckedAt >= kAidCheckInterval)) {
                g_aidEnabled = Aid::HasOptions(player);
                g_aidCheckedAt = Now();
            }
            j["aid"] = { { "show", miniGame }, { "enabled", miniGame && g_aidEnabled } };
        }
        // Num 0 cell: auto = hand to AI (own scene, manual); control = take back (auto play); leave = leave the NPC
        // scene the player joined.
        bool miniGameOn = false;
        {
            std::lock_guard lock(g_lock);
            miniGameOn = g_miniGame;
        }
        if (controlling) {
            j["takeControlLabel"] = "leave";
        } else if (!miniGameOn) {
            j["takeControlLabel"] = "";  // auto play is mini-game only: hud.html hides the cell
        } else if (OrgasmEngine::IsAutoPlay()) {
            j["takeControlLabel"] = "control";
        } else {
            j["takeControlLabel"] = "auto";
        }
        // Options cell (a toggle): ... while the NPC decides, hide while the mid-scene list is up, else options
        // (dimmed on a last-stage list, which it can't hide). Start cell: shown while a list is up.
        // g_listMid is read once here and reused by the stage-mode block below (2026-11-26 review R7).
        bool listMidRead = false;
        {
            bool pending = false;
            {
                std::lock_guard lock(g_lock);
                pending = g_optionsPending;
                listMidRead = g_listMid;
            }
            const bool mid = listMidRead;
            const bool showPending = pending && !listVisible;
            j["optionsLabel"] = showPending ? "\xE2\x80\xA6" : (listVisible && mid) ? "hide" : "options";  // U+2026
            j["optionsPending"] = showPending;
            j["optionsDim"] = listVisible && !mid;
            j["listMid"] = listVisible && mid;
            j["startOn"] = listVisible;
        }
        j["acting"] = controlling ? NameOf(acting) : "";
        const bool scenePaused = OrgasmEngine::IsScenePaused(acting);
        j["paused"] = scenePaused;
        // Stage mode (Scene.StageMode_Cycle): "enjoy" greys Num 4 / 5 / 6 (a press switches to timers); "timer" and
        // "last" (the last stage, or the end list up) do not.
        std::string stageMode = OrgasmEngine::StageModeOf(acting);
        if (listVisible && !listMidRead) {
            stageMode = "last";
        }
        j["stageMode"] = stageMode;
        // Pause cell: what a press does. enjoy: "timer" (to timers, running) -> "pause" -> "enjoy" (unpause, back to
        // enjoyment). Last stage, or no enjoyment possible: pause / play (the afterglow keeps draining).
        if (stageMode == "enjoy") {
            j["pauseLabel"] = scenePaused ? "play" : "timer";
        } else if (scenePaused) {
            j["pauseLabel"] =
                stageMode == "timer" && OrgasmEngine::CanStageAdvancePrimaryEnjoyment(acting) ? "enjoy" : "play";
        } else {
            j["pauseLabel"] = "pause";
        }
        // SexLab's free camera on: Num 3 reads "lock" (a press returns to the normal camera).
        const auto* camera = RE::PlayerCamera::GetSingleton();
        j["freeCam"] = camera && camera->IsInFreeCameraMode();
        int stage = 0, stageCount = 0;
        OrgasmEngine::GetSceneStage(acting, stage, stageCount);
        j["stage"] = stage;
        j["stages"] = stageCount;
        // A clean is playing: the stage row's label reads "cleaning" (hud.html).
        // A prepare reads "preparing" (2026-11-16); both lock the speed.
        const bool preparing = OrgasmEngine::IsScenePreparing(acting);
        const bool cleaning = OrgasmEngine::IsSceneCleaning(acting) || preparing;
        j["cleaning"] = cleaning;
        j["preparing"] = preparing;
        // The scene's intent text replaces the label when set (2026-11-18: "vaginal sex", "preparing pussy").
        j["intent"] = OrgasmEngine::SceneIntentOf(acting);
        // Stages follow the primary's enjoyment: prev / next are greyed (a press still works and turns this off).
        j["stageAuto"] = OrgasmEngine::IsStageAuto(acting);
        const int speedLevel = OrgasmEngine::GetSceneSpeedLevel(acting);
        // Slower / faster labels name the level a press steps to; "" at either end, and while a clean plays
        // (StepSceneSpeed ignores it then).
        j["slower"] = !cleaning && speedLevel > 0 ? OrgasmEngine::kSpeedLevelNames[speedLevel - 1] : "";
        j["faster"] = !cleaning && speedLevel >= 0 && speedLevel + 1 < OrgasmEngine::kSpeedLevelCount
                          ? OrgasmEngine::kSpeedLevelNames[speedLevel + 1]
                          : "";
        // The player pays arouse / calm, also while controlling an NPC (payer: the player's bars, not a scene row).
        j["blocked"] = { { "arouse", !OrgasmEngine::CanArouse(player) }, { "calm", !OrgasmEngine::CanCalm(player) } };
        if (controlling) {
            float magicka = 0.0f, stamina = 0.0f;
            OrgasmEngine::GetResourcePct(player, magicka, stamina);
            j["payer"] = { { "name", NameOf(player) }, { "magicka", static_cast<int>(magicka + 0.5f) },
                { "stamina", static_cast<int>(stamina + 0.5f) } };
        }
        // The chain's next animation, when there is one, is the top row (Scene.LastStage_ShowList preselects it).
        auto lines = nlohmann::json::array();
        if (!listNextName.empty()) {
            lines.push_back("Next: " + listNextName);
        }
        if (listLines.empty()) {
            for (const char* line : kDefaultLines) {
                lines.push_back(line);
            }
        } else {
            for (const auto& line : listLines) {
                lines.push_back(line);
            }
        }
        j["lastStage"] = { { "open", listVisible }, { "index", listIndex }, { "lines", std::move(lines) } };

        PushState(j);
    }

    void LastStageShow(int index, std::uint32_t advanceKey, const std::string& nextName,
        const std::vector<std::string>& lines)
    {
        int row = 0;
        {
            std::lock_guard lock(g_lock);
            // Only a list that was not up starts the waits: a re-show (poll, load) keeps the running ones.
            if (!g_listOpen) {
                g_listSelectAfter = Now() + kListReadSecs;
                RestartListIdle();
            }
            g_listOpen = true;
            g_listNextName = nextName;
            g_listLines = lines;
            g_listIndex = RowOfChoice(index);
            row = g_listIndex;
            g_listAdvance = advanceKey;
            g_optionsPending = false;
            g_lastPush.clear();
        }
        BindListKeys();
        UiEngine::HudInvokeJS(("lastStageSelect(" + std::to_string(row) + ");").c_str());
    }

    void LastStageHide()
    {
        {
            std::lock_guard lock(g_lock);
            g_listOpen = false;
            g_listNextName.clear();
            g_listLines.clear();
            g_listMid = false;
            g_optionsPending = false;
            g_lastPush.clear();
        }
        KeyHandler::GetSingleton()->SetListActive(false);
        if (UiEngine::HudIsValid()) {
            UiEngine::HudInvokeJS("lastStageHide();");
        }
    }

    void LastStageSetMid(bool mid)
    {
        bool open = false;
        {
            std::lock_guard lock(g_lock);
            // false also ends a pending options press (Scene.Options_Request refused it, or the list closed).
            if (!mid)
                g_optionsPending = false;
            g_lastPush.clear();
            if (g_listMid == mid)
                return;
            g_listMid = mid;
            open = g_listOpen;
            // The mid list became the last-stage list: both waits start over, so a hide about to run out does not
            // start a line at once.
            if (!mid && open) {
                g_listSelectAfter = Now() + kListReadSecs;
                RestartListIdle();
            }
        }
        if (open)
            BindListKeys();
    }

    int LastStageIndex()
    {
        std::lock_guard lock(g_lock);
        return g_listOpen ? ChoiceOfRow(g_listIndex) : -1;
    }

    RE::Actor* LastStageDrivenActor()
    {
        RE::FormID id = 0;
        {
            std::lock_guard lock(g_lock);
            id = g_anchor;
        }
        return id != 0 ? ActorFor(id) : nullptr;
    }
}
