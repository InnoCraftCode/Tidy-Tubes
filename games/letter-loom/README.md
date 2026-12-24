# Purlword (folder letter-loom, working title Letter Loom)

Word puzzle for the US/UK market: slide columns of letters until every row is a word.
Godot 4.7.2 project, version 0.5.0 (polish pass: premium buttons, transitions, effects, style shop): **complete offline game** (campaign with themed boards and tied columns, daily puzzle
with past puzzles and streak saving, tapestry, word book with definitions, undo, hints, coins, sounds,
music, daily reminder, accessibility settings); real ads and the online services are not wired yet.
Design and roadmap, including the online plan: [docs/01-game-design-document.md](docs/01-game-design-document.md).
Separate game: do not mix code or art with Knotlight or Tidy Tubes (only techniques are reused).

| Path | What |
|---|---|
| `src/logic/` | Rules without any Node: `LoomState` (board), `LoomSolver` (par, hints), `PuzzleGen` (levels and daily from a number), `SeedRng` (frozen generator), `WordList`, `Scoring` |
| `src/logic/economy.gd`, `ad_pacing.gd` | Coins and hint prices; when an interstitial may show |
| `src/ads/` | `AdProvider` interface (base = no ads) and the labelled fake `DebugAdProvider` |
| `src/autoload/` | `Game` (word list, progress, wallet, settings, ads, atomic JSON save), `Sfx` (soft procedural sounds) |
| `src/logic/tapestry.gd`, `reminder_plan.gd` | Tapestry pictures and stitch order; when the daily reminder fires |
| `src/logic/styles.gd` | Style shop catalogue (Purl colours, tiles, backgrounds). Ids are saved: never rename |
| `src/ui/button_art.gd` | Gradient buttons with a depth edge, painted once into 9-slice textures |
| `src/ui/` | `main.gd` (screen switch with cross-fades, shared animated backdrop, press feel on every Button), `splash_screen.gd` (opening), `style_screen.gd` (shop), `home_screen.gd`, `levels_screen.gd`, `loom_screen.gd` (the puzzle), `archive_screen.gd` (past puzzles), `tapestry_screen.gd`, `words_screen.gd`, `dialog.gd`, `look.gd` (colours, fonts, tiles, tapestry, coin, Purl) |
| `src/autoload/reminders.gd` | `Reminders`: talks to the LoomReminders Android plugin (no-op on desktop) |
| `android-plugin/` | Java source of LoomReminders (`.\gradlew.bat assembleRelease assembleDebug`, copy the aars to `addons/loom_reminders/bin/`) |
| `android/build/` | Godot Android build template (git-ignored). Hand edit: `screen.portrait` optional in `src/main/AndroidManifest.xml`, re-add after reinstalling the template |
| `data/words/` | `words<N>.txt` design words (**append only**: their order is part of every level), `accept<N>.txt` accepted words, `blocked.txt`, `NOTICE.txt` (sources) |
| `tools/` | `build_accept_lists.gd` (accept lists from ENABLE), `build_definitions.gd` (definitions from WordNet), `make_music.gd` (music loop) |
| `tests/run_tests.gd` | Headless tests: words, rules, solver, 150 generated levels, themes, tapestry, share grid, reminders, progress (5434 checks) |
| `tests/smoke_screens.gd` | Plays levels, hints, wins, dialogs headless. Run it with a time limit: a script error never quits Godot |
| `tests/smoke_input.gd` | Real taps through the viewport: the home screen still answers after a page or a dialog, a tap during a slide does nothing (regression of 2026-12-10) |
| `tests/ad_watchdog.gd` | AdMob provider with a fake plugin: an ad that never shows still releases the game (no reward), one full-screen ad at a time (~12 s) |
| `tests/capture_screens.gd` | Renders 15 screens to PNG (needs a window) |
| `tests/make_icon.gd` | Renders the icon and Android launcher layers into `assets/icons/` |

```powershell
$g = "$env:LOCALAPPDATA\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
& $g --headless --path . --import                                   # after adding a class_name script
& $g --headless --path . --script res://tests/run_tests.gd          # tests
& $g --path . --script res://tests/capture_screens.gd -- C:\temp\loom   # screenshots
& $g --path .                                                       # play on the desktop
& $g --headless --path . --export-debug "Android Debug" build\letter-loom-debug.apk   # first time: add --install-android-build-template
adb wait-for-device; adb install -r build\letter-loom-debug.apk      # Godot's export restarts adb
```

