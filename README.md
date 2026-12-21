# Greenlight Getaway

App Store subtitle: **Traffic Light Puzzle**.

A portrait Flutter game about timing a getaway through fifty city maps in ten districts, from Downtown and the Harbor to Neon Heights, the Rail Yards, the Airport and finally The Grid. The app opens with a short intro: a start light counts down, the car launches, and the title and menu slide in. Tap anywhere to skip it. The main menu shows traffic in your current district and then tours the city. Its cars, police cruisers and roads use the same artwork as the missions. Swipe horizontally to browse the districts or wait 13 seconds for the next view. Menu traffic never changes the selected mission. Turn on Reduce Motion in Settings to freeze the scene.

Tap **Start Run** to send your car from A to B. Tap any round signal to rotate the green arrows. You can also set the lights before starting. The green arrows control entry into the intersection, including the entrance to a turn. A vehicle that has crossed its stop line will continue through.

Your driver stops far enough back to let a patrol pass. A patrol waiting on red can still spot the car. Keep clear of the red circles and reach B before the timer reaches zero. Patrols repeat their routes from the opposite edge. In later districts some patrols turn at a crossing, drive in convoy or come head-on along your street, and some signals sit off your route so you can hold a patrol far away. Difficulty runs from Easy to Master.

## Multi-stage chases

Missions 1 and 2 and Glass Vault are short introductions. From mission 3 onward, clear two streets in a row. District finales and every mission from 26 onward have three streets. The heists follow the same progression. Deliver the diamond on the opening street and finish the getaway to collect the reward.

Each added stage has a fresh clock and a limited number of signal changes. Setting lights before departure counts. Use **Reset signals** before driving to undo the setup. Road actions are free. Once driving, a restart takes you back to the first street. Overtime extends the first clock, while Slow Motion and Radar Jammer last through the chase.

Your result adds driving time across all streets. Each stage has its own time limit, and the combined par determines three stars. Previous stars, unlocks and earned heist bonuses carry over. Longer chases keep their own best times.

## District maps

Each map draws the streets used by your car and the patrols. The gold line shows your route and the red dashes show patrol routes. Each district has five escapes and a heist, each with its own layout. Tap the district name or the info icon during a run to stop the clock and read the local rule.

| District | Landmarks | Obstacle |
| --- | --- | --- |
| Downtown | Office towers and helipads | Roadworks slow your car to 65% speed between the cones. |
| Harbor | Piers, cranes and a lighthouse | The drawbridge lifts for 3 seconds every 7 seconds. Your car waits for it to lower. |
| Neon Heights | Glowing rooftop signs | Switches recharge for 1.5 seconds after each tap during a run. You can still set them freely before driving. |
| Old Quarter | Fountains, a copper dome and a market | Tap **Open Gate** to lower the bollards. Your car waits if you arrive first. |
| Rail Yards | Freight cars and storage tanks | A train blocks the crossing for 2.2 seconds every 5 seconds. Use the wait to set your next light. |
| Parkside | A pond, football pitch and bandstand | Tap **Ring Bell** on approach or wait 1.6 seconds for the ducks to cross. |
| Airport | Aircraft and runway lights | Crossing the scanner on red costs 2 seconds of remaining time. The meter shows when it changes. |
| Midtown | Theaters and taxi stands | Tap **Honk** to clear the lane or follow the taxi at half speed. |
| Red Zone | Radar stations and bunkers | Tap **Disarm** before hitting the spike strip. A puncture ends the run. |
| The Grid | River walks, moving boats and timber bridges | Set the signal with the cyan square to match the direction shown on the firewall. |

The road action appears in the hint area when your car is close enough. The heist **Grab** button stays separate. Crossing cycles and recharge times pause with the game and follow Slow Motion. Patrols follow the traffic signals and ignore the district obstacles.

## Heists and special signals

Each district has a diamond heist on a different route between the same start and finish as its first mission. Open **Missions → Glass Vault** to try the Downtown job. You can also switch between **Escape** and **Heist** before you drive. Changing routes resets the signals.

