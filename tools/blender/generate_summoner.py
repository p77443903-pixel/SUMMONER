#!/usr/bin/env python3
"""Generates a stylized, rigged anime Summoner character (.glb + .blend) in Blender 4.0.2.

Convention:
- Blender coordinates: Z-up, character faces -Y (maps cleanly to Godot Y-up, +Z forward on glTF export).
- Uses clean rigid bone parenting so anime armor/coat silhouettes never deform mushily.
- Bakes 5 NLA animations: Idle, Walk, Run, Jump, Attack.
"""

from __future__ import annotations

import math
import os
import bpy
from mathutils import Vector, Euler

OUT_GLB = "/home/antigravity/SUMMONER/assets/models/summoner.glb"
OUT_BLEND = "/home/antigravity/SUMMONER/tools/blender/source/summoner.blend"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], emit: tuple[float, float, float, float] | None = None, emit_strength: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = 0.85
        bsdf.inputs["Specular IOR Level"].default_value = 0.15
        if emit is not None and emit_strength > 0.0:
            bsdf.inputs["Emission Color"].default_value = emit
            bsdf.inputs["Emission Strength"].default_value = emit_strength
    return mat


def add_mesh_to_bone(
    arm_obj: bpy.types.Object,
    bone_name: str,
    name: str,
    mesh_fn,
    world_loc: tuple[float, float, float],
    rot_deg: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
    smooth: bool = True,
) -> bpy.types.Object:
    mesh_fn()
    obj = bpy.context.active_object
    obj.name = name
    obj.location = world_loc
    obj.rotation_euler = Euler((math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2])), "XYZ")
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if smooth:
        for poly in obj.data.polygons:
            poly.use_smooth = True
    obj.data.materials.append(mat)

    # Parent to bone while keeping world transform intact.
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.data.bones.active = arm_obj.data.bones[bone_name]
    bpy.ops.object.parent_set(type="BONE", keep_transform=True)
    return obj


