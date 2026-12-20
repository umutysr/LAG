#!/usr/bin/env python3
"""Compose and render the original Stage 04.8.2 menu theme from licensed samples.

Requires mido, FluidSynth, ffmpeg and MuseScore_General.sf3. The SoundFont and
its license are cached outside the game project so only the finished audio is
shipped. Re-running this file deterministically reproduces the score.
"""
from __future__ import annotations

import os
import subprocess
import tempfile
import wave
from pathlib import Path

import mido
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
RATE = 48_000
TEMPO = 64
BEAT_SECONDS = 60 / TEMPO
TICKS_PER_BEAT = 480
BARS = 30
DURATION = BARS * 4 * BEAT_SECONDS
SOUNDFONT = Path(os.environ.get("LAG_MUSESCORE_SF3", "/tmp/lag_stage482_soundfont/MuseScore_General.sf3"))
SOUNDFONT_URL = "https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General.sf3"
OUT_DIR = ROOT / "game/assets/audio/menu"
REVIEW = ROOT / "REVIEW/stage_04_8_2"

# D natural minor opens the work. The hopeful middle introduces F/C color,
# before the final four bars thin to D minor and blend into the opening.
CHORDS = [
    (38, [50, 53, 57, 62]), (34, [46, 50, 53, 57]), (31, [43, 46, 50, 53]), (33, [45, 49, 52, 55]),
    (38, [50, 53, 57, 62]), (41, [53, 57, 60, 64]), (36, [48, 52, 55, 60]), (33, [45, 49, 52, 55]),
    (34, [46, 50, 53, 57]), (41, [53, 57, 60, 64]), (36, [48, 52, 55, 60]), (38, [50, 53, 57, 62]),
    (34, [46, 50, 53, 57]), (41, [53, 57, 60, 64]), (36, [48, 52, 55, 60]), (38, [50, 53, 57, 62]),
    (31, [43, 46, 50, 53]), (34, [46, 50, 53, 57]), (33, [45, 49, 52, 55]), (38, [50, 53, 57, 62]),
    (38, [50, 53, 57, 62]), (34, [46, 50, 53, 57]), (31, [43, 46, 50, 53]), (33, [45, 49, 52, 55]),
    (38, [50, 53, 57, 62]), (31, [43, 46, 50, 53]), (34, [46, 50, 53, 57]), (38, [50, 53, 57, 62]),
    (33, [45, 49, 52, 55]), (38, [50, 53, 57, 62]),
]

# A short, original four-bar melodic identity, with measured pauses and a
# later hopeful answer. Durations are beats; None entries are deliberate rests.
MOTIF = [
    [(74, 0.0, 1.25), (69, 1.75, 0.75), (72, 2.75, 0.8)],
    [(77, 0.25, 1.4), (76, 2.0, 0.7), (72, 3.0, 0.6)],
    [(69, 0.0, 0.9), (72, 1.25, 1.2), (74, 3.0, 0.65)],
    [(72, 0.0, 0.8), (69, 1.1, 0.9), (65, 2.5, 1.0)],
]
HOPE_MOTIF = [
    [(77, 0.0, 1.2), (81, 1.5, 0.8), (84, 2.5, 1.1)],
    [(81, 0.0, 1.2), (79, 1.6, 0.8), (77, 2.65, 0.9)],
    [(76, 0.15, 1.15), (79, 1.65, 0.9), (81, 2.8, 0.8)],
    [(77, 0.0, 1.0), (74, 1.5, 0.8), (72, 2.65, 0.9)],
]


def ensure_soundfont() -> None:
    if SOUNDFONT.exists():
        return
    SOUNDFONT.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["curl", "-L", "--fail", "--silent", "--show-error", SOUNDFONT_URL, "-o", str(SOUNDFONT)], check=True)


def ticks(beat: float) -> int:
    return round(beat * TICKS_PER_BEAT)


def make_track(name: str, channel: int, program: int, volume: int) -> tuple[mido.MidiTrack, list[tuple[int, int, mido.Message]]]:
    track = mido.MidiTrack()
    events: list[tuple[int, int, mido.Message]] = []
    track.append(mido.MetaMessage("track_name", name=name, time=0))
    events += [(0, 0, mido.Message("program_change", channel=channel, program=program)),
               (0, 0, mido.Message("control_change", channel=channel, control=7, value=volume)),
               (0, 0, mido.Message("control_change", channel=channel, control=11, value=90))]
    return track, events


