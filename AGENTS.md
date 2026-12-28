# Keeping Nixvim easy to learn

Before opening or updating a PR, read README.md, MANUAL.md and the top of CHANGELOG.md. Check the full diff against the target branch, including follow-up commits.

- For changes under config/ or to flake.nix or flake.lock, prepend one section to CHANGELOG.md. Use `## PR N` with the actual PR number and link to the PR. If the number is unknown, open a draft first, fill it in and push the update. Edit that section on subsequent commits. Keep older entries intact.
- Write for the person using the editor. Give a short title, a concrete thing to try, and a scannable table of new or changed keys and commands. Show old → new bindings, modes, prerequisites, scope, defaults and companion PRs where relevant. For an internal update without a visible change, say so briefly. Keep test logs out of the changelog.
- Maintain MANUAL.md as the current reference. Update affected key tables, usage, alternatives and troubleshooting. Keep README.md short and update quick-start examples and links when affected. Mention linked tmux changes in both repositories.
- Run `python3 tests/manual.py` and `python3 tests/changelog.py N`. Check the changed keys in the built editor, including popup and tmux conflicts. Follow the manual's Checks section for affected integration tests. Report what ran and what remains unverified.
- Documentation, test and tooling-only PRs need no feature entry. Correct inaccurate docs wherever you find them.
