# Lempar Sandal

A browser game based on the Indonesian childhood game, built with Godot 4.8 and
Go. **Status: early playable slice. Solo against bots, and online rooms.
Deployed; not yet playtested with people.**

## Requirements

- Godot 4.8 (`brew install --cask godot`) with its web export templates
- Go 1.24 or newer
- ffmpeg, only to rebuild the sounds (see [assets](docs/assets.md))
- A browser with WebGL 2; on a computer Chrome, Edge or Firefox are recommended
- Keyboard and mouse, or a touch screen held sideways

## Build and run

```sh
./scripts/build-web.sh
```

```sh
cd server && go run ./cmd/server
```

Open http://127.0.0.1:8060. Running the project natively from the Godot editor
cannot play solo, because solo play runs the Go rules as WebAssembly. (Set
`LEMPAR_SERVER=ws://127.0.0.1:8060/ws` to try online play natively.)

## Playing together

Choose **Main Bareng**, create a room, and share the 5-letter code or the invite
link. The host picks 3, 5 or 7 a side and starts; bots fill the empty places and
take over for anyone who drops. To try it alone, open the link in a second tab.

Other devices need HTTPS: Godot's web build only runs on a secure address or on
`localhost`, so `http://192.168.x.x` will not work. For that, see
[deployment](docs/deployment.md).

The server's flags (`go run ./cmd/server -help`) set the address, the limits,
extra allowed origins and, behind a proxy, the header with the player's address.

## Learning to play

**Latihan** on the menu is a playable lesson: walk, throw, rebuild, dodge, pick
up, pass and hit, one at a time, each with its keys drawn. Nothing can be lost,
and any step can be skipped. A first visitor is offered it once, except when
they arrive by an invite link. The steps live in `server/game/lesson.go`; their
words in `client/scripts/lesson_screens.gd`.

## Controls

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Mouse | Aim |
| Hold left click, release | Throw |
| Right click / Q | Pass to a teammate |
| Hold E | Rebuild the stack (attacker). A defender picks up the sandal just by reaching it |
| Space, while moving | Dodge (recharges in 2.5 s; the corner card and your ring show it) |
| Esc, or the button at the top right | Pause (in a room: menu; the match goes on) |
| Mouse wheel | Zoom in on your child |
| M, or the speaker on the menu | All sound on or off (remembered) |
| F3 | Show frame rate and draw calls |

The pause screen sets music and effects separately: on, quiet or off. The music
picks up in a round's last 20 seconds, and the last 10 tick.

A new match opens with a short scene naming the teams and your role. A tap,
Space or Enter skips it when playing solo; a room waits for it together.

### On a phone

Hold it sideways. Buttons appear only when they can be used.

| Touch | Action |
|---|---|
| Left thumb | Move; while holding the sandal it also sets the direction |
| LEMPAR: hold, drag, release | Aim and throw; the further the drag, the harder |
| OPER | Pass to a teammate |
| SUSUN (hold) | Rebuild the stack |
| HINDAR | Dodge |

Adding `?touch=1` to the address shows these on a computer.

In a room, the badge at the top right shows ping, how much it wavers (±) and the
frame rate, and says whether the network, the device or the server is the trouble.

## Tests

```sh
cd server && go test ./...
```

They cover the rules, the rooms (including leaving, rejoining and hidden tabs)
and the WebSocket server with real connections. `go run ./cmd/loadtest` fills a
running server with players; see [capacity](docs/deployment.md#capacity).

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
- **Not checked:** a real phone or a phone simulator, game feel, how the sounds
  sound in play (nothing here can listen), slower computers, Chrome, Edge, Firefox or Safari, passing and dodging
  through the UI, or a throw by a defending human.

The first load downloads about 40 MB before compression.

## Characters

Every child is the same rigged body with cartoon shading
(`client/models/anak.glb`), with its own hair style, face, skin tone and shorts
chosen in `client/scripts/kid.gd`. The model is built by
`scripts/make_character.py`: CC0 MakeHuman body and outfit, Quaternius
animations, and our own head, hair and faces. Sources, licences and rebuild
steps are in [docs/assets.md](docs/assets.md).

## Layout

- `server/game`: rules, physics, bots; tuning values in `config.go`
- `server/room`: online rooms and lobby; `server/cmd/server`: the WebSocket and
  web server
- `client`: Godot project
- `docs`: [rules](docs/rules.md), [architecture](docs/architecture.md),
  [assets](docs/assets.md), [visual plan](docs/visual-plan.md),
  [multiplayer plan](docs/multiplayer-plan.md), [deployment](docs/deployment.md)

## Not built yet

- On the deployed server: capacity, and a match between two real devices
- Difficulty settings and gamepad controls
- Faces do not change expression
