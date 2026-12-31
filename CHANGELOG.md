# Changelog

## [Unreleased]

### Added
- **A new beginning.** A new game opens with a cutscene: the dormant portal in Hosetown bursts
  open and throws out a man with no hose and no memory. An arrow marks Hósi Hjálparálfur, who
  gives him the hose, a name and the first quest. Cutscene and conversation can be skipped.
- Conversations with portraits, written as plain text in `resources/dialogue/`.
- **Quest: The Last Shopkeeper.** Beggo's tools are in a ruined red truck far out in the Dry
  Wastelands. Tyre tracks lead there, past three things that fell off it, each with a note; the
  wind has swept parts of the tracks away. An arrow only shows up for those who lose them. Hosing
  the debris off the truck sets off three ambushes, and then the debris itself gets up:
  **The Scrapheap**, a guardian that rains scrap and rams, has the tools. There is a sign to read
  beside the truck. Weapons aim at debris when no enemy is closer. Quests show in the quest log
  and the Hosetown HUD.
- **Five save slots**, with new, load, delete and save-as. An existing save moves into slot 1
  and, if it has any progress, skips the introduction. Settings are shared by all slots.
- Unarmed Jon Hose sprite sheet, portal awakening animation, Hósi's portrait.
- **Hosetown**, a walkable hub between runs. Spend Hose Coins to restore the Church of the
  Holy Hose, seven other workplaces and seven houses. Restoring a house brings that hero back
  to town, seats them on the Council of Hose and unlocks them. Combat is unchanged.
- A portal in the middle of town picks the hero and the map, replacing the character select
  screen; it remembers your last choice. Runs now return to Hosetown.
- Placeholder town art (`tools/gen_town.py`), and hub tests.
- **The Slayer** (kit built, not selectable yet): Break Shot ricocheting 8-balls, evolving into
  Inferno. In Hosetown he runs The Black Ball Forge.
- Two tougher enemies: **Corrupted Meme** (fast and erratic, from 4:00) and **Outlook Demon**
  (tanky packs that lunge, from 5:30), plus a "Meeting Request" encirclement at 7:00.
- Reinforcement waves from 3:00 onwards, and extra Corporate Bureaucrats in the last 100 seconds.
  The enemy cap is now 450 (was 350).
- Pixel-art portrait for Jon Hose on the character select screen.
- New Jon Hose sprite (48×48): 8-frame walk cycle, 4-frame idle, drawn holding his hose at
  17 aim angles. He turns towards the enemy he is hosing and steps backwards when retreating.
- The hose now runs to a water tank on Jon's back instead of trailing along the ground.
- Mobile and tablet support for the web build:
  - Floating virtual joystick (touch anywhere, drag to move) and an on-screen pause button.
  - The viewport adapts to the screen's shape (from 640×360 up to 864×480), so phones
    and tablets have no black bars. Desktop keeps integer pixel scaling.
  - HUD pinned to the screen edges; menus stay centred.
  - Bigger buttons and touch hints when playing by touch. On character select, a tap
    selects a hero and BEGIN HOSING starts the run.
  - Auto-pause when the app loses focus or the device is rotated to portrait, plus a
    "rotate your device" prompt.
  - FULLSCREEN button on the web title screen; mobile web-app meta tags; no page
    bounce, text selection or long-press menus.
- Touch tests (`tests/unit/test_touch.gd`) and a `--touch` flag for the screenshot tool.

- Stress benchmark (`tests/bench.tscn`) that times frames with up to 1000 enemies, also in the web build.

### Changed
- **Much smoother with big hordes**, above all in the browser: a frame with 450 enemies costs
  about 60% less, and 1000 enemies now cost less than 450 did before. Enemies share one
  texture so they draw in a few batches, the enemy loop and spatial grid use packed arrays,
  and rings, puddles and damage numbers no longer rebuild their geometry every frame.
  Combat rules are unchanged. An elite's health bar and shield no longer turn white when hit.
