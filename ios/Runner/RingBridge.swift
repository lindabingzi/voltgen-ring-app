import CoreBluetooth
import Flutter
import Foundation

#if canImport(QCBandSDK)
import QCBandSDK
#endif

/// Bridges the QC Wireless SDK (QCBandSDK) to Dart.
///
/// Same channel contract as android/.../ring/RingBridge.kt (scan events
/// carry services, bluetooth events carry on, scan fails with bluetooth_off) and
/// lib/ring/qc_ring_device.dart (setMonitor{kind, enabled, intervalMinutes?}
/// included). The SDK does not own CoreBluetooth: this
/// class scans and connects, then hands the peripheral to QCSDKManager.
///
/// QCBandSDK ships for device arm64 only, so simulator builds get a stub
/// that reports "unavailable".
///
/// Not verified on a real ring yet.
final class RingBridge: NSObject, FlutterStreamHandler {
  static let channel = "jp.voltgen/ring"
  private static let boundKey = "ring.bound_id"
  private static let scanTimeout: TimeInterval = 15
  private static let connectTimeout: TimeInterval = 20

  private var events: FlutterEventSink?
  private var central: CBCentralManager?
  private var peripheral: CBPeripheral?
  private var ready = false
  private var pendingPermission: FlutterResult?
  private var pendingConnectId: String?
  private var pendingScan = false
  private var scanStop: DispatchWorkItem?
  private var connectTimer: DispatchWorkItem?
  /// Counts time syncs; a late answer of an older one is ignored.
  private var timeSyncRun = 0

  static func register(with registrar: FlutterPluginRegistrar) {
    let bridge = RingBridge()
    let methods = FlutterMethodChannel(name: channel, binaryMessenger: registrar.messenger())
    methods.setMethodCallHandler(bridge.handle)
    FlutterEventChannel(name: "\(channel)/events", binaryMessenger: registrar.messenger())
      .setStreamHandler(bridge)
    // Keep the bridge alive with the registrar.
    registrar.publish(bridge)
  }

