"""Local Apple Silicon smoke test. Requires the cached MLX Qwen model."""
import os
from pathlib import Path
import sys
import tempfile
import time

import pynvim


def wait(check, timeout=10):
    start = time.monotonic()
    while time.monotonic() - start < timeout:
        if check():
            return round(1000 * (time.monotonic() - start))
        time.sleep(0.02)
    raise AssertionError(n.command_output("messages"))


def preview():
    return n.exec_lua("""
        local ns = vim.api.nvim_get_namespaces().inline_agent
        return #vim.api.nvim_buf_get_extmarks(0,ns,0,-1,{}) > 0
    """)


def prediction():
    return n.exec_lua("return require('cursortab.ui').shown()")


def check():
    wait(lambda: n.funcs.exists(":CursortabStatus"))
    # The documented directory launch enters Oil before opening a source file.
    wait(lambda: n.eval("&ft") == "oil" and any("example.py" in line for line in n.current.buffer[:]))
    assert not n.eval("v:errmsg"), n.command_output("messages")
    n.command("edit example.py")
    wait(lambda: n.eval("&ft") == "python")
    assert not n.funcs.exists(":Copilot")
    assert not n.exec_lua("return require('inline_agent').auto_enabled()")
    n.exec_lua("""
      vim.ui.select = function(items, opts)
        vim.g.test_count = #items
        vim.g.test_menu = opts.prompt
      end
    """)
    for keys in [" ai", "v ai"]:
        n.vars["test_count"] = 0
        n.input(keys)
        wait(lambda: n.vars.get("test_count") == 5)
        assert n.vars["test_menu"] == "AI · Local"
    n.input(" at")
    wait(lambda: not n.exec_lua("return require('cursortab.server').is_enabled()"))
    n.input(" at")
    wait(lambda: n.exec_lua("return require('cursortab.server').is_enabled()"))
    # Give both local models time to load before measuring interactive latency.
    time.sleep(5)
    n.input("G0")
    wait(lambda: n.current.window.cursor == (2, 0))
    n.exec_lua("""
        vim.diagnostic.set(vim.api.nvim_create_namespace('test'),0,
          {{lnum=1, col=6, message='Undefined name prices'}})
    """)
    for key in ["<C-e>", " ax", "<Tab>"]:
        n.input(" af")
        print("Fix preview (ms)", wait(preview))
        assert n.current.line == "print(prices)"
        n.input(key)
        wait(lambda: not preview())
    assert n.current.line == "print(price)", n.current.line
    # Use the existing prompt in both modes. No diagnostic is needed.
    def rewrite(keys, instruction):
        n.input(keys)
        wait(lambda: n.eval("mode()") == "c")
        n.input(instruction + "<CR>")
        print("Rewrite preview (ms)", wait(preview, 15))

    rewrite(" ae", "Replace this whole line with print(42)")
    assert n.current.line == "print(price)"
    n.input(" aa")
    wait(lambda: n.current.line == "print(42)")
    rewrite("0f4vl ae", "Replace only the selected number with 17")
    n.input(" aa")
    wait(lambda: not preview())
    assert n.current.line == "print(17)", n.current.line
    assert not Path("requests").exists()

    # Use the fake CLI only. Codex stays selected across requests and files.
    def provider():
        return n.exec_lua("return require('local_trial').provider()")

    n.input(" ac")
    wait(lambda: provider() == "codex")
    n.input(" ai")
    wait(lambda: n.vars["test_menu"] == "AI · Codex (manual)")
    Path("response").write_text("print(91)")
    rewrite(" ae", "Change this line")
    n.input("<C-e>")
    wait(lambda: not preview())
    assert n.current.line == "print(17)"
    n.command("hide edit second.py")
    assert provider() == "codex"
    n.current.line = "print(17)"
    rewrite(" ae", "Change this line")
    n.input(" aa")
    wait(lambda: n.current.line == "print(91)")
    Path("hold").touch()
    n.input(" ae")
    wait(lambda: n.eval("mode()") == "c")
    n.input("Change this line<CR>")
    wait(lambda: "partial" in Path("requests").read_text())
    n.input("<C-e>")
    wait(lambda: not n.exec_lua("return require('inline_agent').has_request()"))
    Path("hold").unlink()
    wait(lambda: "turn/interrupt" in Path("requests").read_text())
    assert not preview() and n.current.line == "print(91)"
    n.input(" ac")
    wait(lambda: provider() == "Qwen")
    n.command("hide buffer example.py")
    n.input("Godef add(a, b):<CR>return ")
    wait(lambda: n.current.line.endswith("return "))
    print("Automatic prediction (ms)", wait(prediction))
    n.input("<C-e>")
    wait(lambda: not prediction())
    assert n.current.line.endswith("return ")
    time.sleep(0.4)
    assert not prediction() and n.eval("mode()") == "i"
    n.input("<C-x><C-a>")
    wait(prediction)
    n.input("<Tab>")
    wait(lambda: n.current.line.strip() == "return a + b")
    assert Path("requests").read_text().count("turn/start") == 3
    assert not n.eval("v:errmsg"), n.command_output("messages")
    n.input("<Esc>")
    wait(lambda: n.eval("mode()") == "n")
    n.input(" at")
    wait(lambda: not n.exec_lua("return require('cursortab.server').is_enabled()"))
    n.command("enew!")
    n.current.buffer[:] = ["line " + str(i) for i in range(100)]
    n.input("gg10j")
    wait(lambda: n.current.window.cursor[0] == 11)
    top = n.eval("line('w0')")
    for key in ["<C-e>", " ax"]:
        n.exec_lua("assert(require('cursortab.ui').show_cursor_prediction({ line=15, id=42, tick=1 }))")
        assert prediction()
        n.input(key)
        wait(lambda: not prediction())
        assert n.eval("line('w0')") == top
    n.input("2<C-e>")
    wait(lambda: n.eval("line('w0')") == top + 2)
    assert not n.eval("v:errmsg"), n.command_output("messages")
    print("Trial passed")


peer = Path(__file__).with_name("fake_codex.py").read_text()
editor = str(Path(sys.argv[1]).resolve())
with tempfile.TemporaryDirectory() as root:
    os.chdir(root)
    os.environ.setdefault("HF_HOME", str(Path.home() / ".cache/huggingface"))
    os.environ.update(XDG_STATE_HOME=root, XDG_DATA_HOME=root, XDG_CONFIG_HOME=root, XDG_CACHE_HOME=root)
    Path("codex").write_text("#!" + sys.executable + "\n" + peer)
    Path("codex").chmod(0o700)
    os.environ.update(NVIM_TEST_DIR=root, NVIM_AGENT="codex", NVIM_CODEX_AUTO="1",
                      PATH=root + os.pathsep + os.environ["PATH"])
    Path("example.py").write_text("price = 3\nprint(prices)\n")
    n = pynvim.attach("child", argv=[editor, "--headless", "--embed", "-n", "-i", "NONE", "."])
    try:
        check()
    finally:
        try:
            n.command("qa!")
        except EOFError:
            pass
        n.close()
