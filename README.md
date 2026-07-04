# Isomorphic Keyboard — Claude Code handoff kit

Everything needed to start building the iPad isomorphic MIDI keyboard with Claude Code.

## What's inside
- `KICKOFF_PROMPT.md` — paste this into Claude Code as the first message to start Phase 0.
- `CLAUDE.md` — durable project constraints; place at the repo root so Claude Code auto-loads it.
- `docs/DESIGN_SPEC.md` — the full, finalized design (the source of truth).
- `docs/MAC_MIDI_SETUP.md` — how to set up the Mac to receive, so you can test end-to-end.
- `starter/lib/`, `starter/test/` — the agreed core contracts (`IsoLayout`, `MidiMessages`, `VoiceManager`, `MidiSink`) plus a layout unit test. These are decided seams, not a finished app.

## How to use
1. Create the Flutter project: `flutter create isomorphic_keyboard` (or open an existing repo).
2. Copy `CLAUDE.md` to the repo root, and `docs/` into the repo.
3. Copy `starter/lib/*` into `lib/` and `starter/test/*` into `test/`. Fix the test's import to match your package name.
4. Open Claude Code in the repo and paste `KICKOFF_PROMPT.md` as your first message.

## Note
The `starter/` files pin the architecture we agreed on (a pure-Dart core behind a single `MidiSink`). `CoreMidiSink` is a stub — wiring it to the CoreMIDI plugin is the first real task, and the riskiest, so validate that notes reach the DAW before building any UI on top.
