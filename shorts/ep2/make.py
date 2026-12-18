# Episode 2 "Horsepower Is Your Rank": voice + sound + captions + stickers over the rendered frames -> final Short.
import json, subprocess, os, numpy as np, cv2, soundfile as sf
from PIL import Image, ImageDraw, ImageFont
W, H, FPS, DUR, SR = 1080, 1920, 30, 63.0, 24000
os.chdir('/tmp/ep2')
FONT = '/usr/share/fonts/opentype/inter/Inter-Black.otf'
EMOJI = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'
YEL = (255, 214, 10)

# ---------- voice: line start times (s) ----------
START = [0.3, 2.6, 5.4, 8.3, 10.8, 16.0, 18.4, 22.7, 24.7, 27.2, 30.3, 32.6, 36.7, 39.0, 42.2, 43.9, 46.3, 49.4, 51.2, 55.7, 57.4]
lines = json.load(open('lines.json'))
N = int(DUR * SR); voice = np.zeros(N, np.float32)
for ln, st in zip(lines, START):
    a, sr = sf.read(f"l{ln['i']:02d}.wav", dtype='float32'); i = int(st * SR); voice[i:i + len(a)] += a[:N - i]
voice /= max(1e-6, np.abs(voice).max()); voice *= 0.92
# ---------- synth sound ----------
rng = np.random.default_rng(7); T = np.arange(N) / SR; fx = np.zeros(N, np.float32); mus = np.zeros(N, np.float32)
def put(buf, t, sig): i = int(t * SR); n = min(len(sig), N - i); buf[i:i + n] += sig[:n]
def env(n, a=0.005, r=0.1):
    e = np.ones(n, np.float32); ai, ri = min(n, max(1, int(a * SR))), min(n, max(1, int(r * SR))); e[:ai] = np.linspace(0, 1, ai); e[-ri:] *= np.linspace(1, 0, ri); return e
def tone(f, d, vol=0.3, a=0.005, r=0.05): t = np.arange(int(d * SR)) / SR; return (np.sin(2 * np.pi * f * t) * vol * env(len(t), a, r)).astype(np.float32)
def noise(d, vol=0.3): return (rng.standard_normal(int(d * SR)) * vol).astype(np.float32)
def lowpass(x, k): # simple one-pole
    y = np.empty_like(x); acc = 0.0
    for i in range(len(x)): acc += k * (x[i] - acc); y[i] = acc
    return y
def engine(d, f0, f1, vol=0.25, gears=None):
    n = int(d * SR); t = np.arange(n) / SR; f = np.linspace(f0, f1, n)
    if gears:  # rpm drops at shifts
        for gt in gears: m = t >= gt; f[m] = f0 + (f[m] - f0) * 0.55 + (f1 - f0) * 0.05
    ph = np.cumsum(f) / SR; saw = 2 * (ph % 1) - 1
    sig = saw * 0.6 + np.sin(2 * np.pi * ph * 2) * 0.3 + rng.standard_normal(n) * 0.15
    return (lowpass(sig.astype(np.float32), 0.25) * vol * env(n, 0.05, 0.2)).astype(np.float32)
# music bed: 120 bpm kick + hats + minor pad. Quiet intro, drops out for the silence before green.
beat = 0.5
kick_t = np.arange(int(0.25 * SR)) / SR; kick = (np.sin(2 * np.pi * (55 + 90 * np.exp(-kick_t * 30)) * kick_t) * np.exp(-kick_t * 14)).astype(np.float32)
hat = (noise(0.04, 1) * np.exp(-np.arange(int(0.04 * SR)) / SR * 90)).astype(np.float32); hat = hat - lowpass(hat, 0.3)
QUIET = [(41.0, 46.3)]
def quiet(tt): return any(a <= tt < b for a, b in QUIET)
for k in range(int(DUR / beat)):
    tt = k * beat
    if quiet(tt) or tt > 60.5: continue
    vol = 0.5 if tt < 16 else 1.0
    put(mus, tt, kick * 0.55 * vol); put(mus, tt + beat / 2, hat * 0.25 * vol)
    if k % 4 == 2 and tt >= 16: put(mus, tt, (noise(0.12, 0.35) * env(int(0.12 * SR), 0.001, 0.1)))
chords = [(220, 261.6, 329.6), (174.6, 220, 261.6), (196, 246.9, 293.7), (164.8, 207.7, 246.9)]
for k in range(int(DUR / 2)):
    c = chords[k % 4]; t0 = k * 2.0
    if quiet(t0) or quiet(t0 + 1.9): continue
    put(mus, t0, sum(tone(f, 2.0, 0.05, 0.3, 0.4) for f in c))
