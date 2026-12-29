"""Run against a built Nixvim with pynvim. No AI credentials or network required."""

import json
import os
from pathlib import Path
import socket
import subprocess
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


def scrollback_checks(editor):
    # Pipe real stdin without the extra safety flags used by tmux.
    check = """
    vim.api.nvim_create_autocmd("VimEnter", { callback = function()
        local ok, err = pcall(function()
            assert(vim.v.errmsg == "", vim.v.errmsg)
            assert(vim.fn.line(".") == 50000 and vim.fn.getline(".") == "last")
            assert(vim.fn.getline(1):match("vim:") and vim.bo.filetype == "")
            assert(vim.fn.getline(2) == "red link")
            local normal = vim.api.nvim_get_hl(0, {name="Normal"})
            assert(not normal.fg and not normal.bg)
            local colors = vim.api.nvim_get_hl(0, {name="Scrollback1"})
            assert(colors.fg == 0xd71c15 and colors.bg == 0x005faf)
            assert(vim.bo.readonly and not vim.bo.modifiable and not vim.o.write)
            assert(vim.wo.number and vim.wo.relativenumber)
            local function gutter(row)
                return vim.api.nvim_eval_statusline(vim.wo.statuscolumn, {
                    use_statuscol_lnum = row, maxwidth = 6,
                }).str
            end
            assert(gutter(50000) == "50000 " and gutter(49999) == "    1 ")
            assert(not pcall(vim.cmd, "write! saved"))
            assert(not vim.bo.swapfile and not vim.bo.undofile and vim.o.shadafile == "NONE")
            assert(vim.g.colors_name:match("^tokyonight") and not vim.o.loadplugins)
            assert(vim.o.clipboard == "unnamedplus")
            assert(vim.fn.maparg("<A-j>", "n"):lower() == "<c-d>zz")
            assert(vim.fn.maparg("n", "n") == "nzz")
            for _, name in ipairs({"cmp", "oil", "codex_ide", "nvim-treesitter", "lspconfig"}) do
                assert(not package.loaded[name], name)
            end
        end)
        if not ok then
            io.stderr:write(err)
            vim.cmd("cquit 1")
        end
        vim.cmd("normal q")
    end })
    """
    subprocess.run(
        [editor, "--headless", "-", "-c", "lua " + check],
        env=dict(os.environ, NVIM_SCROLLBACK="1", NVIM_CODEX_AUTO="1"),
        input=(b"# vim: set ft=python ma:\n"
               b"\033[31;48;5;25mred\033[0m \033]8;;https://example.org\033\\link\033]8;;\033\\\n"
               + b"output\n" * 49997 + b"last\n\n\n"),
        check=True, timeout=10,
    )
    assert not Path("saved").exists()


def line_number_checks():
    def gutter(row):
        return n.api.eval_statusline(
            n.current.window.options["statuscolumn"], {"use_statuscol_lnum": row, "maxwidth": 4}
        )["str"]

    def numbers(mode, relative):
        wait_for(lambda: n.eval("mode()") == mode)
        assert n.current.window.options["number"]
        assert n.current.window.options["relativenumber"] == relative
        assert gutter(5) == "  5 "
        assert gutter(4) == ("  1 " if relative else "  4 ")

    n.current.window.cursor = (5, 0)
    numbers("n", True)
    n.input("V")
    numbers("V", True)
    n.input("<Esc>")
    other = n.current.window
    n.command("split")
    for key, mode, leave in [("i", "i", "<Esc>"), ("R", "R", "<C-c>")]:
        n.input(key)
        numbers(mode, False)
        assert other.options["relativenumber"]
        n.input(leave)
        numbers("n", True)
    n.command("setlocal norelativenumber")
    n.input("i")
    numbers("i", False)
    n.input("<Esc>")
    numbers("n", False)
    n.command("close")
    numbers("n", True)


