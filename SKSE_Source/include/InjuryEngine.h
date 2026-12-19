#pragma once

#include "PCH.h"

#include <functional>
#include <string>

/// Soft dependency on Injury Engine (Injury_Engine_Main External_* globals). When installed, Punish goes through
/// torture types or whipping and heal-type Aid goes through External_Heal; Injury Engine sends the narration line.
/// Game thread only.
namespace InjuryEngine
{
    /// Injury_Engine.esp loaded and its script has External_Strike (an older Injury Engine counts as not installed).
    bool Installed();
    /// Injury Engine setting injury_engine.body.include_sexual_parts.
    bool SexualParts();
    /// Injury Engine setting injury_engine.action.require_whip (default true). Off: NPCs may torture without gear,
    /// so NPC punishers get the torture spells.
    bool RequireWhip();
    /// Pulldown term -> Injury Engine part name: cock -> penis, ass -> ass hole; body / custom text / "" -> "" (random).
    std::string PartName(const std::string& part);
    /// count whip hits on part; Injury Engine narrates line plus the injury when narrate. False when not installed.
    bool Strike(RE::Actor* attacker, RE::Actor* victim, const std::string& line, const std::string& part,
        std::int32_t count = 1, bool narrate = true);
    /// Punish hit (count of them): slap/pinch/punch/pull use their torture types; a weak spell (spell != 0) uses fire/frost/shock by its
    /// damage effect's resist; free text uses Strike. location is the body part pulldown ("body" or "" = no named
    /// part). Injury Engine narrates line when narrate. False when not installed, or for a spell with no
    /// fire/frost/shock effect.
    bool PunishHit(RE::Actor* attacker, RE::Actor* victim, const std::string& line, const std::string& method,
        const std::string& location, RE::FormID spell = 0, std::int32_t count = 1, bool narrate = true);
    /// Punish hit that Injury Engine does not narrate: same routing as PunishHit, through External_TortureText. done gets
    /// the feeling text ("" when no hit landed) on a Papyrus VM thread; hop to the game thread before using it.
    /// False (done never called) when not installed, Injury Engine has no External_TortureText, or the spell has no
    /// fire / frost / shock effect: the caller narrates without feeling text.
    bool PunishText(RE::Actor* attacker, RE::Actor* victim, const std::string& method, const std::string& location,
        RE::FormID spell, std::function<void(std::string)> done, std::int32_t count = 1);
    /// Heals health worth of whip wounds on part; Injury Engine narrates line when narrate. False when not installed.
    bool Heal(RE::Actor* caster, RE::Actor* target, const std::string& line, float health, const std::string& part,
        bool narrate = true);
    /// Injury Engine part name -> pulldown term: penis -> cock, ass hole -> ass; others unchanged.
    std::string PartTerm(const std::string& name);
    /// Torture points per part of target through External_PartPoints: done gets Injury Engine's JSON
    /// ({"total","max","parts":[{"name","points","max"}]}, "" when not ready) on a Papyrus VM thread.
    /// False (done never called) when not installed, Injury Engine has no External_PartPoints, or the dispatch fails.
    bool PartPoints(RE::Actor* target, std::function<void(std::string)> done);
    /// Turns injury_engine.body.include_sexual_parts on in Injury Engine.
    void EnableSexualParts();

    /// Part history for the Punish / Aid part order (Injury Engine keeps no hit time per part). In memory, any thread.
    /// Our hits and heals on a named part (pulldown term) are stamped at once; Hud also stamps a hit when a panel open
    /// sees a part's points rise since the last open (damage from any source).
    void NoteHit(RE::FormID id, const std::string& term);
    void NoteHeal(RE::FormID id, const std::string& term);
    /// The actor's scene ended: heals no longer count as "this scene".
    void ForgetHeals(RE::FormID id);
    /// Records points as the part's latest snapshot (a rise stamps a hit) and returns {seconds since the last hit,
    /// seconds since the last heal this scene}, -1 for none.
    std::pair<double, double> PartAgo(RE::FormID id, const std::string& term, int points);
}
