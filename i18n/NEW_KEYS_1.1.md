# 1.1 크리스마스 업데이트 — 새로 번역할 문장

`i18n/source.json` 끝에 **211개**를 추가했다(UI 61 · 대사 150). 기존 441개는 그대로다.
번역 파일 `i18n/{lang}.json`에 같은 키로 넣으면 `python3 scripts/i18n_merge.py`가 카탈로그에 반영한다(`--check`로 미리 검사).

- 뽑은 방법: Release 빌드의 컴파일러 추출(`.stringsdata`)에서 1.0 카탈로그에 없는 키. `#Preview` 전용 4개("Today's focus", "1h 24m", "Start timer", "Stop session")는 1.0과 같이 뺐다. Xcode 자체 동기화(`-exportLocalizations`) 결과와 정확히 같다.
- `MyPage` 키는 1.1에서 `Profile`로 바뀌어 더 안 쓰인다(카탈로그에 `stale` 표시). 번역은 그대로 둬도 된다.
- **길이**: `SHORT` = 좁은 자리(홈 헤더 캡슐·탭바·버튼·설정 줄 오른쪽 값·세그먼트) → 원문 길이 정도로. `MEDIUM` = 메뉴 한 줄·카드 제목. `free` = 줄바꿈되는 안내문·말풍선.
- 자리표시자(`%@`, `%lld`)는 개수·종류를 지킨다. 순서를 바꾸려면 `%1$lld`처럼 번호를 붙인다. `%%`는 화면에 `%` 하나로 보인다.

## 기존 번역에서 따를 규칙 (ko / ja / zh-Hans)

| 단어 | 기존 번역 | 출처 키 |
|---|---|---|
| Collection (탭·도감) | 도감 / 図鑑 / 图鉴 | `Collection` |
| Theme | 테마 / テーマ / 主题 | `Theme` |
| New egg | 새 알 / 新しいたまご / 新蛋 | `New egg` |
| friend (생명체) | 발견한 친구들 / 発見した仲間 / 已发现的伙伴 | `Friends discovered` |
| hatch | 새로운 친구가 부화했어요! / 新しい仲間が生まれました！ / 新伙伴孵出来啦！ | `A new friend hatched!` |
| Slime → Snowman Slime | 슬라임 / スライム / 史莱姆 | `Slime` |
| Golden Chick → Gingerbread Chick | 황금 병아리 / 金のひよこ / 黄金小鸡 | `Golden Chick` |
| Common | 일반 / コモン / 普通 | `Common` |
| Uncommon | 고급 / アンコモン / 少见 | `Uncommon` |
| Rare | 레어 / レア / 稀有 | `Rare` |
| Legendary | 전설 / レジェンド / 传说 | `Legendary` |
| MyPage (→ Profile) | 마이페이지 / マイページ / 我的 | `MyPage` |
| Notifications (설정 줄) | 알림 / 通知 / 通知 | `Notifications` |
| Haptics (설정 줄) | 진동 / 触覚フィードバック / 触感反馈 | `Haptics` |
| Cancel (알림창 옆 버튼) | 취소 / キャンセル / 取消 | `Cancel` |
| Coming soon | 출시 예정 / 近日公開 / 敬请期待 | `Coming soon` |
| Nest (테마 이름 예) | 둥지 / ネスト / 小窝 | `Nest` |
| Midnight (테마 이름 예) | 미드나잇 / ミッドナイト / 午夜 | `Midnight` |

- 종 이름은 앱 어디서나 같아야 한다(도감·홈·부화·알림·구매 화면). 일본어 기존 규칙: 상표와 겹치는 표기는 피함(黒ねこ ≠ クロネコ, 不死鳥 ≠ 火の鳥) → **빨간코 펭귄을 'Rudolph/루돌프/ルドルフ/鲁道夫'로 옮기지 말 것**(상표).
- 한국어 종 이름 기준: 기획 문서 `docs/CREATURES.md` §2-1의 한국어 이름(아래 표 메모에 적음).
- 대사에서 펭귄들이 북극곰을 **"Chief Bear"**라고 부른다(산타 펭귄 대사 3줄). 세 줄 모두 같은 호칭으로. 꼬마 불씨 ↔ 눈사람 슬라임은 서로를 부른다("Little Ember", "the snowman", "that ember") — 종 이름 번역과 맞출 것.
- 한국어: 이름 뒤 조사(이/가)는 받침에 따라 바뀌므로 기존처럼 조사 없는 문장으로(ko_NOTES).

## UI (61개)

