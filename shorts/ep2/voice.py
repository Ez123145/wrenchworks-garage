import soundfile as sf, json, sys
from kokoro_onnx import Kokoro
k = Kokoro('/tmp/kok/kokoro-v1.0.onnx', '/tmp/kok/voices-v1.0.bin')
voice = 'am_puck'
L = ["In this town, your horsepower is your rank.",
 "Everybody's number floats right over their head.",
 "High number? Front of the line. Best spot. Respect.",
 "Low number? Nobody even looks at you.",
 "After I beat Big Tim, my number was four fifty seven. I thought I was somebody.",
 "Then the Midnight Tuners rolled into town.",
 "Six hundred. Seven fifty. And their leader, Akira... nine hundred.",
 "He didn't even look at me.",
 "But there's one rule nobody talks about.",
 "Horsepower you build with your own hands... counts double.",
 "Nobody does it. It's way too hard.",
 "So every night, I built. Every bolt. Every hose. By myself.",
 "Race day. Winner runs the whole street.",
 "At the line, my number started changing...",
 "Nine hundred fourteen.",
 "The whole street went silent.",
 "Green!",
 "I won by one bumper.",
 "Then a little kid with twelve horsepower walked up and asked... can you teach me?",
 "So I gave him my wrench.",
 "What would your number be?"]
out = []
for i, t in enumerate(L):
    a, sr = k.create(t, voice=voice, speed=1.12, lang='en-us')
    sf.write(f'l{i:02d}.wav', a, sr); out.append({'i': i, 't': t, 'dur': len(a) / sr})
json.dump(out, open('lines.json', 'w'), indent=1)
t = 0.3
for o in out: print(o['i'], round(t, 2), round(o['dur'], 2), o['t']); t += o['dur'] + 0.45
print('total', round(t, 1))
