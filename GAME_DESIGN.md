# HOSE SURVIVORS — Game Design

A humorous 2D bullet-heaven roguelite set in the Cinematic Universe of Jon Hose.
This document is the design reference; `ROADMAP.md` says what is built when, and
`TODO.md` tracks status. IDs such as `WPN-02` are tasks in `TODO.md`.

## 1. Pillars

1. **Hosing must feel incredible.** Every hit knocks back, flashes, splashes, pops
   a number and leaves the ground wet. The first weapon is the benchmark for all others.
2. **Absurd, played straight.** Superhero-trailer gravitas applied to timesheets,
   Outlook invites and hydration. The game never winks first.
3. **Readable chaos.** Hundreds of enemies, but the player, danger telegraphs and
   pickups are always legible.
4. **Fun without the lore.** In-jokes are seasoning; the loop stands on its own.

## 2. Premise

The Council of Hose has fractured. The Dry Memes are spreading. The Church of the
Holy Hose is under siege. An endless army is trying to bring about **the Great
Drying**. Jon Hose and his allies survive escalating waves, evolve their weapons,
defeat bosses and restore moisture to the Hoseverse.

## 3. Core loop

Walk Hosetown → enter the portal, pick a hero and a map → run (below) → bank Hose
Coins → restore a building → repeat.

A run: enter a stage → move (weapons fire automatically) → kill enemies →
collect XP droplets → level up → pick 1 of 3 upgrades → repeat while the stage
escalates → elites at set times → boss when the clock hits the stage duration →
kill the boss to win. Dying or winning banks **Hose Coins** for meta progression.

| Input | Action |
|---|---|
| WASD / arrows / left stick / d-pad | Move (8-directional, instant response) |
| ESC / P / Start | Pause |
| Mouse / arrows / stick + A | Menus |

## 4. Characters

Every character is a `CharacterData` resource: stats, sprite, starting weapon,
passive script and unlock rule. Only Jon Hose is playable for now. The Slayer's kit is
built but switched off (`implemented = false` in `the_slayer.tres`). The others
appear in the portal as locked silhouettes and live in Hosetown once their house is restored (§10).

| Hero | Title | HP | Speed | Starting weapon | Passive | Identity |
|---|---|---|---|---|---|---|
| **Jon Hose** | The Original | 100 | 90 | The Holy Hose | **Pressure Builds** — +1% damage & knockback per 20 s survived (cap +30%) | Area control, water |
| Ass Man | The Glute Guardian | 130 | 84 | Cheek Clap | Glute Force — periodic push-back shockwaves | Close-range AoE, knockback |
| The Crackler | The Electric Menace | 85 | 98 | Arc Discharge | Overcharged — successive hits extend chains | Chain lightning |
| Quakewalker | The Seismic Stride | 120 | 80 | Seismic Step | Heavy Footed — movement builds seismic energy | Movement-driven AoE |
| The Memeweaver | The Digital Sorcerer | 80 | 92 | Meme Barrage | Viral Spread — attacks may duplicate | Projectile multiplication |
| **The Slayer** | The Pool Slayer | 100 | 90 | Break Shot | **Bank Shot** — a rebound lets a ball hit the same target again | Ricochets, piercing 8-balls |
| The Shopkeeper | The Supplier | 100 | 88 | Discount Arsenal | Employee Discount — better prices, extra upgrade chances | Economy, randomness |

**Names:** The Shopkeeper is Beggo, owner of Beggo's Tax & Trade, but the game always calls
him The Shopkeeper.

**Canon appearances** (do not deviate): see `ASSET_GUIDE.md` §Characters. Where canon
gives no visual description (Memeweaver, Shopkeeper) the game shows a silhouette
rather than inventing one.

## 5. Weapons and evolutions

Weapons are `WeaponData` resources (damage, cooldown, projectile count, range, area,
knockback, duration, pierce, max level, per-level bonuses, evolution link) plus a
behavior script. An evolution is offered on level-up once the weapon is at max
level **and** the required passive is owned.

| Weapon | Pattern | Evolves into | Requires | Status |
|---|---|---|---|---|
| The Holy Hose | Sweeping bursts of piercing water droplets at the nearest enemy | **The Hose of Judgment** — sustained double torrent, deep pierce | Industrial Pressure | **Implemented** |
| Break Shot | Piercing 8-balls that rebound off the screen edges | **Inferno** — four fast, flaming 8-balls | – (max level only) | **Implemented** |
| Cheek Clap | Circular shockwave | Glute Force Trauma — concentric shockwaves | TBD | HER-02 |
| Arc Discharge | Chain lightning | The Crackening — lightning storms | TBD | HER-03 |
| Seismic Step | Quake every few steps | The Final Footstep — fissures | TBD | HER-04 |
| Meme Barrage | Homing memes | The Viral Apocalypse — multiplying memes (capped) | TBD | HER-05 |
| Outlook Overload | Meeting-invite projectiles | Mandatory Attendance — screen-wide calendar | Inbox Zero | WPN-02 |
| Teams Notification | Interrupting pings | The Meeting That Never Ends — persistent zone | Mandatory Overtime | WPN-03 |
| Kristall Overdose | Rapid carbonated shots | 767 Cans Later — can storm | Hydration Nation | WPN-04 |

