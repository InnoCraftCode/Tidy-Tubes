# Letter Loom: game design document

Working title (name availability on Google Play NOT checked yet). Started 2026-11-24.
Target: casual word-puzzle players in the USA and the UK, 35+, portrait, one hand, short sessions.
Money: AdMob rewarded videos and paced interstitials, no in-app purchase (same policy as Knotlight).

## 1. The game in one sentence
Rows of letters hang on a loom; every column slides up or down as a loop; slide the columns
until **every row reads a word**.

## 2. Rules (code: `src/logic/`)
- A board is `rows` words of `cols` letters. Each column is a loop: what leaves at the bottom
  comes back at the top.
- One **move** = one column released on a new position (any number of steps).
- A row that reads a word lights up at once (honey-gold tiles). Lit = word is the only rule the
  player must read.
- The level is won when all rows are lit. **Any** words the list knows are accepted, not only the
  designed ones, so the player is never told "right, but not the word we wanted".
- **Par** = the fewest moves that win (exhaustive solver, 3125 positions at most). The hardest
  possible par is `cols - 1`.
- Stars: 3 at par, 2 within two moves of par, 1 otherwise. A hint costs 2 moves.
- Hint: one column travels to its place and is pinned (teal dot).

## 3. Progression
**Superseded on 2026-11-30 by level rules version 2** (README, `puzzle_gen.gd`): waves of ten, word decks, four
twists (nail 22, tie 42, veil 72, mirror 112), 12 themes, weekday dailies. Board sizes below still hold.

| Levels | Board (rows x letters) | Purpose |
|---|---|---|
| 1-3 | 3 x 3 | learn to slide |
| 4-12 | 3 x 4 | first real words |
| 13-30 | 4 x 4 | more rows to watch |
| 31-60 | 4 x 5 | longer words |
| 61+ | 5 x 5 | endless campaign |

Every level comes from its number (`PuzzleGen.level`, `SeedRng`): no level files, endless,
identical on every phone. **Append-only rule**: never reorder the word files or change the
generator formulas, or existing levels change.

**Tied columns (built)**: from level 81, one level in three has two columns joined by a cord;
they slide together and count as one move (`LoomState.group`, solver and generator aware).

Later mechanics (not built), each with its own solver support: a frozen column, row slides on small boards, a hidden
letter revealed when its row lights up, themed boards (all words about food, travel...).

## 3b. Long-term goals (built 2026-11-25, v0.4.0)
- **Tapestry**: every star is one stitch (campaign stars + daily stars). Stitches fill a picture
  in a fixed scattered order; a finished tapestry pays 100 coins + 2 hints and joins the gallery.
  Five hand-drawn pictures (Heart 8x8, Teacup 10x10, Cottage, Sailboat, Purl 12x12), then
  generated quilts forever (`src/logic/tapestry.gd`, never reorder PICTURES).
- **Bonus words and word book**: a row that reads a real word nobody planned is a bonus word,
  +2 coins the first time it is ever found, kept in the word book.
- **Definitions**: tap a word after a win, or in the word book (WordNet 3.0, 9396 words).
- **Themed boards**: every 10th level from 20 (Animals, Kitchen, Garden, Travel, Weather, Music).
- **Undo**: free, back one move; the move still counts for the stars; not across a hint.

## 4. Daily puzzle
One 5 x 5 per UTC day, the same for everyone (`PuzzleGen.daily(day)`). Only the first win of the
day counts. The win card copies a spoiler-free result to the clipboard:

    Letter Loom #20500
    ⭐⭐⭐  4 moves (par 4)

The share text also carries one emoji line per move (🟨 = row is a word, ⬜ = not yet, 💡 = hint),
never the letters. This is the main free acquisition channel in the US/UK word-game audience.
- **Past puzzles** (last 28 days, calendar): open with a rewarded video or 30 coins; first win
  pays 15 coins; never changes the streak.
- **Streak**: one missed day can be saved the next day (rewarded video or 60 coins), offered
  once per session on the home screen.
- **Daily reminder**: one local notification a day at 19:00 local time for the next 7 days,
  skipped when today's puzzle is done (`ReminderPlan`, LoomReminders Android plugin in
  `android-plugin/` -> `addons/loom_reminders/`). Permission asked after a win, never at start.
  Setting "Daily reminder" turns it off.

## 5. Online play with Google services (requested 2026-11-24)
What Google offers today, to verify on the official docs before each step:

| Step | What the player gets | Google service | Needs from the owner |
|---|---|---|---|
| A (built) | Same daily puzzle for everyone, result to share | none (deterministic seed) | nothing |
| B | Daily and weekly **leaderboards**, friends' scores, achievements, cloud save | Play Games Services v2 (already wired in Knotlight: plugin + `PlayGames` autoload to reuse) | Play Console app, PGS project, leaderboard and achievement ids |
| C | **Challenge a friend**: a link or code opens the same puzzle, both scores compared | none for the puzzle (seed in the link); PGS friends optional | nothing, or an App Link domain |
| D | **Live 1-v-1 duel**: same board, first to finish wins, matchmaking | Firebase (Auth with Google sign-in + Realtime Database or Firestore) | Firebase project, security rules, Data safety and privacy policy updates, a monthly quota to watch |