def surround_checks():
    open_file("surround.txt", ["  x + y", "result = x + y"], set())

    def menu_contains(label):
        return any(
            label in line for window in n.windows
            if window.buffer.options["filetype"] == "wk" for line in window.buffer[:]
        )

    # Which-key installs its buffer-local triggers asynchronously on mode changes.
    def menu_ready(mode):
        return "which-key-trigger" in n.funcs.maparg("s", mode, False, True).get("desc", "")

    wait_for(lambda: menu_ready("n"))
    n.input("gg$s")
    wait_for(lambda: menu_contains("Add surrounding"))
    n.input("a_)")
    wait_for(lambda: n.current.line == "  (x + y)")
    n.input('sr)"')
    wait_for(lambda: n.current.line == '  "x + y"')
    n.input('sd"')
    wait_for(lambda: n.current.line == "  x + y")
    n.input("G$v2b")
    wait_for(lambda: n.eval("mode()") == "v" and menu_ready("x"))
    n.input("s")
    wait_for(lambda: menu_contains("Add surrounding to selection"))
    n.input("a}")
    wait_for(lambda: n.current.line == "result = {x + y}")
    n.command("bwipeout!")


def manual_startup_checks():
    # A Markdown file passed on the command line loads during editor startup.
    # Check the real manual before any :edit or filetype changes.
    assert n.eval("&ft") == "markdown"
    assert n.funcs.exists(":RenderMarkdown") == 2
    assert "RenderMarkdown toggle" in n.funcs.maparg(" mr", "n")

    def rendered():
        return n.exec_lua("""
            local ns = vim.api.nvim_get_namespaces()["render-markdown.nvim"]
            return ns and #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {limit = 1}) > 0
        """)

    wait_for(rendered)
    n.input(" mr")
    wait_for(lambda: not rendered() and n.eval("&conceallevel") == 2)
    n.input(" mr")
    wait_for(rendered)
    assert not n.eval("&modified")


def navigation_checks(repo):
    # Use the checked-in links from a different cwd. No browser or network needed.
    n.command("edit " + n.funcs.fnameescape(str(repo / "README.md")))
    assert n.funcs.search("Features and shortcuts by PR", "w")
    n.input("gf")
    wait_for(lambda: Path(n.current.buffer.name) == repo / "CHANGELOG.md")
    assert n.funcs.search("Full manual", "w")
    n.input("gf")
    wait_for(lambda: n.current.line == "## Keybindings")
    n.input("gb")
    wait_for(lambda: Path(n.current.buffer.name) == repo / "CHANGELOG.md")
    n.input("gb")
    wait_for(lambda: Path(n.current.buffer.name) == repo / "README.md")
    assert n.funcs.search("Python", "w")
    origin = n.current.window.cursor
    n.input("gf")
    wait_for(lambda: n.current.line == "### Python")
    assert Path(n.current.buffer.name) == repo / "MANUAL.md"
    n.input("gb")
    wait_for(lambda: Path(n.current.buffer.name) == repo / "README.md")
    assert n.current.window.cursor == origin
    n.command("edit " + n.funcs.fnameescape(str(repo / "MANUAL.md")))
    n.input("gg")
    wait_for(lambda: n.current.window.cursor[0] == 1)
    assert n.funcs.search("Swift snippets", "W")
    origin = n.current.window.cursor
    n.input("gf")
    wait_for(lambda: n.current.line == "### Swift snippets")
    n.input("gb")
    wait_for(lambda: n.current.window.cursor == origin)
    n.input("]]")
    wait_for(lambda: n.current.line == "## Navigation")
    n.input("[[")
    wait_for(lambda: n.current.line == "# Nixvim manual")


