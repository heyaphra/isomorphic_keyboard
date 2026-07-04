import 'package:flutter/material.dart';

import '../app/midi_connection.dart';
import '../midi/network_midi_initiator.dart';

/// Lists the Macs the iPad can dial (network sessions) plus any wired
/// USB/BLE destinations, and lets one be connected. Shown inside the settings
/// sheet (and a startup dialog) — reads/writes the shared [MidiConnection].
///
/// Picking a Mac remembers it: the native side auto-reconnects on later
/// launches, so this picker is a first-run convenience, not a per-session chore.
class MidiDestinationPicker extends StatelessWidget {
  const MidiDestinationPicker({super.key, required this.connection});

  final MidiConnection connection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: connection,
      builder: (context, _) {
        final hosts = connection.hosts;
        final devices = connection.devices;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('MIDI destination', style: theme.textTheme.titleMedium),
                const Spacer(),
                if (connection.busy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  IconButton(
                    onPressed: connection.refresh,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Rescan',
                  ),
              ],
            ),
            if (connection.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  connection.error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            _SectionLabel('Macs (network)', theme),
            if (hosts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Looking for Macs… enable a Network MIDI session on the Mac '
                  '(Audio MIDI Setup) and set "Who may connect to me" to Anyone.',
                ),
              )
            else
              for (final host in hosts) _HostTile(connection, host, theme),
            if (devices.isNotEmpty) ...[
              const SizedBox(height: 8),
              _SectionLabel('Other destinations', theme),
              for (final d in devices)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    connection.connected?.id == d.id
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: connection.connected?.id == d.id
                        ? theme.colorScheme.primary
                        : null,
                  ),
                  title: Text(d.name),
                  subtitle: Text(d.type),
                  trailing: connection.connected?.id == d.id
                      ? TextButton(
                          onPressed: connection.disconnect,
                          child: const Text('Disconnect'),
                        )
                      : TextButton(
                          onPressed: () => connection.connect(d),
                          child: const Text('Connect'),
                        ),
                ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: connection.sendTestNote,
              icon: const Icon(Icons.music_note),
              label: const Text('Send test note (C3)'),
            ),
          ],
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, this.theme);

  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _HostTile extends StatelessWidget {
  const _HostTile(this.connection, this.host, this.theme);

  final MidiConnection connection;
  final NetworkHost host;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final status = connection.netStatus;
    final isThis = status.hostName == host.name;
    final connected = isThis && status.phase == NetworkPhase.connected;
    final connecting = isThis && status.phase == NetworkPhase.connecting;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        connected ? Icons.check_circle : Icons.lan_outlined,
        color: connected ? theme.colorScheme.primary : null,
      ),
      title: Text(host.name),
      subtitle: Text(
        connected ? 'connected' : (connecting ? 'connecting…' : 'network'),
      ),
      trailing: connecting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : connected
          ? TextButton(
              onPressed: connection.forgetHost,
              child: const Text('Forget'),
            )
          : TextButton(
              onPressed: () => connection.connectHost(host),
              child: const Text('Connect'),
            ),
    );
  }
}
