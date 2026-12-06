package main

// All the rules. No browser imports here, so `odin test src` runs natively.
// One key press is one turn: `command` is the only entry point that changes state.

import "core:fmt"

W :: 20
H :: 16
Pos :: [2]int

// Tunables. Every number here is a provisional [Claude] choice (see DECISIONS.md).
SIGHT_SQ       :: 20 // a townsperson sees you within sqrt(20) ~ 4.5 tiles, if nothing blocks the line
PANIC_TURNS    :: 6  // how long a fright lasts once they stop seeing you
SPREAD_TURNS   :: 4  // a fright caught from a neighbour is shorter
SPREAD_RADIUS  :: 2  // panic jumps to calm people this close (Chebyshev) who can see the panicked one
CALMER_TURNS   :: 10 // after eating a dropped fruit, they do not panic at the sight of you
LURE_STEPS     :: 7  // a calm person walks to a dropped fruit this many steps away or closer
START_FRUIT    :: 15
SPOIL_EVERY    :: 12 // one fruit in the basket spoils every this many turns
PEOPLE         :: 12
MIN_SPAWN_DIST :: 6
MAX_PEOPLE     :: 16
MAX_GROUND     :: 8
MAX_MSGS       :: 3
MSG_LEN        :: 41 // 240 px canvas / 6 px DINOBYTE glyphs = 40 characters; one spare byte lets a test catch truncation

Terrain :: enum u8 { Grass, Flowers, House, Hedge, Tree, Water, Saucer }

Mood :: enum u8 {
	Calm,     // wanders; panics on seeing you
	Panicked, // runs from you; counts down to Calm once you are out of sight
	Calmer,   // ate a dropped fruit: will not panic at you for a while
	Welcomed, // took a fruit from you; stays calm for the rest of the day
	Startled, // just saw you: frozen for one turn (a "?"), then panics; walking into them now still greets them
}

Person :: struct {
	pos:    Pos,
	mood:   Mood,
	timer:  int, // turns left Panicked or Calmer
	look:   int, // which townsperson sprite
	panics: int, // how many times they were frightened today
}

Phase :: enum u8 { Title, Play, Mob, Over }

// The saucer's help (the user's December 4 call: keep it, telegraphed). Every so often it announces help,
// warns for HELP_WARN_TURNS turns, then does one of two things. All numbers are provisional [Claude] choices.
Help :: enum u8 { None, Tractor, Broadcast }
HELP_EVERY_MIN  :: 25 // turns between helps, picked at random in this range
HELP_EVERY_MAX  :: 40
HELP_WARN_TURNS :: 2
TRACTOR_RANGE_SQ :: 49 // the beam reaches townsfolk within 7 tiles of the saucer
TRACTOR_DROP     :: 4  // and drops them up to this many tiles from where they stood
BROADCAST_RANGE_SQ :: 36 // everyone within 6 tiles hears it, walls or not; it is loud
WITNESS_RANGE_SQ :: 20 // seeing someone beamed up frightens you within sight range

// The mob ending (the user's decision, December 5, 2026): once every townsperson who has not taken a fruit
// has been frightened at least once today, they fetch pitchforks and torches. The sequence plays out in
// `mob_step` calls (the page calls one every few frames; tests call them in a loop).
Mob_Stage :: enum u8 { Gather, Stab, Burn }
MOB_GATHER_MAX :: 30 // steps at most for the mob to close in
MOB_STAB_STEPS :: 8
MOB_BURN_STEPS :: 14

Command :: enum u8 { None, Up, Down, Left, Right, Wait, Drop, Confirm }

// Sound effects this command (or mob beat) asked for; the page plays them. Order matches SOUND_FILES in web/index.html.
Sound :: enum u8 { Welcome, Panic, Fire, Bump, Drop, Eat, Stare, Warn, Beam, Broadcast, Spoil, Mob, Stab, Picnic, Menu }

Msg :: struct {
	buf: [MSG_LEN]u8,
	len: int,
}

