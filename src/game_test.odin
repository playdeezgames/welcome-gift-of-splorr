#+build !js
package main

import "core:fmt"
import "core:testing"

// A game in play with nobody in town, the alien at `at`.
empty_town :: proc(at: Pos, seed: u64 = 7) -> Game {
	g: Game
	new_game(&g, seed)
	g.people_count = 0
	g.phase = .Play
	g.alien = at
	return g
}

add_person :: proc(g: ^Game, at: Pos, mood: Mood = .Calm, timer := 0) -> ^Person {
	g.people[g.people_count] = Person{pos = at, mood = mood, timer = timer}
	g.people_count += 1
	return &g.people[g.people_count - 1]
}

FAR :: Pos{0, 15} // a corner by a tree, out of everyone's sight

@(test)
town_map_is_well_formed :: proc(t: ^testing.T) {
	alien_starts := 0
	for row in TOWN {
		testing.expect_value(t, len(row), W)
		for ch in row {
			switch ch {
			case '.', '#', '%', 'T', '~', 'S', '*':
			case 'A': alien_starts += 1
			case: testing.expectf(t, false, "unknown map character %v", ch)
			}
		}
	}
	testing.expect_value(t, alien_starts, 1)
	g: Game
	new_game(&g, 1)
	testing.expect(t, walkable(terrain_at(&g, g.alien)))
	testing.expect_value(t, g.phase, Phase.Title)
}

@(test)
townsfolk_spawn_apart_and_unseeing :: proc(t: ^testing.T) {
	for seed in u64(1) ..= 50 {
		g: Game
		new_game(&g, seed)
		testing.expect_value(t, g.people_count, PEOPLE)
		for i in 0 ..< g.people_count {
			p := g.people[i]
			testing.expect(t, walkable(terrain_at(&g, p.pos)))
			testing.expect(t, !can_see(&g, p.pos, g.alien))
			testing.expect_value(t, person_at(&g, p.pos), i)
		}
	}
}

@(test)
title_waits_for_a_key :: proc(t: ^testing.T) {
	g: Game
	new_game(&g, 3)
	testing.expect(t, !command(&g, .None))
	testing.expect(t, command(&g, .Up))
	testing.expect_value(t, g.phase, Phase.Play)
	testing.expect_value(t, g.turn, 0) // dismissing the title is not a turn
}

@(test)
alien_moves_one_tile_per_press :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	testing.expect(t, command(&g, .Right))
	testing.expect_value(t, g.alien, Pos{4, 8})
	testing.expect_value(t, g.turn, 1)
	testing.expect(t, command(&g, .Down))
	testing.expect_value(t, g.alien, Pos{4, 9})
}

@(test)
// Every bump costs a turn, scenery and the map edge included (the user's choice, December 6, 2026).
bumping_scenery_costs_a_turn :: proc(t: ^testing.T) {
	g := empty_town({1, 7}) // the house at (0,8)-(1,9) is just below
	testing.expect(t, command(&g, .Down))
	testing.expect_value(t, g.alien, Pos{1, 7})
	testing.expect_value(t, g.turn, 1)
	g.alien = {0, 0 + 2} // (0,2), map edge to the left
	testing.expect(t, command(&g, .Left))
	testing.expect_value(t, g.alien, Pos{0, 2})
	testing.expect_value(t, g.turn, 2)
}

@(test)
houses_block_line_of_sight :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	testing.expect(t, can_see(&g, {3, 8}, {5, 8}))   // open grass
	testing.expect(t, !can_see(&g, {9, 10}, {12, 10})) // the houses at (10..11, 9..10) between
	testing.expect(t, !can_see(&g, {3, 8}, {9, 8}))   // too far
	testing.expect(t, can_see(&g, {10, 3}, {13, 3}))  // the pond does not block sight
	testing.expect(t, !can_see(&g, {7, 6}, {7, 8}))   // a hedge at (7,7) does
}