### The Holy Hose (levels)

| Lv | Bonus |
|---|---|
| 1 | 4.5 dmg/droplet, 26 droplets/s, 0.5 s burst, 0.9 s recharge, pierce 1, range 150 |
| 2 | +2 damage |
| 3 | +1 jet |
| 4 | +40% burst length, +15% reach |
| 5 | +1 pierce, +2 damage |
| 6 | 20% faster recharge |
| 7 | +2 damage, +20% knockback |
| 8 | +1 jet |
| EVO | Hose of Judgment: 2 jets, 10 dmg, pierce 7, 1.5 s torrents |

## 6. Upgrades

Level-up offers three weighted, distinct choices. Maxed or invalid options never
appear; when nothing is left, consumables (Coffee Break, Petty Cash) fill in.
Limits: 6 weapons, 6 passives. Rarity tiers are modelled in data but unused so far.

| Passive | Effect per level | Max |
|---|---|---|
| Industrial Pressure | +12% water damage | 5 |
| Mandatory Overtime | +10% attack speed | 5 |
| Administrative Immunity | +10% damage resistance | 5 |
| Inbox Zero | −5% cooldowns | 5 |
| Hydration Nation | +0.4 HP/s | 5 |
| Council Approval | +1 projectile | 2 |
| Unpaid Overtime | +15% XP | 5 |
| The Hose Must Flow | +15% area and reach | 5 |
| Sprint Planning | +10% move speed | 5 |
| Protein Shake | +20 max HP | 5 |
| Magnetic Personality | +30% pickup radius | 5 |

Stat formula: `(base + flat) × (1 + Σpercent) × Πmult`.

## 7. Enemies

| Enemy | Tier | Behavior | Notes | Status |
|---|---|---|---|---|
| Dry One | Normal | Chase | The baseline husk | **Implemented** |
| Tumblehose | Normal | Weaving chase, arrives in clusters | Fast, fragile knots of garden hose | **Implemented** |
| The Thirsty | Normal | Chase, sprints when close | Punishes standing still | **Implemented** |
| Mirage | Normal | Fast, erratic weave | A wavering blue double of Jon | **Implemented** |
| Silt Ram | Normal | Tough, arrives in packs, lunges when close | Shrugs off most knockback | **Implemented** |
| Wellkeeper | Elite | Chase + regenerating shield | Drops a Supply Crate (free upgrade) | **Implemented** |
| The Scrapheap | Elite | Scrap rain (danger circles), telegraphed ram; faster below 50% | Guards Beggo's tools, quest only | **Implemented** |
| The Great Drying | Boss | Drought zones, dust nova, summons; enrages at 50% | Final boss of the Wastelands | **Implemented** |
| Meeting Invites | Normal | Swarm | | ENM-06 |
| SNORRI.EXE, The Chairman | Boss | Digital barrages / paperwork summons | | STG-03, STG-02 |

Boss attacks are always telegraphed: ground circles fill before detonating, and the
boss strobes white before a nova.

## 8. Stage: The Dry Wastelands (10:00)

Cracked earth, dead bushes, broken pipes, rusted barrels and ruined Council of Hose
monuments on an endless scrolling plain.

| Time | Event |
|---|---|
| 0:00 | Dry Ones trickle in, ramping all run |
| 0:45 | Tumblehose clusters begin |
| 1:50 | The Thirsty join |
| 3:00 | First Wellkeeper and Dry One reinforcements |
| 3:40 | Mirages join |
| 4:00 | More Tumblehoses and Thirsty |
| 5:00 | **A Bad Knot** — encirclement by Tumblehoses. Silt Ram packs begin |
| 6:00 | Another Wellkeeper |
| 7:00 | **Stampede** — encirclement by Silt Rams |
| 8:00 | **The Twin Wells** — two elites, and extra Wellkeepers walk in until the boss arrives |
| 9:00 | **Last Call** — encirclement by The Thirsty |
| 10:00 | Boss: **The Great Drying**. Normal enemies are swept away, then return at under a sixth of the rate, and stop while 150 are alive. Kill it to win. |

