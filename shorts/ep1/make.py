# Episode 1 "The Toaster": voice + sound + captions + stickers over the rendered frames -> final Short.
import json, subprocess, os, numpy as np, cv2, soundfile as sf
from PIL import Image, ImageDraw, ImageFont
W, H, FPS, DUR, SR = 1080, 1920, 30, 58.0, 24000
os.chdir('/tmp/ep1')
FONT = '/usr/share/fonts/opentype/inter/Inter-Black.otf'
EMOJI = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'
YEL = (255, 214, 10)

# ---------- voice: line start times (s) ----------
START = [0.3, 4.2, 6.6, 8.4, 11.3, 13.2, 15.9, 21.5, 24.0, 27.3, 31.0, 35.95, 41.7, 45.4, 49.2, 53.5]
lines = json.load(open('lines_am_puck.json'))
N = int(DUR * SR); voice = np.zeros(N, np.float32)
for ln, st in zip(lines, START):
    a, sr = sf.read(f"l{ln['i']:02d}_am_puck.wav", dtype='float32'); i = int(st * SR); voice[i:i + len(a)] += a[:N - i]
voice /= max(1e-6, np.abs(voice).max()); voice *= 0.92

# ---------- synth sound ----------
rng = np.random.default_rng(7); T = np.arange(N) / SR; fx = np.zeros(N, np.float32); mus = np.zeros(N, np.float32)
def put(buf, t, sig): i = int(t * SR); n = min(len(sig), N - i); buf[i:i + n] += sig[:n]
def env(n, a=0.005, r=0.1):
    e = np.ones(n, np.float32); ai, ri = max(1, int(a * SR)), max(1, int(r * SR)); e[:ai] = np.linspace(0, 1, ai); e[-ri:] *= np.linspace(1, 0, ri); return e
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
# music bed: 120 bpm kick + hats + soft minor pad, under everything
beat = 0.5
kick_t = np.arange(int(0.25 * SR)) / SR; kick = (np.sin(2 * np.pi * (55 + 90 * np.exp(-kick_t * 30)) * kick_t) * np.exp(-kick_t * 14)).astype(np.float32)
hat = (noise(0.04, 1) * np.exp(-np.arange(int(0.04 * SR)) / SR * 90)).astype(np.float32); hat = hat - lowpass(hat, 0.3)
for k in range(int(DUR / beat)):
    tt = k * beat
    if 48.5 <= tt < 53.5: continue        # drop out for the midnight tease
    put(mus, tt, kick * 0.55); put(mus, tt + beat / 2, hat * 0.25)
    if k % 4 == 2: put(mus, tt, (noise(0.12, 0.35) * env(int(0.12 * SR), 0.001, 0.1)))  # snare-ish
chords = [(220, 261.6, 329.6), (174.6, 220, 261.6), (196, 246.9, 293.7), (164.8, 207.7, 246.9)]
for k in range(int(DUR / 2)):
    c = chords[k % 4]; t0 = k * 2.0
    if 48.5 <= t0 < 53.5: continue
    put(mus, t0, sum(tone(f, 2.0, 0.05, 0.3, 0.4) for f in c))
for tt in np.arange(48.5, 54.0, 0.9):   # heartbeat at midnight
    put(mus, tt, kick * 0.7); put(mus, tt + 0.22, kick * 0.45)
put(mus, 48.5, (np.sin(2 * np.pi * 42 * np.arange(int(5.5 * SR)) / SR) * 0.25 * env(int(5.5 * SR), 1, 1)).astype(np.float32))
# scene whooshes
for tt in [4.0, 11.0, 15.0, 21.0, 27.0, 30.5, 41.4, 45.0, 48.5]:
    w = noise(0.35, 0.5); w = lowpass(w, 0.08) * np.sin(np.linspace(0, np.pi, len(w))); put(fx, tt - 0.15, w.astype(np.float32) * 0.6)
