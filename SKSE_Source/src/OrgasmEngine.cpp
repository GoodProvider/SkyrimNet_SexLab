#include "OrgasmEngine.h"

#include "Aid.h"
#include "AniDescriber.h"
#include "AnimEngineOrgasm.h"
#include "Config.h"
#include "Hud.h"
#include "NarrationQueue.h"
#include "NarrationTiming.h"
#include "StrategyDecision.h"
#include "VisibilityProbe.h"
#include "WebUI_Log.h"
#include "InjuryEngine.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <cctype>
#include <chrono>
#include <cmath>
#include <fstream>
#include <map>
#include <mutex>
#include <nlohmann/json.hpp>
#include <random>
#include <thread>
#include <unordered_map>

namespace OrgasmEngine
{
    namespace
    {
        constexpr const char* kShellScript = "SkyrimNet_SexLab_OrgasmEngine";
        constexpr auto kTickInterval = std::chrono::milliseconds(250);
        constexpr float kMaxEnjoyment = 100.0f;
        constexpr float kEdgeThreshold = 90.0f;
        constexpr double kFlashSeconds = 3.0;
        constexpr double kGateFlashInitial = 5.0;  // gate pass: flash until this, or the voice wait if one is expected
        constexpr double kFlashAfterVoice = 2.0;   // gate pass: flash this long into the voice reply
        constexpr double kMirrorInterval = 1.0;
        constexpr double kMirrorRefresh = 3.0;
        constexpr double kRollInterval = 1.0;
        constexpr double kStaleSceneSeconds = 10.0;
        constexpr double kDomSyncInterval = 1.0;
        constexpr double kDomRefresh = 2.0;
        constexpr float kFallbackRate = 0.5f;       // per second, when the scene sent no stage timers
        constexpr float kFinalShare = 0.9f;         // target: stages 1..N-1 + this x the final stage
        constexpr float kLeadInStretch = 1.5f;      // LeadIn target: all stages x this (never reaches 100)
        constexpr float kSafetyAt = 0.9f;           // safety net: this share of the final stage's timer
        constexpr float kSafetyMin = 90.0f;         // safety net: enjoyment needed to fire
        constexpr float kRushHover = 98.0f;         // gate pass: bar cap until the final stage starts
        constexpr double kGateDispatchMargin = 2.0;  // gate fires this much earlier: tick -> Papyrus -> stage hold
        constexpr float kRushFireAt = 97.0f;        // gate pass: orgasm (ForceOrgasm) at this in the final stage
        constexpr double kRushFinish = 1.0;         // gate pass: seconds to finish the climb in the final stage
        constexpr float kDomStep = 10.0f;           // DOM slave: progress points per arousal push
        constexpr float kDomStepShare = 0.1f;       // DOM slave: step roll share of one full DOM roll
        constexpr float kRegenFloor = -10.0f;       // Sex is hard work: regen floor; a non-victim here ends the scene
        constexpr double kUntimedGrace = 10.0;      // NPC steps start this long after BeginScene without timers
        // No tick work (gain, orgasm tests, gate) this long after a fresh BeginScene: Papyrus sends SetDomSlave /
        // SetSceneBlocked about 0.1 s after it, and a seed at 100 fired the DOM slave before (2026-12-06 log).
        constexpr double kStartGrace = 1.0;
        constexpr double kPressTick = 1.0;          // NPC strategy: seconds between bursts of presses
        constexpr int kPressMin = 5;                // NPC strategy: presses per burst, random kPressMin..kPressMax
        constexpr int kPressMax = 10;
        constexpr double kPressGap = 0.1;           // NPC strategy: seconds between presses of a burst
        constexpr double kRestSecs = 2.0;           // NPC strategy: rest after running out of stamina / magicka
        constexpr double kStageBackMinSecs = 3.0;   // stage by enjoyment: time on a stage before it may move back
        constexpr double kStageStepMinSecs = 4.0;   // stage by enjoyment: time on a stage before the next step forward
        constexpr double kStageClipMaxSecs = 60.0;  // cap on a stage's clip length (a bad HKX parse)
        // DOM slave stages (StageFollowPrimary). Handler_DOM.DomLevel is arousal x 0.24 below DOM arousal 100, so the
        // impossible stages span level 0..25; at DOM arousal 100 she can become aroused, and once aroused the same
        // StepRoll may melt her, so the second-to-last stage starts kDomLeadSteps passive arousals before 100.
        constexpr float kDomCanArouse = 25.0f;           // DomLevel at DOM arousal 100
        constexpr float kDomArousalCanArouse = 100.0f;   // DOM arousal_factor where she can become aroused
        constexpr float kDomLeadSteps = 2.0f;            // passive arousals of lead before kDomArousalCanArouse
        constexpr double kOrgasmHoldSpeechGrace = 4.0;  // orgasm hold: DN send + slack on top of the speech estimate
        constexpr double kStageMoveResend = 3.0;    // stage by enjoyment: re-send a move SetStage has not confirmed

        struct Settings
        {
            bool miniGame = false;
            // sexlab.enjoyment.engine_disabled: SexLab owns enjoyment and orgasms; the engine reads SexLab's
            // value (Effect_Mirror pull), records SexLab's orgasms and fires only forced requests.
            bool engineOff = false;
            // Role multipliers on the scene's timed base rate.
            float passiveRate = 0.4f;
            float aggressorRate = 0.45f;
            float victimRate = 0.3f;
            float jitterMin = 0.95f;
            float jitterMax = 1.1f;
            float domArousalScale = 0.2f;        // DOM amount per progress point (MOD_Daring)
            float domArousalScalePlayer = 0.2f;  // player scenes: extra per point (MOD_Naivety)
            float arouseAmount = 2.4f;
            float calmAmount = 3.2f;
            float staminaCost = 8.0f;
            float magickaCost = 8.0f;
            float edgeSeconds = 4.0f;
            float randomBonus = 10.0f;
            float seedMax = 25.0f;  // BeginScene: cap on the SexLab starting enjoyment (arousal-derived)
            float groupJoin = 85.0f;      // someone orgasmed: others at this enjoyment or more join outright
            float groupJoinFinal = 90.0f;  // gate pass: others at this enjoyment or more rush with the passers
            float stageSpike = 5.0f;  // enjoyment added on each stage advance
            bool gate = true;         // orgasm roll just before the final stage
            float gateLeadDefault = 5.0f;  // DN -> speech seconds until NarrationTiming has samples
            float gateVoiceMax = 20.0f;    // gate pass: longest the bar flashes while waiting for the voice
            // SexLab bonus (skill, Lewd/Pure, victim/aggressor, relationship rank): see ComputeBonus.
            float bonusScale = 0.5f;
            float bonusClamp = 0.75f;
            float miniGameBonusMult = 1.0f;  // Mini-game: passive gain x (1 + this x bonus)
            float npcStepMin = 4.0f;         // Mini-game: enjoyment per NPC step, random in [min, max]
            float npcStepMax = 8.0f;         // (timed scenes: only the spread around the calibrated step)
            float mutualTarget = 87.0f;      // Mini-game: all on Mutual reach this at the end of stage N-1
            float passiveShare = 0.3f;       // Mini-game: share of that budget from passive gain (rest: steps)
            bool enjoymentBudget = true;     // Mini-game: strategy presses may spend enjoyment% of max stamina / magicka
            bool stageAdvancePrimaryEnjoyment = true;  // stages follow the primary's enjoyment, not their timers
            float stagePunishAfter = 15.0f;  // stage by enjoyment: stuck this long, the primary punishes (0 = never)
            float stageHoldMax = 60.0f;      // stage by enjoyment: stuck this long (or its timer), it advances (0 = never)
            float stallEndAfter = 30.0f;     // stage by enjoyment, NPC-only: no enjoyment increase this long, scene ends (0 = never)
            float afterglowSeconds = 10.0f;  // last stage: the afterglow bar drains 100 -> 0 in this many seconds
            Strategy defaultNormal = Strategy::kMutual;
            Strategy defaultAggressor = Strategy::kSelfish;
            Strategy defaultVictim = Strategy::kPassive;
            bool decisionStrategy = true;  // the decision model picks NPC strategies (StrategyDecision)
            bool npcMiniGame = true;       // NPC minigame actions master (sexlab.npc_minigame.enabled); off: Arouse all
            bool stagePunish = false;      // stuck-stage punish (sexlab.npc_minigame.stage_punish)
            float decisionMinConfidence = 0.6f;  // a strategy change needs at least this answer confidence
            float orderBreakConfidence = 0.9f;   // leaving a standing order needs at least this (0 = no standing orders)
            std::int32_t maxSerialPunishRejects = 3;  // after N-1 refused punishments, the Nth forces a switch (0 = never)
            // Sex is hard work: stamina regen (share of the actor's default) decays while animating.
            // Disabled for now: the sexlab.stamina.* settings were removed (0.35.2); code kept for later.
            bool staminaFatigue = false;
            float regenAtTarget = 45.0f;    // timed scenes: regen left at the scene's orgasm point (targetSecs)
            float regenDecay = 40.0f;       // untimed scenes: regen points lost per minute of animation
            float regenOrgasmCost = 10.0f;  // regen points lost per orgasm
        };

        // A reason the actor can be punished for this scene: a request it refused (type "refused_strategy"), or one
        // another mod supplied (type "external", e.g. SkyrimNet_DOM). Not saved.
        struct PunishRecord
        {
            RE::FormID by = 0;        // order_actor: who asked / ordered
            RE::FormID target = 0;    // target_actor: who refused (the list's owner)
            std::string reason;       // reason_narration: after "because" ("Nina refused Bob's order to ...")
            std::string strategyKey;  // the refused request's key ("arouse_p1"); "" for a custom / external reason
            std::string request;      // the request's order text ("be passive and let things happen")
            std::string type = "refused_strategy";
        };
        constexpr std::size_t kPunishKept = 8;

        struct ActorState
        {
            RE::FormID id = 0;
            std::int32_t sid = 0;
            float enjoyment = 0.0f;
            double lastOrgasm = -1.0;
            double edgeUntil = 0.0;
            std::int32_t orgasmCount = 0;
            Role role = Role::kNormal;
            std::int32_t skill = 0;
            std::int32_t lewd = 0;
            bool sceneBlocked = false;
            bool orgasmExpected = true;  // position's orgasm_expected; false: no passive gain
            float stallMark = 0.0f;      // StallCheck: highest enjoyment since the last orgasm in the scene. Not saved.
            std::map<std::string, bool> blocks;
            std::map<std::string, float> rateMods;
            bool pending = false;
            bool pendingForce = false;
            std::string pendingSource;
            std::int32_t lastMirrored = -1000;
            double lastMirrorAt = 0.0;
            double lastRollAt = 0.0;
            double flashUntil = 0.0;
            bool deniedSent = false;
            float cooldown = 10.0f;
            std::int32_t ownOrgasmsInFlight = 0;  // fired by us, SexLabOrgasm not seen yet
            float jitter = 1.0f;                  // per-actor rate factor, rolled at BeginScene
            double lastCalmAt = -1.0;
            // Mini-game plays (NotePlay, the player's and NPC presses): when this actor last aroused / calmed itself
            // or another actor, and whom. GetMiniGameSummary turns the latest into the silence nudge's text. Not saved.
            double playArouseSelfAt = -1.0;
            double playCalmSelfAt = -1.0;
            double playArouseOtherAt = -1.0;
            double playCalmOtherAt = -1.0;
            RE::FormID playArouseOther = 0;
            RE::FormID playCalmOther = 0;
            // Failed the early final roll (lead reached the target in the second-to-last stage): no more
            // orgasms this pass through the last two stages, except a forced request. Not saved.
            bool finalRollFailed = false;
            // Gate pass: narration already sent; the bar climbs at rushRate and the orgasm fires (no DN)
            // at kRushFireAt in the final stage. Not saved.
            bool rushing = false;
            float rushRate = 0.0f;
            // DOM slave: passive gain is progress pushed to DOM in steps; enjoyment is the level from DOM's
            // real state (SetDomMeter, Handler_DOM.DomLevel).
            bool dom = false;
            float domChance = 0.0f;  // chance DOM's full end-of-act roll succeeds (SetDomMeter); not saved
            std::string domName;  // SetDomBreakdown; not saved
            std::vector<DomRow> domRows;  // upper-right DOM enjoyment list; not saved
            float domDelta = 0.0f;  // mini-game arouse / calm, pushed as before
            float domShare = 0.0f;  // step-roll share from Arouse
            float domProgress = 0.0f;
            float domArousal = 0.0f;  // HUD bar total, DOM's arousal_factor (SetDomStep); not saved
            float domStepChance = 0.0f;  // chance the next step roll succeeds, the HUD's % (SetDomStep); not saved
            std::string domLabel;     // HUD bar text (SetDomStep); not saved
            // DOM arousal one passive step adds, measured from a pure passive sync (steps, no mini-game delta) and the
            // SetDomStep that follows it; 0 until measured. StageFollowPrimary's lead into the second-to-last stage.
            float domPassiveGain = 0.0f;
            float domArousalBeforeSync = 0.0f;
            int domPassiveSteps = 0;  // > 0: a pure passive sync is out, waiting on its SetDomStep
            float domStepAcc = 0.0f;
            bool domPrepaid = false;  // DOM's own recurring adds cancelled for this scene
            double lastDomSyncAt = 0.0;
            bool domSyncNow = false;
            // SexLab's starting-enjoyment terms as one factor, about -bonusClamp..+bonusClamp (ComputeBonus).
            float bonus = 0.0f;
            // Together: scene progress (0..1) already credited by the curve.
            float curveP = 0.0f;
            // Mini-game NPC strategy.
            Strategy strategy = Strategy::kPassive;
            RE::FormID strategyTarget = 0;
            // The last default DefaultStrategy gave (strategy + target): still on it means a re-default may move
            // the actor when the scene's orgasm expectations change. Not saved.
            Strategy lastDefault = Strategy::kPassive;
            RE::FormID lastDefaultTarget = 0;
            double nextStepAt = 0.0;
            int pressesLeft = 0;       // presses still queued in the current burst
            double nextPressAt = 0.0;  // when the next queued press fires
            float pressAmount = 0.0f;  // size of each press of the current burst
            bool budgetHeld = false;   // last press was held by the enjoyment budget (logs once per hold); not saved
            float regen = 100.0f;  // stamina regen, percent of the actor's default (staminaFatigue)
            // HUD take-control key. autoPlay (player): the engine plays the player's strategy like an NPC's.
            // playerDriven (NPC): the player joins this NPC's scene through the HUD (acting as themselves, named in
            // the narration, paying arouse / calm); the NPC's strategy keeps playing. Not saved.
            bool autoPlay = false;
            bool playerDriven = false;
            std::vector<PunishRecord> reasons;  // punishment reasons held (last kPunishKept), oldest first
            std::string reasonPicker;           // SetReasonPicker: mod event the Punish panel's reason button sends
            std::int32_t punishRejects = 0;     // punishments refused in a row (LLM answers only). Not saved.
            // Standing order: the order / request the actor agreed to (FinishRequest, GiveInLocked). Valid while
            // CurrentRequestKey still equals standingKey; a decision leaving it needs orderBreakConfidence. Not saved.
            std::string standingKey;
            RE::FormID standingBy = 0;
            std::string standingText;
            bool standingOrder = false;
            // This scene is the actor's first vaginal / anal (SetFirstTimes, Lover's Ledger). Sticky for the
            // scene. Not saved.
            bool firstVaginal = false;
            bool firstAnal = false;
            // Healed (ClearFirstTime): a later SetFirstTimes this scene (a new animation) does not set it again.
            bool firstVaginalHealed = false;
            bool firstAnalHealed = false;
            // Last stage (StartAfterglow): orgasmed in or into the last stage, so the bar keeps its value and drains
            // at the fixed afterglow rate (sexlab.ending.afterglow_seconds per 100) instead of dropping at once. No
            // gain, steps or orgasm test meanwhile; ClearAfterglow sets it to 0 on leaving the last stage, except Num 4
            // (LeaveLastStage), which sets afterglowFree: the drain goes on outside the last stage, the stages follow
            // it down, and the afterglow ends at 0. Not saved.
            bool afterglow = false;
            bool afterglowFree = false;
            float afterglowFrom = 0.0f;
            // Orgasm hold (StartOrgasmHold): NarrationTiming::SpeakerMark() at the orgasm (-1: none) and when it
            // began. At 0 the afterglowFree drain still waits for the orgasm narration's speech. Not saved.
            std::int64_t holdMark = -1;
            double holdSince = 0.0;
            // SexLab gender (SetStageInputs: 0 male, 1 female, 2 male creature, 3 female creature). BeginScene seeds
            // it from the base sex (game thread) so PrimaryOf never reads the actor and stays tasklet-safe;
            // SetStageInputs then overwrites it. Not saved.
            std::int32_t stageGender = -1;
        };

        struct SceneState
        {
            std::int32_t sid = 0;
            std::vector<RE::FormID> actors;
            bool hasPlayer = false;
            std::int32_t stage = 1;
            std::int32_t stageCount = 0;
            bool finalDone = false;
            std::int32_t styleLevel = 1;  // scene style (SetStyleLevel): 0 gentle, 1 normal, 2 forceful
            std::int32_t levelOffset = 0;  // HUD faster/slower steps on top of the style
            double staleSince = 0.0;
            // Stage timers (SexLab's GetTimer rule) from SetStageTimers.
            std::vector<float> stageSecs;
            // Clip length per stage (AniDescriber::StageClipSeconds, index 0 = stage 1): stage by enjoyment steps
            // forward only after the stage's clip played once (2026-12-12).
            std::vector<float> stageClipSecs;
            float targetSecs = 0.0f;
            float baseRate = 0.0f;  // 0: no timers, kFallbackRate
            bool leadIn = false;
            bool paused = false;
            bool cleaning = false;  // Scene.Clean_Begin .. Clean_Clear: HUD "cleaning" label
            bool preparing = false;  // the same for a prepare: HUD "preparing" label
            std::string intent;      // Scene.intent (Engine_PushIntent): the HUD stage row's label (2026-11-18)
            double finalStageAt = 0.0;  // Now() (unpaused clock) on entering the final stage
            double finalElapsed = 0.0;  // animating, unpaused seconds in the final stage
            bool staged = false;        // SetStage seen once (no spike for the first stage)
            bool gateDone = false;      // gate rolled for this pass through the last two stages
            double penultElapsed = 0.0;  // animating, unpaused seconds in the second-to-last stage
            // Victim hold (VictimHoldScene): the Scene's cap ran out (VictimHoldExpired), so the gate runs as
            // the timer would have. Not saved; cleared with gateDone.
            bool victimHoldExpired = false;
            // Scene ending lead and orgasm target (SetEndingTarget; 0 = off). Not saved: the Scene re-sends
            // it on every BeginScene.
            RE::FormID endingLead = 0;
            std::int32_t endingTarget = 0;
            // Legacy: the gate used to hold the second-to-last stage for its voice. Never set now; kept in
            // the co-save format, and a save made mid-hold still has it until the final stage.
            bool gateAwait = false;
            // Gate pass: the passers' bars flash until kFlashAfterVoice into the voice reply. One of this
            // scene's actors starting to speak after the narration (StartedSince(flashVoiceMark, actors))
            // ends the wait; another scene's reply must not (2026-10-08). Not saved.
            std::vector<RE::FormID> flashVoiceActors;
            bool flashVoiceAwait = false;  // GateNarrationSent seen: a voice is expected
            std::uint64_t flashVoiceMark = 0;
            double flashVoiceUntil = 0.0;  // give up on the voice at this time
            // Together: animating, unpaused seconds in the current stage (progress clock).
            double stageElapsed = 0.0;
            bool exhaustedSent = false;  // a non-victim gave out (regen at kRegenFloor): scene end sent
            float regenRate = 0.0f;      // regen points lost per second (ApplyStageTimers); 0: regenDecay. Not saved.
            double beganAt = 0.0;        // Now() at the first BeginScene (untimed NPC step grace). Not saved.
            bool startGraceLogged = false;  // kStartGrace held someone at orgasm level (log once). Not saved.
            // Strategy decisions (StrategyDecision): generation changes with the roster, so a late answer for
            // an older roster (or a reused sid) is dropped. decisionsStarted: scene-start decisions sent.
            std::uint64_t generation = 0;
            bool decisionsStarted = false;
            bool anyExpected = true;     // last tick: some actor expects orgasm (else Non-sexual defaults)
            RE::FormID soleExpected = 0; // last tick: SoleExpected (one-orgasm defaults)
            bool lastCleaning = false;   // last tick: cleaning (Passive defaults)
            bool lastPreparing = false;  // last tick: preparing (receiver Arouse self, giver Focused on them)
            // Mini-game rates (CalibrateMiniGame), per actor per second. Set once from the first main
            // animation's timers and never changed; a LeadIn sets them provisionally (calibrated false).
            bool ratesKnown = false;  // SetStageTimers seen (timed or not): NPC steps may start
            bool mgRates = false;     // mgPassiveRate / mgStepRate valid (else fallback rate, fixed steps)
            bool calibrated = false;
            float mgPassiveRate = 0.0f;
            float mgStepRate = 0.0f;
            // Current animation's acts (SetSceneActs: start and animation change). Not saved.
            bool actVaginal = false;
            bool actAnal = false;
            bool actOral = false;
            // Stage by enjoyment (StageAdvancePrimaryEnjoyment). Not saved: the Scene re-sends its inputs after a load
            // (Victim_Poll, StageStart) and its manual takeover with them.
            bool stageInputsKnown = false;     // SetStageInputs seen; the mode waits for it
            bool stageFemdom = false;          // the animation has the femdom tag
            std::string stageRegistry;         // animation of the last SetStageInputs: a change resets the fields below
            bool stageEnjoymentOff = false;    // moved by hand or Num 5: timers until Num 5 or a new animation
            bool primaryFinished = false;      // the primary orgasmed: no moves until a step back off the final stage
            // Victim scene: the ending lead reached the target and the Scene shows the end list on this stage
            // (SetEndHold). No moves, gate or stall end until the list closes or a new animation starts.
            bool endHold = false;
            // Last stage (InLastStage): animating, unpaused seconds since it began. Not saved.
            bool inLastStage = false;
            double lastStageElapsed = 0.0;
            double lastSummaryAt = -1.0;       // GetMiniGameSummary: plays after this go in the next summary
            // The player's arouse / calm presses on this scene since the last GetMiniGameSummary, as an actor in it or
            // joined to it (Num 0 at an NPC scene). Cleared by each summary. Not saved.
            int playerArouseSelf = 0;
            int playerCalmSelf = 0;
            std::map<RE::FormID, int> playerArouseOthers;
            std::map<RE::FormID, int> playerCalmOthers;
            RE::FormID stagePrimaryLast = 0;   // for the log
            std::int32_t stageFloor = 0;       // stage's own timer moved past the primary's band: no move back below it
            bool stageSnap = false;            // Num 5 back to enjoyment: go to the primary's band with no back wait
            std::int32_t spikedThrough = 0;    // stage_spike paid up to this stage, so a re-advance pays nothing
            std::int32_t stageMoveTarget = 0;  // move sent, SetStage has not confirmed it yet
            double stageMoveAt = 0.0;          // when it was sent
            bool stagePunished = false;        // the primary punished on this stage entry
            bool stageFinalSent = false;       // Together, gate off: the primary at kRushHover asked for the final stage
            double animElapsed = 0.0;          // Together: animating, unpaused seconds in this animation
            // StallCheck. Not saved: the clock starts over after a load.
            double stallRiseAt = 0.0;          // last new high in anyone's enjoyment, or the clock's last frozen tick
            std::int32_t stallOrgasms = 0;     // orgasm total at the last check: a change resets the marks
            double stallEndSentAt = 0.0;       // scene end sent; sent again in case the thread wasn't animating
        };

        // Work collected under the lock, run after it is released (Papyrus dispatch / events / HUD).
        // One orgasm moment in a scene: everyone who fired together, narrated as one message.
        struct OrgasmGroupFx
        {
            std::vector<RE::FormID> actors;
            std::vector<std::int32_t> forced;  // per actor: 1 = forced by the player (WebUI)
            bool individual = false;           // false: only safety-net / external joins (stash + window)
            std::string source;
            RE::FormID allower = 0;  // AllowOrgasm: "<allower> allowed <allowed> to orgasm."
            RE::FormID allowed = 0;
            std::string extras;  // unused (arouse / calm now short-lived events); kept for the Papyrus signature
        };
        struct MirrorFx
        {
            RE::FormID actor;
            std::int32_t value;
        };
        struct NarrateFx
        {
            std::string eventType;
            std::string msg;
            RE::FormID source;
            RE::FormID target;
        };
        struct EventFx
        {
            SKYRIMNET_SEXLAB_API::EngineEventType type;
            RE::FormID target;
            RE::FormID source;
            std::string sourceId;
            float value;
            std::int32_t count;
        };
        struct DomSyncFx
        {
            RE::FormID actor;
            float miniDelta;  // mini-game arouse / calm
            float daring;     // IncreaseArousal amount, MOD_Daring
            float naivety;    // IncreaseArousal amount, MOD_Naivety (player scenes)
            float share;      // > 0: step roll with this share of a full DOM roll
            bool prepay;      // first sync of the scene: cancel DOM's own recurring adds
            bool hasPlayer;
        };
        // Gate passed: the Scene narrates these actors now (one DN) and holds the stage until the voice.
        struct GatePassFx
        {
            std::vector<RE::FormID> actors;
            bool holdStage;  // still in the second-to-last stage
            std::int32_t sid;  // the scene evaluated: Papyrus resolves it by sid, not by actor
        };
        // Strategy change: narrate: optional narration of msg; else (decision-made)
        // a short-term event with observed, how the change looks to others.
        struct StrategyFx
        {
            RE::FormID actor;
            RE::FormID target;
            std::string msg;
            std::string observed;
            bool narrate;
        };
        // Stage by enjoyment: move the actor's scene to this stage.
        struct StageMoveFx
        {
            RE::FormID actor;
            std::int32_t stage;
            std::int32_t sid;  // the scene evaluated (see AdvanceFx)
        };
        // Push the scene to its final stage. sid is the scene the engine evaluated: an actor caught in two SexLab
        // threads (2026-11-11 log: a DOM slave's solo thread lost SexLabAnimatingFaction, so a new scene took her too)
        // has one ActorState, and resolving by actor sent scene 0's primary finish to scene 1.
        struct AdvanceFx
        {
            RE::FormID actor;
            std::int32_t sid;
        };
        // Stage by enjoyment: the primary is stuck on a stage and punishes (PunishNarrated, outside the lock).
        struct StagePunishFx
        {
            RE::FormID punisher;
            RE::FormID target;
            std::string method;
            std::string reason;
        };
        struct Effects
        {
            std::vector<OrgasmGroupFx> orgasms;
            std::vector<MirrorFx> mirrors;
            std::vector<NarrateFx> narrations;
            std::vector<EventFx> events;
            std::vector<DomSyncFx> domSyncs;
            std::vector<GatePassFx> gatePasses;
            std::vector<AdvanceFx> advances;  // voice started after a gate pass: push the scene to its final stage
            std::vector<StrategyFx> strategies;
            std::vector<std::vector<RE::FormID>> exhausted;  // per scene: non-victims too tired to continue
            std::vector<std::pair<RE::FormID, std::string>> directs;  // DirectNarration: fatigue stages
            std::vector<std::int32_t> decisionScenes;  // scenes ready for NPC steps: scene-start decisions
            std::vector<StageMoveFx> stageMoves;
            std::vector<StagePunishFx> stagePunishes;
            std::vector<RE::FormID> stallEnds;  // no enjoyment increase in an NPC-only scene: end this actor's scene
            bool empty() const
            {
                return orgasms.empty() && mirrors.empty() && narrations.empty() && events.empty() &&
                       domSyncs.empty() && gatePasses.empty() && advances.empty() && strategies.empty() &&
                       exhausted.empty() && directs.empty() && decisionScenes.empty() && stageMoves.empty() &&
                       stagePunishes.empty() && stallEnds.empty();
            }
        };

        std::recursive_mutex g_lock;
        Settings g_settings;
        bool g_ratesOverridden = false;
        std::unordered_map<RE::FormID, ActorState> g_actors;
        std::map<std::int32_t, SceneState> g_scenes;
        // Scene style level per actor (Scene.ApplyStyleLevel). Set before BeginScene registers the scene.
        std::unordered_map<RE::FormID, std::int32_t> g_styleLevels;
        std::map<std::uint32_t, SKYRIMNET_SEXLAB_API::EngineEventCallback> g_callbacks;
        std::uint32_t g_nextCallback = 1;
        double g_lastTick = 0.0;
        std::mt19937 g_rng{ std::random_device{}() };
        RE::TESFaction* g_animatingFaction = nullptr;
        // Auto play stays on for the player's later scenes until the take-control key turns it off (co-save v8).
        bool g_autoPlaySticky = false;

        // Wall clock: only the source of Tick's delta.
        double GameNow()
        {
            using namespace std::chrono;
            static const auto start = steady_clock::now();
            return duration<double>(steady_clock::now() - start).count();
        }

        // Engine clock: unpaused seconds, advanced only by Tick. Frozen while the game or the WebUI is paused,
        // so gain, cooldowns, edging and narration windows all run on unpaused game time. Starts high so
        // timestamps rebuilt from saved "seconds since" stay positive (negative = never).
        std::atomic<double> g_gameClock{ 100000.0 };

        double Now()
        {
            return g_gameClock.load();
        }

        RE::Actor* ActorFor(RE::FormID id)
        {
            return id ? RE::TESForm::LookupByID<RE::Actor>(id) : nullptr;
        }

        std::string NameOf(RE::Actor* actor)
        {
            if (!actor) {
                return "";
            }
            const char* name = actor->GetDisplayFullName();
            return name ? name : "";
        }

        bool IsPlayer(RE::Actor* actor)
        {
            return actor && actor == RE::PlayerCharacter::GetSingleton();
        }

        bool IsPlayerFormId(RE::FormID id)
        {
            if (id == 0x14)
                return true;
            const auto* player = RE::PlayerCharacter::GetSingleton();
            return player && player->GetFormID() == id;
        }

        bool IsFemale(RE::Actor* actor)
        {
            const auto* base = actor ? actor->GetActorBase() : nullptr;
            return base && base->GetSex() == RE::SEX::kFemale;
        }

        std::string Reflexive(RE::Actor* actor)
        {
            return IsFemale(actor) ? "herself" : "himself";
        }

        std::string Possessive(RE::Actor* actor)
        {
            return IsFemale(actor) ? "her" : "his";
        }

        float OrgasmCooldown(RE::Actor* actor)
        {
            // SexLab's rule: (IsMale + IsCreature + 1) x 10 s.
            float seconds = 10.0f;
            if (!actor) {
                return seconds;
            }
            if (const auto* base = actor->GetActorBase(); base && base->GetSex() == RE::SEX::kMale) {
                seconds += 10.0f;
            }
            if (!actor->HasKeywordString("ActorTypeNPC")) {
                seconds += 10.0f;
            }
            return seconds;
        }

        ActorState* Find(RE::Actor* actor)
        {
            if (!actor) {
                return nullptr;
            }
            const auto it = g_actors.find(actor->GetFormID());
            return it != g_actors.end() ? &it->second : nullptr;
        }

        // Style level + HUD offset, clamped to the speed levels.
        std::int32_t EffectiveLevel(const SceneState& sc)
        {
            return std::clamp(sc.styleLevel + sc.levelOffset, 0, kSpeedLevelCount - 1);
        }

        SceneState* SceneOf(const ActorState& st)
        {
            const auto it = g_scenes.find(st.sid);
            return it != g_scenes.end() ? &it->second : nullptr;
        }

        // The engine plays this actor's mini-game strategy: every NPC (also one the player took control of: the
        // player only joins that scene through the HUD), the player only in auto play.
        bool AiDriven(const ActorState& st)
        {
            return IsPlayerFormId(st.id) ? st.autoPlay : true;
        }

