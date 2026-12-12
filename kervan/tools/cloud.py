import json
import os
import sys
import time
import urllib.error
import urllib.request

UNIVERSE = os.environ.get("RBX_UNIVERSE", "10778249829")
PLACE = os.environ.get("RBX_PLACE", "118501891249879")
BASE = "https://apis.roblox.com"


def api_key():
    key = os.environ.get("RBX_KEY")
    if key:
        return key.strip()
    path = os.environ.get("RBX_KEY_FILE")
    if not path or not os.path.exists(path):
        sys.exit("RBX_KEY or RBX_KEY_FILE is required")
    with open(path) as handle:
        return handle.read().strip()


def request(method, url, body=None, content_type="application/json"):
    data = body
    if isinstance(body, (dict, list)):
        data = json.dumps(body).encode()
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("x-api-key", api_key())
    if data is not None:
        req.add_header("Content-Type", content_type)
    try:
        with urllib.request.urlopen(req, timeout=300) as resp:
            raw = resp.read()
            return resp.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as err:
        raw = err.read().decode(errors="replace")
        try:
            return err.code, json.loads(raw)
        except json.JSONDecodeError:
            return err.code, {"raw": raw}


def publish(place_file, version_type="Published"):
    with open(place_file, "rb") as handle:
        blob = handle.read()
    url = f"{BASE}/universes/v1/{UNIVERSE}/places/{PLACE}/versions?versionType={version_type}"
    status, body = request("POST", url, blob, "application/octet-stream")
    if status != 200:
        sys.exit(f"publish failed {status}: {body}")
    return body["versionNumber"]


def run_luau(script, version=None, timeout_s=240):
    path = f"universes/{UNIVERSE}/places/{PLACE}"
    if version:
        path += f"/versions/{version}"
    url = f"{BASE}/cloud/v2/{path}/luau-execution-session-tasks"
    status, task = request("POST", url, {"script": script, "timeout": f"{timeout_s}s"})
    if status != 200:
        sys.exit(f"luau task failed {status}: {task}")
    task_path = task["path"]
    while True:
        time.sleep(3)
        status, task = request("GET", f"{BASE}/cloud/v2/{task_path}")
        state = task.get("state")
        if state in ("COMPLETE", "FAILED", "CANCELLED"):
            break
    status, logs = request("GET", f"{BASE}/cloud/v2/{task_path}/logs?maxPageSize=10000")
    lines = []
    for chunk in logs.get("luauExecutionSessionTaskLogs", []):
        lines.extend(chunk.get("messages", []))
    return task, lines


def main():
    if len(sys.argv) < 3:
        sys.exit("usage: cloud.py publish <place.rbxl> | run <script.luau> [version]")
    command = sys.argv[1]
    if command == "publish":
        print(publish(sys.argv[2]))
    elif command == "run":
        with open(sys.argv[2]) as handle:
            script = handle.read()
        version = sys.argv[3] if len(sys.argv) > 3 else None
        task, lines = run_luau(script, version)
        for line in lines:
            print(line)
        print("STATE", task.get("state"))
        if task.get("state") == "COMPLETE":
            print("RESULT", json.dumps(task.get("output", {}).get("results")))
        else:
            print("ERROR", json.dumps(task.get("error")))
            sys.exit(1)


if __name__ == "__main__":
    main()
