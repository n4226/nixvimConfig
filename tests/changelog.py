"""Check this PR's reader-facing notes without GitHub credentials or dependencies."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
REPO = "n4226/nixvimConfig"


def check(text, number):
    entries = re.split(r"^## PR ([1-9][0-9]*) *$", text, flags=re.M)
    ids = entries[1::2]
    if not ids or ids[0] != number:
        raise SystemExit(f"Put '## PR {number}' first in CHANGELOG.md.")
    if len(ids) != len(set(ids)):
        raise SystemExit("Keep one entry per PR. Update the existing section.")
    for pr, body in zip(ids, entries[2::2]):
        url = f"https://github.com/{REPO}/pull/{pr}"
        if f"]({url})" not in body:
            raise SystemExit(f"Link PR {pr} to {url} in its own section.")
        if not re.sub(r"\[.*?\]\(.*?\)", "", body).strip():
            raise SystemExit(f"Describe the change in PR {pr}.")


if __name__ == "__main__":
    if len(sys.argv) != 2 or not sys.argv[1].isdigit():
        raise SystemExit("Usage: python3 tests/changelog.py PR_NUMBER")
    if "](CHANGELOG.md)" not in (ROOT / "README.md").read_text():
        raise SystemExit("Link CHANGELOG.md from README.md.")
    check((ROOT / "CHANGELOG.md").read_text(), sys.argv[1])
    print(f"Found the entry for PR {sys.argv[1]} at the top of CHANGELOG.md.")
