import CoreBluetooth
import Foundation
import Observation
import WidgetKit

struct DiscoveredPeripheral: Identifiable, Equatable {
    let id: UUID
    let name: String
    let rssi: Int
    let model: DeviceModel
    let peripheral: CBPeripheral?
}

enum ConnectionState: Equatable {
    case disconnected
    case scanning
    case connecting
    case discovering
    case connected
    case demoConnected

    var displayText: String {
        switch self {
        case .disconnected: return "未连接"
        case .scanning: return "正在扫描…"
        case .connecting: return "正在连接…"
        case .discovering: return "读取设备信息…"
        case .connected: return "已连接"
        case .demoConnected: return "模拟设备已连接"
        }
    }

    var isActive: Bool {
        self == .connected || self == .demoConnected
    }
}

enum BLEError: LocalizedError {
    case notConnected
    case characteristicMissing
    case timeout
    case bluetoothUnavailable

    var errorDescription: String? {
        switch self {
        case .notConnected: return "设备未连接"
        case .characteristicMissing: return "未找到 IQOS 控制特征值"
        case .timeout: return "设备响应超时"
        case .bluetoothUnavailable: return "蓝牙未开启或未授权"
        }
    }
}

@MainActor
@Observable
final class BLEManager: NSObject {
    // MARK: - Published State

    var bluetoothState: CBManagerState = .unknown
    var connectionState: ConnectionState = .disconnected
    var discoveredDevices: [DiscoveredPeripheral] = []
    var showAllBLEDevices: Bool = false

    var deviceName: String = "未连接设备"
    var deviceModel: DeviceModel = .unknown
    var rssi: Int?
    var batteryLevel: Int?
    var deviceInfo = DeviceInfo()
    var stickFirmware: FirmwareVersion?
    var holderFirmware: FirmwareVersion?
    var stickProductNumber: String?
    var holderProductNumber: String?
    var diagnostics = DiagnosticData()

    var brightness: BrightnessLevel = .high
    var flexBatteryMode: FlexBatteryMode = .performance
    var pauseModeEnabled: Bool = true
    var flexPuffEnabled: Bool = true
    var autoStartEnabled: Bool = true
    var smartGestureEnabled: Bool = true
    var vibrationSettings = VibrationSettings.default
    var isDeviceLocked: Bool = false
    var isFindingDevice: Bool = false

    var isBusy: Bool = false
    var lastErrorMessage: String?
    var lastSyncedAt: Date?

    // Preferences
    var autoReconnect: Bool {
        didSet { UserDefaults.standard.set(autoReconnect, forKey: Keys.autoReconnect) }
    }

    let logger: DebugLogger
    private weak var usageStore: UsageStore?

    // MARK: - CoreBluetooth Internals

    private var centralManager: CBCentralManager!
    private var activePeripheral: CBPeripheral?
    private var batteryCharacteristic: CBCharacteristic?
    private var scpCharacteristic: CBCharacteristic?

    private var pendingSCPContinuation: CheckedContinuation<[UInt8], Error>?
    private var scpTimeoutTask: Task<Void, Never>?
    private var isExecutingSCPCommand = false

    private enum Keys {
        static let lastPeripheralID = "iqos.lastPeripheralID"
        static let autoReconnect = "iqos.autoReconnect"
    }

    init(logger: DebugLogger, usageStore: UsageStore) {
        self.logger = logger
        self.usageStore = usageStore
        self.autoReconnect = UserDefaults.standard.object(forKey: Keys.autoReconnect) as? Bool ?? true
        super.init()
        self.centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    // MARK: - Scanning & Connection

    func startScan() {
        guard bluetoothState == .poweredOn else {
            lastErrorMessage = BLEError.bluetoothUnavailable.localizedDescription
            logger.log(.warn, "蓝牙未就绪，无法扫描 (state=\(bluetoothState.rawValue))")
            return
        }
        discoveredDevices.removeAll()
        connectionState = .scanning
        logger.log(.info, "开始扫描附近 IQOS 设备")
        let services: [CBUUID]? = showAllBLEDevices ? nil : [BLEConstants.iqosCoreServiceUUID]
        centralManager.scanForPeripherals(
            withServices: services,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )
    }

    func stopScan() {
        centralManager.stopScan()
        if connectionState == .scanning {
            connectionState = .disconnected
        }
    }

    func connect(to item: DiscoveredPeripheral) {
        guard let peripheral = item.peripheral else { return }
        stopScan()
        lastErrorMessage = nil
        connectionState = .connecting
        deviceName = item.name
        deviceModel = item.model
        rssi = item.rssi
        activePeripheral = peripheral
        peripheral.delegate = self
        UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: Keys.lastPeripheralID)
        logger.log(.info, "正在连接 \(item.name) (\(item.model.rawValue))")
        centralManager.connect(peripheral, options: nil)
    }