@(test)
being_seen_frightens_and_they_flee :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	p := add_person(&g, {5, 8})
	command(&g, .Wait) // no cover at (3,8): you are just standing there
	testing.expect_value(t, p.mood, Mood.Startled) // they stare for a turn first
	testing.expect_value(t, p.pos, Pos{5, 8})
	testing.expect_value(t, p.panics, 0)
	command(&g, .Wait)
	testing.expect_value(t, p.mood, Mood.Panicked)
	testing.expect_value(t, p.panics, 1)
	d := p.pos - g.alien
	testing.expect(t, abs(d.x) + abs(d.y) >= 2) // ran, or at least did not come closer
}

@(test)
panic_wears_off_out_of_sight :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	p := add_person(&g, {14, 3}, .Panicked, PANIC_TURNS)
	for _ in 0 ..< PANIC_TURNS { command(&g, .Wait) }
	testing.expect_value(t, p.mood, Mood.Calm)
}

@(test)
walking_into_a_calm_person_welcomes_them :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	p := add_person(&g, {4, 8})
	add_person(&g, {17, 1}) // someone else, so the day does not end in a picnic
	command(&g, .Right)
	testing.expect_value(t, p.mood, Mood.Welcomed)
	testing.expect_value(t, g.basket, START_FRUIT - 1)
	testing.expect_value(t, g.alien, Pos{3, 8}) // you do not walk through them
	// once welcomed, seeing you does not frighten them
	for _ in 0 ..< 5 { command(&g, .Wait) }
	testing.expect_value(t, p.mood, Mood.Welcomed)
}

@(test)
panicked_people_will_not_take_fruit :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	p := add_person(&g, {4, 8}, .Panicked, 3)
	command(&g, .Right)
	testing.expect(t, p.mood != .Welcomed)
	testing.expect_value(t, g.basket, START_FRUIT)
}

@(test)
hiding_by_a_hedge_keeps_you_unseen :: proc(t: ^testing.T) {
	g := empty_town({7, 8}) // hedge just above at (7,7)
	p := add_person(&g, {10, 8})
	command(&g, .Wait)
	testing.expect(t, g.hidden)
	testing.expect_value(t, p.mood, Mood.Calm)
	testing.expect_value(t, g.alien, Pos{7, 8}) // hiding is not moving
	// stepping out of cover ends it
	command(&g, .Down)
	testing.expect(t, !g.hidden)
}

@(test)
dropped_fruit_lures_and_calms :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	add_person(&g, {17, 1})
	testing.expect(t, command(&g, .Drop))
	testing.expect_value(t, g.basket, START_FRUIT - 1)
	testing.expect_value(t, g.ground_count, 1)
	testing.expect(t, !command(&g, .Drop)) // one fruit per tile, refused without a turn
	g.alien = FAR
	p := add_person(&g, {6, 8})
	for _ in 0 ..< 3 { command(&g, .Wait) }
	testing.expect_value(t, p.pos, Pos{3, 8})
	testing.expect_value(t, p.mood, Mood.Calmer)
	testing.expect_value(t, g.ground_count, 0)
	// a calmer person can see you without panicking, and can be welcomed
	g.alien = {3, 10}
	g.people[1].pos = {3, 9}
	command(&g, .Up)
	testing.expect_value(t, g.people[1].mood, Mood.Welcomed)
}

@(test)
panic_spreads_to_calm_neighbours :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	add_person(&g, {3, 8}, .Panicked, 5)
	b := add_person(&g, {5, 8})
	c := add_person(&g, {13, 8}) // too far to catch it
	spread_panic(&g)
	testing.expect_value(t, b.mood, Mood.Panicked)
	testing.expect_value(t, b.timer, SPREAD_TURNS)
	testing.expect_value(t, c.mood, Mood.Calm)
}

@(test)
welcomed_neighbours_shorten_panic :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	a := add_person(&g, {3, 8}, .Panicked, 5)
	add_person(&g, {4, 8}, .Welcomed)
	spread_panic(&g)
	testing.expect_value(t, a.timer, 4)
}

@(test)
the_basket_spoils_and_ends_the_day :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	add_person(&g, {17, 1})
	for _ in 0 ..< SPOIL_EVERY { command(&g, .Wait) }
	testing.expect_value(t, g.basket, START_FRUIT - 1)
	g.basket = 1
	g.spoil_timer = 1
	command(&g, .Wait)
	testing.expect_value(t, g.phase, Phase.Mob) // an empty basket brings the mob, scared or not
	testing.expect(t, g.mob_basket)
	for i := 0; mob_step(&g) && i < 200; i += 1 {}
	testing.expect_value(t, g.phase, Phase.Over)
	testing.expect(t, !g.picnic)
	testing.expect(t, command(&g, .Confirm)) // another day
	testing.expect_value(t, g.phase, Phase.Play)
	testing.expect_value(t, g.basket, START_FRUIT)
}

