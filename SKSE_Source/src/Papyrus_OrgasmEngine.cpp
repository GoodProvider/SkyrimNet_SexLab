#include "Papyrus_OrgasmEngine.h"

#include "Aid.h"
#include "Config.h"
#include "NarrationQueue.h"
#include "NarrationTiming.h"
#include "OrgasmEngine.h"
#include "WebUI_Log.h"
#include "InjuryEngine.h"

#include <string>
#include <vector>

namespace PapyrusBindings_OrgasmEngine
{
    namespace
    {
        std::string Str(const RE::BSFixedString& s)
        {
            return s.c_str() ? s.c_str() : "";
        }

        // ---- public API ----
        float GetEnjoyment(RE::StaticFunctionTag*, RE::Actor* a) { return OrgasmEngine::GetEnjoyment(a); }
        void SetEnjoyment(RE::StaticFunctionTag*, RE::Actor* a, float v, RE::BSFixedString src)
        {
            OrgasmEngine::SetEnjoyment(a, v, Str(src));
        }
        void AddEnjoyment(RE::StaticFunctionTag*, RE::Actor* a, float d, RE::BSFixedString src)
        {
            OrgasmEngine::AddEnjoyment(a, d, Str(src));
        }
        bool Arouse(RE::StaticFunctionTag*, RE::Actor* who, RE::Actor* target, float mult)
        {
            return OrgasmEngine::Arouse(who, target, mult);
        }
        bool Calm(RE::StaticFunctionTag*, RE::Actor* who, RE::Actor* target, float mult)
        {
            return OrgasmEngine::Calm(who, target, mult);
        }
        void Edge(RE::StaticFunctionTag*, RE::Actor* a, float seconds, RE::BSFixedString src)
        {
            OrgasmEngine::Edge(a, seconds, Str(src));
        }
        void SetRateModifier(RE::StaticFunctionTag*, RE::Actor* a, RE::BSFixedString src, float mult)
        {
            OrgasmEngine::SetRateModifier(a, Str(src), mult);
        }
        void ClearRateModifier(RE::StaticFunctionTag*, RE::Actor* a, RE::BSFixedString src)
        {
            OrgasmEngine::ClearRateModifier(a, Str(src));
        }
        void SetOrgasmBlocked(RE::StaticFunctionTag*, RE::Actor* a, RE::BSFixedString src, bool blocked)
        {
            OrgasmEngine::SetOrgasmBlocked(a, Str(src), blocked);
        }
        bool IsOrgasmAllowed(RE::StaticFunctionTag*, RE::Actor* a) { return OrgasmEngine::IsOrgasmAllowed(a); }
        void RequestOrgasm(RE::StaticFunctionTag*, RE::Actor* a, bool force, RE::BSFixedString src)
        {
            OrgasmEngine::RequestOrgasm(a, force, Str(src));
        }
        std::int32_t GetOrgasmCount(RE::StaticFunctionTag*, RE::Actor* a) { return OrgasmEngine::GetOrgasmCount(a); }
        float GetSecondsSinceOrgasm(RE::StaticFunctionTag*, RE::Actor* a)
        {
            return OrgasmEngine::GetSecondsSinceOrgasm(a);
        }
        bool IsManaged(RE::StaticFunctionTag*, RE::Actor* a) { return OrgasmEngine::IsManaged(a); }
        bool IsMiniGameEnabled(RE::StaticFunctionTag*) { return OrgasmEngine::IsMiniGameEnabled(); }
        bool IsEngineDisabled(RE::StaticFunctionTag*) { return OrgasmEngine::IsEngineDisabled(); }
        bool NpcActionAllowed(RE::StaticFunctionTag*, RE::BSFixedString key)
        {
            return OrgasmEngine::NpcActionAllowed(key.empty() ? std::string_view{} : std::string_view(key.c_str()));
        }
        void SetRates(RE::StaticFunctionTag*, float passive, float aggressor, float victim)
        {
            OrgasmEngine::SetRates(passive, aggressor, victim);
        }

