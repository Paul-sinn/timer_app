//
//  WorldPackSheet.swift
//  Eggtimer
//
//  유료 월드(팩) 구매 화면 = App Store 심사용 IAP 스크린샷. 구매 **전에** 무엇이 들어 있는지 보여준다:
//  배경 2장 · 선물상자 알 · 친구 실루엣(등급만 공개) · 집중 음악 15초 미리 듣기 · 확률표(App Review 3.1.1:
//  무작위 아이템은 구매 전 확률 공개). 숫자는 전부 `World`에서 파생 — 화면에 하드코딩하지 않는다.
//  가격은 StoreKit 상품에서 받는다(상품을 못 받으면 구매 버튼 비활성). 이미 산 사람에겐 그림·이름을 공개한다.
//

import SwiftUI
import StoreKit

struct WorldPackSheet: View {
    let world: World
    /// 구매(또는 복원)로 이 월드를 갖게 됐을 때. 호출부가 월드 전환을 이어서 처리한다.
    var onUnlocked: () -> Void = {}

    @Environment(ProAccess.self) private var pro
    @Environment(\.dismiss) private var dismiss
    @State private var product: Product?
    @State private var loading = true
    @State private var busy = false
    @State private var message: String?
    @State private var preview = MusicPreview()

    private var owned: Bool { pro.owns(world) }