Game :: struct {
	phase:        Phase,
	terrain:      [H][W]Terrain,
	variant:      [H][W]u8, // cosmetic tile choice
	alien:        Pos,
	hidden:       bool, // hid this turn: nobody can see you until your next action
	people:       [MAX_PEOPLE]Person,
	people_count: int,
	ground:       [MAX_GROUND]Pos, // dropped fruit
	ground_count: int,
	basket:       int,
	spoil_timer:  int,
	turn:         int,
	picnic:       bool, // everyone welcomed
	mob:          bool, // the mob ending happened (or is happening)
	mob_stage:    Mob_Stage,
	mob_ticks:    int,  // steps into the current stage
	alien_dead:   bool,
	mob_basket:   bool, // the mob came because the basket ran out, not because everyone was scared
	help_timer:   int,  // turns until the saucer next offers help
	help_warn:    int,  // turns of warning left (0 = no help coming)
	help_kind:    Help, // what it is about to do
	fx:           Help, // what it did this turn, for drawing
	fx_turn:      int,
	fx_from:      Pos,  // tractor beam: where the person was grabbed
	fx_to:        Pos,  // and where they landed
	saucer:       Pos,
	rng:          u64,
	msgs:         [MAX_MSGS]Msg,
	msg_count:    int,
	sounds:       bit_set[Sound],
}

// The town. The pond must stay a rectangle: the Urizen water set has edges and outer corners but no inner corners.
// '#' house, '%' hedge, 'T' tree, '~' pond, 'S' crashed saucer, '*' flowers, 'A' the alien's start.
TOWN := [H]string{
	"##...%%%%%....##..T.",
	"##..........T.##....",
	".....##...*......%%.",
	"T....##...~~~~....%.",
	"..%.......~~~~..S...",
	"..%..T....~~~~..A...",
	"..%............##..T",
	"......%%%%.....##...",
	"##.........*........",
	"##....T...##....%%%.",
	".....%....##........",
	".....%..........T...",
	"..##.%....%%%%...##.",
	"..##..........T..##.",
	"T......##...*.......",
	"...%%..##....%%%...T",
}

// --- random numbers (own generator so tests are deterministic) ---

rng_next :: proc(g: ^Game) -> u64 {
	// xorshift64*
	x := g.rng
	x ~= x >> 12
	x ~= x << 25
	x ~= x >> 27
	g.rng = x
	return x * 0x2545F4914F6CDD1D
}

rng_int :: proc(g: ^Game, n: int) -> int {
	if n <= 1 { return 0 }
	return int(rng_next(g) % u64(n)) // u64 modulo: never negative on js_wasm32
}

// --- setup ---

new_game :: proc(g: ^Game, seed: u64) {
	g^ = {}
	g.rng = seed if seed != 0 else 0x9E3779B97F4A7C15
	for row, y in TOWN {
		for x in 0 ..< W {
			t: Terrain
			switch row[x] {
			case '#': t = .House
			case '%': t = .Hedge
			case 'T': t = .Tree
			case '~': t = .Water
			case 'S': t = .Saucer; g.saucer = {x, y}
			case '*': t = .Flowers
			case 'A': g.alien = {x, y}
			}
			g.terrain[y][x] = t
			g.variant[y][x] = u8(rng_int(g, 256))
		}
	}
	g.basket = START_FRUIT
	g.spoil_timer = SPOIL_EVERY
	for _ in 0 ..< PEOPLE { spawn_person(g) }
	g.help_timer = HELP_EVERY_MIN + rng_int(g, HELP_EVERY_MAX - HELP_EVERY_MIN + 1)
	g.phase = .Title
}

spawn_person :: proc(g: ^Game) {
	if g.people_count >= MAX_PEOPLE { return }
	for _ in 0 ..< 1000 { // capped: never loop forever (see Gotchas)
		p := Pos{rng_int(g, W), rng_int(g, H)}
		if !free_for_person(g, p) { continue }
		d := p - g.alien
		if abs(d.x) + abs(d.y) < MIN_SPAWN_DIST { continue }
		if can_see(g, p, g.alien) { continue }
		g.people[g.people_count] = Person{pos = p, look = rng_int(g, 1 << 16)}
		g.people_count += 1
		return
	}
}

