# Kaiju Bloodlines: backlog

What to build next, in order within each part. Take an item, build it, move what
was decided into `GAME_DESIGN.md` and delete it here. Numbers are first guesses
to tune in `data/`.

**Suggested order:** G7, then the rest.

## Graphics pass

From the captures in `docs/verification/`. The kaiju are the best-looking thing
in the game; the world around them lets them down.

### G7. Screens
- Labels cover kaiju and each other ("City gate" and "Power" in
  `rampage_report.png`). Move them out of the way, and use a small icon for idle.
- The title screen has no kaiju on it. Show one from the player's own paddock.
- Icons for elements, stats and powers in place of lists of words.
- While watching a fight, the bottom bar is empty. Show each kaiju's power
  filling up there.

## Beyond that

- **Sound.** The game has none, only a volume setting. Roars pitched by size and
  element, steps, hits, breath, a quiet paddock theme. The toolkit has a synth
  and players in `addons/hatchery/audio`. Probably the most felt for its cost.
- **Planning a pair.** The breeding page shows what each parent may pass on,
  including hidden genes already seen in the family, without giving odds.
- **Named rivals.** Now and then a rival with its own look, a power the player
  has not seen, and a line about it. Shows what is possible without explaining.
- **Kaiju with character.** Playing, sulking, sleeping against a parent. Makes
  losing a guard hurt.