for tt in np.arange(42.2, 46.2, 0.85):   # heartbeat while the number flips and the street goes silent
    put(mus, tt, kick * 0.7); put(mus, tt + 0.22, kick * 0.45)
put(mus, 15.9, (np.sin(2 * np.pi * 42 * np.arange(int(3.0 * SR)) / SR) * 0.25 * env(int(3.0 * SR), 0.3, 1)).astype(np.float32))  # tuners arrive: low rumble
for tt in [10.5, 15.8, 24.5, 32.4, 36.5, 46.3, 50.6]:
    w = noise(0.35, 0.5); w = lowpass(w, 0.08) * np.sin(np.linspace(0, np.pi, len(w))); put(fx, tt - 0.15, w.astype(np.float32) * 0.6)
for i, tt in enumerate([0.9, 3.0, 5.9]): put(fx, tt, tone(660 + 220 * i, 0.12, 0.18))      # tag pops
put(fx, 6.0, tone(220, 0.25, 0.25)); put(fx, 8.8, tone(160, 0.35, 0.2))                    # 800 HP walks up / 60 HP ignored
put(fx, 16.0, engine(2.4, 55, 90, 0.3))                                                    # tuners roll in
for tt in [18.4, 19.6, 20.7]: put(fx, tt, tone(990, 0.1, 0.2))                             # each number
put(fx, 27.2, tone(1046, 0.3, 0.25)); put(fx, 27.4, tone(1568, 0.45, 0.2))                 # the rule (x2)
for tt in np.arange(32.6, 36.2, 0.13): put(fx, tt, (noise(0.025, 0.35) * env(int(0.025 * SR), 0.001, 0.02)))   # ratchet
for tt in np.arange(32.6, 36.2, 0.45): put(fx, tt, noise(0.05, 0.25) * env(int(0.05 * SR), 0.001, 0.04))       # sparks
for k, tt in enumerate(np.arange(41.2, 42.3, 0.06)): put(fx, tt, tone(500 + k * 40, 0.04, 0.15))                 # number rolling up
put(fx, 42.3, tone(1318, 0.5, 0.3)); put(fx, 42.3, tone(1760, 0.6, 0.18))                 # 914!
for tt in [44.8, 45.3, 45.8]: put(fx, tt, tone(620, 0.14, 0.3))
put(fx, 46.3, tone(990, 0.35, 0.35))
put(fx, 46.3, engine(3.4, 60, 270, 0.42, gears=[0.9, 1.9, 2.8]))                          # the run
put(fx, 48.9, noise(0.08, 0.5) * env(int(0.08 * SR), 0.001, 0.07))                         # photo-finish click
put(fx, 49.4, tone(1046, 0.25, 0.25)); put(fx, 49.55, tone(1318, 0.4, 0.25))               # win chime
put(fx, 55.9, tone(1568, 0.2, 0.2)); put(fx, 56.0, tone(2093, 0.35, 0.15))                 # wrench handed over
mix = voice + (fx * 0.55 + mus * 0.28)
duck = np.convolve((np.abs(voice) > 0.02).astype(np.float32), np.ones(int(0.15 * SR)) / (0.15 * SR), 'same')
mix = voice + (fx * 0.55 + mus * 0.28) * (1 - 0.45 * np.clip(duck * 3, 0, 1))
mix /= np.abs(mix).max() / 0.95
sf.write('mix.wav', mix, SR)

