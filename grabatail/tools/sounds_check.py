import re, glob
def keys(path, block=None):
    text = open(path).read()
    if block:
        text = text[text.index(block):]
        text = text[:text.index("\n\t}")]
    return set(re.findall(r'^\t+([A-Z]\w*) = ', text, re.M))
have = keys("src/client/Assets.luau", "Sounds = {") | keys("src/client/Recordings.luau")
bad = 0
for path in glob.glob("src/client/**/*.luau", recursive=True):
    for number, row in enumerate(open(path), 1):
        for call in re.findall(r'Audio\.(?:play|at|loop|place)\(([^,)]*)', row):
            for name in re.findall(r'"(\w+)"', call):
                if name not in have and "==" not in call:
                    bad += 1
                    print(path, number, name)
print("unknown sounds", bad)