// --- map queries ---

in_bounds :: proc(p: Pos) -> bool { return p.x >= 0 && p.y >= 0 && p.x < W && p.y < H }

terrain_at :: proc(g: ^Game, p: Pos) -> Terrain { return g.terrain[p.y][p.x] }

walkable :: proc(t: Terrain) -> bool { return t == .Grass || t == .Flowers }

blocks_sight :: proc(t: Terrain) -> bool {
	#partial switch t {
	case .House, .Hedge, .Tree, .Saucer: return true
	}
	return false
}

person_at :: proc(g: ^Game, p: Pos) -> int {
	for i in 0 ..< g.people_count {
		if g.people[i].pos == p { return i }
	}
	return -1
}

ground_at :: proc(g: ^Game, p: Pos) -> int {
	for i in 0 ..< g.ground_count {
		if g.ground[i] == p { return i }
	}
	return -1
}

free_for_person :: proc(g: ^Game, p: Pos) -> bool {
	return in_bounds(p) && walkable(terrain_at(g, p)) && p != g.alien && person_at(g, p) < 0
}

// Line of sight: within range and no house, hedge, tree or saucer on the line between (endpoints excluded).
can_see :: proc(g: ^Game, from, to: Pos) -> bool {
	d := to - from
	if d.x * d.x + d.y * d.y > SIGHT_SQ { return false }
	// Bresenham
	x0, y0 := from.x, from.y
	dx, dy := abs(d.x), -abs(d.y)
	sx := 1 if d.x > 0 else -1
	sy := 1 if d.y > 0 else -1
	err := dx + dy
	for {
		if x0 == to.x && y0 == to.y { return true }
		e2 := 2 * err
		if e2 >= dy { err += dy; x0 += sx }
		if e2 <= dx { err += dx; y0 += sy }
		if x0 == to.x && y0 == to.y { return true }
		if blocks_sight(g.terrain[y0][x0]) { return false }
	}
}

next_to_cover :: proc(g: ^Game, p: Pos) -> bool {
	for d in DIRS {
		q := p + d
		if in_bounds(q) {
			t := terrain_at(g, q)
			if t == .Hedge || t == .Tree { return true }
		}
	}
	return false
}

DIRS := [4]Pos{{0, -1}, {1, 0}, {0, 1}, {-1, 0}}

// Breadth-first step counts over tiles townsfolk can walk, from one or more sources. -1 = unreachable.
Dist :: [H][W]int

bfs :: proc(g: ^Game, sources: []Pos, out: ^Dist) {
	for y in 0 ..< H { for x in 0 ..< W { out[y][x] = -1 } }
	queue: [W * H]Pos
	head, tail := 0, 0
	for s in sources {
		if !in_bounds(s) || out[s.y][s.x] == 0 { continue }
		out[s.y][s.x] = 0
		queue[tail] = s
		tail += 1
	}
	for head < tail {
		p := queue[head]
		head += 1
		for d in DIRS {
			q := p + d
			if !in_bounds(q) || out[q.y][q.x] >= 0 || !walkable(terrain_at(g, q)) { continue }
			out[q.y][q.x] = out[p.y][p.x] + 1
			queue[tail] = q
			tail += 1
		}
	}
}

// --- messages ---

say :: proc(g: ^Game, format: string, args: ..any) {
	if g.msg_count >= MAX_MSGS {
		for i in 1 ..< MAX_MSGS { g.msgs[i - 1] = g.msgs[i] }
		g.msg_count = MAX_MSGS - 1
	}
	m := &g.msgs[g.msg_count]
	s := fmt.bprintf(m.buf[:], format, ..args)
	m.len = len(s)
	g.msg_count += 1
}

msg_text :: proc(g: ^Game, i: int) -> string { return string(g.msgs[i].buf[:g.msgs[i].len]) }

// --- the turn ---

