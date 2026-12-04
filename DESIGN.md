# Welcome Gift of SPLORR!!

*We come in peace. Probably.*

Honest AI Jam entry. Picked by the user December 4, 2026.

## The Metaphor

Meaning well isn't enough. A friendly alien lands in a small town with a fruit basket, and the town runs. You can't explain yourself, you can only be patient, and anything forceful makes it worse. The "probably" is the town's view of you.

## Core loop

- Turn-based, one key press per turn, one small town grid (~20x16): houses, hedges, a pond, a crashed saucer.
- You: the alien with the basket. Walk into a townsperson who has not panicked: they take a fruit and become Welcomed.
- Townsfolk wander with line of sight (blocked by houses and hedges). Seeing you makes them Panicked: they run away for some turns, then calm down.
- Panic spreads: a panicked person near a calm one panics them. Welcomed people calm their neighbours (placeholder).
- Gentle tools only, no force: Hide (in a hedge/bush; invisible, can't move that turn) and Drop fruit (a calm person walks to it and eats it, becoming Calmer for a while; uses basket fruit).
- Basket is the clock: N fruit that spoil over turns; the day ends when the basket is empty. Score: how many were welcomed.
- The saucer "helps" unasked (tractor beam grabs someone, an alien broadcast) and panics everyone nearby, but it is telegraphed a turn or two ahead so you can hide or move off.

## Winnability

Unwinnable-chase mould: welcoming everyone is technically possible and rare and gives a special town picnic ending. Otherwise a deadpan tally ("7 of 23 accepted fruit. 4 called the newspaper.").

## Presentation

Odin js_wasm32, 2D canvas (no WebGL). Urizen tiles, DINOBYTE text. Arrows/WASD move, Space hide, F drop fruit, Esc menu; touch pad later. Anvil sound effects later. Footer back links and the LootLocker "Send feedback" link. Pages first, then itch page and jam submission (jam entries skip Coxswain).

## Honesty plan

DECISIONS.md and AI-WRONG.md from day one; the logbook (Tools; Code; Art/sound/music; My three decisions; Where the AI got it wrong) goes on the form and the itch page.

## Scope by day

1. Dec 4-5: repo, grid, alien, wandering, line of sight, panic and fleeing.
2. Dec 6-7: welcoming, panic spreading, hiding, fruit, spoiling basket, tally.
3. Dec 8-9: telegraphed saucer help, picnic ending, the town map finished.
4. Dec 10-11: user playtest and tuning, sound, intro screen, touch.
5. Dec 12: release files, cover, logbook, itch Draft for review.
6. Dec 13 by noon Central: submit at the user's yes.

## Decisions made (the user, December 4, 2026)

1. One day, one town (Claude had recommended fresh towns each day).
2. Keep the saucer's help, telegraphed (Claude's recommendation).
3. Tally plus a rare picnic win (Claude's recommendation).
4. Tools: hide and drop fruit; pushable fences cut (Claude's recommendation).
5. Repo welcome-gift-of-splorr, public for Pages.
