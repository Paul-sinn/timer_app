# zh-Hans translator notes (简体中文)

Source: `i18n/source.json` (441 keys) → `i18n/zh-Hans.json` (441 keys, no extras).
Tone: UI is short and friendly; characters speak casually. No 您, always 你.

## Style rules used everywhere
- Use full-width punctuation `，。？！：（）` and `……` for long pauses. Use `…` only where the English has a single `…` (`Syncing…`, `Tired of waiting…`).
- Put **one space between Latin words and Chinese** (`Apple 登录`, `Hatcho 服务器`, `离开 App`), following Apple's zh-Hans style. **No space between numbers or placeholders and Chinese** (`25分钟`, `%lld天`, `第%lld个番茄`).
- "App" stays `App`, the same as Apple's own zh-Hans UI.
- Keep emoji with a space before them where the English has one (`最终形态 ✨`).
- The quote format `“%@”` keeps Chinese curly quotes (the same glyphs as the English).

## Glossary
| EN | zh-Hans | Note |
|---|---|---|
| egg | 蛋 (一颗蛋) | |
| hatch | 孵化 / 孵出 | 孵化 for the noun and status, 孵出(来) for the verb with a result |
| evolve / evolution | 进化 | |
| Just hatched / Stage N / Final form | 刚孵化 / 第N阶段 / 最终形态 | |
| focus (verb, noun) | 专注 | never 集中 |
| session | 专注 / 一次专注 | e.g. "Sessions" → 专注次数, "Recent sessions" → 最近专注 |
| break | 休息 | long break → 长休息 |
| Pomodoro | 番茄钟 | mode name and rules. A focus block is **一个番茄** (`第%lld个番茄`, `每%lld个番茄`) |
| Normal (mode) | 普通 | segmented control next to 番茄钟 |
| friend / creature | 伙伴 | creature in a11y labels is also 伙伴 (`未发现的伙伴`) |
| Collection | 图鉴 | the usual word in Chinese collecting games |
| streak | 连续天数 | breaking a streak → 断签 (common check-in slang) |
| Focus quality | 专注质量 | score unit 分 (`%lld分`) |
| distraction | 分心 | |
| luck bonus "Charging" | 充能中 | |
| odds pills Base / Higher / Best | 基础 / 更高 / 最佳 | |
| Home / Collection / Progress / MyPage | 首页 / 图鉴 / 统计 / 我的 | tab bar. Progress → 统计 because the tab holds stats |
| Delete account | 注销账号 | the standard term in Chinese apps. The alert button is 注销 |
| Sign out | 退出登录 | |
| Guest / New user | 游客 / 新用户 | |

### Rarity
| EN | zh-Hans |
|---|---|
| Common | 普通 |
| Uncommon | 少见 |
| Rare | 稀有 |
| Legendary | 传说 |

`普通` is used for both Common and the Normal timer mode. They never appear together, so I accepted this.

### Creature names (keep identical everywhere)
| EN | zh-Hans | Why |
|---|---|---|
| Red Hen | 小红鸡 | |
| Grumpy Hen | 无语鸡 | 无语 = exasperated, "I can't even" (current slang) |
| Sleepy Hen | 瞌睡鸡 | |
| Bookworm Hen | 学霸鸡 | 学霸 = top student, study nerd |
| Buff Hen | 健身鸡 | avoided 肌肉鸡 (肉鸡 means broiler chicken) |
| Angry Hen | 暴躁鸡 | |
| Slime | 史莱姆 | standard transliteration |
| Baby Dino | 小恐龙 | |
| Black Cat | 黑猫 | no 小, to keep it cool and aloof |
| Golden Chick | 黄金小鸡 | |
| White Tiger | 白虎 | one of the Four Symbols, which suits the zen mentor |
| Phoenix | 凤凰 | its lines use 涅槃 / 浴火重生 (the phoenix-rebirth idiom) |
| Focused Racoon (default profile) | 专注小浣熊 | |

Trademark: no Christmas or Red-Nose Penguin keys are in this source. If they come in a delta, use **红鼻子企鹅**, never 鲁道夫. The build script checks for this.

### Themes
Nest 小窝 · Midnight 午夜 · Cocoa 可可 · Butter 奶油 · Mint 薄荷 · Lavender 薰衣草

### Durations / compact formats
`%lld min` → `%lld分钟` · `%lld sec` → `%lld秒` · `%lldh` → `%lld小时` · `%lldm` → `%lld分钟` · `%lldh %lldm` → `%lld小时%lld分` · `%lld days` → `%lld天` · weekdays → 周一…周日 · Weekly/Monthly → 周 / 月 (like iOS Health).

## Character voices
| Speaker | zh-Hans voice |
|---|---|
| Egg | 毒舌蛋: sarcastic and stubborn, short jabs (`可疑。` `别太飘了。`). It slowly comes round (`我都没法再损你了。` → `我为你骄傲。别告诉别人。`) |
| Red / Grumpy Hen | 损友: teasing like a close friend (`哟`, `书呆子`, `勉强算`) |
| Sleepy Hen | soft and yawning (`嗯…`, `哈欠～`, `闭目养神`) |
| Bookworm Hen | data talk (`数据显示`, `从统计学上讲`, `投资回报率`) |
| Buff Hen | gym bro (`再来一组`, `兄弟`, `冲！`). "Discipline beats motivation" → `自律永远赢过三分钟热度` (a pun on 3-minute zeal) |
| Angry Hen | 傲娇 (tsundere): `才没…`, `才不是关心你`, `你敢…试试` |
| White Tiger | classical and terse (`静心。` `手不静，心亦不静。` `滴水穿石` image) |
| Phoenix | epic: `烈焰`, `灰烬`, `涅槃`. Uses the archaic `吾` and `凡人` |
| Slime | squishy: `噗叽`, `Q弹`, `软乎乎` |
| Baby Dino | `嗷呜！` for RAWR, lots of `！`, `小短手` |
| Black Cat | cool and short. Western ladder superstition → `你的霉运，我替你挡了。` Hiss → `哈气` (Chinese cat slang) |
| Golden Chick | quiet pride and gold imagery (`真金要经火炼才发光`, `抛过光`, `贬值`) |
| Fallback | mildly sarcastic and neutral |

## Doubts / notes for i18n-core
1. **`0h` kept as `0h`.** The chart's other y-axis labels come from the unlocalized `String(format: "%.1fh")` (`ProgressScreen.swift:284`), and the column is 30pt wide at 9pt. If `0h` were translated, the axis would show `2.5h / 1.3h / 0小时`. If core localizes the `%.1fh` labels later, change `0h` with them (to `0小时` or `0时`).
2. `Productivity increased by 12%.` keeps a literal `%`. Per the source note it is not a format string, so make sure the merge doesn't treat it as one.
3. `Delete` → `注销` only fits because its single use is the delete-account alert. If `Delete` is ever reused for something else, split the key.
4. The App Store description is ~730 CJK characters, below the brief's "≈1,000–1,500" target. Chinese is about 2× denser than English, so this already covers every real feature. I did not add padding.
