# "In this town" Shorts: Wrench & the Toaster

Vertical (1080x1920) Roblox-style story Shorts that promote WrenchWorks Garage. Game by Ezra Strickland.

## Cast (keep the same look every episode)
- **Wrench**: hero kid, red cap, black hoodie with a red lightning bolt, blue jeans, white shoes. Car: "the Toaster" (small red coupe; wing + scoop after Ep 1).
- **Big Tim**: Parking Lot Rookies boss. White tank, gold chain, sunglasses, black hair. Yellow muscle car with black stripe + wing. Becomes Wrench's hype man from Ep 2.
- **The Midnight Nova**: black car, red glowing eyes, purple underglow. Only teased until the finale.

## 15-episode plan
| # | Episode | Rival | Beat |
|---|---|---|---|
| 1 | The Toaster (DONE) | Big Tim | Everyone laughs, Wrench wins by 1.6 s |
| 2 | The Midnight Tuners | Akira | Wins by 0.01 s; Big Tim joins Wrench |
| 3 | Mud Kings | Big Earl | Dirt race, Toaster gets lifted |
| 4 | Big Block Brotherhood | Tony V8 | FIRST LOSS, rebuild |
| 5 | The Rematch | Tony V8 | Nitrous, wins |
| 6 | Neon Syndicate | The King | Glow night race |
| 7 | Speed Build | anyone | 3 minutes, $5,000 |
| 8 | Chrome Kings | The Chrome King | Car show: looks vs speed |
| 9 | Volt Gang | High Voltage | Silent EV launch |
| 10 | Track Day Elite | The Baron | Rich kid hypercar |
| 11 | Blown & Injected | Supercharger Sam | Blower burnout battle |
| 12 | The List | all bosses | Climb to #1 |
| 13 | Pro Mod Legends | The Legend | Hardest race |
| 14 | The Calm Before | - | Crew prepares; note: "FRIDAY. MIDNIGHT." |
| 15 | FINALE: The Midnight Nova | ??? | Reveal + race |
Every episode: tiny Nova tease + "Did you spot it?" comment bait. End card: "PART X?", WrenchWorks Garage, QR, "link on my channel".

## How Ep 1 was made (files in ep1/)
1. `voice.py`: Kokoro TTS (`pip install kokoro-onnx soundfile`, model files from github.com/thewh1teagle/kokoro-onnx releases `model-files-v1.0`), voice `am_puck`, speed 1.12. One wav per line + durations json.
2. `ep1.html`: Three.js r128 (`npm pack three@0.128.0`, copy build/three.min.js next to it as three.js). Blocky cast, cars, scenes; `window.frame(t)` renders global time t at 720x1280.
3. `shoot.js`: Playwright + Chrome (swiftshader) renders every frame: `node shoot.js range:0:58 frames`.
4. `make.py`: line start times, synth music/SFX, ducking, lower-third captions (1-3 words, key word yellow), emoji stickers, end card + QR, encodes 1080x1920 30 fps. Then `ffmpeg -af loudnorm=I=-14`.

Format rules (from research on viral "In this town" Shorts): character big in first 1.5 s, impossible rule as line 1 ("In this town, ... except me"), few places, captions on every word, stressed word yellow, never silent, comic stickers ("1 HOUR LATER", "???"), planted detail pays off at the end, about 60 s.