// Returns true when the command used a turn (or changed the screen).
command :: proc(g: ^Game, c: Command) -> bool {
	g.sounds = {}
	switch g.phase {
	case .Title:
		if c == .None { return false }
		g.phase = .Play
		say(g, "Hand out fruit. Be nice. Try not to")
		say(g, "be seen.")
		return true
	case .Mob:
		return false // nothing you do matters now
	case .Over:
		if c != .Confirm && c != .Wait { return false }
		new_game(g, rng_next(g))
		g.phase = .Play
		return true
	case .Play:
	}
	if !player_action(g, c) { return false }
	end_turn(g)
	return true
}

// The alien's part of a turn. Returns false (no turn passes) for a refused action.
player_action :: proc(g: ^Game, c: Command) -> bool {
	g.msg_count = 0
	g.hidden = false
	d: Pos
	#partial switch c {
	case .Up:    d = {0, -1}
	case .Down:  d = {0, 1}
	case .Left:  d = {-1, 0}
	case .Right: d = {1, 0}
	case .Wait:
		if next_to_cover(g, g.alien) {
			g.hidden = true
			say(g, "You tuck yourself into the greenery.")
		} else {
			say(g, "You stand still. Politely.")
		}
		return true
	case .Drop:
		if g.basket <= 0 { return false }
		if ground_at(g, g.alien) >= 0 || g.ground_count >= MAX_GROUND {
			say(g, "There is already fruit here.")
			return false
		}
		g.ground[g.ground_count] = g.alien
		g.ground_count += 1
		g.basket -= 1
		say(g, "You set down a fruit and mean it.")
		g.sounds += {.Drop}
		return true
	case:
		return false
	}
	to := g.alien + d
	if !in_bounds(to) {
		say(g, "The town ends here. So does the map.")
		g.sounds += {.Bump}
		return true // every bump costs a turn (the user's choice, December 6, 2026)
	}
	if i := person_at(g, to); i >= 0 {
		p := &g.people[i]
		switch p.mood {
		case .Calm, .Calmer, .Startled:
			was_startled := p.mood == .Startled
			g.sounds += {.Welcome}
			p.mood = .Welcomed
			p.timer = 0
			g.basket -= 1
			if was_startled {
				say(g, "Too stunned to run, they take a fruit.")
			} else {
				say(g, "They take a fruit. Welcome accepted!")
			}
		case .Panicked:
			say(g, "They shriek and cover their face.")
			g.sounds += {.Panic}
		case .Welcomed:
			say(g, "They wave their fruit at you.")
		}
		return true
	}
	t := terrain_at(g, to)
	if !walkable(t) {
		#partial switch t {
		case .House:  say(g, "Somebody's house. The curtains twitch.")
		case .Hedge:  say(g, "A hedge. Very neat.")
		case .Tree:   say(g, "A tree.")
		case .Water:  say(g, "The duck pond. You cannot swim.")
		case .Saucer: say(g, "Your saucer. It has seen better days.")
		}
		g.sounds += {.Bump}
		return true // every bump costs a turn
	}
	g.alien = to
	return true
}

end_turn :: proc(g: ^Game) {
	g.turn += 1
	townsfolk_turn(g)
	spread_panic(g)
	saucer_turn(g)
	spoil(g)
	check_end(g)
}

townsfolk_turn :: proc(g: ^Game) {
	from_alien: Dist
	bfs(g, {g.alien}, &from_alien)
	to_fruit: Dist
	bfs(g, g.ground[:g.ground_count], &to_fruit)
	for i in 0 ..< g.people_count {
		p := &g.people[i]
		sees := !g.hidden && can_see(g, p.pos, g.alien)
		switch p.mood {
		case .Welcomed:
			if rng_int(g, 2) == 0 { wander(g, p) }
		case .Calm, .Calmer:
			if p.mood == .Calmer {
				p.timer -= 1
				if p.timer <= 0 { p.mood = .Calm }
			}
			if sees && p.mood == .Calm {
				p.mood = .Startled // they stare for a turn first (the user's choice, December 6, 2026)
				g.sounds += {.Stare}
				p.timer = 1
			} else if !seek_fruit(g, p, &to_fruit) {
				wander(g, p)
			}
		case .Startled:
			// the stare is over: now they count as frightened, and run
			frighten(g, p, PANIC_TURNS)
			flee(g, p, &from_alien)
		case .Panicked:
			flee(g, p, &from_alien)
			if sees || (!g.hidden && can_see(g, p.pos, g.alien)) {
				p.timer = max(p.timer, PANIC_TURNS)
			} else {
				p.timer -= 1
				if p.timer <= 0 { p.mood = .Calm }
			}
		}
	}
}

