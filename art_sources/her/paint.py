"""Paints her: one picture for her colours and one for the relief of her cloth.

Each part of `shape.py` has a rectangle. For every dot of it the place on her is
known, so a stitch, a strand or an eyebrow is painted where it lies on her.
"""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

import shape
from shape import TAU, smooth

SIZE = 2048
# Far away the picture is drawn small, and a dot then holds what lies beside its
# rectangle too.
PAD = 14


def rgb(*c):
    return np.array(c, float) / 255.0


SKIN, EYE, HAIR = rgb(242, 214, 198), rgb(40, 33, 33), rgb(52, 45, 44)
WOOL, COAT, TIGHTS = rgb(238, 228, 212), rgb(151, 170, 177), rgb(132, 135, 141)
BOOTS, MITTEN, HORN = rgb(60, 66, 74), rgb(154, 61, 38), rgb(168, 130, 92)
CORD, PATCH = rgb(222, 212, 192), rgb(82, 84, 92)


def pack(parts):
    """A place for every rectangle, as large as there is room for."""
    asked = [p.size for p in parts]
    for k in np.arange(1.0, 0.7, -0.01):
        for p, size in zip(parts, asked):
            p.size = tuple(int(round(n * k)) for n in size)
        boxes = places(parts)
        if boxes:
            print('### picture at', round(k, 2))
            return boxes
    raise AssertionError('no room')


def places(parts):
    """A place for every rectangle, or None. Mirrored parts share one."""
    free, boxes = [(0, 0, SIZE, SIZE)], {}
    for p in sorted((p for p in parts if not p.mirror), key=lambda p: (-max(p.size), -min(p.size))):
        w, h = p.size[0] + 2 * PAD, p.size[1] + 2 * PAD
        fits = [(min(f[2] - w, f[3] - h), f) for f in free if f[2] >= w and f[3] >= h]
        if not fits:
            return None
        x, y = min(fits)[1][:2]
        boxes[p.name] = (x + PAD, y + PAD, p.size[0], p.size[1])
        cut = []
        for a, b, c, d in free:
            if a >= x + w or b >= y + h or a + c <= x or b + d <= y:
                cut.append((a, b, c, d))
                continue
            cut += [(a, b, x - a, d), (x + w, b, a + c - x - w, d), (a, b, c, y - b), (a, y + h, c, b + d - y - h)]
        cut = [f for f in set(cut) if f[2] > 0 and f[3] > 0]
        free = [f for f in cut if not any(g != f and g[0] <= f[0] and g[1] <= f[1] and g[0] + g[2] >= f[0] + f[2] and g[1] + g[3] >= f[1] + f[3] for g in cut)]
    for p in parts:
        if p.mirror:
            boxes[p.name] = boxes[p.name.replace('.R', '.L')]
    return boxes


def surface(part, w, h):
    """The place, the way out and the measure of every dot, with a margin."""
    r = part.rings
    cols, rows = r.shape[1], r.shape[0]
    u = (np.arange(-PAD, w + PAD) + 0.5) / w
    v = 1.0 - (np.arange(-PAD, h + PAD) + 0.5) / h
    i = np.interp(np.mod(u, 1.0), part.u, np.arange(cols + 1)) + 3
    j = np.interp(np.clip(v, 0, 1), part.v, np.arange(rows))
    wide = np.concatenate([r[:, -3:], r, r[:, :4]], axis=1)
    J, I = np.meshgrid(j, i, indexing='ij')
    P = np.stack([map_coordinates(wide[..., k], [J, I], order=1 if min(rows, cols) < 4 else 3, mode='nearest') for k in range(3)], axis=-1)
    du = (np.roll(P, -1, 1) - np.roll(P, 1, 1)) / 2
    du[:, 0], du[:, -1] = du[:, 1], du[:, -2]
    dv = -(np.roll(P, -1, 0) - np.roll(P, 1, 0)) / 2
    dv[0], dv[-1] = dv[1], dv[-2]
    n = np.cross(du, dv)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)
    su, sv = np.linalg.norm(du, axis=-1), np.linalg.norm(dv, axis=-1)
    U, V = np.meshgrid(np.mod(u, 1.0), np.clip(v, 0, 1))
    return P, n, su, sv, U, V


