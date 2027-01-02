# Nixvim manual

[Project home](README.md) · [What’s new](CHANGELOG.md) · [Navigation](#navigation) · [Start here](#start-here) · [Keybindings](#keybindings) · [Troubleshooting](#troubleshooting) · [Updating this manual](#updating-this-manual)

**Reading in Neovim?** Press `Esc`, put the cursor on a link label and type `gf` (g then f). Type `gb` to come back. Try it on [Swift snippets](#swift-snippets).

## Navigation

After pulling changes, start a new editor from the checkout with `nix run .#default -- MANUAL.md`. This runs the local configuration. Pulling alone leaves existing sessions and installed copies of `nvim` unchanged. Use these shortcuts in Normal mode.

### Reading Markdown

| Keys | Action |
| --- | --- |
| `Space mr` | In a Markdown buffer, press Space, then m, then r in Normal mode to switch all Markdown files between rendered and raw views. |

**Rendered** is the default each time Neovim starts. Headings, links and tables stay formatted on the cursor line, even when typing or selecting text. Long lines wrap at word boundaries. Very wide tables can still wrap in a narrow tmux pane.

**Raw** restores the usual syntax highlighting, wrapping and concealment (`conceallevel=2`). Move onto a line to see the markup there. This is useful for editing a link destination or a table separator. Press `Space mr` again to resume rendering.

The choice applies to open notes and files you open later in this session. Switching views leaves the Markdown text untouched. [Link navigation](#following-links-and-finding-sections) works in both views.

[Obsidian support](config/obsidian.nix) remains optional and disabled. If you enable it for your vault, leave its `ui.enable` off so only [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim) decorates notes.

### Following links and finding sections

| Keys | Action |
| --- | --- |
| `gf` | Follow an inline Markdown link from its label or destination. A section link jumps to its heading, a file link opens relative to the document, and HTTP or HTTPS links open in your browser. On a plain filename, use Neovim’s usual file lookup. |
| `gb` or `Ctrl-o` | Go back to the previous jump, including the line you followed a link from. |
| `Ctrl-i` | Go forward in the jump list. Many terminals send the same keycode for Tab. |
| `]]` / `[[` | Jump to the next / previous Markdown heading. |
| `/Swift` then `Enter` | Search this document. Use `n` / `N` to repeat forward / backward. |
| `gg` / `G` | Go to the first / last line. |
| `gx` | Open a URL under the cursor with the system handler. For a Markdown label, use `gf`. |

**Walkthrough.** In [the README](README.md), put the cursor on **Python** in the top row and type `gf`. You should land on [Python](#python) in this file. Type `gb` to return to that same README link. In Neovim’s own `:help` pages, follow a help tag with `Ctrl-]` and return with `Ctrl-t`.

### Moving around a project

| Task | Quick keys | Full reference |
| --- | --- | --- |
| Find a file or search its contents | `Space Space` / `Space /` | [Telescope](#telescope) |
| Browse a directory and close it | `-` / `Space qq` | [Oil](#oil) |
| List buffers or switch to the previous one | `Space b` / `_` | [Movement and editing](#movement-and-editing) |
| Jump to a definition or list references | `gd` / `gr` | [Language tools](#language-tools) |
| Mark a frequent file or open the list | `Space ha` / `Space hm` | [Harpoon](#harpoon) |
| Split horizontally or vertically | `Space -` / `Space \|` | [Splits and terminal](#splits-and-terminal) |
| Change split focus | `Alt-Shift-h/j/k/l` for left, down, up, right | [Window controls](#splits-and-terminal) |
| Switch tabs | `Space ts` / `Space tp` | [Tabs](#tabs) |

## Quick questions

**Want predictions as you type?** Try [Codex predictions](#automatic-inline-completion) with your ChatGPT login or [GitHub Copilot](#github-copilot).
**Want a better name?** Use [Space ar](#codex-and-claude) to ask a model, or [Space cr](#language-tools) to supply the name yourself.
**Want an agent to change several files?** Copy a [file and line range](#tmux-handoff) into its pane.

## Start here

This is a Neovim configuration built by [Nixvim](flake.nix). Use Nix with flakes and `nix-command` enabled.
Run these examples from the config checkout. The first `.` selects this flake. The `.` after `--` opens the current directory.
Substitute a file such as `src/main.py` or `Sources/App.swift` for that last argument.
For the right project working directory, start in your project and use the absolute path to the flake instead of the first `.`.

| Goal | Command from this checkout | Credentials |
| --- | --- | --- |
| Default | `nix run . -- .` | [Local AI on Apple Silicon](#local-ai-on-apple-silicon), classic elsewhere |
| Local completion without model servers | `nix run .#classic -- .` | None for completion |
| Automatic Codex predictions | `NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run .#classic -- .` | Codex CLI signed in with ChatGPT |
| Automatic Copilot suggestions | `nix run .#copilot -- .` | GitHub Copilot access and `:Copilot setup` |
| Local completion plus explicit Codex requests | `NVIM_AGENT=codex nix run .#classic -- .` | Signed-in Codex CLI on PATH |
| Local completion plus explicit Claude requests | `NVIM_AGENT=claude nix run .#classic -- .` | Signed-in Claude Code CLI on PATH |
| Copilot typing and Codex next edits | `NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run .#copilot -- .` | Both accounts signed in |
| Automatic suggestions plus explicit requests | `NVIM_AGENT=codex nix run .#copilot -- .` | Both providers. Substitute `claude` if preferred. |

**Privacy.** The default package omits Copilot. In the classic package, unset `NVIM_AGENT` to disable both CLI shortcuts.
Both automatic options can send [nearby text](#what-leaves-the-editor) while you type. Manual shortcuts send text on request.
Choose `#classic` without an agent for files that must stay local. Signing into one provider does not grant access to another.

**First minute.** Open a Python file. Type `city = "Boston"`, then start a new line with `city.upp`.
Highlight `upper` with `Ctrl-n`, read its documentation, then press `Tab`.
Press `Esc`, put the cursor on `city` and type `Space cr`. Enter `destination` and press `Enter`.
Check the definition and use before saving with `:w`. All these steps work with the default package.

## Keybindings

| Task | Where to look |
| --- | --- |
| Follow links, jump back or find a heading | [Navigation](#navigation) · [Reading Markdown](#reading-markdown) |
| Predict code, accept part of a suggestion, propose a name | [Automatic suggestions](#automatic-inline-completion) · [Codex and Claude](#codex-and-claude) · [tmux](#tmux-handoff) |
| Choose a completion or advance a snippet | [Tab priority](#tab-priority) · [Completion keys](#completion-keys) |
| Jump, inspect types, rename, fix or format | [Language tools](#language-tools) · [Python](#python) · [Swift](#swift) · [Swift snippets](#swift-snippets) |
| Search files, commands, symbols or Git history | [Telescope](#telescope) · [Git and undo](#git-and-undo) |
| Browse directories, mark files or switch buffers | [Oil](#oil) · [Harpoon](#harpoon) · [Movement and editing](#movement-and-editing) |
| Organize the screen | [Splits and terminal](#splits-and-terminal) · [Tabs](#tabs) |
| Read a terminal pane or piped text | [Scrollback viewer](#scrollback-viewer) |
| Check a mapping, resolve a conflict or edit the config | [Troubleshooting](#troubleshooting) · [Source index](#source-index) · [Checks](#checks) |

### Reading the keys

- `Space` is the leader. Type `Space cr` as Space, then lowercase c, then lowercase r. `Space Space` means two taps. Capitalization matters.
- `Ctrl-x Ctrl-a` means two chords in order. `Alt-J` means hold Alt and Shift while pressing j. `Cmd` is the macOS Command key. `Esc [ j` means three successive characters sent by a terminal mapping.
- **Normal** is the default in tables unless noted. Press `Esc` to leave Insert mode. `i` starts inserting and `a` inserts after the cursor. Use `v` for a Visual selection or `V` for whole lines. Snippet placeholders can use Select mode.
- The tables document bindings defined in this repository. Entries marked **plugin** or **built-in** are useful inherited controls. Installed plugins can add other buffer-specific mappings. Use `Space sk` or [inspect a mapping](#inspect-a-mapping) for the live list.

## AI and tmux

### Local AI on Apple Silicon

After activating the paired Home Manager update, reopen `vim` or `nvim`. From this checkout run `nix run . -- example.py`. The old `#trial` command remains an alias. Neovim 0.12 starts a local Sweep server and, when MLX is installed, a Qwen server per editor. Allow a few seconds for warmup. Close the editor to release memory or use `nix run .#classic -- .` to skip both servers.

| Keys | Local AI behavior |
| --- | --- |
| `Space ai` | Open five actions. The title shows Local or Codex. |
| `Space ae` | Describe an edit to the current line in Normal mode or the selected text in Visual mode. |
| `Space ac` | Toggle local / Codex for manual requests across all buffers until you switch back or close Neovim. |
| `Space ar` | Suggest a name and confirm the rename with the language server. |
| `Space ca` / `Space af` | Ask the language server for actions / preview a fix for the current diagnostic. |
| `Space at` / `Space as` | Toggle CursorTab predictions / show CursorTab status. |
| `Ctrl-x Ctrl-a` in Insert / `Space an` in Normal | Request a prediction from the selected provider. |
| `Tab` / `Shift-Tab` in Insert | Accept or jump / accept part. |
| `Ctrl-e` in Normal or Insert | Dismiss a suggestion or cancel a pending request. In Normal mode it scrolls down when idle. |
| `Space aa` / `Space ax` | Apply a manual preview / dismiss a preview or CursorTab suggestion. Tab also applies a fix. |

CursorTab uses Sweep 1.5B through llama.cpp. The first build downloads its weights automatically. For local fixes, rewrites and renames, install `mlx_lm.server` on PATH and cache `mlx-community/Qwen3-Coder-30B-A3B-Instruct-4bit` before launch. MLX runs offline. If unavailable, use `Space ca`. There is no automatic cloud fallback. For example, on `print(42)` press `Space ae` and enter “Print 17 instead”. Review the preview and press Tab. Local rewrites send Qwen only the filetype, target and instruction.

Each session starts local, even with `NVIM_AGENT=codex`. Press `Space ac` once for Codex and again to return to local. While Codex is selected, edits, fixes, rename suggestions and explicitly requested predictions send [nearby code](#what-leaves-the-editor) through the signed-in Codex CLI. Automatic suggestions always use local Sweep. `Space at` controls CursorTab independently. `Space as` shows its status.

Run `nix build .#default` and `uv run --with pynvim python tests/trial.py ./result/bin/nvim` to test the real models with synthetic Python code.

### Classic and Copilot packages

The Copilot package uses Copilot while typing and can ask Codex for related edits after Esc. Keep project planning, chat, cross-file edits and test runs in the separate agent pane. You can leave `NVIM_AGENT` unset and still use Copilot and the tmux shortcut.

### Intelligence

For the [Apple Silicon default](#local-ai-on-apple-silicon), use the compact menu above. In classic and Copilot, press **Space ai** to open the Telescope picker, or run `:Intelligence`. Search by action, shortcut, provider or command. Use `Ctrl-n` / `Ctrl-p` to move and `Enter` to run the highlighted action. Dimmed keys show how to perform an action from the appropriate mode. Press `Ctrl-c` to close the picker.

| Mode | Key | Action |
| --- | --- | --- |
| Normal / Visual | `Space ai` | Search AI settings, actions and shortcuts. Select text first to run **Rewrite selected text** from the picker. |
| Normal | `Space at` | Toggle automatic predictions. The classic package uses Codex and the Copilot package uses Copilot. |
| Normal | `Space ad` | Toggle [Codex IDE sharing](#codex-ide-context) for this Nixvim session. Use `/ide` in the Codex pane too. |
| Normal | `Space as` | Show the manual provider, prediction state, shared directory, buffer setting and Codex timings. |

**Choose a provider.** Search for `provider` and choose Codex, Claude or off. This changes `NVIM_AGENT` for the current session. Switching cancels pending requests and turns off automatic Codex predictions. To resume, choose Codex and run `:CodexAuto on`. In the Copilot package you can also search for `Toggle Codex next edits`. Sign in to the CLI beforehand. Copilot and IDE sharing have separate controls.

**Exclude a file.** Search for `buffer` to exclude or restore the current buffer for automatic Codex requests and IDE sharing. Explicit requests and Copilot remain available. See [what leaves the editor](#what-leaves-the-editor).

**Review a suggestion first.** Opening Telescope changes buffers and dismisses an outstanding inline preview. Use `Space aa` or `Space ax` directly to [accept or reject an edit](#reviewing-edits).

### Automatic inline completion

For a Codex subscription, start with the classic package. Install an up-to-date [Codex CLI](https://developers.openai.com/codex/cli/) with app-server support.
Run `codex login`, choose **Sign in with ChatGPT** and check `codex login status` in the same shell. Run the classic package from this checkout.

```sh
NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run .#classic -- .
```

1. Open a named Python or Swift file. Type a partial expression such as `total = ` after defining `prices`. Pause for at least 300 ms. If the menu or a snippet is active, it takes priority. Use `Ctrl-x Ctrl-a` to request an explicit suggestion.
2. Wait for faint text to appear. `Tab` inserts it. `Ctrl-e` cancels. The model may decline to suggest anything.
3. After changing text, leave Insert mode and stay still for 1.1 seconds. Codex can propose **one related change** in the surrounding lines. For example, after calculating a total it might propose replacing `print(prices)` with `print(total)`. [Review the diff](#reviewing-edits) before applying.
4. Keep typing or move to dismiss stale results. Unaccepted suggestions never write a file.

| Command | Effect |
| --- | --- |
| `:CodexAuto on` | Enable automatic requests for this Neovim session. Requires `NVIM_AGENT=codex`. In the Copilot package this enables next edits only. |
| `:CodexAuto off` | Stop automatic requests, cancel the pending suggestion and close the server. An explicit request can restart it. |
| `:CodexStatus` | Show auto state, pending work or failure, and last and median response times across up to 20 completed Codex requests. |
| `:lua vim.b.codex_disable = true` | Skip future automatic requests in this buffer. Use `nil` to remove the override. Use `:CodexAuto off` to cancel work already in flight. |

This is an experimental, prompt-based predictor. Automatic requests only run in editable, named Python and Swift buffers. The 300 ms typing pause applies only to the classic package.
The editor skips binary buffers and filenames starting with `.env`. These checks cannot identify all sensitive content.
There is a rolling limit of eight automatic attempts per minute across the editor. Canceled requests can still count toward your subscription allowance. Explicit requests bypass the local cap.

**Measure on your own connection.** Trigger `Ctrl-x Ctrl-a` in a disposable file a few times. Wait for each reply before dismissing it. Compare the first and later readings in `:CodexStatus`. Timing starts when the request is dispatched, including cold startup when needed. It excludes the typing pause. If the delay is distracting, turn automatic predictions off and keep the explicit shortcuts.

### Reviewing edits

| Mode | Key | Action |
| --- | --- | --- |
| Normal | `Space an` | Ask for a related edit near the cursor now, even with automatic requests off. |
| Visual | `Space ae` | Select characters or complete lines, describe the rewrite and press Enter. Block selections are unsupported. |
| Normal | `Space af` | Ask for a fix to the highest-severity diagnostic starting on this line. |
| Normal | `Tab` / `Space aa` | Jump to the first affected line if elsewhere. When already on that line, apply the change. |
| Normal | `Space ax` | Cancel a request or discard the preview without editing. |

Original lines are highlighted and proposed lines appear below with a **+** prefix. Normal-mode Tab is temporarily mapped only for a preview and only if free. Use `Space aa` if another mapping owns Tab.
The editor discards a next-edit proposal if the original lines fail to match the buffer exactly. Moving away, editing the buffer or switching files invalidates the preview. Use `u` to undo an accepted change and `:w` to save it.

For example, select `print(total)` with `V`, press `Space ae` and enter **Format as dollars with two decimal places**. Check the proposed line before pressing Tab. This uses the configured CLI, independently of any tmux session.

### GitHub Copilot

1. Start `nix run .#copilot -- .`. The package includes the pinned [copilot.vim](config/copilot.nix) plugin, its server and Node. No separate npm install is needed. On macOS the flake verifies the official Node 22 binary for Apple Silicon or Intel against a pinned SHA-256 checksum. Linux uses the Node 22 package from Nixpkgs.
2. Run `:Copilot setup` and complete the browser sign-in. Open a Python or Swift file and run `:Copilot status` **in that buffer**.
3. In Insert mode, type a comment describing a function, start the function and pause. Look for faint text at the cursor. Wait for a useful suggestion, accept a portion or keep typing. Suggestions are probabilistic.
4. Try `:Copilot disable` to stop automatic suggestions for the session. Use `:Copilot enable` to resume. `:Copilot signout` disconnects the account. Run the default package to omit the plugin entirely.

Copilot runs automatically for [these filetypes](config/copilot.nix), including C#, Swift, Python, JavaScript, TypeScript, Go, Rust, Nix and Fish. Markdown, plain text, Git commits and `.env*` files are excluded from automatic suggestions. Local completion remains available.

Home Manager enables Codex next edits by default on Linux and Intel Macs. In Python or Swift, calculate `total = sum(prices)`, press Esc and pause for 1.1 seconds. Codex might suggest changing `print(prices)` to `print(total)`. [Review the change](#reviewing-edits) with Tab or reject with `Space ax`. Use `Space at` for Copilot and `:CodexAuto off` for Codex next edits. Disabling Copilot leaves automatic typing predictions off.
The classic package can also show faint text from the local completion menu. The Copilot variant turns off that local preview to avoid drawing it over the model prediction.

| Insert key | What it does in the Copilot package |
| --- | --- |
| `Tab` | Accept the displayed suggestion when it wins [Tab priority](#tab-priority). |
| `Ctrl-e` | Close the local menu, dismiss Copilot and cancel any manual suggestion. |
| `Alt-Right` | Accept the next word only. **Plugin** |
| `Ctrl-Alt-Right` | Accept the next line only. Use when a suggestion is visible. **Plugin** |
| `Alt-]` / `Alt-[` | Cycle forward / backward through alternatives if available. **Plugin** |
| `Alt-\` | Explicitly request a Copilot suggestion. This can work even when automatic suggestions are disabled. **Plugin** |
| `Ctrl-]` | Dismiss the Copilot suggestion. **Plugin** |

Run `:Copilot panel` to browse up to ten alternatives and press `Enter` there to accept one.
The plugin sets its own keys only when available. Terminals and tmux can consume modified arrows. Check `:verbose imap <M-Right>`.
See `:help copilot` and the [pinned plugin manual](https://github.com/github/copilot.vim/blob/a12fd5672110c8aa7e3c8419e28c96943ca179be/doc/copilot.txt).

### Codex and Claude

`NVIM_AGENT` chooses **one CLI** for the following actions in either package. Install the CLI, sign in separately and start Neovim from a shell that can find it.
With Codex, inline completions and next edits use GPT-6 Luna, including explicit requests. Fixes, rewrites and rename suggestions use GPT-6.3 Astra. Both models request Fast inference with low reasoning effort. Fast can use more of your plan allowance. Suggestions appear in full when the request finishes.

Codex keeps one [app server](https://developers.openai.com/codex/app-server/) running with a fresh ephemeral thread per request. It checks for ChatGPT authentication and declines API-key accounts. Claude starts a new process for each explicit request. Neither shares a conversation with tmux. Both support [reviewable edits](#reviewing-edits).

| Mode | Key | What happens |
| --- | --- | --- |
| Insert | `Ctrl-x Ctrl-a` | Ask for code at the cursor. Wait for the inline preview without moving. |
| Insert | `Tab` | Insert the entire current manual preview. Until then, the buffer is unchanged. |
| Insert | `Ctrl-e` | Cancel the pending job or remove the preview. Moving, typing or leaving Insert mode also invalidates stale suggestions. |
| Normal | `Space ar` | Ask for one clearer identifier under the cursor. Edit the proposed name, press `Enter` to run LSP rename or `Esc` to cancel. Requires a rename-capable server. |
| Normal | `Space cr` | Use the ordinary language server rename prompt directly. No AI request. |

For example, put the cursor on `x` in `x = average(scores)` and press `Space ar`. A proposal might be `mean_score`.
Review it before pressing `Enter`. The language server determines which references change. Review the buffers and save the changes you want.

### What leaves the editor

For the separate `/ide` command, see [Codex IDE context](#codex-ide-context).

[The CLI integration](config/inline_agent.lua) sends the filetype and a window of up to 20 lines above, the current line and 10 below. Completions mark the cursor. Next-edit requests number the lines and check the returned original text. Rewrites also include the selected text and your instruction. Fix requests include the diagnostic and targeted lines. Rename also includes the word under the cursor. This can include unsaved text and secrets.
It declines prompts over 16,000 bytes, limits inline completions to eight lines and replacements to 40 lines, rejects responses over 4,000 bytes and times out after 30 seconds. Invalid identifiers, empty responses and fenced code are rejected.

Codex starts in a temporary directory with read-only sandboxing and no interactive approvals. It requests disabled shell tools, web search, apps and plugins and an empty MCP server configuration. Claude Code runs with built-in tools disabled, strict MCP configuration and no session persistence. CLI settings and project context can still matter. These limits apply to the CLI integration, including automatic Codex requests. Copilot has its own context collection and account policies.

### Codex IDE context

Use this with a separate Codex CLI session on macOS or Linux. Both packages include it. Sharing starts off and works independently of `NVIM_AGENT` and `:CodexAuto`.

1. Start Nixvim and `codex` from the same trusted project directory in separate panes. Open an existing project file in Nixvim.
2. Run `:CodexIDE on` in Nixvim, then `/ide` in Codex. Look for **IDE context** in the Codex footer.
3. Select a few lines with `V` and leave the selection active. Switch panes and ask Codex to explain the selection. Press `Esc` in Nixvim to clear it for future prompts.
4. Use `:CodexIDE` to check the shared directory. Run `/ide` again to turn off context in Codex and `:CodexIDE off` to stop sharing from Nixvim. Quitting Nixvim also stops sharing.

While enabled, local processes running as your user can request context for that directory. Codex can include the active path, other open file paths and selected text (including unsaved changes) with each prompt. Selections over 16,000 bytes send only a range. The bridge skips files outside the project, names beginning with `.env`, special buffers and buffers marked with `:lua vim.b.codex_disable = true`. Other files may still contain secrets. The separate Codex session uses its own permissions.

The [bridge](config/codex_ide.lua) uses the [Codex CLI 0.180.0 socket protocol](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/tui/src/ide_context/ipc.rs), which may change. Only one Nixvim instance can serve the fallback socket per user and temporary directory. A running provider on the primary Codex socket takes precedence. If the connection fails, check that both panes have the same `TMPDIR` and working directory, or use the [manual handoff](#tmux-handoff).

### tmux handoff

| Mode | Key | Example result |
| --- | --- | --- |
| Normal | `Space cy` | `src/stats.py:12` |
| Visual | `Space cy` | `src/stats.py:12-24`, including both end lines |

1. Save edits that the agent needs to read from disk. Select the relevant lines with `V` and a motion.
2. Press `Space cy`. This replaces the unnamed Neovim register and, when inside tmux with `tmux` on PATH, loads the paste buffer. It copies a location only.
3. Switch panes yourself, paste with your tmux prefix followed by `]`, then type the task and send it when ready. The default tmux prefix is `Ctrl-b`. Use the same working directory in both panes so relative paths resolve.
4. Return to Neovim. Use `:checktime` to check for disk changes. Review with [Git tools](#git-and-undo) before keeping the edits. Resolve any unsaved local changes first.

Outside tmux, paste from the unnamed register with `p`. If tmux reports a failure, run `tmux show-buffer` in the shell and check `:pwd` in Neovim.

### Other options

| Desired behavior | Practical fit for this configuration |
| --- | --- |
| Dedicated GitHub predictions | [Copilot](#github-copilot) is bundled separately and supports accepting a word or line at a time. |
| Broader predictive editing | The built-in [Codex workflow](#reviewing-edits) uses a limited window of nearby lines. [Sidekick](https://github.com/folke/sidekick.nvim) offers Copilot next-edit suggestions with Neovim 0.11.2 or newer. This flake builds 0.10.2. |
| Local model predictions | [llama.vim](https://github.com/ggml-org/llama.vim) supports local fill-in-the-middle completion. It needs a model server and a plan for sharing Tab with snippets. |

Sidekick and llama.vim are not installed. [Back to keybindings](#keybindings)

## Completion and snippets

### Tab priority

In Insert or Select mode, **the first matching action wins**.

1. Insert a valid [Codex or Claude preview](#codex-and-claude). Otherwise accept a visible CursorTab suggestion on Apple Silicon.
2. Confirm an explicitly selected completion menu item.
3. Expand a matching LuaSnip trigger or jump to the next field of the active snippet.
4. Accept a visible Copilot prediction in the [optional package](#github-copilot).
5. Confirm the first item in a visible menu.
6. Fall through to the usual Tab action, typically indentation.

If both a prediction and the menu are visible, use `Ctrl-n` then `Tab` to choose the highlighted menu item, or `Ctrl-y` for the menu choice without a prior selection.
If Tab advances a placeholder, finish the snippet first.

### Completion keys

| Mode | Key | Action |
| --- | --- | --- |
| Insert / Select | `Tab` | Accept or advance according to [Tab priority](#tab-priority). |
| Insert / Select | `Shift-Tab` | Jump to the previous local snippet field, otherwise move up in a visible menu, otherwise fall through. |
| Insert | `Ctrl-n` / `Ctrl-p` | Highlight next / previous item without inserting it. |
| Insert | `Enter` | Confirm an explicit choice. With no selection, start a new line. |
| Insert | `Shift-Enter` | Confirm in replacement mode, selecting the first item if needed. Some terminals send plain Enter. |
| Insert | `Ctrl-y` | Confirm the selected menu item or the first entry. |
| Insert | `Ctrl-Space` / `Ctrl-x Ctrl-o` | Open completion manually. Try the second key sequence if tmux or the OS captures the first. |
| Insert | `Ctrl-f` / `Ctrl-d` | Scroll completion documentation forward / backward by four lines. |
| Insert | `Ctrl-e` | Abort the menu and dismiss or cancel AI suggestions. |
| Insert | `Ctrl-x Ctrl-a` | Request a [manual AI suggestion](#codex-and-claude). |

Menu labels identify the source. **[LSP]** uses a language server, **[Path]** completes filesystem paths, **[Snippet]** expands templates and **[Buffer]** suggests words from the buffer.
Snippets start matching after two characters. Buffer words are a fallback after four. The menu shows up to ten items.
Signature help can appear while typing a call. It yields to the menu so documentation stays readable.

## Language tools

These Normal-mode shortcuts are registered when an LSP client attaches, except the independently configured inlay and formatting keys. Available operations depend on the server for the current file.

| Key | Action |
| --- | --- |
| `gd` / `gD` | Go to definition / declaration. |
| `gI` / `gT` | Find implementations / go to type definition. |
| `gr` | List references to the symbol under the cursor. |
| `K` | Show hover information, often documentation or type details. |
| `Ctrl-k` | Show signature help for the current call. |
| `Space cw` | Query symbols across the workspace. |
| `Space cr` | Rename the symbol using a name you provide. See also [Space ar](#codex-and-claude). |
| `Space ca` | Request code actions, such as an available quick fix. |
| `Space ci` | Toggle inlay hints in this buffer when the server provides them. |
| `Space cd` | Show diagnostics for the current line in a floating window. |
| `[d` / `]d` | Go to the previous / next diagnostic. |
| `Space mp` | Format with Conform. Also works in Visual mode for a range where supported. Three-second timeout. |

Formatting runs on demand by default. Review the result before saving. `:ConformInfo` shows which formatter will run.
For a quick type-checking exercise in Python, write `count: int = "two"`, wait for the diagnostic, then use `Space cd`.
Press `gb` after a jump to return to the previous location.

### Python

[BasedPyright and Ruff](config/lsp.nix) ship with the editor. BasedPyright provides standard type checking for open files, hover, navigation, auto-import completions and renaming.
Ruff owns linting and unused import reports. `Space mp` sorts imports with Ruff, then runs the Ruff formatter.

Open the file inside its project. If the detected project root contains an executable `.venv/bin/python`, it wins over `$VIRTUAL_ENV/bin/python`.
Otherwise the server uses its normal interpreter discovery. For a session override try `:PyrightSetPythonPath /absolute/path/to/python`.
Use `:LspInfo` to check the project root and both clients. An auto-import completion may also add an import near the top of the file.

### Swift

Neovim uses `sourcekit-lsp` from PATH, falling back to `xcrun sourcekit-lsp` if available.
On macOS check `xcrun --find sourcekit-lsp`. On Linux check `command -v sourcekit-lsp`. If only `swift` is on PATH, the editor also looks beside the resolved Swift executable.
For formatting, put `swift-format` on PATH. Conform can fall back to LSP formatting when the formatter is missing and the server supports it.

- **SwiftPM** — open a file in the package containing `Package.swift` and run `swift build` at the package root to populate the index.
- **Xcode** — build your scheme with the intended SDK. For a project that needs build settings outside Xcode, configure [xcode-build-server](https://github.com/SolaWing/xcode-build-server) and check for `buildServer.json`.
- **Standalone file** — completion can work with limited project navigation. Try `let city = "Kyoto"`, then `city.upperc` and select `uppercased`.

Swift buffers use two-space indentation. Type `funca`, press `Tab`, enter `loadTrip`, press `Tab`, enter `id: Int`, press `Tab`, enter `-> Trip ` including the trailing space and press `Tab` to reach the body.

### Swift snippets

These are the ten triggers in [swift.snippets](config/snippets/swift.snippets). Expand with `Tab` in Insert mode. The bundled friendly-snippets collection provides additional templates.

| Trigger | Expansion and field order |
| --- | --- |
| `pub` / `priv` | Insert `public ` / `private ` and place the cursor after the space. |
| `if` | Condition → body → after the closing brace. |
| `ifl` | `if let` binding → expression → body → end. |
| `ifcl` | `if case let` pattern → expression → body → end. |
| `func` | Function name → parameters → optional return clause → body. |
| `funca` | Same fields with `async` before the return clause. |
| `guard` / `guardl` | `guard` / `guard let` condition → `else` body → end. |
| `main` | `@main` public struct name, initially `App` → static main body → end. |

### Other languages

The config also starts `lua_ls` for Lua and `clangd` for C-family projects. SourceKit is enabled for Swift, Objective-C and Objective-C++.
Nix uses nil and nixfmt. C/C++ uses clang-format and clangd with background indexing and clang-tidy. Go, Rust, TypeScript, Bash and YAML servers start when their executables are on PATH at startup. Check `:ConformInfo` for executable availability.
Tree-sitter provides highlighting and indentation, plus up to two lines of enclosing context. The flake supplies its grammars.

[Back to keybindings](#keybindings)

## Projects and actions

Use `Space fp` to return to a project. It opens the last ordinary file you visited, or Oil if there is no readable file. Explicit `nvim .` always opens Oil. Explicit filenames take priority. Lualine displays the active root's name and flags external files. Your shell, other panes, tabs and running processes stay where you left them.

Startup checks the initial path's ancestors. A remembered manual root takes priority, followed by the closest Git worktree (including a .git file) and then the nearest supported project marker. Standalone files and ordinary directories work without a project. Detection stops before your home directory and the filesystem root. Opening another file, a dependency or a definition keeps the project stable. Project changes set the editor working directory for Harpoon, turn off active Codex IDE sharing and pause automatic Codex requests. Re-enable them only in a trusted workspace. Existing buffers stay open. If there are unsaved files you can keep, save or cancel.

Package selection follows the current file inside that root. Markers include pyproject.toml, setup.py, Package.swift, Xcode projects and workspaces, CMakeLists.txt, compile_commands.json, flake.nix, Cargo.toml, go.mod, go.work, package.json and build.zig. Language servers retain their own workspace rules. For example, in a Git monorepo `Space /` searches the repository while `Space f/` searches the nearest Python package. Search falls back to the working directory without a project and refuses a whole-home or filesystem-root search.

| Keys or command | Action |
| --- | --- |
| `Space fp` / `:Project` | Pick a pinned or recent project. Also checks up to 40 recent Zoxide directories when available. |
| `:ProjectRoot` / `:ProjectRoot /path` | Show the root or set a temporary root. Use `:ProjectRoot! /path` to remember a manual boundary. |
| `:ProjectHere` / `:ProjectHere!` | Use the file's parent or current Oil directory temporarily / remember it. |
| `:ProjectClear` / `:ProjectDetect` | Return to standalone mode / detect again from here. |
| `:ProjectPin` / `:ProjectForget` | Toggle a pin / forget local preferences and recent entry after confirmation. Keeps notes and Harpoon marks. Zoxide can still suggest the directory. |
| `:ProjectSettings` | Toggle formatting, diagnostic lines or pinning. |
| `Space ph` / `:ProjectHealth` | Inspect project, package, attached servers, environment and available tools. Press q to close. |
| `Space .` | Open a Markdown scratchpad. Save with `:w` or save and close with `q`. Standalone files share a general pad. |
| `Space P` / `Space Enter` | Search commands and actions / choose an action for this file, language or diagnostic. Pause after `Space` for Which-key. |
| `Space f/` / `Space f.` / `Space fw` | Search package contents / find files beside this file / search the project for this word. |
| `Space co` / `Space cp` | Search document symbols / preview the first definition in a float. |
| `Space ee` / `Space ef` | Toggle Trouble for reported diagnostics / current buffer. |
| `Space eq` / `Space el` | Quickfix / location list. |
| `Space er` / `Space es` | References / symbols. |
| `Space ud` / `:DiagnosticLines` | Toggle up to four temporary lines below the current line. Hidden while inserting. |
| `Space uf` / `:FormatOnSave` | Toggle synchronous formatting on save with a 1.2 second timeout. Off by default. |
| `Space un` / `:NotificationHistory` | Search the last 100 notifications in this editor process. Use :messages for editor messages. |
| `Space uz` / `Space ui` | Zen mode / Chafa image preview from Oil, an open image or a local path under the cursor. |
| `Space uu` | Undo tree. This replaces the former Space u mapping. |

Project data lives under `stdpath("state")/projects/<hash>/` on the current machine. The hash uses the canonical directory, so worktrees are separate. The editor keeps a small state.json and a scratch.md when used. Existing Harpoon data, persistent undo and ShaDa cursor marks use their regular stores. No project settings file is created in your repository. Open buffers and layouts are never replayed by the launcher. Treat notes as ordinary plaintext files.

### Structural editing

| Keys | Action |
| --- | --- |
| `af` / `if` | Function including signature / body, e.g. vaf or cif. |
| `ac` / `ic` | Class / class body. |
| `aa` / `ia` | Argument with surroundings / argument contents. |
| `]f` / `[f` / `]a` / `[a` | Next / previous function or argument. |
| `Space >` / `Space <` | Swap with next / previous argument. |
| `gS` | Split or join a bracketed expression using mini.splitjoin. |

Objects depend on the language's Tree-sitter queries. Indentation is inferred on read with EditorConfig taking precedence. The active indentation scope and color literals in supported filetypes are highlighted. Files larger than 1 MiB open as bigfile with reduced tooling, including disabled completion and automatic suggestions.

### Surround text

Press `s` without Space and pause for the which-key menu. In Normal mode, type `sa`, a motion or text object, then the delimiter. In Visual mode, select the text first and type `sa` followed by the delimiter.

With the cursor on `y` in `x + y`, try one of these. The `_` motion after `sa` takes the line and preserves indentation. On its own in Normal mode, `_` still switches buffers.

| Keys | Result |
| --- | --- |
| `sa_)` / `sa_(` | `(x + y)` / `( x + y )` |
| `sa_"` / `sa_}` | `"x + y"` / `{x + y}` |
| `saiw]` | `x + [y]` |

In `result = x + y`, start on `y` and type `v2bsa)` to get `result = (x + y)`. The `v2b` selects back to `x`. Use a closing bracket for a tight fit or an opening bracket for spaces inside.

| Keys | Action |
| --- | --- |
| `s` | Show surround actions. To substitute a character use `cl` in Normal mode or `c` for a Visual selection. |
| `sa` | Add a pair in Normal or Visual mode. |
| `sd` / `sr` | Delete / replace a pair. Inside parentheses, `sd)` removes them and `sr)"` changes them to double quotes. |
| `sf` / `sF` / `sh` | Jump to the right / left delimiter or highlight the pair. Follow with its identifier, e.g. `sh)`. |
| `sn` | Change how many neighboring lines mini.surround searches (default 20). |

If only the last word changes, check the selection before pressing `sa`. If the menu hasn't loaded yet, type the full sequence together. See `:help mini.surround` for more pairs and search options.

### Running tests

Only run tests and build commands in trusted projects. Neotest loads on demand for Python and Go. Supply the test environment yourself, for example pytest in the package's .venv. A selected test can execute code in the checkout.

| Keys | Action |
| --- | --- |
| `Space rn` / `Space rf` | Nearest test / file in Python or Go. |
| `Space ra` | Test package. Python and Go use Neotest. SwiftPM, Nix, Rust and C/C++ use swift test, nix flake check, cargo test or ctest in the package root. CTest needs a configured build there. |
| `Space rl` | Rerun the last target for this project. A nearest test reopens the saved file and line. |
| `Space rs` / `Space ro` / `Space rw` | Neotest summary / output / toggle file watch. |
| `Space rP` | Run a project check asynchronously. Python runs BasedPyright, Go runs go test ./..., other supported languages run the native command from the project root. Inspect quickfix with Space eq. |

### Reviewing changes

| Keys | Action |
| --- | --- |
| `]h` / `[h` | Next / previous Git hunk. |
| `Space gp` / `Space ga` / `Space gr` | Preview / stage / discard after confirmation. Visual Space ga stages a range. |
| `Space gb` / `Space gd` / `Space gl` | Blame line / diff file / file history. |
| `Space gv` / `Space gx` | Open / close Diffview. Use :DiffviewOpen main...HEAD for a branch comparison. |
| `Space gg` / `Space gw` | Open LazyGit / switch to another existing worktree. |
| `Space gB` | Open the current line at HEAD on the GitHub origin. Local edits can shift line numbers. |


## Telescope

All keys here start in Normal mode. Telescope searches from the working directory unless the picker selects a different scope.
Use `:pwd` to check where you are. Live grep requires `rg` (ripgrep) on PATH. Git pickers require Git and a repository.

| Key | Picker |
| --- | --- |
| `Space Space` / `Space ff` | Find files by name. |
| `Ctrl-p` | Find Git files. In Insert mode the same chord selects the previous completion. |
| `Space /` | Search file contents with live grep. |
| `Space b` / `Space fb` | List open buffers. |
| `Space fr` | Recent files. |
| `Space sb` | Fuzzy search lines in this buffer. |
| `Space gc` / `Space gs` | Git commits / Git status. |
| `Space :` / `Space sc` | Command history. |
| `Space sC` | Available commands. |
| `Space ai` | [Intelligence](#intelligence) settings and shortcuts. Also available in Visual mode. |
| `Space sk` | Search mappings by key or description. |
| `Space sm` / `Space sM` | Marks / system manual pages. |
| `Space sh` | Search help tags. |
| `Space sH` | Highlight groups. |
| `Space sR` | Resume the previous picker. |
| `Space uC` | Preview and select a colorscheme. |

**Inside a picker** (plugin defaults), type to filter. Use `Ctrl-n` / `Ctrl-p` to move, `Enter` to choose, `Ctrl-x` / `Ctrl-v` to open in a horizontal / vertical split, `Ctrl-t` to open in a tab and `Ctrl-c` to cancel from Insert mode. Press `Esc` to enter Normal mode in the picker, then `?` for its own keys.

## Oil

In a file, press `-` to open the parent directory in the current window. Dotfiles are visible by default.
Oil lets you edit names and paths like text. **Writing an Oil buffer can rename, move or delete real files.** Review the operation list before confirming.

| Key in Oil | Action |
| --- | --- |
| `Space qq` | Close Oil and return to the original buffer. This is the custom Oil binding. |
| `Enter` / `-` / `_` | Open entry / go to parent / open Neovim's working directory. |
| `Ctrl-s` / `Ctrl-h` / `Ctrl-t` | Open vertically / horizontally / in a new tab. |
| `Ctrl-p` / `Ctrl-l` / `Ctrl-c` | Toggle preview / refresh / close Oil. |
| `g.` / `gs` | Toggle hidden entries / change the sort order. |
| `gx` / `g\` | Open externally / switch between the directory and its trash view. |
| Backtick / `~` | Set working directory globally / for this tab. |
| `g?` | Show Oil's current mappings. All rows after `Space qq` are plugin defaults. |

## Harpoon

Use the first four marks for files you switch between repeatedly. These slots belong to Harpoon and are separate from tabs and the buffer line.

| Key | Action |
| --- | --- |
| `Space ha` | Add the current file. |
| `Space hm` | Toggle the quick menu to inspect or reorder marks. |
| `Space h1` / `Space h2` / `Space h3` / `Space h4` | Jump directly to slot 1 / 2 / 3 / 4. |

## Movement and editing

Line numbers align on the right in files, Oil and scrollback. In Normal and Visual modes, the current line shows its absolute number. Other lines show their distance from the cursor. If the line you want is marked `5` above the cursor, press `5k`. Insert and Replace modes show absolute numbers throughout the active split. Leave either mode to restore relative numbers.

| Mode | Key | Action |
| --- | --- | --- |
| Normal, Visual, Select, operator-pending | `-` | Open Oil. Inside Oil this goes up one directory. |
| Normal | `_` / `Esc [ _` | Switch to the alternate buffer (`:b#`). Inside Oil, `_` opens the working directory. |
| Normal | `gb` | Jump back in the jump list (`Ctrl-o`), including across file navigation. |
| Normal | `Alt-o` / `Esc [ o` | Toggle counterpart header and implementation with `:Ouroboros`. The command loads in C and C++ buffers. |
| Normal / Visual / Select | `Cmd-j` / `Alt-j` / `Esc [ j` | Move half a page down and center the cursor. |
| Normal / Visual / Select | `Cmd-k` / `Alt-k` / `Esc [ k` | Move half a page up and center the cursor. |
| Normal | `n` / `N` | Repeat search in the same / opposite direction and recenter. |
| Visual / Select | `J` / `K` | Move selected lines down / up one line, reindent and reselect. |
| Visual | `Space p` | Replace the selection without overwriting the paste register with the removed text. |
| Normal / Visual / Select | `Space d` | Delete to the black-hole register. In Normal mode follow with a motion, e.g. `Space diw` deletes the inner word. |
| Normal | `Space x` | Run `chmod +x` on the current file. This changes filesystem permissions. |
| Normal | `gf` | [Follow a Markdown link](#following-links-and-finding-sections) or open the file under the cursor. Use `:normal! gf` to force ordinary file lookup. |

**Line numbers.** The current line shows its absolute number. Modicator colors it to match Lualine’s mode indicator. Other lines show their distance from the cursor.

**Other defaults.** The editor keeps eight lines of scroll context where possible, uses persistent undo, searches incrementally and enables US English spelling.
Use `]s` / `[s` for spelling issues, `z=` for suggestions and `:setlocal nospell` to turn checking off in this buffer (built-in).
Neovim 0.10 provides `gcc` for line comments and Visual `gc` for a selection.
Auto-pairs handles brackets and quotes as you type. Defaults are two spaces with expanded tabs, subject to filetype settings.

## Splits and terminal

Use Space for editor splits and Ctrl-Space for tmux panes. With the paired Home Manager bindings, Cmd-Shift-H/J/K/L moves through editor windows then crosses the outer edge into tmux. With multiple editor splits, movement wraps to the opposite split along the same axis outside tmux and in zoomed or single-pane tmux windows. When the active Neovim tab shows one window, the movement keys can unzoom tmux and focus another pane. Floating pickers keep focus. SSH and unpaired editors retain native tmux navigation.

| Mode | Key | Action |
| --- | --- | --- |
| Normal | `Space -` / `Space \|` | Split horizontally / vertically. |
| Normal | `Space \` / `Space _` | Full-height right split / full-width bottom split. |
| Normal | `Space H` / `Space J` / `Space K` / `Space L` | Move the divider five cells left / down / up / right. Repeat H/J/K/L without Space within half a second. |
| Normal, Insert, Visual, Terminal | `Alt-H` / `Alt-J` / `Alt-K` / `Alt-L` | Focus left / below / above / right. Use uppercase letters. |
| Normal | `Cmd-P` in Ghostty / `Alt-p` / `Space z` | Toggle editor zoom with `:ZoomWinTabToggle`. Use `Cmd-Shift-P` for tmux. |
| Normal | `Ctrl-w o` / `Ctrl-w Ctrl-o` | ZoomWinTab plugin aliases for zoom. |
| Terminal | `Esc` | Leave terminal input mode without stopping the shell. Press `i` to type into it again. |

**Try it in Ghostty** Open a right split with `Space |`. Press `Space H H H L` to slide the divider left three times and back once. Each press restarts the half-second timer. Pause or press another key to return to ordinary commands. The direction stays the same from either side.

Press `Cmd-Shift-P` to zoom the tmux pane. From the rightmost split, press `Cmd-Shift-L` to wrap to the leftmost split. Press `Cmd-P` to zoom just that split and again to restore the editor layout. The tmux pane stays zoomed throughout.

**If movement skips the editor** After rebuilding the paired Home Manager config, press `Ctrl-Space` then `r` in the running tmux server and reopen Nixvim. The new bindings use the editor's process ID, so a shell or launcher name in tmux no longer prevents movement.

Use `:terminal` to start a shell. Built-in fallbacks are `Ctrl-w s` / `Ctrl-w v` to split and `Ctrl-w h` / `Ctrl-w j` / `Ctrl-w k` / `Ctrl-w l` to move.
The lowercase `Alt-j` and `Alt-k` shortcuts scroll. The uppercase versions move between windows.
Command chords and literal escape sequences depend on your terminal settings. This repo does not install terminal or tmux remaps.

## Scrollback viewer

Scrollback uses the same [relative line numbers](#movement-and-editing) as the editor. The snapshot is read-only. The numbers are separate from the text you copy.

In tmux with the [paired Home Manager configuration](https://github.com/n4226/home-manager-config), press `Ctrl-Space` then `v` or use `Cmd-Shift-U` in Ghostty on macOS. The viewer takes the original split while the job continues in a temporary `live` window. Leave that window open. Press `q` or `Y` in the viewer to restore the job. Reopen the viewer to refresh the text.

Try it from this checkout before activating either configuration.

```sh
printf 'building\nerror in main.py\ndone\n' | NVIM_SCROLLBACK=1 nix run . -- -
```

Type `?error` and press Enter. Press `V` then `Y` to copy the whole line and quit.

| Mode | Key | Action |
| --- | --- | --- |
| Normal | `h` / `j` / `k` / `l` | Move left / down / up / right. |
| Normal | `Ctrl-u` / `Ctrl-d` | Move half a page up / down. The usual [centered shortcuts](#movement-and-editing) work too. |
| Normal | `gg` / `G` | Jump to the beginning / end. |
| Normal | `/` / `?` / `n` / `N` | Search forward / backward or repeat in the same / opposite direction. |
| Normal | `v` / `V` | Select characters / lines. |
| Visual | `y` / `Y` | Copy to the system clipboard and stay / copy and close. |
| Normal | `Y` | Copy the current line and close. |
| Normal or Visual in paired tmux | `Cmd-Shift-H/J/K/L` or click a pane | Switch panes. Return to the same cursor position and selection. |
| Normal or Visual in paired tmux | `Cmd-Shift-P` / `Alt-P` / `Ctrl-Space z` | Toggle pane zoom. Search and selection survive. The pane keeps its zoom when you close the viewer. |
| Normal or Visual | `q` | Close the viewer. |

The viewer keeps the terminal background, RGB colors and indexed colors. The first 16 colors match the paired Ghostty Elementary theme. Search and Visual selections use Tokyo Night highlights. Yanks copy plain text without formatting codes.

**Clipboard.** The viewer sets `clipboard=unnamedplus` so ordinary yanks such as `yy` copy to the system clipboard. On macOS, use `Cmd-V` to paste after closing the viewer. This replaces your previous clipboard contents. Normal editing sessions keep their own settings.

Only `NVIM_SCROLLBACK=1` enables this mode. Scope it to the viewer command. It skips filetype detection, modelines, swap, persistent undo, ShaDa and editor plugins including LSP, completion, Tree-sitter, Oil and AI integrations. The buffer is read-only and writes are disabled.

If the status line lacks **SCROLLBACK**, check which `nvim` tmux runs. After activating both configurations, reload Ghostty and press `Ctrl-Space r` in tmux. For clipboard problems, check `pbcopy` on macOS or `wl-copy` / `xclip` on Linux.

## Tabs

A tab is a window layout. The top buffer line lists open files. Use [Telescope buffers](#telescope) to switch files independently of the layout.

| Key | Action |
| --- | --- |
| `Space tn` | Open a new tab. |
| `Space td` | Close the current tab. |
| `Space ts` / `Space tp` | Move to the next / previous tab. |

## Git and undo

| Key or command | Action |
| --- | --- |
| `Space gs` / `Space gc` | Open Telescope status / commit history. |
| `:Git` / `:Gdiffsplit` | Open Fugitive status / compare the current file with the index. |
| `:Gitsigns preview_hunk` | Preview the change at the cursor. Gitsigns also marks changes in the sign column. |
| `u` / `Ctrl-r` | Undo / redo (built-in Normal mode). |

[Back to keybindings](#keybindings)

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| No automatic Codex suggestions | In the Copilot package only next edits run automatically. After switching projects, re-enable them in a trusted workspace. Run `:CodexStatus`. Check `NVIM_AGENT=codex`, `:CodexAuto on`, filetype and whether a menu or snippet is active. Try `Ctrl-x Ctrl-a` explicitly. |
| Codex paused or login failed | Check `codex login status` and test a short request in the CLI. If the session expired, sign in with ChatGPT again. Run `:CodexAuto off` then `:CodexAuto on` to restart. |
| I see a menu but no Copilot suggestions | Run `:echo exists(':Copilot')`. Zero means this session has no Copilot command. Start the [optional package](#github-copilot), then check `:set filetype?` and `:Copilot status`. |
| I set `NVIM_AGENT` and nothing appeared | This variable enables [explicit requests](#codex-and-claude). Check `:echo $NVIM_AGENT`, `:echo executable('codex')` or `:echo executable('claude')` and CLI login in the launching shell. Try `Ctrl-x Ctrl-a` and pause. |
| Tab chose a different completion | Check [Tab priority](#tab-priority). Use `Ctrl-y` to pick from the menu or `Ctrl-e` to clear suggestions. |
| No methods, rename or diagnostics | Check `:set filetype?`, `:LspInfo` and `:CmpStatus`. Verify the [Python interpreter](#python) or [Swift toolchain](#swift). A server may support only some operations. |
| Formatting has no effect | Check `:ConformInfo`, formatter availability and `:messages`. Try the entire buffer before testing a range. |
| Live grep fails | Run `:echo executable('rg')`. If it returns 0, put ripgrep on PATH before launching Neovim. |
| An Alt or Cmd key disappears in tmux | Try it outside tmux. In Insert mode press `Ctrl-v` then the chord to see what reaches Neovim. Undo any inserted text. Try the [built-in alternatives](#splits-and-terminal). |
| Help or file navigation opens the wrong thing | [Space sh](#telescope) searches help. [Oil](#oil) overrides `_` and `Ctrl-p` locally. For [Markdown links](#following-links-and-finding-sections), check `:set filetype?` shows `markdown` and `:verbose nmap gf` shows the buffer mapping. |

### Markdown looks unchanged

In the affected window, press `Esc` and run these commands.

```vim
:echo &filetype exists(':RenderMarkdown')
:verbose nmap <Space>mr
:RenderMarkdown toggle
```

- Expect `markdown 2`. A zero means the renderer command is missing. Compare `:echo v:progpath` with a fresh `nix run .#default -- MANUAL.md` from the checkout. If you use a Nix profile or Home Manager, update the package that supplies your usual editor.
- The mapping should show `<Cmd>RenderMarkdown toggle<CR>`. If the direct command works, check the mapping in this Markdown buffer and press Space, m, r in sequence.
- If the command runs but the view stays raw, check `:messages` and `:checkhealth render-markdown`. The renderer skips diff windows and horizontally scrolled views. Try `gg0` in a regular window and `:RenderMarkdown enable`.

### Inspect a mapping

Run these in the affected buffer. Enter Insert mode once first to initialize completion mappings, then press `Esc`.
A space in a mapping query can be written as `<Space>`. Use `:messages` for recent errors.

```vim
:verbose nmap <Space>sh
:verbose nmap gf
:verbose imap <Tab>
:verbose imap <C-x><C-a>
:verbose imap <M-Right>
:verbose xmap <Space>cy
:verbose smap <S-Tab>
:verbose tmap <Esc>
```

The commands inspect Normal, Insert, Visual, Select and Terminal mappings. A buffer-local mapping can override a global mapping.
For example, compare `:verbose nmap <C-p>` in a Python file and an Oil buffer.

## Source index

| Change | Edit |
| --- | --- |
| Package variants, platforms and flake inputs | [flake.nix](flake.nix) · [flake.lock](flake.lock) |
| Markdown rendering and link navigation | [default.nix](config/default.nix) · [markdown.lua](config/markdown.lua) · [renderer fixes](config/render-markdown.patch) |
| Core options, theme, Oil, movement, tabs, terminal Esc | [default.nix](config/default.nix) |
| Menu, signature help, completion priority and snippet loading | [completion.nix](config/completion.nix) · [Swift snippets](config/snippets/swift.snippets) |
| Servers, diagnostics, Tree-sitter and formatting | [lsp.nix](config/lsp.nix) |
| Copilot version, Node and automatic filetypes | [copilot.nix](config/copilot.nix) |
| CLI commands, prompt, cancellation, rename and tmux | [inline_agent.lua](config/inline_agent.lua) · [agent.nix](config/agent.nix) |
| Intelligence picker and settings | [intelligence.lua](config/intelligence.lua) · [agent.nix](config/agent.nix) |
| Codex CLI `/ide` context | [codex_ide.lua](config/codex_ide.lua) |
| Codex protocol, diff previews and reviewed replacements | [codex_inline.lua](config/codex_inline.lua) · [inline_edit.lua](config/inline_edit.lua) |
| Project roots, package scope and storage | [projects.lua](config/projects.lua) |
| Actions, tests and Git review | [actions.lua](config/actions.lua) · [checks.lua](config/checks.lua) · [review.lua](config/review.lua) |
| Editor UI and tmux navigation | [workbench.nix](config/workbench.nix) · [workbench.lua](config/workbench.lua) · [panes.lua](config/panes.lua) |
| Picker bindings, marks and window layout | [telescope.nix](config/telescope.nix) · [harpoon.nix](config/harpoon.nix) · [split_cmds.nix](config/split_cmds.nix) |
| Moving lines, registers, chmod, undo and Git | [convienience_keymaps.nix](config/convienience_keymaps.nix) · [undotree.nix](config/undotree.nix) · [git.nix](config/git.nix) |
| Buffer line, spelling and disabled notes plugin | [bufferline.nix](config/bufferline.nix) · [spellcheck.nix](config/spellcheck.nix) · [obsidian.nix](config/obsidian.nix) |

## Checks

The [GitHub Actions workflow](.github/workflows/nixvim.yml) builds the default, classic and Copilot packages on macOS and Linux and runs the tests below with Swift. From the checkout, with Nix flakes enabled, run the checks relevant to your change.

```sh
python3 tests/manual.py
nix flake check
nix build .#default --no-link
nix build .#classic
nix build .#copilot --out-link result-copilot
uv run --with pynvim python tests/editor.py ./result/bin/nvim --swift
uv run --with pynvim python tests/editor.py ./result-copilot/bin/nvim --copilot
uv run --with pynvim --with pytest python tests/projects.py ./result/bin/nvim
```

The [project checks](tests/projects.py) create a temporary Git repository, run pytest through Neotest and exercise project switching, split creation, the pickers, diagnostics, Harpoon, scratchpads and large-file mode.

Omit `--swift` on hosts without a Swift toolchain. The [editor test](tests/editor.py) creates temporary files, uses real language servers and simulates CLI responses.
The [test server](tests/fake_codex.py) exercises the stdio protocol, cancellation, automatic predictions, login checks and diff review. The editor tests check the Intelligence picker, provider switching, Visual rewrites, IDE context over a local socket, project filtering, live selections, table alignment in Normal, Insert and Visual modes, toggling across notes, Markdown navigation, completion, Tab, diagnostics, import sorting, formatting, stale results and rename confirmation. It does not test authenticated model quality.

For a live provider check, use a disposable example containing no sensitive code.
Try the [Codex exercise](#automatic-inline-completion) or the [Copilot exercise](#github-copilot) in both Python and Swift. Verify partial acceptance and dismissal, then switch to a Markdown buffer and check `:Copilot status`.
For each CLI you use, verify [preview, cancellation and rename](#codex-and-claude) with that provider selected. Check the copied range with `tmux show-buffer`.

## Updating this manual

For local editor or flake changes, update one `## Unreleased` section at the top of [the changelog](CHANGELOG.md).
Show what to try, which keys moved and any setup required. Run `python3 tests/changelog.py --local`.
When opening a PR, rename that section to `## PR N`, link the PR and run `python3 tests/changelog.py N` with the real number. Update the same entry during review.

This Markdown file is the editable reference. Keep the [README](README.md) short and link here for details.

1. Update the table for the affected mode, including any conflicting bindings, provider requirements and fallback. Keep the key itself in backticks in a table cell. List aliases separately in the same cell.
2. If a heading changes, update links here and in the README. Use relative source paths so links work on a PR branch.
3. Run [the checks](#checks). The [manual checker](tests/manual.py) checks local links, headings and coverage of recognizable Nix and Lua key declarations and Swift triggers. It cannot determine effective runtime priority. Inspect the live mapping in the affected mode and buffer.
4. Include a short reproducible example in the PR and say which providers and platforms you actually tested.

[Back to keybindings](#keybindings) · [Back to start](#nixvim-manual)
