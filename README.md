# Kaiju Bloodlines

*Raise monsters, and the monsters that come after them.*

A Godot 4.7 prototype. Raise 3D kaiju day by day, evolve and breed
them without end, defend the city from raids and old exiles, and send up
to three at a time to fight. Drag your crew to the City gate to choose a paid
demolition job. Spend the money at the Lab or buy babies at the Kaiju Store.
Lab > Facilities unlocks the Spa, Elemental Treatment, Meditation Garden and
Training Academy. Click a facility name to infuse it and drag kaiju there to
receive that day’s dose. Upgrade each facility to fit two more kaiju and extend
infusions from three days to five. Buy a mixer for a facility to combine two
essences. Adding Water to a Poison Spa makes an Acid Spa for the remaining days.
Click Pip or Events to review the day. Open a kaiju card or compare a pair
and choose Why? beside Pip for advice. Lab instruments add detail as you go.
See `docs/GAME_DESIGN.md`,
and `docs/BACKLOG.md` for what comes next.

## Run

```powershell
.\Run.ps1
```

## Headless checks

Run all standard scenarios in parallel from PowerShell 7.

```powershell
.\tools\CheckAll.ps1
```

Use `-Module checks_fights` for one module, `-ThrottleLimit 4` to reduce
concurrent processes, or `-TimeoutSeconds 300` to set the per-process limit.
The runner exits with a failure if a process fails, times out, or reports
missing or unexpected scenarios. It uses the Godot 4.7.2 console executable
at its default install path. Pass `-Godot` to use another location.

## Publish

```powershell
.\publish.ps1 -DryRun
```
