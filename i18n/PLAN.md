# Hatcho CJK localization — plan (Korean · Japanese · Simplified Chinese)

Goal: Hatcho 1.0 is live but invisible outside English search (18 impressions in 2 days). Add **ko, ja, zh-Hans** to the app UI, character dialogue and App Store listing, and ship as a small update from `main`.

Worktree: `/Users/singyeongha/Projects/timer_app-i18n` · branch `feat/i18n-cjk` (from `main` = live 1.0 build 10).
The main checkout (`/Users/singyeongha/Projects/timer_app`, branch `feat/christmas-world`) is NOT touched by this work.

## Roles and file ownership (no two agents write the same file)
| Pane | Role | Writes ONLY |
|---|---|---|
| i18n-core | integration lead: code, catalog, scripts, tests, build, commit | `ios/**`, `scripts/i18n_*.py`, `i18n/source.json`, `i18n/SOURCE_READY`, `i18n/REPORT.md` |
| i18n-ko | Korean translator | `i18n/ko.json`, `i18n/ko_NOTES.md`, `docs/appstore/ko.md`, `i18n/ko.DONE` |
| i18n-ja | Japanese translator | `i18n/ja.json`, `i18n/ja_NOTES.md`, `docs/appstore/ja.md`, `i18n/ja.DONE` |
| i18n-zh | Simplified Chinese translator | `i18n/zh-Hans.json`, `i18n/zh-Hans_NOTES.md`, `docs/appstore/zh-Hans.md`, `i18n/zh-Hans.DONE` |
| orchestrator (main Claude) | directs, reviews, verifies — writes no code | this plan |

Only i18n-core runs git commands that change state (commit/push). Translators never build, test, run simulators or commit.

## Flow
1. **core phase A** — audit every user-visible string, write `i18n/source.json` (all strings incl. the 361 dialogue lines), then create `i18n/SOURCE_READY`.
2. **translators** (start after SOURCE_READY, in parallel) — translate `source.json` → `i18n/{lang}.json` + App Store listing → create `i18n/{lang}.DONE`.
3. **core phase B** (in parallel with 2) — make hard-coded strings (DialogueCatalog etc.) go through the String Catalog (TDD), write merge/validate script.
4. **core phase C** (after all three .DONE) — merge into `Localizable.xcstrings`, validate, build, check `.app` has `ko.lproj` `ja.lproj` `zh-Hans.lproj`, run unit tests once, commit + push, write `i18n/REPORT.md`.

## Translation file format (`i18n/{lang}.json`)
`{ "<key exactly as in source.json>": "<translation>", ... }` — one entry per source key, UTF-8, no extra keys.
The translation JSONs are the **source of truth**: the merge script can re-apply them to any branch's catalog (idempotent), e.g. later to `feat/christmas-world`.