Important: Play Games Services no longer has real-time or turn-based multiplayer APIs (Google
removed them in 2020), so "online with a Google service" means leaderboards (B) or a Firebase
back end (D). Recommended order: A, B, C, then D only if retention numbers justify a server.
All online code goes behind one interface (`OnlineService`, to write in step B) with an offline
implementation, so the game always works without network or sign-in.

## 6. Words (see `data/words/NOTICE.txt`)
- **Design words** (`words3/4/5.txt`, hand-made, common, family friendly): what levels are built
  from. No proper nouns, no US-only spellings. Append only.
- **Accepted words** (`accept4/5.txt`, 3858 + 8585 words): built by `tools/build_accept_lists.gd`
  from the ENABLE list (public domain; status to re-confirm before the first release) minus
  `blocked.txt`. US and UK spellings are both in it (COLOR, FIBRE, GRAY, GREY...).
- Three-letter boards (levels 1-3) accept the hand-made list only: ENABLE's 972 three-letter
  words would light up 1 random row in 18 with words nobody knows, on the teaching levels.

## 7. Look and feel
Warm daytime paper and wood (Knotlight is night and light: the two games must not look alike).
White tiles, honey-gold when lit, teal for actions. Baloo 2 for titles and letters, Nunito for
text (both OFL). Motion: column follows the finger, settles in 120 ms, lit rows pop, stars land
one by one. To add with the Knotlight quality bar: mascot, sounds (soft, see the workspace
rule), haptics, win celebration, music.

## 8. Ads and economy
- **Coins** (soft currency, no purchase): first clear pays 10 / 15 / 20 by stars, a replay pays
  only the improvement; the daily pays 40 + 5 per streak day (capped at 7 days).
- **Hints**: 3 free at the start; then a rewarded video or 40 coins.
- **Rewarded** (always the player's choice, granted once after the SDK confirms): a hint,
  double the coins on the win card.
- **Interstitial**: only when leaving the win card of a campaign level, from level 11 on, every
  2nd win at most, never within 90 s of another full-screen ad, never around the daily result
  (`AdPacing`, tested).
- Everything goes through `AdProvider`. Today: debug builds show a labelled fake ad
  (`DebugAdProvider`), release builds show **no ads** until the AdMob plugin is wired (reuse
  Knotlight's Android plugin; needs AdMob app and unit ids from the owner).

## 8c. Style shop and polish (v0.5.0, 2026-11-25)
- Style shop (coins only, cosmetic): 7 Purl colours, 5 tile styles, 5 backgrounds (150-350 coins).
  Lit rows stay honey in every style (tested), so "lit = word" is never hidden.
- Feel: gradient buttons that sink on touch and spring back, cross-fading screens, popups with
  overshoot, an animated opening instead of Godot's logo, a shared drifting backdrop, a wave across
  each new word with sparkles and a glow, combos ("Double!") with a small shake, bonus coins that fly
  to the wallet, rolling counters, stars that spin in with sparkles, Purl moods (surprised, wink,
  rosy cheeks), tapestry stitches that appear one by one. All of it stops with "Calm animations".
- Effects are drawn with the canvas API in a few dozen draw calls (no shaders, no GPU particles):
  the game targets low-end phones and the Compatibility renderer.

## 9. Roadmap
1. **Phase 0 (done 2026-11-24)**: rules, solver, generator, daily, save, playable screens, tests.
2. **Phase 1 (done 2026-11-24, v0.2.0)**: soft procedural sounds, haptics, Purl the yarn-ball
   mascot, guide on levels 1-10, confetti, board that makes room for the win card, level list,
   settings (sound, vibration, calm animations), coins and hints, ad interface with the debug
   provider and pacing, app icon (provisional), Android debug export, smoke test.
3. **Phase 2a (done 2026-11-24, v0.3.0)**: accept dictionary, tied columns, music loop
   ("Morning Loom", `tools/make_music.gd`), privacy policy draft (`docs/privacy-policy-draft.md`).
   **Phase 2c (done 2026-11-25, v0.4.0)**: tapestry, bonus words + word book, definitions,
   undo, emoji share grid, past puzzles, streak saving, themed boards, daily reminder,
   large letters and high contrast settings, Gradle build with the portrait feature optional.
   Phase 2b (needs the owner's ids): real AdMob plugin (reuse Knotlight's), consent (UMP),
   Firebase Analytics/Crashlytics.
4. Phase 3: online step B (Play Games leaderboards), store kit, name check, release.
5. Phase 4: online steps C and D.
