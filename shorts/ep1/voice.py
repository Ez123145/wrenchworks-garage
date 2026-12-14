import soundfile as sf, numpy as np, json, sys
from kokoro_onnx import Kokoro
k = Kokoro('/tmp/kok/kokoro-v1.0.onnx', '/tmp/kok/voices-v1.0.bin')
voice = sys.argv[1] if len(sys.argv) > 1 else 'am_puck'
L = ["In this town, everybody's car is fast... except mine.",
 "Big Tim runs the Parking Lot Rookies.", "He called my car the Toaster.", "The whole crew laughed.",
 "Every night, they went cruising.", "I went to the garage.",
 "Intake. Turbos. Slicks. Every dollar I had.", "Two hundred five horsepower...", "four hundred fifty seven.",
 "Then I called out the boss.", "Burnout. Stage. Wait for green...", "GO!",
 "The Toaster won by one point six seconds.", "Nobody laughed after that.",
 "But that night... someone else was watching.", "Part two?"]
out = []
for i, t in enumerate(L):
    a, sr = k.create(t, voice=voice, speed=1.12, lang='en-us')
    sf.write(f'l{i:02d}_{voice}.wav', a, sr); out.append({'i': i, 't': t, 'dur': len(a) / sr})
json.dump(out, open(f'lines_{voice}.json', 'w'), indent=1)
print(voice, round(sum(o['dur'] for o in out), 1))