  // MARK: FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink: @escaping FlutterEventSink) -> FlutterError? {
    events = eventSink
    if let c = central { emitBluetooth(c.state) }
    emitLink(ready ? "connected" : "disconnected")
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    events = nil
    return nil
  }

  // MARK: Methods

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "requestPermission":
      requestPermission(result)
    case "scan":
      // Off now: say so. The scan still starts once Bluetooth is on.
      if central?.state == .poweredOff {
        pendingScan = true
        result(FlutterError(code: "bluetooth_off", message: "Bluetooth is off", details: nil))
        return
      }
      scan()
      result(nil)
    case "stopScan":
      pendingScan = false
      scanStop?.cancel()
      central?.stopScan()
      result(nil)
    case "connect":
      guard let id = args?["id"] as? String, !id.isEmpty else {
        result(FlutterError(code: "bad_args", message: "id is required", details: nil))
        return
      }
      connect(id)
      result(nil)
    case "forget":
      forget()
      result(nil)
    case "boundId":
      result(UserDefaults.standard.string(forKey: Self.boundKey))
    case "battery":
      guard ready else { return notReady(result) }
      battery(result)
    case "sleep":
      guard ready else { return notReady(result) }
      sleep(dayIndex: args?["dayIndex"] as? Int ?? 0, result)
    case "steps":
      guard ready else { return notReady(result) }
      steps(dayIndex: args?["dayIndex"] as? Int ?? 0, result)
    case "heartRate":
      guard ready else { return notReady(result) }
      heartRate(dayIndex: args?["dayIndex"] as? Int ?? 0, result)
    case "hrv":
      guard ready else { return notReady(result) }
      hrv(dayIndex: args?["dayIndex"] as? Int ?? 0, result)
    case "setMonitor":
      guard ready else { return notReady(result) }
      setMonitor(args, result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func notReady(_ result: FlutterResult) {
    result(FlutterError(code: "not_connected", message: "ring not ready", details: nil))
  }

  private func ensureCentral() -> CBCentralManager {
    if let c = central { return c }
    // Creating the manager is what shows the system Bluetooth prompt.
    let c = CBCentralManager(delegate: self, queue: .main)
    central = c
    return c
  }

  private func requestPermission(_ result: @escaping FlutterResult) {
    switch CBManager.authorization {
    case .allowedAlways:
      _ = ensureCentral()
      result(true)
    case .denied, .restricted:
      result(false)
    default:
      // Only one answer is waited for; an earlier caller must not hang.
      pendingPermission?(false)
      pendingPermission = result
      _ = ensureCentral()
    }
  }

  private func scan() {
    let c = ensureCentral()
    guard c.state == .poweredOn else {
      // A new manager reports its state a moment later; the scan starts
      // from centralManagerDidUpdateState.
      pendingScan = true
      return
    }
    pendingScan = false
    #if canImport(QCBandSDK)
    // Rings already connected at the system level do not advertise.
    let services = [QCBANDSDKSERVERUUID1, QCBANDSDKSERVERUUID2].map { CBUUID(string: $0) }
    for p in c.retrieveConnectedPeripherals(withServices: services) {
      // Found by a ring service, so it is listed as advertising it.
      emitScan(p, rssi: nil, services: services.map { $0.uuidString })
    }
    #endif
    c.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    scanStop?.cancel()
    let stop = DispatchWorkItem { [weak self] in self?.central?.stopScan() }
    scanStop = stop
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.scanTimeout, execute: stop)
  }

  private func connect(_ id: String) {
    let c = ensureCentral()
    guard c.state == .poweredOn else {
      // Retried from centralManagerDidUpdateState.
      pendingConnectId = id
      return
    }
    pendingScan = false
    c.stopScan()
    guard let uuid = UUID(uuidString: id),
          let p = c.retrievePeripherals(withIdentifiers: [uuid]).first else {
      emitLink("disconnected")
      return
    }
    if p.state == .connecting || p.state == .connected, peripheral === p {
      // Nothing new will happen, so say where the link stands.
      emitLink(ready ? "connected" : "connecting")
      return
    }
    if let old = peripheral, old !== p {
      // One ring at a time: let the previous one go first.
      ready = false
      #if canImport(QCBandSDK)
      QCSDKManager.shareInstance().removeAllPeripheral()
      #endif
      c.cancelPeripheralConnection(old)
    }
    peripheral = p
    emitLink("connecting")
    // Rings do not use ANCS (QCCentralManager in the SDK demo does the same).
    c.connect(p, options: [CBConnectPeripheralOptionNotifyOnDisconnectionKey: true])
    connectTimer?.cancel()
    // The bound ring may only be out of range: its request stays so that
    // it links when it is back. A first pairing gives up.
    let bound = id == UserDefaults.standard.string(forKey: Self.boundKey)
    let t = DispatchWorkItem { [weak self] in
      guard let self, !self.ready, let p = self.peripheral else { return }
      if !bound { self.central?.cancelPeripheralConnection(p) }
      self.emitLink("disconnected")
    }
    connectTimer = t
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.connectTimeout, execute: t)
  }

  private func forget() {
    ready = false
    pendingConnectId = nil
    connectTimer?.cancel()
    UserDefaults.standard.removeObject(forKey: Self.boundKey)
    #if canImport(QCBandSDK)
    QCSDKManager.shareInstance().removeAllPeripheral()
    #endif
    if let p = peripheral { central?.cancelPeripheralConnection(p) }
    peripheral = nil
    emitLink("disconnected")
  }

  /// Registers the connected peripheral with the SDK, then syncs time.
  private func register(_ p: CBPeripheral) {
    #if canImport(QCBandSDK)
    let sdk = QCSDKManager.shareInstance()
    sdk.remove(p)
    sdk.add(p) { [weak self] ok in
      DispatchQueue.main.async {
        // A ring forgotten or replaced meanwhile must not be bound again,
        // and the timer belongs to the newer connect.
        guard let self, self.peripheral === p else { return }
        self.connectTimer?.cancel()
        guard ok else {
          self.central?.cancelPeripheralConnection(p)
          self.emitLink("disconnected")
          return
        }
        UserDefaults.standard.set(p.identifier.uuidString, forKey: Self.boundKey)
        // Time sync failing is not fatal for reading history.
        self.timeSyncRun += 1
        let run = self.timeSyncRun
        let done = {
          DispatchQueue.main.async {
            // Once per time sync, and not for a ring that dropped, was
            // forgotten or replaced meanwhile.
            guard run == self.timeSyncRun else { return }
            self.timeSyncRun += 1
            guard self.peripheral === p, p.state == .connected else { return }
            self.ready = true
            self.emitLink("connected")
          }
        }
        QCSDKCmdCreator.setTime(Date(), success: { _ in done() }, failed: { done() })
        // The SDK has no time limit of its own: silence counts as a failed
        // time sync, so the status does not stay on connecting.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { done() }
      }
    }
    #else
    central?.cancelPeripheralConnection(p)
    emitLink("disconnected")
    #endif
  }

  private func battery(_ result: @escaping FlutterResult) {
    #if canImport(QCBandSDK)
    let once = Once(result)
    QCSDKCmdCreator.readBatterySuccess({ [weak self] value, _ in
      once.success(Int(value))
      DispatchQueue.main.async {
        self?.emit(["type": "battery", "value": Int(value)])
      }
    }, failed: {
      once.error("battery", "battery read failed")
    })
    #else
    result(FlutterError(code: "unavailable", message: "QCBandSDK not linked", details: nil))
    #endif
  }

  private func sleep(dayIndex: Int, _ result: @escaping FlutterResult) {
    #if canImport(QCBandSDK)
    let once = Once(result)
    QCSDKCmdCreator.getFulldaySleepDetailData(byDay: dayIndex, sleepDatas: { sleeps, _ in
      // Naps are left out for now; the app shows the main night only.
      let rows: [[String: Int]] = (sleeps ?? []).compactMap { m in
        guard let start = Self.parse(m.realBeginTime() ?? m.happenDate),
              let end = Self.parse(m.realEndTime() ?? m.endTime) else { return nil }
        return ["start": Int(start.timeIntervalSince1970),
                "end": Int(end.timeIntervalSince1970),
                "type": m.type.rawValue]
      }
      once.success(rows)
    }, fail: {
      once.error("sleep", "sleep read failed")
    })
    #else
    result(FlutterError(code: "unavailable", message: "QCBandSDK not linked", details: nil))
    #endif
  }

  /// Answers Dart once, on the main thread. The SDK may call back twice,
  /// off the main thread, or not at all; a read that never answers ends
  /// as "timeout" (same 15 s as the Android bridge).
  private final class Once {
    private var result: FlutterResult?

    init(_ result: @escaping FlutterResult) {
      self.result = result
      DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
        self.finish(FlutterError(code: "timeout", message: "no response from ring", details: nil))
      }
    }

    func success(_ value: Any?) {
      DispatchQueue.main.async { self.finish(value) }
    }

    func error(_ code: String, _ message: String) {
      DispatchQueue.main.async {
        self.finish(FlutterError(code: code, message: message, details: nil))
      }
    }

    private func finish(_ value: Any?) {
      guard let reply = result else { return }
      result = nil
      reply(value)
    }
  }

  /// 15-minute slots of one day. Dart sums them (lib/ring/vitals_codec.dart).
  private func steps(dayIndex: Int, _ result: @escaping FlutterResult) {
    #if canImport(QCBandSDK)
    let once = Once(result)
    QCSDKCmdCreator.getSportDetailData(byDay: dayIndex, sportDatas: { sports in
      let rows: [[String: Any]] = sports.map { m in
        ["date": m.happenDate ?? "",
         "steps": m.totalStepCount,
         "calorie": m.calories,
         "distance": m.distance]
      }
      once.success(rows)
    }, fail: {
      once.error("steps", "steps read failed")
    })
    #else
    result(FlutterError(code: "unavailable", message: "QCBandSDK not linked", details: nil))
    #endif
  }

  /// Scheduled heart rate of one day: one value per slot from midnight,
  /// interval in seconds.
  private func heartRate(dayIndex: Int, _ result: @escaping FlutterResult) {
    #if canImport(QCBandSDK)
    let once = Once(result)
    QCSDKCmdCreator.getSchedualHeartRateData(withDayIndexs: [NSNumber(value: dayIndex)], success: { models in
      guard let m = models.first else {
        once.success(["values": [Int]()])
        return
      }
      let values: [Int] = (m.heartRates ?? []).map { $0.intValue }
      let row: [String: Any] = ["date": m.date ?? "",
                                "interval": m.secondInterval,
                                "values": values]
      once.success(row)
    }, fail: {
      once.error("heart_rate", "heart rate read failed")
    })
    #else
    result(FlutterError(code: "unavailable", message: "QCBandSDK not linked", details: nil))
    #endif
  }

  /// HRV of one day in ms on the SDK's 5-minute grid from midnight.
  private func hrv(dayIndex: Int, _ result: @escaping FlutterResult) {
    #if canImport(QCBandSDK)
    let once = Once(result)
    QCSDKCmdCreator.getHRVSamples(withDayIndexes: [NSNumber(value: dayIndex)], finished: { days, error in
      if error != nil {
        once.error("hrv", "hrv read failed")
        return
      }
      guard let d = days?.first else {
        once.success(["values": [Int]()])
        return
      }
      let values: [Int] = d.samples.map { $0.value }
      let row: [String: Any] = ["date": d.date,
                                "start": Int(d.timestamp),
                                "interval": d.intervalMinutes,
                                "deviceInterval": d.deviceIntervalMinutes,
                                "values": values]
      once.success(row)
    })
    #else
    result(FlutterError(code: "unavailable", message: "QCBandSDK not linked", details: nil))
    #endif
  }

  /// Switches one scheduled measurement. Heart rate and blood pressure
  /// carry an interval in minutes; SpO2, HRV and stress only switch. Blood
  /// pressure is set for the whole day.
  private func setMonitor(_ args: [String: Any]?, _ result: @escaping FlutterResult) {
    guard let kind = args?["kind"] as? String, let enabled = args?["enabled"] as? Bool else {
      result(FlutterError(code: "bad_args", message: "kind and enabled are required", details: nil))
      return
    }
    let minutes = args?["intervalMinutes"] as? Int ?? 0
    if kind == "heartRate" || kind == "bp", !(1...255).contains(minutes) {
      result(FlutterError(code: "bad_args", message: "intervalMinutes must be 1 to 255", details: nil))
      return
    }
    #if canImport(QCBandSDK)
    guard ["heartRate", "spo2", "hrv", "stress", "bp"].contains(kind) else {
      result(FlutterError(code: "unsupported", message: "no ring setting for \(kind)", details: nil))
      return
    }
    let once = Once(result)
    let refused = { once.error("refused", "ring refused \(kind)") }
    switch kind {
    case "heartRate":
      QCSDKCmdCreator.setSchedualHeartRateStatus(enabled, timeInterval: minutes, success: {
        once.success(nil)
      }, fail: {
        refused()
      })
    case "spo2":
      QCSDKCmdCreator.setSchedualBOInfoOn(enabled, success: { _ in
        once.success(nil)
      }, fail: {
        refused()
      })
    case "hrv":
      QCSDKCmdCreator.setSchedualHRVStatus(enabled, finshed: { error in
        if error == nil { once.success(nil) } else { refused() }
      })
    case "stress":
      QCSDKCmdCreator.setSchedualStressStatus(enabled, finshed: { error in
        if error == nil { once.success(nil) } else { refused() }
      })
    default:
      QCSDKCmdCreator.setSchedualBPInfoOn(enabled, beginTime: "00:00", endTime: "23:59",
                                          minuteInterval: minutes, success: { _, _, _, _ in
        once.success(nil)
      }, fail: {
        refused()
      })
    }
    #else
    result(FlutterError(code: "unavailable", message: "QCBandSDK not linked", details: nil))
    #endif
  }

  /// SDK times are local wall-clock strings, "yyyy-MM-dd HH:mm:ss".
  private static let formatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = .autoupdatingCurrent
    f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    return f
  }()

  private static func parse(_ s: String?) -> Date? {
    guard let s, !s.isEmpty else { return nil }
    return formatter.date(from: s)
  }

  // MARK: Events

  private func emitLink(_ link: String) {
    emit(["type": "link", "link": link, "name": peripheral?.name as Any])
  }

  private func emitScan(_ p: CBPeripheral, rssi: Int?, services: [String]) {
    guard let name = p.name, !name.isEmpty else { return }
    emit(["type": "scan", "id": p.identifier.uuidString, "name": name, "rssi": rssi as Any,
          "services": services])
  }

  /// Only on and off are news; unknown, resetting and unauthorized are not.
  private func emitBluetooth(_ state: CBManagerState) {
    switch state {
    case .poweredOn: emit(["type": "bluetooth", "on": true])
    case .poweredOff: emit(["type": "bluetooth", "on": false])
    default: break
    }
  }

  private func emit(_ event: [String: Any]) {
    events?(event)
  }
}

