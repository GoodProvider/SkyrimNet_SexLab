https://github.com/GoodProvider/SkyrimNet_SexLab/releases/tag/0.37.12

Requires SkyrimNet 0.25.0+ (built against beta26 rc4).

## 0.37.13 (unreleased)

### Hotkeys
- The menu hotkey now works on Delete, Insert, Home, End, PgUp, PgDn, the arrows, Num /, right Ctrl, right Alt and Pause. Before, pressing those keys did nothing
- A menu hotkey set to Enter is now Num Enter, like the scene keys

## 0.37.12

### NPC strategy
- New dashboard category **NPC minigame actions**: a master toggle plus one per NPC action
- With NPC strategy picks off, every NPC plays Arouse all and the HUD shows no strategy
- **Stuck stage punish** is now off by default
- During a clean everyone is Passive; during a prepare the giver focuses on the receiver
- In a cuddle every NPC switches to Non-sexual; requests and orders end
- Strategy changes are narrated as one line for the whole cast, once things settle
- Asked, ordered or punished NPCs switch strategy at once; a refusal switches them back
- The keep-talking summary covers all your presses since the last one, in present tense

### Options list
- New setting **Options list wait (seconds)**, default 10 (was a fixed 3 s)
- When the wait runs out, the last-stage list starts its highlighted line once nobody talks
- Num \* starts the highlighted line at once
- The list ignores Enter, Num 6 and Space for 3 s after it opens or moves
- The final stage stays held while the list is up; the scene no longer ends under it

### Punish and Aid
- Punish hits: no upper limit (was 10), starts at 5
- With Injury Engine, Aid's **Heal up to** opens on what the selected part needs
- Body parts list the most recently damaged first, then healed ones, then head to toe

### Narration
- Num + / Num - is spoken: "Bob picks up the pace to forceful."
- Victim scenes say who does what: "Bob and Mary rape DoDo.", "Bob forces Mary to cuddle."
- The victim start no longer repeats "Bob is sexually assaulting DoDo."
- An orgasm that ends the play is narrated right after the last stage, not up to 30 s later
- "Bob is orgasming. again." now reads "Bob is orgasming again."
- First times and intersex lines are part of the start narration again

### Animation Selection and Description Editor
- The mod picks described animations first when it picks on its own
- Animation Selection opens on "described" (falls back to any when nothing is described)
- An empty list offers a **remove** button for the filters that emptied it
- Picking cuddle turns gender matching off
- After a prepare, the Intent pulldown moves on to vaginal or anal
- New **−** button removes an actor from the Scene Creator or a running scene
- Moving an actor in the Description Editor moves their victim mark too

### Handler_UDNG crash bug
- Fixed: Handler_UDNG.esp could crash the game while loading a save (0.37.10 and 0.37.11)

### Install
- New FOMOD page **Multi-orgasm Mini Game** with three boxes: **Vanilla SexLab** (off), **Multi-orgasm mini-game** (on) and **NPCs play mini-game** (on)
- Vanilla SexLab turns this mod's orgasm engine off, as in plain SexLab
- Vanilla SexLab also turns the scene HUD off (enjoyment bars and scene controls). Turn them back on under Scene HUD in the dashboard

### Mini-game off
- Always Orgasm Together: everyone's enjoyment now rises together from 0 to the shared orgasm
- The Together curve strength setting is gone
- With the mini-game off, calm, arouse, aid and auto play stay on the HUD, dimmed, and do nothing
- Keys 1-4 still pick who Num 1 deny / allow acts on, with the mini-game off
- The ask panel lists no strategy requests with the mini-game off (punishing still works)
- Mini-game and NPC minigame actions settings now say they need the Multi-Orgasm Mini-game

### HUD
- No more magicka and stamina bars on the HUD; the enjoyment bars are longer. Skyrim's own meters still show when you spend them

### Dashboard
- **Enjoyment** is now **Orgasm Engine**, placed after **Controls** and before **Scene HUD** and **Editor**
- Its first settings are Disable OrgasmEngine, Orgasm mode and Stages follow enjoyment
- **Display DOM slave enjoyment** moved to **Debug**
- **Enjoyment budget for strategy play** moved to **NPC minigame actions**

### Scene Creator
- **Start** is always lit: with nothing chosen it starts a random animation from the list

## 0.37.11

### Scenes
- After an orgasm the scene goes on to the last stage (it could hold on the one before until Num 6)
- After swapping two actors, the scene's description uses the new order right away
- A solo scene starts on **Arouse self** (was Passive). Group scenes still start on **Arouse all**
- Stages that follow enjoyment play their animation through once before moving on
- Picking another animation after an orgasm ("continue") no longer ends it after 30 seconds

