//
//  FocusMusic.swift
//  Eggtimer
//
//  집중 중에만 도는 잔잔한 루프(홈의 음악 메뉴에서 켜야 재생, 기본 끔).
//  고를 수 있는 곡은 월드마다 다르다(`World.focusMusicTracks`, 월드마다 고른 곡을 따로 기억).
//  빠르기 100/90/80%는 AVAudioUnitTimePitch가 음높이는 그대로 두고 속도만 바꾼다(곡을 다시 틀지 않음).
//  파일은 전부 scripts/make_sounds.py가 만든 이음매 없는 루프다.
//
//  AVAudioPlayer 대신 AVAudioEngine을 쓰는 이유: 파일 전체를 메모리에 풀어 둔 버퍼를
//  `.loops`로 돌리면 이음매에서 한 샘플도 비지 않는다. AAC 파일을 플레이어로 반복하면
//  이음매마다 짧은 끊김이 생길 수 있다.
//

import AVFoundation
import SwiftUI

final class FocusMusic {
    static let shared = FocusMusic()

    static func fileURL(for track: String) -> URL? {
        Bundle.main.url(forResource: track, withExtension: "m4a")
    }
    /// 배경으로 깔리는 크기. 파일 자체도 -20 LUFS로 낮춰 두었다.
    static let volume: Float = 0.7
    private static let fadeIn: Double = 1.5
    private static let fadeOut: Double = 0.6
    /// 곡을 바꿀 때 앞 곡을 줄이는 시간. 바로 끊으면 "뚝" 소리가 난다.
    private static let switchFade: Double = 0.3

    /// 지금 음악을 틀어야 하는가(순수 규칙 — SoundEffectsTests).
    /// 일시정지·휴식·대기 중엔 `isRunning`이 false다(SessionManager).
    static func shouldPlay(enabled: Bool, isRunning: Bool, isForeground: Bool) -> Bool {
        enabled && isRunning && isForeground
    }

