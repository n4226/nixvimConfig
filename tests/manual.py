"""Check the Markdown reference without Nix, Neovim or network access."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
docs = {name: (ROOT / name).read_text() for name in ("README.md", "MANUAL.md", "CHANGELOG.md")}
errors = []

# Simple GitHub anchors for the plain-text headings used in these documents.
anchors = {}
for name, text in docs.items():
    headings = re.findall(r"^#+ (.+)$", text, re.M)
    ids = [re.sub(r"[^\w -]", "", h.lower()).replace(" ", "-") for h in headings]
    anchors[name] = set(ids)
    if len(ids) != len(anchors[name]):
        errors.append(f"{name}: use distinct headings for stable internal links")

for name, text in docs.items():
    for link in re.findall(r"\]\(([^)]+)\)", text):
        if link.startswith(("https://", "http://")):
            continue
        path, _, anchor = link.partition("#")
        target = path or name
        if not (ROOT / target).is_file() or (
            anchor and anchor not in anchors.get(target, ())
        ):
            errors.append(f"{name}: broken link {link}")


def display(key):
    """Render this config's Vim notation in the manual's key notation."""
    key = key.replace("<leader>", "Space ").replace("<space>", "Space")
    key = key.replace("<Bar>", "|").replace("<Bslash>", "\\")
    if key.endswith("<lt>"):
        return key[:-4] + "<"
    if key == "Space >":
        return key
    key = key.replace("<Esc>[", "Esc [ ").replace("<esc>", "Esc")
    key = key.replace("><", "> <").replace("CR>", "Enter>")
    for short, long in (("C", "Ctrl"), ("D", "Cmd"), ("A", "Alt"), ("S", "Shift")):
        key = key.replace(f"<{short}-", f"<{long}-")
    return key.replace("<", "").replace(">", "").strip()


# Cover literal bindings in the repo's existing Nix styles. Computed bindings,
# duplicate actions, modes and plugin defaults still require a live check.
keys = set()
for path in (ROOT / "config").glob("*.nix"):
    source = re.sub(r"^\s*#.*$", "", path.read_text(), flags=re.M)
    keys.update(re.findall(r'\bkey\s*=\s*"([^"]+)"', source))
    keys.update(
        re.findall(r'^\s*"?([\w<>:/\[\]-]+)"?\s*=\s*\{\s*action\s*=', source, re.M)
    )
    keys.update(
        re.findall(r'"([^"\n]+)"\s*=\s*(?:\'\'|")\s*(?:cmp\.mapping|actions\.)', source)
    )

# Include literal Lua actions, editor splits and Tree-sitter captures.
for path in (ROOT / "config").glob("*.lua"):
    source = path.read_text()
    keys.update(re.findall(r'vim\.keymap\.set\("[^"]+", "([^"]+)",', source))
    if path.name == "actions.lua":
        keys.update(re.findall(r'^\s*add\("([^"]+)"', source, re.M))
    if path.name == "panes.lua":
        keys.update("<leader>" + key for key in re.findall(r'^\s*map\("([^"]+)"', source, re.M))

objects = (ROOT / "config/workbench.nix").read_text()
keys.update(re.findall(r'"?([^\s"]+)"?\s*=\s*"@(?:function|class|parameter)\.', objects))

swift = ROOT / "config/snippets/swift.snippets"
triggers = set(re.findall(r"^snippet (\S+)", swift.read_text(), re.M))
tables = "\n".join(
    line for line in docs["MANUAL.md"].splitlines() if line.startswith("|")
)
documented = set(re.findall(r"`([^`\n]+)`", tables.replace(r"\|", "|")))
for missing in sorted(({display(key) for key in keys} | triggers) - documented):
    errors.append(f"MANUAL.md: missing table entry for {missing!r}")

if errors:
    raise SystemExit("\n".join(errors))
print(
    f"Local links OK. Found {len(keys)} distinct keys and {len(triggers)} Swift triggers."
)
