# Stop the wheels one at a time

A cosy sweet shop. In the window sits a daily treat machine: a rounded wooden cabinet with a glass window over three drum wheels,
painted with a cupcake, a star and a gift box. A plush stands beside the machine, so the wheels are never hidden: it presses the
one big round button, leans in and watches. When the wheels land, the treat they spell out slides from the little hatch onto a
plate, and the plush lifts it up and cheers. Nothing is bet or won: it is a
free treat, and the reveal is all there is.

In the plain version all three wheels stop on the same frame and the treat appears at once. Three steps stretch that reveal into
something worth watching, and a fourth idea sits underneath them all:

1. **Offset the stops.** Each wheel gets its own stop time, a fraction of a second after the one beside it. The eye reads left to
   right, like a sentence.
2. **Land with a bump.** Each wheel eases a little past its symbol and settles back, because a dead stop looks fake.
3. **Tease the finish.** When the first two wheels match, the last wheel keeps spinning and slows gradually, under a tone that
   climbs. It only happens for a matching pair, so the wait always means something.
4. **Decide early.** The treat is picked on the frame the button is pressed, before any wheel moves. The wheels only act it out.
   The logic is always on, because every step above relies on it. Key 4 adds the proof you can see: a ticket above the window
   that names the treat ("PICKED: CUPCAKE") the moment the button goes down, before any wheel has moved. It pops away again as the first wheel stops.

The treat never changes with the steps. The same seed gives the same treat at every step; only the wait around it differs.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
Everything the scene needs is in this folder: the shop is built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space | Press the button. |
| 0 to 4 | Set the steps and put the shop back: 0 is the plain reveal, 1 adds the offset, 2 the bump, 3 the tease, 4 the early-pick ticket (top-row digits). |
| F1 to F8 | Pick which seeded press comes next. |
| R | Put everything back. |
| H | Show or hide the guide. |

Press once at step **0**, then at step **3** or **4** with the same F-key, to see one pick played both ways. F1 picks a cupcake with a
matching pair (so step 3 teases), and F2 picks a taster plate, which is a mixed set of wheels and gets no tease.

## The treats

The pick is one weighted draw from a small table: a cupcake, a star cookie, a gift or a taster plate. The first three spell out
as three matching wheels. The taster plate has no matching row, so its wheels land on three different symbols and the tease never
plays; the plush gets a small, happy surprise instead of a cheer. The treat is presented on a little cake plate at the hatch,
large enough to read at a glance, and the plush then holds it up beside the window.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [reel_stops.gd](reel_stops.gd) is the whole lesson and touches no node: `press()` makes the pick with one seeded `RandomNumberGenerator` and plans each wheel, `angle()` and `speed()` give a wheel's turn at a time since the spin began, and every number is a named `const`. |
| The flow | [shop.gd](shop.gd) runs the press as a tick-stepped state machine (no tweens, no timers), turns the wheels to what the plan says, plays the sounds, and runs the hatch and the cheer. |
| The machine | [machine.gd](machine.gd) builds the cabinet from rounded boxes; [drum.gd](drum.gd) and [drum.gdshader](drum.gdshader) paint the symbols from distance functions, so they stay crisp, and smear them along the turn while a wheel moves. |
| The treats | [treats.gd](treats.gd) builds the cupcake, the star cookie, the gift and the taster plate from lathes and rounded shapes. |
| The shop | [sweet_shop.gd](sweet_shop.gd) builds the room: floor, wall, window onto the street, awning, bunting, jars, cakes under glass and lamps. |
| The plush | [shopper.gd](shopper.gd) asks the plush for a pose and eases toward it; [plush_motion.gd](plush_motion.gd) turns the numbers into bones. |

## Why the wheels are planned, not rolled

Each wheel's stop is solved before it moves. A wheel has a stop time, a cruise speed and a symbol it must end on, and the plan
picks the whole number of turns whose speed is closest to the shop's spin speed, so every wheel lands exactly on its symbol at its
stop time. After that a wheel's angle is a function of time alone, which is why two runs with the same seed are frame for frame
identical, and why the tease can slow the last wheel smoothly all the way down to a stop with no jump at the end.

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md).
