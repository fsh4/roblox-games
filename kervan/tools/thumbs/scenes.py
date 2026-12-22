# The thumbnail scenes; read by render.py. x right, y up, camels look to -Z before they are turned.
SAND = (236, 200, 146)


def item(name, world, k=1.0, **o):
    put('Item_' + name, world @ SC(k), **o)


def day():
    sky((38, 150, 232), (150, 222, 250), 0.85, hor=0.0, span=0.45)
    light('SUN', 4.2, (255, 240, 214), (-14, 22, -20), size=2)
    light('SUN', 0.8, (170, 210, 255), (20, 10, 14), size=20)


def coins(at, n, spread, up=0.0):
    for _ in range(n):
        p = at @ T(random.gauss(0, spread), random.uniform(0, up), random.gauss(0, spread))
        part((0.1, 0.55, 0.55), p @ R(random.uniform(0, 180), random.uniform(0, 180), 90 if up == 0 else random.uniform(0, 180)), (255, 204, 60), sh=2, kind='gold')


def tower():
    sky((8, 128, 222), (120, 214, 250), 0.85, hor=0.0, span=0.5)
    light('SUN', 4.4, (255, 240, 214), (-12, 20, -24), size=2)
    light('SUN', 1.0, (150, 205, 255), (20, 12, 16), size=20)
    ground(SAND, road=(20, -4, -62))
    dunes(170, (232, 192, 134), h=20)
    put('House_1', T(74, 0, 96) @ R(0, 25, 0))
    put('Cactus_2', T(23.5, 0, 26))
    put('Cactus_1', T(-22, 0, 28) @ R(0, 60, 0))
    cam = T(0.6, 0, 0) @ R(0, -46, 0)
    camel('CamelStrain', cam, 'scared')
    back = cam @ cframe(KIT['CamelStrain_body']) @ T(0, 7.55, 0.5)
    chest(back @ T(-1.75, 0, -0.6) @ R(0, 90, 3))
    chest(back @ T(1.75, 0, -0.4) @ R(0, -90, -3), 62)
    chest(back @ T(0, 0.1, 2.0) @ R(0, 180, 2))
    item('Carpet', back @ T(0, 0.0, -2.75) @ R(0, 6, 0), 1.6)
    item('Kilim', back @ T(0.2, 1.2, -2.5) @ R(0, -8, 0), 1.35)
    item('Pottery', back @ T(-2.0, 2.75, 1.7) @ R(0, 0, 6), 1.4)
    item('OilLamp', back @ T(2.0, 2.6, 1.6) @ R(0, 40, -8), 1.1)
    noob(back @ T(0, 2.7, 0.3) @ R(0, 34, 0) @ SC(1.7) @ T(0, -1.5, 0), {'Root': (4, 0, -5), 'Waist': (4, 0, 0), 'Neck': (-6, 4, 9), 'RightHip': (70, 0, 20), 'LeftHip': (74, 0, -20), 'RightKnee': (-58, 0, 0), 'LeftKnee': (-70, 0, 0),
        'RightShoulder': (150, 0, 36), 'LeftShoulder': (140, 0, -48), 'RightElbow': (24, 0, 0), 'LeftElbow': (30, 0, 0)}, 'smug')
    chest(T(-7.6, 8.6, -4) @ R(20, 20, -34) @ SC(1.15), 50)
    coins(T(-7.4, 8.0, -4), 22, 1.6, 4.5)
    camera((-1.6, 7.4, -27), (-1.0, 10.9, 0), 28.5)


def storm():
    sky((20, 160, 226), (130, 220, 246), 0.9, hor=0.0, span=0.5)
    light('SUN', 9, (255, 236, 204), (26, 30, -16), size=3)
    dust((190, 100, 60), (0, 46, 80), (206, 158, 118), 0.05, 0.6, 0.42)
    camera((0.6, 3.0, -20), (0.6, 22, 60), 44)


