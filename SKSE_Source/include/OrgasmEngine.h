#pragma once

#include "PCH.h"

#include <cstdint>
#include <string>
#include <string_view>
#include <vector>

#include "OrgasmEngineAPI.h"

/// Owns enjoyment and orgasms for every SexLab scene. SexLab's own trigger is off
/// (thread.DisableAllOrgasms); Papyrus is a shell that forwards scene facts in and performs
/// SexLab side effects (ForceOrgasm, AdjustEnjoyment mirror, narration) when the engine asks.
/// See docs/developers/orgasm-engine.md.
namespace OrgasmEngine
{
    enum class Role : std::int32_t
    {
        kNormal = 0,
        kAggressor = 1,
        kVictim = 2,
    };

    /// Mini-game NPC strategy (Papyrus SetStrategy id). The engine plays the mini-game for the NPC.
    /// Order matches strategies.json (the source of truth for keys and wording).
    enum class Strategy : std::int32_t
    {
        kPassive = 0,     // passive: no presses
        kMutual = 1,      // arouse all: arouse the lowest-enjoyment actor (self included)
        kSelfish = 2,     // arouse self
        kSelfless = 3,    // arouse others: arouse the lowest-enjoyment other actor
        kDenySelf = 4,    // deny self: calm self
        kDenyAll = 5,     // deny all: calm every actor in the scene, self included
        kDeny = 6,        // deny {target}: calm the target
        kDenyOthers = 7,  // deny others: calm every other actor (not self). Was tease (dropped 0.38).
        kFocused = 8,     // arouse {target}
        kNonSexual = 9,   // non-sexual: no presses; the default when no actor expects orgasm (a clean: Passive)
        kCount = 10,
    };

    /// Starts the tick thread. Call once at kDataLoaded.
    void Install();

    /// Re-reads the sexlab.enjoyment.* / sexlab.minigame.* dashboard values.
    void ReloadConfig();
    bool IsMiniGameEnabled();
    /// NPC minigame actions: master (sexlab.npc_minigame.enabled) and sexlab.npc_minigame.<key>_action both on.
    /// key: punish | aid | deny_orgasm | allow_orgasm. Read live (no ReloadConfig needed).
    bool NpcActionAllowed(std::string_view key);
    /// sexlab.enjoyment.engine_disabled: SexLab owns enjoyment and orgasms (thread.DisableAllOrgasms off).
    bool IsEngineDisabled();

