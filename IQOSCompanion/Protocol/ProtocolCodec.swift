import Foundation

/// Pure-Swift command builders and response parsers for the IQOS SCP-over-BLE protocol.
enum ProtocolCodec {

    // MARK: - Brightness

    static let loadBrightnessCommand: [UInt8] = [0x00, 0xC0, 0x02, 0x23, 0xC3]

    private static let setBrightnessHighCommands: [[UInt8]] = [
        [0x00, 0xC0, 0x46, 0x23, 0x64, 0x00, 0x00, 0x00, 0x4F],
        [0x00, 0xC0, 0x02, 0x23, 0xC3],
        [0x00, 0xC9, 0x44, 0x24, 0x64, 0x00, 0x00, 0x00, 0x34]
    ]

    private static let setBrightnessLowCommands: [[UInt8]] = [
        [0x00, 0xC0, 0x46, 0x23, 0x1E, 0x00, 0x00, 0x00, 0xE1],
        [0x00, 0xC0, 0x02, 0x23, 0xC3],
        [0x00, 0xC9, 0x44, 0x24, 0x1E, 0x00, 0x00, 0x00, 0x9A]
    ]

    static func setBrightnessCommands(_ level: BrightnessLevel) -> [[UInt8]] {
        switch level {
        case .high: return setBrightnessHighCommands
        case .low: return setBrightnessLowCommands
        }
    }

    static func parseBrightness(_ bytes: [UInt8]) throws -> BrightnessLevel {
        guard bytes.count >= 9 else {
            throw ProtocolError.frameTooShort("brightness")
        }
        guard bytes[0] == 0x00, bytes[1] == 0xC0, bytes[2] == 0x86, bytes[3] == 0x23 else {
            throw ProtocolError.headerMismatch("brightness")
        }
        switch bytes[4] {
        case 0x64: return .high
        case 0x1E: return .low
        default: throw ProtocolError.invalidValue("brightness flag \(bytes[4])")
        }
    }

    // MARK: - Battery (GATT Characteristic)

    static func parseBatteryLevel(_ bytes: [UInt8]) throws -> Int {
        guard bytes.count >= 3 else {
            throw ProtocolError.frameTooShort("battery")
        }
        return Int(min(bytes[2], 100))
    }

    // MARK: - Diagnosis (Telemetry, Days Used, Battery Voltage)

    static let loadTelemetryCommand: [UInt8] = [0x00, 0xC9, 0x10, 0x02, 0x01, 0x01, 0x75, 0xD6]
    static let loadTimestampCommand: [UInt8] = [0x00, 0xC0, 0x10, 0x02, 0x00, 0x04, 0x38, 0xEF]
    static let loadBatteryVoltageCommand: [UInt8] = [0x00, 0xC0, 0x00, 0x21, 0xE7]

    static let allDiagnosisCommands: [[UInt8]] = [
        loadTelemetryCommand,
        loadTimestampCommand,
        loadTelemetryCommand,
        loadBatteryVoltageCommand
    ]

    private static let tagPuffCount: UInt8 = 0x8E
    private static let tagDayCounter: UInt8 = 0x17

    static func parseDiagnosisFrame(_ bytes: [UInt8], into data: inout DiagnosticData) throws {
        guard bytes.count >= 4 else {
            throw ProtocolError.frameTooShort("diagnosis header")
        }

        switch (bytes[2], bytes[3]) {
        case (0x90, 0x22):
            try parseTelemetryFrame(bytes, into: &data)
        case (0x80, 0x02):
            guard bytes.count >= 6 else {
                throw ProtocolError.frameTooShort("timestamp")
            }
            data.daysUsed = UInt16(bytes[4]) | (UInt16(bytes[5]) << 8)
        case (0x88, 0x21):
            guard bytes.count >= 7 else {
                throw ProtocolError.frameTooShort("battery voltage")
            }
            let raw = UInt16(bytes[5]) | (UInt16(bytes[6]) << 8)
            data.batteryVoltage = Float(raw) / 1000.0
        default:
            break
        }
    }

    private static func parseTelemetryFrame(_ bytes: [UInt8], into data: inout DiagnosticData) throws {
        guard bytes.count >= 6 else {
            throw ProtocolError.frameTooShort("telemetry marker")
        }
        let marker = UInt16(bytes[4]) | (UInt16(bytes[5]) << 8)
        guard marker == 0x0101 else {
            throw ProtocolError.headerMismatch("telemetry marker")
        }
        let lengthByte = Int(bytes[3])
        let blockCount = max(0, lengthByte - 2) / 8
        let blocksStart = 6
        guard bytes.count >= blocksStart + blockCount * 8 else {
            throw ProtocolError.frameTooShort("telemetry blocks")
        }

        for index in 0..<blockCount {
            let offset = blocksStart + index * 8
            let value = UInt16(bytes[offset + 4]) | (UInt16(bytes[offset + 5]) << 8)
            let tag = bytes[offset + 7]
            if tag == tagPuffCount {
                data.totalSmokingCount = value
            } else if tag == tagDayCounter {
                data.daysUsed = value
            }
        }
    }

