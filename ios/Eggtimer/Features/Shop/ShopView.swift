//
//  ShopView.swift
//  Eggtimer
//
//  상점 탭 = 유료 월드 팩 목록(`World.forSale`). 구매 화면 가는 길이 홈 월드 버튼뿐이라 찾기 어려워서 둔다.
//  카드·가격 버튼을 누르면 **기존 `WorldPackSheet`를 그대로** 띄운다 — 구매·복원·확률 로직을 여기 복제하지 않는다.
//  산 뒤 월드 전환은 홈 월드 버튼과 같은 흐름: 시트가 닫히면 `onUnlocked`로 루트에 넘기고, 루트가 홈 탭의
//  `WorldPicker.request`로 보낸다(동료·세션이 있으면 경고 후 리셋).
//

import SwiftUI
import StoreKit

struct ShopView: View {
    /// 구매(또는 복원)로 팩을 갖게 된 뒤, 구매 화면이 완전히 닫혔을 때.
    var onUnlocked: (World) -> Void = { _ in }

    @Environment(\.appTheme) private var theme
    @Environment(ProAccess.self) private var pro
    /// 구매 화면 대상.
    @State private var shopWorld: World?
    /// 구매 화면에서 방금 산 월드. 시트가 닫힌 뒤 넘긴다(닫히는 중엔 다음 화면이 경고를 못 띄운다).
    @State private var justUnlocked: World?
    @State private var restoring = false
    @State private var restoreStatus = ""

    var body: some View {
        ZStack {
            ThemedBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.section) {
                    Text("Shop")
                        .font(AppFont.pageTitle)
                        .foregroundStyle(theme.onPagePrimary)
                    ForEach(World.forSale) { world in
                        WorldShopCard(world: world) { shopWorld = world }
                    }
                    comingSoonCard
                    restoreButton
                }
                .padding(.horizontal, AppSpacing.section)
                .padding(.top, AppSpacing.elementTight)
                .padding(.bottom, AppSpacing.section)
                .readableWidth()
            }
        }
        .sheet(item: $shopWorld, onDismiss: {
            if let world = justUnlocked {
                justUnlocked = nil
                onUnlocked(world)
            }
        }) { world in
            WorldPackSheet(world: world) { justUnlocked = world }
        }
    }

    /// 다음 팩 자리 한 칸.
    private var comingSoonCard: some View {
        AppCard {
            HStack(spacing: AppSpacing.elementTight) {
                Image(systemName: "gift")
                    .foregroundStyle(AppColor.textSecondary)
                    .accessibilityHidden(true)
                Text("Coming soon")
                    .font(AppFont.body)
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
    }

    /// 설정 화면 "Restore purchases"와 같은 복원(`ProAccess.restore`)·같은 결과 문구.
    private var restoreButton: some View {
        VStack(spacing: 6) {
            Button("Restore purchases") { Task { await restore() } }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.onPageSecondary)
                .disabled(restoring)
            if !restoreStatus.isEmpty {
                Text(restoreStatus)
                    .font(.footnote)
                    .foregroundStyle(theme.onPageSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func restore() async {
        restoring = true
        defer { restoring = false }
        restoreStatus = String(localized: "Restoring…")
        switch await pro.restore() {
        case .restored:         restoreStatus = String(localized: "Restored")
        case .nothingToRestore: restoreStatus = String(localized: "Nothing to restore")
        case .failed:           restoreStatus = String(localized: "Not available right now. Try again later.")
        case .cancelled:        restoreStatus = ""
        }
    }
}

/// 팩 한 장: 대표 배경(구매 화면 맵 미리보기와 같은 크롭) + 이름 + 구성 + 특가 배지 + 가격 버튼.
private struct WorldShopCard: View {
    let world: World
    let open: () -> Void

    @Environment(ProAccess.self) private var pro
    @State private var product: Product?
    @State private var loading = true

    private static let thumbnailWidth: CGFloat = 104

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.element) {
                Button(action: open) {
                    HStack(alignment: .top, spacing: AppSpacing.element) {
                        ThemeThumbnail(theme: world.defaultTheme)
                            .frame(width: Self.thumbnailWidth)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(world.name) World")
                                .font(AppFont.screenTitle)
                                .foregroundStyle(AppColor.textPrimary)
                            Text("\(world.forms.count) new friends · yours forever")
                                .font(AppFont.body)
                                .foregroundStyle(AppColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if !pro.owns(world), world.showsSaleBadge(now: .now), let lastDay = world.saleLastDay() {
                                WorldSaleBadge(lastDay: lastDay)
                                    .padding(.top, 6)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                priceRow
            }
        }
        .task {
            product = await pro.product(for: world)
            loading = false
        }
    }

    /// 산 팩 = "Unlocked". 안 산 팩 = 가격 버튼(누르면 구매 화면 — 결제는 거기서).
    @ViewBuilder
    private var priceRow: some View {
        if pro.owns(world) {
            Label("Unlocked", systemImage: "checkmark.seal.fill")
                .font(AppFont.body.weight(.semibold))
                .foregroundStyle(AppColor.success)
                .frame(maxWidth: .infinity)
        } else if let product {
            PrimaryButton("Unlock · \(product.displayPrice)", action: open)
        } else if loading {
            Text("Loading price…")
                .font(AppFont.body)
                .foregroundStyle(AppColor.textSecondary)
                .frame(maxWidth: .infinity)
        } else {
            PrimaryButton("See what's inside", action: open)   // 가격을 못 받아도 구성은 볼 수 있게
        }
    }
}

#Preview {
    ShopView()
        .environment(ProAccess())
}
