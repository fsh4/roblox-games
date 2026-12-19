# Camel (dromedary) for KERVAN. Stud-voxel box rig, built with the LihFolk studlib runner.
# Render: python3 <skill>/scripts/studlib.py -- camel.py all <out>  (headless bpy; on a box without a GPU switch its preview engine to Cycles)
# Signature traits: one tall hump, long S-neck, long knobbly legs with knee calluses, wide pads, droopy lips, heavy brow.
# VARIANT env: 'Ride' (saddle with seat + halter) or 'Pack' (sacks, rolled carpet, jugs + halter). Same rig + clips.
import math, os
S, C_, TAU = math.sin, math.cos, math.tau
EASE = lambda u: u * u * (3 - 2 * u)
CL = lambda u: max(0.0, min(1.0, u))

VARIANT = os.environ.get('CAMEL_VARIANT', 'Ride')
NAME = 'Camel' + VARIANT
STUDS = 4.0          # 2.2 m to the seat -> ~8.8 studs: a 5-stud player sits on top, rides tall
PALETTE = dict(
    C1='c99a5e', C2='dcb27a', C3='b5834b', C4='8f6236', HO='4b3526',       # sand coat: main / tops / sides / knees+pads / nails
    EY='1d1a1f', WH='ffffff', NS='5b3c27', LP='a9784a',                      # eye, shine, nostril, lip
    HL='2f3f78', GD='e0a83a', RP='d9c49a',                                    # halter madder, brass, rope
    BL='a8322d', BT='e0a83a', SD='5a3424', WD='6b4423', TS='2f3f78', CU='2f3f78',  # blanket madder, trim, leather, wood, tassel, cushion
    SK='cdb98f', SS='a8916a', CP='7c2f4a', CS='e0a83a', JG='b86a3c')          # sack, sack shade, carpet, carpet stripe, jug
GLOW = set()

BONES = [('root', (0, 0, 0), (0, 0, 0.3), None),
         ('body', (0, 0, 1.40), (0, 0, 1.70), 'root'),
         ('neck1', (0, -0.76, 1.50), (0, -1.12, 1.64), 'body'),
         ('neck2', (0, -1.12, 1.64), (0, -1.22, 2.06), 'neck1'),
         ('head', (0, -1.22, 2.06), (0, -1.62, 2.02), 'neck2'),
         ('jaw', (0, -1.34, 1.94), (0, -1.58, 1.90), 'head'),
         ('tail', (0, 0.80, 1.60), (0, 0.86, 1.10), 'body')]
for s, sx in (('L', 1), ('R', -1)):
    BONES += [(f'ear.{s}', (0.12 * sx, -1.16, 2.24), (0.16 * sx, -1.14, 2.34), 'head'),
              (f'leg.{s}', (0.24 * sx, -0.50, 1.20), (0.24 * sx, -0.50, 0.62), 'body'),
              (f'fore.{s}', (0.24 * sx, -0.50, 0.62), (0.24 * sx, -0.50, 0.0), f'leg.{s}'),
              (f'hind.{s}', (0.24 * sx, 0.56, 1.24), (0.24 * sx, 0.60, 0.60), 'body'),
              (f'shin.{s}', (0.24 * sx, 0.60, 0.60), (0.24 * sx, 0.58, 0.0), f'hind.{s}')]
HEAD = dict(scale=1.2, pivot=(0, -1.22, 2.06), bones=('head', 'jaw', 'ear.L', 'ear.R'))

SEAT = (0, 0.05, 2.20)     # metres: top of the riding saddle (Roblox side reads CamelSeat in the data module)


