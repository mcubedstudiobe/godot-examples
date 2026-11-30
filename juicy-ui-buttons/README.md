# Juicy UI buttons

A cosy space-station window with a slowly turning planet outside, and a plush in a little space helmet
behind a menu of three big buttons. Press F5. The buttons start out plain: click one and nothing moves and
nothing makes a sound. Press `1` to `5` and each key adds one more step to the one before, until the menu
feels good to touch with a mouse and with a gamepad.

The plush looks at the button you hover or focus, does a small happy hop when you press one, droops while
`QUIT` is lit and cheers back up when you leave it. The buttons do nothing else: the lesson is how they
respond.

| Key | What it does |
| --- | --- |
| `0` to `5` | Pick the stage, then reset. |
| `C` | Centre the pivot (stage 1 starts with it in the corner, which is the mistake step one fixes). |
| `G` | Graph the scale of the button you lit last, with a dashed line at the size it settles at, so you can see the overshoot. |
| `H` | Hide or show the guide text. |
| arrow keys, `Enter`, or a gamepad | Move the focus and press. In stage 5 the focus gets the same response as the mouse. |

## The stages

| Stage | What a button does |
| --- | --- |
| `0` | Plain: nothing moves and nothing sounds. |
| `1` | A plain grow on hover, with `pivot_offset` still in the top-left corner, so it grows out of that corner. Press `C` to put it in the middle. |
| `2` | `pivot_offset = size / 2`, kept up to date on `resized`, and the hover grow is a `Tween.TRANS_SPRING` tween, so it overshoots and wobbles into place. |
| `3` | A quick squash on press (`button_down`) and a bounce back on release (`button_up`). |
| `4` | A quiet tick on hover and a click on press, from `AudioStreamPlayer`s with a random `pitch_scale` drawn from a seeded generator. |
| `5` | `focus_entered` and `focus_exited` do what `mouse_entered` and `mouse_exited` do, so a gamepad (or the arrow keys) gets the same response. |

Each stage adds to the one before it.

## Where things are

- `juicy_button.gd`: the lesson. A `Button` that reads the step flags and reacts. Every knob is a named
  constant at the top.
- `juice.gd`: the step flags, and the stage presets behind the keys.
- `menu.gd`: the three buttons, their look (one `StyleBoxFlat` each, with an outline and a soft shadow), the
  layout (anchors and containers, tall on a phone and wide on a monitor) and the switch between mouse and
  gamepad. Each button sits in its own plain `Control` slot, because a container resets the scale of the
  children it arranges.
- `pointer.gd`: the cursor the game draws itself (the system cursor is hidden), a ring where a click lands
  and the gamepad tag.
- `astronaut.gd`: the plush, its helmet and its reactions.
- `station.gd`: the scene, the camera for each window shape and the keys.
- `scenery.gd` and the `.gdshader` files: the wall, the window, the planet and the stars.
- `plush/`: the Godot Plush character by Tibo (MIT, see `plush/license.md`).
- `sounds/`: CC0 recordings, credited in `sounds/CREDITS.md`.

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders,
so give it a moment.