- Watch the distance to the diamond. Tap **Grab** while your car is inside the cyan strip. Once you have the diamond, every patrol's radar expands by seven map units. Deliver it to B for an extra 100 coins the first time you complete that heist.
- A solid diamond in Missions marks a completed job. Heists have separate best times and leave campaign stars and unlocks unchanged.
- **Purple chain** signals rotate together when you tap either one. Try **Double Take** in Downtown.
- **Blue countdown** signals return to their original direction after three seconds of driving. Tap again to return early. The timer waits for the run to start and follows Slow Motion. Try **Rush Hour**.
- Earn a **close call** by skimming the outside of a patrol's radar and pulling clear. Each patrol can earn you five extra coins once per successful run.

## Progress, stars and coins

- On a new player's first **Play**, the game opens **Training**. It has four short lessons with a coach that points at the car, the signal or the patrol and waits for you to act. Training pays 100 coins once. You can replay it from the menu or skip it.
- Debug builds and the local iPhone installer open all 50 missions for testing. Switch off **Settings → Unlock all levels** to restore normal progression. The first three missions start open and each escape opens the next one. Wins earned during preview still count. Standard release builds omit the switch. For a local release without preview, run `LEVEL_PREVIEW=false ./scripts/install-iphone.sh`.
- Escape within the mission's par time for three stars. Escaping halfway between par and the clock gives two stars, and any other escape gives one.
- Every escape pays coins for the difficulty, and each new star pays 20 more. Spend them in the **Garage** on paint jobs, or on gadgets that you arm beside Start Run. **Overtime** adds 5 seconds. A **Radar Jammer** shrinks police radar so you can slip past a patrol waiting at red.
- **Settings → Test shop** starts you with 10,000 coins in a separate Garage in preview builds. Turn it off to return to your regular purchases and balance. Mission and training rewards always go to your regular balance.
- **Slow Motion** costs 45 coins and slows all cars and the timer to 65% speed for one attempt. It stacks with the other gadgets.
- **Neon Trails** add underglow and twin light trails to any paint job. Ice Wire, Supernova and Aurora cost 75, 150 and 250 coins. Tap an owned kit to equip or remove it for free.
- Best times, coins, purchases, the current mission and settings are saved locally.

## Audio

The ambient theme *Midnight Drift* and four effects were generated with ElevenLabs. The game plays a 52-second loop from [night-run.m4a](assets/night-run.m4a) across menus and missions. The WAV files in `assets/` play on launch, signal changes, escape and capture. All audio is bundled for offline play.

In Settings, turn off Music to keep just the effects. Game sound and the in-game speaker button mute everything.

## Running the game

The project was built using Flutter 3.47.4 with Dart 3.13.3. With Flutter on the path and a connected device, run these commands from the project directory.

```sh
flutter pub get
flutter run
```

On this Windows workspace use ` .\scripts\flutter.ps1` in place of `flutter` to use the locally cached SDK. Android uses Java 17 and SDK 36. The iOS runner requires a Mac with Xcode and a signing team to run on a physical device.

```sh
flutter analyze lib test
flutter test
flutter build apk --release --target-platform android-arm64
flutter build web --no-web-resources-cdn
```

The APK uses the debug signing key for local playtesting. Serve the contents of build/web from an HTTP server for browser play, for example with `node tool/preview.cjs 8330`.

### Install on an iPhone

On a Mac with Flutter, Python 3 and Xcode signed in to your Apple developer account, connect and unlock your iPhone. Enable Developer Mode and trust the Mac if prompted. From the project directory, run

```sh
./scripts/install-iphone.sh
```

The script builds a signed release, installs it and opens Greenlight Getaway. If multiple phones are connected, pass the UDID shown by `xcrun devicectl list devices` as the first argument. To override the default signing team, run `DEVELOPMENT_TEAM=YOUR_TEAM_ID ./scripts/install-iphone.sh`.

## Project layout

