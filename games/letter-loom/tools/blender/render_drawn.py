"""Purlword drawn-2D sprites, rendered with Blender (owner request 2026-12-22).

Every object is a simple model with a 3-tone cartoon material (Shader to RGB + a constant colour
ramp, so light falls in flat bands) and a Freestyle ink line round its silhouette and creases.
The result reads as a drawing, with cleaner volumes than hand-coded vector shapes.

    blender.exe --background --factory-startup --python tools/blender/render_drawn.py -- <out_dir> [kind ...]

Writes <out_dir>/<kind>.png for the 52 pictures the game knows (same names, framing and sizes as
the old assets/icons3d set, see KINDS) and <out_dir>/_sheet.png to look at them all at once.
Pictures the game tints (TINTED) are drawn in neutral grey: Look.tint() expects a lit grey of 0.75.
Blender 5.3.1 (API names checked on that build: BLENDER_EEVEE, use_freestyle, ShaderNodeShaderToRGB).
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

RENDER = 768
INK = "#2F1B3B"
GREY = "#BFBFBF"        # tinted pictures: Look.tint() divides by 0.75
CREAM = "#FFF6E8"       # tool icons sit on coloured buttons
PLUM = "#4A2E5A"
HONEY = "#F5B731"
GOLD = "#E7B043"
WOOD = "#B98A5A"
WOOD_DARK = "#8A6238"
RED = "#E2493B"
TEAL = "#2A9D8F"


def lin(hex_col, a=1.0):
    """sRGB hex -> linear RGBA (Blender colours are linear)."""
    h = hex_col.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, a)


def shade(hex_col, k):
    """The colour darkened (k < 0) or lightened (k > 0) in sRGB, as hex."""
    h = hex_col.lstrip("#")
    rgb = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    if k < 0:
        rgb = [round(c * (1 + k)) for c in rgb]
    else:
        rgb = [round(c + (255 - c) * k) for c in rgb]
    return "#%02X%02X%02X" % tuple(rgb)


_mats = {}


def toon(hex_col):
    """Three flat bands: shadow, base, light. Emission keeps the colours exact."""
    if hex_col in _mats and _mats[hex_col].name in bpy.data.materials:
        return _mats[hex_col]
    m = bpy.data.materials.new("toon_" + hex_col)
    try:
        m.use_nodes = True  # older builds; nodes are always on in 5.x
    except (AttributeError, TypeError):
        pass
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    s2r = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    emis = nt.nodes.new("ShaderNodeEmission")
    cr = ramp.color_ramp
    cr.interpolation = "CONSTANT"
    cr.elements[0].position = 0.0
    cr.elements[0].color = lin(shade(hex_col, -0.28))
    cr.elements[1].position = 0.22
    cr.elements[1].color = lin(hex_col)
    top = cr.elements.new(0.62)
    top.color = lin(shade(hex_col, 0.28))
    nt.links.new(diff.outputs["BSDF"], s2r.inputs["Shader"])
    nt.links.new(s2r.outputs["Color"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], emis.inputs["Color"])
    nt.links.new(emis.outputs["Emission"], out.inputs["Surface"])
    _mats[hex_col] = m
    return m


def finish(obj, hex_col, bevel=0.0, smooth=False, angle_only=False):
    obj.data.materials.clear()
    obj.data.materials.append(toon(hex_col))
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 5
        mod.limit_method = "ANGLE" if angle_only else "NONE"
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    return obj


def box(size, pos, hex_col, bevel=0.0, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, hex_col, bevel)


def ball(r, pos, hex_col, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=pos, segments=48, ring_count=24)
    o = bpy.context.object
    o.scale = scale
    return finish(o, hex_col, smooth=True)


def disc(r, depth, pos, hex_col, rot=(0, 0, 0), bevel=0.0, verts=64):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=pos, rotation=rot, vertices=verts)
    return finish(bpy.context.object, hex_col, bevel, smooth=True)


def cone(r1, r2, depth, pos, hex_col, rot=(0, 0, 0), verts=48):
    bpy.ops.mesh.primitive_cone_add(radius1=r1, radius2=r2, depth=depth, location=pos, rotation=rot, vertices=verts)
    return finish(bpy.context.object, hex_col, smooth=True)


def ring(r, thick, pos, hex_col, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=thick, location=pos, rotation=rot,
                                     major_segments=64, minor_segments=16)
    return finish(bpy.context.object, hex_col, smooth=True)


def flat(pts, depth, hex_col, pos=(0, 0, 0), rot=(0, 0, 0), bevel=0.04):
    """A 2D outline (x, y) pushed up `depth` along z: icons, roofs, sails."""
    me = bpy.data.meshes.new("flat")
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((x, y, 0.0)) for x, y in pts])
    res = bmesh.ops.extrude_face_region(bm, geom=[face])
    moved = [g for g in res["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, 0, depth), verts=moved)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("flat", me)
    bpy.context.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = rot
    return finish(o, hex_col, bevel, angle_only=True)


def star_pts(r_out=1.0, r_in=0.46, n=5, turn=math.pi / 2):
    return [((r_out if i % 2 == 0 else r_in) * math.cos(turn + i * math.pi / n),
             (r_out if i % 2 == 0 else r_in) * math.sin(turn + i * math.pi / n)) for i in range(n * 2)]


def arc_arrow(a0, a1, r=0.72, w=0.3, steps=40):
    """A thick arc from angle a0 to a1 (radians, counter-clockwise) with an arrow head at a1."""
    outer, inner = [], []
    for i in range(steps + 1):
        a = a0 + (a1 - a0) * i / steps
        outer.append(((r + w / 2) * math.cos(a), (r + w / 2) * math.sin(a)))
        inner.append(((r - w / 2) * math.cos(a), (r - w / 2) * math.sin(a)))
    hw = w * 0.85
    tip_a = a1 + 0.42
    head = [((r + w / 2 + hw) * math.cos(a1), (r + w / 2 + hw) * math.sin(a1)),
            (r * math.cos(tip_a), r * math.sin(tip_a)),
            ((r - w / 2 - hw) * math.cos(a1), (r - w / 2 - hw) * math.sin(a1))]
    return outer + head + inner[::-1]


# ------------------------------------------------------------------ icons (lying flat, facing up)

def m_back():
    flat([(0.3, 1.0), (-0.62, 0.0), (0.3, -1.0), (0.74, -0.6), (0.2, 0.0), (0.74, 0.6)], 0.3, CREAM)


def m_undo():
    flat([(-x, y) for x, y in arc_arrow(math.radians(-40), math.radians(200))], 0.3, CREAM)


def m_restart():
    flat(arc_arrow(math.radians(110), math.radians(400)), 0.3, CREAM)


def m_gear():
    pts = []
    for i in range(8):
        c = i * math.tau / 8
        for rr, da in ((0.74, -0.3), (1.0, -0.17), (1.0, 0.17), (0.74, 0.3)):
            pts.append((rr * math.cos(c + da), rr * math.sin(c + da)))
    flat(pts, 0.3, CREAM)
    disc(0.3, 0.1, (0, 0, 0.32), PLUM)


def m_home():
    flat([(-0.78, -0.86), (0.78, -0.86), (0.78, 0.18), (0.0, 0.96), (-0.78, 0.18)], 0.3, CREAM)
    box((0.42, 0.62, 0.08), (0, -0.52, 0.32), PLUM, bevel=0.04)


def m_bulb():
    ball(0.62, (0, 0.18, 0.4), "#FFF1C1")
    disc(0.32, 0.5, (0, -0.55, 0.4), PLUM, rot=(math.pi / 2, 0, 0), bevel=0.04)
    for k in range(5):
        a = math.radians(30 + k * 30)
        box((0.09, 0.3, 0.09), (1.02 * math.cos(a), 0.18 + 1.02 * math.sin(a), 0.4), PLUM,
            rot=(0, 0, a - math.pi / 2), bevel=0.03)


def m_star():
    flat(star_pts(), 0.34, HONEY, bevel=0.08)


def m_coin():
    disc(1.0, 0.3, (0, 0, 0), "#F2B632", bevel=0.06)
    ring(0.76, 0.055, (0, 0, 0.15), "#D98E14")
    flat(star_pts(0.46, 0.21), 0.08, "#FFD866", pos=(0, 0, 0.15), bevel=0.02)


def m_calendar():
    box((1.7, 1.6, 0.2), (0, -0.1, 0), "#FFFFFF", bevel=0.12)
    box((1.7, 0.42, 0.24), (0, 0.58, 0.02), RED, bevel=0.1)
    for x in (-0.45, 0.45):
        disc(0.07, 0.4, (x, 0.82, 0.2), PLUM, rot=(math.pi / 2, 0, 0))
    cols = ["#F2B632", "#2A9D8F", RED, "#9C7BC8"]
    for j in range(2):
        for i in range(4):
            disc(0.11, 0.06, (-0.54 + i * 0.36, -0.12 - j * 0.42, 0.12), cols[(i + j) % 4] if (i + j) % 3 == 0 else "#E8DCCB")


def m_tapestry():
    disc(0.07, 1.9, (0, 0.92, 0.1), WOOD_DARK, rot=(0, math.pi / 2, 0))
    cols = [HONEY, TEAL, RED, "#9C7BC8", "#7FC36B"]
    for j in range(4):
        for i in range(4):
            box((0.36, 0.36, 0.12), (-0.54 + i * 0.36, 0.6 - j * 0.36, 0), cols[(i * 3 + j) % 5])
    for i in range(7):
        box((0.05, 0.22, 0.05), (-0.6 + i * 0.2, -0.95, 0), HONEY)


def m_book():
    for side in (-1, 1):
        box((0.92, 1.3, 0.1), (side * 0.47, 0, -0.06), TEAL, bevel=0.03, rot=(0, side * -0.12, 0))
        box((0.84, 1.18, 0.1), (side * 0.44, 0, 0.04), "#FFFDF6", bevel=0.02, rot=(0, side * -0.12, 0))
        for k in range(3):
            box((0.56, 0.05, 0.02), (side * 0.44, 0.3 - k * 0.22, 0.12), "#D8CBB8", rot=(0, side * -0.12, 0))
    box((0.14, 0.7, 0.04), (0.55, 0.45, 0.16), RED)


def m_bag():
    box((1.4, 0.7, 1.4), (0, 0, -0.2), "#F28A3C", bevel=0.08)
    ring(0.36, 0.06, (0, 0, 0.62), "#C9651F", rot=(math.pi / 2, 0, 0))
    flat(star_pts(0.36, 0.16), 0.06, "#FFFFFF", pos=(0, -0.36, -0.2), rot=(math.pi / 2, 0, 0), bevel=0.02)


def m_target():
    for k, col in enumerate([RED, "#FFFFFF", RED, "#FFFFFF", RED]):
        disc(1.0 - k * 0.2, 0.12 + k * 0.02, (0, 0, k * 0.02), col)
    disc(0.05, 1.3, (0.42, 0.42, 0.5), WOOD_DARK, rot=(0.6, -0.6, 0))
    cone(0.12, 0, 0.24, (0.08, 0.08, 0.15), "#9AA0A6", rot=(0.6 + math.pi, -0.6, 0))
    flat([(0, 0), (0.22, 0.08), (0.12, 0.22)], 0.04, RED, pos=(0.78, 0.78, 0.92), bevel=0.01)


def m_stopwatch():
    disc(1.0, 0.26, (0, 0, 0), PLUM, bevel=0.06)
    disc(0.84, 0.3, (0, 0, 0.02), "#F7E46A")
    disc(0.12, 0.3, (0, 1.12, 0), PLUM, rot=(math.pi / 2, 0, 0))
    box((0.36, 0.14, 0.2), (0, 1.27, 0), PLUM, bevel=0.04)
    for k in range(12):
        a = k * math.tau / 12
        disc(0.04, 0.05, (0.68 * math.cos(a), 0.68 * math.sin(a), 0.18), PLUM, verts=12)
    box((0.06, 0.5, 0.05), (0, 0.22, 0.2), PLUM)
    disc(0.08, 0.1, (0, 0, 0.2), PLUM)


def _wedges(r, n, cols, z=0.0, depth=0.14):
    for k in range(n):
        a0, a1 = k * math.tau / n, (k + 1) * math.tau / n
        pts = [(0.0, 0.0)] + [(r * math.cos(a0 + (a1 - a0) * i / 10), r * math.sin(a0 + (a1 - a0) * i / 10)) for i in range(11)]
        flat(pts, depth, cols[k % len(cols)], pos=(0, 0, z), bevel=0.0)


def m_wheel():
    _wedges(0.9, 8, ["#F7B7C8", "#FFD27A", "#9EDCD0", "#C9B6EE", "#FFB38A", "#A8D8F0", "#F9E79F", "#B8E0A8"])
    ring(0.92, 0.09, (0, 0, 0.08), GOLD)
    disc(0.16, 0.26, (0, 0, 0.1), GOLD)


def m_wheel_rim():
    ring(1.0, 0.08, (0, 0, 0), GOLD)
    for k in range(20):
        a = k * math.tau / 20
        ball(0.045, (math.cos(a), math.sin(a), 0.07), "#FFF6D0")


def m_wheel_hub():
    disc(1.0, 0.3, (0, 0, 0), GOLD, bevel=0.08)
    flat(star_pts(0.62, 0.28), 0.1, "#FFFFFF", pos=(0, 0, 0.15), bevel=0.03)


def m_wheel_pointer():
    # a slim pin, its point down
    cone(0.3, 0.0, 1.5, (0, -0.55, 0), RED, rot=(math.pi / 2, 0, 0))
    ball(0.42, (0, 0.25, 0), RED)
    ball(0.15, (0, 0.3, 0.33), "#FFFFFF")


def m_flower():
    for k in range(5):
        a = math.pi / 2 + k * math.tau / 5
        ball(0.42, (0.5 * math.cos(a), 0.5 * math.sin(a), 0), GREY, scale=(1, 1, 0.45))
    ball(0.3, (0, 0, 0.12), "#E8E8E8", scale=(1, 1, 0.6))  # the game tints the whole flower


def m_node():
    disc(1.0, 0.4, (0, 0, -0.1), shade(GREY, -0.2), bevel=0.12)
    disc(0.94, 0.34, (0, 0.05, 0.12), GREY, bevel=0.12)


def m_tile():
    # a key: a darker base slab with the face on top, so its depth shows at the bottom
    box((2.0, 1.92, 0.5), (0, -0.1, -0.22), shade(GREY, -0.2), bevel=0.3)
    box((2.0, 1.92, 0.42), (0, 0.04, 0.12), GREY, bevel=0.3)


def m_yarn(col="#8E6BBF"):
    ball(1.0, (0, 0, 0), col)
    for k in range(4):
        ring(0.97, 0.05, (0, 0, 0), shade(col, -0.25), rot=(math.radians(20 + k * 38), math.radians(k * 25), 0))


def m_yarn_soft():
    m_yarn(GREY)


def m_purl():
    m_yarn(GREY)


def m_beam():
    disc(0.18, 6.4, (0, 0, 0), WOOD, rot=(0, math.pi / 2, 0), verts=32)
    for x in (-3.25, 3.25):
        ball(0.26, (x, 0, 0), WOOD_DARK)


# ------------------------------------------------------------------ props (standing, seen from the front)

def m_chest(gold=False):
    body, lid, band, gem = ("#7B4FA0", "#8E62B5", GOLD, RED) if gold else ("#B7713A", "#C9824A", GOLD, "#F3C54E")
    box((2.0, 1.3, 1.1), (0, 0, -0.3), body, bevel=0.08)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.65, depth=2.0, location=(0, 0, 0.25), rotation=(0, math.pi / 2, 0), vertices=48)
    finish(bpy.context.object, lid, smooth=True)
    for x in (-0.62, 0.62):
        box((0.2, 1.36, 1.16), (x, 0, -0.3), band, bevel=0.04)
        ring(0.67, 0.07, (x, 0, 0.25), band, rot=(0, math.pi / 2, 0))
    box((0.42, 0.18, 0.5), (0, -0.7, -0.05), band, bevel=0.06)
    ball(0.11, (0, -0.8, -0.02), gem)


def m_chest_gold():
    m_chest(True)


def m_bench():
    for z, y in ((0.0, 0.0), (0.55, 0.32)):
        box((2.2, 0.5 if z == 0 else 0.12, 0.14 if z == 0 else 0.5), (0, y - (0 if z == 0 else 0.0), z), "#A8683A", bevel=0.04)
    for x in (-0.85, 0.85):
        for y in (-0.18, 0.2):
            box((0.12, 0.12, 0.6), (x, y, -0.36), PLUM, bevel=0.02)


def m_boat():
    box((1.5, 0.6, 0.4), (0, 0, -0.5), RED, bevel=0.12)
    box((1.7, 0.66, 0.1), (0, 0, -0.3), "#FFFFFF", bevel=0.04)
    disc(0.04, 1.6, (0, 0, 0.45), WOOD_DARK, verts=12)
    flat([(0.05, -0.2), (0.75, -0.2), (0.05, 1.2)], 0.04, "#FFFFFF", rot=(math.pi / 2, 0, 0), pos=(0, 0.02, 0))
    flat([(-0.05, -0.2), (-0.6, -0.2), (-0.05, 1.0)], 0.04, RED, rot=(math.pi / 2, 0, 0), pos=(0, 0.02, 0))


def m_bridge():
    for i in range(9):
        box((0.3, 0.2, 1.0), (-1.2 + i * 0.3, 0, 0), "#C48B55" if i % 2 else "#B57A45", bevel=0.03)
    for z in (0.62, -0.55):
        box((2.9, 0.26, 0.14), (0, -0.14, z), WOOD_DARK, bevel=0.04)


def m_bush():
    for (x, z, r) in ((-0.6, 0.0, 0.55), (0.0, 0.2, 0.7), (0.6, 0.0, 0.55), (0.25, -0.15, 0.5)):
        ball(r, (x, -0.1 * abs(x), z), GREY)


def m_cloud():
    for (x, z, r) in ((-1.2, -0.1, 0.55), (-0.5, 0.25, 0.78), (0.35, 0.3, 0.85), (1.15, 0.0, 0.6), (0.0, -0.2, 0.6)):
        ball(r, (x, 0, z), GREY, scale=(1, 0.6, 0.8))


def m_duck():
    ball(0.7, (0, 0, 0), "#FFFFFF", scale=(1.3, 0.85, 0.7))
    ball(0.4, (0.7, 0, 0.6), "#FFFFFF")
    cone(0.16, 0.02, 0.36, (1.15, 0, 0.56), "#F5A623", rot=(0, math.pi / 2, 0))
    ball(0.06, (0.85, -0.32, 0.7), INK)
    flat([(-0.2, 0.0), (0.45, 0.05), (0.1, 0.35)], 0.06, "#EDE6DA", pos=(-0.2, -0.62, 0.1), rot=(math.pi / 2, 0, 0))


def m_fence():
    for x in (-1.2, 0.0, 1.2):
        flat([(-0.14, -0.6), (0.14, -0.6), (0.14, 0.5), (0.0, 0.66), (-0.14, 0.5)], 0.16, "#B57A45",
             pos=(x, 0.08, 0), rot=(math.pi / 2, 0, 0))
    for z in (0.25, -0.25):
        box((2.7, 0.1, 0.16), (0, -0.12, z), "#C48B55", bevel=0.03)


def m_fountain():
    disc(1.2, 0.4, (0, 0, -0.2), "#D9CFC0", bevel=0.06)
    disc(1.0, 0.42, (0, 0, -0.17), "#6EC6EA")
    disc(0.18, 0.7, (0, 0, 0.1), "#D9CFC0")
    disc(0.38, 0.12, (0, 0, 0.42), "#D9CFC0", bevel=0.03)
    ball(0.12, (0, 0, 0.58), "#A6E3F7")


def m_haystack():
    # a haystack: a wide base, a round top, straws sticking out all round
    cone(1.05, 0.7, 0.9, (0, 0, -0.45), "#EBC34A", verts=48)
    ball(0.72, (0, 0, 0.0), "#F2CF4A", scale=(1, 1, 0.95))
    for k in range(12):
        a = math.radians(-170 + k * 30)
        h = -0.75 + (k % 3) * 0.3
        r = 1.0 - (h + 0.75) * 0.33
        box((0.05, 0.05, 0.38), (r * math.cos(a), r * math.sin(a), h), "#C99A2A", rot=(0, 1.1, a))
    for k in range(3):
        box((0.05, 0.05, 0.36), (-0.15 + k * 0.15, 0.0, 0.72), "#C99A2A", rot=(0, -0.4 + k * 0.4, 0))


def _house(part):
    walls = box((1.5, 1.0, 1.0), (0, 0, -0.3), "#FFF6E8", bevel=0.03)
    door = box((0.34, 0.06, 0.55), (0.2, -0.5, -0.52), "#E07A3A", bevel=0.02)
    wins = [box((0.3, 0.06, 0.28), (x, -0.5, -0.15), "#A8D8EA", bevel=0.02) for x in (-0.42,)]
    chim = box((0.2, 0.2, 0.5), (0.45, 0.1, 0.55), "#C0563A", bevel=0.02)
    roof = flat([(-0.95, 0.0), (0.95, 0.0), (0.0, 0.75)], 1.2, GREY, pos=(0, 0.6, 0.2), rot=(math.pi / 2, 0, 0), bevel=0.04)
    lit = [box((0.3, 0.08, 0.28), (x, -0.52, -0.15), "#FFD66B") for x in (-0.42,)]
    parts = {"body": [walls, door, chim] + wins, "roof": [roof], "lit": lit}
    return [o for k, objs in parts.items() if k != part for o in objs]


def m_house_body():
    return _house("body")


def m_house_roof():
    return _house("roof")


def m_house_lit():
    return _house("lit")


def m_lamp():
    disc(0.07, 2.8, (0, 0, 0), "#4D4D5A", verts=16)
    disc(0.22, 0.12, (0, 0, -1.4), "#4D4D5A")
    ball(0.24, (0, 0, 1.55), "#FFE8A3")
    cone(0.26, 0.05, 0.2, (0, 0, 1.82), "#4D4D5A")


def m_lighthouse():
    for k in range(4):
        cone(0.62 - k * 0.08, 0.54 - k * 0.08, 0.7, (0, 0, -1.2 + k * 0.7), RED if k % 2 == 0 else "#FFFFFF", verts=32)
    disc(0.42, 0.4, (0, 0, 1.75), "#FFE08A", verts=32)
    cone(0.5, 0.0, 0.5, (0, 0, 2.2), PLUM, verts=32)
    box((0.2, 0.06, 0.3), (0, -0.45, -0.95), PLUM)


def m_log():
    turn = (0, math.pi / 2, math.radians(-28))  # turned a little, so its cut end shows
    end = (1.2 * math.cos(math.radians(-28)), 1.2 * math.sin(math.radians(-28)), 0)
    disc(0.35, 2.4, (0, 0, 0), "#9A6236", rot=turn, verts=32)
    disc(0.3, 0.06, (end[0] * 1.01, end[1] * 1.01, 0), "#E3B07A", rot=turn, verts=32)
    ring(0.15, 0.025, (end[0] * 1.03, end[1] * 1.03, 0), "#B57A45", rot=turn)


def m_mushrooms():
    for (x, s) in ((-0.75, 0.7), (0.0, 1.0), (0.7, 0.75)):
        disc(0.13 * s, 0.5 * s, (x, 0, -0.35 + 0.25 * s), "#FFF6E8", verts=16)
        ball(0.42 * s, (x, 0, -0.15 + 0.5 * s), RED, scale=(1, 1, 0.6))
        for d in (-0.18, 0.12):
            ball(0.07 * s, (x + d * s, -0.36 * s, -0.12 + 0.56 * s), "#FFFFFF")


def m_palm():
    for k in range(6):
        disc(0.12 - k * 0.008, 0.36, (0.05 * k * k * 0.25, 0, -1.0 + k * 0.33), "#9A6236", verts=16, rot=(0, 0.05 * k, 0))
    for k in range(6):
        a = k * math.tau / 6
        flat([(0, -0.08), (0.95, -0.12), (1.25, -0.45), (0.95, 0.06), (0, 0.08)], 0.05, "#3FA34D",
             pos=(0.35, 0, 1.0), rot=(0, -0.35, a), bevel=0.0)
    for d in (-0.1, 0.12):
        ball(0.12, (0.35 + d, -0.12, 0.88), "#8A5A32")


def m_pine_top():
    for k in range(3):
        cone(0.95 - k * 0.22, 0.12, 0.85, (0, 0, -0.6 + k * 0.55), GREY, verts=40)


def m_rock():
    ball(0.8, (0, 0, 0), "#A7A39B", scale=(1.3, 0.9, 0.75))
    ball(0.45, (0.75, -0.3, -0.2), "#B7B3AB", scale=(1.2, 0.9, 0.8))


def m_tree_top():
    ball(0.72, (0, 0, 0.15), GREY)
    ball(0.5, (-0.55, 0.1, -0.05), GREY)
    ball(0.52, (0.55, 0.05, 0.0), GREY)
    ball(0.42, (0.1, -0.2, 0.68), GREY)


def m_tuft():
    for k in range(7):
        a = (k - 3) * 0.22
        flat([(-0.16, 0), (0.16, 0), (0.0, 1.0 - abs(k - 3) * 0.12)], 0.05, GREY,
             pos=(0, 0.0, -0.5), rot=(math.pi / 2, a, 0), bevel=0.0)


def _umbrella(part):
    top = cone(1.1, 0.05, 0.45, (0, 0, 0.55), GREY, verts=10)
    pole = [disc(0.04, 1.6, (0, 0, -0.2), "#E8743A", verts=12), ball(0.06, (0, 0, 0.82), "#FFFFFF")]
    return pole if part == "a" else [top]


def m_umbrella_a():
    return _umbrella("a")


def m_umbrella_b():
    return _umbrella("b")


def m_well():
    disc(0.6, 0.6, (0, 0, -0.5), "#9AA3B5", bevel=0.05)
    disc(0.5, 0.62, (0, 0, -0.48), "#5FB5E0")
    for x in (-0.55, 0.55):
        box((0.08, 0.08, 1.0), (x, 0, 0.25), WOOD_DARK)
    flat([(-0.85, 0.0), (0.85, 0.0), (0.0, 0.55)], 0.8, RED, pos=(0, 0.4, 0.7), rot=(math.pi / 2, 0, 0), bevel=0.03)


def m_windmill():
    cone(0.62, 0.42, 2.2, (0, 0, -0.3), "#FFF6E8", verts=8)
    cone(0.55, 0.05, 0.6, (0, 0, 1.1), RED, verts=8)
    box((0.3, 0.06, 0.5), (0, -0.55, -1.1), "#E07A3A", bevel=0.03)


# kind -> (model, view, saved size, crop)
# view: "flat" = lying down, seen from above at a slant; "front" = standing, seen from the front
# crop True: cropped to the model, saved with its longest side = size; False: square picture
# where the model fills about 64 % (as the old renders).
KINDS = {
    "back": (m_back, "flat", 256, False), "undo": (m_undo, "flat", 256, False), "restart": (m_restart, "flat", 256, False),
    "gear": (m_gear, "flat", 256, False), "home": (m_home, "flat", 256, False), "bulb": (m_bulb, "flat", 256, False),
    "star": (m_star, "flat", 256, False), "coin": (m_coin, "flat", 256, False), "calendar": (m_calendar, "flat", 256, False),
    "tapestry": (m_tapestry, "flat", 256, False), "book": (m_book, "flat", 256, False), "bag": (m_bag, "front", 256, False),
    "target": (m_target, "flat", 256, False), "stopwatch": (m_stopwatch, "flat", 197, True), "wheel": (m_wheel, "top", 270, True),
    "wheel_rim": (m_wheel_rim, "top", 729, True), "wheel_hub": (m_wheel_hub, "top", 202, True),
    "wheel_pointer": (m_wheel_pointer, "top", 125, True), "chest": (m_chest, "front", 256, False),
    "chest_gold": (m_chest_gold, "front", 256, False), "tile": (m_tile, "flat", 366, True), "node": (m_node, "flat", 252, True),
    "flower": (m_flower, "flat", 60, True), "yarn": (m_yarn, "top", 118, True), "yarn_soft": (m_yarn_soft, "top", 256, True),
    "purl_body": (m_purl, "top", 276, True), "beam": (m_beam, "flat", 747, True), "bench": (m_bench, "front", 117, True),
    "boat": (m_boat, "front", 107, True), "bridge": (m_bridge, "front", 326, True), "bush": (m_bush, "front", 191, True),
    "cloud": (m_cloud, "front", 464, True), "duck": (m_duck, "front", 73, True), "fence": (m_fence, "front", 127, True),
    "fountain": (m_fountain, "flat", 170, True), "haystack": (m_haystack, "front", 150, True),
    "house_body": (m_house_body, "front", 256, False), "house_roof": (m_house_roof, "front", 256, False),
    "house_lit": (m_house_lit, "front", 256, False), "lamp": (m_lamp, "front", 200, True),
    "lighthouse": (m_lighthouse, "front", 332, True), "log": (m_log, "front", 124, True),
    "mushrooms": (m_mushrooms, "front", 114, True), "palm": (m_palm, "front", 190, True),
    "pine_top": (m_pine_top, "front", 253, True), "rock": (m_rock, "front", 165, True),
    "tree_top": (m_tree_top, "front", 235, True), "tuft": (m_tuft, "front", 63, True),
    "umbrella_a": (m_umbrella_a, "front", 256, False), "umbrella_b": (m_umbrella_b, "front", 256, False),
    "well": (m_well, "front", 112, True), "windmill": (m_windmill, "front", 326, True),
}
TILT = {"top": 0, "flat": 24, "front": 66}


# ------------------------------------------------------------------ stage

def stage(line_px):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = RENDER
    sc.render.resolution_y = RENDER
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    try:
        sc.view_settings.view_transform = "Standard"  # colours exactly as picked
    except TypeError:
        pass
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    sc.render.line_thickness = 1.0
    fs = sc.view_layers[0].freestyle_settings
    fs.crease_angle = math.radians(110)  # only real corners get a line
    fs.use_smoothness = True  # smooth-shaded curves give no stray ticks
    lineset = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("ink")
    lineset.select_silhouette = True
    lineset.select_border = True
    lineset.select_crease = True
    lineset.select_external_contour = True
    if lineset.linestyle is None:  # an empty scene has a line set without a style
        lineset.linestyle = bpy.data.linestyles.new("ink")
    style = lineset.linestyle
    style.color = lin(INK)[:3]
    style.thickness = line_px
    style.thickness_position = "CENTER"
    sc.world = bpy.data.worlds.new("w")
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(40), math.radians(-25), math.radians(-30)))
    bpy.context.object.data.energy = 4.0
    return sc


def camera(sc, view, fill):
    """Orthographic camera framing every mesh (hidden ones included, so parts of a group line up)."""
    tilt = math.radians(TILT[view])
    d = 20.0
    bpy.ops.object.camera_add(location=(0, -d * math.sin(tilt), d * math.cos(tilt)), rotation=(tilt, 0, 0))
    cam = bpy.context.object
    cam.data.type = "ORTHO"
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    xs, ys = [], []
    for o in sc.objects:
        if o.type != "MESH":
            continue
        for corner in o.bound_box:
            p = inv @ (o.matrix_world @ Vector(corner))
            xs.append(p.x)
            ys.append(p.y)
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    span = max(max(xs) - min(xs), max(ys) - min(ys))
    cam.location = cam.matrix_world @ Vector((cx, cy, 0))
    cam.data.ortho_scale = span / fill
    sc.camera = cam


def pixels(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(img)
    return px


def save(px, path, size, crop):
    """Crops (or keeps the square), scales to `size` on the longest side and saves."""
    if crop:
        ys, xs = np.nonzero(px[:, :, 3] > 0.02)
        m = 4
        px = px[max(0, ys.min() - m):ys.max() + m + 1, max(0, xs.min() - m):xs.max() + m + 1]
    h, w = px.shape[:2]
    img = bpy.data.images.new("out", w, h, alpha=True)
    img.pixels[:] = px.ravel()
    k = size / max(w, h)
    img.scale(max(1, round(w * k)), max(1, round(h * k)))
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    out = np.array(img.pixels[:], dtype=np.float32).reshape(img.size[1], img.size[0], 4)
    bpy.data.images.remove(img)
    return out


def sheet(parts, names, path):
    """Every picture on a grid, on the cream paper colour."""
    cell, cols = 150, 9
    rows = (len(parts) + cols - 1) // cols
    canvas = np.ones((rows * cell, cols * cell, 4), dtype=np.float32)
    canvas[:, :] = lin("#EFE0C4")
    for i, p in enumerate(parts):
        ph, pw = p.shape[:2]
        k = min((cell - 16) / ph, (cell - 16) / pw)
        ys = np.clip((np.arange(max(1, int(ph * k))) / k).astype(int), 0, ph - 1)
        xs = np.clip((np.arange(max(1, int(pw * k))) / k).astype(int), 0, pw - 1)
        small = p[ys][:, xs]
        r, c = rows - 1 - i // cols, i % cols
        oy = r * cell + (cell - small.shape[0]) // 2
        ox = c * cell + (cell - small.shape[1]) // 2
        region = canvas[oy:oy + small.shape[0], ox:ox + small.shape[1]]
        a = small[:, :, 3:4]
        region[:, :, :3] = small[:, :, :3] * a + region[:, :, :3] * (1 - a)
    canvas[:, :, 3] = 1.0
    out = bpy.data.images.new("sheet", cols * cell, rows * cell, alpha=True)
    out.pixels[:] = canvas.ravel()
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = os.path.abspath(args[0] if args else "drawn")
    kinds = args[1:] or sorted(KINDS)
    os.makedirs(out_dir, exist_ok=True)
    parts = []
    for kind in kinds:
        model, view, size, crop = KINDS[kind]
        # the ink line keeps about 3 px on the saved picture, however small it is
        sc = stage(max(6.0, min(14.0 if kind == "tuft" else 22.0, 3.0 * RENDER * (0.9 if crop else 0.64) / size)))
        hidden = model() or []
        camera(sc, view, 0.9 if crop else 0.64)
        for o in hidden:  # framed with the rest of its group, drawn by another picture
            o.hide_render = True
        path = os.path.join(out_dir, kind + ".png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        parts.append(save(pixels(path), path, size, crop))
        print("Rendered", kind)
    sheet(parts, kinds, os.path.join(out_dir, "_sheet.png"))
    print("Sheet", os.path.join(out_dir, "_sheet.png"))


main()
