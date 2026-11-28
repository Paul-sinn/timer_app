# Task 4 (xmas-qa) — Christmas focus-music DRAFT by synthesis (for the user to listen)

Higgsfield has no credits, so make a listenable sketch locally by synthesis (Python + numpy via `uv run --with numpy python ...`, export with macOS `afconvert`). It is a draft to judge the mood — not the final asset (the user will buy a music asset pack).
Write ONLY under `audio/christmas_draft/` (script + outputs). No app changes, no commits.

## Music
- Mood the user picked: **cozy music-box / bell lo-fi for studying** — warm, calm, unobtrusive, no vocals.
- ~72 BPM, major key (e.g. F major), 16 or 24 bars (about 55–80 s).
- Layers:
  1. **Music box / celesta melody** — an ORIGINAL simple gentle melody (do not imitate any existing song, no Christmas standards). Tines: sine + a few inharmonic partials, fast attack, exponential decay, a little detune.
  2. **Warm electric-piano chords** (Rhodes-like: sine + soft bell partial, tremolo), progression like I–vi–IV–V / I–iii–IV–V, one chord per bar.
  3. **Very quiet sleigh-bell shimmer** on some off-beats (filtered noise bursts + high sines).
  4. **Soft lo-fi beat**: muffled kick on 1 and 3, very soft brushed snare/clap on 2 and 4, subtle vinyl crackle.
  5. Gentle low-pass on the master, a bit of stereo width, simple reverb (feedback delays).
- **Seamless loop**: the end must flow into the start with no click or gap — wrap note tails that pass the loop end back onto the start; render exactly N bars.
- Loudness about −18 LUFS-ish (calm background), no clipping (peak ≤ −1 dBFS).

## Output
`audio/christmas_draft/xmas_focus_loop_draft.wav` + `.m4a` (AAC), and a 2-loop preview `xmas_focus_loop_draft_x2.m4a` (to hear the loop seam). Then run `open audio/christmas_draft/xmas_focus_loop_draft_x2.m4a`.
Write 3 lines in `audio/christmas_draft/NOTES.md` (Korean): length, BPM/key, how the loop is made seamless.