def stubborn():
    sky((20, 160, 226), (130, 220, 246), 0.8, hor=0.0, span=0.5)
    light('SUN', 4.6, (255, 238, 208), (10, 20, -26), size=2)
    light('SUN', 0.8, (255, 190, 130), (-12, 8, 20), size=20)
    ground(SAND, road=(18, 0, 78))
    backdrop(A + '/storm.png', 60, 82, 11)
    cam = T(-3.7, -0.2, -0.2) @ R(0, -54, 0) @ SC(1.12)
    camel('CamelRest', cam, 'bored')
    back = cam @ cframe(KIT['CamelRest_body']) @ T(0, 7.5, 0.6)
    chest(back @ T(0, 0, 0.2) @ R(0, 90, 0))
    item('Carpet', back @ T(0, 0, -1.9), 1.4)
    n = T(6.7, 0, -4.6) @ R(0, 30, 0) @ R(20, 0, 8) @ SC(1.28)
    hands = noob(n, {'Neck': (-10, 14, -10), 'Waist': (-8, -10, 0), 'RightHip': (34, 0, 6), 'LeftHip': (-12, 0, -12), 'RightKnee': (-10, 0, 0), 'LeftKnee': (-22, 0, 0),
        'RightShoulder': (56, 0, -34), 'LeftShoulder': (58, 0, -10), 'RightElbow': (16, 0, 0), 'LeftElbow': (22, 0, 0)}, 'scared')
    a, b = hands['Right'].translation, hands['Left'].translation
    m = cam @ cframe(KIT['CamelRest_head']) @ Vector((0.3, -0.5, -2.0))
    tube([m, (m + b) / 2 + Vector((0, -0.15, 0)), b, a, a + Vector((0.6, -1.2, 0.2)), a + Vector((0.4, -2.4, 0.3))], 0.12, (120, 72, 40))
    put('Wreck_1', T(8.6, 18.2, 38) @ R(20, 40, 36))
    put('Cactus_3', T(-8.6, 15.6, 32) @ R(10, 0, -46))
    for _ in range(30):
        k = random.uniform(0.12, 0.45)
        part((k, k * 0.6, k), T(random.uniform(-16, 16), random.uniform(1, 13), random.uniform(4, 18)) @ R(random.uniform(0, 90), random.uniform(0, 90), 0), (170, 118, 76))
    camera((0.9, 3.0, -20), (0.9, 4.7, 0), 30.5, roll=-2)


def flames(at, k0=1.0):
    for i in range(70):
        h = random.random() ** 1.3; w = (1 - h) * 0.8 + 0.05; k = ((1 - h) * 0.5 + 0.16) * k0
        x, z = random.uniform(-w, w), random.uniform(-w, w)
        c = (255, 120, 10) if h > 0.55 or abs(x) > w * 0.6 else (255, 176, 20)
        part((k, k * 1.4, k), at @ T(x * k0, (0.4 + h * 3.4) * k0, z * k0) @ R(0, random.uniform(0, 90), random.uniform(-14, 14)), c, kind='flame', r=0.03)


def night():
    sky((5, 10, 30), (22, 40, 84), 0.55, hor=-0.05, span=0.4)
    light('SUN', 1.1, (110, 150, 255), (-16, 20, 16), size=4)
    ground((206, 170, 122))
    fire = T(2.0, 0, -5.6)
    put('Fire', fire @ SC(1.0)); flames(fire, 0.95)
    light('POINT', 1100, (255, 150, 60), (2.1, 2.4, -6.4), size=0.8)
    light('POINT', 1500, (255, 200, 150), (6.0, 7.0, -14), size=2)
    light('AREA', 2600, (120, 160, 255), (-20, 18, 12), (-7, 7, 4), size=8)
    light('POINT', 700, (255, 140, 50), (-1.5, 1.2, -3.0), size=1)
    part((1.4, 6, 1.4), T(8.0, 0.7, -3.4) @ R(0, 16, 0) @ R(0, 0, 90), (112, 72, 42), r=0.2)
    seat = T(7.5, 1.4, -4.0) @ R(0, 6, 0) @ SC(1.6)
    hands = noob(seat @ T(0, -1.5, 0), {'Waist': (-6, 0, 0), 'Neck': (2, -6, -7), 'RightHip': (76, 0, 14), 'LeftHip': (78, 0, -10), 'RightKnee': (-78, 0, 0), 'LeftKnee': (-82, 0, 0),
        'RightShoulder': (30, 0, 4), 'LeftShoulder': (58, 0, -14), 'RightElbow': (50, 0, 0), 'LeftElbow': (30, 0, 0)}, 'smug')
    item('Torch', hands['Left'] @ R(-90, 0, 0) @ T(0, 0.8, 0), 1.0)
    cam = T(-0.6, 0, 11) @ R(0, -46, 0) @ SC(1.2)
    camel('CamelStand', cam, 'scared')
    beast(T(-10.2, -4.6, 3.0) @ R(0, -38, 0) @ R(-8) @ SC(4.0))
    for x, y, z in ((32, 22, 46), (-3.2, 17.5, 44), (7, 21.5, 46)):
        for s in (-0.55, 0.55): part((0.6, 0.42, 0.1), T(x + s, y, z) @ R(0, 0, s * 30), (255, 206, 40), kind='neon', r=0.05)
    camera((0.7, 3.6, -25), (0.7, 5.6, 0), 32.5)


def camelref(front):
    sky((90, 170, 230), (225, 235, 240), 0.9, hor=0.0, span=0.5)
    light('SUN', 4.2, (255, 244, 226), (-14, 20, -22), size=2)
    ground(SAND)
    cam = T(0, 0, 0) @ R(0, 48 if front else 88, 0)
    put('CamelRun', cam)
    back = cam @ cframe(KIT['CamelRun_body']) @ T(0, 7.55, 0.5)
    chest(back @ T(1.75, 0, 1.2) @ R(0, -90, 0))
    chest(back @ T(-1.75, 0, 1.2) @ R(0, 90, 0))
    camera((0, 3.2 if front else 5, -26), (0, 6.0, 0), 28)


SCENES = {'camelfront': lambda: camelref(True), 'camelside': lambda: camelref(False), 'tower': tower, 'storm': storm, 'stubborn': stubborn, 'night': night}
