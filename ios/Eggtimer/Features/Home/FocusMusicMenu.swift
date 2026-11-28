//
//  FocusMusicMenu.swift
//  Eggtimer
//
//  홈 헤더의 음악 버튼(설정 기어 옆). 누르면 드롭다운:
//    음악 끄기 + 이 월드의 곡들(고르면 그 곡으로 켜짐) / Speed 100·90·80%.
//  켜고 끄기는 AppSettings.focusMusicKey 하나가 단일 출처이고, 실제 재생은 FocusMusicDriver가 한다.
//  고른 곡 키가 월드마다 다르므로 부르는 쪽에서 `.id(world)`로 새로 만든다.
//

import SwiftUI

struct FocusMusicMenu: View {
    private let world: World
    @AppStorage(AppSettings.focusMusicKey) private var enabled = AppSettings.focusMusicDefault
    @AppStorage(AppSettings.focusMusicTempoKey) private var tempo = AppSettings.focusMusicTempoDefault
    /// 이 월드에서 고른 곡(파일 이름). 빈 값·모르는 곡이면 첫 곡.
    @AppStorage private var selected: String
    @Environment(\.appTheme) private var theme

    init(world: World) {
        self.world = world
        _selected = AppStorage(wrappedValue: "", AppSettings.focusMusicTrackKey(for: world))
    }

    private var current: FocusMusicTrack { world.focusMusicTrack(selected: selected) }

    /// "" = 음악 끔. 곡을 고르면 그 곡으로 바꾸고 켠다.
    private var choice: Binding<String> {
        Binding(get: { enabled ? current.file : "" },
                set: { file in
                    if file.isEmpty {
                        enabled = false
                    } else {
                        selected = file
                        enabled = true
                    }
                })
    }

    private var speed: Binding<Double> {
        Binding(get: { AppSettings.clampedFocusMusicTempo(tempo) }, set: { tempo = $0 })
    }

    var body: some View {
        Menu {
            Picker(selection: choice) {
                Text("Music off").tag("")
                ForEach(world.focusMusicTracks) { track in
                    Text(track.title).tag(track.file)
                }
            } label: {
                Text("Focus music")
            }
            .pickerStyle(.inline)
            .labelsHidden()

            Section("Speed") {
                Picker(selection: speed) {
                    ForEach(AppSettings.focusMusicTempos, id: \.self) { rate in
                        Text(rate, format: .percent.precision(.fractionLength(0))).tag(rate)
                    }
                } label: {
                    Text("Speed")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        } label: {
            Image(systemName: "music.note")
                .font(.title3)
                .foregroundStyle(enabled ? theme.onPageAccent : theme.onPageSecondary)
        }
        .accessibilityLabel(Text("Focus music"))
        .accessibilityValue(enabled ? Text(current.title) : Text("Music off"))
    }
}
