"""The shape and the painted skin of the children's bodies, for the model that
make_character.py builds: calves, kneecaps, ankles, elbows and forearms, and the
nails, creases and rosier knees, elbows and toes that make a body look lived in.
"""
import math

import bpy
import numpy as np
from mathutils import Vector

import clothes
import uniform

PLAIN = 219 / 255  # the picture's own grey: there must be room for lighter nails


def limb(rig, upper, middle, lower):
    a, b, c = [rig.data.bones[n].head_local.copy() for n in (upper, middle, lower)]
    return a, b, c


def bell(d, wide):
    return math.exp(-(d / wide) ** 2)


def shape(body, rig):
    """Moves the skin in and out along each limb. The body faces -Y."""
    names = {g.index: g.name for g in body.vertex_groups}
    for side in ("l", "r"):
        sign = 1 if side == "l" else -1
        hip, knee, ankle = limb(rig, "thigh_" + side, "calf_" + side, "foot_" + side)
        shoulder, elbow, wrist = limb(rig, "upperarm_" + side, "lowerarm_" + side, "hand_" + side)
        shin, shin_long = (ankle - knee).normalized(), (ankle - knee).length
        fore, fore_long = (wrist - elbow).normalized(), (wrist - elbow).length
        point = ((elbow - shoulder).normalized() - fore).normalized()  # where the elbow points
        for v in body.data.vertices:
            weights = {names[g.group]: g.weight for g in v.groups}
            leg = sum(weights.get(b + side, 0) for b in ("thigh_", "calf_", "foot_"))
            arm = sum(weights.get(b + side, 0) for b in ("upperarm_", "lowerarm_"))
            if leg > 0.05:
                t = (v.co - knee).dot(shin) / shin_long
                axis = knee + shin * shin_long * max(0.0, min(1.0, t)) if t > 0 else \
                    knee + (hip - knee) * max(0.0, min(1.0, -t * shin_long / (hip - knee).length))
                out = v.co - axis
                out.z = 0
                if out.length < 1e-5:
                    continue
                reach, out = out.length, out.normalized()
                back, front = max(0.0, out.y), max(0.0, -out.y)
                inside = max(0.0, -out.x * sign)
                move = 0.0
                if t > -0.35:
                    # The calf: high and round behind, a little more on the inside.
                    move += 0.0085 * bell(t - 0.27, 0.20) * back + 0.0030 * bell(t - 0.24, 0.16) * inside
                    move -= reach * 0.09 * bell(t - 0.82, 0.13)  # slim above the ankle
                    up = v.co.z - knee.z
                    move += 0.0060 * bell(up - 0.006, 0.019) * front ** 2  # the kneecap
                    move += 0.0022 * bell(up + 0.040, 0.011) * front ** 4  # the top of the shin
                    move -= 0.0026 * bell(up + 0.024, 0.009) * front ** 3
                    move -= 0.0025 * bell(up - 0.044, 0.014) * front ** 2
                    move -= 0.0040 * bell(up, 0.022) * back ** 2  # the hollow behind it
                    for way, high in ((sign, 0.014), (-sign, 0.019)):  # the ankle bones
                        move += 0.0042 * bell(v.co.z - ankle.z - high, 0.011) * max(0.0, out.x * way) ** 5
                    # The tendon above the heel.
                    move -= 0.0022 * bell(v.co.z - ankle.z - 0.030, 0.018) * abs(out.x) ** 2 * back
                v.co += out * move * min(1.0, leg)
            elif arm > 0.05:
                t = (v.co - elbow).dot(fore) / fore_long
                if t < -0.35:
                    continue
                axis = elbow + fore * fore_long * max(0.0, min(1.0, t))
                out = v.co - axis
                out -= fore * out.dot(fore)
                if out.length < 1e-5:
                    continue
                reach, out = out.length, out.normalized()
                move = reach * (0.15 * bell(t - 0.24, 0.20) - 0.10 * bell(t - 0.92, 0.14))
                far = (v.co - elbow).length
                move += 0.0048 * bell(far - 0.028, 0.016) * max(0.0, out.dot(point)) ** 2
                v.co += out * move * min(1.0, arm)
    body.data.update()


