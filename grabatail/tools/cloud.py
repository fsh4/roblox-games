import json
import os
import sys
import time
import urllib.error
import urllib.request

UNIVERSE = os.environ.get("RBX_UNIVERSE", "6019046692")
PLACE = os.environ.get("RBX_PLACE", "17581720949")
BASE = "https://apis.roblox.com"


# a network secret of the environment replaces this header value on the way out
PROXY = "set-by-network-secret"


def api_key():
    key = os.environ.get("RBX_KEY")
    if key:
        return key.strip()
    path = os.environ.get("RBX_KEY_FILE")
    if not path or not os.path.exists(path):
        return PROXY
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
    for wait in (15, 30, 45, 60, 60, 0):
        status, task = request("POST", url, {"script": script, "timeout": f"{timeout_s}s"})
        if status != 429 or not wait:
            break
        time.sleep(wait)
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


def upload_image(path, name, creator_user_id):
    """Upload a PNG as a Decal asset; returns the operation result (assetId once done)."""
    return upload_asset(path, name, creator_user_id, "Decal", "image/png", "Grab a Tail image")


def grant(ids):
    """Group uploads are Restricted: players see nothing until the game itself may use them."""
    left = []
    for k in range(0, len(ids), 50):
        rows = [{"assetId": int(i), "grantToDependencies": True} for i in ids[k:k + 50]]
        for wait in (3, 6, 12, 0):
            status, body = request("PATCH", BASE + "/asset-permissions-api/v1/assets/permissions", {"subjectType": "Universe", "subjectId": UNIVERSE, "action": "Use", "requests": rows})
            good = {int(i) for i in body.get("successAssetIds", [])} if status == 200 else set()
            rows = [r for r in rows if r["assetId"] not in good]
            if not rows or not wait:
                break
            time.sleep(wait)
        left += [r["assetId"] for r in rows]
    if left:
        print("NOT GRANTED", left, body, flush=True)
    return left


def upload_asset(path, name, group, asset_type, mime, description="Grab a Tail asset"):
    """Upload one file as an asset (Decal png, Model glb/fbx, Audio ogg/mp3); polls the operation until done."""
    import uuid, time, os
    boundary = uuid.uuid4().hex
    req_json = json.dumps({
        "assetType": asset_type,
        "displayName": name,
        "description": description,
        "creationContext": {"creator": {"groupId": str(group)}},
    })
    with open(path, "rb") as f:
        png = f.read()
    parts = []
    parts.append(f"--{boundary}\r\nContent-Disposition: form-data; name=\"request\"\r\n\r\n{req_json}\r\n".encode())
    parts.append(f"--{boundary}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{os.path.basename(path)}\"\r\nContent-Type: {mime}\r\n\r\n".encode() + png + b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode())
    status, body = request("POST", BASE + "/assets/v1/assets", b"".join(parts), "multipart/form-data; boundary=" + boundary)
    if status >= 300:
        return status, body
    op = body.get("path") or body.get("operationId")
    for _ in range(90):
        if body.get("done"):
            made = (body.get("response") or {}).get("assetId")
            if made:
                grant([made])
            return status, body
        time.sleep(2)
        status, body = request("GET", BASE + "/assets/v1/" + op if not op.startswith("operations/") else BASE + "/assets/v1/" + op)
    return status, body


def describe(md_path):
    with open(md_path) as handle:
        text = handle.read()
    title = text.split("## Title\n\n")[1].split("\n")[0].strip()
    description = text.split("## Description\n\n")[1].strip()
    if len(description) > 1000:
        sys.exit(f"description is {len(description)} characters, the limit is 1000")
    url = f"{BASE}/cloud/v2/universes/{UNIVERSE}/places/{PLACE}?updateMask=displayName,description"
    return request("PATCH", url, json.dumps({"displayName": title, "description": description}).encode())


def main():
    if len(sys.argv) < 3:
        sys.exit("usage: cloud.py publish <place.rbxl> | run <script.luau> [version]")
    command = sys.argv[1]
    if command == "publish":
        print(publish(sys.argv[2]))
    elif command == "save":
        print(publish(sys.argv[2], "Saved"))
    elif command == "grant":
        sys.exit(1 if grant(sys.argv[2:]) else 0)
    elif command == "describe":
        status, body = describe(sys.argv[2])
        print(status, body.get("displayName") if isinstance(body, dict) else body)
    elif command == "upload":
        status, body = upload_image(sys.argv[2], sys.argv[3], sys.argv[4])
        print(status, json.dumps(body))
    elif command == "upload-model":
        status, body = upload_asset(sys.argv[2], sys.argv[3], sys.argv[4], "Model", "model/gltf-binary", "Grab a Tail model")
        print(status, json.dumps(body))
    elif command == "upload-anim":
        status, body = upload_asset(sys.argv[2], sys.argv[3], sys.argv[4], "Animation", "model/x-rbxm", "Grab a Tail animation")
        print(status, json.dumps(body))
    elif command == "upload-audio":
        status, body = upload_asset(sys.argv[2], sys.argv[3], sys.argv[4], "Audio", "audio/mpeg", "Grab a Tail sound")
        print(status, json.dumps(body))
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
