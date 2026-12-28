"""Check local or numbered release notes without GitHub credentials or dependencies."""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
REPO = "n4226/nixvimConfig"


def check(text, number):
    expected = "Unreleased" if number == "--local" else f"PR {number}"
    entries = re.split(r"^## (Unreleased|PR [1-9][0-9]*) *$", text, flags=re.M)
    headings = entries[1::2]
    if not headings or headings[0] != expected:
        raise SystemExit(f"Put '## {expected}' first in CHANGELOG.md.")
    if len(headings) != len(set(headings)):
        raise SystemExit("Update the existing section instead of repeating a heading.")
    if number != "--local" and "Unreleased" in headings:
        raise SystemExit("Rename the Unreleased section for this PR.")
    for heading, body in zip(headings, entries[2::2]):
        if not re.sub(r"\[.*?\]\(.*?\)", "", body).strip():
            raise SystemExit(f"Describe the change in {heading}.")
        if heading != "Unreleased":
            url = f"https://github.com/{REPO}/pull/{heading.split()[1]}"
            if f"]({url})" not in body:
                raise SystemExit(f"Link {heading} to {url} in its own section.")


if __name__ == "__main__":
    if len(sys.argv) != 2 or not (sys.argv[1] == "--local" or sys.argv[1].isdigit()):
        raise SystemExit("Usage: python3 tests/changelog.py --local | PR_NUMBER")
    if "](CHANGELOG.md)" not in (ROOT / "README.md").read_text():
        raise SystemExit("Link CHANGELOG.md from README.md.")
    check((ROOT / "CHANGELOG.md").read_text(), sys.argv[1])
    print("Changelog entries OK.")
