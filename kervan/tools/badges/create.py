# Creates one badge on the Kervan universe through the Open Cloud legacy badges API (5 free a day; expectedCost 0
# makes Roblox refuse a paid one). usage: python3 tools/badges/create.py <keyfile> "<Name>" "<description>" <icon.png>
import sys, json, urllib.request, uuid, os
key = open(sys.argv[1]).read().strip()
U = 10778249829
name, desc, png = sys.argv[2], sys.argv[3], sys.argv[4]
b = uuid.uuid4().hex
parts = []
for k, v in {"name": name, "description": desc, "paymentSourceType": "1", "expectedCost": "0", "isActive": "true"}.items():
    parts.append(f"--{b}\r\nContent-Disposition: form-data; name=\"{k}\"\r\n\r\n{v}\r\n".encode())
parts.append(f"--{b}\r\nContent-Disposition: form-data; name=\"files\"; filename=\"{os.path.basename(png)}\"\r\nContent-Type: image/png\r\n\r\n".encode() + open(png,"rb").read() + b"\r\n")
parts.append(f"--{b}--\r\n".encode())
r = urllib.request.Request(f"https://apis.roblox.com/legacy-badges/v1/universes/{U}/badges", data=b"".join(parts), headers={"x-api-key": key, "Content-Type": f"multipart/form-data; boundary={b}"}, method="POST")
try:
    with urllib.request.urlopen(r) as resp: print(resp.status, resp.read().decode())
except urllib.error.HTTPError as e: print(e.code, e.read().decode())
