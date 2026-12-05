# CLAUDE.md

Welcome Gift of SPLORR!!: the user's Honest AI Jam entry (itch.io, theme WE COME IN PEACE (PROBABLY); submissions close December 13, 2026, 20:00 CET). Odin compiled to `js_wasm32`, 2D canvas, no WebGL. Context for every SPLORR!! game lives in the vault at `/home/yermom/git/bok-of-splorr` (read `splorr/Home.md` standing rules first).

## Layout

- `src/game.odin`: all rules, no browser imports. `command(g, cmd)` is the only entry point that changes state; one key press is one turn.
- `src/web.odin` (`#+build js`): keys, drawing, the `step` export, QA exports `qa_seed` / `qa_command`.
- `src/game_test.odin` (`#+build !js`): native tests.
- `web/index.html`: the canvas shim (Urizen tiles with black knocked out, DINOBYTE text tinted per colour), footer credits and back links.
- `tools/test.sh` (native tests then a wasm build), `tools/build.sh` (to `build/web`), `tools/shot.mjs` (headless Chrome screenshot of the canvas; `index.html#seed=N&keys=...` replays commands: u d l r, `.` wait/hide, f drop, e enter).

## Rules

- Log every design choice in `DECISIONS.md` (dated, `[user]` or `[Claude]`; Claude's are provisional) and every AI mistake in `AI-WRONG.md`. Both feed the jam logbook.
- Never `git push` without the user saying "push". Never ship to itch.io without the user's yes. Jam entries skip Coxswain.
- GitHub Pages is live (enabled December 5, 2026): https://playdeezgames.github.io/welcome-gift-of-splorr/ serves `main` `/docs`. `tools/pages.sh` rebuilds `docs/` (tests, size build); commit it and push (only on the user's "push") to update the site.
- The LootLocker feedback form is wired in `web/index.html` with the key and API domain as placeholders; the link stays hidden until they are filled in.
- Text is DINOBYTE (never the ROM font 8x8); a message line is at most 40 characters.
- Credits: Urizen tileset by vurmux (CC0); DINOBYTE font by mby (CC BY 4.0, credit and licence link required).
