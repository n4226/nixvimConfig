# Michael's Nixvim config

**[What’s new · Features and shortcuts by PR](CHANGELOG.md)**

**[Open the manual](MANUAL.md)** · [Keybindings](MANUAL.md#keybindings) · [Python](MANUAL.md#python) · [Swift](MANUAL.md#swift) · [AI and tmux](MANUAL.md#ai-and-tmux) · [Checks](MANUAL.md#checks)

[Projects, actions and shortcut sheet](MANUAL.md#projects-and-actions) · [Tests](MANUAL.md#running-tests) · [Git review](MANUAL.md#reviewing-changes)

## Navigation

`Space` is the leader. In Normal mode, press the keys in sequence. For example, `Space sh` means Space, then s, then h.

Use [relative line numbers](MANUAL.md#movement-and-editing) in files and scrollback to count jumps like `5j`. Insert and Replace modes show absolute numbers.

| Keys | Action |
| --- | --- |
| `Space fp` / `Space ph` | Switch project / check project health. |
| `Space P` / `Space Enter` | Command palette / actions here. |
| `Space ai` | Open [Intelligence](MANUAL.md#intelligence) to search AI settings, actions and shortcuts. |
| `Space mr` | [Toggle Markdown rendering](MANUAL.md#reading-markdown) for this session. |
| `gf` / `gb` | [Follow a Markdown link](MANUAL.md#following-links-and-finding-sections) from its label / jump back. |
| `Cmd-j` / `Cmd-k` or `Alt-j` / `Alt-k` | Scroll half a page down / up and recenter. |
| `Ctrl-Space v` in paired tmux | [Read scrollback](MANUAL.md#scrollback-viewer). Select a line with `V`, then press `Y` to copy and return. |
| `-` | Open the parent directory in Oil. Press `Enter` to open an entry or `Space qq` to close Oil. |
| `Space Space` / `Space /` | Find files / search file contents. |
| `Space b` / `_` | List open buffers / switch to the previous buffer. |
| `sa_)` / Visual `sa"` | [Surround](MANUAL.md#surround-text) the line with parentheses / the selection with double quotes. Pause after `s` for more. |
| `gd` / `gr` / `gb` | Go to a definition / find references / jump back. |
| `Space -` / `Space \|` | Split horizontally / vertically. |
| `Alt-Shift-h/j/k/l` | Move left / down / up / right between splits. Outside tmux, wrap at the edges. |
| `Space H/J/K/L` | Move the divider left / down / up / right. Keep pressing the letters to repeat. |
| `Cmd-P` in Ghostty or `Space z` | Toggle editor zoom. `Cmd-Shift-P` still zooms tmux. |
| `Alt-o` | Switch between a C or C++ header and its implementation. |
| `Esc` in Terminal mode | Return to Normal mode while keeping the shell running. |

On macOS, using `Alt--` for the previous buffer, `Cmd-Shift-h/j/k/l` for splits or `Cmd-o` for header switching requires terminal or tmux remaps. See [movement](MANUAL.md#movement-and-editing) and [split controls](MANUAL.md#splits-and-terminal) for alternatives.

## Intelligence

On Apple Silicon, `nix run . -- .` and paired Home Manager launches start with [local AI](MANUAL.md#local-ai-on-apple-silicon). Press **Space ai** to see the active provider, **Space ae** to edit the current line or selection, and **Space ac** to toggle Codex for manual requests. Automatic suggestions stay local.

In the classic and Copilot packages, press **Space ai** in Normal or Visual mode. Type `provider` to choose Codex or Claude for this session, or search for an action such as `rewrite`. Press **Enter** to run it. Dimmed shortcuts are reminders for use while editing.

**Space at** toggles automatic predictions, **Space ad** toggles Codex IDE sharing and **Space as** shows status. See [Intelligence](MANUAL.md#intelligence) for details.

## Try Copilot with Codex next edits

From this checkout run `NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run .#copilot -- .`. Sign in with `:Copilot setup` and check `:Copilot status` in a code file. Pause while typing in C#, Swift, Rust, Python, TypeScript or another [enabled language](config/copilot.nix). **Tab** accepts and **Ctrl-e** dismisses. **Space at** toggles Copilot.

With Codex signed in, press Esc after editing Python or Swift and pause for a [related edit](MANUAL.md#reviewing-edits). Use `:CodexAuto off` to stop these separately. Both providers can receive code context.

## Try Codex predictions

Install the [Codex CLI](https://developers.openai.com/codex/cli/), run `codex login` and sign in with ChatGPT. From this checkout, run the classic package with both switches to opt into automatic requests.

```sh
NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run .#classic -- .
```

Pause while typing Python or Swift for an inline prediction. **Tab** accepts and **Ctrl-e** dismisses.
Leave Insert mode after an edit to get a [related change](MANUAL.md#reviewing-edits).
Use **Tab** to jump to a different line, then **Tab** again to apply. **Space ax** rejects.
Select code and press **Space ae** to rewrite it, or **Space af** to propose a diagnostic fix.
For Codex in a separate tmux pane, run `:CodexIDE on` in Nixvim and `/ide` in Codex from the same project directory. This shares [open file paths and live Visual selections](MANUAL.md#codex-ide-context) independently of predictions. Use **Space cy** to [copy just a file reference](MANUAL.md#tmux-handoff).

Automatic predictions send nearby code and count towards Codex usage. They are experimental.
Run `:CodexStatus` for timings or `:CodexAuto off` to stop. Read [what leaves the editor](MANUAL.md#what-leaves-the-editor).

## Launch options

On a Mac with both checkouts, [set up paired development](https://github.com/n4226/home-manager-config/blob/main/MANUAL.md#develop-both-repos-on-macos)
to use `codex-nix` for both repos and `rebuild-dev` to test this editor in the local Home Manager build.

From this config checkout, choose one of the following.

| Run | Behavior |
| --- | --- |
| `nix run . -- .` | Local AI on Apple Silicon. Classic on Intel Macs and Linux. |
| `nix run .#classic -- .` | Local language servers, snippets, paths and buffer words. No AI account required. |
| `NVIM_AGENT=codex nix run .#classic -- .` | Explicit Codex requests. Use `:CodexAuto on` to enable automatic predictions for this session. |
| `NVIM_AGENT=claude nix run .#classic -- .` | Explicit Claude Code requests. |
| `nix run .#copilot -- .` | Automatic GitHub Copilot suggestions. Run `:Copilot setup` once. |

The classic and Copilot packages support [manual requests](MANUAL.md#codex-and-claude). Both support automatic Codex next edits. The Copilot package reserves automatic typing suggestions for Copilot.
Use **Space sk** to look up shortcuts. See the [maintenance checklist](MANUAL.md#updating-this-manual) when changing the config.