- [Levels](assets/levels) hold one JSON file per mission, played in file-name order.
- [Simulation](lib/engine.dart) defines speed, signal timing, routes, detection and win conditions, and reads the level files.
- [City artwork](lib/city.dart) draws vehicles and signals over each [street network](lib/districts.dart) and its [landmarks](lib/landmarks.dart). [The Grid](lib/riverfront.dart) places the river under the firewall and masks the moving boats under each bridge. Reduce Motion freezes the scenery.
- [District rules](lib/obstacles.dart) govern each obstacle. [Crossings](lib/crossings.dart) draws the live state over the route.
- [Game screen](lib/main.dart) manages input, results, gadgets and sound.
- [Menu traffic](lib/traffic.dart) times the cars at junctions. [The menu renderer](lib/menu_traffic.dart) draws each district and animates the cars.
- [Opening](lib/intro.dart) and [main menu](lib/premium_menu.dart) hold the intro animation, menu and mission list.
- [Progress](lib/progress.dart) stores coins, stars, unlocks and garage items. The [garage](lib/shop.dart) sells them.
- [Training](lib/tutorial.dart) defines the lessons and coach steps.
- [Gameplay tests](test/engine_test.dart) replay the solution stored in every level file with timing offsets and check the economy. [UI tests](test/widget_test.dart) cover the opening, training, garage and two portrait sizes.
- [Sound generator](tool/sound.cjs) produces the four bundled WAV cues using Node.js. The Barlow Condensed font is distributed under the [SIL Open Font License](assets/Barlow-license.txt).

## Making levels

Each mission is one file in `assets/levels`, such as `01-first-shift.json`. The game loads every JSON file in that folder when it starts, sorted by file name, and every five files make a district. To add a level, add a file; to reorder, rename. Files past the ten named districts open numbered ones.

```json
{
  "name": "First Shift",
  "difficulty": "Easy",
  "clock": 23,
  "par": 17,
  "tip": "Let the patrol pass, then tap the signal to open your lane.",
  "obstacle": {"type": "works", "at": 131},
  "route": {"speed": 40, "path": [[66, 432], [66, 234], [294, 234], [294, 36]]},
  "signals": [{"at": [180, 234], "vertical": true}],
  "patrols": [{"speed": 28, "start": 96, "path": [[180, -18], [180, 486]]}],
  "solution": [[8, 0]]
}
```

- The map is 360 × 468. Crossings sit at x 66, 180 and 294 and y 100, 234 and 368. Paths start and end off the map or at its edge.
- `clock` is the timer in seconds. `par` is the three-star time.
- `difficulty` is Easy, Medium, Hard, Expert or Master. It sets the label colour and the coin prize.
- `vertical` is true when a signal starts green for north–south traffic.
- Set `linked` to a pair of zero-based signal indices that flip together. Give an individual signal a `timer` in seconds to make it spring back. Keep timed signals outside the linked pair.
- An optional `heist` object contains a second mission. Its `pickup` is the distance along the new route to the diamond. The pickup window extends 48 map units in either direction. See [First Shift and Glass Vault](assets/levels/01-first-shift.json).
- The optional `stages` array holds each additional street in order. Each has its own route, signals, patrols, obstacle, solution, clock, par and `switches` limit.
- An optional `obstacle` applies to its own route. Set `type` to `works`, `bridge`, `surge`, `gate`, `freight`, `ducks`, `scanner`, `taxi`, `spikes` or `firewall`. Set `at` to the distance along the player's route, centered between intersections. Omit `at` for `surge`, which affects every signal.
- `offset` advances the starting phase of a bridge, train or scanner in seconds. A firewall uses `control` for the zero-based signal index and `vertical` for the green direction that opens it. See [Zero Hour](assets/levels/46-zero-hour.json).
- A patrol starts `start` pixels along its path and loops forever. Paths with more than two points turn.
- `solution` lists taps as [seconds into the run, signal index]. Tests replay each solution early and late, use the road action at 80 map units and check that leaving the lights untouched fails.

Two development scripts live in the ignored `.tools` folder. `gen_test.dart` builds random layouts and keeps only fair ones. A fair layout fails if you never touch a signal, has a solution found by beam search, and has no taps closer than half a second apart. Each tap of that solution must still work a quarter second early or late. It prints each layout as a JSON line with a clock and par time. `bfs_test.dart` estimates the fastest escape and timing slack for ordinary signals. Use `flutter test test/engine_test.dart` to verify the saved routes with linked lights, timers and heist pickups. `node .tools/import_levels.cjs <count> <generator output files>` picks that many new layouts, orders them by difficulty, and writes them into `assets/levels` after the existing files, with names, tips and solutions.

```sh
flutter test .tools/gen_test.dart --dart-define=SEED=7 --dart-define=COPS=3 --dart-define=TAPS=4
flutter test .tools/bfs_test.dart --dart-define=ONLY=6,7
```

Par is the fastest escape plus 1.25 seconds, rounded up to the half second.
