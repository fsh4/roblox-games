import subprocess, sys, statistics as st, collections
skill, hours = sys.argv[1], sys.argv[2]
seeds = int(sys.argv[3]) if len(sys.argv) > 3 else 12
jobs = [subprocess.Popen(['lune', 'run', 'tools/sim/life.luau', skill, hours, str(1 + k * seeds // 4), str((k + 1) * seeds // 4)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for k in range(4)]
rows = collections.defaultdict(list)
worlds = collections.defaultdict(list)
births = collections.defaultdict(list)
for job in jobs:
    out, _ = job.communicate()
    if job.returncode:
        print(out[-1500:])
    for line in out.splitlines():
        if line.startswith('W '):
            v = list(map(int, line.split()[1:]))
            worlds[v[0]].append(v[1:])
        if line.startswith('R '):
            v = list(map(int, line.split()[1:]))
            births[v[0]].append(v[1:])
        if line.startswith('M '):
            v = list(map(int, line.split()[1:]))
            rows[v[0]].append(v)
print('min   income/s     best    grip slots crates glove | seen G D R C L X T S Y V %            1 in N')
for t in sorted(rows):
    r = rows[t]
    m = lambda k: st.median(x[k] for x in r)
    seen = [round(100 * sum(x[7 + v] > 0 for x in r) / len(r)) for v in range(1, 11)]
    print(f'{t:4d} {m(1):10.0f} {m(2):8.0f} {m(3):8.0f} {m(4):4.0f} {m(5):6.0f} {m(6):4.0f}  | {seen}  {m(18):8.0f}  runs {m(19):.0f} bar {m(20):.0f}')
for w in sorted(worlds):
    print('world', w, 'grip', st.median(x[0] for x in worlds[w]), 'min', st.median(x[1] for x in worlds[w]), 'of', len(worlds[w]))
for b in sorted(births):
    print('rebirth', b, 'min', st.median(x[0] for x in births[b]), 'grip after', st.median(x[1] for x in births[b]), 'of', len(births[b]))
