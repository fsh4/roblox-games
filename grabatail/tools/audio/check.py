"""python check.py: every sound name the client asks for must exist as an upload or a licensed recording"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
text = {}
for d, _, fs in os.walk(ROOT + "/src"):
    for f in fs:
        if f.endswith(".luau"):
            text[f] = open(f"{d}/{f}").read()
have = set(re.findall(r"(\w+) = \"rbxassetid", text["Assets.luau"].split("Sounds =")[1])) | set(re.findall(r"(\w+) = \{ Id", text["Recordings.luau"]))
songs = set(re.findall(r"(\w+) = \{ \{ Id", text["Recordings.luau"]))
asked = set()
for f, s in text.items():
    for m in re.finditer(r"(?:Audio\.(?:play|loop|place)|noise)\(((?:if [^)]*?then )?[^,)]*)", s):
        asked |= set(re.findall(r'"([A-Z]\w+)"', m.group(1)))
voices = set(" ".join(re.findall(r'v\("([^"]+)"', text["Voices.luau"])).split())
asked |= voices
levels = set(re.findall(r"(\w+) = -\d", text["Mix.luau"].split("local goal")[1].split("\n}")[0])) | voices
print("missing:", sorted(asked - have) or "none")
print("without own level:", sorted(asked - levels))
print("never asked for:", sorted(n for n in have - asked if n not in voices and not any(f'"{n}"' in s for s in text.values())))
print("songs:", sorted(songs))