    // ---- Shell (our Scene script) ----
    void BeginScene(std::int32_t sid, const std::vector<RE::Actor*>& actors, const std::vector<std::int32_t>& roles,
        const std::vector<float>& seeds, bool hasPlayer);
    void SetStage(std::int32_t sid, std::int32_t stage, std::int32_t stageCount);
    /// Seconds per stage (SexLab's GetTimer rule) for the current animation. Sets the fixed base rate:
    /// 100 over stages 1..N-1 + 0.9 x the final stage (LeadIn: all x 1.5). Empty: fallback rate.
    /// Mini-game: the first main animation also fixes the scene's rates, so every NPC on Mutual reaches
    /// sexlab.enjoyment.mutual_target at the end of the second-to-last stage (stage spikes included).
    void SetStageTimers(std::int32_t sid, const std::vector<float>& stageSecs, bool leadIn);
    /// Pause hotkey state: HUD label; the safety-net clock stops. Passive gain keeps running.
    void SetScenePaused(std::int32_t sid, bool paused);
    /// Scene.Clean_Begin (true) / Clean_Clear, Clean_EndForSwitch (false): the HUD's stage label reads "cleaning".
    void SetSceneCleaning(std::int32_t sid, bool cleaning);
    /// Scene.Clean_EngineMode for a prepare (2026-11-16): the HUD's stage label reads "preparing"; speed locked as a clean.
    void SetScenePreparing(std::int32_t sid, bool preparing);
    /// Scene.Engine_PushIntent (2026-11-18): the scene's intent text, the HUD stage row's label.
    void SetSceneIntent(std::int32_t sid, const std::string& intent);
    /// Gate pass narration was just sent: the next non-player speech start pushes the scene to its
    /// final stage (Effect_AdvanceToFinal). mark: SpeakerMark() taken just before the DN went out, so a
    /// fast voice is not missed; < 0 takes it now.
    void GateNarrationSent(std::int32_t sid, std::int64_t mark = -1);
    /// The engine plays this scene's ending gate (mini-game, every non-DOM actor AI driven, timed, no
    /// LeadIn): its last orgasm lands at the end of the second-to-last stage.
    /// The scene's actors (empty when unknown).
    std::vector<RE::FormID> SceneActors(std::int32_t sid);
    bool IsGateScene(std::int32_t sid);
    /// Mini-game scene with a victim and an aggressor expected to orgasm (timed, no LeadIn): the Scene holds
    /// the second-to-last stage until an aggressor orgasms (gate scenes: until one reaches 100 and the gate runs).
    bool IsVictimHoldScene(std::int32_t sid);
    /// The Scene's victim hold cap ran out: a gate scene runs its gate on the next tick.
    void VictimHoldExpired(std::int32_t sid);
    /// A victim and an aggressor expected to orgasm. Stage by enjoyment: the primary's orgasm does not finish the
    /// scene; the ending lead's target opens the Scene's end list instead.
    bool IsVictimScene(std::int32_t sid);
    /// The Scene's end list is up on a non-final stage: no stage moves, gate or stall end until it is cleared or a
    /// new animation starts.
    void SetEndHold(std::int32_t sid, bool on);
    /// The end hold is on (the engine sets it the moment the ending lead reaches the target; SetEndHold clears it).
    bool IsEndHold(std::int32_t sid);
    /// Stage moves ended for an orgasm: the primary's (final stage), or a victim scene's ending lead below its
    /// target (final stage, then the Scene starts a new animation). Cleared by a new animation or a step back.
    bool IsPrimaryFinished(std::int32_t sid);
    /// The last stage: the end hold, or the final stage after the primary's orgasm (afterglow draining).
    bool IsLastStage(std::int32_t sid);
    /// Num 4 in the last stage: clears the end hold and the primary's finish, stages follow enjoyment again (never
    /// timers). Whoever orgasmed in it keeps draining; the stages wait at 1 until the drain reaches 0. Returns 1
    /// (0 = fewer than 2 stages); the Scene moves there.
    std::int32_t LeaveLastStage(std::int32_t sid);
    /// Stage by enjoyment: per position SexLab gender (0 male, 1 female, 2 male creature, 3 female creature), the
    /// animation's femdom tag and registry. Sent on every StageStart; a new registry resets the animation's state.
    void SetStageInputs(std::int32_t sid, const std::vector<RE::Actor*>& positions,
        const std::vector<std::int32_t>& genders, bool femdom, const std::string& registry);
    /// False until SetStageInputs (scene start, and after a load: none of it is saved).
    bool StageInputsKnown(std::int32_t sid);
    /// Stages follow the primary's enjoyment instead of their timers (sexlab.enjoyment.stage_advance_primary_enjoyment).
    /// Replaces the victim hold's wait.
    bool IsStageAdvancePrimaryEnjoyment(std::int32_t sid);
    bool IsStageNoPrimary(std::int32_t sid);
    /// That mode is driving the anchor's scene right now (HUD: stage keys greyed; auto play is not offered them).
    bool IsStageAuto(RE::Actor* anchor);
    /// HUD stage mode for the anchor's scene: "last" (the last stage, stage by enjoyment on), "enjoy" (stages follow
    /// the primary's enjoyment), "timer", or "" (no scene).
    const char* StageModeOf(RE::Actor* anchor);
    /// The actor whose enjoyment drives the stage; 0 when the mode is off.
    RE::FormID GetStagePrimary(std::int32_t sid);
    /// Seconds a stage may hold: the later of sexlab.enjoyment.stage_hold_max and its own timer; 0: no limit.
    float StageHoldCap(std::int32_t sid);
    /// The player moved the stage by hand or pressed Num 5: timers until Num 5 or a new animation.
    void DisableStageAdvancePrimaryEnjoyment(std::int32_t sid);
    /// Num 5: stages follow enjoyment again; the next tick goes to the primary's band, either way.
    void EnableStageAdvancePrimaryEnjoyment(std::int32_t sid);
    /// Num 5 can offer enjoyment: the scene qualifies (even if turned off), the primary has not orgasmed since the
    /// last step back off the final stage, and this is not the final stage.
    bool CanStageAdvancePrimaryEnjoyment(std::int32_t sid);
    bool CanStageAdvancePrimaryEnjoyment(RE::Actor* anchor);
    /// IsScenePaused by scene id (AnimEngine keys have no anchor).
    bool IsSceneIdPaused(std::int32_t sid);
    /// Scene ending lead and orgasm target (0 = off). The lead reaching it in the second-to-last stage
    /// triggers the early final roll in the group join (the Scene jumps to the final stage).
    void SetEndingTarget(std::int32_t sid, RE::Actor* lead, std::int32_t target);
    // Seconds left on the timed final stage (unpaused, animating); -1 when not in one.
    float FinalStageRemaining(std::int32_t sid);
    /// The silence nudge's text: one sentence per NPC of the anchor's scene who played the mini-game since the last
    /// summary (at most 30 s back), from their latest play ("Mary resisted her orgasm."), only while NPCs pick
    /// strategies (NpcPicks). Then the player's presses since the last summary, present tense ("Bob resists his
    /// orgasm, while focusing on Coralyn's pleasure."). "" when nobody played. Clears the player's tally.
    std::string GetMiniGameSummary(RE::Actor* anyInScene);
    bool IsPlayerScenePaused();
    /// Pause state of the anchor actor's scene (HUD: the player, or the NPC the player took control of).
    bool IsScenePaused(RE::Actor* anchor);
    /// The anchor actor's scene is playing a clean (SetSceneCleaning).
    bool IsSceneCleaning(RE::Actor* anchor);
    /// The anchor actor's scene is playing a prepare (SetScenePreparing).
    bool IsScenePreparing(RE::Actor* anchor);
    /// The anchor actor's scene intent (SetSceneIntent); "" when none was sent.
    std::string SceneIntentOf(RE::Actor* anchor);
    /// Player scene stage (1-based) and stage count; false (0/0) when not in a scene.
    bool GetPlayerSceneStage(int& stage, int& count);
    bool GetSceneStage(RE::Actor* anchor, int& stage, int& count);
    void SetSceneBlocked(RE::Actor* actor, bool blocked);
    /// Current animation's act tags (Vaginal / Anal / Oral or Blowjob) for the anchor's scene; Papyrus sends them on
    /// start and animation change. Not saved.
    void SetSceneActs(RE::Actor* anchor, bool vaginal, bool anal, bool oral);
    /// False (all false) when the anchor is in no managed scene.
    bool GetSceneActs(RE::Actor* anchor, bool& vaginal, bool& anal, bool& oral);
    /// This scene is the actor's first vaginal / anal (Lover's Ledger, from Papyrus on start and animation change).
    /// Sticky: a false never clears a flag for the rest of the scene. Not saved.
    void SetFirstTimes(RE::Actor* actor, bool vaginal, bool anal);
    /// The Punish / Aid panel parts of the actor's first times this scene: "pussy" (vaginal), "ass" (anal).
    std::vector<std::string> GetFirstTimes(RE::FormID actor);
    /// A heal on "pussy" / "ass" (Aid) clears that first time for the rest of the scene. Other parts: no-op.
    void ClearFirstTime(RE::FormID actor, std::string_view part);
    // Position's orgasm_expected; false: no passive gain (mini-game Arouse / Calm only).
    void SetOrgasmExpected(RE::Actor* actor, bool expected);
    /// DOM slave: passive progress goes to DOM's arousal in steps (Effect_DomSync) and DOM decides the orgasm.
    void SetDomSlave(RE::Actor* actor, bool dom);
    /// DOM slave: meter is the 0-100 level from DOM's real state (Handler_DOM.DomLevel): the engine's enjoyment, the
    /// SexLab mirror and the prompts' arousal. chance is DOM's full end-of-act roll.
    void SetDomMeter(RE::Actor* actor, float meter, float chance);
    /// DOM slave: the HUD bar. arousal is DOM's arousal_factor (each hundred is one step); label is its text;
    /// stepChance is the chance the next step roll succeeds (the % over the bar).
    void SetDomStep(RE::Actor* actor, float arousal, std::string label, float stepChance);
    /// True for an actor the engine manages as a DOM slave.
    bool IsDomSlave(RE::Actor* actor);
    /// Answer to Effect_DomOrderRoll: DOM's obedience roll for an order that got no decision.
    void DomOrderAnswer(std::int32_t token, bool obeyed);
    /// One row of the upper-right DOM enjoyment list. kind: 0 neutral, 1 adds to the threshold, 2 the roll or a
    /// random-check term, 3 text only.
    struct DomRow
    {
        std::string label;
        float low = 0.0f;
        float high = 0.0f;
        std::int32_t kind = 0;
    };
    struct DomBreakdown
    {
        std::string name;
        std::vector<DomRow> rows;
    };
    /// DOM slave: the list's rows, from Papyrus (Handler_DOM.PushEnjoymentBreakdown). Not saved.
    void SetDomBreakdown(RE::Actor* actor, std::vector<DomRow> rows);
    /// Every DOM slave in a scene with rows, sorted by name (any scene, not only the player's).
    std::vector<DomBreakdown> GetDomBreakdowns();
    void SetActorSkills(RE::Actor* actor, std::int32_t skill, std::int32_t lewd);
    /// SexLab's starting-enjoyment inputs (sslActorAlias StartAnimating): GetSkillLevels arrays of the actor
    /// and of the partner SexLab bases skills on (empty: unskilled, e.g. creatures), the lowest / highest
    /// present relationship rank, and the act skill index (0 foreplay, 1 vaginal, 2 anal, 3 oral).
    /// The engine turns them into the actor's bonus (SexLab's formula, see ComputeBonus).
    void SetBonusInputs(RE::Actor* actor, const std::vector<float>& ownSkills, const std::vector<float>& partnerSkills,
        std::int32_t lowestRank, std::int32_t highestRank, std::int32_t actSkill);
    /// Who changed a strategy. kDecision (the decision model): a short-term event ("<name> appears to be ...")
    /// instead of narration. Both show a notification.
    enum class StrategySource : std::int32_t
    {
        kAction = 0,
        kDecision = 1,
    };

