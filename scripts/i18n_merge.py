#!/usr/bin/env python3
"""Apply i18n/{lang}.json translations to the String Catalog (Localizable.xcstrings).

    python3 scripts/i18n_merge.py            # validate + write (idempotent: 2nd run = no change)
    python3 scripts/i18n_merge.py --check    # validate only, never writes
    python3 scripts/i18n_merge.py --selftest # tests for the validator/serializer

Source of truth = i18n/source.json (+ i18n/source_delta.json if present) and i18n/{lang}.json,
so this can be re-run on any branch's catalog. Output keeps Xcode's own JSON layout
(`"key" : value`, 2-space indent, existing key order, no trailing newline) to keep diffs small.
Exit code 1 on any validation error; nothing is written in that case.
"""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "ios/Eggtimer/Resources/Localizable.xcstrings"
I18N = ROOT / "i18n"
LANGS = ["ko", "ja", "zh-Hans"]

# printf-style specifier as Foundation uses it; %% handled separately.
SPEC = re.compile(r"%(?:(\d+)\$)?[-+ #0']*\d*(?:\.\d+)?(lld|llu|ld|lu|hhd|hd|d|i|u|x|X|o|f|e|g|c|s|@)")
CJK = re.compile(r"[぀-ヿ㐀-鿿가-힯＀-￯]")
# Strings that are legitimately identical in every language (symbols / format-only / brand).
SAME_OK = re.compile(r"^[^A-Za-z]*$|Hatcho|^OK$")


# ---------- placeholders ----------

def placeholders(s):
    """-> (ordered list of types, positional?, literal-%% count). Positional %2$@ maps to slot 2."""
    body = s.replace("%%", "")
    found = [(m.group(1), m.group(2)) for m in SPEC.finditer(body)]
    pos = [p for p, _ in found if p]
    if pos and len(pos) != len(found):
        raise ValueError("mixes positional and non-positional placeholders")
    norm = lambda t: "lld" if t in ("lld", "ld", "d", "i") else t  # %d / %ld / %lld are all integers here
    if pos:
        slots = {int(p): norm(t) for p, t in found}
        if sorted(slots) != list(range(1, len(slots) + 1)) or len(slots) != len(found):
            raise ValueError("positional indexes must be 1..n, each once")
        return [slots[i] for i in sorted(slots)], True, s.count("%%")
    return [norm(t) for _, t in found], False, s.count("%%")


def check_pair(en, tr):
    """Return a list of error strings for one translation (empty = ok)."""
    errs = []
    if not tr.strip():
        return ["empty translation"]
    try:
        en_types, _, en_pct = placeholders(en)
        tr_types, _, tr_pct = placeholders(tr)
    except ValueError as e:
        return [str(e)]
    if en_types != tr_types:
        errs.append(f"placeholders differ: en {en_types} vs {tr_types} (reordering needs %1$@ style)")
    if not en_types and tr_pct:  # no format args -> string is never formatted, '%%' would show literally
        errs.append("uses %% in a string without placeholders — write a single %")
    if en_types and en_pct != tr_pct:
        errs.append(f"literal %% count differs: en {en_pct} vs {tr_pct}")
    return errs


def looks_untranslated(en, tr):
    bare = lambda s: SPEC.sub("", s.replace("%%", ""))  # ignore placeholders like %lld
    if SAME_OK.search(bare(en)):
        return False
    return tr == en or (re.search(r"[A-Za-z]{4,}", bare(tr)) is not None and not CJK.search(tr))


# ---------- Xcode-style JSON ----------

def dump(o, ind=0):
    pad = "  " * ind
    if isinstance(o, dict):
        if not o:
            return "{\n\n" + pad + "}"
        return "{\n" + ",\n".join(f"{pad}  {json.dumps(k, ensure_ascii=False)} : {dump(v, ind + 1)}"
                                  for k, v in o.items()) + "\n" + pad + "}"
    if isinstance(o, list):
        if not o:
            return "[\n\n" + pad + "]"
        return "[\n" + ",\n".join(f"{pad}  {dump(v, ind + 1)}" for v in o) + "\n" + pad + "]"
    return json.dumps(o, ensure_ascii=False)


# ---------- merge ----------

def load_source():
    entries = json.loads((I18N / "source.json").read_text())
    delta = I18N / "source_delta.json"
    if delta.exists():
        entries += json.loads(delta.read_text())
    src = {}
    for e in entries:
        src[e["key"]] = e["en"]
    return src


def validate(src, translations):
    errors, warnings = [], []
    for lang, tr in translations.items():
        missing = [k for k in src if k not in tr]
        extra = [k for k in tr if k not in src]
        errors += [f"[{lang}] missing key: {k!r}" for k in missing]
        errors += [f"[{lang}] extra key (not in source.json): {k!r}" for k in extra]
        for k, en in src.items():
            if k not in tr:
                continue
            if not isinstance(tr[k], str):
                errors.append(f"[{lang}] {k!r}: value is not a string")
                continue
            errors += [f"[{lang}] {k!r}: {e}" for e in check_pair(en, tr[k])]
            if looks_untranslated(en, tr[k]):
                warnings.append(f"[{lang}] maybe untranslated: {k!r} -> {tr[k]!r}")
            if en.count("\n") and not tr[k].count("\n"):
                warnings.append(f"[{lang}] {k!r}: English has a line break, translation has none")
    return errors, warnings