@(test)
welcoming_everyone_is_a_picnic :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	add_person(&g, {4, 8})
	command(&g, .Right)
	testing.expect_value(t, g.phase, Phase.Over)
	testing.expect(t, g.picnic)
}

@(test)
frightened_counts_the_frightened_unwelcomed :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	add_person(&g, {3, 8}).panics = 2
	w := add_person(&g, {5, 8}, .Welcomed)
	w.panics = 1
	add_person(&g, {7, 8})
	testing.expect_value(t, frightened_count(&g), 1)
}

// Random play on many seeds: nobody overlaps, everyone stays on walkable ground, numbers stay sane,
// and every message fits the 40-character line.
@(test)
soak_random_play :: proc(t: ^testing.T) {
	for seed in u64(1) ..= 40 {
		g: Game
		new_game(&g, seed)
		r := seed * 7919
		for _ in 0 ..< 600 {
			r = r * 6364136223846793005 + 1442695040888963407
			cmd := Command(1 + (r >> 33) % 7)
			command(&g, cmd)
			for steps := 0; g.phase == .Mob; steps += 1 {
				mob_step(&g)
				testing.expect(t, steps < 200)
				if steps >= 200 { break }
			}
			testing.expect(t, g.basket >= 0)
			testing.expect(t, walkable(terrain_at(&g, g.alien)))
			for i in 0 ..< g.people_count {
				p := g.people[i]
				testing.expect(t, walkable(terrain_at(&g, p.pos)))
				testing.expect(t, p.pos != g.alien)
				testing.expect_value(t, person_at(&g, p.pos), i)
			}
			for i in 0 ..< g.msg_count {
				testing.expectf(t, g.msgs[i].len < MSG_LEN, "message too long: %q", msg_text(&g, i))
			}
		}
	}
}

// The Urizen water set (row 41) has edges and outer corners but no inner corners, so the pond must be one rectangle.
@(test)
pond_is_one_rectangle :: proc(t: ^testing.T) {
	g: Game
	new_game(&g, 1)
	x0, y0, x1, y1, n := W, H, -1, -1, 0
	for y in 0 ..< H {
		for x in 0 ..< W {
			if g.terrain[y][x] != .Water { continue }
			x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
			n += 1
		}
	}
	testing.expect(t, n > 0)
	testing.expect_value(t, n, (x1 - x0 + 1) * (y1 - y0 + 1))
	testing.expect(t, x1 > x0 && y1 > y0) // at least 2 by 2, so every piece has a partner
}

@(test)
mob_forms_once_everyone_unwelcomed_was_scared :: proc(t: ^testing.T) {
	g := empty_town({13, 10}) // open on all four sides, so the whole mob can reach you
	add_person(&g, {17, 1}, .Welcomed) // welcomed people do not count and do not join
	b := add_person(&g, {3, 8})
	b.panics = 1
	c := add_person(&g, {19, 13})
	command(&g, .Wait)
	testing.expect_value(t, g.phase, Phase.Play) // c has never been frightened
	c.panics = 1
	command(&g, .Wait)
	testing.expect_value(t, g.phase, Phase.Mob)
	testing.expect(t, g.mob)
	testing.expect_value(t, mob_count(&g), 2)
	testing.expect(t, !command(&g, .Up)) // nothing you do matters now
	steps := 0
	for mob_step(&g) {
		steps += 1
		if steps > 200 { break }
	}
	testing.expect(t, steps < 200)
	testing.expect_value(t, g.phase, Phase.Over)
	testing.expect(t, g.alien_dead)
	testing.expect(t, !g.picnic)
	// the mob closed in: everyone who joined ended up next to where the alien was
	for i in 1 ..< g.people_count {
		d := g.people[i].pos - g.alien
		testing.expectf(t, abs(d.x) + abs(d.y) == 1, "mob member %d stopped at %v, alien at %v", i, g.people[i].pos, g.alien)
	}
	testing.expect(t, command(&g, .Confirm)) // another day
	testing.expect(t, !g.mob && !g.alien_dead)
}

