"""Finds flicker and hidden faces: python check.py [Name...]. Every visible part in rest pose is tested against every other one."""
import importlib
import sys

import numpy as np

MODULES = ("meadow", "savanna", "jungle", "snow", "dino", "moon", "farm2", "wild2", "space2", "city", "reef", "toys", "myth", "rift", "story")


def boxes(m):
    """axis aligned face rectangles per slot: axis, side, level, u0,u1,w0,w1 in studs"""
    out = {}
    meshes = {q["name"]: q for q in m.mesh()}
    b = m.brick
    slots = []
    for n in m.parts:
        if n in ("EyesShut", "EyesMad"):
            continue
        if n.startswith("Leg"):
            x = meshes[n]["P"][:, 0]
            slots += [(n + "R", n, 0), (n + "L", n, -float(x.min() + x.max()))]
        elif n == "Tail":
            slots.append((n, n, None))
        else:
            slots.append((n, n, 0))
    for slot, n, dx in slots:
        q = meshes[n]
        P = q["P"].reshape(-1, 4, 3).copy()
        if dx is None:
            P += np.array(m.marks["TailPivot"]) * b
        else:
            P[:, :, 0] += dx
        N = q["N"].reshape(-1, 4, 3)[:, 0]
        ax = np.abs(N).argmax(1)
        sg = np.sign(N[np.arange(len(N)), ax])
        out[slot] = (ax, sg, P.min(1), P.max(1))
    return out


def flicker(m, near=.012):
    B = boxes(m)
    names = list(B)
    bad = []
    for i, a in enumerate(names):
        for c in names[i + 1:]:
            A, C = B[a], B[c]
            area = 0
            for ax in range(3):
                u, w = [k for k in range(3) if k != ax]
                for sg in (1, -1):
                    s = (A[0] == ax) & (A[1] == sg)
                    t = (C[0] == ax) & (C[1] == sg)
                    if not s.any() or not t.any():
                        continue
                    al, ah, cl, ch = A[2][s], A[3][s], C[2][t], C[3][t]
                    dl = np.abs(al[:, None, ax] - cl[None, :, ax]) < near
                    du = np.minimum(ah[:, None, u], ch[None, :, u]) - np.maximum(al[:, None, u], cl[None, :, u])
                    dw = np.minimum(ah[:, None, w], ch[None, :, w]) - np.maximum(al[:, None, w], cl[None, :, w])
                    hit = dl & (du > 1e-4) & (dw > 1e-4)
                    area += float((du * dw)[hit].sum())
            if area > 0:
                bad.append((a, c, round(area, 3)))
    return bad


def loose(m):
    """parts that do not touch the body (floating) and pieces inside one part that float"""
    from collections import deque
    msg = []
    for n, p in m.parts.items():
        if n.startswith("Eyes"):
            continue
        s = p.v > 0
        seen = np.zeros_like(s)
        sizes = []
        for start in zip(*np.nonzero(s)):
            if seen[start]:
                continue
            q = deque([start])
            seen[start] = True
            k = 0
            while q:
                a = q.popleft()
                k += 1
                for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
                    e = tuple(a[i] + d[i] for i in range(3))
                    if all(0 <= e[i] < s.shape[i] for i in range(3)) and s[e] and not seen[e]:
                        seen[e] = True
                        q.append(e)
            sizes.append(k)
        if len(sizes) > 1:
            msg.append((n, sorted(sizes, reverse=True)[:6]))
    return msg


def zoo():
    out = {}
    for k in MODULES:
        try:
            out.update(importlib.import_module(k).ALL)
        except ModuleNotFoundError as e:
            if e.name != k:
                raise
    return out


if __name__ == "__main__":
    Z = zoo()
    for n in sys.argv[1:] or Z:
        m = Z[n]()
        P = np.concatenate([q["P"] for q in m.mesh()])
        print(n, "size", np.round(np.ptp(P, 0), 1), "tris", sum(len(q["I"]) // 3 for q in m.mesh() if q["name"] not in ("EyesShut", "EyesMad")), "flicker", flicker(m), "loose", loose(m), flush=True)
