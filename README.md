# Michael's Nixvim config

**[Open the manual](MANUAL.md)** · [Keybindings](MANUAL.md#keybindings) · [Python](MANUAL.md#python) · [Swift](MANUAL.md#swift) · [AI and tmux](MANUAL.md#ai-and-tmux) · [Checks](MANUAL.md#checks)

## Try Codex predictions

Install the [Codex CLI](https://developers.openai.com/codex/cli/), run `codex login` and sign in with ChatGPT. From a trusted project, run the branch with both switches to opt into automatic requests.

```sh
NVIM_AGENT=codex NVIM_CODEX_AUTO=1 nix run github:n4226/nixvimConfig/autocomplete -- .
```

Pause while typing Python or Swift for an inline prediction. **Tab** accepts and **Ctrl-e** dismisses.
Leave Insert mode after an edit to get a [related change](MANUAL.md#reviewing-edits).
Use **Tab** to jump to a different line, then **Tab** again to apply. **Space ax** rejects.
Select code and press **Space ae** to rewrite it, or **Space af** to propose a diagnostic fix.
Keep the full agent in tmux and press **Space cy** to [copy a file reference](MANUAL.md#tmux-handoff).

Automatic predictions send nearby code and count towards Codex usage. They are experimental.
Run `:CodexStatus` for timings or `:CodexAuto off` to stop. Read [what leaves the editor](MANUAL.md#what-leaves-the-editor).

## Launch options

From this config checkout, choose one of the following.

| Run | Behavior |
| --- | --- |
| `nix run . -- .` | Local language servers, snippets, paths and buffer words. No AI account required. |
| `NVIM_AGENT=codex nix run . -- .` | Explicit Codex requests. Use `:CodexAuto on` to enable automatic predictions for this session. |
| `NVIM_AGENT=claude nix run . -- .` | Explicit Claude Code requests. |
| `nix run .#copilot -- .` | Automatic GitHub Copilot suggestions. Run `:Copilot setup` once. |

Both packages support [manual requests](MANUAL.md#codex-and-claude). Only the default package supports automatic Codex requests.
Use **Space sk** to look up shortcuts. See the [maintenance checklist](MANUAL.md#updating-this-manual) when changing the config.
