# Mahjong Roguelike: how the game works

A single-player roguelike where you build Mahjong hands to hit a score target. The scoring is chips x mult, like Balatro. Between levels you spend coins in a shop to make your hands score more. The aim is to learn Mahjong patterns by playing.

All numbers below come from the code as of 2026-11-28. Balance numbers are first guesses tuned with bots, not people.

## The big loop

```
START RUN (3 lives, 4 coins, Runner's Charm)
   |
   v
 [Karma card] pick 1 of 2 (a boss level forces one rule instead)
   |
   v
 [Level] 3 attempts to reach a score target (attempt scores add up)
   |        reach target  ->  WIN: coins, then SHOP, then next level
   |        miss it       ->  lose a life, retry the level
   v
 [Shop] spend coins on modifiers and pattern scrolls
   |
   v
 next level ... level 12 cleared = run won (then optional endless)
 0 lives = run over, start a new run
```

## One level

- Every level has a **target score**. You get **3 attempts**, and your attempt scores **add together**. The level ends the moment the total reaches the target.
- Targets: L1 70, L2 95, L3 128, L4 172, L5 233, L6 314, L7 446, L8 633, L9 899, L10 1,276, L11 1,812, L12 2,573. They grow x1.35 per level to L6, then x1.42 per level.
- Miss the target after 3 attempts and you lose a life. You retry the same level with fresh deals and a new Karma roll. At 0 lives the run is over.

## One attempt

1. You are dealt **13 tiles**.
2. Each turn you **draw 3 tiles** (you hold 16), then **select exactly 3 to discard** and press DISCARD (back to 13).
3. You get **5 turns**. On the last turn the draw ends the attempt and it **scores automatically**.
4. You can press **SCORE THIS HAND** at any time to bank what you have. That ends the attempt and deals a fresh 13 for the next one.

The deck is the standard Mahjong set: 34 kinds x 4 copies = 136 tiles.
- Number suits: Characters (0-8), Circles (9-17), Bamboo (18-26), values 1-9.
- Honors: 4 Winds (East, South, West, North) and 3 Dragons (Green, White, Red).

## What scores

A hand is built from:
- **Run**: 3 tiles in a row, same number suit (3-4-5 of Circles). Never with honors.
- **Triplet**: 3 identical tiles.
- **Pair**: 2 identical tiles. **Every pair in your hand scores**, not just one.
- **Complete hand**: 4 sets (runs or triplets) plus 1 pair among the tiles you hold. Spare tiles are ignored.

**Chips** (added up):

| Piece | Chips |
|---|---|
| Run | 10 |
| Triplet | 16 |
| Honor triplet | 20 |
| Each pair | 6 |
| Complete hand | +30 |

**Mult** starts at 1 and gains from patterns:

| Pattern | Needs | Mult |
|---|---|---|
| Run Master | 3 or more runs | +2 |
| Triplet Trio | 3 or more triplets | +2 |
| All Runs | complete hand, all 4 sets are runs | +3 |
| All Triplets | complete hand, all 4 sets are triplets | +3 |
| Dragon Set | each dragon triplet | +2 each |
| Wind Set | each wind triplet | +1 each |
| Pure Suit | 3+ sets, all one number suit, no honors | +3 |
| Half Flush | 3+ sets, one number suit plus honor sets | +2 |
| Complete Hand | complete | +1 |
| Seven Pairs | 7 different pairs among 14+ tiles | +3 and +30 chips |

**Score = chips x mult.** The preview under your hand shows what you would score right now. Gold outlines mark tiles that count.

## Karma (before each level)

The Dice Spirit rolls 2 Karma cards and you pick one. Each changes the rules for that level and shows its target, turns and coin reward. The first 13 tiles you will hold are shown, so the choice is informed.

| Card | Effect | Coin reward |
|---|---|---|
| Dragon Boon | Dragon sets give x2 chips. 1 fewer turn. | +3 |
| Bamboo Blessing | Each Bamboo set +1 mult. Target +42%. | +3 |
| Steady Hands | +2 turns per attempt. Target +40%. | +2 |
| Honor Tax | Honor tiles score 0 chips. Complete hand gives +2 extra mult. | +4 |
| Short Fuse | 1 fewer turn per attempt. | +4 |
| Heavy Hand | All scores +1 mult. Target +70%. | +2 |

