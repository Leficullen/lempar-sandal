# Visual refinement plan

Status: **awaiting feedback on drafts**, 24 December 2026. It covers everything
except the children, which are done for now. Draft art for phases 1 to 6 is in
`client/scripts/art/` and the `ground` and `prop` shaders, shown to the owner as
numbered previews. **The game does not use any of it yet**; each phase now means
revising the drafts from feedback, wiring them in and testing in the browser.

## Where we are

- **Sandals** are three boxes each.
- **Movement** is a flat spin. The stack snaps apart when hit, placed sandals pop
  into place, and there is no dust or landing effect. The thrown sandal also
  leaves about 0.09 s before the arm reaches its release pose.
- **Field and surroundings** are flat colours, 140 round patches, box houses,
  ball-shaped trees and a plain sky colour.
- **Speed:** the placeholder field alone is 357 nodes and 512 draw calls, more
  than 14 children (355). Browser frame rate has never been measured.

## Direction (recommended, open to change)

| Choice | Recommended | Alternative |
|---|---|---|
| Time of day | Golden late afternoon, as in the reference pictures, keeping red and blue easy to tell apart | Bright midday, as now |
| Place | Kampung dirt field with a bamboo grove behind it; keep the warung, bunting and flag; add a bamboo goal and a bicycle as background | A bamboo field with no houses |
| Sound | Last, as its own phase | Earlier, with sandal movement |

The elevated camera barely sees the sky, so the late-afternoon mood has to come
from light and colour, not from a painted sunset.

## Rules for every phase

- Client only. `server/game` is not changed. Obstacles keep their positions and
  collision sizes (tree 0.8 m, bench 0.7 m, drum 0.5 m).
- Assets are our own, built by script, with no brand names. Anything third-party
  is asked about first and recorded in [assets](assets.md).
- Sandals, players and chalk lines must stay readable at the default zoom in 7v7.
- Targets: scenery at most 150 draw calls, and at most 3 MB more to download.
- Each phase ends with before and after pictures from the game for approval, and
  has its own commits.

## Phases

Size: S is small, M is medium.

### 0. Measuring (S)

- An F3 overlay showing frame rate and draw calls, so real numbers can be read
  from the owner's browser.
- "Before" pictures: 3v3 and 7v7, default zoom and zoomed in.

### 1. Sandal models (S)

- A real flip-flop (*sandal jepit*): shaped sole in two foam layers, V strap,
  toe post, worn edges. Yellow for throwing, three colours for the stack.
- `scripts/art/props.gd` builds the meshes in code at start-up (no model files
  to download), replacing `Shapes.sandal`.
- **Done when** it reads as a sandal at default zoom, sits properly in the hand
  and the stack looks stable.

### 2. Sandal movement and impact (M)

Move sandal and stack drawing out of `main.gd`, using `scripts/art/sandal_fx.gd`.

| Moment | What changes |
|---|---|
| Release | Stays in the hand until the arm releases, then catches up with the real path |
| Throw | Tumbles end over end with a wobble; short trail when fast |
| Pass | Floats and turns gently, so it looks different from a throw |
| Flight | Shadow ring on the ground to judge height and position |
| Landing | Skids flat, kicks up dust, settles |
| Knockdown | The three sandals fly out, spin, bounce and settle |
| Rebuild | The sandal rises into place with the progress bar, and drops if interrupted |
| Hit | Dust, a slight camera shake, a larger "PLAK!" |

This changes only what is drawn. The simulation still decides hits.

**Done when** a recording shows throw, miss, knockdown, pass, hit and rebuild.

### 3. Ground and light (M)

- Packed earth with uneven colour and worn paths, pebbles merged into one mesh,
  grass tufts at the edges, hand-drawn chalk lines.
- Warm low light and a hazy horizon. Retune the cartoon shader so the children
  do not turn orange.

### 4. Plants (M)

- A mango tree for the tree obstacle, a bamboo grove, banana plants and grass,
  repeated cheaply with `MultiMesh`, swaying slightly.

### 5. Buildings and props (M)

- Houses with tiled roofs, the warung and its goods, fence, bunting, a waving
  flag, bamboo bench, oil drum, bamboo goal with net, bicycle.
- Static pieces merged to meet the draw-call target.

### 6. Screen and markers (M)

- One style for the menu, match display and results, in Indonesian.
- Comic-style shouts, a clearer aim guide and "KAMU" marker.

### 7. Sound (S, optional)

- Sandal slap, stack clatter, footsteps, cheers, afternoon ambience. Made by
  script, or CC0 files if approved.

## Not in this plan

Character changes, online rooms, the Go game server and home server deployment.
Online play remains the largest unbuilt part of the game.
