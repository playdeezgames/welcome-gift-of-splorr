# Welcome Gift of SPLORR!!

*We come in peace. Probably.*

A friendly alien crash-lands in a small town with a basket of fruit, and the town runs. Turn-based: walk into a calm townsperson to hand them a fruit; if they see you first, they panic. Hide by the hedges, drop fruit as bait, and hand out what you can before the basket spoils.

Made for the [Honest AI Jam](https://itch.io/jam/honest-ai-jam) by TheGrumpyGameDev, with the code written by an AI agent (Claude Code) at the author's direction. See `DESIGN.md`, `DECISIONS.md`, `AI-WRONG.md` and the jam logbook `LOGBOOK.md`.

Play: https://playdeezgames.github.io/welcome-gift-of-splorr/ (latest) or https://thegrumpygamedev.itch.io/welcome-gift-of-splorr

## Build and run

```bash
tools/test.sh
python3 -m http.server -d build/web 8000
```

Then open http://localhost:8000/. Needs Odin (dev-2026-11 or so) at `/home/yermom/ODIN/odin`, or set `ODIN`.

## Controls

Arrows or WASD walk one tile (one turn). Space hides when you are beside a hedge or tree (otherwise waits). F drops a fruit as bait. Esc opens the menu (resume, sound, how to play, restart the day); M turns sound on or off. Touch screens get an on-screen pad.

## Credits

- Art: [Urizen 1-bit tileset](https://vurmux.itch.io/urizen-onebit-tileset) by vurmux (CC0).
- Text: [DINOBYTE](https://mby.itch.io/dinobyte) bitmap font by mby, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), unmodified, tinted at draw time.
- Sound: 15 effects written by the AI agent as PLAY text and rendered with the Anvil of SPLORR!! (`tools/sounds.txt`).
