# TODO

The one list of work for Hose Survivors, for people and LLMs alike. How to pick up a task,
test it and hand it in is in `AGENTS.md`. The order of the big pieces is in `ROADMAP.md`.

**Status:** `[ ]` open · `[~]` someone is on it (branch named) · `[x]` done
**Size:** S = one short session · M = one full session · L = split it into smaller tasks first
**Needs:** tasks or decisions that must be finished first. No "Needs" means it can start now.

| Area | IDs | Area | IDs |
|---|---|---|---|
| Foundations | `FND` | Hosetown buildings, production | `TWN` |
| Meta progression | `MET` | Hosetown residents | `NPC` |
| Achievements and unlocks | `ACH` | Main storyline | `STO` |
| Heroes | `HER` | Quests | `QST` |
| Personal questlines | `PER` | Art | `ART` |
| Stages and bosses | `STG` | Music and sound | `AUD` |
| Enemies | `ENM` | Combat feel, menus, release | `POL` |
| Weapons and power-ups | `WPN` | Suggestions, not approved yet | `SUG` |
| Materials and crafting | `CRF` | Needs a human | `HUM` |

**Good first picks, safe to run side by side:** FND-01, FND-04, FND-06, FND-09, STO-01, AUD-01.

---

## Decisions for the owner

Where there is a default, agents build that until the owner changes this table. Where there is
none, the tasks that need it wait.

| ID | Question | Default |
|---|---|---|
| D1 | The main story: who killed the Council and why, who Jon really is, how it ends | None. STO-01 drafts it for approval |
| D2 | Names and themes for stages 9 and 10 (eight are named, see STG) | None. STO-01 may propose them |
| D3 | What The Memeweaver and The Shopkeeper look like | None. Silhouettes until reference art arrives |
| D4 | Which materials exist | **Scrap** (common, any enemy), **Brass** (elites), and one signature material per stage |
| D5 | What each workplace does | The table under TWN |
| D6 | How strong permanent upgrades may get | Everything together at most +25% damage and +25% survivability. A new save must still be able to win stage 1 |
| D7 | Leaving a run from the pause menu currently loses its coins | Bank coins and materials; count it as a run, not a win |
| D8 | Can heroes be offered each other's starting weapons? | No. Starting weapons stay with their hero, everyone shares the rest |
| D9 | How stages open | Beating a stage's boss opens the next one |
| D10 | What makes production tick | Finished runs, not the clock, with a storage limit |

---

## FND: Foundations

These open up most of the list. Content built before them would have to be redone.

- [ ] **FND-01 · Run the tests on every pull request** (S)
  Today nothing checks a branch before it is merged. Add a workflow that runs the unit tests and both
  `sim_run` checks from `AGENTS.md`, sharing the Godot cache with `deploy-web.yml`.
  *Done when* a pull request with a failing test shows a red check.
- [ ] **FND-02 · Land the sound fix waiting on `claude/inspiring-newton-5jc4qx`** (S)
  Finished but never merged: sounds no longer cut each other off, and The Slayer's weapons get
  sounds. It conflicts with `main` in `tools/gen_audio.py`.
  *Done when* it is on `main` and that branch's tests pass.
- [ ] **FND-03 · Test any stage and any hero** (S)
  `sim_run` takes `--hero` but always plays the Dry Wastelands. Add `--stage=<id>` there and in
  `screenshot.gd`. Make the stage tests in `test_gameplay.gd` loop over every implemented stage and hero.
  *Known failure to fix here:* at 10:00 The Thirsty sprint at 88.1 (29 × 2.25 × 1.35), faster than
  Quakewalker (80), Ass Man (84) and The Shopkeeper (88), which breaks the fairness rule in `GAME_DESIGN.md` §8.