    /// 전화·Siri·알람이 끝났고 시스템이 "이어 틀어도 된다"고 했는가(순수 규칙 — SoundEffectsTests).
    nonisolated static func resumesAfterInterruption(_ info: [AnyHashable: Any]?) -> Bool {
        guard let type = info?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: type) == .ended,
              let options = info?[AVAudioSessionInterruptionOptionKey] as? UInt else { return false }
        return AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume)
    }

    /// 전화·Siri·알람이 세션을 가져가는 순간인가(순수 규칙 — SoundEffectsTests).
    nonisolated static func interruptionBegan(_ info: [AnyHashable: Any]?) -> Bool {
        (info?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init) == .began
    }

    /// 음악을 틀어도 되는 화면 상태인가. 제어센터·알림 배너·결제 창(.inactive)에선 끄지 않는다 —
    /// 볼륨을 조절하려고 제어센터만 내려도 꺼졌다. 집중 타이머(SessionManager)처럼 백그라운드에서만 끈다.
    static func isForeground(_ phase: ScenePhase) -> Bool { phase != .background }

    /// 엔진을 다시 세울 때 예약한 소리를 버리고 처음부터 걸어야 하는가(순수 규칙 — SoundEffectsTests).
    /// 우리가 멈춘 엔진(pause)은 소리가 그대로 남아 멈춘 자리에서 이어지고, 시스템이 멈췄으면 다시 건다.
    static func requeues(engineRunning: Bool, pausedByUs: Bool) -> Bool {
        !engineRunning && !pausedByUs
    }

    /// 듣던 출력 장치가 사라졌는가(이어폰 뽑힘·에어팟 배터리 끝·블루투스 끊김) — 순수 규칙.
    nonisolated static func outputWentAway(_ info: [AnyHashable: Any]?) -> Bool {
        (info?[AVAudioSessionRouteChangeReasonKey] as? UInt)
            .flatMap(AVAudioSession.RouteChangeReason.init) == .oldDeviceUnavailable
    }

    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    /// 플레이어와 믹서 사이. 빠르기만 바꾸고 음높이는 그대로(pitch 0).
    private let timePitch = AVAudioUnitTimePitch()
    private var buffer: AVAudioPCMBuffer?
    /// `buffer`에 들어 있는 곡(파일 이름). 다른 곡을 고르면 다시 읽는다.
    private var track: String?
    /// 마지막으로 요청받은 곡(출력 장치가 바뀌어 다시 세울 때도 같은 곡).
    private var wanted = World.classic.focusMusicTracks[0].file
    private var isScheduled = false
    private var fadeTask: Task<Void, Never>?
    /// 유저 입장에서 "음악이 나오는 중"인가. 효과음이 오디오 세션을 덮어쓰지 않게 참고한다.
    private(set) var isPlaying = false
    /// 구매 화면 미리 듣기 중. 그동안 들어온 켜기/끄기 요청은 `wantsPlaying`에 기억만 했다가 `resume()`에서 반영.
    private var suspended = false
    private var wantsPlaying = false
    /// 엔진을 우리가 멈췄는가(일시정지·휴식·미리 듣기). 시스템이 멈춘 뒤엔 false — 예약한 소리를 믿지 않는다.
    private var pausedByUs = false

    private init() {
        // 이어폰을 뽑는 등 출력 장치가 바뀌면 엔진이 멈춘다. 틀던 중이었으면 다시 세운다.
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.pausedByUs = false                 // 시스템이 엔진을 멈췄다(멈춰 둔 상태여도)
                guard self.isPlaying else { return }
                self.isPlaying = false
                self.setPlaying(true, track: self.wanted)
            }
        }
        // 전화·Siri·알람이 세션을 가져가면 엔진이 멈춘다. 시작될 때 실제 상태로 내리고(효과음이
        // isPlaying을 보고 오디오 세션을 고른다), 끝나고 시스템이 허락하면 다시 튼다.
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            let began = Self.interruptionBegan(note.userInfo)
            let resume = Self.resumesAfterInterruption(note.userInfo)
            MainActor.assumeIsolated {
                guard let self else { return }
                if began {
                    self.isPlaying = false
                    self.pausedByUs = false
                } else if resume, self.wantsPlaying, !self.suspended {
                    self.start()   // 엔진이 멈춰 있으면 다시 세운다(이미 돌고 있으면 아무것도 안 함)
                }
            }
        }
        // 이어폰을 뽑거나 에어팟 배터리가 다 되면 스피커로 넘기지 않고 끈다. .playback은 무음 스위치도
        // 무시해서 도서관에서 소리가 난다(Apple 기본 앱과 같은 동작). 다음 집중 시작·재개 때 다시 켜진다.
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard Self.outputWentAway(note.userInfo) else { return }
            MainActor.assumeIsolated {
                guard let self else { return }
                self.wantsPlaying = false
                self.stop()
            }
        }
    }

    func setPlaying(_ playing: Bool, track: String) {
        wanted = track
        wantsPlaying = playing
        guard !suspended else { return }
        playing ? start() : stop()
    }

    /// 빠르기(1.0·0.9·0.8). 도는 중에도 바로 적용된다 — 루프를 처음부터 다시 틀지 않는다.
    func setTempo(_ tempo: Double) {
        let rate = Float(AppSettings.clampedFocusMusicTempo(tempo))
        timePitch.rate = rate
        timePitch.bypass = rate == 1   // 100%는 시간 늘이기 처리 없이 원음 그대로
    }

    private func start() {
        // 시스템(전화·백그라운드)이 엔진을 멈췄으면 isPlaying만 믿지 않고 다시 세운다.
        if isPlaying, engine.isRunning, node.isPlaying {
            guard track != wanted else { return }
            // 도는 중에 다른 곡을 골랐다: 짧게 줄인 뒤 새 곡을 처음부터 페이드인.
            fade(to: 0, over: Self.switchFade) { [weak self] in
                guard let self, self.isPlaying else { return }
                self.isPlaying = false
                self.start()
            }
            return
        }
        if track != wanted, node.engine != nil {   // 처음(아직 안 이은 노드)엔 멈출 것이 없다
            // 다른 곡: 예약해 둔 버퍼를 버리고 새 곡을 처음부터 건다.
            node.stop()
            isScheduled = false
        }
        guard let buffer = loadBuffer() else { return }
        AppAudioSession.useMusic()
        if node.engine == nil {
            engine.attach(node)
            engine.attach(timePitch)
            engine.connect(node, to: timePitch, format: buffer.format)
            engine.connect(timePitch, to: engine.mainMixerNode, format: buffer.format)
        }
        if Self.requeues(engineRunning: engine.isRunning, pausedByUs: pausedByUs) {
            // 전화·출력 변경 등 시스템이 엔진을 멈췄다면 예약해 둔 버퍼도 사라졌다고 보고 다시 건다.
            node.stop()
            isScheduled = false
        }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        pausedByUs = false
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
            self.pausedByUs = true
            if !PreviewPlayer.isActive { AppAudioSession.useAmbient() }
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
        if let buffer, track == wanted { return buffer }
        // 노드는 처음 곡의 형식으로 한 번만 잇는다 → 곡마다 형식이 같아야 한다(allMusicTracksShareOneFormat).
        // 메모리: 곡 전체를 풀어 둔다(가장 긴 137초 ≈ 48MB). 이음매가 한 샘플도 비지 않는 대가.
        guard let url = Self.fileURL(for: wanted),
              let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                            frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil else { return nil }
        self.buffer = buffer
        track = wanted
        return buffer
    }
}

