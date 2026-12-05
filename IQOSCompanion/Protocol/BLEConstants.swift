import CoreBluetooth
import Foundation

/// Standard and IQOS-specific BLE GATT Service & Characteristic UUIDs.
enum BLEConstants {
    /// Standard Device Information Service (0x180A).
    static let deviceInfoServiceUUID = CBUUID(string: "180A")

    /// IQOS core control service.
    static let iqosCoreServiceUUID = CBUUID(string: "DAEBB240-B041-11E4-9E45-0002A5D5C51B")

    /// Battery level characteristic exposed by the IQOS core service.
    static let batteryCharacteristicUUID = CBUUID(string: "F8A54120-B041-11E4-9BE7-0002A5D5C51B")

    /// SCP control characteristic used for request/response commands.
    static let scpControlCharacteristicUUID = CBUUID(string: "E16C6E20-B041-11E4-A4C3-0002A5D5C51B")

    /// Standard Device Information characteristics.
    static let modelNumberCharUUID = CBUUID(string: "2A24")
    static let serialNumberCharUUID = CBUUID(string: "2A25")
    static let softwareRevisionCharUUID = CBUUID(string: "2A28")
    static let manufacturerNameCharUUID = CBUUID(string: "2A29")
}
