import SwiftUI
import Core

extension View {
    func withoutFocusRings() -> some View {
        focusEffectDisabled()
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didUpdateNotification)) { note in
                guard let window = note.object as? NSWindow, window.isKeyWindow else { return }
                // AppKit-backed controls may draw their own ring independently of SwiftUI.
                var view = window.firstResponder as? NSView
                while let current = view, current !== window.contentView?.superview {
                    if current.focusRingType != .none { current.focusRingType = .none }
                    view = current.superview
                }
            }
    }
}

extension Mode {
    var icon: String {
        switch self {
        case .standard: return "plus.forwardslash.minus"
        case .science: return "function"
        case .radix: return "number"
        case .ip: return "network"
        }
    }
}

func copyText(_ text: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
}

@main
struct PinCalcApp: App {
    @StateObject private var model = Calculator()
    var body: some Scene {
        Window("PinCalc", id: "calculator") {
            Root(model: model)
                .frame(minWidth: model.mode.minimum.width, maxWidth: model.mode.maximum.width,
                       minHeight: model.mode.minimum.height, maxHeight: model.mode.maximum.height)
                .background(WindowReader(model: model))
                .withoutFocusRings()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 360, height: 548)
        .commands {
            CommandMenu("计算器") {
                Button(model.pinned ? "取消置顶" : "窗口置顶") { model.togglePin() }
                    .keyboardShortcut("t", modifiers: [.command, .shift])
                ForEach(Mode.allCases) { mode in
                    Button(mode.rawValue) { model.select(mode) }
                }
            }
        }
        Settings {
            SoundSettings(audio: model.audio)
        }
    }
}

struct WindowReader: NSViewRepresentable {
    let model: Calculator
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            model.window = window
            window.isMovableByWindowBackground = true
            window.level = model.pinned ? .floating : .normal
            window.setFrameAutosaveName("PinCalcMain")
            model.applyWindowLimits()
            model.installKeys()
        }
        return view
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct ModeSelector: View {
    @ObservedObject var model: Calculator
    @State private var hovering = false

    var body: some View {
        Button {
            model.choosingMode.toggle()
        } label: {
            HStack(alignment: .center, spacing: 6) {
                Text(model.mode.rawValue).font(.system(size: 16, weight: .semibold))
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 8)
            .frame(height: 28)
            .background(hovering || model.choosingMode ? Color.primary.opacity(0.07) : .clear, in: RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .onHover { hovering = $0 }
        .accessibilityLabel("切换模式，" + model.mode.rawValue)
        .help("切换模式")
    }
}

private struct ModeList: View {
    @ObservedObject var model: Calculator
    @State private var highlighted: Mode?
    @FocusState private var focused: Bool

    private func move(_ step: Int) -> KeyPress.Result {
        let modes = Mode.allCases
        let current = modes.firstIndex(of: highlighted ?? model.mode) ?? 0
        highlighted = modes[(current + step + modes.count) % modes.count]
        return .handled
    }

    var body: some View {
        VStack(spacing: 2) {
            ForEach(Mode.allCases) { mode in
                Button { model.select(mode) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 14, weight: .medium))
                            .frame(width: 19)
                            .foregroundStyle(mode == model.mode ? Color.accentColor : .secondary)
                        Text(mode.rawValue).font(.system(size: 14, weight: mode == model.mode ? .medium : .regular))
                        Spacer()
                        if mode == model.mode {
                            Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .padding(.horizontal, 10).frame(height: 33)
                    .background(highlighted == mode ? Color.primary.opacity(0.07) : .clear, in: RoundedRectangle(cornerRadius: 6))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(mode == model.mode ? .isSelected : [])
                .onHover { inside in
                    if inside { highlighted = mode }
                    else if highlighted == mode { highlighted = nil }
                }
            }
        }
        .padding(5).frame(width: 184)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 11))
        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(Color.primary.opacity(0.1)))
        .shadow(color: .black.opacity(0.16), radius: 7, y: 3)
        .focusable(model.choosingMode)
        .focused($focused)
        .onChange(of: model.choosingMode) {
            highlighted = nil
            focused = model.choosingMode
        }
        .onKeyPress(.downArrow) { move(1) }
        .onKeyPress(.upArrow) { move(-1) }
        .onKeyPress(.return) {
            model.select(highlighted ?? model.mode)
            return .handled
        }
    }
}

struct Root: View {
    @ObservedObject var model: Calculator
    var body: some View {
        GeometryReader { geo in
            let wide = model.mode.calculator && model.mode.split(width: geo.size.width)
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    HStack(spacing: 7) {
                        ModeSelector(model: model)
                        Button { model.togglePin() } label: {
                            Image(systemName: model.pinned ? "pin.fill" : "pin")
                                .frame(width: 28, height: 28)
                                .foregroundStyle(model.pinned ? Color.blue : .primary)
                        }.help(model.pinned ? "取消置顶 ⇧⌘T" : "窗口置顶 ⇧⌘T")
                        Spacer()
                        SoundControl(audio: model.audio)
                        if model.mode.calculator && !wide {
                            Button {
                                model.choosingMode = false
                                model.memoryTab = false
                                model.showingRecords.toggle()
                            } label: { Image(systemName: "clock.arrow.circlepath").frame(width: 28, height: 28) }
                            .help("历史记录")
                        }
                    }
                    .buttonStyle(.plain).font(.system(size: 16))
                    .padding(.leading, 82).padding(.trailing, 10).frame(height: 36)
                    switch model.mode {
                    case .standard, .science: Keypad(model: model) { model.showingRecords = !wide }
                    case .ip: NetworkView()
                    case .radix: WordView(keyboard: model.keyboard, audio: model.audio)
                    }
                }
                if wide {
                    Divider()
                    Records(model: model).frame(width: min(350, geo.size.width * 0.4))
                }
            }
            .background(Color(nsColor: .windowBackgroundColor))
            .overlay(alignment: .bottom) {
                if model.showingRecords && !wide {
                    ZStack(alignment: .bottom) {
                        Color.black.opacity(0.08).onTapGesture { model.showingRecords = false }
                        Records(model: model).frame(height: geo.size.height * 0.66)
                            .background(.regularMaterial).onChange(of: model.recalled) { model.showingRecords = false }
                    }.padding(.top, 36)
                }
            }
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    Color.clear.contentShape(Rectangle()).onTapGesture { model.choosingMode = false }
                    ModeList(model: model).padding(.leading, 82)
                }
                .padding(.top, 36)
                .opacity(model.choosingMode ? 1 : 0)
                .allowsHitTesting(model.choosingMode)
                .accessibilityHidden(!model.choosingMode)
            }
            .onChange(of: model.choosingMode) { if model.choosingMode { model.showingRecords = false } }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { note in
                if note.object as? NSWindow === model.window {
                    model.keyboard.reset()
                    model.doubleEscape.reset()
                    model.choosingMode = false
                }
            }
            .onChange(of: wide) { model.showingRecords = false }
            .onChange(of: model.mode) { model.showingRecords = false; model.applyWindowLimits() }
            .onExitCommand {
                if model.choosingMode { model.choosingMode = false }
                else if model.showingRecords { model.showingRecords = false }
            }
        }.ignoresSafeArea()
    }
}
