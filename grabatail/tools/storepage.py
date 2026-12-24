"""Puts the icon and thumbnails on the store page.

storepage.py upload a.png "Name" b.png "Name"   upload images, prints their asset ids
storepage.py icon <assetId>                     icon of the start place
storepage.py previews <assetId>=alt text ...    thumbnails on the game page, in this order
storepage.py home a.png b.png ...               homepage thumbnails that Roblox picks from
storepage.py bare                               take every thumbnail off, the icon stays
storepage.py show                               what is live now
"""
import json
import sys
import time
import uuid

import cloud

ASSETS = cloud.BASE + "/assets/v1"
HOME = f"{cloud.BASE}/thumbnail-personalization-api/v1/universes/{cloud.UNIVERSE}"
GROUP = "273225384"


def form(fields):
    mark, out = uuid.uuid4().hex, b""
    for name, kind, value, file in fields:
        where = f'; filename="{file}"' if file else ""
        out += f'--{mark}\r\nContent-Disposition: form-data; name="{name}"{where}\r\nContent-Type: {kind}\r\n\r\n'.encode()
        out += (value if isinstance(value, bytes) else json.dumps(value).encode()) + b"\r\n"
    return out + f"--{mark}--\r\n".encode(), "multipart/form-data; boundary=" + mark


def upload(path, name):
    ask = {"assetType": "Image", "displayName": name, "description": "Grab a Tail store page", "creationContext": {"creator": {"groupId": GROUP}, "assetPrivacy": "OpenUse"}}
    with open(path, "rb") as handle:
        body, kind = form([("request", "application/json", ask, None), ("fileContent", "image/png", handle.read(), "image.png")])
    status, made = cloud.request("POST", ASSETS + "/assets", body, kind)
    if status != 200:
        sys.exit(f"upload {path} failed {status}: {made}")
    for _ in range(30):
        time.sleep(2)
        status, now = cloud.request("GET", f"{ASSETS}/{made['path']}")
        if now.get("done"):
            return now["response"]["assetId"], now["response"].get("moderationResult")
    sys.exit("upload did not finish")


def change(mask, values):
    body, kind = form([("request", "application/json", {"assetId": cloud.PLACE, **values}, None)])
    return cloud.request("PATCH", f"{ASSETS}/assets/{cloud.PLACE}?updateMask={mask}", body, kind)


def settled(answer):
    status, made = answer
    for _ in range(20):
        if status != 200 or made.get("done"):
            break
        time.sleep(2)
        status, made = cloud.request("GET", f"{ASSETS}/{made['path']}")
    wrong = [e["error"]["message"] for e in (made.get("metadata") or {}).get("errors", [])]
    if status != 200 or wrong or made.get("error"):
        sys.exit(f"failed {status}: {wrong or made}")
    return "done"


def home(paths):
    ids = []
    for path in paths:
        with open(path, "rb") as handle:
            body, kind = form([("files", "image/png", handle.read(), path.split("/")[-1])])
        status, made = cloud.request("POST", HOME + "/thumbnails/uploads", body, kind)
        print(path, status, made)
        for work in (made.get("fileToOperationIdDict") or {}).values():
            for _ in range(30):
                time.sleep(2)
                status, now = cloud.request("GET", f"{HOME}/thumbnails/uploads/status?operationIds={work}")
                state = (now.get("uploadThumbnailStatusDict") or {}).get(work)
                if state:
                    print("  ", state)
                    ids.append(state.get("homepageThumbnailId"))
                    break
    ids = [i for i in ids if i]
    if ids:
        print(cloud.request("POST", HOME + "/personalization/create", {"homepageThumbnailIds": ids}))


def bare():
    print(settled(change("previews", {"previews": []})))
    _, page = cloud.request("GET", HOME + "/thumbnails?limit=50")
    ids = [row["homepageThumbnailId"] for row in page.get("homepageThumbnails", [])]
    if ids:
        print(*cloud.request("DELETE", HOME + "/thumbnails?" + "&".join("homepageThumbnailIds=" + i for i in ids)))


if __name__ == "__main__":
    act, rest = sys.argv[1], sys.argv[2:]
    if act == "upload":
        for path, name in zip(rest[::2], rest[1::2]):
            print(path, *upload(path, name))
    elif act == "icon":
        print(settled(change("icon", {"icon": "assets/" + rest[0]})))
    elif act == "previews":
        rows = [r.split("=", 1) for r in rest]
        print(settled(change("previews", {"previews": [{"asset": "assets/" + i, "altText": t} for i, t in rows]})))
    elif act == "home":
        home(rest)
    elif act == "bare":
        bare()
    elif act == "show":
        print(*cloud.request("GET", f"{ASSETS}/assets/{cloud.PLACE}?readMask=icon,previews"))
        print(*cloud.request("GET", HOME + "/personalization?status=Active"))