frighten :: proc(g: ^Game, p: ^Person, turns: int) {
	p.mood = .Panicked
	p.timer = turns
	p.panics += 1
	g.sounds += {.Panic}
}

wander :: proc(g: ^Game, p: ^Person) {
	if rng_int(g, 5) < 2 { return } // stand about
	q := p.pos + DIRS[rng_int(g, 4)]
	if free_for_person(g, q) { p.pos = q }
}

// Step to the free neighbour (or stay) that is the most steps from the alien.
flee :: proc(g: ^Game, p: ^Person, from_alien: ^Dist) {
	score :: proc(g: ^Game, q: Pos, from_alien: ^Dist) -> int {
		s := from_alien[q.y][q.x]
		if s < 0 { return 1000 } // somewhere you cannot reach is perfect
		return s
	}
	best := p.pos
	best_score := score(g, p.pos, from_alien)
	ties := 1
	for d in DIRS {
		q := p.pos + d
		if !free_for_person(g, q) { continue }
		s := score(g, q, from_alien)
		if s > best_score {
			best, best_score, ties = q, s, 1
		} else if s == best_score {
			ties += 1
			if rng_int(g, ties) == 0 { best = q }
		}
	}
	p.pos = best
}

// Walk towards a dropped fruit nearby; eat it on arrival. Returns false if there is none in reach.
seek_fruit :: proc(g: ^Game, p: ^Person, to_fruit: ^Dist) -> bool {
	here := to_fruit[p.pos.y][p.pos.x]
	if g.ground_count == 0 || here < 0 || here > LURE_STEPS { return false }
	if here == 0 {
		eat_fruit(g, p)
		return true
	}
	for d in DIRS {
		q := p.pos + d
		if !in_bounds(q) { continue }
		dq := to_fruit[q.y][q.x]
		if dq >= 0 && dq < here && free_for_person(g, q) {
			p.pos = q
			if dq == 0 { eat_fruit(g, p) }
			return true
		}
	}
	return true // blocked this turn; wait for the way to clear
}

eat_fruit :: proc(g: ^Game, p: ^Person) {
	i := ground_at(g, p.pos)
	if i < 0 { return }
	g.ground[i] = g.ground[g.ground_count - 1]
	g.ground_count -= 1
	p.mood = .Calmer
	p.timer = CALMER_TURNS
	say(g, "Someone eats your fruit. Calmer now.")
	g.sounds += {.Eat}
}

// Panic jumps from panicked people to calm ones nearby who can see them, one ring per turn.
// Welcomed people nearby take the edge off a panicked neighbour (an extra turn off the timer).
spread_panic :: proc(g: ^Game) {
	catch: [MAX_PEOPLE]bool
	for i in 0 ..< g.people_count {
		a := &g.people[i]
		if a.mood != .Calm { continue }
		for j in 0 ..< g.people_count {
			b := &g.people[j]
			if b.mood != .Panicked { continue }
			d := b.pos - a.pos
			if max(abs(d.x), abs(d.y)) <= SPREAD_RADIUS && can_see(g, a.pos, b.pos) {
				catch[i] = true
				break
			}
		}
	}
	caught := 0
	for i in 0 ..< g.people_count {
		if catch[i] {
			frighten(g, &g.people[i], SPREAD_TURNS)
			caught += 1
		}
	}
	if caught > 0 { say(g, "The screaming is catching.") }
	for i in 0 ..< g.people_count {
		a := &g.people[i]
		if a.mood != .Panicked { continue }
		for j in 0 ..< g.people_count {
			b := &g.people[j]
			d := b.pos - a.pos
			if b.mood == .Welcomed && max(abs(d.x), abs(d.y)) <= SPREAD_RADIUS {
				a.timer -= 1
				if a.timer <= 0 && !can_see(g, a.pos, g.alien) { a.mood = .Calm }
				break
			}
		}
	}
}