The interface is fixed left-to-right in `main.gd`: on a right-to-left phone Godot mirrored the tool bar
off screen (seen on the emulator, 2026-11-24). Revisit when the game is translated.

## Purlword 1.0.0 (2026-11-25)

The game was renamed **Purlword** ("Letter Loom" is taken on the stores). Folder, internal plugin
names (LoomReminders, com.ben.laama.letterloom.* Java packages) keep the working title on purpose.
Package id: **com.ben.laama.purlword** (final once uploaded).

- **Map** (`src/ui/map_screen.gd` + `src/ui/map_world.gd`, rules in `src/logic/map_scenery.gd`): a journey,
  pages of 60 levels = one day (sunrise to night in the sky band, tint over the land), chapters of 10 =
  six landscapes (gardens + fountain, woods, lake + river + bridge, village, windmill farm, shore +
  lighthouse), props from the page seed, birds, clouds with parallax, butterflies, ducks, smoke, night
  lights and fireflies; a glide up to the level to play on opening. Review: `tests/capture_map.gd`.
- **Home = the map** (2026-11-26): `home_screen.gd` embeds a `MapScreen` (`embedded = true`: taller sky
  band, page can scroll 220 below level 1, no Home button) and draws over it the star/coin pills, the
  gear, then a bottom bar with Play + Daily and Past / Tapestry / Words / Shop. `main.show_levels()`
  now opens the home. Review: `tests/capture_home.gd`.
- **Level rules version 2** (2026-11-30, owner: nobody plays yet, levels may change): waves of ten levels
  (`PuzzleGen.WAVE`), words dealt from shuffled decks (everyday words first), twists `nail` (22), `tie` (42), `veil` (72)
  and `mirror` (112), two at once on peaks from 90, 12 themes, dailies from easy Monday to expert Sunday.
  `LoomSolver` prunes by word beginnings (0.4 ms a level on average on the dev PC). Measure: `tools/level_report.gd`.
  Review: `tests/capture_twists.gd`. After the first public release: append only. Old sources:
  `backups/2026-11-30-purlword-levels`. Any older text in this file about levels 81+ ties is superseded.
- **Word Rush, word families, talking Purl** (2026-11-29, owner: "add more in the game, attractive"; not in an
  AAB yet, next versionCode 13): `rush.gd` + `rush_screen.gd` (90 s of small boards, from level 10, coins capped
  a day, no ads inside, extends LoomScreen), `collections.gd` (six families, three goals each, cards above the
  word book, claims need a connection), `purl_talk.gd` (speech bubbles), the last row glows, rows play a rising
  tune, "Perfect!" win and three celebrations. A test freezes levels 1-120 and 30 dailies (`FROZEN`): it must
  only change on purpose. Review: `tests/capture_rush.gd`.
- **Daily reasons to come back** (night of 2026-11-27, all pure + tested, claims need a connection):
  star chests every 50 stars (`star_chests.gd`), three daily missions with a bonus chest
  (`missions.gd`, page `missions_screen.gd`), a lucky wheel with one free spin a day and two video spins
  (`lucky_wheel.gd`, page `wheel_screen.gd`). Four round offers on the left of the map (free coins, gift
  chest, star chest, missions) and the wheel on the right. Reviews: `tests/capture_missions.gd`,
  `tests/capture_wheel.gd`.
- **Full style shop** (2026-11-26, owner: "fill the store with skins and animations, maps too, hard to get"):
  five tabs (Purl, Effects, Tiles, Board, Map) over a scrolling, clipped card grid. 15 Purls (patterns
  polka, stripes, rainbow, gold glint, galaxy), 8 effects drawn around Purl everywhere (`Look.purl_fx`:
  sparkles, hearts, bubbles, petals, shooting stars, golden aura, comet trail), 10 tiles, 8 boards, 5 map
  themes (Spring, Autumn, Winter, Candy land, Twilight: ground + leaves + hills + weather, `MapWorld._g`,
  `_weather`; a new theme re-records the chunks). Rare items cost 2000-6000 coins and wait for a level
  (`Styles.level_of`, tested). Offline, the side offers say "Connect" (as in Tidy Tubes).