extension FocusMusic: PausableMusic {
    /// 미리 듣기가 시작될 때: 짧게 줄이고 멈춘다. 세션은 미리 듣기가 쓰는 중이라 건드리지 않는다.
    func suspend() {
        suspended = true
        guard isPlaying else { return }
        isPlaying = false
        fade(to: 0, over: Self.switchFade) { [weak self] in
            guard let self, !self.isPlaying else { return }
            self.node.pause()
            self.engine.pause()
            self.pausedByUs = true
        }
    }

    /// 미리 듣기가 끝나면: 그사이 꺼지지 않았으면 멈춘 자리에서 다시 튼다.
    func resume() {
        suspended = false
        if wantsPlaying { start() }
    }
}

/// 홈 화면에 붙여 두는 보이지 않는 뷰. 집중 상태·설정·앱 전환을 보고 음악을 켜고 끈다.
/// HomeView.body의 수식어 사슬이 타입체커 한계라 거기에 .onChange를 더하지 않고 이 뷰로 분리했다.
/// 월드가 바뀌면 고른 곡 키도 바뀌므로 부르는 쪽에서 `.id(world)`로 새로 만든다.
struct FocusMusicDriver: View {
    let isRunning: Bool
    private let world: World
    @AppStorage(AppSettings.focusMusicKey) private var enabled = AppSettings.focusMusicDefault
    @AppStorage(AppSettings.focusMusicTempoKey) private var tempo = AppSettings.focusMusicTempoDefault
    /// 이 월드에서 고른 곡(파일 이름). 빈 값·모르는 곡이면 첫 곡.
    @AppStorage private var selected: String
    @Environment(\.scenePhase) private var scenePhase

    init(isRunning: Bool, world: World) {
        self.isRunning = isRunning
        self.world = world
        _selected = AppStorage(wrappedValue: "", AppSettings.focusMusicTrackKey(for: world))
    }

    private var track: String { world.focusMusicTrack(selected: selected).file }

    private var shouldPlay: Bool {
        FocusMusic.shouldPlay(enabled: enabled, isRunning: isRunning, isForeground: FocusMusic.isForeground(scenePhase))
    }

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onAppear {
                FocusMusic.shared.setTempo(tempo)
                FocusMusic.shared.setPlaying(shouldPlay, track: track)
            }
            .onChange(of: shouldPlay) { _, play in FocusMusic.shared.setPlaying(play, track: track) }
            .onChange(of: track) { _, track in FocusMusic.shared.setPlaying(shouldPlay, track: track) }
            .onChange(of: tempo) { _, tempo in FocusMusic.shared.setTempo(tempo) }
        // onDisappear에서 끄지 않는다: 집중 중 도감 탭을 구경해도 음악은 이어져야 한다.
    }
}