def markdown_checks():
    # Read real screen cells, including the cursor row and virtual table padding.
    def table_aligned():
        return n.exec_lua("""
            vim.cmd("redraw!")
            local columns = {}
            for row = 1, vim.o.lines do
              local borders = {}
              for col = 1, vim.o.columns do
                if vim.fn.screenstring(row, col) == "│" then
                  table.insert(borders, col)
                end
              end
              if #borders == 3 then table.insert(columns, borders) end
            end
            return #columns == 3 and vim.deep_equal(columns[1], columns[2])
              and vim.deep_equal(columns[2], columns[3])
        """)

    def raw():
        return n.eval("[&l:conceallevel, &l:concealcursor, &l:linebreak]") == [2, "", 0]

    # The long final row should wrap without pushing the three short rows'
    # right borders onto separate screen lines.
    lines = [
        "| A | B |",
        "| --- | --- |",
        "| `x` | yes |",
        "| longer | no |",
        "| wide | " + "wrapped text " * 24 + "|",
    ]
    open_file("table.md", lines, set())
    n.input("3G")
    wait_for(lambda: n.current.window.cursor[0] == 3 and table_aligned())
    for keys, mode in [("i", "i"), ("<Esc>V", "V"), ("<Esc>", "n")]:
        n.input(keys)
        wait_for(lambda: n.eval("mode()") == mode and table_aligned())
        assert mode.lower() in n.eval("&l:concealcursor")

    open_file("another.md", ["# Another note"], set())
    wait_for(lambda: n.eval("&l:conceallevel") == 3)
    n.input(" mr")
    wait_for(raw)
    open_file("new.md", ["# New note"], set())
    assert raw()
    n.command("buffer table.md")
    wait_for(raw)
    assert not table_aligned()
    assert n.current.buffer[:] == lines and not n.eval("&modified")
    n.input(" mr")
    wait_for(table_aligned)
    assert n.current.buffer[:] == lines and not n.eval("&modified")
    open_file("plain.txt", ["plain"], set())
    assert not n.funcs.maparg(" mr", "n") and raw()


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


def previews():
    return n.exec_lua("""
        return #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("inline_agent"), 0, -1, {})
    """)


def requests(method="turn/start"):
    return Path("requests").read_text().splitlines().count(method)


def agent_checks():
    Path("response").write_text("42")
    # Codex uses a real stdio subprocess. Intercept only Claude's vim.system call.
    n.exec_lua("""
        local system = vim.system
        vim.system = function(args, opts, done)
          if args[1] ~= "claude" then return system(args, opts, done) end
          assert(opts.stdin:find("<CURSOR>", 1, true))
          local text = opts.stdin:match("^Suggest") and "totalCount" or "42"
          vim.defer_fn(function() done({ code = 0, stdout = text }) end, 100)
          return { is_closing = function() return true end }
        end
        vim.env.NVIM_AGENT = "codex"
    """)
    n.input("Goanswer = ")
    wait_for(lambda: n.current.line == "answer = ")
    # Keep the final reply pending so a partial suggestion would be visible.
    Path("hold").touch()
    n.input("<C-x><C-a>")
    wait_for(lambda: Path("requests").exists() and requests("partial") == 1)
    assert not previews() and n.current.line == "answer = "
    Path("hold").unlink()
    wait_for(
        lambda: n.exec_lua("""
        return #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("inline_agent"), 0, -1, {}) == 1
    """)
    )
    assert n.current.line == "answer = "
    n.input("<Tab>")
    wait_for(lambda: n.current.line == "answer = 42")
    n.input("<C-x><C-a>")
    wait_for(lambda: requests() == 2)
    n.input("0")
    wait_for(lambda: n.current.line == "answer = 420")
    wait_for(lambda: requests("turn/interrupt") >= 1)
    assert n.exec_lua("return not require('inline_agent').accept()")
    n.input("<Esc>")
    n.exec_lua("""
        vim.env.NVIM_AGENT = "claude"
        local original = vim.ui.input
        vim.ui.input = function(opts, cb)
          vim.ui.input = original
          assert(opts.default == "totalCount")
          cb(opts.default)
        end
    """)
    n.input("0 ar")
    wait_for(lambda: n.current.line == "totalCount = 420")