- [ ] **FND-04 · Materials: drop, carry, bank** (M)
  A `MaterialData` resource, a pickup kind with drop chances on `EnemyData`, a per-run count in
  `RunState`, a `materials` dictionary in the save, and rows in the HUD, end screen and town HUD.
  Apply D7 to coins and materials. Start with Scrap and Brass (D4).
  *Done when* materials from a run are still there after a reload, and `bench` has not slowed down.
- [ ] **FND-05 · Lifetime counters** (S)
  The save only knows totals. Count kills per enemy, wins and best time per hero and per stage,
  bosses beaten and weapons evolved, in one small API. Achievements, quests and unlocks read from it.
- [ ] **FND-06 · Quests of any kind** (L)
  `QuestData` describes exactly one kind of quest: dig up a truck. `Quests.set_on()` and `on_stage()`
  return the first match, so a map can only ever hold one. Split into:
  a) steps as data (reach, kill, collect, survive, talk, build, defeat boss), with the truck as one type;
  b) prerequisites, quest giver, rewards (coins, materials, unlocks), several quests at once;
  c) a quest log that scrolls and tracks a chosen quest.
  *Done when* The Last Shopkeeper plays exactly as before and a second quest exists purely as data.
- [ ] **FND-07 · Conversations with anyone** (M)
  Portraits are hard-coded in `DialoguePanel.SPEAKERS` and stage cues in `HosiEncounter._act()`. Make
  speakers data, share the common cues (walk, face, give item), and choose which conversation a
  resident has from story state.
  *Done when* a new conversation needs only a `.tres`, and the first encounter is unchanged.
- [ ] **FND-08 · Room for ten stages in the portal** (M)
  The stage row in `PortalPanel` fits three cards before it runs into the info panel. Support ten with
  mouse, keyboard, gamepad and touch. Lock and open stages by D9, and show what opens a locked one.
- [ ] **FND-09 · Building blocks for weapons** (M)
  Reusable behaviours next to `HoseWeapon`: aimed projectile, homing, orbit, aura/shockwave, chain and
  ground zone. All aim through `Weapon.nearest_target()`, so they also clear quest debris.
  *Done when* each has a test and a new weapon of that type needs only a `.tres`.
- [ ] **FND-10 · Status effects on enemies** (M)
  Soaked, slowed, stunned and burning, held in `EnemyManager`'s packed arrays, not per-enemy nodes.
  Bosses resist stuns. *Done when* `bench` at 1000 enemies stays inside its budget.

## MET: Meta progression

- [ ] **MET-01 · Permanent upgrades at the Church** (M) · Needs D5, D6
  "Blessings" with levels, bought with Hose Coins and applied at run start like `Town.perks()`.
  Refundable for free. Restoring the whole town costs 3050 coins and a win pays about 400 to 500, so coins need this sink.
- [ ] **MET-02 · Buildings with more than one tier** (M) · Needs FND-04
  Tiers 2 and 3 for workplaces, paid in coins and materials (`BuildingTier` only knows coins). Each improves the building's service.
- [ ] **MET-03 · Hero mastery** (M) · Needs FND-05, HER-01
  Each hero levels up from being played. Small rewards at set levels, within D6.
- [ ] **MET-04 · Balance the whole economy** (M) · Needs MET-01, MET-02, CRF-01
  Write down income per run against every price. Add a test that nothing is unaffordable or free.

## ACH: Achievements and unlocks

- [ ] **ACH-01 · Achievement system** (M) · Needs FND-05
  `AchievementData` (condition on a counter, reward, hidden or not), a pop-up that does not cover the
  action, and a list with progress in the town menu.
- [ ] **ACH-02 · Unlock weapons and power-ups** (S) · Needs ACH-01
  `UpgradeSystem.build_candidates()` leaves out locked entries. Locked ones appear in the achievement
  list with how to get them. The starting pool must still fill every level-up.
- [ ] **ACH-03 · The first 30 achievements** (M) · Needs ACH-02
  A mix of first steps, skill, collection and jokes. At least 10 unlock a weapon or power-up.