extension RingBridge: CBCentralManagerDelegate {
  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    emitBluetooth(central.state)
    if let r = pendingPermission, CBManager.authorization != .notDetermined {
      pendingPermission = nil
      r(CBManager.authorization == .allowedAlways)
    }
    if central.state == .poweredOn, let id = pendingConnectId {
      pendingConnectId = nil
      connect(id)
    }
    if central.state == .poweredOn, pendingScan {
      scan()
    }
    if central.state != .poweredOn, ready {
      ready = false
      emitLink("disconnected")
    }
    // Turning Bluetooth off drops the link without a disconnect callback.
    // Link the bound ring again when Bluetooth is back.
    if central.state == .poweredOff, pendingConnectId == nil, let p = peripheral,
       p.identifier.uuidString == UserDefaults.standard.string(forKey: Self.boundKey) {
      pendingConnectId = p.identifier.uuidString
    }
  }

  func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                      advertisementData: [String: Any], rssi RSSI: NSNumber) {
    let uuids = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? [])
      + (advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] as? [CBUUID] ?? [])
    emitScan(peripheral, rssi: RSSI.intValue, services: uuids.map { $0.uuidString })
  }

  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
    guard peripheral === self.peripheral else {
      // A ring that was let go in the meantime.
      central.cancelPeripheralConnection(peripheral)
      return
    }
    register(peripheral)
  }

  func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral,
                      error: Error?) {
    guard peripheral === self.peripheral else { return }
    connectTimer?.cancel()
    emitLink("disconnected")
  }

  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
                      error: Error?) {
    // A ring that was let go must not take down the link to the current one.
    guard peripheral === self.peripheral else { return }
    #if canImport(QCBandSDK)
    QCSDKManager.shareInstance().removeAllPeripheral()
    #endif
    let wasReady = ready
    ready = false
    emitLink("disconnected")
    // Out of range: ask again. The request has no time limit, so the ring
    // links when it is back.
    if wasReady, central.state == .poweredOn {
      central.connect(peripheral, options: [CBConnectPeripheralOptionNotifyOnDisconnectionKey: true])
    }
  }
}
