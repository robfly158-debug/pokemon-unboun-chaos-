# Beasts Unbound Chaos

A 3D horror-themed creature-collector RPG, built in Godot 4. Original IP —
original creatures, types, and world; built in the spirit of the genre
("fakemon"), not a Pokémon clone, and uses none of Pokémon's characters,
names, or assets.

## Status

Core systems are built and verified (not just written — see "Testing"
below). Content (creatures, maps, art, audio) is a small starting set,
meant to be expanded.

- **Data layer**: `CreatureSpecies` / `MoveData` resources, an 8-type
  effectiveness chart (Ember / Tide / Verdant / Gale / Stone / Volt /
  Umbra / Lumen, plus a neutral `Wild` type), 3 example creatures
  including one evolution line (Fenbit → Fenlurk).
- **GameState**: party, inventory, JSON save/load, exp/leveling/evolution.
- **3D overworld**: third-person player controller + camera rig, a wild
  encounter zone that triggers battle on a per-step chance while standing
  in it.
- **Turn-based battle system**: speed-based turn order, STAB/type-multiplier
  damage, PP tracking, catch/flee mechanics, mid-battle faint-and-swap
  handling. Battle logic (`battle_system.gd`) is kept independent of the
  scene tree/UI on purpose, so it can be tested headlessly.

All creature and environment art is currently placeholder primitive
meshes (capsules/boxes) — no 3D model pipeline is wired in yet.

## Running it

Open `project.godot` in Godot 4.3+ and run. Controls: WASD to move, mouse
to look (click to capture the mouse, Esc to release it), walk into the
grass patch near spawn to trigger a wild encounter.

## Testing

`test/test_battle_smoke.gd` is a headless integration test — not part of
the shipped game. It boots a new game, instantiates the real `Battle.tscn`
scene, and drives a full fight through the actual UI control flow (not
just unit-testing the battle math in isolation). Run it with:

```
godot --headless --path . res://test/test_battle_smoke.tscn
```

A clean run ends with `--- SMOKE TEST PASSED ---` and exit code 0.

## Project layout

```
project.godot
scripts/
  autoload/           # TypeChart, Database, GameState, BattleTransition singletons
  creature_species.gd # static species definition (Resource)
  move_data.gd         # static move definition (Resource)
  party_member.gd      # runtime per-creature state (level, HP, PP, etc.)
  battle_system.gd      # pure battle logic, no scene-tree dependency
  battle_controller.gd # Battle.tscn's UI driver
  player_controller.gd
  wild_encounter_zone.gd
  overworld_controller.gd
resources/
  creatures/          # .tres CreatureSpecies files
  moves/              # .tres MoveData files
scenes/
  Overworld.tscn
  Battle.tscn
test/
  test_battle_smoke.gd/.tscn
```
