# Decisions

Every design choice, dated, tagged with who made it. **[user]** is TheGrumpyGameDev's call; **[Claude]** is a choice the AI agent (Claude Code) made while building, provisional until the user confirms or changes it. This file feeds the jam logbook ("My three decisions").

## December 4, 2026

- [user] Game picked: "Welcome Gift of SPLORR!!", a friendly alien with a fruit basket in a town that panics. Theme: WE COME IN PEACE (PROBABLY).
- [user] One day, one town. **Against Claude's recommendation** (Claude had recommended a fresh town each day).
- [user] Keep the saucer's unasked "help", telegraphed a turn or two ahead. (Took Claude's recommendation.)
- [user] Ending: a deadpan tally, plus a rare town picnic ending for welcoming everyone. (Took Claude's recommendation.)
- [user] Tools are Hide and Drop fruit; pushable fences cut. (Took Claude's recommendation.)
- [user] Repo `welcome-gift-of-splorr`, public on GitHub so it can use GitHub Pages.

### Day 1 build (all [Claude], provisional until the user confirms)

- [Claude] The town: a hand-drawn 20 by 16 map (`TOWN` in `src/game.odin`): seven 2-by-2 house blocks, hedge rows, scattered trees, a duck pond near the top middle, flowers, and the crashed saucer in the north-east with the alien starting beside it.
- [Claude] 12 townsfolk, spawned at random each day, at least 6 steps from the alien and out of its sight.
- [Claude] Sight: about 4.5 tiles (distance squared at most 20). Houses, hedges, trees and the saucer block it; the pond does not. No facing direction: they see all round.
- [Claude] Seeing you panics a calm person at once, and they run that same turn. Running = step to the free tile that is the most walking steps from you.
- [Claude] Panic lasts 6 turns after they stop seeing you (refreshed while they still can).
- [Claude] Bumping a house, hedge, tree, the pond, the saucer or the map edge costs no turn (with a deadpan line). Bumping a panicked or already welcomed person does cost a turn.
- [Claude] Hide: Space while orthogonally next to a hedge or tree (beside it, not inside it). You stay put and nobody can see you until your next action. Away from cover, Space just waits.
- [Claude] Drop fruit (F): the fruit goes on your own tile, one per tile, from the basket. A calm person within 7 walking steps heads for it and eats it, becoming Calmer for 10 turns: they do not panic at the sight of you, and walking into them welcomes them.
- [Claude] Panic spreads to a calm person within 2 tiles (Chebyshev) who can see a panicked one; the caught panic lasts 4 turns and spreads one ring per turn.
- [Claude] Welcomed people calm neighbours: a panicked person with a welcomed person within 2 tiles loses an extra turn of panic each turn (the DESIGN placeholder). Welcomed people never panic again.
- [Claude] Basket: 15 fruit; one spoils every 12 turns. The day ends the moment the basket is empty (fruit already dropped on the ground does not keep it going). Welcoming all 12 ends it at once in the picnic.
- [Claude] Tally: "N of 12 accepted fruit. M called the newspaper.", where M is everyone frightened at least once today and not welcomed.
- [Claude] Tiles (Urizen, CC0): alien (78,11) drawn brightened (the sheet's dark green vanished on the grass), saucer (84,4), cottages from row 33, hedge (18,9), tree (0,8), pond from row 41, flowers (0,10), dropped fruit is an orange (15,17) (a green apple hid on the grass), basket (20,36), townsfolk from columns 104+ in non-green colours (green is kept for the alien). Mood marks above heads: red "!" panicked, green note calmer, pink heart welcomed.
- [Claude] Screen: a 240 by 240 canvas (16 px HUD, the 240 by 192 map, three 40-character message lines), shown at a whole-number zoom. DINOBYTE text, unmodified, tinted at draw time.
- [Claude] Space or Enter starts another day from the tally. Esc menu, sound, touch, the saucer's help and the LootLocker feedback link are not built yet.

## December 5, 2026

- [user] Push to GitHub and turn on GitHub Pages; add the LootLocker feedback form ("do 1 and 2").
- [Claude] The feedback form opens only from the "Send feedback" footer link, with no key: F already drops fruit, and every other key the game might want later (Esc menu, M mute) is better left free. The link stays hidden until the LootLocker key is filled in.
- [user] The pond must be drawn with the right piece in each place (edges, corners, middle), not mixed at random.
- [Claude] The pond becomes a 4 by 3 rectangle (was an irregular 10-tile blob), because the Urizen water set has no inner corners. Its middle mixes the plain and rippled middle pieces.
- [Claude] Houses use only the six whole cottages of Urizen row 33 (columns 0, 1, 2, 6, 7, 8); columns 9 and 10 looked roofless or broken.
- [user] **The mob ending.** After the QA pass showed welcoming is close to impossible, the user picked a fourth option of their own over Claude's three: "leave things the way they are as far as scaring people, but the moment you've scared everybody, they all grab pitchforks and torches and stab the alien to death and burn the space ship." Then: "no option 1. just futile attempts to greet people, and then stabby, burning death." The scaring, welcoming and luring rules stay exactly as they were; the picnic stays as rare as it is.
- [user] The mob comes once everyone has been frightened at least once during the day (cumulative), not all at the same moment.
- [Claude] "Everybody" means everyone who has not taken a fruit: welcomed townsfolk neither count towards the trigger nor join the mob (they stand and watch). If everyone is welcomed, the picnic wins.
- [Claude] The mob sequence: the townsfolk close in on the alien (up to 30 beats, a beat every 0.22 s), stab for 8 beats (the alien jolts, cartoon stars, a "STAB!" sign; no blood), the alien is shown faded under a broken heart, then the saucer burns for 14 beats (pixel flames, drawn by hand because the Urizen sheet has none). Half the mob carry pitchforks (Urizen people column 111), half carry torches (tool (10,31) plus a little flame). Input is ignored during it.
- [Claude] The mob end screen: "WE CAME IN PEACE. PROBABLY.", "N of 12 grabbed a pitchfork.", "N of 12 accepted fruit first.", "The saucer burned nicely.", "You lasted N turns." Shown low on the screen so the burning saucer stays in view. Message lines on the way: "The townsfolk fetch pitchforks." / "And torches. Lots of torches." / "You hold out a fruit." / "Stab. Stab. Stab." / "Then they burn your saucer." / "Somebody toasts a marshmallow."
- [user] **An empty basket brings the mob too.** The mob came on only 13% (random keys) to 39% (walking at people) of simulated days, the rest ending in the quiet tally when the basket spoiled; the user picked "Empty basket brings the mob": every day not won by the picnic ends in stabby, burning death.
- [Claude] When the basket runs out, everyone not welcomed joins the mob, frightened or not, so "12 of 12 grabbed a pitchfork" stays true. That end screen adds "The basket ran out first." and "N of 12 had been frightened."; its first message line is "The last fruit is gone. So is patience." The quiet "THE DAY IS OVER" tally and its "called the newspaper" line are gone (no day can reach them now).
- [user] "Stay deadpan." The title-screen hint stays as it is ("Walk into a calm townsperson to give them a fruit. If they see you first, they run."), even though walking up to people almost never works.

## December 6, 2026: the user's review of Claude's provisional choices

The user went through the day-1 [Claude] choices one at a time.

- [user] Town layout as drawn, 12 townsfolk starting out of sight and at least 6 steps away: keep (Claude's choice).
- [user] Sight about 4.5 tiles all round, no facing direction: keep (Claude's choice).
- [user] **Change:** a townsperson who sees you first freezes for a turn (a "?" over their head), then panics and runs on the next turn. Walking into them during that turn still greets them: a one-turn chance. (Claude had them run the same turn.)
- [Claude] A frozen person who is greeted never counts as frightened for the mob; one who goes on to run does. Panic caught from a neighbour skips the stare and starts at once. The greeting line for a frozen person is "Too stunned to run, they take a fruit."
- [user] Panic lasts 6 turns after they lose sight of you: keep (Claude's choice).
- [user] **Change, against Claude's recommendation:** every bump costs a turn, houses, hedges, trees, the pond, the saucer and the map edge as well as people, like Robokitteh. (Claude had made scenery bumps free.) Refused fruit drops (no fruit, or fruit already on the tile) still cost nothing: they are not bumps.
- [user] Hiding means standing beside a hedge or tree, hidden until your next action; Space away from cover waits: keep (against Claude's recommendation of explicit multi-turn hiding).
- [user] Fruit bait: lures from 7 steps, calms for 10 turns, one fruit per tile: keep (Claude's choice).
- [user] Panic spreads 2 tiles to anyone who can see it, for 4 turns, and counts toward the mob: keep (Claude's choice).
- [user] Welcomed people soothe neighbours, never panic again and never join the mob: keep (Claude's choice).
- [user] Basket of 15 fruit, one spoiling every 12 turns (a day of about 180 turns): keep (against Claude's recommendation of a day of about 90 turns).
- [user] Tiles, green kept for the alien only, 240 by 240 screen at whole-number zoom: keep (Claude's choice).
- (The "called the newspaper" tally line was already removed with the quiet ending on December 5.)

### The saucer's help (built December 6, 2026; all [Claude], provisional)

- [user] (December 4) Keep the saucer's unasked help, telegraphed a turn or two ahead. The user said "take the next step" on December 6.
- [Claude] Every 25 to 40 turns (random each time, first one at turn 25 to 40), the saucer says "The saucer would like to help." and shows a blinking light with a countdown under it for 2 turns, then helps. No help during the mob or after the day ends.
- [Claude] Two helps, chosen at random when the warning starts (the warning does not say which):
  - Tractor beam: grabs the nearest townsperson within 7 tiles of the saucer who has not taken a fruit, and sets them down 2 to 4 tiles away. They panic, and so does everyone who could see the spot within sight range. "A tractor beam helps someone. Upward." With nobody in reach: "The tractor beam lifts a duck. Gently."
  - Broadcast: everyone within 6 tiles of the saucer panics, walls or not. "The saucer broadcasts: WE COME IN PEACE."
- [Claude] Welcomed people are never grabbed and never panic at the saucer. Anyone it frightens counts as scared for the mob (the trigger is "everyone scared"); hiding protects only the alien, and the help never targets the alien.
- [Claude] Drawn as a dotted gold beam from the saucer with a glow where the person stood and a ring where they landed, or three pink rings of sound and some music notes.
- [user] The saucer's 2-turn warning stays as flavour: the countdown just builds dread, and nothing the player does changes what the saucer does (against Claude's recommendation to centre the help on the alien so moving off would matter).

## December 6, 2026: finishing (the user: "make the rest of this game. commit and push as needed. make an itch page using chrome. enter the game jam.")

- [Claude] Fifteen short sound effects made with the Anvil from PLAY text (tools/sounds.txt): a rising chime when someone takes a fruit, a falling yelp when anyone panics, a questioning two-note "?" for the stare, three beeps for the saucer's warning (each warning turn), a fast rising sweep for the tractor beam, a five-note jingle for the broadcast, a thud for bumps, a plop for dropping fruit, a munch when someone eats it, a sour two notes when a fruit spoils, a low four-note phrase when the pitchforks come out, stabs and fire crackle during the mob, and a jingle for the picnic. Volume 0.3. Sound starts on the first key or tap (browser rule).
- [Claude] M toggles sound anywhere; the setting is remembered in the browser.
- [Claude] Esc opens a pause menu: Resume, Sound on/off, How to play (the title screen's text), Restart the day (a fresh town, straight into play). The mob sequence pauses while the menu is open. The title screen gains one line, "Esc menu (M: sound)"; the deadpan intro is otherwise unchanged (the user's call).
- [Claude] Touch screens get an on-screen pad under the picture: arrows with OK in the middle (Enter), Hide/wait, Drop fruit, Menu. Tapping the picture is Enter. The pad only shows on touch screens.
- [Claude] The picture now zooms by whole device pixels rather than whole CSS pixels, so it fills a phone's width and stays crisp.
