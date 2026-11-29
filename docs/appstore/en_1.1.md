# App Store 문구 — 1.1 업데이트 (English 원문)

> ko / ja / zh-Hans 번역의 원문. 각 언어 번역은 `docs/appstore/{ko,ja,zh-Hans}.md`의 "1.1 업데이트" 섹션.
> 글자 수 = Python `len()`. Apple 한도: IAP 이름 30 · IAP 설명 45 · 프로모션 텍스트 170 · What's New 4000.

## In-App Purchase — Display Name (15 / 30)
```
Christmas World
```

## In-App Purchase — Description (42 / 45)
```
10 winter friends, gift eggs, snow & music
```
- Product ID `com.paulsin.hatchly.world.christmas`, Non-Consumable.

## Promotional Text — during the season, replaces the current one (154 / 170)
```
Christmas World is here! Hatch 10 winter friends from gift boxes, with falling snow, two snowy backgrounds and 7 cozy focus tracks, including a music box.
```

## Description add-on (234 chars) — insert into the English description, same `■` style
```
■ Christmas World (in-app purchase)
Hatch 10 winter friends out of gift boxes — from Santa Penguin to the legendary Polar Bear. Includes two snowy backgrounds, falling snow and 7 cozy focus tracks. Hatch odds are shown before you buy.
```

## What's New in 1.1 (580 / 4000)
```
Christmas World is here! 🎄
• New Christmas World pack (in-app purchase): hatch 10 winter friends from gift boxes, with two snowy backgrounds, falling snow and 7 cozy focus tracks.
• New Shop tab: find world packs in one place.
• New music menu on Home: pick a focus track and slow it down to 90% or 80%.
• 6 new free lo-fi tracks — meadow breeze, ocean waves and rainy day.
• Sound effects for cracking and hatching (switch them off in Settings).
• Hatcho now speaks Korean, Japanese and Simplified Chinese.
• Fresh pixel font, polished buttons, rarity glow and a new Profile tab.
```

## In-App Event (인앱 이벤트)

> App Store Connect → 인앱 이벤트. 이벤트 페이지의 유료 표시는 애플이 붙인다 — 문장에 가격·할인 없음.

### Event name (21 / 30)
```
Christmas World Opens
```

### Short description (39 / 50)
```
Hatch 10 winter friends from gift boxes
```

### Long description (110 / 120)
```
Christmas World is here: hatch 10 winter friends from gift boxes, with snowy backgrounds and cozy focus music.
```

### Fact check (claims ↔ app, 2026-11-28)
- 10 Christmas creatures, gift-box eggs, Santa Penguin … legendary Polar Bear — `CreatureSpecies` (Christmas world), `docs/CREATURES.md` §2.
- Two snowy backgrounds = Christmas Eve · Snowy Night (`AppTheme.world == .christmas`); falling snow = `SnowfallView`.
- 7 focus tracks = Music Box, Fireplace 1·2, Snowy Woods 1·2, Sleigh Bells 1·2 (`World.focusMusicTracks`).
- Odds shown before buying — `WorldPackSheet` (odds card above the buy button).
- Music menu on Home with 100% / 90% / 80% speed — `FocusMusicMenu`, `AppSettings.focusMusicTempos`.
- 6 new free tracks = Meadow Breeze 1·2, Ocean Waves 1·2, Rainy Day 1·2 (Classic world). Note: focus music itself is new in 1.1 (1.0/`main` has no `Resources/Sounds/`), so the 7th free track "Lo-fi Beat" is new too — "6 new" undercounts by one but claims nothing false.
- Sound effects for cracking and hatching, switch in Settings — `SoundEffect` (`crackSmall`, `crackBig`, `hatchPop`), `AppSettings.soundEffectsKey`.
- The 4th tab is renamed MyPage → Profile — `RootTab`.
- Shop tab = `RootTab.shop` → `ShopView`, which lists every paid pack (`World.forSale`).
