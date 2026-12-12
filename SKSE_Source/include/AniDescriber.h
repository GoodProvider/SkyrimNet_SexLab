#pragma once

#include "AnimationDB.h"

#include <string>
#include <vector>

namespace AniDescriber
{
    /// Fill missing stage text from HKX. Samples the whole animation on cache miss.
    /// Empty if creature, no clips, sample failure, or SKYRIMNET_ANIDESCRIBER_HKX=0 (caller may use tags).
    std::string Describe(const std::string& registry, int stage);

    /// Warm the Animation Information cache (orgasm_expected + generated stages).
    void Ensure(const AnimationDB::AnimRow& row);

    std::string Dump(const std::string& registry);

    /// Clip length per legacy stage (index 0 = stage 1): the longest clip of that stage over the positions, from the
    /// HKX files in AnimationDB::GetPlayback. 0 where no clip loads. Cached per registry; independent of
    /// SKYRIMNET_ANIDESCRIBER_HKX. Reads files on a miss: call it off the game thread and outside other locks.
    std::vector<float> StageClipSeconds(const std::string& registry);

    void Invalidate(const std::string& registry);
    void InvalidateAll();
    void Close();
}
