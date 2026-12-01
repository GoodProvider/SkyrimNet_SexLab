# Hotkeys and in-scene controls

Enable the optional hot key in the SkyrimNet dashboard plugin settings (**Enable Start Sex / Edit Stage hotkey**, default **backslash** `\\`). A dashboard save rebinds the key in-game; you do not need to open the MCM or reload. The in-game MCM only points at that page. Do not bind this to the same key as SkyrimNet_Leashed’s leash panel.

Skyrim VR (Magelight UI only): with the hotkey enabled, **Grip + A** on either controller opens or closes the menu (settings **VR menu button**, modifier and hand under Controls). Point with the laser; B / Y closes it. Untested in a headset.

The first time you press it on a save, if the animation database does not match SexLab's animation count, a dialog warns of a likely problem and offers to rebuild the database. Press the hotkey again to open the overlay.

## Out of animation

- Start a sexual act with crosshair NPC, or between NPCs not under crosshair
- Dress / undress under crosshair (including silently)
- **Punish:** spanking, spanking nude, whip, rape
- **Affection** (SexLab): hug, kiss, cuddle, spoon, headpat
- **Player rapes** / **rapes player**
- OstimNet installed: swap SexLab vs OStim framework
- Domination slave (`SkyrimNet_DOM.esp`): starts route through DOM handler APIs
- **Leash** (`SkyrimNet_Leashed.esp`): opens the SkyrimNet_Leashed PrismaUI leash panel (same as that mod’s panel hotkey). Shown only when Leashed is loaded. Does not require Leashed’s own hotkey to be enabled. On the PrismaUI Target Menu, **leash** closes this overlay first, then opens Leashed.

## In SexLab animation

- Change sex style (Tag Editor dialogs on)
- Add / edit per-stage description
- Set whether a given actor expects an orgasm

Stage JSON format: [../authors/animations.md](../authors/animations.md).

## WebUI menus

In-game PrismaUI target / sex menus (SKSE DLL). Build and paths: [../developers/webui.md](../developers/webui.md). Target Menu **leash** (when `SkyrimNet_Leashed.esp` is loaded) hides this overlay and opens Leashed’s bar.

While this overlay is open, other mods’ hotkeys (including SexLab stage/adjust keys) are ignored so you can type in description fields. The mouse still moves and WebUI text fields accept typing. Escape and this mod’s menu hotkey still work.

## Scene keys (numpad + PgUp / PgDn)

These keys work while you are in a scene, or while you control an NPC in another scene with **Num 0** (below). They work with NumLock on or off.

```
-------------------------------------------------------------------------
|            |               | / options | * start       | - slower  |
| PgUp PosUp | 7 (SkyrimNet) | 8 calm    | 9 arouse      | + faster  |
| PgDn PosDn | 4 previous    | 5 pause   | 6 next        |           |
|            | 1 deny        | 2 end     | 3 free camera |           |
|            | 0 auto                    | . punish      | Enter aid |
-------------------------------------------------------------------------
```

Num 3 is SexLab's own **Toggle Free Camera** key, set in the SexLab MCM; this mod doesn't bind it, but the HUD shows it. Num 7 is left for SkyrimNet. The layout follows a Windows numpad, which has no Num = key.

The dashboard can't tell Num Enter from the main Enter key: a hotkey set to Enter always means **Num Enter**.

If you saved keys in the dashboard before this layout, reset them there to get the new defaults.

To rebind a key, open the SkyrimNet dashboard (**Scene HUD** / **Mini-game**) and press the new key. Keep NumLock **on** while you do this, or the browser records Num 7 as Home. Each time the game starts, loads a save, or saves dashboard settings, the mod writes every current binding to `Data/SKSE/Plugins/SkyrimNet_SexLab/hotkey-map.json` (with MO2, look in the overwrite folder).

## Scene HUD (player scenes)

While you are in a SexLab scene, a small HUD appears in the upper left, where the WebUI ControlPanel sits. It has no background, it doesn't pause the game, and it hides whenever a menu or the WebUI is open. Each group can be switched on or off in the dashboard (**Scene HUD** / **Mini-game**):

