# Architecture

Target: desktop browsers, keyboard and mouse. Hosting: the owner's home server.

```
server/game        match rules, physics, bots (pure Go, deterministic)
server/cmd/wasm    exposes server/game to the web page for solo play
server/cmd/webserve  static file server for local testing
client             Godot 4.8 project (GDScript, Compatibility renderer)
```

## One set of rules

Solo play compiles `server/game` to WebAssembly and runs it in the page. Online
play (not built yet) will run the same package in the Go server, which will be
authoritative. The client only sends inputs and draws snapshots in both modes,
so rules cannot drift between offline and online.

Consequence: solo play needs a web build. Running the Godot project natively in
the editor shows the menu but cannot start a match.

## Planned online transport

WebSocket: supported by browsers and simple in Go. It runs over TCP, so packet
loss causes stalls that UDP would avoid. WebRTC data channels are the fallback
if playtests show that is a problem. Behind a reverse proxy, one domain serves
the static files over HTTPS and `wss://` to the game server.

## Art

`scripts/make_character.py` builds one animated child body in Blender, with
every hair style in the same file (see [assets](assets.md)). At spawn the client
keeps one hair style and tints the materials (`client/scripts/kid.gd`), so all
children share one skeleton and one set of animations. Faces are painted
textures laid over the skin colour. A two-tone shader and an outline pass
(`client/shaders`) draw them.

The sandals, plants, buildings and props are meshes built in code at start-up
(`client/scripts/art`), so they add nothing to the download. `field.gd` lays
them out from the match's field size and obstacles, merging what it can into few
meshes; the bamboo grove is drawn with `MultiMesh`. `sandal_view.gd` draws the
sandals from the simulation's state and events and never decides a hit. The
screens are built in code too (`hud.gd`, `art/ui_style.gd`). Sounds are WAV
files made by `scripts/make_sounds.py`; `sounds.gd` plays them.

A child has about 17,000 vertices. To keep draw calls down with 14 of them, the
sun uses two shadow layers, and the ground, lettering and ears cast no shadow.
Skinned animation was far slower under macOS's native OpenGL than under ANGLE, so
measure performance in a browser or with `--rendering-driver opengl3_angle`.
