# Architecture

Target: desktop browsers, keyboard and mouse. Hosting: the owner's home server.

```
server/game        match rules, physics, bots (pure Go, deterministic)
server/room        online rooms, lobby and the queue for strangers
server/cmd/server  web files, /ws and /healthz; one goroutine per room
server/cmd/wasm    exposes server/game to the web page for solo play
server/cmd/webserve  static file server for solo testing only
client             Godot 4.8 project (GDScript, Compatibility renderer)
```

## One set of rules

Solo play compiles `server/game` to WebAssembly and runs it in the page. Online
play runs the same package in the Go server, which is authoritative. The client
only sends inputs and draws snapshots in both modes, so rules cannot drift
between offline and online. `client/scripts/net` holds the two sources of a
match: `local_session.gd` and `online_session.gd`.

Consequence: solo play needs a web build. Running the Godot project natively in
the editor cannot start a solo match.

## Online

JSON over WebSocket, compressed with its window kept between messages
(`github.com/coder/websocket`, ISC). The messages are in `server/room/protocol.go`;
change `Version` there and `VERSION` in `online_session.gd` together.

- Each room has one goroutine that owns its match, so the rules need no locks.
- The server sends a snapshot every tick, 60 a second, with numbers rounded to
  the millimetre so that they compress.
- The client draws 50 to 250 ms behind, further back the more unevenly
  snapshots arrive, and carries movement on for up to 100 ms when one is late
  (`net/interpolation.gd`).
- Your own child is not drawn from that picture but predicted, so it moves at
  once. Each input carries the sender's tick number, and each snapshot tells its
  receiver which input the server is applying and for how many ticks. The page's
  WebAssembly replays the newer inputs on the server's position with the same
  movement code (`game/predict.go`), and slides any correction away.
- The server still decides everything else, hits included. On a slow connection
  you can dodge on your screen and be hit anyway.
- Your throw and pass swing the arm at once; the sandal flies when the server
  says so.
- A badge in a room shows ping, how unevenly snapshots arrive and the frame
  rate, and names the cause when one is bad. The pong carries how late the
  server's own steps have run.
- A player silent for two seconds, such as a hidden tab, is sent no snapshots
  until they speak again, so that the browser's buffer cannot overflow.
- Each player holds a token that gets the same child back after a reload or a
  dropped connection. A room with nobody in it closes after two minutes.

- The queue (`server/room/queue.go`) gathers six people, asks whether they are ready
  and gives them a room without a host, on a random map. People who do not answer in
  time leave the queue; the others keep their place at the front. Such a match closes
  a minute after its end. `/waiting` tells the menu how many are looking.
- A child's look is four small numbers (hair, skin, shorts, sandal) and a phrase is a number
  from a fixed list, so nothing anyone types except a nickname reaches other players.

WebSocket runs over TCP, so packet loss causes stalls that UDP would avoid.
WebRTC data channels are the fallback if playtests show that is a problem. To
deploy, one domain serves the static files over HTTPS and `wss://`.

## Art

The menu's boards are drawn in code: `scripts/art/signs.gd` makes the planks,
lettering and buttons, and `scripts/art/scenery.gd` gives each board its paint and
toys and draws the logo. A board is painted to a texture once, when first shown.

`scripts/make_character.py` builds one animated child body in Blender, with
every hair style in the same file (see [assets](assets.md)). At spawn the client
keeps one hair style and one outfit and tints them (`client/scripts/kid.gd`), so all
children share one skeleton and one set of animations. Faces are painted
textures laid over the skin colour, thirteen expressions each for boys and girls;
`kid.gd` picks one from the movement being played, a hit, a grab or a sandal flying past,
and makes the children blink. A two-tone shader and an outline pass
(`client/shaders`) draw them.

The body and the clothes are shaped by two scripts beside it. `scripts/skin.py` gives
the limbs their calves, kneecaps, ankles and elbows and paints what belongs on skin:
nails, creases, rosier knees and knuckles. `scripts/clothes.py` sews the T-shirts,
shorts and trousers from tubes wider than the body and lets Blender's cloth physics
hang them on it, so the gap and the folds are those of loose cloth; then it turns the
edges in and paints the collar, seams, stitches and the shade in the folds. All these
pictures are near white and tinted by the game. A mesh of a child has room for three.
Under a skirt the children wear closer shorts, as wide ones come through it, and arms
and legs under long clothes are not drawn.

What a child does is decided by the client in `kid.gd`, from the snapshot and
the match events: which movement plays, leaning into turns, following the sandal
with the head, reaching for a pass, falling and walking off when hit, and what
to do while waiting. Who a pass is meant for and which way a hit came from are
worked out from the sandal's flight; the server sends neither, and none of this
affects the match. Only your own child shows a wind-up, because other players'
charge is not sent. `art/screen_fx.gd` washes the screen with colour on big
moments, and `main.gd` asks the browser to vibrate.