def add_note(events: list[tuple[int, int, mido.Message]], channel: int, pitch: int, start: float, length: float, velocity: int, humanize: int = 0) -> None:
    onset = max(0, ticks(start) + humanize)
    end = max(onset + 1, ticks(start + length) + humanize)
    events.append((onset, 2, mido.Message("note_on", channel=channel, note=pitch, velocity=velocity)))
    events.append((end, 1, mido.Message("note_off", channel=channel, note=pitch, velocity=0)))


def add_cc(events: list[tuple[int, int, mido.Message]], channel: int, beat: float, cc: int, value: int) -> None:
    events.append((ticks(beat), 0, mido.Message("control_change", channel=channel, control=cc, value=value)))


def finish_track(track: mido.MidiTrack, events: list[tuple[int, int, mido.Message]], end_tick: int) -> None:
    events.append((end_tick, 3, mido.MetaMessage("end_of_track", time=0)))
    events.sort(key=lambda item: (item[0], item[1]))
    last = 0
    for at, _, msg in events:
        msg.time = at - last
        track.append(msg)
        last = at


def compose(path: Path) -> None:
    midi = mido.MidiFile(type=1, ticks_per_beat=TICKS_PER_BEAT)
    tempo_track = mido.MidiTrack()
    tempo_track.append(mido.MetaMessage("track_name", name="Tempo and meter", time=0))
    tempo_track.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(TEMPO), time=0))
    tempo_track.append(mido.MetaMessage("time_signature", numerator=4, denominator=4, clocks_per_click=24, notated_32nd_notes_per_beat=8, time=0))
    midi.tracks.append(tempo_track)

    specs = {
        "piano": (0, 0, 92), "cello": (1, 42, 68), "strings": (2, 48, 55),
        "choir": (3, 52, 42), "warm pad": (4, 89, 37), "bells": (5, 10, 39),
    }
    tracks: dict[str, tuple[mido.MidiTrack, list[tuple[int, int, mido.Message]]]] = {}
    for name, (channel, program, volume) in specs.items():
        tracks[name] = make_track(name.title(), channel, program, volume)
        midi.tracks.append(tracks[name][0])

    def note(track_name: str, pitch: int, bar: int, beat: float, length: float, velocity: int, humanize: int = 0) -> None:
        channel = specs[track_name][0]
        add_note(tracks[track_name][1], channel, pitch, bar * 4 + beat, length, velocity, humanize)

    for bar, (root, chord) in enumerate(CHORDS):
        is_hope = 13 <= bar <= 19
        is_ending = bar >= 26
        # Piano leaves the first seconds bare. Later it supports the melody with
        # soft, changing low notes rather than a mechanical repeated arpeggio.
        for pitch, beat, duration, vel in [(root, 0.0, 1.65, 39), (chord[1], 2.15, 0.9, 31)]:
            if bar in (0, 3, 7, 11, 15, 19, 23, 27, 29):
                note("piano", pitch + 12 if pitch < 48 else pitch, bar, beat, duration, vel - (8 if is_ending else 0), (bar % 3 - 1) * 3)

        # A slow cello line enters around 11 seconds, with breaths between phrases.
        if bar >= 3:
            cello_pitch = root + (12 if bar in (7, 11, 15, 19) else 0)
            if bar % 2 == 0:
                note("cello", cello_pitch, bar, 0.18, 3.25, 51 if not is_ending else 36, (bar % 3 - 1) * 4)
            elif bar % 4 == 3:
                note("cello", chord[0], bar, 1.2, 2.2, 42 if not is_ending else 30, 2)

        # Airy sustained strings enter at bar 8 (30s); wordless choir later and
        # quietly. These pad the harmony instead of overpowering the theme.
        if 8 <= bar < 26:
            base_vel = 34 if is_hope else 28
            for index, pitch in enumerate(chord[1:3]):
                note("strings", pitch + 12, bar, 0.05 + index * 0.11, 3.75, base_vel + (3 if index else 0), index * 3 - 2)
        if 9 <= bar < 25 and bar % 2 == 1:
            for index, pitch in enumerate(chord[1:3]):
                note("choir", pitch + 12, bar, 0.2, 3.7, 26 + index * 3, 2 * index)
                note("warm pad", pitch + 24, bar, 0.0, 3.95, 20 + index * 2, -2 * index)

        # Main motif begins in D minor; hopeful reprise uses the same contour
        # with F-major colors. The final reprise returns quietly to the opening.
        motif = HOPE_MOTIF if 13 <= bar < 20 else MOTIF
        if bar < 4 or (8 <= bar < 12) or (13 <= bar < 20) or (20 <= bar < 24) or bar >= 26:
            phrase_bar = (bar % 4)
            for pitch, beat, length in motif[phrase_bar]:
                if is_ending:
                    velocity = 42
                    if bar >= 28:
                        velocity = 34
                elif 13 <= bar < 20:
                    velocity = 61
                else:
                    velocity = 52
                # Tiny deterministic onset variation, bounded to 9 ms.
                human = ((bar * 13 + pitch) % 9) - 4
                note("piano", pitch, bar, beat, length, velocity, human)

        # Sparse metallic glints appear only at phrase boundaries.
        if bar in (10, 17, 22, 26):
            note("bells", 74 if bar != 17 else 77, bar, 2.7, 0.55, 29 if bar != 17 else 33, 1)

    # A soft damper pedal shape and expressive controller movement make the
    # piano breathe; the other tracks use restrained expression curves.
    piano_events = tracks["piano"][1]
    for bar in range(BARS):
        add_cc(piano_events, 0, bar * 4 + 0.0, 64, 82)
        add_cc(piano_events, 0, bar * 4 + 3.72, 64, 0)
        add_cc(piano_events, 0, bar * 4 + 0.0, 11, 72 if bar >= 26 else 96)
    for name in ("cello", "strings", "choir", "warm pad"):
        channel = specs[name][0]
        events = tracks[name][1]
        for bar, expression in [(3, 54), (6, 72), (8, 76), (13, 90), (18, 83), (20, 72), (25, 54), (28, 39)]:
            add_cc(events, channel, bar * 4, 11, expression)

    end_tick = ticks(BARS * 4 + 4)
    for track, events in tracks.values():
        finish_track(track, events, end_tick)
    path.parent.mkdir(parents=True, exist_ok=True)
    midi.save(path)