- [ ] **ACH-04 · Achievements for each new hero and stage** (S, repeats) · Needs ACH-03

## HER: More playable heroes

Stats, titles and passives are in `GAME_DESIGN.md` §4. **Every hero is done when:** starting weapon with 8
levels and an evolution, passive, sprite sheet and portrait, `implemented = true`, `sim_run --hero=<id>`
finishes a run, and tests cover weapon and passive.

- [ ] **HER-01 · The Slayer** (S) · Needs D8
  The weapon, evolution and sprites exist. Set `implemented = true`, check balance against Jon, and
  decide whether his house should unlock him (he is currently `unlocked_by_default`).
- [ ] **HER-02 · Ass Man** (M) · Needs FND-03, FND-09 · Cheek Clap, evolves into Glute Force Trauma
- [ ] **HER-03 · The Crackler** (M) · Needs FND-09 · Arc Discharge, evolves into The Crackening
- [ ] **HER-04 · Quakewalker** (M) · Needs FND-03, FND-09 · Seismic Step, evolves into The Final Footstep
- [ ] **HER-05 · The Memeweaver** (M) · Needs FND-09, D3 · Meme Barrage, evolves into The Viral Apocalypse (hard cap on copies)
- [ ] **HER-06 · The Shopkeeper** (M) · Needs FND-03, FND-09, D3 · Discount Arsenal; its evolution still has to be designed

## PER: Personal questlines

One per hero, three or four quests, ending in a permanent **capstone** power for that hero only.
The capstones below are proposals.

- [ ] **PER-01 · Capstone system** (M) · Needs FND-06
  Earned in the save, switched on at run start, visible in the portal and on the HUD.
- [ ] **PER-02 · Jon Hose** (M) · Needs PER-01, STO-01 · *Proposal:* at full Pressure, burst into a screen-wide wave, then build again
- [ ] **PER-03 · The Slayer** (M) · Needs PER-01, HER-01 · *Proposal:* every eighth ball is the Black Ball, which finishes off weakened enemies
- [ ] **PER-04 · Ass Man** (M) · Needs PER-01, HER-02 · *Proposal:* shockwaves bounce back enemy projectiles
- [ ] **PER-05 · The Crackler** (M) · Needs PER-01, HER-03 · *Proposal:* soaked enemies conduct, so chains no longer weaken
- [ ] **PER-06 · Quakewalker** (M) · Needs PER-01, HER-04 · *Proposal:* long walks tear open a fissure along the path
- [ ] **PER-07 · The Memeweaver** (M) · Needs PER-01, HER-05 · *Proposal:* killed enemies sometimes fight for you for a few seconds
- [ ] **PER-08 · The Shopkeeper** (M) · Needs PER-01, HER-06 · *Proposal:* a travelling shop appears once per run

## STG: Ten stages

**Every stage is done when:** its own ground and props, 4 or more normal enemies, an elite, a boss with telegraphed
attacks, a full timeline, music, a signature material, `sim_run --god --stage=<id>` ends in victory, and
screenshots were looked at. Each needs FND-03 and FND-08. Split each one: enemies, boss, map, tuning.

- [x] **STG-01 · The Dry Wastelands** · Boss: The Great Drying
- [ ] **STG-02 · The Council Chambers** (L) · Boss: The Chairman, summons paperwork
  Unused and ready: `bureaucrat.tres` (elite) and `unregistered_hours.tres`.
- [ ] **STG-03 · Microsoft Teams Meeting Hell** (L) · Boss: SNORRI.EXE, digital barrages
  Unused and ready: `outlook_demon.tres` and `corrupted_meme.tres`. See also POL-08 about the name.
