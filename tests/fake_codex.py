"""A deterministic stdio peer for editor.py. Never call a real provider."""

import json
import os
from pathlib import Path
import sys
import time

root = Path(os.environ["NVIM_TEST_DIR"])
assert sys.argv[1] == "app-server"
assert 'service_tier="fast"' in sys.argv
models = {}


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
        models[str(ident)] = params["model"]
        emit(id=ident, result={"thread": {"id": str(ident)}})
    elif method == "turn/start":
        prompt = params["input"][0]["text"]
        assert "<CURSOR>" in prompt or prompt.startswith(("Predict", "Replace"))
        prediction = prompt.startswith(("Return only the missing code", "Predict"))
        assert models.pop(params["threadId"]) == ("gpt-6-luna" if prediction else "gpt-6.3-astra")
        assert params["effort"] == "low"
        emit(id=ident, result={"turn": {"id": str(ident)}})
        text = (root / "response").read_text()
        ids = {"threadId": params["threadId"], "turnId": str(ident)}
        if (root / "hold").exists():
            emit(method="item/agentMessage/delta", params={**ids, "delta": text[:1]})
            log("partial")
            for _ in range(500):
                if not (root / "hold").exists():
                    break
                time.sleep(0.01)
        time.sleep(0.18)
        item = {"type": "agentMessage", "text": text}
        emit(method="item/completed", params={**ids, "item": item})
        emit(method="turn/completed", params={**ids, "turn": {"id": str(ident), "status": "completed"}})
    else:
        emit(id=ident, result={})
