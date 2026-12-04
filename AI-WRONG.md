# Where the AI got it wrong

A running log of what the AI agent (Claude Code) got wrong while building this, and how each was found and fixed. It feeds the jam logbook question "Where the AI got it wrong".

Format: date, what was wrong, how it was caught, the fix.

## December 4, 2026

- **A town with nobody in it counted as "everyone welcomed".** The picnic check compared welcomed people with the head count, and 0 equals 0, so a test town with no townsfolk ended in a picnic on the first step. Caught by a native test (`alien_moves_one_tile_per_press`) whose second move was ignored because the day had already ended. Fix: the picnic needs at least one townsperson.
- **A message longer than the 40-character line** ("Someone eats your fruit. They look calmer.", 42 characters). Caught by counting while writing the messages, before it was drawn. Fix: shortened it, and the message buffer now has one spare byte so the random-play test fails on any line that would be cut off.
- **The alien was invisible.** The Urizen alien is dark green and the town's grass is dark green, so in the first screenshot the player could not be found; the green apple used for dropped fruit had the same problem. Caught by looking at the headless screenshot. Fix: the alien is drawn brightened, dropped fruit is an orange, and green townsfolk were removed from the palette.
