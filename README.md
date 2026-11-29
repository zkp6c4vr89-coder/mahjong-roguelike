<p align="center">
  <img src="docs/screenshots/cover.jpg" alt="Mahjong Roguelike cover art" width="720">
</p>

<h1 align="center">Mahjong Roguelike</h1>

<p align="center">
  A score-building roguelike where you play real Mahjong hands.<br>
  Built in 48 hours for the <b>Xsolla Game Jam (28–29 Nov 2026)</b>.
</p>

<p align="center">
  <a href="https://www.gamepix.com/jams/xsolla-game-jam-28-nov/play/L9GOJ5"><b>▶ Play it in your browser on GamePix</b></a>
  &nbsp;·&nbsp; Desktop and mobile &nbsp;·&nbsp; No install
</p>

<p align="center">
  <img alt="Godot 4.7" src="https://img.shields.io/badge/Godot-4.7-478cbf?logo=godotengine&logoColor=white">
  <img alt="Platform: Web" src="https://img.shields.io/badge/platform-web%20%7C%20mobile-2ea44f">
  <img alt="Licence: MIT" src="https://img.shields.io/badge/code-MIT-blue">
</p>

---

## What it is

You build Mahjong hands (Pairs, Runs, Triplets and Full Houses) and score them as **Chips × Mult**. Then you spend your
winnings on Charms, Scrolls and Fortunes that bend the rules in your favour. If your hand falls short of the table's
target, the run ends.

You don't need to know Mahjong. As you select tiles, the live evaluator finds, names and scores the best hand in them,
so you learn the patterns by playing.

<p align="center">
  <img src="docs/screenshots/play.jpg" alt="Main table: selecting tiles, with the live hand evaluator naming the best hand" width="49%">
  <img src="docs/screenshots/scoring.jpg" alt="Scoring a hand: chips and mult slam together into points" width="49%">
</p>

## How a run works

- **8 antes, 3 tables each:** a Small table, a Big table and a Boss table. Beat each table's target score within 4 played hands.
- **5 Boss Tables**, each with its own rule twist.
- **The shop** sells Charms (passive effects), Scrolls (pattern upgrades), Fortunes (one-off effects) and Booster Packs.
- **Spirit Reels** is a slot-machine bonus spin that can pay out coins or extra discards.

<p align="center">
  <img src="docs/screenshots/table-select.jpg" alt="Choosing between Small, Big and Boss tables" width="49%">
  <img src="docs/screenshots/shop.jpg" alt="The shop with charms, scrolls and booster packs" width="49%">
</p>
<p align="center">
  <img src="docs/screenshots/charm-pack.jpg" alt="Opening a Charm Pack" width="49%">
  <img src="docs/screenshots/spirit-reels.jpg" alt="Spirit Reels slot-machine spin" width="49%">
</p>

## The design problem: Mahjong odds aren't poker odds

Poker-style score builders feel generous because an 8-card poker hand has an **89%** chance of holding a pair.
An 8-tile hand from a full 136-tile Mahjong wall has only **49%**, so hands brick constantly.

We tested this with hundreds of Monte Carlo runs and landed on an **84-tile curated wall** (2 suits plus dragons) and a
**10-tile hand**. That brings the pair rate back up to **87%**, and the game feels as generous as the genre should.

| Setup | Chance of a pair |
|---|---|
| Poker, 8-card hand | 89% |
| Full 136-tile Mahjong wall, 8-tile hand | 49% |
| **This game: 84-tile wall, 10-tile hand** | **87%** |

## Game feel

- **Score fire:** flames light up across the scoreboard when you reach 1×, 2× and 4× the table target.
- **Spring physics:** gold scoring plates squash, slam and burst into points. Tiles fan out along smooth Bezier arcs.
- **Procedural audio:** all 75 sound effects are synthesised from scratch (see [CREDITS.md](CREDITS.md)) and timed to
  their animation keyframes to within 5 ms.
- **Responsive layout:** the game switches between a landscape desktop layout and a 4-row phone portrait layout with
  48 px touch targets.

<p align="center">
  <img src="docs/screenshots/mobile-portrait.jpg" alt="Phone portrait layout" width="270">
</p>

## Running it locally

1. Install [Godot 4.7](https://godotengine.org/download).
2. Clone this repo and open `project.godot` in Godot.
3. Press **F5** to play.

**Web build:** use the `Web` export preset (single-threaded, Compatibility renderer, custom shell in
[`web/shell.html`](web/shell.html)). The shell adds a click-to-start gate so browsers allow audio to play.

**Tests:** the game logic is covered by headless test suites and bot simulations in [`tests/`](tests/). For example:

```sh
godot --headless -s tests/run.gd         # core rules
godot --headless -s tests/hand_test.gd   # hand evaluator vs brute force
godot --headless -s tests/ante_sim.gd    # bot balance simulation
```

## Project layout

```
scripts/core/      tiles, wall, hand evaluator, scoring
scripts/run/       run state, antes, bosses, shop, charms, fortunes, reels
scripts/ui/        table, tiles, juice/motion, tutorial, guides
scripts/audio/     procedural SFX playback and timing
scripts/platform/  saving, pause/mute, web platform hooks
assets/            art, synthesised audio (and the tools that made them), fonts, shaders
tests/             headless tests and balance bots
docs/              design overview, decision log, web build notes
```

## How it was built

The game was built in 48 hours with Godot 4.7 and Claude Code. We wrote the design specs first and had review agents
check them for logic and balance. Bots then ran 11 headless test suites (1,500+ checks) to tune the balance before
any visual work started. See [docs/DECISIONS.md](docs/DECISIONS.md) for the full decision log.

## Credits and licence

- **Code:** MIT, see [LICENSE](LICENSE).
- **Art:** generated for this project with the jam's image model. **Sound:** synthesised from scratch.
  Details are in [CREDITS.md](CREDITS.md).
- This is an original fan-made game inspired by the score-builder roguelike genre. It is not affiliated with or
  endorsed by the makers of any other game.