        // Caller holds g_lock. Mini-game scene the engine plays alone: every non-DOM actor is AiDriven (no
        // one under the player's hand). Such a scene keeps the ending gate: its last orgasm lands at the end
        // of the second-to-last stage.
        bool SceneAiDriven(const SceneState& sc)
        {
            bool any = false;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at == g_actors.end() || at->second.dom) {
                    continue;
                }
                if (!AiDriven(at->second)) {
                    return false;
                }
                any = true;
            }
            return any;
        }

        // Caller holds g_lock. The actor whose enjoyment drives the stage: expected to orgasm. Male first, then female
        // (creatures by sex); a femdom animation puts females first. Within each, positions 1, 2, 3, ..., then 0. A DOM
        // slave comes after everyone else: its enjoyment is its DOM level (SetDomMeter), so the stages show how close
        // it really is. The victim role does not change it: the primary aligns the animation with an actor's
        // enjoyment. 0: nobody eligible, so the stages keep their timers. sc.actors is in position order (BeginScene).
        RE::FormID PrimaryOf(const SceneState& sc)
        {
            const auto n = static_cast<std::int32_t>(sc.actors.size());
            RE::FormID best = 0;
            std::int32_t bestRank = 4 * n;
            for (std::int32_t i = 0; i < n; ++i) {
                const RE::FormID id = sc.actors[static_cast<std::size_t>(i)];
                const auto at = g_actors.find(id);
                if (at == g_actors.end() || !at->second.orgasmExpected) {
                    continue;
                }
                // Cached only (BeginScene seeds it): no game-object read, so tasklet natives can reach here.
                const bool female = at->second.stageGender % 2 == 1;
                const bool later = sc.stageFemdom ? !female : female;
                const std::int32_t rank = (at->second.dom ? 2 * n : 0) + (later ? n : 0) + (i == 0 ? n - 1 : i - 1);
                if (rank < bestRank) {
                    bestRank = rank;
                    best = id;
                }
            }
            return best;
        }

        // Caller holds g_lock. The scene can follow the primary's enjoyment, whether or not the player turned it off.
        bool StageAdvanceEligible(const SceneState& sc)
        {
            return g_settings.stageAdvancePrimaryEnjoyment && !g_settings.engineOff && sc.stageInputsKnown &&
                   !sc.leadIn && sc.stageCount >= 2 && PrimaryOf(sc) != 0;
        }

        // Caller holds g_lock. Stages follow the primary's enjoyment instead of their timers. Timers are not
        // required: SexLab's are empty until the first StageStart, and that stage must hold too.
        bool StageAdvancePrimaryEnjoyment(const SceneState& sc)
        {
            return !sc.stageEnjoymentOff && StageAdvanceEligible(sc);
        }

        // Caller holds g_lock. Num 5 can offer enjoyment: a stage is left for it to move.
        bool CanStageAdvance(const SceneState& sc)
        {
            return StageAdvanceEligible(sc) && !sc.primaryFinished && !sc.endHold && sc.stage < sc.stageCount;
        }

        // Caller holds g_lock. A victim and an aggressor expected to orgasm (not a DOM slave). Stage by enjoyment:
        // the stages still follow the primary (the animation says who is aroused), but the scene ends on the
        // ending lead's target (the Scene's end list), so the primary's orgasm does not finish it.
        bool VictimScene(const SceneState& sc)
        {
            bool victim = false;
            bool aggressor = false;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at == g_actors.end()) {
                    continue;
                }
                const ActorState& st = at->second;
                if (st.role == Role::kVictim) {
                    victim = true;
                } else if (st.role == Role::kAggressor && !st.dom && st.orgasmExpected) {
                    aggressor = true;
                }
            }
            return victim && aggressor;
        }

        // Caller holds g_lock. The last stage: a victim scene's end state (endHold, on its own stage), or the final
        // stage after the primary's orgasm. The animation holds there until the end list is picked, Num 4 leaves it,
        // or its timer runs out.
        bool InLastStage(const SceneState& sc)
        {
            return sc.endHold || (sc.primaryFinished && sc.stageCount > 0 && sc.stage >= sc.stageCount);
        }

        // Caller holds g_lock. Afterglow drain in enjoyment points per second: one fixed rate for every scene.
        float AfterglowRate()
        {
            return kMaxEnjoyment / std::max(1.0f, g_settings.afterglowSeconds);
        }

        // Caller holds g_lock. The last stage's length from now: seconds until every afterglow actor's bar reaches 0
        // at the fixed rate (0 when nobody is draining). Num 5's pause does not stop the drain. Counts an orgasm hold's
        // drain (afterglowFree) too: an actor that orgasmed just before the primary's finish drains into the last
        // stage, and the end waits for that bar as well (2026-11-07 log: Coralyn fired one entry before Bob's group
        // join). Num 4's drain is outside the last stage, where this is not read.
        float AfterglowRemaining(const SceneState& sc)
        {
            float top = 0.0f;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at != g_actors.end() && at->second.afterglow) {
                    top = std::max(top, at->second.enjoyment);
                }
            }
            return top / AfterglowRate();
        }

        // Caller holds g_lock. Leaving the last stage (any route but Num 4): whoever orgasmed in it goes to 0 at once.
        // Num 4's free drain (afterglowFree) keeps going unless all (a new animation).
        void ClearAfterglow(SceneState& sc, bool all = false)
        {
            bool cleared = false;
            for (const auto id : sc.actors) {
                auto at = g_actors.find(id);
                if (at == g_actors.end() || !at->second.afterglow || (at->second.afterglowFree && !all)) {
                    continue;
                }
                ActorState& st = at->second;
                st.afterglow = false;
                st.afterglowFree = false;
                st.afterglowFrom = 0.0f;
                st.holdMark = -1;
                st.enjoyment = 0.0f;
                st.stallMark = 0.0f;      // StallCheck: a new high counts from 0 again
                st.lastMirrored = -1000;  // mirror the 0 on the next tick
                webui_log::info("OrgasmEngine: {:#x} left the last stage, enjoyment 0", id);
                cleared = true;
            }
            // A continue after the orgasm (2026-12-12 log): the old high (97) stayed and the stall check ended the
            // new animation after 30 s. Restart the stall count with the reset.
            if (cleared) {
                sc.stallRiseAt = Now();
            }
            sc.inLastStage = false;
            sc.lastStageElapsed = 0.0;
        }

        // Caller holds g_lock. Mini-game scene with a victim and an aggressor expected to orgasm (timed, no
        // LeadIn): the second-to-last stage waits for an aggressor's orgasm (the Scene holds it), which runs
        // the orgasm check for everyone and goes to the final stage. aiGate: it triggers the gate.
        // StageAdvancePrimaryEnjoyment replaces this wait.
        bool VictimHoldScene(const SceneState& sc)
        {
            if (!g_settings.miniGame || g_settings.engineOff || sc.leadIn || StageAdvancePrimaryEnjoyment(sc)) {
                return false;
            }
            if (sc.baseRate <= 0.0f || sc.stageSecs.size() < 2 || sc.stageCount < 2) {
                return false;
            }
            bool victim = false;
            bool aggressor = false;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at == g_actors.end()) {
                    continue;
                }
                const ActorState& st = at->second;
                if (st.role == Role::kVictim) {
                    victim = true;
                } else if (st.role == Role::kAggressor && !st.dom && st.orgasmExpected) {
                    aggressor = true;
                }
            }
            return victim && aggressor;
        }

        // Target = stages 1..N-1 + kFinalShare x the final stage (LeadIn: all x kLeadInStretch);
        // baseRate reaches 100 at the target. Fixed per animation.
        void ApplyStageTimers(SceneState& sc, const std::vector<float>& stageSecs, bool leadIn)
        {
            float total = 0.0f;
            float target = 0.0f;
            for (std::size_t i = 0; i < stageSecs.size(); ++i) {
                const float secs = std::max(0.0f, stageSecs[i]);
                total += secs;
                target += i + 1 < stageSecs.size() ? secs : kFinalShare * secs;
            }
            if (leadIn) {
                target = total * kLeadInStretch;
            }
            sc.stageSecs = stageSecs;
            sc.leadIn = leadIn;
            sc.targetSecs = target;
            sc.baseRate = target > 0.0f ? kMaxEnjoyment / target : 0.0f;
            // Sex is hard work: regen reaches regenAtTarget at the orgasm point; the orgasm cost makes it tired.
            sc.regenRate = target > 0.0f ? (100.0f - g_settings.regenAtTarget) / target : 0.0f;
        }

        // Caller holds g_lock. Mini-game rates from the timers: with every NPC on Mutual, each actor reaches
        // mutualTarget at the end of the second-to-last stage, counting the stage spikes on the way (stages
        // 2..N-1). Fixed per scene: the first main animation sets them, later ones keep them, so extra time
        // (pause, a stage back, long narration) adds enjoyment. LeadIn: provisional, all stages x
        // kLeadInStretch and no spikes, until a main animation calibrates. No timers: no rates.
        void CalibrateMiniGame(SceneState& sc)
        {
            if (sc.calibrated || sc.stageSecs.empty()) {
                return;
            }
            const std::size_t n = sc.stageSecs.size();
            const std::size_t upto = sc.leadIn ? n : std::max<std::size_t>(1, n - 1);
            float secs = 0.0f;
            for (std::size_t i = 0; i < upto; ++i) {
                secs += std::max(0.0f, sc.stageSecs[i]);
            }
            if (sc.leadIn) {
                secs *= kLeadInStretch;
            }
            if (secs <= 0.0f) {
                return;
            }
            const float target = g_settings.mutualTarget;
            const float spikes = sc.leadIn || n <= 2 ? 0.0f : static_cast<float>(n - 2) * g_settings.stageSpike;
            const float budget = std::clamp(target - spikes, 0.25f * target, target);
            const float rate = budget / secs;
            sc.mgPassiveRate = g_settings.passiveShare * rate;
            sc.mgStepRate = (1.0f - g_settings.passiveShare) * rate;
            sc.mgRates = true;
            sc.calibrated = !sc.leadIn;
            webui_log::info("OrgasmEngine: scene {} mini-game {} T={:.1f}s spikes={:.0f} budget={:.1f} "
                            "passive={:.3f}/s steps={:.3f}/s",
                sc.sid, sc.calibrated ? "calibration" : "provisional (LeadIn)", secs, spikes, budget,
                sc.mgPassiveRate, sc.mgStepRate);
        }

        float RoleMult(Role role)
        {
            switch (role) {
            case Role::kAggressor:
                return g_settings.aggressorRate;
            case Role::kVictim:
                return g_settings.victimRate;
            default:
                return g_settings.passiveRate;
            }
        }

        bool AnyBlock(const ActorState& st)
        {
            if (st.sceneBlocked) {
                return true;
            }
            for (const auto& [src, on] : st.blocks) {
                if (on) {
                    return true;
                }
            }
            return false;
        }

        float CurrentAv(RE::Actor* actor, RE::ActorValue av)
        {
            auto* owner = actor ? actor->AsActorValueOwner() : nullptr;
            return owner ? owner->GetActorValue(av) : 0.0f;
        }

        float MaxAv(RE::Actor* actor, RE::ActorValue av)
        {
            auto* owner = actor ? actor->AsActorValueOwner() : nullptr;
            if (!owner) {
                return 0.0f;
            }
            return owner->GetPermanentActorValue(av) +
                   actor->GetActorValueModifier(RE::ACTOR_VALUE_MODIFIER::kTemporary, av);
        }

        void DamageAv(RE::Actor* actor, RE::ActorValue av, float amount)
        {
            if (auto* owner = actor ? actor->AsActorValueOwner() : nullptr; owner && amount > 0.0f) {
                owner->DamageActorValue(av, amount);
            }
        }

        // Fatigue stage by regen: >90 fresh, 90-40 breathing hard, 40-0 tired, 0 or less (to kRegenFloor) exhausted.
        std::int32_t FatigueStage(float regen)
        {
            return regen > 90.0f ? 0 : regen > 40.0f ? 1 : regen > 0.0f ? 2 : 3;
        }

        // Caller holds g_lock. Regen only falls during a scene, so each stage crossing is narrated once.
        void SpendRegen(ActorState& st, float points, Effects& fx)
        {
            if (!g_settings.staminaFatigue) {
                return;
            }
            const std::int32_t before = FatigueStage(st.regen);
            st.regen = std::max(kRegenFloor, st.regen - points);
            const std::int32_t after = FatigueStage(st.regen);
            if (after > before) {
                static constexpr const char* kStageText[] = { "", "is breathing hard", "is tired", "is exhausted" };
                if (const std::string name = NameOf(ActorFor(st.id)); !name.empty()) {
                    fx.directs.push_back({ st.id, name + " " + kStageText[after] + "." });
                }
                webui_log::info("OrgasmEngine: {:#x} fatigue stage {} regen={:.1f}", st.id, after, st.regen);
            }
        }

        // Caller holds g_lock. Sex is hard work: decay regen (the scene's calibrated rate, else regenDecay) and
        // take back the decayed share of the actor's default regen (base StaminaRate x base StaminaRateMult;
        // potions and buffs still add on top). Below 0 regen drains stamina, even from full.
        void ApplyFatigue(const SceneState& sc, ActorState& st, RE::Actor* actor, double dt, Effects& fx)
        {
            if (!g_settings.staminaFatigue || !actor || dt <= 0.0) {
                return;
            }
            const float perSecDecay = sc.regenRate > 0.0f ? sc.regenRate : g_settings.regenDecay / 60.0f;
            SpendRegen(st, perSecDecay * static_cast<float>(dt), fx);
            auto* owner = actor->AsActorValueOwner();
            if (!owner || actor->IsInCombat()) {
                return;
            }
            const float max = MaxAv(actor, RE::ActorValue::kStamina);
            // At full stamina the game regenerates nothing: only the negative share drains.
            const float share = CurrentAv(actor, RE::ActorValue::kStamina) >= max ? std::max(0.0f, -st.regen / 100.0f)
                                                                                   : 1.0f - st.regen / 100.0f;
            if (share <= 0.0f) {
                return;
            }
            const float perSec = max * owner->GetBaseActorValue(RE::ActorValue::kStaminaRate) / 100.0f *
                                 owner->GetBaseActorValue(RE::ActorValue::kStaminaRateMult) / 100.0f;
            DamageAv(actor, RE::ActorValue::kStamina, perSec * share * static_cast<float>(dt));
        }

        float ArouseCost(const ActorState* who)
        {
            const float skill = who ? static_cast<float>(who->skill) : 0.0f;
            return g_settings.staminaCost * 10.0f / (10.0f + skill);
        }

        float CalmCost(const ActorState* who)
        {
            const float lewd = who ? static_cast<float>(who->lewd) : 0.0f;
            return std::max(0.5f, g_settings.magickaCost * (1.0f + 0.05f * lewd));
        }

        // Caller holds g_lock. The orgasm is the primary's: stage moves end here, so the reset to 0 cannot send the
        // stage back before the Scene jumps to the final stage. True when it was.
        // It is also the gate's orgasm: the gate on reaching the final stage must not fire the primary again
        // (SetStage re-arms it on a new animation or a step back).
        // Victim scene: not the primary's to finish (the ending lead's target opens the end list); stages keep following.
        bool NotePrimaryFinished(const ActorState& st)
        {
            SceneState* sc = SceneOf(st);
            if (!sc || !StageAdvancePrimaryEnjoyment(*sc) || VictimScene(*sc) || PrimaryOf(*sc) != st.id) {
                return false;
            }
            sc->primaryFinished = true;
            sc->gateDone = true;
            return true;
        }

        // Caller holds g_lock, before the orgasm is counted. Victim scene, stage by enjoyment: the ending lead (not a
        // victim) orgasms below its target. Like the primary's orgasm elsewhere: stage moves end here, so the reset to 0
        // cannot send the stage back (2026-11-07 log: 4 -> 1 at once), and the bar drains in the final stage, where the
        // Scene then starts a new animation (Ending_MidPoll). True when it was.
        bool NoteLeadMidFinish(const ActorState& st)
        {
            SceneState* sc = SceneOf(st);
            if (!sc || sc->endHold || sc->primaryFinished || sc->endingTarget <= 0 || st.id != sc->endingLead ||
                st.role == Role::kVictim || st.orgasmCount + 1 >= sc->endingTarget ||
                !StageAdvancePrimaryEnjoyment(*sc) || !VictimScene(*sc)) {
                return false;
            }
            sc->primaryFinished = true;
            sc->gateDone = true;
            sc->stageMoveTarget = 0;
            sc->stageMoveAt = 0.0;
            webui_log::info("OrgasmEngine: scene {} victim scene: lead {:#x} orgasm {}/{} at stage {}/{}, last stage", sc->sid,
                st.id, st.orgasmCount + 1, sc->endingTarget, sc->stage, sc->stageCount);
            return true;
        }

        // Caller holds g_lock, after the orgasm is counted. Victim scene, stage by enjoyment: the ending lead (not a
        // victim) reached the target, so the scene holds this stage for its end state now. The Scene's Ending_EndState
        // comes a Papyrus round-trip later, too late to stop StageFollowPrimary sending the stage back on the reset
        // enjoyment (2026-11-07 log: 4 -> 1 two seconds before the end list). Ending_Check releases it when the
        // Scene does not take the end state (ending off, P+ < 2.17). True when it was set.
        bool NoteEndReached(const ActorState& st)
        {
            SceneState* sc = SceneOf(st);
            if (!sc || sc->endHold || sc->endingTarget <= 0 || st.id != sc->endingLead || st.role == Role::kVictim ||
                st.orgasmCount < sc->endingTarget || !StageAdvancePrimaryEnjoyment(*sc) || !VictimScene(*sc)) {
                return false;
            }
            sc->endHold = true;
            sc->gateDone = true;
            sc->stageMoveTarget = 0;
            sc->stageMoveAt = 0.0;
            webui_log::info("OrgasmEngine: scene {} end hold true (engine) at stage {}/{}, {:#x} reached {}/{}", sc->sid,
                sc->stage, sc->stageCount, st.id, st.orgasmCount, sc->endingTarget);
            return true;
        }

        // Caller holds g_lock, after the orgasm is counted. An orgasm that starts the last stage (starts), or comes in
        // it, keeps the bar where it was (before) and lets it drain to 0 at the fixed afterglow rate.
        void StartAfterglow(ActorState& st, float before, bool starts)
        {
            if (g_settings.engineOff || st.dom) {
                return;
            }
            SceneState* sc = SceneOf(st);
            if (!sc || !(starts || sc->endHold || sc->primaryFinished)) {
                return;
            }
            st.afterglow = true;
            st.afterglowFree = false;
            st.afterglowFrom = std::clamp(before, 0.0f, kMaxEnjoyment);
            st.holdMark = -1;
            st.enjoyment = st.afterglowFrom;
            webui_log::info("OrgasmEngine: {:#x} afterglow from {:.1f} (scene {} stage {}/{})", st.id, st.afterglowFrom,
                sc->sid, sc->stage, sc->stageCount);
        }

        // Caller holds g_lock, after the orgasm is counted, when it was not the primary's finish, the lead's mid finish
        // or the end target: any actor's orgasm below the final stage. The reset to 0 sent the stage back at once
        // when the actor was the stage primary (2026-11-07 log: Bob 4 -> 1 two seconds after his orgasm, before the
        // narration), and dropped a partner's bar with no decay (2026-11-07 15:21 log: Coralyn). Instead the bar
        // keeps its value and drains at the afterglow rate with the stage waiting (afterglowFree, as after Num 4); at
        // 0 it still waits for the orgasm narration's speech (OrgasmHoldSpeaking). Then the afterglow ends, gain
        // resumes and the stages follow again. Without stage by enjoyment only the drain applies.
        void StartOrgasmHold(ActorState& st, float before, double now)
        {
            if (g_settings.engineOff || st.dom || st.afterglow) {
                return;
            }
            SceneState* sc = SceneOf(st);
            if (!sc || !sc->staged || sc->primaryFinished || sc->endHold || sc->stage >= sc->stageCount) {
                return;
            }
            st.afterglow = true;
            st.afterglowFree = true;
            st.afterglowFrom = std::clamp(before, 0.0f, kMaxEnjoyment);
            st.enjoyment = st.afterglowFrom;
            st.holdMark = static_cast<std::int64_t>(NarrationTiming::SpeakerMark());
            st.holdSince = now;
            const bool staged = StageAdvancePrimaryEnjoyment(*sc);
            if (staged) {
                // Not a stall: no stage punishment on this stage entry when the hold ends (a move back re-arms it).
                sc->stagePunished = true;
            }
            webui_log::info("OrgasmEngine: {:#x} orgasm hold at stage {}/{} (scene {}, primary {:#x}): afterglow from "
                            "{:.1f}, {}",
                st.id, sc->stage, sc->stageCount, sc->sid, PrimaryOf(*sc), st.afterglowFrom,
                staged ? "the stage waits for the drain and the narration" : "the bar drains");
        }

        // Caller holds g_lock. An orgasm hold at 0 still waits for its narration: until a line that started after the
        // orgasm has finished, or, when none started, until the expected narration delay has passed. Never past
        // hold_max.
        bool OrgasmHoldSpeaking(const SceneState& sc, const ActorState& st, double now)
        {
            if (st.holdMark < 0) {
                return false;
            }
            const double held = now - st.holdSince;
            if (held >= std::max(10.0, static_cast<double>(g_settings.stageHoldMax))) {
                return false;
            }
            const auto mark = static_cast<std::uint64_t>(st.holdMark);
            if (NarrationTiming::StartedSince(mark, sc.actors)) {
                return !NarrationTiming::DoneSinceMostRecentStarted(mark, sc.actors);
            }
            return held < NarrationTiming::EstimateSeconds(g_settings.gateLeadDefault) + kOrgasmHoldSpeechGrace;
        }

        // Caller holds g_lock. Counts the orgasm and adds the actor to group (the caller emits the group).
        void Fire(ActorState& st, OrgasmGroupFx& group, bool individual, const std::string& source, double now,
            Effects& fx)
        {
            const bool primaryDone = NotePrimaryFinished(st) || NoteLeadMidFinish(st);
            // Forced by the player (WebUI button): narrated "<name> is forced to orgasm by <player>.".
            // Other forced sources have no known forcer and narrate as a normal orgasm.
            const bool forced = st.pending && st.pendingForce && st.pendingSource == "webui";
            if (group.actors.empty()) {
                group.source = source;
            }
            group.actors.push_back(st.id);
            group.forced.push_back(forced ? 1 : 0);
            group.individual = group.individual || individual;
            const float before = st.enjoyment;
            st.enjoyment = 0.0f;
            st.orgasmCount += 1;
            const bool endReached = NoteEndReached(st);
            StartAfterglow(st, before, primaryDone || endReached);
            if (!primaryDone && !endReached) {
                StartOrgasmHold(st, before, now);
            }
            SpendRegen(st, g_settings.regenOrgasmCost, fx);
            st.lastOrgasm = now;
            st.flashUntil = std::max(st.flashUntil, now + kFlashSeconds);  // not shorter than a gate pass's flash
            st.pending = false;
            st.pendingForce = false;
            st.deniedSent = false;
            st.rushing = false;
            // SexLab's QuitEnjoyment resets inside ForceOrgasm; re-mirror soon after.
            st.lastMirrored = -1000;
            st.lastMirrorAt = now;
            st.ownOrgasmsInFlight += 1;
            fx.events.push_back({ SKYRIMNET_SEXLAB_API::EngineEventType::kOrgasm, st.id, st.id, source, 0.0f,
                st.orgasmCount });
            webui_log::info("OrgasmEngine: orgasm {:#x} source={} individual={} forced={} count={}", st.id, source,
                individual, forced, st.orgasmCount);
        }

        bool IsCooling(const ActorState& st, double now)
        {
            return st.lastOrgasm >= 0.0 && now - st.lastOrgasm < st.cooldown;
        }

        // Caller holds g_lock. Not DOM, no block, not edging, not cooling down, not out after the final roll, not in
        // the last stage's afterglow.
        bool CanOrgasmNow(const ActorState& st, double now)
        {
            return !st.dom && !AnyBlock(st) && !st.finalRollFailed && !st.afterglow && now >= st.edgeUntil &&
                   !IsCooling(st, now);
        }

        // Caller holds g_lock. The normal orgasm test: enjoyment (+ the mini-game random bonus, rolled once per
        // kRollInterval, or now with rollNow) reaches 100, or a pending request. Gates are CanOrgasmNow's.
        bool WantsOrgasm(ActorState& st, double now, bool rollNow)
        {
            float test = st.enjoyment;
            if (g_settings.miniGame && (rollNow || now - st.lastRollAt >= kRollInterval)) {
                st.lastRollAt = now;
                std::uniform_real_distribution<float> roll(0.0f, std::max(0.0f, g_settings.randomBonus));
                test += roll(g_rng);
            }
            return test >= kMaxEnjoyment || st.pending;
        }

        // Caller holds g_lock. Threshold roll (group, gate, final): enjoyment + random(0, random_bonus) + bonus
        // reaches 100. `rolled` is the random part, for the log.
        bool RollOrgasm(const ActorState& st, float bonus, float& rolled)
        {
            std::uniform_real_distribution<float> roll(0.0f, std::max(0.0f, g_settings.randomBonus));
            rolled = roll(g_rng);
            return st.enjoyment + rolled + bonus >= kMaxEnjoyment;
        }

        // Caller holds g_lock. Passive gain per second (before speed and pause): fixed rate from the stage
        // timers. Mini-game (not DOM): the scene's calibrated share, roles relative to the normal multiplier.
        // Not expected to orgasm: mini-game only.
        float PassiveRate(const SceneState& sc, const ActorState& st)
        {
            if (!st.orgasmExpected) {
                return 0.0f;
            }
            float rate = 0.0f;
            if (g_settings.miniGame && !st.dom && sc.mgRates) {
                const float normal = g_settings.passiveRate > 0.0f ? g_settings.passiveRate : 0.4f;
                rate = sc.mgPassiveRate * RoleMult(st.role) / normal;
            } else {
                rate = (sc.baseRate > 0.0f ? sc.baseRate : kFallbackRate) * RoleMult(st.role);
            }
            rate *= st.jitter;
            for (const auto& [src, m] : st.rateMods) {
                rate *= m;
            }
            // Mini-game: the SexLab bonus is a constant rate factor.
            if (g_settings.miniGame) {
                rate *= std::max(0.0f, 1.0f + g_settings.miniGameBonusMult * st.bonus);
            }
            return rate;
        }

        void NotePlay(RE::FormID who, RE::FormID target, bool arouse, double now);
        std::string RandomPunishMethod();

        // ---- SexLab bonus ----
        // sslActorAlias StartAnimating (SexLab 1.6x): BaseEnjoyment += S x RandomInt(1, 10), with S from the
        // relationship rank and Lewd/Pure, by victim / aggressor / normal branch; unskilled actors (creatures)
        // use the rank only. The random factor is replaced by its mean (5.5); 50 points = 1.0. The act skill
        // of the partner (SexLab bases skills on the partner, or the player when present) drives
        // CalcEnjoyment's growth there: (level - 2) / 6 here. Indices: GetSkillLevels (4 Pure, 5 Lewd).
        float ComputeBonus(const std::vector<float>& own, const std::vector<float>& partner, std::int32_t low,
            std::int32_t high, std::int32_t actSkill, Role role)
        {
            constexpr std::size_t kPure = 4;
            constexpr std::size_t kLewd = 5;
            const bool skilled = own.size() > kLewd && partner.size() > kLewd;
            float s = 0.0f;
            if (skilled) {
                const float ownLp = own[kLewd] - own[kPure];
                const float partnerLp = partner[kLewd] - partner[kPure];
                switch (role) {
                case Role::kVictim:
                    s = static_cast<float>(low - 3) + std::clamp(ownLp, -6.0f, 6.0f);
                    break;
                case Role::kAggressor:
                    s = -(static_cast<float>(high - 4) + std::clamp(partnerLp - ownLp, -6.0f, 6.0f));
                    break;
                default:
                    s = static_cast<float>(high) + std::clamp((partner[kLewd] + own[kLewd]) * 0.5f -
                                                                  (partner[kPure] + own[kPure]) * 0.5f,
                                                       0.0f, 6.0f);
                    break;
                }
            } else {
                switch (role) {
                case Role::kVictim:
                    s = static_cast<float>(low - 3);
                    break;
                case Role::kAggressor:
                    s = -static_cast<float>(high - 4);
                    break;
                default:
                    s = static_cast<float>(high + 3);
                    break;
                }
            }
            const float relation = std::clamp(s * 5.5f / 50.0f, -1.0f, 1.0f);
            float skill = 0.0f;
            if (skilled && actSkill >= 0 && static_cast<std::size_t>(actSkill) < partner.size()) {
                skill = (partner[static_cast<std::size_t>(actSkill)] - 2.0f) / 6.0f;
            }
            const float clampTo = std::max(0.0f, g_settings.bonusClamp);
            return std::clamp(g_settings.bonusScale * (relation + skill), -clampTo, clampTo);
        }

        // ---- Together: enjoyment follows a curve that reaches 100 at the end of the second-to-last stage ----
        // p: completed stages + this stage's share of its timer, over stages 1..N-1. A stage that runs long
        // waits at its boundary. Untimed: by stage index.
        // Stage by enjoyment: stages wait for enjoyment, so progress must not wait for stages (it would deadlock at
        // the boundary): an animation-wide clock over stages 1..N-1. Untimed: the fallback rate.
        float SceneProgress(const SceneState& sc)
        {
            if (StageAdvancePrimaryEnjoyment(sc)) {
                float secs = 0.0f;
                const std::size_t upto = std::min(sc.stageSecs.size(), static_cast<std::size_t>(sc.stageCount - 1));
                for (std::size_t i = 0; i < upto; ++i) {
                    secs += std::max(0.0f, sc.stageSecs[i]);
                }
                const float elapsed = static_cast<float>(sc.animElapsed);
                return std::clamp(secs > 0.0f ? elapsed / secs : elapsed * kFallbackRate / kMaxEnjoyment, 0.0f, 1.0f);
            }
            const std::int32_t denom = std::max(1, sc.stageCount - 1);
            const std::int32_t stage = std::max(1, sc.stage);
            const std::int32_t completed = std::min(stage - 1, denom);
            float frac = 0.0f;
            if (stage <= denom && static_cast<std::size_t>(stage - 1) < sc.stageSecs.size()) {
                const float secs = sc.stageSecs[static_cast<std::size_t>(stage - 1)];
                frac = secs > 0.0f ? std::clamp(static_cast<float>(sc.stageElapsed / secs), 0.0f, 1.0f) : 0.0f;
            }
            return std::clamp((static_cast<float>(completed) + frac) / static_cast<float>(denom), 0.0f, 1.0f);
        }

        // Caller holds g_lock. Lockstep: one linear curve for everyone (no bonus). Each step closes the share
        // (p1 - p0) / (1 - p0) of the gap to the target, so actors at the same level on the same curveP stay equal
        // every tick, and carried-over enjoyment still lands on the target at p = 1. Before the final stage the
        // curve stops at kRushHover, so nobody fires before the gate.
        void ApplyTogetherCurve(const SceneState& sc, ActorState& st, bool finalStage)
        {
            const float p = SceneProgress(sc);
            const float target = sc.leadIn ? kMaxEnjoyment / kLeadInStretch : kMaxEnjoyment;
            // Final stage, curve done and held at kRushHover (no gate rush): finish now. Not after an orgasm
            // (enjoyment back at 0), so the curve never makes a repeat orgasm.
            if (finalStage && p >= 1.0f && st.enjoyment >= kRushHover - 0.01f && st.enjoyment < target) {
                st.enjoyment = target;
                st.curveP = p;
                return;
            }
            if (p <= st.curveP) {
                st.curveP = p;  // stage back or a new animation: rebase
                return;
            }
            const float e0 = st.curveP;
            const float share = e0 < 1.0f ? std::clamp((p - e0) / (1.0f - e0), 0.0f, 1.0f) : 1.0f;
            st.curveP = p;
            if (st.enjoyment < target) {
                float next = st.enjoyment + (target - st.enjoyment) * share;
                if (!finalStage) {
                    next = std::min(next, std::max(st.enjoyment, kRushHover));
                }
                st.enjoyment = std::clamp(next, 0.0f, kMaxEnjoyment);
            }
        }

        // ---- Mini-game NPC strategies ----
        // The wording lives in Data/SKSE/Plugins/SkyrimNet_SexLab/strategies.json (LoadStrategies, matched by
        // key); the keys stay here, in Strategy enum order.
        constexpr const char* kStrategyKeys[] = {
            "passive", "arouse_all", "arouse_self", "arouse_others", "deny_self", "deny_all", "deny", "deny_others",
            "arouse", "nonsexual",
        };
        constexpr std::size_t kStrategyCount = std::size(kStrategyKeys);
        static_assert(kStrategyCount == static_cast<std::size_t>(Strategy::kCount));

        struct StrategyInfo
        {
            std::string key;       // decision option / dashboard key
            std::string label;     // HUD tag: short name
            std::string text;      // third person, after the name; {target} / {name} filled in
            std::string option;    // decision option text (criteria line); also {self} / {his}
            std::string observed;  // how a decision-made change looks to others, after the name
            std::string order;     // infinitive phrase after "to": "Bob orders Nina to <order>."
            std::string choice;    // infinitive, third person, after "to": "Nina chooses to <choice>."
        };
        using StrategyTable = std::array<StrategyInfo, kStrategyCount>;

        // Every text is its key until strategies.json provides it.
        StrategyTable FallbackStrategies()
        {
            StrategyTable t;
            for (std::size_t i = 0; i < kStrategyCount; ++i) {
                t[i].key = t[i].label = t[i].text = t[i].option = t[i].observed = t[i].order = t[i].choice =
                    kStrategyKeys[i];
            }
            return t;
        }
        StrategyTable g_strategies = FallbackStrategies();  // g_lock

        // Reads strategies.json (an array of objects, one per key). Unreadable / invalid: keeps the table in use.
        void LoadStrategies()
        {
            constexpr const char* kPath = "Data/SKSE/Plugins/SkyrimNet_SexLab/strategies.json";
            std::ifstream in(kPath);
            if (!in) {
                webui_log::warn("OrgasmEngine: {} missing; strategy texts stay as they were", kPath);
                return;
            }
            StrategyTable next = FallbackStrategies();
            std::array<bool, kStrategyCount> seen{};
            try {
                const auto j = nlohmann::json::parse(in);
                if (!j.is_array()) {
                    webui_log::warn("OrgasmEngine: {} is not an array; strategy texts stay as they were", kPath);
                    return;
                }
                const auto str = [](const nlohmann::json& o, const char* name) {
                    const auto it = o.find(name);
                    return it != o.end() && it->is_string() ? it->get<std::string>() : std::string();
                };
                for (const auto& item : j) {
                    const std::string key = item.is_object() ? str(item, "key") : "";
                    std::size_t i = 0;
                    while (i < kStrategyCount && key != kStrategyKeys[i]) {
                        ++i;
                    }
                    if (i == kStrategyCount) {
                        webui_log::warn("OrgasmEngine: strategies.json: unknown key '{}' ignored", key);
                        continue;
                    }
                    seen[i] = true;
                    StrategyInfo& t = next[i];
                    const std::pair<const char*, std::string*> required[] = {
                        { "label", &t.label }, { "text", &t.text }, { "option", &t.option },
                        { "observed", &t.observed }, { "order", &t.order }, { "choice", &t.choice },
                    };
                    for (const auto& [name, field] : required) {
                        if (const std::string v = str(item, name); !v.empty()) {
                            *field = v;
                        } else {
                            webui_log::warn("OrgasmEngine: strategies.json: '{}' has no {}", key, name);
                        }
                    }
                }
            } catch (const std::exception& e) {
                webui_log::warn("OrgasmEngine: {} unreadable ({}); strategy texts stay as they were", kPath, e.what());
                return;
            }
            for (std::size_t i = 0; i < kStrategyCount; ++i) {
                if (!seen[i]) {
                    webui_log::warn("OrgasmEngine: strategies.json: no entry for '{}'", kStrategyKeys[i]);
                }
            }
            std::lock_guard lock(g_lock);
            g_strategies = std::move(next);
        }

        const StrategyInfo& InfoOf(Strategy s)
        {
            const auto i = static_cast<std::size_t>(std::clamp(static_cast<std::int32_t>(s), 0,
                static_cast<std::int32_t>(Strategy::kCount) - 1));
            return g_strategies[i];
        }

        // Dashboard pulldown value ("Mutual", "Cum quick", ...) -> strategy; def when unknown.
        Strategy ParseStrategy(std::string value, Strategy def)
        {
            std::string v;
            for (const unsigned char c : value) {
                if (std::isalnum(c)) {
                    v.push_back(static_cast<char>(std::tolower(c)));
                }
            }
            for (std::int32_t i = 0; i < static_cast<std::int32_t>(Strategy::kCount); ++i) {
                std::string k = kStrategyKeys[i];  // "deny_self" matches the stripped "denyself"
                k.erase(std::remove(k.begin(), k.end(), '_'), k.end());
                if (v == k) {
                    return static_cast<Strategy>(i);
                }
            }
            // Names before 0.38 (saved dashboard defaults, old decisions / strategies.json overrides).
            constexpr std::pair<const char*, Strategy> kAliases[] = {
                { "mutual", Strategy::kMutual },
                { "selfish", Strategy::kSelfish },
                { "selfless", Strategy::kSelfless },
                { "focused", Strategy::kFocused },
                // 0.38 pre-release names (focus → arouse).
                { "focusmutual", Strategy::kMutual },
                { "focusself", Strategy::kSelfish },
                { "focusothers", Strategy::kSelfless },
                { "focus", Strategy::kFocused },
            };
            for (const auto& [name, s] : kAliases) {
                if (v == name) {
                    return s;
                }
            }
            return def;
        }

        bool NeedsTarget(Strategy s)
        {
            return s == Strategy::kDeny || s == Strategy::kFocused;
        }

        // Caller holds g_lock. Some actor of the scene expects orgasm (position's orgasm_expected).
        bool AnyExpected(const SceneState& sc)
        {
            for (const auto id : sc.actors) {
                if (const auto at = g_actors.find(id); at != g_actors.end() && at->second.orgasmExpected) {
                    return true;
                }
            }
            return false;
        }

        // Caller holds g_lock. Mini-game mode, AI-driven actors only; no role gating.
        bool StrategyAllowed(const SceneState& sc, const ActorState& st, Strategy s)
        {
            if (!g_settings.miniGame || !AiDriven(st) || s < Strategy::kPassive || s >= Strategy::kCount) {
                return false;
            }
            const bool others = sc.actors.size() > 1;
            switch (s) {
            case Strategy::kNonSexual:
                return !AnyExpected(sc);
            case Strategy::kMutual:
            case Strategy::kSelfless:
            case Strategy::kDenyAll:
            case Strategy::kDeny:
            case Strategy::kDenyOthers:
            case Strategy::kFocused:
                return others;
            default:
                return true;
            }
        }

        // Role default, ignoring Non-sexual. A solo scene always starts on Arouse self (2026-12-12): the role
        // defaults (Arouse all for normal) need a partner, so solo actors used to fall back to Passive.
        Strategy RoleDefault(const SceneState& sc, const ActorState& st)
        {
            if (sc.actors.size() == 1 && StrategyAllowed(sc, st, Strategy::kSelfish)) {
                return Strategy::kSelfish;
            }
            Strategy s = g_settings.defaultNormal;
            if (st.role == Role::kAggressor) {
                s = g_settings.defaultAggressor;
            } else if (st.role == Role::kVictim) {
                s = g_settings.defaultVictim;
            }
            // Role defaults never force anyone and need no target.
            if (NeedsTarget(s) || !StrategyAllowed(sc, st, s)) {
                return Strategy::kPassive;
            }
            return s;
        }

        // A default change this soon after the scene began is not announced (orgasm expectations arrive late).
        constexpr double kRedefaultQuietSecs = 5.0;

        // Caller holds g_lock. The only actor of a 2+ actor scene who expects orgasm; 0 when none or several.
        RE::FormID SoleExpected(const SceneState& sc)
        {
            if (sc.actors.size() < 2) {
                return 0;
            }
            RE::FormID sole = 0;
            for (const auto id : sc.actors) {
                if (const auto at = g_actors.find(id); at != g_actors.end() && at->second.orgasmExpected) {
                    if (sole) {
                        return 0;
                    }
                    sole = id;
                }
            }
            return sole;
        }

        // Caller holds g_lock. AI-driven actors may pick strategies (decision model, orders, asks, punishments):
        // NPC minigame actions master and its strategy toggle both on. Off: they play Arouse all (DefaultStrategy),
        // the HUD shows no strategy and nothing moves them off it.
        bool NpcPicks()
        {
            return g_settings.miniGame && g_settings.npcMiniGame && g_settings.decisionStrategy;
        }

        // Non-sexual when no actor expects orgasm. When only one actor expects it, that actor arouses self and
        // every other non-victim arouses them. Else the role default. target: the strategy's target (0 if none).
        // !NpcPicks(): Arouse all (solo: Arouse self, else Passive) instead of the sole-expected and role defaults.
        // A clean is Passive for everyone (2026-12-13). A prepare (NpcPicks): the receiver (the one expected) arouses
        // self, the preparer focuses on the receiver; that is the sole-expected rule, checked before Non-sexual.
        Strategy DefaultStrategy(const SceneState& sc, const ActorState& st, RE::FormID& target)
        {
            target = 0;
            if (sc.cleaning && !sc.preparing && StrategyAllowed(sc, st, Strategy::kPassive)) {
                return Strategy::kPassive;
            }
            if (sc.preparing && NpcPicks()) {
                if (const RE::FormID sole = SoleExpected(sc); sole && st.role != Role::kVictim) {
                    if (sole == st.id) {
                        if (StrategyAllowed(sc, st, Strategy::kSelfish)) {
                            return Strategy::kSelfish;
                        }
                    } else if (StrategyAllowed(sc, st, Strategy::kFocused)) {
                        target = sole;
                        return Strategy::kFocused;
                    }
                }
            }
            if (StrategyAllowed(sc, st, Strategy::kNonSexual)) {
                return Strategy::kNonSexual;
            }
            if (!NpcPicks()) {
                for (const Strategy s : { Strategy::kMutual, Strategy::kSelfish }) {
                    if (StrategyAllowed(sc, st, s)) {
                        return s;
                    }
                }
                return Strategy::kPassive;
            }
            if (const RE::FormID sole = SoleExpected(sc); sole && st.role != Role::kVictim) {
                if (sole == st.id) {
                    if (StrategyAllowed(sc, st, Strategy::kSelfish)) {
                        return Strategy::kSelfish;
                    }
                } else if (StrategyAllowed(sc, st, Strategy::kFocused)) {
                    target = sole;
                    return Strategy::kFocused;
                }
            }
            return RoleDefault(sc, st);
        }

        // Sets the actor's default (DefaultStrategy) and remembers it as lastDefault.
        Strategy TakeDefault(const SceneState& sc, ActorState& st)
        {
            RE::FormID target = 0;
            const Strategy s = DefaultStrategy(sc, st, target);
            st.strategy = s;
            st.strategyTarget = target;
            st.lastDefault = s;
            st.lastDefaultTarget = target;
            return s;
        }

        void ReplaceAll(std::string& s, const std::string& from, const std::string& to)
        {
            for (std::size_t pos = s.find(from); pos != std::string::npos; pos = s.find(from, pos + to.size())) {
                s.replace(pos, from.size(), to);
            }
        }

        // Fills {target} / {name} / {self} / {his} in a strategy text for the actor `self`.
        void FillStrategyText(std::string& text, RE::FormID self, RE::FormID target)
        {
            RE::Actor* actor = ActorFor(self);
            ReplaceAll(text, "{target}", NameOf(ActorFor(target)));
            ReplaceAll(text, "{name}", NameOf(actor));
            ReplaceAll(text, "{self}", Reflexive(actor));
            ReplaceAll(text, "{his}", Possessive(actor));
        }

        // Caller holds g_lock. HUD tag: short name.
        std::string HudLabel(const ActorState& st)
        {
            std::string label = InfoOf(st.strategy).label;
            FillStrategyText(label, st.id, st.strategyTarget);
            return label;
        }

        // Caller holds g_lock. Third-person phrase for the actor's strategy (no leading name).
        std::string StrategyPhrase(const ActorState& st)
        {
            std::string text = InfoOf(st.strategy).text;
            FillStrategyText(text, st.id, st.strategyTarget);
            return text;
        }

        // Caller holds g_lock. How the actor's strategy looks to others ("appears to be focused on her own
        // enjoyment"), no leading name. The short-term event for a decision-made change.
        std::string ObservedPhrase(const ActorState& st)
        {
            std::string text = InfoOf(st.strategy).observed;
            FillStrategyText(text, st.id, st.strategyTarget);
            return text;
        }

        // Strategy announcements wait kAnnounceSettle after their scene's last change, then go out as one line
        // per kind (FlushAnnounces). 2026-12-13: a clean start moved both actors arouse -> non-sexual -> passive
        // within 0.5 s, one event per actor each time. Under g_lock; Now() clock (stops while paused).
        constexpr double kAnnounceSettle = 0.75;
        struct PendingAnnounce
        {
            Strategy from = Strategy::kPassive;  // the strategy before the first change of this window
            RE::FormID fromTarget = 0;
            bool narrate = true;  // the latest change's kind (false: decision-made, the observed phrase)
        };
        struct AnnounceBuf
        {
            double dueAt = 0.0;
            std::map<RE::FormID, PendingAnnounce> actors;
        };
        std::unordered_map<std::int32_t, AnnounceBuf> g_announce;

        // Strategy change (st already holds the new one; prev / prevTarget the old): queued for FlushAnnounces.
        // narrate: optional narration; false (decision-made): a short-term event with the observed phrase.
        void Announce(const SceneState& sc, const ActorState& st, Strategy prev, RE::FormID prevTarget,
            bool narrate = true)
        {
            AnnounceBuf& buf = g_announce[sc.sid];
            buf.dueAt = Now() + kAnnounceSettle;
            const auto [it, added] = buf.actors.try_emplace(st.id);
            if (added) {
                it->second.from = prev;
                it->second.fromTarget = prevTarget;
            }
            it->second.narrate = narrate;
        }

        // Per scene: each announced actor's strategy / target as the last strategy line said it (FlushAnnounces).
        std::unordered_map<std::int32_t, std::map<RE::FormID, std::pair<Strategy, RE::FormID>>> g_announceSent;

        // Caller holds g_lock. Due (or force): one line for the whole cast in cast order ("DoDo keeps things
        // non-sexual. Thorald keeps things non-sexual."), sent only when at least one strategy differs from the last
        // line (2026-12-13: one combined line in every scene). An actor back on what the last line said (or, never
        // announced, on what it had before the window) counts as unchanged. Decision-made changes read as observed
        // ("appears to …"); the line narrates when any change was narrated, else it is the short-term event.
        void FlushAnnounces(const SceneState& sc, double now, Effects& fx, bool force = false)
        {
            const auto it = g_announce.find(sc.sid);
            if (it == g_announce.end() || (!force && now < it->second.dueAt)) {
                return;
            }
            const AnnounceBuf buf = std::move(it->second);
            g_announce.erase(it);
            auto& sent = g_announceSent[sc.sid];
            std::string text;
            std::vector<RE::FormID> who;
            RE::FormID target = 0;
            bool anyChanged = false;
            bool narrate = false;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at == g_actors.end()) {
                    continue;
                }
                const ActorState& st = at->second;
                const auto p = buf.actors.find(id);
                const auto s = sent.find(id);
                const bool queued = p != buf.actors.end();
                // The whole cast: actors whose strategy is shown and announced (not one playing by hand).
                if (!queued && (!NpcPicks() || !AiDriven(st))) {
                    continue;
                }
                bool changed = false;
                if (s != sent.end()) {
                    changed = st.strategy != s->second.first || st.strategyTarget != s->second.second;
                } else if (queued) {
                    changed = st.strategy != p->second.from || st.strategyTarget != p->second.fromTarget;
                }
                const std::string name = NameOf(ActorFor(id));
                std::string part = StrategyPhrase(st);
                if (name.empty() || part.empty()) {
                    continue;
                }
                if (changed) {
                    anyChanged = true;
                    const bool said = !queued || p->second.narrate;
                    narrate = narrate || said;
                    if (!said) {
                        if (const std::string observed = ObservedPhrase(st); !observed.empty()) {
                            part = observed;
                        }
                    }
                }
                text += (text.empty() ? "" : " ") + name + " " + part + ".";
                who.push_back(id);
                if (!target && st.strategyTarget) {
                    target = st.strategyTarget;
                }
            }
            if (!anyChanged || who.empty()) {
                return;
            }
            for (const auto id : who) {
                if (const auto at = g_actors.find(id); at != g_actors.end()) {
                    sent[id] = { at->second.strategy, at->second.strategyTarget };
                }
            }
            if (!target && who.size() > 1) {
                target = who[1];
            }
            fx.strategies.push_back({ who.front(), target, text, text, narrate });
        }

        // Caller holds g_lock. Sets the strategy (already allowed).
        // narrate false: a decision-made change (short-term event instead of narration).
        void ApplyStrategy(const SceneState& sc, ActorState& st, Strategy s, RE::FormID target, bool announce,
            Effects& fx, bool narrate = true)
        {
            const Strategy prev = st.strategy;
            const RE::FormID prevTarget = st.strategyTarget;
            st.strategy = s;
            st.strategyTarget = NeedsTarget(s) ? target : 0;
            st.nextStepAt = Now();
            st.pressesLeft = 0;
            webui_log::info("OrgasmEngine: {:#x} strategy {} target {:#x}", st.id, InfoOf(s).key, st.strategyTarget);
            if (announce) {
                (void)fx;
                Announce(sc, st, prev, prevTarget, narrate);
            }
        }

        // Caller holds g_lock. Mini-game press with an explicit base amount (skill factor, cost applied). narrate:
        // note the play for the silence nudge's summary (NotePlay; player keys / NPC presses / LLM / API).
        bool ArouseLocked(RE::Actor* who, RE::Actor* target, ActorState& tst, float base, bool narrate, Effects&)
        {
            // A draining bar (afterglow, orgasm hold) only sinks: a partner's press raised it and stretched the hold
            // (checkpoint-10). Refused before the stamina is paid.
            if (tst.afterglow && !tst.dom) {
                webui_log::debug("OrgasmEngine: arouse {:#x}->{:#x} refused (afterglow)", who->GetFormID(),
                    target->GetFormID());
                return false;
            }
            const auto* wst = Find(who);
            const float skill = wst ? static_cast<float>(wst->skill) : 0.0f;
            const float cost = ArouseCost(wst);
            if (CurrentAv(who, RE::ActorValue::kStamina) < cost) {
                return false;
            }
            DamageAv(who, RE::ActorValue::kStamina, cost);
            const float before = tst.enjoyment;
            const float amount = std::max(0.0f, base) * (1.0f + 0.1f * skill);
            if (tst.dom) {
                tst.domDelta += amount;
                tst.domShare += amount / kMaxEnjoyment;
                tst.domSyncNow = true;
            } else {
                tst.enjoyment = std::clamp(before + amount, 0.0f, kMaxEnjoyment);
            }
            if (narrate) {
                NotePlay(who->GetFormID(), target->GetFormID(), true, Now());
            }
            webui_log::info("OrgasmEngine: arouse {:#x}->{:#x} +{} cost={} -> {}", who->GetFormID(),
                target->GetFormID(), amount, cost, tst.enjoyment);
            return true;
        }

        bool CalmLocked(RE::Actor* who, RE::Actor* target, ActorState& tst, float base, bool narrate, Effects& fx)
        {
            const auto* wst = Find(who);
            const float cost = CalmCost(wst);
            if (CurrentAv(who, RE::ActorValue::kMagicka) < cost) {
                return false;
            }
            DamageAv(who, RE::ActorValue::kMagicka, cost);
            const double now = Now();
            tst.lastCalmAt = now;
            const float before = tst.enjoyment;
            const float amount = std::max(0.0f, base);
            if (tst.dom) {
                tst.domDelta -= amount;
                tst.domSyncNow = true;
            } else {
                tst.enjoyment = std::max(0.0f, before - amount);
            }
            if (before >= kEdgeThreshold) {
                tst.edgeUntil = now + g_settings.edgeSeconds;
                fx.events.push_back({ SKYRIMNET_SEXLAB_API::EngineEventType::kEdge, tst.id, who->GetFormID(),
                    "minigame", g_settings.edgeSeconds, tst.orgasmCount });
            }
            if (narrate) {
                NotePlay(who->GetFormID(), target->GetFormID(), false, now);
            }
            webui_log::info("OrgasmEngine: calm {:#x}->{:#x} cost={} {} -> {}{}", who->GetFormID(),
                target->GetFormID(), cost, before, tst.enjoyment, before >= kEdgeThreshold ? " (edge)" : "");
            return true;
        }

        // Caller holds g_lock. Another actor of the scene by enjoyment (lowest or highest); 0 when none.
        // role: only that role (kNormal = any).
        RE::FormID PickOther(const SceneState& sc, RE::FormID self, bool lowest, bool includeSelf,
            Role role = Role::kNormal)
        {
            RE::FormID best = 0;
            float bestValue = 0.0f;
            for (const auto id : sc.actors) {
                if (id == self && !includeSelf) {
                    continue;
                }
                const auto at = g_actors.find(id);
                if (at == g_actors.end() || (role != Role::kNormal && at->second.role != role)) {
                    continue;
                }
                const float v = at->second.enjoyment;
                if (!best || (lowest ? v < bestValue : v > bestValue)) {
                    best = id;
                    bestValue = v;
                }
            }
            return best;
        }

        bool InScene(const SceneState& sc, RE::FormID id)
        {
            return id && std::find(sc.actors.begin(), sc.actors.end(), id) != sc.actors.end();
        }

        // Caller holds g_lock. Mean arouse skill factor (1 + 0.1 x skill) of the scene's NPCs, 1 when none.
        float MeanNpcSkillFactor(const SceneState& sc)
        {
            float sum = 0.0f;
            std::int32_t count = 0;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at == g_actors.end() || IsPlayer(ActorFor(id))) {
                    continue;
                }
                sum += 1.0f + 0.1f * static_cast<float>(at->second.skill);
                ++count;
            }
            return count > 0 && sum > 0.0f ? sum / static_cast<float>(count) : 1.0f;
        }

        // Caller holds g_lock. Enjoyment budget of a strategy press: the share of max stamina / magicka an actor may
        // spend equals its own enjoyment, so a press must leave at least max x (1 - enjoyment / 100). A DOM slave's
        // share is its DOM arousal, or its level when higher: an aroused slave can be low on points after an orgasm.
        bool OverBudget(RE::Actor* self, const ActorState& st, RE::ActorValue av, float cost)
        {
            if (!g_settings.enjoymentBudget) {
                return false;
            }
            const float share = st.dom ? std::max(std::min(st.domArousal, kMaxEnjoyment), st.enjoyment) : st.enjoyment;
            const float reserve = MaxAv(self, av) * (1.0f - share / kMaxEnjoyment);
            return CurrentAv(self, av) - cost < reserve;
        }

        // Caller holds g_lock. Mini-game presses for an NPC with a strategy: every kPressTick a burst of random
        // kPressMin..kPressMax presses is queued kPressGap apart, and each tick fires the ones due (the tick is
        // coarser than the gap). Each is paid like a player press. A press it cannot pay (out of stamina /
        // magicka) or that is over its enjoyment budget (OverBudget) drops the rest of the burst and rests
        // kRestSecs. Press size: the scene's calibrated step rate per
        // second, spread by random(npc_step_min, npc_step_max) / their mean, over the scene's mean NPC skill
        // factor (arouse re-applies the actor's own), split over the mean presses per burst, so every NPC on
        // Mutual lands on mutualTarget while not resting. Untimed: random(min, max) per 2 s, split the same
        // way. Edging as for a player press. Not narrated (the strategy choice is). No burst until the
        // scene's timers arrived (SexLab's are empty at first), or kUntimedGrace after BeginScene for a scene
        // that never sends any.
        void StrategyStep(const SceneState& sc, ActorState& st, double now, Effects& fx)
        {
            RE::Actor* self = ActorFor(st.id);
            const bool stepsReady = sc.ratesKnown || now - sc.beganAt >= kUntimedGrace;
            if (!g_settings.miniGame || !stepsReady || !self || !AiDriven(st)) {
                st.pressesLeft = 0;
                return;
            }
            if (st.pressesLeft == 0) {
                if (now < st.nextStepAt) {
                    return;
                }
                st.nextStepAt = now + kPressTick;

                const float lo = std::max(0.0f, std::min(g_settings.npcStepMin, g_settings.npcStepMax));
                const float hi = std::max(lo, g_settings.npcStepMax);
                std::uniform_real_distribution<float> roll(lo, hi);
                const float rolled = roll(g_rng);
                float perSec = rolled / 2.0f;  // untimed: random(min, max) per 2 s
                if (sc.mgRates) {
                    const float mean = 0.5f * (lo + hi);
                    const float spread = mean > 0.0f ? rolled / mean : 1.0f;
                    perSec = sc.mgStepRate * spread / MeanNpcSkillFactor(sc);
                }
                st.pressAmount = perSec * static_cast<float>(kPressTick) /
                                 (0.5f * static_cast<float>(kPressMin + kPressMax));
                std::uniform_int_distribution<int> presses(kPressMin, kPressMax);
                st.pressesLeft = presses(g_rng);
                st.nextPressAt = now;
            }
            const float amount = st.pressAmount;

            // false: the actor could not pay or is over budget (no target is not a failed press).
            bool held = false;
            const auto arouse = [&](RE::FormID id) {
                auto at = g_actors.find(id);
                RE::Actor* target = ActorFor(id);
                if (at == g_actors.end() || !target || !InScene(sc, id)) {
                    return true;
                }
                // Draining (afterglow): nothing to raise, like no target (ArouseLocked refuses it).
                if (at->second.afterglow && !at->second.dom) {
                    return true;
                }
                if (OverBudget(self, st, RE::ActorValue::kStamina, ArouseCost(&st))) {
                    held = true;
                    return false;
                }
                // Noted like the player's presses (NotePlay): the silence nudge's summary names the latest.
                return ArouseLocked(self, target, at->second, amount, true, fx);
            };
            const auto calm = [&](RE::FormID id) {
                auto at = g_actors.find(id);
                RE::Actor* target = ActorFor(id);
                if (at == g_actors.end() || !target || !InScene(sc, id)) {
                    return true;
                }
                if (OverBudget(self, st, RE::ActorValue::kMagicka, CalmCost(&st))) {
                    held = true;
                    return false;
                }
                return CalmLocked(self, target, at->second, amount, true, fx);
            };

            // The strategy's target, or another actor of the scene when it left.
            const auto targetOf = [&]() {
                return InScene(sc, st.strategyTarget) ? st.strategyTarget : PickOther(sc, st.id, true, false);
            };
            // One press of the strategy; false (with the resource) when the actor could not pay.
            const auto press = [&](RE::ActorValue& spent) {
                switch (st.strategy) {
                case Strategy::kMutual:
                    spent = RE::ActorValue::kStamina;
                    return arouse(PickOther(sc, st.id, true, true));
                case Strategy::kSelfish:
                    spent = RE::ActorValue::kStamina;
                    return arouse(st.id);
                case Strategy::kSelfless:
                    spent = RE::ActorValue::kStamina;
                    return arouse(PickOther(sc, st.id, true, false));
                case Strategy::kDenySelf:
                    spent = RE::ActorValue::kMagicka;
                    return calm(st.id);
                case Strategy::kDenyAll:
                    spent = RE::ActorValue::kMagicka;
                    for (const auto id : sc.actors) {
                        if (!calm(id)) {
                            return false;
                        }
                    }
                    return true;
                case Strategy::kDeny:
                    spent = RE::ActorValue::kMagicka;
                    return calm(targetOf());
                case Strategy::kFocused:
                    spent = RE::ActorValue::kStamina;
                    return arouse(targetOf());
                case Strategy::kDenyOthers:
                    spent = RE::ActorValue::kMagicka;
                    for (const auto id : sc.actors) {
                        if (id != st.id && !calm(id)) {
                            return false;
                        }
                    }
                    return true;
                default:
                    return true;
                }
            };

            while (st.pressesLeft > 0 && st.nextPressAt <= now) {
                --st.pressesLeft;
                st.nextPressAt += kPressGap;
                RE::ActorValue spent = RE::ActorValue::kStamina;
                if (!press(spent)) {
                    st.pressesLeft = 0;
                    st.nextStepAt = now + kRestSecs;
                    const bool stamina = spent == RE::ActorValue::kStamina;
                    if (!held) {
                        webui_log::info("OrgasmEngine: {:#x} out of {} ({:.1f}/{:.1f}), rests {}s", st.id,
                            stamina ? "stamina" : "magicka", CurrentAv(self, spent),
                            stamina ? ArouseCost(&st) : CalmCost(&st), kRestSecs);
                    } else if (!st.budgetHeld) {
                        webui_log::info("OrgasmEngine: {:#x} holds {} ({:.1f}/{:.1f}) at enjoyment {:.1f}", st.id,
                            stamina ? "stamina" : "magicka", CurrentAv(self, spent), MaxAv(self, spent),
                            st.enjoyment);
                    }
                    st.budgetHeld = held;
                    break;
                }
                st.budgetHeld = false;
            }
        }

        bool InGroup(const OrgasmGroupFx& group, RE::FormID id)
        {
            return std::find(group.actors.begin(), group.actors.end(), id) != group.actors.end();
        }

        // Caller holds g_lock. Someone in the scene orgasmed: everyone else at groupJoin or more joins outright,
        // the rest roll once (RollOrgasm, no bonus).
        // Second-to-last stage, and the lead just reached their target or (victim hold) an aggressor orgasmed
        // (the Scene jumps to the final stage): everyone still out rolls again with the stage spike as bonus, so
        // whoever would finish in the final stage goes into this one DN. A fail there is final.
        void JoinGroup(const SceneState& sc, OrgasmGroupFx& group, double now, Effects& fx)
        {
            // Rushing: already gate-passed and narrated for this orgasm; a join would narrate it twice.
            const auto canJoin = [&](RE::FormID id) -> ActorState* {
                if (InGroup(group, id)) {
                    return nullptr;
                }
                auto at = g_actors.find(id);
                if (at == g_actors.end() || at->second.rushing || !CanOrgasmNow(at->second, now)) {
                    return nullptr;
                }
                return &at->second;
            };
            for (const auto id : sc.actors) {
                ActorState* st = canJoin(id);
                if (!st) {
                    continue;
                }
                if (st->enjoyment >= g_settings.groupJoin) {
                    webui_log::info("OrgasmEngine: group join {:#x} enjoyment={:.1f} threshold={:.1f}", id,
                        st->enjoyment, g_settings.groupJoin);
                    Fire(*st, group, false, "group", now, fx);
                    continue;
                }
                float r = 0.0f;
                const bool passed = RollOrgasm(*st, 0.0f, r);
                webui_log::info("OrgasmEngine: group roll {:#x} enjoyment={:.1f} roll=+{:.1f} pass={}", id,
                    st->enjoyment, r, passed);
                if (passed) {
                    Fire(*st, group, false, "group", now, fx);
                }
            }

            // Stage by enjoyment: the primary's orgasm goes to the final stage from any stage (the Scene jumps), and
            // the lead's target no longer applies. Victim scene: the primary's orgasm is not the end (the lead's target
            // opens the Scene's end list on the current stage), so no final roll here.
            const RE::FormID stagePrimary = StageAdvancePrimaryEnjoyment(sc) ? PrimaryOf(sc) : 0;
            const bool primaryFired =
                stagePrimary && !VictimScene(sc) && InGroup(group, stagePrimary) && sc.stage < sc.stageCount;
            const bool timed = sc.baseRate > 0.0f && sc.stageSecs.size() >= 2 && sc.stageCount >= 2 && !sc.leadIn;
            if (!primaryFired && (stagePrimary || !timed || sc.stage != sc.stageCount - 1)) {
                return;
            }
            // Victim hold: an aggressor's orgasm in the second-to-last stage ends the wait (the Scene jumps),
            // whatever the ending target.
            bool aggressorFired = false;
            if (VictimHoldScene(sc)) {
                for (const auto id : group.actors) {
                    const auto at = g_actors.find(id);
                    if (at != g_actors.end() && at->second.role == Role::kAggressor) {
                        aggressorFired = true;
                        break;
                    }
                }
            }
            if (!aggressorFired && !primaryFired) {
                if (sc.endingTarget <= 0 || !InGroup(group, sc.endingLead)) {
                    return;
                }
                const auto lead = g_actors.find(sc.endingLead);
                if (lead == g_actors.end() || lead->second.orgasmCount < sc.endingTarget) {
                    return;
                }
            }
            for (const auto id : sc.actors) {
                ActorState* st = canJoin(id);
                if (!st) {
                    continue;
                }
                float r = 0.0f;
                const bool passed = RollOrgasm(*st, g_settings.stageSpike, r);
                webui_log::info("OrgasmEngine: final roll {:#x} enjoyment={:.1f} bonus={:.1f} roll=+{:.1f} pass={} "
                                "victim_hold={} primary={}",
                    id, st->enjoyment, g_settings.stageSpike, r, passed, aggressorFired, primaryFired);
                if (passed) {
                    Fire(*st, group, false, "group", now, fx);
                } else {
                    st->finalRollFailed = true;
                }
            }
        }

        // Caller holds g_lock. SexLab gender (stageGender): even = male, odd = female; unknown: they.
        const char* PronounOwn(RE::FormID id)
        {
            const auto at = g_actors.find(id);
            const std::int32_t g = at != g_actors.end() ? at->second.stageGender : -1;
            return g < 0 ? "their" : g % 2 == 1 ? "her" : "his";
        }

        // Caller holds g_lock. Queues the group's single Papyrus dispatch.
        void EmitGroup(OrgasmGroupFx&& group, Effects& fx)
        {
            if (group.actors.empty()) {
                return;
            }
            fx.orgasms.push_back(std::move(group));
        }

        // Caller holds g_lock. One mini-game play (arouse / calm press, self included), for GetMiniGameSummary.
        void NotePlay(RE::FormID who, RE::FormID target, bool arouse, double now)
        {
            if (!who || !target) {
                return;
            }
            // The player's presses go on the scene's tally (GetMiniGameSummary), whether they are an actor in it or
            // joined an NPC scene (playerDriven NPC; not an actor there).
            const auto tally = [&](SceneState& sc) {
                if (who == target) {
                    ++(arouse ? sc.playerArouseSelf : sc.playerCalmSelf);
                } else {
                    ++(arouse ? sc.playerArouseOthers : sc.playerCalmOthers)[target];
                }
            };
            auto at = g_actors.find(who);
            if (at == g_actors.end()) {
                if (!IsPlayerFormId(who)) {
                    return;
                }
                for (auto& [id, st] : g_actors) {
                    if (!st.playerDriven) {
                        continue;
                    }
                    if (const auto it = g_scenes.find(st.sid); it != g_scenes.end()) {
                        tally(it->second);
                    }
                    return;
                }
                return;
            }
            ActorState& st = at->second;
            if (IsPlayerFormId(who)) {
                if (const auto it = g_scenes.find(st.sid); it != g_scenes.end()) {
                    tally(it->second);
                }
            }
            if (who == target) {
                (arouse ? st.playArouseSelfAt : st.playCalmSelfAt) = now;
            } else if (arouse) {
                st.playArouseOtherAt = now;
                st.playArouseOther = target;
            } else {
                st.playCalmOtherAt = now;
                st.playCalmOther = target;
            }
        }

        void DispatchShell(const char* fn, RE::BSScript::IFunctionArguments* args)
        {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm) {
                webui_log::error("OrgasmEngine: no VM for {}", fn);
                delete args;
                return;
            }
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            vm->DispatchStaticCall(kShellScript, fn, args, callback);
        }

        void SendModEvent(const EventFx& e)
        {
            const char* name = "SkyrimNet_SexLab_Orgasm";
            switch (e.type) {
            case SKYRIMNET_SEXLAB_API::EngineEventType::kOrgasmDenied:
                name = "SkyrimNet_SexLab_OrgasmDenied";
                break;
            case SKYRIMNET_SEXLAB_API::EngineEventType::kEdge:
                name = "SkyrimNet_SexLab_Edge";
                break;
            default:
                break;
            }
            auto* source = SKSE::GetModCallbackEventSource();
            if (!source) {
                return;
            }
            // strArg "<source>|<acting actor FormID>" so Papyrus listeners get both.
            const std::string str = e.sourceId + "|" + std::to_string(e.source);
            const float num = e.type == SKYRIMNET_SEXLAB_API::EngineEventType::kEdge ? e.value
                                                                                    : static_cast<float>(e.count);
            SKSE::ModCallbackEvent ev{ name, str.c_str(), num, ActorFor(e.target) };
            source->SendEvent(&ev);
        }

        // Game thread. Runs everything collected under the lock.
        void RunEffects(Effects& fx)
        {
            for (const auto& g : fx.orgasms) {
                std::vector<RE::Actor*> actors;
                std::vector<std::int32_t> forced;
                for (std::size_t i = 0; i < g.actors.size(); ++i) {
                    if (auto* a = ActorFor(g.actors[i])) {
                        actors.push_back(a);
                        forced.push_back(i < g.forced.size() ? g.forced[i] : 0);
                    }
                }
                if (actors.empty()) {
                    continue;
                }
                // AnimEngine scenes: the native bridge plays the Scene's part (no SexLab thread).
                if (AnimEngineOrgasm::OwnsActor(actors.front()->GetFormID())) {
                    AnimEngineOrgasm::OnOrgasmGroup(actors, forced, g.individual, g.source, ActorFor(g.allower),
                        ActorFor(g.allowed), g.extras);
                    continue;
                }
                DispatchShell("Effect_OrgasmGroup",
                    RE::MakeFunctionArguments(std::move(actors), std::move(forced), static_cast<bool>(g.individual),
                        RE::BSFixedString(g.source.c_str()), ActorFor(g.allower), ActorFor(g.allowed),
                        RE::BSFixedString(g.extras.c_str())));
            }
            for (const auto& p : fx.gatePasses) {
                std::vector<RE::Actor*> actors;
                for (const auto id : p.actors) {
                    if (auto* a = ActorFor(id)) {
                        actors.push_back(a);
                    }
                }
                if (!actors.empty() && AnimEngineOrgasm::OwnsActor(actors.front()->GetFormID())) {
                    AnimEngineOrgasm::OnGatePassed(actors, p.holdStage);
                } else if (!actors.empty()) {
                    DispatchShell("Effect_GatePassed",
                        RE::MakeFunctionArguments(std::move(actors), static_cast<bool>(p.holdStage),
                            static_cast<std::int32_t>(p.sid)));
                }
            }
            for (const auto& adv : fx.advances) {
                if (auto* a = ActorFor(adv.actor); a && AnimEngineOrgasm::OwnsActor(adv.actor)) {
                    AnimEngineOrgasm::OnAdvanceToFinal(a);
                } else if (a) {
                    DispatchShell("Effect_AdvanceToFinal",
                        RE::MakeFunctionArguments(std::move(a), static_cast<std::int32_t>(adv.sid)));
                }
            }
            for (const auto& m : fx.stageMoves) {
                if (auto* a = ActorFor(m.actor); a && AnimEngineOrgasm::OwnsActor(m.actor)) {
                    AnimEngineOrgasm::OnMoveStage(a, m.stage);
                } else if (a) {
                    DispatchShell("Effect_MoveStage",
                        RE::MakeFunctionArguments(std::move(a), static_cast<std::int32_t>(m.stage),
                            static_cast<std::int32_t>(m.sid)));
                }
            }
            for (const auto& p : fx.stagePunishes) {
                PunishNarrated(ActorFor(p.punisher), p.target, p.method, "body", p.reason, 1, false);
            }
            for (const auto id : fx.stallEnds) {
                if (auto* a = ActorFor(id); a && AnimEngineOrgasm::OwnsActor(id)) {
                    AnimEngineOrgasm::OnStallEnd(a);
                } else if (a) {
                    DispatchShell("Effect_EndStalled", RE::MakeFunctionArguments(std::move(a)));
                }
            }
            for (const auto& m : fx.mirrors) {
                // Mirror: SexLab's enjoyment; AnimEngine scenes have no SexLab thread.
                if (AnimEngineOrgasm::OwnsActor(m.actor)) {
                    continue;
                }
                if (auto* a = ActorFor(m.actor)) {
                    DispatchShell("Effect_Mirror",
                        RE::MakeFunctionArguments(std::move(a), static_cast<std::int32_t>(m.value)));
                }
            }
            for (const auto& d : fx.domSyncs) {
                if (auto* a = ActorFor(d.actor)) {
                    DispatchShell("Effect_DomSync",
                        RE::MakeFunctionArguments(std::move(a), static_cast<float>(d.miniDelta),
                            static_cast<float>(d.daring), static_cast<float>(d.naivety), static_cast<float>(d.share),
                            static_cast<bool>(d.prepay), static_cast<bool>(d.hasPlayer)));
                }
            }
            for (const auto& n : fx.narrations) {
                Narrate(n.eventType, n.msg, ActorFor(n.source), ActorFor(n.target));
            }
            for (const auto& [id, msg] : fx.directs) {
                NarrateDirect(msg, ActorFor(id), nullptr);
            }
            for (const auto& s : fx.strategies) {
                if (auto* a = ActorFor(s.actor)) {
                    DispatchShell("Effect_StrategyChanged",
                        RE::MakeFunctionArguments(std::move(a), ActorFor(s.target), RE::BSFixedString(s.msg.c_str()),
                            RE::BSFixedString(s.observed.c_str()), static_cast<bool>(s.narrate)));
                }
            }
            for (const auto sid : fx.decisionScenes) {
                StrategyDecision::OnSceneReady(sid);
            }
            for (const auto& group : fx.exhausted) {
                std::vector<RE::Actor*> actors;
                for (const auto id : group) {
                    if (auto* a = ActorFor(id)) {
                        actors.push_back(a);
                    }
                }
                if (!actors.empty() && AnimEngineOrgasm::OwnsActor(actors.front()->GetFormID())) {
                    AnimEngineOrgasm::OnExhausted(actors);
                } else if (!actors.empty()) {
                    DispatchShell("Effect_Exhausted", RE::MakeFunctionArguments(std::move(actors)));
                }
            }
            std::vector<SKYRIMNET_SEXLAB_API::EngineEventCallback> callbacks;
            {
                std::lock_guard lock(g_lock);
                for (const auto& [h, cb] : g_callbacks) {
                    callbacks.push_back(cb);
                }
            }
            for (const auto& e : fx.events) {
                SendModEvent(e);
                const SKYRIMNET_SEXLAB_API::EngineEvent ev{ e.type, ActorFor(e.target), ActorFor(e.source),
                    e.sourceId.c_str(), e.value, e.count };
                for (auto* cb : callbacks) {
                    try {
                        cb(ev);
                    } catch (...) {
                        webui_log::error("OrgasmEngine: event callback threw");
                    }
                }
            }
        }

        // Effects produced off the game thread (Papyrus natives, C++ API callers).
        void PostEffects(Effects&& fx)
        {
            if (fx.empty()) {
                return;
            }
            auto shared = std::make_shared<Effects>(std::move(fx));
            SKSE::GetTaskInterface()->AddTask([shared]() { RunEffects(*shared); });
        }

        bool AnyAnimating(const SceneState& sc)
        {
            // AnimEngine scenes: nobody joins SexLabAnimatingFaction; live while the bridge has the scene.
            if (AnimEngineOrgasm::IsAnimEngineSid(sc.sid)) {
                return AnimEngineOrgasm::IsLive(sc.sid);
            }
            if (!g_animatingFaction) {
                g_animatingFaction = RE::TESForm::LookupByEditorID<RE::TESFaction>("SexLabAnimatingFaction");
                if (!g_animatingFaction) {
                    return true;  // cannot tell; keep the scene
                }
            }
            for (const auto id : sc.actors) {
                if (auto* a = ActorFor(id); a && a->IsInFaction(g_animatingFaction)) {
                    return true;
                }
            }
            return false;
        }

        void DropSceneLocked(std::int32_t sid, Effects& /*fx*/)
        {
            const auto it = g_scenes.find(sid);
            if (it == g_scenes.end()) {
                return;
            }
            for (const auto id : it->second.actors) {
                g_styleLevels.erase(id);
                InjuryEngine::ForgetHeals(id);  // Punish / Aid order: heals count for this scene only
                const auto at = g_actors.find(id);
                if (at != g_actors.end() && at->second.sid == sid) {
                    g_actors.erase(at);
                }
            }
            g_announce.erase(sid);
            g_announceSent.erase(sid);
            g_scenes.erase(it);
        }

        // Caller holds g_lock. The primary is stuck on this stage: it punishes the actor holding it back (on Deny against it,
        // Deny all or Deny others), otherwise the next position. Not a player who is playing by hand: their character
        // must not act on its own.
        // Victim scene: an aggressor punishes a victim (a victim never punishes): the ending lead when the engine plays
        // it, else the first such aggressor expected to orgasm; the target is a victim holding it back, else a passive
        // victim, else the first victim.
        void StagePunish(SceneState& sc, const ActorState& stagePrimary, Effects& fx)
        {
            sc.stagePunished = true;
            if (sc.actors.size() < 2) {
                return;
            }
            const bool victimScene = VictimScene(sc);
            const ActorState* punisher = &stagePrimary;
            if (victimScene) {
                punisher = nullptr;
                const auto eligible = [](const ActorState& st) {
                    return st.role == Role::kAggressor && !st.dom && st.orgasmExpected && AiDriven(st);
                };
                if (const auto lead = g_actors.find(sc.endingLead); lead != g_actors.end() && eligible(lead->second) &&
                    std::find(sc.actors.begin(), sc.actors.end(), sc.endingLead) != sc.actors.end()) {
                    punisher = &lead->second;
                }
                for (const auto id : sc.actors) {
                    if (punisher) {
                        break;
                    }
                    if (const auto at = g_actors.find(id); at != g_actors.end() && eligible(at->second)) {
                        punisher = &at->second;
                    }
                }
                if (!punisher) {
                    return;
                }
            }
            const ActorState& primary = *punisher;
            const auto self = std::find(sc.actors.begin(), sc.actors.end(), primary.id);
            if (!AiDriven(primary) || self == sc.actors.end()) {
                return;
            }
            RE::FormID target = 0;
            RE::FormID passiveVictim = 0;
            RE::FormID firstVictim = 0;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (id == primary.id || at == g_actors.end()) {
                    continue;
                }
                const ActorState& st = at->second;
                if (victimScene && st.role != Role::kVictim) {
                    continue;
                }
                if (st.strategy == Strategy::kDenyAll || st.strategy == Strategy::kDenyOthers ||
                    (st.strategy == Strategy::kDeny && st.strategyTarget == primary.id)) {
                    target = id;
                    break;
                }
                if (!firstVictim) {
                    firstVictim = id;
                }
                if (!passiveVictim && st.strategy == Strategy::kPassive) {
                    passiveVictim = id;
                }
            }
            const bool holdsBack = target != 0;
            if (!holdsBack && victimScene) {
                target = passiveVictim ? passiveVictim : firstVictim;
                if (!target) {
                    return;
                }
            } else if (!holdsBack) {
                const auto next = std::next(self);
                target = next != sc.actors.end() ? *next : sc.actors.front();
            }
            const std::string who = NameOf(ActorFor(target));
            const std::string name = NameOf(ActorFor(primary.id));
            std::string reason = holdsBack ? who + " is keeping " + name + " from finishing"
                                           : who + " is not pleasing " + name + " enough";
            webui_log::info("OrgasmEngine: scene {} stage {}/{} stuck for {:.0f}s: {:#x} punishes {:#x} enjoyment={:.1f}",
                sc.sid, sc.stage, sc.stageCount, sc.stageElapsed, primary.id, target, primary.enjoyment);
            fx.stagePunishes.push_back({ primary.id, target, RandomPunishMethod(), std::move(reason) });
        }

        // Caller holds g_lock, each tick. NPC-only scene whose stages follow enjoyment: nobody's enjoyment has reached a
        // new high for stallEndAfter seconds, so the scene ends where it is. A new high, not any rise: an edge cycle
        // (100 -> 99.93 -> 100) would otherwise count forever. following is false with no eligible primary, which also
        // keeps scenes with nobody expected to orgasm out: they never gain. It is also false for a DOM slave primary.
        void StallCheck(SceneState& sc, bool following, bool finalStage, Effects& fx, double now)
        {
            constexpr float kStallMinRise = 0.05f;   // below this, a change is noise
            constexpr double kStallResend = 5.0;
            std::int32_t orgasms = 0;
            bool rushing = false;
            for (const auto id : sc.actors) {
                if (const auto at = g_actors.find(id); at != g_actors.end()) {
                    orgasms += at->second.orgasmCount;
                    rushing = rushing || at->second.rushing;
                }
            }
            const bool orgasmed = orgasms != sc.stallOrgasms;
            sc.stallOrgasms = orgasms;
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                if (at == g_actors.end() || at->second.dom) {
                    continue;
                }
                ActorState& st = at->second;
                // A draining bar (afterglow, Num 4's free drain) takes the mark down with it, so the gain after it
                // counts as new highs.
                if (orgasmed || st.afterglow || st.enjoyment > st.stallMark + kStallMinRise) {
                    st.stallMark = st.enjoyment;
                    sc.stallRiseAt = now;
                }
            }
            if (g_settings.stallEndAfter <= 0.0f || sc.hasPlayer || !following || sc.paused || !sc.staged || finalStage ||
                sc.primaryFinished || sc.endHold || sc.flashVoiceAwait || rushing || sc.stallRiseAt <= 0.0) {
                sc.stallRiseAt = now;
                return;
            }
            const double flat = now - sc.stallRiseAt;
            if (flat < g_settings.stallEndAfter || now < sc.stallEndSentAt + kStallResend || sc.actors.empty()) {
                return;
            }
            sc.stallEndSentAt = now;
            webui_log::info("OrgasmEngine: scene {} no enjoyment increase for {:.0f}s, ending at stage {}/{}", sc.sid, flat,
                sc.stage, sc.stageCount);
            for (const auto id : sc.actors) {
                if (const auto at = g_actors.find(id); at != g_actors.end()) {
                    webui_log::info("OrgasmEngine: scene {} stall {:#x} enjoyment={:.1f} high={:.1f} count={}", sc.sid, id,
                        at->second.enjoyment, at->second.stallMark, at->second.orgasmCount);
                }
            }
            fx.stallEnds.push_back(sc.actors.front());
        }

        // Caller holds g_lock. Stage by enjoyment, each tick: N stages give N-1 equal bands (stage k needs enjoyment >
        // 100 x (k-1) / (N-1)) and the last stage is the orgasm's. Moves both ways, never while paused, in the final
        // stage, once the primary has orgasmed, or while a gate is passing. A move back needs kStageBackMinSecs on the
        // stage, so enjoyment hovering at a threshold cannot flip it every tick. stageFloor: the stage's own timer went
        // past the band; do not undo that. Forward goes one stage at a time, so a band jump (1 -> 4) plays every stage
        // in between instead of cutting straight there (2026-11-15 log: 1 -> 3/5 at once). Each stage plays its clip
        // once first (stageClipSecs; kStageStepMinSecs when unknown, at least that): 2026-12-12, presses took a solo
        // staff scene from stage 1 to the orgasm in 13 s. The orgasm's jump to the final stage is not held.
        // Except a DOM primary's move into the second-to-last stage: one move, since the melt may follow at once.
        void StageFollowPrimary(SceneState& sc, RE::FormID primary, Effects& fx, double now)
        {
            if (sc.paused || !sc.staged || sc.primaryFinished || sc.endHold || sc.stage >= sc.stageCount || sc.gateAwait ||
                sc.victimHoldExpired || (sc.gateDone && sc.stage >= sc.stageCount - 1)) {
                return;
            }
            const auto at = g_actors.find(primary);
            if (at == g_actors.end() || at->second.rushing) {
                return;
            }
            // Num 4's free drain (LeaveLastStage): the stage waits at 1 until the afterglow reaches 0.
            for (const auto id : sc.actors) {
                if (const auto ag = g_actors.find(id); ag != g_actors.end() && ag->second.afterglowFree) {
                    return;
                }
            }
            const ActorState& st = at->second;
            // Not a DOM slave: its level waits on DOM, not on a partner, and a slave does not punish its owner.
            // NPC minigame actions: master and Stuck stage punish both on (default off).
            if (!st.dom && !sc.stagePunished && g_settings.npcMiniGame && g_settings.stagePunish &&
                g_settings.stagePunishAfter > 0.0f &&
                sc.stageElapsed >= g_settings.stagePunishAfter) {
                StagePunish(sc, st, fx);
            }
            const std::int32_t last = sc.stageCount - 1;
            // DOM slave primary: while orgasm is impossible the level's share of 0..kDomCanArouse spreads over stages
            // 1..N-2. The second-to-last stage starts kDomLeadSteps passive arousals before DOM arousal 100 (or at
            // chance > 0): becoming aroused and the melt roll share one StepRoll, so waiting for chance > 0 lost the
            // race (2026-11-28 log: aroused at 19:52:23, melted 2.5 s later at stage 3/5). It is entered in one move.
            // The melt goes to the final stage (primaryFinished). A plain primary uses N-1 equal enjoyment bands.
            std::int32_t band = 0;
            float lead = 0.0f;
            if (st.dom) {
                const std::int32_t impossibleTop = std::max(1, last - 1);
                const float gain = st.domPassiveGain > 0.0f
                                       ? st.domPassiveGain
                                       : kDomStep * (g_settings.domArousalScale +
                                                        (sc.hasPlayer ? g_settings.domArousalScalePlayer : 0.0f));
                lead = kDomArousalCanArouse - kDomLeadSteps * gain;
                band = st.domChance > 0.0f || st.domArousal >= lead
                           ? last
                           : std::clamp(static_cast<std::int32_t>(std::ceil(
                                            st.enjoyment * static_cast<float>(impossibleTop) / kDomCanArouse)),
                                 1, impossibleTop);
            } else {
                band = static_cast<std::int32_t>(std::ceil(st.enjoyment * static_cast<float>(last) / kMaxEnjoyment));
            }
            std::int32_t target = std::clamp(std::max(band, sc.stageFloor), 1, last);
            if (target == sc.stage) {
                sc.stageSnap = false;
            }
            double stepMin = kStageStepMinSecs;
            if (sc.stage >= 1 && static_cast<std::size_t>(sc.stage) <= sc.stageClipSecs.size()) {
                const double clip = sc.stageClipSecs[static_cast<std::size_t>(sc.stage - 1)];
                stepMin = std::max(stepMin, std::min(clip, kStageClipMaxSecs));
            }
            if (target > sc.stage && !(st.dom && target == last)) {
                if (sc.stageElapsed < stepMin) {
                    return;
                }
                target = sc.stage + 1;
            }
            if (target == sc.stage || (target < sc.stage && !sc.stageSnap && sc.stageElapsed < kStageBackMinSecs) ||
                (target == sc.stageMoveTarget && now - sc.stageMoveAt < kStageMoveResend)) {
                return;
            }
            webui_log::info(
                "OrgasmEngine: scene {} stage follows {:#x} enjoyment={:.1f} dom={} chance={:.3f} arousal={:.1f} lead={:.1f} "
                "band={} floor={} clip={:.1f}s on={:.1f}s: {} -> {}/{}",
                sc.sid, primary, st.enjoyment, st.dom, st.domChance, st.domArousal, lead, band, sc.stageFloor, stepMin,
                sc.stageElapsed, sc.stage,
                target, sc.stageCount);
            sc.stageMoveTarget = target;
            sc.stageMoveAt = now;
            fx.stageMoves.push_back({ primary, target, sc.sid });
        }

        // Game thread, every kTickInterval.
        void Tick()
        {
            const double wall = GameNow();
            const bool paused = NarrationQueue::IsPaused();
            // Clamp to two ticks so a save/load hitch credits little.
            const double dt = paused ? 0.0 : std::clamp(wall - g_lastTick, 0.0, 0.5);
            g_lastTick = wall;
            g_gameClock.store(g_gameClock.load() + dt);
            const double now = Now();
            StrategyDecision::Tick();

            Effects fx;
            if (!paused) {
                std::lock_guard lock(g_lock);
                std::vector<std::int32_t> stale;
                for (auto& [sid, sc] : g_scenes) {
                    FlushAnnounces(sc, now, fx);
                    if (!AnyAnimating(sc)) {
                        if (sc.staleSince <= 0.0) {
                            sc.staleSince = now;
                        } else if (now - sc.staleSince > kStaleSceneSeconds) {
                            stale.push_back(sid);
                        }
                        continue;
                    }
                    sc.staleSince = 0.0;
                    VisibilityProbe::Poll(sid, sc.actors, now);
                    if (now - sc.beganAt < kStartGrace) {
                        if (!sc.startGraceLogged) {
                            for (const auto id : sc.actors) {
                                if (const auto at = g_actors.find(id);
                                    at != g_actors.end() && at->second.enjoyment >= g_settings.groupJoin) {
                                    sc.startGraceLogged = true;
                                    webui_log::info("OrgasmEngine: scene {} start grace holds {:#x} at {:.1f}", sid, id,
                                        at->second.enjoyment);
                                }
                            }
                        }
                        continue;
                    }
                    // Ready for NPC steps (StrategyStep's rule): the decision model picks every NPC's opening
                    // strategy now, replacing the role defaults.
                    if (!sc.decisionsStarted && g_settings.miniGame &&
                        (sc.ratesKnown || now - sc.beganAt >= kUntimedGrace)) {
                        sc.decisionsStarted = true;
                        fx.decisionScenes.push_back(sid);
                    }

                    // Passive gain multiplier from the scene style (+ HUD offset). Animation speed is not used.
                    const float speed = kSpeedLevels[EffectiveLevel(sc)];
                    const bool finalStage = sc.stageCount > 0 && sc.stage >= sc.stageCount;
                    // Gate (4a): Together, or a mini-game scene the engine plays alone (aiGate), timed, no LeadIn.
                    const bool timedScene = sc.baseRate > 0.0f && sc.stageSecs.size() >= 2 && sc.stageCount >= 2;
                    const bool engineOff = g_settings.engineOff;
                    const bool together = !g_settings.miniGame && !engineOff;
                    const bool aiGate = g_settings.miniGame && SceneAiDriven(sc);
                    const bool useGate = (together || aiGate) && g_settings.gate && timedScene && !sc.leadIn;
                    // aiGate, last two stages: no orgasm but the gate's (or a forced one), so the gate's is last.
                    const bool gateHeld = aiGate && useGate && sc.stage >= sc.stageCount - 1;
                    // Victim hold: the second-to-last stage waits for an aggressor's orgasm; under aiGate an
                    // aggressor reaching 100 there triggers the gate instead of the stage timer.
                    const bool victimHold = VictimHoldScene(sc);
                    // A victim scene under stage by enjoyment: aggressors also climb to 100 and trigger the gate.
                    const bool victimScene = VictimScene(sc);
                    // Stage by enjoyment: computed each tick, so expectation, no_orgasm and DOM changes apply at once.
                    const RE::FormID stagePrimary = StageAdvancePrimaryEnjoyment(sc) ? PrimaryOf(sc) : 0;
                    if (stagePrimary != sc.stagePrimaryLast) {
                        sc.stagePrimaryLast = stagePrimary;
                        webui_log::info("OrgasmEngine: scene {} stage primary {:#x} femdom={} stage {}/{}", sid,
                            stagePrimary, sc.stageFemdom, sc.stage, sc.stageCount);
                    }
                    if (finalStage && !sc.paused) {
                        sc.finalElapsed += dt;
                    }
                    // Last-stage clock (log only; the afterglow drains at a fixed rate, paused or not).
                    if (InLastStage(sc)) {
                        if (!sc.inLastStage) {
                            sc.inLastStage = true;
                            sc.lastStageElapsed = 0.0;
                            webui_log::info("OrgasmEngine: scene {} last stage at {}/{} ({:.1f}s to drain, end hold {})",
                                sid, sc.stage, sc.stageCount, AfterglowRemaining(sc), sc.endHold);
                        }
                        if (!sc.paused) {
                            sc.lastStageElapsed += dt;
                        }
                    } else if (sc.inLastStage) {
                        // Left by a route that did not clear it (a stage move by another mod, say).
                        ClearAfterglow(sc);
                    }
                    if (sc.stageCount >= 2 && sc.stage == sc.stageCount - 1 && !sc.paused) {
                        sc.penultElapsed += dt;
                    }
                    // Together progress clock: SexLab's stage timer does not run while paused.
                    if (!sc.paused) {
                        sc.stageElapsed += dt;
                        sc.animElapsed += dt;
                    }
                    // Orgasm expectation changed (anyone / only one actor), or a clean / prepare began or ended:
                    // unforced NPCs on the old default move to the new one.
                    const bool expected = AnyExpected(sc);
                    const RE::FormID sole = SoleExpected(sc);
                    if (expected != sc.anyExpected || sole != sc.soleExpected || sc.cleaning != sc.lastCleaning ||
                        sc.preparing != sc.lastPreparing) {
                        // A clean beginning or ending moves everyone (player too), standing orders included
                        // (2026-12-13: DoDo kept Bob's "arouse Bob" through a clean): Passive, then the defaults.
                        // So does a non-sexual edge (nobody / somebody expects an orgasm again) after the start's
                        // setup (2026-12-13: DoDo kept arousing Bob through a cuddle): Non-sexual, then the defaults.
                        const bool cleanOnly = (sc.cleaning && !sc.preparing) != (sc.lastCleaning && !sc.lastPreparing);
                        const bool nonSexualEdge = expected != sc.anyExpected && Now() - sc.beganAt > kRedefaultQuietSecs;
                        const bool cleanEdge = cleanOnly || nonSexualEdge;
                        const bool cleanStart = (cleanOnly && sc.cleaning && !sc.preparing) || (nonSexualEdge && !expected);
                        const char* edgeName = cleanOnly ? "clean" : "non-sexual";
                        sc.anyExpected = expected;
                        sc.soleExpected = sole;
                        sc.lastCleaning = sc.cleaning;
                        sc.lastPreparing = sc.preparing;
                        if (cleanStart) {
                            // Plays before the clean are not its summary.
                            sc.lastSummaryAt = Now();
                        }
                        for (const auto id : sc.actors) {
                            auto at = g_actors.find(id);
                            if (at == g_actors.end() || (!cleanEdge && !AiDriven(at->second))) {
                                continue;
                            }
                            ActorState& st = at->second;
                            const bool onLast = st.strategy == st.lastDefault &&
                                                st.strategyTarget == st.lastDefaultTarget;
                            const bool onDefault = cleanEdge || onLast ||
                                                   (expected ? st.strategy == Strategy::kNonSexual
                                                             : st.strategy == RoleDefault(sc, st) ||
                                                                   st.strategy == Strategy::kPassive);
                            if (cleanEdge && !st.standingKey.empty()) {
                                webui_log::info("OrgasmEngine: {:#x} standing {} '{}' ends: {} {}", id,
                                    st.standingOrder ? "order" : "request", st.standingKey, edgeName,
                                    cleanStart ? "begins" : "ends");
                                st.standingKey.clear();
                                st.standingBy = 0;
                                st.standingText.clear();
                                st.standingOrder = false;
                            }
                            if (cleanEdge) {
                                StrategyDecision::ClearHold(id);
                            }
                            RE::FormID nextTarget = 0;
                            const Strategy next = DefaultStrategy(sc, st, nextTarget);
                            if (onDefault && (next != st.strategy || nextTarget != st.strategyTarget)) {
                                // Expectations set right after the start (Papyrus positions) re-default silently.
                                // Strategies hidden (!NpcPicks): never announced. The player's (clean edge) neither:
                                // they play by hand.
                                const bool announce = NpcPicks() && AiDriven(st) && Now() - sc.beganAt > kRedefaultQuietSecs;
                                ApplyStrategy(sc, st, next, nextTarget, announce, fx);
                                st.lastDefault = next;
                                st.lastDefaultTarget = nextTarget;
                            }
                        }
                    }
                    // Everyone who orgasms in this scene this tick: one group, one message.
                    OrgasmGroupFx group;
                    // Gate passers reaching kRushFireAt: already narrated, so their own group, no join.
                    OrgasmGroupFx rushGroup;
                    // Sex is hard work: a non-victim at the regen floor (-10) ends the scene.
                    std::vector<RE::FormID> exhausted;
                    for (const auto id : sc.actors) {
                        auto at = g_actors.find(id);
                        RE::Actor* actor = ActorFor(id);
                        if (at == g_actors.end() || !actor || sc.paused) {
                            continue;
                        }
                        // Nothing sexual expected: no fatigue until the actor's enjoyment reaches 50.
                        if (sc.anyExpected || at->second.enjoyment >= 50.0f) {
                            ApplyFatigue(sc, at->second, actor, dt, fx);
                        }
                        if (g_settings.staminaFatigue && !sc.exhaustedSent && at->second.role != Role::kVictim &&
                            at->second.regen <= kRegenFloor) {
                            exhausted.push_back(id);
                        }
                    }
                    if (!exhausted.empty()) {
                        sc.exhaustedSent = true;
                        webui_log::info("OrgasmEngine: scene {} ends, {} too tired to continue", sid, exhausted.size());
                        fx.exhausted.push_back(std::move(exhausted));
                    }

                    for (const auto id : sc.actors) {
                        auto at = g_actors.find(id);
                        if (at == g_actors.end()) {
                            continue;
                        }
                        ActorState& st = at->second;
                        if (st.rushing && AnyBlock(st)) {
                            st.rushing = false;
                            webui_log::info("OrgasmEngine: gate rush {:#x} cancelled (blocked) enjoyment={:.1f}", id,
                                st.enjoyment);
                        }
                        // Gate pass: the narration is already out. Climb to kRushHover by the expected voice
                        // start, then finish within kRushFinish in the final stage and fire there (no second
                        // DN). No passive gain or other test meanwhile; a forced request still wins.
                        if (engineOff) {
                            // SexLab owns enjoyment and decides orgasms: no gain, strategy steps or orgasm
                            // test. Only a forced request (WebUI button) fires.
                            st.rushing = false;
                            if (st.pending && st.pendingForce) {
                                Fire(st, group, true, st.pendingSource, now, fx);
                            } else {
                                st.pending = false;
                            }
                        } else if (st.rushing && !(st.pending && st.pendingForce)) {
                            if (finalStage) {
                                // Kept in rushRate so the finish is linear (max keeps the first tick's rate).
                                st.rushRate = std::max(st.rushRate,
                                    static_cast<float>((kRushFireAt - st.enjoyment) / kRushFinish));
                            }
                            st.enjoyment = std::clamp(st.enjoyment + static_cast<float>(st.rushRate * dt), 0.0f,
                                finalStage ? kMaxEnjoyment : kRushHover);
                            if (finalStage && st.enjoyment >= kRushFireAt) {
                                Fire(st, rushGroup, true, "gate", now, fx);
                            }
                        } else if (st.afterglow) {
                            // Last stage: hold until it begins (the jump to the final stage is in flight), then drain
                            // at the fixed rate, Num 5's pause or not (dt is 0 only when the game is paused). Num 4
                            // (afterglowFree): the drain goes on with the stage waiting at 1; at 0 the afterglow
                            // ends and gain resumes. No gain, steps or orgasm test; a forced request still fires.
                            const bool jumping = sc.primaryFinished && !sc.endHold && sc.stage < sc.stageCount;
                            if (!sc.inLastStage && !jumping && !st.afterglowFree) {
                                // Left without ClearAfterglow (should not happen): drop it the same way.
                                st.afterglow = false;
                                st.enjoyment = 0.0f;
                            } else if (sc.inLastStage || st.afterglowFree) {
                                st.enjoyment =
                                    std::max(0.0f, st.enjoyment - AfterglowRate() * static_cast<float>(dt));
                                if (st.afterglowFree && st.enjoyment <= 0.0f && !OrgasmHoldSpeaking(sc, st, now)) {
                                    if (st.holdMark >= 0) {
                                        webui_log::info("OrgasmEngine: {:#x} orgasm hold ended after {:.1f}s at stage "
                                                        "{}/{}, the stages follow again",
                                            id, now - st.holdSince, sc.stage, sc.stageCount);
                                    }
                                    st.afterglow = false;
                                    st.afterglowFree = false;
                                    st.afterglowFrom = 0.0f;
                                    st.holdMark = -1;
                                    webui_log::info("OrgasmEngine: {:#x} afterglow ended at 0", id);
                                }
                            }
                            if (st.pending && st.pendingForce) {
                                st.afterglow = false;
                                Fire(st, group, true, st.pendingSource, now, fx);
                            }
                        } else {
                            // 1. Passive gain. Together (mini-game off): the bonus-shaped curve that reaches 100
                            // at the end of the second-to-last stage. Mini-game (and DOM slaves): fixed rate from
                            // the stage timers, so extra time (repeated stage) or speed adds enjoyment; pausing
                            // the stage advance does not hold gain. Not expected to orgasm: no gain.
                            if (!g_settings.miniGame && !st.dom) {
                                if (st.orgasmExpected) {
                                    ApplyTogetherCurve(sc, st, finalStage);
                                } else {
                                    st.curveP = SceneProgress(sc);
                                }
                            } else {
                                const float rate = PassiveRate(sc, st);
                                const float gain = static_cast<float>(rate * dt) * speed;
                                if (st.dom) {
                                    st.domProgress += gain;
                                    st.domStepAcc += gain;
                                } else {
                                    st.enjoyment = std::clamp(st.enjoyment + gain, 0.0f, kMaxEnjoyment);
                                }
                            }

                            // Mini-game: NPCs play their strategy.
                            StrategyStep(sc, st, now, fx);
                            // aiGate: held below the threshold until the gate rolls (it starts the rush).
                            // Victim hold or victim scene: aggressors climb to 100, which triggers the gate. So does
                            // the primary when stages follow its enjoyment.
                            const bool climbs = (victimHold || victimScene) && st.role == Role::kAggressor;
                            if (gateHeld && !st.dom && id != stagePrimary && !climbs) {
                                st.enjoyment = std::min(st.enjoyment, kRushHover);
                            }

                            // 2. Orgasm test.
                            if (st.pending && st.pendingForce) {
                                Fire(st, group, true, st.pendingSource, now, fx);
                            } else if (st.dom) {
                                // DOM decides: push progress to DOM's arousal in steps (vanilla total spread over
                                // the animation), with a light step roll after each rise. DOM's own full roll
                                // still comes from the OrgasmStart hook or AnimationEnd.
                                st.pending = false;
                                const bool cooling = st.lastOrgasm >= 0.0 && now - st.lastOrgasm < st.cooldown;
                                const bool edging = now < st.edgeUntil;
                                const bool blocked = AnyBlock(st);
                                if (blocked && st.domChance > 0.0f && !st.deniedSent) {
                                    st.deniedSent = true;
                                    fx.events.push_back({ SKYRIMNET_SEXLAB_API::EngineEventType::kOrgasmDenied, st.id,
                                        st.id, "dom", st.enjoyment, st.orgasmCount });
                                }
                                if (st.domChance <= 0.0f) {
                                    st.deniedSent = false;
                                }
                                const double since = now - st.lastDomSyncAt;
                                const bool due = st.domSyncNow || !st.domPrepaid ||
                                                 (since >= kDomSyncInterval && (st.domStepAcc >= kDomStep ||
                                                                                 st.domDelta != 0.0f ||
                                                                                 since >= kDomRefresh));
                                if (due) {
                                    int steps = 0;
                                    while (st.domStepAcc >= kDomStep) {
                                        st.domStepAcc -= kDomStep;
                                        ++steps;
                                    }
                                    const float points = static_cast<float>(steps) * kDomStep;
                                    const float daring = points * g_settings.domArousalScale;
                                    const float naivety = sc.hasPlayer ? points * g_settings.domArousalScalePlayer : 0.0f;
                                    const bool rising = steps > 0 || st.domDelta > 0.0f;
                                    const bool allowRoll = rising && !blocked && !cooling && !edging;
                                    const float share =
                                        allowRoll ? static_cast<float>(steps) * kDomStepShare + st.domShare : 0.0f;
                                    const bool prepay = !st.domPrepaid;
                                    st.domPrepaid = true;
                                    fx.domSyncs.push_back({ id, st.domDelta, daring, naivety, share, prepay, sc.hasPlayer });
                                    st.domPassiveSteps = steps > 0 && st.domDelta == 0.0f && !prepay ? steps : 0;
                                    st.domArousalBeforeSync = st.domArousal;
                                    if (steps > 0 || prepay || st.domDelta != 0.0f) {
                                        webui_log::info(
                                            "OrgasmEngine: dom step {:#x} steps={} progress={:.1f} daring={} naivety={} "
                                            "mini={} share={} prepay={}",
                                            id, steps, st.domProgress, daring, naivety, st.domDelta, share, prepay);
                                    }
                                    st.domDelta = 0.0f;
                                    st.domShare = 0.0f;
                                    st.domSyncNow = false;
                                    st.lastDomSyncAt = now;
                                }
                            } else if (gateHeld) {
                                // aiGate: the gate (end of the second-to-last stage) is the scene's last orgasm;
                                // a request waits for it (the gate passes a pending actor).
                            } else {
                                const bool wants = WantsOrgasm(st, now, false);
                                const bool cooling = st.lastOrgasm >= 0.0 && now - st.lastOrgasm < st.cooldown;
                                const bool edging = now < st.edgeUntil;
                                if (wants && !cooling && !edging) {
                                    if (st.finalRollFailed) {
                                        // Out after the final roll: not a deny, so no event; only force fires.
                                        st.pending = false;
                                    } else if (AnyBlock(st)) {
                                        if (!st.deniedSent) {
                                            st.deniedSent = true;
                                            fx.events.push_back({ SKYRIMNET_SEXLAB_API::EngineEventType::kOrgasmDenied,
                                                st.id, st.id, st.pending ? st.pendingSource : "engine", st.enjoyment,
                                                st.orgasmCount });
                                        }
                                        st.pending = false;
                                    } else {
                                        const std::string source = st.pending ? st.pendingSource : "engine";
                                        Fire(st, group, true, source, now, fx);
                                    }
                                }
                                if (st.enjoyment < kEdgeThreshold) {
                                    st.deniedSent = false;
                                }
                            }
                        }

                        // 3. Mirror into SexLab. Engine off: every kMirrorInterval, so Mirror_Apply pulls
                        // SexLab's value back into the engine instead.
                        const auto rounded = static_cast<std::int32_t>(std::lround(st.enjoyment));
                        if (now - st.lastMirrorAt >= kMirrorInterval &&
                            (engineOff || rounded != st.lastMirrored || now - st.lastMirrorAt >= kMirrorRefresh)) {
                            st.lastMirrored = rounded;
                            st.lastMirrorAt = now;
                            fx.mirrors.push_back({ id, rounded });
                        }
                    }

                    // 4a. Gate (timed, no LeadIn): in the second-to-last stage, `lead` seconds (the measured
                    // DN -> speech time) before its timer ends, or on reaching the final stage first, each
                    // actor who has not orgasmed rolls once (RollOrgasm + stage spike). Passers rush (bars reach
                    // kRushHover by the expected voice) and the Scene narrates them at once and holds the
                    // stage; the voice starting pushes the final stage, where the rush fires the orgasm. All
                    // fail: SexLab advances as normal, no orgasm.
                    // Mini-game under the player's hand: no gate and no safety net, so several orgasms or none.
                    // Together: everyone expected passes the gate (no roll) and finishes together.
                    // aiGate (mini-game, engine plays everyone): earlier orgasms count too; the ending lead
                    // and every aggressor expected to orgasm pass outright (cooldown ignored), a pending
                    // request passes, the rest roll. A victim follows its aggressor's strategy: Focus on it
                    // passes it, Deny it / Deny others keeps it out, anything else rolls.
                    // The gate fires lead + kGateDispatchMargin before the stage timer ends, so the Scene's
                    // hold (tick -> Papyrus -> UpdateTimer) lands before SexLab advances.
                    if (useGate && !sc.gateDone && !sc.endHold && sc.stage >= sc.stageCount - 1) {
                        const bool penultimate = sc.stage == sc.stageCount - 1;
                        const float gateSecs = sc.stageSecs[sc.stageSecs.size() - 2];
                        const double lead = NarrationTiming::EstimateSeconds(g_settings.gateLeadDefault);
                        // Victim hold (aiGate): an aggressor at 100 who can orgasm now, or the Scene's cap
                        // ran out (VictimHoldExpired); not the stage timer.
                        // Stage by enjoyment: the primary at the top who can orgasm now (Together's curve stops at
                        // kRushHover), or the Scene's cap ran out; not the stage timer.
                        bool due = !penultimate;
                        if (penultimate && stagePrimary) {
                            due = sc.victimHoldExpired;
                            const auto at = g_actors.find(stagePrimary);
                            const float top = together ? kRushHover - 0.01f : kMaxEnjoyment;
                            // Victim scene: the primary at the top is not the end (the lead's target is); an
                            // aggressor expected to orgasm at 100 is.
                            if (!due && !victimScene && at != g_actors.end() && at->second.enjoyment >= top &&
                                CanOrgasmNow(at->second, now)) {
                                due = true;
                                webui_log::info("OrgasmEngine: scene {} stage primary {:#x} at {:.1f}, gate", sid,
                                    stagePrimary, at->second.enjoyment);
                            }
                            if (!due && victimScene) {
                                for (const auto id : sc.actors) {
                                    const auto ag = g_actors.find(id);
                                    if (ag != g_actors.end() && ag->second.role == Role::kAggressor && !ag->second.dom &&
                                        ag->second.orgasmExpected && ag->second.enjoyment >= kMaxEnjoyment &&
                                        CanOrgasmNow(ag->second, now)) {
                                        due = true;
                                        webui_log::info("OrgasmEngine: scene {} victim scene: aggressor {:#x} at 100, gate",
                                            sid, id);
                                        break;
                                    }
                                }
                            }
                            if (due && sc.victimHoldExpired) {
                                webui_log::info("OrgasmEngine: scene {} stage hold expired, gate", sid);
                            }
                        } else if (penultimate && aiGate && victimHold) {
                            due = sc.victimHoldExpired;
                            for (const auto id : sc.actors) {
                                const auto at = g_actors.find(id);
                                if (!due && at != g_actors.end() && at->second.role == Role::kAggressor &&
                                    at->second.orgasmExpected && at->second.enjoyment >= kMaxEnjoyment &&
                                    CanOrgasmNow(at->second, now)) {
                                    due = true;
                                    webui_log::info("OrgasmEngine: scene {} victim hold: aggressor {:#x} at 100, gate",
                                        sid, id);
                                }
                            }
                            if (due && sc.victimHoldExpired) {
                                webui_log::info("OrgasmEngine: scene {} victim hold expired, gate", sid);
                            }
                        } else if (penultimate) {
                            due = sc.penultElapsed >= std::max(0.0, gateSecs - lead - kGateDispatchMargin);
                        }
                        if (due) {
                            sc.gateDone = true;
                            GatePassFx pass{ {}, penultimate, sid };
                            // Victims an aggressor is set on forcing to orgasm, or denying.
                            std::vector<RE::FormID> forcedVictims;
                            std::vector<RE::FormID> deniedVictims;
                            if (aiGate) {
                                for (const auto id : sc.actors) {
                                    const auto at = g_actors.find(id);
                                    if (at == g_actors.end() || at->second.role != Role::kAggressor) {
                                        continue;
                                    }
                                    // Deny others: every other actor of the scene is held back.
                                    if (at->second.strategy == Strategy::kDenyOthers) {
                                        for (const auto other : sc.actors) {
                                            if (other != id) {
                                                deniedVictims.push_back(other);
                                            }
                                        }
                                        continue;
                                    }
                                    if (at->second.strategyTarget == 0) {
                                        continue;
                                    }
                                    if (at->second.strategy == Strategy::kFocused) {
                                        forcedVictims.push_back(at->second.strategyTarget);
                                    } else if (at->second.strategy == Strategy::kDeny) {
                                        deniedVictims.push_back(at->second.strategyTarget);
                                    }
                                }
                            }
                            const auto has = [](const std::vector<RE::FormID>& v, RE::FormID id) {
                                return std::find(v.begin(), v.end(), id) != v.end();
                            };
                            for (const auto id : sc.actors) {
                                auto at = g_actors.find(id);
                                if (at == g_actors.end()) {
                                    continue;
                                }
                                ActorState& st = at->second;
                                const bool isLead = aiGate && id == sc.endingLead && sc.endingTarget > 0;
                                const bool isAggressor = aiGate && st.role == Role::kAggressor;
                                const bool victim = aiGate && st.role == Role::kVictim;
                                const bool isPrimary = id == stagePrimary;
                                const bool outright = (isLead && penultimate) || isAggressor || isPrimary;
                                const bool canNow = outright ? !st.dom && !AnyBlock(st) && !st.finalRollFailed &&
                                                                   now >= st.edgeUntil
                                                             : CanOrgasmNow(st, now);
                                if ((st.orgasmCount != 0 && !together && !aiGate) || !st.orgasmExpected ||
                                    st.rushing || !canNow || (victim && has(deniedVictims, id)) ||
                                    std::find(group.actors.begin(), group.actors.end(), id) != group.actors.end() ||
                                    std::find(rushGroup.actors.begin(), rushGroup.actors.end(), id) !=
                                        rushGroup.actors.end()) {
                                    webui_log::info("OrgasmEngine: gate skips {:#x} enjoyment={:.1f} count={} "
                                                    "expected={} dom={} ai_gate={} denied={}",
                                        id, st.enjoyment, st.orgasmCount, st.orgasmExpected, st.dom, aiGate,
                                        victim && has(deniedVictims, id));
                                    continue;
                                }
                                const bool forcedVictim = victim && has(forcedVictims, id);
                                float r = 0.0f;
                                const bool passed = together || isLead || isAggressor || isPrimary || forcedVictim ||
                                                    (aiGate && st.pending) || RollOrgasm(st, g_settings.stageSpike, r);
                                webui_log::info("OrgasmEngine: gate {:#x} enjoyment={:.1f} bonus={:.1f} roll=+{:.1f} "
                                                "pass={} lead={:.2f}s penultimate={} together={} ai_gate={} ending_lead={} "
                                                "aggressor={} forced_victim={}",
                                    id, st.enjoyment, g_settings.stageSpike, r, passed, lead, penultimate, together,
                                    aiGate, isLead, isAggressor, forcedVictim);
                                if (passed) {
                                    st.rushing = true;
                                    st.rushRate = std::max(0.0f, kRushHover - st.enjoyment) / static_cast<float>(lead);
                                    pass.actors.push_back(id);
                                }
                            }
                            // Anyone close (groupJoinFinal) rushes with the passers, repeat orgasms too:
                            // one gate DN for everyone who finishes together.
                            if (!pass.actors.empty()) {
                                for (const auto id : sc.actors) {
                                    if (std::find(pass.actors.begin(), pass.actors.end(), id) != pass.actors.end()) {
                                        continue;
                                    }
                                    auto at = g_actors.find(id);
                                    if (at == g_actors.end()) {
                                        continue;
                                    }
                                    ActorState& st = at->second;
                                    if (!st.orgasmExpected || st.rushing || !CanOrgasmNow(st, now) ||
                                        st.enjoyment < g_settings.groupJoinFinal ||
                                        (st.role == Role::kVictim && has(deniedVictims, id)) ||
                                        std::find(group.actors.begin(), group.actors.end(), id) != group.actors.end() ||
                                        std::find(rushGroup.actors.begin(), rushGroup.actors.end(), id) !=
                                            rushGroup.actors.end()) {
                                        continue;
                                    }
                                    webui_log::info("OrgasmEngine: gate join {:#x} enjoyment={:.1f} count={}", id,
                                        st.enjoyment, st.orgasmCount);
                                    st.rushing = true;
                                    st.rushRate = std::max(0.0f, kRushHover - st.enjoyment) / static_cast<float>(lead);
                                    pass.actors.push_back(id);
                                }
                            }
                            if (!pass.actors.empty()) {
                                // The bars flash from now, so the player sees the orgasm was triggered. The Scene goes
                                // to the final stage at once; GateNarrationSent extends the flash if a voice is expected.
                                for (const auto id : pass.actors) {
                                    if (auto at = g_actors.find(id); at != g_actors.end()) {
                                        at->second.flashUntil = std::max(at->second.flashUntil, now + kGateFlashInitial);
                                    }
                                }
                                sc.flashVoiceActors = pass.actors;
                                sc.flashVoiceAwait = false;
                                fx.gatePasses.push_back(std::move(pass));
                            }
                        }
                    }
                    // The voice for the gate narration started: the flash ends kFlashAfterVoice into it.
                    if (sc.flashVoiceAwait) {
                        if (now >= sc.flashVoiceUntil) {
                            sc.flashVoiceAwait = false;
                            webui_log::info("OrgasmEngine: scene {} no gate voice in time, flash over", sid);
                        } else if (NarrationTiming::StartedSince(sc.flashVoiceMark, sc.actors)) {
                            sc.flashVoiceAwait = false;
                            for (const auto id : sc.flashVoiceActors) {
                                if (auto at = g_actors.find(id); at != g_actors.end()) {
                                    at->second.flashUntil = now + kFlashAfterVoice;
                                }
                            }
                            webui_log::info("OrgasmEngine: scene {} gate voice started, flash ends in {}s", sid,
                                kFlashAfterVoice);
                        }
                    }
                    if (stagePrimary) {
                        // Together, gate off: no orgasm comes before the final stage, so the primary at the curve's
                        // top goes there directly; the safety net finishes it.
                        if (const auto at = g_actors.find(stagePrimary); together && !useGate && !sc.stageFinalSent &&
                            !sc.paused && sc.stage == sc.stageCount - 1 && at != g_actors.end() &&
                            at->second.enjoyment >= kRushHover - 0.01f && CanOrgasmNow(at->second, now)) {
                            sc.stageFinalSent = true;
                            webui_log::info("OrgasmEngine: scene {} stage primary {:#x} at the top, to the final stage",
                                sid, stagePrimary);
                            fx.advances.push_back({ stagePrimary, sid });
                        }
                        StageFollowPrimary(sc, stagePrimary, fx, now);
                    }
                    // A DOM slave's level can sit still for a whole scene: that is not a stall.
                    const auto stallPrimary = g_actors.find(stagePrimary);
                    StallCheck(sc, stallPrimary != g_actors.end() && !stallPrimary->second.dom, finalStage, fx, now);

                    // 4b. Safety net (gate off, or no timers): at 90% of the final stage's timer, each
                    // non-DOM actor at kSafetyMin or more who has not finished. Without timers: at
                    // final-stage entry, everyone when the mini-game is off (the old rule). No LeadIn.
                    if (together && !useGate && finalStage && !sc.finalDone && !sc.leadIn) {
                        const float finalSecs = sc.stageSecs.empty() ? 0.0f : sc.stageSecs.back();
                        const bool timed = sc.baseRate > 0.0f && finalSecs > 0.0f;
                        if (!timed || sc.finalElapsed >= kSafetyAt * finalSecs) {
                            sc.finalDone = true;
                            const float needed = timed || g_settings.miniGame ? kSafetyMin : 0.0f;
                            for (const auto id : sc.actors) {
                                auto at = g_actors.find(id);
                                if (at == g_actors.end()) {
                                    continue;
                                }
                                ActorState& st = at->second;
                                const bool edging = now < st.edgeUntil;
                                const bool calmed = st.lastCalmAt >= sc.finalStageAt;
                                if (st.dom || st.orgasmCount != 0 || AnyBlock(st) || st.finalRollFailed || edging || calmed ||
                                    st.enjoyment < (st.orgasmExpected ? needed : kSafetyMin)) {
                                    webui_log::info("OrgasmEngine: safety net skips {:#x} enjoyment={:.1f} "
                                                    "count={} dom={} edging={} calmed={}",
                                        id, st.enjoyment, st.orgasmCount, st.dom, edging, calmed);
                                    continue;
                                }
                                Fire(st, group, false, "final_stage", now, fx);
                            }
                        }
                    }

                    // 5. Group: anyone orgasmed -> everyone else rolls (JoinGroup), one dispatch.
                    if (!group.actors.empty()) {
                        if (!engineOff) {
                            JoinGroup(sc, group, now, fx);
                        }
                        EmitGroup(std::move(group), fx);
                    }
                    // Gate rush: narrated at the pass; ForceOrgasm only (Orgasm_ApplyGroup source "gate").
                    if (!rushGroup.actors.empty()) {
                        fx.orgasms.push_back(std::move(rushGroup));
                    }
                }
                for (const auto sid : stale) {
                    webui_log::info("OrgasmEngine: scene {} no longer animating, dropped", sid);
                    DropSceneLocked(sid, fx);
                }
            }
            RunEffects(fx);
            AnimEngineOrgasm::Tick(dt);
            Hud::Tick();
        }

        class Interface final : public SKYRIMNET_SEXLAB_API::IOrgasmEngineV2
        {
        public:
            float GetEnjoyment(RE::Actor* a) noexcept override { return OrgasmEngine::GetEnjoyment(a); }
            void SetEnjoyment(RE::Actor* a, float v, const char* s) noexcept override
            {
                OrgasmEngine::SetEnjoyment(a, v, s ? s : "");
            }
            void AddEnjoyment(RE::Actor* a, float d, const char* s) noexcept override
            {
                OrgasmEngine::AddEnjoyment(a, d, s ? s : "");
            }
            bool Arouse(RE::Actor* w, RE::Actor* t, float m) noexcept override { return OrgasmEngine::Arouse(w, t, m); }
            bool Calm(RE::Actor* w, RE::Actor* t, float m) noexcept override { return OrgasmEngine::Calm(w, t, m); }
            void Edge(RE::Actor* a, float sec, const char* s) noexcept override { OrgasmEngine::Edge(a, sec, s ? s : ""); }
            void SetRateModifier(RE::Actor* a, const char* s, float m) noexcept override
            {
                OrgasmEngine::SetRateModifier(a, s ? s : "", m);
            }
            void ClearRateModifier(RE::Actor* a, const char* s) noexcept override
            {
                OrgasmEngine::ClearRateModifier(a, s ? s : "");
            }
            void SetOrgasmBlocked(RE::Actor* a, const char* s, bool b) noexcept override
            {
                OrgasmEngine::SetOrgasmBlocked(a, s ? s : "", b);
            }
            bool IsOrgasmAllowed(RE::Actor* a) noexcept override { return OrgasmEngine::IsOrgasmAllowed(a); }
            void RequestOrgasm(RE::Actor* a, bool f, const char* s) noexcept override
            {
                OrgasmEngine::RequestOrgasm(a, f, s ? s : "");
            }
            std::int32_t GetOrgasmCount(RE::Actor* a) noexcept override { return OrgasmEngine::GetOrgasmCount(a); }
            float GetSecondsSinceOrgasm(RE::Actor* a) noexcept override
            {
                return OrgasmEngine::GetSecondsSinceOrgasm(a);
            }
            bool IsManaged(RE::Actor* a) noexcept override { return OrgasmEngine::IsManaged(a); }
            void SetRates(float p, float ag, float v) noexcept override { OrgasmEngine::SetRates(p, ag, v); }
            std::uint32_t RegisterEventCallback(SKYRIMNET_SEXLAB_API::EngineEventCallback cb) noexcept override
            {
                return OrgasmEngine::RegisterEventCallback(cb);
            }
            void UnregisterEventCallback(std::uint32_t h) noexcept override { OrgasmEngine::UnregisterEventCallback(h); }
            bool SetStrategy(RE::Actor* a, SKYRIMNET_SEXLAB_API::Strategy s, RE::Actor* t) noexcept override
            {
                return OrgasmEngine::SetStrategy(a, static_cast<Strategy>(s), t);
            }
            SKYRIMNET_SEXLAB_API::Strategy GetStrategy(RE::Actor* a) noexcept override
            {
                return static_cast<SKYRIMNET_SEXLAB_API::Strategy>(OrgasmEngine::GetStrategy(a));
            }
        };

        Interface g_interface;

        // ---- co-save helpers ----
        bool WriteString(SKSE::SerializationInterface* intfc, const std::string& s)
        {
            const auto len = static_cast<std::uint32_t>(s.size());
            return intfc->WriteRecordData(len) && (len == 0 || intfc->WriteRecordData(s.data(), len));
        }

        bool ReadString(SKSE::SerializationInterface* intfc, std::string& s)
        {
            std::uint32_t len = 0;
            if (!intfc->ReadRecordData(len) || len > 4096) {
                return false;
            }
            s.resize(len);
            return len == 0 || intfc->ReadRecordData(s.data(), len) == len;
        }
    }

    void Install()
    {
        static std::once_flag once;
        std::call_once(once, []() {
            g_lastTick = GameNow();
            std::thread([]() {
                while (true) {
                    std::this_thread::sleep_for(kTickInterval);
                    if (auto* tasks = SKSE::GetTaskInterface()) {
                        tasks->AddTask([]() { Tick(); });
                    }
                }
            }).detach();
            webui_log::info("OrgasmEngine: tick installed ({} ms)", kTickInterval.count());
        });
    }

    void ReloadConfig()
    {
        LoadStrategies();
        using SexLabNet::GetConfigBool;
        using SexLabNet::GetConfigFloat;
        Settings s;
        s.engineOff = SexLabNet::IsOrgasmEngineDisabled();
        // Engine off: no mode at all, so every mini-game guard (strategies, decisions, gate) is off too.
        s.miniGame = !s.engineOff && SexLabNet::IsMiniGameMode();
        s.passiveRate = GetConfigFloat("sexlab.enjoyment.passive_mult", 0.4f);
        s.aggressorRate = GetConfigFloat("sexlab.enjoyment.aggressor_mult", 0.45f);
        s.victimRate = GetConfigFloat("sexlab.enjoyment.victim_mult", 0.3f);
        s.jitterMin = GetConfigFloat("sexlab.enjoyment.jitter_min", 0.95f);
        s.jitterMax = std::max(s.jitterMin, GetConfigFloat("sexlab.enjoyment.jitter_max", 1.1f));
        s.seedMax = std::clamp(GetConfigFloat("sexlab.enjoyment.seed_max", 25.0f), 0.0f, kMaxEnjoyment);
        s.domArousalScale = GetConfigFloat("sexlab.dom.arousal_scale", 0.2f);
        s.domArousalScalePlayer = GetConfigFloat("sexlab.dom.arousal_scale_player", 0.2f);
        s.arouseAmount = std::max(0.0f, GetConfigFloat("sexlab.minigame.arouse_amount", 2.4f));
        s.calmAmount = std::max(0.0f, GetConfigFloat("sexlab.minigame.calm_amount", 3.2f));
        s.staminaCost = GetConfigFloat("sexlab.minigame.stamina_cost", 8.0f);
        s.magickaCost = GetConfigFloat("sexlab.minigame.magicka_cost", 8.0f);
        s.edgeSeconds = GetConfigFloat("sexlab.minigame.edge_seconds", 4.0f);
        s.randomBonus = GetConfigFloat("sexlab.minigame.random_bonus", 10.0f);
        s.groupJoin = std::clamp(GetConfigFloat("sexlab.enjoyment.group_join", 85.0f), 0.0f, kMaxEnjoyment);
        s.groupJoinFinal =
            std::clamp(GetConfigFloat("sexlab.enjoyment.group_join_final", 90.0f), 0.0f, kMaxEnjoyment);
        s.stageSpike = std::max(0.0f, GetConfigFloat("sexlab.enjoyment.stage_spike", 5.0f));
        s.gate = GetConfigBool("sexlab.ending.gate", true);
        s.gateLeadDefault = std::clamp(GetConfigFloat("sexlab.ending.gate_lead_default", 5.0f), 1.0f, 30.0f);
        s.gateVoiceMax = std::clamp(GetConfigFloat("sexlab.ending.gate_wait_max", 20.0f), 5.0f, 60.0f);
        s.bonusScale = std::max(0.0f, GetConfigFloat("sexlab.enjoyment.bonus_scale", 0.5f));
        s.bonusClamp = std::clamp(GetConfigFloat("sexlab.enjoyment.bonus_clamp", 0.75f), 0.0f, 1.0f);
        s.miniGameBonusMult = std::max(0.0f, GetConfigFloat("sexlab.enjoyment.minigame_bonus_mult", 1.0f));
        s.npcStepMin = std::clamp(GetConfigFloat("sexlab.minigame.npc_step_min", 4.0f), 0.0f, 100.0f);
        s.npcStepMax = std::clamp(GetConfigFloat("sexlab.minigame.npc_step_max", 8.0f), s.npcStepMin, 100.0f);
        s.mutualTarget = std::clamp(GetConfigFloat("sexlab.enjoyment.mutual_target", 87.0f), 50.0f, kMaxEnjoyment);
        s.passiveShare = std::clamp(GetConfigFloat("sexlab.enjoyment.passive_share", 0.3f), 0.0f, 1.0f);
        s.enjoymentBudget = GetConfigBool("sexlab.minigame.enjoyment_budget", true);
        s.stageAdvancePrimaryEnjoyment = GetConfigBool("sexlab.enjoyment.stage_advance_primary_enjoyment", true);
        s.stagePunishAfter = std::max(0.0f, GetConfigFloat("sexlab.enjoyment.stage_punish_after", 15.0f));
        s.stageHoldMax = std::max(0.0f, GetConfigFloat("sexlab.enjoyment.stage_hold_max", 60.0f));
        s.stallEndAfter = std::max(0.0f, GetConfigFloat("sexlab.enjoyment.stall_end_after", 30.0f));
        s.afterglowSeconds = std::clamp(GetConfigFloat("sexlab.ending.afterglow_seconds", 10.0f), 1.0f, 120.0f);
        s.defaultNormal = ParseStrategy(SexLabNet::GetConfigString("sexlab.minigame.default_strategy_normal", "Arouse all"),
            Strategy::kMutual);
        s.defaultAggressor = ParseStrategy(
            SexLabNet::GetConfigString("sexlab.minigame.default_strategy_aggressor", "Arouse self"), Strategy::kSelfish);
        s.defaultVictim = ParseStrategy(SexLabNet::GetConfigString("sexlab.minigame.default_strategy_victim", "Passive"),
            Strategy::kPassive);
        s.decisionStrategy = GetConfigBool("sexlab.minigame.decision_strategy", true);
        s.npcMiniGame = GetConfigBool("sexlab.npc_minigame.enabled", true);
        s.stagePunish = GetConfigBool("sexlab.npc_minigame.stage_punish", false);
        s.decisionMinConfidence =
            std::clamp(GetConfigFloat("sexlab.minigame.decision_min_confidence", 0.6f), 0.0f, 1.0f);
        s.orderBreakConfidence =
            std::clamp(GetConfigFloat("sexlab.minigame.order_break_confidence", 0.9f), 0.0f, 1.0f);
        s.maxSerialPunishRejects =
            std::clamp(SexLabNet::GetConfigInt("sexlab.minigame.max_serial_punishment_rejects", 3), 0, 10);
        {
            std::lock_guard lock(g_lock);
            g_settings = s;
            g_ratesOverridden = false;
        }
        webui_log::info(
            "OrgasmEngine: config minigame={} role mults={}/{}/{} jitter={}-{} seed_max={} dom scale={}/{} arouse={} "
            "calm={} cost={}/{} edge={}s random={} group_join={} group_join_final={} stage_spike={} gate={} gate_lead={}",
            s.miniGame, s.passiveRate, s.aggressorRate, s.victimRate, s.jitterMin, s.jitterMax, s.seedMax,
            s.domArousalScale,
            s.domArousalScalePlayer, s.arouseAmount, s.calmAmount, s.staminaCost, s.magickaCost, s.edgeSeconds,
            s.randomBonus, s.groupJoin, s.groupJoinFinal, s.stageSpike, s.gate, s.gateLeadDefault);
        webui_log::info("OrgasmEngine: config engine_off={} mode={} bonus scale={} clamp={} minigame_bonus={} npc "
                        "press={}-{}x/{}s gap={}s rest={}s step={}-{} mutual_target={} passive_share={} budget={} defaults={}/{}/{} "
                        "stage_by_enjoyment={} punish_after={}s hold_max={}s stall_end={}s afterglow={}s "
                        "max_serial_punish_rejects={} order_break={} npc_minigame={} npc_picks={} stage_punish={}",
            s.engineOff, s.engineOff ? "sexlab" : s.miniGame ? "minigame" : "together", s.bonusScale, s.bonusClamp, s.miniGameBonusMult,
            kPressMin, kPressMax, kPressTick, kPressGap, kRestSecs, s.npcStepMin, s.npcStepMax, s.mutualTarget, s.passiveShare, s.enjoymentBudget, InfoOf(s.defaultNormal).key,
            InfoOf(s.defaultAggressor).key, InfoOf(s.defaultVictim).key, s.stageAdvancePrimaryEnjoyment, s.stagePunishAfter,
            s.stageHoldMax, s.stallEndAfter, s.afterglowSeconds, s.maxSerialPunishRejects, s.orderBreakConfidence,
            s.npcMiniGame, s.decisionStrategy && s.npcMiniGame, s.stagePunish);
    }

    bool IsMiniGameEnabled()
    {
        std::lock_guard lock(g_lock);
        return g_settings.miniGame;
    }

    bool NpcActionAllowed(std::string_view key)
    {
        if (key.empty() || !SexLabNet::GetConfigBool("sexlab.npc_minigame.enabled", true)) {
            return false;
        }
        const std::string path = "sexlab.npc_minigame." + std::string(key) + "_action";
        return SexLabNet::GetConfigBool(path.c_str(), true);
    }

    bool IsEngineDisabled()
    {
        std::lock_guard lock(g_lock);
        return g_settings.engineOff;
    }

    void BeginScene(std::int32_t sid, const std::vector<RE::Actor*>& actors, const std::vector<std::int32_t>& roles,
        const std::vector<float>& seeds, bool hasPlayer)
    {
        Effects fx;
        std::lock_guard lock(g_lock);
        SceneState& sc = g_scenes[sid];
        const bool resumed = !sc.actors.empty();
        if (!resumed) {
            sc.beganAt = Now();
        }
        sc.sid = sid;
        sc.hasPlayer = hasPlayer;
        sc.staleSince = 0.0;

        // Together: everyone rises in lockstep, so newcomers start at the scene's common level (0 at scene start)
        // on the scene's progress, not at their SexLab seed.
        const bool together = !g_settings.miniGame && !g_settings.engineOff;
        float commonLevel = 0.0f;
        if (together) {
            for (const auto old : sc.actors) {
                if (const auto at = g_actors.find(old);
                    at != g_actors.end() && !at->second.dom && !at->second.afterglow) {
                    commonLevel = std::max(commonLevel, at->second.enjoyment);
                }
            }
        }

        std::vector<RE::FormID> ids;
        std::vector<RE::FormID> newcomers;
        for (std::size_t i = 0; i < actors.size(); ++i) {
            RE::Actor* a = actors[i];
            if (!a) {
                continue;
            }
            const RE::FormID id = a->GetFormID();
            ids.push_back(id);
            auto [it, inserted] = g_actors.try_emplace(id);
            ActorState& st = it->second;
            if (!inserted && st.sid != sid) {
                // Moved from another scene: start fresh here. The old scene still listing the actor means two SexLab
                // threads hold it (2026-11-11 log): state flips each resume, so say so.
                if (const auto old = g_scenes.find(st.sid); old != g_scenes.end() &&
                    std::find(old->second.actors.begin(), old->second.actors.end(), id) != old->second.actors.end()) {
                    webui_log::warn("OrgasmEngine: {:#x} moved from live scene {} to scene {}: in two threads", id,
                        st.sid, sid);
                }
                st = ActorState{};
                inserted = true;
            }
            st.id = id;
            st.sid = sid;
            if (st.stageGender < 0) {
                st.stageGender = IsFemale(a) ? 1 : 0;  // SetStageInputs refines it (creatures)
            }
            st.role = i < roles.size() ? static_cast<Role>(std::clamp(roles[i], 0, 2)) : Role::kNormal;
            st.cooldown = OrgasmCooldown(a);
            if (inserted) {
                newcomers.push_back(id);
                // SexLab's starting enjoyment comes from arousal (P+ BaseEnjoyment): an aroused actor can start near
                // 80 and orgasm in seconds (2026-12-01 log: player seeded 79, came at stage 1/5). Capped by seed_max.
                // DOM slaves are reset from DOM's level (SetDomMeter).
                const float sexlabSeed = i < seeds.size() ? seeds[i] : 0.0f;
                if (together) {
                    st.enjoyment = commonLevel;
                    st.curveP = SceneProgress(sc);
                } else {
                    st.enjoyment = std::clamp(sexlabSeed, 0.0f, std::min(kMaxEnjoyment, g_settings.seedMax));
                }
                std::uniform_real_distribution<float> jitter(g_settings.jitterMin, g_settings.jitterMax);
                st.jitter = jitter(g_rng);
                webui_log::info("OrgasmEngine: {:#x} jitter {:.3f} seed {:.1f} (sexlab {:.1f})", id, st.jitter,
                    st.enjoyment, sexlabSeed);
            }
        }
        // Actors that left the scene.
        for (const auto old : sc.actors) {
            if (std::find(ids.begin(), ids.end(), old) == ids.end()) {
                const auto at = g_actors.find(old);
                if (at != g_actors.end() && at->second.sid == sid) {
                    g_styleLevels.erase(old);
                    g_actors.erase(at);
                }
            }
        }
        if (sc.actors != ids) {
            static std::uint64_t s_generation = 0;
            sc.generation = ++s_generation;
        }
        sc.actors = std::move(ids);
        // Scene style: Papyrus pushed it per actor before this call (ApplyStyleLevel runs before Engine_BeginScene).
        if (!sc.actors.empty()) {
            if (const auto lv = g_styleLevels.find(sc.actors.front()); lv != g_styleLevels.end()) {
                sc.styleLevel = lv->second;
            }
        }
        // Role defaults for new actors (after the roster, so scene-size checks see everyone). Not announced.
        for (const auto id : newcomers) {
            if (auto at = g_actors.find(id); at != g_actors.end()) {
                // Sticky auto play: on before the default, so the player gets the role default, not Passive.
                if (g_autoPlaySticky && IsPlayerFormId(id)) {
                    at->second.autoPlay = true;
                    webui_log::info("OrgasmEngine: auto play on (scene {}, sticky)", sid);
                }
                TakeDefault(sc, at->second);
                RE::Actor* actor = ActorFor(id);
                webui_log::info("OrgasmEngine: {:#x} default strategy {} target {:#x} stamina={:.0f}/{:.0f} magicka={:.0f}/{:.0f}", id,
                    InfoOf(at->second.strategy).key, at->second.strategyTarget, CurrentAv(actor, RE::ActorValue::kStamina),
                    MaxAv(actor, RE::ActorValue::kStamina), CurrentAv(actor, RE::ActorValue::kMagicka),
                    MaxAv(actor, RE::ActorValue::kMagicka));
            }
        }
        PostEffects(std::move(fx));
        webui_log::info("OrgasmEngine: {} scene {} actors={} player={}", resumed ? "resumed" : "began", sid,
            sc.actors.size(), hasPlayer);
    }

    void SetStage(std::int32_t sid, std::int32_t stage, std::int32_t stageCount)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return;
        }
        SceneState& sc = it->second;
        const bool changed = sc.stage != stage || sc.stageCount != stageCount;
        const bool stageMode = StageAdvancePrimaryEnjoyment(sc);
        // Stage by enjoyment: anything but our own move went forward (the stage's timer, SexLab's key): stay there.
        if (stageMode && sc.staged && stage > sc.stage && (sc.stageMoveTarget == 0 || stage > sc.stageMoveTarget)) {
            sc.stageFloor = stage;
            webui_log::info("OrgasmEngine: scene {} stage {}/{} not moved by enjoyment: floor", sid, stage, stageCount);
        }
        // The player stepped back off the final stage: Num 5 and the orgasm's jump work again.
        const bool backFromFinal =
            stageCount == sc.stageCount && sc.stage >= stageCount && stage < stageCount && StageAdvanceEligible(sc);
        if (backFromFinal) {
            sc.primaryFinished = false;
            ClearAfterglow(sc);
            webui_log::info("OrgasmEngine: scene {} stage {}/{} back from the final stage", sid, stage, stageCount);
        }
        if (changed) {
            sc.stageElapsed = 0.0;
            sc.stagePunished = false;
            sc.stageMoveTarget = 0;
            sc.stageMoveAt = 0.0;
            sc.stageFinalSent = false;
        }
        // Stage advance in the same animation: a small enjoyment spike (SexLab's stage term). Together: the
        // curve already holds the stage term (only DOM slaves, on the passive rate, still get it).
        // Stage by enjoyment: first entry only, or each re-advance after a move back would give free enjoyment.
        if (sc.staged && stageCount == sc.stageCount && stage > sc.stage && g_settings.stageSpike > 0.0f &&
            (!stageMode || stage > sc.spikedThrough)) {
            for (const auto id : sc.actors) {
                auto at = g_actors.find(id);
                // A draining bar (last stage) only goes down: the jump to the final stage must not raise it.
                if (at == g_actors.end() || !at->second.orgasmExpected || at->second.afterglow) {
                    continue;
                }
                ActorState& st = at->second;
                if (st.dom) {
                    st.domProgress += g_settings.stageSpike;
                    st.domStepAcc += g_settings.stageSpike;
                } else if (g_settings.miniGame) {
                    st.enjoyment = std::clamp(st.enjoyment + g_settings.stageSpike, 0.0f, kMaxEnjoyment);
                }
            }
            webui_log::info("OrgasmEngine: scene {} stage {}/{} stage spike +{}", sid, stage, stageCount,
                g_settings.stageSpike);
        }
        sc.staged = true;
        sc.spikedThrough = std::max(sc.spikedThrough, stage);
        if (changed && stageCount >= 2 && stage == stageCount - 1) {
            sc.penultElapsed = 0.0;
        }
        if (stageCount >= 2 && (stage < stageCount - 1 || backFromFinal)) {
            // Back before the last two stages (stage by enjoyment: back off the final stage): the gate rolls again;
            // a pending rush / wait and a failed final roll are dropped.
            for (const auto id : sc.actors) {
                if (auto at = g_actors.find(id); at != g_actors.end()) {
                    if (sc.gateDone || sc.gateAwait) {
                        at->second.rushing = false;
                    }
                    at->second.finalRollFailed = false;
                }
            }
            sc.gateDone = false;
            sc.gateAwait = false;
            sc.flashVoiceAwait = false;
            sc.victimHoldExpired = false;
        }
        if (stageCount > 0 && stage >= stageCount) {
            sc.gateAwait = false;  // final stage reached (voice, SexLab's timer or a manual advance)
        }
        sc.stage = stage;
        sc.stageCount = stageCount;
        if (stageCount > 0 && stage < stageCount) {
            sc.finalDone = false;
        }
        if (changed && stageCount > 0 && stage >= stageCount) {
            sc.finalStageAt = Now();
            sc.finalElapsed = 0.0;
        }
        if (changed) {
            VisibilityProbe::Snapshot(sid, "stage", stage, stageCount, sc.actors);
        }
    }

    void SetStageTimers(std::int32_t sid, const std::vector<float>& stageSecs, bool leadIn)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return;
        }
        SceneState& sc = it->second;
        // Real timers: NPC steps may start. SexLab's are empty at first (StrategyStep's untimed grace covers
        // scenes that never send any).
        if (!stageSecs.empty()) {
            sc.ratesKnown = true;
        }
        if (sc.stageSecs == stageSecs && sc.leadIn == leadIn) {
            return;
        }
        ApplyStageTimers(sc, stageSecs, leadIn);
        CalibrateMiniGame(sc);
        // New animation: the Together curve starts over from each actor's current enjoyment.
        sc.stageElapsed = 0.0;
        for (const auto id : sc.actors) {
            if (auto at = g_actors.find(id); at != g_actors.end()) {
                at->second.curveP = 0.0f;
            }
        }
        webui_log::info("OrgasmEngine: scene {} stages={} leadIn={} targetSecs={:.1f} baseRate={:.3f}/s{} regen={:.1f}/min",
            sid, stageSecs.size(), leadIn, sc.targetSecs, sc.baseRate > 0.0f ? sc.baseRate : kFallbackRate,
            sc.baseRate > 0.0f ? "" : " (fallback)",
            sc.regenRate > 0.0f ? sc.regenRate * 60.0f : g_settings.regenDecay);
    }

    void SetScenePaused(std::int32_t sid, bool paused)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it != g_scenes.end() && it->second.paused != paused) {
            it->second.paused = paused;
            webui_log::info("OrgasmEngine: scene {} {}", sid, paused ? "paused" : "resumed");
        }
    }

    void SetSceneCleaning(std::int32_t sid, bool cleaning)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it != g_scenes.end() && it->second.cleaning != cleaning) {
            it->second.cleaning = cleaning;
            webui_log::info("OrgasmEngine: scene {} cleaning {}", sid, cleaning);
        }
    }

    void SetScenePreparing(std::int32_t sid, bool preparing)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it != g_scenes.end() && it->second.preparing != preparing) {
            it->second.preparing = preparing;
            webui_log::info("OrgasmEngine: scene {} preparing {}", sid, preparing);
        }
    }

    void SetSceneIntent(std::int32_t sid, const std::string& intent)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it != g_scenes.end() && it->second.intent != intent) {
            it->second.intent = intent;
            webui_log::info("OrgasmEngine: scene {} intent '{}'", sid, intent);
        }
    }

    void GateNarrationSent(std::int32_t sid, std::int64_t mark)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end() || it->second.flashVoiceActors.empty()) {
            return;
        }
        SceneState& sc = it->second;
        const double now = Now();
        sc.flashVoiceMark = mark >= 0 ? static_cast<std::uint64_t>(mark) : NarrationTiming::SpeakerMark();
        sc.flashVoiceUntil = now + g_settings.gateVoiceMax;
        sc.flashVoiceAwait = true;
        for (const auto id : sc.flashVoiceActors) {
            if (auto at = g_actors.find(id); at != g_actors.end()) {
                at->second.flashUntil = std::max(at->second.flashUntil, sc.flashVoiceUntil);
            }
        }
        webui_log::info("OrgasmEngine: scene {} gate narration sent, flashing until speech (mark {})", sid,
            sc.flashVoiceMark);
    }

    std::vector<RE::FormID> SceneActors(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it == g_scenes.end() ? std::vector<RE::FormID>{} : it->second.actors;
    }

    bool IsGateScene(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return false;
        }
        const SceneState& sc = it->second;
        // Same test as Tick's aiGate && useGate.
        const bool timedScene = sc.baseRate > 0.0f && sc.stageSecs.size() >= 2 && sc.stageCount >= 2;
        return g_settings.miniGame && g_settings.gate && SceneAiDriven(sc) && timedScene && !sc.leadIn;
    }

    bool IsVictimHoldScene(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && VictimHoldScene(it->second);
    }

    bool IsVictimScene(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && VictimScene(it->second);
    }

    void SetEndHold(std::int32_t sid, bool on)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end() || it->second.endHold == on) {
            return;
        }
        SceneState& sc = it->second;
        sc.endHold = on;
        if (on) {
            // No gate on the way out either; a new animation re-arms it (SetStage).
            sc.gateDone = true;
            sc.stageMoveTarget = 0;
            sc.stageMoveAt = 0.0;
        } else {
            ClearAfterglow(sc);
        }
        webui_log::info("OrgasmEngine: scene {} end hold {} at stage {}/{}", sid, on, sc.stage, sc.stageCount);
    }

    bool IsEndHold(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && it->second.endHold;
    }

    bool IsPrimaryFinished(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && it->second.primaryFinished;
    }

    bool IsLastStage(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && InLastStage(it->second);
    }

    std::int32_t LeaveLastStage(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return 0;
        }
        SceneState& sc = it->second;
        // Num 4 in the last stage: back to following enjoyment (never timers). The orgasmed actors keep draining
        // (afterglowFree) at stage 1; at 0 the afterglow ends, gain resumes and the stages follow it again.
        for (const auto id : sc.actors) {
            if (auto at = g_actors.find(id); at != g_actors.end() && at->second.afterglow) {
                at->second.afterglowFree = true;
            }
        }
        sc.endHold = false;
        sc.primaryFinished = false;
        sc.stageEnjoymentOff = false;
        sc.inLastStage = false;
        sc.lastStageElapsed = 0.0;
        sc.gateDone = false;
        sc.gateAwait = false;
        sc.stageFloor = 0;
        sc.stageSnap = true;
        sc.stageMoveTarget = 0;
        sc.stageMoveAt = 0.0;
        // Back to stage 1: the stages wait there while the orgasmed actors drain (StageFollowPrimary skips a scene
        // with a free drain) and follow enjoyment again once it reaches 0. The engine does not move off the final
        // stage itself, so the Scene moves there.
        const std::int32_t target = sc.stageCount >= 2 ? 1 : 0;
        webui_log::info("OrgasmEngine: scene {} left the last stage at {}/{}: stages wait at {} for the drain", sid,
            sc.stage, sc.stageCount, target);
        return target;
    }

    void VictimHoldExpired(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end() || it->second.victimHoldExpired) {
            return;
        }
        it->second.victimHoldExpired = true;
        webui_log::info("OrgasmEngine: scene {} victim hold cap reached", sid);
    }

    void SetStageInputs(std::int32_t sid, const std::vector<RE::Actor*>& positions,
        const std::vector<std::int32_t>& genders, bool femdom, const std::string& registry)
    {
        // Before g_lock: a cache miss reads the stage clips (HKX files).
        std::vector<float> clips = AniDescriber::StageClipSeconds(registry);
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return;
        }
        SceneState& sc = it->second;
        for (std::size_t i = 0; i < positions.size() && i < genders.size(); ++i) {
            if (auto* st = Find(positions[i])) {
                st->stageGender = genders[i];
            }
        }
        if (!sc.stageInputsKnown) {
            // Scene start, or the first send after a load (nothing here is saved): rebuild what the stage implies.
            sc.spikedThrough = std::max(sc.spikedThrough, sc.stage);
            sc.animElapsed = sc.stageElapsed;
            for (std::int32_t i = 0; i < sc.stage - 1 && i < static_cast<std::int32_t>(sc.stageSecs.size()); ++i) {
                sc.animElapsed += std::max(0.0f, sc.stageSecs[static_cast<std::size_t>(i)]);
            }
        } else if (sc.stageRegistry != registry) {
            sc.stageFloor = 0;
            sc.stageSnap = false;
            sc.spikedThrough = 0;
            sc.stageMoveTarget = 0;
            sc.stageMoveAt = 0.0;
            sc.stagePunished = false;
            sc.stageFinalSent = false;
            sc.animElapsed = 0.0;
            if (sc.stageEnjoymentOff || sc.primaryFinished) {
                webui_log::info("OrgasmEngine: scene {} new animation: stages follow enjoyment again", sid);
            }
            sc.stageEnjoymentOff = false;
            sc.primaryFinished = false;
            sc.endHold = false;
            ClearAfterglow(sc, true);
        }
        if (!sc.stageInputsKnown || sc.stageFemdom != femdom || sc.stageRegistry != registry) {
            webui_log::info("OrgasmEngine: scene {} stage inputs animation '{}' femdom={}", sid, registry, femdom);
        }
        sc.stageInputsKnown = true;
        sc.stageClipSecs = std::move(clips);
        sc.stageFemdom = femdom;
        sc.stageRegistry = registry;
    }

    bool StageInputsKnown(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && it->second.stageInputsKnown;
    }

    bool IsStageAdvancePrimaryEnjoyment(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && StageAdvancePrimaryEnjoyment(it->second);
    }

    // Stages are set to follow enjoyment, but nobody in this scene is expected to orgasm (a nonsexual kiss or
    // cuddle): no primary, so nothing moves the stage. Papyrus (Scene.Victim_StageStart) advances it on
    // StageHoldCap instead; with SexLab's AutoAdvance off an untimed stage otherwise waits forever (2026-11-13 log).
    // False after a manual move or Num 5 to timers (stageEnjoymentOff).
    bool IsStageNoPrimary(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return false;
        }
        const SceneState& sc = it->second;
        return g_settings.stageAdvancePrimaryEnjoyment && !g_settings.engineOff && !sc.stageEnjoymentOff &&
               sc.stageInputsKnown && !sc.leadIn && sc.stageCount >= 2 && PrimaryOf(sc) == 0;
    }

    bool IsStageAuto(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc && StageAdvancePrimaryEnjoyment(*sc) && !sc->primaryFinished && !sc->endHold &&
               sc->stage < sc->stageCount;
    }

    const char* StageModeOf(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        if (!sc) {
            return "";
        }
        if (g_settings.stageAdvancePrimaryEnjoyment && InLastStage(*sc)) {
            return "last";
        }
        if (StageAdvancePrimaryEnjoyment(*sc) && !sc->primaryFinished && !sc->endHold && sc->stage < sc->stageCount) {
            return "enjoy";
        }
        return "timer";
    }

    RE::FormID GetStagePrimary(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && StageAdvancePrimaryEnjoyment(it->second) ? PrimaryOf(it->second) : 0;
    }

    float StageHoldCap(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end() || g_settings.stageHoldMax <= 0.0f) {
            return 0.0f;
        }
        const SceneState& sc = it->second;
        const auto i = static_cast<std::size_t>(std::max(0, sc.stage - 1));
        const float timer = i < sc.stageSecs.size() ? sc.stageSecs[i] : 0.0f;
        // Nobody can orgasm (cuddle, all no-orgasm): there is no enjoyment to wait for, so the stage runs its own
        // timer (2026-11-15: Ace_Spooning sat on stage 1 past 45 s waiting on the 60 s cap).
        if (PrimaryOf(sc) == 0 && timer > 0.0f) {
            return timer;
        }
        // A DOM slave primary: the stages wait on DOM (impossible -> 1..N-2, possible -> N-1, melt -> final), so no
        // cap pushes a held stage past what DOM allows.
        if (const auto pa = g_actors.find(PrimaryOf(sc)); pa != g_actors.end() && pa->second.dom) {
            return 0.0f;
        }
        // The player is in the scene or drives one of its actors (2026-11-18): no cap, the stages move by enjoyment
        // (or the stage keys) only. Same test as PlayerScene, which is defined further down.
        bool player = sc.hasPlayer;
        for (const auto id : sc.actors) {
            if (const auto at = g_actors.find(id); !player && at != g_actors.end() && at->second.playerDriven) {
                player = true;
            }
        }
        if (player && PrimaryOf(sc) != 0) {
            return 0.0f;
        }
        return std::max(g_settings.stageHoldMax, timer);
    }

    void DisableStageAdvancePrimaryEnjoyment(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end() || it->second.stageEnjoymentOff) {
            return;
        }
        it->second.stageEnjoymentOff = true;
        it->second.stageSnap = false;
        webui_log::info("OrgasmEngine: scene {} stages on timers until Num 5 or a new animation", sid);
    }

    void EnableStageAdvancePrimaryEnjoyment(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end() || !it->second.stageEnjoymentOff) {
            return;
        }
        SceneState& sc = it->second;
        sc.stageEnjoymentOff = false;
        // The next tick goes to the primary's band, either way.
        sc.stageFloor = 0;
        sc.stageSnap = true;
        sc.stageMoveTarget = 0;
        sc.stageMoveAt = 0.0;
        webui_log::info("OrgasmEngine: scene {} stages follow enjoyment again, from stage {}/{}", sid, sc.stage,
            sc.stageCount);
    }

    bool CanStageAdvancePrimaryEnjoyment(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && CanStageAdvance(it->second);
    }

    bool CanStageAdvancePrimaryEnjoyment(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc && CanStageAdvance(*sc);
    }

    bool IsSceneIdPaused(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        return it != g_scenes.end() && it->second.paused;
    }

    void SetEndingTarget(std::int32_t sid, RE::Actor* lead, std::int32_t target)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return;
        }
        SceneState& sc = it->second;
        const RE::FormID id = lead ? lead->GetFormID() : 0;
        const std::int32_t value = id ? std::max(0, target) : 0;
        if (sc.endingLead != id || sc.endingTarget != value) {
            sc.endingLead = id;
            sc.endingTarget = value;
            webui_log::info("OrgasmEngine: scene {} ending lead {:#x} target {}", sid, id, value);
        }
    }

    std::string GetMiniGameSummary(RE::Actor* anyInScene)
    {
        std::lock_guard lock(g_lock);
        const auto* anchor = Find(anyInScene);
        SceneState* sc = anchor ? SceneOf(*anchor) : nullptr;
        if (!sc) {
            return "";
        }
        // Plays since the last summary, at most kSummaryMaxAge old: one sentence per actor, from their latest play.
        constexpr double kSummaryMaxAge = 30.0;
        const double now = Now();
        const double since = std::max(sc->lastSummaryAt, now - kSummaryMaxAge);
        std::string out;
        for (const auto id : sc->actors) {
            const auto at = g_actors.find(id);
            if (at == g_actors.end()) {
                continue;
            }
            const ActorState& st = at->second;
            // The player is reported from the scene's tally below. NPCs only while they may pick strategies
            // (NpcPicks off: they play Arouse all on their own, which is no choice of theirs to narrate).
            if (IsPlayerFormId(id) || (AiDriven(st) && !NpcPicks())) {
                continue;
            }
            const bool arouseSelf = st.playArouseSelfAt > since;
            const bool calmSelf = st.playCalmSelfAt > since;
            const bool arouseOther = st.playArouseOtherAt > since && st.playArouseOther;
            const bool calmOther = st.playCalmOtherAt > since && st.playCalmOther;
            if (!arouseSelf && !calmSelf && !arouseOther && !calmOther) {
                continue;
            }
            const std::string a = NameOf(ActorFor(id));
            if (a.empty()) {
                continue;
            }
            // The latest play decides; arousing both self and another in the window (or an NPC on Mutual) is mutual.
            double latest = -1.0;
            int kind = 0;  // 1 arouse self, 2 arouse other, 3 calm self, 4 calm other
            const auto consider = [&](bool on, double t, int k) {
                if (on && t > latest) {
                    latest = t;
                    kind = k;
                }
            };
            consider(arouseSelf, st.playArouseSelfAt, 1);
            consider(arouseOther, st.playArouseOtherAt, 2);
            consider(calmSelf, st.playCalmSelfAt, 3);
            consider(calmOther, st.playCalmOtherAt, 4);
            const bool mutual = (kind == 1 || kind == 2) &&
                                ((arouseSelf && arouseOther) || (AiDriven(st) && st.strategy == Strategy::kMutual));
            std::string line;
            if (mutual) {
                line = a + " focused on mutual pleasure.";
            } else if (kind == 1) {
                line = a + " focused on " + PronounOwn(id) + " own pleasure.";
            } else if (kind == 2) {
                const std::string b = NameOf(ActorFor(st.playArouseOther));
                line = b.empty() ? "" : a + " focused on " + b + "'s pleasure.";
            } else if (kind == 3) {
                line = a + " resisted " + PronounOwn(id) + " orgasm.";
            } else {
                const std::string b = NameOf(ActorFor(st.playCalmOther));
                line = b.empty() ? "" : a + " held back " + b + "'s orgasm.";
            }
            if (!line.empty()) {
                out += (out.empty() ? "" : " ") + line;
            }
        }
        // The player (an actor here or joined): every press since the last summary, present tense. Calm part, then
        // arouse part: "Bob resists his orgasm, while focusing on DoDo's pleasure." Nothing when they did not play.
        {
            auto* player = RE::PlayerCharacter::GetSingleton();
            const std::string a = NameOf(player);
            if (!a.empty()) {
                const auto* base = player->GetActorBase();
                const std::string own =
                    base && base->GetSex() == RE::SEX::kFemale ? "her" : "his";
                // The others' part: one named actor, or "everyone" when presses went to 2+ others.
                const auto others = [&](const std::map<RE::FormID, int>& m) -> std::string {
                    if (m.empty()) {
                        return "";
                    }
                    if (m.size() > 1) {
                        return "everyone";
                    }
                    return NameOf(ActorFor(m.begin()->first));
                };
                std::string arousePart;
                {
                    const std::string o = others(sc->playerArouseOthers);
                    const bool self = sc->playerArouseSelf > 0;
                    if (self && !o.empty()) {
                        arousePart = "mutual pleasure";
                    } else if (!o.empty()) {
                        arousePart = (o == "everyone" ? std::string("everyone else") : o) + "'s pleasure";
                    } else if (self) {
                        arousePart = own + " own pleasure";
                    }
                }
                std::string calmPart;
                {
                    const std::string o = others(sc->playerCalmOthers);
                    const bool self = sc->playerCalmSelf > 0;
                    if (self && !o.empty()) {
                        calmPart = "holds back everyone's orgasm";
                    } else if (!o.empty()) {
                        calmPart = "holds back " + o + "'s orgasm";
                    } else if (self) {
                        calmPart = "resists " + own + " orgasm";
                    }
                }
                std::string line;
                if (!calmPart.empty() && !arousePart.empty()) {
                    line = a + " " + calmPart + ", while focusing on " + arousePart + ".";
                } else if (!calmPart.empty()) {
                    line = a + " " + calmPart + ".";
                } else if (!arousePart.empty()) {
                    line = a + " focuses on " + arousePart + ".";
                }
                if (!line.empty()) {
                    out += (out.empty() ? "" : " ") + line;
                }
            }
            sc->playerArouseSelf = 0;
            sc->playerCalmSelf = 0;
            sc->playerArouseOthers.clear();
            sc->playerCalmOthers.clear();
        }
        sc->lastSummaryAt = now;
        return out;
    }

    float FinalStageRemaining(std::int32_t sid)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_scenes.find(sid);
        if (it == g_scenes.end()) {
            return -1.0f;
        }
        const SceneState& sc = it->second;
        // Last stage (victim end state on any stage, or the final stage after the primary's orgasm): until the
        // afterglow bars drain to 0 at the fixed rate. The Scene floors the end list at 4 s.
        if (InLastStage(sc)) {
            return AfterglowRemaining(sc);
        }
        if (sc.stageCount <= 0 || sc.stage < sc.stageCount || sc.leadIn || sc.stageSecs.empty() ||
            sc.stageSecs.back() <= 0.0f) {
            return -1.0f;
        }
        return std::max(0.0f, static_cast<float>(sc.stageSecs.back() - sc.finalElapsed));
    }

    bool IsPlayerScenePaused()
    {
        return IsScenePaused(RE::PlayerCharacter::GetSingleton());
    }

    bool IsScenePaused(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc && sc->paused;
    }

    bool IsSceneCleaning(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc && sc->cleaning;
    }

    bool IsScenePreparing(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc && sc->preparing;
    }

    std::string SceneIntentOf(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc ? sc->intent : std::string();
    }

    bool GetPlayerSceneStage(int& stage, int& count)
    {
        return GetSceneStage(RE::PlayerCharacter::GetSingleton(), stage, count);
    }

    bool GetSceneStage(RE::Actor* anchor, int& stage, int& count)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        stage = sc ? sc->stage : 0;
        count = sc ? sc->stageCount : 0;
        return sc != nullptr;
    }

    void SetSceneBlocked(RE::Actor* actor, bool blocked)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->sceneBlocked = blocked;
        }
    }

    void SetSceneActs(RE::Actor* anchor, bool vaginal, bool anal, bool oral)
    {
        std::lock_guard lock(g_lock);
        auto* st = Find(anchor);
        if (auto* sc = st ? SceneOf(*st) : nullptr) {
            sc->actVaginal = vaginal;
            sc->actAnal = anal;
            sc->actOral = oral;
            webui_log::info("OrgasmEngine: scene {} acts vaginal {} anal {} oral {}", sc->sid, vaginal, anal, oral);
        }
    }

    void SetFirstTimes(RE::Actor* actor, bool vaginal, bool anal)
    {
        std::lock_guard lock(g_lock);
        auto* found = Find(actor);
        if (found) {
            vaginal = vaginal && !found->firstVaginalHealed;
            anal = anal && !found->firstAnalHealed;
        }
        if (auto* st = found; st && ((vaginal && !st->firstVaginal) || (anal && !st->firstAnal))) {
            st->firstVaginal = st->firstVaginal || vaginal;
            st->firstAnal = st->firstAnal || anal;
            webui_log::info("OrgasmEngine: {:08X} first time vaginal {} anal {}", st->id, st->firstVaginal,
                st->firstAnal);
        }
    }

    void ClearFirstTime(RE::FormID id, std::string_view part)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_actors.find(id);
        if (it == g_actors.end()) {
            return;
        }
        ActorState& st = it->second;
        if (part == "pussy" && st.firstVaginal) {
            st.firstVaginal = false;
            st.firstVaginalHealed = true;
        } else if (part == "ass" && st.firstAnal) {
            st.firstAnal = false;
            st.firstAnalHealed = true;
        } else {
            return;
        }
        webui_log::info("OrgasmEngine: {:08X} first time cleared on '{}' (healed)", id, part);
    }

    std::vector<std::string> GetFirstTimes(RE::FormID id)
    {
        std::vector<std::string> out;
        std::lock_guard lock(g_lock);
        if (const auto it = g_actors.find(id); it != g_actors.end()) {
            if (it->second.firstVaginal) {
                out.emplace_back("pussy");
            }
            if (it->second.firstAnal) {
                out.emplace_back("ass");
            }
        }
        return out;
    }

    bool GetSceneActs(RE::Actor* anchor, bool& vaginal, bool& anal, bool& oral)
    {
        vaginal = anal = oral = false;
        std::lock_guard lock(g_lock);
        const auto* st = Find(anchor);
        const auto* sc = st ? SceneOf(*st) : nullptr;
        if (!sc) {
            return false;
        }
        vaginal = sc->actVaginal;
        anal = sc->actAnal;
        oral = sc->actOral;
        return true;
    }

    void SetOrgasmExpected(RE::Actor* actor, bool expected)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor); st && st->orgasmExpected != expected) {
            st->orgasmExpected = expected;
            webui_log::info("OrgasmEngine: {:#x} orgasm expected {}", st->id, expected);
        }
    }

    void SetDomSlave(RE::Actor* actor, bool dom)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor); st && st->dom != dom) {
            st->dom = dom;
            st->domDelta = 0.0f;
            st->domSyncNow = dom;
            if (!dom) {
                st->domRows.clear();
                st->domArousal = 0.0f;
                st->domStepChance = 0.0f;
                st->domLabel.clear();
            }
            webui_log::info("OrgasmEngine: {:#x} dom slave {}", st->id, dom ? "on (DOM decides)" : "off");
        }
    }

    void SetDomMeter(RE::Actor* actor, float meter, float chance)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor); st && st->dom) {
            const float level = std::clamp(meter, 0.0f, kMaxEnjoyment);
            const float rollChance = std::clamp(chance, 0.0f, 1.0f);
            if (std::lround(level) != std::lround(st->enjoyment)) {
                webui_log::info("OrgasmEngine: dom meter {:#x} -> level {:.1f} chance {:.3f}", st->id, level, rollChance);
            }
            st->enjoyment = level;
            st->domChance = rollChance;
        }
    }

    void SetDomStep(RE::Actor* actor, float arousal, std::string label, float stepChance)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor); st && st->dom) {
            const float total = std::max(0.0f, arousal);
            if (std::lround(total) != std::lround(st->domArousal) || label != st->domLabel) {
                webui_log::info("OrgasmEngine: dom step bar {:#x} -> {} '{}'", st->id, total, label);
            }
            if (st->domPassiveSteps > 0) {
                const float gain = (total - st->domArousalBeforeSync) / static_cast<float>(st->domPassiveSteps);
                if (gain > 0.0f) {
                    if (std::abs(gain - st->domPassiveGain) >= 0.05f) {
                        webui_log::info("OrgasmEngine: dom passive gain {:#x} -> {:.2f} per step", st->id, gain);
                    }
                    st->domPassiveGain = gain;
                }
                st->domPassiveSteps = 0;
            }
            st->domArousal = total;
            st->domLabel = std::move(label);
            st->domStepChance = std::clamp(stepChance, 0.0f, 1.0f);
        }
    }

    bool IsDomSlave(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        return st && st->dom;
    }

    void SetDomBreakdown(RE::Actor* actor, std::vector<DomRow> rows)
    {
        const std::string name = NameOf(actor);
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor); st && st->dom) {
            st->domName = name;
            st->domRows = std::move(rows);
        }
    }

    std::vector<DomBreakdown> GetDomBreakdowns()
    {
        std::vector<DomBreakdown> out;
        {
            std::lock_guard lock(g_lock);
            for (const auto& [id, st] : g_actors) {
                if (st.dom && !st.domRows.empty()) {
                    out.push_back({ st.domName, st.domRows });
                }
            }
        }
        std::sort(out.begin(), out.end(), [](const DomBreakdown& a, const DomBreakdown& b) { return a.name < b.name; });
        return out;
    }

    void SetActorSkills(RE::Actor* actor, std::int32_t skill, std::int32_t lewd)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->skill = std::clamp(skill, 0, 6);
            st->lewd = std::clamp(lewd, -6, 6);
        }
    }

    void SetBonusInputs(RE::Actor* actor, const std::vector<float>& ownSkills, const std::vector<float>& partnerSkills,
        std::int32_t lowestRank, std::int32_t highestRank, std::int32_t actSkill)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->bonus = ComputeBonus(ownSkills, partnerSkills, lowestRank, highestRank, actSkill, st->role);
            webui_log::info("OrgasmEngine: {:#x} bonus {:.3f} (role {} ranks {}/{} act {} skilled {})", st->id,
                st->bonus, static_cast<std::int32_t>(st->role), lowestRank, highestRank, actSkill,
                ownSkills.size() > 5 && partnerSkills.size() > 5);
        }
    }

    namespace
    {
        std::string CurrentRequestKey(const SceneState& sc, const ActorState& st);
        std::string RequestText(const ActorState& st, Strategy s, RE::FormID target);
        void AddReasonLocked(ActorState& st, PunishRecord rec);

        // Caller holds g_lock. The actor's standing order is still followed (on its key); a stale one (the strategy
        // changed some other way: re-default, stage, API) is dropped here. false: none.
        bool StandingValidLocked(const SceneState& sc, ActorState& st)
        {
            if (st.standingKey.empty()) {
                return false;
            }
            if (g_settings.orderBreakConfidence > 0.0f && CurrentRequestKey(sc, st) == st.standingKey) {
                return true;
            }
            st.standingKey.clear();
            st.standingBy = 0;
            st.standingText.clear();
            st.standingOrder = false;
            return false;
        }

        // Caller holds g_lock. SetStrategy's checks (allowed, valid target; a missing target picks one), then
        // ApplyStrategy. narrate false: decision-made (short-term event instead of narration).
        bool SetStrategyLocked(const SceneState& sc, ActorState& st, Strategy strategy, RE::FormID targetId,
            bool narrate, Effects& fx)
        {
            if (!StrategyAllowed(sc, st, strategy)) {
                webui_log::info("OrgasmEngine: {:#x} strategy {} not allowed (role {} minigame {})", st.id,
                    InfoOf(strategy).key, static_cast<std::int32_t>(st.role), g_settings.miniGame);
                return false;
            }
            if (!NpcPicks()) {
                RE::FormID fixedTarget = 0;
                if (strategy != DefaultStrategy(sc, st, fixedTarget)) {
                    webui_log::info("OrgasmEngine: {:#x} strategy {} not allowed (NPC strategy picks off)", st.id,
                        InfoOf(strategy).key);
                    return false;
                }
            }
            if (NeedsTarget(strategy)) {
                const auto valid = [&](RE::FormID id) {
                    const auto at = g_actors.find(id);
                    return id != st.id && InScene(sc, id) && at != g_actors.end();
                };
                if (!valid(targetId)) {
                    targetId = PickOther(sc, st.id, true, false);
                }
                if (!valid(targetId)) {
                    return false;
                }
            }
            ApplyStrategy(sc, st, strategy, targetId, true, fx, narrate);
            return true;
        }

        const char* RoleName(Role role)
        {
            switch (role) {
            case Role::kAggressor:
                return "aggressor";
            case Role::kVictim:
                return "victim";
            default:
                return "partner";
            }
        }

        // Same bands as the 0050 prompt.
        const char* ArousalBand(float enjoyment)
        {
            if (enjoyment >= 90.0f) {
                return "on the verge of orgasm";
            }
            if (enjoyment >= 75.0f) {
                return "close to orgasm";
            }
            if (enjoyment >= 50.0f) {
                return "very aroused";
            }
            if (enjoyment >= 25.0f) {
                return "aroused";
            }
            return "barely aroused";
        }

        // Caller holds g_lock. A DOM slave under 25 cannot orgasm yet and is not aroused at all (Handler_DOM.DomLevel).
        const char* ArousalBandOf(const ActorState& st)
        {
            return st.dom && st.enjoyment < 25.0f ? "not aroused" : ArousalBand(st.enjoyment);
        }

        // Decision option text for strategy s (target: Deny / Focus).
        std::string OptionText(const ActorState& st, Strategy s, RE::FormID target)
        {
            std::string text = InfoOf(s).option;
            FillStrategyText(text, st.id, target);
            return text;
        }
    }

    bool SetStrategy(RE::Actor* actor, Strategy strategy, RE::Actor* target, StrategySource source)
    {
        Effects fx;
        bool ok = false;
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(actor);
            const SceneState* sc = st ? SceneOf(*st) : nullptr;
            if (!st || !sc) {
                webui_log::warn("OrgasmEngine: SetStrategy for unmanaged actor {:#x}", actor ? actor->GetFormID() : 0);
                return false;
            }
            ok = SetStrategyLocked(*sc, *st, strategy, target ? target->GetFormID() : 0,
                source != StrategySource::kDecision, fx);
        }
        PostEffects(std::move(fx));
        return ok;
    }

    bool GetStrategyDecisionInput(RE::Actor* actor, DecisionInput& out)
    {
        std::lock_guard lock(g_lock);
        auto* st = Find(actor);
        const SceneState* sc = st ? SceneOf(*st) : nullptr;
        if (!st || !sc || !g_settings.miniGame || !AiDriven(*st)) {
            return false;
        }
        out = DecisionInput{};
        if (StandingValidLocked(*sc, *st)) {
            out.standingKey = st->standingKey;
            out.standingByName = NameOf(ActorFor(st->standingBy));
            out.standingText = st->standingText;
            out.standingOrder = st->standingOrder;
        }
        out.sid = sc->sid;
        out.generation = sc->generation;
        out.id = st->id;
        out.name = NameOf(actor);
        out.role = RoleName(st->role);
        out.arousal = ArousalBandOf(*st);
        out.orgasms = st->orgasmCount;
        out.expectsOrgasm = st->orgasmExpected;
        out.currentKey = InfoOf(st->strategy).key;
        for (std::size_t i = 0; i < sc->actors.size(); ++i) {
            const RE::FormID id = sc->actors[i];
            out.slots.emplace_back("p" + std::to_string(i + 1), id);
            const auto at = g_actors.find(id);
            if (id == st->id || at == g_actors.end()) {
                continue;
            }
            RE::Actor* other = ActorFor(id);
            DecisionPartner p;
            p.id = id;
            p.name = NameOf(other);
            p.isPlayer = IsPlayer(other);
            p.role = RoleName(at->second.role);
            p.arousal = ArousalBandOf(at->second);
            p.orgasms = at->second.orgasmCount;
            out.partners.push_back(std::move(p));
        }
        for (std::int32_t i = 0; i < static_cast<std::int32_t>(Strategy::kCount); ++i) {
            const auto s = static_cast<Strategy>(i);
            if (!StrategyAllowed(*sc, *st, s)) {
                continue;
            }
            if (!NeedsTarget(s)) {
                out.options.push_back({ kStrategyKeys[i], OptionText(*st, s, 0) });
                if (s == st->strategy) {
                    out.currentOption = kStrategyKeys[i];
                }
                continue;
            }
            // One option per valid target (SetStrategyLocked's rule).
            for (std::size_t j = 0; j < sc->actors.size(); ++j) {
                const RE::FormID id = sc->actors[j];
                const auto at = g_actors.find(id);
                if (id == st->id || at == g_actors.end()) {
                    continue;
                }
                out.options.push_back(
                    { std::string(kStrategyKeys[i]) + "_p" + std::to_string(j + 1), OptionText(*st, s, id) });
                if (s == st->strategy && id == st->strategyTarget) {
                    out.currentOption = out.options.back().key;
                }
            }
        }
        return true;
    }

    DecisionResult ApplyStrategyDecision(RE::Actor* actor, const DecisionInput& in, const std::string& key,
        double confidence, bool obeying)
    {
        Effects fx;
        bool changed = false;
        std::string broke;  // log: the standing order this change broke
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(actor);
            const SceneState* sc = st ? SceneOf(*st) : nullptr;
            if (!st || !sc || sc->sid != in.sid || sc->generation != in.generation || !g_settings.miniGame) {
                return DecisionResult::kDropped;
            }
            // "<key>_p<slot>": target strategy.
            std::string base = key;
            RE::FormID targetId = 0;
            if (const auto pos = key.rfind("_p"); pos != std::string::npos) {
                const std::string slot = key.substr(pos + 1);
                for (const auto& [name, id] : in.slots) {
                    if (name == slot) {
                        targetId = id;
                        base = key.substr(0, pos);
                    }
                }
            }
            const Strategy s = ParseStrategy(base, Strategy::kCount);
            if (s == Strategy::kCount) {
                webui_log::warn("OrgasmEngine: decision for {:#x}: unknown key '{}'", st->id, key);
                return DecisionResult::kUnknown;
            }
            if (s == st->strategy && (!NeedsTarget(s) || targetId == st->strategyTarget)) {
                return DecisionResult::kKept;
            }
            // A standing order holds against the actor's own changes unless the answer is clearly defiant. A new
            // instruction from the order's giver (the line the actor just answered) is not defiance: it replaces it.
            const bool released = in.instructionBy != 0 && StandingValidLocked(*sc, *st) &&
                                  st->standingBy == in.instructionBy;
            if (released) {
                webui_log::info("OrgasmEngine: {:#x} standing order '{}' released: {:#x} gave a new instruction",
                    st->id, st->standingKey, in.instructionBy);
            }
            const bool standing = !obeying && !released && StandingValidLocked(*sc, *st);
            if (standing && (confidence < 0.0 || confidence < g_settings.orderBreakConfidence)) {
                webui_log::info("OrgasmEngine: {:#x} standing order '{}' from {:#x} holds against '{}' (p={:.2f} < {:.2f})",
                    st->id, st->standingKey, st->standingBy, key, confidence, g_settings.orderBreakConfidence);
                return DecisionResult::kHeldByOrder;
            }
            if (!obeying && confidence >= 0.0 && confidence < g_settings.decisionMinConfidence) {
                return DecisionResult::kLowConfidence;
            }
            changed = SetStrategyLocked(*sc, *st, s, targetId, false, fx);
            if (changed && standing) {
                // Defied: the order ends and becomes a reason to punish ("Nina disobeyed Bob's order to ...").
                RE::Actor* by = ActorFor(st->standingBy);
                if (by) {
                    PunishRecord rec;
                    rec.by = st->standingBy;
                    rec.target = st->id;
                    rec.reason = NameOf(actor) + " disobeyed " + NameOf(by) + "'s " +
                                 (st->standingOrder ? "order" : "request") + " to " + st->standingText;
                    rec.strategyKey = st->standingKey;
                    rec.request = st->standingText;
                    AddReasonLocked(*st, std::move(rec));
                }
                broke = st->standingKey;
                st->standingKey.clear();
                st->standingBy = 0;
                st->standingText.clear();
                st->standingOrder = false;
            }
            // Changed while answering someone's instruction (the player or a scene partner): the actor agreed to
            // it, so it is a standing request from that giver, kept like an agreed punish request (2026-12-07: Nia
            // agreed to "focus on your pleasure" / "stop" and drifted back).
            if (changed && in.instructionBy != 0 && in.instructionBy != st->id &&
                (InScene(*sc, in.instructionBy) || in.instructionBy == 0x14 /* the player */)) {
                st->standingKey = CurrentRequestKey(*sc, *st);
                st->standingBy = in.instructionBy;
                st->standingText = RequestText(*st, st->strategy, st->strategyTarget);
                st->standingOrder = false;
                webui_log::info("OrgasmEngine: {:#x} standing request '{}' from {:#x} (agreed in dialogue)", st->id,
                    st->standingKey, in.instructionBy);
            }
        }
        if (!broke.empty()) {
            webui_log::info("OrgasmEngine: {:#x} breaks standing order '{}' -> '{}' (p={:.2f})", actor->GetFormID(),
                broke, key, confidence);
        }
        PostEffects(std::move(fx));
        return changed ? DecisionResult::kChanged : DecisionResult::kKept;
    }

    bool IsStrategyDecisionEnabled()
    {
        std::lock_guard lock(g_lock);
        return NpcPicks();
    }

    double GetDecisionMinConfidence()
    {
        std::lock_guard lock(g_lock);
        return g_settings.decisionMinConfidence;
    }

    std::vector<RE::FormID> SceneNpcs(std::int32_t sid)
    {
        std::vector<RE::FormID> out;
        std::lock_guard lock(g_lock);
        if (const auto it = g_scenes.find(sid); it != g_scenes.end()) {
            for (const auto id : it->second.actors) {
                if (const auto at = g_actors.find(id); at != g_actors.end() && AiDriven(at->second)) {
                    out.push_back(id);
                }
            }
        }
        return out;
    }

    Strategy GetStrategy(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        return st ? st->strategy : Strategy::kPassive;
    }

    std::string GetStrategyText(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        if (!st || !g_settings.miniGame || !AiDriven(*st)) {
            return "";
        }
        return StrategyPhrase(*st);
    }

    float GetStaminaRegen(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        return st && g_settings.staminaFatigue ? st->regen : 100.0f;
    }

    namespace
    {
        struct PunishMethod
        {
            const char* key;
            const char* act;  // "<punisher> punishes <target> by <act>"; {target}: "<target>" or "<target>'s <part>"
        };
        constexpr PunishMethod kPunishMethods[] = {
            { "slap", "slapping {target}" },
            { "pinch", "pinching {target}" },
            { "punch", "punching {target}" },
            { "pull", "pulling {target}" },
        };

        // Caller holds g_lock.
        std::string RandomPunishMethod()
        {
            std::uniform_int_distribution<std::size_t> pick(0, std::size(kPunishMethods) - 1);
            return kPunishMethods[pick(g_rng)].key;
        }

        // Caller holds g_lock. The actor's managed scene (any role, any orgasm mode). The player outside every scene
        // acts on the scene of the NPC they control (take control): HUD ask / order / punish are the player's own.
        const SceneState* PunisherScene(RE::Actor* punisher)
        {
            const auto* pst = Find(punisher);
            if (!pst && punisher && IsPlayerFormId(punisher->GetFormID())) {
                for (const auto& [id, st] : g_actors) {
                    if (st.playerDriven) {
                        pst = &st;
                        break;
                    }
                }
            }
            if (!pst) {
                return nullptr;
            }
            const auto it = g_scenes.find(pst->sid);
            return it != g_scenes.end() ? &it->second : nullptr;
        }

        std::string Trimmed(const std::string& s)
        {
            const auto b = s.find_first_not_of(" \t\r\n");
            if (b == std::string::npos) {
                return "";
            }
            const auto e = s.find_last_not_of(" \t\r\n.");
            return e == std::string::npos || e < b ? "" : s.substr(b, e - b + 1);
        }

        // Caller holds g_lock. The scene has the player, or the player drives one of its actors: its narrations are
        // DirectNarrations; any other scene's are DirectNarration_Optional.
        bool PlayerScene(const SceneState& sc)
        {
            if (sc.hasPlayer) {
                return true;
            }
            for (const auto id : sc.actors) {
                if (const auto at = g_actors.find(id); at != g_actors.end() && at->second.playerDriven) {
                    return true;
                }
            }
            return false;
        }

        // Ask / order / answer / punishment narration with the mod's scene rule (see PlayerScene).
        void NarrateRequest(const std::string& msg, RE::Actor* source, RE::Actor* target, bool direct)
        {
            if (msg.empty()) {
                return;
            }
            if (direct) {
                NarrateDirect(msg, source, target);
                return;
            }
            DispatchShell("Effect_NarrateOptional",
                RE::MakeFunctionArguments(RE::BSFixedString(msg.c_str()), std::move(source), std::move(target)));
        }

        // Caller holds g_lock. "<key>" or "<key>_p<slot>" of the actor's current strategy (a request's key).
        std::string CurrentRequestKey(const SceneState& sc, const ActorState& st)
        {
            std::string key = kStrategyKeys[static_cast<std::size_t>(st.strategy)];
            if (NeedsTarget(st.strategy)) {
                for (std::size_t i = 0; i < sc.actors.size(); ++i) {
                    if (sc.actors[i] == st.strategyTarget) {
                        return key + "_p" + std::to_string(i + 1);
                    }
                }
            }
            return key;
        }

        // Caller holds g_lock. A request key -> strategy and target; false when unknown, not allowed for the
        // actor or the target is not another actor of the scene.
        bool ParseRequest(const SceneState& sc, const ActorState& st, const std::string& key, Strategy& s,
            RE::FormID& target)
        {
            std::string base = key;
            target = 0;
            if (const auto pos = key.rfind("_p"); pos != std::string::npos) {
                const std::string digits = key.substr(pos + 2);
                if (!digits.empty() && std::all_of(digits.begin(), digits.end(), [](unsigned char c) {
                        return std::isdigit(c) != 0;
                    })) {
                    const auto slot = static_cast<std::size_t>(std::stoul(digits));
                    if (slot >= 1 && slot <= sc.actors.size()) {
                        target = sc.actors[slot - 1];
                        base = key.substr(0, pos);
                    }
                }
            }
            s = ParseStrategy(base, Strategy::kCount);
            if (s == Strategy::kCount || !StrategyAllowed(sc, st, s)) {
                return false;
            }
            if (!NeedsTarget(s)) {
                target = 0;
                return true;
            }
            return target != 0 && target != st.id && InScene(sc, target) && g_actors.count(target) != 0;
        }

        // Caller holds g_lock. The strategy's order phrase ("arouse Bob"), {target} filled.
        std::string RequestText(const ActorState& st, Strategy s, RE::FormID target)
        {
            std::string text = InfoOf(s).order;
            FillStrategyText(text, st.id, target);
            return text;
        }

        // Caller holds g_lock. Keeps one reason per (by, strategyKey) for a keyed request; the last kPunishKept.
        void AddReasonLocked(ActorState& st, PunishRecord rec)
        {
            auto& list = st.reasons;
            if (!rec.strategyKey.empty() &&
                std::any_of(list.begin(), list.end(), [&](const PunishRecord& r) {
                    return r.by == rec.by && r.strategyKey == rec.strategyKey;
                })) {
                return;
            }
            list.push_back(std::move(rec));
            if (list.size() > kPunishKept) {
                list.erase(list.begin());
            }
        }

        // Game thread. A DOM slave refused to change its strategy: DOM's "refusing to have sex" punishment reason
        // (Effect_DomRefusedSex -> Handler_DOM.AddRefusedSexReason). Nothing for other actors.
        void NoteDomRefusal(RE::FormID byId, RE::FormID targetId)
        {
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                if (at == g_actors.end() || !at->second.dom) {
                    return;
                }
            }
            webui_log::info("OrgasmEngine: DOM slave {:#x} refused a strategy change: DOM reason 'refusing to have sex'",
                targetId);
            DispatchShell("Effect_DomRefusedSex", RE::MakeFunctionArguments(ActorFor(byId), ActorFor(targetId)));
        }

        // Game thread. The target's answer to a request arrived: "<target> agrees to|refuses <by>'s request to
        // <text>." as its own narration; a refusal is kept as a punishment reason, an agreement clears it. key "":
        // a custom request (agreed when the decision changed the strategy). Nothing when no decision was made.
        void FinishRequest(RE::FormID byId, RE::FormID targetId, bool order, const std::string& key,
            const std::string& text, bool direct, DecisionResult result)
        {
            if (result != DecisionResult::kChanged && result != DecisionResult::kKept &&
                result != DecisionResult::kLowConfidence && result != DecisionResult::kHeldByOrder) {
                return;
            }
            RE::Actor* by = ActorFor(byId);
            RE::Actor* target = ActorFor(targetId);
            if (!by || !target) {
                return;
            }
            bool agrees = false;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                if (!sc) {
                    return;
                }
                ActorState& st = at->second;
                agrees = key.empty() ? result == DecisionResult::kChanged : CurrentRequestKey(*sc, st) == key;
                if (agrees) {
                    auto& list = st.reasons;
                    list.erase(std::remove_if(list.begin(), list.end(),
                                   [&](const PunishRecord& r) {
                                       return r.by == byId && (key.empty() ? r.request == text : r.strategyKey == key);
                                   }),
                        list.end());
                    if (!key.empty()) {
                        // Agreed: a standing order until the actor clearly defies it or is told otherwise.
                        st.standingKey = key;
                        st.standingBy = byId;
                        st.standingText = text;
                        st.standingOrder = order;
                        webui_log::info("OrgasmEngine: {:#x} standing {} '{}' from {:#x}", targetId,
                            order ? "order" : "request", key, byId);
                    }
                } else {
                    PunishRecord rec;
                    rec.by = byId;
                    rec.target = targetId;
                    rec.reason = NameOf(target) + " refused " + NameOf(by) + "'s " + (order ? "order" : "request") +
                                 " to " + text;
                    rec.strategyKey = key;
                    rec.request = text;
                    AddReasonLocked(st, std::move(rec));
                }
            }
            const std::string line =
                NameOf(target) + (agrees ? " agrees to " : " refuses ") + NameOf(by) + "'s request to " + text + ".";
            webui_log::info("OrgasmEngine: request answer: {}", line);
            NarrateRequest(line, target, by, direct);
            if (!agrees) {
                NoteDomRefusal(byId, targetId);
            }
        }

        // An order waiting for DOM's obedience roll (Effect_DomOrderRoll -> DomOrderAnswer).
        struct PendingDomOrder
        {
            RE::FormID target = 0;
            std::string key;  // the option ordered ("" for a free-text order: nothing to apply)
            std::function<void(DecisionResult)> done;
        };
        std::unordered_map<std::int32_t, PendingDomOrder> g_domOrders;  // under g_lock
        std::int32_t g_domOrderToken = 0;

        // DOM obedience roll strength for a request that got no decision. It scales DOM's refusal chance
        // (DOM_Generator.GetReactionChance = facet x (1 - training) x strength), so lower is more obedient:
        // an ask is obeyed least often, a punishment most.
        constexpr float kDomAskStrength = 1.0f;
        constexpr float kDomOrderStrength = 0.75f;
        constexpr float kDomPunishStrength = 0.5f;

        // Game thread. An ask / order / punishment that got no decision: a DOM slave's own obedience roll answers
        // instead, at strength (kDom*Strength). On obey the key is applied ("" applies nothing), then done runs with
        // kChanged, or kKept on refusal. false: not a DOM slave, done not called.
        bool RollDomOrder(RE::FormID byId, RE::FormID targetId, const std::string& key, float strength,
            std::function<void(DecisionResult)> done)
        {
            std::int32_t token = 0;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                if (at == g_actors.end() || !at->second.dom || !SceneOf(at->second)) {
                    return false;
                }
                token = ++g_domOrderToken;
                g_domOrders[token] = PendingDomOrder{ targetId, key, std::move(done) };
            }
            webui_log::info("OrgasmEngine: no decision for the request to {:#x} ('{}'): DOM obedience roll, strength {:.2f}",
                targetId, key, strength);
            DispatchShell("Effect_DomOrderRoll",
                RE::MakeFunctionArguments(ActorFor(byId), ActorFor(targetId), std::move(token), std::move(strength)));
            return true;
        }

        // A DOM slave in a scene (the obedience roll answers a request with no decision).
        bool IsDomInScene(RE::FormID targetId)
        {
            std::lock_guard lock(g_lock);
            const auto at = g_actors.find(targetId);
            return at != g_actors.end() && at->second.dom && SceneOf(at->second);
        }

        // Game thread. A keyed ask / order with no decision (SkyrimNet off, no decisions provider, strategy decisions
        // off, a failed request): an engine-played, non-DOM target obeys. kChanged when applied (or already on it),
        // kKept when the strategy could not be set, kDropped when the target is not eligible.
        DecisionResult ObeyNoDecision(RE::FormID targetId, const std::string& key)
        {
            Effects fx;
            DecisionResult result = DecisionResult::kDropped;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                if (!sc || key.empty() || at->second.dom || !AiDriven(at->second) || !g_settings.miniGame) {
                    return result;
                }
                ActorState& st = at->second;
                Strategy s = Strategy::kCount;
                RE::FormID t = 0;
                if (CurrentRequestKey(*sc, st) == key) {
                    result = DecisionResult::kChanged;
                } else if (ParseRequest(*sc, st, key, s, t) && SetStrategyLocked(*sc, st, s, t, false, fx)) {
                    result = DecisionResult::kChanged;
                } else {
                    result = DecisionResult::kKept;
                }
            }
            PostEffects(std::move(fx));
            webui_log::info("OrgasmEngine: no decision, obeys: {:#x} -> '{}' ({})", targetId, key,
                result == DecisionResult::kChanged ? "applied" : "not applied");
            return result;
        }

        // Requests switch at once (2026-12-13): an ask / order / punishment applies its key when it goes out, and the
        // answer can only take it back (RevertRequest). Under g_lock: the strategy before it, per target.
        struct RequestUndo
        {
            Strategy prev = Strategy::kPassive;
            RE::FormID prevTarget = 0;
            std::string key;
        };
        std::unordered_map<RE::FormID, RequestUndo> g_requestUndo;

        // Game thread. Applies key now for an engine-played, non-DOM target (a DOM slave's obedience roll still
        // decides). true when applied or already on it.
        bool ApplyRequestNow(RE::FormID targetId, const std::string& key)
        {
            Effects fx;
            bool applied = false;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                if (!sc || key.empty() || at->second.dom || !AiDriven(at->second) || !g_settings.miniGame) {
                    return false;
                }
                ActorState& st = at->second;
                if (CurrentRequestKey(*sc, st) == key) {
                    g_requestUndo.erase(targetId);
                    applied = true;
                } else {
                    const Strategy prev = st.strategy;
                    const RE::FormID prevTarget = st.strategyTarget;
                    Strategy s = Strategy::kCount;
                    RE::FormID t = 0;
                    if (ParseRequest(*sc, st, key, s, t) && SetStrategyLocked(*sc, st, s, t, false, fx)) {
                        g_requestUndo[targetId] = RequestUndo{ prev, prevTarget, key };
                        applied = true;
                    }
                }
            }
            PostEffects(std::move(fx));
            webui_log::info("OrgasmEngine: request switches {:#x} -> '{}' at once ({})", targetId, key,
                applied ? "applied" : "not applied");
            return applied;
        }

        // Game thread. The request's answer: a refusal (refused) goes back to the strategy before ApplyRequestNow,
        // while the actor is still on the requested key; anything else keeps it.
        void SettleRequest(RE::FormID targetId, const std::string& key, bool refused)
        {
            Effects fx;
            {
                std::lock_guard lock(g_lock);
                const auto it = g_requestUndo.find(targetId);
                if (it == g_requestUndo.end() || it->second.key != key) {
                    return;
                }
                const RequestUndo undo = it->second;
                g_requestUndo.erase(it);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                if (!refused || !sc || CurrentRequestKey(*sc, at->second) != key ||
                    !StrategyAllowed(*sc, at->second, undo.prev)) {
                    return;
                }
                ApplyStrategy(*sc, at->second, undo.prev, undo.prevTarget, true, fx, false);
                webui_log::info("OrgasmEngine: {:#x} refused '{}': back to {}", targetId, key, InfoOf(undo.prev).key);
            }
            PostEffects(std::move(fx));
        }

        bool Refusal(DecisionResult r)
        {
            return r == DecisionResult::kKept || r == DecisionResult::kLowConfidence ||
                   r == DecisionResult::kHeldByOrder;
        }

        struct PunishPlan
        {
            std::string line;         // "Bob punishes Nina by pinching Nina's nipples, because ..."
            std::string act;          // "Bob punishes Nina by pinching Nina's nipples" (no reason, no period)
            bool direct = false;      // PlayerScene
            bool fromPlayer = false;  // HUD panel: NarratePlayer, Injury Engine never narrates
            // The refused request the reason came from (empty key: none).
            RE::FormID requestBy = 0;
            bool requestOrder = false;
            std::string requestKey;
            std::string requestText;
            std::string reason;           // the reason as narrated ("" for none)
            bool strategyReason = false;  // a SexLab reason (refused request / order, observed strategy), not external
            std::string orderKey;         // the option ordered with this punishment ("" for none)
            std::string orderClause;      // ", and orders them to <text>" ("" for none)
        };

        // Caller holds g_lock. The actor's current strategy as a punish reason: "Nina appears to be focused on her own
        // enjoyment"; "" when not an AI actor in the mini-game.
        std::string CurrentStrategyReason(const ActorState& st)
        {
            if (!g_settings.miniGame || !AiDriven(st)) {
                return "";
            }
            const std::string name = NameOf(ActorFor(st.id));
            const std::string seen = ObservedPhrase(st);
            return name.empty() || seen.empty() ? "" : name + " " + seen;
        }

        // Caller holds g_lock. "<punisher> punishes <target> by pinching <target>'s nipples, because <reason>."
        // amount > 1 adds " <amount> times" after the act.
        // Weak spell: "... by hitting <target>'s ass with Sparks". Free text is the method as typed
        // ("biting <target>'s lips"). location "body" / "" names no part. Empty line when refused.
        PunishPlan PunishLocked(RE::Actor* punisherActor, RE::FormID target, const std::string& method,
            const std::string& location, const std::string& reason, const Aid::WeakSpell* spell, std::int32_t amount,
            const std::string& orderKey)
        {
            PunishPlan plan;
            const SceneState* sc = PunisherScene(punisherActor);
            RE::Actor* targetActor = ActorFor(target);
            if (!sc || !targetActor || targetActor == punisherActor || !InScene(*sc, target)) {
                webui_log::warn("OrgasmEngine: Punish refused for {:#x} (no punisher scene / not in it)", target);
                return plan;
            }
            const std::string part = location == "body" ? "" : location;
            const std::string name = NameOf(targetActor);
            const std::string on = part.empty() ? name : name + "'s " + part;
            const std::string how = Trimmed(method);
            std::string act;
            if (spell) {
                act = "hitting " + on + " with " + Aid::PunishSpellDisplayName(spell->name);
            } else {
                for (const auto& m : kPunishMethods) {
                    if (how == m.key) {
                        act = m.act;
                    }
                }
                if (act.empty()) {
                    act = how.empty() ? kPunishMethods[0].act : how + " {target}";
                }
                ReplaceAll(act, "{target}", on);
            }
            if (amount > 1) {
                act += " " + std::to_string(amount) + " times";
            }
            std::string why = Trimmed(reason);
            // The line adds "because": "because Nina refused ..." would read "because because Nina refused ...".
            if (why.size() > 8 && _strnicmp(why.c_str(), "because ", 8) == 0) {
                why = Trimmed(why.substr(8));
            }
            plan.act = NameOf(punisherActor) + " punishes " + name + " by " + act;
            plan.direct = PlayerScene(*sc);
            plan.reason = why;
            if (const auto at = g_actors.find(target); at != g_actors.end() && !why.empty()) {
                bool held = false;
                for (const auto& r : at->second.reasons) {
                    if (r.reason == why) {
                        held = true;
                        plan.strategyReason = r.type != "external";
                    }
                    if (r.reason == why && !r.strategyKey.empty()) {
                        plan.requestBy = r.by;
                        plan.requestOrder = r.reason.find(" order to ") != std::string::npos;
                        plan.requestKey = r.strategyKey;
                        plan.requestText = r.request;
                    }
                }
                // GetPunishReasons' observed strategy line ("Nina appears to be focused on ...").
                if (!held) {
                    plan.strategyReason = why == CurrentStrategyReason(at->second);
                }
                // An order goes with a punishment for the current strategy only (the panel's rule).
                if (!orderKey.empty()) {
                    Strategy s = Strategy::kCount;
                    RE::FormID t = 0;
                    if (!held && plan.strategyReason && ParseRequest(*sc, at->second, orderKey, s, t)) {
                        const std::string text = RequestText(at->second, s, t);
                        plan.requestBy = punisherActor->GetFormID();
                        plan.requestOrder = true;
                        plan.requestKey = orderKey;
                        plan.requestText = text;
                        plan.orderKey = orderKey;
                        plan.orderClause = ", and orders them to " + text;
                    } else {
                        webui_log::warn("OrgasmEngine: punish order '{}' dropped for {:#x} (reason '{}')", orderKey,
                            target, why);
                    }
                }
            }
            plan.line = plan.act + (why.empty() ? "" : ", because " + why) + plan.orderClause + ".";
            webui_log::info("OrgasmEngine: {:#x} punishes {:#x} by '{}' on '{}' because '{}' order '{}'",
                punisherActor->GetFormID(), target, method, location, why, plan.orderKey);
            return plan;
        }

        // The punished actor's decision last_line: the painful part, then why. "<act>. <feeling>, because <reason>."
        std::string PunishDecisionLine(const PunishPlan& plan, const std::string& feeling)
        {
            std::string out = feeling.empty() ? plan.act : plan.act + ". " + feeling;
            while (!out.empty() && (out.back() == '.' || out.back() == '!' || out.back() == ' ')) {
                out.pop_back();
            }
            return out + (plan.reason.empty() ? "" : ", because " + plan.reason) + plan.orderClause + ".";
        }

        // The option a punished target gives in to when no decision is made: the punished-for request, else the order
        // given with the punishment; "" for neither (the fallback then pleases the punisher).
        std::string NoDecisionKey(const PunishPlan& plan)
        {
            return !plan.requestKey.empty() ? plan.requestKey : plan.orderKey;
        }

        // "focused_p<slot>" for target focusing on the punisher (DOM's roll applies it on obey); "" when the punisher
        // is not in target's scene.
        std::string FocusedOnKey(RE::FormID targetId, RE::FormID punisherId)
        {
            std::lock_guard lock(g_lock);
            const auto at = g_actors.find(targetId);
            const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
            if (!sc) {
                return "";
            }
            for (std::size_t i = 0; i < sc->actors.size(); ++i) {
                if (sc->actors[i] == punisherId) {
                    return std::string(kStrategyKeys[static_cast<std::size_t>(Strategy::kFocused)]) + "_p" +
                           std::to_string(i + 1);
                }
            }
            return "";
        }

        // Game thread. A punishment whose decision was not made (SkyrimNet off, no provider, strategy decisions off,
        // failure): an engine-played, non-DOM target obeys. The punished-for request if it parses, else the ordered
        // option, else Focused on the punisher (pleasing them). kChanged when applied, kKept when the strategy could
        // not be set, kDropped when not eligible.
        DecisionResult NoDecisionFallback(RE::FormID punisherId, RE::FormID targetId, const PunishPlan& plan)
        {
            Effects fx;
            std::string chosen;
            bool applied = false;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                if (!sc || at->second.dom || !AiDriven(at->second) || !g_settings.miniGame) {
                    return DecisionResult::kDropped;
                }
                ActorState& st = at->second;
                Strategy s = Strategy::kFocused;
                RE::FormID t = punisherId;
                for (const auto* key : { &plan.requestKey, &plan.orderKey }) {
                    Strategy ks = Strategy::kCount;
                    RE::FormID kt = 0;
                    if (!key->empty() && ParseRequest(*sc, st, *key, ks, kt)) {
                        s = ks;
                        t = kt;
                        break;
                    }
                }
                if (std::find(sc->actors.begin(), sc->actors.end(), punisherId) == sc->actors.end() &&
                    s == Strategy::kFocused && t == punisherId) {
                    return DecisionResult::kDropped;
                }
                chosen = InfoOf(s).key;
                applied = (st.strategy == s && (!NeedsTarget(s) || st.strategyTarget == t)) ||
                          SetStrategyLocked(*sc, st, s, t, false, fx);
                if (!applied) {
                    chosen += " (not applied)";
                }
            }
            PostEffects(std::move(fx));
            webui_log::info("OrgasmEngine: punished, no decision: {:#x} -> {} on {:#x}", targetId, chosen, punisherId);
            return applied ? DecisionResult::kChanged : DecisionResult::kKept;
        }

        // Caller holds g_lock. The strategy a target gives in to: the punished request, else the newest refused order
        // (then request), else selfless (2+ actors) / selfish (solo). Applied; the chosen key's reasons are cleared.
        // s / t: the strategy picked. Returns the key, " (not applied)" appended when SetStrategyLocked refused.
        std::string GiveInLocked(const SceneState& sc, ActorState& st, const PunishPlan& plan, Strategy& s,
            RE::FormID& t, Effects& fx)
        {
            std::string chosen;
            s = Strategy::kCount;
            t = 0;
            // Where the chosen key came from: it becomes the standing order.
            RE::FormID chosenBy = 0;
            std::string chosenText;
            bool chosenOrder = false;
            const auto accept = [&](const std::string& key, RE::FormID by, const std::string& text, bool order) {
                if (chosen.empty() && !key.empty() && ParseRequest(sc, st, key, s, t)) {
                    chosen = key;
                    chosenBy = by;
                    chosenText = text;
                    chosenOrder = order;
                }
            };
            accept(plan.requestKey, plan.requestBy, plan.requestText, plan.requestOrder);
            for (const bool orders : { true, false }) {
                for (auto r = st.reasons.rbegin(); r != st.reasons.rend(); ++r) {
                    if ((r->reason.find(" order to ") != std::string::npos) == orders) {
                        accept(r->strategyKey, r->by, r->request, orders);
                    }
                }
            }
            if (chosen.empty()) {
                s = sc.actors.size() > 1 ? Strategy::kSelfless : Strategy::kSelfish;
                t = 0;
                chosen = InfoOf(s).key;
            }
            if (SetStrategyLocked(sc, st, s, t, false, fx)) {
                auto& list = st.reasons;
                list.erase(std::remove_if(list.begin(), list.end(),
                               [&](const PunishRecord& r) { return r.strategyKey == chosen; }),
                    list.end());
                if (chosenBy) {
                    st.standingKey = chosen;
                    st.standingBy = chosenBy;
                    st.standingText = chosenText;
                    st.standingOrder = chosenOrder;
                }
            } else {
                chosen += " (not applied)";
            }
            return chosen;
        }

        // Game thread. Above 80% Injury Engine torture the target gives in, no decision: "<target> can't take it any
        // more and submits!" and the strategy is GiveInLocked's.
        void Submit(RE::FormID punisherId, RE::FormID targetId, const PunishPlan& plan, double total, double max)
        {
            RE::Actor* punisher = ActorFor(punisherId);
            RE::Actor* target = ActorFor(targetId);
            if (!punisher || !target) {
                return;
            }
            Effects fx;
            std::string chosen;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                if (sc) {
                    Strategy s = Strategy::kCount;
                    RE::FormID t = 0;
                    chosen = GiveInLocked(*sc, at->second, plan, s, t, fx);
                    at->second.punishRejects = 0;
                }
            }
            PostEffects(std::move(fx));
            webui_log::info("OrgasmEngine: {:#x} submits (torture {}/{}) -> {}", targetId, total, max, chosen);
            const std::string line = NameOf(target) + " can't take it any more and submits!";
            if (plan.fromPlayer) {
                NarratePlayer(line, punisher, target);
            } else {
                NarrateRequest(line, punisher, target, plan.direct);
            }
        }

        // Caller holds g_lock. sexlab.minigame.max_serial_punishment_rejects applies to this target: setting on, the
        // mini-game on, an AI actor. DOM slaves included (their LLM answers decide the strategy too).
        bool PunishCapApplies(const ActorState& st)
        {
            return g_settings.maxSerialPunishRejects > 0 && g_settings.miniGame && AiDriven(st);
        }

        // Game thread. Counts the target's LLM answer to a punishment (sexlab.minigame.max_serial_punishment_rejects).
        // No answer (dropped / unknown) or the cap not applying: unchanged. With a request: refused unless now on the
        // requested key (as FinishRequest). Plain: refused on kept / low confidence. Refused: +1, otherwise reset to 0.
        void NotePunishAnswer(RE::FormID targetId, const PunishPlan& plan, DecisionResult result)
        {
            if (result == DecisionResult::kDropped || result == DecisionResult::kUnknown) {
                return;
            }
            std::lock_guard lock(g_lock);
            const auto at = g_actors.find(targetId);
            const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
            if (!sc || !PunishCapApplies(at->second)) {
                return;
            }
            ActorState& st = at->second;
            // A plain punishment for something other than the strategy (DOM's "showed disrespect"): keeping the
            // strategy is no refusal, so it does not count either way.
            if (plan.requestKey.empty() && plan.orderKey.empty() && !plan.strategyReason) {
                return;
            }
            const bool refused = !plan.requestKey.empty()
                                     ? CurrentRequestKey(*sc, st) != plan.requestKey
                                     : result == DecisionResult::kKept || result == DecisionResult::kLowConfidence;
            st.punishRejects = refused ? st.punishRejects + 1 : 0;
            webui_log::info("OrgasmEngine: punish rejects {:#x} = {}/{}", targetId, st.punishRejects,
                g_settings.maxSerialPunishRejects);
        }

        // Game thread. After max_serial_punishment_rejects - 1 refused punishments in a row, this one skips the
        // decision: the target gives in (GiveInLocked) and switchText is "<target> switches to <choice>". false: not
        // due (PunishCapApplies false, or fewer refusals). DOM slaves included.
        bool ForcedGiveIn(RE::FormID targetId, const PunishPlan& plan, std::string& switchText)
        {
            Effects fx;
            std::string chosen;
            std::int32_t rejects = 0;
            {
                std::lock_guard lock(g_lock);
                const auto at = g_actors.find(targetId);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                const std::int32_t n = g_settings.maxSerialPunishRejects;
                if (!sc || !PunishCapApplies(at->second) || at->second.punishRejects < n - 1) {
                    return false;
                }
                ActorState& st = at->second;
                rejects = st.punishRejects;
                Strategy s = Strategy::kCount;
                RE::FormID t = 0;
                chosen = GiveInLocked(*sc, st, plan, s, t, fx);
                st.punishRejects = 0;
                std::string choice = InfoOf(s).choice;
                FillStrategyText(choice, st.id, t);
                switchText = NameOf(ActorFor(targetId)) + " switches to " + choice;
            }
            PostEffects(std::move(fx));
            webui_log::info("OrgasmEngine: {:#x} gives in after {} refused punishments -> {}", targetId, rejects, chosen);
            return true;
        }

        // Game thread. The hit has landed (feeling: Injury Engine's text, "" when none): narrate the punishment at
        // once (the target's LLM reply answers it), then ask the target's strategy decision (PunishDecisionLine as
        // last_line; StrategyDecision sends it after that reply), or Submit above 80% Injury Engine torture; a
        // punishment for a refused request gets the agree / refuse answer.
        void ContinuePunish(RE::FormID punisherId, RE::FormID targetId, const PunishPlan& plan,
            const std::string& method, const std::string& location, RE::FormID spell, float spellDamage,
            const std::string& feeling, bool feelingFromInjuryEngine, std::int32_t amount)
        {
            RE::Actor* punisher = ActorFor(punisherId);
            RE::Actor* target = ActorFor(targetId);
            if (!punisher || !target) {
                return;
            }
            std::string text = feeling.empty() ? plan.line : plan.line + " " + feeling;
            // Refused too often in a row: this punishment skips the decision and its narration carries the switch.
            std::string switchText;
            const bool forced = ForcedGiveIn(targetId, plan, switchText);
            if (forced) {
                while (!text.empty() && (text.back() == '.' || text.back() == '!' || text.back() == ' ')) {
                    text.pop_back();
                }
                text += ". " + switchText + ".";
            }
            webui_log::info("OrgasmEngine: punishment of {:#x} narrated: {}", targetId, text);
            bool injuryEngineNarrates = false;
            if (!feelingFromInjuryEngine) {
                // Older Injury Engine (no External_TortureText): the hit goes through External_Damage, which narrates
                // unless the player punished from the HUD (silent hit, narrated here).
                const bool landed = InjuryEngine::PunishHit(punisher, target, text, method, location, spell, amount,
                    !plan.fromPlayer);
                injuryEngineNarrates = landed && !plan.fromPlayer;
            }
            // Narrated now, without the choice: the target's reply says what it does, and the decision follows that
            // reply (Injury Engine narrating: already said).
            // Forced while Injury Engine narrates the hit: only the switch is added.
            const std::string said = !injuryEngineNarrates ? text : forced ? switchText + "." : "";
            if (!said.empty()) {
                if (plan.fromPlayer) {
                    NarratePlayer(said, punisher, target);
                } else {
                    NarrateRequest(said, punisher, target, plan.direct);
                }
            }
            if (spell) {
                Aid::QueueWeakSpellHit(punisher, target, spell,
                    feelingFromInjuryEngine || injuryEngineNarrates ? 0.0f : spellDamage);
            }
            if (forced) {
                // No decision, no torture check. A refused request is now obeyed: agrees, its reason cleared.
                if (!plan.requestKey.empty()) {
                    FinishRequest(plan.requestBy, targetId, plan.requestOrder, plan.requestKey, plan.requestText,
                        plan.direct, DecisionResult::kChanged);
                }
                return;
            }
            const auto ask = [plan, punisherId, targetId](const std::string& line) {
                // result: the decision's, or the no-decision obedience (fallback / DOM roll).
                const auto finish = [plan, punisherId, targetId](DecisionResult result) {
                    if (!plan.requestKey.empty()) {
                        SettleRequest(targetId, plan.requestKey, Refusal(result));
                        FinishRequest(plan.requestBy, targetId, plan.requestOrder, plan.requestKey, plan.requestText,
                            plan.direct, result);
                    } else if ((result == DecisionResult::kKept || result == DecisionResult::kLowConfidence) &&
                               (plan.strategyReason || !plan.orderKey.empty())) {
                        // Punished for the strategy (or ordered a new one) and kept it: a refusal.
                        NoteDomRefusal(punisherId, targetId);
                    }
                };
                auto answered = [plan, punisherId, targetId, finish](DecisionResult result) {
                    // A refused comply takes the at-once switch back first, so the reject count sees the refusal.
                    if (!plan.requestKey.empty() && Refusal(result)) {
                        SettleRequest(targetId, plan.requestKey, true);
                    }
                    NotePunishAnswer(targetId, plan, result);  // the LLM's answer only, not DOM's roll
                    if (result == DecisionResult::kDropped || result == DecisionResult::kUnknown) {
                        // No decision. The punishment is already applied; a DOM slave now rolls obedience (most likely
                        // after a punishment), anyone else the engine plays obeys.
                        if (IsDomInScene(targetId)) {
                            std::string key = NoDecisionKey(plan);
                            if (key.empty()) {
                                key = FocusedOnKey(targetId, punisherId);
                            }
                            if (RollDomOrder(punisherId, targetId, key, kDomPunishStrength, finish)) {
                                return;
                            }
                        }
                        result = NoDecisionFallback(punisherId, targetId, plan);
                    }
                    finish(result);
                };
                // An order with the punishment, or a punishment for a refused request: after the reply, only "does it
                // comply" is asked (the key applies on comply). A plain punishment: the strategy decision.
                if (!plan.requestKey.empty()) {
                    // The order applies at once (2026-12-13); the comply answer may only take it back.
                    ApplyRequestNow(targetId, plan.requestKey);
                    StrategyDecision::RequestComply(targetId, "punished", line, plan.requestBy, plan.requestKey,
                        plan.requestText, std::move(answered));
                } else {
                    StrategyDecision::RequestAnswer(targetId, "punished", line, std::move(answered), plan.orderKey,
                        plan.strategyReason || !plan.orderKey.empty());
                }
            };
            const std::string line = PunishDecisionLine(plan, feeling);
            // Torture share from Injury Engine (Papyrus VM thread), then back to the game thread to ask or submit.
            const bool points =
                InjuryEngine::PartPoints(target, [ask, line, plan, punisherId, targetId](std::string json) {
                const auto j = nlohmann::json::parse(json, nullptr, false);
                const double max = j.is_object() ? j.value("max", 0.0) : 0.0;
                const double total = j.is_object() ? j.value("total", 0.0) : 0.0;
                if (max > 0.0 && total > 0.8 * max) {
                    SKSE::GetTaskInterface()->AddTask([plan, punisherId, targetId, total, max]() {
                        Submit(punisherId, targetId, plan, total, max);
                    });
                } else {
                    SKSE::GetTaskInterface()->AddTask([ask, line]() { ask(line); });
                }
            });
            if (!points) {
                ask(line);
            }
        }
    }

    bool GetPunishInfo(RE::Actor* punisher, std::vector<PunishTarget>& targets)
    {
        targets.clear();
        std::lock_guard lock(g_lock);
        const SceneState* sc = punisher ? PunisherScene(punisher) : nullptr;
        if (!sc) {
            return false;
        }
        for (const auto id : sc->actors) {
            RE::Actor* actor = ActorFor(id);
            if (actor && actor != punisher) {
                targets.push_back({ id, NameOf(actor) });
            }
        }
        return true;
    }

    std::vector<RequestOption> GetRequestOptions(RE::FormID target)
    {
        std::vector<RequestOption> out;
        std::lock_guard lock(g_lock);
        const auto it = g_actors.find(target);
        const SceneState* sc = it != g_actors.end() ? SceneOf(it->second) : nullptr;
        // Mini-game off: no strategies, so nothing a request could switch (ApplyRequestNow refuses).
        if (!sc || !g_settings.miniGame) {
            return out;
        }
        const ActorState& st = it->second;
        for (std::int32_t i = 0; i < static_cast<std::int32_t>(Strategy::kCount); ++i) {
            const auto s = static_cast<Strategy>(i);
            if (!StrategyAllowed(*sc, st, s)) {
                continue;
            }
            if (!NeedsTarget(s)) {
                if (s != st.strategy) {
                    out.push_back({ kStrategyKeys[i], RequestText(st, s, 0) });
                }
                continue;
            }
            // One per other actor (GetStrategyDecisionInput's rule).
            for (std::size_t j = 0; j < sc->actors.size(); ++j) {
                const RE::FormID id = sc->actors[j];
                if (id == st.id || g_actors.find(id) == g_actors.end() || (s == st.strategy && id == st.strategyTarget)) {
                    continue;
                }
                out.push_back({ std::string(kStrategyKeys[i]) + "_p" + std::to_string(j + 1), RequestText(st, s, id) });
            }
        }
        return out;
    }

    std::vector<std::string> GetPunishReasons(RE::FormID target)
    {
        std::vector<std::string> out;
        std::lock_guard lock(g_lock);
        if (const auto it = g_actors.find(target); it != g_actors.end() && SceneOf(it->second)) {
            const ActorState& st = it->second;
            // An AI actor's current strategy first, as others see it: "Nina appears to be focused on her own
            // enjoyment". The punish panel preselects it (index.html openPunishPanel).
            if (std::string why = CurrentStrategyReason(st); !why.empty()) {
                out.push_back(std::move(why));
            }
            for (const auto& r : st.reasons) {
                if (std::find(out.begin(), out.end(), r.reason) == out.end()) {
                    out.push_back(r.reason);
                }
            }
        }
        return out;
    }

    std::string GetCurrentStrategyReason(RE::FormID target)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_actors.find(target);
        return it != g_actors.end() && SceneOf(it->second) ? CurrentStrategyReason(it->second) : std::string{};
    }

    void SetReasonPicker(RE::Actor* target, const std::string& modEvent)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(target); st && SceneOf(*st)) {
            st->reasonPicker = Trimmed(modEvent);
        }
    }

    std::string GetReasonPicker(RE::FormID target)
    {
        std::lock_guard lock(g_lock);
        const auto it = g_actors.find(target);
        return it != g_actors.end() && SceneOf(it->second) ? it->second.reasonPicker : std::string{};
    }

    void AddPunishReason(RE::Actor* by, RE::Actor* target, const std::string& reason)
    {
        const std::string why = Trimmed(reason);
        if (why.empty()) {
            return;
        }
        std::lock_guard lock(g_lock);
        if (auto* st = Find(target); st && SceneOf(*st)) {
            PunishRecord rec;
            rec.by = by ? by->GetFormID() : 0;
            rec.target = st->id;
            rec.reason = why;
            rec.type = "external";
            auto& list = st->reasons;
            if (std::none_of(list.begin(), list.end(), [&](const PunishRecord& r) { return r.reason == why; })) {
                AddReasonLocked(*st, std::move(rec));
            }
        }
    }

    void DomOrderAnswer(std::int32_t token, bool obeyed)
    {
        // The strategy change and narrations run on the game thread (Papyrus calls this from a VM thread).
        SKSE::GetTaskInterface()->AddTask([token, obeyed]() {
            PendingDomOrder pending;
            Effects fx;
            {
                std::lock_guard lock(g_lock);
                const auto it = g_domOrders.find(token);
                if (it == g_domOrders.end()) {
                    return;
                }
                pending = std::move(it->second);
                g_domOrders.erase(it);
                const auto at = g_actors.find(pending.target);
                const SceneState* sc = at != g_actors.end() ? SceneOf(at->second) : nullptr;
                Strategy s = Strategy::kCount;
                RE::FormID t = 0;
                if (obeyed && sc && !pending.key.empty() && ParseRequest(*sc, at->second, pending.key, s, t)) {
                    SetStrategyLocked(*sc, at->second, s, t, false, fx);
                }
            }
            PostEffects(std::move(fx));
            webui_log::info("OrgasmEngine: DOM obedience roll for {:#x}: {}", pending.target, obeyed ? "obeyed" : "refused");
            if (pending.done) {
                pending.done(obeyed ? DecisionResult::kChanged : DecisionResult::kKept);
            }
        });
    }

    bool AskOrderNarrated(RE::Actor* by, RE::FormID target, bool order, const std::string& requestKey,
        const std::string& customText, bool fromPlayer)
    {
        if (!by) {
            return false;
        }
        std::string text;
        bool direct = false;
        {
            std::lock_guard lock(g_lock);
            const SceneState* sc = PunisherScene(by);
            const auto at = g_actors.find(target);
            if (!sc || at == g_actors.end() || target == by->GetFormID() || !InScene(*sc, target)) {
                webui_log::warn("OrgasmEngine: ask / order refused for {:#x} (no scene / not in it)", target);
                return false;
            }
            if (!requestKey.empty()) {
                Strategy s = Strategy::kCount;
                RE::FormID t = 0;
                if (!ParseRequest(*sc, at->second, requestKey, s, t)) {
                    webui_log::warn("OrgasmEngine: ask / order refused: '{}' not allowed for {:#x}", requestKey, target);
                    return false;
                }
                text = RequestText(at->second, s, t);
            } else {
                text = Trimmed(customText);
            }
            direct = PlayerScene(*sc);
        }
        RE::Actor* targetActor = ActorFor(target);
        if (text.empty() || !targetActor) {
            return false;
        }
        const std::string line = NameOf(by) + (order ? " orders " : " asks ") + NameOf(targetActor) + " to " + text + ".";
        const RE::FormID byId = by->GetFormID();
        // The decision and the narrations run on the game thread (Papyrus calls this from a VM thread).
        SKSE::GetTaskInterface()->AddTask([byId, target, order, requestKey, text, line, direct, fromPlayer]() {
            RE::Actor* asker = ActorFor(byId);
            RE::Actor* asked = ActorFor(target);
            if (!asker || !asked) {
                return;
            }
            if (fromPlayer) {
                NarratePlayer(line, asker, asked);
            } else {
                NarrateRequest(line, asker, asked, direct);
            }
            // The key applies at once (2026-12-13); after target's reply, "does it comply" may only take it back.
            if (!requestKey.empty()) {
                ApplyRequestNow(target, requestKey);
            }
            StrategyDecision::RequestComply(target, order ? "ordered" : "asked", line, byId, requestKey, text,
                [byId, target, order, requestKey, text, direct](DecisionResult result) {
                    const auto finish = [=](DecisionResult r) {
                        SettleRequest(target, requestKey, Refusal(r));
                        FinishRequest(byId, target, order, requestKey, text, direct, r);
                    };
                    // No decision (SkyrimNet off, no decisions provider, strategy decisions off, a failed request): a
                    // DOM slave rolls obedience (an order more likely obeyed than an ask); anyone else the engine
                    // plays obeys. A free-text request has nothing to apply and stays unanswered.
                    if ((result == DecisionResult::kDropped || result == DecisionResult::kUnknown) && !requestKey.empty()) {
                        if (IsDomInScene(target) &&
                            RollDomOrder(byId, target, requestKey, order ? kDomOrderStrength : kDomAskStrength, finish)) {
                            return;
                        }
                        result = ObeyNoDecision(target, requestKey);
                    }
                    finish(result);
                });
        });
        return true;
    }

    namespace
    {
        // SkyrimNet_DOM (soft): the Punish panel's reason, so a DOM slave's punishment keeps it
        // (SkyrimNet_DOM_API.PanelPunished). Nothing when SkyrimNet_DOM is not installed.
        constexpr const char* kDomScript = "SkyrimNet_DOM_API";

        // SkyrimNet_DOM is optional: its plugin must be loaded and expose PanelPunished. A player without DOM
        // crashed inside DispatchStaticCall (null deref) past the old type-only check, so the function is checked.
        bool DomPanelPunishedAvailable()
        {
            static int cached = -1;
            if (cached >= 0) {
                return cached == 1;
            }
            auto* dh = RE::TESDataHandler::GetSingleton();
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!dh || !vm) {
                return false;
            }
            const bool plugin = dh->LookupModByName("SkyrimNet_DOM.esp") != nullptr;
            bool api = false;
            if (plugin) {
                RE::BSTSmartPointer<RE::BSScript::ObjectTypeInfo> type;
                if (vm->GetScriptObjectType(RE::BSFixedString(kDomScript), type) && type) {
                    const auto* funcs = type->GetGlobalFuncIter();
                    for (std::uint32_t i = 0; funcs && i < type->GetNumGlobalFuncs(); ++i) {
                        if (funcs[i].func && std::string_view(funcs[i].func->GetName().c_str()) == "PanelPunished") {
                            api = true;
                            break;
                        }
                    }
                }
                if (!api) {
                    webui_log::warn("OrgasmEngine: SkyrimNet_DOM.esp is loaded but has no {}.PanelPunished (update SkyrimNet_DOM)", kDomScript);
                }
            }
            cached = api ? 1 : 0;
            webui_log::info("OrgasmEngine: DOM PanelPunished available={}", api);
            return api;
        }

        void NotifyDomPunishReason(RE::Actor* by, RE::Actor* target, const std::string& reason, bool strategy)
        {
            auto* vm = RE::BSScript::Internal::VirtualMachine::GetSingleton();
            if (!vm || !target || !DomPanelPunishedAvailable()) {
                return;
            }
            auto* args = RE::MakeFunctionArguments(std::move(by), std::move(target),
                RE::BSFixedString(reason.c_str()), std::move(strategy));
            RE::BSTSmartPointer<RE::BSScript::IStackCallbackFunctor> callback;
            if (!vm->DispatchStaticCall(kDomScript, "PanelPunished", args, callback)) {
                webui_log::warn("OrgasmEngine: {}.PanelPunished dispatch failed", kDomScript);
            }
        }
    }

    bool PunishNarrated(RE::Actor* punisher, RE::FormID target, const std::string& method, const std::string& location,
        const std::string& reason, std::int32_t amount, bool fromPlayer, const std::string& orderKey)
    {
        if (!punisher) {
            return false;
        }
        amount = InjuryEngine::Installed() ? std::max(amount, 1) : 1;
        // Punish spells (weak attack / Injury Engine torture) read spell lists outside the engine lock.
        const auto spells = Aid::PunishSpells(punisher);
        const Aid::WeakSpell* spell = Aid::FindWeakSpell(spells, method);
        PunishPlan plan;
        {
            std::lock_guard lock(g_lock);
            plan = PunishLocked(punisher, target, method, location, reason, spell, amount, orderKey);
        }
        if (plan.line.empty()) {
            return false;
        }
        plan.fromPlayer = fromPlayer;
        const RE::FormID punisherId = punisher->GetFormID();
        const RE::FormID spellForm = spell ? spell->form : 0;
        const float spellDamage = spell ? spell->minDamage : 0.0f;
        // The hit, the narrations and the decision run on the game thread.
        SKSE::GetTaskInterface()->AddTask([punisherId, target, plan, method, location, spellForm, spellDamage, amount]() {
            RE::Actor* p = ActorFor(punisherId);
            RE::Actor* t = ActorFor(target);
            if (!p || !t) {
                return;
            }
            // Before the hit: SkyrimNet_DOM's torture handler reads the reason when Injury Engine reports the hit.
            NotifyDomPunishReason(p, t, plan.reason, plan.strategyReason);
            // Injury Engine lands the hit silently and returns the feeling text; narrate it with the line.
            const bool asked = InjuryEngine::PunishText(p, t, method, location, spellForm,
                [punisherId, target, plan, method, location, spellForm, spellDamage, amount](std::string feeling) {
                    SKSE::GetTaskInterface()->AddTask(
                        [punisherId, target, plan, method, location, spellForm, spellDamage, amount, feeling]() {
                            ContinuePunish(punisherId, target, plan, method, location, spellForm, spellDamage, feeling,
                                true, amount);
                        });
                },
                amount);
            if (!asked) {
                ContinuePunish(punisherId, target, plan, method, location, spellForm, spellDamage, "", false, amount);
            }
        });
        return true;
    }

    bool CanPunish(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const SceneState* sc = actor ? PunisherScene(actor) : nullptr;
        if (!sc) {
            return false;
        }
        for (const auto id : sc->actors) {
            RE::Actor* a = ActorFor(id);
            if (a && a != actor) {
                return true;
            }
        }
        return false;
    }

    void EndScene(std::int32_t sid)
    {
        Effects fx;
        {
            std::lock_guard lock(g_lock);
            if (const auto it = g_scenes.find(sid); it != g_scenes.end()) {
                VisibilityProbe::Snapshot(sid, "end at", it->second.stage, it->second.stageCount, it->second.actors);
            }
            DropSceneLocked(sid, fx);
        }
        webui_log::info("OrgasmEngine: ended scene {}", sid);
        PostEffects(std::move(fx));
    }

    bool ConsumeOwnOrgasm(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        auto* st = Find(actor);
        if (!st || st->ownOrgasmsInFlight <= 0) {
            return false;
        }
        st->ownOrgasmsInFlight -= 1;
        return true;
    }

    std::int32_t NoteExternalOrgasm(RE::Actor* actor, const std::string& source)
    {
        Effects fx;
        std::int32_t count = 0;
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(actor);
            if (!st) {
                return 0;
            }
            const double now = Now();
            // Stage by enjoyment: no Ending_Check comes through this path, so the jump goes out here.
            const bool primaryDone = NotePrimaryFinished(*st);
            if (const SceneState* primaryScene = primaryDone ? SceneOf(*st) : nullptr;
                primaryScene && primaryScene->stage < primaryScene->stageCount) {
                fx.advances.push_back({ st->id, primaryScene->sid });
            }
            const float before = st->enjoyment;
            st->enjoyment = 0.0f;
            if (st->dom) {
                // Enjoyment climbs again from DOM's score. domStepAcc drives the arousal pushes, so they are unaffected.
                st->domProgress = 0.0f;
            }
            st->orgasmCount += 1;
            // No NoteEndReached here: no Ending_Check follows this path, so nothing would take or release the hold.
            StartAfterglow(*st, before, primaryDone);
            if (!primaryDone) {
                StartOrgasmHold(*st, before, now);
            }
            SpendRegen(*st, g_settings.regenOrgasmCost, fx);
            st->lastOrgasm = now;
            st->flashUntil = std::max(st->flashUntil, now + kFlashSeconds);  // not shorter than a gate pass's flash
            st->pending = false;
            st->pendingForce = false;
            st->deniedSent = false;
            st->lastMirrored = -1000;
            st->lastMirrorAt = now;
            count = st->orgasmCount;
            fx.events.push_back({ SKYRIMNET_SEXLAB_API::EngineEventType::kOrgasm, st->id, 0, source, 0.0f, count });
            webui_log::info("OrgasmEngine: external orgasm {:#x} source={} count={}", st->id, source, count);
            // Every orgasm checks all actors. The caller narrates this actor; the joiners go to the scene's
            // stash + window (individual=false), so both land in one DirectNarration. Engine off: SexLab
            // sends each actor's own orgasm, so no join.
            const SceneState* sc = g_settings.engineOff ? nullptr : SceneOf(*st);
            if (sc) {
                OrgasmGroupFx group;
                group.actors.push_back(st->id);  // marks the trigger as already in the group
                group.forced.push_back(0);
                JoinGroup(*sc, group, now, fx);
                group.actors.erase(group.actors.begin());
                group.forced.erase(group.forced.begin());
                group.individual = false;
                group.source = source;
                EmitGroup(std::move(group), fx);
            }
        }
        PostEffects(std::move(fx));
        return count;
    }

    bool AllowOrgasm(RE::Actor* actor, RE::Actor* allower)
    {
        Effects fx;
        bool fired = false;
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(actor);
            if (!st) {
                return false;
            }
            // Unblock and check in one lock, so the tick cannot fire first without the allow prefix.
            st->sceneBlocked = false;
            const SceneState* sc = SceneOf(*st);
            // Engine off: unblock only; SexLab decides the orgasm and the caller narrates the allow.
            if (!sc || g_settings.engineOff) {
                return false;
            }
            const double now = Now();
            OrgasmGroupFx group;
            for (const auto id : sc->actors) {
                auto at = g_actors.find(id);
                if (at == g_actors.end()) {
                    continue;
                }
                ActorState& other = at->second;
                // The allowed actor takes the normal orgasm test now, so a pass carries the allow prefix.
                const bool wants = id == st->id ? WantsOrgasm(other, now, true) : other.enjoyment >= kMaxEnjoyment;
                if (CanOrgasmNow(other, now) && wants) {
                    Fire(other, group, true, "allow", now, fx);
                }
            }
            fired = !group.actors.empty();
            if (fired) {
                JoinGroup(*sc, group, now, fx);
                group.allower = allower ? allower->GetFormID() : 0;
                group.allowed = st->id;
                EmitGroup(std::move(group), fx);
            }
            webui_log::info("OrgasmEngine: {:#x} allowed to orgasm by {:#x}, fired={}", st->id,
                allower ? allower->GetFormID() : 0, fired);
        }
        PostEffects(std::move(fx));
        return fired;
    }

    void ResetSpeedScale(RE::Actor* anyActorInScene)
    {
        std::lock_guard lock(g_lock);
        auto* st = Find(anyActorInScene);
        SceneState* sc = st ? SceneOf(*st) : nullptr;
        if (!sc || sc->levelOffset == 0) {
            return;
        }
        sc->levelOffset = 0;
        webui_log::info("OrgasmEngine: scene {} speed offset reset, level {} ({})", sc->sid, EffectiveLevel(*sc),
            kSpeedLevelNames[EffectiveLevel(*sc)]);
    }

    void SetStyleLevel(RE::Actor* actor, std::int32_t level)
    {
        if (!actor) {
            return;
        }
        const std::int32_t lv = std::clamp(level, 0, kSpeedLevelCount - 1);
        std::lock_guard lock(g_lock);
        g_styleLevels[actor->GetFormID()] = lv;
        auto* st = Find(actor);
        SceneState* sc = st ? SceneOf(*st) : nullptr;
        if (sc && !sc->actors.empty() && sc->actors.front() == actor->GetFormID() && sc->styleLevel != lv) {
            sc->styleLevel = lv;
            webui_log::info("OrgasmEngine: scene {} style level {} ({}), effective {} ({})", sc->sid, lv,
                kSpeedLevelNames[lv], EffectiveLevel(*sc), kSpeedLevelNames[EffectiveLevel(*sc)]);
        }
    }

    void ClearStyleLevel(RE::Actor* actor)
    {
        if (!actor) {
            return;
        }
        std::lock_guard lock(g_lock);
        g_styleLevels.erase(actor->GetFormID());
    }

    float GetEnjoyment(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        return st ? st->enjoyment : 0.0f;
    }

    void SetEnjoyment(RE::Actor* actor, float value, const std::string& source)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            const float next = std::clamp(value, 0.0f, kMaxEnjoyment);
            // Logged on change only: with the engine off, Mirror_Apply pulls SexLab's value every second.
            if (next != st->enjoyment) {
                st->enjoyment = next;
                webui_log::info("OrgasmEngine: {} set {:#x} enjoyment {}", source, st->id, st->enjoyment);
            }
        }
    }

    void AddEnjoyment(RE::Actor* actor, float delta, const std::string& source)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->enjoyment = std::clamp(st->enjoyment + delta, 0.0f, kMaxEnjoyment);
            webui_log::info("OrgasmEngine: {} added {} to {:#x} -> {}", source, delta, st->id, st->enjoyment);
        }
    }

    bool Arouse(RE::Actor* who, RE::Actor* target, float mult)
    {
        if (!who || !target) {
            return false;
        }
        Effects fx;
        bool ok = false;
        {
            std::lock_guard lock(g_lock);
            auto* tst = Find(target);
            if (!tst || g_settings.engineOff) {
                return false;
            }
            ok = ArouseLocked(who, target, *tst, g_settings.arouseAmount * std::max(0.0f, mult), true, fx);
        }
        PostEffects(std::move(fx));
        return ok;
    }

    bool Calm(RE::Actor* who, RE::Actor* target, float mult)
    {
        if (!who || !target) {
            return false;
        }
        Effects fx;
        bool ok = false;
        {
            std::lock_guard lock(g_lock);
            auto* tst = Find(target);
            if (!tst || g_settings.engineOff) {
                return false;
            }
            ok = CalmLocked(who, target, *tst, g_settings.calmAmount * std::max(0.0f, mult), true, fx);
        }
        PostEffects(std::move(fx));
        return ok;
    }

    void Edge(RE::Actor* actor, float seconds, const std::string& source)
    {
        Effects fx;
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(actor);
            if (!st) {
                return;
            }
            st->edgeUntil = std::max(st->edgeUntil, Now() + std::max(0.0f, seconds));
            fx.events.push_back({ SKYRIMNET_SEXLAB_API::EngineEventType::kEdge, st->id, 0, source, seconds,
                st->orgasmCount });
        }
        PostEffects(std::move(fx));
    }

    void SetRateModifier(RE::Actor* actor, const std::string& source, float mult)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->rateMods[source] = std::max(0.0f, mult);
        }
    }

    void ClearRateModifier(RE::Actor* actor, const std::string& source)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->rateMods.erase(source);
        }
    }

    void SetOrgasmBlocked(RE::Actor* actor, const std::string& source, bool blocked)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            if (blocked) {
                st->blocks[source] = true;
            } else {
                st->blocks.erase(source);
            }
        }
    }

    bool IsOrgasmAllowed(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        return st && !AnyBlock(*st);
    }

    void RequestOrgasm(RE::Actor* actor, bool force, const std::string& source)
    {
        std::lock_guard lock(g_lock);
        if (auto* st = Find(actor)) {
            st->pending = true;
            st->pendingForce = st->pendingForce || force;
            st->pendingSource = source.empty() ? "request" : source;
            webui_log::info("OrgasmEngine: {} requested orgasm {:#x} force={}", st->pendingSource, st->id, force);
        } else {
            webui_log::warn("OrgasmEngine: RequestOrgasm for unmanaged actor {:#x}",
                actor ? actor->GetFormID() : 0);
        }
    }

    std::int32_t GetOrgasmCount(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        return st ? st->orgasmCount : 0;
    }

    float GetSecondsSinceOrgasm(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        if (!st || st->lastOrgasm < 0.0) {
            return -1.0f;
        }
        return static_cast<float>(Now() - st->lastOrgasm);
    }

    bool IsManaged(RE::Actor* actor)
    {
        std::lock_guard lock(g_lock);
        return Find(actor) != nullptr;
    }

    void SetRates(float passive, float aggressor, float victim)
    {
        std::lock_guard lock(g_lock);
        g_settings.passiveRate = std::max(0.0f, passive);
        g_settings.aggressorRate = std::max(0.0f, aggressor);
        g_settings.victimRate = std::max(0.0f, victim);
        g_ratesOverridden = true;
    }

    std::uint32_t RegisterEventCallback(SKYRIMNET_SEXLAB_API::EngineEventCallback callback)
    {
        if (!callback) {
            return 0;
        }
        std::lock_guard lock(g_lock);
        const auto handle = g_nextCallback++;
        g_callbacks[handle] = callback;
        return handle;
    }

    void UnregisterEventCallback(std::uint32_t handle)
    {
        std::lock_guard lock(g_lock);
        g_callbacks.erase(handle);
    }

    bool CanArouse(RE::Actor* who)
    {
        std::lock_guard lock(g_lock);
        return who && CurrentAv(who, RE::ActorValue::kStamina) >= ArouseCost(Find(who));
    }

    void GetResourcePct(RE::Actor* who, float& magicka, float& stamina)
    {
        const auto pct = [who](RE::ActorValue av) {
            const float max = MaxAv(who, av);
            return max > 0.0f ? std::clamp(CurrentAv(who, av) / max * 100.0f, 0.0f, 100.0f) : 0.0f;
        };
        magicka = pct(RE::ActorValue::kMagicka);
        stamina = pct(RE::ActorValue::kStamina);
    }

    bool CanCalm(RE::Actor* who)
    {
        std::lock_guard lock(g_lock);
        if (!who) {
            return false;
        }
        return CurrentAv(who, RE::ActorValue::kMagicka) >= CalmCost(Find(who));
    }

    bool GetPlayerScene(std::vector<ActorView>& out)
    {
        return GetActorScene(RE::PlayerCharacter::GetSingleton(), out);
    }

    bool GetActorScene(RE::Actor* anchor, std::vector<ActorView>& out)
    {
        out.clear();
        std::lock_guard lock(g_lock);
        const auto* pst = Find(anchor);
        if (!pst) {
            return false;
        }
        const auto it = g_scenes.find(pst->sid);
        if (it == g_scenes.end()) {
            return false;
        }
        const double now = Now();
        for (const auto id : it->second.actors) {
            const auto at = g_actors.find(id);
            if (at == g_actors.end()) {
                continue;
            }
            auto* actor = ActorFor(id);
            const auto pct = [actor](RE::ActorValue av) {
                const float max = MaxAv(actor, av);
                return max > 0.0f ? std::clamp(CurrentAv(actor, av) / max * 100.0f, 0.0f, 100.0f) : 0.0f;
            };
            ActorView v;
            v.id = id;
            v.name = NameOf(actor);
            v.enjoyment = at->second.enjoyment;
            v.flashing = now < at->second.flashUntil;
            v.dom = at->second.dom;
            v.domChance = at->second.domChance;
            v.domArousal = at->second.domArousal;
            v.domStepChance = at->second.domStepChance;
            v.domLabel = at->second.domLabel;
            v.denied = at->second.sceneBlocked;
            if (NpcPicks() && AiDriven(at->second)) {
                v.strategy = HudLabel(at->second);
            }
            v.magicka = pct(RE::ActorValue::kMagicka);
            v.stamina = pct(RE::ActorValue::kStamina);
            out.push_back(std::move(v));
        }
        return !out.empty();
    }

    int StepPlayerSceneSpeed(int dir)
    {
        return StepSceneSpeed(RE::PlayerCharacter::GetSingleton(), dir);
    }

    int StepSceneSpeed(RE::Actor* anchor, int dir)
    {
        std::lock_guard lock(g_lock);
        auto* st = Find(anchor);
        SceneState* sc = st ? SceneOf(*st) : nullptr;
        if (!sc) {
            return -1;
        }
        // A clean plays at its own pace: gentle / forceful are off until it ends (2026-11-15 request).
        if (sc->cleaning || sc->preparing) {
            webui_log::info("OrgasmEngine: scene {} speed unchanged: {}", sc->sid, sc->cleaning ? "cleaning" : "preparing");
            return EffectiveLevel(*sc);
        }
        // Offset relative to the style, so the effective level moves exactly one step (passive gain only).
        const int level = EffectiveLevel(*sc);
        const int next = std::clamp(level + (dir > 0 ? 1 : dir < 0 ? -1 : 0), 0, kSpeedLevelCount - 1);
        sc->levelOffset = next - sc->styleLevel;
        webui_log::info("OrgasmEngine: scene {} speed level {} ({}) passive x{:.2f} (style {}, offset {})", sc->sid,
            next, kSpeedLevelNames[next], kSpeedLevels[next], sc->styleLevel, sc->levelOffset);
        return next;
    }

    int GetPlayerSceneSpeedLevel()
    {
        return GetSceneSpeedLevel(RE::PlayerCharacter::GetSingleton());
    }

    int GetSceneSpeedLevel(RE::Actor* anchor)
    {
        std::lock_guard lock(g_lock);
        auto* st = Find(anchor);
        SceneState* sc = st ? SceneOf(*st) : nullptr;
        return sc ? EffectiveLevel(*sc) : -1;
    }

    bool SetAutoPlay(bool on)
    {
        Effects fx;
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(RE::PlayerCharacter::GetSingleton());
            const SceneState* sc = st ? SceneOf(*st) : nullptr;
            if (!st || !sc) {
                return false;
            }
            g_autoPlaySticky = on;
            if (st->autoPlay == on) {
                return true;
            }
            st->autoPlay = on;
            if (on) {
                // The strategy BeginScene gave the player (Passive: none allowed then) is a placeholder: the
                // role default until the decision model picks one.
                TakeDefault(*sc, *st);
                st->nextStepAt = Now();
                st->pressesLeft = 0;
            }
            webui_log::info("OrgasmEngine: auto play {} (scene {}, strategy {})", on ? "on" : "off", sc->sid,
                InfoOf(st->strategy).key);
        }
        PostEffects(std::move(fx));
        return true;
    }

    bool IsAutoPlay()
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(RE::PlayerCharacter::GetSingleton());
        return st && SceneOf(*st) && st->autoPlay;
    }

    bool SetPlayerDriven(RE::Actor* actor, bool on)
    {
        Effects fx;
        {
            std::lock_guard lock(g_lock);
            auto* st = Find(actor);
            const SceneState* sc = st ? SceneOf(*st) : nullptr;
            if (!st || !sc || IsPlayer(actor)) {
                return false;
            }
            if (st->playerDriven == on) {
                return true;
            }
            st->playerDriven = on;
            webui_log::info("OrgasmEngine: {:#x} player-driven {} (scene {})", st->id, on, sc->sid);
        }
        PostEffects(std::move(fx));
        return true;
    }

    bool SceneIdOf(RE::Actor* actor, std::int32_t& sid)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        if (!st || !SceneOf(*st)) {
            return false;
        }
        sid = st->sid;
        return true;
    }

    bool SceneGenerationOf(RE::Actor* actor, std::uint64_t& generation)
    {
        std::lock_guard lock(g_lock);
        const auto* st = Find(actor);
        const auto* sc = st ? SceneOf(*st) : nullptr;
        if (!sc) {
            return false;
        }
        generation = sc->generation;
        return true;
    }

    void Narrate(const std::string& eventType, const std::string& msg, RE::Actor* source, RE::Actor* target)
    {
        if (msg.empty()) {
            return;
        }
        DispatchShell("Effect_Narrate",
            RE::MakeFunctionArguments(RE::BSFixedString(eventType.c_str()), RE::BSFixedString(msg.c_str()),
                std::move(source), std::move(target)));
    }

    void NarrateDirect(const std::string& msg, RE::Actor* source, RE::Actor* target)
    {
        if (msg.empty()) {
            return;
        }
        DispatchShell("Effect_NarrateDirect",
            RE::MakeFunctionArguments(RE::BSFixedString(msg.c_str()), std::move(source), std::move(target)));
    }

    void NarratePlayer(const std::string& msg, RE::Actor* source, RE::Actor* target)
    {
        if (msg.empty()) {
            return;
        }
        DispatchShell("Effect_NarratePlayer",
            RE::MakeFunctionArguments(RE::BSFixedString(msg.c_str()), std::move(source), std::move(target)));
    }

    void Save(SKSE::SerializationInterface* intfc)
    {
        std::lock_guard lock(g_lock);
        if (!intfc->OpenRecord(kRecord, kRecordVersion)) {
            webui_log::error("OrgasmEngine: co-save open failed");
            return;
        }
        const double now = Now();
        // AnimEngine scenes never survive a load (AnimEngine releases their actors): not saved.
        const auto saved = std::count_if(g_scenes.begin(), g_scenes.end(),
            [](const auto& kv) { return !AnimEngineOrgasm::IsAnimEngineSid(kv.first); });
        intfc->WriteRecordData(static_cast<std::uint32_t>(saved));
        for (const auto& [sid, sc] : g_scenes) {
            if (AnimEngineOrgasm::IsAnimEngineSid(sid)) {
                continue;
            }
            intfc->WriteRecordData(sid);
            intfc->WriteRecordData(sc.hasPlayer);
            intfc->WriteRecordData(sc.stage);
            intfc->WriteRecordData(sc.stageCount);
            intfc->WriteRecordData(sc.finalDone);
            // v3: stage timers, pause, final-stage clock.
            intfc->WriteRecordData(static_cast<std::uint32_t>(sc.stageSecs.size()));
            for (const float secs : sc.stageSecs) {
                intfc->WriteRecordData(secs);
            }
            intfc->WriteRecordData(sc.leadIn);
            intfc->WriteRecordData(sc.paused);
            intfc->WriteRecordData(sc.finalElapsed);
            // v4: gate state, so a mid-hold save does not re-roll the gate for the same actors on load.
            intfc->WriteRecordData(sc.gateDone);
            intfc->WriteRecordData(sc.gateAwait);
            // v5: Together progress clock.
            intfc->WriteRecordData(sc.stageElapsed);
            // v7: mini-game rates (fixed per scene, so not recomputable from the current animation).
            intfc->WriteRecordData(sc.ratesKnown);
            intfc->WriteRecordData(sc.mgRates);
            intfc->WriteRecordData(sc.calibrated);
            intfc->WriteRecordData(sc.mgPassiveRate);
            intfc->WriteRecordData(sc.mgStepRate);
            intfc->WriteRecordData(static_cast<std::uint32_t>(sc.actors.size()));
            for (const auto id : sc.actors) {
                const auto at = g_actors.find(id);
                const ActorState st = at != g_actors.end() ? at->second : ActorState{};
                intfc->WriteRecordData(id);
                intfc->WriteRecordData(st.enjoyment);
                intfc->WriteRecordData(st.orgasmCount);
                intfc->WriteRecordData(static_cast<std::int32_t>(st.role));
                intfc->WriteRecordData(st.skill);
                intfc->WriteRecordData(st.lewd);
                intfc->WriteRecordData(false);  // was mental break; kept so the record layout is unchanged
                intfc->WriteRecordData(st.sceneBlocked);
                intfc->WriteRecordData(st.dom);
                intfc->WriteRecordData(st.jitter);
                intfc->WriteRecordData(st.domProgress);
                intfc->WriteRecordData(st.domStepAcc);
                intfc->WriteRecordData(st.domPrepaid);
                intfc->WriteRecordData(st.rushing);
                const float since = st.lastOrgasm < 0.0 ? -1.0f : static_cast<float>(now - st.lastOrgasm);
                intfc->WriteRecordData(since);
                intfc->WriteRecordData(static_cast<std::uint32_t>(st.blocks.size()));
                for (const auto& [src, on] : st.blocks) {
                    WriteString(intfc, src);
                    intfc->WriteRecordData(on);
                }
                intfc->WriteRecordData(static_cast<std::uint32_t>(st.rateMods.size()));
                for (const auto& [src, m] : st.rateMods) {
                    WriteString(intfc, src);
                    intfc->WriteRecordData(m);
                }
                // v5: bonus, Together curve, mini-game strategy.
                intfc->WriteRecordData(st.bonus);
                intfc->WriteRecordData(st.curveP);
                intfc->WriteRecordData(static_cast<std::int32_t>(st.strategy));
                intfc->WriteRecordData(st.strategyTarget);
                intfc->WriteRecordData(static_cast<RE::FormID>(0));   // was forcedBy (removed)
                intfc->WriteRecordData(static_cast<std::int32_t>(0));  // was forcedAction (removed)
                // v6: stamina regen.
                intfc->WriteRecordData(st.regen);
            }
        }
        // v8: sticky auto play.
        intfc->WriteRecordData(g_autoPlaySticky);
    }

    void Load(SKSE::SerializationInterface* intfc, std::uint32_t version, std::uint32_t)
    {
        if (version < 1 || version > kRecordVersion) {
            webui_log::warn("OrgasmEngine: co-save version {} unsupported, skipped", version);
            return;
        }
        std::lock_guard lock(g_lock);
        g_scenes.clear();
        g_announce.clear();
        g_announceSent.clear();
        g_requestUndo.clear();
        g_styleLevels.clear();
        g_actors.clear();
        g_domOrders.clear();
        g_autoPlaySticky = false;
        std::uint32_t droppedScenes = 0;
        std::uint32_t droppedActors = 0;
        std::uint32_t sceneCount = 0;
        if (!intfc->ReadRecordData(sceneCount)) {
            return;
        }
        for (std::uint32_t s = 0; s < sceneCount; ++s) {
            SceneState sc;
            std::uint32_t actorCount = 0;
            if (!intfc->ReadRecordData(sc.sid) || !intfc->ReadRecordData(sc.hasPlayer) ||
                !intfc->ReadRecordData(sc.stage) || !intfc->ReadRecordData(sc.stageCount) ||
                !intfc->ReadRecordData(sc.finalDone)) {
                webui_log::error("OrgasmEngine: co-save truncated");
                return;
            }
            sc.beganAt = Now();  // not saved: an untimed scene's NPC steps wait one more grace
            if (version >= 3) {
                std::uint32_t stageCount = 0;
                if (!intfc->ReadRecordData(stageCount) || stageCount > 256) {
                    webui_log::error("OrgasmEngine: co-save truncated");
                    return;
                }
                std::vector<float> secs(stageCount, 0.0f);
                for (auto& v : secs) {
                    if (!intfc->ReadRecordData(v)) {
                        return;
                    }
                }
                bool leadIn = false;
                if (!intfc->ReadRecordData(leadIn) || !intfc->ReadRecordData(sc.paused) ||
                    !intfc->ReadRecordData(sc.finalElapsed)) {
                    webui_log::error("OrgasmEngine: co-save truncated");
                    return;
                }
                ApplyStageTimers(sc, secs, leadIn);
            }
            if (version >= 4) {
                if (!intfc->ReadRecordData(sc.gateDone) || !intfc->ReadRecordData(sc.gateAwait)) {
                    webui_log::error("OrgasmEngine: co-save truncated");
                    return;
                }
            }
            if (version >= 5 && !intfc->ReadRecordData(sc.stageElapsed)) {
                webui_log::error("OrgasmEngine: co-save truncated");
                return;
            }
            if (version >= 7) {
                if (!intfc->ReadRecordData(sc.ratesKnown) || !intfc->ReadRecordData(sc.mgRates) ||
                    !intfc->ReadRecordData(sc.calibrated) || !intfc->ReadRecordData(sc.mgPassiveRate) ||
                    !intfc->ReadRecordData(sc.mgStepRate)) {
                    webui_log::error("OrgasmEngine: co-save truncated");
                    return;
                }
            } else {
                // No saved rates: calibrate from the saved timers (SetStageTimers skips unchanged ones).
                sc.ratesKnown = true;
                CalibrateMiniGame(sc);
            }
            if (!intfc->ReadRecordData(actorCount)) {
                webui_log::error("OrgasmEngine: co-save truncated");
                return;
            }
            for (std::uint32_t a = 0; a < actorCount; ++a) {
                ActorState st;
                RE::FormID oldId = 0;
                std::int32_t role = 0;
                float since = -1.0f;
                std::uint32_t n = 0;
                bool legacyBroken = false;  // mental break was removed; the saved flag is read and dropped
                if (!intfc->ReadRecordData(oldId) || !intfc->ReadRecordData(st.enjoyment) ||
                    !intfc->ReadRecordData(st.orgasmCount) || !intfc->ReadRecordData(role) ||
                    !intfc->ReadRecordData(st.skill) || !intfc->ReadRecordData(st.lewd) ||
                    !intfc->ReadRecordData(legacyBroken) || !intfc->ReadRecordData(st.sceneBlocked) ||
                    (version >= 2 && !intfc->ReadRecordData(st.dom)) ||
                    (version >= 3 &&
                        (!intfc->ReadRecordData(st.jitter) || !intfc->ReadRecordData(st.domProgress) ||
                            !intfc->ReadRecordData(st.domStepAcc) || !intfc->ReadRecordData(st.domPrepaid))) ||
                    (version >= 4 && !intfc->ReadRecordData(st.rushing)) ||
                    !intfc->ReadRecordData(since) || !intfc->ReadRecordData(n)) {
                    webui_log::error("OrgasmEngine: co-save truncated");
                    return;
                }
                for (std::uint32_t b = 0; b < n; ++b) {
                    std::string src;
                    bool on = false;
                    if (!ReadString(intfc, src) || !intfc->ReadRecordData(on)) {
                        return;
                    }
                    st.blocks[src] = on;
                }
                if (!intfc->ReadRecordData(n)) {
                    return;
                }
                for (std::uint32_t m = 0; m < n; ++m) {
                    std::string src;
                    float mult = 1.0f;
                    if (!ReadString(intfc, src) || !intfc->ReadRecordData(mult)) {
                        return;
                    }
                    st.rateMods[src] = mult;
                }
                if (version >= 5) {
                    std::int32_t strategy = 0;
                    std::int32_t forcedAction = 0;
                    RE::FormID target = 0;
                    RE::FormID forcer = 0;
                    if (!intfc->ReadRecordData(st.bonus) || !intfc->ReadRecordData(st.curveP) ||
                        !intfc->ReadRecordData(strategy) || !intfc->ReadRecordData(target) ||
                        !intfc->ReadRecordData(forcer) || !intfc->ReadRecordData(forcedAction)) {
                        webui_log::error("OrgasmEngine: co-save truncated");
                        return;
                    }
                    // SexLab stops every scene on load, so no saved strategy is used: the fields are read to keep
                    // the record layout and dropped (a scene that starts later gets its own defaults).
                    (void)strategy;
                    (void)target;
                    (void)forcer;
                    (void)forcedAction;
                }
                if (version >= 6 && !intfc->ReadRecordData(st.regen)) {
                    webui_log::error("OrgasmEngine: co-save truncated");
                    return;
                }
                // Read to keep the record layout, then dropped (see below).
                (void)oldId;
                (void)role;
                (void)since;
                ++droppedActors;
            }
            // SexLab cancels every scene on load (same reason ActorLocker drops its co-saved locks), so a restored
            // scene is always dead. Keeping it only let a new scene that reused the thread id within
            // kStaleSceneSeconds "resume" it: old enjoyment, gate and orgasm counts, no opening strategy decision,
            // and primaryFinished (not saved) back to false. The next BeginScene starts clean instead.
            ++droppedScenes;
        }
        // Sticky auto play: the player's next scene starts in auto play (BeginScene).
        if (version >= 8) {
            intfc->ReadRecordData(g_autoPlaySticky);
        }
        webui_log::info("OrgasmEngine: co-save read {} scene(s), {} actor(s), not restored (SexLab ends scenes on "
                        "load) auto_play={}",
            droppedScenes, droppedActors, g_autoPlaySticky);
    }

    void Revert()
    {
        std::lock_guard lock(g_lock);
        g_scenes.clear();
        g_announce.clear();
        g_announceSent.clear();
        g_requestUndo.clear();
        g_styleLevels.clear();
        g_actors.clear();
        g_domOrders.clear();
        g_autoPlaySticky = false;
    }

    SKYRIMNET_SEXLAB_API::IOrgasmEngineV2* GetInterface()
    {
        return &g_interface;
    }
}

extern "C" __declspec(dllexport) void* RequestOrgasmEngineAPI(SKYRIMNET_SEXLAB_API::InterfaceVersion a_version)
{
    // V2 extends V1 (same object, appended vtable), so V1 callers get it too.
    if (a_version == SKYRIMNET_SEXLAB_API::InterfaceVersion::V1) {
        return static_cast<SKYRIMNET_SEXLAB_API::IOrgasmEngineV1*>(OrgasmEngine::GetInterface());
    }
    if (a_version == SKYRIMNET_SEXLAB_API::InterfaceVersion::V2) {
        return OrgasmEngine::GetInterface();
    }
    return nullptr;
}