    /// Mini-game: the NPC's strategy (and its target for Deny / Focus). Announced (see
    /// StrategySource). False when not allowed for the actor (mode, scene).
    bool SetStrategy(RE::Actor* actor, Strategy strategy, RE::Actor* target,
        StrategySource source = StrategySource::kAction);
    Strategy GetStrategy(RE::Actor* actor);

    /// Strategy decision (StrategyDecision.cpp): the engine's facts about one NPC and the options it may pick.
    struct DecisionPartner
    {
        RE::FormID id = 0;
        std::string name;
        bool isPlayer = false;
        std::string role;     // partner | aggressor | victim
        std::string arousal;  // 0050 bands: barely aroused ... on the verge of orgasm
        std::int32_t orgasms = 0;
    };
    struct DecisionOption
    {
        std::string key;  // strategy key, "<key>_p<slot>" for a target strategy
        std::string text;
    };
    struct DecisionInput
    {
        std::int32_t sid = 0;
        std::uint64_t generation = 0;  // ApplyStrategyDecision drops the answer when it changed
        RE::FormID id = 0;
        std::string name;
        std::string role;
        std::string arousal;
        std::int32_t orgasms = 0;
        bool expectsOrgasm = true;
        std::string currentKey;     // C++ only (kept / changed); never sent to the prompt
        std::string currentOption;  // the options key of the current strategy ("deny_p2"); sent only when punished
        std::vector<DecisionPartner> partners;  // everyone else, SexLab position order
        std::vector<DecisionOption> options;    // only what the engine allows now
        std::vector<std::pair<std::string, RE::FormID>> slots;  // "p<slot>" -> actor (target suffixes)
        // The order / request the actor agreed to and still follows (FinishRequest, give-in); "" for none. A change
        // away from it needs sexlab.minigame.order_break_confidence (ApplyStrategyDecision, kHeldByOrder).
        std::string standingKey;     // request key ("arouse_self", "arouse_p2")
        std::string standingByName;  // who gave it
        std::string standingText;    // its order phrase ("arouse yourself")
        bool standingOrder = false;  // an order (else an agreed request)
        // Dialogue decisions (StrategyDecision BuildContext): who said the line the actor's newest line answers
        // ("Bob said to Nina: stop"). 0 for none. From the standing order's giver it releases that order; any giver
        // whose instruction the answer changes to becomes the new standing request's giver (ApplyStrategyDecision).
        RE::FormID instructionBy = 0;
        std::string instructionByName;
    };
    /// False when the actor is unmanaged, not AI-driven (the player outside auto play), or not in mini-game mode.
    /// An NPC the player took control of still decides and plays.
    bool GetStrategyDecisionInput(RE::Actor* actor, DecisionInput& out);
    enum class DecisionResult
    {
        kChanged,
        kKept,           // same key and target as now
        kDropped,        // scene ended, roster changed or mini-game off
        kLowConfidence,  // under sexlab.minigame.decision_min_confidence
        kUnknown,        // key not a strategy
        kHeldByOrder,    // a standing order holds: under sexlab.minigame.order_break_confidence
    };
    /// Applies a decision answer key from `in` (same scene and generation, still allowed). Quiet when the key
    /// equals the current strategy. `confidence` < 0 = not reported (no floor). obeying: the key is what the actor
    /// was just asked / ordered to take (no floor, no standing-order check). Otherwise a change away from the
    /// actor's standing order needs sexlab.minigame.order_break_confidence (unreported = held); breaking it clears
    /// the order and adds a "disobeyed" punish reason.
    DecisionResult ApplyStrategyDecision(RE::Actor* actor, const DecisionInput& in, const std::string& key,
        double confidence, bool obeying = false);
    /// sexlab.minigame.decision_strategy and mini-game mode.
    bool IsStrategyDecisionEnabled();
    /// sexlab.minigame.decision_min_confidence.
    double GetDecisionMinConfidence();
    /// AI-driven actors of a managed scene (NPCs the player does not control, the player in auto play),
    /// position order.
    std::vector<RE::FormID> SceneNpcs(std::int32_t sid);
    /// Third-person phrase for the current strategy ("focuses on self enjoyment"), "" when none / Together mode.
    std::string GetStrategyText(RE::Actor* actor);
    // Stamina regen, percent of the actor's default (100 when unmanaged or fatigue is off).
    float GetStaminaRegen(RE::Actor* actor);

