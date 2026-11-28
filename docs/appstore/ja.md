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

## Keywords (96/100)
```
スタディ,作業用,自習,受験,資格,読書,習慣化,やる気,モチベーション,生産性,学習,宿題,テスト,効率,ドット絵,ピクセル,かわいい,癒し,ペット,キャラ,図鑑,進化,孵化,卵,フォーカス
```
Not repeated from name/subtitle: 集中・タイマー・たまご・育成・ポモドーロ・勉強・時間・記録 (Apple indexes those already).
`孵化`/`卵` = kanji forms of ふ化/たまご that people also type. No competitor names, no `ガチャ` (would suggest paid gacha — the app has none).

## Promotional Text (93/170)
```
集中するほど、たまごにヒビが入って…ふ化！ 生まれるのはニワトリ、スライム、黒ねこ、それとも伝説の白虎や不死鳥？ 勉強や作業の時間が、かわいい図鑑になっていきます。広告なし・日本語対応。
```

## Description (1022 chars)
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
・図鑑：生まれた仲間を集めよう。全12枠、レア度はコモン・アンコモン・レア・レジェンドの4種類
・長く集中するほど、レアな仲間が生まれやすくなります
・おしゃべり：たまごや仲間が、それぞれの性格で話しかけてきます（ちょっぴり毒舌なたまご、ツンデレなニワトリ、物静かな白虎…）
・記録：週間・月間のグラフ、合計集中時間、連続記録、集中度スコア
・テーマ：6種類の背景から選べます
・通知：ふ化や休憩のタイミングでお知らせ
・集中中は画面をオンのまま保てます

■ 登場する仲間たち
表情ちがいのニワトリ6きょうだい、スライム、ちびザウルス、黒ねこ、金のひよこ、そして伝説の白虎と不死鳥。全12の仲間が図鑑で待っています。

■ 集中度スコアについて
完了したセッションは1回につき最大100点。途中で終了したり、アプリから離れたり、長く中断したりすると減点されます。スマホに気を取られずに集中できたかが、ひと目でわかります。

■ データについて
ログインしなくても使えます。データはこの端末に保存されます。
Apple または Google でサインインすると、集中の記録と仲間をクラウドにバックアップでき、ほかのデバイスでも続きから使えます。

■ 広告なし
集中のじゃまになる広告は表示されません。

今日のひと集中で、どんな仲間に出会えるでしょう？
```

## Fact check (claims ↔ app)
- 25/50/75 min options; Pomodoro 25 focus / 5 break / 15 long break every 4 blocks (`PomodoroConfig`, release values).
- Egg cracks 6 stages; creature evolves 3 stages; collection 12 slots; 4 rarities; longer session = better odds (`About focus rewards` card).
- Focus score max 100, deductions for ending early / leaving app / long distractions (string `Each finished session scores up to 100…`).
- 6 themes (`AppTheme`: Nest, Midnight, Cocoa, Butter, Mint, Lavender — all free).
- Works without login; Apple/Google sign-in for cloud backup + cross-device sync. No ads.
- Button names quoted in 使い方 match the app UI: 「ふ化させる」(Reveal), 「集中を続ける」(Keep focusing).