for tt in np.arange(15.4, 18.8, 0.13): put(fx, tt, (noise(0.025, 0.35) * env(int(0.025 * SR), 0.001, 0.02)))   # ratchet
put(fx, 15.0, tone(880, 0.12, 0.2) + 0); put(fx, 19.3, tone(880, 0.12, 0.2))   # time-skip blips
put(fx, 24.0, engine(1.8, 70, 240, 0.35))                                         # dyno pull
for tt in [25.3, 25.5, 25.62]: put(fx, tt, noise(0.06, 0.5) * env(int(0.06 * SR), 0.001, 0.05))   # pops
sc = noise(2.9, 0.18); sc = (sc - lowpass(sc, 0.05)).astype(np.float32); put(fx, 30.5, sc * env(len(sc), 0.2, 0.3)); put(fx, 30.5, engine(2.9, 110, 130, 0.22))  # burnout
for tt in [34.5, 35.0, 35.5]: put(fx, tt, tone(620, 0.14, 0.3))
put(fx, 36.0, tone(990, 0.35, 0.35))
put(fx, 36.0, engine(4.8, 60, 260, 0.4, gears=[1.1, 2.4, 3.6]))                     # the run
put(fx, 41.4, tone(1046, 0.25, 0.25) + 0); put(fx, 41.55, tone(1318, 0.4, 0.25))      # win chime
sw = np.arange(int(0.5 * SR)) / SR; scr = (np.sin(2 * np.pi * np.cumsum(400 - 700 * sw) / SR) * 0.3 + rng.standard_normal(len(sw)) * 0.1).astype(np.float32)
put(fx, 45.0, scr * env(len(scr), 0.005, 0.1))                                        # record scratch
put(fx, 49.5, engine(4.0, 40, 70, 0.35))                                              # mystery car rumble
mix = voice * 1.0 + fx * 0.55 + mus * 0.28
duck = np.convolve((np.abs(voice) > 0.02).astype(np.float32), np.ones(int(0.15 * SR)) / (0.15 * SR), 'same')
mix = voice + (fx * 0.55 + mus * 0.28) * (1 - 0.45 * np.clip(duck * 3, 0, 1))
mix /= np.abs(mix).max() / 0.95
sf.write('mix.wav', mix, SR)

# ---------- captions: (line, [chunks]) chunk = (text, highlight) ----------
CAP = [
 [("IN THIS", 0), ("TOWN,", 1), ("EVERYBODY'S CAR", 0), ("IS FAST...", 0), ("EXCEPT MINE.", 1)],
 [("BIG TIM", 1), ("RUNS THE", 0), ("PARKING LOT ROOKIES", 1)],
 [("HE CALLED", 0), ("MY CAR", 0), ("THE TOASTER", 1)],
 [("THE WHOLE", 0), ("CREW LAUGHED", 1)],
 [("EVERY NIGHT,", 0), ("THEY WENT", 0), ("CRUISING", 1)],
 [("I WENT TO", 0), ("THE GARAGE", 1)],
 [("INTAKE.", 1), ("TURBOS.", 1), ("SLICKS.", 1), ("EVERY DOLLAR", 0), ("I HAD.", 0)],
 [("205", 1), ("HORSEPOWER...", 0)],
 [("457.", 1)],
 [("THEN I CALLED", 0), ("OUT THE BOSS", 1)],
 [("BURNOUT.", 1), ("STAGE.", 1), ("WAIT FOR", 0), ("GREEN...", 1)],
 [("GO!", 1)],
 [("THE TOASTER", 1), ("WON BY", 0), ("1.6 SECONDS", 1)],
 [("NOBODY", 1), ("LAUGHED", 0), ("AFTER THAT.", 0)],
 [("BUT THAT NIGHT...", 0), ("SOMEONE ELSE", 0), ("WAS WATCHING", 1)],
 [("PART 2?", 1)]]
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
ST = [
 (2.6, 4.0, emoji_img('😭', 150), 760, 760, 1),
 (7.6, 10.8, row(emoji_img('🍞', 110), text_img('THE TOASTER', 64, (255, 255, 255))), 560, 1110, 1),
 (8.6, 11.0, text_img('HAHAHA', 90, (255, 90, 90)), 300, 560, 2),
 (9.2, 11.0, text_img('HAHA', 76, (255, 160, 60)), 800, 700, 2),
 (13.0, 15.0, emoji_img('😤', 140), 800, 640, 1),
 (15.0, 16.4, text_img('1 HOUR LATER', 100, (255, 255, 255)), 540, 300, 0),
 (19.3, 21.0, text_img('3 WEEKS LATER', 100, (255, 255, 255)), 540, 300, 0),
 (21.8, 24.0, emoji_img('💀', 130), 880, 1080, 1),
 (25.3, 27.0, emoji_img('🔥', 150), 880, 1100, 1),
 (28.4, 30.5, text_img('???', 130, (255, 214, 10)), 760, 520, 2),
 (36.0, 37.2, text_img('GO!!!', 170, (60, 230, 110)), 540, 700, 2),
 (38.0, 40.5, emoji_img('💨', 140), 300, 900, 1),
 (42.0, 45.0, emoji_img('🏆', 140), 860, 1080, 1),
 (45.4, 48.5, emoji_img('🤯', 150), 860, 420, 1),
 (51.4, 53.4, emoji_img('👀', 150), 540, 560, 1),
]
q = __import__('qrcode').QRCode(border=2, box_size=10); q.add_data('https://ez123145.github.io/wrenchworks-garage/'); q.make(fit=True)
qr = q.make_image(fill_color='black', back_color='white').convert('RGBA').resize((330, 330), Image.NEAREST)
endc = stack(text_img('PART 2?', 150, YEL), text_img('WRENCHWORKS GARAGE', 70, (255, 138, 43)), qr, text_img('PLAY FREE', 64, (60, 230, 110)), text_img('link on my channel', 52, (255, 255, 255), 7), gap=18)

