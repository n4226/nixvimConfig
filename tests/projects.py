"""Integration checks for the built editor. Requires pynvim and pytest."""
from pathlib import Path
import os
import subprocess
import sys
import tempfile
import time

import pynvim


def wait(check):
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        if check():
            return
        time.sleep(0.05)
    raise AssertionError(n.command_output("messages"))


def project(expr):
    return n.exec_lua("local p = require('projects'); return " + expr)


def start(path):
    global n
    n = pynvim.attach("child", argv=[editor, "--embed", "--headless", "-n", "-i", "NONE", str(path)])
    wait(lambda: project("p.initialized"))


def quit_editor():
    assert not n.eval("v:errmsg"), n.command_output("messages")
    try:
        n.command("qa!")
    except EOFError:
        pass
    n.close()


def checks():
    repo = root / "example project"
    package = repo / "backend"
    package.mkdir(parents=True)
    subprocess.run(["git", "init", "-q", str(repo)], check=True)
    (package / "pyproject.toml").touch()
    file = package / "test_sum.py"
    file.write_text("def test_sum():\n    assert sum([1, 2]) == 3\n")
    standalone = root / "note.txt"
    standalone.write_text("personal note")
    other = root / "other"
    other.mkdir()
    start(file)
    assert project("p.root") == str(repo)
    assert project("p.package()") == str(package)
    assert project("p.label()") == repo.name
    assert n.eval("&shiftwidth") == 4
    assert n.funcs.maparg(" sh", "n") and not n.funcs.maparg(" t", "n")
    for key in [" |", " -", " _", " " + chr(92)]:
        n.input(key)
        wait(lambda: n.eval('winnr("$")') == 2)
        n.command("only")
    # Three splits distinguish wrapping across the layout from stepping back.
    for split, forward, backward in [("vsplit", "L", "H"), ("split", "J", "K")]:
        n.command(split)
        n.command(split)
        first, middle, last = n.current.tabpage.windows
        assert n.current.window == last
        for key, target in [(forward, first), (backward, last), (backward, middle)]:
            n.input(f"<M-{key}>")
            wait(lambda: n.current.window == target)
        n.command("only")
    # The shared divider follows the direction key from either side.
    for split, axis, negative, positive in [
        ("vsplit", "width", "H", "L"), ("split", "height", "K", "J"),
    ]:
        n.command(split)
        first, second = n.windows
        initial = getattr(first, axis)
        for focused in (second, first):
            n.current.window = focused
            n.input(" " + negative)
            wait(lambda: getattr(first, axis) == initial - 5)
            n.input(positive)
            wait(lambda: getattr(first, axis) == initial)
            assert n.current.window == focused
        n.command("only")
    # The leader is only needed once. Repeat or reverse, then restore
    # buffer-local commands on timeout or the first unrelated key.
    n.command("vsplit")
    left = n.windows[0]
    initial = left.width
    n.exec_lua('vim.keymap.set("n", "K", function() vim.g.k_test = true end, {buffer = true})')
    n.input(" HHHLL")
    wait(lambda: left.width == initial - 5)
    n.input("L")
    wait(lambda: left.width == initial)
    time.sleep(0.65)
    n.input("K")
    wait(lambda: n.vars.get("k_test", False))
    n.vars["k_test"] = False
    n.input(" H<Esc>K")
    wait(lambda: n.vars["k_test"])
    n.exec_lua('vim.keymap.del("n", "K", {buffer = true})')
    n.input("<A-p>")
    wait(lambda: len(n.tabpages) == 2 and len(n.current.tabpage.windows) == 1)
    n.input("<A-p>")
    wait(lambda: len(n.tabpages) == 1 and len(n.current.tabpage.windows) == 2)
    n.command("only")
    assert n.eval("&cmdheight") == 1
    for key in [" P", " <CR>", " fp"]:
        n.input(key)
        wait(lambda: n.eval("&filetype") == "TelescopePrompt")
        wait(lambda: n.eval("mode()") == "i")
        n.input("<C-c>")
        wait(lambda: n.eval("&filetype") == "python")
    assert n.funcs.maparg("af", "o") and n.funcs.maparg("gS", "n")
    n.input("vaf")
    wait(lambda: n.eval("mode()") in ("v", "V"))
    n.input("<Esc>")
    n.command("DiagnosticLines")
    assert not project("p.get('lines')")
    n.command("DiagnosticLines")
    n.exec_lua("""
        vim.api.nvim_win_set_cursor(0, {1,0})
        local ns = vim.api.nvim_create_namespace('test')
        vim.diagnostic.set(ns, 0, {{lnum=0, col=0, message="sample"}})
        require('workbench').diagnostics()
    """)
    marks = """local ns = vim.api.nvim_get_namespaces().current_line_diagnostics
        return #vim.api.nvim_buf_get_extmarks(0,ns,0,-1,{})"""
    assert n.exec_lua(marks) == 1
    n.input("j")
    wait(lambda: n.exec_lua(marks) == 0)
    n.input(" ha")
    wait(lambda: n.exec_lua("return require('harpoon.mark').get_length()") == 1)
    n.exec_lua("require('checks').run('file')")
    wait(lambda: n.exec_lua("""
        local s = require('neotest').state
        for _, id in ipairs(s.adapter_ids()) do
          local counts = s.status_counts(id)
          if counts and counts.passed > 0 then return true end
        end
    """))
    n.command("ProjectPin")
    n.exec_lua("require('projects').scratch()")
    n.current.line = "note for this project"
    n.input("q")
    wait(lambda: n.current.buffer.name == str(file))
    n.command("edit " + str(standalone))
    assert project("p.external()") and project("p.root") == str(repo)
    n.exec_lua("require('projects').open(...)", str(other))
    wait(lambda: n.eval("&filetype") == "oil" and not n.eval("&modified"))
    assert n.exec_lua("return require('harpoon.mark').get_length()") == 0
    n.exec_lua("require('projects').open(...)", str(repo))
    assert n.current.buffer.name == str(file), (n.current.buffer.name, project("p.root"), project("p.get('last')"))
    assert project("p.get('pinned')")
    n.command("ProjectClear")
    assert project("p.root") is None, project("p.root")
    n.command("edit " + str(standalone))
    n.command("ProjectHere")
    assert project("p.root") == str(root)
    n.command("ProjectClear")
    assert project("p.detect(vim.fn.expand('%:p'))") is None
    n.command("ProjectRoot! " + str(other))
    n.command("ProjectClear")
    assert n.exec_lua("return require('projects').detect(...)", str(other)) == str(other)
    quit_editor()
    start(standalone)
    assert project("p.root") is None, project("p.root")
    n.exec_lua("require('projects').open(...)", str(repo))
    assert n.current.buffer.name == str(file), (n.current.buffer.name, project("p.root"), project("p.get('last')"))
    assert project("p.get('pinned')")
    n.exec_lua("require('projects').scratch()")
    assert n.current.line == "note for this project"
    n.command("close")
    n.command("ProjectHealth")
    assert n.eval("&buftype") == "nofile"
    n.command("close")
    large = repo / "large.py"
    large.write_text("x = 1\n" * 180000)
    n.command("edit large.py")
    assert n.eval("b:large_file") and n.eval("&filetype") == "bigfile", n.eval("&filetype")
    quit_editor()
    start(repo)
    wait(lambda: n.eval("&filetype") == "oil" and not n.eval("&modified"))
    assert project("p.root") == str(repo)
    quit_editor()


if __name__ == "__main__":
    editor = str(Path(sys.argv[1]).absolute())
    # This child is standalone even when the test runner is in tmux.
    os.environ.pop("TMUX", None)
    os.environ.pop("TMUX_PANE", None)
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp).resolve()
        os.chdir(root)
        for kind in ("STATE", "DATA", "CACHE"):
            os.environ[f"XDG_{kind}_HOME"] = str(root / kind)
        os.environ["PATH"] = str(Path(sys.executable).parent) + os.pathsep + os.environ["PATH"]
        checks()
        print("Project checks passed")
