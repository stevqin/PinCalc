import AVFoundation
import Core
import SwiftUI

extension KeySound {
    var title: String {
        switch self {
        case .tap: return "轻触"
        case .wood: return "木鱼"
        case .glass: return "玻璃"
        case .bubble: return "气泡"
        }
    }
}

final class KeyAudio: ObservableObject {
    private let defaults = UserDefaults.standard
    private var players: [AVAudioPlayer] = []
    private var clearPlayer: AVAudioPlayer?
    private var next = 0

    @Published var enabled: Bool {
        didSet {
            defaults.set(enabled, forKey: "soundEnabled")
            prepare()
            play()
        }
    }
    @Published var level: Int {
        didSet {
            defaults.set(level, forKey: "soundLevel")
            play()
        }
    }
    @Published var sound: KeySound {
        didSet {
            defaults.set(sound.rawValue, forKey: "keySound")
            prepare()
            play()
        }
    }

    init() {
        enabled = defaults.bool(forKey: "soundEnabled")
        let saved = defaults.integer(forKey: "soundLevel")
        level = (1...5).contains(saved) ? saved : 3
        sound = KeySound(rawValue: defaults.string(forKey: "keySound") ?? "") ?? .tap
        prepare()
    }

    private func prepare() {
        players.removeAll()
        clearPlayer = nil
        next = 0
        if enabled, let url = KeySound.clearURL {
            clearPlayer = try? AVAudioPlayer(contentsOf: url)
            clearPlayer?.prepareToPlay()
        }
        guard enabled, let url = sound.url else { return }
        // Rotate prepared voices so closely spaced key presses can overlap.
        for _ in 0..<3 {
            if let player = try? AVAudioPlayer(contentsOf: url), player.prepareToPlay() {
                players.append(player)
            }
        }
    }

    func play() {
        guard enabled, !players.isEmpty else { return }
        let player = players[next]
        next = (next + 1) % players.count
        play(player)
    }

    func playClear() {
        guard enabled, let clearPlayer else { return }
        play(clearPlayer)
    }

    private func play(_ player: AVAudioPlayer) {
        player.volume = KeySound.gain(level)
        player.currentTime = 0
        player.play()
    }
}

struct SoundSettings: View {
    @ObservedObject var audio: KeyAudio

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle("按键音效", isOn: $audio.enabled)
                .toggleStyle(.switch).font(.headline).focusable(false)
            VStack(alignment: .leading, spacing: 7) {
                Text("音量").foregroundStyle(.secondary)
                Picker("音量", selection: $audio.level) {
                    ForEach(1...5, id: \.self) { level in Text("\(level)").tag(level) }
                }.labelsHidden().pickerStyle(.segmented)
            }
            VStack(alignment: .leading, spacing: 7) {
                Text("音色").foregroundStyle(.secondary)
                Picker("音色", selection: $audio.sound) {
                    ForEach(KeySound.allCases, id: \.self) { sound in
                        Text(sound.title).tag(sound)
                    }
                }.labelsHidden().pickerStyle(.segmented)
            }
            Button { audio.play() } label: {
                Label("试听", systemImage: "play.fill")
            }.disabled(!audio.enabled)
        }
        .padding(16).frame(width: 276)
        .withoutFocusRings()
    }
}

struct SoundControl: View {
    @ObservedObject var audio: KeyAudio
    @State private var settings = false

    var body: some View {
        HStack(spacing: 0) {
            Button { audio.enabled.toggle() } label: {
                Image(systemName: audio.enabled ? "speaker.wave.2.fill" : "speaker.slash")
                    .frame(width: 26, height: 28).contentShape(Rectangle())
            }.help(audio.enabled ? "关闭按键音效" : "开启按键音效")
            Button { settings.toggle() } label: {
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
                    .frame(width: 17, height: 28).contentShape(Rectangle())
            }
            .help("音效设置")
            .popover(isPresented: $settings, arrowEdge: .bottom) {
                SoundSettings(audio: audio)
            }
        }
        .font(.system(size: 14))
        .fixedSize()
    }
}