### NPC actions and dialogue
- NPCs can stop a scene again when told to; a victim alone in a scene can stop it too
- Turning **Allow NPCs to stop a scene** back on needs a save and reload
- An NPC who agrees to an instruction in dialogue now does it, and keeps doing it
- Fixed uuid errors in the SkyrimNet log from the SexLab activity prompt

### Mini-game
- An NPC who agrees to (or gives in to) an order keeps following it instead of drifting back
- Only a clearly defiant answer breaks an order; "disobeyed your order" becomes a punish reason
- New setting **Order break confidence** (default 0.9, 0 = off)
- Punishing for something unrelated no longer makes the NPC drop the ordered strategy
- Punish menu: what the NPC is doing now is listed first and picked by default

### Orgasm engine
- Aroused actors no longer start a scene near orgasm: new setting **Starting enjoyment cap** (25)
- Fixed: an ended scene could start again on a late stage event

### WebUI
- Scene menu: turning **rape** on stops filtering related words (aggressive, forced, spanking, ...)
- Animations in your selected list stay on top; the list below only shows filter matches
- Scene creator: when nothing matches, it drops rape, then bound, then sexual until something does
- New **cuddle** filter word (cuddling, spooning, snuggling); lap pillow animations count as cuddle
- New **loving** filter word: finds loving, romantic and sensual animations
- New **cuddle** intent: cuddle on; sexual, bound, rape, necro, aggressive and spanking off
- Intent menu is now a grid: one row per act, one column per actor
- Description Editor: actor ▲▼ work after picking another animation, without switching back
- Animation tables: the description column can show tags instead, and has a text filter
- Fixed a crash when swapping two actors in the Description Editor (SexLab 1.6x)
- Last-stage list: the selected line is marked `*`; the cuddle line uses the cuddle intent

## 0.37.10

### Animations (untested)
- New: stage descriptions from OStimNet for Billyy, Leito, Anubs and Nibbles SLAL animations
- Described animations 265 → 573: Billyy 175 → 284, Anubs 3 → 111, Leito 12 → 58, Nibbles 1 → 40
- Fixed: a few GoodProvider descriptions were lost to duplicate files; more animations described

### WebUI
- Settings: a table shows how many animations each animator has, and how many have descriptions

## 0.37.9

### SexLab P+ (untested)
- Fixed: on P+, SLSB-converted packs (e.g. Billyy) had no scene descriptions; they now use ours

## 0.37.8

### DOM slaves
- A Diary of Mine slave's stages now follow her: low stages until she can become aroused
- The second-to-last stage plays just before she can melt; the melt goes to the final stage
- Stages no longer reach the final stage on a timer while she can't orgasm yet
- Fixed: a DOM slave never came in positions like fisting that have no vaginal/anal/oral tag

### Bondage panel
- Plug Vaginal / Plug Anal now list soul gem, inflatable and other plugs from every DD mod
- Piercing Vaginal now lists its piercings, and a worn plug shows as equipped

### Injury Engine
- With Injury Engine installed, the Whip actions are off; NPCs torture through Injury Engine

## 0.37.7

