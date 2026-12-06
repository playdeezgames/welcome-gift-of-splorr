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
	// play one of SOUND_FILES (index = Sound enum value); the page remembers the mute setting
	play_sound :: proc(id: i32) ---
	store_muted :: proc(muted: bool) ---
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

// Every input, from the keyboard or the touch pad, becomes one of these.
Key :: enum i32 { None, Up, Down, Left, Right, Space, Drop, Enter, Esc, Mute }

on_key :: proc(e: js.Event) {
	if e.kind != .Key_Down || e.key.repeat { return }
	k: Key
	// the logical key first: remote desktops can send wrong e.code values (Gotchas)
	switch e.key.key {
	case "ArrowUp", "w", "W":    k = .Up
	case "ArrowDown", "s", "S":  k = .Down
	case "ArrowLeft", "a", "A":  k = .Left
	case "ArrowRight", "d", "D": k = .Right
	case " ":                    k = .Space
	case "f", "F":               k = .Drop
	case "Enter":                k = .Enter
	case "Escape":               k = .Esc
	case "m", "M":               k = .Mute
	case: return
	}
	js.event_prevent_default()
	press(k)
}

// The touch pad's buttons call this (same numbers as Key).
@(export)
touch_key :: proc "c" (k: i32) {
	context = ctx
	if k > 0 && k <= i32(max(Key)) { press(Key(k)) }
}

// The page calls this once at load with the saved mute setting.
@(export)
set_muted :: proc "c" (m: bool) {
	context = ctx
	muted = m
}

muted: bool

// --- the Esc menu: resume, sound, how to play, restart the day ---
Menu :: enum { Closed, Open, How_To }
MENU_ITEMS :: 4
menu: Menu
menu_sel: int

press :: proc(k: Key) {
	if k == .Mute { toggle_mute(); return }
	switch menu {
	case .How_To:
		menu = .Open // any key goes back
		sfx(.Menu)
		return
	case .Open:
		#partial switch k {
		case .Up:   menu_sel = (menu_sel + MENU_ITEMS - 1) % MENU_ITEMS; sfx(.Menu)
		case .Down: menu_sel = (menu_sel + 1) % MENU_ITEMS; sfx(.Menu)
		case .Esc:  menu = .Closed
		case .Enter, .Space:
			switch menu_sel {
			case 0: menu = .Closed
			case 1: toggle_mute()
			case 2: menu = .How_To; sfx(.Menu)
			case 3:
				menu = .Closed
				new_game(&game, rng_next(&game))
				command(&game, .Confirm) // past the title, straight into a fresh day
				play_sounds(&game)
			}
		}
		return
	case .Closed:
	}
	c: Command
	switch k {
	case .None, .Mute: return
	case .Esc:
		menu = .Open
		menu_sel = 0
		sfx(.Menu)
		return
	case .Up:    c = .Up
	case .Down:  c = .Down
	case .Left:  c = .Left
	case .Right: c = .Right
	case .Space: c = .Wait
	case .Drop:  c = .Drop
	case .Enter: c = .Confirm
	}
	command(&game, c)
	play_sounds(&game)
}

toggle_mute :: proc() {
	muted = !muted
	store_muted(muted)
	sfx(.Menu)
}

sfx :: proc(s: Sound) {
	if !muted { play_sound(i32(s)) }
}

play_sounds :: proc(g: ^Game) {
	for s in g.sounds { sfx(s) }
	g.sounds = {}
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
	clock += dt
	if game.phase == .Mob && !qa_hold && menu == .Closed {
		mob_timer += dt
		for mob_timer >= MOB_BEAT {
			mob_timer -= MOB_BEAT
			mob_step(&game)
			play_sounds(&game)
		}
	} else {
		mob_timer = 0
	}
	draw(&game)
	free_all(context.temp_allocator)
	return true
}

clock: f64     // seconds since load, for flicker
mob_timer: f64
MOB_BEAT :: 0.22 // seconds per mob_step

