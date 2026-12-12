#pragma once

#include <cstdint>
#include <vector>

#include "RE/Skyrim.h"

// Invisible-actor probe (checkpoints/invisible/README.md): logs each scene actor's alpha, disabled, 3D-loaded and
// culled state, so the next vanish shows which one flipped and when.
namespace VisibilityProbe
{
    /// From a Papyrus native (stage change, scene end): posts a game-thread task that logs every actor.
    void Snapshot(std::int32_t sid, const char* where, std::int32_t stage, std::int32_t stageCount,
        const std::vector<RE::FormID>& actors);

    /// Game thread (OrgasmEngine tick). Every 2 s per scene; logs an actor only when its state changed from the
    /// last one seen, or its alpha is below 1.
    void Poll(std::int32_t sid, const std::vector<RE::FormID>& actors, double now);
}