# ---------- captions: (line, [chunks]) chunk = (text, highlight) ----------
CAP = [
 [("IN THIS", 0), ("TOWN,", 1), ("YOUR HORSEPOWER", 1), ("IS YOUR RANK.", 0)],
 [("EVERYBODY'S", 0), ("NUMBER", 1), ("FLOATS OVER", 0), ("THEIR HEAD", 0)],
 [("HIGH NUMBER?", 1), ("FRONT OF", 0), ("THE LINE.", 0), ("RESPECT.", 1)],
 [("LOW NUMBER?", 1), ("NOBODY", 0), ("EVEN LOOKS.", 0)],
 [("AFTER I BEAT", 0), ("BIG TIM,", 1), ("I WAS", 0), ("457", 1), ("I THOUGHT I WAS", 0), ("SOMEBODY.", 1)],
 [("THEN THE", 0), ("MIDNIGHT TUNERS", 1), ("ROLLED IN.", 0)],
 [("600.", 1), ("750.", 1), ("AND AKIRA...", 0), ("900.", 1)],
 [("HE DIDN'T", 0), ("EVEN LOOK", 1), ("AT ME.", 0)],
 [("BUT THERE'S", 0), ("ONE RULE", 1), ("NOBODY", 0), ("TALKS ABOUT.", 0)],
 [("HORSEPOWER YOU", 0), ("BUILD BY HAND...", 1), ("COUNTS", 0), ("DOUBLE.", 1)],
 [("NOBODY", 0), ("DOES IT.", 0), ("TOO HARD.", 1)],
 [("SO EVERY NIGHT,", 0), ("I BUILT.", 1), ("EVERY BOLT.", 0), ("EVERY HOSE.", 0), ("BY MYSELF.", 1)],
 [("RACE DAY.", 1), ("WINNER RUNS", 0), ("THE STREET.", 1)],
 [("AT THE LINE,", 0), ("MY NUMBER", 1), ("STARTED", 0), ("CHANGING...", 1)],
 [("914.", 1)],
 [("THE WHOLE STREET", 0), ("WENT SILENT.", 1)],
 [("GREEN!", 1)],
 [("I WON BY", 0), ("ONE BUMPER.", 1)],
 [("THEN A KID", 0), ("WITH 12 HP", 1), ("WALKED UP", 0), ("AND ASKED...", 0), ("CAN YOU", 1), ("TEACH ME?", 1)],
 [("SO I GAVE HIM", 0), ("MY WRENCH.", 1)],
 [("WHAT WOULD", 0), ("YOUR NUMBER", 1), ("BE?", 1)]]