def sink_shoulders(body, rig):
    """Draws the skin in where the clothes rest on it, on top of the shoulders, or it
    comes through them when an arm swings far forward."""
    shoulder = rig.data.bones["upperarm_l"].head_local
    moves = []
    for v in body.data.vertices:
        out, up = abs(v.co.x) - shoulder.x, v.co.z - shoulder.z
        amount = np.interp(out, (-0.055, -0.040, 0.012, 0.038), (0, 1, 1, 0)) * np.interp(up, (-0.055, -0.030), (0, 1))
        moves.append(v.normal * (-0.011 * float(amount)))
    for v, move in zip(body.data.vertices, moves):
        v.co += move
    body.data.update()


def lay_out(body, rig):
    """Lays the skin that is left out anew on its picture, hands and feet at twice
    the scale: MakeHuman's layout keeps most of it for the hidden torso."""
    names = {g.index: g.name for g in body.vertex_groups}
    fine = set()
    for v in body.data.vertices:
        w = {names[g.group]: g.weight for g in v.groups}
        if w and max(w, key=w.get).split("_")[0] in ("hand", "foot", "ball", "index", "middle", "ring", "pinky", "thumb"):
            fine.add(v.index)
    parts = [all(i in fine for i in p.vertices) for p in body.data.polygons]
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    layer = body.data.uv_layers[0].name
    for part in (False, True):
        for p, is_fine in zip(body.data.polygons, parts):
            p.select = is_fine == part
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_mode(type="FACE")
        bpy.ops.uv.smart_project(angle_limit=math.radians(75), island_margin=0.0, scale_to_bounds=False)
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.object.mode_set(mode="OBJECT")
        # To the same scale: units of the picture for each metre.
        uv, area, flat = body.data.uv_layers[layer].data, 0.0, 0.0
        for p in body.data.polygons:
            if p.select:
                q = [uv[i].uv for i in p.loop_indices]
                area += p.area
                flat += abs(sum(a.x * b.y - b.x * a.y for a, b in zip(q, q[1:] + q[:1]))) / 2
        scale = math.sqrt(area / flat) * (2.0 if part else 1.0)
        for p in body.data.polygons:
            if p.select:
                for i in p.loop_indices:
                    uv[i].uv *= scale
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=0.006, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for loop in body.data.uv_layers[layer].data:  # clear of the plain strip: see paint()
        loop.uv.x = 0.03 + 0.97 * loop.uv.x


