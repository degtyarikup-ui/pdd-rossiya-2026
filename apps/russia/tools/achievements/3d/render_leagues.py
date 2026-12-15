"""Рендер 6 объёмных 3D-эмблем лиг рейтинга в студийном стиле приложения
(Cycles + Metal, Khronos PBR Neutral — те же свет и материалы, что в badge3d.py).

Запуск из корня apps/russia:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup \
    --python tools/achievements/3d/render_leagues.py -- \
    --out-dir output/leagues_3d [--res 1024] [--samples 192] [--only 1 2 3 4 5 6]
"""

import argparse
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import badge3d as kit  # noqa: E402

CY = -0.33  # центр камеры setup_camera_and_render


def _emerald_metal():
    return kit.metal_material(
        "MetalEmerald",
        {
            "color": kit.srgb(52, 204, 134),
            "rough": 0.16,
            "rough_var": 0.10,
            "aniso": 0.5,
            "grime": kit.srgb(24, 78, 52),
        },
        "R",
    )


def _ruby_enamel():
    mat = bpy.data.materials.new("RubyGloss")
    nb = kit.NB(mat)
    p = nb.principled()
    p.inputs["Base Color"].default_value = (*kit.srgb(218, 28, 46), 1.0)
    p.inputs["Metallic"].default_value = 0.25
    p.inputs["Roughness"].default_value = 0.12
    p.inputs["Coat Weight"].default_value = 1.0
    p.inputs["Coat Roughness"].default_value = 0.02
    return mat


