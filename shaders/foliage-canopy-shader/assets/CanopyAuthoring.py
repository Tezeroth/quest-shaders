# CanopyAuthoring.py — Quest Shaders library #42 (Foliage Canopy)
# Blender 3.6 LTS · run from the Scripting workspace.
#
# Automates the two authoring steps the Foliage Canopy shader depends on.
# The manual route (page guide, Part 2) is the reference; this script does
# exactly the same things, faster:
#
#   1. CLUSTER NORMALS — one proxy blob per canopy puff (spheres/ellipsoids
#      named CanopyProxy, CanopyProxy.001, ...), combined temporarily, then
#      a Data Transfer modifier copies their normals onto the canopy mesh
#      (Face Corner Data -> Custom Normals) and is applied. Runtime cost of
#      the result: zero — the normal attribute just holds different numbers.
#
#   2. VERTEX COLOURS — the shader's fixed packing, written into a colour
#      layer named "CanopyData" (make sure it is the ACTIVE colour layer
#      before exporting, and that your FBX export includes vertex colours):
#        R = branch sway weight   (height + outward blend — an
#            approximation of "0 at trunk base -> 1 at branch tips";
#            repaint by hand where a branch layout disagrees)
#        G = leaf flutter weight  (0 at the card's inner/stem end ->
#            1 at its far edge, per card island)
#        B = per-card random phase (constant across each card island,
#            deterministic — same input, same numbers)
#        A = interior AO (1.0 at the crown rim -> 0.65 at the centre,
#            per card island, from its distance to the crown centre)
#      A "card island" = a loose part (faces connected by edges). Model or
#      separate your cards as loose parts before running, or G and B will
#      treat a whole connected puff as one card.
#
# HOW TO RUN
#   1. Select the canopy mesh object (it becomes the active object).
#      Model your proxy blobs first; name them CanopyProxy*.
#   2. Open this file in the Scripting workspace and press Run Script.
#   3. Read the summary printed to the console, then check the result:
#      normals should point out of each puff like a ball's; vertex colours
#      should show red strongest at the crown's top/outside.
#   4. Export FBX with custom normals preserved. In Unity, select a canopy
#      mesh and confirm vertex colour A survived the import (guide Part 2,
#      Step 9) — if every A reads 1.0, the FBX path dropped colour alpha;
#      the shader still works, interior AO is simply flat until you use
#      the fallback packing described in the guide.
#
# This script changes the ACTIVE object's mesh in place (modifier applied,
# colour layer written). Work on a duplicate if you want the original.

import bpy
import bmesh
import random
from mathutils import Vector

PROXY_PREFIX = "CanopyProxy"
COLOR_LAYER_NAME = "CanopyData"
AO_CENTRE = 0.65  # interior AO at the crown centre (rim = 1.0)


def clamp01(x):
    return max(0.0, min(1.0, x))


def main():
    canopy = bpy.context.active_object
    if canopy is None or canopy.type != 'MESH':
        raise RuntimeError("Select the canopy mesh object first (it must be the active object).")

    proxies = [o for o in bpy.data.objects
               if o.type == 'MESH' and o.name.startswith(PROXY_PREFIX) and o is not canopy]
    if not proxies:
        raise RuntimeError("No proxy blobs found. Model one blob per puff and name them "
                           + PROXY_PREFIX + ", " + PROXY_PREFIX + ".001, ...")

    # ---- 1. Cluster normals via Data Transfer from the combined proxies ---
    # Join the proxies into one temporary object (a blob per puff in a
    # single mesh is fine: each card takes normals from its nearest blob).
    bpy.ops.object.select_all(action='DESELECT')
    for o in proxies:
        o.select_set(True)
    bpy.context.view_layer.objects.active = proxies[0]
    if len(proxies) > 1:
        bpy.ops.object.join()
    proxy = bpy.context.active_object
    proxy.name = "__CanopyProxyCombined"

    bpy.ops.object.select_all(action='DESELECT')
    canopy.select_set(True)
    bpy.context.view_layer.objects.active = canopy

    mod = canopy.modifiers.new(name="ClusterNormals", type='DATA_TRANSFER')
    mod.object = proxy
    mod.use_loop_data = True
    mod.data_types_loops = {'CUSTOM_NORMAL'}
    bpy.ops.object.modifier_apply(modifier=mod.name)

    bpy.data.objects.remove(proxy, do_unlink=True)
    print("Cluster normals transferred from %d proxy blob(s)." % len(proxies))

    # ---- 2. Vertex colours -------------------------------------------------
    mesh = canopy.data
    if COLOR_LAYER_NAME in mesh.vertex_colors:
        mesh.vertex_colors.remove(mesh.vertex_colors[COLOR_LAYER_NAME])
    layer = mesh.vertex_colors.new(name=COLOR_LAYER_NAME)
    mesh.vertex_colors.active = layer

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    # World-space bounds of the whole crown (canopy object at origin scale:
    # use local coordinates; keep the canopy object unscaled/unrotated at
    # export, or apply transforms first with Ctrl+A).
    verts = [v.co for v in bm.verts]
    minc = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    maxc = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    centre = (minc + maxc) * 0.5
    radius = max((v - centre).length for v in verts) or 1.0
    height_span = (maxc.z - minc.z) or 1.0  # Blender Z is up

    # Islands = loose parts (connected face sets).
    unseen = set(bm.faces)
    islands = []
    while unseen:
        seed_face = unseen.pop()
        island_faces = [seed_face]
        stack = [seed_face]
        island_verts = set(seed_face.verts)
        while stack:
            f = stack.pop()
            for e in f.edges:
                for nf in e.link_faces:
                    if nf in unseen:
                        unseen.discard(nf)
                        stack.append(nf)
                        island_faces.append(nf)
                        island_verts.update(nf.verts)
        islands.append((island_faces, island_verts))

    vert_rgba = {}
    rng = random.Random(1234)  # deterministic: same mesh, same phase values
    for island_faces, island_verts in islands:
        iverts = list(island_verts)
        centroid = sum((v.co for v in iverts), Vector((0, 0, 0))) / len(iverts)
        # A: interior AO from the island's depth inside the crown.
        depth = clamp01((centroid - centre).length / radius)
        ao = AO_CENTRE + (1.0 - AO_CENTRE) * depth
        # B: one random phase per card island.
        phase = rng.random()
        # G reference: the island vertex closest to the crown centre is the
        # stem end (cards attach pointing outward).
        inner = min(iverts, key=lambda v: (v.co - centre).length)
        maxd = max((v.co - inner.co).length for v in iverts) or 1.0
        for v in iverts:
            # R: branch sway weight — height + outward blend.
            h = clamp01((v.co.z - minc.z) / height_span)
            radial = clamp01((Vector((v.co.x, v.co.y, 0)) - Vector((centre.x, centre.y, 0))).length
                             / (radius or 1.0))
            r = clamp01(0.5 * h + 0.5 * radial)
            g = clamp01((v.co - inner.co).length / maxd)
            vert_rgba[v.index] = (r, g, phase, ao)

    loop_color = layer.data
    for loop in mesh.loops:
        rgba = vert_rgba.get(loop.vertex_index, (0.0, 0.0, 0.0, 1.0))
        loop_color[loop.index].color = rgba

    bm.free()
    print("Vertex colours written: %d card islands, layer '%s' "
          "(R sway, G flutter, B phase, A interior AO)." % (len(islands), COLOR_LAYER_NAME))
    print("Next: export FBX with custom normals + vertex colours, then run "
          "the import checks in the guide (Part 2).")


main()
