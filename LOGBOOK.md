# Honest AI Jam logbook: Welcome Gift of SPLORR!!

The jam's five questions, answered from `DECISIONS.md` (every design call, tagged with who made it) and `AI-WRONG.md` (every mistake the AI made). Drafted by the AI agent (Claude Code) from those files for The Grumpy GameDev; the decisions quoted are theirs.

## Tools

- **Claude Code** (an AI coding agent) wrote the game, the tests, the build scripts and the page.
- **Odin**, compiled to WebAssembly (`js_wasm32`), drawing to a plain 2D canvas. No engine.
- **The Anvil of SPLORR!!**, The Grumpy GameDev's own game-data tool, used to make the sound effects.
- Headless Chrome for screenshots, GitHub Pages for the always-current build, butler for itch.io, LootLocker for the feedback form.

## Code: AI, you, or together?

**AI.** Claude Code wrote every line, at The Grumpy GameDev's direction. They picked the game, made the design calls below, played it, and sent back what was wrong; the AI wrote and tested the code (28 native tests, including a 300-day simulated-player report that checks how each day ends).

## Art, sound and music: AI, you, or which pack?

- **Art:** the **Urizen 1-bit tileset by vurmux (CC0)**, a pack. The AI picked the tiles; the flames, the tractor beam, the broadcast rings, the "STAB!" sign and the cover were drawn in code by the AI.
- **Text:** the **DINOBYTE font by mby (CC BY 4.0)**, unmodified, tinted when drawn.
- **Sound:** 15 short effects written by the AI as PLAY-style note strings and rendered by the Anvil.
- **Music:** none.

## My three decisions (choices The Grumpy GameDev made and the AI did not)

1. **The pitchfork mob.** A QA pass showed you could almost never hand anyone a fruit: they see you first and run. The AI offered three ways to make welcoming easier. The Grumpy GameDev turned them all down for their own idea: once you have scared everybody, the town grabs pitchforks and torches, stabs the alien and burns the saucer. In their words: "just futile attempts to greet people, and then stabby, burning death." Later they added that an empty basket brings the mob too, so every day that is not a miracle ends that way.
2. **One day, one town.** The AI recommended a fresh, generated town every day. The Grumpy GameDev kept one hand-made town, so you learn its hedges and its pond.
3. **Every bump costs a turn.** The AI made walking into a wall free. The Grumpy GameDev made every bump cost a turn (houses, hedges, the pond, the saucer, the edge of the map), so clumsy moves let the fruit spoil.

## Where the AI got it wrong (one example and how it was fixed)

**The duck pond.** Urizen's water is a nine-piece set: four corners, four edges and a middle. The AI treated those pieces as interchangeable "water" and scattered them at random, so the pond came out as a patchwork of corners and edges pointing every which way. It had looked at its own screenshot and not noticed. The Grumpy GameDev spotted it on their first play ("a complete lack of attention to detail about which tiles are for which section of the pond"). The fix: the AI checked each tile pixel by pixel, chose each pond square's piece from which of its four neighbours are also pond, made the pond a rectangle (the set has no inside corners), and added a test that keeps it one rectangle.

Other mistakes are logged in `AI-WRONG.md`, including the bigger one: as first built, the game could not be won the way its own title screen said.