def build(K):
    span, sym, limb = K.span, K.sym, K.limb
    # ---- body: long loaf, belly darker, back lighter ----
    span(-0.62, 0.62, -0.30, 0.30, 1.08, 1.18, 'C4', 'body')        # belly
    span(-0.72, 0.72, -0.38, 0.38, 1.18, 1.62, 'C1', 'body')        # core
    sym(-0.62, 0.62, 0.38, 0.42, 1.24, 1.56, 'C3', 'body')          # side step
    span(-0.66, 0.70, -0.32, 0.32, 1.62, 1.70, 'C2', 'body')        # back
    span(-0.84, -0.72, -0.30, 0.30, 1.20, 1.58, 'C1', 'body')       # chest
    span(-0.90, -0.84, -0.20, 0.20, 1.22, 1.46, 'C3', 'body')       # brisket
    span(0.72, 0.82, -0.30, 0.30, 1.30, 1.64, 'C1', 'body')         # rump
    span(0.82, 0.86, -0.20, 0.20, 1.36, 1.60, 'C3', 'body')
    # ---- hump: stepped dome, the hero silhouette ----
    for y0, y1, w, z0, z1, k in ((-0.30, 0.42, 0.30, 1.70, 1.84, 'C1'), (-0.22, 0.34, 0.24, 1.84, 1.98, 'C2'),
                                 (-0.12, 0.24, 0.17, 1.98, 2.08, 'C2'), (-0.04, 0.14, 0.10, 2.08, 2.13, 'C2')):
        span(y0, y1, -w, w, z0, z1, k, 'body')
    # ---- neck: dips forward, then rises; shaggy throat ----
    limb((0, -0.70, 1.46), (0, -1.14, 1.64), 0.30, 0.34, 'C1', 'neck1', extend=0.10)
    limb((0, -0.80, 1.36), (0, -1.10, 1.50), 0.20, 0.12, 'C3', 'neck1')                 # throat fringe
    limb((0, -1.12, 1.58), (0, -1.22, 2.10), 0.26, 0.30, 'C1', 'neck2', extend=0.10)
    limb((0, -1.10, 1.60), (0, -1.15, 1.96), 0.20, 0.06, 'C2', 'neck2')                 # mane strip (back of neck)
    # ---- head (chibi x1.2 round the poll) ----
    span(-1.36, -1.08, -0.15, 0.15, 1.98, 2.24, 'C1', 'head')       # skull
    span(-1.32, -1.12, -0.11, 0.11, 2.24, 2.28, 'C2', 'head')       # crown
    span(-1.64, -1.36, -0.11, 0.11, 1.96, 2.14, 'C1', 'head')       # long muzzle
    span(-1.60, -1.36, -0.085, 0.085, 2.14, 2.17, 'C2', 'head')     # muzzle top
    span(-1.68, -1.64, -0.10, 0.10, 1.94, 2.06, 'LP', 'head')       # droopy top lip
    for sx in (1, -1):
        span(-1.655, -1.64, 0.03 * sx, 0.075 * sx, 2.07, 2.12, 'NS', 'head')    # slit nostrils
        span(-1.28, -1.18, 0.15 * sx, 0.165 * sx, 2.10, 2.19, 'EY', 'head')     # eyes on the sides
        span(-1.25, -1.21, 0.165 * sx, 0.17 * sx, 2.15, 2.18, 'WH', 'head')     # shine
        span(-1.30, -1.16, 0.15 * sx, 0.18 * sx, 2.19, 2.23, 'C3', 'head')      # heavy brow
    span(-1.62, -1.34, -0.10, 0.10, 1.89, 1.96, 'C3', 'jaw')        # lower jaw
    span(-1.66, -1.62, -0.08, 0.08, 1.88, 1.94, 'LP', 'jaw')        # lower lip
    for sx, s in K.sides():                                          # small rounded ears
        span(-1.18, -1.12, 0.10 * sx, 0.18 * sx, 2.22, 2.30, 'C3', f'ear.{s}')
        span(-1.17, -1.13, 0.12 * sx, 0.16 * sx, 2.30, 2.34, 'C3', f'ear.{s}')
    # halter: brass-studded madder band round the muzzle + cheek straps + lead ring under the chin
    span(-1.52, -1.46, -0.125, 0.125, 1.945, 2.185, 'HL', 'head')
    sym(-1.30, -1.25, 0.15, 0.17, 1.96, 2.08, 'HL', 'head')
    span(-1.30, -1.25, -0.17, 0.17, 2.245, 2.29, 'HL', 'head')       # poll strap over the crown
    sym(-1.50, -1.48, 0.125, 0.135, 2.04, 2.08, 'GD', 'head')        # brass bosses
    span(-1.51, -1.47, -0.03, 0.03, 1.90, 1.945, 'GD', 'head')       # lead ring
    # ---- legs: long, knobbly knees with dark calluses, wide pads with two nails ----
    for sx, s in K.sides():
        L, F, H, N = f'leg.{s}', f'fore.{s}', f'hind.{s}', f'shin.{s}'
        span(-0.64, -0.36, 0.16 * sx, 0.36 * sx, 1.00, 1.30, 'C3', L)      # shoulder
        span(-0.60, -0.40, 0.17 * sx, 0.31 * sx, 0.68, 1.00, 'C1', L)      # forearm
        span(-0.61, -0.39, 0.16 * sx, 0.32 * sx, 0.54, 0.68, 'C4', F)      # knee callus
        span(-0.57, -0.43, 0.18 * sx, 0.30 * sx, 0.10, 0.54, 'C1', F)      # cannon
        span(-0.66, -0.38, 0.15 * sx, 0.33 * sx, 0.0, 0.10, 'C4', F)       # pad
        for dx in (0.19, 0.27):
            span(-0.70, -0.66, (dx - 0.035) * sx, (dx + 0.035) * sx, 0.0, 0.06, 'HO', F)
        span(0.40, 0.76, 0.16 * sx, 0.40 * sx, 0.84, 1.42, 'C3', H)        # haunch
        span(0.48, 0.70, 0.18 * sx, 0.32 * sx, 0.66, 0.84, 'C1', H)        # gaskin
        span(0.50, 0.70, 0.17 * sx, 0.31 * sx, 0.52, 0.66, 'C4', N)        # hock
        span(0.52, 0.64, 0.19 * sx, 0.29 * sx, 0.10, 0.52, 'C1', N)        # cannon
        span(0.44, 0.70, 0.16 * sx, 0.32 * sx, 0.0, 0.10, 'C4', N)         # pad
        for dx in (0.20, 0.28):
            span(0.40, 0.44, (dx - 0.035) * sx, (dx + 0.035) * sx, 0.0, 0.06, 'HO', N)
    # ---- tail: thin rope with a dark tuft ----
    limb((0, 0.84, 1.62), (0, 0.88, 1.16), 0.08, 0.08, 'C3', 'tail')
    span(0.82, 0.94, -0.06, 0.06, 1.00, 1.16, 'C4', 'tail')
    # ---- tack ----
    span(-0.34, 0.46, -0.45, 0.45, 1.70, 1.86, 'BL', 'body')                # blanket over the hump base, out to the drops
    sym(-0.34, 0.46, 0.42, 0.45, 1.40, 1.86, 'BL', 'body')                  # blanket drop
    sym(-0.34, 0.46, 0.42, 0.46, 1.34, 1.40, 'BT', 'body')                  # brass trim
    for y in (-0.28, 0.06, 0.40):
        sym(y - 0.03, y + 0.03, 0.43, 0.46, 1.24, 1.34, 'TS', 'body')       # tassels
    sym(0.00, 0.06, 0.38, 0.42, 1.08, 1.24, 'RP', 'body')                   # girth rope
    span(0.00, 0.06, -0.38, 0.38, 1.05, 1.08, 'RP', 'body')
    if VARIANT == 'Ride':
        sym(-0.14, 0.26, 0.17, 0.23, 1.98, 2.13, 'SD', 'body')              # saddle cheeks hug the hump top
        span(-0.18, 0.28, -0.24, 0.24, 2.13, 2.18, 'SD', 'body')            # seat
        span(-0.14, 0.24, -0.19, 0.19, 2.18, 2.20, 'CU', 'body')            # cushion
        span(-0.24, -0.18, -0.05, 0.05, 2.06, 2.34, 'WD', 'body')           # front pommel
        span(-0.24, -0.18, -0.11, 0.11, 2.28, 2.32, 'WD', 'body')           # pommel cross
        span(-0.25, -0.17, -0.06, 0.06, 2.34, 2.39, 'GD', 'body')
        span(0.28, 0.34, -0.05, 0.05, 2.06, 2.28, 'WD', 'body')             # cantle
        span(0.27, 0.35, -0.06, 0.06, 2.28, 2.32, 'GD', 'body')
        sym(0.02, 0.06, 0.23, 0.26, 1.62, 2.10, 'RP', 'body')               # stirrup straps
        sym(-0.01, 0.09, 0.24, 0.31, 1.56, 1.62, 'GD', 'body')
    else:
        for sx in (1, -1):                                                   # two fat sacks + rope ties
            span(-0.30, 0.40, 0.46 * sx, 0.72 * sx, 1.10, 1.62, 'SK', 'body')
            span(-0.26, 0.36, 0.72 * sx, 0.76 * sx, 1.14, 1.56, 'SS', 'body')
            span(-0.24, 0.34, 0.46 * sx, 0.66 * sx, 1.62, 1.70, 'SK', 'body')
            span(0.02, 0.08, 0.455 * sx, 0.725 * sx, 1.10, 1.705, 'RP', 'body')
            span(0.56, 0.70, 0.46 * sx, 0.58 * sx, 1.20, 1.46, 'JG', 'body')  # jug behind the sack
            span(0.60, 0.66, 0.49 * sx, 0.55 * sx, 1.46, 1.52, 'WD', 'body')
        span(-0.02, 0.10, -0.62, 0.62, 1.86, 1.92, 'WD', 'body')             # cross pole over the hump base
        span(-0.20, 0.06, -0.44, 0.44, 2.13, 2.33, 'CP', 'body')             # rolled carpet on top
        for x in (-0.30, 0.0, 0.30):
            span(-0.21, 0.07, x - 0.03, x + 0.03, 2.125, 2.335, 'CS', 'body')
        sym(-0.12, -0.02, 0.17, 0.24, 1.98, 2.13, 'RP', 'body')              # carpet lashing


