//
//  World.swift
//  Eggtimer
//
//  월드(팩) = 캐릭터 목록 + 등급 확률 + 추첨 규칙 + 판매 상품의 단일 출처. 기획: docs/CREATURES.md.
//  다음 팩은 case 하나와 아래 숫자만 채우면 된다 — 팩 이름으로 분기하는 코드를 화면에 쓰지 말 것.
//  선택한 월드는 UserDefaults(`selectedWorld`)에만 저장한다 → SwiftData 스키마 변경 없음.
//

import Foundation

enum World: String, CaseIterable, Identifiable, Sendable {
    case classic      // 기본 7종(무료)
    case christmas    // 크리스마스 10종(유료, 평생 소장)

    /// 선택한 월드 저장 키(@AppStorage / UserDefaults 공용).
    static let storageKey = "selectedWorld"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .classic:   return String(localized: "Classic")
        case .christmas: return String(localized: "Christmas")
        }
    }

    /// 이 월드에서 부화하는 종. `CreatureSpecies` 선언 순서(= 등급 오름차순)를 따른다.
    var species: [CreatureSpecies] { CreatureSpecies.allCases.filter { $0.world == self } }

    /// 도감 칸(종 × 이미지 변형).
    var forms: [CreatureForm] {
        species.flatMap { sp in sp.imageVariants.map { CreatureForm(species: sp, imageName: $0) } }
    }

    /// 등급 확률(%). 월드마다 합 100.
    func tierWeight(_ rarity: Rarity) -> Int {
        switch self {
        case .classic:
            return rarity.tierWeight
        case .christmas:
            switch rarity {
            case .common:    return 48
            case .uncommon:  return 30
            case .rare:      return 16
            case .legendary: return 6
            }
        }
    }

    /// 아직 못 모은 칸이 남아 있는 동안, 같은 칸이 나올 수 있는 최대 횟수. nil = 제한 없음.
    var repeatCap: Int? {
        switch self {
        case .classic:   return nil   // 기존 규칙 그대로(로드맵 K=5는 1.1 별도 작업)
        case .christmas: return 3
        }
    }

    /// 여러 번 굴린 결과 중 아직 없는 칸을 등급보다 먼저 고른다(흔함이 귀해지는 역전 방지).
    var prefersUndiscovered: Bool {
        switch self {
        case .classic:   return false
        case .christmas: return true
        }
    }

    /// 앱 안 결제 상품 ID(비소모성). nil = 무료. **App Store Connect에 같은 ID로 등록해야 한다.**
    var productID: String? {
        switch self {
        case .classic:   return nil
        case .christmas: return "com.paulsin.hatchly.world.christmas"
        }
    }

    /// 구매 화면 "특가" 배지가 사라지는 날(양력, 그날 0시, 기기 현지 시각). nil = 배지 없음.
    /// App Store Connect 가격 일정(2027-01-02부터 정가로 오름)과 같은 날이어야 "특가"가 사실이 된다.
    /// shortcut: 연도가 고정이라 다음 시즌엔 날짜를 새로 넣어야 한다.
    private var saleEnds: DateComponents? {
        switch self {
        case .classic:   return nil
        case .christmas: return DateComponents(year: 2027, month: 1, day: 2)
        }
    }

    /// `saleEnds`는 양력이다. 기기 달력이 일본력·불교력 등이면 "2027년"이 다른 해가 되므로
    /// 날짜 계산은 양력으로 하고 시간대만 기기 것을 쓴다.
    private static func gregorian(in device: Calendar) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = device.timeZone
        return calendar
    }

    /// 지금 특가 배지를 보여야 하는가. `calendar`는 기기 달력(시간대만 쓴다).
    func showsSaleBadge(now: Date, calendar: Calendar = .current) -> Bool {
        let calendar = Self.gregorian(in: calendar)
        guard let ends = saleEnds, let end = calendar.date(from: ends) else { return false }
        return now < end
    }

    /// 배지에 적는 마지막 날(사라지는 날의 전날). `calendar`는 기기 달력(시간대만 쓴다).
    func saleLastDay(calendar: Calendar = .current) -> Date? {
        let calendar = Self.gregorian(in: calendar)
        guard let ends = saleEnds, let end = calendar.date(from: ends) else { return nil }
        return calendar.date(byAdding: .day, value: -1, to: end)
    }

    /// 상점 탭에 파는 팩(상품 ID가 있는 월드).
    static var forSale: [World] { allCases.filter { $0.productID != nil } }

    /// 홈 알 위 작은 배너 문구. nil = 배너 없음(무료 월드).
    var homeBanner: LocalizedStringResource? {
        switch self {
        case .classic:   return nil
        case .christmas: return "🎄 Christmas World · NEW"
        }
    }

    /// 배너를 x로 닫았는지 저장 키(팩마다 따로 — 다음 팩 배너는 다시 뜬다).
    var homeBannerDismissedKey: String { "home.bannerDismissed.\(rawValue)" }

    /// 홈 배너가 사라지는 날(양력, 그날 0시, 기기 현지 시각). 상점 탭 카드는 계속 판다. nil = 기한 없음.
    /// shortcut: 연도가 고정이라 다음 시즌엔 날짜를 새로 넣어야 한다.
    private var homeBannerEnds: DateComponents? {
        switch self {
        case .classic:   return nil
        case .christmas: return DateComponents(year: 2027, month: 2, day: 1)
        }
    }

    /// 홈 배너를 보일지: 시즌 중이고 · 안 샀고 · 닫지 않았고 · 세션(집중·일시정지·휴식)이 없고 · 부화 연출 중이 아닐 때.
    /// `calendar`는 기기 달력(시간대만 쓴다).
    func showsHomeBanner(owned: Bool, dismissed: Bool, sessionIdle: Bool, hatching: Bool,
                         now: Date, calendar: Calendar = .current) -> Bool {
        guard homeBanner != nil, !owned, !dismissed, sessionIdle, !hatching else { return false }
        guard let ends = homeBannerEnds else { return true }
        guard let end = Self.gregorian(in: calendar).date(from: ends) else { return false }
        return now < end
    }

    /// 이 월드에서 고를 수 있는 배경. `AppTheme` 선언 순서를 따른다.
    var themes: [AppTheme] { AppTheme.allCases.filter { $0.world == self } }

    /// 이 월드를 처음 고르면 나오는 배경.
    var defaultTheme: AppTheme {
        switch self {
        case .classic:   return AppTheme.defaultTheme
        case .christmas: return .christmasEve
        }
    }

    /// 홈 배경에 눈이 내리는지(SnowfallView).
    var hasSnowfall: Bool {
        switch self {
        case .classic:   return false
        case .christmas: return true
        }
    }

    /// 이 월드에서 고를 수 있는 집중 음악(순서 = 메뉴 순서). 첫 곡이 기본값 — 예전부터 있던 곡이라
    /// 업데이트해도 듣던 곡이 그대로다. 파일은 Resources/Sounds/*.m4a(scripts/make_sounds.py가 만든다).
    var focusMusicTracks: [FocusMusicTrack] {
        switch self {
        case .classic:
            return [
                .init(file: "music_focus_loop", title: String(localized: "Lo-fi Beat")),
                .init(file: "music_grass_wind_a", title: String(localized: "Meadow Breeze 1")),
                .init(file: "music_grass_wind_b", title: String(localized: "Meadow Breeze 2")),
                .init(file: "music_ocean_waves_a", title: String(localized: "Ocean Waves 1")),
                .init(file: "music_ocean_waves_b", title: String(localized: "Ocean Waves 2")),
                .init(file: "music_rain_a", title: String(localized: "Rainy Day 1")),
                .init(file: "music_rain_b", title: String(localized: "Rainy Day 2")),
            ]
        case .christmas:
            return [
                .init(file: "music_focus_loop_christmas", title: String(localized: "Music Box")),
                .init(file: "music_fireplace_a", title: String(localized: "Fireplace 1")),
                .init(file: "music_fireplace_b", title: String(localized: "Fireplace 2")),
                .init(file: "music_snowy_wind_a", title: String(localized: "Snowy Woods 1")),
                .init(file: "music_snowy_wind_b", title: String(localized: "Snowy Woods 2")),
                .init(file: "music_sleigh_bells_a", title: String(localized: "Sleigh Bells 1")),
                .init(file: "music_sleigh_bells_b", title: String(localized: "Sleigh Bells 2")),
            ]
        }
    }

    /// 저장해 둔 선택(파일 이름)을 이 월드의 곡으로 푼다. 없거나·다른 월드 곡이거나·없어진 곡이면 첫 곡.
    func focusMusicTrack(selected: String?) -> FocusMusicTrack {
        focusMusicTracks.first { $0.file == selected } ?? focusMusicTracks[0]
    }

    /// 부화 그릇의 진행 6단계 이미지(EggState.visualStages). 기본 = 알 금 가기, 크리스마스 = 선물상자 뚜껑 열기.
    var vesselStageAssets: [String] {
        switch self {
        case .classic:
            return ["fullegg", "firstcrack_egg", "secondcrack_egg",
                    "thirdcrack_egg", "fourthcrack_egg", "abouttocrack_egg"]
        case .christmas:
            return (1...6).map { "giftbox_stage\($0)" }
        }
    }

    /// 부화 순간 연출. nil = 알 폭발 영상(HatchBurstView 기본 경로).
    /// 크리스마스: 6단계 상자 유지 → 충전 2 → 뚜껑 펑(1.28초 = HatchReveal.impact) → 조각 날림 → 사라짐.
    var hatchBurst: HatchBurstFrames? {
        switch self {
        case .classic:
            return nil
        case .christmas:
            let durations = [0.30, 0.55, 0.43, 0.13, 0.22, 0.20, 0.20]
            return HatchBurstFrames(
                frames: durations.enumerated().map { .init(name: "giftbox_burst_\($0.offset + 1)", duration: $0.element) },
                impactFrame: 3)
        }
    }

    /// 화면에 띄울 그릇 이미지. 이 월드 그림이 번들에 없으면 기본 월드의 알로 대신한다.
    func vesselAsset(stage: Int, exists: (String) -> Bool) -> String {
        let i = min(max(stage, 0), EggState.visualStages - 1)
        let name = vesselStageAssets[i]
        return exists(name) ? name : World.classic.vesselStageAssets[i]
    }

    /// 천장이 있으면 운이 가장 나빠도 이 횟수 안에 도감이 완성된다: 천장 × (칸 − 1) + 1.
    var guaranteedCompletionHatches: Int? {
        repeatCap.map { $0 * (forms.count - 1) + 1 }
    }

    /// 뽑기 1번일 때 해당 등급 칸 하나가 나올 확률(%). 등급 안 비중이 같을 때의 확률 안내용.
    func singleDrawRate(of rarity: Rarity) -> Double {
        let inTier = forms.filter { $0.rarity == rarity }.count
        return inTier == 0 ? 0 : Double(tierWeight(rarity)) / Double(inTier)
    }

    /// 저장된 선택값 → 실제로 쓸 월드. 모르는 값이거나 소유하지 않았으면(환불 등) 기본 월드.
    static func resolved(_ raw: String, owns: (World) -> Bool) -> World {
        guard let world = World(rawValue: raw), owns(world) else { return .classic }
        return world
    }

    /// 이번 부화에 나올 수 있는 칸. 도감 미완성이면 천장에 닿은 칸을 뺀다(천장 ≥ 1이라 미보유 칸은 항상 남는다).
    func drawableForms(counts: [String: Int]) -> [CreatureForm] {
        let all = forms
        guard let cap = repeatCap,
              all.contains(where: { counts[$0.imageName, default: 0] == 0 }) else { return all }
        return all.filter { counts[$0.imageName, default: 0] < cap }
    }
}

/// 집중 음악 한 곡: 파일 이름(Resources/Sounds/<file>.m4a) + 메뉴에 보이는 짧은 이름.
struct FocusMusicTrack: Identifiable, Equatable, Sendable {
    let file: String
    let title: String
    var id: String { file }
}
