# Scaled physics bodies

A plush farmer in a straw hat pushes giant pumpkins down a wooden ramp toward a weighing scale at a county fair's giant-vegetable show, and a plush judge
with a clipboard hops out of the way. The first pumpkin was squashed flat with the scale tool: the `RigidBody3D` itself carries the scale `(1.5, 0.5, 1.5)`
and its shape is a `SphereShape3D`. It looks flat, but it hovers above the boards and rolls like a ball. Press **O** to draw the collider and you see why.

Jolt Physics cannot scale some shapes unevenly (a sphere, a capsule, a cylinder), so it forces an uneven scale to an even one, the average of the three
axes, and the engine logs this once for each body:

```
ERROR: Failed to correctly scale body '...'. A scale of (1.500000, 0.500000, 1.500000) is not supported by Jolt Physics for this shape/body. The scale will instead be treated as (1.166667, 1.166667, 1.166667).
```

The collider becomes a ball of radius 0.5 x 1.1667, the picture stays flat, and the two no longer agree. The fix is three steps, each added on top of the
ones before, and one more for a part that breaks off:

1. **Leave the `RigidBody3D` at scale one.** Always. Nothing in the body's own transform is a scale.
2. **Put the mesh inside it and scale that.** The `MeshInstance3D` child carries `PUMPKIN_SCALE`, so the picture is as squashed as you like.
3. **Size the collision shape with its own numbers**: `SphereShape3D.radius`, `BoxShape3D.size`, or a `ConvexPolygonShape3D` built from the scaled points (the
   default here, with the box one key away).
4. **A slice that breaks off a scaled model** gets `Transform3D(part.global_basis.orthonormalized(), part.global_position)`: the part's position with a
   clean rotation, so no scale rides into the new body. The part's scale goes on the mesh inside the new body, and the slice's shape is sized from the
   scaled points as in step 3.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The project sets `physics/3d/physics_engine = "Jolt Physics"`. The first launch compiles
the shaders, so give it a moment. The fair is built in code and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space, or P | The farmer shoves the pumpkin down the ramp. |
| 0 to 4 | Pick a stage: the mistake, then each step on top of the ones before. |
| O | Show or hide the collider outline. |
| B | Size the squashed pumpkin's shape as a hull of the scaled points, or as a box. |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** and push to see the hover and the ball roll, press **O** to see the collider, then **R** and **1**, **2**, **3** and **4** and push each time. At
step 2 the picture is flat but the collider is still a ball, so it still hovers: the mesh is not the shape. At step 3 the outline hugs the pumpkin and it
rests on the boards. At step 4 the pumpkin hits the stop beam and a slice breaks off and tumbles away at its own size.

## The lesson

The constants are at the top of [pumpkin.gd](pumpkin.gd), which is the whole lesson.

| Step | Where to look |
| --- | --- |
| The mistake | `_build_model()`: stage 0 sets `scale = PUMPKIN_SCALE` on the body; `_build_collider()` gives it a `SphereShape3D` of radius `PUMPKIN_RADIUS`. |
| 1 Leave the body at scale one | `_build_model()`: from stage 1 the body's scale is never touched. |
| 2 Scale the mesh | `_build_model()`: from stage 2 `model.scale = PUMPKIN_SCALE`, and `model` holds the ten gores and the stem. |
| 3 Size the shape | `sized_shape()`: a `ConvexPolygonShape3D` from the model's points times `PUMPKIN_SCALE`, or with `Fit.BOX` a `BoxShape3D.size`. |
| 4 The slice | `cut_slice()`: `Transform3D(part.global_basis.orthonormalized(), part.global_position)`, `mesh.scale = part.global_basis.get_scale()`, and a velocity of `SLICE_IMPULSE` along the way out. |
| The constants | `PUMPKIN_SCALE`, `SLICE_IMPULSE`; `PUMPKIN_RADIUS`, `MASS` and the damping set how the pumpkin rolls. |

The collider outline is a scripted stand-in, [collider_outline.gd](collider_outline.gd), and the first time it appears it carries a small "collider" label so you know what it is. The engine's own outlines (`SceneTree.debug_collisions_hint`)
cannot be switched on while the game runs, and the ones it draws pass through the body's scale, so on a scaled body they would show a squashed outline that
is not the collider Jolt uses. This one draws the shape's own debug lines (`Shape3D.get_debug_mesh()`) as thin tubes. For a sphere on a scaled body it
stretches them to the radius times the average of the body's three scale axes. The outline is a sibling of the body, never a child, because a child of a
scaled body would be scaled with it.

Left out on purpose: the Godot Physics engine, box shapes on scaled bodies, and scaled `Area3D`s.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [pumpkin.gd](pumpkin.gd). The pumpkin's geometry (ten ribbed gores, skin and cut faces, and the points for its hull) is in [pumpkin_mesh.gd](pumpkin_mesh.gd). |
| The outline | [collider_outline.gd](collider_outline.gd). |
| The fair | [fair.gd](fair.gd): the pad, ramp and deck (static bodies, with a stop beam), the tent, bunting, rosettes and decoration pumpkins. [weigh_scale.gd](weigh_scale.gd) is the scale and its dial ([dial.gdshader](dial.gdshader)). |
| The scene | [main.gd](main.gd) is the root: the stages, the keys, the camera (a tall window and a wide one, both following the pumpkin), the sounds. |
| The plushes | [farmer.gd](farmer.gd) (a straw hat, a push) and [judge.gd](judge.gd) (a bowler hat, a clipboard, a hop out of the way); [plush.gd](plush.gd) and [plush_motion.gd](plush_motion.gd) pose them. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The font is Lilita One (SIL Open Font
Licence), in [fonts/](fonts/). The sounds are listed in [sounds/CREDITS.md](sounds/CREDITS.md).