- **More ad revenue, within the rules** (2026-11-26, `src/logic/gifts.gd`, tested): home side offers on
  the left of the map: free coins (+25 per rewarded video) and a gift chest free every 3 h (online; a
  video doubles it or opens it early), 6 opt-in videos a day at most; the anchored banner also on
  Past puzzles, Word book and Tapestry (`Game.want_banner` / `release_banner` keep it shown while any
  screen wants it). Interstitial rules unchanged (every 2nd win from level 6, 60 s apart).
- **One continuous road** (2026-11-26, no page buttons): level n at content height
  MARGIN_BOTTOM + (n - 1) x STEP; every 60 levels is a day (dawn to night, "Day N" for the level in
  the middle of the screen), every 10 a chapter (`MapWorld.biome_c`). The road runs to the end of
  the current day. `MapWorld` makes days lazily (`_day(p)`, same seeds) and chunks around the screen
  (dropped 6 screens away); `world.reset()` when the size or the road length changes. A
  "Level N ^/v" pill glides back to the level to play. Review: `tests/capture_map.gd` (day 1 into day 2).
- **Pages slide** like a native app (`main._slide`): from the home screen a page comes in from the
  right over the home (which drifts left and dims), back slides it out; the home screen is parked,
  not rebuilt (`main.parked`, `HomeScreen.refresh()`). Puzzles and the splash keep the cross-fade.
- **Settings page** (`settings_screen.gd`): grouped cards, sliding switches, Credits / Privacy rows
  with a chevron, the version; the gear opens it (`main.show_settings()`).
- **Modern navigation** (2026-11-26, owner: "the bottom menu is very classic"): floating Play pill, then a
  floating rounded tab bar of bare icons (`IconButton` skin `flat`: Past, Tapestry, Words, Shop) with a
  raised gold Daily button in its centre (glow while today is not played, streak tag). Every inner
  page (Past, Tapestry, Words, Shop) has a round back arrow at the top left (`Look.icon("back")`)
  instead of a big Home button at the bottom; their content uses the freed space.
- **Star gates** (2026-11-26, `src/logic/star_gates.gd`, tested): chapter c (10 levels, 0-based)
  opens with c x 18 stars in total (1.8 per level, 2 a level always passes), or for good with a
  rewarded video or 120 coins (`Game.gates_opened`, saved). A chapter the player already won a level
  in stays open (old saves). Map: rope + padlock over the chapter's first level and "★ have / need"
  on its banner; Play becomes "Unlock - N stars"; map tap, Play and Next level open the gate
  dialog (`main.offer_gate`). Review: `tests/capture_gate.gd`.
- **Map performance** (2026-11-26, "pretty but heavy"): the still scenery (ground, grass, road,
  bridge, trees, houses, set pieces) is recorded once per screen-high chunk into Node2D chunks
  behind the MapScreen (`MapWorld` mode `STATIC`, `show_behind_parent`) and only moved on scroll;
  each frame redraws only what moves (mode `LIVE`: butterflies, fountain, ducks, sails, smoke, sea,
  river, clouds, birds, glows, sky). Tree sway was dropped. Desktop draw time 4.6 -> 1.4 ms idle,
  6.4 -> 1.4 ms scrolling (`tests/bench_map.gd`). The splash builds the home behind itself
  (`main.prepare_home()`) and shows a 0-100 % loading bar until every chunk is recorded
  (`tests/capture_splash.gd`; 8 s cap).
- **Music**: two loops (`morning_loom` menus, `puzzle_steps` levels) cross-faded by `Music.play()`.
- **Ads** (owner's choice: every format): `PurlwordAds` Android plugin (`android-plugin/`, GMA Next-Gen
  1.6.0 + UMP 4.0.0, API checked with javap): rewarded, interstitial, anchored adaptive banner, app open.
  Rules in `src/logic/ad_pacing.gd` (tested). Release builds need `admob_ids.cfg` (git-ignored):
  `[admob] app_id, rewarded, interstitial, banner, app_open`. Without it: **no ads at all**.
