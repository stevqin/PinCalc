import AVFoundation
import XCTest
@testable import Core

final class KeySoundTests: XCTestCase {
    func testSoundsDecodeAndStayBrief() throws {
        var clips = Set<Data>()
        for sound in KeySound.allCases {
            let url = try XCTUnwrap(sound.url)
            let data = try Data(contentsOf: url)
            let player = try AVAudioPlayer(data: data)
            XCTAssertTrue((0.015...0.09).contains(player.duration))
            clips.insert(data)
        }
        XCTAssertEqual(clips.count, 4)
        let clearData = try Data(contentsOf: XCTUnwrap(KeySound.clearURL))
        XCTAssertFalse(clips.contains(clearData))
        let clearPlayer = try AVAudioPlayer(data: clearData)
        XCTAssertTrue((0.08...0.15).contains(clearPlayer.duration))
    }

    func testVolumeSteps() {
        let levels = (1...5).map(KeySound.gain)
        XCTAssertTrue(zip(levels, levels.dropFirst()).allSatisfy { $0 < $1 })
        XCTAssertGreaterThan(levels[0], 0)
        XCTAssertLessThanOrEqual(levels[4], 1)
    }
}