def hybrid_checks():
    # Avoid contacting GitHub. Feed a fixture through the plugin's real Tab path.
    assert n.eval("g:loaded_copilot") == 1
    n.command("autocmd! github_copilot")
    assert n.exec_lua("return require('inline_agent').auto_enabled()")
    for ft in ("python", "swift", "cs", "rust", "go", "typescriptreact", "nix", "fish",
               "markdown", "text", "gitcommit"):
        n.command("noautocmd setlocal filetype=" + ft)
        assert bool(n.eval("copilot#Enabled()")) == (ft not in ("markdown", "text", "gitcommit")), ft
    open_file(".env.local", ["EXAMPLE=placeholder"], set())
    n.command("noautocmd setlocal filetype=sh")
    assert not n.eval("copilot#Enabled()")
    open_file("hybrid.py", ["price = 4", "print(price)"], {"basedpyright"})
    assert n.eval("copilot#Enabled()")
    n.input(" at")
    wait_for(lambda: not n.eval("copilot#Enabled()"))
    assert n.exec_lua("return require('inline_agent').auto_enabled()")
    n.input(" at")
    wait_for(lambda: n.eval("copilot#Enabled()"))
    Path("response").write_text(json.dumps({"line": 3, "before": "print(price)", "after": "print(total)"}))
    n.input("ggototal = ")
    wait_for(lambda: n.current.line == "total = ")
    time.sleep(0.8)
    assert not Path("requests").exists(), "Codex should not compete with Copilot while typing"
    n.exec_lua("""
        vim.b._copilot = { choice = 0, suggestions = { {
          range = { start = { line = 1, character = 8 }, ["end"] = { line = 1, character = 8 } },
          insertText = "price * 2"
        } } }
    """)
    assert n.eval("copilot#GetDisplayedSuggestion().text") == "price * 2"
    n.input("<Tab>")
    wait_for(lambda: n.current.line == "total = price * 2")
    n.input("<Esc>")
    wait_for(lambda: previews() == 2)
    assert requests() == 1
    n.input(" ax")
    wait_for(lambda: not previews())
    n.command("CodexAuto off")
    assert n.eval("copilot#Enabled()")
    assert not n.eval("v:errmsg"), n.eval("v:errmsg")


def prediction_checks():
    n.exec_lua("vim.env.NVIM_AGENT='codex'")
    open_file("prediction.py", ["price = 4", "total = price", "print(price)"], {"basedpyright"})
    response = Path("response")
    response.write_text(json.dumps({"line": 3, "before": "print(price)", "after": "print(total)"}))
    n.input("gg an")
    wait_for(lambda: previews() == 2)
    n.input("<Tab>")
    wait_for(lambda: n.current.window.cursor[0] == 3)
    assert n.current.line == "print(price)"
    n.input("<Tab>")
    wait_for(lambda: n.current.line == "print(total)" and not previews())
    assert n.eval("maparg('<Tab>', 'n')") == ""
    n.input("u")
    wait_for(lambda: n.current.line == "print(price)")

    # A hallucinated original must never produce an applicable edit.
    response.write_text(json.dumps({"line": 3, "before": "bogus", "after": "wrong"}))
    count = requests("thread/unsubscribe")
    n.input(" an")
    wait_for(lambda: requests("thread/unsubscribe") > count)
    time.sleep(0.1)
    assert not previews()

    response.write_text("discounted")
    n.input("gg0ve ae")
    wait_for(lambda: n.eval("mode()") == "c")
    n.input("make it clearer<CR>")
    wait_for(lambda: previews() == 2)
    assert n.current.line == "price = 4"
    n.input(" ax")
    wait_for(lambda: not previews())
    assert n.current.line == "price = 4"
    n.input("0ve ae")
    wait_for(lambda: n.eval("mode()") == "c")
    n.input("make it clearer<CR>")
    wait_for(lambda: previews() == 2)
    n.input(" aa")
    wait_for(lambda: n.current.line == "discounted = 4")

    n.exec_lua("""
      vim.diagnostic.set(vim.api.nvim_create_namespace("test"), 0,
        {{lnum=0, col=0, severity=1, message="Incorrect price"}})
    """)
    response.write_text("price = 5")
    n.input(" af")
    wait_for(lambda: previews() == 2)
    assert n.current.line == "discounted = 4"
    n.input("<Tab>")
    wait_for(lambda: n.current.line == "price = 5")

    before = requests()
    n.input("Goquantity = ")
    time.sleep(1)
    assert requests() == before
    response.write_text("42")
    n.command("CodexAuto on")
    n.input("1 + ")
    wait_for(lambda: previews() == 1)
    assert requests() == before + 1 and n.current.line == "quantity = 1 + "
    n.input("<C-e>")
    wait_for(lambda: not previews())
    response.write_text(json.dumps({"line": 3, "before": "print(price)", "after": "print(total)"}))
    n.input("2<Esc>")
    wait_for(lambda: previews() == 2)
    n.input(" ax")
    wait_for(lambda: not previews())
    # Cancel a pending predictive edit by switching away before the server replies.
    count = requests()
    n.input(" an")
    wait_for(lambda: requests() == count + 1)
    n.command("hide enew")
    time.sleep(0.4)
    n.command("buffer prediction.py")
    assert not previews()
    assert requests("initialize") == 1
    assert "median" in n.exec_lua("return require('inline_agent').status()")
    before = requests()
    n.command("set ft=markdown")
    n.input("A + ")
    time.sleep(1)
    assert requests() == before
    n.input("<Esc>")
    n.command("set ft=python")
    n.exec_lua("vim.b.codex_disable = true")
    n.input("A4 + ")
    time.sleep(1)
    assert requests() == before
    n.input("<Esc>")
    wait_for(lambda: n.eval("mode()") == "n")
    n.exec_lua("vim.b.codex_disable = nil")
    Path("api-key").touch()
    n.input("A3 + ")
    wait_for(lambda: "auto off" in n.exec_lua("return require('inline_agent').status()"))
    assert requests() == before
    n.input("<Esc>")
    n.command("CodexAuto off")
    Path("api-key").unlink()


