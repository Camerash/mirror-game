"""Her motions, as functions of time, solved and keyed on her bones.

    python motion.py HER.blend        (adds the actions and saves)

A pose is a set of channels: how her hips stand, how her back and head turn,
how her arms hang or where a hand reaches. Legs and reaching arms are solved,
so that a foot on the ground stays there. The Walk is made for `WALK_SPEED`.
Every motion that is held has a loop of its own (`...Hold`), so she breathes.
How one motion becomes the next is the game's (`world/character_visual.gd`).

Turns are in degrees about her axes, on top of the parent's: x leans an upright
bone forward and swings a hanging one back; y tips to her left; z turns her face
to her left. Her front is -y, her left is +x.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Quaternion, Vector
from scipy.interpolate import CubicSpline, PchipInterpolator

sys.path.insert(0, str(Path(__file__).resolve().parent))
import shape

FPS = 60
WALK_SPEED = 1.1
WALK_FRAMES = 30
CYCLE = WALK_SPEED * WALK_FRAMES / FPS         # ground covered in two steps
I = Quaternion()
REST = {b: (Vector(h), Vector(t), p) for b, (h, t, p) in shape.BONES.items()}
ORDER = list(REST)
SPRINGS = ('Hair.B', 'Hair.L', 'Hair.R', 'Pompom', 'Hood')


def E(x=0.0, y=0.0, z=0.0):
    return Euler((math.radians(x), math.radians(y), math.radians(z)), 'XYZ').to_quaternion()


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def keys(*points, soft=True):
    """A curve through (frame, value) that starts and ends at rest."""
    x, y = zip(*points)
    f = CubicSpline(x, y, bc_type='clamped') if soft else PchipInterpolator(x, y)
    return lambda t: float(f(min(max(t, x[0]), x[-1])))


def rest_dir(b):
    return (REST[b][1] - REST[b][0]).normalized()


def length(a, b):
    return (REST[b][0] - REST[a][0]).length


def soft(x, k=4.0):
    """x where it is above nothing, else nothing, without a corner."""
    return k * math.log(1 + math.exp(min(x / k, 40)))


def two_bone(root, l1, l2, target, pole):
    """A limb never comes to its full length: near it, it gives way softly, or
    the knee and the elbow would snap straight in one frame."""
    d = target - root
    reach = d.length / (l1 + l2)
    most, room = (l1 + l2) * 0.9985, (l1 + l2) * 0.018
    dist = d.length if d.length < most - room else most - room * math.exp(-(d.length - most + room) / room)
    dn = d.normalized()
    k = max(-1.0, min(1.0, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)))
    p = (pole - dn * pole.dot(dn)).normalized()
    return root + dn * (l1 * k) + p * (l1 * math.sqrt(1 - k * k)), root + dn * dist, reach


def aim(world, bone, way):
    return (world @ rest_dir(bone)).rotation_difference(way) @ world


SIDE = Vector((1, 0, 0))


def elbow_way(d, out):
    """The way her left elbow points, seen from her chest, when her wrist lies
    the way `d` from the shoulder: back when the arm hangs, down when it reaches
    forward, and `out` degrees from there to her side."""
    d = d.normalized()
    back, aside = SIDE.cross(d).normalized(), (SIDE - d * d.x).normalized()
    a = math.radians(out)
    return back * math.cos(a) + aside * math.sin(a)


def foot(side, x=0.0, y=0.0, z=0.0, pitch=0.0, turn=0.0):
    s = 1 if side == 'L' else -1
    a = Vector(shape.ANKLE) * 1.0
    return Vector((s * a.x + x, a.y + y, a.z + z)), E(pitch, 0, turn)


def solve(loc=(0, 0, 0), rel=None, feet=None, hands=None, free=0.0, arm=None):
    """The turn of every bone. `feet`: side -> (ankle, turn). `hands`: side ->
    (wrist, way of the hand, how much, way of the elbow or degrees for
    `elbow_way`). `arm`: her left arm as `Arm` has it, and how much. `free` lets
    the legs go from their feet to the turns in `rel`."""
    rel = dict(rel or {})
    feet = feet or {'L': foot('L'), 'R': foot('R')}
    hands = hands or {}
    world, head, out, reach = {}, {}, {}, 0.0
    for b in ORDER:
        h, _, par = REST[b]
        if par is None:
            world[b], head[b], out[b] = I, h.copy(), I
            continue
        pw = world[par]
        head[b] = head[par] + pw @ (h - REST[par][0])
        if b == 'Hips':
            head[b] = head[b] + Vector(loc)
        world[b] = pw @ rel.get(b, I)
        out[b] = pw.inverted() @ world[b]
    def place(b, w):
        """Turns a bone in the world and carries what hangs on it."""
        world[b] = w
        out[b] = world[REST[b][2]].inverted() @ w
        for c in ORDER:
            if REST[c][2] == b:
                head[c] = head[b] + w @ (REST[c][0] - REST[b][0])
                place(c, w @ out[c])
    for s, (ankle, turn) in feet.items():
        if free >= 1.0:
            break
        up, low, end = 'UpperLeg.' + s, 'LowerLeg.' + s, 'Foot.' + s
        was = {b: world[b].copy() for b in (up, low, end)}
        pw = world['Hips']
        side = 1 if s == 'L' else -1
        knee, at, r = two_bone(head[up], length(up, low), length(low, end), ankle, pw @ Vector((side * 0.10, -1, 0)))
        reach = max(reach, r)
        wu = aim(pw, up, (knee - head[up]).normalized())
        wl = aim(wu, low, (at - knee).normalized())
        place(up, wu.slerp(was[up], free))
        place(low, wl.slerp(was[low], free))
        place(end, turn.slerp(was[end], free))
    for s, (wrist, way, much, pole) in hands.items():
        if much <= 0.0:
            continue
        up, low, end = 'UpperArm.' + s, 'LowerArm.' + s, 'Hand.' + s
        target = head[end].lerp(Vector(wrist), much)
        if isinstance(pole, (int, float)):
            pole = elbow_way(world['Chest'].inverted() @ (target - head[up]), pole)
        elbow, at, r = two_bone(head[up], length(up, low), length(low, end), target, world['Chest'] @ Vector(pole))
        fk = [world[b].copy() for b in (up, low, end)]
        wu = aim(world['Chest'], up, (elbow - head[up]).normalized())
        wl = aim(wu, low, (at - elbow).normalized())
        we = aim(wl, end, Vector(way).normalized())
        place(up, fk[0].slerp(wu, much))
        place(low, fk[1].slerp(wl, much))
        place(end, fk[2].slerp(we, much))
    if arm and arm[1] > 0.0:
        ways, much = arm[0].ways(), arm[1]
        bones = ('UpperArm.L', 'LowerArm.L', 'Hand.L')
        was, w = [world[b].copy() for b in bones], world['Chest']
        for b, q, way in zip(bones, was, ways):
            w = aim(w, b, world['Chest'] @ way)
            place(b, q.slerp(w, much))
    # Her coat gives way to her knees.
    lean = {}
    for s in 'LR':
        d = world['Hips'].inverted() @ (head['LowerLeg.' + s] - head['UpperLeg.' + s])
        a = math.degrees(math.atan2(-d.y, -d.z))
        lean[s] = (soft(a - 17) * 1.13, soft(-a - 13))
    for s, o in ('LR', 'RL'):
        for k, (end, way) in enumerate((('F', -1), ('B', 1))):
            # The other half of the cloth is drawn along.
            much = lean[s][k] + 0.55 * soft(lean[o][k] - lean[s][k] - 4)
            b = 'Hem.' + end + s
            out[b] = rel.get(b, I) @ E(way * much)
    return {'rel': out, 'loc': Vector(loc), 'head': head, 'reach': reach}


def part(q, k):
    """So much of a turn; it may go past the end or before the start."""
    axis, angle = q.to_axis_angle()
    return Quaternion(axis, (angle if angle <= math.pi else angle - math.tau) * k)


def mixed(a, b, k):
    return {'rel': {n: a['rel'][n] @ part(a['rel'][n].inverted() @ b['rel'][n], k) for n in a['rel']}, 'loc': a['loc'].lerp(b['loc'], k), 'reach': 0.0}


class Arm:
    """Her left arm, as an arm moves, seen from her chest: the way of the upper
    arm, how far the elbow is bent, to which side it points (0 is back or down,
    90 out), and the hand from the forearm. An arm that comes down is made from
    this and not from a path of the wrist: that pushes the elbow out like a wing."""

    def __init__(self, up, bend, out, hand):
        self.up, self.bend, self.out, self.hand = up, bend, out, hand

    @classmethod
    def of(cls, pose):
        q, w = pose['rel'], []
        turn = I
        for b in ('UpperArm.L', 'LowerArm.L', 'Hand.L'):
            turn = turn @ q[b]
            w.append(turn @ rest_dir(b))
        up, low, hand = w
        fore, inward = cls.axes(up)
        out = math.degrees(math.atan2(low.dot(inward), low.dot(fore)))
        a = cls(up, math.degrees(up.angle(low)), out, None)
        a.hand = Vector([hand.dot(k) for k in a.frame()])
        return a

    @staticmethod
    def axes(up):
        """The way the forearm folds while the elbow points back or down, and
        the way it folds while the elbow points out."""
        fore = up.cross(SIDE).normalized()
        return fore, up.cross(fore).normalized()

    def frame(self):
        fore, inward = self.axes(self.up)
        o, b = math.radians(self.out), math.radians(self.bend)
        fold = fore * math.cos(o) + inward * math.sin(o)
        low = self.up * math.cos(b) + fold * math.sin(b)
        over = fold * math.cos(b) - self.up * math.sin(b)
        return low, over, low.cross(over)

    def ways(self):
        low, over, across = self.frame()
        h = self.hand.normalized()
        return self.up, low, low * h.x + over * h.y + across * h.z

    def to(self, other, up, bend, out, hand):
        """On the way to another pose, each part in its own time."""
        return Arm(self.up.lerp(other.up, up).normalized(), max(2.5, self.bend + (other.bend - self.bend) * bend),
                   self.out + (other.out - self.out) * out, self.hand.lerp(other.hand, hand))


# ---- standing ------------------------------------------------------------
IDLE = 360


def stand(t, shift=1.0):
    """Channels of her standing: two breaths, and her weight goes slowly from
    one foot to the other. Loops after `IDLE` frames."""
    w = math.tau * t / IDLE
    b = math.sin(2 * w)                                # in, out
    late = math.sin(2 * w - 0.7)
    sway = math.sin(w) * shift
    slow = math.sin(w - 0.6) * shift
    rel = {
        'Hips': E(0.4, 0.9 * sway, 1.2 * slow), 'Spine': E(0.9 - 0.5 * b, -0.9 * sway, -0.5 * slow),
        'Chest': E(0.6 - 1.3 * b, -0.6 * sway, -0.6 * slow),
        'Neck': E(1.0 + 0.7 * late, 0.3 * sway), 'Head': E(-1.5 + 0.7 * late, 0.9 * math.sin(w - 1.1) * shift, 1.5 * math.sin(w - 1.5) * shift),
        'UpperArm.L': E(1.5, 4.5 + 1.0 * b), 'UpperArm.R': E(1.5, -4.5 - 1.0 * b),
        'LowerArm.L': E(-5 - 0.8 * late, -2), 'LowerArm.R': E(-6 - 0.8 * late, 2),
        'Hand.L': E(-4 - 1.2 * late), 'Hand.R': E(-5 - 1.2 * late),
    }
    loc = Vector((0.0045 * sway, 0.0010 * slow, -0.0050 + 0.0011 * b))
    return loc, rel


def idle(t):
    loc, rel = stand(t)
    return solve(loc, rel)


# ---- walking -------------------------------------------------------------
LAND, FLAT, RISE, OFF = 0.0, 0.10, 0.34, 0.60
HEEL = Vector((0, 0.029, -0.048))                      # from the ankle
BALL = Vector((0, -0.044, -0.048))


def walk_foot(ph):
    """The ankle along her way and up, and the pitch of the foot. She sets it
    down on its heel, rolls over it, and leaves the ground with the toes."""
    ph %= 1.0
    front = -0.134                                     # the ankle when flat, at ph 0
    ground = lambda p: front + CYCLE * p
    down = keys((LAND, -17), (FLAT, 0), (RISE, 0), (OFF, 43), soft=False)
    def stance(p):
        a = down(p)
        q = E(a)
        pivot = HEEL if a < 0 else BALL
        flat = Vector((0, ground(p), 0))
        at = flat + pivot - q @ pivot
        return at.y, at.z, a
    if ph <= OFF:
        return stance(ph)
    e = 1e-3
    y0, z0, a0 = stance(OFF)
    y1, z1, a1 = stance(LAND)
    vy0 = (y0 - stance(OFF - e)[0]) / e
    vz0 = (z0 - stance(OFF - e)[1]) / e
    u = (ph - OFF) / (1 - OFF)
    k = 1 - OFF
    h = lambda p0, m0, p1, m1, u: (2 * u**3 - 3 * u**2 + 1) * p0 + (u**3 - 2 * u**2 + u) * m0 + (3 * u**2 - 2 * u**3) * p1 + (u**3 - u**2) * m1
    y = h(y0, vy0 * k, y1, CYCLE * 0.55 * k, u)
    z = h(z0, vz0 * k * 0.7, z1, -0.06, u) + 0.012 * math.sin(math.pi * u) ** 2
    a = keys((0, a0), (0.22, 47), (0.62, 8), (0.86, -17), (1, a1), soft=False)(u)
    return y, z, a


def walk(t):
    ph = t / WALK_FRAMES
    a = math.tau * ph
    lag = lambda d: math.cos(a - d)
    rise = -math.cos(2 * (a - 0.42))
    rel = {
        'Hips': E(3.0 + 1.0 * math.cos(2 * a - 0.4), -2.6 * math.sin(a - 0.15), -7.5 * lag(0.1)),
        'Spine': E(2.4 - 0.8 * math.cos(2 * a - 0.7), 2.2 * math.sin(a - 0.30), 6.5 * lag(0.25)),
        'Chest': E(1.2, 1.2 * math.sin(a - 0.45), 6.0 * lag(0.40)),
        'Neck': E(-1.5, -0.3 * math.sin(a - 0.5), -2.2 * lag(0.40)),
        'Head': E(-3.6 + 1.5 * math.cos(2 * a - 1.5), -0.8 * math.sin(a - 0.9), -2.4 * lag(0.55)),
        'UpperArm.L': E(17 * lag(0.30) - 1, 1.0), 'UpperArm.R': E(-17 * lag(0.30) - 1, -1.0),
        'LowerArm.L': E(-17 + 9 * lag(0.75), -2), 'LowerArm.R': E(-17 - 9 * lag(0.75), 2),
        'Hand.L': E(-4 + 6 * lag(1.2)), 'Hand.R': E(-4 - 6 * lag(1.2)),
    }
    loc = Vector((0.0085 * math.sin(a - 0.15), 0.0, -0.0300 + 0.0070 * rise))
    feet = {}
    for s, off in (('L', 0.0), ('R', 0.5)):
        y, z, p = walk_foot(ph + off)
        side = 1 if s == 'L' else -1
        feet[s] = foot(s, -side * 0.012, y - shape.ANKLE[1], z, p, side * 4)
    return solve(loc, rel, feet)


# ---- her hands -----------------------------------------------------------
# Where her left wrist is while she holds the mirror up, while she lets it go,
# and while her palm lies on the tall glass; and the way the hand points.
HELD, HELD_WAY = (0.058, -0.168, 0.478), (0.05, -0.30, 1.0)
GIVEN, GIVEN_WAY = (0.066, -0.176, 0.408), (0.0, -0.95, 0.50)
LAID, LAID_WAY = (0.052, -0.150, 0.440), (0.02, -0.22, 1.0)
CLOSE, CLOSE_WAY = (0.030, -0.128, 0.402), (-0.10, -0.42, 1.0)
# How far to her side the elbow points while the hand is up.
ELBOW_OUT = 32


def curve3(*points):
    f = [keys(*[(p[0], p[1][k]) for p in points]) for k in range(3)]
    return lambda t: Vector([g(t) for g in f])


def hanging():
    """Where the wrist is when the arm hangs."""
    return tuple(idle(0)['head']['Hand.L'])


def resting():
    return Arm.of(idle(0))


def falling(a, t, end):
    """An arm let go: the shoulder drops it, the elbow comes in and opens on the
    way, the forearm swings through until the arm is almost straight, and the
    hand comes last. Then it hangs."""
    k = end / 54
    up = keys((0, 0), (25 * k, 1.05), (38 * k, 0.99), (end, 1))(t)
    bend = keys((0, 0), (29 * k, 1.03), (41 * k, 0.985), (end, 1))(t)
    hand = keys((0, 0), (32 * k, 1.12), (45 * k, 0.97), (end, 1))(t)
    return a.to(resting(), up, bend, smooth(0, 16 * k, t), hand)


def rising(a, t, end, fold):
    """The other way: the elbow folds first, near her side, then the upper arm
    lifts it; `fold` is how much more it is bent on the way."""
    k = end / 44
    up = keys((0, 0), (7 * k, -0.03), (30 * k, 1.03), (end, 1))(t)
    bend = keys((0, 0), (26 * k, 1.0), (end, 1))(t)
    hand = keys((0, 0), (8 * k, -0.06), (31 * k, 1.05), (end, 1))(t)
    arm = resting().to(a, up, bend, smooth(6 * k, 36 * k, t), hand)
    arm.bend += fold * math.sin(math.pi * min(1.0, t / (40 * k))) ** 2
    return arm


def held(t, frames, wrist, way, lean):
    """A loop of a held pose: she breathes and the hand floats a little."""
    k = t / frames * IDLE / 2                          # one breath
    loc, rel = stand(k, 0.0)
    add(rel, lean)
    w = math.tau * t / frames
    float_ = Vector((0.0012 * math.sin(w + 0.6), 0.0008 * math.cos(w), 0.0022 * math.sin(w - 0.5)))
    return solve(loc, rel, hands={'L': (Vector(wrist) + float_, way, 1.0, ELBOW_OUT)})


def add(rel, more):
    for b, q in more.items():
        rel[b] = rel.get(b, I) @ q


HOLD_LEAN = {'Hips': E(-0.5, 0, 1.0), 'Spine': E(-1.0, -0.6, 1.5), 'Chest': E(-2.0, -1.2, -2.0), 'Neck': E(-1.5, 0, 1), 'Head': E(-2.0, 2.0, 2.0),
             'UpperArm.R': E(4, -1.5), 'LowerArm.R': E(-7)}
REACH_LEAN = {'Hips': E(1.5, 0, -2.0), 'Spine': E(1.5, 0.5, -2.5), 'Chest': E(1.0, 0.5, -4.0), 'Neck': E(1.0, 0, 3), 'Head': E(1.0, 2.5, 4.0),
              'UpperArm.R': E(3, -1.0), 'LowerArm.R': E(-5)}
CLOSE_LEAN = {'Spine': E(2.0), 'Chest': E(2.0, 0, 1.0), 'Neck': E(6.0, 0, 1.0), 'Head': E(9.0, 3.0, 3.0), 'UpperArm.R': E(1.0), 'LowerArm.R': E(-4)}


def scaled(lean, k):
    return {b: part(q, k) for b, q in lean.items()}


RAISE = 44


def raise_(t):
    """She lifts the mirror to look into it. Her shoulder goes first and dips,
    the hand comes last and settles."""
    loc, rel = stand(0, 0.0)
    body = keys((0, 0), (7, -0.22), (26, 1.10), (RAISE, 1.0))(t)
    head = keys((0, 0), (10, -0.15), (32, 1.06), (RAISE, 1.0))(t)
    lean = scaled(HOLD_LEAN, body)
    for b in ('Neck', 'Head'):
        lean[b] = scaled({b: HOLD_LEAN[b]}, head)[b]
    add(rel, lean)
    loc = loc + Vector((0, 0, keys((0, 0), (8, -0.0065), (24, 0.0025), (RAISE, 0))(t)))
    return solve(loc, rel, arm=(rising(Arm.of(held(0, HOLD, HELD, HELD_WAY, HOLD_LEAN)), t, RAISE, 26), smooth(0, 9, t)))


GIVE = 96
LETS_GO = 42                                           # here the hand falls


def give(t):
    """She gives the mirror its place: draws it back a finger's breadth, sends
    it out and opens her hand, and her body follows in one slow bow, there and
    back. The hand stays in the air a moment, then falls."""
    loc, rel = stand(0, 0.0)
    k = smooth(0, 26, t) * (1 - smooth(38, 90, t))
    lean = scaled(HOLD_LEAN, 1 - smooth(0, 26, t))
    add(rel, lean)
    add(rel, scaled(REACH_LEAN, k))
    loc = loc + Vector((0, -0.012 * k, -0.003 * k))
    at = min(t, LETS_GO)
    wrist = curve3((0, HELD), (5, Vector(HELD) + Vector((0.002, 0.012, 0.010))), (16, Vector(GIVEN) + Vector((0, -0.014, 0.012))), (27, Vector(GIVEN) + Vector((0.001, -0.004, -0.003))), (LETS_GO, GIVEN))(at)
    way = curve3((0, HELD_WAY), (5, (0.05, -0.15, 1.0)), (16, (0.02, -0.90, 0.80)), (28, GIVEN_WAY), (LETS_GO, (0.02, -1.0, 0.30)))(at)
    hands = {'L': (wrist, way, 1.0, ELBOW_OUT)}
    if t <= LETS_GO:
        return solve(loc, rel, hands=hands)
    return solve(loc, rel, arm=(falling(Arm.of(give(LETS_GO)), t - LETS_GO, GIVE - LETS_GO), 1 - smooth(GIVE - 16, GIVE, t)))


REACH = 60


def reach(t):
    """She lifts her palm to the glass, slowly at the end."""
    loc, rel = stand(0, 0.0)
    k = keys((0, 0), (8, -0.12), (38, 1.05), (REACH, 1.0))(t)
    add(rel, scaled(REACH_LEAN, k))
    loc = loc + Vector((0, -0.012 * k, 0))
    return solve(loc, rel, arm=(rising(Arm.of(reach_hold(0)), t, REACH, 12), smooth(0, 10, t)))


# ---- off the ground ------------------------------------------------------
FALL = 72
LAND_ = 44


def fall(t):
    """In the air: her arms float up and her feet look for the ground."""
    w = math.tau * t / FALL
    s, c = math.sin(w), math.cos(w)
    rel = {
        'Hips': E(-3, 1.5 * s), 'Spine': E(4 + 1.0 * c), 'Chest': E(4), 'Neck': E(4), 'Head': E(6 + 1.5 * s, 0, 2 * c),
        'UpperArm.L': E(-22 + 5 * s, -38 - 5 * c), 'UpperArm.R': E(-22 - 5 * s, 38 + 5 * c), 'LowerArm.L': E(-30 - 6 * c, -8), 'LowerArm.R': E(-30 + 6 * c, 8),
        'Hand.L': E(-6 + 6 * s), 'Hand.R': E(-6 - 6 * s),
        'UpperLeg.L': E(-26 + 9 * s, -3), 'UpperLeg.R': E(-10 - 9 * s, 3), 'LowerLeg.L': E(34 - 7 * c), 'LowerLeg.R': E(26 + 7 * c), 'Foot.L': E(16), 'Foot.R': E(18)}
    return solve((0, 0, 0.0), rel, free=1.0)


def land(t):
    """Her knees take the fall; her arms come down after her."""
    loc, rel = stand(0, 0.0)
    k = keys((0, 0.10), (7, 1.0), (24, 0.12), (34, -0.05), (LAND_, 0))(t)
    late = keys((0, 1), (9, 0.35), (20, -0.30), (32, 0.08), (LAND_, 0))(t)
    add(rel, {'Hips': E(9 * k), 'Spine': E(10 * k), 'Chest': E(6 * k), 'Neck': E(4 * late + 2 * k), 'Head': E(-10 * k + 8 * (1 - late) * k),
              'UpperArm.L': E(-16 * late, -26 * late), 'UpperArm.R': E(-16 * late, 26 * late), 'LowerArm.L': E(-20 * k), 'LowerArm.R': E(-20 * k)})
    return solve(loc + Vector((0, 0.014 * k, -0.068 * k)), rel)


def reach_hold(t):
    p = held(t, HOLD, LAID, LAID_WAY, REACH_LEAN)
    p['loc'] = p['loc'] + Vector((0, -0.012, 0))
    return p


HOLD = 180
LOWER = 46


def lower(t):
    """Her arm comes down by its own weight, swings past and rests."""
    loc, rel = stand(0, 0.0)
    k = keys((0, 1), (24, -0.10), (LOWER, 0))(t)
    add(rel, scaled(HOLD_LEAN, k * 0.6))
    loc = loc + Vector((0, 0, keys((0, 0), (22, -0.005), (34, 0.001), (LOWER, 0))(t)))
    return solve(loc, rel, arm=(falling(Arm.of(held(0, HOLD, HELD, HELD_WAY, HOLD_LEAN)), t, LOWER), 1 - smooth(LOWER - 14, LOWER, t)))


WAVE = 112


def wave(t):
    loc, rel = stand(t * IDLE / 2 / WAVE, 0.0)
    up = keys((0, 0), (6, -0.06), (24, 1.05), (32, 1.0), (84, 1.0), (104, -0.03), (WAVE, 0))(t)
    on = smooth(18, 30, t) * (1 - smooth(74, 88, t))
    wag = math.sin(math.tau * (t - 20) / 19) * on
    late = math.sin(math.tau * (t - 20) / 19 - 0.9) * on
    add(rel, {'Chest': E(-1.5 * up, -2.5 * up + 0.8 * wag, -2 * up), 'Spine': E(-0.5 * up, -1.5 * up), 'Neck': E(0, 1.5 * up),
              'Head': E(-1.0 * up, 5 * up - 0.9 * late, 3 * up)})
    loc = loc + Vector((-0.004 * up, 0, 0.0015 * up))
    wrist = Vector((0.150 + 0.026 * wag, -0.075, 0.520 - 0.004 * abs(wag)))
    a = Arm.of(solve(loc, rel, hands={'L': (wrist, (0.05 + 0.55 * late, -0.10, 1.0), 1.0, (0.50, 0.25, -1.0))}))
    a = rising(a, t, 32, 16) if t < 50 else falling(a, max(t - 74, 0), WAVE - 74)
    return solve(loc, rel, arm=(a, smooth(0, 10, t) * (1 - smooth(98, WAVE, t))))


# ---- picking the mirror up ----------------------------------------------
LIFT = 104
TAKEN = 46


def lift(t):
    """She goes down on her knees' bend, takes the mirror with her left hand,
    and looks at it as she comes up."""
    loc, rel = stand(0, 0.0)
    down = keys((0, 0), (6, -0.04), (34, 1.0), (TAKEN, 1.0), (56, 0.93), (90, -0.03), (LIFT, 0))(t)
    bow = keys((0, 0), (30, 1.0), (TAKEN, 1.05), (72, 0.30), (LIFT, 0))(t)
    see = keys((0, 0), (56, 0.0), (86, 1.06), (LIFT, 1.0), soft=False)(t)
    add(rel, {'Hips': E(16 * down), 'Spine': E(17 * bow), 'Chest': E(13 * bow, 0, -7 * bow), 'Neck': E(-6 * bow), 'Head': E(-8 * bow, 0, 4 * bow),
              'UpperArm.R': E(-26 * bow, 6 * bow), 'LowerArm.R': E(-34 * bow)})
    add(rel, scaled(CLOSE_LEAN, see))
    loc = loc + Vector((0.004 * down, 0.026 * down, -0.112 * down))
    ground = (0.088, -0.118, 0.066)
    wrist = curve3((0, hanging()), (18, (0.128, -0.070, 0.235)), (36, ground), (TAKEN, ground), (64, (0.090, -0.150, 0.210)), (86, (0.034, -0.134, 0.398)), (LIFT, CLOSE))(t)
    way = curve3((0, rest_dir('Hand.L')), (34, (0.02, -0.45, -1.0)), (TAKEN, (0.02, -0.45, -1.0)), (70, (0.0, -1.0, 0.25)), (LIFT, CLOSE_WAY))(t)
    return solve(loc, rel, hands={'L': (wrist, way, smooth(0, 12, t), ELBOW_OUT * 0.7)})


# ---- waking --------------------------------------------------------------
WAKE = 200


def wake_poses():
    lying = solve((0.13, 0.090, -0.185), {
        'Hips': E(0, -88), 'Spine': E(12), 'Chest': E(9), 'Neck': E(5, 5), 'Head': E(5, 4),
        'UpperLeg.L': E(-42, -3), 'UpperLeg.R': E(-32, 4), 'LowerLeg.L': E(62), 'LowerLeg.R': E(54), 'Foot.L': E(14), 'Foot.R': E(14),
        'UpperArm.R': E(-78, -10), 'LowerArm.R': E(-38), 'Hand.R': E(-8), 'UpperArm.L': E(-34, 14), 'LowerArm.L': E(-36), 'Hand.L': E(-10)}, free=1.0)
    stir = solve((0.125, 0.092, -0.180), {
        'Hips': E(4, -80, 3), 'Spine': E(10, 4), 'Chest': E(6, 7), 'Neck': E(0, 9), 'Head': E(-8, 12, 6),
        'UpperLeg.L': E(-52, -4), 'UpperLeg.R': E(-40, 4), 'LowerLeg.L': E(76), 'LowerLeg.R': E(66), 'Foot.L': E(10), 'Foot.R': E(10),
        'UpperArm.R': E(-58, 6), 'LowerArm.R': E(-46), 'Hand.R': E(-20), 'UpperArm.L': E(-42, 10), 'LowerArm.L': E(-44), 'Hand.L': E(-10)}, free=1.0)
    # She sits, her feet already where she will stand, one hand behind her.
    seated = solve((-0.012, 0.128, -0.196), {
        'Hips': E(-10, -9, 6), 'Spine': E(14, 5), 'Chest': E(9, 5), 'Neck': E(4, 3), 'Head': E(3, 5, 5),
        'UpperArm.L': E(-34, 4), 'LowerArm.L': E(-34), 'Hand.L': E(-10), 'Hem.BL': E(40), 'Hem.BR': E(40)},
        hands={'R': ((-0.150, 0.150, 0.068), (-0.30, 0.10, -1.0), 1.0, (-0.6, 0.8, -0.2))})
    loc, rel = stand(0, 0.0)
    add(rel, {'Hips': E(22), 'Spine': E(16), 'Chest': E(8), 'Neck': E(-10), 'Head': E(-8, 0, 4),
              'UpperArm.L': E(-38, -4), 'UpperArm.R': E(-34, 4), 'LowerArm.L': E(-24), 'LowerArm.R': E(-28)})
    squat = solve(loc + Vector((0, 0.032, -0.118)), rel)
    return lying, stir, seated, squat


def wake(t, k):
    lying, stir, seated, squat = k
    breath = math.sin(math.tau * t / 96)
    if t < 126:
        # From key to key without a stop between them.
        p = mixed(mixed(lying, stir, smooth(40, 78, t)), seated, smooth(66, 112, t))
        p = mixed(p, squat, smooth(102, 138, t))
        p['rel']['Chest'] = p['rel']['Chest'] @ E(-1.2 * breath * (1 - smooth(40, 70, t)))
        return p
    p = mixed(seated, squat, smooth(102, 138, t))
    p = mixed(p, idle(0), keys((126, 0), (144, 0.05), (182, 1.02), (WAKE, 1.0))(t))
    # Both feet stand from here on.
    rel = {b: q for b, q in p['rel'].items() if not b.startswith(('Hem',))}
    return solve(p['loc'], rel, free=1 - smooth(126, 144, t))


# ---- keying --------------------------------------------------------------
# How far in frames a turn is spread, so that no joint jumps in one frame.
SPREAD = {'Upper': 1.2, 'Lower': 1.2, 'Foot': 1.0, 'Hand': 1.6, 'Hem': 1.6}
ARM_SPREAD = 1.8


def even(poses, loop):
    """Takes the corners out of each bone's turn. The ends of a motion that does
    not loop stay as they are: it is at rest there."""
    n = len(poses)
    for b in poses[0]['rel']:
        wide = ARM_SPREAD if 'Arm' in b else SPREAD.get(b.split('.')[0].replace('Leg', ''), 0.0)
        if wide <= 0.0:
            continue
        turns = [p['rel'][b].copy() for p in poses]
        for i in range(1, n):
            if turns[i].dot(turns[i - 1]) < 0:
                turns[i].negate()
        far = math.ceil(wide * 3)
        for i in range(n):
            room = far if loop else min(far, i, n - 1 - i)
            total = Quaternion((0, 0, 0, 0))
            for k in range(-room, room + 1):
                q = turns[(i + k) % n]
                q = q if q.dot(turns[i]) >= 0 else -q
                w = math.exp(-0.5 * (k / wide) ** 2)
                total = Quaternion([a + w * c for a, c in zip(total, q)])
            poses[i]['rel'][b] = total.normalized()


def write(name, frames, pose_at, loop=False, ground=None):
    rig = bpy.data.objects['Girl']
    old = bpy.data.actions.get(name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    rest = {b.name: b.matrix_local.to_3x3().to_quaternion() for b in rig.data.bones}
    prev, worst = {}, 0.0
    poses = [pose_at(f) for f in range(frames if loop else frames + 1)]
    even(poses, loop)
    for f in range(frames + 1):
        pose = dict(poses[f % len(poses)])
        worst = max(worst, pose['reach'])
        def put():
            for b, q in pose['rel'].items():
                r = rest[b]
                k = r.inverted() @ q @ r
                if b in prev and prev[b].dot(k) < 0:
                    k.negate()
                prev[b] = k
                rig.pose.bones[b].rotation_quaternion = k
            rig.pose.bones['Hips'].location = rest['Hips'].inverted() @ pose['loc']
        put()
        much = ground(f) if ground else 0.0
        if much > 0.0:
            bpy.context.view_layer.update()
            pose['loc'] = pose['loc'] + Vector((0, 0, (0.001 - lowest()) * much))
            put()
        for pb in rig.pose.bones:
            if pb.name.startswith(('Eye', 'Brow', 'Mouth')) or pb.name in SPRINGS or pb.name == 'Root':
                continue
            pb.keyframe_insert('rotation_quaternion', frame=f, group=pb.name)
        rig.pose.bones['Hips'].keyframe_insert('location', frame=f, group='Hips')
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    for kp in fc.keyframe_points:
                        kp.interpolation = 'LINEAR'
    act.use_frame_range = True
    act.frame_start, act.frame_end = 0, frames
    print('### %-9s %3d frames  %.2f s  furthest reach %.3f' % (name, frames, frames / FPS, worst))


def lowest():
    obj = bpy.data.objects['Her']
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    import numpy as np
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get('co', co)
    ev.to_mesh_clear()
    return float(co[2::3].min())


def main(path):
    bpy.ops.wm.open_mainfile(filepath=path)
    bpy.context.scene.render.fps = FPS
    k = wake_poses()
    write('Idle', IDLE, idle, loop=True)
    write('Walk', WALK_FRAMES, walk, loop=True)
    write('Raise', RAISE, raise_)
    write('RaiseHold', HOLD, lambda t: held(t, HOLD, HELD, HELD_WAY, HOLD_LEAN), loop=True)
    write('Give', GIVE, give)
    write('Reach', REACH, reach)
    write('ReachHold', HOLD, reach_hold, loop=True)
    write('Lower', LOWER, lower)
    write('Fall', FALL, fall, loop=True)
    write('Land', LAND_, land)
    write('Lift', LIFT, lift)
    write('LiftHold', HOLD, lambda t: held(t, HOLD, CLOSE, CLOSE_WAY, CLOSE_LEAN), loop=True)
    write('Wave', WAVE, wave)
    write('Wake', WAKE, lambda t: wake(t, k), ground=lambda f: 1 - smooth(112, 140, f))
    rig = bpy.data.objects['Girl']
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location = I, Vector()
    bpy.ops.wm.save_mainfile()


if __name__ == '__main__':
    main(sys.argv[1])
