#!/usr/bin/env python3
"""Generates a stylized, rigged Corrupted Rune Sentinel enemy (.glb + .blend) in Blender 4.0.2.

Convention:
- Blender coordinates: Z-up, Sentinel faces -Y (maps cleanly to Godot Y-up, +Z forward on glTF export).
- Rigid bone parenting preserves sharp beveled fantasy armor silhouettes.
- Bakes 6 NLA animations: Idle, Chase, Telegraph, Attack, Stagger, Death.
"""

from __future__ import annotations

import math
import os
import bpy
from mathutils import Vector, Euler

OUT_GLB = "/home/antigravity/SUMMONER/assets/models/sentinel.glb"
OUT_BLEND = "/home/antigravity/SUMMONER/tools/blender/source/sentinel.blend"


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], emit: tuple[float, float, float, float] | None = None, emit_strength: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = 0.80
        bsdf.inputs["Specular IOR Level"].default_value = 0.20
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
    smooth: bool = False,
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
    arm_obj.name = "SentinelRig"
    eb = arm_obj.data.edit_bones
    eb.remove(eb["Bone"])

    def bone(name: str, head, tail, parent_name: str | None = None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent_name:
            b.parent = eb[parent_name]
        return b

    bone("Root", (0, 0, 0), (0, 0, 0.3))
    bone("Hips", (0, 0, 0.85), (0, 0, 1.15), "Root")
    bone("Chest", (0, 0, 1.15), (0, 0, 1.92), "Hips")
    bone("Head", (0, 0, 1.96), (0, 0, 2.52), "Chest")
    bone("Arm.L", (0.78, 0, 1.82), (0.86, 0, 0.92), "Chest")
    bone("Arm.R", (-0.78, 0, 1.82), (-0.86, 0, 0.92), "Chest")
    bone("Weapon.R", (-0.86, 0, 0.92), (-0.86, -0.35, 0.92), "Arm.R")

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def build_meshes(arm: bpy.types.Object) -> None:
    m_armor = make_mat("Sentinel_Armor", (0.16, 0.14, 0.26, 1.0))
    m_trim = make_mat("Sentinel_Trim", (0.44, 0.22, 0.50, 1.0))
    m_core = make_mat("Sentinel_Core", (1.0, 0.24, 0.34, 1.0), (1.0, 0.22, 0.32, 1.0), 2.4)
    m_blade = make_mat("Sentinel_Blade", (0.28, 0.16, 0.34, 1.0), (0.95, 0.22, 0.35, 1.0), 0.55)

    # Floating armored waist & layered tasset plates.
    add_mesh_to_bone(arm, "Hips", "WaistCore", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.40, depth=0.38), (0, 0, 1.0), (0, 0, 0), (1.05, 0.85, 1.0), m_armor)
    for ang_deg in (0, 90, 180, 270):
        rad = math.radians(ang_deg)
        tx = math.sin(rad) * 0.44
        ty = -math.cos(rad) * 0.38
        add_mesh_to_bone(arm, "Hips", f"Tasset_{ang_deg}", lambda: bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.28, radius2=0.14, depth=0.66), (tx, ty, 0.62), (0, 0, ang_deg), (1.15, 0.50, 1.0), m_trim)

    # Broad angular torso & recessed glowing corruption Core.
    add_mesh_to_bone(arm, "Chest", "TorsoArmor", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.62, depth=0.92), (0, 0, 1.54), (0, 0, 22.5), (1.12, 0.78, 1.0), m_armor)
    add_mesh_to_bone(arm, "Chest", "ChestPlate", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (0, -0.34, 1.62), (10, 0, 0), (0.92, 0.26, 0.64), m_trim)
    add_mesh_to_bone(arm, "Chest", "Core", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=4, radius=0.24), (0, -0.49, 1.56), (0, 0, 0), (1.0, 0.65, 1.2), m_core, smooth=True)

    # Winged / spiked shoulder pauldrons.
    for side, sx, tilt in (("L", 0.78, -22), ("R", -0.78, 22)):
        add_mesh_to_bone(arm, "Chest", f"Pauldron_{side}", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (sx, 0, 1.88), (0, tilt, 0), (0.58, 0.68, 0.44), m_trim)
        add_mesh_to_bone(arm, "Chest", f"PauldronSpike_{side}", lambda: bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.16, radius2=0.02, depth=0.58), (sx * 1.18, 0, 2.18), (0, tilt * 1.6, 0), (1.0, 1.0, 1.0), m_armor)

    # Horned obsidian helmet + glowing crimson visor.
    add_mesh_to_bone(arm, "Head", "Helmet", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.33, depth=0.50), (0, -0.02, 2.26), (0, 0, 30), (1.05, 1.08, 1.0), m_armor)
    add_mesh_to_bone(arm, "Head", "Visor", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (0, -0.32, 2.28), (0, 0, 0), (0.42, 0.08, 0.09), m_core)
    for side, hx, hrot in (("L", 0.28, -28), ("R", -0.28, 28)):
        add_mesh_to_bone(arm, "Head", f"Horn_{side}", lambda: bpy.ops.mesh.primitive_cone_add(vertices=5, radius1=0.11, radius2=0.02, depth=0.74), (hx, -0.04, 2.66), (-14, hrot, 0), (1.0, 1.0, 1.0), m_trim)

    # Heavy floating gauntlets & left shield plate.
    for side, ax in (("L", 0.84), ("R", -0.84)):
        add_mesh_to_bone(arm, f"Arm.{side}", f"UpperArm_{side}", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.17, depth=0.52), (ax, 0, 1.50), (0, 0, 0), (1.0, 1.0, 1.0), m_armor)
        add_mesh_to_bone(arm, f"Arm.{side}", f"Gauntlet_{side}", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (ax, -0.04, 1.04), (0, 0, 0), (0.34, 0.36, 0.48), m_trim)

    add_mesh_to_bone(arm, "Arm.L", "SentinelShield", lambda: bpy.ops.mesh.primitive_cube_add(size=1.0), (1.04, -0.14, 1.15), (0, 0, 10), (0.14, 0.68, 1.15), m_armor)
    add_mesh_to_bone(arm, "Arm.L", "ShieldRune", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=3, radius=0.14), (1.13, -0.14, 1.15), (0, 0, 0), (0.45, 0.9, 1.3), m_core)

    # Massive runic Greatblade attached to Weapon.R pointing forward.
    add_mesh_to_bone(arm, "Weapon.R", "GreatHilt", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.06, depth=0.52), (-0.86, -0.14, 0.94), (68, 0, 0), (1.0, 1.0, 1.0), m_trim)
    add_mesh_to_bone(arm, "Weapon.R", "GreatBlade", lambda: bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.22, radius2=0.04, depth=1.65), (-0.86, -0.96, 1.24), (68, 0, 0), (0.45, 1.0, 1.0), m_blade)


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
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 1, action)
    strip.action_frame_start = 1
    strip.action_frame_end = length
    arm.animation_data.action = None