def blit(fr, im, cx, cy, scale=1.0, alpha=1.0):
    if scale != 1.0: im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS)
    a = np.array(im); h, w = a.shape[:2]; x0, y0 = int(cx - w / 2), int(cy - h / 2)
    xs, ys = max(0, x0), max(0, y0); xe, ye = min(W, x0 + w), min(H, y0 + h)
    if xe <= xs or ye <= ys: return
    sub = a[ys - y0:ye - y0, xs - x0:xe - x0]; al = sub[:, :, 3:4].astype(np.float32) / 255 * alpha
    fr[ys:ye, xs:xe] = (fr[ys:ye, xs:xe] * (1 - al) + sub[:, :, 2::-1] * al).astype(np.uint8)

tmp = 'ep1.tmp.mp4'
p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-i', 'mix.wav',
                      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k', '-shortest', tmp], stdin=subprocess.PIPE)
nf = int(DUR * FPS)
for f in range(nf):
    t = f / FPS
    fr = cv2.resize(cv2.imread(f'frames/t{f:05d}.jpg'), (W, H), interpolation=cv2.INTER_CUBIC)
    if 45.0 <= t < 45.25: fr = cv2.addWeighted(fr, 0.4, np.full_like(fr, 255), 0.6, 0)        # flash on the shock
    if 36.0 <= t < 36.12: fr = cv2.addWeighted(fr, 0.5, np.full_like(fr, 255), 0.5, 0)        # flash on GO
    for (a, b, im, cx, cy, wob) in ST:
        if a <= t < b:
            k = t - a; s = min(1.0, 0.6 + k * 4) * (1 + 0.04 * np.sin(k * 12) * wob)
            blit(fr, im, cx + (np.sin(k * 30) * 6 if wob == 2 else 0), cy, s)
    for (a, b, im) in caps:
        if a <= t < b: k = t - a; blit(fr, im, 540, 1360, min(1.0, 0.75 + k * 5))
    if t >= 54.4:
        dark = min(1, (t - 54.4) * 3); fr = (fr * (1 - 0.6 * dark)).astype(np.uint8); blit(fr, endc, 540, 860, min(1, 0.7 + (t - 54.4) * 2))
    p.stdin.write(fr.tobytes())
p.stdin.close()
if p.wait() == 0: os.replace(tmp, 'Toaster_Ep1.mp4'); print('done')
