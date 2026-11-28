//
//  DialogueLine.swift
//  Eggtimer
//
//  캐릭터 한마디(Feature 4 · dialoguesystem.md). 화자(알/생명체 성격) × 트리거(맥락)별 풀에서
//  가중 랜덤 + 비반복 + 쿨다운으로 고른다.
//
//  설계 의도(dialoguesystem.md): 앱을 "살아있게" 만든다. 알은 장난스러운 의심꾼으로 Start해
//  집중 시간·연속일이 쌓일수록 의심 → 존중 → 자부심으로 톤이 진화한다. 생명체는 성격별로 말한다.
//  영어·풍자 톤의 라인 본문은 현지화/AI 확장을 대비해 콘텐츠로 분리(카탈로그)한다.
//

import Foundation

/// 말하는 주체.
enum DialogueSpeaker: Equatable, Hashable, Sendable {
    case egg
    case creature(CreaturePersonality)
}

/// 생명체 성격(성격별 대사 풀 구분). 닭은 이미지 변형(표정)이 성격에 대응한다.
enum CreaturePersonality: String, CaseIterable, Sendable {
    case redChicken     // 빨간 토종닭(기본): 건방지고 친구처럼 놀림
    case sleepyChicken  // 졸린 닭: 저에너지
    case nerdChicken    // 똑똑한 닭: 통계/생산성 덕후
    case gymChicken     // 헬창 닭: 동기부여/규율
    case angryChicken   // 화난 닭: 츤데레
    case whiteTiger     // 백호: 차분한 멘토
    case phoenix        // 피닉스: 서사적/신화적
    case slime          // 슬라임: 느긋·말랑
    case dino           // 아기 공룡: 힘차고 에너지
    case blackCat       // 검은 고양이: 신비·쿨·행운
    case goldChick      // 황금 병아리: 귀하고 조용한 자부심
    // 크리스마스 월드 (docs/CREATURES.md §2-3)
    case redNosePenguin   // 빨간코 펭귄: 건방진 길잡이, 생색
    case santaPenguin     // 산타 펭귄: 북극곰 동경, 칭찬을 선물처럼
    case elfPenguin       // 엘프 펭귄: 공방 장인, 꼼꼼함
    case giftBoxPenguin   // 선물상자 펭귄: 수줍음, 함께할수록 마음을 엶
    case snowmanSlime     // 눈사람 슬라임: 느긋 + 녹을까 걱정
    case littleEmber      // 꼬마 불씨: 따뜻한 응원, 눈사람의 앙숙 겸 절친
    case arcticFox        // 북극여우: 장난꾸러기, 딴짓하면 놀림
    case gingerbreadChick // 진저브레드 병아리: 바삭한 자존심
    case snowyOwl         // 눈올빼미: 별 읽는 조용한 현자
    case polarBear        // 북극곰: 말 적은 든든한 대장 = 진짜 산타
    case generic        // 폴백(미매핑 종)
}

/// 앱 이탈 후 복귀까지의 시간 버킷(Interruption 임계값과 동일: 0–30s / 30s–3m / 3–10m / 10m+).
enum ReturnBucket: String, CaseIterable, Equatable, Hashable, Sendable {
    case within30s   // 0–30초
    case upTo3min    // 30초–3분
    case upTo10min   // 3–10분 ("3+ Minutes")
    case over10min   // 10분+

    static func from(awaySeconds: Int) -> ReturnBucket {
        switch awaySeconds {
        case ..<30:  return .within30s
        case ..<180: return .upTo3min
        case ..<600: return .upTo10min
        default:     return .over10min
        }
    }
}

/// 대사를 띄우는 맥락.
enum DialogueTrigger: Equatable, Hashable, Sendable {
    case idle                          // 홈 대기
    case sessionStart                  // 세션 Start
    case focusTick                     // 집중 중 주기(3분)마다 한마디(화자별 풀)
    case focusMilestone(minutes: Int)  // 집중 경과 분(5·10·15·30·45·60)
    case appReturn(ReturnBucket)       // 복귀(이탈 시간 버킷)
    case streak(days: Int)             // 연속일 도달(3·7·30·100)
    case greeting                      // 생명체 등장 인사(부화/컬렉션)
    case breakStart                    // 포모도로 휴식 진입
    case pestered                      // 동료를 연달아 탭("그만 만져", PokeCounter)
}

struct DialogueLine: Identifiable, Equatable, Sendable {
    let id: String
    /// 카탈로그 키 = 영어 원문. 표시 시점 언어로 풀린다(ko/ja/zh-Hans, 없으면 영어).
    let resource: LocalizedStringResource
    var text: String { String(localized: resource) }
    let speaker: DialogueSpeaker
    let trigger: DialogueTrigger
    /// 가중치(높을수록 자주).
    let weight: Int
    /// 같은 줄 재등장 최소 간격(초).
    let cooldown: TimeInterval

    init(id: String, text: LocalizedStringResource, speaker: DialogueSpeaker = .egg,
         trigger: DialogueTrigger, weight: Int = 10, cooldown: TimeInterval = 90) {
        self.id = id
        self.resource = text
        self.speaker = speaker
        self.trigger = trigger
        self.weight = weight
        self.cooldown = cooldown
    }
}
