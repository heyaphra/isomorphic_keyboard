# Receiving MIDI on the Mac

The iPad sends to a CoreMIDI **Network MIDI session** (RTP-MIDI over UDP). Set up the Mac as the receiver so you can test end-to-end.

> Exact menu names vary slightly by macOS version; the flow is stable.

1. Open **Audio MIDI Setup** (in `/Applications/Utilities`).
2. Show the MIDI window: **Window → Show MIDI Studio**.
3. Double-click the **Network** icon.
4. Under **My Sessions**, click **+** to create a session and tick its checkbox to enable it.
5. Set **Who may connect to me** to **Anyone** — the iPad initiates the connection, so the Mac only needs to accept it.
6. In your DAW, select the network session as a MIDI input.

That's the entire one-time Mac setup. **You do not click "Connect" in the Directory each launch** — the iPad dials the Mac itself.

## Connecting (the iPad does it)
- On first run, open the app's MIDI picker (tap the Wi-Fi icon), and under **Macs (network)** tap your Mac. The app remembers it.
- After that it's automatic: on every launch the app re-dials that Mac the moment it appears on the network — **no clicking in Audio MIDI Setup**.
- Tap **Forget** in the picker to stop auto-reconnecting to that Mac.
- Wired alternative: a direct USB cable from iPad to Mac is auto-enumerated as a MIDI device (no network session, no setup) — a handy fallback.

## iPad side
- The app needs **`NSLocalNetworkUsageDescription`** in `Info.plist`; iOS will prompt for local-network permission on first run. Grant it, or the iPad can't reach the Mac.
- Keep both devices on the same Wi-Fi (5 GHz, same access point) for low latency.

## Quick sanity check
Point the DAW's input at the session, play a pad, and watch for incoming note events. If nothing arrives: confirm the local-network permission was granted, that both devices are on the same subnet, and that the session is enabled on the Mac.