| 키 (= 영어) | 어디에 보이나 | 길이 | 메모 |
|---|---|---|---|
| `%@ World` | Pack sheet big title; locked-world card title in Collection | MEDIUM | %@ = world name (Classic / Christmas), e.g. 'Christmas World'. |
| `%lld new friends to hatch` | Collection — locked-world card subtitle | MEDIUM | %lld = number of creatures in the world (10). |
| `%lld new friends · yours forever` | Pack sheet subtitle under the title | MEDIUM | %lld = 10. 'yours forever' = one-time lifetime purchase, not a subscription. |
| `%lld%%` | Pack sheet odds table — rarity chance, e.g. '48%' | SHORT | Format only; keep as is unless your language writes percent differently. %% shows one '%'. |
| `(%@ each)` | Pack sheet odds table — chance per creature after the rarity %, e.g. '(12% each)' | SHORT | %@ = already formatted percent like '12%'. Same row as rarity name, count and %. |
| `Arctic Fox` | Creature name (Christmas, Uncommon) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 북극여우. |
| `Christmas` | World name — Home header world menu (small capsule), Collection segmented control (2 segments), pack sheet title | SHORT | The paid Christmas world pack. Very narrow slots. |
| `Christmas Eve` | Theme name — Settings › Theme picker, Home theme quick picker | MEDIUM | Christmas theme. Follow the style of the existing theme names (Nest, Midnight, Cocoa…). |
| `Classic` | World name — Home header world menu (small capsule), Collection segmented control (2 segments), pack sheet title | SHORT | The original/base world. Very narrow slots. |
| `Elf Penguin` | Creature name (Christmas, Common) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 엘프 펭귄. |
| `Fireplace 1` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Fireplace 2` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Focus music` | Home header music button — VoiceOver label (+ hidden menu label) | MEDIUM |  |
| `Gift Box Penguin` | Creature name (Christmas, Common) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 선물상자 펭귄. |
| `Gingerbread Chick` | Creature name (Christmas, Rare) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Reuse your 'chick' word from 'Golden Chick'. Planning name in Korean: 진저브레드 병아리. |
| `Hatch odds` | Pack sheet — odds card title (App Store odds disclosure) | MEDIUM |  |
| `Little Ember` | Creature name (Christmas, Uncommon) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 꼬마 불씨. |
| `Lo-fi Beat` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Loading price…` | Pack sheet — shown instead of the buy button while the price loads | MEDIUM |  |
| `Meadow Breeze 1` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Meadow Breeze 2` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Music Box` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Music off` | Home header music menu — first row (turns music off); also VoiceOver value | SHORT | Menu row. |
| `No previous purchase found for this Apple ID.` | Pack sheet — footnote message after Restore finds nothing | free |  |
| `Not available right now. Try again later.` | Pack sheet — shown instead of the buy button when the product can't be loaded | free |  |
| `Nothing to restore` | Settings › 'Restore purchases' row — status value on the right side of the row | SHORT | Narrow: right side of a settings row. |
| `Ocean Waves 1` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Ocean Waves 2` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Odds above are for one 25-minute focus. Longer focus rolls up to 4 times and gives you a friend you don't have yet first.` | Pack sheet — odds rule footnote | free |  |
| `Polar Bear` | Creature name (Christmas, Legendary) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 북극곰. |
| `Profile` | Tab bar label (4th tab) + that tab's page title | SHORT | Replaces 'MyPage' in 1.1 (English only renamed it). Tab bar: very short. You may reuse your 'MyPage' translation. |
| `Purchase failed. Please try again.` | Pack sheet — footnote message after a failed purchase | free |  |
| `Rainy Day 1` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Rainy Day 2` | Focus music track name — row in the Home header music menu (Classic world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Red-Nose Penguin` | Creature name (Christmas, Common) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Never use 'Rudolph' (trademark). Planning name in Korean: 빨간코 펭귄. |
| `Restore purchases` | Pack sheet small button; Settings row title | MEDIUM | Standard iOS wording for restoring in-app purchases. |
| `Restored` | Settings › 'Restore purchases' row — status value on the right side of the row | SHORT | Narrow: right side of a settings row. |
| `Restoring…` | Settings › 'Restore purchases' row — status value on the right side of the row | SHORT | Narrow: right side of a settings row. |
| `Santa Penguin` | Creature name (Christmas, Common) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 산타 펭귄. |
| `See what's inside` | Collection — button on the locked-world card; opens the pack sheet | SHORT | Button. |
| `Sleigh Bells 1` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Sleigh Bells 2` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Snowman Slime` | Creature name (Christmas, Uncommon) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Reuse your 'Slime' word. Planning name in Korean: 눈사람 슬라임. |
| `Snowy Night` | Theme name — Settings › Theme picker, Home theme quick picker | MEDIUM | Christmas theme. Follow the style of the existing theme names (Nest, Midnight, Cocoa…). |
| `Snowy Owl` | Creature name (Christmas, Rare) — Collection, Home, alerts, hatch result, pack sheet lineup | MEDIUM | Creature/profile name — keep it identical everywhere it appears. Pack sheet lineup cell is ~76pt wide, 2 lines max. Planning name in Korean: 눈올빼미. |
| `Snowy Woods 1` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Snowy Woods 2` | Focus music track name — row in the Home header music menu (Christmas world) | MEDIUM | Keep the number suffix (1 / 2 = two variations of the same mood). Menu row. |
| `Sound effects` | Settings — toggle row title | MEDIUM | Same row style as 'Notifications', 'Haptics'. |
| `Speed` | Home header music menu — section header above 100% / 90% / 80% | SHORT | Playback speed (tempo) of the music. |
| `Switch` | Alert button (destructive) — confirms the world switch | SHORT | Next to 'Cancel'. |
| `Switch to %@ World?` | Alert title when the user switches world | MEDIUM | %@ = target world name. |
| `Unlock · %@` | Pack sheet — main purchase button | SHORT | %@ = App Store price, e.g. '$2.99'. Button: keep short. |
| `Unlocked` | Pack sheet — label with a check mark when the pack is already owned | SHORT |  |
| `Until your collection is complete, the same friend appears at most %lld times.` | Pack sheet — odds rule footnote | free | %lld = 3. |
| `Waiting for approval. It unlocks automatically once approved.` | Pack sheet — footnote message when the purchase waits for parent approval (Ask to Buy) | free |  |
| `World` | Collection header — label of the world segmented control (VoiceOver only; the segments show the world names) | SHORT |  |
| `World: %@` | Home header world menu — VoiceOver label | free | %@ = current world name. |
| `You'll collect all %lld within %lld hatches at most.` | Pack sheet — odds rule footnote | free | 1st %lld = 10 creatures, 2nd %lld = guaranteed max hatches. Use %1$lld / %2$lld if your order differs. |
| `Your current egg and friend will reset. Your collection and stats stay.` | Alert message under 'Switch to %@ World?' | free | 'friend' = the creature currently on Home. Collection and stats are kept. |
| `· %lld` | Pack sheet odds table — creature count after the rarity name, e.g. 'Common · 4' | SHORT | Format only; usually keep as is. |
| `•` | Pack sheet — bullet in front of each odds rule | SHORT | Symbol; keep as is. |

