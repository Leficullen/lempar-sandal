# Testing

## Automated

```sh
cd server && go test ./...
```

The tests cover the rules, the rooms (including leaving, rejoining and hidden
tabs) and the WebSocket server with real connections. `go run ./cmd/loadtest`
fills a running server with players; see [capacity](deployment.md#capacity).

## Manual check

1. Start a 3v3 solo match. Aim at the stack and click: it should fall.
2. Walk into the circle and hold E until the progress bar places a sandal.
3. In round 2, hold E on the loose sandal, then click toward an attacker.
4. Press Esc or the pause button; open the help panel and return to the menu.

## Verification so far

- `go test`: rules, edge cases, and 60 bot-only matches that finish and replay
  identically.
- Built-in browser of the Claude desktop app: menu, a 3v3 match with throwing,
  moving, rebuilding, being hit and picking up; a 7v7 match fast-forwarded to
  the results screen and rematch; 5v5 start; pause and help.
- After the art, screen and sound passes, in the same browser: menu, a 3v3
  throw, pause, help, mute (remembered after a reload), a 7v7 match
  fast-forwarded to the result and rematch, and a 5v5 start, with no console
  errors. About 120 frames a second in 3v3 and 7v7 on an Apple M5.
- Children: 3v3 and 7v7 matches loaded in the built-in browser, with waiting and
  throwing seen up close. Running, pickup, rebuilding, being knocked down and
  cheering were checked in Godot renders, not in a match with these models.
- Speed: in native Godot through ANGLE on an Apple M5, 14 animated children took
  roughly 7 to 19 ms a frame, varying between runs.
- After moving the throwing line to 10 m and adding obstacles, the dodge meter
  and the dust: `go test`, then in the same browser a throw from the new line
  that knocked the stack down, one dodge with a second press refused during the
  cooldown, and a 7v7 chase at about 120 frames a second.
- Online, with two tabs of the built-in browser on one computer: create, join by
  link, change team, 3v3 and 7v7 starts, names over teammates, a match to the
  result screen as host and as guest, back to the lobby, leaving, rejoining after
  a reload, a server restart, and a tab left hidden for a whole match. Also
  through a proxy adding about 120 ms of round trip and 1% stalls: a 7v7 used
  about 5 to 9 KB a second per player.
- **Not checked online:** two devices, two real people, a real network, or how
  moving and dodging feel with delay (the dodge is the most sensitive).
- The load test on an Apple M5 over `localhost`: 5 rooms of 7 vs 7 kept full
  speed.
- The Docker image, built for `linux/amd64` and run under emulation on the same
  Mac: healthy, and solo play and an online room worked in a browser.
- Intro, rebuild prompt, pause button and touch controls, in the same browser:
  solo and a room on one computer, with touch events made by script (including
  two fingers at once), a phone-sized screen upright and sideways, the lesson's
  first step and the help pages.
- New sounds and music, in the same browser with a meter on the audio output:
  which sounds start and how loud, left and right placement, the music changing
  between menu, match, last seconds and result, and the pause screen's levels.
  Ticking was tried with its start moved early in a throwaway build.
- Graphics levels, in the same browser: the menu and pause buttons, the choice kept
  after a reload, a phone-sized screen, the cap on a large one, and *Otomatis*
  stepping down twice when frames were slowed by script. In one 3 vs 3 view
  *Ringan* made 272 draw calls against 405, with about a third fewer triangles.
  Not tried on a slow machine or in an online room.
- Aim help: a headless script checked the cursor and assist functions, and in the
  same browser, with the match state faked into a chase, the angle sent was checked
  for a cursor on an enemy's head, a running enemy, a throw, a pass and open
  ground. Not tried with touch controls or online. In a simulation of the hit
  rules (sideways throws from 3 to 7 m, no dodging) hits went from 21% with the
  cursor on the body to about 62%.
- School yard and uniforms. In Godot renders: both maps at 3, 5 and 7 a side,
  the kampung's ground unchanged pixel for pixel, and all 29 movements on girls
  in skirts, three moments of each, with no leg seen through a skirt. In the same
  browser: choosing the map, the choice kept after a reload, a 3 vs 3 solo match,
  the winners' scene (match fast-forwarded), *Ringan*, a 740 x 360 touch screen,
  and a room with two tabs where the guest followed the host's choice and both
  started in the yard. With 14 children the uniforms took 486 draw calls against
  426, and the empty yard 129 to 147 against the kampung's 123 to 131. Not tried:
  a real phone, a slow machine, or a 5 or 7 a side match at school in the browser.
- Long sleeves for the jilbab: in Godot renders, close up from the front, side
  and back and in all 29 movements, with no arm seen through a sleeve. The draw
  calls stayed at 486 for 14 children, as the sleeves are part of the shirt's
  mesh.
- Stulo Pacil. In Godot renders of one start-of-round view, 3 vs 3, with six
  players: 450 draw calls against the kampung's 384 and the school yard's 410,
  and 459,000 triangles against 316,000 and 306,000; 7 vs 7 field size the same
  way, 422 and 506,000. Without the onlookers (*Ringan*) 420 and 336,000. In the
  same browser: choosing the map, the choice kept after a reload, a 3 vs 3 solo
  match with a knock-out, the winners' scene (match fast-forwarded), the room
  lobby, a guest getting the host's map, and at 740 x 360 touch the menu and a
  match on *Ringan*. The browser pane stopped drawing during the two-tab 7 vs 7
  match, so an online match on this map was not seen. Not tried: a real phone, a
  slow machine, or how long the onlookers take to pose in a browser (under 0.2 s
  natively).
- *Sedang*, *Mantap* and the graphics board. In Godot renders: all four maps on
  *Mantap*, two field sizes, and nothing of it left after going back to *Bagus*. In
  the built-in browser: choosing by picture from the menu and the pause screen, the
  match waiting meanwhile, a choice saved by the old version still kept, matches on
  Kampung and Nelayan, and a 740 x 360 touch screen. By script: *Otomatis* goes from
  *Bagus* to *Ringan* when slow and stays at *Bagus* when not. Speed of a 3 vs 3 match
  in headless Chrome on an M5 Mac with no frame limit, 1280 x 720 at two dots to a
  point: *Ringan* 174 frames a second, *Sedang* 125, *Bagus* 103, *Mantap* 78; at one
  dot to a point *Bagus* 221 and *Mantap* 121. Not tried: an ordinary laptop, a real
  phone, or *Mantap* in an online room.
- The joined children, their simpler shadows and the 60 frame limit on phones.
  The same 14 children and poses, before and after, on all four maps: the pictures
  differ in single dots along the edges and about a dot at the edge of the shadows.
  Also compared: the seven faces, the lounge's onlookers, *Ringan* and *Mantap*,
  and a clean import. Kampung matches in headless Chrome on an M5 Mac, *Bagus*,
  1280 x 720 at one dot to a point, the processor slowed 6 times, old and new
  alternating: 3 vs 3 went from 394 draw calls to 298 and from 97 frames a second to
  108-110; 7 vs 7 from 594 to 376 and from 62-76 to 78. At full speed the
  graphics chip is the limit and nothing changed (3 vs 3 at two dots to a point: 224
  and 227). An emulated phone ran at 412 before and holds 60 now. The first
  download grew by about 2.3 MB compressed, to 21.5 MB. Not tried: a real phone or
  an ordinary laptop.
- Played on an iPhone 13 Pro Max by the author, 5 vs 5: slow at first on *Otomatis*,
  fine on *Sedang*, and hot. Since then phones start on *Sedang*, step down sooner and
  draw words at two dots to a point instead of three. Checked in headless Chrome at
  that phone's size with touch, and by script for when *Otomatis* steps down; not yet
  on the phone again.
- The ground painted once. Pictures against the old ground on Kampung, Sekolah and
  Nelayan at *Bagus*, *Sedang* and *Ringan*: the same colours, pebbles and brick gaps
  very slightly softer close up. On an M5 Mac, with enough dots that the graphics chip
  is the limit, a frame went from 6.2 ms to 3.7. Painting it held up headless Chrome by
  about 0.05 s at the start of a match. Also by script: changing map and level
  quickly. Not timed on a phone.
- Own child, rivals' levels, MVPs and numbers, the two maps' rules, the queue, phrases,
  names of both teams, movable buttons and the training field. `go test`, also with the
  race detector for the rooms; of matches between bots, *Santai* wins the fewest and
  *Jago* the most. In headless Chrome on an M5 Mac: every menu board; whole solo
  matches on Nelayan (3 vs 3) and Sekolah (7 vs 7), fast-forwarded; a match from the
  queue with two pages, one an emulated phone, and four scripted players, to its end
  and into the next search; not pressing *Siap*; the server stopping during a search; a
  private room with two scripted friends, one leaving, and a reload; the lesson's
  first two steps. On the emulated phone, buttons moved, resized and kept after a
  reload, then four throws with the moved button, all counted. The sea on *Mantap* and
  *Ringan* at 60 frames a second. Not tried: a real phone, six real people, waves over
  a slow connection, or how the levels feel to a person.
- **Not checked:** a phone since then, a phone simulator, game feel, how the sounds
  sound in play (nothing here can listen), slower computers, Chrome, Edge, Firefox or Safari, passing and dodging
  through the UI, or a throw by a defending human.

The first load downloads about 48 MB before compression.

Since these checks, the game has also been played online with friends, whose
feedback led to the auto pickup, the tutorial and the connection fixes.
- The new beach house, rocks, bushes, palms, classrooms and sandals, and choosing a
  sandal. In headless Chrome on an M5 Mac, *Bagus*, 1280 x 720, 3 vs 3, before and
  after: Kampung 298 and 300 draw calls, 450,000 and 453,000 triangles; Sekolah 334
  and 318, 466,000 and 510,000; Nelayan 285 and 285, 204,000 and 262,000; 60 frames a
  second throughout. The eight sandals beside a stack sandal on the ground of those
  three maps, from the match camera: a brown one could hardly be seen on Kampung, so
  it became purple. By script: choosing with the mouse and by touch at 844 x 390, the
  choice kept after a reload, thrown in a solo match, and another player's sandal seen
  in a private room. Not tried: a real phone.
- The children's new bodies and loose clothes. Rendered in the game's own look: every
  map's outfits and all 29 movements, each at one or a few moments, until no skin came
  through the clothes. In headless Chrome on an M5 Mac, *Bagus*, 1280 x 720, 3 vs 3,
  before and after: Kampung 300 and 302 draw calls, 453,000 and 494,000 triangles;
  Sekolah 318, 510,000 and 549,000; Nelayan 285, 262,000 and 305,000; 60 frames a second
  throughout. A child went from 18,400 to 22,300 vertices,
  and the game's files grew by 0.8 MB. Choosing a child with the mouse and by touch, and
  a solo throw, without errors. A child in a skirt shows bare knees when sitting,
  as before. Not tried: a real phone, or 14 children at once.
- The warm-up at start (`?fps=1`, headless Chrome on an M5 Mac, 1280 x 720, *Bagus*,
  3 vs 3, one run each). Slowest frame at the start of the first match, before and
  after: Kampung 140 and 120 ms, Sekolah 141 and 128, Nelayan 97 and 83; the two
  hitches after it, 25-42 ms before, became one of 34-58 ms and then 18 ms. A second match on the same page still
  had a 92 ms frame, so that one comes from building the match, not from shaders.
  The menu came 1.0 to 1.6 s later. Not tried: a phone or iPad, where the gain may
  be larger or smaller.
