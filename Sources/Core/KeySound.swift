import Foundation

public enum KeySound: String, CaseIterable {
    case tap, wood, glass, bubble

    public var url: URL? { Self.resource(rawValue) }
    public static var clearURL: URL? { resource("clear") }

    private static func resource(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "wav")
            ?? Bundle.module.url(forResource: name, withExtension: "wav")
    }

    public static func gain(_ level: Int) -> Float {
        let gains: [Float] = [0.08, 0.15, 0.28, 0.5, 0.9]
        return gains[min(5, max(1, level)) - 1]
    }
}
