import XCTest
@testable import Core

final class LayoutTests: XCTestCase {
    func testModesAndLimits() {
        XCTAssertEqual(Mode.allCases.map(\.rawValue), ["标准","科学","进制转换","IP 地址转换"])
        for mode in Mode.allCases {
            XCTAssertEqual(mode.fitting(.zero), mode.minimum)
            XCTAssertEqual(mode.fitting(CGSize(width: 4000, height: 3000)), mode.maximum)
            XCTAssertEqual(mode.fitting(CGSize(width: 700, height: 200)), CGSize(width: 700, height: mode.minimum.height))
            XCTAssertEqual(mode.fitting(CGSize(width: 100, height: 2000)), CGSize(width: mode.minimum.width, height: mode.maximum.height))
            XCTAssertEqual(mode.fitting(CGSize(width: 560, height: 650)), CGSize(width: 560, height: 650))
            XCTAssertFalse(mode.split(width: mode.minimum.width))
            XCTAssertTrue(mode.split(width: mode.maximum.width))
        }
        XCTAssertGreaterThan(Mode.science.minimum.height, Mode.standard.minimum.height)
        XCTAssertGreaterThan(Mode.ip.minimum.width, Mode.standard.minimum.width)
    }
}
