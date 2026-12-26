# One-Armed Kraken

A single-player 2D roguelike about a slot machine and the six House Rules bolted to the wall next to it.
Every few dives you snap one of those rules in half, for good, and the whole machine plays differently.
Made in Godot 4.8 with GDScript. No real money, no paid spins.

**Play it: https://one-armed-kraken.vercel.app**

![Gameplay](docs/cover.jpg)

## The idea

Three decisions, each aimed at something reviews of slot roguelikes complain about.

**You play the spin, not just the shop.** After the reels land you can shove any of them up or down a notch.
The first shove is free. The next has a 15% chance to tilt the machine and lose the spin, then 35%, 60%, 85%.
Nothing is hidden: the needle shows the exact odds.

**Breaking a rule changes how you play, not just how much you score.** "Tilt and you lose the spin" becomes
"Tilt pays double", and suddenly you are shoving until it breaks on purpose. "Barnacles are worthless" becomes
"Barnacles are wild", and the junk on your reels is the build.

**The Kraken's eye is the score preview.** Showing the exact total turns the game into a calculator. Hiding it
sends people to a calculator. So the pupil opens wider the closer this spin is to clearing the dive. On the ink
boss, four symbols are covered and the eye still knows. Players who want the numbers can switch Preview on.

## A run

Nine dives over three depths. Every third dive the House adds a rule of its own: a tentacle grabs the middle reel,
four symbols get inked, or a rule you broke is nailed back up. Between dives you buy charms (they fire left to
right, so order matters) and crates that swap a symbol on all five reels.

Controls: drag the arm or press Space to spin. Drag a reel, scroll over it, or use the arrows or keys 1 to 5
(Shift for up) to shove. Space to score.

## How it is put together

| Folder | What is in it |
| --- | --- |
| `game/core/` | The rules, with no nodes: symbols, charms, House Rules, scoring, run state |
| `game/scenes/` | What you see: machine, reels, lever, tentacles, eye, rule board, shop, effects |
| `game/shaders/` | The water and the eye |
| `game/tools/` | Balance bot, input test, autopilot |
| `art_src/` | Blender (`bpy`) scripts that render every sprite |
| `audio_src/` | Python that synthesises the sound effects and writes the music |

`Scorer.score()` returns a total plus an ordered list of events. The game plays the events back as animation and
the bot only reads the total, so what you see and what gets balanced can't drift apart.

To add a charm: one line in `core/trinkets.gd`, one `match` arm in `core/scorer.gd`, one 216 px icon.

## Balance

    godot --headless -s tools/sim.gd -- 500          # careful player, shops at random
    godot --headless -s tools/sim.gd -- 800 casual   # only uses the free shove, misses half the good ones

Share of runs that clear each dive once they reach it (500 careful runs, 800 casual):

| Dive | Target | Careful bot | Casual bot |
| --- | --- | --- | --- |
| 1 | 130 | 100% | 90% |
| 2 | 350 | 100% | 81% |
| 3 | 800 | 96% | 64% |
| 4 | 2,000 | 98% | 80% |
| 5 | 4,200 | 98% | 85% |
| 6 | 8,000 | 90% | 63% |
| 7 | 15,000 | 95% | 67% |
| 8 | 28,000 | 97% | 76% |
| 9 | 45,000 | 80% | 57% |

Full wins: 63% careful, 6% casual. Jolly Roger and Ship's Bell go with the longest runs so far, Treasure Map and Cracked
Compass with the shortest, so those are the first numbers I would touch.

Known rough edges, in the order I would fix them:

- Dive 3 is the wall for casual players. The Grip takes away a tool on the same dive the target more than doubles.
- The careful bot often clears early dives in one spin. It never misses a line, people do, but the first depth may
  still be too soft once you know the game.
- Three bosses is too few. They always come in the same order, so a second run has fewer surprises.
- No save, no unlocks, and nothing yet for phones in portrait.

## Run it

Open `game/project.godot` in Godot 4.8 and press F5, or export with the included Web preset.

    godot --path game -- --test    # plays the opening with real mouse events and checks 17 things

Fonts: Bowlby One SC and Barlow Semi Condensed (SIL Open Font License). Music is played through the FluidR3
soundfont (MIT). Everything else was made for this project.
