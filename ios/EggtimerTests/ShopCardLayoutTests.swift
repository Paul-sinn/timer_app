//
//  ShopCardLayoutTests.swift
//  EggtimerTests
//
//  상점 카드 제목("Christmas World")은 한 줄. 썸네일 옆에서 0.8배까지 줄여 맞추고, 그래도 안 되면
//  썸네일을 제목 위로 올린다. 실제 글꼴(갈무리11 Bold, 없는 글자는 시스템 대체)로 언어별 폭을 잰다.
//

import Testing
import UIKit
@testable import Eggtimer

@MainActor
struct ShopCardLayoutTests {

    static let languages = ["en", "ja", "ko", "zh-Hans"]
    /// 카드 안쪽 폭 = 창 폭 − 페이지 여백 24×2 − 카드 여백 16×2.
    static let seContent: CGFloat = 295          // iPhone SE 375 − 80
    static let narrowIPadContent: CGFloat = 240  // iPad Split View 1/3 · Slide Over 320 − 80

    /// 그 언어의 카드 제목 한 줄 원래 폭(기본 글자 크기).
    private func titleWidth(_ lang: String) throws -> CGFloat {
        let locale = Locale(identifier: lang)
        var name: LocalizedStringResource = "Christmas"   // World.christmas.name 키
        name.locale = locale
        var title: LocalizedStringResource = "\(String(localized: name)) World"
        title.locale = locale
        let font = try #require(UIFont(name: AppFont.pixelFontName, size: AppFont.screenTitleSize))
        return (String(localized: title) as NSString).size(withAttributes: [.font: font]).width
    }

    /// SE에선 모든 언어가 0.8배 안에서 썸네일 옆에 한 줄로 들어간다(배치 그대로).
    @Test(arguments: languages)
    func seKeepsThumbnailBesideTitle(lang: String) throws {
        #expect(!ShopCardLayout.stacksThumbnail(titleWidth: try titleWidth(lang), contentWidth: Self.seContent))
    }

    /// 어느 폭에서든 고른 배치에서 제목이 0.8배 이상으로 한 줄에 들어간다(단어 중간 줄바꿈 없음).
    @Test(arguments: languages, [seContent, narrowIPadContent])
    func titleFitsOnOneLine(lang: String, contentWidth: CGFloat) throws {
        let width = try titleWidth(lang)
        let stacked = ShopCardLayout.stacksThumbnail(titleWidth: width, contentWidth: contentWidth)
        let room = ShopCardLayout.titleRoom(stacked: stacked, contentWidth: contentWidth)
        #expect(width * ShopCardLayout.titleMinScale <= room, "\(lang) \(width)pt → 칸 \(room)pt")
    }

    /// 아이패드 좁은 창의 영어 제목은 썸네일 옆에 안 들어가서 위로 올린다.
    @Test func narrowIPadStacksTheLongestTitle() throws {
        #expect(ShopCardLayout.stacksThumbnail(titleWidth: try titleWidth("en"), contentWidth: Self.narrowIPadContent))
    }
}
