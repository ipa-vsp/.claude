#!/usr/bin/env python3
"""Exact counts for a LinkedIn draft: character budget, fold previews, line report.

Why a script: language models miscount characters, and the numbers here decide
real outcomes (the "...more" fold, the 3,000-character cap). Counting is
deterministic work — do it deterministically.

Usage:
  python3 post_stats.py draft.txt         # score a post draft from a file
  pbpaste | python3 post_stats.py         # or pipe the draft via stdin
  python3 post_stats.py --comment c.txt   # check against the comment cap instead

Reads the draft as UTF-8 text. Exit 0 = report printed (even if over limits —
this is a measuring tool, the report tells you). Exit 2 = could not read input.
"""
import argparse
import sys

# LinkedIn counts roughly like a JavaScript frontend: one UTF-16 code unit per
# "character", so most emoji cost 2 and complex emoji (flags, skin tones) more.
POST_CAP = 3000      # platform hard cap for a post, in UTF-16 units
COMMENT_CAP = 1250   # platform hard cap for a comment, in UTF-16 units

# Feed preview ("...see more") cutoffs are approximate and drift with app
# version and screen width. Principle is stable: mobile shows less, and the
# preview is the whole post for most readers.
FOLD_MOBILE = 140    # approx characters visible on mobile before "...more"
FOLD_DESKTOP = 210   # approx characters visible on desktop before "...more"

WRAP_WIDTH = 60      # a line longer than this wraps on most phones


def utf16_units(text: str) -> int:
    """Character count the way LinkedIn's counter sees it (UTF-16 code units)."""
    return len(text.encode("utf-16-le")) // 2


def preview(text: str, limit: int) -> str:
    """First `limit` characters of the draft, flattened to one line."""
    flat = " ".join(text[:limit].split())
    return flat


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Exact counts for a LinkedIn draft: caps, fold previews, line report.",
        epilog="Reads from FILE, or from stdin when no file is given.",
    )
    parser.add_argument("file", nargs="?", help="path to the draft (UTF-8 text)")
    parser.add_argument(
        "--comment",
        action="store_true",
        help=f"check against the comment cap ({COMMENT_CAP}) instead of the post cap ({POST_CAP})",
    )
    args = parser.parse_args()

    if args.file:
        try:
            with open(args.file, encoding="utf-8") as fh:
                text = fh.read()
        except FileNotFoundError:
            print(f"error: no such file: {args.file}", file=sys.stderr)
            return 2
        except OSError as exc:
            print(f"error: could not read {args.file}: {exc}", file=sys.stderr)
            return 2
    else:
        if sys.stdin.isatty():
            print(
                "error: no input. Pass a file path or pipe the draft in "
                "(e.g. `pbpaste | python3 post_stats.py`). See --help.",
                file=sys.stderr,
            )
            return 2
        text = sys.stdin.read()

    text = text.strip("\n")
    if not text.strip():
        print("error: the draft is empty.", file=sys.stderr)
        return 2

    cap = COMMENT_CAP if args.comment else POST_CAP
    kind = "comment" if args.comment else "post"

    units = utf16_units(text)
    codepoints = len(text)
    words = len(text.split())
    lines = text.split("\n")
    nonempty = [ln for ln in lines if ln.strip()]
    longest = max(nonempty, key=len) if nonempty else ""
    wrapping = sum(1 for ln in nonempty if len(ln) > WRAP_WIDTH)
    first_line = nonempty[0] if nonempty else ""

    over = units - cap
    fits_mobile = codepoints <= FOLD_MOBILE

    print(f"CHARACTERS   {units} of {cap} ({kind} cap)"
          + (f"  ** OVER BY {over} — WILL NOT PUBLISH **" if over > 0 else ""))
    if units != codepoints:
        print(f"             ({codepoints} unicode characters; emoji/symbols "
              f"cost extra toward the cap)")
    print(f"WORDS        {words}")
    print(f"LINES        {len(nonempty)} with text, {len(lines)} total")
    print()
    print(f"FIRST LINE   {len(first_line)} chars: {first_line}")
    if fits_mobile:
        print("FOLD         entire draft fits above every fold")
    else:
        print(f"FOLD mobile  (~{FOLD_MOBILE} chars): {preview(text, FOLD_MOBILE)}")
        print(f"FOLD desktop (~{FOLD_DESKTOP} chars): {preview(text, FOLD_DESKTOP)}")
        print("             ^ this preview is the whole post for most readers —")
        print("               it must work standalone.")
    print()
    print(f"LONGEST LINE {len(longest)} chars"
          + (f" (wraps on phones; >{WRAP_WIDTH})" if len(longest) > WRAP_WIDTH else ""))
    if wrapping:
        print(f"WRAPPING     {wrapping} line(s) over {WRAP_WIDTH} chars will wrap on mobile")
    return 0


if __name__ == "__main__":
    sys.exit(main())