A match says which map it is played on (`map` in its config: `kampung`,
`sekolah`, `nelayan` or `stulo`). The client draws them; what plays differently, the
school's extra obstacles and the beach's waves, comes from `MapConfig` in
`server/game/config.go`. In a room the host picks it with
a `map` message. A map can be put on hold without removing it: `HELD` in
`art/map_picker.gd` leaves it off the menu and the lobby (now `stulo`).
`school_field.gd` extends `field.gd`, and the children are
dressed in the uniform pieces that `scripts/uniform.py` adds to the model. The
small pieces are one mesh coloured from a five-colour strip, to keep draw calls
close to the kampung's.

`beach_field.gd` draws the fishing village, Kampung nelayan: the sand is the
kampung's ground shader in other colours, the sea is one quad
(`sea.gdshader`), whose edge follows the `water` in each snapshot, and the only
other things that move by script are the three boats afloat. The children wear the kampung's clothes, but the boys swap the T-shirt
and its print for a singlet, the same shirt cut off at the shoulders.

`stulo_field.gd` draws the student lounge, Stulo Pacil. Its players wear the
jacket, trousers and sneakers of `scripts/jacket.py`, two meshes. Its onlookers never move, so
`art/crowd.gd` dresses and poses each as a child, takes the pose as a still
mesh, thins it to a quarter of its triangles and merges all of them by material
(`crowd.gdshader` takes each one's colours from the vertices). The lightest
graphics leave them out.

The sandals, plants, buildings and props are meshes built in code at start-up
(`client/scripts/art`), so they add nothing to the download. `field.gd` lays
them out from the match's field size and obstacles, merging what it can into few
meshes; the bamboo grove is drawn with `MultiMesh`. `sandal_view.gd` draws the
sandals from the simulation's state and events and never decides a hit. The
thrown one takes the design of whoever holds it or threw it last (`looks.gd`); none
of the eight is cream like the stack or brown like the ground, so that it can always
be told apart and found. Their pictures on the *Anakku* board come from
`scripts/sandal_pictures.gd`; run it again when a design changes. The
screens are built in code too (`hud.gd`, `art/ui_style.gd`). Sounds are WAV
files made by `scripts/make_sounds.py`; `sounds.gd` plays them.

`aim_help.gd` helps your own aim before it is sent, so the server needs no change
and bots get none of it: a cursor over a child means that child's feet, and an aim
within 8° of an enemy turns half way ahead of where they are running.

A child has about 22,000 vertices. To keep draw calls down with 14 of them,
`client/import/join_child.gd` joins the model's parts as Godot imports it: a child
is a body, an outfit and the hair, each drawn once and outlined once. The red of a
point's colour says which part it came from, and `toon.gdshader` looks up that
part's colour, picture and shading. Their shadow comes from two hidden, much
simpler meshes. After changing that script, delete
`client/.godot/imported/anak.glb-*` and import again; touching the model is not
enough. The sun uses two shadow layers, and the ground, lettering and ears cast no
shadow. Phones and tablets stop at 60 frames a second (`main.gd`).

The ground's pattern (`ground_pattern.gdshaderinc`) took nearly half the graphics
chip's time when it was worked out for every dot of every frame. `art/ground_paint.gd`
paints the part with the field on it once into a picture, 48 to 96 dots to a metre
by level, and `ground.gdshader` shows that; the grass beyond is still worked out.
*Mantap* does without the picture, as its light moves over the ground.

`quality.gd` holds four levels of the 3D picture; menus and words stay sharp in
all of them, though phones stop at two dots to a point (`web/boot.js`), words
included. *Bagus* draws every dot of the screen, except that nobody draws more than 2560×1440 of them (stretched to fit), with
4× MSAA on computer screens with large dots and 2× elsewhere. *Sedang* draws three
quarters of that each way with 2× MSAA and a 2048 shadow map. *Ringan* draws three
fifths, with no MSAA, one 1024 shadow layer, and no outlines (they break into dots
unsmoothed) or grass. *Mantap*, chosen only by hand, draws half as much again each
way on screens with large dots, up to 1.5 times *Bagus*'s most dots, with an 8192
shadow map (4096 on phones), glow, SSAO and richer colours. Its extra light in the
shaders is under `#ifdef MANTAP`: `quality.gd` compiles a second version of each
and swaps them, so the other levels pay nothing. `art/golden_hour.gd` adds the
grass, leaves, birds, dust, sunbeams and sky, which move in shaders only. The
pictures on the graphics board (`graphics_screen.gd`) come from
`scripts/graphics_pictures.gd`; run it again when the look changes. *Otomatis*
starts at *Bagus*, or *Sedang* on a phone, and goes down a level after two 2 s
stretches of a match below 45 frames a second (52 on a phone), and does not go back
up during that visit.
A browser gets a shader ready only when it first draws with it, so before the menu
shows, `warm_up.gd` draws every offered map, the children and the effects once behind
a loading screen. Something new that only appears during a match belongs in it too.
Skinned animation was far slower under macOS's native OpenGL than under ANGLE, so
measure performance in a browser or with `--rendering-driver opengl3_angle`.