    // MARK: - Firmware & Product Number

    static let loadStickFirmwareCommand: [UInt8] = [0x00, 0xC0, 0x00, 0x00, 0x00, 0x00, 0x00]
    static let loadHolderFirmwareCommand: [UInt8] = [0x00, 0xC9, 0x00, 0x00, 0x00, 0x00, 0x00]

    static func parseFirmware(_ bytes: [UInt8], kind: FirmwareKind) throws -> FirmwareVersion {
        guard bytes.count >= 10 else {
            throw ProtocolError.frameTooShort("firmware")
        }
        guard bytes[0] == 0x00, bytes[1] == kind.rawValue, bytes[2] == 0x88, bytes[3] == 0x00 else {
            throw ProtocolError.headerMismatch("firmware")
        }
        return FirmwareVersion(major: bytes[6], minor: bytes[7], patch: bytes[8], year: bytes[9])
    }

    static let loadStickProductNumberCommand: [UInt8] = [0x00, 0xC0, 0x00, 0x03, 0x09]
    static let loadHolderProductNumberCommand: [UInt8] = [0x00, 0xC9, 0x00, 0x03, 0x09]

    static func parseProductNumber(_ bytes: [UInt8], kind: ProductNumberKind) throws -> String {
        let prefix: [UInt8] = kind == .stick ? [0x00, 0xC0, 0x88, 0x03] : [0x00, 0x08, 0x88, 0x03]
        guard bytes.count >= prefix.count, Array(bytes.prefix(prefix.count)) == prefix else {
            throw ProtocolError.headerMismatch("product number")
        }

        let payload: ArraySlice<UInt8>
        switch kind {
        case .stick:
            guard bytes.count > prefix.count + 1 else {
                throw ProtocolError.frameTooShort("stick product number")
            }
            payload = bytes[prefix.count..<(bytes.count - 1)]
        case .holder:
            guard bytes.count > prefix.count else {
                throw ProtocolError.frameTooShort("holder product number")
            }
            payload = bytes[prefix.count...]
        }

        return String(payload.map { byte in
            (0x20...0x7E).contains(byte) ? Character(UnicodeScalar(byte)) : "."
        })
    }

    // MARK: - FlexBattery & Pause Mode

    static let loadFlexBatteryCommand: [UInt8] = [0x00, 0xC9, 0x00, 0x25, 0xFB]
    static let loadPauseModeCommand: [UInt8] = [0x00, 0xC9, 0x07, 0x24, 0x02, 0x00, 0x00, 0x00, 0x18]

    static func setFlexBatteryCommands(_ mode: FlexBatteryMode) -> [[UInt8]] {
        let first: [UInt8] = mode == .eco
            ? [0x00, 0xC9, 0x44, 0x25, 0x01, 0x00, 0x00, 0x00, 0x4D]
            : [0x00, 0xC9, 0x44, 0x25, 0x00, 0x00, 0x00, 0x00, 0x5B]
        return [first, loadFlexBatteryCommand]
    }

    static func parseFlexBatteryMode(_ bytes: [UInt8]) throws -> FlexBatteryMode {
        guard bytes.count >= 9 else {
            throw ProtocolError.frameTooShort("flexbattery")
        }
        guard bytes[0] == 0x00, bytes[1] == 0x08, bytes[2] == 0x84, bytes[3] == 0x25 else {
            throw ProtocolError.headerMismatch("flexbattery")
        }
        switch bytes[4] {
        case 0x00: return .performance
        case 0x01: return .eco
        default: throw ProtocolError.invalidValue("flexbattery mode \(bytes[4])")
        }
    }

    static func setPauseModeCommands(enabled: Bool) -> [[UInt8]] {
        let first: [UInt8] = enabled
            ? [0x00, 0xC9, 0x47, 0x24, 0x02, 0x01, 0x00, 0x00, 0x05]
            : [0x00, 0xC9, 0x47, 0x24, 0x02, 0x00, 0x00, 0x00, 0x6E]
        return [first, loadPauseModeCommand]
    }

    static func parsePauseMode(_ bytes: [UInt8]) throws -> Bool {
        guard bytes.count >= 9 else {
            throw ProtocolError.frameTooShort("pause mode")
        }
        guard bytes[0] == 0x00, bytes[1] == 0x08, bytes[2] == 0x87, bytes[3] == 0x24 else {
            throw ProtocolError.headerMismatch("pause mode")
        }
        switch bytes[5] {
        case 0x00: return false
        case 0x01: return true
        default: throw ProtocolError.invalidValue("pause mode flag \(bytes[5])")
        }
    }

