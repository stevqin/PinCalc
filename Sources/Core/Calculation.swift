import Foundation

enum MathError: Error { case invalid }

public func calculate(_ text: String, scientific: Bool = true, angle: String = "DEG") throws -> Double {
    guard text.count <= 512 else { throw MathError.invalid }
    let source = text.replacingOccurrences(of: "−", with: "-")
        .replacingOccurrences(of: "×", with: "*").replacingOccurrences(of: "÷", with: "/")
        .replacingOccurrences(of: "mod", with: "∣")
        .filter { !$0.isWhitespace && $0 != "," }
    var parser = Parser(input: source[...], scientific: scientific, angle: angle)
    let result = try parser.expression(0)
    guard parser.input.isEmpty, result.isFinite else { throw MathError.invalid }
    return result
}

private struct Parser {
    var input: Substring
    let scientific: Bool
    let angle: String

    mutating func eat(_ c: Character) -> Bool {
        guard input.first == c else { return false }
        input.removeFirst()
        return true
    }

    mutating func expression(_ minimum: Int) throws -> Double {
        var value = try atom()
        while let op = input.first, "+-*/∣^".contains(op) {
            let precedence = scientific ? ("+-".contains(op) ? 1 : op == "^" ? 3 : 2) : 1
            guard precedence >= minimum else { break }
            input.removeFirst()
            let before = input
            var rhs = try expression(op == "^" ? precedence : precedence + 1)
            if "+-".contains(op), before.dropLast(input.count).last == "%" { rhs *= value }
            switch op {
            case "+": value += rhs
            case "-": value -= rhs
            case "*": value *= rhs
            case "/": value /= rhs
            case "∣": value = value.truncatingRemainder(dividingBy: rhs)
            default: value = pow(value, rhs)
            }
            guard value.isFinite else { throw MathError.invalid }
        }
        return value
    }

    mutating func atom() throws -> Double {
        if eat("-") { return try -expression(scientific ? 3 : 2) }
        if eat("+") { return try atom() }
        var x: Double
        if eat("π") { x = .pi }
        else if input.first?.isNumber == true || input.first == "." {
            let start = input.startIndex
            while input.first?.isNumber == true || input.first == "." { input.removeFirst() }
            if eat("E") || eat("e") {
                if !eat("-") { _ = eat("+") }
                while input.first?.isNumber == true { input.removeFirst() }
            }
            guard let n = Double(input.base[start..<input.startIndex]) else { throw MathError.invalid }
            x = n
        } else {
            let name = input.prefix { $0.isLetter || $0 == "√" }
            input.removeFirst(name.count)
            if name == "e" { x = exp(1) }
            else {
                guard eat("(") else { throw MathError.invalid }
                x = try expression(0)
                guard eat(")") else { throw MathError.invalid }
                let scale = angle == "DEG" ? Double.pi / 180 : angle == "GRAD" ? .pi / 200 : 1
                switch name {
                case "": break
                case "√", "sqrt": x = sqrt(x)
                case "cbrt": x = cbrt(x)
                case "sin": x = sin(x * scale)
                case "cos": x = cos(x * scale)
                case "tan":
                    guard abs(cos(x * scale)) > 1e-15 else { throw MathError.invalid }
                    x = tan(x * scale)
                case "asin": x = asin(x) / scale
                case "acos": x = acos(x) / scale
                case "atan": x = atan(x) / scale
                case "log": x = log10(x)
                case "ln": x = log(x)
                case "exp": x = exp(x)
                case "abs": x = abs(x)
                case "floor": x = floor(x)
                case "ceil": x = ceil(x)
                default: throw MathError.invalid
                }
            }
        }
        while true {
            if eat("%") { x /= 100 }
            else if eat("!") {
                guard x >= 0, x <= 170, x.rounded() == x else { throw MathError.invalid }
                x = (1..<(Int(x) + 1)).reduce(1.0) { $0 * Double($1) }
            } else { break }
        }
        guard x.isFinite else { throw MathError.invalid }
        return x
    }
}
