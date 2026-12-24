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

`scripts/make_character.py` generates one rigged, animated child in Blender, used
for the player's own character as a quality test. Other characters and the
scenery are built from primitive meshes in code and are **placeholders**. No
third-party assets are used.