Enemy health is `1 + 0.3m + 0.045m²` times base after `m` minutes (×8.5 at 10:00), damage
grows +12%/min and speed +3.5%/min. Population cap: 600. Level `n + 1` costs
`5 + 5(n − 1) + 0.85(n − 1)²` XP.

**Density feeds the player.** Every extra enemy is also extra XP, healing and coins, so a
bigger horde alone makes the late game *easier*. Change spawn rates together with the XP
curve and late enemy health, and compare damage taken per minute (`sim_run -- --god`).

**Fairness rule:** no normal enemy may outrun an unupgraded Jon in a straight line. One that
does latches on and hits until he dies. Threat comes from being hemmed in.

Future stages: The Council Chambers, Microsoft Teams Meeting Hell, The Church of
the Holy Hose, Hólmsheiði Prison, Stockholm+ Hotel, The HoseZone Layer, The Final Drying.

## 9. Pickups

| Pickup | Effect |
|---|---|
| XP droplet (blue / green / gold) | 1 / 4+ / 20+ XP |
| Hose Coin | Persistent currency |
| Kristall can | Heal 25 |
| Magnet | Vacuum all XP and coins |
| Supply Crate | Free 3-choice upgrade (elite drop) |

## 10. Hosetown and meta progression

**Hosetown** is the hub between runs and the frame for all meta progression. On the
first visit everything is a ruin except the portal in the middle. Hose Coins earned in
runs pay for restorations; a winning run earns roughly 500. Progress is kept in one of
five save slots.

**Opening:** the portal has been dormant for ages when it bursts open and throws out a man
without a hose, a name or a memory. Hósi Hjálparálfur, caretaker of Hosetown, gives him all he
has: the hose, the name Jon Hose, and a first quest, **The Last Shopkeeper**: recover Beggo's
tools from the Dry Wastelands.

1. **Search.** The truck is about a minute's walk away by the tracks, which start on the first
   screen. They wind past a spare tyre, lost stock and the driver's door. Each has a note, and the
   objective then names the direction of the next stop. About a quarter of every leg is swept away
   by the wind. No arrow leads ahead; one only points back to the tracks once they are far out of sight.
2. **Dig.** 14 heaps, as tough as the enemies are at that moment (their health scaling when the
   truck is found). Every quarter cleared sets off an ambush: Tumblehoses, Dry Ones, The Thirsty.
   Expect one to two minutes.
3. **The Scrapheap.** The cleared debris pulls itself together. The truck gives up a Kristall can
   first. Beating it frees the tools.

The site is the same every time, so a second try can go straight there. Dying before picking the
tools up buries the truck again; once the quest is done it stays dug out and the tracks are gone.

- **Houses** (7): restoring one brings its hero back to town, fills their seat on the
  **Council of Hose** and unlocks them as a playable hero (once their kit is built).
- **Workplaces** (8): each is run by a hero and needs that hero's house first.
- All seven seats filled = the Council is restored.

| Building | Keeper | Cost | Needs |
|---|---|---|---|
| Jon's House | Jon Hose | 25 | – |
| The Church of the Holy Hose (Council seats) | Jon Hose | 75 | Jon's House |
| Hose Farms | Jon Hose | 100 | Church |
| Other six houses | their hero | 150–300 | Church |
| Glute Force Academy | Ass Man | 200 | their house |
| CrackleGrid | The Crackler | 200 | their house |
| Groundbreakers Inc. | Quakewalker | 250 | their house |
| The Meme Foundry | The Memeweaver | 250 | their house |
| Beggo's Tax & Trade | The Shopkeeper | 300 | their house |
| The Black Ball Forge | The Slayer | 400 | their house |

Restoring the town does **not** change combat yet. Each restoration tier can carry stat
perks, and each building can have its own services panel; both are empty for now except
for the Church, which shows the Council. Costs are a first guess, not playtested.

## 11. Presentation

640×360 internal resolution, integer-scaled to 1920×1080. Navy + brass UI with
water-blue accents; Press Start 2P for titles, Silkscreen for body. Boss arrivals
get letterbox bars and a warning banner. Audio is all hook-driven
(`AudioManager.play(&"id")`); see `ASSET_GUIDE.md`.

## 12. Open design questions

- Elite/boss roster per stage and whether stages have unique modifiers.
- Evolution requirements for the non-Hose weapons.
- Whether The Shopkeeper introduces a mid-run shop or works through crates only.
- What each restored workplace offers (shop, training, crafting, …) and whether any of it affects runs.
- Final look of The Memeweaver and The Shopkeeper (needs canon reference).
