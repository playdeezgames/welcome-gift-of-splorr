# CLAUDE.md

Welcome Gift of SPLORR!!: the user's Honest AI Jam entry (itch.io, theme WE COME IN PEACE (PROBABLY); submissions close December 13, 2026, 20:00 CET). Odin compiled to `js_wasm32`, 2D canvas, no WebGL. Context for every SPLORR!! game lives in the vault at `/home/yermom/git/bok-of-splorr` (read `splorr/Home.md` standing rules first).

## Layout

- `src/game.odin`: all rules, no browser imports. `command(g, cmd)` is the only entry point that changes state; one key press is one turn.
- `src/web.odin` (`#+build js`): keys and the touch pad (`touch_key`), the Esc menu, mute, drawing, the `step` export, QA exports `qa_seed` / `qa_command` / `qa_help` / `qa_mob_to`. The core sets `g.sounds` each command or mob beat; `play_sounds` hands them to the page.
- `src/game_test.odin` (`#+build !js`): native tests.
- `web/index.html`: the canvas shim (Urizen tiles with black knocked out, DINOBYTE text tinted per colour), sound (`web/sfx/*.wav`, made with the Anvil from `tools/sounds.txt`; `SOUND_FILES` order matches the `Sound` enum), the touch pad, footer credits and back links.
- `tools/test.sh` (native tests then a wasm build), `tools/build.sh` (to `build/web`), `tools/shot.mjs` (headless Chrome screenshot of the canvas; `index.html#seed=N&keys=...` replays commands: u d l r, `.` wait/hide, f drop, e enter; `#tk=8,2` presses touch-pad keys, `#help=K,W`, `#mob=STAGE,TICKS`).

## Rules

- Log every design choice in `DECISIONS.md` (dated, `[user]` or `[Claude]`; Claude's are provisional) and every AI mistake in `AI-WRONG.md`. Both feed the jam logbook.
- Never `git push` without the user saying "push". Never ship to itch.io without the user's yes. Jam entries skip Coxswain.
- GitHub Pages is live (enabled December 5, 2026): https://playdeezgames.github.io/welcome-gift-of-splorr/ serves `main` `/docs`. `tools/pages.sh` rebuilds `docs/` (tests, size build); commit it and push (only on the user's "push") to update the site.
- The LootLocker feedback form is wired in `web/index.html` (LootLocker game 109309).
- Release layout ([[Release standard]] in the vault): `ITCH_DESCRIPTION.md`, `LOGBOOK.md` (the jam's five questions, pasted into the itch page), `assets/cover.png` (`tools/make_cover.py`), `assets/screenshots/`, `devlog/`, `tools/ship.sh` + `shippit.sh` (butler only with `--push`). itch page: https://thegrumpygamedev.itch.io/welcome-gift-of-splorr
- Text is DINOBYTE (never the ROM font 8x8); a message line is at most 40 characters.
- Credits: Urizen tileset by vurmux (CC0); DINOBYTE font by mby (CC BY 4.0, credit and licence link required).
