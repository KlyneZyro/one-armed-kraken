"""'The House Always Swims': a slow D minor waltz. Two stems, same length, so the boss layer can fade in."""
import mido, subprocess, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "audio"); TPB = 480; BPM = 112; SF = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
C = {"Dm": (38, 62, 65, 69), "Gm": (43, 62, 67, 70), "A7": (45, 61, 64, 67), "Bb": (46, 62, 65, 70), "F": (41, 60, 65, 69), "C": (36, 60, 64, 67), "E0": (40, 61, 64, 70), "Eb": (39, 63, 67, 70)}
A = "Dm Dm Gm Dm Bb Gm A7 A7 Dm Dm Gm Dm E0 A7 Dm Dm".split(); B = "F C F F Gm Dm A7 A7 Bb F Eb Gm E0 A7 Dm A7".split(); bars = A+B+A[:14]+["Dm", "A7"]
r = None
MA = [(69, 2), (74, 1), (77, 2), (76, 1), (74, 2), (70, 1), (69, 3), (74, 1), (77, 1), (81, 1), (82, 2), (79, 1), (76, 3), (73, 1), (76, 1), (79, 1), (81, 2), (77, 1), (74, 2), (69, 1), (70, 1), (74, 1), (79, 1), (77, 2), (74, 1), (76, 1), (79, 1), (82, 1), (81, 1), (79, 1), (73, 1), (74, 3), (r, 3)]
MB = [(77, 2), (81, 1), (79, 2), (76, 1), (77, 1), (76, 1), (77, 1), (72, 3), (74, 2), (79, 1), (77, 2), (74, 1), (76, 3), (r, 3), (82, 2), (81, 1), (77, 2), (72, 1), (75, 2), (79, 1), (82, 3), (79, 1), (76, 1), (70, 1), (73, 2), (76, 1), (74, 3), (r, 3)]
def write(name, parts):
    m = mido.MidiFile(ticks_per_beat=TPB)
    for ch, (prog, vol, pan, notes) in enumerate(parts):
        ch = 9 if prog < 0 else ch; tr = mido.MidiTrack(); m.tracks.append(tr); ev = [(0, 0, mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(BPM)))]
        if prog >= 0: ev.append((0, 1, mido.Message("program_change", channel=ch, program=prog)))
        for c, v in ((7, vol), (10, pan), (91, 70)): ev.append((0, 1, mido.Message("control_change", channel=ch, control=c, value=v)))
        for b, n, d, v in notes: ev += [(int(b*TPB), 3, mido.Message("note_on", channel=ch, note=n, velocity=v)), (int((b+d)*TPB), 2, mido.Message("note_off", channel=ch, note=n))]
        ev.sort(key=lambda e: e[:2]); last = 0
        for t, _, msg in ev: tr.append(msg.copy(time=t-last)); last = t
    m.save(name+".mid"); subprocess.run(["fluidsynth", "-ni", "-g", ".7", "-r", "44100", "-F", name+".wav", SF, name+".mid"], check=True, capture_output=True)
    dur = len(bars)*3*60/BPM  # wrap the reverb tail onto the start so the loop is seamless
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", name+".wav", "-filter_complex", f"[0]atrim=0:{dur},asetpts=N/SR/TB[a];[0]atrim={dur},asetpts=N/SR/TB,apad=whole_dur={dur}[b];[a][b]amix=2:normalize=0,volume=1.5,alimiter=limit=.9[o]", "-map", "[o]", "-c:a", "libvorbis", "-q:a", "3", f"{OUT}/{name}.ogg"], check=True)
def mel(seqs, tr=0, v=84):
    b = 0; o = []
    for s in seqs:
        for n, d in s:
            if n: o.append((b, n+tr, d*.95, v))
            b += d
    return o
bass = []; comp = []; box = []; drum = []; low = []; stab = []
for i, c in enumerate(bars):
    b = i*3; root, *ch = C[c]; bass.append((b, root, .9, 92)); bass.append((b+2, root+7 if i % 2 else root, .6, 58))
    for k in (1, 2): comp += [(b+k, n, .28, 50+6*(k == 1)) for n in ch]
    if i % 4 in (2, 3) or i >= 32: box += [(b+k*.5, ch[(k*2) % 3]+12+(12 if k > 3 else 0), .5, 46) for k in range(6)]
    drum += [(b, 35, .2, 100), (b+1, 42, .1, 46), (b+2, 42, .1, 52), (b+1.5, 42, .1, 30), (b+2.5, 42, .1, 34)]+([(b+2, 40, .1, 70)] if i % 2 else [(b+1, 40, .1, 60)])
    if i % 4 == 3: drum += [(b+2+k*.25, 47-2*(k//2), .1, 60+8*k) for k in range(4)]
    low += [(b+k*.5, root, .4, 84 if k % 3 == 0 else 60) for k in range(6)]; stab += [(b, n, 2.8, 58) for n in ch]
melody = mel([MA, MB, MA])
write("waltz", [(32, 105, 64, bass), (21, 62, 44, comp), (21, 84, 78, melody), (10, 74, 92, box)])
write("waltz_boss", [(-1, 92, 64, drum), (43, 100, 60, low), (48, 74, 70, stab), (71, 66, 50, [(b, n-12, d, 74) for b, n, d, v in melody])])