        void ReloadConfig(RE::StaticFunctionTag*) { SexLabNet::Config::GetSingleton().ApplyHudConfig(); }

        // ---- shell (SkyrimNet_SexLab_Scene) ----
        void BeginScene(RE::StaticFunctionTag*, std::int32_t sid, std::vector<RE::Actor*> actors,
            std::vector<std::int32_t> roles, std::vector<float> seeds, bool hasPlayer)
        {
            OrgasmEngine::BeginScene(sid, actors, roles, seeds, hasPlayer);
        }
        void SetStage(RE::StaticFunctionTag*, std::int32_t sid, std::int32_t stage, std::int32_t count)
        {
            OrgasmEngine::SetStage(sid, stage, count);
        }
        void SetStageTimers(RE::StaticFunctionTag*, std::int32_t sid, std::vector<float> secs, bool leadIn)
        {
            OrgasmEngine::SetStageTimers(sid, secs, leadIn);
        }
        void SetScenePaused(RE::StaticFunctionTag*, std::int32_t sid, bool paused)
        {
            OrgasmEngine::SetScenePaused(sid, paused);
        }
        void SetSceneCleaning(RE::StaticFunctionTag*, std::int32_t sid, bool cleaning)
        {
            OrgasmEngine::SetSceneCleaning(sid, cleaning);
        }
        void SetScenePreparing(RE::StaticFunctionTag*, std::int32_t sid, bool preparing)
        {
            OrgasmEngine::SetScenePreparing(sid, preparing);
        }
        void SetSceneIntent(RE::StaticFunctionTag*, std::int32_t sid, RE::BSFixedString intent)
        {
            OrgasmEngine::SetSceneIntent(sid, intent.c_str() ? intent.c_str() : "");
        }
        void GateNarrationSent(RE::StaticFunctionTag*, std::int32_t sid, std::int32_t mark)
        {
            OrgasmEngine::GateNarrationSent(sid, mark);
        }
        void SetEndingTarget(RE::StaticFunctionTag*, std::int32_t sid, RE::Actor* lead, std::int32_t target)
        {
            OrgasmEngine::SetEndingTarget(sid, lead, target);
        }
        bool IsGateScene(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsGateScene(sid); }
        bool IsVictimHoldScene(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsVictimHoldScene(sid); }
        void VictimHoldExpired(RE::StaticFunctionTag*, std::int32_t sid) { OrgasmEngine::VictimHoldExpired(sid); }
        bool IsVictimScene(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsVictimScene(sid); }
        void SetEndHold(RE::StaticFunctionTag*, std::int32_t sid, bool on) { OrgasmEngine::SetEndHold(sid, on); }
        bool IsEndHold(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsEndHold(sid); }
        bool IsPrimaryFinished(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsPrimaryFinished(sid); }
        bool IsLastStage(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsLastStage(sid); }
        std::int32_t LeaveLastStage(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::LeaveLastStage(sid); }
        void SetStageInputs(RE::StaticFunctionTag*, std::int32_t sid, std::vector<RE::Actor*> positions,
            std::vector<std::int32_t> genders, bool femdom, RE::BSFixedString registry)
        {
            OrgasmEngine::SetStageInputs(sid, positions, genders, femdom, registry.c_str());
        }
        bool StageInputsKnown(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::StageInputsKnown(sid); }
        bool IsStageAdvancePrimaryEnjoyment(RE::StaticFunctionTag*, std::int32_t sid)
        {
            return OrgasmEngine::IsStageAdvancePrimaryEnjoyment(sid);
        }
        bool IsStageNoPrimary(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::IsStageNoPrimary(sid); }
        RE::Actor* GetStagePrimary(RE::StaticFunctionTag*, std::int32_t sid)
        {
            const RE::FormID id = OrgasmEngine::GetStagePrimary(sid);
            return id ? RE::TESForm::LookupByID<RE::Actor>(id) : nullptr;
        }
        float StageHoldCap(RE::StaticFunctionTag*, std::int32_t sid) { return OrgasmEngine::StageHoldCap(sid); }
        void DisableStageAdvancePrimaryEnjoyment(RE::StaticFunctionTag*, std::int32_t sid)
        {
            OrgasmEngine::DisableStageAdvancePrimaryEnjoyment(sid);
        }
        void EnableStageAdvancePrimaryEnjoyment(RE::StaticFunctionTag*, std::int32_t sid)
        {
            OrgasmEngine::EnableStageAdvancePrimaryEnjoyment(sid);
        }
        bool CanStageAdvancePrimaryEnjoyment(RE::StaticFunctionTag*, std::int32_t sid)
        {
            return OrgasmEngine::CanStageAdvancePrimaryEnjoyment(sid);
        }
        // Response tracking for the final-stage hold, scoped to the scene's actors: mark before sending a
        // narration, then ResponseStartedSince (one of them is speaking) / ResponseDoneSince (that reply ended).
        std::int32_t NarrationMark(RE::StaticFunctionTag*)
        {
            return static_cast<std::int32_t>(NarrationTiming::SpeakerMark());
        }
        bool ResponseStartedSince(RE::StaticFunctionTag*, std::int32_t sid, std::int32_t mark)
        {
            return mark >= 0 && NarrationTiming::StartedSince(static_cast<std::uint64_t>(mark),
                                    OrgasmEngine::SceneActors(sid));
        }
        bool ResponseDoneSince(RE::StaticFunctionTag*, std::int32_t sid, std::int32_t mark)
        {
            return mark >= 0 && NarrationTiming::DoneSinceMostRecentStarted(static_cast<std::uint64_t>(mark),
                                    OrgasmEngine::SceneActors(sid));
        }
        // Final-stage hold (Scene.Ending_Poll): no narration in flight in this mod (sent and not yet spoken, playing,
        // or queued while paused). SkyrimNet's own generation queue is checked in Papyrus (GetSpeechQueueSize).
        bool NarrationIdle(RE::StaticFunctionTag*)
        {
            return NarrationTiming::Idle() && NarrationQueue::Empty();
        }
        std::string GetMiniGameSummary(RE::StaticFunctionTag*, RE::Actor* anyInScene)
        {
            return OrgasmEngine::GetMiniGameSummary(anyInScene);
        }
        float FinalStageRemaining(RE::StaticFunctionTag*, std::int32_t sid)
        {
            return OrgasmEngine::FinalStageRemaining(sid);
        }
        void SetSceneBlocked(RE::StaticFunctionTag*, RE::Actor* a, bool blocked)
        {
            OrgasmEngine::SetSceneBlocked(a, blocked);
        }
        void SetSceneActs(RE::StaticFunctionTag*, RE::Actor* a, bool vaginal, bool anal, bool oral)
        {
            OrgasmEngine::SetSceneActs(a, vaginal, anal, oral);
        }
        void SetFirstTimes(RE::StaticFunctionTag*, RE::Actor* a, bool vaginal, bool anal)
        {
            OrgasmEngine::SetFirstTimes(a, vaginal, anal);
        }
        void SetOrgasmExpected(RE::StaticFunctionTag*, RE::Actor* a, bool expected)
        {
            OrgasmEngine::SetOrgasmExpected(a, expected);
        }
        void SetDomSlave(RE::StaticFunctionTag*, RE::Actor* a, bool dom) { OrgasmEngine::SetDomSlave(a, dom); }
        void SetDomMeter(RE::StaticFunctionTag*, RE::Actor* a, float meter, float chance)
        {
            OrgasmEngine::SetDomMeter(a, meter, chance);
        }
        void SetDomStep(RE::StaticFunctionTag*, RE::Actor* a, float arousal, RE::BSFixedString label, float stepChance)
        {
            OrgasmEngine::SetDomStep(a, arousal, label.c_str(), stepChance);
        }
        void DomOrderAnswer(RE::StaticFunctionTag*, std::int32_t token, bool obeyed)
        {
            OrgasmEngine::DomOrderAnswer(token, obeyed);
        }
        void SetDomBreakdown(RE::StaticFunctionTag*, RE::Actor* a, std::vector<RE::BSFixedString> labels,
            std::vector<float> lows, std::vector<float> highs, std::vector<std::int32_t> kinds)
        {
            const auto count = std::min({ labels.size(), lows.size(), highs.size(), kinds.size() });
            std::vector<OrgasmEngine::DomRow> rows;
            rows.reserve(count);
            for (std::size_t i = 0; i < count; ++i) {
                if (!labels[i].empty()) {
                    rows.push_back({ labels[i].c_str(), lows[i], highs[i], kinds[i] });
                }
            }
            OrgasmEngine::SetDomBreakdown(a, std::move(rows));
        }
        void SetActorSkills(RE::StaticFunctionTag*, RE::Actor* a, std::int32_t skill, std::int32_t lewd)
        {
            OrgasmEngine::SetActorSkills(a, skill, lewd);
        }
        void SetBonusInputs(RE::StaticFunctionTag*, RE::Actor* a, std::vector<float> own, std::vector<float> partner,
            std::int32_t lowestRank, std::int32_t highestRank, std::int32_t actSkill)
        {
            OrgasmEngine::SetBonusInputs(a, own, partner, lowestRank, highestRank, actSkill);
        }
        bool SetStrategy(RE::StaticFunctionTag*, RE::Actor* a, std::int32_t strategy, RE::Actor* target)
        {
            if (strategy < 0 || strategy >= static_cast<std::int32_t>(OrgasmEngine::Strategy::kCount)) {
                return false;
            }
            return OrgasmEngine::SetStrategy(a, static_cast<OrgasmEngine::Strategy>(strategy), target);
        }
        std::int32_t GetStrategy(RE::StaticFunctionTag*, RE::Actor* a)
        {
            return static_cast<std::int32_t>(OrgasmEngine::GetStrategy(a));
        }
        float GetStaminaRegen(RE::StaticFunctionTag*, RE::Actor* a)
        {
            return OrgasmEngine::GetStaminaRegen(a);
        }

