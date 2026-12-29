"""Her shape, part by part, measured from docs/art/her/beanie_b.jpg.

Every part is a loft: rings of points listed from the bottom up, each ring
starting at her back and running round by her right side. So the two directions
of a part are its picture in the texture too, and `paint.py` can paint a point
by where it lies on her. Units are the game's: she is 0.8 high, her feet are at
the origin, her front is -y and her left hand is +x.
"""
import math

import numpy as np
from scipy.interpolate import PchipInterpolator

TAU = math.tau


def curve(*points):
    x, y = zip(*points)
    f = PchipInterpolator(x, y)
    lo, hi = x[0], x[-1]
    return lambda v: f(np.clip(v, lo, hi))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def lobes(a, seed, count):
    """A slow wave round a ring that closes on itself."""
    r = np.random.default_rng(seed)
    out = 0.0
    for k in count:
        out = out + r.uniform(0.5, 1.0) * np.sin(k * a + r.uniform(0, TAU))
    return out / len(count)


class Part:
    """rings: rows x columns x 3, open in the column direction (the first
    column is not repeated). u and v are where columns and rows lie in the
    part's rectangle of the texture."""

    def __init__(self, name, rings, cloth, size, weights, v=None, u=None, mirror=False):
        self.name, self.cloth, self.size, self.weights, self.mirror = name, cloth, size, weights, mirror
        self.rings = np.asarray(rings, float)
        rows, cols = self.rings.shape[:2]
        if v is None:
            step = np.linalg.norm(np.diff(self.rings, axis=0), axis=2)
            v = np.concatenate([[0.0], np.cumsum(np.maximum(step.mean(axis=1), 1e-5))])
            v = v / v[-1]
        if u is None:
            closed = np.concatenate([self.rings, self.rings[:, :1]], axis=1)
            step = np.linalg.norm(np.diff(closed, axis=1), axis=2)
            u = np.concatenate([[0.0], np.cumsum(np.maximum(step.max(axis=0), 1e-5))])
            u = u / u[-1]
        self.u, self.v = np.asarray(u), np.asarray(v)

    def volume(self):
        r = np.concatenate([self.rings, self.rings[:, :1]], axis=1) - self.rings.mean(axis=(0, 1))
        a, b, c, d = r[:-1, :-1], r[:-1, 1:], r[1:, 1:], r[1:, :-1]
        t = lambda p, q, s: np.einsum('ijk,ijk->', p, np.cross(q, s)) / 6.0
        return t(a, b, c) + t(a, c, d)


def ring(a, rx, front, back, p=2.0, cx=0.0, cy=0.0, z=0.0):
    s, c = np.sin(a), np.cos(a)
    x = -rx * np.sign(s) * np.abs(s) ** (2 / p)
    y = np.where(c > 0, back, front) * np.sign(c) * np.abs(c) ** (2 / p)
    return np.stack([cx + x, cy + y, np.broadcast_to(np.asarray(z, float), a.shape)], axis=-1)


# ---- head ----------------------------------------------------------------
# The head, the hair and the hat are written in a measure of their own and grow
# from a point above her by this much.
HEAD_SIZE, HEAD_FROM = 1.0734, np.array([0.0, 0.004, 0.8140])


def grow(rings):
    return HEAD_FROM + (np.asarray(rings) - HEAD_FROM) * HEAD_SIZE


def ungrow(points):
    return HEAD_FROM + (np.asarray(points) - HEAD_FROM) / HEAD_SIZE


HEAD_Y = 0.004
EYE = (0.0432, 0.5962)
# Her eyebrows and the corners of her mouth, which move her skin (`face_weights`).
BROW = (0.0445, 0.6163)
MOUTH = (0.0116, 0.5525)

_head_rx = curve((0.514, 0.0), (0.5155, 0.022), (0.522, 0.0430), (0.535, 0.0655), (0.552, 0.0820), (0.575, 0.0920),
                 (0.60, 0.092), (0.63, 0.089), (0.66, 0.080), (0.69, 0.055), (0.702, 0.025), (0.705, 0.0))
_head_front = curve((0.514, 0.0), (0.5155, 0.022), (0.522, 0.044), (0.535, 0.0655), (0.552, 0.078), (0.575, 0.0845),
                    (0.60, 0.0850), (0.63, 0.082), (0.66, 0.073), (0.69, 0.050), (0.702, 0.022), (0.705, 0.0))


def nose(x, z):
    """A small round button, with a bridge that fades up between her eyes."""
    up = np.where(z > 0.5735, 0.0090, 0.0064)
    tip = 0.0080 * np.exp(-(np.abs(x) / 0.0084) ** 2.2 - (np.abs(z - 0.5735) / up) ** 2.2)
    bridge = 0.0030 * np.exp(-(x / 0.0060) ** 2 - ((z - 0.5815) / 0.0085) ** 2)
    return tip + bridge


def face_y(x, z):
    """The front of her face at a point seen from the front."""
    rx, ry = _head_rx(z), _head_front(z)
    k = np.clip(np.abs(x) / np.maximum(rx, 1e-6), 0, 1)
    return HEAD_Y - ry * (1 - k ** 2.25) ** (1 / 2.25)


def face_weights(p):
    """Her skin goes with her eyebrows and with the corners of her mouth."""
    x, y, z = ungrow(p)
    w = {'Head': 1.0}
    if y > -0.02:
        return w
    for s, side in (('L', 1), ('R', -1)):
        d = math.hypot((x - side * BROW[0]) / 0.0190, (z - BROW[1]) / 0.0100)
        w['Brow.' + s] = float(smooth(1.0, 0.55, d))
        d = math.hypot((x - side * MOUTH[0]) / 0.0085, (z - MOUTH[1]) / 0.0110)
        w['Mouth.' + s] = float(math.exp(-d * d)) * 0.92
    w['Head'] = max(1.0 - sum(q for b, q in w.items() if b != 'Head'), 0.0)
    return w