    func tryAutoReconnectIfNeeded() {
        guard autoReconnect,
              bluetoothState == .poweredOn,
              connectionState == .disconnected,
              let idString = UserDefaults.standard.string(forKey: Keys.lastPeripheralID),
              let uuid = UUID(uuidString: idString) else {
            return
        }
        let known = centralManager.retrievePeripherals(withIdentifiers: [uuid])
        guard let peripheral = known.first else { return }
        let name = peripheral.name ?? "IQOS 设备"
        let item = DiscoveredPeripheral(
            id: peripheral.identifier,
            name: name,
            rssi: -60,
            model: DeviceModel.from(localName: name),
            peripheral: peripheral
        )
        logger.log(.info, "尝试自动重连上次设备: \(name)")
        connect(to: item)
    }

    func disconnect() {
        if connectionState == .demoConnected {
            resetDeviceState()
            logger.log(.info, "已断开模拟设备")
            return
        }
        if let peripheral = activePeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
        resetDeviceState()
    }

    /// Connect a realistic mock ILUMA i PRIME device for UI preview & Simulator testing.
    func connectDemoDevice() {
        stopScan()
        connectionState = .demoConnected
        deviceName = "IQOS ILUMA i PRIME (演示)"
        deviceModel = .ilumaIPrime
        rssi = -48
        batteryLevel = 84
        deviceInfo = DeviceInfo(
            modelNumber: "ILUMA-I-PRIME",
            serialNumber: "DEMO987654321",
            softwareRevision: "2.4.1",
            manufacturerName: "PMI (Demo)"
        )
        stickFirmware = FirmwareVersion(major: 2, minor: 5, patch: 7, year: 25)
        holderFirmware = FirmwareVersion(major: 1, minor: 8, patch: 2, year: 25)
        stickProductNumber = "M0012DEMO88"
        holderProductNumber = "H0045DEMO99"
        diagnostics = DiagnosticData(totalSmokingCount: 412, daysUsed: 29, batteryVoltage: 4.08)
        brightness = .high
        flexBatteryMode = .performance
        pauseModeEnabled = true
        flexPuffEnabled = true
        autoStartEnabled = true
        smartGestureEnabled = true
        vibrationSettings = VibrationSettings(
            chargeStart: true,
            heatingStart: true,
            startingToUse: true,
            puffEnd: true,
            manuallyTerminated: false
        )
        isDeviceLocked = false
        lastSyncedAt = Date()
        logger.log(.info, "已进入模拟设备模式 (IQOS ILUMA i PRIME)")

        usageStore?.seedDemoDataIfNeeded(totalCount: 412)
        syncWidgetSnapshot()
    }

    private func resetDeviceState() {
        activePeripheral = nil
        batteryCharacteristic = nil
        scpCharacteristic = nil
        cancelPendingSCP(with: BLEError.notConnected)
        connectionState = .disconnected
        deviceName = "未连接设备"
        deviceModel = .unknown
        rssi = nil
        batteryLevel = nil
        deviceInfo = DeviceInfo()
        stickFirmware = nil
        holderFirmware = nil
        stickProductNumber = nil
        holderProductNumber = nil
        diagnostics = DiagnosticData()
        isFindingDevice = false
    }

    // MARK: - Refresh All Device Data