    /// Punish (HUD key, SexLab_Scene_Punish action, auto play): someone in the scene the punisher can punish.
    struct PunishTarget
    {
        RE::FormID id = 0;
        std::string name;
    };
    /// False when the punisher is not in a managed scene. targets: everyone else in it, the player included.
    bool GetPunishInfo(RE::Actor* punisher, std::vector<PunishTarget>& targets);
    /// Ask / Order panel request: a strategy the target could be asked to take.
    struct RequestOption
    {
        std::string key;   // "<key>" or "<key>_p<slot>" (deny / focus: the actor the request is about)
        std::string text;  // strategies.json "order" phrase after "to", {target} filled: "be passive and let things happen"
    };
    /// The strategies `target` may take now (decision rule; one per other actor for deny / focus), its
    /// current one left out. An NPC the player controls is listed too. Empty when unmanaged, the
    /// player outside auto play, or not in mini-game mode.
    std::vector<RequestOption> GetRequestOptions(RE::FormID target);
    /// What `target` can be punished for this scene, newest last: "Nina refused Bob's order to be passive" (a
    /// refused ask / order) or a reason a mod supplied (AddPunishReason), then an AI actor's current strategy as
    /// others see it ("Nina appears to be focused on her own enjoyment") while the mini-game is on.
    std::vector<std::string> GetPunishReasons(RE::FormID target);
    /// The GetPunishReasons entry that is the actor's current strategy ("Nina appears to ..."); "" when there is none.
    std::string GetCurrentStrategyReason(RE::FormID target);
    /// Another mod (SkyrimNet_DOM) supplies a reason `target` can be punished for ("Nina spoke without permission").
    void AddPunishReason(RE::Actor* by, RE::Actor* target, const std::string& reason);
    /// Another mod picks target's punish reason in its own UI (SkyrimNet_DOM's wheel): the Punish panel shows a button
    /// that hides the panel and sends this mod event (strArg = target FormID). The mod answers with
    /// SkyrimNet_SexLab_WebUI.Punish_Reopen. Kept for target's scene only; "" clears it.
    void SetReasonPicker(RE::Actor* target, const std::string& modEvent);
    std::string GetReasonPicker(RE::FormID target);
    /// by asks or orders target to take a strategy: requestKey one of GetRequestOptions(target) keys, or "" with
    /// customText (a free phrase after "to"). Narrates "Bob orders Nina to <text>." (DirectNarration when the scene
    /// has the player or the player controls an actor of it, else DirectNarration_Optional), runs the target's
    /// strategy decision with that line as last_line, then narrates the answer on its own: "Nina agrees to|refuses
    /// Bob's request to <text>." A refusal is kept as a punishment reason. Any thread. False when refused.
    /// fromPlayer (HUD panel): the line is NarratePlayer'd instead (speech queue purged, always direct).
    bool AskOrderNarrated(RE::Actor* by, RE::FormID target, bool order, const std::string& requestKey,
        const std::string& customText, bool fromPlayer = false);
    /// The punisher hurts target: "Bob punishes Nina by pinching Nina's nipples, because Nina refused Bob's order to
    /// be passive." With Injury Engine (External_TortureText) the hit lands silently and its feeling text is
    /// appended to the narration. The narration is then sent; the target's strategy decision (trigger "punished") gets
    /// "<act>. <feeling>, because <reason>." as last_line, plus "It's too much, <target> can't resist anymore!" above 80%
    /// Injury Engine torture. A punishment for a refused request gets the agree / refuse answer as its own narration.
    /// method: slap / pinch / punch / pull, one of Aid::PunishSpells (weak attack spells, a non-lethal hit; with Injury
    /// Engine, its torture spells) or a free
    /// phrase ("biting"). location: body part ("" / "body": none named). reason: "" drops the "because ..." clause.
    /// amount: hits (Injury Engine damage_amount, at least 1, no upper limit); above 1 the line says "N times".
    /// fromPlayer (HUD panel): Injury Engine never narrates and the line is NarratePlayer'd. Any thread. False when refused.
    /// orderKey (one of GetRequestOptions(target) keys, honored only when reason is GetCurrentStrategyReason(target)):
    /// the line adds ", and orders them to <text>", the decision gets it as ordered_key and the agree / refuse answer
    /// follows, as for a punishment over a refused order.
    bool PunishNarrated(RE::Actor* punisher, RE::FormID target, const std::string& method, const std::string& location,
        const std::string& reason, std::int32_t amount = 1, bool fromPlayer = false, const std::string& orderKey = "");
    /// The actor is in a managed scene with someone else in it (SexLab_Scene_Punish eligibility).
    bool CanPunish(RE::Actor* actor);
    void EndScene(std::int32_t sid);
    /// SexLabOrgasm arrived: true (and consumed) when the engine fired it itself.
    bool ConsumeOwnOrgasm(RE::Actor* actor);
    /// SexLabOrgasm the engine did not fire (another plugin called SexLab): record it like our own
    /// (reset, count, cooldown, flash, events). Returns the new count, 0 when unmanaged.
    std::int32_t NoteExternalOrgasm(RE::Actor* actor, const std::string& source);
    /// deny_orgasm 1 -> 0: unblock the actor and, in the same lock, test them with the normal orgasm rule
    /// (enjoyment + mini-game bonus, pending request) and fire everyone else at 100 (plus the group join).
    /// The group carries allower / allowed for the "allowed ... to orgasm." prefix.
    /// True when anyone fired (Effect_OrgasmGroup narrates); false: the caller narrates the plain allow.
    bool AllowOrgasm(RE::Actor* actor, RE::Actor* allower);
    /// Scene style changed: the HUD faster/slower offset goes back to 0 (the level follows the style again).
    void ResetSpeedScale(RE::Actor* anyActorInScene);
    /// Scene style level (0 gentle, 1 normal, 2 forceful) pushed per actor by Papyrus (Scene.ApplyStyleLevel).
    /// Kept per actor so it works before BeginScene registers the scene; a scene takes its first actor's level.
    void SetStyleLevel(RE::Actor* actor, std::int32_t level);
    void ClearStyleLevel(RE::Actor* actor);