// QA only (screenshots): make the saucer about to help (kind 1 tractor, 2 broadcast) in `warn` turns.
@(export)
qa_help :: proc "c" (kind, warn: i32) {
	context = ctx
	if warn == 0 { game.help_timer = 1; return } // announce on the next turn, as in play
	game.help_kind = Help(kind)
	game.help_warn = int(warn)
}

qa_hold: bool // QA: freeze the mob sequence where qa_mob_to left it

// QA only (screenshots): start the mob now, then play it up to a stage and beat (stage 3 = to the end).
@(export)
qa_mob_to :: proc "c" (stage, ticks: i32) {
	context = ctx
	qa_hold = true
	if game.phase != .Mob && !game.mob {
		for i in 0 ..< game.people_count { game.people[i].panics = max(game.people[i].panics, 1) }
		start_mob(&game)
	}
	for _ in 0 ..< 500 {
		if game.phase != .Mob { break }
		if stage < 3 && i32(game.mob_stage) == stage && i32(game.mob_ticks) >= ticks { break }
		mob_step(&game)
	}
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
T_TORCH   :: [2]i32{10, 31}  // a brown torch (tools row)
T_BROKEN  :: [2]i32{80, 37}  // a broken heart
PITCHFORK_COL :: 111         // people column 111 hold a pitchfork, in every colour row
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
	case .Mob:   draw_play(g)
	case .Over:  draw_play(g); draw_over(g)
	}
	switch menu {
	case .Closed:
	case .Open:   draw_menu()
	case .How_To: clear_screen(0); draw_how_to(); centre(SCREEN_H - 18, "Any key: back", GOLD)
	}
}

draw_menu :: proc() {
	fill_rect(54, 70, 132, 84, 0x101010)
	fill_rect(54, 70, 132, 1, GOLD)
	fill_rect(54, 153, 132, 1, GOLD)
	centre(78, "PAUSED", GOLD)
	items := [MENU_ITEMS]string{"Resume", "Sound: on" if !muted else "Sound: off", "How to play", "Restart the day"}
	for it, i in items {
		y := 96 + i * 12
		if i == menu_sel { text(66, y, ">", GOLD) }
		text(78, y, it, INK if i == menu_sel else DIM)
	}
}

draw_title :: proc(g: ^Game) {
	buf: [64]u8
	draw_how_to()
	centre(SCREEN_H - 18, fmt.bprintf(buf[:], "Press any key"), GOLD)
}

draw_how_to :: proc() {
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
		"Esc          menu (M: sound)",
		"",
		"The fruit spoils. When the basket",
		"is empty, the day is over.",
	}
	for l, i in lines { text(18, 72 + i * 10, l, INK) }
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
		row := PERSON_ROWS[(look / 8) % len(PERSON_ROWS)]
		gx := i32(p.pos.x * TILE + 7)
		gy := i32(MAP_Y + p.pos.y * TILE - 3)
		if g.mob && p.mood != .Welcomed {
			// half carry pitchforks, half torches
			if look % 2 == 0 {
				tile({PITCHFORK_COL, row}, p.pos)
			} else {
				tile({PERSON_COLS[0], row}, p.pos)
				draw_tile(T_TORCH.x, T_TORCH.y, i32(p.pos.x * TILE + 5), i32(MAP_Y + p.pos.y * TILE - 4), 1, true)
				flame(i32(p.pos.x * TILE + 12), i32(MAP_Y + p.pos.y * TILE - 6), 3, i32(i) + i32(clock * 8))
			}
			continue
		}
		tile({PERSON_COLS[look % len(PERSON_COLS)], row}, p.pos)
		switch p.mood {
		case .Calm:
		case .Panicked: draw_glyph('!', gx, gy, RED)
		case .Calmer:   draw_glyph(14, gx, gy, GREEN) // music note
		case .Welcomed: draw_glyph(3, gx, gy, PINK)   // heart
		case .Startled: draw_glyph('?', gx, gy, GOLD)
		}
	}
	draw_help(g)
	draw_alien(g)
	if g.mob && (g.mob_stage == .Burn || g.alien_dead) { draw_fire(g) }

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

