# HOSE SURVIVORS — Technical Architecture

**Engine:** Godot 4.6 (GL Compatibility renderer) · **Language:** typed GDScript ·
**Target:** Windows PC · **No third-party addons.**

## 1. Principles

- **Data-driven.** Characters, weapons, projectiles, enemies, upgrades and stages
  are `Resource` files in `resources/`. Tuning never requires code changes.
- **Behavior by composition.** Generic systems know nothing about specific content.
  A weapon's attack pattern (`WeaponData.behavior`), an enemy's AI
  (`EnemyData.behavior`) and a character's passive (`CharacterData.passive_script`)
  are pluggable scripts referenced from data.
- **Signals for cross-system talk.** Systems emit on the `Events` bus; nobody holds
  references to UI or to unrelated systems.
- **Explicit context, no tree searches.** A `GameContext` object carrying the live
  systems is passed into anything that needs them. There are no `get_node("/root/…")`
  or group lookups in gameplay code.
- **Manager loops, not per-entity scripts.** Enemies, projectiles and pickups are
  pooled "dumb" nodes updated by one loop each. This is the main performance lever.

## 2. Folder layout

```
assets/        sprites/ audio/ fonts/ shaders/   (all placeholders are generated; see ASSET_GUIDE.md)
resources/     characters/ weapons/ projectiles/ enemies/ upgrades/ stages/ town/ quests/ dialogue/   (.tres data)
scenes/        town.tscn (hub), game.tscn, ui/main_menu.tscn
scripts/
  autoload/    Events, InputSetup, SaveManager, AudioManager, RunState, UiTheme, Town, Device, Router
  data/        Resource class definitions (CharacterData, WeaponData, EnemyData, …)
  core/        StatBlock, Stats, Quests, SpatialGrid, ObjectPool, GameContext
  components/  HealthComponent
  player/      Player, WeaponController, PassiveAbility, passives/
  weapons/     Weapon (base), HoseWeapon
  enemies/     Enemy, EnemyAtlas, EnemyManager, SpawnDirector, behaviors/
  projectiles/ Projectile, ProjectileManager
  pickups/     Pickup, PickupManager
  progression/ UpgradeSystem, UpgradeOffer
  effects/     ParticleField, RingField, DamageNumbers, GameCamera, TelegraphZone
  world/       Ground, QuestTrail, TruckWreck, DebrisPile
  town/        TownHub, TownHero, TownObject (→ TownPortal, TownBuilding, TownNpc, TownGuide), TownGround, ArrivalScene, HosiEncounter
  ui/          Hud, QuestMarker, LevelUpScreen, PauseMenu, EndScreen, SignPanel, menus, PixelBar; town/ TownHud, TownPanel (→ PortalPanel, BuildingPanel, TownMenu, DialoguePanel, SavesPanel)
  game/        Game (run orchestrator), QuestRun
tests/         unit tests, headless run simulation, screenshot tool
tools/         placeholder art + audio generators (Python)
```

Scenes are intentionally thin: each `.tscn` is a root node with a script, and the
node tree is built in code. That keeps scene files merge-friendly and makes every
reference greppable. Final art drops in by replacing files in `assets/` (same
paths/frame layout) or by pointing a `.tres` at a new texture.

## 3. Autoloads

| Autoload | Responsibility |
|---|---|
| `Events` | Global signal bus (kills, damage, XP, level-up, boss, announcements, run start/end) |
| `InputSetup` | Registers `move_*` and `pause` actions for keyboard + gamepad at startup |
| `SaveManager` | Five save slots, `user://save_<n>.json` (coins, unlocks, town, quests, lifetime stats), and shared `settings.json`. Version-tolerant merge; adopts the old `save.json` |
| `AudioManager` | `play(&"id")` sound hooks → `assets/audio/sfx/<id>.wav`; voice pool, per-id throttling, music |
| `RunState` | The current run: clock, kills, coins, XP/level curve, boss phase, result |
| `UiTheme` | Builds the UI `Theme`, palette constants, pixel-font label factory |
| `Town` | Hosetown rules: restoration levels, costs, requirements, Council seats, perks. No visuals |
| `Router` | Scene changes with fade; carries the chosen character/stage into the game scene |

## 4. A run at runtime

```
Game (Node2D, scripts/game/game.gd)
├─ GameCamera                    follow + trauma shake
├─ Ground            z -10       repeating tile; props placed in Entities
├─ RingField         z  -5       shockwave rings, puddles
├─ Hazards           z  -4       TelegraphZone nodes (boss attacks)
├─ PickupManager     z  -3       pooled Pickup sprites
├─ Entities (y-sorted)
│   ├─ Player ── HealthComponent, WeaponController ── Weapon…, PassiveAbility
│   ├─ EnemyManager (y-sorted) ── pooled Enemy nodes
│   ├─ TruckWreck (quest map only) ── truck, sign, DebrisPile…
│   ├─ QuestTrail (while the quest is on) ── tyre tracks, clues
│   └─ stage props
├─ ProjectileManager z   2       pooled Projectile sprites (both teams)
├─ ParticleField     z   3
├─ DamageNumbers     z   4
├─ SpawnDirector
├─ QuestRun (while the quest is on)
└─ CanvasLayers: vignette, Hud, LevelUpScreen, PauseMenu, EndScreen
```

