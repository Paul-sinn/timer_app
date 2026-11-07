//
//  AppFontTests.swift
//  EggtimerTests
//
//  픽셀 글꼴(갈무리11 Bold)이 번들에 들어가 등록되는지, 그리고 기본 크기에서
//  글꼴의 "픽셀 한 칸"이 아이폰 화면 픽셀에 정확히 떨어지는지 검증한다.
//  칸이 소수점으로 떨어지면 픽셀 굵기가 들쭉날쭉해져 알 그림과 결이 어긋난다.
//

import Testing
import UIKit
@testable import Eggtimer

@MainActor
struct AppFontTests {

    @Test func pixelFontIsBundledAndRegisters() {
        #expect(Bundle.main.url(forResource: AppFont.pixelFontFile, withExtension: "ttf") != nil)
        AppFont.registerFonts()   // 앱 시작 때 이미 불렸어도 다시 불러도 안전해야 한다
        #expect(UIFont(name: AppFont.pixelFontName, size: 12) != nil, "갈무리 글꼴이 등록되지 않았다")
    }

    @Test func pixelFontLicenseShipsWithFont() {
        // OFL 1.1은 글꼴을 함께 배포할 때 라이선스 전문을 같이 넣으라고 요구한다.
        #expect(Bundle.main.url(forResource: "Galmuri-OFL", withExtension: "txt") != nil)
    }

    @Test func defaultSizesLandOnWholePixelsOnIPhone() {
        // 갈무리11은 1em = 12 글꼴 픽셀. pt / 12 × 3(아이폰 화면 배율)이 정수여야 칸이 고르다.
        let sizes: [CGFloat] = [HomeLayout.timerBaseFontSize, AppFont.pageTitleSize, AppFont.screenTitleSize]
        for size in sizes {
            let devicePixelsPerFontPixel = size / 12 * 3
            #expect(devicePixelsPerFontPixel == devicePixelsPerFontPixel.rounded(), "\(size)pt는 칸이 \(devicePixelsPerFontPixel)px")
        }
    }
}
