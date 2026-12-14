import SwiftUI
import Core

struct ConverterLayout<Inputs: View, Controls: View>: View {
    let mode: Mode
    @ViewBuilder var inputs: () -> Inputs
    @ViewBuilder var controls: () -> Controls

    var body: some View {
        GeometryReader { geo in
            let split = mode.split(width: geo.size.width)
            let layout = split ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 10))
            let inputHeight = (geo.size.height - 30) * (mode == .ip ? 0.51 : 0.45)
            layout {
                VStack(spacing: 5) { inputs() }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .frame(height: split ? nil : inputHeight)
                VStack(spacing: 5) { controls() }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(10)
            .font(.system(size: min(19, max(13, min(geo.size.width / 29, geo.size.height / 34)))))
        }
    }
}

struct ValueRow: View {
    let label: String
    @Binding var value: String
    var valid: Bool
    var selected: Bool
    var addressBits = false
    var activate: () -> Void
    @FocusState private var focused: Bool
    // Measure the actual editing area after the label and copy button take their space.
    private static let addressFontWidth = ("11111111.11111111.11111111.11111111" as NSString)
        .size(withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: 20, weight: .medium)]).width

    @ViewBuilder private func editor(size: CGFloat, longBinary: Bool) -> some View {
        if addressBits {
            GeometryReader { bounds in
                let fit = floor((bounds.size.width - 12) * 20 / Self.addressFontWidth)
                TextField("输入数值", text: $value, axis: .horizontal)
                    .font(Font(NSFont.monospacedSystemFont(ofSize: min(20, max(1, fit)), weight: .medium)))
                    .lineLimit(1)
                    .frame(height: bounds.size.height)
            }.frame(height: 26)
        } else {
            TextField("输入数值", text: $value, axis: .vertical)
                .font(.system(size: size, weight: .medium, design: .monospaced))
                .lineLimit(1...(longBinary ? 4 : 2))
        }
    }

    var body: some View {
        GeometryReader { geo in
            let longBinary = label.hasPrefix("BIN") && value.count > 40
            let stack = geo.size.height >= (longBinary ? 88 : 66)
            let layout = stack ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 6))
            let available = geo.size.width - (stack ? 68 : 147)
            let size = longBinary ? min(17, geo.size.height / 4.2) : min(30, max(14, min(geo.size.height * 0.4, available / (0.66 * CGFloat(max(1, value.count))))))
            layout {
                Text(longBinary && !stack ? "BIN" : label).font(.system(size: stack ? 14 : 12, weight: .medium)).foregroundStyle(.secondary).fixedSize()
                HStack(spacing: 5) {
                    editor(size: size, longBinary: longBinary)
                        .focused($focused).textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: focused) { if focused { activate() } }
                    Button { copyText(value) } label: {
                        Image(systemName: "doc.on.doc").font(.system(size: 14)).frame(width: 24, height: 26)
                    }.buttonStyle(.plain).disabled(!valid).help("复制")
                }
            }
            .padding(.horizontal, 10).frame(width: geo.size.width, height: geo.size.height)
            .background(.background.opacity(selected ? 0.88 : 0.4), in: RoundedRectangle(cornerRadius: 6))
            .overlay(alignment: .bottom) { if selected && !valid { Rectangle().fill(.red).frame(height: 2) } }
        }
    }
}

struct NetworkView: View {
    @State private var active = 0
    @State private var input = "192.168.1.1"
    @State private var prefix = 24.0
    let labels = ["IPv4","二进制","十六进制","十进制整数"]
    let fields = ["子网掩码","网络地址","广播地址","可用 IP 数量"]
    let bases = [10,2,16,10]
    var address: UInt32? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return active == 3 ? UInt32(text) : IPv4.parse(text, radix: bases[active])
    }
    func string(_ index: Int) -> String {
        if index == active { return input }
        guard let ip = address else { return "" }
        return index == 3 ? String(ip) : IPv4.format(ip, radix: bases[index])
    }
    var body: some View {
        ConverterLayout(mode: .ip) {
            ForEach(0..<4, id: \.self) { i in
                ValueRow(label: labels[i], value: Binding(get: { string(i) }, set: { input = $0; active = i }),
                         valid: address != nil, selected: active == i, addressBits: i == 1) {
                    if address != nil { input = string(i); active = i }
                }
            }
        } controls: {
            if address == nil { Text("请检查地址格式及每段的取值范围").foregroundStyle(.red) }
            Text("子网计算").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Slider(value: $prefix, in: 0...32, step: 1)
                Picker("", selection: $prefix) {
                    ForEach(0...32, id: \.self) { n in Text("/\(n)").tag(Double(n)) }
                }.labelsHidden().frame(width: 75)
            }
            if let ip = address {
                let outputs = IPv4.subnet(ip, Int(prefix))
                ForEach(fields.indices, id: \.self) { i in
                    HStack {
                        Text(fields[i]).foregroundStyle(.secondary)
                        Spacer()
                        Text(i == 2 && prefix >= 31 ? "无" : outputs[i]).monospacedDigit().textSelection(.enabled)
                    }.padding(.horizontal, 10).frame(maxHeight: .infinity)
                    .background(.background.opacity(0.46), in: RoundedRectangle(cornerRadius: 6))
                }
            }
        }
    }
}

