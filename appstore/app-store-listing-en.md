# Hatcho — App Store Listing (English)

> Copy-paste each block into App Store Connect. Character limits noted per field.

> ### 1.1 교체안 — 이름 통일 (monster → friend)
> 앱 안에서는 캐릭터를 "friends"라고 부른다(도감 "Friends you've found", 대사 "Your current friend").
> 스토어만 "monster"라 첫인상이 어긋나서, 1.1 제출 때 아래로 바꾸는 걸 제안한다. 아래 본문(지금 1.0 심사에 쓴 문구)은 기록으로 남겨 둔다.
> - Subtitle (29): `Focus more, hatch new friends`
> - Promotional Text: `The more you focus, the more friends you hatch. Run a study or work timer, and every session you finish cracks an egg and a new friend pops out. Make focus feel rewarding today.`
> - Description: `monster` → `friend`, `Monster Collection` → `Friend Collection`, 마지막 줄 `Hatch your first friend now!`
> - Keywords: `monster`는 **남긴다**. 사람들이 검색하는 단어라서다(보이는 문구가 아니라 검색용).
> - What's New (1.1): `Sound effects for cracking and hatching, an optional calm focus music loop, pixel-style titles, and a rarity-colored hatch flash. "MyPage" is now "Profile".`

---

## App Name (max 30 chars) — REGISTERED

```
Hatcho
```

> Clean one-word brand name. The tagline lives in the Subtitle below.
> Bundle ID stays `com.paulsin.hatchly` (internal, never shown to users).

---

## Subtitle (max 30 chars)

```
Focus more, collect monsters
```

> 28 chars. Alt options:
> - `Focus timer that rewards you` (28)
> - `Turn focus into a collection` (28)

---

## Promotional Text (max 170 chars — editable anytime, no review)

```
The more you focus, the more monsters you collect. Run a study or work timer, and every session you finish hatches a new monster. Make focus feel rewarding today.
```

---

## Description (max 4000 chars — requires app review to change)

```
🥚 The focus timer that rewards you — Hatcho

Struggling to stay focused? Tired of plain timers that feel like a chore?

Hatcho turns your focus into a reward. Set a timer, dive into your study or work session, and every time you make it to the end, you hatch and collect an adorable monster. Focus becomes something you actually look forward to.

Focus → Reward → Focus again.
Every minute you concentrate becomes part of your own growing collection.


■ Made for you if you are
· A student building a consistent study habit
· A professional or freelancer who needs to get into deep work
· Anyone who finds plain timers boring and needs real motivation


■ Key Features
· Focus Timer — Set your session length and dive into deep work
· Monster Collection — Finish a session and meet a brand-new monster
· Your Collection — Each monster greets you with its own lively personality
· Cross-device Sync — Sign in with Apple and keep your progress anywhere


■ Beat the three-day quitter
Don't rely on willpower alone. Let the monsters give you a reason to focus. Today's focus becomes tomorrow's collection.

Hatch your first monster now!
```

---

## Keywords (max 100 chars — comma-separated, NO spaces, hidden from users)

```
focus,study,timer,pomodoro,monster,collect,habit,productivity,deep work,concentration,motivation
```

> 99 chars. Tips:
> - No spaces between commas saves characters.
> - Don't repeat words already in App Name / Subtitle (Apple indexes those automatically).

---

## What's New (for v1.0 launch)

```
Welcome to Hatcho! Start a focus session, finish it, and collect your first monster. Build a focus habit that actually feels rewarding.
```

---

## Assets checklist (text alone won't sell the app)

- [ ] App Icon (1024×1024, no alpha/transparency)
- [ ] Screenshots — show the Timer screen + Monster Collection screen
- [ ] (Optional) App Preview video
- [ ] Privacy Policy URL (required for App Store submission)
- [ ] Support URL (required)

---

## ⚠️ Pre-submission notes

- "Cross-device Sync" is listed in the Description. If sync is NOT working in the
  submitted build, REMOVE that line — advertising a non-functional feature is a
  common rejection reason (App Store Review Guideline 2.3.x).
- Sign in with Apple must be enabled on the App ID (Certificates, IDs & Profiles)
  and in Xcode's Signing & Capabilities, or the build upload / review will fail.
```