### Options key and hotkeys
- **Num /** shows or hides a choice list mid-scene: the NPC picks what to do next while it plays
- **Num \*** starts the highlighted line of any list; **Num 0** is now auto play / take control
- If you saved Num = for auto play, it stays until you reset it in the dashboard
- Num 0 at an NPC-only scene now joins it ("with Nina" / *leave*); narration names you
- The HUD follows a Windows numpad; *aid* (Num Enter) sits beside *ask* (Num .) on the bottom row
- With no AI decision, an asked / ordered / punished NPC now agrees and does what you asked
- A Diary of Mine slave rolls obedience instead; an ask is obeyed most, a punishment least
- Fixed: a key bound to Num = did nothing on keypads with a real = key

### Ask before a scene
- New setting **Ask before starting a scene with the player** (Animation Selection)
- Choices: always, never for rape, or never
- When it does not ask, the scene goes ahead as if you said Yes
- The Animation Selector still opens if its own setting allows it
- Only **Start** in the Animation Selector starts the scene; Escape or Close cancels it

### Animation Selector setting
- **Open Animation Selector for new player animations** is now a pulldown
- Choices: always, never for rape, or never
- never for rape: scenes with a victim skip the selector and use a matching or random animation
- If you had it switched off, set it to **never** after updating

### Femdom first
- When women force a man (every attacker female, every victim male), **femdom** is tried first
- This applies in the Animation Selector and when no selector opens
- If no animation matches with femdom, the tag is dropped and a normal animation is used
- A woman forcing a woman no longer adds femdom

### DOM slaves
- Fixed: a denied DOM slave who climaxed anyway still flashed and counted an orgasm on the HUD
- While denied, the slave's step bar reads *orgasm denied* instead of *just orgasmed*
- Fixed: DOM slaves could not orgasm in a SexLab scene when Diary of Mine's act flags were stuck

### Prepare list
- After a prepare you see the full last-stage list again; only the NPC's choices are limited

### Cum on body descriptions toggle
- New dashboard setting **Add cum on body descriptions to prompt** (default off)
- Off hides the warm / drying cum bio lines; cum is still tracked, narrated and can be cleaned

### Who is the victim
- Fixed: the LLM could make the attacker the victim (Nia assaulted Bob, but Nia became the victim)
- The assault and punishment actions now say plainly who is the victim
- Fixed: narrating that someone rapes the NPC you talk to ("Bob rapes Nia") did not start a scene

### SexLab P+ missing animations (untested)
- Fixed: on SexLab P+, many animations were missing from the Scene panel's list
- Missing were solo animations, female creatures, and positions any sex can play
- After updating, P+ players must run **Rebuild Animation Database** once (Settings panel)

## 0.37.6

### Solo scenes
- A solo scene (toys too) is narrated as masturbation, not "receiving vaginal sex from"
- A solo scene no longer counts as a first time for Lover's Ledger

## 0.37.5

### Intent pulldown
- New **Intent** pulldown in Animation Selection, the Scene Creator and the Description Editor
- Options: sexual, kissing, cuddle, vaginal / anal <name>, oral to, prepare and clean <name>, custom
- A pick sets the filter words; clicking a tag word or the gender panel switches it to custom
- It starts on sexual, unless you turned the sexual word red
- A pick aimed at someone puts them in position 0 (for a cock: the one using their mouth)
- Each animation added to the list keeps the intent shown then, as a badge before its name
- An animation can be in the list more than once, each with its own intent; the chain plays all
- The menu opens in columns of 8 and keeps one act's options (prepare Bob, prepare Mary) together
- The HUD's stage row shows the scene's intent (e.g. "vaginal sex", "kissing", "preparing pussy")
- The animation table's "genders" column is now headed "orgasm"

### Clean
- New actions **Clean cock** and **Clean pussy**: an NPC cleans someone with their mouth
- Outside a scene they start a two-person clean; in a shared scene they switch it to a clean
- A clean has no enjoyment or orgasm. The HUD shows "cleaning" and the pace keys are off
- It plays stages 1 and 2 (**Clean stage length** each, dashboard, default 10 s), then the list
- A clean ends on the last-stage list, so a scene can open with a clean and go on into sex
- Narrated as "Coralyn starts cleaning Bob's cock" and "Coralyn finishes cleaning Nia's pussy."
- Clean animations never use a dildo
- Clean Cum is now described as wiping with a cloth or hand; Clean cock / pussy use the mouth
- Saying "clean her pussy" again while it is being cleaned no longer switches animations

### Prepare
- New actions **Prepare cock** and **Prepare pussy**: an actor readies the other with their mouth
- The prepared actor's enjoyment still rises, the preparer never orgasms; the HUD shows "preparing"
- At the list the NPC picks between ending the scene and the sex it leads to
- After a pussy that is vaginal; after a cock, vaginal or anal

### Last stage
- The list follows the cast: one actor, two people (cuddle, vaginal, oral, anal, clean) or a group
- A two-person line puts the right actor in each position before the switch
- Once someone reached their orgasm limit, the NPC may only pick End scene, Cuddle or Clean
- In a victim scene the end and cuddle lines read from the aggressor's side; only the victim cleans
- A line that opens the Description Editor starts on that line's filter, with nothing picked
- With Animation Selection on, the list's timer opens the Description Editor for the selected line
- In a scene you're in or control, the list never picks for you when the afterglow runs out
- The orgasm that ends the scene switches to the last stage at once

### Animation filter
- The gender pulldown is now a **gender button** that opens a small panel
- match: gender or positions. orgasm: one name per actor, white (must), red (must not) or grey
- White and red names set the actor table's O / - and seat the actors to fit
- With gender grey, the orgasm names ignore sex: "oral to Coralyn" also finds blowjobs
- Futa animations are offered only when the cast has a futa; AllFuta needs everyone to be one
- The cuddle list line's "none orgasms" filter now applies
- Fixed: after clicking bound back to grey, rape could no longer be set red

### Scene Creator and Description Editor
- New **C** column on every animation that isn't current: C adds it if needed and makes it current
- Scene Creator: it opens with an empty chain; the scene starts on the first (blue) entry
- Description Editor: click a listed animation to remove it, any other to add it
- Switching back to a listed animation brings back its intent (a clean goes on cleaning)
- After you change the animation, the actor table's ▲▼ arrows are hidden
- Fixed: a Scene Creator chain could start on a random entry instead of its first

### Mini-game strategies
- Renamed: arouse all / self / others / {name}, deny self / others (new) / {name}; others unchanged
- Ask / Order list them the same way ("arouse Mary")
- When only one actor is expected to orgasm, they start on arouse self and the rest on arouse them
- Tease is gone. Old saved dashboard defaults still work

### Stages
- When enjoyment jumps several stages, each stage in between plays for about 4 seconds
- In a scene you're in or control, a stage is never pushed forward after the stuck-stage time
- With nobody able to orgasm (cuddle, spooning), each stage moves on at its own timer
- A non-sexual animation picked after a sexual one moves through its stages on its own again

### Victim scenes
- Fixed: with endings off, a victim scene looped stage 3 → 1 instead of ending
- The mid-scene switch shows the last-stage list first ("Next: ..." selected)
- A victim alone in a scene (e.g. forced masturbation) now stops when told to

### Locked actors
- The Scene Creator lists locked actors and actors in a scene last with a 🔒; Yes unlocks them
- Unlocking ends any scene they are in, including another mod's SexLab scene and an OStim scene
- An actor with a stale "(Ostim)" flag gets the 🔒 too; Yes clears the flag
- The Control Panel's actor pulldown shows the 🔒 too; picking one asks to unlock it

### Scene that never started (untested)
- A scene SexLab ends before it starts animating no longer says "finish ... failed to orgasm"
- A stop said during setup still gets its stop line

### Bug Fixes
- Fixed: "prepare / clean her pussy" (any cunnilingus action) had the licking actor reversed

## 0.37.4

### Scene style
- Style no longer speeds up or slows down animations
- Gently / normally / forcefully now set how fast enjoyment builds on its own: 80% / 100% / 110%
- The HUD slower / faster keys (Num − / Num +) step these levels, not animation speed
- The "Animation speed" dashboard settings are gone

### Last stage
- The last-stage list shows which key moves to the line above (−) and below (+) the current one

### Scenes restarting (untested)
- If another mod keeps restarting a SexLab scene with the same actors, a message names its hooks
- The log names the hooks and tags of every SexLab scene another mod started

### SkyrimNet 1.0.0 bug (untested)
- Fixed: on SkyrimNet 1.0.0, NPCs got no scene context during sex ("unresolved reference token")
- SkyrimNet 1.1.1 or newer is still recommended

## 0.37.3

### DOM slaves
- A DOM slave's bar shows their DOM arousal step, from "orgasm impossible" to "orgasm very likely"
- New setting "Display DOM slave enjoyment" lists what goes into DOM's orgasm roll (off by default)
- A DOM slave leads the stage only after everyone else and isn't punished for a stuck stage
- Decisions and narration follow DOM: a slave under level 25 isn't described as aroused
- A DOM slave's stamina budget follows their DOM arousal
- Refusing to change strategy gives DOM the punishment reason "refusing to have sex"
- DOM slaves count towards "Maximum serial punishment rejects"

### Animation chain
- Scene Creator and Description Editor list the scene's chain of animations at the top
- Click a row to add or remove an animation; ▲ / ▼ reorder. All / None are gone
- New **last animation** pulldown: **end**, **loop**, or **NPC choice** (default)
- The last stage offers "Next: <animation>", preselected, without asking the NPC
- Fixed: Ctrl+click in the Description Editor used only the last animation you picked
- Animations you picked play in turn at the last stage

### Animation filter
- Scene Creator takes less room; actor tables show four actors before they scroll
- Filter tags show counts, such as "sexual (76)"; click one to cycle white / red / grey
- sexual, vaginal, oral, anal, bound, rape and necro have their own line under the filter
- Animation lists open sorted by `freq asc`: least-played animations first
- The animation list keeps at least eight rows; the Description Editor scrolls instead

### Mini-game
- Ask, order and punish decisions wait for the target's reply and follow it
- A yes/no check decides whether the reply agreed; "<name> agrees to / refuses …" is narrated
- The punishment is narrated at once, without "<name> chooses to ..."
- New setting "Maximum serial punishment rejects" (default 3): the NPC then gives in

### SexLab P+ (untested)
- Several animations picked with Ctrl+click: P+ plays only the last one
- A chain of one animation on **loop** steps back a stage instead of restarting

### Bug Fixes
- Fixed: a kiss or cuddle could stay on its first stage forever with auto advance off
- Fixed: HUD stage keys (Num 4 / 5 / 6, end) sometimes did nothing during your scene
- Fixed: clicking a random start twice could start the same scene twice
- Fixed: a busy game could reopen a scene SexLab had already ended
- Still looking into scenes that end seconds after starting on a new game: send Papyrus.0.log
- Fixed: a woman's solo scene could pick a male masturbation animation (and the reverse)
- Fixed: a DOM slave's orgasm could end a scene her partner was still leading
- Fixed: with Magelight, reopening the WebUI right after closing it could swallow every key

### WebUI
- Verbose logging adds `[UI layout]` lines; turn it on when reporting window size problems
- "Stages follow enjoyment" moved to the top of the Enjoyment settings

## 0.37.2

### Diary of Mine 8.5.6d
- Fixed: the DOM handler uses Diary of Mine 8.5.6d's values for arousal and step rolls

### AnimDB
- Fixed: human casts got creature animations at the last stage and in the Scene Creator
- A load that finds an interrupted animation database build restarts it
- A new game no longer rebuilds an animation database that already has animations

### SexLab P+ (untested)
- Fixed: a save made during the animation database build crashed the game on load
- Saves that already hold the bad data are not repaired

## 0.37.1

### Creatures
- Creatures are recognized; animation lists show **MC** (male creature) and **FC** (female creature)
- Filtering by gender or position lists only your creature's animations: a wolf gets canine ones
- Scenes started by NPCs or actions with a creature now pick creature animations
- Fixed: a werewolf player got human animations at the last stage and in the Description Editor

### Orgasm engine
- Fixed: arousing an actor stayed blocked for a full minute after an orgasm, not just the afterglow

## 0.37.0

### Stages follow enjoyment
- With the engine on, stages follow one actor's enjoyment instead of their timers, both ways
- That actor is male first, then female; in femdom animations the woman leads (if she can orgasm)
- HUD: Num 4 and Num 6 are greyed while stages follow enjoyment
- Num 5 cycles: *timer* (stages on timers), *pause*, then *enjoy* (follow enjoyment again)
- New setting **Stuck scene: end after** (30 s): an NPC-only scene with no new enjoyment high ends
- **Stuck stage: punish after** now defaults to 15 s (was 30). A value you saved stays
- Opening a menu during a held stage no longer counts toward the stage's time limit
- The enjoyment bars move smoothly instead of in steps

### Last stage and endings
- After a passed orgasm check, the scene goes to the last stage at once, not after the voice
- On the last stage a list offers Stop, Cuddle, vaginal, oral or anal sex. NPCs choose themselves
- Num - / Num + move the list; Num 6, Enter or Space picks a line; its timer picks the current one
- After an orgasm the bar sinks smoothly (new setting **Afterglow drain**, default 10 s per 100)
- The last stage ends about 2 s after every bar is 0 and nobody is talking (it often waited 30 s)
- An orgasm below the last stage holds the stage while the bar sinks and the narration finishes
- A draining bar can't be raised by a partner's presses
- Num 4 on the last stage goes back to stage 1; stages follow enjoyment again once the bar is 0
- Num 5 pauses the animation and the countdown; the bar keeps sinking
- New settings **Open Animation Selector** for new player / non-player animations (off = random)
- Fixed: a new animation from the list no longer runs to its last stage with no orgasm
- Fixed: Num 4 right after the jump to the last stage no longer ends the scene (SexLab 1.6x)

### Victim scenes
- The aggressor's orgasms end the scene. The victim's orgasm no longer jumps to the final stage
- At the aggressor's orgasm count the animation goes to its last stage and the end list appears
- An earlier aggressor orgasm also goes to the last stage, then a new animation starts at stage 1
- The aggressor orgasms at 100 enjoyment, not a minute later. A woman's bar no longer sticks
- Only an aggressor punishes a stuck scene, and only a victim who isn't pleasing them
- With a victim and only women as aggressors, the **femdom** tag is added

### Animation filter
- Scene Creator and Description Editor share one animation row: sexual, bound, rape, necro, sort
- Each word cycles on click: white = must have, red = must not have, grey = no filter
- **sexual** starts white. **rape** starts red, and white once someone is marked victim
- **bound** starts red unless someone wears heavy bondage. It also covers yokes, cuffs, rope, chains
- Bound animations are left out unless someone wears heavy bondage, even with DD tags off
- A bound scene counts as rape: while bound is on, the rape word is grey, never red
- **necro** starts red, and white when someone in the scene is dead (dead actor untested)
- Picks without the menu (end list, AI starts) also leave necro out unless someone is dead
- Animations named necro or bound (e.g. `FB_NecroFemDomCow`) count as such without the tag
- Tables have a sort pulldown (default, freq, name) and a **freq** column of play counts
- New animations prefer described ones, then ones that fit the cast, then the least played
- In double dildo, tribbing and scissoring animations both women can orgasm by default
- A position not expected to orgasm shows `-` instead of m / f and matches either gender
- Description Editor: the header above the stage descriptions reads "animation name: tags"
- Description Editor: an animation pick and a style change now give one narration

### Mini-game
- Moves are no longer narrated one by one; the keep-talking nudge says what everyone did last
- Strategy presses hold back stamina and magicka by enjoyment (**Enjoyment budget**, default on)

### Punish
- Punishing an NPC for what they are doing now can also order them to do something else
- With the AI decisions off, a punished NPC turns to pleasing whoever punished them

### Aid
- Aid panel: body parts go from most to least injured (a first time counts as one point)
- Aid starts on the top injured part, and healing that part clears its first time
- The Punish panel lists body parts head to legs; injured parts are still red

### SexLab P+ (untested)
- SexLab P+ 2.17 or newer is now required. On P+ 2.15 the game crashed at the end of every scene
- On an older P+ a message at load says so; holds, the end list and the LLM ending are then off

### Magelight UI
- Magelight UI 0.30.1+ can host the menus instead of Prisma UI (used when both are installed)
- Magelight menus follow the Dashboard UI scale
- Fixed (Magelight): Escape now closes the Aid panel

### Skyrim VR (untested)
- With the hotkey enabled, **Grip + A** on either controller opens or closes the menu (Magelight)
- New settings **VR menu button**, modifier and hand under Controls. B / Y closes the menu

### Bug Fixes
- Fixed: a crash when punishing from the Punish panel without SkyrimNet_DOM (or an older DOM)
- Fixed: the Description Editor's animation filter could open on gender `any`
- Fixed: an actor added in the Description Editor could not be marked as victim
- Fixed: Cuddle found no animations
- Fixed: a new scene right after a load could pick up the old scene's enjoyment and orgasms
- Fixed: a long menu no longer runs out a scene's waits (P+ actor change, ending watch)

## 0.36.6

### Aid
- Food, drink and ingredients that restore health or stamina can be used as Aid, like potions
- The Aid panel opens on the most damaged body part
- Aid and Punish can target the throat (Injury Engine: lungs)

### NPC strategy
- NPCs now press in quick bursts and tire out: stamina to arouse, magicka to calm
- Fixed: NPCs no longer argue with their own strategy. The Arouse and Calm LLM actions are removed
- Removed the settings NPC strategy step interval and LLM mini-game strength

### Controlling a scene you aren't in
- Controlling an NPC (Num *): Arouse, Calm, Deny, Ask, Order, Punish and Aid are your own actions
- The NPC you control keeps playing its strategy and answers Ask and Order
- Fixed: the Ask / Order / Punish key looked disabled in a solo scene you control
- Your HUD Aid, Ask, Order and Punish are always narrated right away

### Punish
- A punished NPC's new strategy now holds for 30 seconds
- The narration says what the punished actor chose
- Tortured past 80% (Injury Engine), the punished actor gives in and submits
- Punished NPCs now see what happened in the scene, so repeated punishment can work
- DOM slaves' open punishment reasons show in the Punish panel

### DOM slaves
- Bar fill = the non-random orgasm score; the % over the bar end = chance the next roll works
- Arouse on an aroused slave fills their aroused timer first

### Target menu
- New "hug" option: a quick hug, not a scene
- Removed the "platonic" option (the scene setting is still in Scene Creator)

### Description Editor
- Nearby actors can be added to a running scene with **+** (up to 5) and taken off with **✕**
- After adding, pick an animation that fits the new group, then Continue
- The animation table has a filter row: favorites star, gender and name filters

### Prompts
- Scene data in prompts is live, even at scene start or with a menu open
- Cum on actors is now kept by the SKSE plugin. Cum recorded before this update is lost

### Bug Fixes
- Fixed: an NPC's Deny Orgasm was refused when the victim was you
- Fixed: Clean Cum, Dress and Undress were never offered to NPCs
- Fixed: scene endings never used the afterglow template
- Fixed: raw `{{sla.ctors.0}}` braces in several animation descriptions

### WebUI
- Scene Creator: new row above the table (Start by, counts, All / None)

## 0.36.5

### WebUI
- Fixed a lock-up when a sex request arrived with the SkyrimNet dashboard open
- The dashboard (or any other focused menu) now closes before the SexLab dialogue opens

## 0.36.4

### Lover's Ledger
- Works with the latest Lover's Ledger
- The virgin-blood line moved from Lover's Ledger into this mod
- New dashboard option **Virgin blood on first vaginal / anal** (Narration, default off)
- It needs Lover's Ledger
- It is added to the scene-start narration on an actor's first time receiving vaginal or anal sex
- New installer option **First vaginal or anal sex causes soreness and bleeding** (off by default)
- It turns the dashboard option on once at first load. You can turn it off again in the dashboard
- The damaged pussy / ass marks of a first time now use the same check

### Dead actors can join scenes (untested)
- SkyrimNet_SexLab no longer changes a corpse's Health
- On SexLab 1.66, pick the new installer option **SexLab 1.66 corpse patch**
- The patch is not needed on SexLab P+
- Don't use the patch with SLSO (SexLab Separate Orgasm)
- Without the patch, the option turns itself off when you unpause and a message names the file

### Scenes (untested)
- NPCs no longer walk out of a scene to follow a sandbox / camp package from a SkyrimNet action mod
- Their packages come back when the scene ends
- AP Anal descriptions: "lays on their hands and knees with feet in the air" (was "there" / "hair")

## 0.36.3

### Scene narration
- The scene-start narration no longer comes up to a minute late
- New dashboard setting **Silence before keep-talking** (Narration, default 8 s, 0 = off)
- After that much silence, an actor in your scene keeps talking. Speakers take turns
- Scenes without a written description now say who receives ("Hulda is receiving anal sex from …")
- So NPCs no longer swap who is doing what to whom

### Scene start messages
- The scene-start narration is shorter
- First times (Lover's Ledger) and who is intersex now go out as an event just before it
- Only the virgin-blood line (when that Lover's Ledger option is on) stays in the start narration

### Dead actors can join scenes
- New SkyrimNet dashboard option **Dead actors can join scenes** (Actions, default off)
- When on, corpses show in the TargetMenu and can be picked for a scene
- Necro scenes on SexLab 1.6x are no longer cancelled right after they start
- That includes necro scenes started by another mod
- The corpse stays dead. NPC dialogue actions never pick a corpse

### Actor Info layout
- The Actor Info title (source, name, gender) now runs across the top of the view, not down the left

## 0.36.2

### Victim scene ending
- With a victim, the stage before the last waits for the aggressor's orgasm (Multi-Orgasm Mini-game)
- Everyone else then gets their chance to orgasm with them, and the scene moves to the last stage
- New MCM setting **Longest wait for the aggressor** (Scene ending, default 120 s, 0 = no limit)
- An aggressor's early orgasm no longer ends the scene

### NPC-only ending hold
- Without the player, the last stage waits half as long for the orgasm dialogue (15 s, not 30)

### Actor Info view
- New **Actor Info** view in the WebUI, replacing the Lover's Ledger view
- With TT Lover's Ledger: encounter counts, favorite acts and lovers; click a lover to target them
- Without it: SexLab's stats (sex count, last partner, sexuality, purity, skills)
- Pick an actor's gender (male / female / intersex) for SexLab. OStim still uses the body
- Changing the actor in the ControlPanel keeps the view open and shows the new actor

### Futa / intersex
- SexLab P+: a female with a The New Gentleman penis now counts as futa when picking animations
- Intersex actors can fill male or female positions

### OStim TargetMenu
- New **OStim** option in the TargetMenu when OStimNet is installed; OStim plays the scene
- Pick who joins, the victim, the method and the intent as usual

### Aid panel potions
- The Aid panel remembers what you picked last time
- Potions can be **drunk**
- An NPC offered one (to drink or on the lips) can accept or refuse; a refusal can be punished
- When an NPC offers you one, you get a Yes / No choice
- Stamina potions offer drink, lips, ass, pussy and penis
- A potion on ass, pussy, lips or penis during a matching act is shared by both, with narration
- An Aid spell on an undamaged part or someone at full health still shows its effect and is narrated

### Punish panel
- A custom reason no longer punishes straight away: OK sets the reason, and Punish starts it
- An NPC's current mini-game behavior is offered as a reason ("Nina appears to be focused on…")
- Punish and Aid list damaged parts first, worst on top, in red; hover one for its torture bar
- With TT Lover's Ledger, a first vaginal or anal scene marks pussy or ass as damaged

### Verbose logging
- New SkyrimNet dashboard option **Debug > Verbose logging**. Turn it on when reporting a bug
- It adds much more detail to the logs and shows in the prompts what the SexLab sections saw
- Turn it off afterwards: the extra lines are also sent to the LLM
- Fixed: onlookers were sometimes told they could or couldn't see a scene from another's position
- Fixed: characters in a scene didn't know about it in what they said in its first seconds

### Scene start messages (untested)
- When SexLab refuses an actor, a message says why ("SexLab: Lydia can't join - dead")

### Recursion warning bug (untested)
- Fixed: a repeating "JMapValueToJson … stuck in a recursion loop" warning, sometimes then a crash
- It could also damage another mod's saved data (seen with a tears/drool overlay mod)
- Less log spam after loading a save mid-scene

### Enjoyment runaway bug
- Fixed: on SexLab P+, enjoyment could run far out of range during a scene

### Slow P+ start bug (untested)
- Fixed: on SexLab P+, scenes from the animation database could take close to a minute to start

## 0.36.1

### AnimDB bug
- Fixed: the animation database stayed empty on 0.36.0 (every rebuild "finished" with 0 animations). Rebuild it once after updating
- A failed animation database build now says so instead of "ready"

### Dead Actor bug (untested)
- Fixed: necro animations with a corpse (e.g. FunnyBizness) ended right after starting on SexLab 1.6x

## 0.36.0

### Injury Engine
- Injury Engine (optional): Punish wounds a body part, Aid heals it
- Injury Engine: torture bar per body part; Aid opens on the most hurt part
- Injury Engine: Punish spells are Flames, Frostbite and Sparks; Hits box for several hits
- Injury Engine sexual body parts stay off until you agree to enable them

### SexLab P+
- SexLab P+ supported: database, scene endings, pause and stage keys all work 

### Force/Punish/Ask/Order 
- Force is now Ask / Order / Punish (Num .): ask or order a change, punish a refusal
- Punish anyone in any scene, for a reason, by slap, pinch, punch, pull or a spell
- The punished one answers; the AI decides how they react
- NPCs can punish too (new Scene Punish action)

### Aid
- Aid moves to Num Enter; pick who casts and on whom
- Aid healing spells keep healing up to the points you choose

### NPC strategy 
- Strategies renamed (deny self, deny all, focused, ...) and open to every role
- Together, Greedy, Forced orgasm, Accept force, Hold back, Cum quick and mental break removed
- NPCs pick strategies from what was said and what just happened
- NPCs sense enjoyment as closeness to orgasm, not as arousal

### Disable OrgasmEngine 
- New setting to switch orgasms back to SexLab / SLSO (Enjoyment)
- Fixed SLSO edging hiding orgasms from other mods

### SLO Arouse 
- SLO Aroused NG: every orgasm now lowers arousal (optional)

### Bug Fixes 
- Fixed actors staying locked ("Name (locked)") after loading a save
- Changing animation mid-scene restarts at stage 1

### WebUI 
- Animation favorites in Scene Creator (★ column and filter)
- Description Editor: Start button plays the picked animation at once
- Scene Creator: Start greyed until an animation is selected
- Fixed Scene Creator opening empty for NPC-started scenes
- New Clean Cum option and NPC action
- Bondage panel: Start now changes devices missing from the bundled list
- Old pre-Beta-25 action and prompt copies removed

## 0.35.2

- New Num * key: AI auto-plays you, or take control of an NPC's scene
- Auto play stays on across scenes and saves until you press Num * again
- Decision model (e.g. Jev) now picks NPC mini-game strategies
- New Orgasm mode pulldown (also in MCM): Together or Mini-game
- Mini-game pacing: no orgasms in the first half; Mutual ends together
- AI-only scenes: last orgasm at second-to-last stage, then a clean end
- Fixed scenes stuck on their last stage forever
- New Aid (Num 0) and Force (Num .) panels; NPCs can use them too
- Aid and Force can target a body part; Force can use weak attack spells
- Aid and Force spells now show their glow, effects and sounds
- Arouse/Calm no longer makes anyone speak
- Hold Shift to arouse/calm the other actor without changing focus
- Arousal never falls below enjoyment during scenes (optional)
- Arousal, cooldowns and edging no longer advance while paused or in a menu
- Animations with sex acts tagged "sexual"; affection/platonic skip them
- Scene Creator lists only free actors; blocked ones greyed with reason
- Fixed Scene Creator not letting you add a nearby actor again
- Settings warns on animation DB mismatch; Rebuild DB button added
- Fixed hug narration naming the wrong actor
- NPCs can't hug/kiss/start scenes with actors already in a scene
- Stage keys ignored while SexLab is switching stages
- Menus open much faster; TargetMenu no longer flickers
- Description Editor: actor toggles are per-scene; new Load button
- Leash panel moved to SkyrimNet_Leashed; update it with this version

## 0.35.1

- New PgUp/PgDn keys swap actor positions; new stage narration option
- Removed old TargetMenu Stop/Stage/Position/Animation entries
- Deny/allow orgasm are plain events again (Transform option removed)
- Fixed weapon being unusable after a hug
- Rebuilt SKSE plugin for Skyrim 1.7.x / 1.7.99
- Fixed camera restore after locking free camera and when scenes end
- Right/left mouse arouse/calm by default in mini-game scenes

## 0.35.0

- New Prisma hotkey overlay and Num-pad scene hotkeys
- New optional orgasm mini-game; NPCs can play it too
- Style sets animation speed (gentle, normal, forceful)
