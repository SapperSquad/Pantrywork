#!/usr/bin/env python3
"""Pull the paste-ready summary and project description out of PUBLISHING.md.

    python tools/ExtractStoreCopy.py --summary
    python tools/ExtractStoreCopy.py --description [-o out.md]

The kit is the source of truth for both store pages, but it is also a working
document full of upload notes, so the body that actually ships has to be cut out of
it. Doing that by hand is how a note leaks onto a store page. The markers are the
headings already in the file:

  summary      the first blockquote under "## Summary (the short-description field)",
               with the "> " stripped. Modrinth rejects over 256 characters, so the
               length is printed and --summary exits 1 if it would be rejected.
  description  everything from the "# ..." headline under
               "## Project description (paste into the body)" up to the "---" that
               ends it, which is the line before "## Gallery upload plan".
"""
import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "PUBLISHING.md")
LIMIT = 256


def read():
    with open(KIT, encoding="utf-8") as fh:
        return fh.read().replace("\r\n", "\n")


def summary(text):
    m = re.search(r"^## Summary \(the short-description field\)\s*$", text, re.M)
    if not m:
        sys.exit("PUBLISHING.md: no '## Summary' heading")
    rest = text[m.end():]
    end = re.search(r"^## ", rest, re.M)
    block = rest[:end.start()] if end else rest
    quoted = [l[2:] if l.startswith("> ") else l[1:]
              for l in block.split("\n") if l.startswith(">")]
    if not quoted:
        sys.exit("PUBLISHING.md: no blockquote under '## Summary'")
    return " ".join(x.strip() for x in quoted if x.strip())


def description(text):
    m = re.search(r"^## Project description \(paste into the body\)\s*$", text, re.M)
    if not m:
        sys.exit("PUBLISHING.md: no '## Project description' heading")
    rest = text[m.end():]
    stop = re.search(r"^## Gallery upload plan\s*$", rest, re.M)
    if not stop:
        sys.exit("PUBLISHING.md: no '## Gallery upload plan' heading to stop at")
    body = rest[:stop.start()]
    # drop the trailing '---' separator and surrounding blank lines
    body = re.sub(r"\n+---\s*\n*$", "\n", body)
    return body.strip("\n") + "\n"


def unwrap(body):
    """Join each paragraph onto one line - the shape CurseForge stores.

    Modrinth keeps the kit's ~100-column wrapping; CurseForge stores the body
    UNWRAPPED, one long line per paragraph. Pasting the wrapped form there works,
    but it reflows all 41 paragraphs, so the next release's real diff disappears
    into the reflow and nobody can review it (recorded at 0.10.0). Emitting the
    unwrapped form keeps the CF diff to the lines that actually changed.

    List items and headings stay on their own lines; only continuation lines of a
    paragraph or a bullet are folded up.
    """
    out, buf = [], []

    def flush():
        if buf:
            out.append(" ".join(x.strip() for x in buf))
            buf.clear()

    for line in body.split("\n"):
        s = line.strip()
        if not s:
            flush()
            out.append("")
        elif s.startswith(("#", "- ", "* ", "> ", "|", "---")):
            flush()
            out.append(s)
        elif out and out[-1].startswith(("- ", "* ")) and not buf:
            # continuation of a bullet: fold it back onto that bullet
            out[-1] = out[-1] + " " + s
        else:
            buf.append(s)
    flush()
    return "\n".join(out).strip("\n") + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--summary", action="store_true")
    ap.add_argument("--description", action="store_true")
    ap.add_argument("--unwrapped", action="store_true",
                    help="with --description: one line per paragraph, as CurseForge stores it")
    ap.add_argument("-o", "--out")
    a = ap.parse_args()
    text = read()

    if a.summary:
        s = summary(text)
        # ALWAYS prefer -o. Piping this through a Windows console mangles the em-dashes
        # (cp1252 cannot encode U+2014), and a summary that round-trips through the
        # console is corrupt before it ever reaches the store.
        if a.out:
            with open(a.out, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(s)
            print(f"wrote {a.out}", file=sys.stderr)
        else:
            sys.stdout.reconfigure(encoding="utf-8", errors="replace")
            print(s)
        print(f"[{len(s)} characters, limit {LIMIT}]", file=sys.stderr)
        if len(s) > LIMIT:
            print(f"TOO LONG by {len(s) - LIMIT} - Modrinth will reject it", file=sys.stderr)
            return 1
        return 0

    if a.description:
        d = description(text)
        if a.unwrapped:
            d = unwrap(d)
        if a.out:
            with open(a.out, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(d)
            print(f"wrote {a.out}  ({len(d)} chars, {d.count(chr(10))} lines)", file=sys.stderr)
        else:
            sys.stdout.write(d)
        return 0

    ap.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main())
