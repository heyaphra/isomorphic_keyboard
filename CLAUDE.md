# CLAUDE.md — Isomorphic Keyboard

An iPad Flutter app: an isomorphic MIDI instrument (8×8 grid) for playing chords/voicings, sending MIDI to a Mac DAW over the network. No internal audio — it's a pure controller. The source of truth for the design is `docs/DESIGN_SPEC.md`.

## Stack
- Flutter / Dart 3, target: iPad (iOS).
- Receiver: a Mac running a DAW, reached via a CoreMIDI **Network MIDI session** (RTP-MIDI over UDP). Bridge-free.
- One MIDI plugin (a CoreMIDI wrapper, e.g. `flutter_midi_command`) — plus one thin first-party network-session connect shim (see Non-negotiables).

## Architecture
- `lib/core/` is **pure Dart** — no Flutter, no `dart:io`. Holds the layout model, the voice manager, and the MIDI encoder. Must stay unit-testable headless.
- The UI is thin: a `CustomPainter` grid + a single `Listener` for raw pointer events.
- `MidiSink` is the only IO seam. The core emits MIDI byte lists; the sink puts them on the wire.

## Non-negotiables (decided — do not change or expand)
- **Single MIDI channel (ch 1).** No MPE, no per-note channels, no channel allocation.
- **No velocity sensing.** Fixed global velocity (default 100).
- **Exactly one layout:** 8×8, fourths, chromatic — affine map `note = base + col·1 + row·5`. Do not add other layouts (no Wicki-Hayden, harmonic table, or in-key modes).
- **No native platform code — one sanctioned exception: the network-session connect shim.** Pure Dart plus the one CoreMIDI plugin, with a single deliberate exception: a thin iOS shim (`ios/Runner/MidiNetworkInitiator.swift`) lets the iPad *initiate* the RTP-MIDI session, which the plugin can't. It dials the chosen Mac and remembers it, so the connection auto-restores on every launch with no Audio MIDI Setup clicks (resolving "the one real risk"). Scoped to connection initiation only — byte transport and device enumeration stay with the plugin. Do not add native code beyond this.
- **Input is raw `Listener` + `PointerEvent`, tracked per pointer id — never `GestureDetector`** (its gesture arena adds latency and breaks multitouch).
- **Pads capture the touch on down; movement does not retrigger.** No glissando.
- The `Voice` model carries inert `bendX / timbreY / pressureZ` fields reserved for a possible future MPE phase. **Leave them inert.** Do not wire MPE.

## Conventions
- Lean / YAGNI: build only what the current phase needs; defer complexity; ask before adding dependencies or scope.
- Small, composable widgets. No business logic in widgets — it lives in `lib/core/`.
- Run `flutter analyze` and `flutter test` before considering work done.

## Commands
- Run: `flutter run`
- Test: `flutter test`
- Lint: `flutter analyze`

## The one real risk
The CoreMIDI plugin's Network MIDI session support is the part of the stack most likely to have shifted. Verify the current version/API and validate end-to-end (notes reaching the DAW) early, before building UI on top.
