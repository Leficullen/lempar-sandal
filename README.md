# Lempar Sandal

A browser game based on the Indonesian childhood game, built with Godot 4.8 and
Go. **Status: early playable slice. Solo against bots only.**

## Requirements

- Godot 4.8 (`brew install --cask godot`) with its web export templates
- Go 1.24 or newer
- A desktop browser with WebGL 2; Chrome, Edge or Firefox are recommended
- Keyboard and mouse

## Build and run

```sh
./scripts/build-web.sh
cd server && go run ./cmd/webserve
```

Open http://127.0.0.1:8060. Running the project natively from the Godot editor
shows the menu only, because solo play runs the Go rules as WebAssembly.

## Controls

| Input | Action |
|---|---|
| WASD / arrows | Move |
| Mouse | Aim |
| Hold left click, release | Throw |
| Right click / Q | Pass to a teammate |
| Hold E | Pick up the sandal (defender) or rebuild (attacker) |
| Space | Dodge |
| Esc | Pause |

## Tests

```sh
cd server && go test ./...
```

## Manual check

1. Start a 3v3 solo match. Aim at the stack and click: it should fall.
2. Walk into the circle and hold E until the progress bar places a sandal.
3. In round 2, hold E on the loose sandal, then click toward an attacker.
4. Press Esc to pause; open the help panel and return to the menu.

## Verification so far

- `go test`: rules, edge cases, and 60 bot-only matches that finish and replay
  identically.
- Built-in browser of the Claude desktop app: menu, a 3v3 match with throwing,
  moving, rebuilding, being hit and picking up; a 7v7 match fast-forwarded to
  the results screen and rematch; 5v5 start; pause and help.
- **Not checked:** frame rate and game feel (the test window was throttled to
  about 1 frame per second), Chrome, Edge, Firefox or Safari, and passing and
  dodging through the UI, or a throw by a defending human.

The first load downloads about 37 MB before compression.

## Layout

- `server/game`: rules, physics, bots; tuning values in `config.go`
- `client`: Godot project
- `docs`: [rules](docs/rules.md), [architecture](docs/architecture.md)

## Not built yet

- Online rooms, lobby and Go game server
- Home server deployment (HTTPS, `wss://`)
- Sound, difficulty settings, gamepad and touch controls
- Final art: characters and scenery are placeholders made from simple shapes
