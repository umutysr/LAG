"""Original offline synthesis for the Stage 04.7 menu score and ambience cues.

No sampled or third-party musical material is used. All notes, envelopes, and
space effects are synthesized here and rendered to PCM before Vorbis encoding.
"""
from pathlib import Path
import numpy as np
import json
import subprocess

ROOT = Path(__file__).resolve().parents[2]
RATE = 22050
MOTIF = json.loads((ROOT / "game/assets/audio/menu/main_theme_motif.json").read_text())
TEMPO = float(MOTIF["tempo_bpm"])
BEAT = 60.0 / TEMPO
BAR = int(MOTIF["beats_per_bar"]) * BEAT
BARS = int(MOTIF["bars"])
DURATION = BAR * BARS

def hz(midi: int) -> float:
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)

def env(length: int, attack: float, release: float) -> np.ndarray:
    t = np.arange(length) / RATE
    out = np.ones(length, dtype=np.float32)
    a = max(1, int(attack * RATE)); r = max(1, int(release * RATE))
    out[:a] = np.sin(np.linspace(0, np.pi / 2, min(a, length))) ** 1.4
    out[-min(r, length):] *= np.cos(np.linspace(0, np.pi / 2, min(r, length))) ** 1.3
    return out

def add_voice(bus: np.ndarray, start: float, duration: float, midi: int, kind: str, gain: float) -> None:
    i0 = int(start * RATE); n = min(int(duration * RATE), len(bus) - i0)
    if n <= 0: return
    t = np.arange(n, dtype=np.float32) / RATE
    f = hz(midi)
    if kind == "cello":
        vibrato = 1.0 + 0.0025 * np.sin(2 * np.pi * 4.6 * t)
        phase = 2 * np.pi * f * np.cumsum(vibrato) / RATE
        tone = (np.sin(phase) + .37*np.sin(2*phase+.12) + .15*np.sin(3*phase+.4) + .07*np.sin(4*phase))
        tone *= env(n, .72, .9) * (.85 + .15*np.sin(2*np.pi*.42*t))
    elif kind == "pad":
        tone = sum(weight*np.sin(2*np.pi*f*multiple*t + phase) for multiple,weight,phase in [(1,.53,0),(2,.23,.1),(3,.11,.32)])
        tone *= env(n, 1.1, 1.6) * (0.91 + .09*np.sin(2*np.pi*.18*t))
    else:
        # A softened struck string: several decaying, slightly inharmonic partials.
        tone = sum((1.0 / (k**1.6))*np.sin(2*np.pi*f*k*(1+.001*k)*t + .08*k) * np.exp(-t/(.8/(1+.22*k))) for k in range(1,9))
        tone *= np.exp(-t/1.9) * np.minimum(1.0, t*RATE/18)
    bus[i0:i0+n] += tone.astype(np.float32) * gain