        RE::BSFixedString GetStrategyText(RE::StaticFunctionTag*, RE::Actor* a)
        {
            return RE::BSFixedString(OrgasmEngine::GetStrategyText(a).c_str());
        }
        // ---- LLM actions (SexLab_Aid / SexLab_Scene_Punish): narration line, "" when refused ----
        RE::BSFixedString AidAction(RE::StaticFunctionTag*, RE::Actor* caster, RE::Actor* target, RE::BSFixedString kind)
        {
            const RE::FormID option = Aid::PickBest(caster, Str(kind));
            if (!option) {
                webui_log::info("Papyrus Aid: {:#x} has no '{}' option", caster ? caster->GetFormID() : 0, Str(kind));
                return "";
            }
            return RE::BSFixedString(Aid::Apply(caster, target, option).c_str());
        }
        // Always "": the engine narrates the punishment itself, after the target's strategy decision
        // (OrgasmEngine::PunishNarrated). Kept as a String for scripts compiled against the old signature.
        RE::BSFixedString PunishAction(RE::StaticFunctionTag*, RE::Actor* punisher, RE::Actor* target,
            RE::BSFixedString method, RE::BSFixedString part, RE::BSFixedString reason)
        {
            if (target) {
                OrgasmEngine::PunishNarrated(punisher, target->GetFormID(), Str(method), Str(part), Str(reason));
            }
            return "";
        }
        // by asks / orders target to take a strategy (key: a request key like "arouse_p1", "" + text: free phrase).
        // The engine narrates the request, the target's answer and any refusal itself.
        bool AskOrder(RE::StaticFunctionTag*, RE::Actor* by, RE::Actor* target, bool order, RE::BSFixedString key,
            RE::BSFixedString text)
        {
            return target && OrgasmEngine::AskOrderNarrated(by, target->GetFormID(), order, Str(key), Str(text));
        }
        // Another mod supplies a reason target can be punished for this scene (SkyrimNet_DOM).
        void AddPunishReason(RE::StaticFunctionTag*, RE::Actor* by, RE::Actor* target, RE::BSFixedString reason)
        {
            OrgasmEngine::AddPunishReason(by, target, Str(reason));
        }
        // Another mod picks target's punish reason in its own UI (OrgasmEngine::SetReasonPicker).
        void SetReasonPicker(RE::StaticFunctionTag*, RE::Actor* target, RE::BSFixedString modEvent)
        {
            OrgasmEngine::SetReasonPicker(target, Str(modEvent));
        }
        bool HasAidOptions(RE::StaticFunctionTag*, RE::Actor* a) { return ::Aid::HasOptions(a); }
        bool InjuryEngineInstalled(RE::StaticFunctionTag*) { return InjuryEngine::Installed(); }
        bool CanPunish(RE::StaticFunctionTag*, RE::Actor* a) { return OrgasmEngine::CanPunish(a); }
        void EndScene(RE::StaticFunctionTag*, std::int32_t sid) { OrgasmEngine::EndScene(sid); }
        void ResetSpeedScale(RE::StaticFunctionTag*, RE::Actor* a) { OrgasmEngine::ResetSpeedScale(a); }
        // Effective level (style + HUD offset) of the actor's managed scene; 1 (normal) when unmanaged.
        std::int32_t GetSpeedLevel(RE::StaticFunctionTag*, RE::Actor* a)
        {
            const std::int32_t level = OrgasmEngine::GetSceneSpeedLevel(a);
            return level < 0 ? 1 : level;
        }
        void SetStyleLevel(RE::StaticFunctionTag*, RE::Actor* a, std::int32_t level)
        {
            OrgasmEngine::SetStyleLevel(a, level);
        }
        void ClearStyleLevel(RE::StaticFunctionTag*, RE::Actor* a) { OrgasmEngine::ClearStyleLevel(a); }
        bool ConsumeOwnOrgasm(RE::StaticFunctionTag*, RE::Actor* a) { return OrgasmEngine::ConsumeOwnOrgasm(a); }
        std::int32_t NoteExternalOrgasm(RE::StaticFunctionTag*, RE::Actor* a, RE::BSFixedString src)
        {
            return OrgasmEngine::NoteExternalOrgasm(a, Str(src));
        }
        bool AllowOrgasm(RE::StaticFunctionTag*, RE::Actor* a, RE::Actor* allower)
        {
            return OrgasmEngine::AllowOrgasm(a, allower);
        }

