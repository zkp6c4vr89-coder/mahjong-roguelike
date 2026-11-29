# Decisions log: Mahjong score-builder roguelike

Newest entries last. Every entry: problem, decision, evidence.

## Fixed design (from the user, do not reopen without evidence)
- Single-player Mahjong score-builder, Balatro-style chips x mult, no AI opponent.
- Level = score target, CUMULATIVE over 3 scoring attempts. Attempt = 13 tiles, up to 10 turns (draw 1, discard 1). Scoring ends the attempt; the last turn ends on the draw and auto-scores.
- Karma rolls two conditions, the player picks one, effects and reward visible first.
- 5 modifier slots, shop plus boss picks (later), 3 lives, endless, unlocks-only meta. No claiming in the prototype.

## 2026-11-28 Review fixes (logic-reviewer, M1)
- Scoring search verified against brute force on 3,000 random hands: correct.
- Fixed: empty wall ends the attempt instead of stalling; level and Karma copy their inputs (no aliasing); wall seed includes level number; added tests.
- Open by design: a retry replays the same deals unless the caller passes a new seed. The run loop gives every level start a fresh seed.

## 2026-11-28 Level 1 target 70 (was 100)
Greedy bot clear rate at level 1 went 22/40 -> 33/40. Curve target(L) = 70 x 1.35^(L-1). Unmodified bot stalls around level 5-6, as intended.

## 2026-11-28 Karma balance pass (6 paired-seed sims, 60 seeds x levels 1-6)
Problem: Bamboo Blessing (93% pick) and Heavy Hand (78%) were automatic picks; Dragon Boon and Short Fuse were never picked.
Method: paired seeds per condition; a condition "wins" a level comparison if it clears 4+ more seeds, else tie broken by coin bonus.
Changes (small, one number at a time):
- Bamboo Blessing: mult +2 -> +1 per Bamboo set, target +15% -> +42%.
- Heavy Hand: target +20% -> +50%.
- Dragon Boon: turns -2 -> -1, coins +2 -> +3.
- Short Fuse: turns -3 -> -1, coins +4 -> +4 (briefly 6 and 5; both made it too strong with mods).
- Honor Tax: coins +3 -> +4.
Final pick rates, no mods: Dragon Boon 35, Bamboo 68, Steady Hands 40, Honor Tax 45, Short Fuse 45, Heavy Hand 67.
Final pick rates, 2 mods: Dragon Boon 35, Bamboo 32, Steady Hands 50, Honor Tax 63, Short Fuse 67, Heavy Hand 53.
All between 30% and 70%. Caveat: one greedy bot; a human who builds around dragons or bamboo will value Dragon Boon and Bamboo Blessing more than the bot does. Re-check after human playtests.

## 2026-11-28 Table scene (M2) assumptions
- Player starts the playtest build with Runner's Charm and Bamboo Banner (no shop yet). Reversible, chosen so levels 1-4 are winnable with sensible play.
- Retry after a failed level rolls a fresh Karma pair and fresh deals.
- Best level and settings are kept in memory only for now; saving comes with the GamePix milestone.
- Tiles are drawn as coloured text buttons (suit colour, number, short suit name) until art exists.

## 2026-11-28 Design Lead review (M2) and changes
Reviewer verdict: approve with changes. Applied:
- Karma screen now shows the first 13 tiles (the deal does not depend on the pick), so Dragon Boon / Honor Tax / Bamboo Blessing are informed choices. Tested: same hand whichever card is picked, and it matches the first hand in play.
- Preview now sums the whole multiplier: "base x1 + patterns + modifiers/Karma". Karma name and description stay in the play HUD.
- Discards need two clicks (select, then confirm) to guard misclicks. End screens say the level ends as soon as the total reaches the target, and when the last attempt was auto-scored.
- Steady Hands was a free pick (clears ~ as often as no Karma): target +20% -> +40%, coins +1 -> +2. Heavy Hand target +50% -> +70% (it was again the top pick on clear-rate once Steady Hands changed).
- karma_sim now prints pick rates CLEAR-ONLY and WITH COINS. Judge on CLEAR-ONLY: coins cannot be spent until the shop exists, so coin tie-breaks are an artefact.
Final clear-only pick rates: no mods: Dragon Boon 48, Bamboo 72, Steady Hands 50, Honor Tax 33, Short Fuse 37, Heavy Hand 60. 2 mods: 50, 45, 58, 47, 47, 53.
Known remaining: Bamboo Blessing is 72% with no mods (marginal; it falls to 45% with the starting mods). With-coins columns show Honor Tax/Short Fuse high and Steady Hands low only because of coin tie-breaks.
Deliberately NOT done yet (per the reviewer): coin formula change to reward banking early (needs the shop); Dragon Boon dragon_chip_mult 2 -> 3 (only if testers still ignore it); 640x480 layout, tile suit glyphs and colour-blind-safe colours (before GamePix).
Open question for the human playtest: "score now vs hold out" is weak by sim (the early-banking bot clears less than the greedy bot at every level). If nobody banks a non-complete hand early by level 3, the coin formula must carry the choice.

