# Night Run

A portrait Flutter game about timing a getaway through fifty city maps in ten districts, from Downtown and the Harbor to Neon Heights, the Rail Yards, the Airport and finally The Grid. The app opens with a short intro: a start light counts down, the car launches, and the title and menu slide in. Tap anywhere to skip it.

Tap **Start Run** to send your car from A to B. Tap any round signal to rotate the green arrows. You can also set the lights before starting. The green arrows control entry into the intersection, including the entrance to a turn. A vehicle that has crossed its stop line will continue through.

Your driver stops far enough back to let a patrol pass. A patrol waiting on red can still spot the car. Keep clear of the red circles and reach B before the timer reaches zero. Patrols repeat their routes from the opposite edge. In later districts some patrols turn at a crossing, drive in convoy or come head-on along your street, and some signals sit off your route so you can hold a patrol far away. Difficulty runs from Easy to Master.

## Progress, stars and coins

- On a new player's first **Play**, the game opens **Training**. It has four short lessons with a coach that points at the car, the signal or the patrol and waits for you to act. Training pays 100 coins once. You can replay it from the menu or skip it.
- The first three missions are open. Each escape opens the next one.
- Escape within the mission's par time for three stars. Escaping halfway between par and the clock gives two stars, and any other escape gives one.
- Every escape pays coins for the difficulty, and each new star pays 20 more. Spend them in the **Garage** on paint jobs, or on gadgets that you arm beside Start Run. **Overtime** adds 5 seconds. A **Radar Jammer** shrinks police radar so you can slip past a patrol waiting at red.
- Best times, coins, purchases, the current mission and settings are saved locally.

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

## Project layout

- [Simulation and missions](lib/engine.dart) define speed, signal timing, routes, detection, par times and win conditions.
- [City artwork](lib/city.dart) draws the roads, city blocks, vehicles and signals, and tints each district.
- [Game screen](lib/main.dart) manages input, results, gadgets and sound.
- [Opening](lib/intro.dart) and [main menu](lib/premium_menu.dart) hold the intro animation, menu and mission list.
- [Progress](lib/progress.dart) stores coins, stars, unlocks and garage items. The [garage](lib/shop.dart) sells them.
- [Training](lib/tutorial.dart) defines the lessons and coach steps.
- [Gameplay tests](test/engine_test.dart) replay a solution for every mission with timing offsets and check the economy. [UI tests](test/widget_test.dart) cover the opening, training, garage and two portrait sizes.
- [Sound generator](tool/sound.cjs) produces the four bundled WAV cues using Node.js. The Barlow Condensed font is distributed under the [SIL Open Font License](assets/Barlow-license.txt).

## Making levels

Two development scripts live in the ignored `.tools` folder. `gen_test.dart` builds random layouts and keeps only fair ones. A fair layout fails if you never touch a signal, has a solution found by beam search, and has no taps closer than half a second apart. Each tap of that solution must still work a quarter second early or late. It prints each layout as code with a clock and par time. `bfs_test.dart` reports the fastest escape and the timing slack of every mission. Run them with the flutter test command. `import_levels.cjs` turns the generator output into missions, ordered by difficulty with names and tips that match each layout, and writes their solutions for the tests.

```sh
flutter test .tools/gen_test.dart --dart-define=SEED=7 --dart-define=COPS=3 --dart-define=TAPS=4
flutter test .tools/bfs_test.dart --dart-define=ONLY=6,7
```

Par is the fastest escape plus 1.25 seconds, rounded up to the half second. When you add a mission, also add its solution to `test/engine_test.dart`.

# Night Run cover

The built-in image generator produced [night-city.png](assets/night-city.png) with this prompt.

Create a finished, textless portrait 2:3 key art illustration for an original premium mobile getaway game. Edge to edge artwork. Cinematic low rear three-quarter view of a single striking golden yellow, sporty custom street coupe, broad black wheels, black spoiler, slim brilliant red taillights on a wet downtown street at midnight. Looking from behind and a little to the left, car faces away towards the right. Entire car visible, from left margin 12% to right 88%, positioned with its roof at 50% image height and its tires at 75%. Intense red and gold reflections down the dark glossy road, street lane paint, damp night air, distant tiny blue and red police lights, overhead traffic light glowing green on the upper right side near the car. Background is a spectacular dense layered skyscraper cityscape with pinpoints of amber, electric blue and violet lights and hazy atmospheric depth. Deep ultramarine night sky, violet clouds and neon rim light. Upper center third should be uncluttered, dark midnight blue sky between silhouettes of towers so I can overlay my own title later. Bottom 20% of the image dark reflective asphalt fading to almost black navy. Highly crafted stylized digital painting, cool graphic edges, luminous highlights, gorgeous illustrated racing poster, strong contrasting silhouette and bold painterly shapes readable at phone size. No text, no words, no readable plates, no numbers, no logos, no UI or graphic overlay, no people.
