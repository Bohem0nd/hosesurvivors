# HOSE SURVIVORS — Roadmap

The order of the big pieces, and why. Tasks and their status are only in `TODO.md`; what has
shipped is in `CHANGELOG.md`.

| Milestone | The player gets | Main tasks |
|---|---|---|
| **1. Vertical slice** ✅ | One hero, one stage, one boss, and Hosetown to rebuild | v0.1.0 and since |
| **2. Foundations** | Materials to collect; otherwise mostly groundwork | FND, STO-01, SUG-01 if approved |
| **3. A reason to return** | Permanent upgrades, achievements that unlock things, a second hero, new weapons | MET-01, ACH-01 to 03, HER-01, WPN-02 to 04, WPN-08, AUD-01 |
| **4. Hosetown at work** | Production, crafting, trade, residents | TWN, CRF, MET-02, NPC, QST-01 |
| **5. Act 1** | Stages 2 and 3, the first part of the story, three more heroes | STG-02 and 03, STO-03, HER-02 to 04, ENM, PER-01 to 03 |
| **6. The whole Hoseverse** | Ten stages, every hero, every personal questline, the ending | The rest of STG, STO, HER, PER, QST |
| **7. Release** | Final art and music, options, accessibility, Windows build | ART, AUD, POL, HUM |

## Why this order

- **Foundations before content.** Quests, weapons and the portal were each built for one case. Ten stages
  and seven questlines on top of that would mean doing the work twice.
- **Progression before stages.** Ten stages need a reason to be replayed, and their rewards need somewhere to go.
- **One stage all the way before the next.** The Council Chambers sets the pattern and shows what a stage really
  costs. Only then build several at once.
- **Art and music follow each piece.** Milestone 7 makes them consistent; it does not start them.

## Dependencies

| Dependency | Needed for | State |
|---|---|---|
| Godot 4.6 stable | Everything | 4.6.3 in the web build |
| Godot Windows export templates | Windows builds | Not set up |
| Python 3 + Pillow | Regenerating placeholder assets only | Optional |
| Press Start 2P, Silkscreen (SIL OFL) | UI fonts | Bundled with licences |
| Canon reference art | The Memeweaver, The Shopkeeper | Needed from the owner |
