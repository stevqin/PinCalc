import Dispatch
import Observation

public struct DoubleEscape {
    private var previous: Double?

    public init() {}

    public mutating func press(at timestamp: Double, repeating: Bool = false) -> Bool {
        guard !repeating else { return false }
        if let previous, (0...0.45).contains(timestamp - previous) {
            reset()
            return true
        }
        previous = timestamp
        return false
    }

    public mutating func reset() { previous = nil }
}

@Observable
public final class KeyboardFeedback {
    private struct Press {
        let label: String
        let until = DispatchTime.now() + .milliseconds(100)
    }

    private var active: [UInt16: Press] = [:]

    public init() {}

    public func isPressed(_ label: String) -> Bool {
        active.values.contains { $0.label == label }
    }

    public func down(_ code: UInt16, label: String) {
        active[code] = Press(label: label)
    }

    public func up(_ code: UInt16) {
        guard let press = active[code] else { return }
        if press.until <= .now() {
            active[code] = nil
            return
        }
        // A quick tap must survive a render pass, without releasing a later press.
        DispatchQueue.main.asyncAfter(deadline: press.until) { [weak self] in
            guard self?.active[code]?.until == press.until else { return }
            self?.active[code] = nil
        }
    }

    public func reset() {
        active.removeAll()
    }
}
