# Motion

How things in the shell move, and why. The values live in `Motion.qml`; this
says which one to use when. Ask "what is this motion for?", then pick the value
named for that, never a number.

## Principles

1. **Motion explains a change.** Something grew because there is more to show,
   a color changed because the pointer is on it. If a motion doesn't explain a
   change, it doesn't belong.
2. **Nothing moves on its own.** No idle loops, pulses or breathing. The shell
   is on screen all day; constant motion pulls the eye for no reason. The one
   exception is work you asked for and are waiting on (`Motion.working`): it moves
   while the work runs and stops with it.
3. **Size and place spring; everything else eases.** Springs carry momentum and
   can be interrupted mid-flight without a jump, which matters for shapes the
   pointer drives. Fades and colors don't need momentum, so they ease.
4. **Fast in, a touch slower out.** Growing uses a stiffer spring than shrinking:
   what you asked for arrives quickly, what you dismissed leaves without fuss.
5. **Content waits for its container.** A card's content shows in step with the
   island growing to fit it, starting once the island is `Motion.revealFrom` (75%)
   of the way there, so text never squeezes or reflows while the shape springs.
   Each card is a `Card`: one 0–1 `progress` drives its opacity, visibility and
   input, rising with the island's growth and fading out when the card leaves.
6. **Data doesn't bounce.** Bars showing a real value (volume, playback) follow
   it smoothly and settle exactly; they don't overshoot past the true value.
7. **Few values, used everywhere.** Every animation uses one of the values below,
   so the whole shell has one feel. A new kind of motion means a new named value
   here first, not a one-off number in a component.

## Which value

| The motion is…                                   | Use                                  | Value |
|--------------------------------------------------|--------------------------------------|-------|
| a hover or press color, a knob growing on hover  | `Behavior on color { Feedback {} }`  | 120ms, ease out |
| content appearing or leaving inside a shape      | `Behavior on opacity { Fade {} }`    | 160ms, ease out |
| the island growing                               | `Spring { preset: Motion.grow }`     | spring 4, damping 0.36 |
| the island shrinking                             | `Spring { preset: Motion.shrink }`   | spring 3, damping 0.36 |
| an indicator sliding to a new place (workspaces) | `Spring { preset: Motion.slide }`    | spring 4, damping 0.4 |
| a bar following a 0–1 value                      | `Spring { preset: Motion.track }`    | spring 5, damping 0.5 |
| something new arriving (the island's squeeze)    | `Motion.bumpIn`, `bumpOut`           | 110ms in, 420ms out with overshoot |
| content the island grows to hold                 | a `Card` with its `body`             | shows from 75% of the growth; leaves with `Fade` |
| the island opening a tool asked for with a key   | a `Stage` with `quick: true` (`Motion.summon`, `summonRevealFrom`, `summonFade`) | spring 8, damping 0.55; shows from 35%, 90ms fade |

Something you summoned with a key is what you're waiting for, so it opens faster
and shows sooner than things that appear on hover; closing stays the usual shrink.

Spring `epsilon` is in the animated property's units: the pixel presets settle
within a fraction of a pixel, `track` within half a percent.

## How long things stay

| What                                    | Value                       |
|-----------------------------------------|-----------------------------|
| inline volume after a change            | `Motion.volumeShown` 1.6s   |
| a notification                          | `Motion.noteShown` 5s       |
| a screenshot offering edit and save     | `Motion.shotShown` 7s       |
| a critical notification                 | `Motion.criticalNoteShown` 10s |
| pointer outside the open dashboard before it closes | `Motion.leaveGrace` 250ms |
| a drastic action waiting for its second click | `Motion.confirmWindow` 3s |
| quiet period at startup (no flashes)    | `Motion.startupQuiet` 2s    |

## Checking

`test/run --grep @motion` samples each card's `progress` while the dashboard opens
and closes: it must only rise, reach 1, and no other card may come in.
`test/motion-lint.sh` fails if a component sets a duration or spring with a bare
number instead of a `Motion` value.
