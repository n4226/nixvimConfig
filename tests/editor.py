"""Run against a built Nixvim with pynvim. No AI credentials or network required."""

import os
from pathlib import Path
import sys
import tempfile
import time

import pynvim


def wait_for(check, seconds=20):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if check():
            return
        time.sleep(0.05)
    raise AssertionError(
        f"Timed out on {n.current.line!r}\n{n.command_output('messages')}"
    )


def open_file(name, lines, servers):
    Path(name).write_text("\n".join(lines) + "\n")
    n.command("edit! " + name)
    wait_for(
        lambda: servers
        <= set(
            n.exec_lua("""
        return vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients({ bufnr = 0 }))
    """)
        )
    )


def complete(prefix, label, expected, *, inside_call=False):
    n.input("G$i" if inside_call else "GA")
    wait_for(lambda: n.eval("mode()") == "i")
    n.input(prefix)
    wait_for(
        lambda: n.exec_lua(
            """
        local label = ...
        for _, entry in ipairs(require('cmp').get_entries()) do
          if entry.source.name == "nvim_lsp" and entry.completion_item.label == label then
            return true
          end
        end
    """,
            label,
        )
    )
    if inside_call:
        n.input("<C-n>")
        wait_for(lambda: n.exec_lua("""
            local cmp = require("cmp")
            local sig = _LSP_SIG_CFG.winnr
            return cmp.visible() and cmp.get_selected_entry() ~= nil
              and not (sig and vim.api.nvim_win_is_valid(sig))
        """))
    n.input("<Tab>")
    wait_for(lambda: n.current.line == expected)
    n.input("<Esc>")


def python_checks():
    Path("pyproject.toml").touch()
    open_file(
        "demo.py",
        ["import sys", "import os", "x: int='bad'", "title = 'hello'", "print(title)"],
        {"basedpyright", "ruff"},
    )
    wait_for(lambda: n.exec_lua("return #vim.diagnostic.get(0) >= 3"))
    n.input(" mp")
    wait_for(
        lambda: n.current.buffer[0] == "import os"
        and 'x: int = "bad"' in n.current.buffer[:]
    )
    complete(".upp", "upper", "print(title.upper())", inside_call=True)


def agent_checks():
    # Intercept only the two agent CLIs, leaving LSP processes untouched.
    n.exec_lua("""
        local system = vim.system
        vim.system = function(args, opts, done)
          if args[1] ~= "codex" and args[1] ~= "claude" then return system(args, opts, done) end
          assert(opts.stdin:find("<CURSOR>", 1, true))
          local text = opts.stdin:match("^Suggest") and "totalCount" or "42"
          vim.defer_fn(function() done({ code = 0, stdout = text }) end, 100)
          return { is_closing = function() return true end }
        end
        vim.env.NVIM_AGENT = "codex"
    """)
    n.input("Goanswer = ")
    wait_for(lambda: n.current.line == "answer = ")
    n.input("<C-x><C-a>")
    wait_for(
        lambda: n.exec_lua("""
        return #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("inline_agent"), 0, -1, {}) == 1
    """)
    )
    assert n.current.line == "answer = "
    n.input("<Tab>")
    wait_for(lambda: n.current.line == "answer = 42")
    n.input("<C-x><C-a>")
    n.input("0")
    wait_for(lambda: n.current.line == "answer = 420")
    time.sleep(0.2)
    assert n.exec_lua("return not require('inline_agent').accept()")
    n.input("<Esc>")
    n.exec_lua("""
        vim.env.NVIM_AGENT = "claude"
        vim.ui.input = function(opts, cb)
          assert(opts.default == "totalCount")
          cb(opts.default)
        end
    """)
    n.input("0 ar")
    wait_for(lambda: n.current.line == "totalCount = 420")


def swift_checks():
    open_file(
        "demo.swift",
        [
            "struct Fruit { var color: String }",
            'let fruit = Fruit(color: "red")',
            "fruit",
        ],
        {"sourcekit"},
    )
    complete(".co", "color", "fruit.color")
    n.input("Gofunca<Tab>")
    wait_for(lambda: "async" in n.current.line)
    n.input("example<Tab>x: Int<Tab>")
    wait_for(lambda: "func example(x: Int) async" in n.current.line)
    n.input("<Esc>")


if __name__ == "__main__":
    editor = str(Path(sys.argv[1]).resolve())
    with tempfile.TemporaryDirectory() as root:
        os.chdir(root)
        # Stand-ins satisfy executable() without depending on an installed agent.
        for provider in ("codex", "claude"):
            Path(provider).symlink_to(sys.executable)
        os.environ["PATH"] = root + os.pathsep + os.environ["PATH"]
        n = pynvim.attach("child", argv=[editor, "--embed", "--headless", "-i", "NONE"])
        try:
            python_checks()
            agent_checks()
            if "--swift" in sys.argv:
                swift_checks()
            assert not n.eval("v:errmsg"), (
                n.eval("v:errmsg"),
                n.command_output("messages"),
            )
            print("Editor checks passed")
        finally:
            n.close()