    // ---- API (Papyrus natives + C++ interface) ----
    float GetEnjoyment(RE::Actor* actor);
    void SetEnjoyment(RE::Actor* actor, float value, const std::string& source);
    void AddEnjoyment(RE::Actor* actor, float delta, const std::string& source);
    bool Arouse(RE::Actor* who, RE::Actor* target, float mult);
    bool Calm(RE::Actor* who, RE::Actor* target, float mult);
    void Edge(RE::Actor* actor, float seconds, const std::string& source);
    void SetRateModifier(RE::Actor* actor, const std::string& source, float mult);
    void ClearRateModifier(RE::Actor* actor, const std::string& source);
    void SetOrgasmBlocked(RE::Actor* actor, const std::string& source, bool blocked);
    bool IsOrgasmAllowed(RE::Actor* actor);
    void RequestOrgasm(RE::Actor* actor, bool force, const std::string& source);
    std::int32_t GetOrgasmCount(RE::Actor* actor);
    float GetSecondsSinceOrgasm(RE::Actor* actor);
    bool IsManaged(RE::Actor* actor);
    void SetRates(float passive, float aggressor, float victim);
    std::uint32_t RegisterEventCallback(SKYRIMNET_SEXLAB_API::EngineEventCallback callback);
    void UnregisterEventCallback(std::uint32_t handle);