- [ ] **STG-04 · The Church of the Holy Hose** (L) · Boss to be designed
- [ ] **STG-05 · Hólmsheiði Prison** (L) · Boss to be designed
- [ ] **STG-06 · Stockholm+ Hotel** (L) · Boss to be designed
- [ ] **STG-07 · The HoseZone Layer** (L) · Boss to be designed
- [ ] **STG-08 · To be named** (L) · Needs D2
- [ ] **STG-09 · To be named** (L) · Needs D2
- [ ] **STG-10 · The Final Drying** (L) · Needs STO-01, last of all · The story's final boss
- [ ] **STG-11 · One twist per stage** (M) · Needs STG-02
  A rule that changes how you move, such as narrow halls, flooding or doors. As data on `StageData`.

## ENM: More enemy types

Themed enemies come with their stage. These add new *behaviours* that any stage can use.
All follow the fairness rule and stay cheap at 600 enemies.

- [ ] **ENM-01 · Shooter** (S) · keeps its distance, slow visible shots, few at a time
- [ ] **ENM-02 · Splitter** (S) · breaks into smaller ones; respects the enemy cap
- [ ] **ENM-03 · Supporter** (M) · heals or shields others, so it is worth hunting down
- [ ] **ENM-04 · Exploder** (S) · telegraphs, then bursts, hurting enemies too
- [ ] **ENM-05 · Burrower** (M) · disappears and comes up under a warning circle
- [ ] **ENM-06 · Meeting Invites** (S) · a swarm that multiplies if ignored
- [ ] **ENM-07 · Elite traits** (M) · random modifiers for elites (fast, shielded, splitting), shown by colour and name

## WPN: More weapons and power-ups

**Every weapon is done when:** 8 levels, an evolution with its required passive, icon, sound, in
`upgrade_pool.tres`, a test, and compared with the Holy Hose in `sim_run`.

- [ ] **WPN-01 · Apply D8 to the pool** (S) · Needs D8, WPN-02
  Only the Holy Hose is in the pool today, so other heroes can be offered it. Take it out once there are weapons to replace it.
- [ ] **WPN-02 · Outlook Overload** (M) · Needs FND-09 · evolves into Mandatory Attendance with Inbox Zero
- [ ] **WPN-03 · Teams Notification** (M) · Needs FND-09, FND-10 · evolves into The Meeting That Never Ends with Mandatory Overtime
- [ ] **WPN-04 · Kristall Overdose** (M) · Needs FND-09 · evolves into 767 Cans Later with Hydration Nation
- [ ] **WPN-05 · Six more shared weapons** (L) · Needs WPN-02
  Propose a table first: one each for orbit, trail, trap, summon, beam and boomerang. Several unlock through ACH.
- [ ] **WPN-06 · Evolutions for hero weapons** (S) · Choose the required passives marked TBD in `GAME_DESIGN.md` §5
- [ ] **WPN-07 · Passives that do something** (M) · Needs FND-10
  Eight or more that react: on kill, on hit, on low health, on pickup. Current ones only change stats.
- [ ] **WPN-08 · Rarity, reroll, banish, skip** (M)
  `UpgradeData.rarity` exists but is unused. Limited charges per run, more through Hosetown (TWN-07).

## CRF: Materials and weapon crafting

- [ ] **CRF-01 · Weapon crafting at The Black Ball Forge** (L) · Needs FND-04, FND-05
  Recipes as data: materials and coins in, a permanent weapon variant or part out. Each part has a gain and
  a cost, such as more reach for slower fire, so crafting is a choice and not only more power. One part per weapon.
- [ ] **CRF-02 · Choose your gear in the portal** (M) · Needs CRF-01, FND-08
- [ ] **CRF-03 · Recipes for every weapon** (M, repeats) · Needs CRF-01 · Two or three parts each, some unlocked by quests or achievements
- [ ] **CRF-04 · Signature materials** (S, repeats) · Needs FND-04 · One per stage, used by recipes, so old stages stay worth visiting
- [ ] **CRF-05 · Things to gather on the map** (M) · Needs FND-04
  Wrecks, pipes and barrels to hose down for materials, off the safe path. Reuse `DebrisPile`.

