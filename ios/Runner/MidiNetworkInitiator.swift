import CoreMIDI
import Flutter
import Foundation

/// Lets the iPad *initiate* an RTP-MIDI (AppleMIDI) session to a Mac — the one
/// thing `flutter_midi_command` can't do (it exposes session enable + a
/// hardcoded `.anyone` policy, but no `addConnection`). This browses Bonjour for
/// Macs running a Network MIDI session, dials the chosen one via CoreMIDI's
/// `MIDINetworkSession`, remembers it in `UserDefaults`, and auto-reconnects
/// whenever it reappears — so after a one-time pick the connection comes back on
/// every launch with no clicks in Audio MIDI Setup.
///
/// This is the deliberate, narrow exception to the project's "no native code"
/// rule (see CLAUDE.md): it covers connection *initiation* only. Byte transport
/// and device enumeration stay with the plugin.
final class MidiNetworkInitiator: NSObject {
  private static let serviceType = "_apple-midi._udp."
  private static let rememberedKey = "midi_network_remembered_host"

  /// The iPad initiates, so it needn't accept unsolicited invitations from
  /// anyone — only Macs we've dialed (added as contacts). If this stricter
  /// policy ever blocks the iPad-initiated session on some device, flip this to
  /// `false` to fall back to the plugin's `.anyone`. Validate on-device.
  private static let hardenInboundPolicy = true

  private let session = MIDINetworkSession.default()
  private let browser = NetServiceBrowser()
  private let defaults = UserDefaults.standard

  /// Discovered Mac sessions, keyed by Bonjour service name.
  private var services: [String: NetService] = [:]
  /// Services mid-resolve, held so ARC doesn't deallocate them.
  private var resolving: Set<NetService> = []
  /// Hosts we've dialed, keyed by name (kept for contact cleanup on forget).
  private var dialedHosts: [String: MIDINetworkHost] = [:]

  private var discoveredSink: FlutterEventSink?
  private var statusSink: FlutterEventSink?

  private var rememberedHost: String? {
    get { defaults.string(forKey: Self.rememberedKey) }
    set { defaults.set(newValue, forKey: Self.rememberedKey) }
  }

  // MARK: - Registration

  func register(with messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(
      name: "isomorphic_keyboard/midi_network", binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    FlutterEventChannel(
      name: "isomorphic_keyboard/midi_network/discovered", binaryMessenger: messenger
    ).setStreamHandler(
      EventForwarder(
        onListen: { [weak self] sink in
          self?.discoveredSink = sink
          self?.emitDiscovered()
        },
        onCancel: { [weak self] in self?.discoveredSink = nil }))
    FlutterEventChannel(
      name: "isomorphic_keyboard/midi_network/status", binaryMessenger: messenger
    ).setStreamHandler(
      EventForwarder(
        onListen: { [weak self] sink in
          self?.statusSink = sink
          self?.emitStatus()
        },
        onCancel: { [weak self] in self?.statusSink = nil }))

    browser.delegate = self
    NotificationCenter.default.addObserver(
      self, selector: #selector(sessionChanged),
      name: Notification.Name(MIDINetworkNotificationSessionDidChange), object: nil)
  }

  // MARK: - Method calls

  private func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    switch call.method {
    case "start":
      start()
    case "connect":
      if let name = call.arguments as? String { connect(name: name) }
    case "forget":
      forget()
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    result(nil)
  }

  private func start() {
    session.isEnabled = true
    if Self.hardenInboundPolicy {
      session.connectionPolicy = .hostsInContactList
    }
    browser.stop()
    browser.searchForServices(ofType: Self.serviceType, inDomain: "local.")
  }

  /// Remember [name] as the auto-reconnect target and dial it if it's visible.
  private func connect(name: String) {
    rememberedHost = name
    if let service = services[name] { dial(service) }
  }

  private func forget() {
    let name = rememberedHost
    rememberedHost = nil
    if let name = name {
      removeConnection(named: name)
      if Self.hardenInboundPolicy, let host = dialedHosts[name] {
        _ = session.removeContact(host)
      }
      dialedHosts[name] = nil
    }
    emitStatus()
  }

  // MARK: - Dialing

  private func dial(_ service: NetService) {
    statusSink?(["phase": "connecting", "host": service.name])
    resolving.insert(service)
    service.delegate = self
    service.resolve(withTimeout: 5)
  }

  private func addConnection(to service: NetService) {
    let host = MIDINetworkHost(name: service.name, netService: service)
    if Self.hardenInboundPolicy { _ = session.addContact(host) }
    if session.addConnection(MIDINetworkConnection(host: host)) {
      dialedHosts[service.name] = host
    }
    emitStatus()
  }

  private func removeConnection(named name: String) {
    for connection in session.connections() where connection.host.name == name {
      session.removeConnection(connection)
    }
  }

  // MARK: - Events out

  private func emitDiscovered() {
    discoveredSink?(services.keys.sorted())
  }

  @objc private func sessionChanged() { emitStatus() }

  private func emitStatus() {
    if let connection = session.connections().first {
      statusSink?(["phase": "connected", "host": connection.host.name])
    } else if let remembered = rememberedHost, services[remembered] != nil {
      statusSink?(["phase": "connecting", "host": remembered])
    } else {
      statusSink?(["phase": "idle"])
    }
  }
}

// MARK: - Bonjour discovery

extension MidiNetworkInitiator: NetServiceBrowserDelegate {
  func netServiceBrowser(
    _ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool
  ) {
    // Skip the iPad's own advertised session.
    if service.name == session.localName { return }
    services[service.name] = service
    if !moreComing { emitDiscovered() }
    if service.name == rememberedHost { dial(service) }
  }

  func netServiceBrowser(
    _ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool
  ) {
    services[service.name] = nil
    removeConnection(named: service.name)
    dialedHosts[service.name] = nil
    if !moreComing { emitDiscovered() }
    emitStatus()
  }
}

extension MidiNetworkInitiator: NetServiceDelegate {
  func netServiceDidResolveAddress(_ service: NetService) {
    resolving.remove(service)
    addConnection(to: service)
  }

  func netService(_ service: NetService, didNotResolve errorDict: [String: NSNumber]) {
    resolving.remove(service)
    emitStatus()
  }
}

// MARK: - Event channel forwarding

/// Adapts the two event channels onto closures so the initiator can hold the
/// sinks directly, without a stream-handler class per channel.
private final class EventForwarder: NSObject, FlutterStreamHandler {
  private let onListenCallback: (@escaping FlutterEventSink) -> Void
  private let onCancelCallback: () -> Void

  init(
    onListen: @escaping (@escaping FlutterEventSink) -> Void,
    onCancel: @escaping () -> Void
  ) {
    self.onListenCallback = onListen
    self.onCancelCallback = onCancel
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    onListenCallback(events)
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    onCancelCallback()
    return nil
  }
}