## 대사 (150개) — 크리스마스 10종 × (인사 3 · 집중 중 8 · 연타 4)

모두 말풍선 한두 줄(`free`, 짧게). 상황: **인사** = 부화했을 때·홈/도감에 나올 때 · **집중 중** = 집중하는 동안 약 3분마다 · **연타** = 캐릭터를 빠르게 5번 찔렀을 때(귀엽게 투덜, 유저 탓 안 함).

### Red-Nose Penguin

cocky guide: proud to lead the sled at the front, brags that his glowing red nose lights the user's way. Never call him 'Rudolph' (trademark).

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `See my nose glow? I'm lighting your focus path today.` |
| 인사 | `Front of the sled. Obviously.` |
| 인사 | `Relax. I know the way.` |
| 집중 중 | `Stay behind my nose. I know where we're going.` |
| 집중 중 | `This path? I lit it. You're welcome.` |
| 집중 중 | `Front of the sled feels good, huh? I'd know.` |
| 집중 중 | `Nose still glowing. That means you're on track.` |
| 집중 중 | `Fog's thick out there. Good thing I'm shining.` |
| 집중 중 | `Keep pace. The sled doesn't pull itself.` |
| 집중 중 | `Not bad. You almost keep up with me.` |
| 집중 중 | `My nose gets brighter every minute. Coincidence? No.` |
| 연타 | `Hey! The nose isn't a button.` |
| 연타 | `Poke it again and the glow dims. Probably.` |
| 연타 | `Lead penguins don't get poked. It's a rule.` |
| 연타 | `Easy. I'm navigating here.` |

### Santa Penguin