## Bosses (levels 4, 8, 12)

No Karma choice. One forced rule instead:

| Level | Boss | Rule | Coin reward |
|---|---|---|---|
| 4 | The Honorless | Honor tiles score 0 chips. Complete hand +2 extra mult. | +3 |
| 8 | The Narrow Wall | 1 fewer turn per attempt. | +4 |
| 12 | The Dice Spirit | All scores -1 mult. Target +30%. | +5 |

## Coins and the shop

**Winning a level pays:** 3 + 2 per attempt you did not need + the Karma/boss reward.
- Win on attempt 1: 7 + reward. Attempt 2: 5 + reward. Attempt 3: 3 + reward.
- **Interest:** coins you were already holding earn +1 per 5, up to +3 (so 15 banked gives +3).
- Failing a level pays nothing.

**The shop** (opens after every win except level 12):
- **3 modifiers** drawn from the pool. Common cost 4, rare cost 6. You have **5 slots**. Selling a modifier refunds half its price (rounded down).
- **Pattern Scrolls**, 3 coins each: +1 mult and +8 chips every time that pattern scores. Levellable patterns: Run Master, Triplet Trio, Dragon Set, Flush (Pure Suit and Half Flush share one), Seven Pairs. Levels stack.
- **Reroll** the 3 modifiers: 2 coins, then 3, 4... within one visit.
- The "Patterns" button (on every screen) opens a guide with example tiles for each pattern.

**Modifier pool:**

| Modifier | Effect | Cost |
|---|---|---|
| Runner's Charm | Runs +6 chips (you start with it) | 4 |
| Triple Seal | Triplets +8 chips | 4 |
| Bamboo Banner | Each Bamboo set +1 mult | 6 |
| Circle Banner | Each Circle set +1 mult | 6 |
| Character Banner | Each Character set +1 mult | 6 |
| Dragon Scroll | Each honor set +10 chips | 4 |
| Honor Charm | Each honor set +6 chips | 4 |
| Pair Charm | Each pair +6 chips | 4 |
| Patient Hourglass | +2 turns per attempt | 4 |
| Twin Pairs | Seven Pairs +3 mult | 6 |
| Rolling Stone | +1 mult per 3 levels cleared this run | 6 |

## Winning

Clear level 12 to win the run. Then choose **Continue to endless** (levels keep going, targets keep growing) or **New run**.

## The scoring moment

When you score, the result card replays the hand step by step: tile groups light up and clack, a blue CHIPS box and red MULT box tick up with popups and a rising pitch, then chips x mult slams into one big number (screen shake and flash scale with how big the hand is relative to what you still need), then it flows into the level total. Crossing the target stamps CLEARED. Any click skips to the final numbers. It runs about 3.3 seconds. Timings are in `scripts/ui/juice_tuning.gd`.

## What is built and what is not

**Built:** all of the above, the tutorial (5 pages), the Pattern Guide, the Dice Spirit with reaction lines, the scoring sequence, a pass of code-generated tile art.

**Not built:** tile movement animations (draws, discards, idle), a "one tile from complete" READY hint, the table shader, Dice Spirit moods and typing, screen transitions, real sound effects and music (current sounds are simple generated tones and have never been heard by the developer), a settings screen, saving, "Remove a tile" shop item, hints for the nearest pattern, GamePix packaging.

## Things to give feedback on

1. **Hand building.** After the draw-3 change, does getting a hand you want feel possible? Is 5 turns too short or right?
2. **Shop.** Can you tell what each offer does? Is scroll vs modifier a real choice?
3. **Karma and bosses.** Do the Karma cards feel like interesting trade-offs? Do bosses feel like a spike or a wall?
4. **Difficulty.** Where did you die, and did it feel fair? (Bots: a weak bot dies around levels 8-10, a bot stacking Run Master scrolls clears level 12 about half the time.)
5. **Score moment.** Is the sequence satisfying or too long? Do the sounds work?
6. **Fun.** What is the moment you enjoy most, and the one that feels like a chore?
7. **Missing.** What do you reach for that is not there?
