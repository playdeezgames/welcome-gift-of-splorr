# itch.io page copy: Welcome Gift of SPLORR!!

Page: https://thegrumpygamedev.itch.io/welcome-gift-of-splorr (game id 5532707, edit https://itch.io/game/edit/5532707; Public since December 6, 2026). Jam entry: https://itch.io/jam/honest-ai-jam/rate/5532707 . The Honest AI Jam entry (https://itch.io/jam/honest-ai-jam, theme WE COME IN PEACE (PROBABLY); submissions close December 13, 2026, 20:00 CET). Jam entries skip Coxswain. Nothing here is published by the repo; the page was made through the user's Chrome by the AI agent on December 6, 2026, at the user's word ("make an itch page using chrome. enter the game jam.").

Page settings: Kind of project HTML; `build/welcome-gift-of-splorr-html5.zip` (tools/ship.sh) was uploaded through the web form on December 6, not butler, so there is no butler channel yet: a later `./shippit.sh --push` would add a second upload (channel `html`), after which the web upload should be deleted (the user's yes). The jam asks for no new uploads during voting except to fix a bug that stops play. Ticked tick "This file will be played in the browser"; embed "Click to launch in fullscreen"; mobile friendly (touch pad). Genre Puzzle; tags: alien, short, turn-based, pixel-art, stealth, comedy, 1-bit, dark-humor. AI generation disclosure: Yes (Graphics: yes, the flames, effects and cover were drawn in code by the AI, the tiles are the Urizen pack; Sounds: yes; Text & dialogue: yes; Code: yes). Custom noun: Metaphor. External link "Latest version (GitHub Pages)": https://playdeezgames.github.io/welcome-gift-of-splorr/ . Cover `assets/cover.png`; screenshots `assets/screenshots/` 02, 03, 04, 05, 09, 11, 01.

## Short description (at most 120 characters; this one is 102)

A friendly alien with a fruit basket lands in a small town. The town runs. We come in peace. Probably.

## Page text

**Latest version:** https://playdeezgames.github.io/welcome-gift-of-splorr/

**Welcome Gift of SPLORR!!** is a Metaphor about meaning well.

You crashed your saucer in a small town, and you brought a basket of fruit. Walk into a calm townsperson and they take one. But if they see you first, they stare, then scream and run, and the screaming is catching.

Hide beside the hedges. Set a fruit down and back away. Your saucer would like to help. The fruit is spoiling.

When everyone has been frightened, or the basket is empty, the town fetches pitchforks. And torches. Lots of torches.

**Controls:** arrows or WASD walk one step (one turn). Space hides beside a hedge or tree, or waits. F drops a fruit. Esc opens the menu, M turns the sound off. On a phone or tablet, use the pad under the picture.

Free, in the browser. A day takes a few minutes.

**Credits:** art is the Urizen 1-bit tileset by vurmux (CC0). Text is the DINOBYTE font by mby (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/). Code and sound effects by an AI agent (Claude Code) at The Grumpy GameDev's direction, made in Odin with the Anvil of SPLORR!! for sound. Source: https://github.com/playdeezgames/welcome-gift-of-splorr

## Honest AI Jam logbook

**Tools**

- **Claude Code** (an AI coding agent) wrote the game, the tests, the build scripts and the page.
- **Odin**, compiled to WebAssembly (`js_wasm32`), drawing to a plain 2D canvas. No engine.
- **The Anvil of SPLORR!!**, The Grumpy GameDev's own game-data tool, used to make the sound effects.
- Headless Chrome for screenshots, GitHub Pages for the always-current build, butler for itch.io, LootLocker for the feedback form.

**Code: AI, you, or together?**

**AI.** Claude Code wrote every line, at The Grumpy GameDev's direction. They picked the game, made the design calls below, played it, and sent back what was wrong; the AI wrote and tested the code (28 native tests, including a 300-day simulated-player report that checks how each day ends).

**Art, sound and music: AI, you, or which pack?**

- **Art:** the **Urizen 1-bit tileset by vurmux (CC0)**, a pack. The AI picked the tiles; the flames, the tractor beam, the broadcast rings, the "STAB!" sign and the cover were drawn in code by the AI.
- **Text:** the **DINOBYTE font by mby (CC BY 4.0)**, unmodified, tinted when drawn.
- **Sound:** 15 short effects written by the AI as PLAY-style note strings and rendered by the Anvil.
- **Music:** none.

**My three decisions (choices The Grumpy GameDev made and the AI did not)**

1. **The pitchfork mob.** A QA pass showed you could almost never hand anyone a fruit: they see you first and run. The AI offered three ways to make welcoming easier. The Grumpy GameDev turned them all down for their own idea: once you have scared everybody, the town grabs pitchforks and torches, stabs the alien and burns the saucer. In their words: "just futile attempts to greet people, and then stabby, burning death." Later they added that an empty basket brings the mob too, so every day that is not a miracle ends that way.
2. **One day, one town.** The AI recommended a fresh, generated town every day. The Grumpy GameDev kept one hand-made town, so you learn its hedges and its pond.
3. **Every bump costs a turn.** The AI made walking into a wall free. The Grumpy GameDev made every bump cost a turn (houses, hedges, the pond, the saucer, the edge of the map), so clumsy moves let the fruit spoil.

**Where the AI got it wrong (one example and how it was fixed)**

**The duck pond.** Urizen's water is a nine-piece set: four corners, four edges and a middle. The AI treated those pieces as interchangeable "water" and scattered them at random, so the pond came out as a patchwork of corners and edges pointing every which way. It had looked at its own screenshot and not noticed. The Grumpy GameDev spotted it on their first play ("a complete lack of attention to detail about which tiles are for which section of the pond"). The fix: the AI checked each tile pixel by pixel, chose each pond square's piece from which of its four neighbours are also pond, made the pond a rectangle (the set has no inside corners), and added a test that keeps it one rectangle.

Other mistakes are logged in the repo's AI-WRONG.md, including the bigger one: as first built, the game could not be won the way its own title screen said.

*This page was set up and posted by an AI agent (Claude Code) on behalf of The Grumpy GameDev.*
