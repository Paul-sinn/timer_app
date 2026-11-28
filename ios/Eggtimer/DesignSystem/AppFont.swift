//
//  AppFont.swift
//  Eggtimer
//
//  UI_GUIDE.md 타이포그래피 표의 단일 출처.
//  1.1부터 타이머 숫자·제목은 픽셀 글꼴(갈무리11 Bold), 카드 제목·대사는 SF Pro Rounded, 본문은 SF Pro Text.
//  - 타이머 숫자: 픽셀 글꼴 + tabular digit(자리 안 튀게)
//  - 탭 큰 제목 / 화면 제목: 픽셀 글꼴 28pt / 24pt (글자 크기 설정 따라 커짐)
//  - 카드 제목: footnote 라운드 semibold
//  - 본문: body (SF Pro Text, 기본 디자인)
//

import CoreText
import SwiftUI

enum AppFont {
    // MARK: - 픽셀 글꼴 (갈무리11 Bold, SIL OFL 1.1 — Resources/Fonts/Galmuri-OFL.txt)
    // 타이머 숫자와 화면 제목에만 쓴다. 픽셀 알·캐릭터와 같은 결로 보이게 하려는 것이고,
    // 본문·대사는 읽기 편한 시스템 글꼴 그대로 둔다.
    // 1em = 글꼴 픽셀 12칸이라 크기를 12의 배수/3 단위(4pt 간격)로 고르면 아이폰에서 칸이 고르다(AppFontTests).

    static let pixelFontFile = "Galmuri11-Bold"
    /// PostScript 이름. Font.custom이 찾는 이름이다.
    static let pixelFontName = "Galmuri11-Bold"
    static let pageTitleSize: CGFloat = 28     // .title과 같은 크기
    static let screenTitleSize: CGFloat = 24   // .title2(22)에 가장 가까운 고른 크기

    /// 번들의 픽셀 글꼴을 이 앱 프로세스에 등록한다. 앱 시작 때 한 번 부른다.
    /// Info.plist를 자동 생성하는 프로젝트라 UIAppFonts 대신 코드로 등록한다. 여러 번 불러도 안전하다.
    static func registerFonts() {
        guard let url = Bundle.main.url(forResource: pixelFontFile, withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)   // 이미 등록됐으면 false를 줄 뿐
    }

    /// 타이머 숫자. 픽셀 글꼴 + 자릿수 고정(tnum) — 숫자가 바뀌어도 글자 폭이 안 흔들린다. (홈 화면 중앙 타이머)
    static let timer = Font.custom(pixelFontName, fixedSize: 64).monospacedDigit()

    /// 각 탭 맨 위 큰 제목(Home·Collection 등). 글자 크기 설정을 따라 커진다.
    static let pageTitle = Font.custom(pixelFontName, size: pageTitleSize, relativeTo: .title)

    /// 화면 제목(시트·카드 머리). 글자 크기 설정을 따라 커진다.
    static let screenTitle = Font.custom(pixelFontName, size: screenTitleSize, relativeTo: .title2)

    /// 카드 제목. footnote 라운드 semibold.
    static let cardTitle = Font.system(.footnote, design: .rounded).weight(.semibold)

    /// 캐릭터 말풍선 대사. subheadline 라운드 semibold (카드 제목보다 한 단계 크게 — 성격 대사가 잘 읽히게).
    static let dialogue = Font.system(.subheadline, design: .rounded).weight(.semibold)

    /// 본문. body (SF Pro Text).
    static let body = Font.body
}
