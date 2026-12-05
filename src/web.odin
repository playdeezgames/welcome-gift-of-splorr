#+build js
package main

// Browser side: keys in, drawing out. All rules live in game.odin.

import "base:runtime"
import "core:fmt"
import "core:sys/wasm/js"
import "core:time"

// Implemented in web/index.html on a 240 by 224 2D canvas, pixel coordinates, y down.
foreign import canvas "canvas"
@(default_calling_convention = "contextless")
foreign canvas {
	clear_screen :: proc(rgb: i32) ---
	fill_rect :: proc(x, y, w, h: i32, rgb: i32) ---
	// tile (col,row) of assets/tileset.png (Urizen, 12 px tiles, 1 px gap), black knocked out; bright scales colours to full brightness
	draw_tile :: proc(col, row: i32, x, y: i32, alpha: f32, bright: bool) ---
	// DINOBYTE 6x8 glyphs (code page 437), tinted
	draw_text :: proc(x, y: i32, text: [^]u8, n: i32, rgb: i32) ---
	draw_glyph :: proc(code: i32, x, y: i32, rgb: i32) ---
}

ctx: runtime.Context
game: Game

TILE :: 12
MAP_Y :: 16 // the HUD is the top 16 px; messages go below the map
SCREEN_W :: W * TILE
SCREEN_H :: MAP_Y + H * TILE + 32

main :: proc() {
	ctx = context
	new_game(&game, u64(time.now()._nsec))
	js.add_window_event_listener(.Key_Down, nil, on_key)
}

on_key :: proc(e: js.Event) {
	if e.kind != .Key_Down || e.key.repeat { return }
	c: Command
	// the logical key first: remote desktops can send wrong e.code values (Gotchas)
	switch e.key.key {
	case "ArrowUp", "w", "W":    c = .Up
	case "ArrowDown", "s", "S":  c = .Down
	case "ArrowLeft", "a", "A":  c = .Left
	case "ArrowRight", "d", "D": c = .Right
	case " ":                    c = .Wait
	case "f", "F":               c = .Drop
	case "Enter":                c = .Confirm
	case: return
	}
	js.event_prevent_default()
	command(&game, c)
}

// QA: the page replays `#keys=...` through this (u d l r . = wait, f = drop, e = enter).
@(export)
qa_command :: proc "c" (c: i32) {
	context = ctx
	command(&game, Command(c))
}

@(export)
qa_seed :: proc "c" (seed: i32) {
	context = ctx
	new_game(&game, u64(seed))
}

@(export)
step :: proc(dt: f64, c: runtime.Context) -> bool {
	context = ctx
	draw(&game)
	free_all(context.temp_allocator)
	return true
}

// --- drawing ---

GRASS   :: 0x14261a
INK     :: 0xe8e0c0
DIM     :: 0x8a8670
RED     :: 0xff5a4a
PINK    :: 0xff8ab8
GREEN   :: 0x8cff8c
GOLD    :: 0xffd75a

// Tileset coordinates (Urizen 1-bit, CC0), written (col, row).
T_ALIEN   :: [2]i32{78, 11}
T_SAUCER  :: [2]i32{84, 4}
T_HEDGE   :: [2]i32{18, 9}
T_TREE    :: [2]i32{0, 8}
T_FLOWERS :: [2]i32{0, 10}
T_FRUIT   :: [2]i32{15, 17} // an orange (green would hide on the grass)
T_BASKET  :: [2]i32{20, 36}
T_TUFT    :: [2]i32{15, 5}
HOUSE_COLS := [6]i32{0, 1, 2, 6, 7, 8} // row 33: whole single-tile cottages (9 and 10 read as roofless or broken)
// Row 41 is a 3x3 water set plus a second middle (checked pixel by pixel, December 5, 2026):
// 0 top-left, 1 top, 2 top-right, 3 left, 4 middle with ripples, 5 right, 6 bottom-left, 7 bottom, 8 bottom-right, 9 plain middle.
// No inner corners, so the pond is kept a rectangle (a test checks it).
PERSON_ROWS := [6]i32{0, 2, 5, 7, 10, 11}  // columns 104+ are people in many colours; no green, green is the alien
PERSON_COLS := [6]i32{104, 108, 112, 113, 115, 119}

text :: proc(x, y: int, s: string, rgb: i32) {
	s := s
	if len(s) == 0 { return }
	draw_text(i32(x), i32(y), raw_data(s), i32(len(s)), rgb)
}

centre :: proc(y: int, s: string, rgb: i32) {
	text((SCREEN_W - len(s) * 6) / 2, y, s, rgb)
}

tile :: proc(t: [2]i32, p: Pos, alpha: f32 = 1, bright := false) {
	draw_tile(t.x, t.y, i32(p.x * TILE), i32(MAP_Y + p.y * TILE), alpha, bright)
}

draw :: proc(g: ^Game) {
	clear_screen(0)
	switch g.phase {
	case .Title: draw_title(g)
	case .Play:  draw_play(g)
	case .Over:  draw_play(g); draw_over(g)
	}
}