    func refreshAll() async {
        guard connectionState.isActive else { return }
        if connectionState == .demoConnected {
            lastSyncedAt = Date()
            syncWidgetSnapshot()
            return
        }

        isBusy = true
        defer { isBusy = false }

        if let peripheral = activePeripheral, let batteryChar = batteryCharacteristic {
            peripheral.readValue(for: batteryChar)
        }
        activePeripheral?.readRSSI()

        // 1. Diagnostics (puff count, days used, battery voltage)
        var diag = DiagnosticData()
        for cmd in ProtocolCodec.allDiagnosisCommands {
            if let resp = try? await sendSCPRequest(cmd) {
                try? ProtocolCodec.parseDiagnosisFrame(resp, into: &diag)
            }
        }
        diagnostics = diag

        // 2. Firmware & Product numbers
        if let resp = try? await sendSCPRequest(ProtocolCodec.loadStickFirmwareCommand) {
            stickFirmware = try? ProtocolCodec.parseFirmware(resp, kind: .stick)
        }
        if let resp = try? await sendSCPRequest(ProtocolCodec.loadStickProductNumberCommand) {
            stickProductNumber = try? ProtocolCodec.parseProductNumber(resp, kind: .stick)
        }
        if deviceModel.supportsHolderFeatures {
            if let resp = try? await sendSCPRequest(ProtocolCodec.loadHolderFirmwareCommand) {
                holderFirmware = try? ProtocolCodec.parseFirmware(resp, kind: .holder)
            }
            if let resp = try? await sendSCPRequest(ProtocolCodec.loadHolderProductNumberCommand) {
                holderProductNumber = try? ProtocolCodec.parseProductNumber(resp, kind: .holder)
            }
        }

        // 3. Controls state
        if deviceModel.supports(.brightness),
           let resp = try? await sendSCPRequest(ProtocolCodec.loadBrightnessCommand),
           let level = try? ProtocolCodec.parseBrightness(resp) {
            brightness = level
        }
        if deviceModel.supports(.flexBattery) {
            if let resp = try? await sendSCPRequest(ProtocolCodec.loadFlexBatteryCommand),
               let mode = try? ProtocolCodec.parseFlexBatteryMode(resp) {
                flexBatteryMode = mode
            }
            if let resp = try? await sendSCPRequest(ProtocolCodec.loadPauseModeCommand),
               let pause = try? ProtocolCodec.parsePauseMode(resp) {
                pauseModeEnabled = pause
            }
        }
        if deviceModel.supports(.flexPuff),
           let resp = try? await sendSCPRequest(ProtocolCodec.loadFlexPuffCommand),
           let enabled = try? ProtocolCodec.parseFlexPuff(resp) {
            flexPuffEnabled = enabled
        }
        if deviceModel.supports(.autoStart),
           let resp = try? await sendSCPRequest(ProtocolCodec.loadAutoStartCommand),
           let enabled = try? ProtocolCodec.parseAutoStart(resp) {
            autoStartEnabled = enabled
        }
        if deviceModel.supports(.vibration),
           let resp = try? await sendSCPRequest(ProtocolCodec.loadVibrationSettingsCommand),
           var vib = try? ProtocolCodec.parseVibrationSettings(resp, model: deviceModel) {
            if deviceModel.supports(.chargeStartVibration),
               let chargeResp = try? await sendSCPRequest(ProtocolCodec.loadVibrateChargeStartCommand),
               let chargeOn = try? ProtocolCodec.parseChargeStartVibration(chargeResp) {
                vib.chargeStart = chargeOn
            }
            vibrationSettings = vib
        }

        lastSyncedAt = Date()
        if let total = diagnostics.totalSmokingCount {
            usageStore?.recordObservedTotalCount(Int(total))
        }
        syncWidgetSnapshot()
    }

    // MARK: - Device Controls

    func setBrightness(_ level: BrightnessLevel) async {
        brightness = level
        guard connectionState == .connected else { return }
        await sendSequence(ProtocolCodec.setBrightnessCommands(level), label: "亮度=\(level.displayName)")
    }

    func setFlexBatteryMode(_ mode: FlexBatteryMode) async {
        flexBatteryMode = mode
        guard connectionState == .connected else { return }
        await sendSequence(ProtocolCodec.setFlexBatteryCommands(mode), label: "电池模式=\(mode.displayName)")
    }

    func setPauseMode(_ enabled: Bool) async {
        pauseModeEnabled = enabled
        guard connectionState == .connected else { return }
        await sendSequence(ProtocolCodec.setPauseModeCommands(enabled: enabled), label: "暂停模式=\(enabled)")
    }

    func setFlexPuff(_ enabled: Bool) async {
        flexPuffEnabled = enabled
        guard connectionState == .connected else { return }
        await sendSequence([ProtocolCodec.setFlexPuffCommand(enabled: enabled)], label: "FlexPuff=\(enabled)")
    }

    func setAutoStart(_ enabled: Bool) async {
        autoStartEnabled = enabled
        guard connectionState == .connected else { return }
        await sendSequence([ProtocolCodec.setAutoStartCommand(enabled: enabled)], label: "自动加热=\(enabled)")
    }

