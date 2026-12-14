import SwiftUI
import Core

struct KeyStyle: ButtonStyle {
    let primary: Bool
    let digit: Bool
    let keyboardPressed: Bool
    @Environment(\.isEnabled) var enabled
    @Environment(\.colorScheme) var scheme
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed || keyboardPressed
        let face = Color.white.opacity(scheme == .dark ? (digit ? 0.14 : 0.07) : (digit ? 0.93 : 0.46))
        configuration.label
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(primary ? Color.white : Color.primary)
            .background(primary ? Color(red: 0, green: 0.41, blue: 0.77) : face)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.11)))
            .opacity(!enabled ? 0.34 : pressed ? 0.55 : 1)
            .contentShape(Rectangle())
    }
}

struct KeyLabel: View {
    let key: String
    var body: some View {
        switch key {
        case "⌫": Image(systemName: "delete.left")
        case "±": Image(systemName: "plusminus")
        case "¹/x": Text("1/x")
        case "√": Text("√x")
        case "2ⁿᵈ": Text("2nd")
        case "<<": Image(systemName: "chevron.left.2")
        case ">>": Image(systemName: "chevron.right.2")
        default: Text(key)
        }
    }
}

struct Keypad: View {
    @ObservedObject var model: Calculator
    var showRecords: () -> Void
    @State private var second = false
    var science: Bool { model.mode == .science }
    var keyRows: [[String]] {
        if !science {
            return [
                ["%", "CE", "C", "⌫"],
                ["¹/x", "x²", "√", "÷"],
                ["7", "8", "9", "×"],
                ["4", "5", "6", "−"],
                ["1", "2", "3", "+"],
                ["±", "0", ".", "="]
            ]
        }
        return [
            ["2ⁿᵈ", "π", "e", "C", "⌫"],
            [second ? "x³" : "x²", "¹/x", "abs", "exp", "mod"],
            [second ? "cbrt" : "√", "(", ")", "!", "÷"],
            ["xʸ", "7", "8", "9", "×"],
            [second ? "2ˣ" : "10ˣ", "4", "5", "6", "−"],
            ["log", "1", "2", "3", "+"],
            ["ln", "±", "0", ".", "="]
        ]
    }
    var body: some View {
        GeometryReader { geo in
            let rows = keyRows
            let height = max(30, geo.size.height * (science ? 0.59 : 0.665) / CGFloat(rows.count))
            VStack(spacing: 3) {
                VStack(alignment: .trailing, spacing: 5) {
                    Text(model.error ? model.text : model.finished)
                        .foregroundStyle(.secondary).lineLimit(1).truncationMode(.head)
                    Text(model.display).font(.system(size: min(78, geo.size.width * 0.133), weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.35).truncationMode(.head)
                        .contextMenu { Button("复制") { copyText(model.text) } }
                }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing).padding(.horizontal, 10)
                if science {
                    HStack(spacing: 22) {
                        Button(model.angle) { model.angle = ["DEG":"RAD","RAD":"GRAD","GRAD":"DEG"][model.angle]! }
                        Button("F-E") { model.exponential.toggle() }.foregroundStyle(model.exponential ? Color.blue : .primary)
                        Spacer()
                    }.padding(.horizontal, 10).frame(height: 23)
                }
                HStack(spacing: 0) {
                    ForEach(["MC","MR","M+","M−","MS","M⌄"], id: \.self) { key in
                        Button {
                            model.audio.play()
                            if key == "M⌄" { model.memoryTab = true; showRecords() }
                            else { model.store(key) }
                        } label: {
                            if key == "M⌄" {
                                HStack(spacing: 2) {
                                    Text("M")
                                    Image(systemName: "chevron.down").font(.system(size: 9, weight: .medium))
                                }
                            } else { Text(key) }
                        }.disabled(model.memory.isEmpty && ["MC","MR","M⌄"].contains(key)).frame(maxWidth: .infinity)
                    }
                }.frame(height: 30)
                if science {
                    HStack {
                        functions("三角函数", ["sin","cos","tan","asin","acos","atan"])
                        functions("函数", ["abs","floor","ceil","cbrt","exp"])
                        Spacer()
                    }.padding(.horizontal, 5).frame(height: 26)
                }
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 3) {
                        ForEach(row, id: \.self) { key in
                            Button {
                                model.audio.play()
                                if key == "2ⁿᵈ" { second.toggle() }
                                else { model.press(key == "xʸ" ? "^" : key) }
                            } label: {
                                KeyLabel(key: key)
                            }.buttonStyle(KeyStyle(primary: key == "=" || (key == "2ⁿᵈ" && second), digit: "0123456789.±".contains(key),
                                                  keyboardPressed: model.keyboard.isPressed(key)))
                            .font(.system(size: min(30, height * 0.45, geo.size.width / (science ? 22 : 17)), weight: .medium))
                        }
                    }.frame(height: height)
                }
            }.buttonStyle(.plain).padding(.horizontal, 5).padding(.bottom, 5)
        }
    }

    func functions(_ title: String, _ names: [String]) -> some View {
        Menu(title) { ForEach(names, id: \.self) { name in Button(name) { model.audio.play(); model.press(name) } } }
            .menuStyle(.borderlessButton).fixedSize()
    }
}

struct Records: View {
    @ObservedObject var model: Calculator
    var body: some View {
        VStack {
            HStack(spacing: 20) {
                ForEach(["历史记录", "内存"], id: \.self) { label in
                    let memory = label == "内存"
                    Button(label) { model.memoryTab = memory }.font(.headline)
                        .padding(.vertical, 7)
                        .overlay(alignment: .bottom) { if model.memoryTab == memory { Capsule().fill(.blue).frame(height: 3) } }
                }
                Spacer()
            }
            ScrollView {
                VStack(alignment: .trailing, spacing: 18) {
                    if model.memoryTab {
                        ForEach(model.memory.indices, id: \.self) { i in
                            Button(grouped(number(model.memory[i]))) { model.recall(number(model.memory[i])) }
                                .font(.title2).contextMenu { Button("删除") { model.memory.remove(at: i) } }
                        }
                    } else {
                        ForEach(model.history) { record in
                            Button { model.recall(record.result) } label: {
                                VStack(alignment: .trailing) {
                                    Text(record.expression + " =").foregroundStyle(.secondary)
                                    Text(grouped(record.result)).font(.title2.bold())
                                }
                            }.contextMenu {
                                Button("复制结果") { copyText(record.result) }
                                Button("删除") { model.history.removeAll { $0.id == record.id } }
                            }
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .trailing).padding(.vertical)
            }.overlay { if model.memoryTab ? model.memory.isEmpty : model.history.isEmpty { Text("暂无记录").foregroundStyle(.secondary) } }
            Button { if model.memoryTab { model.memory.removeAll() } else { model.history.removeAll() } } label: {
                Image(systemName: "trash")
            }.frame(maxWidth: .infinity, alignment: .trailing).help("全部清空")
        }.buttonStyle(.plain).padding(12)
    }
}
