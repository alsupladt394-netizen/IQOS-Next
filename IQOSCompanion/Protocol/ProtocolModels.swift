import Foundation

/// Protocol-level errors.
enum ProtocolError: LocalizedError, Equatable {
    case frameTooShort(String)
    case headerMismatch(String)
    case invalidValue(String)
    case unsupported(String)

    var errorDescription: String? {
        switch self {
        case .frameTooShort(let detail): return "数据帧长度不足：\(detail)"
        case .headerMismatch(let detail): return "数据帧头不匹配：\(detail)"
        case .invalidValue(let detail): return "无效的协议参数：\(detail)"
        case .unsupported(let detail): return "当前设备不支持此功能：\(detail)"
        }
    }
}

/// Indicator LED brightness level.
enum BrightnessLevel: String, CaseIterable, Identifiable, Sendable {
    case high
    case low

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .high: return "高亮度"
        case .low: return "低亮度"
        }
    }
}

/// FlexBattery operating mode (ILUMA i / ILUMA i PRIME).
enum FlexBatteryMode: String, CaseIterable, Identifiable, Sendable {
    case performance
    case eco

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .performance: return "性能模式"
        case .eco: return "节能模式 (Eco)"
        }
    }

    var subtitle: String {
        switch self {
        case .performance: return "支持连续使用及暂停模式"
        case .eco: return "延长电池整体循环寿命"
        }
    }
}

/// Target hardware unit for firmware version queries.
enum FirmwareKind: UInt8, Sendable {
    case stick = 0xC0
    case holder = 0x08
}

/// Target hardware unit for product number queries.
enum ProductNumberKind: Sendable {
    case stick
    case holder
}

/// Parsed firmware version (`vMajor.Minor.Patch.Year`).
struct FirmwareVersion: Equatable, CustomStringConvertible, Sendable {
    let major: UInt8
    let minor: UInt8
    let patch: UInt8
    let year: UInt8

    var description: String {
        "v\(major).\(minor).\(patch).\(year)"
    }
}

/// Underlying diagnostic telemetry read from SCP commands.
struct DiagnosticData: Equatable, Sendable {
    var totalSmokingCount: UInt16?
    var daysUsed: UInt16?
    var batteryVoltage: Float?
}

/// Vibration alert configuration.
struct VibrationSettings: Equatable, Sendable {
    var chargeStart: Bool?
    var heatingStart: Bool
    var startingToUse: Bool
    var puffEnd: Bool
    var manuallyTerminated: Bool

    static let `default` = VibrationSettings(
        chargeStart: nil,
        heatingStart: true,
        startingToUse: true,
        puffEnd: true,
        manuallyTerminated: false
    )
}
