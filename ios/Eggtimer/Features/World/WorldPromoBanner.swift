//
//  WorldPromoBanner.swift
//  Eggtimer
//
//  홈 알 위 작은 유료 월드 배너("🎄 Christmas World · NEW  >" + x). 구매 화면 가는 길이
//  월드 버튼뿐이라 찾기 어려워서 둔다. 누르면 월드 버튼에서 고른 것과 같은 흐름(`WorldPicker.request`).
//  보일지는 `World.showsHomeBanner`(순수 함수, 시즌 끝나면 숨김).무료 유저 화면을 해치지 않게 카드 톤 캡슐로 작고 조용하게 —
//  카드 위 글자 대비는 AppThemeTests(카드 위 textBody·textSecondary·eggAccent ≥ 4.5)가 모든 테마에서 강제한다.
//

import SwiftUI

struct WorldPromoBanner: View {
    let world: World
    /// 세션(집중·일시정지·휴식)이 없음.
    let sessionIdle: Bool
    /// 부화 연출(버스트·섬광) 중.
    let hatching: Bool
    let open: () -> Void

    @Environment(ProAccess.self) private var pro
    @Environment(\.appTheme) private var theme
    /// x로 닫았는지(팩마다 따로 영속).
    @AppStorage private var dismissed: Bool

    init(world: World, sessionIdle: Bool, hatching: Bool, open: @escaping () -> Void) {
        self.world = world
        self.sessionIdle = sessionIdle
        self.hatching = hatching
        self.open = open
        _dismissed = AppStorage(wrappedValue: false, world.homeBannerDismissedKey)
    }

    var body: some View {
        if let title = world.homeBanner,
           world.showsHomeBanner(owned: pro.owns(world), dismissed: dismissed,
                                 sessionIdle: sessionIdle, hatching: hatching, now: .now) {
            HStack(spacing: 0) {
                Button(action: open) {
                    HStack(spacing: 6) {
                        Text(title)
                            .foregroundStyle(AppColor.textBody)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppColor.eggAccent)
                    }
                    .padding(.leading, AppSpacing.elementTight)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // VoiceOver 이름은 SF Symbol 기본값("닫기")을 쓴다 — 새 문장 없이.
                Button { dismissed = true } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppColor.textSecondary)
                        .padding(.horizontal, AppSpacing.elementTight)
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .font(AppFont.cardTitle)
            .background(theme.cardBackground)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(theme.cardBorder, lineWidth: AppSpacing.borderWidth))
            .padding(.top, AppSpacing.elementTight)
        }
    }
}