    // MARK: - FlexPuff

    static let loadFlexPuffCommand: [UInt8] = [0x00, 0xD2, 0x05, 0x22, 0x03, 0x00, 0x00, 0x00, 0x17]

    static func setFlexPuffCommand(enabled: Bool) -> [UInt8] {
        enabled
            ? [0x00, 0xD2, 0x45, 0x22, 0x03, 0x01, 0x00, 0x00, 0x0A]
            : [0x00, 0xD2, 0x45, 0x22, 0x03, 0x00, 0x00, 0x00, 0x0A]
    }

    static func parseFlexPuff(_ bytes: [UInt8]) throws -> Bool {
        guard bytes.count >= 9 else {
            throw ProtocolError.frameTooShort("flexpuff")
        }
        guard bytes[0] == 0x00, bytes[1] == 0x90, bytes[2] == 0x85, bytes[3] == 0x22, bytes[4] == 0x03 else {
            throw ProtocolError.headerMismatch("flexpuff")
        }
        switch bytes[5] {
        case 0x01: return true
        case 0x00: return false
        default: throw ProtocolError.invalidValue("flexpuff flag \(bytes[5])")
        }
    }

    // MARK: - Smart Gesture & Auto Start

    static let loadAutoStartCommand: [UInt8] = [0x00, 0xC9, 0x07, 0x24, 0x01, 0x00, 0x00, 0x00, 0x22]

    static func setSmartGestureCommand(enabled: Bool) -> [UInt8] {
        enabled
            ? [0x00, 0xC9, 0x47, 0x24, 0x04, 0x01, 0x00, 0x00, 0x3C]
            : [0x00, 0xC9, 0x47, 0x24, 0x04, 0x00, 0x00, 0x00, 0x57]
    }

    static func setAutoStartCommand(enabled: Bool) -> [UInt8] {
        enabled
            ? [0x00, 0xC9, 0x47, 0x24, 0x01, 0x01, 0x00, 0x00, 0x3F]
            : [0x00, 0xC9, 0x47, 0x24, 0x01, 0x00, 0x00, 0x00, 0x54]
    }

    static func parseAutoStart(_ bytes: [UInt8]) throws -> Bool {
        guard bytes.count >= 9 else {
            throw ProtocolError.frameTooShort("autostart")
        }
        guard bytes[0] == 0x00, bytes[1] == 0x08, bytes[2] == 0x87, bytes[3] == 0x24, bytes[4] == 0x01 else {
            throw ProtocolError.headerMismatch("autostart")
        }
        switch bytes[5] {
        case 0x00: return false
        case 0x01: return true
        default: throw ProtocolError.invalidValue("autostart flag \(bytes[5])")
        }
    }

    // MARK: - Lock / Unlock

    static let lockCommands: [[UInt8]] = [
        [0x00, 0xC9, 0x44, 0x04, 0x02, 0xFF, 0x00, 0x00, 0x5A],
        [0x00, 0xC9, 0x00, 0x04, 0x1C],
        [0x00, 0xC0, 0x01, 0x00, 0xF6]
    ]

    static let unlockCommands: [[UInt8]] = [
        [0x00, 0xC9, 0x44, 0x04, 0x00, 0x00, 0x00, 0x00, 0x5D],
        [0x00, 0xC9, 0x00, 0x04, 0x1C],
        [0x00, 0xC0, 0x01, 0x00, 0xF6]
    ]

    // MARK: - Vibration & Find Device

    static let loadVibrationSettingsCommand: [UInt8] = [0x00, 0xC9, 0x00, 0x23, 0xE9]
    static let loadVibrateChargeStartCommand: [UInt8] = [0x00, 0xC9, 0x07, 0x04, 0x04, 0x00, 0x00, 0x00, 0x08]

    static let startVibrateCommand: [UInt8] = [0x00, 0xC0, 0x45, 0x22, 0x01, 0x1E, 0x00, 0x00, 0xC3]
    static let stopVibrateCommand: [UInt8] = [0x00, 0xC0, 0x45, 0x22, 0x00, 0x1E, 0x00, 0x00, 0xD5]

    private static let heatingStartFlag: UInt16 = 0x0100
    private static let startingToUseFlag: UInt16 = 0x1000
    private static let manuallyTerminatedFlag: UInt16 = 0x0010
    private static let puffEndFlag: UInt16 = 0x0001

    private static let chargeStartOnResponse: [UInt8] = [
        0x00, 0x08, 0x8B, 0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x56
    ]

    private static let chargeStartOffResponse: [UInt8] = [
        0x00, 0x08, 0x8B, 0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x09,
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xEE
    ]

