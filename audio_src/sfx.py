"""Every sound effect, synthesised with numpy."""
import numpy as np, wave, os
SR = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "audio"); rng = np.random.default_rng(7)
T = lambda d: np.arange(int(SR*d))/SR
def env(t, a, d): return np.minimum(1, t/a)*np.exp(-t/d)
def noise(n): return rng.standard_normal(n)
def lp(x, f):
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(X/(1+(q/f)**4), len(x))
def hp(x, f): return x-lp(x, f)
def sweep(t, f0, f1, k): f = f1+(f0-f1)*np.exp(-t/k); return np.sin(2*np.pi*np.cumsum(f)/SR)
def bell(t, f, d, parts=((1, 1), (2.01, .5), (2.76, .35), (5.4, .18), (8.9, .08))): return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t/(d/r**.6)) for r, a in parts)
def room(x, wet=.25, d=.5):
    n = int(SR*d); ir = noise(n)*np.exp(-np.arange(n)/SR/(d/5)); ir = lp(ir, 3500); ir /= np.sqrt((ir**2).sum()); y = np.fft.irfft(np.fft.rfft(x, len(x)+n)*np.fft.rfft(ir, len(x)+n), len(x)+n); y[:len(x)] += x/wet*1.0; return y*wet
def save(name, x, peak=.8, wet=.2):
    x = room(x, wet) if wet else x; x = x/np.abs(x).max()*peak; k = int(SR*.01); x[-k:] *= np.linspace(1, 0, k)
    with wave.open(f"{OUT}/{name}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
t = T(.05); save("tick", hp(noise(len(t)), 1800)*env(t, .0005, .006)+.6*np.sin(2*np.pi*1500*t)*env(t, .0005, .008), .35, 0)
t = T(.3); save("stop", 1.2*sweep(t, 220, 70, .03)*env(t, .001, .07)+.5*lp(noise(len(t)), 2500)*env(t, .001, .02)+.25*bell(t, 640, .06), .8)
t = T(.6); x = .8*sweep(t, 160, 60, .05)*env(t, .001, .09)
for k, q in enumerate((0, .07, .12, .2, .26)): s = int(q*SR); x[s:] += (.5-.07*k)*bell(t[:len(t)-s], 410+97*k, .06)+.2*hp(noise(len(t)-s), 2500)*env(t[:len(t)-s], .001, .01)
save("shove", x, .75)
t = T(1.0); x = .7*sweep(t, 90, 150, .3)*np.exp(-t/.4)*(1+.5*np.sin(2*np.pi*13*t))
for k in range(16): s = int((.02+.035*k)*SR); x[s:] += .3*hp(noise(len(t)-s), 1500)*env(t[:len(t)-s], .0005, .006)
save("lever", x, .6)
t = T(1.8); x = 1.4*sweep(t, 120, 32, .12)*env(t, .001, .35)+lp(noise(len(t)), 900)*env(t, .001, .12)+.4*bell(t, 173, .5)+.35*bell(t, 233, .4); b = np.sign(np.sin(2*np.pi*(196*(t < 10))*t))*(np.sin(2*np.pi*5*t) > 0)*.16*np.exp(-t/.7); save("tilt", x+lp(b, 1800), .9, .3)
t = T(.8); save("chime", bell(t, 523.25, .22, ((1, 1), (3.0, .35), (6.1, .12)))*np.minimum(1, t/.002), .5, .25)
t = T(.8); save("mult", bell(t, 392, .25, ((1, 1), (2, .8), (3, .4), (4.02, .3)))*np.minimum(1, t/.002)+.2*hp(noise(len(t)), 4000)*env(t, .001, .03), .55, .25)
t = T(1.3); save("times", 1.3*sweep(t, 180, 45, .1)*env(t, .001, .3)+.6*bell(t, 294, .5)+.5*bell(t, 440, .4)+.3*lp(noise(len(t)), 5000)*env(t, .001, .05), .85, .3)
t = T(.5); x = bell(t, 1975, .10, ((1, 1), (2.4, .4))); s = int(.06*SR); x[s:] += bell(t[:-s], 2637, .16, ((1, 1), (2.4, .4))); save("coin", x, .4, .2)
t = T(1.2); save("boom", 1.5*sweep(t, 140, 28, .09)*env(t, .001, .3)+lp(noise(len(t)), 1400)*env(t, .001, .16), .85, .3)
t = T(1.6); x = lp(noise(len(t)), 7000)*env(t, .0005, .03)+1.2*sweep(t, 200, 40, .07)*env(t, .001, .25)
for k in range(14): s = int(rng.uniform(.03, .7)*SR); x[s:] += rng.uniform(.1, .4)*bell(t[:len(t)-s], rng.uniform(500, 1900), .05)+.15*hp(noise(len(t)-s), 1500)*env(t[:len(t)-s], .0005, .012)
save("crack", x, .9, .3)
t = T(2.0); f = 58+26*np.sin(np.pi*t/2)+5*np.sin(2*np.pi*6*t)+3*lp(noise(len(t)), 30); p = 2*np.pi*np.cumsum(f)/SR; x = np.tanh(3*(np.sin(p)+.6*np.sin(2.02*p)+.4*np.sin(3.1*p)))+.5*lp(noise(len(t)), 700); save("roar", lp(x, 900)*np.sin(np.pi*t/2)**.6, .8, .35)
def mix(a, b): n = max(len(a), len(b)); return np.pad(a, (0, n-len(a)))+np.pad(b, (0, n-len(b)))
def seq(notes, step, d, inst): 
    t = T(step*len(notes)+d*4); x = np.zeros(len(t))
    for k, n in enumerate(notes):
        s = int(k*step*SR)
        for m in np.atleast_1d(n): x[s:] += inst(t[:len(t)-s], 440*2**((m-69)/12), d)
    return x
brass = lambda t, f, d: lp(sum(np.sin(2*np.pi*f*k*t+.3*k)/k for k in range(1, 9)), 2600)*np.minimum(1, t/.02)*np.exp(-t/d)
save("win", mix(seq([62, 65, 69, (74, 69, 65), (77, 74, 69), (81, 77, 74, 62)], .11, .5, brass), seq([86, 89, 93, 98, 101, 105], .11, .3, bell)*.3), .7, .3)
save("lose", seq([62, 61, 60, (57, 53, 45)], .28, .6, brass), .7, .35)
t = T(.08); save("click", .8*sweep(t, 700, 300, .01)*env(t, .0005, .015)+.3*hp(noise(len(t)), 3000)*env(t, .0005, .004), .4, 0)
t = T(.05); save("hover", np.sin(2*np.pi*900*t)*env(t, .002, .01), .15, 0)
save("buy", seq([74, 81, 86], .06, .15, bell), .5, .2)
t = T(.25); save("bubble", np.sin(2*np.pi*np.cumsum(380+900*(t/.25)**2)/SR)*np.sin(np.pi*t/.25), .35, .2)
t = T(1.4); save("riser", (lp(noise(len(t)), 1200)*.5+np.sin(2*np.pi*np.cumsum(110+220*(t/1.4)**2)/SR))*(t/1.4)**1.5, .5, 0)
t = T(.5); save("splash", lp(noise(len(t)), 2600)*env(t, .01, .1)+.5*sweep(t, 300, 80, .08)*env(t, .002, .1), .6, .3)
