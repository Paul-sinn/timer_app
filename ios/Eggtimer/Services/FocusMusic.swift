//
//  FocusMusic.swift
//  Eggtimer
//
//  집중 중에만 도는 잔잔한 lo-fi 루프(설정에서 켜야 재생, 기본 끔).
//  곡은 월드마다 다르다(`World.focusMusicTrack`): 기본 = 75BPM lo-fi 2구절(25.6초),
//  크리스마스 = 72BPM 오르골 24마디(80초). 둘 다 scripts/make_sounds.py가 만든다.
//
//  AVAudioPlayer 대신 AVAudioEngine을 쓰는 이유: 파일 전체를 메모리에 풀어 둔 버퍼를
//  `.loops`로 돌리면 이음매에서 한 샘플도 비지 않는다. AAC 파일을 플레이어로 반복하면
//  이음매마다 짧은 끊김이 생길 수 있다.
//

import AVFoundation
import SwiftUI

final class FocusMusic {
    static let shared = FocusMusic()

    static func fileURL(for world: World) -> URL? {
        Bundle.main.url(forResource: world.focusMusicTrack, withExtension: "m4a")
    }
    /// 배경으로 깔리는 크기. 파일 자체도 -20 LUFS로 낮춰 두었다.
    static let volume: Float = 0.7
    private static let fadeIn: Double = 1.5
    private static let fadeOut: Double = 0.6

    /// 지금 음악을 틀어야 하는가(순수 규칙 — SoundEffectsTests).
    /// 일시정지·휴식·대기 중엔 `isRunning`이 false다(SessionManager).
    static func shouldPlay(enabled: Bool, isRunning: Bool, isForeground: Bool) -> Bool {
        enabled && isRunning && isForeground
    }

    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private var buffer: AVAudioPCMBuffer?
    /// `buffer`에 들어 있는 곡 이름. 월드가 바뀌어 다른 곡이 필요하면 다시 읽는다.
    private var track: String?
    /// 마지막으로 요청받은 월드(출력 장치가 바뀌어 다시 세울 때도 같은 곡).
    private var world: World = .classic
    private var isScheduled = false
    private var fadeTask: Task<Void, Never>?
    /// 유저 입장에서 "음악이 나오는 중"인가. 효과음이 오디오 세션을 덮어쓰지 않게 참고한다.
    private(set) var isPlaying = false

    private init() {
        // 이어폰을 뽑는 등 출력 장치가 바뀌면 엔진이 멈춘다. 틀던 중이었으면 다시 세운다.
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isPlaying else { return }
                self.isPlaying = false
                self.setPlaying(true, world: self.world)
            }
        }
    }

    func setPlaying(_ playing: Bool, world: World) {
        self.world = world
        playing ? start() : stop()
    }

    private func start() {
        // 시스템(전화·백그라운드)이 엔진을 멈췄으면 isPlaying만 믿지 않고 다시 세운다.
        let wanted = world.focusMusicTrack
        if isPlaying, engine.isRunning, node.isPlaying, track == wanted { return }
        if track != wanted, node.engine != nil {   // 처음(아직 안 이은 노드)엔 멈출 것이 없다
            // 다른 월드의 곡: 예약해 둔 버퍼를 버리고 새 곡을 처음부터 페이드인한다.
            // 틀던 곡은 바로 끊기지만, 집중 중 월드를 바꾸면 홈이 알을 리셋(세션 정지)하므로 실제론 거의 안 생긴다.
            node.stop()
            isScheduled = false
        }
        guard let buffer = loadBuffer() else { return }
        AppAudioSession.useMusic()
        if node.engine == nil {
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: buffer.format)
        }
        if !engine.isRunning {
            // 전화·백그라운드 등으로 엔진이 멈췄다면 예약해 둔 버퍼도 사라졌다고 보고 다시 건다.
            node.stop()
            isScheduled = false
            do { try engine.start() } catch { return }
        }
        if !isScheduled {
            node.scheduleBuffer(buffer, at: nil, options: .loops)
            isScheduled = true
        }
        node.volume = 0
        node.play()
        isPlaying = true
        fade(to: Self.volume, over: Self.fadeIn)
    }

    private func stop() {
        guard isPlaying else { return }
        isPlaying = false
        // 멈춘 자리에서 다음에 이어 튼다(pause). 효과음용 세션으로 돌려놓는다.
        fade(to: 0, over: Self.fadeOut) { [weak self] in
            guard let self, !self.isPlaying else { return }
            self.node.pause()
            self.engine.pause()
            AppAudioSession.useAmbient()
        }
    }

    /// 볼륨을 50ms 간격으로 조금씩 바꾼다. 뚝 끊기거나 갑자기 커지지 않게.
    private func fade(to target: Float, over seconds: Double, then done: (() -> Void)? = nil) {
        fadeTask?.cancel()
        let from = node.volume
        let steps = max(1, Int(seconds / 0.05))
        fadeTask = Task { @MainActor [weak self] in
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(50))
                guard let self, !Task.isCancelled else { return }
                self.node.volume = from + (target - from) * Float(i) / Float(steps)
            }
            done?()
        }
    }

    private func loadBuffer() -> AVAudioPCMBuffer? {
        if let buffer, track == world.focusMusicTrack { return buffer }
        // 노드는 처음 곡의 형식으로 한 번만 잇는다 → 곡마다 형식이 같아야 한다(allMusicTracksShareOneFormat).
        guard let url = Self.fileURL(for: world),
              let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                            frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil else { return nil }
        self.buffer = buffer
        track = world.focusMusicTrack
        return buffer
    }
}

/// 홈 화면에 붙여 두는 보이지 않는 뷰. 집중 상태·설정·앱 전환을 보고 음악을 켜고 끈다.
/// HomeView.body의 수식어 사슬이 타입체커 한계라 거기에 .onChange를 더하지 않고 이 뷰로 분리했다.
struct FocusMusicDriver: View {
    let isRunning: Bool
    /// 이 월드의 곡을 튼다(World.focusMusicTrack).
    let world: World
    @AppStorage(AppSettings.focusMusicKey) private var enabled = AppSettings.focusMusicDefault
    @Environment(\.scenePhase) private var scenePhase

    private var shouldPlay: Bool {
        FocusMusic.shouldPlay(enabled: enabled, isRunning: isRunning, isForeground: scenePhase == .active)
    }

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onAppear { FocusMusic.shared.setPlaying(shouldPlay, world: world) }
            .onChange(of: shouldPlay) { _, play in FocusMusic.shared.setPlaying(play, world: world) }
            .onChange(of: world) { _, world in FocusMusic.shared.setPlaying(shouldPlay, world: world) }
        // onDisappear에서 끄지 않는다: 집중 중 도감 탭을 구경해도 음악은 이어져야 한다.
    }
}
