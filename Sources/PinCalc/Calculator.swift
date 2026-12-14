import SwiftUI
import Core

struct Record: Codable, Identifiable {
    var id = UUID()
    let expression: String
    let result: String
}

func number(_ value: Double) -> String {
    String(format: "%.15g", value).replacingOccurrences(of: "e", with: "E")
}

func grouped(_ raw: String) -> String {
    guard !raw.contains("E"), let value = Double(raw) else { return raw }
    let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
    guard let whole = parts.first, whole.count > 3 else { return raw }
    let digits = whole.filter(\.isNumber)
    var output = value < 0 ? "-" : ""
    for (index, digit) in digits.enumerated() {
        if index > 0 && (digits.count - index).isMultiple(of: 3) { output += "," }
        output.append(digit)
    }
    return output + (parts.count == 2 ? "." + parts[1] : "")
}

final class Calculator: ObservableObject {
    weak var window: NSWindow?
    @Published var mode = Mode(rawValue: UserDefaults.standard.string(forKey: "mode") ?? "") ?? .standard
    @Published var pinned = UserDefaults.standard.bool(forKey: "pinned")
    @Published var text = ""
    @Published var finished = ""
    @Published var error = false
    @Published var angle = "DEG"
    @Published var exponential = false
    @Published var memoryTab = false
    @Published var recalled = 0
    @Published var history = (try? JSONDecoder().decode([Record].self, from: UserDefaults.standard.data(forKey: "records") ?? Data())) ?? [] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(history), forKey: "records") }
    }
    @Published var memory = UserDefaults.standard.array(forKey: "memory") as? [Double] ?? [] {
        didSet { UserDefaults.standard.set(memory, forKey: "memory") }
    }
    private var monitor: Any?
    let keyboard = KeyboardFeedback()
    let audio = KeyAudio()
    var doubleEscape = DoubleEscape()
    @Published var showingRecords = false
    @Published var choosingMode = false {
        didSet { if choosingMode { keyboard.reset() } }
    }
    private let operators = "+−-×÷*/^"
    var result: Double? { try? calculate(text, scientific: mode == .science, angle: angle) }
    var display: String {
        if error { return "算式无效" }
        if text.isEmpty { return "0" }
        if exponential, let value = result { return String(format: "%.8E", value) }
        return grouped(text)
    }

    func applyWindowLimits() {
        guard let window else { return }
        window.contentMinSize = mode.minimum
        window.contentMaxSize = mode.maximum
        guard !window.styleMask.contains(.fullScreen) else { return }
        let content = window.contentRect(forFrameRect: window.frame)
        let size = mode.fitting(content.size)
        guard size != content.size else { return }
        var frame = window.frameRect(forContentRect: NSRect(origin: content.origin, size: size))
        frame.origin.y = window.frame.maxY - frame.height
        window.setFrame(window.constrainFrameRect(frame, to: window.screen), display: true)
    }

    func togglePin() {
        pinned.toggle()
        window?.level = pinned ? .floating : .normal
        UserDefaults.standard.set(pinned, forKey: "pinned")
    }

    func select(_ next: Mode) {
        choosingMode = false
        keyboard.reset()
        doubleEscape.reset()
        if mode != next { press("C") }
        mode = next
        UserDefaults.standard.set(next.rawValue, forKey: "mode")
    }

    func installKeys() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self else { return event }
            if event.type == .keyUp {
                self.keyboard.up(event.keyCode)
                return event
            }
            let plainEscape = event.type == .keyDown && event.keyCode == 53 &&
                event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty
            if plainEscape, self.window?.isKeyWindow == true, self.mode.calculator,
               !self.choosingMode, !self.showingRecords {
                if self.doubleEscape.press(at: event.timestamp, repeating: event.isARepeat) {
                    self.audio.playClear()
                    self.keyboard.down(event.keyCode, label: "C")
                    self.press("C")
                }
                return nil
            }
            self.doubleEscape.reset()
            guard event.type == .keyDown, !self.choosingMode, self.window?.isKeyWindow == true,
                  let key = event.characters, !event.modifierFlags.contains(.control) else { return event }
            if !self.mode.calculator {
                let allowed = self.mode == .radix ? "0123456789abcdefABCDEF-" : "0123456789abcdefABCDEF."
                if !event.isARepeat, !event.modifierFlags.contains(.command),
                   self.window?.firstResponder is NSTextView,
                   (key.count == 1 && allowed.contains(key) || event.keyCode == 51) {
                    self.audio.play()
                    if self.mode == .radix {
                        self.keyboard.down(event.keyCode, label: event.keyCode == 51 ? "⌫" : key.uppercased())
                    }
                }
                return event
            }
            if event.modifierFlags.contains(.command) {
                if key == "c" { copyText(self.text); return nil }
                if key == "v", let pasted = NSPasteboard.general.string(forType: .string), pasted.count <= 512 {
                    self.recall(pasted.replacingOccurrences(of: ",", with: ""))
                    return nil
                }
                return event
            }
            let action: String
            switch event.keyCode {
            case 36,76: action = "="
            case 51: action = "⌫"
            case 117,71: action = "CE"
            default:
                guard key.count == 1, "0123456789.+-=*/^()%!".contains(key) else { return event }
                action = ["*":"×","/":"÷","-":"−"][key] ?? key
            }
            if !event.isARepeat {
                self.audio.play()
                self.keyboard.down(event.keyCode, label: action == "^" ? "xʸ" : action)
            }
            self.press(action)
            return nil
        }
    }

    func recall(_ value: String) {
        text = value
        finished = " "
        error = false
        recalled += 1
    }

    func store(_ key: String) {
        if key == "MC" { memory.removeAll(); return }
        if key == "MR", let value = memory.first { recall(number(value)); return }
        guard let value = result else { return }
        if key == "MS" || memory.isEmpty { memory.insert(key == "M−" ? -value : value, at: 0) }
        else {
            let updated = memory[0] + (key == "M−" ? -value : value)
            if updated.isFinite { memory[0] = updated }
        }
    }

    // Locate the final operand, including a wrapped function or signed exponent.
    var operandStart: String.Index {
        var depth = 0
        for index in text.indices.reversed() {
            let c = text[index]
            if c == ")" { depth += 1 }
            if c == "(" {
                if depth == 0 { return text.index(after: index) }
                depth -= 1
            }
            if depth == 0 && operators.contains(c) {
                if index == text.startIndex || text[text.index(before: index)] == "E" { continue }
                return text.index(after: index)
            }
        }
        return text.startIndex
    }

    func press(_ key: String) {
        if key == "C" || error { text = ""; finished = ""; error = false }
        if key == "C" { return }
        let binary = operators.contains(key) || key == "mod"
        if !finished.isEmpty && (Double(key) != nil || key == "." || ["π","e","("].contains(key)) { text = "" }
        finished = ""
        let start = operandStart
        let tail = String(text[start...])
        let prefix = String(text[..<start])
        let operand = tail.isEmpty ? "0" : tail
        switch key {
        case "⌫": if !text.isEmpty { text.removeLast() }
        case "CE": text = prefix
        case "=":
            guard !text.isEmpty else { return }
            guard let value = result else { error = true; return }
            finished = text + " ="
            history.insert(Record(expression: text, result: number(value)), at: 0)
            text = number(value)
        case "±": text = prefix + "(-" + operand + ")"
        case "x²","x³","10ˣ","2ˣ","¹/x":
            let wrapped = "(" + operand + ")"
            let forms = ["x²":wrapped+"^2", "x³":wrapped+"^3","10ˣ":"10^"+wrapped,"2ˣ":"2^"+wrapped,"¹/x":"(1÷"+wrapped+")"]
            text = prefix + "(" + forms[key]! + ")"
        case "sin","cos","tan","asin","acos","atan","abs","√","cbrt","ln","log","exp","ceil","floor":
            text = prefix + key + "(" + (tail.isEmpty ? "" : tail + ")")
        case ".":
            if !tail.contains(".") { text += tail.isEmpty ? "0." : "." }
        default:
            if binary, let last = text.last, operators.contains(last), key != "−" { text.removeLast() }
            if text.isEmpty && binary && key != "−" { text = "0" }
            if text.count < 512 { text += key }
        }
    }
}