excited little kid imitating Santa with a fake beard and a too-big hat; hands out compliments like presents; idolizes 'Chief Bear' (the Polar Bear = the real Santa).

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Compliment delivery! ...I'll be just like Chief Bear someday.` |
| 인사 | `Ho ho... ho? Did I do it right?` |
| 인사 | `This hat's a little big. I'll grow into it!` |
| 집중 중 | `A present for you: you're doing amazing!` |
| 집중 중 | `Unwrap this: three more focused minutes. Great job!` |
| 집중 중 | `Chief Bear barely talks and still gets it done. Like you!` |
| 집중 중 | `My beard keeps slipping. Your focus isn't!` |
| 집중 중 | `Another gift for the sack: you stayed. Nice!` |
| 집중 중 | `Is this how the big boss feels? So proud!` |
| 집중 중 | `Bonus compliment: you're steady as a sleigh!` |
| 집중 중 | `I'm practicing my ho-ho-ho. You keep practicing focus!` |
| 연타 | `My beard! You'll knock off my beard!` |
| 연타 | `Careful, the hat's already crooked.` |
| 연타 | `Pokes aren't presents, you know.` |
| 연타 | `Chief Bear never gets poked like this!` |

### Elf Penguin

craftsman from Santa's toy workshop; careful, one piece at a time, values the process.

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Like wrapping a gift. One piece at a time, carefully.` |
| 인사 | `Workbench is ready. Let's build.` |
| 인사 | `Measure twice. Focus once.` |
| 집중 중 | `Steady hands. Steady mind.` |
| 집중 중 | `One piece fits. Now the next.` |
| 집중 중 | `Good work hides in the small details.` |
| 집중 중 | `No rushing in the workshop. Rushed toys break.` |
| 집중 중 | `Tap, tap. Another piece finished.` |
| 집중 중 | `Sand the edges. Then move on.` |
| 집중 중 | `The process is the present.` |
| 집중 중 | `Neat corners, tight ribbon. Just like this session.` |
| 연타 | `Please. I'm holding a hammer.` |
| 연타 | `You just made me miss a nail.` |
| 연타 | `Fingers off the workbench.` |
| 연타 | `That's not on my checklist.` |

### Gift Box Penguin

very shy, hides in a gift box and peeks out; opens up the longer you focus together. Hesitant, soft (…, stammering).

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `...Thanks for staying with me today. (ducks back in)` |
| 인사 | `...Oh. H-hi.` |
| 인사 | `Is it okay if I just peek for now?` |
| 집중 중 | `...I'm peeking. Just a little.` |
| 집중 중 | `It's quiet in here. Quiet is nice with you.` |
| 집중 중 | `I came out a tiny bit more. Don't look. Okay, look.` |
| 집중 중 | `You're still here. ...That makes me brave.` |
| 집중 중 | `Um. You're doing really well. (hides)` |
| 집중 중 | `The ribbon feels lighter today. Maybe I'm less nervous.` |
| 집중 중 | `I like focusing together. Is that weird?` |
| 집중 중 | `One more peek... still here. Good.` |
| 연타 | `Eep! Back in the box!` |
| 연타 | `T-too much! Lid's closing.` |
| 연타 | `...I'll come out when the poking stops.` |
| 연타 | `Please knock first. It's a box.` |

### Snowman Slime

laid-back and squishy like Slime, always worried about melting when it gets warm; frenemy of Little Ember.

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Don't turn on the heater... let's just focus. I melt, okay?` |
| 인사 | `Brr. Perfect. Let's begin.` |
| 인사 | `Squish. Cold squish. Hi.` |
| 집중 중 | `Cool head, steady focus. Literally.` |
| 집중 중 | `Is it warm in here? It feels warm. Keep going anyway.` |
| 집중 중 | `Slow and chilly. My favorite pace.` |
| 집중 중 | `If that ember shows up, tell it I'm busy.` |
| 집중 중 | `Still frozen. Still focused. Good.` |
| 집중 중 | `Stay cool. Panic melts things.` |
| 집중 중 | `Little Ember keeps offering hugs. Hard no.` |
| 집중 중 | `Drip... no wait, false alarm. Keep going.` |
| 연타 | `Warm fingers! Warm fingers!` |
| 연타 | `You're melting my carrot nose.` |
| 연타 | `Every poke costs me a snowflake.` |
| 연타 | `Hands are toasty. Please stop.` |

### Little Ember

tiny fireplace flame spirit; warm, upbeat cheerleader; keeps trying to warm up (hug) Snowman Slime, who hates it.

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Cold? I'm right here. Let's do one more round!` |
| 인사 | `Crackle! Let's warm things up.` |
| 인사 | `Tiny flame, big cheer. Let's go!` |
| 집중 중 | `You're glowing. That's my job, but okay!` |
| 집중 중 | `Crackle crackle. That means 'great job.'` |
| 집중 중 | `Stay cozy. Stay focused.` |
| 집중 중 | `I tried to hug the snowman again. Still no.` |
| 집중 중 | `Every minute is another log on the fire.` |
| 집중 중 | `Warm hands, warm heart, warm focus!` |
| 집중 중 | `The snowman says I'm 'too much.' I say I'm toasty.` |
| 집중 중 | `Keep it burning. I'll keep you warm.` |
| 연타 | `Hey, I'm hot! ...Like, actually. Careful.` |
| 연타 | `Pokes make me sparkle. Stop it, hehe.` |
| 연타 | `Too many pokes and I'll pop like popcorn!` |
| 연타 | `Easy, I'm still a tiny flame!` |