## TWN: Hosetown buildings and production

Services are panels extending `BuildingPanel`; `CouncilPanel` is the example. Default roles (D5):

| Workplace | Service |
|---|---|
| Church of the Holy Hose | Council seats (done), blessings (MET-01) |
| Hose Farms | Grows materials and Holy Water |
| Beggo's Tax & Trade | Trades materials, sells supplies for the next run |
| The Black Ball Forge | Weapon crafting (CRF-01) |
| CrackleGrid | Power that speeds up all production |
| Groundbreakers Inc. | Digs up Scrap and Brass, raises storage |
| The Meme Foundry | Reroll, banish and skip charges |
| Glute Force Academy | Hero mastery (MET-03) |

- [ ] **TWN-01 · Production** (M) · Needs FND-04, D10
  Recipes with input, output, runs needed and storage, saved per building, collected on return. Rules in `Town`, no visuals there.
- [ ] **TWN-02 · Hose Farms** (S) · Needs TWN-01 · the first producer
- [ ] **TWN-03 · Groundbreakers Inc.** (S) · Needs TWN-01
- [ ] **TWN-04 · CrackleGrid** (S) · Needs TWN-01
- [ ] **TWN-05 · Beggo's Tax & Trade** (M) · Needs FND-04
- [ ] **TWN-06 · Supplies** (M) · Needs TWN-05 · one-run items made or bought in town, chosen in the portal
- [ ] **TWN-07 · The Meme Foundry** (S) · Needs WPN-08
- [ ] **TWN-08 · Glute Force Academy** (S) · Needs MET-03
- [ ] **TWN-09 · The town looks alive** (M) · Needs TWN-02 · smoke, water and workers when a building produces

## NPC: More Hosetown residents

- [ ] **NPC-01 · Residents who are not heroes** (M) · Needs FND-07
  `TownNpc` only takes a `CharacterData`. Add `NpcData`: look, portrait, lines, where they stand, what makes them move in.
- [ ] **NPC-02 · The first five residents** (M) · Needs NPC-01 · Propose names and jobs to the owner first. Guðmundur the rock is a natural candidate
- [ ] **NPC-03 · Lines that react** (S) · Needs NPC-01, FND-05 · to the last run, bosses beaten and buildings restored
- [ ] **NPC-04 · Residents walk around** (S) · Needs NPC-01

## STO: Main storyline

What the game already says: the Council was hunted down one by one, nobody knows by whom; Hósi half
recognises Jon; Beggo died in the Wastelands; "death is a rather complicated matter in Hosetown".

- [ ] **STO-01 · Story outline** (M) · For D1 and D2
  Write `STORY.md`: the answer to each open thread, one chapter per stage, what each boss has to do with it,
  how fallen Council members return, the ending. Offer two or three directions. *Done when* the owner has picked one.
- [ ] **STO-02 · Chapters in the save** (S) · Needs STO-01, FND-06 · replaces one-off flags for new story beats
- [ ] **STO-03 · Act 1, stages 1 to 3** (L) · Needs STO-02, FND-07
- [ ] **STO-04 · Act 2, stages 4 to 7** (L) · Needs STO-03
- [ ] **STO-05 · Act 3 and the ending** (L) · Needs STO-04, STG-10
- [ ] **STO-06 · Replay scenes from the quest book** (S) · Needs STO-03

## QST: More quests

- [ ] **QST-01 · Bring the tools home** (S) · Needs FND-07
  Finishing The Last Shopkeeper is silent today. Hósi should react, and it should lead to Beggo's return.
- [ ] **QST-02 · One side quest per stage** (M, repeats) · Needs FND-06
- [ ] **QST-03 · Residents' requests** (M) · Needs FND-06, NPC-02 · small, repeatable, paid in materials
- [ ] **QST-04 · Secrets on the maps** (M) · Needs FND-06 · not in the log until found

## ART: Refine artwork

