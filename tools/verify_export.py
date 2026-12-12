"""Check that src/ matches the scripts in Roblox Studio.

tools/studio_manifest.txt holds the output of tools/studio_manifest.luau:
one line per script, "<path> <byte length> <adler32>". Every listed file must
exist under src/ with the same length and checksum (CRLF is treated as LF),
and src/ must contain no .lua files that are not listed.

Usage: python tools/verify_export.py
Exit code 0 = everything matches.
"""
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
MANIFEST = ROOT / "tools" / "studio_manifest.txt"


def main() -> int:
    expected = {}
    for line in MANIFEST.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        path, length, checksum = line.rsplit(" ", 2)
        expected[path] = (int(length), int(checksum))

    problems = []
    for path, (length, checksum) in sorted(expected.items()):
        file = SRC / path
        if not file.exists():
            problems.append(f"MISSING  {path}")
            continue
        data = file.read_bytes().replace(b"\r\n", b"\n")
        got = (len(data), zlib.adler32(data))
        if got != (length, checksum):
            problems.append(f"MISMATCH {path}: studio len={length} sum={checksum}, file len={got[0]} sum={got[1]}")

    for file in sorted(SRC.rglob("*.lua")):
        rel = file.relative_to(SRC).as_posix()
        if rel not in expected:
            problems.append(f"EXTRA    {rel} (not in Studio)")

    for p in problems:
        print(p)
    print(f"{len(expected)} scripts checked, {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