    var body: some View {
        ZStack {
            // 구매 시트는 테마와 무관하게 다크 고정(등급색이 밝은 배경에선 안 읽힌다 — 도감 상세 시트와 같은 규칙).
            AppColor.pageBackground.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.section) {
                    mapPreview
                    titleBlock
                    if world == .christmas { giftBoxRow }   // 문구가 선물상자 전용
                    lineup
                    musicCard
                    oddsCard
                    actions
                }
                .padding(AppSpacing.section)
                .readableWidth()
            }
        }
        .presentationDetents([.large])
        .presentationSizing(.form)
        .preferredColorScheme(.dark)
        .environment(\.appTheme, .nest)
        .task { await loadProduct() }
        .onDisappear { preview.stop() }
    }

    // MARK: - 배경 미리보기

    /// 이 월드 전용 배경. 세로 그림을 위쪽 기준 3:4로 잘라(바닥만 잘림) 벽난로·달·산타 썰매가 보이게.
    private var mapPreview: some View {
        HStack(spacing: AppSpacing.elementTight) {
            ForEach(world.themes) { theme in
                VStack(spacing: 6) {
                    ThemeThumbnail(theme: theme)
                    Text(theme.displayName)
                        .font(AppFont.cardTitle)
                        .foregroundStyle(AppColor.textBody)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: - 제목

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(world.name) World")
                .font(AppFont.screenTitle)
                .foregroundStyle(AppColor.textPrimary)
            Text("\(world.forms.count) new friends · yours forever")
                .font(AppFont.body)
                .foregroundStyle(AppColor.textSecondary)
        }
    }

    // MARK: - 선물상자 알

    private var giftBoxRow: some View {
        HStack(spacing: AppSpacing.elementTight) {
            if let vessel = world.vesselStageAssets.first {
                Image(vessel)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .accessibilityHidden(true)
            }
            Text("Hatches from gift boxes")
                .font(AppFont.body)
                .foregroundStyle(AppColor.textBody)
        }
    }

    // MARK: - 캐릭터 미리보기 (등급 오름차순)

    private static let cellSize: CGFloat = 72

    /// 안 산 사람: 실루엣 + 등급 빛(등급은 확률표와 같은 공개 정보). 산 사람: 그림 + 이름.
    /// 구매 직후 같은 화면에서 실루엣 → 공개로 짧게 페이드.
    private var lineup: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: AppSpacing.elementTight)],
                  spacing: AppSpacing.elementTight) {
            ForEach(world.forms) { form in
                Group {
                    if owned { revealed(form) } else { hidden(form) }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.6), value: owned)
    }

    private func revealed(_ form: CreatureForm) -> some View {
        VStack(spacing: 4) {
            CreatureImage(imageName: form.imageName, rarity: form.rarity, size: Self.cellSize, trimsTransparentEdges: true)
            Text(form.name)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppColor.textBody)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
    }

    private func hidden(_ form: CreatureForm) -> some View {
        VStack(spacing: 4) {
            ZStack {
                RarityGlow(rarity: form.rarity, size: Self.cellSize)
                // 투명 여백을 잘라 몸이 칸의 80%를 채우게(캔버스째 넣으면 1/3 남짓으로 작아진다).
                AlphaTrim.image(CreatureArt.animatedAssetName(base: form.imageName, stage: 0, frame: .idle) ?? form.imageName)
                    .interpolation(.none)
                    .resizable()
                    .renderingMode(.template)   // 알파는 그대로, 색만 검정
                    .scaledToFit()
                    .foregroundStyle(AppColor.silhouette)
                    .padding(Self.cellSize * 0.1)
            }
            .frame(width: Self.cellSize, height: Self.cellSize)
            Text(verbatim: "???")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppColor.textSecondary)
            Text(form.rarity.label)
                .font(.caption2)
                .foregroundStyle(form.rarity.color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(String(localized: "Undiscovered creature")), \(form.rarity.label)"))
    }

    // MARK: - 집중 음악 미리 듣기

    /// 곡마다 ▶/■. 15초만, 한 번에 한 곡(`MusicPreview`). 시트 닫힘·구매·다른 곡에서 바로 멈춘다.
    private var musicCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.elementTight) {
                Text("Focus music")
                    .font(AppFont.cardTitle)
                    .foregroundStyle(AppColor.textPrimary)
                ForEach(world.focusMusicTracks) { track in
                    let playing = preview.current == track.file
                    Button { preview.toggle(track.file) } label: {
                        HStack(spacing: AppSpacing.elementTight) {
                            Image(systemName: playing ? "stop.fill" : "play.fill")
                                .foregroundStyle(playing ? AppColor.eggAccent : AppColor.textSecondary)
                                .frame(width: 20)
                            Text(track.title)
                                .foregroundStyle(AppColor.textBody)
                            Spacer(minLength: 0)
                        }
                        .font(AppFont.body)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 확률표 (3.1.1)

    private var oddsCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.elementTight) {
                Text("Hatch odds")
                    .font(AppFont.cardTitle)
                    .foregroundStyle(AppColor.textPrimary)
                ForEach(Rarity.allCases) { rarity in
                    let count = world.forms.filter { $0.rarity == rarity }.count
                    if count > 0 {
                        HStack {
                            Text(rarity.label)
                                .foregroundStyle(rarity.color)
                            Text("· \(count)")
                                .foregroundStyle(AppColor.textSecondary)
                            Spacer()
                            Text("\(world.tierWeight(rarity))%")
                                .foregroundStyle(AppColor.textPrimary)
                                .monospacedDigit()
                            Text("(\(Self.percent(world.singleDrawRate(of: rarity))) each)")
                                .foregroundStyle(AppColor.textSecondary)
                                .monospacedDigit()
                        }
                        .font(AppFont.body)
                    }
                }
                Divider().overlay(AppColor.border)
                VStack(alignment: .leading, spacing: 6) {
                    rule("Odds above are for one 25-minute focus. Longer focus rolls up to 4 times and gives you a friend you don't have yet first.")
                    if let cap = world.repeatCap {
                        rule("Until your collection is complete, the same friend appears at most \(cap) times.")
                    }
                    if let guarantee = world.guaranteedCompletionHatches {
                        rule("You'll collect all \(world.forms.count) within \(guarantee) hatches at most.")
                    }
                }
            }
        }
    }

    private func rule(_ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("•").foregroundStyle(AppColor.eggAccent)
            Text(text)
                .font(.footnote)
                .foregroundStyle(AppColor.textBody)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 12 → "12%", 8.5 → "8.5%".
    static func percent(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1))) + "%"
    }

    // MARK: - 구매 / 복원

    private var actions: some View {
        VStack(spacing: AppSpacing.elementTight) {
            if pro.owns(world) {
                Label("Unlocked", systemImage: "checkmark.seal.fill")
                    .font(AppFont.body.weight(.semibold))
                    .foregroundStyle(AppColor.success)
                    .frame(maxWidth: .infinity)
            } else if let product {
                if world.showsSaleBadge(now: .now), let lastDay = world.saleLastDay() {
                    WorldSaleBadge(lastDay: lastDay)
                        .frame(maxWidth: .infinity)
                }
                PrimaryButton("Unlock · \(product.displayPrice)") { Task { await buy() } }
                    .disabled(busy)
            } else {
                Text(loading ? "Loading price…" : "Not available right now. Try again later.")
                    .font(AppFont.body)
                    .foregroundStyle(AppColor.textSecondary)
                    .frame(maxWidth: .infinity)
            }
            Button("Restore purchases") { Task { await restore() } }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppColor.textSecondary)
                .disabled(busy)
            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(AppColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    /// 산 직후: 실루엣이 그림으로 바뀌는 걸 잠깐 보여 준 뒤 닫는다. `onUnlocked`를 먼저 불러야
    /// 그사이 유저가 시트를 내려도 호출부(월드 전환)가 놓치지 않는다.
    private func finishUnlock() async {
        onUnlocked()
        try? await Task.sleep(for: .seconds(1.2))
        dismiss()
    }

    private func loadProduct() async {
        product = await pro.product(for: world)
        loading = false
    }

    private func buy() async {
        preview.stop()
        busy = true
        defer { busy = false }
        do {
            switch try await pro.purchase(world) {
            case .purchased:
                await finishUnlock()
            case .pending:
                message = String(localized: "Waiting for approval. It unlocks automatically once approved.")
            case .cancelled:
                break
            }
        } catch {
            message = String(localized: "Purchase failed. Please try again.")
        }
    }

    private func restore() async {
        preview.stop()   // 애플 계정 창이 뜰 수 있다
        busy = true
        defer { busy = false }
        let outcome = await pro.restore()
        if pro.owns(world) {
            await finishUnlock()
            return
        }
        switch outcome {
        case .restored, .nothingToRestore: message = String(localized: "No previous purchase found for this Apple ID.")
        case .failed:                      message = String(localized: "Not available right now. Try again later.")
        case .cancelled:                   message = nil
        }
    }
}

/// 배경 그림 썸네일. 세로 그림을 위쪽 기준 3:4로 잘라(바닥만 잘림) 벽난로·달·산타 썰매가 보이게.
/// 구매 화면 맵 미리보기와 상점 카드가 같은 크롭을 쓴다.
struct ThemeThumbnail: View {
    let theme: AppTheme

    var body: some View {
        Color.clear
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay(alignment: .top) {
                if let name = theme.backgroundImage {
                    Image(name)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFill()
                } else {
                    theme.pageBackground
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius))
            .overlay(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius)
                .stroke(AppColor.border, lineWidth: AppSpacing.borderWidth))
    }
}

/// 크리스마스 특가(1/1까지. ASC 가격 일정으로 2027-01-02부터 정가). 가격 숫자·취소선 정가는 쓰지 않는다(판 적 없는 정가 = 허위 할인).
/// 보일지는 호출부가 `World.showsSaleBadge`로 판정한다(구매 화면·상점 같은 함수).
struct WorldSaleBadge: View {
    let lastDay: Date

    var body: some View {
        Text("🎄 Christmas price · until \(lastDay.formatted(.dateTime.month(.abbreviated).day()))")
            .font(AppFont.cardTitle)
            .foregroundStyle(AppColor.legendary)
            .padding(.horizontal, AppSpacing.elementTight)
            .padding(.vertical, 6)
            .background(Capsule().fill(AppColor.legendary.opacity(0.14)))
            .overlay(Capsule().stroke(AppColor.legendary.opacity(0.45), lineWidth: AppSpacing.borderWidth))
    }
}

#Preview {
    Color.black.sheet(isPresented: .constant(true)) {
        WorldPackSheet(world: .christmas)
            .environment(ProAccess())
    }
}
