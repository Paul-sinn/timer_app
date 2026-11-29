# App Store listing — 日本語 (ja)

Counts = characters (Python `len`, what App Store Connect counts). Limits: name/subtitle 30, keywords 100, promo 170, description 4000.

## App Name (20/30)
```
Hatcho: 集中タイマーでたまご育成
```

## Subtitle (13/30)
```
ポモドーロで勉強時間を記録
```

## Keywords (98/100)
```
集中力,時間管理,仕事,クリスマス,作業用,自習,受験,資格,読書,習慣化,やる気,モチベーション,生産性,学習,宿題,テスト,効率,ドット絵,かわいい,癒し,ペット,キャラ,図鑑,進化,孵化,卵
```
Not repeated from name/subtitle: 集中・タイマー・たまご・育成・ポモドーロ・勉強・時間・記録 (Apple indexes those already).
`孵化`/`卵` = kanji forms of ふ化/たまご that people also type. No competitor names, no `ガチャ` (would suggest paid gacha — the app has none).

## Promotional Text (93/170)
```
集中するほど、たまごにヒビが入って…ふ化！ 生まれるのはニワトリ、スライム、黒ねこ、それとも伝説の白虎や不死鳥？ 勉強や作業の時間が、かわいい図鑑になっていきます。広告なし・日本語対応。
```

## Description (1174 chars)
```
集中すると、たまごが育つ。
Hatcho（ハッチョ）は、ドット絵のいきものと一緒にがんばれる集中タイマーです。

タイマーを動かして集中している間、たまごは6段階でヒビが入っていきます。セッションを最後までやりきると、たまごがふ化。どの仲間が生まれるかはランダムです。
生まれた仲間と一緒に集中を続けると、3段階まで進化します。

■ 使い方
1. 集中する時間を選んでスタート
2. 集中している間に、たまごにヒビが入っていく
3. 最後までやりきったら「ふ化させる」で仲間とご対面
4. 「集中を続ける」で、その仲間を進化させよう

■ こんな人におすすめ
・勉強や作業、読書の時間をしっかり確保したい
・ただのタイマーだと続かない
・かわいいキャラクターをコツコツ集めるのが好き

■ 主な機能
・集中タイマー：25分／50分／75分から選べます
・ポモドーロモード：25分集中→5分休憩。4ブロックごとに15分の長い休憩
・ふ化と進化：たまごは6段階でふ化し、仲間は3段階まで進化
・図鑑：生まれた仲間を集めよう。クラシックワールドは全12枠（アプリ内課金のクリスマスワールドでさらに10枠）、レア度はコモン・アンコモン・レア・レジェンドの4種類
・長く集中するほど、レアな仲間が生まれやすくなります
・おしゃべり：たまごや仲間が、それぞれの性格で話しかけてきます（ちょっぴり毒舌なたまご、ツンデレなニワトリ、物静かな白虎…）
・記録：週間・月間のグラフ、合計集中時間、連続記録、集中度スコア
・テーマ：6種類の背景から選べます
・通知：ふ化や休憩のタイミングでお知らせ
・集中中は画面をオンのまま保てます

■ 登場する仲間たち
表情ちがいのニワトリ6きょうだい、スライム、ちびザウルス、黒ねこ、金のひよこ、そして伝説の白虎と不死鳥。無料のクラシックワールドでは、12の仲間が図鑑で待っています。

■ クリスマスワールド（アプリ内課金）
プレゼント箱から、冬の仲間10匹がふ化します。サンタペンギンから伝説のシロクマまで。雪景色の背景2種類、降る雪の演出、心あたたまる集中BGM 7曲つき。ふ化確率は購入前に確認できます。

■ 集中度スコアについて
完了したセッションは1回につき最大100点。途中で終了したり、アプリから離れたり、長く中断したりすると減点されます。スマホに気を取られずに集中できたかが、ひと目でわかります。

■ データについて
サインインしなくても使えます。データはこの端末に保存されます。
Appleでサインインすると、集中の記録と仲間をクラウドにバックアップでき、ほかのデバイスでも続きから使えます。

■ 広告なし
集中のじゃまになる広告は表示されません。

今日のひと集中で、どんな仲間に出会えるでしょう？
```

