import Foundation

/// Feature capabilities gated by hardware model.
enum DeviceCapability: Hashable, Sendable {
    case brightness
    case vibration
    case deviceLock
    case flexPuff
    case flexBattery
    case smartGesture
    case autoStart
    case chargeStartVibration
}

/// Known IQOS ILUMA / ILUMA i hardware models.
enum DeviceModel: String, Codable, CaseIterable, Sendable {
    case ilumaOne = "IQOS ILUMA ONE"
    case iluma = "IQOS ILUMA"
    case ilumaPrime = "IQOS ILUMA PRIME"
    case ilumaIOne = "IQOS ILUMA i ONE"
    case ilumaI = "IQOS ILUMA i"
    case ilumaIPrime = "IQOS ILUMA i PRIME"
    case unknown = "未知 IQOS 设备"

    /// Infer device model from BLE advertised local name.
    static func from(localName: String) -> DeviceModel {
        let normalized = localName.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if normalized.contains("ILUMA I PRIME") {
            return .ilumaIPrime
        } else if normalized.contains("ILUMA I ONE") {
            return .ilumaIOne
        } else if normalized.contains("ILUMA I") {
            return .ilumaI
        } else if normalized.contains("ILUMA PRIME") {
            return .ilumaPrime
        } else if normalized.contains("ILUMA ONE") {
            return .ilumaOne
        } else if normalized.contains("ILUMA") {
            return .iluma
        } else {
            return .unknown
        }
    }

    var isOneFormFactor: Bool {
        self == .ilumaOne || self == .ilumaIOne
    }

    var isIlumaIFamily: Bool {
        self == .ilumaIOne || self == .ilumaI || self == .ilumaIPrime
    }

    var supportsHolderFeatures: Bool {
        switch self {
        case .iluma, .ilumaPrime, .ilumaI, .ilumaIPrime:
            return true
        case .ilumaOne, .ilumaIOne, .unknown:
            return false
        }
    }

    func supports(_ capability: DeviceCapability) -> Bool {
        switch capability {
        case .brightness, .vibration, .deviceLock:
            return self != .unknown
        case .flexPuff, .flexBattery:
            return self == .ilumaI || self == .ilumaIPrime
        case .smartGesture:
            return self == .iluma || self == .ilumaPrime || isIlumaIFamily
        case .autoStart:
            return isIlumaIFamily
        case .chargeStartVibration:
            return supportsHolderFeatures
        }
    }
}

/// Standard BLE GATT Device Information snapshot.
struct DeviceInfo: Equatable, Sendable {
    var modelNumber: String?
    var serialNumber: String?
    var softwareRevision: String?
    var manufacturerName: String?
}