struct WordView: View {
    let keyboard: KeyboardFeedback
    let audio: KeyAudio
    let bases = [16,10,8,2]
    let names = ["HEX    十六进制","DEC    十进制","OCT    八进制","BIN    二进制"]
    @State private var active = 1
    @State private var bits = 32
    @State private var input = "0"
    @State private var saved: UInt64 = 0
    @State private var pending = ""
    @State private var fresh = true
    var value: UInt64? { word(input, radix: bases[active], bits: bits) }
    func string(_ i: Int) -> String {
        if i == active { return input }
        guard let n = value else { return "" }
        let s = String(n, radix: bases[i], uppercase: true)
        if i != 3 { return s }
        return s.enumerated().map { index, c in
            (index > 0 && (s.count - index) % 4 == 0 ? " " : "") + String(c)
        }.joined()
    }
    func set(_ n: UInt64) {
        input = String(n & Core.mask(bits), radix: bases[active], uppercase: true)
        fresh = true
    }
    func press(_ key: String) {
        switch key {
        case "清空": pending = ""; set(0)
        case "⌫": input = String(input.dropLast()); if input.isEmpty { set(0) }
        case "复制": if value != nil { copyText(input) }
        default:
            guard let n = value else { return }
            switch key {
            case "±": set(0 &- n)
            case "NOT": set(~n)
            case "<<": set(n << 1)
            case ">>": set(n >> 1)
            case "=":
                switch pending {
                case "AND": set(saved & n)
                case "OR": set(saved | n)
                case "XOR": set(saved ^ n)
                default: break
                }
                pending = ""
            case "AND","OR","XOR":
                saved = n
                pending = key
                set(0)
            default:
                input = (fresh || input == "0" ? "" : input) + key
                fresh = false
            }
        }
    }
    var body: some View {
        ConverterLayout(mode: .radix) {
            ForEach(0..<4, id: \.self) { i in
                ValueRow(label: names[i], value: Binding(get: { string(i) }, set: {
                    active = i; input = $0; fresh = false
                }), valid: value != nil, selected: active == i) {
                    if value != nil { input = string(i); active = i; fresh = true }
                }
            }
        } controls: {
            if value == nil { Text("数值超出位宽或进制格式有误").font(.caption).foregroundStyle(.red) }
            Picker("", selection: $bits) {
                ForEach([8,16,32,64], id: \.self) { n in Text("\(n) 位").tag(n) }
            }.pickerStyle(.segmented).labelsHidden().padding(.vertical, 4)
            .onChange(of: bits) { pending = "" }
            if !pending.isEmpty { Text(String(saved, radix: bases[active], uppercase: true) + " " + pending) }
            row(["AND","OR","XOR","NOT","<<",">>"])
            row(["A","B","7","8","9"])
            row(["C","D","4","5","6"])
            row(["E","F","1","2","3"])
            row(["清空","⌫","±","0",pending.isEmpty ? "复制" : "="])
        }
    }
    func row(_ keys: [String]) -> some View {
        HStack(spacing: 3) {
            ForEach(keys, id: \.self) { key in
                Button { audio.play(); press(key) } label: { KeyLabel(key: key) }
                    .buttonStyle(KeyStyle(primary: key == "复制" || key == "=", digit: Int(key) != nil,
                                          keyboardPressed: keyboard.isPressed(key)))
                    .disabled((Int(key, radix: 16) ?? -1) >= bases[active] && key.count == 1)
            }
        }.frame(maxHeight: .infinity)
    }
}