- **Reminders**: 1 min after leaving, then every 3 h, never 00:30-06:30 (`src/logic/reminder_plan.gd`).
- **Store kit**: `play-store/purlword/` (listing.json en-US/en-GB, 8 captioned screenshots from`n  `tests/capture_store.gd`, icon + feature graphic from `tests/make_icon.gd` (plum brand, 2026-11-26), data safety, app content, privacy policy page,
  release notes, Word listing). Validate: `tools/store/validate-store-assets.ps1 -Game letter-loom -KitDir play-store\purlword`.
- **Release**: upload key `purlword-upload.jks` (alias upload, RSA 4096, PKCS12, SHA-256
  F9:82:22:F8:73:35:DD:8F:20:2C:25:80:A9:A0:21:89:EE:1D:1F:70:7A:62:88:E2:7E:DB:65:59:99:6C:71:D2),
  password only in the git-ignored `release-signing.properties`. **Back both files up**: losing them
  blocks every update. Export with the `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables (see Knotlight's
  release plan), preset "Android Release" -> `build/purlword-release.aab`. versionCode bumps every build
  (1.0.0 = 14 on 2026-12-02: Firebase Analytics + Crashlytics; 13 on 2026-12-01: privacy policy link in Settings, Word Rush, level rules v2; 10 with the plum icon; 9 had the cream icon; 8: 6 had the map opening on the wrong levels, 7 the old flat look; neither uploaded).

Credits to show before release: WordNet licence (`data/words/WORDNET-LICENSE.txt`), fonts (OFL).

Not done yet (see the roadmap in the design document): real AdMob plugin and consent, name availability check, release preset and upload
key, store kit, Play Games leaderboards, Firebase.

## 2026-12-14: sharper look, richer icons, more ads (AAB 1.0.2 = versionCode 16)

- **1080p**: the game already draws at the phone's own resolution; button skins are now painted at
  3 texels per unit (`button_art.gd`, `HiResBox`) and every `tests/capture_*.gd` renders 1080 x 1920.
- **Icons**: `Look.grad_poly / grad_rr / orb / gloss` shade the icons (light from above, rim, gloss)
  instead of flat fills; new coloured bar icons, gold star chest, target for missions.
- **Ads (owner: more ads)**: interstitials from level 4 (was 6), 45 s apart (was 60), also after a
  Word Rush run; banner from level 2 (was 4); app open ad past level 5, after 15 min away, at most
  one an hour (was level 10, 1 h, 4 h). `EVERY_WINS` stays 2 (AdMob guidance). GDD section 8 still
  shows older numbers.

## 2026-12-23: AAB 1.0.11 = versionCode 25 (10 languages, menus and puzzles: i18n/<code>.json + Tr, data/words/<code> built by tools/words, CC BY-SA; first-launch language card; Look.GLASS: frosted glass everywhere (frost.gdshader blur, glass keys and tiles, glass board, Nunito 900); Daily countdown). Next 26.

## 2026-12-23: AAB 1.0.10 = versionCode 24 (modernised: Look.card and Look.bar give every page the drawn ink-line look, map side offers in two docks, springy line settle and word flash, new win card with a honey header, reward chips and one main button). Next 25.

## 2026-12-22: AAB 1.0.9 = versionCode 23 (hand-drawn 2D look: Look.ART_3D false, 52 pictures rendered by tools/blender/render_drawn.py into assets/icons2d with cartoon shading and an ink line, drawn menus, new icon, feature graphic and store screenshots). Next 24.

## 2026-12-22: AAB 1.0.8 = versionCode 22 (rules v3: rows slide left and right as well as columns, every level changed once at the owner's request; 5 difficulties in Settings, Normal = the designed campaign). Next 23.

## 2026-12-21: AAB 1.0.7 = versionCode 21 (map: sky colour fills the top safe margin, clouds pass over the road at 45 %, shade under Play and the bar; Back closes an open card before leaving the game, except in Rush). Next 22.

## 2026-12-15: AAB 1.0.6 = versionCode 20 (fix: board and tools did not follow the real banner height, tools hidden under the ad; found on the owner's phone). Next 21.

## 2026-12-14: AAB 1.0.5 = versionCode 19 (2.5D pass: docs/AUDIT.md + docs/PLAN.md; safe area, sunk board, cast shadows, 3D wheel and Purl; not uploaded; 18 = 1.0.4, 17 = 1.0.3). Next 20.

## 3D-rendered icons (started after the 1.0.2 AAB, shipped in 1.0.3)

`tools/render_icons_3d.gd` (needs a window) builds each icon as a small 3D model from primitives,
lights it and saves `assets/icons3d/<kind>.png` (256 px, transparent, imported with mipmaps: after a
first import set `mipmaps/generate=true` in the new `.import` file and import again). `Look.icon3d()`
serves them; `Look.icon()` and `Look.coin()` draw the picture when it exists, the vector icon otherwise.
Done: coin, star (HUD), both chests, calendar, tapestry, book, bag, target, wheel, stopwatch body,
letter tiles (grey model tinted by the tile style: `Look.tint`, `ButtonArt.picture`), map level buttons,
trees, pines, bushes, rocks, haystacks, houses (3 aligned layers: body, tinted roof, lit windows), windmill tower, lighthouse, fountain, clouds (`Look.sprite`).
Also 3D since 2026-12-14: home, back, gear, undo, restart, bulb icons, the two loom bars (`Look.beam`), the veil yarn ball; Purl keeps its drawn face over a shaded body.
Backdrop (all screens) since 2026-12-14: smooth gradient, soft lights (`Look.glow`), out-of-focus yarn balls, 3D floating tiles. Map ground: edge shading, soft hills, 3D grass tufts, shaded road.
More map props in 3D (after the 1.0.3 AAB): fence, lamp, parasol (2 layers), palm, bench, log, mushrooms, flowers, boat, bridge, well, duck.
Still vector: big wheel screen, reeds, starfish, fields, deer, river and sea.

## 2026-12-25: AAB 1.0.17 = versionCode 32 (new icon and feature graphics). Next 33
- `tests/make_icon.gd` redrawn: Purl big in front of a golden P tile on a violet to pink sunburst; the feature graphic spells PURL / WORD in tiles, with the headline of each Play locale (14 files). `-- <dir>` renders a trial elsewhere.

## 2026-12-24: AAB 1.0.16 = versionCode 31 (words filtered, coin counters that fit, new store screenshots). Next 32
- `tools/words/not_in_levels.json`: about 300 vulgar, violent or political words of the 9 other languages never build a level. Each was replaced IN PLACE by a word of the same length, so every other level stays the same; a player may still form most of them. Tested per language.
- `tests/capture_store.gd -- <kit> <lang> tablet`: tablet-7 and tablet-10 sets (JPEG).
- `tests/capture_store.gd` rewritten: a colour per picture, tilted phones, Purl, a yarn thread across the 8 pictures; one run per language writes all its locales. Headlines: `captions` in `play-store/purlword/tools/listing-translations.js` (`\n` = line break, `*gold*`). Boards are hand-picked per language in `PICKS`: the dictionaries hold awkward words, check the boards after any change.
- The star and coin pills (map, level, Word Rush) grow with the number: `Look.counter_w`, `Styles.money`.

## 2026-12-24: AAB 1.0.15 = versionCode 30 (a smooth shop). Next 31
- The shop's cards and preview are pictures (`Baked`), painted again only when something on them changes: 323-444 draw calls
  a frame became 79. Icons in the cards are still; the worn Purl above stays alive. Reuse `Baked` for any page full of cards.

## 2026-12-24: AAB 1.0.14 = versionCode 29 (a fuller, more expensive shop)
- 93 styles (was 46): new Purl patterns (leopard, marble, lava, pearl, gems, diamond, royal with a crown), effects, tiles,
  backgrounds and map themes with their weather. Prices 300 to 60 000 coins (was 150 to 6 000); already bought styles stay owned.
- Ranks by price (`Styles.rank_of`): rare 4 000, epic 10 000, legendary 25 000. Render with `tests/capture_shop.gd`.

## 2026-12-24: AAB 1.0.13 = versionCode 28
- Video coins (free coins, doubled chest) are paid before the save, so closing the game no longer loses them.
- The opening screen waits up to 3 s for an app open ad that is due and still loading (`Game.hold_opening`).

## 2026-12-24: AAB 1.0.12 = versionCode 27 (more ads, lighter drawing; 26 skipped by the owner; replaced by 28)
- **Ads (owner: more ads)**: app open past level 3, after 5 min away, every 30 min at most (was 5 / 15 min / 1 h);
  banner during Word Rush; opt-in videos: 10 free-coin videos a day (was 6), 4 wheel spins (was 2), and 30 more
  seconds once per Word Rush run. Interstitials unchanged: one per two wins is AdMob's limit.
- **Drawing**: the still map scenery is one picture (`MapWorld.plate`), painted again only when the scroll leaves it;
  circles and stars come from `Look.disc` / `Look.star` (never `draw_circle` in something drawn every frame);
  the board is recorded again only when a tile moves; phones run at 60 fps while something moves, 30 at rest
  (`main.gd` `_pace`, screens say `lively()`). Measure with `tests/perf_screens.gd`.