def grain(shape_, seed, size):
    """Even noise that closes round the part, with the margin."""
    r = np.random.default_rng(seed).standard_normal((shape_[0], shape_[1] - 2 * PAD))
    g = gaussian_filter(r, size, mode='wrap')
    return np.pad(g / max(g.std(), 1e-9), ((0, 0), (PAD, PAD)), mode='wrap')


def knit(u, rows, count, slant=0.55):
    """Columns of V stitches: how high the wool stands, 0 to 1."""
    s = np.mod(u * count, 1.0) * 2 - 1
    t = rows - np.abs(s) * slant
    leg = np.sin(np.pi * np.clip(np.abs(s) * 0.94 + 0.03, 0, 1)) ** 0.55
    turn = (0.5 + 0.5 * np.cos(TAU * t)) ** 0.7
    return leg * (0.30 + 0.70 * turn)


def stroke(d, half, soft):
    return 1.0 - smooth(half - soft, half + soft, np.abs(d))


def paint(part, P, N, U, V):
    """Colour and height of a part. Heights are in her units."""
    if part.name == 'Head' or part.cloth in ('Hair', 'Beanie', 'Pompom', 'Eye'):
        P = shape.ungrow(P)
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    one = np.ones(x.shape + (1,))
    h = np.zeros(x.shape)
    seed = sum(map(ord, part.name))
    fine = grain(x.shape, seed, 1.1)
    soft = grain(x.shape, seed + 1, 7)
    broad = grain(x.shape, seed + 2, 34)
    mix = lambda a, b, k: a + (b - a) * np.clip(k, 0, 1)[..., None]
    if part.name in ('Head', 'Neck'):
        c = one * SKIN * (1 + 0.006 * fine + 0.008 * broad)[..., None]
        front = smooth(0.0, -0.03, y)
        side = np.abs(x)
        if part.name == 'Head':
            # The light on her comes from above: her forehead and her cheeks have
            # more of it, and her skin is warmer where it turns away.
            c = mix(c, rgb(248, 222, 207), np.exp(-(x / 0.050) ** 2 - ((z - 0.600) / 0.030) ** 2) * front * 0.55)
            c = mix(c, rgb(226, 176, 160), smooth(0.056, 0.096, np.hypot(x, (z - 0.588) * 1.10)) * front * 0.50)
        blush = np.exp(-(np.abs(side - 0.0500) / 0.0185) ** 2.2 - (np.abs(z - 0.5690) / 0.0145) ** 2.2) * front
        c = mix(c, rgb(227, 150, 138), blush * 0.40)
        # Her nose: rosy, light on its bridge and its tip, soft shade under it.
        near = np.exp(-(x / 0.0100) ** 2 - ((z - 0.5745) / 0.0100) ** 2) * front
        c = mix(c, rgb(231, 164, 147), near * 0.52)
        lit = np.exp(-(x / 0.0030) ** 2 - (np.where(z > 0.578, z - 0.578, (z - 0.578) * 1.7) / 0.0068) ** 2) * front
        c = mix(c, rgb(255, 232, 218), lit * 0.46)
        under = np.exp(-(np.abs(x) / 0.0070) ** 2.4 - ((z - 0.5672 - 6.0 * x * x) / 0.0019) ** 2) * front
        c = mix(c, rgb(190, 124, 110), under * 0.66)
        wing = np.exp(-((side - 0.0066) / 0.0017) ** 2 - ((z - 0.5716) / 0.0030) ** 2) * front
        c = mix(c, rgb(206, 142, 126), wing * 0.34)
        # Eyebrows: one stroke of a brush, thick inside, thin and lower outside.
        t = (side - shape.BROW[0]) / 0.0106
        # The game looks at her from above, where a level brow looks cross: its
        # inner end is higher.
        line = shape.BROW[1] + 0.0010 * (1 - t * t) - 0.0016 * t
        half = 0.00134 * np.clip(1 - np.abs(t) ** 3.0, 0, 1) ** 0.75 * (1.0 - 0.16 * t)
        hairs = 1.0 + 0.10 * np.sin(x * 9000 + z * 5200)
        k = stroke(z - line, half * hairs + 1e-6, 0.00036) * (np.abs(t) < 1) * front
        c = mix(c, rgb(58, 43, 40), k * 0.96)
        # Her eyes lie in soft hollows, and a fold over each is a thin line.
        ex, ez = (side - shape.EYE[0]), z - shape.EYE[1]
        c = mix(c, rgb(214, 160, 145), np.exp(-(ex / 0.0135) ** 2 - ((ez - 0.001) / 0.0150) ** 2) * front * 0.30)
        t = ex / 0.0088
        k = stroke(ez - 0.0128 + 0.0030 * t * t, 0.00030 * np.clip(1 - t * t, 0, 1) + 1e-6, 0.00045) * (np.abs(t) < 1) * front
        c = mix(c, rgb(176, 122, 110), k * 0.30)
        # A small closed mouth: one straight line, the lip under it with a
        # little light, and the small shade below that.
        t = x / 0.0112
        line = shape.MOUTH[1] - 0.0002 * (1 - t * t)
        k = stroke(z - line, 0.00086 * np.clip(1 - t ** 4, 0, 1) ** 0.6 + 1e-6, 0.00036) * (np.abs(t) < 1) * front
        c = mix(c, rgb(222, 146, 134), np.exp(-(x / 0.0085) ** 2 - ((z - line + 0.0024) / 0.0021) ** 2) * front * 0.32)
        c = mix(c, rgb(250, 206, 192), np.exp(-(x / 0.0040) ** 2 - ((z - line + 0.0032) / 0.0009) ** 2) * front * 0.45)
        c = mix(c, rgb(204, 144, 129), np.exp(-(x / 0.0062) ** 2 - ((z - line + 0.0068) / 0.0016) ** 2) * front * 0.22)
        c = mix(c, rgb(104, 56, 50), k)
        c = mix(c, rgb(120, 66, 58), np.exp(-((side - 0.0109) / 0.0011) ** 2 - ((z - shape.MOUTH[1]) / 0.0010) ** 2) * front * 0.35)
        h -= 0.0008 * np.exp(-(t / 0.9) ** 4 - ((z - line) / 0.0014) ** 2) * front
        if part.name == 'Neck':
            # The dark jersey under the coat.
            c = mix(c, rgb(84, 82, 86), np.maximum(smooth(0.4728, 0.4716, z), smooth(0.0275, 0.0290, np.hypot(x, y - 0.004)) * (z < 0.480)))
    elif part.cloth == 'Skin':
        far = np.clip(-(P - shape.WRIST * [-1, 1, 1]) @ ((shape.ELBOW - shape.WRIST) * [-1, 1, 1] / np.linalg.norm(shape.ELBOW - shape.WRIST)), 0, None)
        c = one * SKIN * (1 + 0.006 * fine)[..., None]
        c = mix(c, rgb(236, 160, 150), 0.62 * smooth(0.012, 0.055, far))
        if part.name.startswith('Hand'):
            # Three soft lines part her fingers.
            down, front, out_ = shape._hand_frame()
            f = (P - shape.WRIST * [-1, 1, 1]) @ (front * [-1, 1, 1])
            for at in (-0.0085, 0.0, 0.0085):
                line = np.exp(-((f - at * (1 - 0.35 * smooth(0.04, 0.06, far))) / 0.0011) ** 2) * smooth(0.024, 0.040, far)
                h -= 0.0011 * line
                c = mix(c, rgb(206, 128, 118), line * 0.45)
    elif part.cloth == 'Eye':
        # Dark, but not a hole: brown light gathers low in it, and the sky is a
        # small spot high in it.
        q = part.rings.reshape(-1, 3)
        q = shape.ungrow(q)
        mid, wide = (q.max(0) + q.min(0)) / 2, (q.max(0) - q.min(0)) / 2
        ex, ez = (x - mid[0]) / wide[0], (z - mid[2]) / wide[2]
        c = one * EYE
        c = mix(c, rgb(104, 70, 54), np.exp(-(ex / 0.62) ** 2 - ((ez + 0.55) / 0.36) ** 2) * 0.36)
        c = mix(c, rgb(24, 19, 20), smooth(0.80, 1.0, np.hypot(ex, ez)) * 0.7)
        c = mix(c, rgb(246, 244, 240), smooth(1.12, 0.72, np.hypot((ex + 0.24) / 0.21, (ez - 0.46) / 0.13)) * 0.88)
        c = mix(c, rgb(190, 172, 160), smooth(1.2, 0.4, np.hypot((ex - 0.30) / 0.17, (ez + 0.46) / 0.11)) * 0.18)
    elif part.cloth == 'Hair':
        wide = 0.62 if part.name == 'Hair' else 0.10
        along = z
        def strands(width, seed_, length):
            # One line of noise along each strand, bent a little on the way down.
            r = np.random.default_rng(seed_)
            count = max(int(round(wide / width)), 8)
            table = gaussian_filter(r.standard_normal((64, count)), (3.0, 1.2), mode='wrap')
            table /= table.std()
            table = np.concatenate([table, table[:, :1]], axis=1)
            q = np.mod(U * count + (0.6 if part.name == 'Hair' else 0.0) * np.sin(along * 55 + np.mod(np.round(U * 9), 9)), count)
            return map_coordinates(table, [np.mod((along - 0.5) / length, 63), q], order=1, mode='wrap')
        a, b, d = strands(0.00055, seed, 0.02), strands(0.0017, 7, 0.05), strands(0.0052, 8, 0.12)
        # The fringe lies flat and faces the light, so its strands are finer.
        fine = 1.0 if part.name == 'Hair' else 0.30
        h += (0.00014 * a + 0.00030 * b + 0.0009 * d) * fine
        tone = (0.055 * a + 0.075 * b + 0.10 * d) * (0.5 + 0.5 * fine)
        c = one * HAIR * (1 + tone)[..., None]
        c = mix(c, rgb(98, 83, 79), smooth(0.6, 2.4, b + 0.5 * a) * 0.40 * fine)
        # A band of light lies across the fringe and round the fullest part of
        # the bob, broken up by the locks.
        at, high = (0.5640, 0.0190) if part.name == 'Hair' else (0.6440, 0.0070)
        band = np.exp(-((z - at - 0.0030 * d) / high) ** 2) * np.clip(0.55 + (0.32 * d + 0.20 * b) * fine, 0, 1.4)
        c = mix(c, rgb(124, 108, 102), band * (0.34 if part.name == 'Hair' else 0.30))
        # The ends are brown where light comes through them.
        thin = smooth(0.5300, 0.5160, z) if part.name == 'Hair' else smooth(0.6335, 0.6300, z + 0.0088 * (np.abs(x) / 0.0835) ** 2.2)
        c = mix(c, rgb(88, 58, 48), thin * 0.40)
        # Darker where it goes under the hat, and at the tips.
        c = c * (1 - 0.22 * smooth(0.625, 0.655, z) - 0.18 * smooth(0.532, 0.516, z))[..., None]
    elif part.name == 'Beanie':
        r = shape.HAT
        up = (P - shape.HAT_AT) @ shape.HAT_UP
        cuff = V < part.v[12]
        s = np.interp(V, part.v, np.arange(len(part.v)))
        rise = np.cumsum(np.concatenate([[0], np.linalg.norm(np.diff(r, axis=0), axis=1)]))
        run = np.interp(V, part.v, rise)
        wool = knit(U, run / 0.0108, 24)
        fold = smooth(10.6, 11.6, s) * smooth(13.4, 12.4, s)
        flat = smooth(22.0, 19.5, s) * (1 - 0.7 * fold)
        fibre = grain(x.shape, seed + 3, (2.2, 0.8))
        h += (0.0012 * wool + 0.00010 * fibre) * flat - 0.0008 * np.exp(-((s - 3.0) / 0.8) ** 2)
        c = one * WOOL * (1 + 0.020 * fibre + 0.018 * broad)[..., None]
        c = mix(c, rgb(196, 178, 156), (1 - wool) ** 1.5 * 0.32 * flat)
        c = mix(c, rgb(166, 148, 130), fold * 0.60)
    elif part.name == 'Pompom':
        fluff = grain(x.shape, seed, 0.9) * 0.8 + grain(x.shape, seed + 5, 2.0) * 0.5
        h += 0.00016 * fluff
        c = one * WOOL * (0.97 + 0.018 * fluff)[..., None]
        c = mix(c, rgb(212, 198, 180), smooth(0.0, -2.0, fluff) * 0.25)
    elif part.cloth == 'Coat':
        nap = grain(x.shape, seed + 4, (3.0, 0.9)) * 0.5 + fine * 0.5
        c = one * COAT * (1 + 0.014 * nap + 0.004 * soft + 0.007 * broad)[..., None]
        h += 0.00005 * nap + 0.00006 * soft
        if part.name == 'Coat':
            front = y < 0
            # The front edge laps over, a hand's breadth to one side.
            edge = 0.0018 + 0.0006 * np.sin(z * 60)
            step = x - edge
            h += front * 0.0024 * smooth(0.0010, -0.0010, step) * smooth(-0.030, -0.012, step)
            c = mix(c, rgb(92, 106, 118), front * np.exp(-((step - 0.0007) / 0.0011) ** 2) * 0.80)
            c = mix(c, rgb(172, 192, 202), front * np.exp(-((step + 0.0030) / 0.0016) ** 2) * 0.40)
            # Shoulder seam and the seams of the sleeves.
            for side in (-1, 1):
                for at in shape.TOGGLES:
                    px, pz = (x * side - 0.0385), z - at
                    # A leather patch: straight on the inside, round on the outside.
                    box = np.where(px < 0.0, np.maximum(np.abs(px) - 0.0100, np.abs(pz) - 0.0145),
                                   np.sqrt((px / 0.0115) ** 2 + (pz / 0.0145) ** 2) * 0.0130 - 0.0130)
                    on = front * smooth(0.0007, -0.0007, box)
                    c = mix(c, PATCH * (1 + 0.05 * soft)[..., None], on)
                    c = mix(c, rgb(62, 72, 82), front * smooth(0.0030, 0.0004, box) * (1 - on) * 0.45)
                    c = mix(c, rgb(120, 122, 130), on * np.exp(-((box + 0.0026) / 0.0005) ** 2) * (np.sin((px + pz) * 2600) > -0.2) * 0.55)
                    h += on * 0.0016
            # A turned hem with a line of stitches.
            hem = np.exp(-((z - 0.1880 - 0.002 * np.sin(U * TAU * 3)) / 0.0010) ** 2)
            h -= 0.0009 * hem
            c = mix(c, rgb(116, 134, 146), hem * 0.40)
            c = c * (1 - 0.10 * smooth(0.24, 0.17, z))[..., None]
            back = np.exp(-(x / 0.0010) ** 2) * (y > 0) * smooth(0.30, 0.27, z)
            h -= 0.0010 * back
            c = mix(c, rgb(112, 130, 142), back * 0.35)
        elif part.name == 'Hood':
            s = np.interp(V, part.v, np.arange(len(part.v)))
            # Listed from below: 0 the seam, 7 the edge, 11 inside at the neck.
            inside = smooth(8.2, 9.4, s)
            c = c * (1 - 0.34 * inside)[..., None]
            line = np.exp(-((s - 6.3) / 0.14) ** 2)
            h -= 0.0010 * line
            c = mix(c, rgb(112, 130, 142), line * 0.42)
            seam = smooth(0.8, 0.0, s)
            c = mix(c, rgb(100, 116, 128), seam * 0.6)
            back = np.exp(-(x / 0.0011) ** 2) * (y > 0) * (1 - inside)
            h -= 0.0009 * back
            c = mix(c, rgb(118, 136, 148), back * 0.35)
            sag = np.sin(z * 210 + 2.4 * np.abs(x) / 0.05) * smooth(0.02, 0.07, y) * (1 - inside)
            h += 0.0011 * sag
        else:
            s = np.interp(V, part.v, np.arange(len(part.v)))
            inside = smooth(2.6, 1.6, s)
            c = c * (1 - 0.50 * inside)[..., None]
            line = np.exp(-((s - 6.75) / 0.05) ** 2)
            h -= 0.0009 * line
            c = mix(c, rgb(112, 130, 142), line * 0.40)
            c = c * (1 - 0.08 * smooth(8.5, 4.5, s) * (1 - inside))[..., None]
    elif part.cloth == 'Tights':
        rib = np.cos(U * TAU * 30)
        h += 0.00014 * rib
        c = one * TIGHTS * (1 + 0.014 * rib + 0.012 * fine + 0.02 * broad)[..., None]
    elif part.cloth == 'Boots':
        c = one * BOOTS * (1 + 0.010 * fine + 0.03 * broad)[..., None]
        sole = smooth(0.0112, 0.0098, z)
        c = mix(c, rgb(44, 47, 53), sole * 0.9)
        welt = np.exp(-((z - 0.0122) / 0.0009) ** 2)
        c = mix(c, rgb(92, 99, 108), welt * 0.5)
        rim = smooth(0.0725, 0.0745, z)
        c = mix(c, rgb(78, 85, 94), rim * 0.6)
        toe = smooth(-0.030, -0.050, y) * smooth(0.012, 0.030, z)
        c = mix(c, rgb(86, 94, 104), toe * 0.35)
    elif part.cloth == 'Mitten':
        s = V * part.size[1]
        wool = knit(U, V * (13 if part.name.startswith('Hand') else 7), 16 if part.name.startswith('Hand') else 9, 0.5)
        h += 0.0010 * wool + 0.00012 * fine
        c = one * MITTEN * (1 + 0.03 * fine + 0.03 * broad)[..., None]
        c = mix(c, rgb(112, 38, 24), (1 - wool) ** 1.4 * 0.50)
    elif part.cloth == 'Horn':
        lines = np.sin(U * TAU * 3 + V * 9 + soft * 0.8)
        c = one * HORN * (1 + 0.07 * lines + 0.03 * fine)[..., None]
        c = mix(c, rgb(104, 72, 44), np.exp(-((V - 0.5) / 0.05) ** 2) * 0.55)
        c = mix(c, rgb(120, 84, 52), smooth(0.80, 1.0, np.abs(V * 2 - 1)) * 0.5)
    elif part.cloth == 'Cord':
        twist = np.sin(V * TAU * 11 + U * TAU)
        c = one * CORD * (1 + 0.10 * twist)[..., None]
    else:
        raise KeyError(part.name)
    return np.clip(c, 0, 1), h


