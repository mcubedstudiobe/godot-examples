# Stomp squash

A plush hops along an autumn forest floor, seen side-on in low gold light, and small plush enemies in pinecone helmets waddle
back and forth on giant fallen leaves. A plain stomp does what every stomp does: the enemy is gone. Five steps turn it into a
moment:

1. **A real stomp.** It only counts when the player is moving down and touches the enemy's top edge. Anything else hurts the player.
2. **A squash.** The enemy's `Visual` is scaled wide and short at once, then an elastic tween lets it wobble onto its flat shape. After a beat it pops back up, indignant.
3. **A hold.** For a few frames the game is held, so the eye catches the squish.
4. **A bounce.** After the hold the player is thrown upward, and higher if jump is held.
5. **A chain.** Every stomp before the player touches the ground scores more and plays a note one step higher. The ground ends the chain.

Every stomp is worth the same at every stage. Only how it looks, sounds and feels changes.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
Everything the scene needs is in this folder: the forest is built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| A and D, or the arrows | Walk. |
| Space, W or Up | Jump. Hold it through a stomp for the higher bounce. |
| 0 to 5 | Pick a stage and set the course out again (top-row digits). |
| Tab | Move to the next starting spot: the first leaf, the open floor, the chain. |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** and land on the enemy on the first leaf to see the plain version, then add **1**, **2**, **3**, **4** and **5** one at a time.

## The six stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | Any touch makes the enemy vanish. No squash, no sound, no bounce. |
| 1 | A touch counts as a stomp only when the player's `velocity.y` was below zero and the contact normal points up (`STOMP_NORMAL_MIN`). Any other touch hurts: a knock back, a flinch and a flash. |
| 2 | The enemy's `Visual` goes to `SQUASH_DEEP` at once and wobbles onto `SQUASH_REST` over `WOBBLE_SECONDS`. It stays flat for `FLAT_SECONDS` and pops back up. A squish plays. |
| 3 | The game is held for `HIT_STOP_FRAMES` frames at `HIT_STOP_SCALE`. |
| 4 | When the hold ends the player is thrown up at `BOUNCE_SPEED`, or at `BOUNCE_HELD_SPEED` while jump is held. |
| 5 | The score doubles with every stomp in the chain (`SCORE_BASE`), and the note steps up the major scale (`NOTE_SEMITONES`). Touching the ground resets the chain. |

The plush never dances. A side touch gives a flinch, a small knock back and a flash that stays readable.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [stomp.gd](stomp.gd) is the whole lesson. `touched()` takes every contact with the speed the player was falling at and the contact normal; `_stomp()`, `squash()`, `hold()` and `release_bounce()` are the steps. Every number is a `const` at the top, and the randomness is seeded. |
| Taking the fall speed first | In [hero.gd](hero.gd), `velocity.y` is read **before** `move_and_slide()`, because the slide stops the plush and the speed it was falling at is gone afterwards. |
| The squash | Only the enemy's `Visual` node is scaled. The collision shape is never touched: its layer is switched off for the squash, so the plush drops through the flat enemy onto the leaf. |
| The hold | `Engine.time_scale` drops for `HIT_STOP_FRAMES` frames, counted in `Stomp._process`, so a paused tree waits for it and never skips it. It is put back to 1.0 when the hold ends, on every reset and when the scene is left. |
| Real time | [real_time.gd](real_time.gd) divides a frame's delta by the scale the frame began with. The haze, the drifting leaves and the score counter keep their own time, so they do not stop in the hold. Shaders read `ambient_clock`, a global set from that time (`TIME` would be held with the game). |
| The notes | One `AudioStreamPlayer` per step, each with a fixed `pitch_scale` of `2^(semitones/12)`. |
| The enemies | [foe.gd](foe.gd): a plush in a pinecone helmet that waddles back and forth and faces the camera. A squashed enemy has its helmet knocked back so its face still reads. |
| The forest | [scenery.gd](scenery.gd) builds the floor, the leaves ([leaf_mesh.gd](leaf_mesh.gd)), the log, the trunks, the acorns and mushrooms, the haze, the light shafts and the drifting leaves, with a warm key light, an amber rim and a soft fill. [course.gd](course.gd) holds where everything stands. |
| The camera | [forest.gd](forest.gd): a side camera that follows the plush with a little lead and follows its height only when the head would leave the frame (a dead zone), with depth of field on the far trunks. It picks a wide set-up for a landscape window and a tall one for a portrait window. |
| The interface | [hud.gd](hud.gd) draws the score and the popup numbers on a 480 by 270 canvas, scaled up. |