def build_armature() -> bpy.types.Object:
    bpy.ops.object.armature_add(enter_editmode=True, location=(0.0, 0.0, 0.0))
    arm_obj = bpy.context.active_object
    arm_obj.name = "SummonerRig"
    eb = arm_obj.data.edit_bones

    # Replace default bone.
    eb.remove(eb["Bone"])

    def bone(name: str, head, tail, parent_name: str | None = None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent_name:
            b.parent = eb[parent_name]
        return b

    bone("Root", (0, 0, 0), (0, 0, 0.25))
    bone("Hips", (0, 0, 0.72), (0, 0, 0.92), "Root")
    bone("Spine", (0, 0, 0.92), (0, 0, 1.32), "Hips")
    bone("Head", (0, 0, 1.36), (0, 0, 1.82), "Spine")
    bone("Scarf", (0, 0.16, 1.32), (0, 0.34, 0.85), "Spine")

    bone("Arm.L", (0.29, 0, 1.28), (0.34, 0, 0.74), "Spine")
    bone("Arm.R", (-0.29, 0, 1.28), (-0.34, 0, 0.74), "Spine")
    bone("Hand.R", (-0.34, 0, 0.74), (-0.34, -0.18, 0.68), "Arm.R")

    bone("Leg.L", (0.14, 0, 0.72), (0.14, 0, 0.06), "Hips")
    bone("Leg.R", (-0.14, 0, 0.72), (-0.14, 0, 0.06), "Hips")

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def build_meshes(arm: bpy.types.Object) -> None:
    m_tunic = make_mat("Summoner_Tunic", (0.15, 0.22, 0.56, 1.0))
    m_coat = make_mat("Summoner_Coat", (0.11, 0.16, 0.44, 1.0))
    m_gold = make_mat("Summoner_Gold", (0.94, 0.76, 0.30, 1.0), (0.92, 0.70, 0.22, 1.0), 0.25)
    m_skin = make_mat("Summoner_Skin", (0.98, 0.84, 0.74, 1.0))
    m_hair = make_mat("Summoner_Hair", (0.09, 0.12, 0.26, 1.0))
    m_scarf = make_mat("Summoner_Scarf", (0.26, 0.82, 0.98, 1.0), (0.24, 0.78, 1.0, 1.0), 0.35)
    m_boot = make_mat("Summoner_Boot", (0.16, 0.14, 0.22, 1.0))
    m_blade = make_mat("Summoner_Blade", (0.58, 0.96, 1.0, 1.0), (0.28, 0.88, 1.0, 1.0), 2.2)
    m_eye = make_mat("Summoner_Eye", (0.04, 0.28, 0.68, 1.0), (0.08, 0.52, 0.95, 1.0), 0.35)

    # Torso & layered flared fantasy coat.
    add_mesh_to_bone(arm, "Spine", "Torso", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.22, depth=0.48), (0, 0, 1.12), (0, 0, 0), (1.08, 0.84, 1.0), m_tunic)
    add_mesh_to_bone(arm, "Spine", "ChestTrim", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.235, depth=0.07), (0, 0, 1.29), (0, 0, 0), (1.08, 0.88, 1.0), m_gold)
    add_mesh_to_bone(arm, "Spine", "Collar", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.19, depth=0.12), (0, 0.02, 1.35), (0, 0, 0), (1.1, 0.95, 1.0), m_coat)
    add_mesh_to_bone(arm, "Hips", "BeltSash", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.25, depth=0.11), (0, 0, 0.88), (0, 0, 0), (1.08, 0.88, 1.0), m_gold)
    add_mesh_to_bone(arm, "Hips", "CoatSkirt", lambda: bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.42, radius2=0.23, depth=0.48), (0, 0.02, 0.66), (0, 0, 0), (1.08, 0.92, 1.0), m_coat)
    add_mesh_to_bone(arm, "Hips", "CoatHemGold", lambda: bpy.ops.mesh.primitive_torus_add(major_segments=16, minor_segments=6, major_radius=0.39, minor_radius=0.028), (0, 0.02, 0.44), (0, 0, 0), (1.06, 0.90, 0.8), m_gold)

    # Shoulder pauldrons.
    for side, sx in (("L", 0.28), ("R", -0.28)):
        add_mesh_to_bone(arm, "Spine", f"Pauldron_{side}", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.14), (sx, 0, 1.29), (0, 0, 0), (1.15, 0.95, 0.62), m_gold)

    # Flowing dual anime scarf tails.
    add_mesh_to_bone(arm, "Spine", "ScarfWrap", lambda: bpy.ops.mesh.primitive_torus_add(major_segments=14, minor_segments=6, major_radius=0.19, minor_radius=0.055), (0, 0.0, 1.34), (0, 0, 0), (1.08, 1.02, 1.0), m_scarf)
    add_mesh_to_bone(arm, "Scarf", "ScarfTailMain", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (0.04, 0.25, 1.04), (24, 0, -6), (0.20, 0.045, 0.64), m_scarf, smooth=False)
    add_mesh_to_bone(arm, "Scarf", "ScarfTailSub", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (-0.11, 0.23, 1.10), (20, 0, 12), (0.13, 0.038, 0.48), m_scarf, smooth=False)

    # Stylized anime head, eyes (facing -Y!), layered spiky hair crown & bangs.
    add_mesh_to_bone(arm, "Head", "HeadBase", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.25), (0, 0, 1.59), (0, 0, 0), (0.98, 0.96, 1.06), m_skin)
    for side, ex in (("L", 0.088), ("R", -0.088)):
        add_mesh_to_bone(arm, "Head", f"Eye_{side}", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.046), (ex, -0.24, 1.585), (0, 0, 0), (0.95, 0.42, 1.15), m_eye)

    add_mesh_to_bone(arm, "Head", "HairDome", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=0.275), (0, 0.03, 1.65), (0, 0, 0), (1.03, 1.02, 0.96), m_hair)
    # Front bangs & swept side/rear spikes (distinct silhouette from every angle!).
    spikes = [
        ("HairBangC", (0.0, -0.19, 1.72), (-142, 0, 0), (0.11, 0.14, 0.22)),
        ("HairBangL", (0.14, -0.15, 1.72), (-128, -18, 20), (0.10, 0.12, 0.22)),
        ("HairBangR", (-0.14, -0.15, 1.72), (-128, 18, -20), (0.10, 0.12, 0.22)),
        ("HairBack1", (0.0, 0.22, 1.62), (122, 0, 0), (0.15, 0.13, 0.28)),
        ("HairBackL", (0.18, 0.18, 1.64), (112, -26, 18), (0.12, 0.11, 0.26)),
        ("HairBackR", (-0.18, 0.18, 1.64), (112, 26, -18), (0.12, 0.11, 0.26)),
        ("HairCrownTop", (0.0, 0.04, 1.88), (22, 0, 10), (0.13, 0.11, 0.22)),
    ]
    for sname, sloc, srot, sscale in spikes:
        add_mesh_to_bone(arm, "Head", sname, lambda: bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=1.0, radius2=0.05, depth=1.0), sloc, srot, sscale, m_hair)

    # Arms + golden cuffs + hands.
    for side, sx in (("L", 0.31), ("R", -0.31)):
        add_mesh_to_bone(arm, f"Arm.{side}", f"Sleeve_{side}", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.088, depth=0.46), (sx, 0, 1.01), (0, 0, 0), (1.0, 1.0, 1.0), m_tunic)
        add_mesh_to_bone(arm, f"Arm.{side}", f"Cuff_{side}", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.098, depth=0.07), (sx, 0, 0.80), (0, 0, 0), (1.0, 1.0, 1.0), m_gold)
        add_mesh_to_bone(arm, f"Arm.{side}", f"HandMesh_{side}", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.072), (sx, 0, 0.72), (0, 0, 0), (1.0, 1.0, 1.0), m_skin)

    # Legs + armored fantasy boots.
    for side, lx in (("L", 0.14), ("R", -0.14)):
        add_mesh_to_bone(arm, f"Leg.{side}", f"Thigh_{side}", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.092, depth=0.38), (lx, 0, 0.50), (0, 0, 0), (1.0, 1.0, 1.0), m_hair)
        add_mesh_to_bone(arm, f"Leg.{side}", f"Boot_{side}", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.105, depth=0.30), (lx, 0, 0.17), (0, 0, 0), (1.0, 1.08, 1.0), m_boot)
        add_mesh_to_bone(arm, f"Leg.{side}", f"Foot_{side}", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (lx, -0.06, 0.055), (0, 0, 0), (0.16, 0.25, 0.10), m_boot, smooth=False)

    # Ornate glowing Arcane Rune Blade mounted on Hand.R pointing forward/upward!
    add_mesh_to_bone(arm, "Hand.R", "SwordHilt", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.032, depth=0.28), (-0.34, -0.10, 0.72), (72, 0, 0), (1.0, 1.0, 1.0), m_boot)
    add_mesh_to_bone(arm, "Hand.R", "SwordGuard", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (-0.34, -0.22, 0.76), (72, 0, 0), (0.34, 0.075, 0.095), m_gold, smooth=False)
    add_mesh_to_bone(arm, "Hand.R", "SwordPommel", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=4, radius=0.055), (-0.34, 0.03, 0.67), (0, 0, 0), (1.0, 1.0, 1.0), m_gold)
    add_mesh_to_bone(arm, "Hand.R", "RuneBlade", lambda: bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.09, radius2=0.015, depth=1.28), (-0.34, -0.82, 0.96), (72, 0, 0), (0.45, 1.0, 1.0), m_blade, smooth=False)