tile_centre :: proc(p: Pos) -> (i32, i32) { return i32(p.x * TILE + TILE / 2), i32(MAP_Y + p.y * TILE + TILE / 2) }

// The saucer's warning light and countdown, and this turn's help.
draw_help :: proc(g: ^Game) {
	sx, sy := tile_centre(g.saucer)
	if g.help_warn > 0 && g.phase == .Play {
		blink := i32(clock * 4) % 2 == 0
		fill_rect(sx - 1, sy - 9, 3, 3, RED if blink else GOLD)
		fill_rect(sx - 4, sy + 7, 9, 10, 0x000000)
		draw_glyph(i32('0') + i32(g.help_warn), sx - 2, sy + 8, GOLD)
	}
	if g.fx == .None || g.fx_turn != g.turn || g.phase != .Play { return }
	switch g.fx {
	case .None:
	case .Tractor:
		// a dotted beam from the saucer to where they stood, a glow there, a ring where they landed
		fx, fy := tile_centre(g.fx_from)
		steps := max(abs(fx - sx), abs(fy - sy)) / 2
		for k in 0 ..= steps {
			px := sx + (fx - sx) * k / max(steps, 1)
			py := sy + (fy - sy) * k / max(steps, 1)
			fill_rect(px, py, 2, 2, GOLD)
		}
		for r in 0 ..< 3 { fill_rect(fx - 5 + i32(r) * 2, fy - 6 - i32(r) * 3, 11 - i32(r) * 4, 1, GOLD) }
		tx, ty := tile_centre(g.fx_to)
		ring(tx, ty, 8, GOLD)
	case .Broadcast:
		// sound rings out to the edge of who hears it, and a few notes
		ring(sx, sy, 24, PINK)
		ring(sx, sy, 48, PINK)
		ring(sx, sy, 72, PINK)
		draw_glyph(14, sx - 18, sy - 14, PINK)
		draw_glyph(13, sx + 12, sy - 10, PINK)
		draw_glyph(14, sx - 8, sy + 14, PINK)
	}
}

// A dotted circle.
ring :: proc(cx, cy, r: i32, rgb: i32) {
	n := max(r, 8)
	for k in 0 ..< n {
		a := f32(k) / f32(n) * 6.2831853
		py := cy + i32(f32(r) * sin_approx(a))
		if py < MAP_Y || py >= MAP_Y + H * TILE { continue } // stay on the map
		fill_rect(cx + i32(f32(r) * cos_approx(a)), py, 1, 1, rgb)
	}
}

// Small trig without core:math (Bhaskara-style approximation is plenty for dots).
sin_approx :: proc(x: f32) -> f32 {
	x := x
	for x > 3.14159265 { x -= 6.2831853 }
	for x < -3.14159265 { x += 6.2831853 }
	return 1.27323954 * x - 0.405284735 * x * abs(x)
}
cos_approx :: proc(x: f32) -> f32 { return sin_approx(x + 1.5707963) }

draw_alien :: proc(g: ^Game) {
	ax := i32(g.alien.x * TILE)
	ay := i32(MAP_Y + g.alien.y * TILE)
	if g.alien_dead {
		tile(T_ALIEN, g.alien, 0.35, true)
		draw_tile(T_BROKEN.x, T_BROKEN.y, ax, ay - 10, 1, false)
		return
	}
	if g.phase == .Mob && g.mob_stage == .Stab {
		// cartoon stabbing: the alien jolts, little stars fly, "STAB!" pops up
		jolt := i32(g.mob_ticks % 2) * 2 - 1
		draw_tile(T_ALIEN.x, T_ALIEN.y, ax + jolt, ay, 1, true)
		if g.mob_ticks % 2 == 0 {
			draw_glyph(15, ax - 5, ay - 4, GOLD) // sun / star burst
			draw_glyph(15, ax + 11, ay + 6, GOLD)
		} else {
			draw_glyph('*', ax + 10, ay - 5, GOLD)
			draw_glyph('*', ax - 4, ay + 7, GOLD)
		}
		if g.mob_ticks >= 2 {
			fill_rect(ax - 11, ay - 15, 34, 11, 0x000000)
			text(int(ax) - 9, int(ay) - 13, "STAB!", RED)
		}
		return
	}
	tile(T_ALIEN, g.alien, 0.4 if g.hidden else 1, true) // brightened: the sheet's dark green vanishes on grass
}