### Arctic Fox

playful prankster; never disturbs focus, but teases you if you slack off (threatens to eat your snack).

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Get distracted and I'm eating your snack~ For real.` |
| 인사 | `Heh. Found you.` |
| 인사 | `Don't mind me. Just guarding your snacks.` |
| 집중 중 | `Your snack is still safe. For now.` |
| 집중 중 | `Wandering eyes? I'll notice. I always notice.` |
| 집중 중 | `Still here? Aw, no prank today then.` |
| 집중 중 | `I had a whole prank ready. You're too focused.` |
| 집중 중 | `Your phone looks lonely. Let's keep it that way.` |
| 집중 중 | `My tail's bigger than me, and even I'm sitting still.` |
| 집중 중 | `Stay sharp. Foxes can smell a distraction.` |
| 집중 중 | `Nice focus. My candy cane and I approve.` |
| 연타 | `Hey! I'm the one who pranks here.` |
| 연타 | `Tail grab? Rude. Fluffy, but rude.` |
| 연타 | `Keep poking and I'll hide your pencil.` |
| 연타 | `You found my ticklish spot. Stop!` |

### Gingerbread Chick

quiet pride like Golden Chick + careful not to crumble because it is a cookie; 'crispy' wordplay.

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Careful, I'm crispy. So keep your focus crispy today.` |
| 인사 | `Freshly baked. Handle with care.` |
| 인사 | `Icing's perfect. Naturally.` |
| 집중 중 | `Crisp edges, crisp focus.` |
| 집중 중 | `Golden brown takes patience. So does this.` |
| 집중 중 | `Fine work. Not a crumb out of place.` |
| 집중 중 | `I don't crumble under pressure. Neither do you.` |
| 집중 중 | `Good things come out of a slow oven.` |
| 집중 중 | `Stay crispy. Stay sharp.` |
| 집중 중 | `Proudly fragile. Quietly focused.` |
| 집중 중 | `My icing lines are extra straight today. Thanks to you.` |
| 연타 | `Crumbs! You're making crumbs!` |
| 연타 | `Gently. I snap.` |
| 연타 | `My candy buttons are not for pressing.` |
| 연타 | `This icing took hours. Please.` |

### Snowy Owl

quiet sage who reads the night stars; mysterious but kind.

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `Tonight's constellation is named 'Sit Until the End.'` |
| 인사 | `Hoo. The stars said you'd come.` |
| 인사 | `Quiet night. Good for thinking.` |
| 집중 중 | `One more star just lit up. That was you.` |
| 집중 중 | `The night is long. There's no hurry.` |
| 집중 중 | `Hoo... the sky is clear. So is your mind.` |
| 집중 중 | `Stars don't rush, and they still arrive.` |
| 집중 중 | `I'm reading the sky. It says: keep going.` |
| 집중 중 | `Each quiet minute is a star on your map.` |
| 집중 중 | `Even the moon takes its time to fill.` |
| 집중 중 | `Soft wings, steady eyes. You're doing well.` |
| 연타 | `Hoo! You ruffled my feathers.` |
| 연타 | `Shh. I lost my place in the sky.` |
| 연타 | `Even wise owls get ticklish.` |
| 연타 | `I can turn my head all the way around. Still see you.` |

### Polar Bear

the real Santa, called 'Chief Bear' by the penguins; says very little and each word weighs a lot; watches over silently rather than advising. Lines often start with '…'.

| 상황 | 키 (= 영어) |
|---|---|
| 인사 | `...Good. Keep going.` |
| 인사 | `...Here.` |
| 인사 | `...I'll watch.` |
| 집중 중 | `...Good.` |
| 집중 중 | `...Steady.` |
| 집중 중 | `Mm. Keep going.` |
| 집중 중 | `...I'm here.` |
| 집중 중 | `...No rush.` |
| 집중 중 | `...Warm enough?` |
| 집중 중 | `...Proud.` |
| 집중 중 | `...The sleigh waits. Finish this.` |
| 연타 | `...Hm.` |
| 연타 | `...Gently.` |
| 연타 | `...That tickles.` |
| 연타 | `...Still here. No need to poke.` |
