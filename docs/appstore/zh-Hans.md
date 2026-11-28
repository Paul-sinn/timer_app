# Hatcho — App Store listing · 简体中文 (zh-Hans)

> Character counts = Python `len()` (Apple counts each CJK character as 1). Limits in brackets.
> In-app terms follow `i18n/zh-Hans_NOTES.md` (蛋 · 孵化 · 进化 · 专注 · 伙伴 · 图鉴 · 番茄钟).

## App Name — 15 / 30
```
Hatcho：番茄钟专注计时器
```

## Subtitle — 12 / 30
```
专注孵蛋，养成像素小宠物
```

## Keywords — 95 / 100
```
学习,自律,打卡,倒计时,番茄工作法,时间管理,效率,自习,考研,备考,学习记录,戒手机,习惯,可爱,收集,图鉴,孵化,进化,小鸡,电子鸡,专心,读书,拖延症,考试,学霸,心流,游戏化,治愈
```
- No word repeats Name/Subtitle (番茄钟 · 专注 · 计时器 · 孵蛋 · 养成 · 像素 · 宠物 already indexed there).
- No competitor or trademark names.
- `戒手机` / `拖延症` are search intents; the app does **not** block the phone — description never claims it does.

## Promotional Text — 91 / 170
```
专注一次，蛋就裂开一点。坚持到底，就能孵出随机的像素伙伴；继续一起专注，看它一步步进化到最终形态。毒舌的蛋和性格各异的伙伴，会一路陪你吐槽、为你打气。普通计时与番茄钟双模式，无广告。
```

## Description — 806 characters
```
专注的时候，有一颗蛋在等你。

Hatcho 是一款像素风专注计时器。开始计时，放下手机，蛋会随着专注时间分6个阶段慢慢裂开。坚持完成，就会随机孵出一只像素伙伴，收进你的图鉴。之后继续和它一起专注，它还会进化成更酷的样子。

【怎么玩】
• 开始专注：选择25、50或75分钟，或切换到番茄钟模式
• 蛋会裂开：专注越久，裂纹越多，直到孵化
• 随机孵化：分为普通、少见、稀有、传说四种稀有度。单次专注越久，越有机会孵出更稀有的伙伴
• 一起进化：每位伙伴都有3个阶段，继续专注就能进化到最终形态

【会说话的伙伴】
你的蛋是个毒舌：一开始不太相信你，你坚持得越久，它就越服气。孵出的伙伴也各有性格——嘴欠的小红鸡、总想睡觉的瞌睡鸡、满口数据的学霸鸡、张口就是“再来一组”的健身鸡、傲娇的暴躁鸡，还有神秘的黑猫、沉稳的白虎、气势恢宏的凤凰……图鉴里共有12位伙伴等你发现。连戳它们几下，还会收到专属吐槽。

【番茄钟模式】
专注25分钟，休息5分钟，每4个番茄来一次15分钟长休息。每次休息后都会孵化或进化。休息时，伙伴会陪你喝杯咖啡、伸个懒腰或小睡一下。

【专注统计】
• 累计专注时长、专注次数、连续天数
• 专注质量评分：每次最高100分，提前结束、离开 App 或长时间分心都会扣分
• 周、月图表，回顾最近的每一次专注

【贴心设置】
• 孵化和休息时间到了会通知你
• 专注时可保持屏幕常亮，可开关触感反馈
• 多款背景主题，随心切换
• 不登录也能完整使用，数据保存在本设备上
• 使用 Apple 登录后，专注记录和伙伴会备份到云端，并在多台设备间同步

【圣诞世界（App 内购买）】
从礼物盒里孵出10位冬日伙伴——从圣诞老人企鹅到传说级的北极熊。包含2款雪景背景、飘雪效果和7首温馨的专注音乐。购买前即可查看孵化概率。

没有广告，只有你、计时器和一颗等着孵化的蛋。

现在就开始专注吧。
```

### Honesty check (every claim ↔ app)
| Claim | Source |
|---|---|
| 6 crack stages | onboarding string "cracks through 6 stages" |
| 25/50/75 min | `HomeView.durationOptions` |
| Pomodoro 25 / 5 / 15, long break every 4 | `PomodoroConfig` (Release values) |
| hatch/evolve after each break | Pomodoro rules caption |
| 4 rarities, longer focus = better odds | `Rarity`, "Focus longer, luckier hatches" card |
| 3 evolution stages | `CREATURES.md` / `Creature.maxEvolutionStage` |
| 12 collection slots | `CREATURES.md` §1 (Classic world: 7 species, 12 slots) |
| poke reactions | `.pestered` dialogue lines |
| coffee / stretch / nap break scenes | `BreakScene` strings |
| focus quality ≤100, deductions | "What's Focus quality?" string |
| weekly / monthly charts | Progress tab Weekly/Monthly |
| works without login; Apple sign-in → cloud backup + sync | Profile tab strings. Google sign-in is still off (`GoogleAuth.isConfigured` = false) → not mentioned |
| 圣诞世界: one non-consumable IAP — 10 creatures, 2 backgrounds, falling snow, 7 tracks, odds shown before purchase | `World`, `AppTheme.world`, `WorldPackSheet` (`com.paulsin.hatchly.world.christmas`) |
| no ads | brief |

---

## 1.1 업데이트

> 1.1 (크리스마스 업데이트) 제출 때 App Store Connect에 넣는 문구. 글자 수 = Python `len()`.

### In-App Purchase — Display Name (4 / 30)
```
圣诞世界
```

### In-App Purchase — Description (22 / 55)
```
孵出10位冬日伙伴，礼物盒蛋、雪景和专注音乐
```

### Promotional Text — 시즌 동안 위 문구 대신 (46 / 170)
```
圣诞世界来啦！从礼物盒里孵出10位冬日伙伴，还有飘落的雪花、雪景背景和温馨的八音盒专注音乐。
```

### What's New in 1.1 (211 / 4000)
```
圣诞世界来啦！🎄
• 全新“圣诞世界”扩展包：从礼物盒里孵出10位冬日伙伴，还有2款雪景背景、飘雪效果和7首温馨的专注音乐。
• 首页新增音乐菜单：挑选专注音乐，还能放慢到90%或80%。
• 新增6首免费 Lo-fi 音乐——草原微风、海浪和雨天。
• 新增蛋裂开和孵化的音效（可在“设置”中关闭）。
• Hatcho 现已支持韩语、日语和简体中文。
• 全新像素字体、更精致的按钮、稀有度光效，以及全新的“我的”页面。
```

### 메모
- Source: zh-Hans translator output, 2026-11-28. Names follow `i18n/zh-Hans.json`.
- The 【圣诞世界（App 内购买）】 block in the Description above is the 1.1 insert (before the closing lines). This description uses 【…】 headings instead of ■.
- 7 tracks = 壁炉 1·2, 八音盒, 雪中森林 1·2, 雪橇铃声 1·2. 2 backgrounds = 平安夜 · 雪夜.
- "a new Profile tab" → 全新的“我的”页面: the zh-Hans tab was already called 我的.
- 扩展包 (expansion pack) is used only in What's New. The in-app name is always 圣诞世界.
