# ja (日本語) — translator notes

Source: `i18n/source.json` (441 keys) → `i18n/ja.json` (441 keys).
Build/check: translations written as an index table, converted to JSON by a script that checks placeholders (incl. positional), `\n` count and emoji per key — 0 problems.

## UI register
- Full sentences (explanations, errors, alerts): です/ます. e.g. `アカウントを削除しますか？`
- Buttons, tabs, labels: short nouns / dictionary form. e.g. `スタート` `一時停止` `新しいたまごにする`
- Short titles / onboarding headlines / CTAs: friendly 〜しよう. e.g. `生まれた仲間を集めよう` `集中しよう` (stiff 〜しましょう avoided, normal in JP apps)
- Push notifications (`⏰…` `🐣…` `😴…` `Break's over!`): casual and cute, like the egg talking.
- Japanese punctuation: `、。！？` full-width, `：` after error labels, `（ ）` around numbers in titles, quotes `「%@」`.

## Glossary (use everywhere)
| English | 日本語 | note |
|---|---|---|
| egg | たまご | hiragana (soft). Kanji 卵 only in App Store keywords |
| hatch | ふ化 (noun/label) · 生まれる (sentence) | `%@が生まれました！` / `ふ化準備完了！` / `ふ化させる` (Reveal button) |
| evolve / evolution | 進化 | `進化 %lld/%lld` |
| final form | 最終形態 | |
| stage (evolution) | ステージ | `ステージ%lld` |
| stage (egg crack) | 段階 | `6段階` / `段階%lld` |
| focus / focus session | 集中 / 集中セッション | status `集中中` |
| break / long break | 休憩 / 長い休憩 | |
| Pomodoro | ポモドーロ | mode picker: `通常` / `ポモドーロ` |
| focus block | 集中ブロック | |
| collection (tab) | 図鑑 | JP standard for creature collections |
| friend (creature) | 仲間 | |
| creature (generic) | いきもの | `未発見のいきもの` |
| rarity: Common / Uncommon / Rare / Legendary | コモン / アンコモン / レア / レジェンド | katakana set, familiar from card games. Dialogue may say 伝説 as a normal word |
| streak | 連続記録 | `現在の連続記録` |
| Focus quality | 集中度 | `集中度とは？` |
| distraction (count) | 中断 | `中断 %lld回` |
| stopped (session badge) | 途中終了 | |
| luck bonus "Charging" | チャージ中 | |
| focus rewards | 集中ごほうび | |
| Progress (tab) | 記録 | |
| MyPage (tab) | マイページ | |
| Home (tab) | ホーム | |
| sign in / sign out | サインイン / サインアウト | Apple's JP wording |
| sync | 同期 | |
| device (this) | この端末 | |
| theme | テーマ | names in katakana: ネスト・ミッドナイト・ココア・バター・ミント・ラベンダー |
| durations | `%lld分` `%lld秒` `%lld時間` `%lld時間%lld分` | same style as iOS Screen Time |
| weekdays | 月 火 水 木 金 土 日 | |

## Creature names
| English | 日本語 | why |
|---|---|---|
| Red Hen | 赤ニワトリ | |
| Grumpy Hen | ジト目ニワトリ | ジト目 = fed-up half-closed stare (matches the art) |
| Sleepy Hen | ねむねむニワトリ | |
| Bookworm Hen | ガリ勉ニワトリ | playful word for bookworm |
| Buff Hen | ムキムキニワトリ | |
| Angry Hen | ぷんぷんニワトリ | |
| Slime | スライム | generic word |
| Baby Dino | ちびザウルス | |
| Black Cat | 黒ねこ | not katakana クロネコ (Yamato Transport trademark) |
| Golden Chick | 金のひよこ | |
| White Tiger | 白虎 | Byakko, mythic and well known in Japan |
| Phoenix | 不死鳥 | not 火の鳥 (Tezuka work title) |
| Focused Racoon (default profile) | 集中アライグマ | |
All names ≤ 8 characters, so they fit the 3-column collection card (caption2, 1 line).
Trademark: no ルドルフ anywhere. Slime lines avoid ぷるぷる (too close to a famous Dragon Quest slime line); uses ぷにぷに / ぷるん.

## Character voices
| Speaker | Voice in Japanese | markers |
|---|---|---|
| Egg | dry, teasing タメ口, slowly turns into respect | 〜じゃん・〜でしょ・〜けど・〜ね; calls user 君 |
| Red/Grumpy Hen | cocky friend, boyish banter | オレ / おまえ, 〜ぜ・〜だろ・〜じゃん; "nerd" → 優等生 |
| Sleepy Hen | slow, sleepy, kind | ふわぁ・んん…・〜ねぇ, わたし / きみ |
| Bookworm Hen | polite data-report tone | です/ます + 統計・データ・研究; 私 / あなた |
| Buff Hen | gym bro, short shouts | 〜だ！・〜ぞ; セット・レップ・バルクアップ |
| Angry Hen | classic tsundere | 〜なさいよ・〜わよ・べ、別に…; calls user あんた |
| White Tiger | terse zen, literary | 〜よ (命令)・〜ぬ・三分/一分 in kanji |
| Phoenix | epic, archaic | 我 / 汝 / 人の子よ, 炎・火の粉・灰・舞い上がる |
| Slime | soft, relaxed | ぷにっ・〜だよ〜・〜こ〜, ぼく / きみ |
| Baby Dino | loud kid | ガオー！・〜ぞ！・〜ろー！, ぼく |
| Black Cat | cool, aloof, superstition | ふうん・君; JP luck motifs (茶柱, 猫の九つの命) |
| Golden Chick | quietly proud, polite-cute | 〜なのです; キラキラ・ピカピカ・磨く |
| Fallback | mildly sarcastic, neutral | 〜だけど・ちょっと。 |

## Localized jokes (not literal)
- `Cracks don't appear in a day.` → `ヒビは一日にして入らず。` (pun on ローマは一日にして成らず)
- `I walked under a ladder for you.` (Western superstition) → `君のお茶に茶柱を立てておいた。` (JP good-luck sign)
- `You're on thin ice.` → `イエローカードだよ。`
- `Gold doesn't shine without pressure.` → `金は磨かれてこそ輝くのです。` (JP proverb 玉磨かざれば光なし)
- `Hands off the merchandise.` → `商品にはお手を触れないでくださーい。` (shop sign)
- `Poke me again and I start charging.` → `次つついたら料金とるからな。`
- `Every roar starts as a tiny growl.` → `どんな大ガオーも、最初は小さな「がおっ」から。`

## Doubts (for review)
- `%@ focus · hatch/evolve after each %@ break · …` → `集中%1$@ · 毎回ふ化/進化して%2$@休憩 · %4$lldブロックごとに長い休憩%3$@` — argument order changed (positional). Reads as "hatch/evolve, then break", which matches the code (reward comes before the break).
- `Keep focusing alongside a legendary friend` (onboarding) kept "legendary" as 伝説の仲間. If the page is about any friend, drop 伝説の.
- `Got it` → `OK` (same as `OK` key). Fine for JP, both short.
- `%lldh` / `0h` → `%lld時間` / `0時間`: longer than "3h". If the chart axis looks crowded, `%lldh` can stay Latin.
