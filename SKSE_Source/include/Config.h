#pragma once

#include <cstdint>
#include <string>

namespace SexLabNet {

/// Debug CRT (`/MTd`) must not consume `std::string` returned by SkyrimNet (`/MD`).
inline bool CrossDllStdStringSafe()
{
#ifdef _DEBUG
    return false;
#else
    return true;
#endif
}

/// Resolve SkyrimNet PublicAPI pointers. Include PublicAPI.h from Config.cpp only.
void InitSkyrimNetAPI();
/// Register C++ decorators for action eligibility (call at kDataLoaded).
void RegisterDecorators();

void SetLastRebuildTimestamp(std::string ts);
std::string GetLastRebuildTimestamp();
void SetSexLabAnimCount(int sexlabCount);
void InvokeConfigureSettingsPanel();
void InvokeLogPanelOpen();
void PushLogPanelPoll();

/// Dashboard values from manifest.yaml (control store). `def` when unset or unreadable.
bool GetConfigBool(const char* path, bool def);
/// Another plugin's dashboard value (plugin = config name without "Plugin_", e.g. "Injury_Engine").
bool GetForeignConfigBool(const char* plugin, const char* path, bool def);
int GetForeignConfigInt(const char* plugin, const char* path, int def);
int GetConfigInt(const char* path, int def);
float GetConfigFloat(const char* path, float def);
std::string GetConfigString(const char* path, const char* def);
/// Enjoyment mode: sexlab.enjoyment.mode ("Always Orgasm Together at the end" / "Multi-Orgasm Mini-game");
/// unset falls back to the older sexlab.minigame.enabled bool (default true). True = Multi-Orgasm Mini-game.
bool IsMiniGameMode();
/// sexlab.enjoyment.engine_disabled: SexLab owns enjoyment and orgasms; the OrgasmEngine only records them.
bool IsOrgasmEngineDisabled();
/// sexlab.debug.verbose: debug-level SKSE log, Papyrus DebugTrace lines, [SNSL DEBUG] prompt lines. Read live.
bool IsVerbose();
/// sexlab.actors.dead_allowed: corpses can be picked in the TargetMenu and kept in scenes. Read live.
/// False until CorpsePatch::Recheck finds the SexLab 1.66 corpse patch (or P+).
bool IsDeadAllowed();
/// VK (dashboard type:hotkey) -> DX scancode. Mouse VKs map to SKSE's 256+ codes
/// (VK_LBUTTON 256, VK_RBUTTON 257, VK_MBUTTON 258). 0 when unmapped.
std::uint32_t HotkeyVkToDx(int vk);
/// HotkeyVkToDx for the menu hotkey (sexlab.editor.hotkey): keyboard only, backslash (0x2B) when vk has no key code.
std::uint32_t MenuHotkeyVkToDx(int vk);

class Config
{
public:
    static constexpr const char* kPluginVersion = "0.34.1";
    static constexpr const char* kDocsUrl = "https://github.com/GoodProvider/SkyrimNet_SexLab";

    static Config& GetSingleton();

    void ApplyFromConfig();
    /// Scene HUD + mini-game keys and OrgasmEngine tuning (sexlab.hud.* / sexlab.minigame.* / sexlab.enjoyment.*).
    /// Ends with WriteHotkeyMap, so game start, load and dashboard save all refresh hotkey-map.json.
    void ApplyHudConfig();
    int FrameworkPlayerIndex() const { return frameworkPlayerIndex_; }

private:
    Config() = default;

    void ApplyGlobals();
    void ApplyMenuHotkey();
    /// spdlog level from sexlab.debug.verbose (debug when on, info when off).
    void ApplyLogLevel();
    /// Data/SKSE/Plugins/SkyrimNet_SexLab/hotkey-map.json: every live binding (menu, Escape, HUD keys).
    void WriteHotkeyMap();

    int frameworkPlayerIndex_ = 0;
};

}  // namespace SexLabNet