draw_title :: proc(g: ^Game) {
	buf: [64]u8
	centre(20, "WELCOME GIFT OF SPLORR!!", GOLD)
	centre(32, "We come in peace. Probably.", DIM)
	draw_tile(T_SAUCER.x, T_SAUCER.y, 102, 48, 1, false)
	draw_tile(T_ALIEN.x, T_ALIEN.y, 114, 48, 1, true)
	draw_tile(T_BASKET.x, T_BASKET.y, 126, 48, 1, true)
	lines := [?]string{
		"You crashed. The town is scared.",
		"You brought a fruit basket anyway.",
		"",
		"Walk into a calm townsperson to",
		"give them a fruit. If they see",
		"you first, they run.",
		"",
		"Arrows/WASD  walk (one step a turn)",
		"Space        hide by a hedge or tree",
		"F            drop a fruit as bait",
		"",
		"The fruit spoils. When the basket",
		"is empty, the day is over.",
	}
	for l, i in lines { text(18, 72 + i * 10, l, INK) }
	centre(SCREEN_H - 18, fmt.bprintf(buf[:], "Press any key"), GOLD)
}

// Pick the pond piece from which of the four neighbours are also pond.
water_tile :: proc(g: ^Game, p: Pos, v: i32) -> i32 {
	wet :: proc(g: ^Game, q: Pos) -> bool { return in_bounds(q) && terrain_at(g, q) == .Water }
	col := 1 // middle column of the 3x3
	if !wet(g, p + {-1, 0}) { col = 0 } else if !wet(g, p + {1, 0}) { col = 2 }
	row := 1
	if !wet(g, p + {0, -1}) { row = 0 } else if !wet(g, p + {0, 1}) { row = 2 }
	if row == 1 && col == 1 { return 4 if v % 3 == 0 else 9 } // ripples now and then
	return i32(row * 3 + col)
}

draw_play :: proc(g: ^Game) {
	buf: [64]u8
	fill_rect(0, MAP_Y, SCREEN_W, H * TILE, GRASS)
	for y in 0 ..< H {
		for x in 0 ..< W {
			p := Pos{x, y}
			v := i32(g.variant[y][x])
			switch g.terrain[y][x] {
			case .Grass:   if v % 7 == 0 { tile(T_TUFT, p, 0.7) }
			case .Flowers: tile(T_FLOWERS, p)
			case .House:   tile({HOUSE_COLS[v % len(HOUSE_COLS)], 33}, p)
			case .Hedge:   tile(T_HEDGE, p)
			case .Tree:    tile(T_TREE, p)
			case .Water:   tile({water_tile(g, p, v), 41}, p, 1, true)
			case .Saucer:  tile(T_SAUCER, p)
			}
		}
	}
	for i in 0 ..< g.ground_count { tile(T_FRUIT, g.ground[i]) }
	for i in 0 ..< g.people_count {
		p := g.people[i]
		look := i32(p.look)
		tile({PERSON_COLS[look % len(PERSON_COLS)], PERSON_ROWS[(look / 8) % len(PERSON_ROWS)]}, p.pos)
		gx := i32(p.pos.x * TILE + 7)
		gy := i32(MAP_Y + p.pos.y * TILE - 3)
		switch p.mood {
		case .Calm:
		case .Panicked: draw_glyph('!', gx, gy, RED)
		case .Calmer:   draw_glyph(14, gx, gy, GREEN) // music note
		case .Welcomed: draw_glyph(3, gx, gy, PINK)   // heart
		}
	}
	tile(T_ALIEN, g.alien, 0.4 if g.hidden else 1, true) // brightened: the sheet's dark green vanishes on grass

	// HUD
	draw_tile(T_BASKET.x, T_BASKET.y, 2, 2, 1, true)
	text(16, 4, fmt.bprintf(buf[:], "x%d", g.basket), INK)
	draw_glyph(3, 46, 4, PINK)
	text(54, 4, fmt.bprintf(buf[:], "%d/%d welcomed", welcomed_count(g), g.people_count), INK)
	text(SCREEN_W - 6 * 9, 4, fmt.bprintf(buf[:], "turn %3d", g.turn), DIM)

	// messages
	base := MAP_Y + H * TILE + 4
	for i in 0 ..< g.msg_count { text(2, base + i * 9, msg_text(g, i), INK) }
}

draw_over :: proc(g: ^Game) {
	buf: [64]u8
	fill_rect(18, 64, SCREEN_W - 36, 96, 0x101010)
	fill_rect(18, 64, SCREEN_W - 36, 1, DIM)
	fill_rect(18, 159, SCREEN_W - 36, 1, DIM)
	if g.picnic {
		centre(74, "THE TOWN PICNIC", GOLD)
		centre(90, "Everyone took a fruit.", INK)
		centre(100, "Somebody brought potato salad.", INK)
		centre(110, "You are, it seems, welcome.", INK)
	} else {
		centre(74, "THE DAY IS OVER", GOLD)
		centre(90, fmt.bprintf(buf[:], "%d of %d accepted fruit.", welcomed_count(g), g.people_count), INK)
		centre(100, fmt.bprintf(buf[:], "%d called the newspaper.", newspaper_count(g)), INK)
		centre(110, "The basket is empty.", DIM)
	}
	centre(140, "Space or Enter: another day", DIM)
}
