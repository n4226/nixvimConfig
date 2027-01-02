# What's new in Nixvim

[Quick start](README.md) · [Full manual](MANUAL.md#keybindings) · [Projects](#pr-2) · [Completion](#pr-1)

Newest changes first. Start in Normal mode unless the table says otherwise.
`Space fp` means Space, then f, then p. A capital letter means hold Shift for that letter.
In Neovim, press `gf` on a link to follow it and `gb` to come back.

## Unreleased

**Move directly out of a zoomed tmux pane**

After rebuilding and reopening paired Nixvim, zoom the right tmux pane with `Cmd-Shift-P` in Ghostty. With one window in the active Neovim tab, press `Cmd-Shift-H` to unzoom and focus the left pane in one keystroke. With multiple editor splits, movement still wraps inside the zoomed pane.

**Local AI is the default on Apple Silicon**

Run `nix run . -- .` or reopen `vim` or `nvim` after activating the paired Home Manager update. Pause after typing `return ` in an addition function and press Tab. [Local AI](MANUAL.md#local-ai-on-apple-silicon) bundles Sweep and uses cached Qwen through MLX for fixes, edits and rename suggestions. The old `#trial` alias still works. Use `#classic` for the previous standalone default. Intel Macs and Linux keep their defaults.

| Mode | Apple Silicon shortcuts |
| --- | --- |
| Normal / Visual | `Space ai` shows the active provider. `Space ae` edits the current line or selection. |
| Normal / Visual | `Space ac` toggles Codex for manual requests in all buffers. Each session starts local. Automatic predictions stay local. |
| Normal | `Space ca` shows language actions. `Space af` previews a fix. |
| Insert | `Tab` accepts and `Shift-Tab` accepts part of a prediction. |
| Normal / Insert | `Ctrl-e` dismisses suggestions and edit previews. Normal-mode scrolling still works when idle. |

**Wrap an expression in brackets or quotes**

Rebuild and reopen Nixvim. On the `y` in `x + y`, type `sa_)` for `(x + y)`, `sa_"` for `"x + y"` or `sa_}` for `{x + y}`. [More examples](MANUAL.md#surround-text).

| Mode | Keys | Action |
| --- | --- | --- |
| Normal / Visual | `s` | Show surround shortcuts. Substitute with `cl` / `c` instead of `s`. |
| Normal / Visual | `sa` | Wrap a motion or selection. |
| Normal | `sd` / `sr` | Delete / replace a pair. |
| Normal | `sf` / `sF` / `sh` / `sn` | Find right / left, highlight or set the search range. |

**Copilot while typing and Codex after Esc**

From this checkout, run `NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run .#copilot -- .` with Codex signed in. Run `:Copilot setup` once. Start a function in C#, Rust, Swift or another [enabled language](config/copilot.nix) and pause. Tab accepts a suggestion and Ctrl-e dismisses it. In Python and Swift, press Esc after editing and pause for a related Codex change. The standalone default package keeps Codex typing predictions.

| Control | Copilot package |
| --- | --- |
| Normal `Space at` | Toggle Copilot while typing. |
| Normal `Space ai` → Toggle Codex next edits | Control related edits separately. |
| `:CodexAuto on` / `:CodexAuto off` | Enable or disable automatic next edits with Codex. |

**Earlier Codex completions**

With automatic predictions enabled, type `total = ` in a Python file and pause. Nixvim waits 300 ms instead of 700 ms before asking. You still see the full suggestion at once. Press `Tab` to accept or `Ctrl-e` to dismiss.

| Request | Model |
| --- | --- |
| Inline completions and next edits, automatic or manual | GPT-6 Luna Fast |
| Fix, rewrite and rename | GPT-6.3 Astra Fast |

Rebuild and reopen Nixvim with a ChatGPT login that supports both models. Fast can use more of your plan allowance. [Setup and timing](MANUAL.md#automatic-inline-completion).

**Count jumps in files and scrollback**

The current line number now lines up with the relative numbers above and below it in files, Oil and [scrollback](MANUAL.md#scrollback-viewer). Try `3k` to jump to the line marked `3` above the cursor. In an editable file, press `i` or `R` to see absolute numbers in that split. Press `Esc` to restore relative numbers. Scrollback stays read-only.

**Read terminal output with your usual Nixvim movements**

With the paired [Home Manager configuration](https://github.com/n4226/home-manager-config), open tmux scrollback and type `?error`, Enter, then `VY`. The line goes to the clipboard and the live pane returns. The viewer keeps terminal colors and familiar navigation and skips project, language and AI plugins.

| Where | Keys | Action |
| --- | --- | --- |
| tmux | `Ctrl-Space v` or `Cmd-Shift-U` in Ghostty on macOS | Read a snapshot of this pane. |
| Visual | `y` / `Y` | Copy and stay / copy and close. |
| Normal | `Y` | Copy the whole current line and close. |
| Paired tmux | `Cmd-Shift-H/J/K/L` or click another pane | Switch panes while keeping scrollback open. |
| Normal or Visual in paired tmux | `Cmd-Shift-P` or `Ctrl-Space z` | Zoom or restore the pane without losing your place. |
| Normal or Visual | `q` | Return to the running pane. |

Activate both configurations, reload Ghostty and press `Ctrl-Space r` in tmux. Try [scrollback mode](MANUAL.md#scrollback-viewer) directly with piped text before activation.

## PR 2

**Switch projects, run tests and review changes without leaving the editor**
[View Nixvim #2](https://github.com/n4226/nixvimConfig/pull/2) · [Paired Home Manager #1](https://github.com/n4226/home-manager-config/pull/1)

> **Try this first** · Press **Space** and pause to discover shortcuts. Use **Space P** to search commands.
> Press **Space Enter** on an error to see actions for that line.

### One project, several packages

Open a file deep in a repository. Lualine shows your project. Follow a definition into a dependency and the project stays put.

```text
MyApp/                       Space /     Search the whole project
├── backend/
│   ├── pyproject.toml       Space f/    Search just this package
│   └── auth/
│       └── login.py   ←     Space f.    Find a file beside this one
└── ios/
    └── Package.swift
```

| I want to… | Press | What happens |
| --- | --- | --- |
| Return to a project | `Space fp` | Open its last file, or Oil for a new project |
| Search for this word | `Space fw` | Find matches across the project |
| Keep a note | `Space .` | Open the project scratchpad. Save and close with `q` |
| Check my setup | `Space ph` | See the root, package, language servers and tools |
| Set my own root | `:ProjectHere` | Use this directory. Add `!` to remember it |
| Check or override the root | `:ProjectRoot` | Show the path, or supply a directory. Add `!` to remember it |
| Pin a favorite | `:ProjectPin` | Put it near the top of the picker |
| Change local preferences | `:ProjectSettings` | Toggle diagnostics, formatting or pinning |
| Forget a project | `:ProjectForget` | Clear saved preferences and recents. Keep notes and marks |
| Edit a one-off file | `:ProjectClear` | Leave the project. Use `:ProjectDetect` to detect again |

Ordinary files can open without a project. `nvim .` still opens Oil. Preferences and notes stay on this machine. Switching projects leaves tmux alone and stops Codex IDE sharing and automatic Codex requests. [How project detection works](MANUAL.md#projects-and-actions)

### Move between code and the terminal

```text
┌────── Neovim in one tmux pane ──────┬── tmux pane ──┐
│    login.py      →    tests.py      →     shell     │
└─────────────────────────────────────┴───────────────┘
             Cmd-Shift-L       Cmd-Shift-L
```

With the [paired tmux configuration](https://github.com/n4226/home-manager-config/pull/1), use `Cmd-Shift-H/J/K/L` in Ghostty or `Alt-Shift-H/J/K/L` for left, down, up and right. Use **Space** to split the editor and **Ctrl-Space** to split tmux.

| Muscle memory | Now |
| --- | --- |
| Split right, formerly `Space sv` | `Space \|` (vertical bar) |
| Split below, formerly `Space sh` | `Space -`. The old `Space sh` now searches help |
| Full height or full width | `Space \` (backslash) or `Space _` |
| Resize the editor | `Space H/J/K/L` moves the divider left / down / up / right. Hold or repeat the letters without Space. |
| Zoom | `Cmd-P` in Ghostty or `Space z` for the editor, `Cmd-Shift-P` for tmux |
| Undo tree, formerly `Space u` | `Space uu` |

**Try it** From the rightmost split outside tmux or in a zoomed or single tmux pane, press `Cmd-Shift-L` to wrap to the left. Up and down wrap too. Type `Space H H L` to resize twice left and once right. Pause for half a second or press another key to finish.

After rebuilding the paired Home Manager config, reload Ghostty’s settings, press `Ctrl-Space r` in tmux and reopen Nixvim.

[Split controls and fallbacks](MANUAL.md#splits-and-terminal)

### Edit a whole function

| Task | Keys |
| --- | --- |
| Select a function, select its body, change its body | `vaf` · `vif` · `cif` |
| Copy a class or select an argument | `yac` · `via` |
| Jump to the next or previous function | `]f` · `[f` |
| Jump to the next or previous argument | `]a` · `[a` |
| Swap an argument forward or back | `Space >` · `Space <` |
| Split a call across lines or join it again | `gS` |
| Find a symbol or peek at its definition | `Space co` · `Space cp` |

Tree-sitter objects depend on the language. Indentation follows EditorConfig when available and is otherwise inferred. The editor highlights the current indentation scope and color values in supported files. [Structural editing](MANUAL.md#structural-editing)

### Run a test and review the fix

**In a trusted Python or Go project**, put the cursor in a test and follow this loop.

```text
Space rn       →   Space ro       →   edit and save   →   Space rl
Run nearest        Read output                            Run again
```

| Task | Keys |
| --- | --- |
| Test the file, toggle watch, show Neotest summary | `Space rf` · `Space rw` · `Space rs` |
| Test the package or check the project | `Space ra` · `Space rP` |
| Move between changes and preview one | `]h` · `[h` · `Space gp` |
| Stage a hunk or selected lines | `Space ga` in Normal or Visual mode |
| Discard a hunk with confirmation | `Space gr` |
| See blame, file diff or file history | `Space gb` · `Space gd` · `Space gl` |
| Open or close a multi-file review | `Space gv` · `Space gx` |
| Open LazyGit, switch worktrees, open a line on GitHub | `Space gg` · `Space gw` · `Space gB` |

Neotest handles Python and Go. SwiftPM, Nix, Rust and C/C++ use package commands. Python's project check runs BasedPyright. Read [test prerequisites](MANUAL.md#running-tests) and [Git controls](MANUAL.md#reviewing-changes).

### Get help without losing your place

| Task | Keys |
| --- | --- |
| Toggle the explanation below the current error | `Space ud` or `:DiagnosticLines` |
| Show reported diagnostics or this file's diagnostics | `Space ee` · `Space ef` |
| Open quickfix or the location list | `Space eq` · `Space el` |
| Inspect references or the symbol outline | `Space er` · `Space es` |
| Toggle format on save, initially off | `Space uf` or `:FormatOnSave` |
| Find a notification you missed | `Space un` or `:NotificationHistory` |
| Toggle Zen mode or preview a local image in Oil | `Space uz` · `Space ui` |

Nix gains nil and nixfmt. C and C++ gain clang-format, background indexing and clang-tidy checks. Go, Rust, TypeScript, Bash and YAML servers use your PATH. Files larger than 1 MiB get reduced tooling. [Language setup](MANUAL.md#other-languages)

---

**Between PRs** · [Intelligence menu and IDE sharing](https://github.com/n4226/nixvimConfig/commit/7d26d751356d144067cdf53c249e3e37d84b723e)

This change landed directly on main. Open `Space ai` to choose a provider, `Space at` to toggle automatic Codex predictions and `Space as` to see status. `Space ad` toggles sharing file paths and selections with Codex. [What leaves the editor](MANUAL.md#what-leaves-the-editor)

## PR 1

**Complete Python and Swift code, then review optional AI edits**
[View Nixvim #1](https://github.com/n4226/nixvimConfig/pull/1) · [Completion guide](MANUAL.md#completion-and-snippets)

| Try it | Keys |
| --- | --- |
| Pick a completion in Insert mode | `Ctrl-n` / `Ctrl-p`, then `Ctrl-y` |
| Write an async Swift function | Type `funca`, then use `Tab` to move through fields |
| Request an inline suggestion in Insert mode | `Ctrl-x Ctrl-a` with a configured provider |
| Ask for a rewrite or a diagnostic fix | Visual `Space ae` · Normal `Space af` |
| Review a related edit, apply it or reject it | `Space an` · `Space aa` · `Space ax` |
| Suggest a new name and confirm an LSP rename | `Space ar` |
| Copy a file and line reference for tmux | `Space cy` |
| Toggle Markdown rendering and follow links | `Space mr` · `gf` · `gb` |

Python gained BasedPyright and Ruff. Swift uses the project's SourceKit toolchain. Codex and Claude actions need their respective CLIs. Copilot is a separate package. [AI setup and review](MANUAL.md#ai-and-tmux)
