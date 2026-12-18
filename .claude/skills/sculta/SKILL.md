---
name: sculta
description: Model, check and export 3D game assets (weapons, props, tools, furniture, buildings, gears, parts) with Sculta instead of Blender. Use whenever a task needs a 3D model, mesh, .glb/.obj/.stl/.3mf/.step file, a preview render or a blueprint, including Roblox props and accessories. Covers setup checks, the MCP tools (eval, inspect, tx, export), the npx CLI, the Sculta-Pipe language, organic curved profiles, multi-part assemblies with materials, Roblox export notes and known pitfalls.
---

# Sculta: 3D modeling without Blender

Sculta (npm `sculta-3d`, GPL-3.0) is a headless, pure-Rust/WASM 3D modeling engine. A short
script (Sculta-Pipe) turns into a watertight mesh in milliseconds, and it renders its own PNG
previews with no GPU. **For procedural/hard-surface assets, use Sculta first; Blender is no
longer required.** Hand off to Blender only for: rigging/skinning, keyframe animation, organic
sculpting, texture painting/baking, path-traced final renders, or editing an existing `.blend`.

## 0. Check the setup (do this once per session)

```sh
node -v                                  # needs >= 18
npx -y sculta-3d --version               # expect: sculta 0.4.x
claude mcp list 2>&1 | grep sculta       # expect: sculta ... Connected (run from a trusted folder, e.g. ~)
```

If the MCP server is missing, ask the user first, then:
`claude mcp add --scope user sculta -- npx -y -p sculta-3d sculta-mcp`
(Pin a version, e.g. `sculta-3d@0.4.7`, for reproducible results.)
Restart Claude Code after adding it so the `mcp__sculta__*` tools appear.

## 1. Pick the interface

| Situation | Use |
|---|---|
| Iterating on a model in chat | MCP: `eval` (with `out: [...]`), `inspect`, `tx`, `export` |
| One-shot build, script kept in the repo | CLI: `npx -y sculta-3d eval --strict --scene ...` |
| MCP tools not loaded in this session | CLI (always works with Node 18+) |

MCP tools:
- `eval(code, strict=true, out=["x.png","x.glb"], scene=true, view=...)`: runs code transactionally; a non-watertight result is rolled back.
- `inspect(part=?, lint=true, topic="deform|curves|uv|remesh|scene")`: read-only checks, craftsmanship lint, advanced docs.
- `tx(action="checkpoint|rollback|undo|reset", tag=?)`: state control before risky edits.
- `export(path|paths, scene=true, view="quad|front|back|right|left|top|iso")`.

CLI pattern (always keep the script as a `.sculta` file next to its outputs):
```sh
npx -y sculta-3d eval --strict --scene \
  --out model.glb --render model.png [--view front] [--size 1024] [--draw model.svg] model.sculta
```
**Always pass `--scene` (CLI) / `scene: true` (MCP) for multi-part models**; without it only the last part is exported.

## 2. Workflow that works

1. **Plan the parts and axes first.** Z is up. For long items (swords, tools) use X = length, Z = height, Y = thickness, so `--view front` shows the silhouette.
2. **Parameters at the top** (`t = 0.007`, `R = 0.14`), helpers as `def f(i) = ...`, temporaries prefixed `_` so they don't export.
3. **One named part per material** (`blade`, `grip`, `pommel`...). Don't `add()` parts of different materials together; `--scene` exports them all with their materials.
4. **Build, then look.** Read `WT=ok NM=0 B=0`, `bbox`, `size` in the output, then render `--view front` and open the PNG with the Read tool. Iterate on the shape 2–4 times; first drafts are rarely right.
5. **Finish with a quad render** (default view) and the `.glb`. Show the user the PNG.

## 3. Language cheat sheet (Sculta-Pipe)

- `name = expr | op | op` (multi-line pipes OK). `#` comments. `//` is floor division.
- Primitives: `box(sx,sy,sz)`, `cyl(r,h,segs=32,axis=x|y|z)`, `cone(r0,r1,h)`, `sphere(r)`, `icosphere(r,subdiv)`,
  `torus(R,r)`, `pipe(ro,ri,h)`, `gear(teeth,module,h,bore)`, `extrude2d([(x,y)...], z0, z1, holes=)`,
  `revolve([(r,z)...], segs)`, `loft([(z,[(x,y)...])...])`, `thread(...)`, `arc_tube(...)`, `tube([(x,y,z)...], r)`,
  `sheet(grid, t)`, `text3d("TXT", height, depth)`, `load("file.glb|obj|stl")`.