- **Second difficulty pass: more enemies, sooner.** The first eight minutes barely hurt a player
  who kept moving.
  - A quarter to a half more enemies for most of the run, and more still after 7:00. Dry Ones arrive in pairs
    from the start, Tumblehoses come at 0:45 (was 1:00), The Thirsty at 1:50 (was 2:30), Mirages at
    3:40 (was 4:00) and Silt Rams at 5:00 (was 5:30). Encirclement rings are over 20% bigger.
    The enemy cap is now 600 (was 450).
  - Late enemies have more health (x8.5 at 10:00, was x5.7) and contact damage grows 12% per
    minute (was 9%). The Great Drying has 18000 health (was 14000).
  - Later levels cost more XP, and enemies drop Kristall less often, so the larger horde does not
    simply feed the player.
  - Waves pause while 150 enemies are alive during the boss. The horde could grow to the full cap and shield the boss
    for minutes.
- **Difficulty pass:** a careful player could finish a run without being hit.
  - Enemies now speed up over the run (+3.5%/min), and late enemies have up to 36% more health.
    Contact damage grows slightly faster. Boss zones hit for 28 (was 22), novas for 18 (was 14).
  - The Hose of Judgment: 10 damage (was 13), pierce 7 (was 99), half the knockback, shorter
    torrents, longer recharge and less reach. The Holy Hose pushes less and gains less at level 7.
  - Pressure Builds caps at +30% (was +60%). Industrial Pressure +12% (was +20%), Mandatory
    Overtime +10% (was +15%), Inbox Zero -5% (was -8%), Hydration Nation +0.4 HP/s (was +0.6).
  - The Thirsty sprint at 2.25× (was 2.5×), so the new speed growth never lets them outrun Jon.
  - The 7:00 Meeting Request ring is 14 Outlook Demons (was 20), as each is now tougher.
  - The boss's arrival sweeps away normal enemies and thins the waves, so the fight is about the boss.

### Fixed
- Phones held upright could get stuck on the "rotate your device" screen, for example
  Samsung phones with auto-rotate switched off. Tapping it now asks the browser for
  fullscreen landscape (works on Android even with rotation locked) and otherwise lets
  you play letterboxed. Nearly square screens (an unfolded Galaxy Z Fold) are no longer
  treated as portrait.

## [0.1.0] — Phase 1: playable vertical slice

### Added
- Godot 4.6 project (GL Compatibility, 640×360 internal resolution, integer-scaled to 1080p).
- **Jon Hose** as a fully data-driven playable character with the *Pressure Builds* passive.
- **The Holy Hose**: target-seeking, sweeping bursts of piercing water with knockback,
  hit flash, splashes, puddles, batched damage numbers and a trailing hose.
  Eight levels, evolving into **The Hose of Judgment** (requires Industrial Pressure).
- Enemies: Dry One, Unregistered Hours, The Thirsty; elite Corporate Bureaucrat
  (regenerating shield, drops a Supply Crate); boss **The Great Drying**
  (telegraphed drought zones, dust nova, summons, enrage at 50%).
- Stage **The Dry Wastelands**: endless scrolling ground, deterministic props,
  a 10-minute wave/event timeline and time-based enemy scaling.
- XP droplets (three tiers), Hose Coins, Kristall heals, magnets, supply crates.
- Level-up screen with three weighted choices; 11 passive upgrades; evolution offers;
  consumable fallbacks when everything is maxed.
- HUD (XP, health, timer, kills, coins, build icons, passive status, boss bar,
  announcement banner with letterbox), pause menu, victory/defeat screens.
- Main menu and character select with the five future heroes shown as locked.
- Persistent save (`user://save.json`): Hose Coins and lifetime stats.
- Keyboard and gamepad input; audio hook system with generated placeholder SFX and music.
- Tests: 22 unit/integration tests, a headless bot that plays full runs, a
  defeat-and-restart check, and a screenshot tool.
- Docs: GAME_DESIGN, ARCHITECTURE, ROADMAP, TODO, ASSET_GUIDE.

### Notes
- All art and audio are generated placeholders (`tools/gen_art.py`, `tools/gen_audio.py`).
- Verified headless only; see TODO "Needs a human".