    func setSmartGesture(_ enabled: Bool) async {
        smartGestureEnabled = enabled
        guard connectionState == .connected else { return }
        await sendSequence([ProtocolCodec.setSmartGestureCommand(enabled: enabled)], label: "智能手势=\(enabled)")
    }

    func setVibration(_ settings: VibrationSettings) async {
        vibrationSettings = settings
        guard connectionState == .connected else { return }
        do {
            let commands = try ProtocolCodec.buildVibrationUpdateCommands(settings, model: deviceModel)
            await sendSequence(commands, label: "更新震动设置")
        } catch {
            lastErrorMessage = error.localizedDescription
            logger.log(.error, error.localizedDescription)
        }
    }

    func setDeviceLocked(_ locked: Bool) async {
        isDeviceLocked = locked
        guard connectionState == .connected else { return }
        let commands = locked ? ProtocolCodec.lockCommands : ProtocolCodec.unlockCommands
        await sendSequence(commands, label: locked ? "锁定设备" : "解锁设备")
    }

    func toggleFindDevice() async {
        let next = !isFindingDevice
        isFindingDevice = next
        guard connectionState == .connected else { return }
        let cmd = next ? ProtocolCodec.startVibrateCommand : ProtocolCodec.stopVibrateCommand
        await sendSequence([cmd], label: next ? "查找设备(震动)" : "停止震动")
    }

    // MARK: - Low-Level SCP Transport

    private func sendSequence(_ commands: [[UInt8]], label: String) async {
        isBusy = true
        defer { isBusy = false }
        do {
            for cmd in commands {
                try await writeSCP(cmd)
                try? await Task.sleep(for: .milliseconds(80))
            }
            logger.log(.info, "操作成功: \(label)")
        } catch {
            lastErrorMessage = error.localizedDescription
            logger.log(.error, "操作失败 (\(label)): \(error.localizedDescription)")
        }
    }

    private func writeSCP(_ bytes: [UInt8]) async throws {
        guard let peripheral = activePeripheral, let char = scpCharacteristic else {
            throw BLEError.characteristicMissing
        }
        logger.logHex(.tx, prefix: "SCP", bytes: bytes)
        peripheral.writeValue(Data(bytes), for: char, type: .withResponse)
    }