@(test)
picnic_beats_the_mob :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	add_person(&g, {4, 8}).panics = 3
	command(&g, .Right)
	testing.expect(t, g.picnic)
	testing.expect(t, !g.mob)
}

// How often the mob comes in play, and when. Two players: one presses random keys, one walks
// straight at the nearest person who has not taken a fruit (the obvious way to try to greet them).
@(test)
mob_frequency_report :: proc(t: ^testing.T) {
	Policy :: enum { Random, Greeter }
	for policy in Policy {
		DAYS :: 300
		mobs, turn_sum, picnics, basket_out, welcomed_sum, stunned_sum := 0, 0, 0, 0, 0, 0
		for seed in u64(1) ..= DAYS {
			g: Game
			new_game(&g, seed * 104729)
			command(&g, .Confirm)
			r := seed * 7919
			for g.phase == .Play && g.turn < 1000 {
				cmd: Command
				switch policy {
				case .Random:
					r = r * 6364136223846793005 + 1442695040888963407
					cmd = Command(1 + (r >> 33) % 6)
				case .Greeter:
					cmd = greeter_move(&g)
				}
				stunned_before := 0
				for i in 0 ..< g.people_count { if g.people[i].mood == .Startled { stunned_before += 1 } }
				w0 := welcomed_count(&g)
				if !command(&g, cmd) { command(&g, .Wait) }
				// a welcome this turn of someone who was startled: count the "?" greetings
				if welcomed_count(&g) > w0 && stunned_before > 0 && g.msg_count > 0 && msg_text(&g, 0) == "Too stunned to run, they take a fruit." { stunned_sum += 1 }
			}
			welcomed_sum += welcomed_count(&g)
			if g.phase == .Mob && !g.mob_basket { mobs += 1; turn_sum += g.turn }
			else if g.phase == .Mob { basket_out += 1 }
			else if g.picnic { picnics += 1 }
		}
		fmt.printfln("mob report, %v player, %d days: mob because everyone was scared %d (mean turn %.1f), mob because the basket ran out %d, picnic %d, other %d, welcomed %.2f a day (%d of them while startled)",
			policy, DAYS, mobs, f64(turn_sum) / f64(max(mobs, 1)), basket_out, picnics, DAYS - mobs - basket_out - picnics, f64(welcomed_sum) / DAYS, stunned_sum)
		testing.expect_value(t, mobs + basket_out + picnics, DAYS) // every day ends in the mob or the picnic
	}
}

// Step toward the nearest unwelcomed townsperson (walking into them if adjacent).
greeter_move :: proc(g: ^Game) -> Command {
	from_alien: Dist
	bfs(g, {g.alien}, &from_alien)
	best, best_d := -1, 1 << 30
	for i in 0 ..< g.people_count {
		p := g.people[i]
		if p.mood == .Welcomed { continue }
		d := from_alien[p.pos.y][p.pos.x]
		if d > 0 && d < best_d { best, best_d = i, d }
	}
	if best < 0 { return .Wait }
	// walk back from the target along decreasing distance to find the first step
	to_target: Dist
	bfs(g, {g.people[best].pos}, &to_target)
	cmds := [4]Command{.Up, .Right, .Down, .Left}
	here := to_target[g.alien.y][g.alien.x]
	for d, k in DIRS {
		q := g.alien + d
		if !in_bounds(q) { continue }
		if q == g.people[best].pos { return cmds[k] }
		dq := to_target[q.y][q.x]
		if dq >= 0 && (here < 0 || dq < here) && person_at(g, q) < 0 { return cmds[k] }
	}
	return .Wait
}

@(test)
a_startled_person_can_still_be_greeted :: proc(t: ^testing.T) {
	g := empty_town({3, 8})
	p := add_person(&g, {4, 8})
	add_person(&g, {17, 1}) // someone else, so it is not a picnic
	command(&g, .Wait)
	testing.expect_value(t, p.mood, Mood.Startled)
	command(&g, .Right) // the one-turn chance
	testing.expect_value(t, p.mood, Mood.Welcomed)
	testing.expect_value(t, p.panics, 0) // greeted before running: never counted as scared
	testing.expect_value(t, g.basket, START_FRUIT - 1)
}

