#include "VisibilityProbe.h"

#include "TaskPost.h"
#include "WebUI_Log.h"

#include <format>
#include <mutex>
#include <string>
#include <unordered_map>

namespace VisibilityProbe
{
    namespace
    {
        constexpr double kPollInterval = 2.0;

        struct State
        {
            float alpha = 1.0f;
            bool disabled = false;
            bool loaded = true;
            bool culled = false;
            bool known = false;

            bool operator==(const State& o) const
            {
                return alpha == o.alpha && disabled == o.disabled && loaded == o.loaded && culled == o.culled;
            }
        };

        std::mutex g_mutex;
        std::unordered_map<RE::FormID, State> g_last;
        std::unordered_map<std::int32_t, double> g_polledAt;

        // Game thread only.
        bool Read(RE::FormID id, State& out)
        {
            auto* actor = RE::TESForm::LookupByID<RE::Actor>(id);
            if (!actor) {
                return false;
            }
            out.alpha = actor->GetAlpha();
            out.disabled = actor->IsDisabled();
            out.loaded = actor->Is3DLoaded();
            auto* root = actor->Get3D();
            out.culled = root && root->GetAppCulled();
            out.known = true;
            return true;
        }

        std::string Line(RE::FormID id, const State& st)
        {
            return std::format("{:#x} alpha={:.2f} disabled={} 3d={} culled={}", id, st.alpha, st.disabled ? 1 : 0,
                st.loaded ? 1 : 0, st.culled ? 1 : 0);
        }
    }

    void Snapshot(std::int32_t sid, const char* where, std::int32_t stage, std::int32_t stageCount,
        const std::vector<RE::FormID>& actors)
    {
        if (actors.empty()) {
            return;
        }
        std::string label = where ? where : "";
        TaskPost::FromEntryPoint([sid, label, stage, stageCount, actors]() {
            std::lock_guard lock(g_mutex);
            for (const auto id : actors) {
                State st;
                if (!Read(id, st)) {
                    continue;
                }
                g_last[id] = st;
                webui_log::info("Visibility: scene {} {} {}/{} {}", sid, label, stage, stageCount, Line(id, st));
            }
        });
    }

    void Poll(std::int32_t sid, const std::vector<RE::FormID>& actors, double now)
    {
        std::lock_guard lock(g_mutex);
        auto& at = g_polledAt[sid];
        if (now >= at && now - at < kPollInterval) {
            return;
        }
        at = now;
        for (const auto id : actors) {
            State st;
            if (!Read(id, st)) {
                continue;
            }
            auto& last = g_last[id];
            const bool changed = last.known && !(last == st);
            const bool hidden = st.alpha < 1.0f || st.disabled || !st.loaded || st.culled;
            // A change, or a hidden state seen for the first time; an unchanged hidden state is not repeated.
            if (changed || (hidden && !last.known)) {
                webui_log::info("Visibility: scene {} {} {}", sid, changed ? "changed" : "not visible", Line(id, st));
            }
            last = st;
        }
    }
}