    /// Mini-game costs `who` can pay right now (HUD greys the key otherwise).
    bool CanArouse(RE::Actor* who);
    bool CanCalm(RE::Actor* who);
    /// `who`'s magicka / stamina as 0..100 of max (HUD payer row while the player controls an NPC).
    void GetResourcePct(RE::Actor* who, float& magicka, float& stamina);

    // ---- HUD support ----
    struct ActorView
    {
        RE::FormID id = 0;
        std::string name;
        float enjoyment = 0.0f;
        bool flashing = false;
        bool dom = false;  // DOM slave: bar is DOM's arousal in steps of 100, DOM decides
        float domChance = 0.0f;  // DOM slave: 0..1 chance of DOM's full end-of-act roll (the pulse)
        float domStepChance = 0.0f;  // DOM slave: 0..1 chance the next step roll succeeds (text over the bar)
        float domArousal = 0.0f;  // DOM slave: the bar's total; the fill is its position inside the step
        std::string domLabel;  // DOM slave: the step's text on the bar
        bool denied = false;  // player's deny_orgasm (SetSceneBlocked)
        std::string strategy;  // mini-game NPC strategy label ("arouse self", "deny {target}"), "" when none
        float magicka = 0.0f;  // 0..100 % of max (calm cost)
        float stamina = 0.0f;  // 0..100 % of max (arouse cost)
    };
    /// Actors of the scene the player is in, in SexLab position order. False when none.
    bool GetPlayerScene(std::vector<ActorView>& out);
    /// Actors of the anchor actor's scene, in SexLab position order. False when none.
    bool GetActorScene(RE::Actor* anchor, std::vector<ActorView>& out);
    /// Speed levels match the scene styles: gentle, normal, forceful. The value is the passive enjoyment gain
    /// multiplier (mini-game / DOM passive rate); animation playback speed is never changed.
    inline constexpr int kSpeedLevelCount = 3;
    inline constexpr float kSpeedLevels[kSpeedLevelCount] = { 0.8f, 1.0f, 1.1f };
    inline constexpr const char* kSpeedLevelNames[kSpeedLevelCount] = { "gentle", "normal", "forceful" };
    /// Moves the player's scene one speed level up (dir > 0) or down (dir < 0), clamped to the ends.
    /// Returns the new level, -1 when the player is in no managed scene.
    int StepPlayerSceneSpeed(int dir);
    int StepSceneSpeed(RE::Actor* anchor, int dir);
    /// Current speed level (style level + HUD offset) of the player's scene, -1 when none.
    int GetPlayerSceneSpeedLevel();
    int GetSceneSpeedLevel(RE::Actor* anchor);

