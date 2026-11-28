#include "Config.h"

#include <Windows.h>
#include <spdlog/spdlog.h>

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <string>
#include <string_view>

#include "CorpsePatch.h"
#include "Decorators.h"
#include "Hud.h"
#include "JsonUtil.h"
#include "OrgasmEngine.h"
#include "Profiler.h"
#include "PublicAPI.h"
#include "WebUI.h"
#include "WebUI_Log.h"


namespace SexLabNet {
namespace {

constexpr const char* kPluginName = "SkyrimNet_SexLab";

std::string GetRaw(const char* path, const char* def)
{
    if (!CrossDllStdStringSafe() || !PublicGetPluginConfigValue)
        return def ? def : "";
    return PublicGetPluginConfigValue(kPluginName, path, def);
}

bool ParseBool(std::string_view raw, bool def)
{
    std::string s(raw);
    std::transform(s.begin(), s.end(), s.begin(),
        [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    if (s == "true" || s == "1" || s == "yes")
        return true;
    if (s == "false" || s == "0" || s == "no")
        return false;
    return def;
}

int ParseInt(std::string_view raw, int def)
{
    if (raw.empty())
        return def;
    std::string s(raw);
    char* end = nullptr;
    const long v = std::strtol(s.c_str(), &end, 10);
    if (end == s.c_str())
        return def;
    return static_cast<int>(v);
}

bool GetBool(const char* path, bool def)
{
    return ParseBool(GetRaw(path, def ? "true" : "false"), def);
}

int GetInt(const char* path, int def)
{
    char buf[32];
    std::snprintf(buf, sizeof(buf), "%d", def);
    return ParseInt(GetRaw(path, buf), def);
}

float GetFloat(const char* path, float def)
{
    char buf[32];
    std::snprintf(buf, sizeof(buf), "%g", static_cast<double>(def));
    const std::string raw = GetRaw(path, buf);
    if (raw.empty())
        return def;
    char* end = nullptr;
    const float v = std::strtof(raw.c_str(), &end);
    return end == raw.c_str() ? def : v;
}

void SetGlobalByEditorId(const char* editorId, float value)
{
    auto* form = RE::TESForm::LookupByEditorID(editorId);
    auto* glob = form ? form->As<RE::TESGlobal>() : nullptr;
    if (!glob) {
        webui_log::warn("Config: global {} not found", editorId);
        return;
    }
    glob->value = value;
    webui_log::info("Config: set {} = {}", editorId, value);
}

std::int32_t VkToDx(int vk)
{
    if (vk < 1 || vk > 255)
        return 0x2B;
    const UINT dx = MapVirtualKeyA(static_cast<UINT>(vk), MAPVK_VK_TO_VSC);
    return dx != 0 ? static_cast<std::int32_t>(dx) : 0x2B;
}

int MenuHotkeyVk()
{
    const int vk = GetInt("sexlab.editor.hotkey", 220);
    // Pre-VK dashboard saves stored DX 43 (backslash). type:hotkey now stores VK 220.
    if (vk == 43) {
        webui_log::info("MenuHotkeyVk: leftover DX 43 mapped to VK 220");
        return 220;
    }
    return vk;
}

}  // namespace

bool GetConfigBool(const char* path, bool def)
{
    return GetBool(path, def);
}

bool GetForeignConfigBool(const char* plugin, const char* path, bool def)
{
    if (!CrossDllStdStringSafe() || !PublicGetPluginConfigValue)
        return def;
    return ParseBool(PublicGetPluginConfigValue(plugin, path, def ? "true" : "false"), def);
}

int GetForeignConfigInt(const char* plugin, const char* path, int def)
{
    if (!CrossDllStdStringSafe() || !PublicGetPluginConfigValue)
        return def;
    char buf[32];
    std::snprintf(buf, sizeof(buf), "%d", def);
    return ParseInt(PublicGetPluginConfigValue(plugin, path, buf), def);
}

int GetConfigInt(const char* path, int def)
{
    return GetInt(path, def);
}

float GetConfigFloat(const char* path, float def)
{
    return GetFloat(path, def);
}

std::string GetConfigString(const char* path, const char* def)
{
    return GetRaw(path, def);
}

bool IsMiniGameMode()
{
    std::string mode = GetRaw("sexlab.enjoyment.mode", "");
    std::transform(mode.begin(), mode.end(), mode.begin(),
        [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    if (mode.find("mini") != std::string::npos)
        return true;
    if (mode.find("together") != std::string::npos)
        return false;
    return GetBool("sexlab.minigame.enabled", true);
}

bool IsOrgasmEngineDisabled()
{
    return GetBool("sexlab.enjoyment.engine_disabled", false);
}

bool IsVerbose()
{
    return GetBool("sexlab.debug.verbose", false);
}

bool IsDeadAllowed()
{
    return CorpsePatch::IsInstalled() && GetBool("sexlab.actors.dead_allowed", false);
}

std::uint32_t HotkeyVkToDx(int vk)
{
    switch (vk) {
    case VK_LBUTTON:
        return 256;
    case VK_RBUTTON:
        return 257;
    case VK_MBUTTON:
        return 258;
    case VK_PAUSE:
        return 0xC5;  // DIK_PAUSE; MapVirtualKey has no scancode for it
    case VK_OEM_NEC_EQUAL:
        return 0x8D;  // DIK_NUMPADEQUALS (Num =); MapVirtualKey has no scancode for it
    default:
        break;
    }
    if (vk < 1 || vk > 255)
        return 0;
    const UINT sc = MapVirtualKeyA(static_cast<UINT>(vk), MAPVK_VK_TO_VSC);
    if (sc == 0)
        return 0;
    // Arrows / Home / End / PgUp / PgDn / Insert / Delete are extended keys: DirectInput reports
    // them as 0x80 | scancode (End = 0xCF), which MapVirtualKey's plain VSC leaves out.
    switch (vk) {
    case VK_LEFT:
    case VK_RIGHT:
    case VK_UP:
    case VK_DOWN:
    case VK_HOME:
    case VK_END:
    case VK_PRIOR:
    case VK_NEXT:
    case VK_INSERT:
    case VK_DELETE:
    case VK_DIVIDE:
    case VK_RETURN:  // read as Num Enter (0x9C); main Enter shares the VK
    case VK_RCONTROL:
    case VK_RMENU:
        return 0x80 | sc;
    default:
        return sc;
    }
}

void InitSkyrimNetAPI()
{
    if (!FindFunctions()) {
        webui_log::warn("SkyrimNet PublicAPI not found");
        return;
    }
    const int ver = PublicGetVersion ? PublicGetVersion() : 0;
    webui_log::info("SkyrimNet PublicAPI loaded (version={})", ver);
}

void RegisterDecorators()
{
    if (!PublicRegisterDecorator) {
        webui_log::warn("RegisterDecorators: PublicRegisterDecorator is null (SkyrimNet API v5+ required)");
        return;
    }
    // Decorators return std::string to SkyrimNet (/MD); a Debug (/MTd) string corrupts its heap (0xc0000374).
    if (!CrossDllStdStringSafe()) {
        webui_log::warn("RegisterDecorators: Debug build, SkyrimNet decorators skipped (std::string ABI)");
        return;
    }
    auto reg = [](const char* name, const char* description, std::function<std::string(RE::Actor*)> fn) {
        if (PublicRegisterDecorator(name, description, std::move(fn)))
            webui_log::info("RegisterDecorators: registered {}", name);
        else
            webui_log::error("RegisterDecorators: failed to register {}", name);
    };
    // SEXLAB_STOP eligibility: "1" when NPCs may stop a scene (sexlab.actions.npc_stop_allowed).
    reg("sexlab_npc_stop_allowed", "1 when NPCs may use the Stop action to end a SexLab scene, else 0",
        [](RE::Actor*) -> std::string {
            SNSL_PROF("decorator.sexlab_npc_stop_allowed");
            return GetBool("sexlab.actions.npc_stop_allowed", true) ? "1" : "0";
        });
    // Prompt debug lines: "1" when sexlab.debug.verbose is on (0050 / 0550 [SNSL DEBUG] lines).
    reg("sexlab_verbose", "1 when the SkyrimNet_SexLab Verbose logging option is on, else 0",
        [](RE::Actor*) -> std::string {
            SNSL_PROF("decorator.sexlab_verbose");
            return IsVerbose() ? "1" : "0";
        });
    // 0416_sexlab_cum.prompt gate: "1" when sexlab.prompt.cum_on_body is on (default off).
    reg("sexlab_cum_in_prompt", "1 when cum on body descriptions are added to the prompt, else 0",
        [](RE::Actor*) -> std::string {
            SNSL_PROF("decorator.sexlab_cum_in_prompt");
            return GetBool("sexlab.prompt.cum_on_body", false) ? "1" : "0";
        });
    reg("sexlab_get_threads", "JSON of every SexLab / DOM scene, with this speaker's distance and line of sight",
        Decorators::GetThreads);
    reg("sexlab_activities", "JSON {activity}: stage description of the actor's SexLab scene",
        Decorators::Activities);
    // SEXLAB_STOP eligibility: a victim may stop only a solo scene (count == 1).
    reg("sexlab_scene_actor_count", "Number of actors in the actor's SexLab scene, 0 when none",
        Decorators::SceneActorCount);
    reg("sexlab_cum", "JSON {warm, drying, warm_mouth, drying_mouth}: cum left on the actor",
        Decorators::Cum);
    reg("sexlab_has_cum", "1 when the actor has cum on them, else 0", Decorators::HasCum);
    reg("sexlab_cum_count", "Number of actors with cum on them", Decorators::CumCount);
    reg("sexlab_has_stripped_items", "1 when the actor has stored stripped clothing, else 0",
        Decorators::HasStrippedItems);
}

Config& Config::GetSingleton()
{
    static Config instance;
    return instance;
}

void Config::ApplyFromConfig()
{
    ApplyLogLevel();
    ApplyGlobals();
    ApplyMenuHotkey();
    ApplyHudConfig();
}

void Config::ApplyGlobals()
{
    const bool publicSex = GetBool("sexlab.prompt.public_sex_accepted", false);
    const bool hideHerm = GetBool("sexlab.prompt.hide_hermaphrodites", false);
    frameworkPlayerIndex_ = GetInt("sexlab.ostim.player", 0);
    if (frameworkPlayerIndex_ != 0)
        frameworkPlayerIndex_ = 1;

    SetGlobalByEditorId("skyrimnet_sexlab_public_sex_accepted", publicSex ? 1.0f : 0.0f);
    SetGlobalByEditorId("skyrimnet_sexlab_hide_hermaphrodites", hideHerm ? 1.0f : 0.0f);
    SetGlobalByEditorId("skyrimnet_sexlab_ostim_player", frameworkPlayerIndex_ == 1 ? 1.0f : 0.0f);
}

void Config::ApplyMenuHotkey()
{
    const bool enabled = GetBool("sexlab.editor.hotkey_enabled", false);
    const int vk = MenuHotkeyVk();
    const auto dx = static_cast<uint32_t>(VkToDx(vk));
    webui_log::info("ApplyMenuHotkey: enabled={} vk={} dx={:#x}", enabled, vk, dx);
    WebUI_SetMenuHotkey(dx, enabled);
    // Skyrim VR: the same toggle on a controller chord (default Grip + A; Leashed's panel uses Grip + Stick).
    const auto pick = [](const char* path, const char* def, std::initializer_list<std::string_view> allowed) {
        std::string v = GetRaw(path, def);
        std::transform(v.begin(), v.end(), v.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
        for (auto a : allowed)
            if (a == v)
                return v;
        return std::string{ def };
    };
    WebUI_SetMenuVrChord(pick("sexlab.editor.vr_button", "a", { "none", "a", "stick", "trigger", "touchpad", "grip" }),
                         pick("sexlab.editor.vr_modifier", "grip", { "none", "grip", "a", "stick", "trigger", "touchpad" }),
                         pick("sexlab.editor.vr_hand", "either", { "either", "left", "right" }), enabled);
}

void Config::ApplyLogLevel()
{
    const bool verbose = IsVerbose();
    const auto level = verbose ? spdlog::level::debug : spdlog::level::info;
    auto logger = spdlog::default_logger();
    if (!logger || logger->level() == level)
        return;
    logger->set_level(level);
    logger->flush_on(level);
    // info so the switch is visible whichever way it went.
    webui_log::info("ApplyLogLevel: verbose={} level={}", verbose, verbose ? "debug" : "info");
}

void Config::ApplyHudConfig()
{
    // Dashboard saves arrive here (OrgasmEngine.ReloadConfig), not through ApplyFromConfig.
    ApplyLogLevel();
    OrgasmEngine::ReloadConfig();
    Hud::ApplyConfig();
    WriteHotkeyMap();
}

void Config::WriteHotkeyMap()
{
    const bool menuEnabled = GetBool("sexlab.editor.hotkey_enabled", false);
    const int menuVk = MenuHotkeyVk();
    const auto menuDx = static_cast<uint32_t>(VkToDx(menuVk));

    nlohmann::json keys = nlohmann::json::array();
    keys.push_back({
        { "control", "menu" },
        { "path", "sexlab.editor.hotkey" },
        { "group", "menu" },
        { "vk", menuVk },
        { "dx", menuDx },
        { "key", Hud::DxLabel(menuDx) },
        { "enabled", menuEnabled },
    });
    keys.push_back({
        { "control", "escape" },
        { "group", "menu" },
        { "fixed", true },
        { "dx", 0x01 },
        { "key", "Esc" },
        { "enabled", true },
    });
    for (auto& entry : Hud::HotkeyMapJson()) {
        keys.push_back(std::move(entry));
    }

    nlohmann::json j = nlohmann::json::object();
    j["hotkeys"] = std::move(keys);
    j["sexlab"] = { { "free_camera", "SexLab's own Toggle Free Camera key (default Num 3); not managed here" } };

    const char* path = "Data/SKSE/Plugins/SkyrimNet_SexLab/hotkey-map.json";
    try {
        std::ofstream out(path, std::ios::binary | std::ios::trunc);
        out << SafeDump(j, 2);
        if (!out) {
            webui_log::warn("WriteHotkeyMap: cannot write {}", path);
            return;
        }
    } catch (...) {
        webui_log::warn("WriteHotkeyMap: cannot write {}", path);
        return;
    }
    webui_log::info("WriteHotkeyMap: wrote {}", path);
}

}  // namespace SexLabNet
