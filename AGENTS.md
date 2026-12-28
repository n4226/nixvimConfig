# Paired macOS development

- This editor checkout lives at `~/code/nixvimConfig`. Home Manager consumes it as `nixvim-flake` from a separate repo at `/etc/nix-darwin`. See `/etc/nix-darwin/MANUAL.md` under “Develop both repos on macOS”.
- For paired changes, read both repos' `AGENTS.md` and check both Git statuses. Keep editor changes here and Fish, tmux and Ghostty changes in Home Manager. Keep diffs and commits separate.
- `codex-nix` starts a fresh CLI session with both roots. Do not launch a nested agent to gain access.
- Work locally by default on the current branches. Track new files imported by Nix with `git add` so the flakes can see them. Leave unrelated changes alone.
- Build the local pair with `fish -c 'rebuild-dev'` and run the relevant tests in both repos. This build overrides the pin without changing lockfiles or activating the system. Use `rebuild-dev switch` only when the user requests activation.
- Wait for the user to request commits, pushes, PRs or release. Keep work local during feedback and testing. A changelog entry never requires publishing anything on its own.

## Local notes and release

- For changes needing release notes, prepend one `## Unreleased` section to each affected CHANGELOG.md. Update that same section on follow-ups and keep older entries. Run `python3 tests/changelog.py --local` in each affected repo. Skip PR numbers, PR links and draft PRs during local work.
- When the user requests a PR, use its real number and link. Open a draft if needed, rename the local section to `## PR N`, add the PR and companion links when available, then run `python3 tests/changelog.py N`. Keep updating that section during review. Report tested platforms and outstanding checks. For a direct commit without a PR, keep `## Unreleased` until a PR exists.
- For a paired release, land Nixvim first. In Home Manager update only `nixvim-flake` with `nix flake update nixvim-flake`. Verify the locked revision matches the published editor commit, build without the local override and rerun paired navigation with the pinned editor before committing Home Manager. Keep local paths out of both flakes and lockfiles.

# Keeping Nixvim easy to learn

Before opening or updating a PR, read README.md, MANUAL.md and the top of CHANGELOG.md. Check the full diff against the target branch, including follow-up commits.

- Add release notes for changes under config/ or to flake.nix or flake.lock.
- Write for the person using the editor. Give a short title, a concrete thing to try, and a scannable table of new or changed keys and commands. Show old → new bindings, modes, prerequisites, scope, defaults and companion PRs where relevant. For an internal update without a visible change, say so briefly. Keep test logs out of the changelog.
- Maintain MANUAL.md as the current reference. Update affected key tables, usage, alternatives and troubleshooting. Keep README.md short and update quick-start examples and links when affected. Mention linked tmux changes in both repositories.
- Run `python3 tests/manual.py` and the applicable changelog check above. Check the changed keys in the built editor, including popup and tmux conflicts. Follow the manual's Checks section for affected integration tests. Report what ran and what remains unverified.
- Documentation, test and tooling-only PRs need no feature entry. Correct inaccurate docs wherever you find them.