def head(cols=54):
    u = np.arange(cols + 1) / cols
    a = (TAU * u + 0.70 * np.sin(TAU * u))[:-1]
    zs = np.array([0.514, 0.5152, 0.5185, 0.524, 0.531, 0.538, 0.5435, 0.5475, 0.5505, 0.5525, 0.5545, 0.558, 0.562, 0.5655, 0.5685,
                   0.5712, 0.5738, 0.5765, 0.5795, 0.584, 0.590, 0.597, 0.604, 0.610, 0.6145, 0.6185, 0.623, 0.630, 0.642, 0.660, 0.679, 0.695, 0.7045])
    rows = []
    for z in zs:
        r = ring(a, _head_rx(z) + 1e-5, _head_front(z) + 1e-5, _head_rx(z) * 0.95 + 1e-5, 2.0, cy=HEAD_Y, z=z)
        front = r[:, 1] < 0
        r[:, 1] -= np.where(front, nose(r[:, 0], z), 0.0)
        rows.append(r)
    return Part('Head', grow(rows), 'Skin', (820, 700), face_weights, u=u, v=(zs - zs[0]) / (zs[-1] - zs[0]))


def ellipsoid(centre, radii, frame, cols=14, rows=9):
    a = TAU * np.arange(cols) / cols
    t = np.linspace(-math.pi / 2, math.pi / 2, rows)
    x, y, z = (np.asarray(f, float) for f in frame)
    out = []
    for q in t:
        c, s = max(math.cos(q), 1e-4), math.sin(q)
        out.append(np.asarray(centre) + np.outer(-np.sin(a) * radii[0] * c, x) + np.outer(np.cos(a) * radii[1] * c, y)
                   + s * radii[2] * z)
    return np.array(out)


EYE_WIDE, EYE_HIGH, EYE_OUT = 0.0064, 0.0098, 0.0025
# Where a point of her is that has nothing to do with her eyes.
NO_EYE = (9.0, 9.0)


def eye_frame(side):
    """The middle of an eye, the way to her left, up, and out of her face."""
    x, z = side * EYE[0], EYE[1]
    e = 1e-3
    n = np.array([(face_y(x + e, z) - face_y(x - e, z)) / (2 * e), -1.0, (face_y(x, z + e) - face_y(x, z - e)) / (2 * e)])
    n /= np.linalg.norm(n)
    up = np.array([0, 0, 1.0]) - n * n[2]
    up /= np.linalg.norm(up)
    right = np.cross(-n, up)
    return np.array([x, face_y(x, z), z]) + n * 0.0002, right, up, n


def by_eye(p):
    """Where a point of her face lies from the middle of the nearer eye: out to
    her side and up, 1 at the rim. The shader shuts her lids by it."""
    x, y, z = ungrow(p)
    if y > -0.02 or not 0.514 < z < 0.66:
        return NO_EYE
    side = 1 if x >= 0 else -1
    centre, right, up, _ = eye_frame(side)
    d = np.array([x, y, z]) - centre
    return float(d @ right * np.sign(right[0]) * side / EYE_WIDE), float(d @ up / EYE_HIGH)


def eye(side):
    centre, right, up, n = eye_frame(side)
    rings = ellipsoid(centre, (EYE_WIDE, EYE_OUT, EYE_HIGH), (right, -n, up), 16, 9)
    bone = 'Eye.L' if side > 0 else 'Eye.R'
    return Part(bone, grow(rings), 'Eye', (96, 96), lambda p: {bone: 1.0})


# ---- hair ----------------------------------------------------------------
HAIR_Y = 0.008
_hair_rx = curve((0.514, 0.0830), (0.520, 0.0960), (0.530, 0.1080), (0.544, 0.1160), (0.560, 0.1188), (0.580, 0.1170), (0.61, 0.1090), (0.64, 0.100), (0.69, 0.080))
_hair_back = curve((0.514, 0.0790), (0.520, 0.0910), (0.530, 0.1020), (0.544, 0.1095), (0.560, 0.1122), (0.580, 0.1105), (0.61, 0.1040), (0.64, 0.095), (0.69, 0.075))
_hair_front = curve((0.514, 0.0780), (0.53, 0.0850), (0.548, 0.0920), (0.570, 0.0965), (0.60, 0.0985), (0.64, 0.0970), (0.69, 0.080))
# Where it ends beside her face: it follows her cheek and tucks in under it.
_hair_edge = curve((0.514, 0.0600), (0.522, 0.0628), (0.532, 0.0700), (0.543, 0.0790), (0.554, 0.0848), (0.568, 0.0878), (0.590, 0.0884), (0.610, 0.0862), (0.64, 0.0800), (0.69, 0.066))


