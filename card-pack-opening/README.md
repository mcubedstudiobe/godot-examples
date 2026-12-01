# Card pack opening

A plush sits at a game-shop table at night, watching a pack of five original cards open. It leans closer as
rarer cards appear and, for the rarest, gasps. Five steps turn five cards that simply appear into a reveal:

1. **The pack shakes.** It wiggles harder and harder, and light seeps from its edges and seam.
2. **The rip.** The two halves tear apart along a jagged line in a burst of light.
3. **The deal.** The cards are dealt one at a time, face down, from the pack into an arc.
4. **Colour for rarity.** One colour per tier, used on the card's rim, its glow and its particles.
5. **The turn.** The reveal is sorted so the rarest card turns over last. A card turns by squashing its
   width to zero, swapping the face and growing back.

The same five cards, in the same places, come out at every stage. Only how they arrive changes.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so
give it a moment. Everything the scene needs is in this folder: the shop is built in code, and the sounds are
public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space | Open the pack, then turn the next card (once the cards are dealt). |
| 0 to 5 | Pick a stage and set the table again (top-row digits). |
| R | Set the table again at the current stage. |
| H | Show or hide the guide. |

Press **0** and Space to see the cards just appear. Then press **5** and Space, and watch the pack, then press
Space once per card.

## The six stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | Space makes the five cards appear at once, face up, with no pack and no motion. |
| 1 | The pack shakes before it opens. The shake and the light leaking from the pack both grow with how long it has shaken. |
| 2 | The pack rips into two halves that fly apart in a burst of light. |
| 3 | The cards are dealt face down into an arc, one after another. |
| 4 | Each tier has one colour, used on the rim, the glow and the sparks. Before this stage every card has the same plain rim. |
| 5 | The reveal is sorted by tier, so the rarest card turns over last, and the plush leans in further for each rarer card. Before this stage the cards turn in the order they were dealt. |

The plush never stands still and never dances. It breathes, blinks, and settles its weight. It starts bored,
leans a little further forward for each rarer tier and, for the rarest, opens its eyes and mouth wide and pulls
its knees up in a hug.

## How it is built

| Piece | Where to look |
| --- | --- |
| The flow | [shop.gd](shop.gd) runs the table: the stages, the deal, the turns, the burst and the glows. Every number it uses is a `const` at the top of the file. |
| The pack | [pack.gd](pack.gd) and [pack.gdshader](pack.gdshader). The shake amplitude and the leak both follow the time spent shaking, raised to a power. The two halves share one mesh; the shader keeps one side of a jagged tear line in each, so they are cut apart where they tear. |
| The cards | [card.gd](card.gd) and [card.gdshader](card.gdshader). The faces are drawn in the shader from shapes, so there are no image files. `flip()` is the whole turn: `scale:x` to zero, a callback that swaps the face, one physics tick held at zero, then `scale:x` back to one. |
| Tier and colour | [tiers.gd](tiers.gd) holds the names, one colour per tier, the glow, the sparks and how far the plush leans for each. |
| The deal order | The five tiers are shuffled with a fixed seed (`SEED` in `shop.gd`), so the same hand comes out every run. From stage 5 the turn order is sorted by tier. |
| The watcher | [watcher.gd](watcher.gd) reacts to each reveal. [plush_motion.gd](plush_motion.gd) is a `SkeletonModifier3D` that sits the plush, leans it and draws the knees up and the hands to them. The open mouth is a small dark oval that rides on the head bone. |
| The set | [scenery.gd](scenery.gd) and [props.gd](props.gd) build the table, lamp, dice, mug, shelves, window and fairy lights in code. [sparks.gd](sparks.gd) is the burst of particles, with a fixed seed. |

## Credits

The plush is the Godot Plush Character by Tibo (MIT), see [plush/license.md](plush/license.md). The sounds are
listed in [sounds/CREDITS.md](sounds/CREDITS.md).