    private func sendSCPRequest(_ bytes: [UInt8]) async throws -> [UInt8] {
        guard activePeripheral != nil, scpCharacteristic != nil else {
            throw BLEError.characteristicMissing
        }

        while isExecutingSCPCommand {
            try? await Task.sleep(for: .milliseconds(30))
        }
        isExecutingSCPCommand = true
        defer { isExecutingSCPCommand = false }

        return try await withCheckedThrowingContinuation { continuation in
            self.pendingSCPContinuation = continuation
            self.scpTimeoutTask?.cancel()
            self.scpTimeoutTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled else { return }
                self?.cancelPendingSCP(with: BLEError.timeout)
            }
            Task { @MainActor in
                do {
                    try await self.writeSCP(bytes)
                } catch {
                    self.cancelPendingSCP(with: error)
                }
            }
        }
    }

    private func resolvePendingSCP(with bytes: [UInt8]) {
        scpTimeoutTask?.cancel()
        scpTimeoutTask = nil
        if let continuation = pendingSCPContinuation {
            pendingSCPContinuation = nil
            continuation.resume(returning: bytes)
        }
    }

    private func cancelPendingSCP(with error: Error) {
        scpTimeoutTask?.cancel()
        scpTimeoutTask = nil
        if let continuation = pendingSCPContinuation {
            pendingSCPContinuation = nil
            continuation.resume(throwing: error)
        }
    }

    private func syncWidgetSnapshot() {
        let snapshot = SharedDeviceSnapshot(
            deviceName: deviceName,
            modelName: deviceModel.rawValue,
            batteryLevel: batteryLevel,
            todayCount: usageStore?.todayCount ?? 0,
            totalCount: diagnostics.totalSmokingCount.map(Int.init),
            batteryVoltage: diagnostics.batteryVoltage,
            isConnected: connectionState.isActive,
            updatedAt: Date()
        )
        SharedStore.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// MARK: - CBCentralManagerDelegate

extension BLEManager: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            self.bluetoothState = central.state
            self.logger.log(.info, "蓝牙状态变更: \(central.state.rawValue)")
            if central.state == .poweredOn {
                self.tryAutoReconnectIfNeeded()
            } else if self.connectionState == .connected {
                self.resetDeviceState()
            }
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let localName = (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? peripheral.name
            ?? "未知设备"

        Task { @MainActor in
            let model = DeviceModel.from(localName: localName)
            let isLikelyIQOS = model != .unknown || localName.uppercased().contains("IQOS")
            guard self.showAllBLEDevices || isLikelyIQOS else { return }

            let item = DiscoveredPeripheral(
                id: peripheral.identifier,
                name: localName,
                rssi: RSSI.intValue,
                model: model,
                peripheral: peripheral
            )

            if let idx = self.discoveredDevices.firstIndex(where: { $0.id == item.id }) {
                self.discoveredDevices[idx] = item
            } else {
                self.discoveredDevices.append(item)
                self.logger.log(.info, "发现设备: \(localName) (RSSI \(RSSI.intValue))")
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            self.connectionState = .discovering
            self.logger.log(.info, "物理连接成功，正在发现服务…")
            peripheral.discoverServices([
                BLEConstants.iqosCoreServiceUUID,
                BLEConstants.deviceInfoServiceUUID
            ])
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: Error?
    ) {
        Task { @MainActor in
            self.lastErrorMessage = error?.localizedDescription ?? "连接失败"
            self.logger.log(.error, "连接失败: \(self.lastErrorMessage ?? "")")
            self.resetDeviceState()
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?
    ) {
        Task { @MainActor in
            self.logger.log(.warn, "设备已断开连接")
            self.resetDeviceState()
            self.syncWidgetSnapshot()
        }
    }
}

// MARK: - CBPeripheralDelegate

extension BLEManager: CBPeripheralDelegate {
    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        Task { @MainActor in
            if let error {
                self.logger.log(.error, "服务发现失败: \(error.localizedDescription)")
                return
            }
            for service in peripheral.services ?? [] {
                peripheral.discoverCharacteristics(nil, for: service)
            }
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        Task { @MainActor in
            if let error {
                self.logger.log(.error, "特征值发现失败: \(error.localizedDescription)")
                return
            }

            for char in service.characteristics ?? [] {
                switch char.uuid {
                case BLEConstants.batteryCharacteristicUUID:
                    self.batteryCharacteristic = char
                    peripheral.readValue(for: char)
                    if char.properties.contains(.notify) {
                        peripheral.setNotifyValue(true, for: char)
                    }
                case BLEConstants.scpControlCharacteristicUUID:
                    self.scpCharacteristic = char
                    peripheral.setNotifyValue(true, for: char)
                case BLEConstants.modelNumberCharUUID,
                     BLEConstants.serialNumberCharUUID,
                     BLEConstants.softwareRevisionCharUUID,
                     BLEConstants.manufacturerNameCharUUID:
                    peripheral.readValue(for: char)
                default:
                    break
                }
            }

            if self.scpCharacteristic != nil, self.connectionState != .connected {
                self.connectionState = .connected
                self.logger.log(.info, "IQOS 控制通道已就绪，开始同步数据")
                Task { await self.refreshAll() }
            }
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        guard let data = characteristic.value else { return }
        let bytes = Array(data)

        Task { @MainActor in
            switch characteristic.uuid {
            case BLEConstants.batteryCharacteristicUUID:
                if let level = try? ProtocolCodec.parseBatteryLevel(bytes) {
                    self.batteryLevel = level
                    self.syncWidgetSnapshot()
                }
            case BLEConstants.scpControlCharacteristicUUID:
                self.logger.logHex(.rx, prefix: "SCP", bytes: bytes)
                self.resolvePendingSCP(with: bytes)
            case BLEConstants.modelNumberCharUUID:
                self.deviceInfo.modelNumber = String(data: data, encoding: .utf8)
            case BLEConstants.serialNumberCharUUID:
                self.deviceInfo.serialNumber = String(data: data, encoding: .utf8)
            case BLEConstants.softwareRevisionCharUUID:
                self.deviceInfo.softwareRevision = String(data: data, encoding: .utf8)
            case BLEConstants.manufacturerNameCharUUID:
                self.deviceInfo.manufacturerName = String(data: data, encoding: .utf8)
            default:
                break
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        Task { @MainActor in
            if error == nil {
                self.rssi = RSSI.intValue
            }
        }
    }
}
