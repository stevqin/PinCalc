import XCTest
@testable import Core

final class CalculationTests: XCTestCase {
    func testArithmetic() throws {
        XCTAssertEqual(try calculate("2+3×4", scientific: false), 20)
        XCTAssertEqual(try calculate("2+3×4"), 14)
        XCTAssertEqual(try calculate("(2+3)^2"), 25)
        XCTAssertEqual(try calculate("200+10%"), 220)
        XCTAssertEqual(try calculate("sin(30)+3!"), 6.5, accuracy: 1e-12)
        XCTAssertEqual(try calculate("2^3^2"), 512)
        XCTAssertThrowsError(try calculate("2÷0"))
        XCTAssertThrowsError(try calculate("√(-1)"))
    }
    func testNetwork() {
        let ip = IPv4.parse("192.168.1.1", radix: 10)!
        XCTAssertEqual(ip, 3232235777)
        XCTAssertEqual(IPv4.format(ip, radix: 2), "11000000.10101000.00000001.00000001")
        XCTAssertEqual(IPv4.parse("C0.A8.01.01", radix: 16), ip)
        XCTAssertNil(IPv4.parse("256.0.0.1", radix: 10))
        XCTAssertEqual(IPv4.subnet(ip, 24), ["255.255.255.0","192.168.1.0","192.168.1.255","254"])
    }
    func testWord() {
        XCTAssertEqual(word("FFFF FFFF FFFF FFFF", radix: 16, bits: 64), UInt64.max)
        XCTAssertEqual(word("-1", radix: 10, bits: 8), 255)
        XCTAssertNil(word("256", radix: 10, bits: 8))
    }
}