def intelligence_checks():
    def choose(query, label, keys=" ai"):
        n.input(keys)
        wait_for(lambda: n.eval("&ft") == "TelescopePrompt" and n.eval("mode()") == "i")
        shortcuts = n.exec_lua("""
            local picker = require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf())
            return vim.tbl_map(function(entry) return entry.value.key end, picker.finder.results)
        """)
        assert {"Tab", "Ctrl-e", "Ctrl-x Ctrl-a"} <= set(shortcuts)
        assert {"Ctrl-Space", "Shift-Tab", "Ctrl-y", "Space cy"}.isdisjoint(shortcuts)
        n.input(query)
        wait_for(lambda: n.exec_lua("""
            local entry = require("telescope.actions.state").get_selected_entry()
            return entry and entry.value.label:find(..., 1, true) ~= nil
        """, label))
        n.input("<CR>")
        wait_for(lambda: n.eval("&ft") != "TelescopePrompt")

    open_file("picker.txt", ["first word"], set())
    assert "Intelligence" in n.funcs.maparg(" ai", "n")
    assert "Intelligence" in n.funcs.maparg(" ai", "x")
    before = requests()
    choose("manualrequestsclaude", "Claude")
    wait_for(lambda: n.eval("$NVIM_AGENT") == "claude")
    choose("manualrequestscodex", "Codex")
    wait_for(lambda: n.eval("$NVIM_AGENT") == "codex")
    choose("predictions", "predictions")
    wait_for(lambda: n.exec_lua("return require('inline_agent').auto_enabled()"))
    n.input(" at")
    wait_for(lambda: not n.exec_lua("return require('inline_agent').auto_enabled()"))
    choose("codex_disable", "buffer")
    wait_for(lambda: n.exec_lua("return vim.b.codex_disable"))
    assert requests() == before
    Path("response").write_text("new")
    choose("rewrite", "Rewrite", "gg0ve ai")
    wait_for(lambda: n.eval("mode()") == "c")
    n.input("replace<CR>")
    wait_for(lambda: previews() == 2)
    n.input(" aa")
    wait_for(lambda: n.current.line == "new word")