def _dark_marble():
    mat = bpy.data.materials.new("TrophyBase")
    nb = kit.NB(mat)
    p = nb.principled()
    n = nb.noise(nb.coords(scale=(4.0, 4.0, 4.0)), 3.0, detail=6, rough=0.55)
    col = nb.ramp(n.outputs["Fac"], [(0.3, kit.srgb(22, 24, 30)), (0.7, kit.srgb(38, 42, 50))])
    nb.link(col, p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.22
    p.inputs["Coat Weight"].default_value = 0.65
    p.inputs["Coat Roughness"].default_value = 0.06
    return mat


def _carbon_dial():
    mat = bpy.data.materials.new("CarbonDial")
    nb = kit.NB(mat)
    p = nb.principled()
    ch = nb.n("ShaderNodeTexChecker")
    ch.inputs["Scale"].default_value = 46.0
    ch.inputs["Color1"].default_value = (*kit.srgb(20, 22, 27), 1.0)
    ch.inputs["Color2"].default_value = (*kit.srgb(34, 38, 46), 1.0)
    nb.link(nb.coords(rot=(0, 0, math.radians(45))), ch.inputs["Vector"])
    nb.link(ch.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Metallic"].default_value = 0.2
    p.inputs["Roughness"].default_value = 0.34
    p.inputs["Coat Weight"].default_value = 0.45
    p.inputs["Coat Roughness"].default_value = 0.08
    return mat


# --------------------------------------------------------- 1. Курсант: знак «У»
def build_league_1():
    """Знак «Учебное транспортное средство» (ГОСТ) в бронзовом корпусе."""
    mats = kit.Materials(1)
    r_out = 0.62
    pts = kit.regular_points(3, r_out, 0.0, CY - 0.08, start=math.pi / 2)
    outer = kit.rounded_polygon_path(pts, 0.07)

    # Корпус из патинированной бронзы с белой световозвращающей плёнкой спереди.
    body = kit.sign_body("CadetBody", outer, mats, res=32)

    # Красная треугольная кайма ГОСТ.
    pts_ro = kit.regular_points(3, r_out - 0.025, 0.0, CY - 0.08, start=math.pi / 2)
    pts_ri = kit.regular_points(3, r_out - 0.145, 0.0, CY - 0.08, start=math.pi / 2)
    ring = kit.curve_mesh(
        "CadetRedBorder",
        [kit.rounded_polygon_path(pts_ro, 0.055), kit.rounded_polygon_path(pts_ri, 0.025)],
        0.0024,
        0.0036,
        kit.EMBOSS,
        [mats.film("red")],
        res=32,
        bres=4,
    )

    # Крупная объёмная буква «У».
    letter, _ = kit.text_mesh(
        "CadetLetterU",
        "У",
        kit.font_plate(),
        0.34,
        0.004,
        0.004,
        kit.EMBOSS + 0.004,
        [mats.ink],
        cx=0.0,
        cy=CY - 0.125,
    )
    return [body, ring, letter], {"yaw": -22.0, "pitch": 6.0, "roll": -3.0, "cam_z": 0.12, "frame": 1.05}


# --------------------------------------------------------- 2. Водитель: руль
def build_league_2():
    """Рулевое колесо: матовая чёрная кожа и шлифованные серебряные спицы."""
    mats = kit.Materials(2)
    leather = kit.ink_material("DriverLeather", color=kit.srgb(24, 25, 29), rough=0.52, dirt=0.12)
    r, tube = 0.50, 0.068

    bpy.ops.mesh.primitive_torus_add(
        major_radius=r, minor_radius=tube, major_segments=128, minor_segments=32, location=(0, CY, 0)
    )
    rim = bpy.context.active_object
    rim.name = "DriverRim"
    rim.data.materials.append(leather)
    for p in rim.data.polygons:
        p.use_smooth = True
    parts = [rim]

    for i, ang in enumerate((0, 180, 270)):
        a = math.radians(ang)
        spoke = kit.box(
            f"DriverSpoke{i}",
            (r - 0.10, 0.11 if ang != 270 else 0.135, 0.036),
            (math.cos(a) * (r + 0.08) / 2, CY + math.sin(a) * (r + 0.08) / 2, -0.008),
            mats.metal_disc,
            bevel=0.015,
        )
        spoke.rotation_euler = (0, 0, a)
        parts.append(spoke)

    parts.append(
        kit.curve_mesh("DriverHub", [kit.circle_path(0.175, 0, CY)], 0.022, 0.022, -0.042, [mats.metal_disc], res=40, bres=5)
    )
    parts.append(
        kit.curve_mesh("DriverHorn", [kit.circle_path(0.10, 0, CY)], 0.005, 0.009, 0.038, [leather], res=40, bres=4)
    )
    parts.append(
        kit.curve_mesh(
            "DriverHubRing",
            [kit.circle_path(0.062, 0, CY), kit.circle_path(0.044, 0, CY)],
            0.003,
            0.003,
            0.056,
            [mats.rivet],
            res=32,
            bres=3,
        )
    )
    return parts, {"yaw": -24.0, "pitch": -10.0, "roll": 0.0, "cam_z": 0.28, "frame": 1.0}


# --------------------------------------------------------- 3. Уверенный: Главная дорога 2.1
def build_league_3():
    """Знак 2.1 «Главная дорога» (без цифр) в полированном золотом корпусе."""
    mats = kit.Materials(3)
    r_diag = 0.59
    corner = 0.055
    s2 = math.sqrt(2)

    def diamond(half_d, cr):
        return kit.rounded_polygon_path(kit.regular_points(4, half_d, 0.0, CY), cr)

    body = kit.sign_body("ConfidentBody", diamond(r_diag - kit.T_B * s2, corner), mats, res=32)
    yellow = kit.curve_mesh(
        "ConfidentYellow",
        [diamond(r_diag - (0.095 + 0.004) * s2, corner * 0.65)],
        0.0035,
        0.0045,
        kit.EMBOSS,
        [mats.film("yellow", dirt=0.10)],
        res=32,
        bres=4,
    )
    parts = [body, yellow]
    for i, yy in enumerate((CY + r_diag - 0.065, CY - (r_diag - 0.065))):
        parts += kit.rivet(f"ConfidentRivet{i}", 0.0, yy, kit.Z_FRONT + 0.0005, mats.rivet, r=0.013)
    return parts, {"yaw": -24.0, "pitch": 6.0, "roll": -3.0, "cam_z": 0.14, "frame": 1.06}


# --------------------------------------------------------- 4. Профи: Спидометр
def build_league_4():
    """Спортивный спидометр: корпус синий титан, карбоновый циферблат, красная стрелка."""
    mats = kit.Materials(4)
    carbon = _carbon_dial()
    white_tick = kit.plain_material("TickWhite", kit.srgb(240, 243, 248), rough=0.25, coat=0.3)
    red_enamel = kit.plain_material("NeedleRed", kit.srgb(236, 48, 36), rough=0.20, coat=0.7)
    r = 0.50

    parts = []
    # Задняя и боковая часть корпуса из синего анодированного титана.
    parts.append(
        kit.curve_mesh("SpeedoCase", [kit.circle_path(r - 0.015, 0, CY, n=16)], 0.042, 0.020, -0.062, [mats.metal_disc], res=48, bres=6)
    )
    # Карбоновый циферблат.
    parts.append(
        kit.curve_mesh("SpeedoFace", [kit.circle_path(r - 0.065, 0, CY, n=16)], 0.008, 0.004, 0.052, [carbon], res=48, bres=3)
    )
    # Выпуклый обод корпуса (синий титан).
    parts.append(
        kit.curve_mesh(
            "SpeedoBezel",
            [kit.circle_path(r - 0.012, 0, CY, n=16), kit.circle_path(r - 0.072, 0, CY, n=16)],
            0.018,
            0.016,
            0.048,
            [mats.metal_disc],
            res=48,
            bres=5,
        )
    )

    # 9 крупных делений шкалы от 215° до -35°.
    for i in range(9):
        deg = 215.0 - i * (250.0 / 8.0)
        ang = math.radians(deg)
        is_red = i >= 6
        tick_len = 0.088 if i % 2 == 0 else 0.062
        tick_w = 0.024 if i % 2 == 0 else 0.018
        dist = r - 0.135
        tick = kit.box(
            f"SpeedoTick{i}",
            (tick_len, tick_w, 0.014),
            (math.cos(ang) * dist, CY + math.sin(ang) * dist, 0.072),
            red_enamel if is_red else white_tick,
            bevel=0.004,
        )
        tick.rotation_euler = (0, 0, ang)
        parts.append(tick)

    # Красная стрелка, указывающая в зону рекорда (верх-право ~32°).
    needle_ang = math.radians(32.0)
    needle_pts = [(-0.07, -0.022), (0.31, -0.007), (0.33, 0.0), (0.31, 0.007), (-0.07, 0.022)]
    needle_path = kit.rotate_path(kit.rounded_polygon_path(needle_pts, 0.005), needle_ang)
    needle_shifted = [
        ((a[0], a[1] + CY), (hi[0], hi[1] + CY), (ho[0], ho[1] + CY)) for a, hi, ho in needle_path
    ]
    parts.append(kit.curve_mesh("SpeedoNeedle", [needle_shifted], 0.008, 0.004, 0.076, [red_enamel], res=16, bres=3))

    # Центральный колпачок стрелки (синий титан).
    parts.append(
        kit.curve_mesh("SpeedoCap", [kit.circle_path(0.072, 0, CY, n=12)], 0.012, 0.012, 0.082, [mats.rivet], res=32, bres=4)
    )
    return parts, {"yaw": -22.0, "pitch": 4.0, "roll": -2.0, "cam_z": 0.12, "frame": 1.0}


# --------------------------------------------------------- 5. Инструктор: Автомагистраль 5.1
def build_league_5():
    """Официальный зелёный знак 5.1 «Автомагистраль» в изумрудном металле."""
    mats = kit.Materials(3)
    emerald_metal = _emerald_metal()
    emerald_film = kit.film_material("FilmEmerald", kit.srgb(16, 168, 102), dirt=0.10)
    white_film = kit.film_material("FilmWhiteBright", kit.srgb(240, 242, 240), dirt=0.08)

    w, h, rad = 0.88, 1.04, 0.095
    # Корпус: белая кайма спереди, изумрудный металл по торцам и сзади.
    body = kit.curve_mesh(
        "HighwayBody",
        [kit.rrect_path(w - 2 * kit.T_B, h - 2 * kit.T_B, rad - kit.T_B, 0, CY)],
        kit.T_E,
        kit.T_B,
        -kit.Z_FRONT,
        [white_film, emerald_metal],
        side_index=1,
        res=24,
        bres=6,
    )
    # Зелёное поле ГОСТ внутри белой окантовки.
    field = kit.curve_mesh(
        "HighwayField",
        [kit.rrect_path(w - 0.09, h - 0.09, rad - 0.035, 0, CY)],
        0.003,
        0.004,
        kit.EMBOSS,
        [emerald_film],
        res=24,
        bres=4,
    )

    # Пиктограмма 5.1: две сходящиеся полосы дороги + мост-путепровод.
    z_ico = kit.EMBOSS + 0.011
    parts = [body, field]

    # Левая и правая полосы дороги (трапеции в перспективе).
    left_lane = kit.rounded_polygon_path(
        [(-0.26, CY - 0.34), (-0.055, CY - 0.34), (-0.045, CY + 0.34), (-0.115, CY + 0.34)], 0.012
    )
    right_lane = kit.rounded_polygon_path(
        [(0.055, CY - 0.34), (0.26, CY - 0.34), (0.115, CY + 0.34), (0.045, CY + 0.34)], 0.012
    )
    parts.append(kit.curve_mesh("HighwayLeft", [left_lane], 0.003, 0.0035, z_ico, [white_film], res=16, bres=3))
    parts.append(kit.curve_mesh("HighwayRight", [right_lane], 0.003, 0.0035, z_ico, [white_film], res=16, bres=3))

    # Путепровод (единый П-образный мост без швов) поверх дороги с зелёной прослойкой.
    bridge_cut = kit.rrect_path(0.65, 0.15, 0.018, 0.0, CY + 0.048)
    parts.append(
        kit.curve_mesh("HighwayBridgeCut", [bridge_cut], 0.002, 0.002, z_ico + 0.006, [emerald_film], res=12, bres=2)
    )
    bridge_pts = [
        (-0.31, CY - 0.068),
        (-0.242, CY - 0.068),
        (-0.242, CY + 0.004),
        (0.242, CY + 0.004),
        (0.242, CY - 0.068),
        (0.31, CY - 0.068),
        (0.31, CY + 0.095),
        (-0.31, CY + 0.095),
    ]
    parts.append(
        kit.curve_mesh(
            "HighwayBridge",
            [kit.rounded_polygon_path(bridge_pts, 0.015)],
            0.004,
            0.004,
            z_ico + 0.010,
            [white_film],
            res=16,
            bres=3,
        )
    )

    return parts, {"yaw": -22.0, "pitch": 5.0, "roll": -3.0, "cam_z": 0.14, "frame": 1.08}


# --------------------------------------------------------- 6. Легенда ПДД: Чемпионский кубок
def _lathe_mesh(name, profile_ry, mat, segs=64):
    """Тело вращения вокруг локальной оси Y. profile_ry — список (radius, y)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for r, y in profile_ry:
        if r <= 1e-5:
            v = bm.verts.new((0.0, y, 0.0))
            rings.append([v])
        else:
            ring = []
            for s in range(segs):
                a = 2.0 * math.pi * s / segs
                ring.append(bm.verts.new((r * math.cos(a), y, r * math.sin(a))))
            rings.append(ring)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        if len(a) == 1 and len(b) == segs:
            for s in range(segs):
                bm.faces.new((a[0], b[(s + 1) % segs], b[s]))
        elif len(a) == segs and len(b) == 1:
            for s in range(segs):
                bm.faces.new((a[s], a[(s + 1) % segs], b[0]))
        elif len(a) == segs and len(b) == segs:
            for s in range(segs):
                ns = (s + 1) % segs
                bm.faces.new((a[s], a[ns], b[ns], b[s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _trophy_handle(name, side, mat):
    """Изогнутая ручка кубка из 3D-кривой с круглым сечением."""
    cu = bpy.data.curves.new(name + "_cu", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = 0.026
    cu.bevel_resolution = 6
    cu.resolution_u = 28
    sp = cu.splines.new("BEZIER")
    pts = [
        (side * 0.26, CY + 0.36, 0.0),
        (side * 0.47, CY + 0.34, 0.0),
        (side * 0.43, CY + 0.11, 0.0),
        (side * 0.15, CY + 0.04, 0.0),
    ]
    sp.bezier_points.add(len(pts) - 1)
    for bp, pt in zip(sp.bezier_points, pts):
        bp.co = pt
        bp.handle_left_type = bp.handle_right_type = "AUTO"
    tmp = bpy.data.objects.new(name + "_tmp", cu)
    bpy.context.scene.collection.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    me.name = name
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def build_league_6():
    """Чемпионский кубок ПДД: полированное золото, тёмный постамент и рубиновый кристалл."""
    gold = kit.metal_material(
        "TrophyGold",
        {
            "color": kit.srgb(255, 208, 108),
            "rough": 0.16,
            "rough_var": 0.07,
            "aniso": 0.22,
            "grime": kit.srgb(155, 118, 56),
        },
        "R",
    )
    base_mat = _dark_marble()
    ruby = _ruby_enamel()

    # Чаша и ножка кубка (снизу вверх).
    profile = [
        (0.0, CY - 0.30),
        (0.24, CY - 0.30),
        (0.24, CY - 0.25),
        (0.16, CY - 0.21),
        (0.065, CY - 0.16),
        (0.055, CY - 0.07),
        (0.11, CY - 0.02),
        (0.22, CY + 0.06),
        (0.29, CY + 0.22),
        (0.32, CY + 0.40),
        (0.34, CY + 0.43),
        (0.31, CY + 0.44),
        (0.26, CY + 0.41),
        (0.21, CY + 0.18),
        (0.0, CY + 0.12),
    ]
    cup = _lathe_mesh("LegendCup", profile, gold, segs=72)
    h_left = _trophy_handle("LegendHandleL", -1, gold)
    h_right = _trophy_handle("LegendHandleR", 1, gold)

    # Тёмный ступенчатый пьедестал + золотая пластинка спереди.
    pedestal = kit.box("LegendPedestal", (0.48, 0.17, 0.48), (0.0, CY - 0.385, 0.0), base_mat, bevel=0.018)
    trim = kit.box("LegendPlaque", (0.28, 0.075, 0.016), (0.0, CY - 0.385, 0.242), gold, bevel=0.005)

    # Рубиновая вставка-ромб спереди чаши (в золотой оправе).
    ruby_frame = kit.curve_mesh(
        "LegendRubyFrame",
        [kit.rounded_polygon_path(kit.regular_points(4, 0.135, 0.0, CY + 0.21), 0.02)],
        0.016,
        0.010,
        0.265,
        [gold],
        res=16,
        bres=4,
    )
    ruby_gem = kit.curve_mesh(
        "LegendRubyGem",
        [kit.rounded_polygon_path(kit.regular_points(4, 0.098, 0.0, CY + 0.21), 0.015)],
        0.014,
        0.014,
        0.282,
        [ruby],
        res=16,
        bres=4,
    )
    return [cup, h_left, h_right, pedestal, trim, ruby_frame, ruby_gem], {
        "yaw": -18.0,
        "pitch": -8.0,
        "roll": 0.0,
        "cam_z": 0.35,
        "frame": 1.12,
    }


BUILDERS = {
    1: build_league_1,
    2: build_league_2,
    3: build_league_3,
    4: build_league_4,
    5: build_league_5,
    6: build_league_6,
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--out-dir", required=True)
    p.add_argument("--res", type=int, default=1024)
    p.add_argument("--samples", type=int, default=192)
    p.add_argument("--cpu", action="store_true")
    p.add_argument("--only", type=int, nargs="*", default=[1, 2, 3, 4, 5, 6])
    args = p.parse_args(argv)

    os.makedirs(args.out_dir, exist_ok=True)
    for tier in args.only:
        kit.clear_scene()
        parts, view = BUILDERS[tier]()
        kit.assemble(parts, view["yaw"], view["pitch"], view["roll"])
        kit.setup_world_and_lights()
        out_path = os.path.join(args.out_dir, f"league_{tier}_raw.png")
        kit.setup_camera_and_render(
            out_path,
            args.res,
            args.samples,
            args.cpu,
            frame=view.get("frame", 1.0),
            cam_z=view.get("cam_z", 0.12),
        )
        bpy.ops.render.render(write_still=True)
        print("WROTE", out_path, flush=True)


main()