# ---------------- clips ----------------
def legs(swing_l, swing_r, lift_l, lift_r, hs_l, hs_r, hl_l, hl_r):
    """front/hind swing (deg, + = foot back) and lift (0..1 knee/hock bend while the leg travels forward)"""
    return {'leg.L': (swing_l, 0, 0), 'leg.R': (swing_r, 0, 0),
            'fore.L': (55 * lift_l, 0, 0), 'fore.R': (55 * lift_r, 0, 0),
            'hind.L': (hs_l, 0, 0), 'hind.R': (hs_r, 0, 0),
            'shin.L': (-45 * hl_l, 0, 0), 'shin.R': (-45 * hl_r, 0, 0)}


def idle(f):
    ph = TAU * f / 120
    chew = max(0, S(TAU * f / 30)) * (1 if (f // 60) % 2 == 0 else 0)
    tw = max(0, S(TAU * f / 60) - 0.85) * 6
    return {'body': (0.8 * S(ph), 0, 0), 'neck1': (-2 * S(ph + 0.4), 0, 0), 'neck2': (2 * S(ph + 0.8), 0, 4 * S(TAU * f / 240)),
            'head': (-3 * S(ph + 1.2), 0, 6 * S(TAU * f / 240)), 'jaw': (8 * chew, 0, 3 * chew),
            'ear.L': (0, -14 * tw, 0), 'ear.R': (0, 3 * S(ph * 2), 0),
            'tail': (0, 0, 14 * S(TAU * f / 40))}


# ---- locomotion: phase-driven legs (stance = straight leg swept back at constant rate, so a foot on the ground
# ---- moves backwards at one speed and can be matched to the camel's real speed; swing = folded and carried forward)
LEG = {'front': 1.20, 'hind': 1.24}          # hip-to-sole length in metres (straight leg)


def leg_cycle(p, duty, amp, bend):
    """p: 0..1 phase of this leg, 0 = touch-down. Returns (upper angle deg, lower bend 0..1, in_stance)"""
    p %= 1.0
    if p < duty:
        u = p / duty
        return -amp + 2 * amp * u, 0.0, True
    u = (p - duty) / (1 - duty)
    e = EASE(u)
    ang = amp - 2 * amp * e - 0.18 * amp * S(math.pi * e)
    return ang, S(math.pi * u) * bend, False


def gait(f, period, phases, duty, amp, bend_f, bend_h, extra):
    """phases: dict leg -> phase offset (leg.L, leg.R = front, hind.L, hind.R)"""
    p = (f / period) % 1.0
    P, drops = {}, []
    for leg, off in phases.items():
        side = leg[-1]
        front = leg.startswith('leg')
        a_amp = amp * (1.0 if front else 0.95)
        ang, bend, st = leg_cycle(p - off, duty, a_amp, bend_f if front else bend_h)
        if front:
            P[leg] = (ang, 0, 0); P['fore.' + side] = (95 * bend, 0, 0)
        else:
            P[leg] = (ang, 0, 0); P['shin.' + side] = (-80 * bend, 0, 0)
        if st:
            drops.append(LEG['front' if front else 'hind'] * (1 - math.cos(math.radians(ang))))
    z = -min(drops) if drops else 0.0          # the supporting leg props the body up: highest at mid-stance
    P.update(extra(p, z))
    return P


def stance_speed(period, duty, amp, front=True):
    """studs/s a planted foot slides back at (= the camel speed this clip is authored for), at 30 fps"""
    L = LEG['front' if front else 'hind']
    return L * math.radians(2 * amp) / (duty * period / 30) * STUDS


PACE = {'leg.L': 0.0, 'hind.L': 0.0, 'leg.R': 0.5, 'hind.R': 0.5}    # camels pace: one side, then the other


def pace(period, duty, amp, bend, sway, neck, bob):
    def extra(p, z):
        r = S(TAU * p)
        return {'body': (0, sway * r, 0), 'neck1': (neck + 3 * S(2 * TAU * p), 0, 0),
                'neck2': (-neck * 0.6 - 2 * S(2 * TAU * p + 0.5), 0, 0),
                'head': (-2 * S(2 * TAU * p + 1.0), 0, -sway * 0.7 * r), 'tail': (8, 0, 10 * r),
                'ear.L': (5 * abs(C_(TAU * p)), 0, 0), 'ear.R': (5 * abs(C_(TAU * p)), 0, 0),
                'root_loc': (0.03 * sway * r, 0, z + bob)}
    return lambda f: gait(f, period, PACE, duty, amp, bend, bend * 0.9, extra)


WALK_P, WALK_D, WALK_A = 26, 0.55, 30
TROT_P, TROT_D, TROT_A = 22, 0.48, 32
GAL_P, GAL_D, GAL_A = 18, 0.34, 34
walk = pace(WALK_P, WALK_D, WALK_A, 0.75, 3.0, 4, 0.0)
trot = pace(TROT_P, TROT_D, TROT_A, 0.95, 4.5, 9, 0.02)

# rotary gallop: L-hind, R-hind, (suspension), L-fore, R-fore, (suspension)
GALLOP_PH = {'hind.L': 0.0, 'hind.R': 0.1, 'leg.L': 0.5, 'leg.R': 0.6}


def _gallop_extra(p, z):
    bump = lambda c, w: max(0.0, C_(math.pi * min(1.0, abs(((p - c + 0.5) % 1.0) - 0.5) / w))) if abs(((p - c + 0.5) % 1.0) - 0.5) < w else 0.0
    lift = 0.16 * bump(0.47, 0.12) + 0.08 * bump(0.97, 0.08)       # flight after the hind push, a short one after the front
    pitch = 7 * S(TAU * (p - 0.30))                                 # nose down as the front lands, up on the hind push
    return {'body': (pitch, 0, 0),
            'neck1': (-16 - 9 * S(TAU * (p - 0.15)), 0, 0), 'neck2': (-4 + 6 * S(TAU * (p - 0.05)), 0, 0),
            'head': (6 - pitch * 0.6, 0, 0), 'jaw': (5 * max(0, S(TAU * p)), 0, 0),
            'tail': (-35 + 8 * S(TAU * p), 0, 6 * S(TAU * p)), 'ear.L': (28, 0, 0), 'ear.R': (28, 0, 0),
            'root_loc': (0, -0.04 * S(TAU * p), z + lift)}


gallop = lambda f: gait(f, GAL_P, GALLOP_PH, GAL_D, GAL_A, 1.25, 1.1, _gallop_extra)
AUTHORED = {'Walk': stance_speed(WALK_P, WALK_D, WALK_A), 'Trot': stance_speed(TROT_P, TROT_D, TROT_A),
            'Gallop': stance_speed(GAL_P, GAL_D, GAL_A)}


DROP = 0.72


def couch(tf, th):
    """tf / th: how far the front / hind end has folded (0 standing .. 1 kneeling)"""
    dF, dH = DROP * tf, DROP * th
    p = math.degrees(math.atan2(dF - dH, 1.06))           # nose-down pitch while only the front is down
    return {'body': (p, 0, 0),
            'leg.L': (-52 * tf - p, 0, 0), 'leg.R': (-52 * tf - p, 0, 0),
            'fore.L': (148 * tf, 0, 0), 'fore.R': (148 * tf, 0, 0),
            'hind.L': (-58 * th - p, 0, 0), 'hind.R': (-58 * th - p, 0, 0),
            'shin.L': (146 * th, 0, 0), 'shin.R': (146 * th, 0, 0),
            'neck1': (-0.8 * p - 6 * max(tf, th), 0, 0), 'neck2': (-0.3 * p, 0, 0),
            'tail': (10 * th, 0, 0),
            'root_loc': (0, 0, -(dF + dH) / 2)}


def kneel(f):    # front end goes down first, then the hind end folds
    return couch(EASE(CL(f / 24)), EASE(CL((f - 20) / 26)))


def rise(f):     # hind end rises first (the lurch riders know), then the front
    return couch(1 - EASE(CL((f - 18) / 26)), 1 - EASE(CL(f / 22)))


def ruminate(f, period=24):
    """chewing the cud: lower jaw grinds side to side, a little open each stroke"""
    ph = TAU * f / period
    return {'jaw': (5 + 4 * abs(S(ph)), 0, 9 * S(ph))}


def rest(f):     # kneeling idle, chewing the cud
    P = couch(1, 1); ph = TAU * f / 120
    P['body'] = (0.8 * S(ph), 0, 0)
    P['neck2'] = (2 * S(ph + 0.8), 0, 5 * S(TAU * f / 240)); P['head'] = (-3 * S(ph + 1.2), 0, 0)
    P['tail'] = (10, 0, 8 * S(TAU * f / 60))
    P.update(ruminate(f))
    return P


def chew(f):     # standing, chewing the cud, head a little raised, ears lazy
    ph = TAU * f / 120
    P = {'body': (0.8 * S(ph), 0, 0), 'neck1': (-4, 0, 0), 'neck2': (-2 + 2 * S(ph), 0, 3 * S(ph / 2)),
         'head': (-6, 0, 0), 'ear.L': (0, -10, 0), 'ear.R': (0, 10, 0), 'tail': (0, 0, 10 * S(TAU * f / 60))}
    P.update(ruminate(f))
    return P


def head_down(f, reach, sip, deep=1.0):
    """neck dips forward and down (deep 1 = trough height, ~1.3 = the sand)"""
    return {'neck1': (52 * reach * deep, 0, 0), 'neck2': (46 * reach * deep, 0, 0), 'head': (-30 * reach, 0, 0),
            'leg.L': (-6 * reach, 0, 0), 'leg.R': (-6 * reach, 0, 0), 'fore.L': (6 * reach, 0, 0), 'fore.R': (6 * reach, 0, 0),
            'jaw': (sip, 0, 0), 'tail': (0, 0, 8 * S(TAU * f / 40)), 'ear.L': (12 * reach, 0, 0), 'ear.R': (12 * reach, 0, 0)}


def env(f, L, k=12):
    return EASE(CL(f / k)) * EASE(CL((L - f) / k))


def drink(f):    # head down to the trough, short sips
    r = env(f, 90)
    return head_down(f, r, 10 * max(0, S(TAU * f / 14)) * r)


def eat(f):      # grazing: head down, pulls a mouthful, chews it with the head a bit up
    L = 120; r = env(f, L)
    pull = max(0, S(TAU * f / 40) - 0.6) * 2.5
    P = head_down(f, r * (1 - 0.35 * max(0, S(TAU * f / 40 + 1.6))), 0, 1.3)
    P['jaw'] = (8 * pull + 4 * abs(S(TAU * f / 10)) * r, 0, 5 * S(TAU * f / 10) * r)
    P['neck2'] = (P['neck2'][0], 0, 6 * S(TAU * f / 80))
    return P


def look(f):     # looks left, then right, ears follow
    L = 120; u = f / L
    yaw = 32 * S(TAU * u) * EASE(CL(f / 15)) * EASE(CL((L - f) / 15))
    return {'neck2': (-4, 0, yaw * 0.6), 'head': (-6, 0, yaw * 0.5), 'ear.L': (-8, 0, 0), 'ear.R': (-8, 0, 0),
            'neck1': (-3, 0, 0), 'tail': (0, 0, 6 * S(TAU * f / 60))}


def roar(f):     # the long camel groan: head up, mouth wide, body leans back
    L = 70; r = env(f, L, 14)
    wob = 3 * S(TAU * f / 8) * r
    return {'neck1': (-18 * r, 0, 0), 'neck2': (-10 * r, 0, wob), 'head': (-28 * r, 0, 0), 'jaw': (34 * r, 0, 0),
            'body': (-3 * r, 0, 0), 'ear.L': (-20 * r, 0, 0), 'ear.R': (-20 * r, 0, 0), 'tail': (-25 * r, 0, 0)}


def collapse(f):  # exhausted / hurt: drops heavily, rolls a little onto its side, neck stretched on the sand
    u = EASE(CL(f / 26))
    P = couch(u, EASE(CL((f - 6) / 22)))
    lay = EASE(CL((f - 18) / 22))
    P['body'] = (P['body'][0], -9 * lay, 0)
    P['neck1'] = (P['neck1'][0] + 32 * lay, 0, 0)
    P['neck2'] = (34 * lay, 0, 12 * lay)
    P['head'] = (-30 * lay, 0, 0)
    P['ear.L'] = (30 * lay, 0, 0); P['ear.R'] = (30 * lay, 0, 0)
    P['tail'] = (20 * lay, 0, 0)
    P['root_loc'] = (P['root_loc'][0], P['root_loc'][1], P['root_loc'][2] - 0.05 * lay)
    return P


# Idle last: the runner leaves the rig in the last clip's final pose, and the turnaround views use that pose
CLIPS = {'Walk': (WALK_P, walk), 'Trot': (TROT_P, trot), 'Gallop': (GAL_P, gallop),
         'Kneel': (50, kneel), 'Rise': (50, rise), 'Rest': (120, rest),
         'Chew': (120, chew), 'Eat': (120, eat), 'Drink': (90, drink), 'Look': (120, look),
         'Roar': (70, roar), 'Collapse': (44, collapse), 'Idle': (120, idle)}
PREVIEW = dict(target=(0, -0.2, 1.25), ortho=4.2, pitch=12,
               shots=[('Walk', 0), ('Walk', 7), ('Trot', 5), ('Gallop', 0), ('Gallop', 4), ('Gallop', 8), ('Gallop', 12), ('Gallop', 16)])
