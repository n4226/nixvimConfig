"""A deterministic stdio peer for editor.py. Never call a real provider."""

import json
import os
from pathlib import Path
import sys
import time

root = Path(os.environ["NVIM_TEST_DIR"])
assert sys.argv[1] == "app-server"


def emit(**data):
    print(json.dumps(data), flush=True)


def log(method):
    with (root / "requests").open("a") as out:
        print(method, file=out)


for line in sys.stdin:
    msg = json.loads(line)
    method, params = msg["method"], msg.get("params", {})
    log(method)
    if method == "initialized":
        continue
    ident = msg["id"]
    if method == "account/read":
        auth = "apiKey" if (root / "api-key").exists() else "chatgpt"
        emit(id=ident, result={"account": {"type": auth}})
    elif method == "thread/start":
        assert params["ephemeral"] and params["sandbox"] == "read-only"
        assert params["approvalPolicy"] == "never"
        emit(id=ident, result={"thread": {"id": str(ident)}})
    elif method == "turn/start":
        prompt = params["input"][0]["text"]
        assert "<CURSOR>" in prompt or prompt.startswith(("Predict", "Replace"))
        emit(id=ident, result={"turn": {"id": str(ident)}})
        text = (root / "response").read_text()
        time.sleep(0.18)
        ids = {"threadId": params["threadId"], "turnId": str(ident)}
        item = {"type": "agentMessage", "text": text}
        emit(method="item/completed", params={**ids, "item": item})
        emit(method="turn/completed", params={**ids, "turn": {"id": str(ident), "status": "completed"}})
    else:
        emit(id=ident, result={})