    private static let chargeStartOnCommands: [[UInt8]] = [
        [0x01, 0xC9, 0x4F, 0x04, 0x5B, 0x04, 0x00, 0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
        [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x06],
        [0x01, 0xC9, 0x4F, 0x04, 0x72, 0x05, 0x00, 0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
        [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x72],
        [0x00, 0xC9, 0x47, 0x04, 0x00, 0xFF, 0xFF, 0x00, 0xDA],
        [0x00, 0xC9, 0x07, 0x04, 0x04, 0x00, 0x00, 0x00, 0x08],
        [0x00, 0xC9, 0x07, 0x04, 0x05, 0x00, 0x00, 0x00, 0x1E]
    ]

    private static let chargeStartOffCommands: [[UInt8]] = [
        [0x01, 0xC9, 0x4F, 0x04, 0x64, 0x04, 0x00, 0xFF, 0xFF, 0xFF, 0x09, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
        [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0C],
        [0x01, 0xC9, 0x4F, 0x04, 0x4D, 0x05, 0x00, 0xFF, 0xFF, 0xFF, 0x09, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
        [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x78],
        [0x00, 0xC9, 0x47, 0x04, 0x00, 0xFF, 0xFF, 0x00, 0xDA],
        [0x00, 0xC9, 0x07, 0x04, 0x04, 0x00, 0x00, 0x00, 0x08],
        [0x00, 0xC9, 0x07, 0x04, 0x05, 0x00, 0x00, 0x00, 0x1E]
    ]

    static func parseVibrationSettings(_ bytes: [UInt8], model: DeviceModel) throws -> VibrationSettings {
        guard bytes.count >= 9 else {
            throw ProtocolError.frameTooShort("vibration")
        }
        guard bytes[0] == 0x00, bytes[1] == 0x08, bytes[2] == 0x84, bytes[3] == 0x23 else {
            throw ProtocolError.headerMismatch("vibration")
        }
        if model.supports(.chargeStartVibration) {
            guard bytes[4] == 0x10 || bytes[4] == 0x03 else {
                throw ProtocolError.headerMismatch("vibration subtype")
            }
        } else {
            guard bytes[4] == 0x10 else {
                throw ProtocolError.headerMismatch("vibration subtype")
            }
        }

        let heatUseByte = bytes[6]
        let endTerminatedByte = bytes[7]
        return VibrationSettings(
            chargeStart: nil,
            heatingStart: (heatUseByte & 0x01) != 0,
            startingToUse: (heatUseByte & 0x10) != 0,
            puffEnd: (endTerminatedByte & 0x01) != 0,
            manuallyTerminated: (endTerminatedByte & 0x10) != 0
        )
    }

    static func parseChargeStartVibration(_ bytes: [UInt8]) throws -> Bool {
        guard bytes.count >= 19 else {
            throw ProtocolError.frameTooShort("charge-start vibration")
        }
        if bytes == chargeStartOnResponse { return true }
        if bytes == chargeStartOffResponse { return false }
        return bytes[8] == 0x01
    }

    static func buildVibrationUpdateCommands(_ settings: VibrationSettings, model: DeviceModel) throws -> [[UInt8]] {
        guard model.supports(.vibration) else {
            throw ProtocolError.unsupported("震动设置")
        }

        var register: UInt16 = 0
        if settings.heatingStart { register |= heatingStartFlag }
        if settings.startingToUse { register |= startingToUseFlag }
        if settings.puffEnd { register |= puffEndFlag }
        if settings.manuallyTerminated { register |= manuallyTerminatedFlag }

        let mainCommand: [UInt8] = [
            0x00, 0xC9, 0x44, 0x23, 0x10, 0x00,
            UInt8((register >> 8) & 0xFF),
            UInt8(register & 0xFF),
            vibrationChecksum(register)
        ]

        var commands: [[UInt8]] = [mainCommand]

        if model.supports(.chargeStartVibration), let chargeStart = settings.chargeStart {
            let allCoreDisabled = !settings.heatingStart && !settings.startingToUse
                && !settings.puffEnd && !settings.manuallyTerminated
            if chargeStart || !allCoreDisabled {
                commands.append(contentsOf: chargeStart ? chargeStartOnCommands : chargeStartOffCommands)
            }
        }

        return commands
    }

    static func vibrationChecksum(_ register: UInt16) -> UInt8 {
        var checksum: UInt8 = 0x77
        if (register & puffEndFlag) != 0 { checksum ^= 0x07 }
        if (register & manuallyTerminatedFlag) != 0 { checksum ^= 0x70 }
        if (register & heatingStartFlag) != 0 { checksum ^= 0x15 }
        if (register & startingToUseFlag) != 0 { checksum ^= 0x57 }
        return checksum
    }
}