Specs are in `ASSET_GUIDE.md`. Always look at screenshots at 1×.

- [ ] **ART-01 · List what is still placeholder** (S) · A table in `ASSET_GUIDE.md`, worst first
- [ ] **ART-02 · Weapon and upgrade icons as one set** (M)
- [ ] **ART-03 · Four-frame walks and a hurt frame for enemies** (M)
- [ ] **ART-04 · Hosetown buildings, final** (L)
- [ ] **ART-05 · Portraits for all speakers** (M) · Needs D3 for two of them
- [ ] **ART-06 · Hits and deaths** (M) · per damage type: water, electric, impact, fire
- [ ] **ART-07 · Title screen and app icon** (S)

## AUD: Music and sound

There is one track in the whole game, `wasteland_loop.wav`, used in runs and in town.

- [ ] **AUD-01 · Hosetown theme** (S) · calm, nocturnal; set in `hosetown.tres`
- [ ] **AUD-02 · Boss music and crossfades** (M) · `AudioManager.play_music()` cuts hard today; add a boss track to `StageData`
- [ ] **AUD-03 · A track per stage** (S, repeats) · comes with each STG
- [ ] **AUD-04 · Music that grows with the horde** (M) · Needs AUD-02
- [ ] **AUD-05 · Smaller music files** (S) · OGG instead of WAV, or ten tracks will slow down the web build

## POL: Combat feel, menus, release

- [ ] **POL-01 · Options menu** (S) · master, music, screen shake, damage numbers, fullscreen. The settings already exist in the save
- [ ] **POL-02 · Hit-stop and critical hits** (S)
- [ ] **POL-03 · Boss stays visible in a dense horde** (S)
- [ ] **POL-04 · Stage props have no collision and can hide small pickups** (S)
- [ ] **POL-05 · Rebinding and gamepad button symbols** (M) · Needs POL-01
- [ ] **POL-06 · Accessibility** (M) · Needs POL-01 · text size, colour-blind check, reduced flashing
- [ ] **POL-07 · Windows build** (S) · export preset, then an installer or Steam package later
- [ ] **POL-08 · Real product names** (S) · Teams, Outlook and Kristall are other companies' names. Owner to decide before any paid release
- [ ] **POL-09 · Godot reports leaked objects and resources on exit** (S) · cosmetic

## SUG: Suggestions, not approved yet

Do not start these until the owner moves them into an area above.

- [ ] **SUG-01 · Export and import saves** (S) · **Recommended, before long-term progress arrives.** Browser saves vanish with the site data and cannot move between devices
- [ ] **SUG-02 · Drought levels** (M) · harder versions of beaten stages for better rewards. Keeps ten stages worth replaying
- [ ] **SUG-03 · The Hoseverse Archive** (M) · enemies, weapons and evolutions met so far, with jokes. Also teaches evolution recipes
- [ ] **SUG-04 · Endless mode** (S) · carry on after the boss
- [ ] **SUG-05 · Daily run** (M) · same hero, stage and offers for everyone that day
- [ ] **SUG-06 · Weapon pairs** (M) · two maxed weapons combine, such as water and electricity
- [ ] **SUG-07 · Damage per weapon on the end screen** (S) · helps players, and balancing even more
- [ ] **SUG-08 · Icelandic translation** (M) · cheaper to prepare now than after all the story text exists

## HUM: Needs a human

- [ ] **HUM-01** · Play on Windows at 1080p: movement, hose, readability
- [ ] **HUM-02** · Is the difficulty fun? Bots only show that a run can be won and lost
- [ ] **HUM-03** · Listen to the sound mix on real speakers
- [ ] **HUM-04** · Gamepad on real hardware
- [ ] **HUM-05** · A real phone and tablet (only emulated so far)
- [ ] **HUM-06** · Frame times on a real graphics card with 450 or more enemies (`tests/bench.tscn`)
- [ ] **HUM-07** · Restoration costs in Hosetown