- Placement kwargs: `at=(x,y,z)` or `at=[...]` (batch, up to 512), `z0=`, `rot=(rx,ry,rz)`.
- Booleans: `add(b)`, `cut(b, at=[...])`, `intersect(b)`. A list of meshes acts as their union.
- Features: `bevel(vertical|top_rim|bottom_rim|outer_rim|sharp|all, w, segs)`, `shell(t, open_top=true)`,
  `subsurf(levels, crease)`, `extrude(top|sides|..., d)`, `inset(...)`, `mirror(x)`, `array(n, step=)`, `radial(n, r=)`, `decimate(ratio)`.
- Transforms: `move(x,y,z)`, `rot(rx,ry,rz)` (degrees), `scale(sx,sy,sz)`, `on(base)`, `align(...)`, `align_z0(z)`.
- Material: `mat("name", color=(r,g,b), metallic=, roughness=, alpha=, emissive=, emissive_strength=)` (sRGB 0..1).
- Queries: `section(part, z)`, `clearance(a, b)`, `features(part)`.
- Math: `sin cos tan atan2 sqrt pow abs min max clamp floor round pi rand(i, seed)`; lists `[e for i in range(n)]`, `+` joins lists.
- Units: metres by default (right for `.glb`/games). For printing: `units("mm")` at the top and export `.3mf`/`.step`.
- More: `npx -y sculta-3d spec`, `spec --topic deform|curves|uv|remesh|scene`, and the files beside this one:
  `upstream-reference.md` (official skill), `language-and-formats.md` (full language/format reference).

## 4. Technique: smooth organic profiles (blades, hooks, leaves, horns)

Don't build curved shapes from circle booleans (gives flat seams). Sample the outline with
trigonometry, extrude it, then turn it upright:

```sculta
n = 64
def ang(i) = (a0 + (a1 - a0) * i / n) * pi / 180            # arc angle along the blade
def wid(i) = (w0 + k * i / n) * pow(1 - i / n, 0.8)         # width: wide middle, sharp tip
_outer = [(cx + (R + wid(i)/2) * cos(ang(i)), cz + (R + wid(i)/2) * sin(ang(i))) for i in range(n + 1)]
_inner = [(cx + (R - wid(n-1-j)/2) * cos(ang(n-1-j)), cz + (R - wid(n-1-j)/2) * sin(ang(n-1-j))) for j in range(n)]
_shape = extrude2d(_outer + _inner, -t/2, t/2) | rot(90, 0, 0)   # XY profile -> XZ plane
```
The exponent in `pow(1 - s, p)` sets the tip: 0.5 = blunt, 0.8 = sharp, 1.2 = needle.
Full worked example: `sculta-models/khopesh/khopesh.sculta` (Ancient Egyptian sickle sword).

Other recipes:
- Lathe parts (pommels, vases, columns, potions): `revolve([(r,z)...]) | rot(0,-90,0)` to lie along X.
- Wrapped grips: `[cyl(r, w, axis=x, at=(px,0,0)) for px in [...]]` as a separate gold/leather part.
- Hollow containers: `box(...) | bevel(vertical, w) | shell(t, open_top=true)` (bevel before shell).
- Hole patterns: one `cut(cyl(r, tall), at=[...])` with a coordinate list.

## 5. Pitfalls (learned the hard way)

- **Never name a variable `x`, `y` or `z`** (including loop variables): `axis=x` then reads your variable.
  Use `px`, `i`, `j` instead. Error looks like `cyl(): invalid axis: got -0.135`.
- Cutting tools must be taller than the solid they cut through (no coplanar faces).
- Joining solids with `add()`: overlap them ~0.002–0.02 units; never touch at exactly one plane.
- Never use `--no-strict` to hide a failure. Fix the geometry until `WT=ok NM=0 B=0`.
- `claude mcp list` says "Not checked (folder not trusted)" in untrusted folders: run it from `~`.
- Over 512 placements in one `at=[...]`: split into several calls.

## 6. Roblox export notes

- Export `.glb` (metres, PBR materials, one mesh per named part). Roblox Studio: Avatar/Home tab → *Import 3D*, pick the `.glb`.
- Keep each part's material distinct (`gold`, `bronze`, `lapis`...) so Studio makes separate MeshParts you can recolour.
- After import check the size in Studio's importer preview and rescale if needed; set `Anchored`/`CanCollide` as the game needs.
- For tools/weapons, put the grip near the origin (as in the khopesh) so the `Handle` grip offset is simple.
- Keep triangle counts modest for mobile: use `segs=24–32`, and `decimate(ratio=0.5)` for background props.

## 7. Deliverable checklist

- [ ] `.sculta` source saved next to the outputs (re-runnable, parametric)
- [ ] every part `WT=ok NM=0 B=0`
- [ ] `.glb` exported with `--scene`
- [ ] quad `.png` preview (plus a `--view front` close-up when the silhouette matters) shown to the user