def relief(h, su, sv):
    """The slope of the heights, as a normal map with +y up."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 / np.maximum(su, 1e-5)
    dy = -(np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2 / np.maximum(sv, 1e-5)
    dx[:, 0] = dx[:, -1] = 0
    dy[0] = dy[-1] = 0
    n = np.stack([-dx, -dy, np.ones_like(h)], axis=-1)
    n[..., :2] = np.clip(n[..., :2], -1.6, 1.6)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)


def pictures(parts):
    boxes = pack(parts)
    colour = np.ones((SIZE, SIZE, 3)) * 0.5
    normal = np.zeros((SIZE, SIZE, 3)) + [0, 0, 1.0]
    for p in parts:
        if p.mirror:
            continue
        x, y, w, h = boxes[p.name]
        P, N, su, sv, U, V = surface(p, w, h)
        c, height = paint(p, P, N, U, V)
        at = np.s_[y - PAD:y + h + PAD, x - PAD:x + w + PAD]
        colour[at] = c
        normal[at] = relief(height, su, sv)
    return boxes, colour, normal


if __name__ == '__main__':
    import sys
    from PIL import Image
    parts = shape.all_parts()
    boxes, colour, normal = pictures(parts)
    Image.fromarray((colour * 255 + 0.5).astype(np.uint8)).save(sys.argv[1])
    Image.fromarray(((normal * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(sys.argv[2])
