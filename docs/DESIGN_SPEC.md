# Isomorphic Keyboard — Design Spec (v1)

A wireless MIDI instrument for iPad: an 8×8 Push-style grid for playing chords and voicings, sending MIDI to a Mac DAW over the network. No internal audio. Stands in for a Push 2 / guitar as a harmonic instrument.

## Scope

**In (phase 0):**
- A single 8×8 grid — 4ths, chromatic (the only layout)
- Multitouch polyphonic note on/off
- Fixed (global) velocity
- One global pitch-bend strip
- Panic / all-notes-off
- MIDI out over a CoreMIDI network session to the Mac

**Out (deliberately — see Deferred):**
- MPE / per-note expression (bend, timbre, pressure)
- Velocity sensing (force / contact area)
- Any other layout (Wicki-Hayden, harmonic table, in-key modes)
- Internal sound, sequencing, recording

## Layout

8×8 grid. Columns 0–7 left→right, rows 0–7 bottom→top. The layout is an affine map:

    note(col, row) = base + col·1 + row·5

i.e. **+1 semitone per column (right), +5 semitones / a perfect fourth per row (up)** — Push 2 chromatic.

- `base` default **36** (C1 in Ableton's C3 = middle-C naming) — the bottom-left pad.
- Octave shift: ± buttons add/subtract 12 from `base`.
- Range at default: MIDI 36–78 (C1–F♯4), ~3.5 octaves.
- Visual: **root pitch-class pads highlighted** (the navigation anchor on a chromatic grid); active pads light on press; note-name labels are an optional toggle (off by default).

## Input handling

- Raw `Listener` + `PointerEvent`s — **not** `GestureDetector` (its arena adds latency and fights multitouch).
- Each pointer tracked by `pointer` id, independently.
- Two hit regions: the grid and the bend strip.
- **Grid:** pointer-down captures the cell it lands on → note-on; pointer-up → note-off. Movement after capture does **not** change or retrigger the note (discrete-pad behavior; avoids finger-drift retriggers). No glissando.
- Polyphony bounded only by iOS (≈10–11 simultaneous touches) — ample for chords. One finger can hold the bend strip while the others play.
- All note/MIDI work happens on the pointer event itself — no per-frame batching, nothing allocating in the hot path.

## Expression

**Velocity — fixed:**
- A single global value, default **100** (not 127), exposed as one slider. Same value on every note-on. No force/area read, no peak-hold, no native code.

**Global pitch bend — the one expressive gesture:**
- A vertical ribbon on the left edge (mirrors the Push's touch strip).
- Absolute position → bend: center = 0, top = +range, bottom = −range.
- **Spring back to center (bend 0) on release** — pitch-wheel / whammy feel.
- **Channel-wide:** bends every sounding note together. For a harmonic instrument this is a feature — bend a whole voicing at once.
- Range default **±2 semitones**, configurable.

## MIDI output

- **Single channel: ch 1.** All notes and bend. No channel allocation.
- Note-on: `0x90, note, velocity`. Note-off: `0x80, note, 0`.
- Pitch bend: `0xE0, LSB, MSB` (14-bit, center 8192); sent on bend-strip move, coalescing duplicates.
- Bend range: the synth must be set to match the app's configured range. Optionally send RPN 0 (pitch-bend sensitivity) on connect to set it automatically.
- **Panic** → on ch 1: note-off every tracked active note, then CC120 (all sound off), CC123 (all notes off), and reset bend to 8192. Also fire this on app background / disconnect.

## Transport

- **CoreMIDI**, joining the Mac's Network MIDI session — this is **RTP-MIDI over UDP** (satisfies the UDP/OSC intent), bridge-free, with no AppleMIDI to hand-roll.
- Plain MIDI bytes; nothing MPE-specific on the wire.
- Plugin: a CoreMIDI wrapper (e.g. `flutter_midi_command`). **Verify its current version and network-session support against your Flutter version before committing** — this is the part of the stack that drifts.
- Setup: iPad and Mac on the same LAN; establish the Network MIDI session (the Mac's Audio MIDI Setup is the control point); the app targets that session's destination.
- iOS: requires **`NSLocalNetworkUsageDescription`** in Info.plist (triggers the local-network permission prompt).
- **Auto-connect (iPad-initiated).** The plugin enables the session but can't *initiate* the connection, so the Mac would otherwise have to click "Connect" in Audio MIDI Setup every launch. A thin iOS shim (`ios/Runner/MidiNetworkInitiator.swift`) browses Bonjour for the Mac's session, dials it via `MIDINetworkSession.addConnection`, and remembers it in `UserDefaults` — so after a one-time in-app pick the iPad reconnects on every launch with no clicks. This is the one sanctioned piece of native platform code; it also tightens the iPad's inbound policy to contacts-only, since the iPad now initiates.
- Bonus from this choice: RTP-MIDI's recovery journal substantially mitigates the dropped-note-off stuck-note risk that raw UDP would carry. Panic becomes a safety net rather than a constant need.

## Architecture

Pure-Dart core (headless-testable), behind a single swappable IO seam:

- **Layout model** — the affine map + grid dims + base/octave. Pure.
- **Voice manager** — pointer→note tracking, note on/off, the active-note set for panic. Pure. No channel rotor (single channel).
- **MIDI encoder** — note / bend / CC → bytes. Pure.
- **`MidiSink` interface** — `void send(List<int> bytes)`, with a CoreMIDI implementation. The only IO seam.

The per-voice frame retains inert `bendX / timbreY / pressureZ` fields so per-note MPE *could* slot in later — but nothing populates or routes them now.

## Settings (the entire config surface)

base note · octave shift · global velocity · bend range · MIDI destination · root-highlight toggle · note-label toggle.

## Phase 0 build order

1. Layout model + grid render (CustomPainter), with root highlighting.
2. `Listener`/pointer → cell capture → note on/off (single channel, fixed velocity).
3. CoreMIDI `MidiSink`; connect to the Mac's network session; confirm notes land in the DAW.
4. Panic button.
5. Pitch-bend strip → `0xE0`, with spring-back.
6. Settings surface.

## Deferred (door left open, not built)

- **Per-note MPE** (X-bend / Y-timbre / Z-pressure) — low ROI for a harmonic instrument, needs channel allocation, and Z needs native `majorRadius`.
- **Velocity sensing** — contact area is a weak, laggy source; revisit only as a continuous Z dimension if ever.
- **Other layouts** — the affine model makes them a one-line addition (new `(dCol, dRow)`); none wanted now.
- Glissando / slide retrigger, internal audio, sequencing.
