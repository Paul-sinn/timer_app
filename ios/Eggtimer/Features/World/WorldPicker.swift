//
//  WorldPicker.swift
//  Eggtimer
//
//  홈 상단 월드 드롭다운. 고른 월드의 캐릭터만 부화한다(docs/CREATURES.md).
//  - 잠긴(미구매) 월드 → 구매 화면(확률표 포함)
//  - 키우던 알 진행·동료가 있으면 → 경고 후 리셋(도감·통계는 유지). 없으면 바로 전환.
//  알림·시트 수식어는 이 뷰에 붙인다(HomeView.body 수식어 사슬은 타입체커 한계 — CLAUDE.md 2026-10-23).
//

import SwiftUI

struct WorldPicker: View {
    /// 지금 월드(소유 확인을 거친 값).
    @Binding var selection: World
    /// 바꾸면 사라지는 진행(동료·진행 중 세션)이 있는지.
    let switchResets: Bool
    /// 지금은 못 바꾼다(받을 부화·진화가 대기 중이거나 부화 연출 중). 리셋하면 받을 캐릭터가 사라진다.
    let locked: Bool
    /// 진행 리셋(홈의 "새 알 받기"와 같은 동작).
    let reset: () -> Void
    /// 메뉴 밖(홈 배너·상점 탭)에서 이 월드로 가자고 한 요청. 메뉴에서 고른 것과 같은 흐름을 탄다
    /// (안 샀으면 구매 화면 → 산 뒤 전환, 샀으면 경고 후 전환). 받으면 nil로 비운다.
    @Binding var request: World?

    @Environment(ProAccess.self) private var pro
    @Environment(\.appTheme) private var theme
    /// 경고를 띄운 전환 대상.
    @State private var pendingSwitch: World?
    /// 구매 화면 대상.
    @State private var shopWorld: World?
    /// 구매 화면에서 방금 산 월드. 시트가 완전히 닫힌 뒤 전환을 이어간다(닫히는 중엔 경고를 못 띄운다).
    @State private var justUnlocked: World?

    var body: some View {
        Menu {
            // Picker라 지금 월드에 시스템 체크 표시가 붙고 VoiceOver도 "선택됨"으로 읽는다(아이콘만으론 안 읽힘).
            // 고르면 바로 바꾸지 않고 choose()를 거친다: 안 산 월드는 선택 그대로 두고 구매 화면.
            Picker(selection: Binding(get: { selection }, set: { choose($0) })) {
                ForEach(World.allCases) { world in
                    if pro.owns(world) {
                        Text(world.name).tag(world)
                    } else {
                        Label(world.name, systemImage: "lock.fill").tag(world)
                    }
                }
            } label: {
                Text("World: \(selection.name)")
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 4) {
                Text(selection.name)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            // 카드 톤 캡슐(다크 고정) — 옆 "New egg" 버튼과 같은 모양.
            .foregroundStyle(AppColor.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(theme.cardBackground)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
        }
        .disabled(locked)
        .accessibilityLabel(Text("World: \(selection.name)"))
        .alert(Text("Switch to \(pendingSwitch?.name ?? "") World?"),
               isPresented: Binding(get: { pendingSwitch != nil }, set: { if !$0 { pendingSwitch = nil } })) {
            Button("Switch", role: .destructive) {
                if let target = pendingSwitch {
                    reset()
                    selection = target
                }
                pendingSwitch = nil
            }
            Button("Cancel", role: .cancel) { pendingSwitch = nil }
        } message: {
            Text("Your current egg and friend will reset. Your collection and stats stay.")
        }
        .sheet(item: $shopWorld, onDismiss: {
            if let world = justUnlocked {
                justUnlocked = nil
                choose(world)
            }
        }) { world in
            WorldPackSheet(world: world) { justUnlocked = world }
        }
        // 나타날 때도 돈다: 상점 탭에서 산 뒤 홈 탭이 처음 열리는 경우(홈이 아직 안 만들어졌을 때).
        .task(id: request) {
            guard let target = request else { return }
            request = nil
            choose(target)
        }
    }

    private func choose(_ world: World) {
        guard world != selection, !locked else { return }
        guard pro.owns(world) else { shopWorld = world; return }
        if switchResets { pendingSwitch = world } else { selection = world }
    }
}