def merge(catalog, src, translations):
    """Mutates catalog. Returns (#keys added, #localizations changed)."""
    strings = catalog["strings"]
    added = changed = 0
    for key in src:
        if key not in strings:
            # Not synced by Xcode yet (e.g. another branch): append; Xcode re-sorts it on its next sync.
            strings[key] = {}
            added += 1
        entry = strings[key]
        locs = entry.setdefault("localizations", {})
        for lang, tr in translations.items():
            want = {"stringUnit": {"state": "translated", "value": tr[key]}}
            if locs.get(lang) != want:
                locs[lang] = want
                changed += 1
        entry["localizations"] = dict(sorted(locs.items()))
        strings[key] = dict(sorted(entry.items()))
    return added, changed


def parse_args(argv):
    """Unknown flags exit non-zero (argparse); only a bare run writes."""
    ap = argparse.ArgumentParser(description="Apply i18n/{lang}.json to Localizable.xcstrings.")
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="validate only, never write")
    mode.add_argument("--selftest", action="store_true", help="run the script's own tests")
    return ap.parse_args(argv)


def main(argv):
    args = parse_args(argv)
    if args.selftest:
        return selftest()
    check_only = args.check
    text = CATALOG.read_text()
    catalog = json.loads(text)
    assert dump(catalog) == text, "catalog is not in Xcode layout — open it in Xcode once, then re-run"
    src = load_source()
    translations = {}
    for lang in LANGS:
        p = I18N / f"{lang}.json"
        assert p.exists(), f"{p} not found"
        translations[lang] = json.loads(p.read_text())
    errors, warnings = validate(src, translations)
    for w in warnings:
        print("WARN ", w)
    for e in errors:
        print("ERROR", e)
    if errors:
        print(f"\n{len(errors)} error(s) — nothing written.")
        return 1
    added, changed = merge(catalog, src, translations)
    out = dump(catalog)
    for lang in LANGS:
        n = sum(1 for v in catalog["strings"].values()
                if v.get("localizations", {}).get(lang, {}).get("stringUnit", {}).get("state") == "translated")
        print(f"{lang}: {n} translated in catalog ({len(translations[lang])} from {lang}.json)")
    print(f"source keys: {len(src)} · keys added: {added} · localizations changed: {changed} · warnings: {len(warnings)}")
    if check_only or out == text:
        print("no change written" + (" (--check)" if check_only else " (already up to date)"))
        return 0
    CATALOG.write_text(out)
    print(f"wrote {CATALOG.relative_to(ROOT)}")
    return 0


def _exit_code(argv):
    try:
        parse_args(argv)
    except SystemExit as e:
        return e.code
    return None


def selftest():
    # CLI: unknown flags must fail before anything is written; --help exits without writing
    import contextlib, io
    with contextlib.redirect_stderr(io.StringIO()), contextlib.redirect_stdout(io.StringIO()):
        assert _exit_code(["--bogus"]) not in (None, 0)
        assert _exit_code(["--check", "--selftest"]) not in (None, 0)
        assert _exit_code(["--help"]) == 0
    assert _exit_code([]) is None and parse_args(["--check"]).check
    assert placeholders("%@ evolved! (%lld/%lld)") == (["@", "lld", "lld"], False, 0)
    assert placeholders("(%2$lld/%3$lld) %1$@") == (["@", "lld", "lld"], True, 0)
    assert placeholders("+%lld%%") == (["lld"], False, 1)
    assert placeholders("Productivity increased by 12%.") == ([], False, 0)
    assert check_pair("%@ evolved! (%lld/%lld)", "%1$@ 진화! (%2$lld/%3$lld)") == []
    assert check_pair("%@ evolved! (%lld/%lld)", "(%lld/%lld) %@") != []          # order changed w/o positions
    assert check_pair("%@ hatched!", "%@ 부화! %@") != []                          # extra placeholder
    assert check_pair("+%lld%%", "+%lld%") != []                                   # lost literal %%
    assert check_pair("By 12%.", "12%アップ") == []
    assert check_pair("By 12%.", "12%%向上") != []
    assert check_pair("Hi", " ") == ["empty translation"]
    assert check_pair("%1$@ %2$@", "%1$@ %1$@") != []
    assert looks_untranslated("Keep going", "Keep going") and not looks_untranslated("%lld/%lld", "%lld/%lld")
    assert not looks_untranslated("OK", "OK") and not looks_untranslated("Hi", "안녕")
    # serializer round-trips the real catalog, and merge is idempotent
    text = CATALOG.read_text()
    cat = json.loads(text)
    assert dump(cat) == text
    src = {"Done": "Done", "zz new key": "zz new key"}
    tr = {"ko": {"Done": "완료", "zz new key": "새 키"}}
    a1 = merge(cat, src, tr)
    once = dump(cat)
    a2 = merge(cat, src, tr)
    assert a1[1] >= 1 and a2 == (0, 0) and dump(cat) == once
    assert cat["strings"]["Done"]["localizations"]["ko"]["stringUnit"] == {"state": "translated", "value": "완료"}
    print("selftest ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