@(test)
saucer_warns_two_turns_before_helping :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	add_person(&g, {3, 13})
	g.help_timer = 1
	command(&g, .Wait)
	testing.expect_value(t, g.help_warn, HELP_WARN_TURNS)
	testing.expect(t, g.help_kind != .None)
	found := false
	for i in 0 ..< g.msg_count { if msg_text(&g, i) == "The saucer would like to help." { found = true } }
	testing.expect(t, found)
	command(&g, .Wait)
	testing.expect_value(t, g.help_warn, 1)
	testing.expect_value(t, g.fx, Help.None) // nothing yet
	command(&g, .Wait)
	testing.expect_value(t, g.help_warn, 0)
	testing.expect_value(t, g.help_kind, Help.None)
	testing.expect(t, g.help_timer >= HELP_EVERY_MIN - 2 && g.help_timer <= HELP_EVERY_MAX)
}

@(test)
tractor_beam_moves_and_frightens :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	victim := add_person(&g, {14, 6}) // 2 or so tiles from the saucer at (16,4)
	witness := add_person(&g, {12, 6})
	far := add_person(&g, {2, 13})
	happy := add_person(&g, {15, 6}, .Welcomed)
	happy_pos := happy.pos
	tractor_beam(&g)
	// the welcomed one is nearer, but welcomed people are left alone
	testing.expect_value(t, happy.pos, happy_pos)
	testing.expect(t, victim.pos != Pos{14, 6})
	testing.expect(t, dist_sq(victim.pos, {14, 6}) <= 2 * TRACTOR_DROP * TRACTOR_DROP)
	testing.expect(t, walkable(terrain_at(&g, victim.pos)))
	testing.expect_value(t, victim.mood, Mood.Panicked)
	testing.expect_value(t, victim.panics, 1)
	testing.expect_value(t, witness.mood, Mood.Panicked)
	testing.expect_value(t, far.mood, Mood.Calm)
	testing.expect_value(t, happy.mood, Mood.Welcomed)
}

@(test)
broadcast_frightens_everyone_near_the_saucer :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	near := add_person(&g, {19, 8})  // behind houses, but it is loud
	far := add_person(&g, {3, 13})
	broadcast(&g)
	testing.expect_value(t, near.mood, Mood.Panicked)
	testing.expect_value(t, far.mood, Mood.Calm)
}

// Hiding protects only the alien: people the saucer frightens count toward the mob.
@(test)
saucer_fright_counts_toward_the_mob :: proc(t: ^testing.T) {
	g := empty_town(FAR)
	add_person(&g, {18, 5})
	g.help_warn = 1
	g.help_kind = .Broadcast
	command(&g, .Wait) // hiding by the tree at (0,14), far out of anyone's sight
	testing.expect_value(t, g.people[0].panics, 1)
	testing.expect_value(t, g.phase, Phase.Mob)
}

@(test)
actions_ask_for_their_sounds :: proc(t: ^testing.T) {
	g := empty_town({5, 11})
	add_person(&g, {6, 11})
	add_person(&g, {17, 1}) // someone else, so the day does not end in a picnic
	command(&g, .Right)
	testing.expect(t, .Welcome in g.sounds)
	command(&g, .Drop)
	testing.expect(t, .Drop in g.sounds)
	testing.expect(t, .Welcome not_in g.sounds) // cleared each command
	g.alien = {0, 8}
	command(&g, .Left) // the map edge
	testing.expect(t, .Bump in g.sounds)

	// the mob: a gathering sound, then stabs, then fire
	m := empty_town({8, 11})
	add_person(&m, {12, 11}).panics = 1
	add_person(&m, {12, 13})
	command(&m, .Wait)
	start_mob(&m)
	testing.expect(t, .Mob in m.sounds)
	heard: bit_set[Sound]
	for _ in 0 ..< 200 {
		if !mob_step(&m) { break }
		heard += m.sounds
	}
	testing.expect(t, .Stab in heard)
	testing.expect(t, .Fire in heard)
}
