# Spread set-up across frames

A small stadium at dusk. Press **G** and three hundred plush spectators in scarves and hats are seated in the stand while a plush mascot keeps three balls in the air on the pitch. The graph across the top is the lesson: every bar is the set-up work that one frame really took, read from the clock around the work. Nothing about it is scripted. Press 0 to 4 to switch the technique on one step at a time:

0. **All at once.** Every spectator is built in one frame. The bar for that frame runs off the top of the graph and its real size is printed beside it. On a player's screen that frame is a freeze. (A recording at a fixed frame rate keeps the picture smooth, which is why the graph is there.)
1. **Jobs.** The set-up is cut into small jobs, one per spectator, and put in a list (`SetupQueue.jobs`, an `Array[Callable]`). The list is drawn along the bottom of the graph. Nothing runs yet.
2. **The budget.** Each frame the queue runs jobs from the front and reads `Time.get_ticks_usec()` after each one. When `BUDGET_USEC` (four milliseconds) is spent it stops, and carries on next frame. The bars sit at the line.
3. **Nesting.** A big job can return an `Array` of smaller jobs and those go to the front of the list. Here one job is a whole row, and it returns its seats; a seat returns the steps that dress it (pose, hat, scarf).
4. **Cancel.** `SetupQueue.cancel()` empties the list. Press **N** halfway through a fill: from step 4 the list is cleared with the old match; before that, jobs that were waiting for the old match carry on seating its spectators in the new one.

Left out: merging repeated requests, threads and shader warm-up.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Everything the scene needs is in this folder: the stand is built in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| 0 to 4 | Pick the step: all at once, jobs in a list, the budget, nested jobs, cancel. |
| G | Seat the crowd the way the step says. |
| S | Seat one spectator now, to see what one costs. |
| N | Change the match: the stand empties and the colours change. |
| R | Start again with an empty stand and a clear graph. |

## Where to look

| What | Where |
| --- | --- |
| The lesson | [setup_queue.gd](setup_queue.gd): `BUDGET_USEC`, `_process()`, `cancel()`. Under thirty lines. |
| What the jobs are | [stand.gd](stand.gd): `seat()` seats one spectator and returns the jobs that finish dressing it, `row()` returns a row's seats, `spawn_all()` is the wrong version. [spectator.gd](spectator.gd) holds the steps. |
| The graph | [hud.gd](hud.gd): the bars are the `usec` that `SetupQueue.frame_done` reports. |

## How the rest is built

| Piece | Where to look |
| --- | --- |
| The scene | [main.gd](main.gd) is the root: the camera (`RIGS`, a set-up for a tall window and a wide one), the environment, the lights and the keys. |
| The crowd | One shared plush mesh and material; each spectator's colours, its pop-in and its sway are per-instance shader uniforms ([crowd_plush.gdshader](crowd_plush.gdshader), [crowd_pop.gdshaderinc](crowd_pop.gdshaderinc)), driven by a global `crowd_clock` the stand advances itself, never `TIME`, so a run repeats. Each scarf is knitted from a pattern the job bakes pixel by pixel. |
| The mascot | [mascot.gd](mascot.gd): a three-ball cascade on its own clock, which keeps going whatever the queue does. [plush_motion.gd](plush_motion.gd) poses its body. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The sounds are listed in [sounds/CREDITS.md](sounds/CREDITS.md).