        // SLSO's sslActorAlias.Orgasm(-2): resets its 5 s "excessive" guard (moved by SLSO edging's HoldOut),
        // then DoOrgasm(true). Our compile headers are vanilla SexLab, so Papyrus can't call it directly.
        bool SLSOForceOrgasm(RE::StaticFunctionTag*, RE::BGSRefAlias* alias)
        {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm || !alias) {
                return false;
            }
            auto handle = vm->GetObjectHandlePolicy()->GetHandleForObject(RE::BGSRefAlias::VMTYPEID, alias);
            RE::BSTSmartPointer<RE::BSScript::Object> scriptObject;
            vm->FindBoundObject(handle, "sslActorAlias", scriptObject);
            if (!scriptObject) {
                webui_log::warn("SLSOForceOrgasm: sslActorAlias not bound");
                return false;
            }
            auto* args = RE::MakeFunctionArguments(-2.0f);
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            if (!vm->DispatchMethodCall(scriptObject, RE::BSFixedString("Orgasm"), args, callback)) {
                webui_log::warn("SLSOForceOrgasm: dispatch of sslActorAlias.Orgasm failed");
                return false;
            }
            webui_log::info("SLSOForceOrgasm: dispatched sslActorAlias.Orgasm(-2)");
            return true;
        }
    }

    bool Register_OrgasmEngine_Functions(RE::BSScript::IVirtualMachine* a_vm)
    {
        if (!a_vm) {
            webui_log::error("Couldn't get Papyrus Virtual Machine.");
            return false;
        }
        constexpr std::string_view s = "SkyrimNet_SexLab_OrgasmEngine";

        // true = callable from a VM tasklet (no wait for the game frame). Only for natives that read engine state
        // under OrgasmEngine / NarrationTiming g_lock and touch no game object beyond the argument's FormID. Not for
        // actor values, AnimSpeed, names, or LookupByID results. PrimaryOf reads only the cached stageGender (seeded
        // at BeginScene), so the stage-by-enjoyment queries qualify; GetStagePrimary does not (LookupByID).

        a_vm->RegisterFunction("GetEnjoyment", s, GetEnjoyment, true);
        a_vm->RegisterFunction("SetEnjoyment", s, SetEnjoyment);
        a_vm->RegisterFunction("AddEnjoyment", s, AddEnjoyment);
        a_vm->RegisterFunction("Arouse", s, Arouse);
        a_vm->RegisterFunction("Calm", s, Calm);
        a_vm->RegisterFunction("Edge", s, Edge);
        a_vm->RegisterFunction("SetRateModifier", s, SetRateModifier);
        a_vm->RegisterFunction("ClearRateModifier", s, ClearRateModifier);
        a_vm->RegisterFunction("SetOrgasmBlocked", s, SetOrgasmBlocked);
        a_vm->RegisterFunction("IsOrgasmAllowed", s, IsOrgasmAllowed, true);
        a_vm->RegisterFunction("RequestOrgasm", s, RequestOrgasm);
        a_vm->RegisterFunction("GetOrgasmCount", s, GetOrgasmCount, true);
        a_vm->RegisterFunction("GetSecondsSinceOrgasm", s, GetSecondsSinceOrgasm, true);
        a_vm->RegisterFunction("IsManaged", s, IsManaged, true);
        a_vm->RegisterFunction("IsMiniGameEnabled", s, IsMiniGameEnabled, true);
        a_vm->RegisterFunction("IsEngineDisabled", s, IsEngineDisabled, true);
        a_vm->RegisterFunction("NpcActionAllowed", s, NpcActionAllowed, true);
        a_vm->RegisterFunction("SetRates", s, SetRates);
        a_vm->RegisterFunction("ReloadConfig", s, ReloadConfig);

        a_vm->RegisterFunction("BeginScene", s, BeginScene);
        a_vm->RegisterFunction("SetStage", s, SetStage);
        a_vm->RegisterFunction("SetStageTimers", s, SetStageTimers);
        a_vm->RegisterFunction("SetScenePaused", s, SetScenePaused);
        a_vm->RegisterFunction("SetSceneCleaning", s, SetSceneCleaning);
        a_vm->RegisterFunction("SetScenePreparing", s, SetScenePreparing);
        a_vm->RegisterFunction("SetSceneIntent", s, SetSceneIntent);
        a_vm->RegisterFunction("GateNarrationSent", s, GateNarrationSent);
        a_vm->RegisterFunction("SetEndingTarget", s, SetEndingTarget);
        a_vm->RegisterFunction("IsGateScene", s, IsGateScene, true);
        a_vm->RegisterFunction("IsVictimHoldScene", s, IsVictimHoldScene, true);
        a_vm->RegisterFunction("VictimHoldExpired", s, VictimHoldExpired);
        a_vm->RegisterFunction("IsVictimScene", s, IsVictimScene, true);
        a_vm->RegisterFunction("SetEndHold", s, SetEndHold);
        a_vm->RegisterFunction("IsEndHold", s, IsEndHold, true);
        a_vm->RegisterFunction("IsPrimaryFinished", s, IsPrimaryFinished, true);
        a_vm->RegisterFunction("IsLastStage", s, IsLastStage, true);
        a_vm->RegisterFunction("LeaveLastStage", s, LeaveLastStage);
        a_vm->RegisterFunction("SetStageInputs", s, SetStageInputs);
        a_vm->RegisterFunction("StageInputsKnown", s, StageInputsKnown, true);
        a_vm->RegisterFunction("IsStageAdvancePrimaryEnjoyment", s, IsStageAdvancePrimaryEnjoyment, true);
        a_vm->RegisterFunction("IsStageNoPrimary", s, IsStageNoPrimary, true);
        a_vm->RegisterFunction("GetStagePrimary", s, GetStagePrimary);
        a_vm->RegisterFunction("StageHoldCap", s, StageHoldCap, true);
        a_vm->RegisterFunction("DisableStageAdvancePrimaryEnjoyment", s, DisableStageAdvancePrimaryEnjoyment);
        a_vm->RegisterFunction("EnableStageAdvancePrimaryEnjoyment", s, EnableStageAdvancePrimaryEnjoyment);
        a_vm->RegisterFunction("CanStageAdvancePrimaryEnjoyment", s, CanStageAdvancePrimaryEnjoyment, true);
        a_vm->RegisterFunction("NarrationMark", s, NarrationMark, true);
        a_vm->RegisterFunction("ResponseStartedSince", s, ResponseStartedSince, true);
        a_vm->RegisterFunction("ResponseDoneSince", s, ResponseDoneSince, true);
        a_vm->RegisterFunction("FinalStageRemaining", s, FinalStageRemaining, true);
        a_vm->RegisterFunction("NarrationIdle", s, NarrationIdle, true);
        a_vm->RegisterFunction("GetMiniGameSummary", s, GetMiniGameSummary);
        a_vm->RegisterFunction("SetSceneBlocked", s, SetSceneBlocked);
        a_vm->RegisterFunction("SetOrgasmExpected", s, SetOrgasmExpected);
        a_vm->RegisterFunction("SetSceneActs", s, SetSceneActs);
        a_vm->RegisterFunction("SetFirstTimes", s, SetFirstTimes);
        a_vm->RegisterFunction("SetDomSlave", s, SetDomSlave);
        a_vm->RegisterFunction("SetDomMeter", s, SetDomMeter);
        a_vm->RegisterFunction("SetDomStep", s, SetDomStep);
        a_vm->RegisterFunction("DomOrderAnswer", s, DomOrderAnswer);
        a_vm->RegisterFunction("SetDomBreakdown", s, SetDomBreakdown);
        a_vm->RegisterFunction("SetActorSkills", s, SetActorSkills);
        a_vm->RegisterFunction("SetBonusInputs", s, SetBonusInputs);
        a_vm->RegisterFunction("SetStrategy", s, SetStrategy);
        a_vm->RegisterFunction("GetStrategy", s, GetStrategy, true);
        a_vm->RegisterFunction("GetStrategyText", s, GetStrategyText);
        a_vm->RegisterFunction("GetStaminaRegen", s, GetStaminaRegen, true);
        a_vm->RegisterFunction("Aid", s, AidAction);
        a_vm->RegisterFunction("Punish", s, PunishAction);
        a_vm->RegisterFunction("AskOrder", s, AskOrder);
        a_vm->RegisterFunction("AddPunishReason", s, AddPunishReason);
        a_vm->RegisterFunction("SetReasonPicker", s, SetReasonPicker);
        a_vm->RegisterFunction("HasAidOptions", s, HasAidOptions);
        a_vm->RegisterFunction("InjuryEngineInstalled", s, InjuryEngineInstalled);
        a_vm->RegisterFunction("CanPunish", s, CanPunish);
        a_vm->RegisterFunction("EndScene", s, EndScene);
        a_vm->RegisterFunction("ResetSpeedScale", s, ResetSpeedScale);
        a_vm->RegisterFunction("GetSpeedLevel", s, GetSpeedLevel);
        a_vm->RegisterFunction("SetStyleLevel", s, SetStyleLevel);
        a_vm->RegisterFunction("ClearStyleLevel", s, ClearStyleLevel);
        a_vm->RegisterFunction("ConsumeOwnOrgasm", s, ConsumeOwnOrgasm);
        a_vm->RegisterFunction("NoteExternalOrgasm", s, NoteExternalOrgasm);
        a_vm->RegisterFunction("AllowOrgasm", s, AllowOrgasm);
        a_vm->RegisterFunction("SLSOForceOrgasm", s, SLSOForceOrgasm);

        webui_log::info("Successfully registered Papyrus functions for {}", s);
        return true;
    }
}
