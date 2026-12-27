# Michael's Nixvim config

**[Open the manual](MANUAL.md)** · [Keybindings](MANUAL.md#keybindings) · [Python](MANUAL.md#python) · [Swift](MANUAL.md#swift) · [AI and tmux](MANUAL.md#ai-and-tmux) · [Checks](MANUAL.md#checks)

Choose how you want to complete code. These commands run from a checkout of this flake.

| Run | What happens as you type |
| --- | --- |
| `nix run . -- .` | Local language servers, snippets, paths and buffer words. No AI account needed. |
| `nix run .#copilot -- .` | Also offers automatic inline GitHub Copilot suggestions in Python and Swift. Run `:Copilot setup` once, then `:Copilot status`. |
| `NVIM_AGENT=codex nix run .#copilot -- .` | Same automatic Copilot suggestions, plus explicit requests to Codex. Substitute `claude` for Claude Code. |

Both packages support [on-demand CLI requests](MANUAL.md#codex-and-claude). Set `NVIM_AGENT` only if you want them.
Use **Tab** to accept a suggestion, **Ctrl-e** to dismiss it and **Space sk** in Normal mode to look up shortcuts.
Keep a full agent in another tmux pane and use **Space cy** to [copy a file reference](MANUAL.md#tmux-handoff).

From another project directory, try the branch without installing it.

```sh
nix run github:n4226/nixvimConfig/autocomplete -- .
# Or, with automatic AI suggestions
nix run github:n4226/nixvimConfig/autocomplete#copilot -- .
```

See [setup and privacy](MANUAL.md#start-here) before enabling providers, and the [maintenance checklist](MANUAL.md#updating-this-manual) when changing the config.
