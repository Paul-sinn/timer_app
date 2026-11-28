# Brief — translators (i18n-ko / i18n-ja / i18n-zh)

Read first: `i18n/PLAN.md`, `docs/PRD.md` (what the app is), `docs/DIALOGUE_SYSTEM.md` + `docs/CREATURES.md` (character personalities), `docs/UI_GUIDE.md`.
Work ONLY in `/Users/singyeongha/Projects/timer_app-i18n`. Write ONLY your own files (PLAN.md table). Do not build, test, run simulators, edit code, or run git commands that change state.

## Input
`i18n/source.json` — array of `{key, en, context, speaker, note}`. If `i18n/source_delta.json` appears later, translate those keys too.

## Output 1 — `i18n/{lang}.json`
`{ "<key>": "<translation>" }` for EVERY key in source.json. Valid UTF-8 JSON.

Rules:
- **Placeholders**: keep every `%@`, `%lld`, `%d`, `%%`. If word order changes, use positional forms (`%1$@`, `%2$lld`) — same count and types as the English.
- Keep `\n` line breaks where the English has them (UI layout), keep emoji.
- App name **Hatcho** stays as is. Do not translate format-only keys (e.g. `%lld/%lld`) — copy them.
- **Trademark safety**: Red-Nose Penguin is generic — never "Rudolph" (루돌프 / ルドルフ / 鲁道夫).
- **UI text**: short — buttons and labels must fit roughly the English width. Natural app-UI tone for your market (ko: 해요체 for UI; ja: です/ます for UI; zh-Hans: concise, friendly).
- **Character dialogue**: this is the app's charm — localize the *personality*, not the words (puns/jokes may change). Each speaker keeps a consistent voice across all their lines (see `speaker`). Casual speech is fine for characters. Keep lines short like the English.
- Creature names: make them cute and natural in your language; keep each name consistent everywhere (names appear in collection, alerts, dialogue).
- Consistent terms: keep a small glossary (egg, hatch, evolve, focus, break, collection, rarity names, Pomodoro…) in `i18n/{lang}_NOTES.md` and use it everywhere.
- ko only: the old Korean UI is in `/Users/singyeongha/Projects/timer_app/Localizable.ko-orphans-backup.json` (Korean keys ↔ English values, partly outdated) — reuse its wording where the English matches.

## Output 2 — App Store listing `docs/appstore/{lang}.md`
Hatcho = pixel-art focus timer: focus → your egg cracks in 6 stages → hatches a random creature → keep focusing → it evolves (3 stages); collection, rarities, Pomodoro mode, stats, themes. No ads.
Fields (respect Apple limits, count characters):
- App Name ≤ 30 (keep "Hatcho" + a searchable descriptor, e.g. "Hatcho: <focus timer phrase>")
- Subtitle ≤ 30
- Keywords ≤ 100 characters total, comma-separated, no spaces after commas, don't repeat words already in name/subtitle — use what people in your market actually search (study timer, focus, Pomodoro, study log, productivity, cute pet…)
- Promotional Text ≤ 170
- Description (≈1,000–1,500 characters, scannable, honest — no claims of features that don't exist)
Write the character counts next to each field.

## Done
When both outputs are complete and you've self-checked (every key present, placeholders match, JSON valid via `python3 -m json.tool`), create `i18n/{lang}.DONE` containing a 3-line summary (counts, glossary highlights, any doubts).
