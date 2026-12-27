# Michael's Nixvim config

Run `nix run .` in this checkout or try the branch from a project directory.

```sh
nix run github:n4226/nixvimConfig/autocomplete -- .
```

The default editor completes code locally. No AI account is required. Space is the leader key.

## Completion

Try typing `"hello".upp` in Python or `"hello".upperc` in Swift. When the menu appears, press Tab.
In a Swift file, type `funca` and Tab, then use Tab to fill in the name, arguments and body.

| Insert mode | Action |
| --- | --- |
| Tab | Accept a manual AI preview or selected item, expand or advance a snippet, accept Copilot or the first menu item, otherwise indent |
| Shift-Tab | Go back a snippet field or select the previous item |
| Ctrl-n / Ctrl-p | Select next / previous without inserting |
| Enter | Confirm an explicit selection or insert a newline |
| Ctrl-y | Accept the menu choice, including the first item |
| Ctrl-Space or Ctrl-x Ctrl-o | Request completions manually if your terminal intercepts Ctrl-Space |
| Ctrl-e | Dismiss suggestions and cancel a pending inline request |
| Ctrl-f / Ctrl-d | Scroll completion documentation |

Language servers, paths and snippets take priority over words from the buffer.
Function signatures appear as you type. The menu shows each suggestion's source.

## Language setup

- **Python** ships with BasedPyright for types, definitions and auto-imports, and Ruff for linting, import sorting and formatting. Open a trusted project with a `.venv/bin/python` at its root, or activate your environment before starting Neovim. The project environment wins. Use `:PyrightSetPythonPath /path/to/python` to change it for the running server.
- **Swift** uses your active toolchain. Install Xcode or a Swift toolchain with `sourcekit-lsp`. Check `xcrun --find sourcekit-lsp` on macOS or `command -v sourcekit-lsp` on Linux. Put `swift-format` on PATH for formatting. Conform falls back to SourceKit when available. Swift files use two spaces.
- For SwiftPM, open the package containing `Package.swift` and run `swift build` to populate the index. For Xcode projects, configure a [build server](https://github.com/SolaWing/xcode-build-server) for your scheme and build it in Xcode. SourceKit looks for `buildServer.json`. Standalone files have limited project navigation.

| Normal mode | Action |
| --- | --- |
| `gd` / `gr` / `gI` / `gT` | Definition / references / implementation / type definition |
| `K` / Ctrl-k | Hover / signature help |
| Space `cr` / Space `ca` | Rename symbol / code actions |
| Space `ci` / Space `cd` | Toggle inlay hints / show line diagnostics |
| `[d` / `]d` | Previous / next diagnostic |
| Space `mp` | Format on demand, also in visual mode where supported |
| Space `cy` | Copy a file and line or selected range to the unnamed register and, inside tmux, its paste buffer |

Use `:LspInfo`, `:CmpStatus` and `:ConformInfo` to see what attached. Formatting never runs on save.

## Optional AI

### Codex or Claude Code on demand

Install and sign in to the CLI you prefer, then start this checkout with one of these commands.

```sh
NVIM_AGENT=codex nix run . -- .
NVIM_AGENT=claude nix run . -- .
```

- In insert mode, press **Ctrl-x Ctrl-a** to request a completion at the cursor. Tab inserts the preview. Ctrl-e cancels. Moving, typing or leaving insert mode discards stale responses.
- With the cursor on a symbol, press **Space ar** for a proposed name. Edit it and press Enter to let the language server apply the rename, or Esc to cancel. **Space cr** always works without AI when the server supports rename.
- For a larger edit, select lines and press **Space cy**, switch to your agent pane and use tmux paste (normally prefix then `]`). This copies a reference like `src/main.py:12-24` relative to Neovim's working directory. It sends no keystrokes.

The two AI shortcuts send the current line and up to 20 preceding and 10 following lines to your chosen CLI. Use them only where sharing code is permitted. The CLI can have its own project context and settings. Codex runs in a read-only sandbox and Claude runs with its built-in tools disabled. Requests time out after 30 seconds. Normal typing never invokes these CLIs.

### Automatic inline suggestions

Run `nix run .#copilot -- .` and use `:Copilot setup` once. Check `:Copilot status`. This separate package enables GitHub Copilot suggestions for Python and Swift, which can send code context to GitHub as you type. It uses the bundled server and Node.js. Copilot requires its own access. Run the default package again to leave it out entirely.

## Checks

```sh
nix flake check
nix build
uv run --with pynvim python tests/editor.py ./result/bin/nvim --swift
```

Omit `--swift` on hosts without a Swift toolchain. The editor test uses temporary files, real language servers and simulated CLI responses. It exercises typing, Tab, diagnostics, formatting, stale suggestions and rename confirmation.

## Navigation

`CMD-j` and `CMD-k` to jump half a page and recenter

`-` to use oil to navigate files

`ALT--` (ALT and -) to go to last file opened
`gb` = go back

`<leader>sh` split horizontal
`<leader>sv` split vertical

`CMD + shift + jkl` to move across splits

`ESC` to leave terminal mode


CMD-o to switch between header and impl files
