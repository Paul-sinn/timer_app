# Brief — i18n-core (integration lead)

Read first: `i18n/PLAN.md`, `CLAUDE.md` (project rules — TDD, never hand-edit `project.pbxproj`, simulator/test lessons), `docs/DIALOGUE_SYSTEM.md`.
Work ONLY in `/Users/singyeongha/Projects/timer_app-i18n` (branch `feat/i18n-cjk`). Write only the files your role owns (PLAN.md table).
The user is a beginner developer and reads Korean: put a short plain-Korean summary at the top of `i18n/REPORT.md`.

## Phase A — source list (do this FIRST, fast; translators are waiting on it)
1. Audit user-visible text that does NOT go through `Localizable.xcstrings` today. Known: `ios/Eggtimer/Features/Dialogue/DialogueCatalog.swift` has ~361 hard-coded English dialogue lines. Also check notifications (`FocusNotifier`), creature/world/rarity names, theme names, alerts, onboarding, accessibility labels, Info.plist/permission strings, `String` properties later shown via `Text(verbatim:)` or interpolation. Note `Text("literal")` is already localizable.
2. Write `i18n/source.json`: a JSON array, one object per unique string, in this shape:
   `{"key": "...", "en": "...", "context": "where/how it's shown (screen, button, alert, notification, a11y)", "speaker": "creature + personality, for dialogue only", "note": "length limit / placeholder meaning / do-not-translate parts"}`
   - `key` = the exact catalog key that will exist after phase B (for dialogue: the English line itself if you wrap it with `String(localized:)`). For keys like `mode.normal`, `en` = its English value.
   - Include every current catalog key (228) + everything from the audit. Mark proper nouns that stay English (app name "Hatcho").
   - Personality per speaker: from `docs/DIALOGUE_SYSTEM.md` / `docs/CREATURES.md`.
3. `touch i18n/SOURCE_READY`. If you later find more strings, append them to `source.json` AND write the new keys to `i18n/source_delta.json`, then tell the orchestrator in REPORT.md.

## Phase B — make hard-coded strings localizable (TDD, while translators work)
- Smallest change that routes them through the String Catalog (e.g. `String(localized: "…")` keeping the English text as the key). Keep `DialogueCatalog`'s structure and behavior.
- Write the failing test first (e.g. every dialogue line resolves through the catalog / exists as a catalog key), then the change.
- Write `scripts/i18n_merge.py`: applies `i18n/{lang}.json` to `ios/Eggtimer/Resources/Localizable.xcstrings` (state `translated`), keeps Xcode's JSON formatting (`"key" : value`, 2-space indent, key order) to keep the diff small, and validates with asserts:
  every source key translated in every language · placeholder sets match (`%@`, `%lld`, `%d`, positional `%1$@` counts as `%@`) · no empty values · reports likely-untranslated English.
  It must be idempotent (running twice = no change).

## Phase C — integrate (after `i18n/ko.DONE`, `ja.DONE`, `zh-Hans.DONE` all exist)
1. Run the merge script; fix only *your* side (script/catalog). If a translation is broken (placeholder mismatch etc.), list it in REPORT.md for the orchestrator — do not edit translators' files.
2. Languages registration: do NOT hand-edit `project.pbxproj`. Build (`xcodebuild build`, separate `-derivedDataPath`) and check the built `.app` contains `ko.lproj`, `ja.lproj`, `zh-Hans.lproj`. If they're missing because the project needs `knownRegions`, STOP and write that in REPORT.md (the user will add the languages in Xcode › Project › Info › Localizations).
3. Run unit tests ONCE (`-only-testing:EggtimerTests`, a dedicated simulator you create and delete afterwards; follow the CLAUDE.md test lessons). The user's Mac lags with simulators — no screenshots, no UI tests, no repeated runs.
4. Commit (conventional commits, Korean message OK) and push `feat/i18n-cjk`. Do not merge into main.
5. `i18n/REPORT.md`: Korean summary, what changed, string counts per language, test result (exact numbers), anything the user must do (App Store Connect: add ko/ja/zh-Hans listings from `docs/appstore/*.md`, new version submission).