spoil :: proc(g: ^Game) {
	g.spoil_timer -= 1
	if g.spoil_timer > 0 { return }
	g.spoil_timer = SPOIL_EVERY
	if g.basket > 0 {
		g.basket -= 1
		say(g, "A fruit in the basket goes soft.")
		g.sounds += {.Spoil}
	}
}

welcomed_count :: proc(g: ^Game) -> int {
	n := 0
	for i in 0 ..< g.people_count { if g.people[i].mood == .Welcomed { n += 1 } }
	return n
}

// Frightened at least once today and never welcomed.
frightened_count :: proc(g: ^Game) -> int {
	n := 0
	for i in 0 ..< g.people_count {
		p := g.people[i]
		if p.mood != .Welcomed && p.panics > 0 { n += 1 }
	}
	return n
}

// Everyone who has not taken a fruit has been frightened at least once today (the user's pick of trigger).
mob_ready :: proc(g: ^Game) -> bool {
	angry := 0
	for i in 0 ..< g.people_count {
		p := g.people[i]
		if p.mood == .Welcomed { continue }
		if p.panics == 0 { return false }
		angry += 1
	}
	return angry > 0
}

// How many joined the mob: everyone not welcomed.
mob_count :: proc(g: ^Game) -> int { return g.people_count - welcomed_count(g) }

check_end :: proc(g: ^Game) {
	if g.people_count > 0 && welcomed_count(g) == g.people_count {
		g.picnic = true
		g.sounds += {.Picnic}
		g.phase = .Over
	} else if mob_ready(g) {
		start_mob(g)
	} else if g.basket <= 0 {
		// The user's pick (December 5, 2026): an empty basket brings the mob anyway.
		g.mob_basket = true
		start_mob(g)
	}
}

start_mob :: proc(g: ^Game) {
	g.phase = .Mob
	g.mob = true
	g.mob_stage = .Gather
	g.mob_ticks = 0
	g.sounds += {.Mob}
	g.hidden = false
	g.msg_count = 0
	if g.mob_basket { say(g, "The last fruit is gone. So is patience.") }
	say(g, "The townsfolk fetch pitchforks.")
	say(g, "And torches. Lots of torches.")
}

// One beat of the mob sequence. Returns false once it is over.
mob_step :: proc(g: ^Game) -> bool {
	if g.phase != .Mob { return false }
	g.sounds = {}
	g.mob_ticks += 1
	switch g.mob_stage {
	case .Gather:
		from_alien: Dist
		bfs(g, {g.alien}, &from_alien)
		moved, waiting := false, 0
		for i in 0 ..< g.people_count {
			p := &g.people[i]
			if p.mood == .Welcomed { continue }
			here := from_alien[p.pos.y][p.pos.x]
			if here == 1 { continue } // already within stabbing distance
			waiting += 1
			for d in DIRS {
				q := p.pos + d
				if !in_bounds(q) { continue }
				dq := from_alien[q.y][q.x]
				if dq >= 1 && (here < 0 || dq < here) && free_for_person(g, q) {
					p.pos = q
					moved = true
					break
				}
			}
		}
		// Close in until everyone who can get there has, the crowd stops moving, or it takes too long.
		if waiting == 0 || !moved || g.mob_ticks >= MOB_GATHER_MAX {
			g.mob_stage = .Stab
			g.mob_ticks = 0
			g.msg_count = 0
			say(g, "You hold out a fruit.")
		}
	case .Stab:
		if g.mob_ticks == 3 { say(g, "Stab. Stab. Stab.") }
		if g.mob_ticks >= 2 && g.mob_ticks % 2 == 0 { g.sounds += {.Stab} }
		if g.mob_ticks >= MOB_STAB_STEPS {
			g.alien_dead = true
			g.mob_stage = .Burn
			g.mob_ticks = 0
			g.msg_count = 0
			say(g, "Then they burn your saucer.")
		}
	case .Burn:
		if g.mob_ticks == 6 { say(g, "Somebody toasts a marshmallow.") }
		if g.mob_ticks % 2 == 1 { g.sounds += {.Fire} }
		if g.mob_ticks >= MOB_BURN_STEPS {
			g.phase = .Over
			return false
		}
	}
	return true
}