def paint(kit, body, rig, size, folder):
    """A picture that the game multiplies with each child's skin colour."""
    lay_out(body, rig)
    values = np.concatenate([clothes.places(body), np.array([v.normal[:] for v in body.data.vertices])], axis=1)
    laid, covered = clothes.spread(body, size, values)
    p, n = laid[..., :3], laid[..., 3:]
    n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    colour = np.ones((size, size, 3), dtype=np.float32)
    rosy, crease = np.array((0.97, 0.80, 0.76)), np.array((0.70, 0.56, 0.52))
    nail, edge = np.array((1.13, 1.11, 1.12)), np.array((0.78, 0.64, 0.60))

    def tint(amount, to):
        nonlocal colour
        a = np.clip(amount, 0, 1)[..., None]
        colour = colour * (1 - a) + colour * to * a

    def away(q):
        return np.linalg.norm(p - np.array(q[:], dtype=np.float32), axis=2)

    def soft(d, wide):
        return np.exp(-(d / wide) ** 2)

    def arc(at, right, up, wide, high, turn_from, turn_to, line):
        """Part of an ellipse drawn on the skin round `at`."""
        d = p - np.array(at[:], dtype=np.float32)
        x, y = d @ np.array(right[:]) / wide, d @ np.array(up[:]) / high
        r, a = np.hypot(x, y), np.degrees(np.arctan2(y, x)) % 360
        inside = (a >= turn_from) & (a <= turn_to) & (np.linalg.norm(d, axis=2) < max(wide, high) * 1.6)
        taper = np.sin(np.pi * np.clip((a - turn_from) / (turn_to - turn_from), 0, 1)) ** 0.5
        return inside * np.exp(-((r - 1) * min(wide, high) / (line * np.maximum(taper, 0.15))) ** 2)

    front, back = np.clip(-n[..., 1], 0, 1), np.clip(n[..., 1], 0, 1)
    for side in ("l", "r"):
        sign = 1 if side == "l" else -1
        mine = p[..., 0] * sign > 0
        hip, knee, ankle = limb(rig, "thigh_" + side, "calf_" + side, "foot_" + side)
        shoulder, elbow, wrist = limb(rig, "upperarm_" + side, "lowerarm_" + side, "hand_" + side)
        x, z = Vector((1, 0, 0)), Vector((0, 0, 1))
        cap = knee + Vector((0, -0.036, 0.004))
        d = p - np.array(cap[:], dtype=np.float32)
        tint(mine * front * np.exp(-(d[..., 0] / 0.024) ** 2 - (d[..., 2] / 0.026) ** 2) * 0.62, rosy)
        tint(mine * (front > 0.25) * arc(cap, x, z, 0.0215, 0.0210, 200, 340, 0.0016) * 0.75, crease)
        tint(mine * (front > 0.25) * arc(cap, x, z, 0.0225, 0.0200, 30, 80, 0.0011) * 0.35, crease)
        tint(mine * (front > 0.25) * arc(cap, x, z, 0.0225, 0.0200, 100, 150, 0.0011) * 0.35, crease)
        # Two creases behind the knee.
        for low, strong in ((0.004, 0.24), (-0.010, 0.14)):
            line = np.exp(-((p[..., 2] - knee.z - low + ((p[..., 0] - knee.x) * 6) ** 2 * 0.02) / 0.0022) ** 2)
            tint(mine * (back > 0.6) * line * (np.abs(p[..., 2] - knee.z) < 0.03) * strong, crease)
        # The ankle bone and the heel.
        for way in (1, -1):
            bone = ankle + Vector((0.030 * way, 0.002, 0.016))
            tint(mine * arc(bone, Vector((0, 1, 0)), z, 0.0095, 0.0085, 190, 330, 0.0011)
                 * (n[..., 0] * way > 0.5) * 0.45, crease)
        heel = Vector((ankle.x, ankle.y + 0.030, 0.012))
        tint(mine * soft(away(heel), 0.026) * back * 0.55, rosy)
        tint(mine * (n[..., 2] < -0.5) * (p[..., 2] < 0.03) * 0.35, np.array((1.06, 0.98, 0.94)))  # the sole
        toes = np.clip((ankle.y - 0.108 - p[..., 1]) / 0.022, 0, 1) * (p[..., 2] < 0.05) * mine
        tint(toes * 0.50, rosy)

        point = ((elbow - shoulder).normalized() - (wrist - elbow).normalized()).normalized()
        facing = np.clip(n @ np.array(point[:]), 0, 1)
        tip = elbow + point * 0.028
        tint(soft(away(tip), 0.021) * facing * 0.75, rosy)
        across = point.cross((wrist - shoulder).normalized()).normalized()
        along = across.cross(point).normalized()
        tint((facing > 0.3) * arc(tip, across, along, 0.0125, 0.0100, 200, 340, 0.0018) * 0.25, crease)
        inner = np.clip(-(n @ np.array(point[:])), 0, 1)
        fold = np.abs((p - np.array(elbow[:])) @ np.array(along[:]))
        tint((inner > 0.5) * np.exp(-(fold / 0.0022) ** 2) * (away(elbow) < 0.045) * 0.20, crease)

        # Hands: rosy knuckles and fingertips, pale palms, nails.
        hand = rig.data.bones["hand_" + side]
        fingers = [rig.data.bones[f + "_01_" + side] for f in ("index", "middle", "ring", "pinky")]
        thumb = rig.data.bones["thumb_01_" + side]
        spread_way = (fingers[0].head_local - fingers[3].head_local).normalized()
        reach = (fingers[1].head_local - hand.head_local).normalized()
        dorsal = spread_way.cross(reach).normalized()
        if dorsal.z < 0:  # the back of the hand is up in this pose
            dorsal = -dorsal
        up = np.clip(n @ np.array(dorsal[:]), -1, 1)
        for bone in fingers:
            tint(soft(away(bone.head_local + dorsal * 0.006), 0.0070) * (up > 0.2) * 0.60, rosy)
        for name in ("index", "middle", "ring", "pinky", "thumb"):
            chain = [rig.data.bones.get("%s_%02d_%s" % (name, i, side)) for i in (1, 2, 3)]
            last = [b for b in chain if b][-1]
            end = last.tail_local
            way = (last.tail_local - last.head_local).normalized()
            tint(soft(away(end), 0.012) * 0.45, rosy)
            up_here = dorsal if name != "thumb" else (dorsal + spread_way * 0.9).normalized()
            up_here = (up_here - way * up_here.dot(way)).normalized()
            wide = way.cross(up_here).normalized()
            close = away(end) < 0.020
            q = p - np.array((end - way * 0.0065)[:], dtype=np.float32)
            u, v = q @ np.array(wide[:]) / 0.0040, q @ np.array(way[:]) / 0.0062
            r = (np.abs(u) ** 2.6 + np.abs(v) ** 2.6) ** (1 / 2.6)
            top = close & ((n @ np.array(up_here[:])) > 0.35)
            tint(top * soft(r - 1.08, 0.13) * 0.70, edge)
            tint(top * np.clip((1.04 - r) / 0.10, 0, 1), nail)
        palm = (up < -0.35) & (away(hand.head_local.lerp(fingers[1].head_local, 0.6)) < 0.075)
        tint(palm * 0.55, np.array((1.09, 1.00, 0.97)))

        # Toenails, on the tips of the toes as they lie side by side.
        for x_at, y_at, wide, long in toe_tips(body, ankle, sign):
            u, v = (p[..., 0] - x_at) / wide, (p[..., 1] - y_at) / long
            r = (np.abs(u) ** 2.6 + np.abs(v) ** 2.6) ** (1 / 2.6)
            top = mine & (n[..., 2] > 0.15) & (p[..., 2] < 0.05)
            tint(top * soft(r - 1.08, 0.13) * 0.65, edge)
            tint(top * np.clip((1.04 - r) / 0.10, 0, 1), nail)

    px = np.where(covered[..., None], np.clip(colour * PLAIN, 0, 1), PLAIN).astype(np.float32)
    px = clothes.bleed(px, covered)
    px[:, :size // 64] = PLAIN  # the neck and ears have no layout and take the corner's colour
    return kit.new_image("skin_details", np.concatenate([px, np.ones((size, size, 1), dtype=np.float32)], axis=2), folder)


def toe_tips(body, ankle, sign):
    """The five toes' ends, each the furthest forward of the skin around it:
    (x, y, half width, half length) of each nail, from the big toe outwards."""
    on = {v.index: v.co for v in body.data.vertices
          if v.co.x * sign > 0 and v.co.z < 0.05 and v.co.y < ankle.y - 0.070}
    near = {i: [] for i in on}
    for e in body.data.edges:
        a, b = e.vertices
        if a in on and b in on:
            near[a].append(b)
            near[b].append(a)
    ends = sorted((on[i] for i in on if near[i] and all(on[j].y >= on[i].y for j in near[i])), key=lambda p: p.y)
    tips = []
    for p in ends:
        if len(tips) < 5 and all(abs(p.x - q.x) > 0.008 for q in tips):
            tips.append(p)
    tips.sort(key=lambda p: p.x * sign)
    out = []
    for i, p in enumerate(tips):
        half = 0.0062 if i == 0 else 0.0034
        out.append((p.x, p.y + (0.0095 if i == 0 else 0.0062), half, 0.0068 if i == 0 else 0.0038))
    return out


def name_covered(body, rig):
    """Gives the skin that long sleeves and long trousers cover materials of its own,
    skin_arms and skin_legs, so that the game can leave it out under them."""
    plain = body.data.materials[0]
    arms, legs = plain.copy(), plain.copy()
    arms.name, legs.name = "skin_arms", "skin_legs"
    body.data.materials.append(arms)
    body.data.materials.append(legs)
    for side in ("l", "r"):
        sign = 1 if side == "l" else -1
        _, knee, ankle = limb(rig, "thigh_" + side, "calf_" + side, "foot_" + side)
        shoulder, elbow, wrist = limb(rig, "upperarm_" + side, "lowerarm_" + side, "hand_" + side)
        upper, fore = (elbow - shoulder).normalized(), (wrist - elbow).normalized()
        for p in body.data.polygons:
            at = p.center
            if at.x * sign < 0:
                continue
            if at.z > 0.70:
                if (at - shoulder).dot(upper) > 0.07 and (at - wrist).dot(fore) < -0.045:
                    p.material_index = 1
            elif ankle.z + 0.055 < at.z < knee.z + 0.10:
                p.material_index = 2


def material_colour(skin):
    """What the picture has to be multiplied with to give `skin`."""
    def linear(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    def back(c):
        return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055

    return tuple(back(linear(c) / linear(PLAIN)) for c in skin)