// A little flame drawn pixel by pixel (the sheet has no plain fire). size is its height in pixels / 2.
FLAME := [?]string{
	"...#....",
	"..##.#..",
	"..###...",
	".#####..",
	".##o##.#",
	"##ooo##.",
	"##oyo###",
	".#oyyo#.",
	"..####..",
}
flame :: proc(x, y: i32, scale: i32, frame: i32) {
	h := i32(len(FLAME))
	sway := (frame / 2) % 2
	for row, ry in FLAME {
		for ch, rx in row {
			c: i32
			switch ch {
			case '#': c = 0xff6a1a
			case 'o': c = 0xffb030
			case 'y': c = 0xfff080
			case: continue
			}
			px := x + i32(rx) * scale / 3 + (sway if i32(ry) < h / 2 else 0)
			py := y + i32(ry) * scale / 3
			s := max(scale / 3, 1)
			fill_rect(px, py, s, s, c)
		}
	}
}

// The saucer burning: big flames on it, smaller ones licking out around it.
draw_fire :: proc(g: ^Game) {
	sx := i32(g.saucer.x * TILE)
	sy := i32(MAP_Y + g.saucer.y * TILE)
	f := i32(clock * 10)
	grow := g.mob_ticks if g.mob_stage == .Burn && !(g.phase == .Over) else MOB_BURN_STEPS
	flame(sx + 1, sy - 6, 4, f)
	if grow > 3 { flame(sx - 6, sy + 2, 3, f + 1); flame(sx + 9, sy + 1, 3, f + 2) }
	if grow > 7 { flame(sx + 2, sy - 14, 3, f + 3); flame(sx - 2, sy + 8, 2, f) }
}

draw_over :: proc(g: ^Game) {
	buf: [64]u8
	if g.mob {
		// lower down, so the burning saucer stays in view
		fill_rect(18, 104, SCREEN_W - 36, 92, 0x101010)
		fill_rect(18, 104, SCREEN_W - 36, 1, RED)
		fill_rect(18, 195, SCREEN_W - 36, 1, RED)
		centre(112, "WE CAME IN PEACE. PROBABLY.", GOLD)
		// at most 34 characters a line inside the panel
		y := 122
		if g.mob_basket {
			centre(y, "The basket ran out first.", INK); y += 9
		}
		centre(y, fmt.bprintf(buf[:], "%d of %d grabbed a pitchfork.", mob_count(g), g.people_count), INK); y += 9
		if g.mob_basket {
			centre(y, fmt.bprintf(buf[:], "%d of %d had been frightened.", frightened_count(g), g.people_count), INK); y += 9
		}
		centre(y, fmt.bprintf(buf[:], "%d of %d accepted fruit first.", welcomed_count(g), g.people_count), INK); y += 9
		centre(y, "The saucer burned nicely.", INK); y += 9
		centre(y, fmt.bprintf(buf[:], "You lasted %d turns.", g.turn), DIM)
		centre(184, "Space or Enter: another day", DIM)
		return
	}
	// The only other ending is the picnic.
	fill_rect(18, 64, SCREEN_W - 36, 96, 0x101010)
	fill_rect(18, 64, SCREEN_W - 36, 1, DIM)
	fill_rect(18, 159, SCREEN_W - 36, 1, DIM)
	centre(74, "THE TOWN PICNIC", GOLD)
	centre(90, "Everyone took a fruit.", INK)
	centre(100, "Somebody brought potato salad.", INK)
	centre(110, "You are, it seems, welcome.", INK)
	centre(140, "Space or Enter: another day", DIM)
}
