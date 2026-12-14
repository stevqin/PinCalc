import Foundation

public enum Mode: String, CaseIterable, Identifiable {
    case standard = "标准", science = "科学", radix = "进制转换", ip = "IP 地址转换"
    public var id: String { rawValue }
    public var calculator: Bool { self == .standard || self == .science }

    public var minimum: CGSize {
        switch self {
        case .standard: return CGSize(width: 320, height: 460)
        case .science: return CGSize(width: 380, height: 560)
        case .radix: return CGSize(width: 380, height: 540)
        case .ip: return CGSize(width: 420, height: 510)
        }
    }

    public var maximum: CGSize {
        switch self {
        case .standard: return CGSize(width: 880, height: 780)
        case .science: return CGSize(width: 1020, height: 900)
        case .radix: return CGSize(width: 960, height: 800)
        case .ip: return CGSize(width: 1000, height: 740)
        }
    }

    public func fitting(_ size: CGSize) -> CGSize {
        var result = size
        if result.width < minimum.width { result.width = minimum.width }
        if result.height < minimum.height { result.height = minimum.height }
        if result.width > maximum.width { result.width = maximum.width }
        if result.height > maximum.height { result.height = maximum.height }
        return result
    }

    public func split(width: CGFloat) -> Bool {
        switch self {
        case .standard: return width >= 600
        case .science: return width >= 680
        case .radix: return width >= 780
        case .ip: return width >= 820
        }
    }
}