- **Enjoyment:** one bar per actor. The bar pulses near orgasm and flashes during one. In a scene the AI plays out, the flash starts the moment the orgasm is triggered and lasts until about 2 seconds into the spoken reply. A Diary of Mine slave's bar shows the slave's DOM arousal in steps of 100: the fill is the position inside the current step, and the text on the bar says what DOM can do now, from "orgasm impossible" to "orgasm very likely". Arousal builds slowly and carries over between scenes, so the bar can stay low for a whole scene. Reaching 100 only lets DOM roll for the slave to become aroused. Each Arouse or Calm press moves the bar by the same amount in every step. It pulses from 94 once DOM could really orgasm. A full bar doesn't guarantee an orgasm: the % on the bar is the chance of the next small roll made during the scene.
- **Display DOM slave enjoyment** (off by default): a list in the upper right while a Diary of Mine slave has sex, also in scenes without you. Under each slave's name, the first values add up to the bar total, followed by the amount needed for the next step and the step's name. Then come the values that count towards the current chance and the threshold the roll must be under, and last the inputs. Values appear once they are not zero. Gold values add to a total below them. Blue marks the roll and values decided by their own random check. Grey values are inputs.
- **Controls:** a fixed grid laid out like the numpad. Each label names what pressing its key will do.

  ```
                     Num /    Num *    Num -     Num -
                     options  start    gentle    up
   PgUp     Num 7    Num 8    Num 9    Num +     Num +
   PosUp             calm     arouse   forceful  down
   PgDn     Num 4    Num 5    Num 6
   PosDn    prev     play     next
            Num 1    Num 2    Num 3
            deny     end      free 📷
            Num 0             Num .    Num Enter
            auto              ask      aid
  ```

  The HUD draws Num Enter on the bottom row beside *ask*, because ask and aid mirror each other. On a real numpad, Enter spans the 3 and . rows.

  Num 7 is dimmed with no label (it belongs to SkyrimNet). *start* and the right column (*up*, *down*) show only while a choice list is up.

  - **Num 0** (*auto* / *control*) hands your scene to the AI or takes it back. See [Join and auto play](#join-and-auto-play).
  - **Num /** (*options* / *hide*) shows or hides the choice list. The first press asks the NPC what to do next, while the animation keeps playing. The cell reads *…* while they decide. Then the choice list (the same lines as the last stage, below) comes up on their pick, the cell reads *hide*, and a **Num \*** *start* cell appears beside *options*. Num - / Num + move up and down, and **Num \*** starts the highlighted line (End scene ends the scene). Num 6 still steps the stage, and Enter / Space keep their normal jobs. **Num /** again (or **Num 4**) hides the list and stays on the current stage; pressed while the NPC is still deciding, it cancels the ask. The stages keep moving while the list is up. If the final stage comes first, the list stays as the last-stage list on the same line: the stage is held and the NPC isn't asked again. If the AI can't answer (AI off, an error, or no NPC to ask), the line after End scene is highlighted. Pressed on the final stage, it opens the normal last-stage list, which **Num /** can't hide (the cell is dimmed).
  - **Num \*** (*start*) starts the highlighted line of any list. It is only shown, and only does something, while a list is up.
  - **Num 2** ends the scene.
  - **Num .** (*ask*) opens the **Ask / Order / Punish** panel. It works in every scene, whatever your role. The cell reads *ask*.
    - **Ask / order:** "*subject* *asks* / *orders* *object* to *request*." The **request** lists what the object can be asked to do right now, in the words of the strategy ("be passive and let things happen", "arouse Bob"), or **custom** (type your own words). It works in the mini-game, on NPCs the AI plays. It is narrated ("Bob orders Nina to be passive and let things happen."), the AI decides what Nina does, and she answers on her own line: "Nina agrees to Bob's request to …" or "Nina refuses Bob's request to …". A refusal is remembered as something she can be punished for.
    - **Punish:** "*subject* *punishes* *object* by *method* *object*'s *body part*, because *reason*." The **reason** lists what the object can be punished for (a request she refused, a reason another mod gave, and, for an NPC the AI plays in the mini-game, what she is doing right now: "Nina appears to be focused on her own enjoyment"), then **no reason** (the "because …" is left off) and **custom** (opens a box to type your own; Enter or OK puts it in the reason, and **Punish** still starts it).
    - **Hits** (punish, Injury Engine only): how many hits land, from 1 up to Injury Engine's **Maximum lashes per action** (shown beside the box). More than one reads "… by slapping Nina's ass 3 times".
    - **Order** (punish, when the reason is what the NPC is doing right now: "Nina appears to …"): a second line, "and orders them to *strategy*", tells them what to do instead. The AI still decides whether they obey or defy, but a choice to obey always takes effect. With SkyrimNet (or its decisions) off, the NPC simply obeys an ask, order or punishment, and a Diary of Mine slave's own obedience roll decides instead: an ask is obeyed least often, an order more often, and a punishment most often. Refusing becomes a new reason to punish them, and above 80% torture they obey without being asked. To punish without an order, pick another reason.
    - **Subject:** anyone in the scene (default: you, or the NPC you control). **Object:** anyone else in the scene, you included.
    - **Method** (punish): slap, pinch, punch, pull, one of the subject's **weak attack spells** (Novice or Apprentice spells that damage health, such as Flames or Sparks; with Injury Engine instead its **torture spells**, Flames / Frostbite / Sparks (torture): the ones you know for you, all three for an NPC only when Injury Engine's "NPC must already carry a whip" is off), or **custom** (type what it is, such as *biting*). **Body part:** body, face, nipples, ass and so on, or **custom**. Damaged parts are listed first, most damaged on top (a first time counts as damaged), in red; parts with the same damage, and the undamaged ones after them, go from head to legs. Hover one to see its torture bar beside it. With **TT Lover's Ledger**, a first vaginal or anal scene also marks pussy or ass as damaged ("first time"), even with no torture points.

    A punishment is narrated, for example "Bob punishes Nina by pinching Nina's nipples, because Nina refused Bob's order to be passive." With *body* no part is named, and with no reason the "because …" is left off. With **Injury Engine** installed, the line is followed by how it feels to Nina ("Nina's nipples throb in tight, bruised points. …"). A spell reads "… by hitting Nina's ass with Sparks". The spell's effects show, but the target only takes its smallest damage, never enough to kill, and doesn't turn hostile.

    The panel opens with what you picked last time, wherever it still fits: the same people, verb, request, method, body part, reason and hits (custom text too). A reason that no longer applies is replaced by another one at random, or *no reason*. Picking a sexual body part while Injury Engine has them off asks "Do you wish to enable torture sexual parts?"; **Yes** turns Injury Engine's setting on and saves it.

    The narration makes the target answer, and the AI decides from there how they behave: they might give in, resist or turn the tables. Lines the NPCs were about to say are dropped and the ask, order or punishment is always narrated directly, whatever the Mini-game narration level. The cell is greyed out when nobody else is in the scene.

    In the mini-game, what the target does follows their spoken reply: after an ask, an order or a punishment for a refused request, the AI is asked whether the reply complied, and only then does the strategy change (or stay). After **Maximum serial punishment rejects** (default 3, 0 = never) punishments in a row, the NPC gives in without being asked.
  - NPCs can punish too (**SexLab_Scene_Punish**): anyone in the scene, the player included.
  - **Num 5** cycles how stages move. The cell names what a press does next:
    - *timer* (greyed, with *prev* and *next*): stages are following enjoyment. Press to put stages on their timers; they keep running.
    - *pause*: stages are on their timers. Press to pause the current stage.
    - *enjoy*: the stage is paused. Press to unpause and go back to following enjoyment. The stage moves straight to the one that matches the main actor's enjoyment, which can be an earlier stage.

    In the last stage (below) the cell only switches between *pause* and *play*, and nothing is greyed. A pause holds the animation and the list's countdown; the bars of whoever orgasmed keep sinking.
  - **Num 4 / Num 6** go to the previous / next stage, and stages then run on their timers. They are greyed while stages follow enjoyment, but still work. A new animation always goes back to following enjoyment and clears a pause. In the last stage they work differently (below) and never switch to timers.
  - **PgUp / PgDn** (*PosUp* / *PosDn*) swap the actors' roles forward / back (SexLab's swap positions; nothing happens in solo or creature scenes). The current stage description is narrated with the actors in their new roles, at the **Position change narration** level (Narration settings; default Direct).
  - **Num 1** denies or allows the focus actor's orgasm. The cell reads *deny* or *allow*. A denied actor shows 🔒 after their bar, keeps gaining enjoyment, and cannot orgasm. The change is sent as an event: "<you> forbids <them> from orgasming without permission." / "<you> permits <them> to orgasm." Allowing tests them for orgasm; if they orgasm, the normal orgasm narration starts "You allowed them to orgasm."
  - **Num 3** is SexLab's free camera. While it is on, the cell reads *lock*; press Num 3 again to go back to the normal third-person camera with mouse look. When the scene ends, the camera returns to first or third person, whichever it was when the scene began.
  - **Num - / Num +** step the scene one speed level slower / faster: *gentle* (80%), *normal* (100%), *forceful* (110%). The level scales passive enjoyment gain only; animations always play at normal speed. Each cell shows the level a press switches to (at *normal*: *gentle* / *forceful*); at the slowest or fastest level it shows a dimmed *—*. The scene style sets the starting level (gently / normally / forcefully), and a style change resets it. A burst of speed presses gives one narration, and scene start / status messages use the level ("Bob and Alice are forcefully …").
- **Last stage:** a list sits to the right of the HUD. Its lines follow the cast:
  - **One actor:** End scene, Continue masturbating.
  - **Two people** (Bob and Mary here; "X to Y" means X does it to Y): End scene, Start cuddle together, Start vaginal together (two women get "Mary fucks Sue" and "Sue fucks Mary"), Start oral Bob to Mary / Mary to Bob, Start anal Bob to Mary / Mary to Bob, Clean cock Mary to Bob, Clean pussy Bob to Mary. Who has a cock or a pussy decides the vaginal and clean lines, so two men get no vaginal line and a futa gets both clean lines.
  - **Three or more:** End scene, Cuddle, Continue orgy.
  - **The Intent pulldown** (Animation Selection, Scene Creator and Description Editor; between Start and the initiator): **sexual, kissing, cuddle, vaginal <name>, anal <name>, oral to <name>, prepare <name>, clean <name>, custom** (vaginal <name> only for someone with a pussy). Picking one sets the filter words (for example oral to Coralyn: oral white, Coralyn's orgasm name white, everyone else red; clean <name> and prepare <name>: oral white, dildo red, that actor white, everyone else red). A pick aimed at someone puts that actor in position 0 (for a cock's oral, clean or prepare: the one using their mouth); it turns the gender match white, and only when nothing fits does gender turn grey on its own. The one doing it is the initiator (or the other actor when the initiator is the one named). An animation added to the list takes the pick shown at that moment and keeps it, shown before its name; changing the pulldown later does not change animations already in the list. The same animation can be added again (it stays in the rows below), each entry with its own intent; clicking an entry at the top removes only that entry. Each pick first sets sexual, vaginal, oral, anal, kissing and cuddling back to grey, then sets its own words. The pulldown starts on sexual (when the sexual word is white). Clicking one of those six words, or a gender panel name while an oral / clean / prepare pick is in force, in a way that no longer fits the pick switches it to sexual if sexual is white, else custom. Bound, rape, necro and the other tag words never change it. A scene started on a clean or prepare animation opens with it.
  - **The gender button** (the animation table's orgasm column) shows the gender panel's white and red words, names cut to 3 letters (e.g. `gender Bob Cor`). Click it to open the panel:
    - **match:** gender (the cast's genders must fit) and positions (each actor's gender must fit their own slot), white or grey. It opens on gender.
    - **orgasm:** one name per actor: white (must orgasm), red (must not), grey (either). Click to go white → red → grey. A white name means the animation has an orgasming slot for that actor's cock or pussy. The actor table's O / - follow.
  - **The sexual word sets the orgasm names:** white → every name white, red → every name red, grey → every name grey.
  - **Clean cock / Clean pussy actions:** an NPC can start a clean with someone outside a scene, or switch a scene they share to a clean.
  - **Prepare cock / Prepare pussy actions** (and the pulldown's prepare <name>): one actor readies the other's cock or pussy with their mouth before sex. Like a clean, but the prepared actor's enjoyment still rises, the preparer never orgasms, and the HUD shows **preparing pussy** / **preparing cock**. After stages 1 and 2 the list comes up with every line for you; the NPC's choice is only End scene plus: after a pussy, **Start vaginal** (the preparer fucks the prepared); after a cock, **Start vaginal** (the prepared fucks the preparer) and **Start anal** (the prepared to the preparer). Only the prepared actor's part matters.
  - **Clean / prepare end:** if the scene ends after a clean or prepare, it is narrated as "Coralyn finishes cleaning Nia's pussy." with no orgasm text.
  - **A creature in the pair:** the old lines (Stop, Cuddle, vaginal, oral, anal).
  - **Clean:** one actor cleans the other's cock or pussy with an oral animation. Nobody's enjoyment rises and nobody orgasms; its stages move every **Clean stage length** seconds (dashboard, Scene ending, default 10), and the HUD shows **cleaning pussy** / **cleaning cock** next to the stage bars. It plays stages 1 and 2 (2026-11-18), then it ends, and the cleaned pussy's cum is wiped; moving the stage past 2 yourself ends it at once. When it ends, the list comes up and holds that stage (it does not end the scene), so the scene can go on into sex; nobody orgasmed, so the NPC may pick any line unless someone is already at their orgasm limit. It is narrated once, plainly ("Mary cleans Bob's cock with her mouth."); its stage changes are not narrated. It plays only the animation's non-orgasm stages; an animation with only 1 or 2 stages plays for three stage lengths instead. Switching to another animation during a clean ends the clean (the scene goes on).
  - **Picking with the Description Editor** (Animation Selection on): nothing is preselected, the animation chain is hidden, a click on a row picks that animation, and **continue** stays greyed until you pick. The list closes as soon as the new animation is set. The gender filter starts on the line's orgasm mode (oral or clean to Bob: Bob orgasm; cuddle: none orgasms) and falls back to gender, then any. A clean line starts with the **clean** word on. When the list's timer runs out on a line, the editor opens too; if you cancel it, the next timeout picks an animation for you.
  - **The NPC's choice:** you always get every line. Once someone has reached their orgasm limit, the NPC may only pick End scene, Cuddle or Clean (in a victim scene, only the victim cleaning the aggressor).

  **Num -** moves up a line and **Num +** moves down (the slower and faster keys, if you rebound them); **Enter**, **Num 6** (the *next* cell), **Num \*** (the *start* cell), or SexLab's advance key (**Space** by default) selects it. While the list is up, these two keys don't change the style: the style cells are dimmed, and lit *up* and *down* cells appear to their right. The *up* and *down* cells aren't shown at any other time. The current line is fully opaque (opacity 1); the others are at opacity 0.3. The current line is marked with **\*** (the next key starts it). The line above it is marked with the up key (**-**) and the line below with the down key (**+**), so you can see which key reaches which line; a rebound key shows its own name. It is not one of the HUD groups, so it stays up when enjoyment, controls, and the mini-game are off. If the stage runs out, the current line is selected: a line that starts a new animation picks one at random, without opening a menu, and the scene stops if nothing matches. If the scene has an animation chain (built in the Scene Creator or the Description Editor's Animation Selection), the NPC isn't asked: the chain's next animation is the list's top line, "Next: <animation name>", and it is already selected, so the scene runs on if you do nothing. The other lines work as usual. At the last stage of the chain's last animation, the **last animation** setting decides: **end** preselects Stop, **loop** shows the first animation as the next one, and **NPC choice** asks the NPC as described above. AnimEngine scenes have no list; the HUD end key still stops them.
- **The last stage** (stages following enjoyment): the final stage after the main actor's orgasm, or after the aggressor's orgasm in a scene with a victim.
  - The animation stays there, whatever anyone's enjoyment, until you pick a line, press **Num 4**, or the list's time runs out.
  - Whoever orgasmed doesn't drop to 0 at once: their bar sinks at a steady rate (**Afterglow drain**, Scene ending, default 10 seconds from 100 to 0), the same in every scene. The list's time runs out when the bars reach 0, and never gives you less than 4 seconds. Picking a line sets the bars to 0.
  - **Num 6** (or **Enter** / **Space**) picks the highlighted line. Before the list is up, **Num 6** does nothing.
  - **Num 4** closes the list and leaves the last stage, with stages following enjoyment again (never timers), even before the list has appeared. The animation goes back to stage 1 and waits there while the bars sink; at 0 enjoyment builds again and the stages follow it. Pressed while SexLab still plays its orgasm right after the jump, the stage is held and the move back is retried for up to 5 seconds.
  - **Num 5** pauses the animation and the countdown; the bars keep sinking. Press again to resume, with at least 4 seconds left.
- **Scenes with a victim:** stages follow whoever the animation arouses, but the aggressor's orgasms end the scene. When the aggressor reaches their orgasm count (rolled at the start), the animation goes to its final stage and the same list appears there, until the aggressor's bar has sunk to 0. An aggressor orgasm before the count also goes to the final stage, with no list: once their bar has sunk to 0, a random new animation with the scene's tags starts at stage 1. The victim's own orgasm doesn't end the scene.
- **How long it takes:** without the mini-game, a scene ends much like plain SexLab. Each actor normally orgasms once near the end, and some a little earlier. A victim usually doesn't. Faster raises the pace and can bring a second orgasm; slower can leave someone short. Pausing or repeating a stage adds time, so it adds enjoyment too.
- **Mini-game** (on by default; **Orgasm mode** = Multi-Orgasm Mini-game):
  - Each actor's row shows a blue **magicka** bar and a green **stamina** bar in front of the enjoyment bar. These are the resources the game spends.
  - **1–4** pick who you act on (▶ marks them).
  - **Num 9** arouses that actor (costs stamina).
  - **Num 8** calms them (costs magicka). Calming someone at 90% or more holds off their orgasm for a few seconds.
  - With **Allow right mouse to arouse and left mouse to calm** on (the default), the **right mouse button** arouses and the **left mouse button** calms too. Clicks are only captured while the HUD is up, so they don't attack or block then.
  - Hold **Shift** while arousing or calming to act on the next actor in the list instead (1→2, 2→3, last→1). Your focus doesn't change, and ⇧ marks who the press hits. Use it to arouse your partner and calm yourself without switching focus.
  - Plays are not narrated one by one. When the scene goes quiet, the keep-talking nudge says what the players did last ("Bob focused on Coralyn's pleasure. Coralyn focused on mutual pleasure. Mary resisted her orgasm.") instead of a plain "continue scene".
  - Near the top, an orgasm can land anywhere from 90%.
  - Near the end of the final stage, anyone at 90% or more who hasn't finished still orgasms, unless you calmed them during that stage.
  - With a victim and stages on their timers, the second-to-last stage waits for an aggressor to orgasm (at most **Longest wait for the aggressor**, Scene ending, default 120 s, 0 = no limit). That orgasm gives everyone else their chance to orgasm with them, and the scene moves to the final stage. An aggressor's early orgasm doesn't end the scene. In scenes without you, the final stage waits at most half as long for the orgasm reply.
  - **Num Enter** (*aid*) opens the **Aid** panel: "*You* *spell or potion* on *actor*'s *body part*." Pick one of your healing or stamina spells, potions, or food / drink / ingredients that restore health or stamina (used like a potion), who gets it (you or anyone in the scene), and where (body, pussy, ass, nipples or **custom**; it only changes the narration). The body parts are sorted and colored like the Punish panel's: damaged first, in red, with the torture bar on hover. A spell costs its magicka (a spell you can't afford is greyed out); Healing Hands is picked first when you know it. A spell has a **Heal up to _ points** field (default: the target's missing health): the spell keeps running at its normal rate (a concentration spell every second, other spells recast) until that many points are healed, you run out of magicka, or the target is full; a new Aid replaces it. A potion is used up. The spell's or potion's effects show on the target (and the spell's glow on your hands). It is narrated ("Bob casts Healing Hands on Nina." / "Bob gives Nina a Potion of Minor Stamina."; with a body part: "Bob casts Healing Hands on Nina's ass." / "Bob pours a Potion of Minor Stamina on Nina's nipples."). Lines the NPCs were about to say are dropped and the Aid is always narrated directly, whatever the Mini-game narration level. Without a spell or potion the cell is greyed out.
  - Potions can also be **drunk** (stamina potions: drink, lips, ass, pussy or penis). An NPC offered one to drink or on the lips can accept or refuse (a refusal can be a punish reason); when an NPC offers you one, you answer Yes / No. On a part that matches the act being played, the potion is shared by both partners. The panel remembers your last picks.
  - NPCs can do the same: the AI may have an actor heal or restore someone in the scene (**SexLab_Aid**).

## Join and auto play

**Num 0** (dashboard **Scene HUD** / **Auto play / join key**) does one of two things. Set it with NumLock on: with NumLock off the keypad sends other keys (Num 0 is saved as 12, Num 5's code, and the HUD then shows Num 5). It was **Num \*** before 2026-11-25 (now the start key). The key moved to a new dashboard setting, so if you had changed the old key, set it again.

- **In your own scene: auto play.** Press it and the cell reads *control*: the AI now plays you like an NPC. Your HUD row shows the strategy it picked. After anyone in the scene speaks, it decides how you behave, whether you press a key (next or previous stage, swap roles, slower, faster, pause, deny or allow someone, end, aid, punish), what you pick in the Aid or Punish panel (auto play gives no reason), and whether you answer (SkyrimNet writes and speaks your line). It rarely presses anything, at most one key and one line every 5 seconds, and ending the scene needs a confident answer. You can still press any key yourself. Press **Num 0** again (*auto*) to take back control. Auto play stays on for your later scenes (and across saves) until you press **Num 0** again, so a scene you leave alone ends the usual way: the last orgasm at the end of the second-to-last stage, then the final stage until the reply to it has played (30 s at most). It needs the Multi-Orgasm Mini-game with **Strategy decisions** on and a SkyrimNet decisions provider.
- **Not in a scene: join an NPC scene.** Aim at someone in a scene and press it. The HUD appears for that scene and reads "with *name*", and Num 0 reads *leave*. You join their scene as yourself, without entering the animation. Narration names you, not the NPC: your arouse / calm presses ("Bob focused on Nina's pleasure"), speed ("Bob has Nina pick up the pace"), end ("Bob stops …") and deny / allow. arouse and calm cost your own stamina and magicka (your bars show under the actors), Ask / Order / Punish and Aid are your actions ("Bob slaps Nina …"), and the stage, speed, pause, swap, end and deny keys work on their scene. The NPC keeps playing their own strategy. They still press, decide, and answer your asks and orders. The focus starts on someone else in the scene (1-4 to change it). Press **Num 0** again to leave; ending the scene, or starting one of your own, leaves it too. SexLab's own thread control (`N`) is not used, so the scene keeps its normal stage timing.

All HUD keys are rebindable in the dashboard. While the HUD is up they don't reach SexLab or the game, so a key you share with a SexLab key only does the HUD action.