// --- the saucer's help ---

saucer_turn :: proc(g: ^Game) {
	if g.help_warn > 0 {
		g.help_warn -= 1
		if g.help_warn == 0 { do_help(g) } else { g.sounds += {.Warn} }
		return
	}
	g.help_timer -= 1
	if g.help_timer > 0 { return }
	g.help_timer = HELP_EVERY_MIN + rng_int(g, HELP_EVERY_MAX - HELP_EVERY_MIN + 1)
	g.help_kind = .Tractor if rng_int(g, 2) == 0 else .Broadcast
	g.help_warn = HELP_WARN_TURNS
	g.sounds += {.Warn}
	say(g, "The saucer would like to help.")
}

do_help :: proc(g: ^Game) {
	g.fx = g.help_kind
	g.fx_turn = g.turn
	switch g.help_kind {
	case .None:
	case .Tractor:   tractor_beam(g); g.sounds += {.Beam}
	case .Broadcast: broadcast(g); g.sounds += {.Broadcast}
	}
	g.help_kind = .None
}

dist_sq :: proc(a, b: Pos) -> int { d := a - b; return d.x * d.x + d.y * d.y }

// Anyone not welcomed panics (welcomed people never do). Returns true if they were not already panicking.
saucer_fright :: proc(g: ^Game, p: ^Person) -> bool {
	if p.mood == .Welcomed { return false }
	was := p.mood == .Panicked
	frighten(g, p, PANIC_TURNS)
	return !was
}

// Grab the nearest townsperson in reach, lift them, set them down a few tiles away. They panic, and so does
// everyone who saw it.
tractor_beam :: proc(g: ^Game) {
	best, best_d := -1, TRACTOR_RANGE_SQ + 1
	for i in 0 ..< g.people_count {
		p := g.people[i]
		if p.mood == .Welcomed { continue }
		if d := dist_sq(p.pos, g.saucer); d < best_d { best, best_d = i, d }
	}
	if best < 0 {
		g.fx = .None
		say(g, "The tractor beam lifts a duck. Gently.")
		return
	}
	p := &g.people[best]
	from := p.pos
	to := from
	for _ in 0 ..< 200 { // capped (see Gotchas)
		q := from + Pos{rng_int(g, 2 * TRACTOR_DROP + 1) - TRACTOR_DROP, rng_int(g, 2 * TRACTOR_DROP + 1) - TRACTOR_DROP}
		if q != from && dist_sq(q, from) >= 4 && free_for_person(g, q) { to = q; break }
	}
	p.pos = to
	g.fx_from, g.fx_to = from, to
	saucer_fright(g, p)
	for i in 0 ..< g.people_count {
		if i == best { continue }
		w := &g.people[i]
		if dist_sq(w.pos, from) <= WITNESS_RANGE_SQ && can_see(g, w.pos, from) { saucer_fright(g, w) }
	}
	say(g, "A tractor beam helps someone. Upward.")
}

// A loud message for everyone near the saucer.
broadcast :: proc(g: ^Game) {
	for i in 0 ..< g.people_count {
		p := &g.people[i]
		if dist_sq(p.pos, g.saucer) <= BROADCAST_RANGE_SQ { saucer_fright(g, p) }
	}
	say(g, "The saucer broadcasts: WE COME IN PEACE.")
}