    // ---- HUD auto play / join key (control id take_control) ----
    /// Auto play: the engine plays the player's mini-game strategy like an NPC's (decisions included).
    /// Sticky: stays on for the player's later scenes until turned off (saved). False when the player is in
    /// no managed scene.
    bool SetAutoPlay(bool on);
    bool IsAutoPlay();
    /// The player joins this NPC's scene (Num 0 at the NPC): the HUD keys act on that scene, the player pays
    /// arouse / calm and is named in the narration, and the NPC's own strategy keeps playing. The player is not
    /// added to the animation. Ends with the scene. False when unmanaged or the player.
    bool SetPlayerDriven(RE::Actor* actor, bool on);
    /// The actor's managed scene id; false when none.
    bool SceneIdOf(RE::Actor* actor, std::int32_t& sid);
    /// The actor's managed scene generation: a new value for each new scene and each cast change (Punish panel
    /// resets its remembered part on a change). False when none.
    bool SceneGenerationOf(RE::Actor* actor, std::uint64_t& generation);

    /// Optional shell narration (Effect_Narrate): DirectNarration_Optional(event_type, ...), which falls back to
    /// RegisterEvent when the speech queue is busy (never dropped). Also in player scenes.
    void Narrate(const std::string& eventType, const std::string& msg, RE::Actor* source, RE::Actor* target);
    /// Always DirectNarration (player Force: the player's own deliberate act).
    void NarrateDirect(const std::string& msg, RE::Actor* source, RE::Actor* target);
    /// Player HUD Aid / Ask / Order / Punish: purges SkyrimNet's speech queue, then DirectNarration (no narration
    /// level or cooldown gate).
    void NarratePlayer(const std::string& msg, RE::Actor* source, RE::Actor* target);

    // ---- Co-save ----
    void Save(SKSE::SerializationInterface* intfc);
    void Load(SKSE::SerializationInterface* intfc, std::uint32_t version, std::uint32_t length);
    void Revert();
    constexpr std::uint32_t kRecord = 'ORGE';
    // 2: + per-actor dom flag. 3: + stage timers, pause, final clock; jitter, DOM step state.
    // 4: + gateDone/gateAwait per scene, rushing per actor (a mid-hold save no longer re-rolls the
    // gate on load). 5: + stage clock per scene; bonus, curve progress, strategy, target, forcer per actor.
    // 6: + stamina regen per actor. 7: + mini-game rates per scene (CalibrateMiniGame). 8: + sticky auto play
    // (after the scenes). Older still load.
    constexpr std::uint32_t kRecordVersion = 9;  // 9: strategy ids renumbered (reject / cumquick removed)

    /// The exported C++ interface (RequestOrgasmEngineAPI).
    SKYRIMNET_SEXLAB_API::IOrgasmEngineV2* GetInterface();
}