def ide_checks():
    # Keep the Unix socket path short even with a long macOS TMPDIR.
    with tempfile.TemporaryDirectory(dir="/tmp") as tmp:
        path = Path(tmp) / "codex-ipc" / f"ipc-{os.getuid()}.sock"
        old_tmp = n.exec_lua("return vim.env.TMPDIR")
        n.exec_lua("vim.env.TMPDIR = ...", tmp)

        def request(root=Path.cwd()):
            payload = json.dumps({
                "type": "request", "method": "ide-context", "version": 0,
                "requestId": "test", "sourceClientId": "codex-tui",
                "params": {"workspaceRoot": str(root)},
            }).encode()
            with socket.socket(socket.AF_UNIX) as client:
                client.settimeout(2)
                client.connect(str(path))
                client.sendall(len(payload).to_bytes(4, "little"))
                client.sendall(payload)
                with client.makefile("rb") as stream:
                    size = int.from_bytes(stream.read(4), "little")
                    reply = json.loads(stream.read(size))
            assert reply["requestId"] == "test"
            return reply

        try:
            assert "off" in n.command_output("CodexIDE")
            open_file(".env.local", ["SECRET"], set())
            open_file("idea.txt", ["café", "second"], set())
            n.input(" ad")
            wait_for(path.exists)
            assert request(Path(tmp))["resultType"] == "error"
            n.input("gg0v$")
            wait_for(lambda: n.eval("mode()") == "v")
            ctx = request()["result"]["ideContext"]
            paths = [tab["path"] for tab in ctx["openTabs"]]
            assert "idea.txt" in paths and ".env.local" not in paths
            assert all(not Path(p).is_absolute() and ".." not in Path(p).parts for p in paths)
            assert ctx["activeFile"]["path"] == "idea.txt"
            assert ctx["activeFile"]["activeSelectionContent"].rstrip("\n") == "café"
            n.input("<Esc>ggVj")
            wait_for(lambda: n.eval("mode()") == "V")
            assert request()["result"]["ideContext"]["activeFile"]["activeSelectionContent"] == "café\nsecond"
            n.input("<Esc>")
            wait_for(lambda: n.eval("mode()") == "n")
            assert not request()["result"]["ideContext"]["activeFile"]["activeSelectionContent"]
            n.exec_lua("vim.b.codex_disable = true")
            assert "activeFile" not in request()["result"]["ideContext"]
        finally:
            n.command("CodexIDE off")
            n.exec_lua("vim.env.TMPDIR = ...", old_tmp)
        assert not path.exists()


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
    open_file("price.swift", ["let price = 12"], {"sourcekit"})
    Path("response").write_text("price * 2")
    n.command("CodexAuto on")
    n.input("Golet total = ")
    wait_for(lambda: previews() == 1)
    n.input("<Tab>")
    wait_for(lambda: n.current.line == "let total = price * 2")
    n.input("<Esc>")
    n.command("CodexAuto off")


if __name__ == "__main__":
    editor = str(Path(sys.argv[1]).resolve())
    repo = Path(__file__).resolve().parents[1]
    peer = (repo / "tests/fake_codex.py").read_text()
    with tempfile.TemporaryDirectory() as root:
        os.chdir(root)
        if "--copilot" in sys.argv:
            os.environ.update(NVIM_AGENT="codex", NVIM_CODEX_AUTO="1", HOME=root, XDG_CONFIG_HOME=root)
        else:
            os.environ.pop("NVIM_CODEX_AUTO", None)
        os.environ["NVIM_TEST_DIR"] = root
        Path("codex").write_text("#!" + sys.executable + "\n" + peer)
        Path("codex").chmod(0o700)
        Path("claude").symlink_to(sys.executable)
        os.environ["PATH"] = root + os.pathsep + os.environ["PATH"]
        scrollback_checks(editor)
        n = pynvim.attach(
            "child",
            argv=[editor, "--embed", "--headless", "-n", "-i", "NONE", ("scratch.txt" if "--copilot" in sys.argv else str(repo / "MANUAL.md"))],
        )
        try:
            if "--copilot" in sys.argv:
                hybrid_checks()
                print("Copilot and Codex checks passed")
                sys.exit(0)
            manual_startup_checks()
            line_number_checks()
            n.command("ProjectClear")  # Keep fixture writes in the temporary launch directory.
            navigation_checks(repo)
            surround_checks()
            markdown_checks()
            python_checks()
            agent_checks()
            prediction_checks()
            intelligence_checks()
            ide_checks()
            if "--swift" in sys.argv:
                swift_checks()
            assert not n.eval("v:errmsg"), (
                n.eval("v:errmsg"),
                n.command_output("messages"),
            )
            print("Editor checks passed")
        finally:
            n.close()