## 2026-11-28 First human playtest -> polish pass (M2.5)
Feedback (user, first playthrough): core loop works; does not know Mahjong and the game never teaches it (beginners will also struggle); looks ugly; no personality (no boss/opponent voice, "can't see the boss"); almost no feedback beyond win/lose; hard to see draws left and points; wants an arcade-style score display.
Decision: before adding more systems, fix onboarding, readability and feel. Scope for this pass only (no new mechanics, scoring unchanged):
1. Tutorial: 5-page how-to-play on first launch + a "?" button always available; coach line says the next action; hand grouped into RUN / TRIPLET / PAIR / SPARE with a "sets 2/4, pair yes/no" progress readout.
2. Look: felt-table theme, tiles drawn in code (ivory face, suit glyphs: dots, bamboo sticks, numerals, wind letters, dragon colours; shapes differ per suit so colour is not the only cue).
3. HUD: big score with target bar, pips for attempts / turns / lives, wall count.
4. Feedback: result screen after every attempt (count-up score, chips x mult, patterns, counted tiles).
5. Personality: the Dice Spirit (Karma's die) always on screen, reacts to events with short lines and moods. It is the "boss" voice; real boss levels come later.
No generated art (costs money; not authorized). No audio yet.
Success criteria: smoke test passes; screenshots rendered from the real scene look coherent; a first-time player can follow the tutorial pages and the coach line. Human re-test needed.

## 2026-11-28 Polish pass (M2.5) built
Built: how-to-play (5 pages, first launch + "?" button, remembered in user://settings.cfg), tiles drawn in code with per-suit shapes (numerals / dots / sticks / wind letters / dragon colours), hand grouped into RUN / TRIPLET / PAIR / SPARE with "Sets x/4, Pair yes/no", coach line telling the next action, arcade HUD (big total, progress bar, pips for attempts / turns / lives, wall count), result card after every attempt with counted tiles and count-up score, Dice Spirit panel with moods and reactive lines, Karma cards with colour-coded changes (red = worse than normal, green = better).
Verification: ui_smoke 38 checks and run.gd 253 checks pass; real screenshots rendered with tests/shots.gd (needs a window) and read by eye. The screenshots caught a layout bug the tests could not (labels collapsing to one letter per line); fixed with explicit wrapping rules (look.gd: label = no wrap, para = wraps).
Not done: audio, generated art (needs the user's OK to spend), real bosses, shop, 640x480 layout, colour-blind check beyond shapes, a real tile-count of the example hand in the tutorial.
Next playtest focus: does the tutorial + coach line make the first level understandable to someone who does not know Mahjong; is the Spirit charming or annoying; is the result card satisfying.

## 2026-11-28 Every pair scores; discard is select-then-button
Playtest question: a hand with two pairs only scored one. Cause: scoring counted just the single pair that completes the hand. Change: every pair in the hand now scores pair chips (rule change, not a bug fix; tests replaced with exact-value assertions).
Discard: two-click confirm replaced by select a tile, then press DISCARD (clearer for beginners).
Verification: run.gd 260 checks, ui_smoke 41 checks, 0 failures.
Balance after the change (greedy bot, no mods, 40 seeds): L1 40, L2 33, L3 25, L4 21, L5 11, L6 4, L8 1. With 2 mods: L5 33, L6 19, L8 3. With 5 mods: L6 25, L8 6.
Read: levels 1-4 are comfortable, and late levels need modifiers, which is intended. No target change yet. Revisit once the shop exists and a human has played past level 4.

## 2026-11-28 Roguelike layer (M3): economy, shop, patterns, bosses, run length
Design Lead verdict (approve with changes) and what was built:
- Run object (run_state.gd): 3 lives, 4 starting coins, 5 mod slots, 12-level run then endless. Win payout 3 + 2 x attempts_left + Karma bonus; interest +1 per 5 banked, capped +3. Leftover-turn coins rejected (it pays for exactly what the greedy bot loses by doing).
- Shop (shop.gd): 3 mods + 5 pattern scrolls + reroll (2, +1 each). Mods cost 4 (common) or 6 (rare); sell = half. Starting build is Runner's Charm only.
- 9 new/priced mods, Seven Pairs (14 tiles, 7 different pairs: +3 mult, 30 complete chips), Twin Pairs, Rolling Stone (+1 mult per 3 levels cleared). Pattern Scroll: +1 mult and +8 chips per level on Run Master / Triplet Trio / Dragon Set / Flush / Seven Pairs (3 coins).
- Bosses at L4 / L8 / L12 replace the Karma choice with one forced rule: Honorless (honors 0 chips), Narrow Wall (-2 turns, was -3), Dice Spirit (-1 mult, target +30%). Level 12 win shows Continue to endless / New run.
- Late growth: target x1.35 per level to L6, then x1.30 (L12 = 1515). Changed together with a step-count bug fix in the same pass; first table mixed old and new code and was re-run in full. Late growth alone moved wins within noise.
- Rejected / cut: Flower and Season tiles, gold / wild / glass tiles, "see only 10 tiles" boss, 24-level run. Remove-a-tile still not built.
Sim evidence (200 runs, greedy bots): never shop 5.1 avg final level, 0 wins; random mods 8.0, 0 wins; scrolls 6.8, 7 wins (3.5%); builder bots (pairs / triplets / one-suit) 6.6-7.1, 0 wins. Scrolls are the only route to a win, so they scale as intended. Mixed vs scrolls-only (5 vs 7 wins) is noise.
Boss levels are 25% of levels and 26-31% of failed attempts: a mild spike. Narrow Wall -3 -> -2 moved L8 deaths for random mods 61 -> 52 (L8 clears 69 -> 78).
Known gaps: the sim bars the Design Lead set (random avg >= 8.5, a targeted bot winning 5-15%) are NOT met yet. Triplet Trio shows in ~2% of cleared levels even for the triplets bot (effectively dead; proposed fix: threshold 3 -> 2 triplets, untested, or hide its scroll). Seven Pairs completes in ~1.5% of runs (jackpot, left alone). All bots are weak discarders, so low win rates do not prove the game is too hard for people.
Next: human playtest of the shop for fun and feel; juice pass (scoring sequence first); Remove a tile.

## 2026-11-28 Playtest of the shop: "not fun, I don't understand Flush / Triplet Trio / Mahjong"
Feedback (user): shop is clear and feels good, but not fun, and buying scrolls feels random because the game never explains what Flush, Triplet Trio or a Mahjong hand are.
Diagnosis: the shop made a choice that depends on pattern knowledge the player does not have. The tutorial teaches sets, not patterns.
Built: Pattern Guide overlay (scripts/ui/pattern_guide.gd): each pattern with example tiles, what it needs and what it pays; reachable from a "Patterns" button on every screen and from the shop. Shop scroll cards now say what the pattern is and what it pays. Smoke test checks every scroll pattern has a guide entry (55 checks).
Not done (next candidates): hint during play for the nearest pattern ("one more triplet for Triplet Trio"); the guide does not yet show your own hand's patterns; juice pass (scoring sequence is the biggest source of feel per the spec). Whether this fixes "not fun" needs another human playtest.

## 2026-11-28 Draw 3, discard 3, 5 turns per attempt (was draw 1, discard 1, 10 turns)
Playtest note (user): 10 discards out of 136 tiles feels like you can never get the hand you want; Balatro lets you see about half the deck.
Evidence (tests/draw_sim.gd, 400 deals, greedy bot, no mods): one attempt completes a hand 1% of the time under the old rule. Swap 3 over 5 turns: 8% complete, 49% reach 3+ sets, avg score 62 -> 110. Swap 5 over 4 turns (Balatro-like) completes 29% but scores about 3x. Removing honors helps completion (1% -> 6%) but was not chosen.
Built: DRAW_COUNT 3, BASE_TURNS 5. Hand goes 13 -> 16 -> discard exactly 3 -> 13. A "complete" hand is now 4 sets + a pair among the tiles held (spare tiles ignored), and Seven Pairs needs 7 kinds held twice. UI: multi-select, button reads "DISCARD 3", a 4th pick replaces the oldest. Tutorial text updated.
Re-tune (one change at a time, 200 runs each):
- First run with late growth 1.30: scrolls bot won 56%, random mods 2.5%. Too easy. Raised late growth to 1.42 (L12 target now about 3,000, was 1,515).
- Narrow Wall -2 would leave 3 turns, so it became -1 (4 turns). That also fixed bosses taking 40% of failed attempts at 25% of levels.
Result now: random mods 0 wins, avg final level 9.6; one-suit bot 13 wins (6.5%), 8.8; scrolls bot 107 wins (53%), 10.8; boss share of failed attempts 25-41%.
Known: the spread is wide. The scrolls bot (stacks Run Master, which suits a greedy bot) is the best bot and clears more than half the runs, so a player who finds a strong build may find L12 too easy; weak play dies around L8-L10. Not tuned further because the Design Lead bar was one targeted bot at 5-15% (met by one-suit) and bots are not people. Revisit after a human playtest. Target curve may need to steepen only for scroll-heavy builds.

## 2026-11-28 Playtest: "still feels cooked, not the Balatro feel" -> scoring sequence (juice pass step 1-2)
Diagnosis: scoring was a number counting up. Balatro's feel comes from the build-up: each piece of the hand adds to chips or mult one at a time with rising pitch, then a slam.
Built: scoring.gd now returns res["steps"] (ordered chips / mult contributions: each run, triplet, pair, Complete Hand, patterns, pattern levels, modifiers, Karma). A test checks on 300 random hands that steps sum to exactly the chips and mult. The result card replays the steps: counted tile groups light up and clack, blue CHIPS and red MULT boxes pop, "+N chips" / "+N mult" popups, a banner names each step, pitch rises 6% per step (cap 1.6), then a slam (big number at 1.6x, screen shake and flash scaled by intensity = attempt score / remaining target, particle burst when it is over half the remaining target), count-up into the total bar, and a CLEARED stamp with flash and shake when the target is crossed. A click or key skips straight to the exact final state. All timings are in scripts/ui/juice_tuning.gd; shake slider, reduced motion and speed exist as settings variables (no settings screen yet).
Verification: tests/seq_test.gd (22 checks): watching through and skipping at 0/3/10/25 frames end on identical text, a click skips, the animation never changes the score, reduced motion removes shake. Measured length at 1x: 3.3 s (spec 2.5-4 s). Screenshots reviewed.
Sounds are placeholder tones generated in code (no audio files), so their quality is UNVERIFIED by ear: the agent cannot listen. Not done: tile motion (draw/discard flights, idle bob, READY badge), table shader, Spirit states and typing, transitions, real sound effects and music, settings screen.

Correction (same day): the entry on draw 3 / discard 3 says the level-12 target is "about 3,000". It is 2,573 (x1.35 to L6, then x1.42 per level).

## 2026-11-28 REDESIGN: Balatro-structured loop (user chose "replace the current game")
Backup of the previous game (draw 3 / discard 3, 12 levels, 3 lives, 319 + 58 + 22 checks): /Users/nandhu/Documents/UNIVERSITY/GAMEJAM-v1-draw3-backup.
Source: pasted redesign doc (84-tile wall of Circles + Bamboo + Dragons, 10-tile hand, 4 hands + 4 discards, play up to 5 tiles, only tiles forming the hand score, 11-12 hand types, 8 antes x 3 tables, one life, $ economy). I re-ran its odds with my own script: deal rates on the 84 wall match (Pair 86.5, Triplet 9.5, Pure Run+Pair 14.1, chase pair->triplet 13% per discard and 47% over 4 discards).
Design Lead verdict: approve with changes. Applied: keep step 4 (bot-playable full round) as the shippable game; calibrate ante bases from a bot, not Balatro's numbers; cut booster packs, Talismans, chops, editions, Ghost cards, skip/Omens, extra walls; 3-Charm stub so the bot has real scaling. Not applied yet: soften ante 1 (practice table), coach line naming the nearest hand.
Built and tested so far:
- scripts/core/hand_eval.gd: 12 hand types (enum order = ladder), ids and chips per the doc. tests/hand_test.gd (57 checks): labelled hands, fast search == brute force over every subset of up to 5 tiles on 400 hands (type AND highest-chip example), steps sum to chips and mult, deal rates within 1.5 points of the doc, 0.03 ms per evaluation.
- Interpretation choices (the doc was silent): all honors (winds and dragons) count as ONE suit for Pure House / Pure Hand (this is what the doc's own simulation does); a Triplet inside a 5-tile play outranks the run + pair, and Two Pairs outranks the run beside them (higher rung wins); a Run never wraps suits; Five Identical per-level +35/+3 is a guess.
- scripts/run/table_state.gd (hands, discards, refill, play, win/fail), scripts/run/ante_run.gd (8 antes x 3 tables, one life, cash-out with $1 per unused hand and interest capped $5), scripts/core/hand_eval_charms.gd (3 stub Charms: +30 chips, +4 mult, x1.5 mult; order matters). tests/table_test.gd (28 checks).
First calibration (tests/ante_sim.gd, 200 runs, greedy bot, doc's ante bases 300 / 800 / 2000 / 5000 / 11000 / 20000 / 35000 / 50000, Small 1x, Big 1.5x, Boss 2x):
- No scaling at all (no Charms or Scrolls): 0 wins, 135 of 200 runs die at ante 2.
- With the stub shop (x1.5 / +4 / +30 Charms bought when affordable, then Scrolls on the most-played hand): 17 of 200 wins (8.5%); deaths spread antes 4-8; median per-table totals sit near the boss targets.
Caveats: the stub shop buys everything it can afford and Charms are always in stock, which a real random shop will not do, so real runs will be harder. "Hands played" does NOT follow the ladder: Two Pairs 36%, Pair 19%, Run 13%, and rare hands almost never. Design doc asked for play rate to follow the ladder; this is the first thing to look at. Ante bases are left as the doc's numbers for now.
Not built yet: the playable table screen, the real shop, bosses (Boss table is just 2x target), Fortunes, 10 Charms, Pattern Guide for the new hands, tutorial text for the new loop. The old UI still runs the old game.

## 2026-11-28 Redesign: first playable build
main.tscn now runs scripts/ui/ante_table.gd (Balatro-style loop); the previous game is kept as scenes/v1_main.tscn (its tests were repointed and still pass: run 319, ui_smoke 58, seq_test 22) and as a full folder copy GAMEJAM-v1-draw3-backup.
Playable: table select (Small / Big / Boss, targets 300 / 450 / 600 at ante 1), 10 tiles from the 84 wall, select up to 5 and PLAY or DISCARD (4 hands, 4 discards), live hand-name preview with chips x mult, highlight of the tiles that score, the scoring sequence replaying the hand's steps (base, each scoring tile, Charms left to right, xmult hitstop), cash-out screen ($ base + $1 per unused hand + interest), shop (2 Charms + 2 Scrolls, reroll $5 +1, sell half), Hands guide with example tiles, ONE life, ante 8 win then endless.
Tests: hand_test 57, table_test 28, ante_ui_test 25.
Screenshots caught a bug no test did: the Hands button covered the money amount; fixed.
Known gaps (honest list): Boss Table is only a double target with no rule; only 3 Charms exist and only x1.5 / +4 / +30 so builds do not exist yet; no Fortunes or tile enhancements; no tutorial or coach line naming the nearest hand for the new loop (the old tutorial is not wired in); the ante bases are still Balatro's, unverified, uncalibrated: the bot sim shows 0 wins with no scaling and 8.5% with a generous stub shop, and the bot's hands played do not follow the ladder (Two Pairs 36%). One life with a player who does not know Mahjong is risky; the Design Lead suggested a forgiving ante 1, not done. ante_ui_test prints an ObjectDB leak warning at exit (4 instances), not yet traced; it looks like test teardown, not gameplay.

## 2026-11-28 Spirit Reels idea (pasted proposal) parked; hand-ladder check inconclusive
Proposal: a slot machine run by the Dice Spirit (one free spin per table, paid extra spins $2/$3/$4, hold one reel, tile-shaped payouts, Ghost symbol). Its own warning was to fix the hand ladder first, or the Reels would hide it. Not built.
Check: the greedy bot plays Two Pairs 36% of its hands and rarely high hands. I wrote a Monte Carlo lookahead bot (tests/ante_bot2.gd: tries keep-sets, estimates each by redrawing from the real wall) to see if that is the ladder or the bot.
Result (100 runs, same ante bases): with the stub shop the lookahead bot wins 0 of 100 and dies at ante 1 in 60 (greedy bot: 17 of 200 wins, 1 of 200 dies at ante 1). Its hand mix: Pair 35%, Run 21%, Two Pairs 14%, Pure Hand 5%, Triplet 2%, Pure House 1%.
Read: the "smarter" bot is worse, so my bots are the weak link and the 36% Two Pairs figure cannot be blamed on the ladder or cleared of it. Cause of the worse result not diagnosed (candidates: it spends all discards on the first hand, 24 samples is noisy, keep-sets miss good chases). No balance number changed. Real evidence has to come from a human playing the new loop.

## 2026-11-28 Loop batch 1: teaching, soft ante 1, wall viewer, 12 Charms, ante calibration
Design Lead ranked the gaps (teaching first, soft ante 1, economy calibration, Charm builds, bosses, run info/wall viewer, tutorial, Fortunes; Skip tags, packs, enhancements later; cut Talismans, Ghost symbol, chops, extra walls). Spirit Reels stay gated behind items 1-8.
Built this batch:
- Coach (scripts/core/coach.gd): the line under your hand names your best hand and the best one-tile upgrade with its outs ("One tile from Triplet: draw 7 Circle or ... (6 left in the wall)"). Tested: every tile it names really makes that hand.
- Soft ante 1: first table is 150 (practice), plus ONE free retry on ante 1; after that one life.
- Wall viewer (counts per kind), sort by suit / rank buttons (display order only, same tiles).
- 12 Charms across builds (any, suit, pairs, runs, triplets, dragons, scaling, economy) with exact-value tests: per-scoring-tile suit effects, hand-restricted effects, growing Rolling Stone, Coin Purse income, order matters. table_test now 68 checks.
Calibration (greedy bot, REAL random shop, 100 runs): Balatro's ante bases (300..50000) gave 0 wins, 71 of 86 runs died at ante 4. New bases 300 / 700 / 1300 / 2200 / 3500 / 5500 / 8500 / 12000 give 3 wins in 100, deaths spread across antes 4-8, none before ante 4. This is the low edge of the Design Lead's 3-12% target. PROCESS NOTE: I changed all eight bases together, not one at a time, so which base mattered most is unknown. 3 of 100 is within noise. Bots are weak players; a human building around one suit should do better.
Still open: the greedy bot plays Two Pairs 24-28% of hands; bosses have no rule; no tutorial for the new loop; no Fortunes. Code review of this batch was requested.

## 2026-11-28 Loop batch 2: review fixes, Boss rules, Fortunes, tutorial
Code review of batch 1 found, and I fixed (each with a test): every "New run" in a session dealt identical tables (run_seed never changed; now table seeds never repeat); the play-screen button row overflowed by ~38px and clipped the Wall button (buttons narrowed, test checks min width <= 960); the coach could name a "better" hand that scored less (now filters on total as well as type); a malformed-looking tween_method call; wall viewer silently dropped Characters/Winds (now shown when present); sort preference resets each table (now kept). Free retry: confirmed it applies to ANY ante-1 table, tested, kept.
Built:
- 5 Boss Table rules, shown on the select screen BEFORE you commit and in the play screen: Honorless (Dragons score 0 chips), Short Hand (3 hands), Circle Ban (Circle tiles score 0 chips), Thrifty (2 discards), Plain (Pair / Two Pairs score 0). Implemented as a rule dictionary through hand_eval, table_state and ante_run; preview and play use the same rule (tested). Cycles by ante.
- Fortunes: Change Suit (Circles <-> Bamboo), Raise (+1 rank, 9s refused), Duplicate (+1 copy), Destroy (-1 copy, wall never below 40). The run now owns a persistent deck, so a Fortune changes every later table (tested: next table deals the changed wall). 2 Fortune slots, one Fortune for sale per shop at $4, tile picker overlay showing counts.
- 5-page tutorial for this loop (first launch, remembered; "?" reopens), reuses the old scaffolding.
- Shop screen now scrolls with Reroll / Next pinned at the bottom (it had grown past the window).
Tests: table_test 112, ante_ui_test 44, hand_test 57, plus the v1 suites (run 319, ui_smoke 58, seq_test 22).
Sim with bosses (greedy bot, real shop, 100 runs): 1 win in 100, average death near ante 5, none before ante 3. The sim bot does NOT yet buy or use Fortunes, so this understates a human. Tutorial text and the Fortune UI are verified by tests and screenshots only, never played by a person.

## 2026-11-28 Loop batch 2 review (design lead) and follow-ups
Design Lead verdict: Reels gate NOT met. Reasons: my sim bot mostly bought generic Charms and never used Fortunes, so its 1-3% win rate says nothing about builds; ante bases were changed all at once; Short Hand and Thrifty bosses are plain stat nerfs; bosses came in the same order every run; reroll $5 was dearer than most items so nobody would reroll. Gate to open the Reels: improved bot wins 5-15%, no single Charm in over 80% of winning runs, one beginner clears ante 1 unaided.
Done this round: bosses drawn by a per-run seed (a fixed order only in tests); reroll $5 -> $3 (+$1 each); new "build" bot policy (picks Circles or Bamboo, buys that suit's Banner, uses Fortunes, discards toward the suit) with per-Charm and money stats.
Build policy (100 runs, real shop): 6 wins vs 3 for the plain bot. 6 vs 3 is inside noise, so this does NOT show builds work or fail. What the run did show:
- Money is LOOSE, not tight: the bot enters a shop holding $29.4 on average (interest is capped at $5), and 20% of shops buy nothing. The shop simply has too little to buy (2 Charms, 1 Fortune, 2 Scrolls). Booster packs or more stock would give the money somewhere to go. This reverses my earlier worry that income was tight.
- Duplicate is a snowball: the bot used 946 Fortunes over 100 runs and Five Identical (the secret 120 x 12 hand) was played in 2% of hands, Kong 3%, Pure House 8%. Duplicating one tile kind makes the rare hands common. Needs a cap or a higher price before humans find it.
- Charm ownership at the end of a run was uneven: Triplet Seal owned in 10 runs (0 wins), Pure Heart 22 (0 wins), Rolling Stone 45 (6 wins, the best), x1.5 Dragon Seal 22. Samples are small; no Charm exceeds 80% of wins. Not acted on.
Code review of batch 2 still pending.

## 2026-11-28 Loop batch 3: code-review fixes, booster packs, Duplicate cap
Code review of batch 2 found, and I fixed (each with a test):
- The coach ignored the boss rule: under The Plain it could name a Pair the preview scored as 0. Coach now takes the rule.
- Example-tile choice ignored the rule: under Honorless the best Triplet could be a Dragon triplet worth 0 chips while a 9s triplet was available. candidates() now ranks examples by rule-adjusted chips (bot results under Honorless / Circle Ban were understated).
- Banned hands: a Pair inside a 5-tile play used to zero the whole play. Now a banned hand type is skipped and the best ALLOWED hand in the tiles scores (design decision; reviewer flagged the trap). Plain's text updated.
- "Wall n/84" was hard-coded; now the real deck size. Endless mode repeated the "YOU BEAT THE RUN" banner after every table; now once. Tutorial settings are no longer overwritten when the settings file cannot be read. A failed Fortune click now says so.
- Duplicate: capped at 6 copies of a kind and $6 (it snowballed in the sim: 946 uses, Five Identical in 2% of hands).
Built: booster packs. 2 per shop ($4 each, different kinds of Scroll / Charm / Fortune), open one, 3 choices, take 1 free or skip; choices rolled at purchase so a reroll cannot change them; a full slot keeps the pack open instead of losing the pick. 14 new table checks, 5 UI checks, screenshots reviewed. One bug the test run caught: an untyped Dictionary lookup broke the whole scene's parse and the test hung rather than failed; fixed.
Sim (100 runs each, real shop, bosses, packs, capped Duplicate):
- plain bot: 0 wins, dies spread across antes 3-8.
- build bot (suit pick, Fortunes, packs): 9 wins. Previous run 6, plain bot earlier 1-3. 9 vs 0 is a real gap this time; it suggests building around a suit helps, but it is one set of 100 runs and a weak bot.
- Money entering a shop dropped from $29 to $14 and 24% of shops still buy nothing: packs gave the money somewhere to go, but a quarter of shops are still empty-handed.
- Two Pairs is still the most-played hand (24-26%) for both bots. Not understood; only a human playing will tell if the ladder works.
Reels gate status: bot bar (5-15% wins) is now met by the build bot; no single Charm over 80% of wins (not re-measured after packs); NOT met: no human has played the new loop, so "a beginner clears ante 1 unaided" is untested.

## 2026-11-28 Loop batch 4 (part 1): Charm reordering and run info
Built: move buttons (< >) on each owned Charm in the shop with the order shown (1., 2., 3.) and a hint that +mult should come before x mult; run.move_charm with bounds checks. Tested: moving x1.5 before +4 lowers a pair's score, moving it back restores it exactly, ends and bad moves refused, Charm count never changes. Run Info screen (Info button on every screen): every hand with level, chips x mult at its current Scroll level, times played; secret Five Identical hidden until first played; Charms in apply-order; wall size, tables cleared, money. Tested: Pair at Lv 2 reads 40 x 4.
Screenshots reviewed. The Info button had been covering nothing but pushed the header; spacer widened.
Spirit Reels: spec requested from the Design Lead (binding payouts, exact odds, price, abuse risks, bot policy); build waits for it.

## 2026-11-28 Loop batch 4: Spirit Reels built (design lead spec) and measured
Design Lead spec built as written: 3 identical reels of 8 symbols (Circle 1-3, Bamboo 1-3, Dragon, Ghost = 512 outcomes), first spin free, paid spins $2/$3/$4 (max 3), hold one reel and re-spin the other two; payouts: 3 Dragons x2 mult (a temporary Charm, no slot), 3 of a kind +$12, 3 Ghosts +$6 and -1 hand, same-suit 1-2-3 levels a played hand, 2 Ghosts +$3 and -1 hand, a pair +$2 and +1 discard. Effects last one table; hands never below 2. The screen sits between table select and the deal.
Verification: tests/reels_test.gd (48 checks): all 512 combinations classify into exactly 1 / 6 / 1 / 12 / 21 / 147 / 324; 100000 seeded spins within the spec's tolerances; hold, cost ladder, refused spins, every payout's apply side, effects merging with boss rules. Screenshots reviewed (a stale overlay in my screenshot script hid the first render; fixed).
ONE FIGURE IN THE SPEC WAS WRONG: it said holding a number tile gives a pair-or-better 31.25% of the time; exact enumeration gives 23/64 = 35.9%. The test uses the exact value.
Balance (100 runs each, build bot, real shop, same seeds): never spin 9 wins; free spin only 17 wins, money entering a shop $19.2 (was $13.9); free + paid spins (never crossing an interest step) 16 wins, money $15.8, $18.8 spent per run.
By the spec's own pass bar ("win-rate shift under about 5 points and money entering shops up by $3 or less") the Reels FAIL: +7 to +8 points of wins and +$5.3 of money for free spins. Caveat: 100 runs, different random streams per policy (not paired), a swing of 8 is about 2 standard deviations. So this is suggestive, not proven. Ghost cost -1 discard instead of -1 hand: 15 vs 17 wins, no meaningful change, left at -1 hand.
Process mistake: the paid-spin policy was first named reels2, and the sim picks the weaker lookahead bot for any policy name ending in "2": that run showed 1 win and was meaningless. Renamed reelsp and rerun.
Decision pending: the Reels are ON by default (the user asked for them). If they stay, the first lever to test is the pair payout ($2 -> $1), one number at a time.

## 2026-11-28 Full recheck before the art pass
Checks run: all 8 suites (hand 57, table 151, reels 48, ante_ui 70, run 319, ui_smoke 58, seq 22, soak 1530); a new soak test (tests/soak_test.gd) that plays 12 whole runs through the real screen with random legal clicks and checks money >= 0, slot limits, wall >= 40, no softlock, no stuck overlay: clean. Dead-file scan: none; the v1 files (table.gd, level_state.gd, karma.gd, modifiers.gd, ...) are used only by scenes/v1_main.tscn and the old tests and were kept on purpose.
Logic review found two real bugs (each proven with a counterexample, now fixed and tested):
1. best_play kept one example tiles-set per hand type ranked by tile chips only, so with a Circle Banner and [Character 1, Circle 1] it picked the Character tile (6 points) over the Circle (18). The coach and the bots use best_play; it disagreed with a brute-force search on 43 of 300 random hands. Fix: keep every example and score each. New test compares best_play to every subset of up to 5 tiles on 60 random hands with random Charms and boss rules: 0 wrong. My earlier brute-force test had no Charms, which is why it missed this.
2. Raise and Change Suit could merge a kind onto an existing one past the copy cap (8 copies, which made Five Identical reachable). Merges are now capped at 8 total; Duplicate stays capped at 6. A random 400-Fortune test never exceeds 8 copies or drops the wall below 40.
Noted, NOT changed: evaluate() picks the highest hand TYPE, not the highest total (about 12% of random 5-tile plays have a sub-play that scores more). That is Balatro's own rule and the preview matches, so it is intended; the player can select fewer tiles.
Balance after these fixes (100 runs): build bot 9 wins (was 9), build + paid spins 12 (was 16), plain bot 0. Fortune uses fell from about 700 to about 390 per 100 runs because of the merge cap. Empty shops are now 31-36% of shops. Same noise caveat as before.
Audio: mute button (saved), and audio goes silent while the window or tab has lost focus. 
GamePix audit (auditor had no access to the GamePix docs, so every rule is unverified): no external links, SDKs, text input or API keys; canvas 1280x720 canvas_items/expand. Missing: export_presets.cfg, background.jpg loading image, pause-on-ad hook (no ads wired), volume slider and settings screen, GPX.lang wrapping, touch verification, 640x480 legibility. Not built yet.
Code review (second reviewer) still pending at the time of writing.

## 2026-11-28 Code review of the whole new game: three bugs reproduced, fixed, tested
The reviewer found these; I reproduced each with a probe BEFORE fixing (all three were real):
1. Duplicate Charm: take a Charm from a pack, then buy the same Charm from the shop list: the run held 2 (stacking x mult effects). Fixed: owned Charms are refused in the shop and pack picks, and a Charm taken from a pack is delisted from the shop.
2. Wasted pack: $4 for a Charm pack with 5/5 Charm slots (every pick impossible, only Skip left); also the explanation text was never shown in the shop. Fixed: such a pack cannot be bought (button says "No free slot"); shop feedback messages are now shown.
3. Softlock: with a shrunken wall, three 5-tile plays and the discards could leave hand and wall both empty with a hand left, and no button advanced the run. Fixed: a table with no tiles left fails (also when a discard drains the wall). Normal 84-tile tables are unaffected (tested). Reachable via Destroy (wall can fall to 40).
Also fixed: the ? button drew over modal choice screens (now below the overlay); "ANTE 9 of 8" in endless mode (now "ANTE 9 (endless)"); a no-op line; stale comments.
Not changed (low severity, noted): stale references to freed nodes after screen changes are safe only because refresh() and on_select() return early outside the play state; a Ghost on top of the Short Hand boss clamps at 2 hands so the second penalty is invisible; the Fortune picker row wrap only handles up to 22 tile kinds; untyped members. Unused helpers (symbol_name, by_id) kept.
Tests: table 166, ante_ui 73, soak 1728 (now records the game-over screen), plus hand 57, reels 48, run 319, ui_smoke 58, seq 22. All pass.
Condition for calling the game ready for the art pass: met. Open items are balance (empty shops 31-36%) and human feel, which only a person can judge, and the missing GamePix export plumbing.

## 2026-11-28 Art pass, step 1: generated tiles (art sheet pasted by the user; "everything generated, nothing drawn in code")
Decision (user): ALL visuals become generated images; code only places, layers, tints and animates them. Budget up to $30 (user answer). Tiles: "generate flat faces, retry until clean".
What the test generations (about $1.20 so far, 16 images) showed about the pipeline, and what changed because of it:
- The API returns 1024 x 1024 squares only. The sheet's sizes (224x168, 256x96, 2560x1440...) cannot be generated directly; everything is cropped and resized afterwards, and the full-screen felt/cover will have to be stretched or tiled from a square.
- It ignores hex codes: the "#ff00ff" background came out as a dull pink that varies per image (about #e0377d to #e8457f), and colours drift toward it (the red dragon came out hot pink; "blue circles" came out teal). Fixes: cut-out by flood-fill from the border with colour distance (tests/ tools in /tmp/artgen, copy kept at assets/art/tools if needed), and a recolour step for the red dragon.
- It miscounts. Same prompt for "6 circles" gave 8, 8 and 6. I therefore did NOT retry faces until right (unreliable and expensive). I generated ONE blue dot, ONE chunky bamboo stick, three Dragon emblems and ONE blank tile, and the build script pastes exact counts (asserted 1-9 for both suits). All of it is still generated art; this is the fallback the sheet itself names.
- Tilted/3D output: "front view" prompts still returned a tilted tile; the blank tile needed a "perfectly straight-on, flat 2D, no perspective" prompt.
- The first bamboo stick (thin) vanished at real size; a second generation (fat capsule) fixed it.
Result: 21 tile faces in assets/art/tiles, wired into tile_view.gd with a fallback to the old drawn tile if an image is missing. Tests still pass (table 166, ante_ui 73, soak 1566). Real-size contact sheet and an in-game screenshot reviewed.
Honest limits: tiles have no corner numerals (old version had them); Bamboo 3 reads as a single bar; Characters and Winds are not generated (not used on the starter wall); the carved side/red back from the sheet is only the blank tile's own bevel.
Everything else (cards, charms, bosses, Spirit, panels, buttons, cover, felt) is still the old code-drawn look. Next steps need the user's approval of the tile look first.

## 2026-11-28 Art pass, step 2: generated Dice Spirit; Bamboo 3 fixed
User feedback on the tiles: Bamboo 3 looked odd (three sticks in one column read as a bar); everything else fine. Fixed with a one-over-two layout (count still asserted = 3).
Dice Spirit: 5 moods generated (idle, smug, happy, sad, shocked), one identical flat body each (the first idle came out squat and 3D, and the first "blink" frame came out as a different pale die, so both were regenerated or dropped). Blink is not a generated image: the game can flash the smug frame (flat closed eyes). Mood now shows as a coloured glow behind the same body (the old version changed the body colour, which read as a different character). The old drawn face stays as a fallback if an image is missing. Spirit area enlarged (150 -> 230 px).
Tools kept in assets/art/tools: gen.py (image API, key from the environment only), cut.py (pink background removal by flood fill), build_tiles.py (assembles tile faces and asserts counts).
Spend so far about $1.70 (about 43 generations, many were retries). Budget approved: up to $30.

## 2026-11-28 Spirit moods were mostly unreachable (user: "I only saw smug and shocked")
Cause (my event table, not the art): idle was never used, sad was never used (missed target and game over both said SMUG, left over from the old Spirit), happy was overwritten within a second. Fix: Idle = calm screens (table select, Reels, shop); Sad = missed target and run over; Happy = a good hand, a purchase, a Reels win; Shocked = clearing a table, winning the run, and a Ghost on the Reels; Smug = discards, weak hands and a Reels pair. New test drives real play and fails if any mood never appears or its image is missing (it first caught SMUG unreachable in my test path, a test gap, not a game bug).

## 2026-11-28 Art pass, step 3: stretchable pieces tested, 12 Charm icons, card frame
Stretch test (about $0.12): the generated card frame and gold pill button are clean; the black panel needed its own crop.
- Pill buttons CANNOT be 9-sliced as the art sheet assumes (the round caps tear). Method that works: keep the two half-circle caps at fixed size, stretch only the flat middle strip. Verified at four sizes.
- Panels CAN be 9-sliced, but only with the corner pre-shrunk to a small fixed size (about 14 px on screen). With the source corner (about 11% of the image) a small panel turns into a pointed hexagon. Verified wide, tall, square and a thin bar.
- Two of my own checks were wrong first (a crop that took the whole pink image; a "dark pixel" test that matched the outline and boxed the whole card). Corrected by flood-filling the real regions and drawing the boxes on the picture before trusting them. Measured layout is saved in assets/art/ui/card_charm_layout.json: art window 360x384 at (110,76), effect box 408x255 at (86,505) in the 580x840 frame.
- The cut-out tool gained a "holes" pass (clears enclosed background-coloured regions such as the Jade Coin's square hole and the Triplet Seal ring gap) and I cleared the thin pink rim from the card frame edge.
Charm icons: all 12 generated and normalised to a 224x168 window. First pass weak: Dragon Pearl (read as a saw blade), Twin Charm (one tablet, not two), Runner's Charm (four slabs, not three), Triplet Seal and Jade Coin (pink showing through gaps). Fixes: Pearl and Twin regenerated (the second take of Pearl is a real coiled dragon; Twin take A is two separate tablets tied together; take B was rejected because the model drew real Chinese characters on its tiles). Runner's Charm is BUILT from three generated blank tiles plus a separately generated gold arrow, so the count is exactly 3 (a cropped arrow from another image dragged along a cream smear, so a clean arrow was generated).
Not verified: I trimmed what I thought was a stray line above the Dragon Pearl but the trim reported 0 px, so the line may still be there.
Spend so far about $3.80 of $30 (about 75 generations including retries).
Not yet in the game: Charm cards still show as text boxes. Next: build the card from frame + icon + text in the shop, then Scroll, Fortune, pack, boss, Reels cabinet, panels, felt, cover.

## 2026-11-28 Art pass, step 3b: Dragon Pearl line really fixed; Charm cards in the shop
User asked "why haven't you checked" about the Dragon Pearl line. Fair: the trim had reported 0 px removed and I moved on instead of zooming in. Zoom showed the line was still there. Cause: it was a 1024-px full-width line at rows 0-1 (a generator artifact), and my test treated WIDE rows as real content, so it removed nothing. Fix: rows spanning more than 85% of the image width are artifacts and are deleted. All 12 Charm icons were then checked for the same flaw (widest row under 215 px each): only the Pearl had it.
Built: scripts/ui/charm_card.gd draws a Charm as the generated red-lacquer frame + the generated icon + real text (name in its own strip, effect text centred and sized to fit), fixed 132 x 184. Used for owned and for-sale Charms in the shop. Charm ids that differ from icon file names are mapped (chip_charm -> jade_coin, mult_charm -> red_lantern, x_charm -> dragon_seal, pair_charm -> twin_charm, run_charm -> runner_charm, dragon_scroll -> dragon_pearl). Tests: every Charm has an icon, the frame loads, every shop card is exactly 132 x 184, reordering still works (ante_ui_test 86 checks).
Looking at a screenshot caught three layout faults the tests could not: the name overlapped the icon, the effect text was 10 px and off-centre, and icons filled only half the window. All fixed and re-checked in a second screenshot.
Still text-only: Charms in the pack overlay and on the play screen's one-line summary, Scroll / Fortune / pack cards, Reels, bosses, panels, felt, cover.

## 2026-11-28 Art pass, step 4: Fortune / Scroll / pack cards in the shop; 5 boss portraits and 3 frames generated
Generated this round (15 images plus retries): 4 Fortune icons, Scroll / Fortune / Boss card frames, 3 booster packs, 5 boss portraits. About $5.00 spent of $30 in total.
Process mistakes caught by looking, not by tests:
- I added an "artifact line" cleaner (delete rows wider than 85% of the image) and ran it on card frames. It erased the frames themselves, because a card fills the image. The first contact sheets looked like thin slivers. The cleaner is only valid for a small subject with a thin line across it (that was the Dragon Pearl); it must NOT run on frames.
- The red Charm and Scroll packs cut out as empty because the red body is close to the pink background and the "holes" pass removed it. Cutting with a lower tolerance (38) and no hole pass kept them. Rule: red or pink-adjacent images use the safe cut.
- A "Duplicate" icon read 99% fill, which looked like a bad cut; it was a tile that fills its box. The fill number alone is not proof, the picture is.
- The Scroll card layout needed four passes: text overlapped the bottom roller, then the bow, then the effect sentence still overflowed. Final design: the card shows only the name and the big "30 x 2"; the per-level gain ("+20 chips, +1 mult") is a caption under the card.
- Parse errors in my own tests twice from reusing variable names (pk, found); fixed and checked that no name is declared twice in run().
Built: scripts/ui/art_card.gd (generic Fortune / Boss / Scroll card from a frame image, an icon and text, measured layout in assets/art/ui/card_layouts.json, verified by drawing the boxes on each frame), pack images, Scroll icons built by pasting generated tile faces with counts asserted (12 hands). The shop now shows generated art for owned and for-sale Charms, Fortunes, Scrolls and packs. Tests: ante_ui_test 89 (every Scroll, Fortune and pack has art; shop draws the cards; buying still works), table 166, reels 48, soak 1389.
Known weak spots: Duplicate has no see-through second tile; Destroy has a ragged red X and a stray dot that reads like a phone button; the Short Hand clock shows Roman numerals (breaks the no-text rule); Kong is four upright tiles, not the sideways-tile convention; the Scroll name sits close to the bow; wide five-tile Scroll icons are small.
NOT YET USED IN THE GAME: the 5 boss portraits and the boss card frame (table select still shows text for bosses), the Reels cabinet, panels, buttons, felt, cover.

## Art pass, step 5: boss portraits on the table select screen (2026-11-28)
- The Boss Table card on the select screen now shows a generated boss ArtCard (portrait, name, rule text) instead of text. `ante_table.boss_icon(id)` maps ids to files (short_hand -> shorthand.png, circle_ban -> circleban.png).
- Tests: every boss has a portrait; the select screen shows exactly one boss card; the rule test reads the card's effect. ante_ui_test: 91 checks, 0 failures.
- Not yet done: boss icon on the boss table's play screen, felt tint toward the boss colour.

## Art pass, step 6: Spirit Reels frames and Ghost (2026-11-28)
- Generated `assets/art/ui/reel_frame.png` (200x286, lacquer red + gold, interior made transparent by flood fill; window 21,21 to 178,264) and `reel_ghost.png`. `_reel_box` layers symbol under frame; the code-drawn "GHOST" text and boxed panels are gone.
- Not yet: full cabinet, lever, bulbs. Symbol tiles are small inside the window. ante_ui_test 91/0.

## Art pass, step 7: panels and buttons from generated art (2026-11-28)
- `Look.panel()` now uses `assets/art/ui/panel9.png` (generated black/gold panel, 56 px, fixed 16 px corners) as a StyleBoxTexture; ivory Spirit bubble stays a plain box. `Look.button()` uses `btn_{gold,green,red,grey,dead}.png` (36 px, 16 px caps, stretched middle); colour variants are hue shifts of the generated gold button, picked from the old base colour argument. Hover/pressed use modulate.
- Side effect: every panel is now the same black, so the "current table" gold highlight on the select screen is gone. Could add a tint later.
- Still code-drawn: header/plaque/coach strip, score boxes, progress bar, small badges, felt, cover.

## Presentation pass: Balatro layout (2026-11-28, from the "Make it feel like Balatro" doc)
Rules, scores and balance unchanged (hand/table/reels tests and the 12-run soak all pass).
- **Scoring on the table (section 1):** the result popup and "Next hand" button are gone. Played tiles slide up into a played area; each scoring tile bumps and shows a rotated-square badge (+chips blue, Charm +mult/x red above the Charm slot); Chips and Mult boxes in the left panel count live with the rising pitch; the total slams over the tiles, flies into Round score, tiles fly off right, the hand refills from the wall pile, and the table carries on by itself. Any click skips to the exact final numbers. Winning/losing goes straight to cash-out/retry; cash-out slides up.
- **Left panel (section 2):** table name banner (blue/orange/red), boss icon + rule, target in big red, $ per dollar of reward, Round score, live hand name + level, Chips x Mult, Run Info / Options, Hands / Discards, money, Ante and Round. Removed: header, SCORE box + bar, Info/Hands/? buttons, Sound button (now in Options), text counters, Clear, Wall button, discard log. Right-click clears the selection.
- **Table:** 5 Charm slots (owned Charms as small cards, tooltip) with n/5, 2 Fortune slots with n/2, played area, hand fanned on an arc with n/10, buttons Play Hand / Sort Hand (Suit, Number) / Discard, wall pile (tile back + count, click opens the wall viewer).
- **Hint (section 3):** one short strip "Best: ... · 1 tile from ... (... left)"; the tiles that make your best hand glow; selected tiles that will not score are dimmed. Options has Hints ON/OFF (saved).
- **Spirit (section 4):** ~120 px at the bottom of the left panel; its bubble pops out for 3 s then fades.
- **Table select (section 5):** left panel stays; three tall panels rise from the bottom with banner, chip token (boss portrait card for the boss), big red target, $ reward, Select on the next one; later tables dimmed and lower. Both explanation sentences deleted. (No Skip: there are no Omens.)
- **Reels (section 6, partly):** payout list is now a small plaque with short results (odds in its tooltip); the status line stamps under the reels; page text removed. NOT done: cabinet art, lever, sliding in as an overlay, icon payouts.
- **New generated art:** tile back (wall pile), round chip tokens (small/big), rotated-square badge (blue; red is a recolour), and blue/red/orange panel and blue button recolours of the generated black/gold ones. About $0.20 spent; total about $5.3 of $30.
- **NOT done (section 7):** chunky font (needs a font download and licence check), felt ripple shader + CRT (unverified on web), idle sway/shimmer, dimmed modal backdrop with orange Back bar for Run Info/hand guide. Big numbers and titles do use a dark outline now.
- Tests: ante_ui_test 95/0 (old popup and "?" button checks replaced), soak 1749/0.

## Sound system and sounds (2026-11-28)
- **What I did NOT do:** I did not run the Balatro sound files through pitch shift / formant shift / EQ / saturation / convolution. The pack was given as reference only, and a processed copy is still Balatro's recording, which would also make a CREDITS file that says "none of the files are Balatro's" untrue. Instead every sound is synthesised from scratch (`assets/audio/tools/make_sfx.py`, 75 files, same names as the spec, same family numbering; there is no card2). The Balatro pack was used only as a length and brightness target.
- **`Sfx` autoload** (`scripts/audio/sfx.gd`, registered in project.godot): `Sfx.play(name, pitch, volume_db, jitter)`. Families pick a random variant, never the same twice in a row; +-4% pitch jitter except where a ladder sets pitch exactly; at most 4 copies of one sound (oldest stolen); buses Master/Music/SFX/Ambience/Voice with sliders in Options (saved); ducking (-6 dB, recovers over 0.4 s; `win` ducks fully); missing file is silent and warned once. Levels table in `scripts/audio/sfx_levels.gd` (Part 3 values). Every file is normalised to a -1 dB peak offline.
- **Format:** 16-bit mono WAV (this machine's ffmpeg has no libvorbis). Long loops and music are stored at 22.05 kHz to keep the web build smaller (14 MB of sounds total; ogg would be a fraction of that if an encoder is available).
- **Measured, not guessed:** `assets/audio/sfx_measurements.json` (duration, attack, centroid, shape, hit times) is written by the generator from the files themselves. `scripts/audio/sfx_timing.gd` reads it: an animation lasts as long as its sound (at least 0.15 s), its big moment lands on the attack (`_sfx_peak_in` starts a late-peaking sound early), brightness picks the motion style (sharp / bouncy / heavy), level picks the size.
- **Wired in `ante_table.gd`:** deal ladder + cardFan2, select/deselect (card 1.1 / 0.9), discard whoosh, cancel on invalid actions, sort cardSlide, scoring (highlight2 per scoring tile, chips ladder +6% max 1.6, multhit1 +mult, multhit2 + slice1 for x mult, highlight1 slam at 0.9 + 0.2 x intensity, generic1 count-up), whoosh as played tiles leave, fire loops at 1x/2x/4x the target in one hand (started at the same position, faded out when the show ends or is skipped, plus ember particles), timpani/gong at CLEARED, boss shatter + explosion1, boss build-up (dim + shake following the loudness curve) and release, cash-out coin ladder, shop buy/sell/reroll, pack crumple / magic_crumple3, scroll tarot1 + chips2, fortune tarot2 + magic_crumple2 / glass, Reels (lever, result sounds for each payout), options/modals, game over gong 0.75, win, Spirit typing (voice blip every 2 characters, mood pitch) and the bubble paper sound.
- **Tests:** `tests/sfx_test.gd` (29: families, no repeats, jitter, polyphony, missing file, levels, -1 dB peaks of the source WAVs, loops, ducking, sliders, every sound name in code has a file and every file is used or on the waiting list) and `tests/sfx_scene_test.gd` (22: max 4 copies while scoring, the right sounds fire, fire loops start and a skip stops them, cancel on invalid actions, mute, measured timing, timpani peak lands on the CLEARED stamp within 1.5 frames).
- **NOT done:** the three Part 1c items (generated animation frames, sprite sheets, contact sheets, `art/generation_log.md`; no images were generated this step, spend still about $5.3); recorded clips and frame checks (only the timpani stamp pairing was measured in the running scene); boot/title (`splash_buildup`, `introPad1`, `whoosh_long`), `ambientOrgan1` boss bed, gameplay music, Reels cabinet sounds beyond the payouts (spin blur, per-reel stop, near miss), Ghost pack and tile edition sounds (waiting for features); the listening pass (needs the developer, I can't hear).
- Soak test: 0 failures but 1365 checks instead of 1749 because the scoring flow now advances by itself; worth a look if the count matters.

## Quiet Spirit, one-screen shop, motion systems (2026-11-28, from the "Animation, motion and shop spec")
- **Spirit:** it changes mood on every event but only SPEAKS (bubble + voice blips) when the run is lost, when it is won, and in the tutorial (one line per page, with its face). `SPEAKS` list in `spirit.gd`; the end-of-run lines stay up.
- **Shop rebuilt to Balatro's layout (Part 3):** one fixed screen, no ScrollContainer. Charm row + consumable slots stay on top, left panel shows money. Shop panel: SHOP sign (waving letters), red Next Round, green Reroll $n, a dark item tray (2 Charms + 2 Scrolls + 1 Fortune, each with a gold price tab), a Booster Packs bar (2 packs with price tabs) and an empty Talisman compartment. Click an item: it lifts 24 px and a Buy button pops out (Fortunes also get Buy and use; Scrolls read Buy and use); too little money: the price tab shakes and Buy is greyed; full Charm slots: Buy reads No room. Click an owned Charm in the row: Sell $n pops out (dissolves with a gold edge) plus move arrows. Reroll now replaces ONLY the items, never the packs (`ante_shop.gd`). Bought items fly to their slot.
- **Booster pack opening (Part 2):** the pack flies to the centre and shakes twice, the screen tints to the pack's colour (Scroll ivory, Charm gold, Fortune jade), the wrapper bursts into sparks and dissolves, three real cards fan out and flip face-up one by one; pick one (Take button) and it flies to its slot while the others dissolve; Skip dissolves all.
- **Motion systems (Part 1, partly):** `scripts/ui/spring.gd` (spring follower: stiffness 180 / damping 14, panels 260 / 22, lean with velocity, `juice_up`, idle sway, hover lift, selected lift, fake-3D tilt via `assets/shaders/card_tilt.gdshader`), `motion.gd` (dissolve shader helper `assets/shaders/dissolve.gdshader`, burn-in, living text with wave + letter pop-in). Hand tiles and Charm cards now use springs and sway; select/deselect juice; played tiles land with +-3 degrees; table-select chips spin; idle motion halves while scoring.
- **NOT done from the spec:** ink-swirl background, CRT shader, camera breathing/parallax, dust motes, number roll, particle trails to the Chips box, background pulse on the slam, deal animation (tiles fly from the pile and flip), sort ripple, boot/title, boss "!" and tinted blocked tiles, game-over/win panels, video layer, Dice Spirit idle fidgets and glances, glints, the particle presets system, screen shake sized by score. The 3D tilt and dissolve shaders are untested on the web build. No recorded clips or 60 fps measurement yet. No images were generated this step.
- **Tests:** ante_ui_test 122/0 (new: shop has no scroll, 5 items + 2 packs fit, Buy popup, poor = greyed, No room, Buy and use, Sell popup, reroll keeps packs, pack opening and skip, quiet Spirit), soak 1503/0.

## Ink background, CRT, rolling numbers, deal, sort ripple (2026-11-28)
- **Ink swirl background** (`assets/shaders/ink.gdshader`, `scripts/ui/ink_background.gd`): domain-warped fBm on a coarse 320x180 grid (soft, slightly pixelated), three colours, replaces the flat felt. Colours blend over 1 s per screen: select teal, table felt green, boss = the boss's accent + black, shop gold + red, Scroll/Charm/Fortune pack colours while a pack is open, game over grey. On the slam it pulses toward the hand type's colour for 1 s (`HAND_COLOR` in ante_table.gd) and surges faster with intensity. Reduced motion runs it at a quarter speed. A first version drew into a SubViewport and rendered nothing (size 0); it now draws straight on a full-rect ColorRect.
- **CRT** (`assets/shaders/crt.gdshader`, `scripts/ui/crt.gd`, a CanvasLayer over everything): 2 px scanlines every 4 px at 15%, 0.02 barrel curve, 40% vignette, 1 px colour fringing, soft bloom, a roll line every 6 s, +-2% flicker (animation off in Reduced motion). Scanlines get stronger for 0.2 s on the slam.
- **Rolling numbers** (`motion.gd roll`): digits scramble like a reel and settle rightmost first, 0.05 s apart, with a small pop. Used for the left panel's Chips, Mult, money; Round score counts with plain text on purpose (it already counts up). **Particle trails** (`motion.gd trail`): tile to Chips box, Chips and Mult boxes to the slam number, slam number to Round score.
- **Deal:** tiles fly from the wall pile, flip face-up halfway (`tile_view.flip`) and lean via the spring, 0.06 s apart. **Sort ripple:** tiles spring to new spots 0.02 s apart. Table-select chips slowly turn and bob.
- **Measured (desktop, Apple M5, Metal):** idle table avg 7.7 ms/frame, big scoring hand with fire + trails + surge avg 7.0 ms (worst single frame 24.8 ms), Reduced motion 6.9 ms. **This says nothing about the web build** (Compatibility renderer, much slower GPU): the ink, CRT, tilt and dissolve shaders are untested there. If the web build stutters: lower the ink grid, then drop the CRT bloom, then use static scanline/vignette images (crt.gd `set_enabled(false)` + overlay).
- **Still not built from the motion spec:** camera breathing/parallax, dust motes, the Spirit's idle fidgets and glances, glints, boot/title, game-over/win panels, boss "!" and tinted blocked tiles, screen shake sized by score, particle presets, the video layer, generated animation frames, recorded clips.
- Tests: ante_ui_test 133/0, soak 1521/0.

## Fonts, points flow, table cards (2026-11-28)
- Font: Lilita One is the project font (titles, buttons, numbers); Nunito Bold is the body/effect-text font. Both SIL OFL, licences in assets/fonts/.
- Points flow: the big-number slam is replaced by a gold plate that forms at the Chips x Mult boxes (boxes squeeze), arcs to Round score with a gold trail, then a "+N" rises and the Round score counts up.
- Table select: the flat chip tokens are replaced by generated table-picture cards (assets/art/tables/small.png, big.png); all three table cards sway gently.
- Image spend so far about $5.4 of the $30 budget. Web-build performance of ink/CRT/tilt/dissolve shaders is still untested.

## One centre for the play screen; reels spin; redeal fix (2026-11-29)
- TABLE_CX (`table_cx()` in ante_table.gd) is the centre of the area right of the left panel. The hand fan, played row, hint bar, "10/10" count and button row all centre on it. Tile x positions come from `group_centre_x(cx, n, i, w, spacing)`, recomputed whenever the count changes; the fan adds arc and tilt on top. Tiles pivot on their centre.
- The wall pile moved out of the button row into the bottom-right corner (overlay, anchored), so it cannot pull the buttons off centre.
- `tests/centre_test.gd` checks hands of 1-10, played rows of 1-5, hint bar, count and button row against TABLE_CX within 2 px.
- After a play or discard only the new tiles fly in (no full redeal). The Spirit Reels free spin now animates: reels scroll and stop left to right with bounce and clunk; the result is decided by the logic first.
- Hands guide: hand name and level note split onto two lines so they no longer collide with the tile strip.

## Web build foundations (2026-11-29)
- Export preset `Web` (single-threaded, Compatibility renderer, custom shell with branded loading bar, GamePix SDK first, `touch-action:none`, viewport `user-scalable=no`, excludes tests/docs/raw art/tools/*.md/*.zip incl. the Balatro reference zip).
- `Platform` autoload wraps GamePix through JavaScriptBridge (no-ops on desktop): `loaded()` after the first frames, `gameStart()` once on the first table, pause/resume that freezes the tree and mutes buses (safe to repeat), also on `visibilitychange`. Focus loss no longer mutes.
- `scripts/platform/save.gd`: settings go to localStorage key `mahjong_settings` on web (files on desktop), never `user://` on web, never enumerated.
- Fortune pack art replaced: the fortune-stick cup (temple fortune-telling) is now a fortune cookie. Old art kept at assets/art/_raw/fortune_pack_old_stickcup.png. About $0.08 spent (2 images).
- Still open: portrait layout, quality setting, run save/continue, WebP/Ogg size work, Safari/mobile checks, GamePix test area.

## Portrait layout overhaul & mobile responsive pass (2026-11-29)
- Top bar rebuilt as a clean 4-row grid across full 688 px width:
  - Row 1: Table name banner (left ~60%), Money box ($ in big gold), Dice Spirit (64 px right).
  - Row 2: Score at least + target + reward (left 1/3), Round score (middle 1/3), Hands & Discards (right 1/3).
  - Row 3: Hand name + level (left 1/3), Chips x Mult boxes (right 2/3).
  - Row 4: Ante 1/8 · Round 1 (left), Run Info & Options buttons (right, height 48 px).
  - Big numbers (target, round score, chips, mult) >= 32 px. Smallest text 14 px. Tested 5-digit targets (12,000, 99,999) without clipping.
- Safe margins: 16 px enforced on all four sides (left, right, top, bottom). Wall pile positioned in bottom-right corner inside the 16 px margin.
- Slots row: 5 charm slots + 2 fortune slots centered across 688 px with counts ("0/5", "0/2") centered underneath.
- Hand fan: tiles made ~21% bigger in portrait (width 68 px, height 97 px, lift 17 px). 10 tiles with -4 px overlap step fill the 688 px width with a gentle fan arc.
- Green Dragon tile: recolored and brightened from dark forest green (~[41, 72, 54]) to vivid emerald/jade ([36, 138, 62] body, [58, 186, 92] highlights) with crisp dark outline. Cleaned up stray pink artifact. Reads clearly at small mobile size.
- Touch targets: Play Hand & Discard buttons are 74 px tall. Sort Hand box Suit & Number buttons are 48 px tall (meets >= 48x48 px touch target rule).
- Verified with screenshots at 720x1280 (base portrait), 390x844 (iPhone), and 412x915 (Android): no clipping, no elements touching screen borders, all numbers readable, no gap larger than one tile height.

## Web Audio autoplay fix (2026-11-29)
- Fixed silent audio in browser web export: modern browsers create Web Audio AudioContext in 'suspended' state under Autoplay policy. Godot engine does not attach user gesture resume listeners to DOM input events.
- Updated `web/shell.html` and `build/web/index.html` with an AudioContext interceptor that records all AudioContext instances and automatically resumes suspended contexts on first user interaction (`click`, `pointerdown`, `mousedown`, `touchstart`, `keydown`).
- Updated `scripts/platform/platform.gd` to also invoke `window.__resumeAllAudio()` on game resume.
- Rebuilt Web release export and `build/mahjong_roguelike_web.zip`. Verified via CDP that AudioContext transitions from 'suspended' to 'running' on first interaction.