def text_img(txt, size, color, stroke=9):
    f = ImageFont.truetype(FONT, size); d = ImageDraw.Draw(Image.new('RGBA', (1, 1)))
    while d.textlength(txt, font=f) + 2 * stroke > W - 80: size -= 4; f = ImageFont.truetype(FONT, size)
    bb = d.textbbox((0, 0), txt, font=f, stroke_width=stroke); im = Image.new('RGBA', (bb[2] - bb[0] + 4, bb[3] - bb[1] + 4), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((-bb[0] + 2, -bb[1] + 2), txt, font=f, fill=color + (255,), stroke_width=stroke, stroke_fill=(0, 0, 0, 255)); return im
def emoji_img(e, px):
    f = ImageFont.truetype(EMOJI, 109); im = Image.new('RGBA', (140, 140), (0, 0, 0, 0)); ImageDraw.Draw(im).text((6, 6), e, font=f, embedded_color=True)
    im = im.crop(im.getbbox()); return im.resize((px, int(px * im.height / im.width)), Image.LANCZOS)
caps = []   # (t0, t1, img)
for ln, st, chunks in zip(lines, START, CAP):
    tot = sum(len(c[0]) + 3 for c in chunks); t = st
    for txt, hl in chunks:
        d = ln['dur'] * (len(txt) + 3) / tot
        caps.append((t, t + d + 0.08, text_img(txt, 84, YEL if hl else (255, 255, 255)))); t += d
# stickers: (t0, t1, img, cx, cy, wobble)
def stack(*ims, gap=6):
    w = max(i.width for i in ims); h = sum(i.height for i in ims) + gap * (len(ims) - 1); out = Image.new('RGBA', (w, h), (0, 0, 0, 0)); y = 0
    for i in ims: out.alpha_composite(i, ((w - i.width) // 2, y)); y += i.height + gap
    return out
def row(*ims, gap=10):
    h = max(i.height for i in ims); w = sum(i.width for i in ims) + gap * (len(ims) - 1); out = Image.new('RGBA', (w, h), (0, 0, 0, 0)); x = 0
    for i in ims: out.alpha_composite(i, (x, (h - i.height) // 2)); x += i.width + gap
    return out
def stack(*ims, gap=6):
    w = max(i.width for i in ims); h = sum(i.height for i in ims) + gap * (len(ims) - 1); out = Image.new('RGBA', (w, h), (0, 0, 0, 0)); y = 0
    for i in ims: out.alpha_composite(i, ((w - i.width) // 2, y)); y += i.height + gap
    return out
def row(*ims, gap=10):
    h = max(i.height for i in ims); w = sum(i.width for i in ims) + gap * (len(ims) - 1); out = Image.new('RGBA', (w, h), (0, 0, 0, 0)); x = 0
    for i in ims: out.alpha_composite(i, (x, (h - i.height) // 2)); x += i.width + gap
    return out
ST = [
 (5.6, 8.2, emoji_img('👑', 120), 300, 520, 1),
 (8.5, 10.4, emoji_img('😶', 140), 820, 560, 1),
 (13.4, 15.6, emoji_img('😎', 140), 850, 620, 1),
 (16.0, 18.3, emoji_img('🌙', 130), 860, 380, 1),
 (22.7, 24.4, emoji_img('💀', 140), 860, 1040, 1),
 (24.8, 27.0, emoji_img('🤫', 140), 840, 520, 1),
 (27.3, 30.2, stack(text_img('HAND-BUILT HP', 92, (255, 255, 255)), text_img('= x2', 170, (60, 230, 110))), 540, 250, 2),
 (30.4, 32.3, emoji_img('😰', 130), 860, 500, 1),
 (32.5, 33.9, text_img('EVERY NIGHT', 100, (255, 255, 255)), 540, 300, 0),
 (34.0, 36.4, text_img('3 WEEKS LATER', 100, (255, 255, 255)), 540, 300, 0),
 (36.8, 38.6, emoji_img('🏁', 130), 860, 1080, 1),
 (42.4, 43.8, emoji_img('🤯', 150), 860, 1060, 1),
 (44.0, 45.2, emoji_img('😳', 140), 860, 1040, 1),
 (46.3, 47.4, text_img('GO!!!', 170, (60, 230, 110)), 540, 700, 2),
 (48.9, 49.4, text_img('PHOTO FINISH', 110, (255, 214, 10)), 540, 300, 2),
 (49.4, 50.6, emoji_img('🏆', 140), 860, 1080, 1),
 (53.0, 55.4, emoji_img('🥺', 140), 860, 520, 1),
 (55.9, 57.3, emoji_img('🔧', 140), 820, 600, 1),
]
q = __import__('qrcode').QRCode(border=2, box_size=10); q.add_data('https://ez123145.github.io/wrenchworks-garage/'); q.make(fit=True)
qr = q.make_image(fill_color='black', back_color='white').convert('RGBA').resize((330, 330), Image.NEAREST)
endc = stack(text_img("WHAT'S YOUR NUMBER?", 92, YEL), emoji_img('👇', 110), text_img('WRENCHWORKS GARAGE', 70, (255, 138, 43)), qr, text_img('PLAY FREE', 64, (60, 230, 110)), text_img('link on my channel', 52, (255, 255, 255), 7), text_img('PART 3?', 70, (255, 255, 255)), gap=16)

def blit(fr, im, cx, cy, scale=1.0, alpha=1.0):
    if scale != 1.0: im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS)
    a = np.array(im); h, w = a.shape[:2]; x0, y0 = int(cx - w / 2), int(cy - h / 2)
    xs, ys = max(0, x0), max(0, y0); xe, ye = min(W, x0 + w), min(H, y0 + h)
    if xe <= xs or ye <= ys: return
    sub = a[ys - y0:ye - y0, xs - x0:xe - x0]; al = sub[:, :, 3:4].astype(np.float32) / 255 * alpha
    fr[ys:ye, xs:xe] = (fr[ys:ye, xs:xe] * (1 - al) + sub[:, :, 2::-1] * al).astype(np.uint8)

tmp = 'ep2.tmp.mp4'
p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-i', 'mix.wav',
                      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k', '-shortest', tmp], stdin=subprocess.PIPE)
nf = int(DUR * FPS); only = [float(x) for x in os.environ.get('STILLS', '').split(',') if x]
for f in range(nf):
    t = f / FPS
    if only and not any(abs(t - x) < 0.017 for x in only): continue
    src = round(48.87 * FPS) if 48.87 <= t < 49.4 else f   # photo-finish freeze
    fr = cv2.resize(cv2.imread(f'frames/t{src:05d}.jpg'), (W, H), interpolation=cv2.INTER_CUBIC)
    for fa, fb, fo in [(42.3, 42.55, 0.6), (46.3, 46.42, 0.5), (48.87, 48.97, 0.6)]:
        if fa <= t < fb: fr = cv2.addWeighted(fr, 1 - fo, np.full_like(fr, 255), fo, 0)
    for (a, b, im, cx, cy, wob) in ST:
        if a <= t < b:
            k = t - a; s = min(1.0, 0.6 + k * 4) * (1 + 0.04 * np.sin(k * 12) * wob)
            blit(fr, im, cx + (np.sin(k * 30) * 6 if wob == 2 else 0), cy, s)
    for (a, b, im) in caps:
        if a <= t < b: k = t - a; blit(fr, im, 540, 1360, min(1.0, 0.75 + k * 5))
    if t >= 58.6:
        dark = min(1, (t - 58.6) * 3); fr = (fr * (1 - 0.65 * dark)).astype(np.uint8); blit(fr, endc, 540, 900, min(1, 0.7 + (t - 58.6) * 2))
    if only: cv2.imwrite(f'chk_{t:.2f}.jpg', fr); continue
    p.stdin.write(fr.tobytes())
p.stdin.close()
if only: p.kill()
elif p.wait() == 0: os.replace(tmp, 'Ep2_Horsepower.mp4'); print('done')
