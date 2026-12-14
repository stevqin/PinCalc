import Foundation

public func mask(_ bits: Int) -> UInt64 { UInt64.max >> (64 - bits) }

public func word(_ input: String, radix: Int, bits: Int) -> UInt64? {
    let s = input.replacingOccurrences(of: " ", with: "")
    if radix == 10, let signed = Int64(s), signed < 0 {
        guard signed >= (Int64.min >> (64 - bits)) else { return nil }
        return UInt64(bitPattern: signed) & mask(bits)
    }
    guard let number = UInt64(s, radix: radix), number <= mask(bits) else { return nil }
    return number
}

public enum IPv4 {
    public static func parse(_ text: String, radix: Int) -> UInt32? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        var result: UInt32 = 0
        for part in parts {
            guard part.count <= (radix == 2 ? 8 : radix == 16 ? 2 : 3),
                  !part.contains("+"), let byte = UInt8(part, radix: radix) else { return nil }
            result = (result << 8) | UInt32(byte)
        }
        return result
    }

    public static func format(_ ip: UInt32, radix: Int = 10) -> String {
        let width = radix == 2 ? 8 : radix == 16 ? 2 : 1
        return [24,16,8,0].map { shift in
            let value = String((ip >> shift) & 255, radix: radix, uppercase: true)
            return String(repeating: "0", count: max(0, width - value.count)) + value
        }.joined(separator: ".")
    }

    public static func subnet(_ ip: UInt32, _ prefix: Int) -> [String] {
        let mask = UInt32.max << (32 - prefix)
        let count = (UInt64(1) << (32 - prefix)) - (prefix < 31 ? 2 : 0)
        return [format(mask), format(ip & mask), format(ip | ~mask), String(count)]
    }
}