`Game._ready` builds this, fills a `GameContext`, calls `setup(ctx)` on each system
and starts `RunState`. Flow control (level-up queue, crates, pause gating, victory,
defeat) lives in `Game` and is driven entirely by `Events` signals.

### Frame update

1. `Player` reads input (or `input_override` for bots), moves, regenerates.
2. Each `Weapon` behavior aims/fires through `ctx.projectiles.spawn(...)`.
3. `EnemyManager._process`: for every active enemy — behavior velocity, knockback,
   soft separation, animation, timers, contact damage, far-away recycling — then
   rebuilds the `SpatialGrid`.
4. `ProjectileManager._process`: moves projectiles; player shots query the grid,
   enemy shots test only the player.
5. `PickupManager._process`: magnetism and collection.
6. `SpawnDirector`: waves, scripted events, boss, difficulty scaling.

## 5. Key systems

**Stats** — `StatBlock` holds base values and FLAT / PERCENT / MULT modifiers with a
cache: `(base + flat) × (1 + Σpct) × Πmult`. Stat names live in `Stats`. Tag-scoped
damage is free-form: a weapon tagged `water` multiplies by `damage_water`.

**Weapons** — `Weapon` (base node) resolves effective damage/cooldown/count/area/
knockback/duration/pierce/range from `WeaponData` + accumulated level bonuses + the
owner's `StatBlock`. Subclasses implement only the pattern. `HoseWeapon` is one
behavior used by two data files (Holy Hose and Hose of Judgment).
`WeaponController` adds, levels and evolves weapons generically.

**Enemies** — `EnemyData` + an `EnemyBehavior` resource
(`ChaseBehavior`, `AccelerateNearBehavior`, `WobbleBehavior`,
`GreatDryingBehavior`). Behaviors are shared instances; per-enemy state lives in
`enemy.state`. Shields, elite health bars, hit flash (white silhouettes in `EnemyAtlas`) and
batched damage numbers are generic features driven by data.

**Spawning** — `StageData` lists `SpawnWave`s (interval/batch interpolated over a
time window, optional clustering) and `StageEvent`s (elite arrivals,
encirclements), plus the final boss and scaling rates.

**Upgrades** — `UpgradeSystem.build_candidates()` produces `UpgradeOffer`s: weapon
level-ups, new weapons, evolutions (when `can_evolve`), passives (respecting max
level and slot caps). `roll_offers(n)` does weighted sampling without replacement
and pads with fallback consumables. `apply()` routes to weapons or the `StatBlock`.

**Passives** — `PassiveAbility` node subclass configured by
`CharacterData.passive_params`; exposes `get_status_text()` for the HUD.

**Effects** — `ParticleField`, `RingField` and `DamageNumbers` are one node each, with
hard caps. Rings and puddles are quads shaped by `ring.gdshader`; a damage number is
drawn once and then only moved and faded.

**UI** — code-built Controls sharing `UiTheme.theme`. Note: Godot themes do not
propagate through `CanvasLayer`, so each layer's root Control assigns the theme.

**Hosetown** — `TownHub` builds the hub from `resources/town/hosetown.tres`
(`TownData`: roster, maps, buildings, bounds). `Town` owns the rules and
`SaveManager.data["buildings"]` stores tiers built per building id. Everything usable is a
`TownObject` (`solid_rect()`, `prompt()`, `interact(hub)`); the hub focuses the nearest one.
Panels extend `TownPanel` and pause the tree. To extend it:

| To add | Do this |
|---|---|
| A building | New `BuildingData` `.tres` in `resources/town/buildings/`, listed in `hosetown.tres`. Paths, collision and coins follow |
| An upgrade level | Append a `BuildingTier` (cost, texture, text) to the building's `tiers` |
| A run bonus | Add `StatModifier`s to a tier's `perks`; `Game` applies them at run start |
| A shop or other service | Script extending `BuildingPanel`, override `_build_services()`, set it as `panel_script` (see `CouncilPanel`) |
| A hero | `CharacterData` in the `roster` plus a HOME building with them as `keeper`; set `implemented` when playable |
| A map | `StageData` in `stages`; `implemented = false` shows it sealed |