def main() -> None:
    ensure_soundfont()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    REVIEW.mkdir(parents=True, exist_ok=True)
    midi_path = REVIEW / "Echoes_of_a_Forgotten_Life.mid"
    wav_path = REVIEW / "Echoes_of_a_Forgotten_Life.wav"
    compose(midi_path)
    with tempfile.TemporaryDirectory(prefix="lag482-render-") as temp_dir:
        rendered = Path(temp_dir) / "fluid.wav"
        subprocess.run([
            "fluidsynth", "-ni", "-C", "0", "-R", "1", "-g", "0.55",
            "-r", str(RATE), "-T", "wav", "-F", str(rendered),
            str(SOUNDFONT), str(midi_path),
        ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        with wave.open(str(rendered), "rb") as reader:
            channels, width, rate = reader.getnchannels(), reader.getsampwidth(), reader.getframerate()
            pcm = np.frombuffer(reader.readframes(reader.getnframes()), dtype=np.int16).copy()
        if width != 2 or rate != RATE or channels not in (1, 2):
            raise RuntimeError(f"Unexpected FluidSynth PCM format: {channels}ch/{width * 8}bit/{rate}Hz")
        if channels == 1:
            pcm = np.repeat(pcm[:, None], 2, axis=1)
        else:
            pcm = pcm.reshape(-1, 2)

    target_frames = round(DURATION * RATE)
    if len(pcm) < target_frames:
        pcm = np.pad(pcm, ((0, target_frames - len(pcm)), (0, 0)))
    pcm = pcm[:target_frames].astype(np.float32)
    # A short equal-power crossfade joins the quiet final D-minor resolution to
    # the opening theme and removes a waveform discontinuity at the loop point.
    seam = round(1.5 * RATE)
    phase = np.linspace(0.0, np.pi / 2.0, seam, dtype=np.float32)[:, None]
    pcm[:seam] = pcm[:seam] * np.cos(phase) + pcm[-seam:] * np.sin(phase)
    peak = float(np.max(np.abs(pcm)))
    if peak > 0.0:
        pcm *= 29_000 / peak
    pcm = np.clip(pcm, -32768, 32767).astype(np.int16)
    with wave.open(str(wav_path), "wb") as writer:
        writer.setnchannels(2)
        writer.setsampwidth(2)
        writer.setframerate(RATE)
        writer.writeframes(pcm.tobytes())

    ogg_path = OUT_DIR / "main_theme.ogg"
    subprocess.run([
        "ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_path),
        "-strict", "-2", "-c:a", "vorbis", "-q:a", "5", "-metadata", "title=Echoes of a Forgotten Life",
        "-metadata", "artist=L.A.G. Original Score", str(ogg_path),
    ], check=True)
    print(f"Rendered {DURATION:.2f}s, {TEMPO} BPM, D minor, 4/4: {wav_path} and {ogg_path}")


if __name__ == "__main__":
    main()