def key_bone(arm: bpy.types.Object, name: str, frame: int, rot_deg=(0.0, 0.0, 0.0), loc=(0.0, 0.0, 0.0)) -> None:
    pb = arm.pose.bones[name]
    pb.rotation_mode = "XYZ"
    pb.rotation_euler = Euler((math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2])), "XYZ")
    pb.location = Vector(loc)
    pb.keyframe_insert(data_path="rotation_euler", frame=frame)
    pb.keyframe_insert(data_path="location", frame=frame)


def make_action(arm: bpy.types.Object, name: str, length: int, pose_fn) -> None:
    action = bpy.data.actions.new(name=name)
    arm.animation_data_create()
    arm.animation_data.action = action
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)
    pose_fn(arm)
    # Push onto NLA track so glTF exports EVERY named animation cleanly!
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 1, action)
    strip.action_frame_start = 1
    strip.action_frame_end = length
    arm.animation_data.action = None


def build_animations(arm: bpy.types.Object) -> None:
    def pose_idle(a):
        for f, zoff, sway in ((1, 0.0, 0.0), (20, 0.03, 5.0), (40, 0.0, 0.0)):
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, zoff))
            key_bone(a, "Spine", f, (sway * 0.5, 0, 0))
            key_bone(a, "Head", f, (-sway * 0.4, 0, 0))
            key_bone(a, "Scarf", f, (8.0 + sway * 1.4, 0, 0))
            key_bone(a, "Arm.L", f, (4.0, 0, 6.0))
            key_bone(a, "Arm.R", f, (10.0, 0, -8.0))
            key_bone(a, "Leg.L", f, (0, 0, 0))
            key_bone(a, "Leg.R", f, (0, 0, 0))

    def pose_walk(a):
        for f, leg, arm_s, bob in ((1, 28, -22, 0.0), (9, 0, 0, 0.05), (17, -28, 22, 0.0), (25, 0, 0, 0.05), (33, 28, -22, 0.0)):
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, bob))
            key_bone(a, "Spine", f, (6, 0, -leg * 0.14))
            key_bone(a, "Head", f, (-4, 0, leg * 0.10))
            key_bone(a, "Scarf", f, (18 + abs(bob) * 90, 0, 0))
            key_bone(a, "Leg.L", f, (leg, 0, 0))
            key_bone(a, "Leg.R", f, (-leg, 0, 0))
            key_bone(a, "Arm.L", f, (arm_s, 0, 6))
            key_bone(a, "Arm.R", f, (-arm_s * 0.65, 0, -8))

    def pose_run(a):
        for f, leg, arm_s, bob in ((1, 46, -40, 0.0), (6, 0, 0, 0.09), (11, -46, 40, 0.0), (16, 0, 0, 0.09), (21, 46, -40, 0.0)):
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, bob))
            key_bone(a, "Spine", f, (18, 0, -leg * 0.18))
            key_bone(a, "Head", f, (-14, 0, leg * 0.10))
            key_bone(a, "Scarf", f, (38 + bob * 140, 0, 0))
            key_bone(a, "Leg.L", f, (leg, 0, 0))
            key_bone(a, "Leg.R", f, (-leg, 0, 0))
            key_bone(a, "Arm.L", f, (arm_s, 0, 10))
            key_bone(a, "Arm.R", f, (-arm_s * 0.55 - 12, 0, -14))

    def pose_jump(a):
        for f, spine_x, leg_l, leg_r in ((1, -6, 18, -12), (10, 8, -28, 22), (20, 4, -18, 12)):
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, 0.06 if f == 10 else 0.0))
            key_bone(a, "Spine", f, (spine_x, 0, 0))
            key_bone(a, "Scarf", f, (42 if f == 10 else 20, 0, 0))
            key_bone(a, "Leg.L", f, (leg_l, 0, 0))
            key_bone(a, "Leg.R", f, (leg_r, 0, 0))
            key_bone(a, "Arm.L", f, (-32, 0, 18))
            key_bone(a, "Arm.R", f, (-26, 0, -18))

    def pose_attack(a):
        # Crisp anime horizontal greatslash anticipation -> swing -> follow-through -> return!
        keys = [
            (1, (0, 0, 0), (6, 0, -18), (12, 0, 8), (0, 0, 0), 0.0),
            (5, (-6, 0, 32), (-38, 0, 48), (18, 0, 22), (-14, 0, -14), -0.02),
            (10, (14, 0, -42), (48, 0, -56), (-22, 0, 18), (22, 0, 20), 0.03),
            (16, (10, 0, -28), (34, 0, -32), (-10, 0, 12), (12, 0, 12), 0.0),
            (22, (0, 0, 0), (10, 0, -8), (4, 0, 6), (0, 0, 0), 0.0),
        ]
        for f, sp, arm_r, arm_l, leg_l, zoff in keys:
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, zoff))
            key_bone(a, "Spine", f, sp)
            key_bone(a, "Head", f, (-sp[0] * 0.5, 0, -sp[2] * 0.5))
            key_bone(a, "Scarf", f, (26, 0, -sp[2] * 0.6))
            key_bone(a, "Arm.R", f, arm_r)
            key_bone(a, "Arm.L", f, arm_l)
            key_bone(a, "Leg.L", f, leg_l)
            key_bone(a, "Leg.R", f, (-leg_l[0], 0, 0))

    make_action(arm, "Idle", 40, pose_idle)
    make_action(arm, "Walk", 33, pose_walk)
    make_action(arm, "Run", 21, pose_run)
    make_action(arm, "Jump", 20, pose_jump)
    make_action(arm, "Attack", 22, pose_attack)


def main() -> None:
    os.makedirs(os.path.dirname(OUT_GLB), exist_ok=True)
    clear_scene()
    arm = build_armature()
    build_meshes(arm)
    build_animations(arm)

    bpy.context.scene.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_animations=True,
        export_nla_strips=True,
        export_nla_strips_merged_animation_name="",
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
    )
    print("Exported:", OUT_GLB)


if __name__ == "__main__":
    main()
