//
//  MusicPreview.swift
//  Eggtimer
//
//  구매 화면에서 집중 음악을 15초 미리 듣기. 한 번에 한 곡, 끝 1초는 페이드아웃.
//  미리 듣는 동안 집중 음악(`FocusMusic`)은 멈췄다가 끝나면 되돌린다 — 두 곡이 겹치지 않게.
//  유저가 직접 누른 소리라 집중 음악 스위치(`focusMusicKey`)와 무관하게 재생한다.
//  규칙(`MusicPreview`)과 실제 소리(`PreviewPlayer`)를 나눠 규칙만 테스트한다(MusicPreviewTests).
//

import AVFoundation
import Observation

/// 미리 듣기 소리를 내는 쪽.
@MainActor
protocol PreviewOutput: AnyObject {
    /// 곡을 처음부터 튼다. 파일이 없으면 false.
    func play(_ track: String) -> Bool
    func fadeOut(over seconds: Double)
    func stop()
}

/// 미리 듣는 동안 잠깐 멈출 배경 음악(= 집중 음악).
@MainActor
protocol PausableMusic: AnyObject {
    func suspend()
    func resume()
}

@Observable
@MainActor
final class MusicPreview {
    static let length: Duration = .seconds(15)
    static let fade: Duration = .seconds(1)

    /// 지금 미리 듣는 곡(파일 이름). nil = 조용함.
    private(set) var current: String?

    @ObservationIgnored private let output: PreviewOutput
    @ObservationIgnored private let background: PausableMusic
    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void
    /// 15초 뒤 멈추는 타이머(테스트가 끝날 때까지 기다릴 수 있게 읽기 공개).
    @ObservationIgnored private(set) var timer: Task<Void, Never>?

    init(output: PreviewOutput, background: PausableMusic,
         sleep: @escaping @Sendable (Duration) async throws -> Void) {
        self.output = output
        self.background = background
        self.sleep = sleep
    }

    /// 실제 앱용: AVAudioPlayer + 집중 음악.
    convenience init() {
        self.init(output: PreviewPlayer(), background: FocusMusic.shared,
                  sleep: { try await Task.sleep(for: $0) })
    }

    /// ▶/■ 버튼. 듣고 있는 곡이면 멈추고, 아니면 그 곡으로 바꾼다.
    func toggle(_ track: String) {
        current == track ? stop() : start(track)
    }

    /// 시트 닫힘·구매 등에서 부른다. 조용할 땐 아무것도 안 한다.
    func stop() {
        timer?.cancel()
        timer = nil
        guard current != nil else { return }
        output.stop()
        current = nil
        background.resume()
    }

    private func start(_ track: String) {
        timer?.cancel()
        if current == nil {
            background.suspend()
        } else {
            output.stop()   // 다른 곡: 앞 곡만 끊고 집중 음악은 계속 멈춰 둔다
        }
        guard output.play(track) else {
            current = nil
            background.resume()
            return
        }
        current = track
        timer = Task { [weak self, sleep] in
            do { try await sleep(Self.length - Self.fade) } catch { return }
            guard let self, !Task.isCancelled else { return }
            self.output.fadeOut(over: Double(Self.fade.components.seconds))
            do { try await sleep(Self.fade) } catch { return }
            guard !Task.isCancelled else { return }
            self.stop()
        }
    }
}

/// 실제 소리. 곡 파일(이음매 없는 루프 m4a) 앞부분을 AVAudioPlayer로 튼다.
final class PreviewPlayer: PreviewOutput {
    /// 지금 미리 듣기가 오디오 세션을 쓰는 중인가. 효과음·집중 음악이 세션을 효과음용(.ambient)으로
    /// 돌려 놓지 않게 참고한다(무음 스위치에 미리 듣기가 끊기지 않게).
    private(set) static var isActive = false
    private var player: AVAudioPlayer?

    func play(_ track: String) -> Bool {
        stop()
        guard let url = FocusMusic.fileURL(for: track),
              let player = try? AVAudioPlayer(contentsOf: url) else { return false }
        AppAudioSession.useMusic()   // .playback + .mixWithOthers (CLAUDE.md 소리 규칙)
        player.volume = 0
        player.play()
        player.setVolume(FocusMusic.volume, fadeDuration: 0.3)   // 바로 시작하면 "톡" 소리
        self.player = player
        Self.isActive = true
        return true
    }

    func fadeOut(over seconds: Double) {
        player?.setVolume(0, fadeDuration: seconds)
    }

    func stop() {
        guard let player else { return }
        player.stop()
        self.player = nil
        Self.isActive = false
        // 효과음용 세션으로 돌린다. 집중 음악이 이어서 켜지면 그쪽이 다시 음악용으로 바꾼다.
        if !FocusMusic.shared.isPlaying { AppAudioSession.useAmbient() }
    }
}