**Story** — two flags in the save drive the opening: `town_visited` (the portal has opened)
and `met_hosi` (Jon has a name and the hose). `TownHub` plays `ArrivalScene` while the first is
unset; until the second is set Jon uses `CharacterData.unarmed_sheet`, the portal stays shut to him
and Hósi carries an arrow. `HosiEncounter` opens a `DialoguePanel` and acts out its cues, and saves
only at the end. Change what is said in `resources/dialogue/*.tres`; the format (lines, `*` cues,
`#` cards) is described in `dialogue_data.gd`. A new cue needs a branch in `HosiEncounter._act()`.
`Quests` lists every `QuestData`. On the quest's map `Game` places a `TruckWreck` at `QuestData.site`
(truck, sign, `DebrisPile`s while the quest is active). While it is active there is also a
`QuestTrail` (tyre tracks past `QuestData.clues`), and `QuestRun` plays the quest step by step: search,
dig, guardian, item. It moves the HUD objective and its `QuestMarker` arrow along and runs
`QuestData.ambushes` through `SpawnDirector.run_event()`. Site, clues, notes, ambushes and guardian are
all data; the tracks follow if they are moved, but the notes name directions, so check those
(`test_town.gd` does). Debris is not an enemy:
weapons aim through `Weapon.nearest_target()` and `ProjectileManager` passes player shots to
`TruckWreck.take_hit()`. New weapons should use the same helper.

## 6. Performance

The target is the browser build: single-threaded WebAssembly, where GDScript runs
two to three times slower than natively and every draw call is expensive.

| Technique | Where |
|---|---|
| One update loop per entity type instead of per-node scripts | `EnemyManager`, `ProjectileManager`, `PickupManager` |
| Hot per-enemy state in packed arrays parallel to `active` | `EnemyManager`; an `Enemy` object is only touched for writes and rare cases |
| Work only for those that need it | Timers run for recently hit enemies only; walk frames refresh every 4th frame; idle pickups are checked in rotation |
| Object pooling, prewarmed to the stage's enemy cap | `ObjectPool`; enemies, projectiles, pickups, stage props |
| Flat spatial grid (linked lists in packed arrays), rebuilt once per frame | `SpatialGrid` — hits, targeting, separation |
| No physics bodies/areas at all | Circle tests against the grid |
| Bounded neighbour checks for separation | 5 per enemy, same cell only |
| Hard caps | 600 enemies (per stage), 900 projectiles, 700 particles, 350 XP pickups (overflow merges), 70 damage numbers, 90 rings/puddles |
| Batched damage numbers | Hits within 0.18 s on one enemy merge into one number |
| Enemies batch into a few draw calls | `EnemyAtlas` packs sheets, flash silhouettes and shadow into one texture at load |

**Keeping draw calls low.** The renderer merges consecutive sprites only while they share a
texture and material. So: no per-enemy `material`, draw enemy art through the atlas, and
avoid `draw_arc`, `draw_circle` and `draw_colored_polygon` for anything numerous — each
call uploads a new mesh and is a draw call of its own.

**Measured** with `tests/bench` in the exported web build (headless Chromium, software
WebGL, evolved hose, effects near their caps). Milliseconds of main-thread time per frame;
60 fps allows 16.7:

| Enemies | Before | After | Draw calls before | After |
|---|---|---|---|---|
| 450 (stage cap then; now 600) | 17–18 | 6.7 | ~580 | ~60 |
| 1000 | 31–33 | 9–10 | ~1240 | ~67 |

Use these to compare builds, not as frame rates: they exclude the GPU's own time, and real
machines differ.

## 7. Testing

| Command | What it checks |
|---|---|
| `godot --headless --import` | Project imports and every script parses |
| `godot --headless --fixed-fps 60 res://tests/run_tests.tscn` | Unit/integration tests (Hosetown, first encounter, save slots, touch, stats, grid, pool, health, XP curve, offers, evolution, damage, shields, pierce, pickups, armor/death, stage data) |
| `godot --headless --fixed-fps 60 res://tests/sim_run.tscn -- --god` | A bot plays the full 10 minutes, kills the boss, reaches the victory screen. Hits do not kill but are counted: `hurt` in the log shows how hard each stretch is |
| `… sim_run.tscn -- --bot=idle --then-restart` | Defeat flow, then restart into a second run |
| `godot --headless --fixed-fps 60 res://tests/bench.tscn -- --effects` | Frame cost at 150, 450 and 1000 enemies (script only when headless) |
| `xvfb-run -a godot … res://tests/screenshot.tscn -- --scene=… --at=…` | Screenshots for visual review |

To benchmark the web build, export a scratch copy of the project with `tests/bench.tscn` as
the main scene, `tests/*` removed from the preset's `exclude_filter`, and
`"args":["--fixed-fps","60","--","--effects"]` in the exported `index.html`. Results are
printed to the browser console.

## 8. Risks and mitigations

| Risk | Mitigation |
|---|---|
| GDScript CPU cost with 500+ enemies and many weapons | Packed-array loop, flat grid and atlas batching keep 1000 enemies within a 60 fps budget in the browser benchmark; next steps if needed: run separation on alternate frames, or move the loop to a GDExtension |
| Balance cannot be verified by bots | Bots only prove completability; human playtests are a Phase 1 follow-up |
| Placeholder art sets the wrong expectations | All placeholders are generated and clearly labelled; specs in `ASSET_GUIDE.md` |
| Code-built UI is harder for non-programmers to restyle | Styles are centralised in `UiTheme`; screens can be migrated to `.tscn` when a UI artist joins |
| Canon drift for characters without visual reference | Silhouettes until reference art exists |
| Save format changes | Versioned JSON with default-merge on load |
