//
//  RarityGlow.swift
//  Eggtimer
//
//  캐릭터 뒤 등급색 빛. 홈의 부화 캐릭터 글로우(HomeView `HatchedCenter`, 1.1)와 같은 공식
//  (등급색 28% → 투명, 반지름 = 크기의 55%)을 작은 자리용으로 뺐다.
//

import SwiftUI

struct RarityGlow: View {
    let rarity: Rarity
    let size: CGFloat
    @Environment(\.appTheme) private var theme

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [rarity.color.opacity(0.28), .clear],
                                 center: .center, startRadius: 2, endRadius: size * 0.55))
            .frame(width: size * 1.3, height: size * 1.3)
            .blendMode(theme.glowBlendMode)
            .accessibilityHidden(true)
    }
}
