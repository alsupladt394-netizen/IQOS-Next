import XCTest
@testable import IQOSCompanion

final class ProtocolCodecTests: XCTestCase {

    func testDeviceModelDetection() {
        XCTAssertEqual(DeviceModel.from(localName: "IQOS ILUMA i PRIME 1234"), .ilumaIPrime)
        XCTAssertEqual(DeviceModel.from(localName: "IQOS ILUMA i ONE"), .ilumaIOne)
        XCTAssertEqual(DeviceModel.from(localName: "IQOS ILUMA i"), .ilumaI)
        XCTAssertEqual(DeviceModel.from(localName: "IQOS ILUMA PRIME"), .ilumaPrime)
        XCTAssertEqual(DeviceModel.from(localName: "IQOS ILUMA ONE"), .ilumaOne)
        XCTAssertEqual(DeviceModel.from(localName: "IQOS ILUMA"), .iluma)
        XCTAssertEqual(DeviceModel.from(localName: "Random Device"), .unknown)
    }

    func testBrightnessParsing() throws {
        XCTAssertEqual(
            try ProtocolCodec.parseBrightness([0x00, 0xC0, 0x86, 0x23, 0x64, 0, 0, 0, 0]),
            .high
        )
        XCTAssertEqual(
            try ProtocolCodec.parseBrightness([0x00, 0xC0, 0x86, 0x23, 0x1E, 0, 0, 0, 0]),
            .low
        )
    }

    func testDiagnosisParsing() throws {
        var diag = DiagnosticData()
        try ProtocolCodec.parseDiagnosisFrame([0x00, 0x08, 0x80, 0x02, 0x1E, 0x00, 0x00, 0x00], into: &diag)
        XCTAssertEqual(diag.daysUsed, 30)

        try ProtocolCodec.parseDiagnosisFrame([0x00, 0x08, 0x88, 0x21, 0x00, 0xA8, 0x10, 0x00, 0x00], into: &diag)
        XCTAssertEqual(diag.batteryVoltage ?? 0, 4.264, accuracy: 0.001)
    }

    func testFirmwareParsing() throws {
        let stick = try ProtocolCodec.parseFirmware(
            [0x00, 0xC0, 0x88, 0x00, 0x00, 0x00, 0x02, 0x05, 0x07, 0x18],
            kind: .stick
        )
        XCTAssertEqual(stick.description, "v2.5.7.24")

        let holder = try ProtocolCodec.parseFirmware(
            [0x00, 0x08, 0x88, 0x00, 0x00, 0x00, 0x01, 0x02, 0x03, 0x19],
            kind: .holder
        )
        XCTAssertEqual(holder.description, "v1.2.3.25")
    }

    func testFlexBatteryAndFlexPuffParsing() throws {
        XCTAssertEqual(
            try ProtocolCodec.parseFlexBatteryMode([0x00, 0x08, 0x84, 0x25, 0x00, 0, 0, 0, 0]),
            .performance
        )
        XCTAssertEqual(
            try ProtocolCodec.parseFlexBatteryMode([0x00, 0x08, 0x84, 0x25, 0x01, 0, 0, 0, 0]),
            .eco
        )
        XCTAssertTrue(
            try ProtocolCodec.parseFlexPuff([0x00, 0x90, 0x85, 0x22, 0x03, 0x01, 0, 0, 0])
        )
        XCTAssertFalse(
            try ProtocolCodec.parseFlexPuff([0x00, 0x90, 0x85, 0x22, 0x03, 0x00, 0, 0, 0])
        )
    }

    func testVibrationChecksum() {
        XCTAssertEqual(ProtocolCodec.vibrationChecksum(0x0000), 0x77)
        XCTAssertEqual(ProtocolCodec.vibrationChecksum(0x1111), 0x77 ^ 0x07 ^ 0x70 ^ 0x15 ^ 0x57)
    }
}