## Fact check (claims ↔ app)
- 25/50/75 min options; Pomodoro 25 focus / 5 break / 15 long break every 4 blocks (`PomodoroConfig`, release values).
- Egg cracks 6 stages; creature evolves 3 stages; collection 12 slots (Classic world); 4 rarities; longer session = better odds (`About focus rewards` card).
- Focus score max 100, deductions for ending early / leaving app / long distractions (string `Each finished session scores up to 100…`).
- 6 themes (`AppTheme`: Nest, Midnight, Cocoa, Butter, Mint, Lavender — all free). The 2 Christmas themes come with Christmas World.
- Works without login; Sign in with Apple for cloud backup + cross-device sync. Google sign-in is still off (`GoogleAuth.isConfigured` = false), so the description no longer mentions Google. No ads.
- 1.1: the only paid item is Christmas World (non-consumable IAP `com.paulsin.hatchly.world.christmas`): 10 creatures, 2 backgrounds, falling snow, 7 focus tracks; odds are shown on the purchase sheet before buying (`WorldPackSheet`).
- Button names quoted in 使い方 match the app UI: 「ふ化させる」(Reveal), 「集中を続ける」(Keep focusing).

---

## 1.1 업데이트

> 1.1 (크리스마스 업데이트) 제출 때 App Store Connect에 넣는 문구. 글자 수 = Python `len()`.

### In-App Purchase — Display Name (9 / 30)
```
クリスマスワールド
```

### In-App Purchase — Description (26 / 45)
```
冬の仲間10匹・プレゼント箱のたまご・雪景色とBGM
```

### Promotional Text — 시즌 동안 위 문구 대신 (81 / 170)
```
クリスマスワールドが登場！プレゼント箱から冬の仲間10匹がふ化。降る雪、雪景色の背景、オルゴールなどやさしい集中BGM 7曲といっしょに、冬の集中時間を楽しもう。
```

### What's New in 1.1 (322 / 4000)
```
クリスマスワールドが登場！🎄
• 新しい「クリスマスワールド」パック（アプリ内課金）：プレゼント箱から冬の仲間10匹がふ化。雪景色の背景2種類、降る雪、心あたたまる集中BGM 7曲つき。
• 「ショップ」タブを追加：ワールドパックをまとめて見られます。
• ホームに音楽メニューを追加：集中BGMを選んで、90%・80%のスロー再生もできます。
• 無料のローファイBGMを6曲追加 — 草原のそよ風、波の音、雨の日。
• ヒビが入るときとふ化するときの効果音を追加（「設定」でオフにできます）。
• Hatchoが日本語・韓国語・簡体字中国語に対応しました。
• タイマーの数字に新しいドット絵フォント、ボタンの改良、レア度に応じた光の演出。
```

### 인앱 이벤트 (In-App Event)

> App Store Connect → 인앱 이벤트. 이벤트 페이지의 유료 표시는 애플이 붙인다 — 문장에 가격·할인 없음.

#### Event name (11 / 30) — EN: `Christmas World Opens`
```
クリスマスワールド登場
```

#### Short description (18 / 50) — EN: `Hatch 10 winter friends from gift boxes`
```
プレゼント箱から冬の仲間10匹がふ化
```

#### Long description (63 / 120) — EN: `Christmas World is here: hatch 10 winter friends from gift boxes, with snowy backgrounds and cozy focus music.`
```
クリスマスワールドが登場！プレゼント箱から冬の仲間10匹がふ化。雪景色の背景と、心あたたまる集中BGMといっしょに集中しよう。
```

### 메모
- Source: ja translator output, 2026-11-28. Names match `i18n/ja.json`: クリスマスワールド・サンタペンギン・シロクマ; track names 草原のそよ風・波の音・雨の日.
- The "■ クリスマスワールド" block in the Description above is the 1.1 insert (after ■ 登場する仲間たち).
- "a new Profile tab" is left out: the Japanese tab name stays マイページ, nothing new there (`new_1.1/ja_whatsnew_fix.md`).
- Pixel font line says タイマーの数字: Galmuri11-Bold has no kana/kanji glyphs, so Japanese text stays in the system font (checked with CoreText, 2026-11-28).
- 1.1 description counts: Classic world 12 slots (free) + Christmas World 10 slots (in-app purchase).
- The language line lists 日本語 first for Japanese readers.
- 상점 탭 줄·인앱 이벤트 = 번역 패널 `i18n/new_1.1/ja_event.md`(2026-11-28). What's New엔 크리스마스 월드 줄 바로 다음에 넣었다.
