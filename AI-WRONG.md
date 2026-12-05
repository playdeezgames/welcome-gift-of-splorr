# Where the AI got it wrong

A running log of what the AI agent (Claude Code) got wrong while building this, and how each was found and fixed. It feeds the jam logbook question "Where the AI got it wrong".

Format: date, what was wrong, how it was caught, the fix.

## December 4, 2026

- **A town with nobody in it counted as "everyone welcomed".** The picnic check compared welcomed people with the head count, and 0 equals 0, so a test town with no townsfolk ended in a picnic on the first step. Caught by a native test (`alien_moves_one_tile_per_press`) whose second move was ignored because the day had already ended. Fix: the picnic needs at least one townsperson.
- **A message longer than the 40-character line** ("Someone eats your fruit. They look calmer.", 42 characters). Caught by counting while writing the messages, before it was drawn. Fix: shortened it, and the message buffer now has one spare byte so the random-play test fails on any line that would be cut off.
- **The alien was invisible.** The Urizen alien is dark green and the town's grass is dark green, so in the first screenshot the player could not be found; the green apple used for dropped fruit had the same problem. Caught by looking at the headless screenshot. Fix: the alien is drawn brightened, dropped fruit is an orange, and green townsfolk were removed from the palette.

## December 5, 2026

- **The duck pond ignored which water tile is which.** Urizen's row 41 is a nine-piece pond set (four corners, four edges, a middle, plus a second middle with ripples), and I treated it as interchangeable "water" tiles, picking four of them at random per cell. The pond came out as a patchwork of corners and edges pointing every which way, and its shape (a bump on one side) needed inner-corner pieces the set does not have. Caught by the user on their first play ("a complete lack of attention to detail about which tiles are for which section of the pond"); I had looked at the screenshot and not noticed. Fix: read each tile pixel by pixel to identify it, pick each pond cell's piece from which of its four neighbours are pond, make the pond a 4 by 3 rectangle, and add a test that the pond stays one rectangle. Also checked the other features: houses, hedges, trees and the saucer are complete single-tile pictures (no edge pieces), but two of the cottage variants looked roofless or broken and were dropped.
- **The game was not winnable by its own instructions.** The title screen told players to walk up to a calm townsperson, but with all-round sight of about 4.5 tiles a calm person always sees you first: the QA pass's simulated players welcomed nobody that way in 500 days, and only the fruit lure worked (about 3.6 welcomes a day, the picnic never). I tuned the numbers without ever playing it through. Found by the QA pass the user asked for after asking how anyone is supposed to give out a fruit. The user's fix is a design change, not a tuning change: the mob ending (see DECISIONS.md).
- **A test assumed the whole mob could reach the alien in a corner.** The first mob test put the alien in a map corner beside a tree, where only one townsperson fits next to it, and then expected everyone to end up adjacent. Caught by the test failing; fix: the test now puts the alien on open ground.