def hair(arc=40, tip=3, rows=20):
    thick = 0.0115
    zs = np.concatenate([[0.0] * 7, np.linspace(0.5375, 0.610, rows - 11), [0.625, 0.645, 0.667, 0.688]])
    out = []
    n = 2 * arc + 2 * tip
    for j in range(rows):
        if j < 7:
            q = math.radians((90, 74, 58, 43, 29, 15, 0)[j])
            z, w = 0.5330 - 0.0185 * math.sin(q), thick * max(math.cos(q), 0.004)
        else:
            z, w = zs[j], thick * (1.0 - 0.25 * (j - 7) / (rows - 8))
        rx, rb, rf, xe = _hair_rx(z) - thick, _hair_back(z) - thick, _hair_front(z) - thick, _hair_edge(z)
        end = math.pi - math.asin(min((xe + 0.001) / rx, 0.999))
        t = np.linspace(-end, end, arc)
        # Broad locks, and a lower edge that is not cut with a ruler.
        wave = lobes(t * 1.0, 5, (7, 11, 17)) * 0.0014 * smooth(0.66, 0.54, np.asarray(z))
        low = lobes(t * 1.0, 8, (9, 14, 23)) * 0.0016 * smooth(0.56, 0.52, np.asarray(z))
        k = np.where(np.cos(t) > 0, rb, rf)
        # The front locks are a little lower, as they are longer.
        low = low - 0.0006 * smooth(1.9, 2.5, np.abs(t)) * smooth(0.56, 0.52, np.asarray(z))
        # They grow thin toward her face, so they lie on her cheek and do not hang there.
        w = w * (1.0 - 0.52 * smooth(end - 0.62, end, np.abs(t)) * smooth(0.600, 0.535, np.asarray(z)))
        mid = np.stack([-(rx + wave) * np.sin(t), HAIR_Y + (k + wave) * np.cos(t), z + low], axis=1)
        tan = np.gradient(mid, axis=0)
        tan /= np.linalg.norm(tan, axis=1, keepdims=True)
        nor = np.stack([tan[:, 1], -tan[:, 0], np.zeros(arc)], axis=1)
        if np.sum(nor * (mid - [0, HAIR_Y, z])) < 0:
            nor = -nor
        outer, inner = mid + nor * w[:, None], mid - nor * w[:, None]
        caps = []
        for i, sgn in ((-1, 1), (0, -1)):
            b = np.linspace(0, math.pi, tip + 2)[1:-1]
            if i == 0:
                b = b[::-1]
            caps.append(mid[i] + np.outer(np.cos(b) * w[i], nor[i]) + np.outer(np.sin(b) * w[i] * 1.25, tan[i] * sgn))
        loop = np.concatenate([outer, caps[0], inner[::-1], caps[1]])
        # The loop starts at her back, as every ring does.
        out.append(np.roll(loop, -(arc // 2), axis=0))
    def weights(p):
        low = smooth(0.595, 0.505, p[2])
        back = smooth(0.0, 0.06, p[1])
        w = {'Hair.B': low * back, 'Hair.L': low * (1 - back) * (p[0] > 0), 'Hair.R': low * (1 - back) * (p[0] <= 0)}
        w['Head'] = 1.0 - sum(w.values())
        return w
    return Part('Hair', grow(out), 'Hair', (1280, 390), weights)


# The fringe is cut straight, with three notches: where, how high, half as wide.
NOTCH = ((-0.0425, 0.0100, 0.0030), (0.0052, 0.0170, 0.0046), (0.0415, 0.0112, 0.0034))
FRINGE_ENDS, FRINGE_LOW = (-0.0890, 0.0890), 0.6318


def fringe(k, cols=22):
    zs = np.array([0.0, 0.0006, 0.0020, 0.0046, 0.0085, 0.0125, 0.0170, 0.0215, 0.028, 0.040, 0.060]) + FRINGE_LOW
    thick = np.array([0.03, 0.55, 0.86, 0.98, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]) * 0.0048
    out = []

    def bound(i, side, dz):
        if i < 0 or i > 2:
            # Its outer corners are round and go into the hair beside them.
            return FRINGE_ENDS[0 if i < 0 else 1] + side * 0.0220 * math.exp(-dz / 0.0070)
        x, high, half = NOTCH[i]
        # A notch has soft corners below and closes to a point above.
        # Above it the locks lie over each other and are one sheet.
        over = 0.0045 * float(smooth(high, high + 0.0040, dz))
        return x + side * (half * max(1.0 - dz / high, 0.0) ** 0.85 + 0.0012 * math.exp(-dz / 0.0012) - over)

    for z, w in zip(zs, thick):
        dz = z - FRINGE_LOW
        fan = 1.0 - 0.75 * dz
        x0, x1 = bound(k - 1, 1, dz) * fan, bound(k, -1, dz) * fan
        mid, half = (x0 + x1) / 2, (x1 - x0) / 2 + 1e-4
        t = TAU * np.arange(cols) / cols
        s, c = np.sin(t), np.cos(t)
        x = mid - half * np.sign(s) * np.abs(s) ** 0.55
        round_ = 1.0 - ((x - mid) / half) ** 2
        # It hangs round her brow: lower at her temples than in the middle.
        arc = -0.0088 * (np.abs(x) / 0.0835) ** 2.2
        zz = z + arc * smooth(0.050, 0.0, dz)
        base = np.array([float(face_y(np.clip(q, -0.0885, 0.0885), min(v, 0.655))) for q, v in zip(x, zz)])
        base = base - 0.0050 - 0.10 * max(z - 0.655, 0) - 0.0014 * round_ * smooth(0.030, 0.008, dz)
        y = base + w * np.sign(c) * np.abs(c) ** 0.8
        out.append(np.stack([x, y, zz], axis=1))
    return Part('Fringe.%d' % k, grow(out), 'Hair', (260, 200), lambda p: {'Head': 1.0})


# ---- hat -----------------------------------------------------------------
HAT_TILT = math.radians(22.5)
HAT_AT = np.array([0.0, 0.004, 0.6280])
HAT_UP = np.array([0.0, math.sin(HAT_TILT), math.cos(HAT_TILT)])
HAT_BACK = np.array([0.0, math.cos(HAT_TILT), -math.sin(HAT_TILT)])


def in_hat(r):
    """From the hat's own measure (x, back, up) to hers."""
    return HAT_AT + np.outer(r[:, 0], [1, 0, 0]) + np.outer(r[:, 1], HAT_BACK) + np.outer(r[:, 2], HAT_UP)


# Height above the hat's edge and radius: inside, round the edge, up the turned
# cuff, over it into the fold, then the crown.
HAT = np.array([(0.022, 0.1010), (0.008, 0.1025), (0.0005, 0.1055), (-0.0015, 0.1098), (0.0010, 0.1138), (0.0065, 0.1158),
                (0.016, 0.1165), (0.026, 0.1155), (0.036, 0.1130), (0.0435, 0.1096), (0.0480, 0.1050), (0.0488, 0.1006),
                (0.0462, 0.0978), (0.0490, 0.0980), (0.0580, 0.0985), (0.0690, 0.0970), (0.0815, 0.0925), (0.0945, 0.0845),
                (0.1075, 0.0725), (0.1195, 0.0570), (0.1290, 0.0385), (0.1350, 0.0180), (0.1365, 0.0002)])


def hat(cols=40):
    a = TAU * np.arange(cols) / cols
    out = []
    for j, (h, r) in enumerate(HAT):
        soft = lobes(a, 3, (2, 3, 5)) * 0.0020 * smooth(0.0, 0.03, np.asarray(r))
        q = ring(a, r + soft, (r + soft) * 0.985, (r + soft) * 1.0, 2.0)
        q[:, 2] = h + lobes(a, 6, (2, 3)) * 0.0016 * (j > 1)
        out.append(in_hat(q))
    return Part('Beanie', grow(out), 'Beanie', (1280, 480), lambda p: {'Head': 1.0})


POMPOM = HAT_AT + HAT_UP * 0.1573 + HAT_BACK * 0.0100


def pompom():
    rings = ellipsoid(POMPOM, (0.0325, 0.0325, 0.0310), ([1, 0, 0], HAT_BACK, HAT_UP), 28, 17)
    r = np.random.default_rng(2)
    d = rings - POMPOM
    d *= 1.0 + r.uniform(-0.028, 0.028, d.shape[:2])[..., None] * np.ones((17, 1, 1))
    d[0], d[-1] = d[0].mean(axis=0), d[-1].mean(axis=0)
    return Part('Pompom', grow(POMPOM + d), 'Pompom', (300, 190), lambda p: {'Pompom': 1.0})


# ---- coat ----------------------------------------------------------------
_coat_rx = curve((0.168, 0.1115), (0.178, 0.1140), (0.20, 0.1120), (0.26, 0.1010), (0.32, 0.0895), (0.38, 0.0785), (0.42, 0.0705), (0.445, 0.0630), (0.462, 0.0530), (0.475, 0.0400), (0.484, 0.0300))
_coat_front = curve((0.168, 0.0835), (0.178, 0.0860), (0.20, 0.0850), (0.26, 0.0785), (0.32, 0.0715), (0.38, 0.0650), (0.42, 0.0585), (0.445, 0.0510), (0.462, 0.0420), (0.475, 0.0330), (0.484, 0.0270))
_coat_back = curve((0.168, 0.0865), (0.178, 0.0890), (0.20, 0.0880), (0.26, 0.0800), (0.32, 0.0715), (0.38, 0.0645), (0.42, 0.0590), (0.445, 0.0530), (0.462, 0.0450), (0.475, 0.0350), (0.484, 0.0290))
COAT_Y = 0.004


def coat_ring(a, z, grow=0.0):
    r = ring(a, _coat_rx(z) + grow, _coat_front(z) + grow, _coat_back(z) + grow, 2.25, cy=COAT_Y, z=z)
    k = smooth(0.40, 0.18, np.asarray(z, float))
    fold = lobes(a, 11, (4, 6, 9)) * 0.0050 * k * (1.0 - 0.75 * np.exp(-((a - math.pi) / 0.35) ** 2))
    d = r[:, :2] - [0, COAT_Y]
    r[:, :2] += d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6) * fold[:, None]
    return r


def coat_y(x, z):
    """The front of the coat at a point seen from the front."""
    k = np.clip(np.abs(x) / _coat_rx(z), 0, 1)
    return COAT_Y - _coat_front(z) * (1 - k ** 2.25) ** (1 / 2.25)


def coat(cols=40):
    a = TAU * np.arange(cols) / cols
    a = a + 0.25 * np.sin(a)
    # Inside, the lining goes up to her hips and closes there: she lies down too.
    top = coat_ring(a, 0.292, -0.0120)
    top[:, :2] *= 0.02
    out = [top, coat_ring(a, 0.292, -0.0120), coat_ring(a, 0.250, -0.0110), coat_ring(a, 0.215, -0.0100), coat_ring(a, 0.186, -0.0085), coat_ring(a, 0.1735, -0.0065)]
    out[5][:, 2] = 0.1720
    lip = coat_ring(a, 0.1735, -0.0030)
    lip[:, 2] = 0.1690
    out.append(lip)
    for z in (0.1715, 0.178, 0.190, 0.208, 0.230, 0.255, 0.281, 0.307, 0.333, 0.358, 0.382, 0.404, 0.424, 0.439, 0.451, 0.459):
        r = coat_ring(a, z)
        # The hem hangs a little lower in front and behind than at the sides.
        r[:, 2] += (lobes(a, 14, (2, 3, 5)) * 0.0022 - 0.0015 * np.cos(a) ** 2) * smooth(0.23, 0.17, z)
        r[:, 2] -= 0.010 * smooth(0.425, 0.459, z) * np.exp(-((a - math.pi) / 0.9) ** 2)
        out.append(r)
    out[6][:, 2] += (lobes(a, 14, (2, 3, 5)) * 0.0022 - 0.0015 * np.cos(a) ** 2)
    return Part('Coat', out, 'Coat', (1240, 620), torso_weights)


# Her joints. The sleeve, the hand and the bones all use them.
SHOULDER = np.array([0.0600, 0.004, 0.4430])
ELBOW = np.array([0.1000, 0.000, 0.3560])
WRIST = np.array([0.1375, -0.006, 0.2640])
HIP = np.array([0.0410, 0.004, 0.2850])
KNEE = np.array([0.0440, -0.001, 0.1700])
ANKLE = np.array([0.0470, 0.006, 0.0480])


def sleeve(side, cols=16):
    a = TAU * np.arange(cols) / cols
    axis = np.array([SHOULDER + (SHOULDER - ELBOW) * 0.26, SHOULDER, ELBOW, WRIST, WRIST + (WRIST - ELBOW) * 0.16])
    at = np.array([-0.26, 0.0, 1.0, 2.0, 2.16])
    path = PchipInterpolator(at, axis)
    # Along the arm; across it; front to back.
    rows = [(1.55, .0222, .0213), (1.90, .0258, .0246), (2.015, .0264, .0252), (2.046, .0282, .0270), (2.046, .0300, .0287), (2.022, .0313, .0300),
            (1.96, .0318, .0305), (1.80, .0318, .0306), (1.60, .0320, .0310), (1.38, .0322, .0316), (1.18, .0326, .0322), (1.0, .0332, .0332),
            (0.82, .0334, .0336), (0.62, .0336, .0342), (0.42, .0345, .0355), (0.22, .0352, .0364), (0.04, .0350, .0364), (-0.12, .0322, .0342),
            (-0.22, .0235, .0255), (-0.27, .0004, .0004)]
    out = []
    for t, ra, rb in rows:
        c = path(t)
        d = path(min(t, 2.1) + 0.05) - path(min(t, 2.1) - 0.05)
        d = -d / np.linalg.norm(d)                      # up the arm
        back = np.array([0, 1.0, 0]) - d * d[1]
        back /= np.linalg.norm(back)
        right = np.cross(d, back) * -1.0                # her right, seen up the arm
        crease = 0.0012 * np.sin(t * 9.0) * smooth(0.3, 1.0, t) * smooth(2.0, 1.5, t)
        r = c + np.outer(np.cos(a) * (rb + crease), back) + np.outer(np.sin(a) * (ra + crease), np.cross(d, back))
        out.append(r)
    out = np.array(out)
    part = Part('Sleeve.L', out, 'Coat', (470, 480), lambda p: arm_weights(p, 1))
    return part if side > 0 else mirrored(part, 'Sleeve.R', lambda p: arm_weights(p, -1))


def mirrored(part, name, weights):
    """The same part on her other side; it uses the same picture."""
    r = part.rings.copy()
    r[..., 0] *= -1
    # Turning the ring round keeps its outside out; the picture turns with it.
    r = np.concatenate([r[:, :1], r[:, :0:-1]], axis=1)
    return Part(name, r, part.cloth, part.size, weights, v=part.v, u=part.u[::-1], mirror=True)


# The hood lies on her back, open; its edge comes round her neck to the front.
def hood(cols=40):
    a = TAU * np.arange(cols) / cols
    f = (1 - np.cos(a)) / 2                              # 0 behind her, 1 in front
    side = np.sin(a) ** 2
    def mix(back, flank, front):
        lo = back + (flank - back) * smooth(0.0, 0.5, f)
        near = np.clip(1.0 - np.abs(a - math.pi) / (math.pi / 2), 0, 1)
        return np.where(f < 0.5, lo, flank + (front - flank) * near ** 1.45)
    # Points round the cloth: radius sideways, radius front/back, height.
    prof = [
        # (sideways)             (front/back)              (height)
        (mix(.036, .036, .030), mix(.032, .034, .026), mix(.4740, .4740, .4540)),
        (mix(.041, .041, .032), mix(.038, .039, .031), mix(.4830, .4840, .4600)),
        (mix(.050, .0480, .034), mix(.052, .045, .036), mix(.4960, .4970, .4640)),
        (mix(.062, .0555, .036), mix(.069, .052, .041), mix(.5085, .5085, .4660)),
        (mix(.077, .0675, .039), mix(.084, .058, .047), mix(.5135, .5150, .4690)),
        (mix(.0870, .0780, .043), mix(.096, .064, .0520), mix(.5105, .5115, .4665)),
        (mix(.0930, .0835, .048), mix(.1035, .0675, .0545), mix(.4985, .5000, .4600)),
        (mix(.0945, .0840, .049), mix(.1065, .0675, .0545), mix(.4840, .4850, .4530)),
        (mix(.0925, .0820, .049), mix(.1055, .0660, .0535), mix(.4660, .4740, .4490)),
        (mix(.0845, .0770, .047), mix(.1000, .0620, .0510), mix(.4460, .4650, .4465)),
        (mix(.0720, .0700, .044), mix(.0905, .0565, .0470), mix(.4265, .4600, .4465)),
        (mix(.0480, .0600, .040), mix(.0780, .0500, .0420), mix(.4130, .4590, .4490)),
    ]
    out = []
    # The two edges meet in a V under her chin.
    vee = np.exp(-((a - math.pi) / 0.30) ** 2)
    for j, (rx, ry, h) in enumerate(prof):
        s, c = np.sin(a), np.cos(a)
        x = -rx * np.sign(s) * np.abs(s) ** 0.92
        y = 0.006 + ry * c
        z = h - vee * 0.0070 * smooth(0, 4, j) * smooth(11, 6, j)
        out.append(np.stack([x, y, z], axis=1))
    # Listed from the inside of the neck over the edge and down: turn it over so
    # that it runs from the bottom up on the outside.
    out = np.array(out)[::-1]
    def weights(p):
        w = torso_weights(p, hood=True)
        hang = 0.75 * smooth(0.02, 0.085, p[1]) 
        w = {k: q * (1 - hang) for k, q in w.items()}
        w['Hood'] = hang
        return w
    return Part('Hood', out, 'Coat', (740, 400), weights)


def neck(cols=20):
    a = TAU * np.arange(cols) / cols
    # The jersey fills the hood: from above, past her chin, it is what is seen there.
    rows = [ring(a, r, r * f, r * b, 2.0, cy=0.004, z=z) for z, r, f, b in
            ((0.430, .0480, .95, .95), (0.448, .0430, .95, .95), (0.462, .0400, .84, .98), (0.4760, .0425, .68, 1.04), (0.4770, .0350, .74, .98), (0.4745, .0265, .95, .95), (0.485, .0262, .95, .95), (0.510, .0310, .95, .95))]
    def weights(p):
        n = float(smooth(0.455, 0.480, p[2]))
        return {'Neck': n, 'Chest': 1 - n}
    return Part('Neck', rows, 'Skin', (220, 160), weights)


TOGGLES = (0.4275, 0.3570, 0.2855)


def toggles():
    """Horn pegs and the cords that hold them."""
    parts = []
    for k, z in enumerate(TOGGLES):
        n = np.array([0.0, -1.0, 0.0])
        lean = math.radians(16)
        up = np.array([math.sin(lean), 0.0, math.cos(lean)])
        slope = (coat_y(0, z + 0.01) - coat_y(0, z - 0.01)) / 0.02
        up[1] = up[2] * slope
        up /= np.linalg.norm(up)
        back = np.array([0, 1.0, 0]) - up * up[1]
        back /= np.linalg.norm(back)
        x = np.cross(up, back) * -1.0
        x = np.cross(back, up)
        c = np.array([0.0012, float(coat_y(0.0, z)) - 0.0062, z])
        a = TAU * np.arange(8) / 8
        rows = []
        for h, r in ((-1, .02), (-.92, .46), (-.60, .82), (0, 1.0), (.60, .82), (.92, .46), (1, .02)):
            rows.append(c + up * h * 0.0185 + np.outer(np.cos(a) * r * 0.0056, back) + np.outer(-np.sin(a) * r * 0.0074, x))
        parts.append(Part('Horn.%d' % k, rows, 'Horn', (70, 110), lambda p: torso_weights(p)))
        # Two cords, one above the other, from patch to patch.
        for m, dz in enumerate((-0.0032, 0.0032)):
            b = TAU * np.arange(5) / 5
            rows = []
            for s in np.linspace(-1, 1, 5):
                px, pz = s * 0.0310, z + dz * (1.0 - 0.15 * s * s)
                y = float(coat_y(px, pz)) - 0.0016 - 0.0020 * (1 - s * s)
                rows.append(np.array([px, y, pz]) + np.outer(np.cos(b) * 0.0021, [0, 1, 0]) + np.outer(np.sin(b) * 0.0021, [0, 0, 1]))
            parts.append(Part('Cord.%d.%d' % (k, m), rows, 'Cord', (60, 24), lambda p: torso_weights(p)))
    return parts


# ---- hands ---------------------------------------------------------------
def _hand_frame():
    # The hand hangs more than the arm does.
    down = (WRIST - ELBOW) / np.linalg.norm(WRIST - ELBOW) * 0.45 + np.array([0.0, -0.06, -0.55])
    down /= np.linalg.norm(down)
    front = np.array([0, -1.0, 0]) - down * -down[1]
    front /= np.linalg.norm(front)
    out_ = np.cross(front, down)
    out_ *= np.sign(out_[0])
    turn = math.radians(42)
    front, out_ = front * math.cos(turn) - out_ * math.sin(turn), out_ * math.cos(turn) + front * math.sin(turn)
    return down, front, out_            # along, to the thumb, out from her


def hand(mitten, cols=14):
    """Her left hand is in the mitten; her right is bare."""
    down, front, out_ = _hand_frame()
    if mitten:
        rows = [(-.026, .0190, .0170, 0), (-.012, .0196, .0174, 0), (.004, .0205, .0182, 0), (.016, .0232, .0186, .0004), (.028, .0250, .0186, .0008), (.040, .0248, .0178, .0010),
                (.051, .0222, .0160, .0010), (.060, .0168, .0126, .0006), (.066, .0090, .0072, .0002), (.0682, .0004, .0004, 0)]
        thumb = [(0, .0080), (.007, .0096), (.015, .0100), (.022, .0094), (.0285, .0070), (.0325, .0036), (.0338, .0003)]
    else:
        rows = [(-.026, .0140, .0125, 0), (-.010, .0142, .0126, 0), (.004, .0165, .0140, 0), (.015, .0200, .0144, .0004), (.026, .0214, .0142, .0008), (.036, .0208, .0134, .0010),
                (.046, .0184, .0118, .0010), (.054, .0140, .0092, .0006), (.0592, .0076, .0054, .0002), (.0610, .0004, .0004, 0)]
        thumb = [(0, .0070), (.007, .0084), (.014, .0086), (.021, .0080), (.027, .0060), (.0305, .0031), (.0318, .0003)]
    a = TAU * np.arange(cols) / cols
    # Rings run from the tips up to the wrist, so that the outside is out.
    body = [WRIST + down * t + front * s + np.outer(np.cos(a) * rf, -front) + np.outer(np.sin(a) * ro, np.cross(-down, -front))
            for t, rf, ro, s in rows[::-1]]
    side, sign = ('L', 1) if mitten else ('R', -1)
    cloth = 'Mitten' if mitten else 'Skin'
    b = TAU * np.arange(8) / 8
    root = WRIST + down * 0.0150 + front * (0.0120 if mitten else 0.0090) - out_ * 0.0030
    way = down * 0.62 + front * 0.74 - out_ * 0.24
    way /= np.linalg.norm(way)
    e = -front - way * np.dot(-front, way)
    e /= np.linalg.norm(e)
    digit = [root + way * t + way * 0 + np.outer(np.cos(b) * r, e) + np.outer(np.sin(b) * r * 0.92, np.cross(-way, e)) for t, r in thumb[::-1]]
    # The thumb bends back a little toward the palm.
    digit = [d + down * 0.10 * (t / 0.034) ** 2 * 0.034 for d, (t, r) in zip(digit, thumb[::-1])]
    bone = 'Hand.' + side
    parts = [Part(bone, body, cloth, (260, 260), lambda p: {bone: 1.0}), Part('Thumb.' + side, digit, cloth, (130, 130), lambda p: {bone: 1.0})]
    if not mitten:
        for p in parts:
            m = mirrored(p, p.name, p.weights)
            p.rings, p.u = m.rings, 1.0 - m.u           # its own picture, not the mitten's
    return parts


# ---- legs ----------------------------------------------------------------
def leg(side, cols=12):
    a = TAU * np.arange(cols) / cols
    path = PchipInterpolator((ANKLE[2] - 0.02, ANKLE[2], KNEE[2], HIP[2], 0.33), np.array([ANKLE, ANKLE, KNEE, HIP, HIP]) * [1, 1, 0])
    rows = []
    for z, r in ((0.050, .0196), (0.080, .0212), (0.110, .0227), (0.135, .0240), (0.152, .0247), (0.170, .0254), (0.190, .0262),
                 (0.220, .0277), (0.290, .0300)):
        c = path(z)
        q = ring(a, r, r * 0.98, r * 1.02, 2.0, cx=c[0], cy=c[1], z=z)
        rows.append(q)
    part = Part('Leg.L', rows, 'Tights', (230, 380), lambda p: leg_weights(p, 'L'))
    return part if side > 0 else mirrored(part, 'Leg.R', lambda p: leg_weights(p, 'R'))


def boot(side, cols=20):
    a = TAU * np.arange(cols) / cols
    cx, cy = ANKLE[0], ANKLE[1]
    # height, half width, front, back, how square
    prof = [(0.0004, .0003, .0170, -.0120, 2.0), (0.0004, .0110, .0300, .0110, 2.0), (0.0004, .0212, .0510, .0215, 2.05), (0.0022, .0258, .0606, .0262, 2.1), (0.0058, .0290, .0672, .0288, 2.1), (0.0100, .0309, .0708, .0299, 2.1),
            (0.0145, .0319, .0722, .0302, 2.1), (0.0200, .0321, .0716, .0300, 2.1), (0.0260, .0315, .0686, .0293, 2.05), (0.0315, .0304, .0632, .0284, 2.0), (0.0365, .0290, .0548, .0274, 2.0),
            (0.0410, .0275, .0440, .0265, 2.0), (0.0460, .0261, .0340, .0258, 2.0), (0.0540, .0252, .0274, .0253, 2.0), (0.0650, .0252, .0258, .0254, 2.0), (0.0710, .0259, .0265, .0261, 2.0),
            (0.0750, .0266, .0272, .0268, 2.0), (0.0780, .0258, .0264, .0260, 2.0), (0.0772, .0234, .0238, .0236, 2.0), (0.0680, .0213, .0216, .0214, 2.0)]
    rows = []
    for h, w, f, b, p in prof:
        q = ring(a, w * 0.955, f * 0.965, b * 0.97, p, cx=cx, cy=cy, z=h)
        # Her toes point out a little.
        ahead = np.clip(cy - q[:, 1], 0, None)
        q[:, 0] += ahead * 0.20 + 0.0030 * smooth(0.02, 0.06, ahead) * smooth(0.05, 0.02, h)
        rows.append(q)
    def weights(s):
        def f(p):
            k = float(smooth(0.068, 0.040, p[2]))
            return {'Foot.' + s: k, 'LowerLeg.' + s: 1 - k}
        return f
    part = Part('Boot.L', rows, 'Boots', (460, 280), weights('L'))
    return part if side > 0 else mirrored(part, 'Boot.R', weights('R'))


# ---- bones and weights ---------------------------------------------------
EYE_AT = grow([EYE[0], float(face_y(EYE[0], EYE[1])), EYE[1]])
BROW_AT = grow([BROW[0], float(face_y(*BROW)), BROW[1]])
MOUTH_AT = grow([MOUTH[0], float(face_y(*MOUTH)), MOUTH[1]])
BONES = {
    'Root': ((0, 0, 0), (0, 0, 0.06), None),
    'Hips': ((0, 0.004, 0.285), (0, 0.004, 0.335), 'Root'),
    'Spine': ((0, 0.004, 0.335), (0, 0.004, 0.400), 'Hips'),
    'Chest': ((0, 0.004, 0.400), (0, 0.004, 0.462), 'Spine'),
    'Neck': ((0, 0.006, 0.462), (0, 0.006, 0.505), 'Chest'),
    'Head': ((0, 0.006, 0.505), (0, 0.006, 0.690), 'Neck'),
    'Eye.L': (tuple(EYE_AT), tuple(EYE_AT + [0, 0, 0.012]), 'Head'),
    'Eye.R': (tuple(EYE_AT * [-1, 1, 1]), tuple(EYE_AT * [-1, 1, 1] + [0, 0, 0.012]), 'Head'),
    'Brow.L': (tuple(BROW_AT), tuple(BROW_AT + [0, 0, 0.012]), 'Head'),
    'Brow.R': (tuple(BROW_AT * [-1, 1, 1]), tuple(BROW_AT * [-1, 1, 1] + [0, 0, 0.012]), 'Head'),
    'Mouth.L': (tuple(MOUTH_AT), tuple(MOUTH_AT + [0, 0, 0.012]), 'Head'),
    'Mouth.R': (tuple(MOUTH_AT * [-1, 1, 1]), tuple(MOUTH_AT * [-1, 1, 1] + [0, 0, 0.012]), 'Head'),
    'Hair.B': ((0, 0.080, 0.606), (0, 0.106, 0.500), 'Head'),
    'Hair.L': ((0.102, -0.010, 0.606), (0.112, -0.020, 0.500), 'Head'),
    'Hair.R': ((-0.102, -0.010, 0.606), (-0.112, -0.020, 0.500), 'Head'),
    'Pompom': (tuple(grow(HAT_AT + HAT_UP * 0.132)), tuple(grow(HAT_AT + HAT_UP * 0.190)), 'Head'),
    'Hood': ((0, 0.045, 0.485), (0, 0.095, 0.425), 'Chest'),
}
for _s, _k in (('L', 1), ('R', -1)):
    _m = np.array([_k, 1, 1])
    _d = (WRIST - ELBOW) / np.linalg.norm(WRIST - ELBOW)
    BONES['UpperArm.' + _s] = (tuple(SHOULDER * _m), tuple(ELBOW * _m), 'Chest')
    BONES['LowerArm.' + _s] = (tuple(ELBOW * _m), tuple(WRIST * _m), 'UpperArm.' + _s)
    BONES['Hand.' + _s] = (tuple(WRIST * _m), tuple((WRIST + _d * 0.055) * _m), 'LowerArm.' + _s)
    BONES['UpperLeg.' + _s] = (tuple(HIP * _m), tuple(KNEE * _m), 'Hips')
    BONES['LowerLeg.' + _s] = (tuple(KNEE * _m), tuple(ANKLE * _m), 'UpperLeg.' + _s)
    BONES['Hem.F' + _s] = (tuple(np.array([0.041, -0.020, 0.290]) * _m), tuple(np.array([0.050, -0.080, 0.172]) * _m), 'Hips')
    BONES['Hem.B' + _s] = (tuple(np.array([0.041, 0.028, 0.290]) * _m), tuple(np.array([0.050, 0.088, 0.172]) * _m), 'Hips')
    BONES['Foot.' + _s] = (tuple(ANKLE * _m), tuple((ANKLE + [0.003, -0.055, -0.036]) * _m), 'LowerLeg.' + _s)


def torso_weights(p, hood=False):
    x, y, z = p
    up, top = float(smooth(0.29, 0.36, z)), float(smooth(0.375, 0.440, z))
    w = {'Hips': 1 - up, 'Spine': up * (1 - top), 'Chest': up * top}
    if hood:
        w = {'Chest': 1.0}
    if z > 0.468:
        n = float(smooth(0.468, 0.520, z)) * 0.45
        w['Chest'] *= 1 - n
        w['Neck'] = n
    if not hood:
        reach = float(smooth(0.045, 0.080, abs(x)) * smooth(0.385, 0.440, z)) * 0.42
        if reach > 0:
            w = {k: q * (1 - reach) for k, q in w.items()}
            w['UpperArm.L' if x > 0 else 'UpperArm.R'] = reach
        low = float(smooth(0.318, 0.226, z)) * 0.98
        if low > 0:
            w = {k: q * (1 - low) for k, q in w.items()}
            # A quarter of the skirt for each leg, before it and behind it.
            l, f = float(smooth(-0.045, 0.045, x)), float(smooth(0.040, -0.032, y))
            for k, q in {'Hem.FL': f * l, 'Hem.FR': f * (1 - l), 'Hem.BL': (1 - f) * l, 'Hem.BR': (1 - f) * (1 - l)}.items():
                w[k] = low * q
    return w


def _along(p, a, b):
    ab = np.asarray(b) - a
    return float(np.dot(p - np.asarray(a), ab) / np.dot(ab, ab))


def arm_weights(p, side):
    q = np.array([p[0] * side, p[1], p[2]])
    s = 'L' if side > 0 else 'R'
    top = 1.0 - float(smooth(-0.30, 0.18, _along(q, SHOULDER, ELBOW)))
    bend = float(smooth(-0.24, 0.24, _along(q, ELBOW, WRIST)))
    w = {'Chest': top * 0.60, 'UpperArm.' + s: (1 - bend) * (1 - top * 0.60), 'LowerArm.' + s: bend * (1 - top * 0.60)}
    return w


def leg_weights(p, s):
    k = float(smooth(0.195, 0.145, p[2]))
    return {'UpperLeg.' + s: 1 - k, 'LowerLeg.' + s: k}


def all_parts():
    parts = [head(), eye(1), eye(-1), hair()] + [fringe(k) for k in range(4)] + [hat(), pompom(), coat(), hood(), neck()]
    parts += toggles()
    parts += [sleeve(1), sleeve(-1)] + hand(True) + hand(False) + [leg(1), leg(-1), boot(1), boot(-1)]
    for p in parts:
        assert p.volume() > 0, '%s is inside out (%g)' % (p.name, p.volume())
    return parts


if __name__ == '__main__':
    total = 0
    for p in all_parts():
        r, c = p.rings.shape[:2]
        total += (r - 1) * c * 2
        lo, hi = p.rings.min(axis=(0, 1)), p.rings.max(axis=(0, 1))
        print('%-10s %3d x %2d  %5d tris  vol %.2e  %s %s' % (p.name, r, c, (r - 1) * c * 2, p.volume(), lo.round(3), hi.round(3)))
    print('tris', total)