def render_theme(transpose: int = 0) -> np.ndarray:
    n = int(DURATION * RATE)
    left = np.zeros(n, np.float32); right = np.zeros(n, np.float32)
    progressions = list(zip(MOTIF["chord_roots_midi"],MOTIF["chord_tones_midi"]))
    melody = MOTIF["melody_midi"]
    for bar in range(BARS):
        root, chord = progressions[(bar // 4) % 8]
        root += transpose
        chord = [note + transpose for note in chord]
        start = bar * BAR
        add_voice(left, start, BAR*1.03, root, "cello", .075)
        add_voice(right, start, BAR*1.03, root, "cello", .073)
        for j, note in enumerate(chord):
            add_voice(left, start, BAR*1.02, note, "pad", .027 if j else .034)
            add_voice(right, start, BAR*1.02, note, "pad", .026 if j else .033)
        # Slow, irregular piano phrases; rests are deliberate.
        for beat in range(4):
            index = (bar*4+beat) % len(melody)
            note = melody[index]
            if note is not None: note += transpose
            if note is not None and (beat in (0,2) or bar % 3 == 0):
                st = start + beat*BEAT + (0.08 if beat == 2 else 0.0)
                add_voice(left, st, 2.2, note, "piano", .12)
                add_voice(right, st+.018, 2.15, note, "piano", .115)
        # A quiet high harmonic shimmer enters only every other bar.
        if bar in (3,7,11,15,19,23,27,31):
            add_voice(left, start+2.0*BEAT, 3.4, chord[-1]+12, "pad", .012)
            add_voice(right, start+2.0*BEAT+.04, 3.3, chord[-1]+12, "pad", .012)
    # A low, airy cavern bed with slowly moving partials.
    t = np.arange(n, dtype=np.float32)/RATE
    air = .006*np.sin(2*np.pi*41.2*t + .14*np.sin(2*np.pi*.07*t)) + .003*np.sin(2*np.pi*61.7*t + .23*np.sin(2*np.pi*.11*t))
    left += air; right += air*.97
    # Modest stereo room from three quiet, non-feedback delays.
    dry_l, dry_r = left.copy(), right.copy()
    for delay, amount, swap in [(int(.19*RATE),.17,False),(int(.31*RATE),.12,True),(int(.47*RATE),.08,False)]:
        if swap:
            left[delay:] += dry_r[:-delay]*amount; right[delay:] += dry_l[:-delay]*amount
        else:
            left[delay:] += dry_l[:-delay]*amount; right[delay:] += dry_r[:-delay]*amount
    # Equal-power loop seam, harmonically stable D-minor opening/ending.
    seam = int(3.0*RATE)
    fade = np.linspace(0, np.pi/2, seam, dtype=np.float32)
    tail_l, tail_r = left[-seam:].copy(), right[-seam:].copy()
    left[:seam] = left[:seam]*np.cos(fade) + tail_l*np.sin(fade)
    right[:seam] = right[:seam]*np.cos(fade) + tail_r*np.sin(fade)
    peak = max(float(np.max(np.abs(left))), float(np.max(np.abs(right))), 1e-6)
    scale = min(1.0, .72/peak)
    stereo = np.stack((left*scale, right*scale), axis=1)
    return np.clip(stereo*32767, -32768,32767).astype(np.int16)

def encode(data: np.ndarray, name: str, quality: str = "5") -> None:
    wav = ROOT / "game/builds/android" / f"{name}.wav"
    data.tofile(wav)
    subprocess.run(["ffmpeg","-y","-loglevel","error","-f","s16le","-ar",str(RATE),"-ac","2","-i",str(wav),"-strict","-2","-c:a","vorbis","-q:a",quality,str(ROOT/"game/assets/audio/menu"/(name+".ogg"))],check=True)
    wav.unlink()

def render_ambience(kind: str, duration: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(duration*RATE); t = np.arange(n,dtype=np.float32)/RATE
    out = np.zeros(n,np.float32)
    if kind == "torch_crackle":
        noise = rng.normal(0,1,n).astype(np.float32)
        low = np.convolve(noise,np.ones(30,dtype=np.float32)/30,mode="same")
        out += .055*low + .012*noise
        for at in rng.uniform(.2,duration-.2,28):
            pos=int(at*RATE); ln=min(int(rng.uniform(.012,.055)*RATE),n-pos)
            out[pos:pos+ln] += rng.normal(0,.24,ln).astype(np.float32)*np.exp(-np.arange(ln)/(RATE*.009))
    elif kind == "chain_sway":
        for at in rng.uniform(.4,duration-.3,5):
            f=float(rng.choice([392,523.25,659.25,783.99]))
            pos=int(at*RATE); ln=min(int(.8*RATE),n-pos); x=np.arange(ln,dtype=np.float32)/RATE
            metallic=(np.sin(2*np.pi*f*x)+.45*np.sin(2*np.pi*f*2.73*x)+.22*np.sin(2*np.pi*f*4.16*x))*np.exp(-x/.16)
            out[pos:pos+ln] += .085*metallic.astype(np.float32)
    elif kind == "water_drip":
        for at in rng.uniform(.4,duration-.3,4):
            pos=int(at*RATE); ln=min(int(.7*RATE),n-pos); x=np.arange(ln,dtype=np.float32)/RATE
            drop=(np.sin(2*np.pi*(760-250*x)*x)+.3*np.sin(2*np.pi*1180*x))*np.exp(-x/.12)
            out[pos:pos+ln] += .11*drop.astype(np.float32)
    elif kind == "wind":
        noise=rng.normal(0,1,n).astype(np.float32); low=np.convolve(noise,np.ones(900,dtype=np.float32)/900,mode="same")
        swell=.5+.5*np.sin(2*np.pi*.075*t+1.1*np.sin(2*np.pi*.019*t))
        out += .17*low*swell
    elif kind == "far_cry":
        swell=np.sin(np.pi*np.clip(t/duration,0,1))**1.7
        f=310+130*np.sin(2*np.pi*.11*t)
        phase=2*np.pi*np.cumsum(f)/RATE
        out += .085*swell*(np.sin(phase)+.32*np.sin(2*phase+.2)+.1*np.sin(3*phase+.7))
    fade=min(int(.15*RATE),n//2); out[:fade]*=np.linspace(0,1,fade); out[-fade:]*=np.linspace(1,0,fade)
    peak=max(float(np.max(np.abs(out))),1e-6); out=np.clip(out*(.7/peak),-1,1)
    return (np.stack((out,out*.97),axis=1)*32767).astype(np.int16)

def main() -> None:
    (ROOT/"game/assets/audio/menu").mkdir(parents=True,exist_ok=True)
    theme = render_theme()
    encode(theme,"main_theme")
    encode(render_theme(-5),"death_theme")
    # The menu ambience sample remains independent from the music bus.
    source = ROOT/"game/assets/audio/ambience/forgotten_dungeon_loop.wav"
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",str(source),"-t","30","-ac","2","-strict","-2","-c:a","vorbis","-q:a","4",str(ROOT/"game/assets/audio/menu/menu_ambience.ogg")],check=True)
    encode(theme[:RATE*24],"main_theme_sample","5")
    for index, (kind,duration) in enumerate([("torch_crackle",5.0),("chain_sway",4.0),("water_drip",6.0),("wind",10.0),("far_cry",5.0)]):
        encode(render_ambience(kind,duration,47+index),kind,"4")

if __name__ == "__main__":
    main()