def build_animations(arm: bpy.types.Object) -> None:
    def pose_idle(a):
        for f, zoff, ch in ((1, 0.0, 0.0), (24, 0.09, 4.0), (48, 0.0, 0.0)):
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, zoff))
            key_bone(a, "Chest", f, (ch, 0, 0))
            key_bone(a, "Head", f, (-ch * 0.6, 0, 0))
            key_bone(a, "Arm.L", f, (6 + ch, 0, 8))
            key_bone(a, "Arm.R", f, (10 + ch, 0, -8))

    def pose_chase(a):
        for f, zoff, sway in ((1, 0.0, 8), (12, 0.12, -8), (24, 0.0, 8)):
            key_bone(a, "Hips", f, (0, 0, 0), (0, 0, zoff))
            key_bone(a, "Chest", f, (16, 0, sway))
            key_bone(a, "Head", f, (-10, 0, -sway * 0.6))
            key_bone(a, "Arm.L", f, (-14, 0, 12))
            key_bone(a, "Arm.R", f, (-26, 0, -14))

    def pose_telegraph(a):
        # Menacing overhead greatsword wind-up!
        for f, ch, arm_r in ((1, (8, 0, 0), (-15, 0, -12)), (14, (-16, 0, 10), (-125, 0, -18)), (26, (-20, 0, 12), (-138, 0, -16))):
            key_bone(a, "Chest", f, ch)
            key_bone(a, "Head", f, (12, 0, 0))
            key_bone(a, "Arm.R", f, arm_r)
            key_bone(a, "Arm.L", f, (-24, 0, 26))

    def pose_attack(a):
        # Heavy crushing cleave!
        for f, ch, arm_r in ((1, (-20, 0, 12), (-138, 0, -16)), (5, (28, 0, -14), (62, 0, -10)), (14, (22, 0, -10), (48, 0, -10)), (20, (0, 0, 0), (10, 0, -8))):
            key_bone(a, "Chest", f, ch)
            key_bone(a, "Arm.R", f, arm_r)
            key_bone(a, "Arm.L", f, (18 if f == 5 else 0, 0, 16))

    def pose_stagger(a):
        for f, ch, arm_r in ((1, (-18, 0, -8), (-42, 0, -28)), (10, (-22, 0, 6), (-32, 0, -22)), (18, (0, 0, 0), (10, 0, -8))):
            key_bone(a, "Chest", f, ch)
            key_bone(a, "Head", f, (-14 if f == 1 else 0, 0, 0))
            key_bone(a, "Arm.R", f, arm_r)

    def pose_death(a):
        for f, hip_rot, zoff in ((1, (0, 0, 0), 0.0), (14, (-45, 0, 0), -0.35), (28, (-88, 0, 0), -0.68)):
            key_bone(a, "Hips", f, hip_rot, (0, 0, zoff))
            key_bone(a, "Arm.R", f, (-24, 0, -35))
            key_bone(a, "Arm.L", f, (-20, 0, 30))

    make_action(arm, "Idle", 48, pose_idle)
    make_action(arm, "Chase", 24, pose_chase)
    make_action(arm, "Telegraph", 26, pose_telegraph)
    make_action(arm, "Attack", 20, pose_attack)
    make_action(arm, "Stagger", 18, pose_stagger)
    make_action(arm, "Death", 28, pose_death)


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
