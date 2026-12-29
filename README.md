<p align="center">
  <img src="docs/readme/banner.jpg" alt="Lempar Sandal: children in red and blue shirts play around a stack of sandals on a kampung field" width="100%">
</p>

<p align="center">
  <b>The flip-flop game from every Indonesian childhood, now in your browser.</b><br>
  <i>Main di lapangan kampung, seperti dulu.</i>
</p>

<p align="center">
  <a href="https://lempar-sandal.leficullen.xyz"><img src="docs/readme/play-button.svg" alt="Main sekarang: play in your browser" width="340"></a>
</p>

<p align="center">
  🩴 solo against bots &nbsp;·&nbsp; 👫 online rooms &nbsp;·&nbsp; 📱 phones too &nbsp;·&nbsp; 🇮🇩 in Indonesian
</p>

<p align="center">
  <img src="docs/readme/gameplay.webp" alt="A thrown sandal knocks the stack over, then the attackers stack it back up" width="720">
</p>

<img src="docs/readme/divider.svg" alt="" width="100%">

## Masih ingat? 🌇

Late afternoon, school is out. Someone draws a circle in the dirt, three sandals
go into a stack, and the whole gang splits in two. One lucky throw and
**BRAK!** Everybody scatters, somebody's little brother is screaming *"AWAS!"*,
and nobody goes home until mum calls.

This is that game, built with **Godot 4.8** and **Go**. It is an early but
playable build.

## How a round goes

<p align="center">
  <img src="docs/readme/how-to-play.svg" alt="Four steps: knock the stack down, run as the sandals scatter, stack them back up, and dodge the thrown sandal" width="100%">
</p>

The attackers score a point when the third sandal is back on the stack. The
defenders win the round by hitting every attacker, or by running out the
90-second clock. Then the teams swap. Six rounds make a match, at **3 vs 3,
5 vs 5 or 7 vs 7**. The full rules, and where they come from, are in
[docs/rules.md](docs/rules.md).

> 🎓 **New here?** Press **Latihan** on the menu. The lesson teaches one move at a
> time, and the training field drills throwing and dodging at three paces, with
> your record. You cannot lose either.

A match ends with the best child of each team, the MVPs, and then what everyone did.

<img src="docs/readme/divider.svg" alt="" width="100%">

## A peek at the lapangan

<table>
  <tr>
    <td width="50%"><img src="docs/readme/shot-teams.jpg" alt="The opening scene: Tim Merah versus Tim Biru"><br><p align="center"><b>Tim Merah vs Tim Biru</b></p></td>
    <td width="50%"><img src="docs/readme/shot-throw.jpg" alt="A sandal flying toward the stack"><br><p align="center"><b>SYUUT!</b> Hold, aim, let go</p></td>
  </tr>
  <tr>
    <td><img src="docs/readme/shot-build.jpg" alt="An attacker rebuilding the stack while defenders close in"><br><p align="center"><b>Susun!</b> Quick, before they see you</p></td>
    <td><img src="docs/readme/shot-win.jpg" alt="The result screen: Merah wins 3 to 2"><br><p align="center"><b>MERAH MENANG!</b> Main lagi?</p></td>
  </tr>
</table>

## What's inside

- 🩴 **Real sandal jepit physics**: a low arc, a skid across the dirt, a very satisfying clatter.
- 🏘️ **A kampung to play in**: warung, bunting, a mango tree, benches and oil drums to hide behind.
- 🏫 **Or the school yard**: classrooms, a flagpole and the kantin, with Merah in
  primary school (SD) uniform and Biru in junior high (SMP). Hedges, a water
  tank and chairs give almost twice as much to hide behind.
- 🌊 **Or Kampung nelayan**: a fishing village beach with *jukung* boats on a
  moving sea, coconut palms, stilt houses, nets and fish drying, the boys in
  singlets. Every 15 seconds a wave runs up the far side and slows whoever walks in it.
- 💻 **Stulo Pacil** *(on hold for now)*: the student lounge at Fasilkom UI, with Merah in the
  faculty's white jacket, Biru in the blue one, and students looking on from the
  tiered seats.
- 🎶 **Original music** in the spirit of angklung, suling and kendang, which picks up when time runs short.
- 📣 **Comic shouts**: *SYUUT! BRAK! PLAK! MELESET!*
- 🧒 **Your own child**: one of twelve hairstyles, skin, shorts and one of eight sandals to throw, picked under
  *Anakku*. Others see it too, and your child's face slides in to gloat when you hit someone.
- ✋ **Pegang!** A defender without the sandal can grab an attacker, who can only struggle until they dodge free.
- 🤖 **Bots** that fill empty places and take over when a friend drops. Playing alone,
  your rivals are *Santai*, *Biasa* or *Jago*.
- ⚔️ **Cari Lawan**: 3 vs 3 against strangers, six real players and no bots.
- 🌐 **Private rooms** with a 5-letter code. The Go server is the referee.
- 💬 **Quick chat** online: *Oper! Awas! Ayo susun! Mantap! Maaf! Wkwkwk*.

## Controls

| Keyboard and mouse | Action |
|---|---|
| WASD / arrows | Move |
| Mouse | Aim; point anywhere on a child to aim at them |
| Hold left click, release | Throw. The opening throw needs its strength just right: the aim line shows only where it starts |
| Right click / Q | Pass to a teammate |
| Click a teammate | Pass to them |
| Click an enemy standing still | Throw at them |
| Hold E | Rebuild the stack (attacker). A defender picks up the sandal just by reaching it |
| E near an attacker | Grab them (defender without the sandal) |
| Space, while moving | Dodge (recharges in 2.5 s; the corner card and your ring show it). Also gets you out of a grab |
| 1 to 6, or the speech bubble at the top | Say a phrase (online) |
| Esc, or the button at the top right | Pause (in a room: menu; the match goes on) |
| Mouse wheel | Zoom in on your child |
| M, or the speaker on the menu | All sound on or off (remembered) |
| F3 | Show frame rate, draw calls and the graphics level |

While you hold the sandal in a chase, a throw aimed close to an enemy is turned
toward them, partly ahead of where they are running. Bots get no such help.

The pause screen sets music and effects separately: on, quiet or off. The graphics
are set under *Pengaturan*, there or on the main menu, on a board that shows a
picture of each level: *Ringan* is for slower devices, with a softer picture,
simpler shadows and no outlines or grass; *Sedang* has everything, a little less
sharp; *Bagus* is sharp; and *Mantap* adds evening light, thick grass, falling
leaves and a sunset, for strong computers. *Otomatis* (the default) starts at
*Bagus*, or *Sedang* on a phone, and steps down while a match runs slowly; it never
picks *Mantap*. A phone saving battery may be held to 30 frames a second, which
*Otomatis* takes for slow; pick *Sedang* there.

A new match
opens with a short scene naming the teams and your role; a tap, Space or Enter
skips it when playing solo.

<details>
<summary><b>📱 On a phone</b></summary>

<br>

Hold it sideways. Buttons appear only when they can be used.

| Touch | Action |
|---|---|
| Left thumb | Move; while holding the sandal it also sets the direction |
| LEMPAR: hold, drag, release | Aim and throw; the further the drag, the harder |
| OPER | Pass to a teammate |
| Tap a teammate | Pass to them |
| Tap an enemy standing still | Throw at them |
| SUSUN (hold) | Rebuild the stack |
| PEGANG | Grab an attacker (defender without the sandal) |
| HINDAR | Dodge; reads LEPAS while you are held |

*Pengaturan*, then *Atur Tombol*, lets you drag each button where you want it and
make it bigger or smaller. LEMPAR and HINDAR share one place.

Phones vibrate when you are hit, when the stack falls and on other big moments.
This needs a browser with the Vibration API, such as Chrome on Android. iPhone
and iPad browsers do not have it.

Adding `?touch=1` to the address shows these on a computer, and `?fps=1` shows the
frame rate on any device.

</details>

## Cari lawan ⚔️

Choose **Cari Lawan** to play 3 vs 3 against whoever else is looking. Everybody in
it is a real player, so it waits until six people are there; meanwhile you can play
against bots, and the game calls you. Everyone then has 12 seconds to press **Siap**.
The place is random. A bot takes over a child only if its player leaves during the
match.

## Main bareng 👫

Choose **Main Bareng**, create a room, and share the 5-letter code or the invite
link. The host picks the team size and the place, and starts; bots fill the empty places. To try
it alone, open the link in a second tab.

In a room, the badge at the top right shows ping, how much it wavers (±) and the
frame rate, and says whether the network, the device or the server is the trouble.

<img src="docs/readme/divider.svg" alt="" width="100%">

## Run it on your machine

You need:

- Godot 4.8 (`brew install --cask godot`) with its web export templates
- Go 1.24 or newer
- A browser with WebGL 2; on a computer Chrome, Edge or Firefox are recommended
- ffmpeg, only to rebuild the sounds (see [assets](docs/assets.md))

```sh
./scripts/build-web.sh
```

```sh
cd server && go run ./cmd/server
```

Then open http://127.0.0.1:8060.

Solo play runs the Go rules as WebAssembly, so it does not work when running the
project from the Godot editor. (Set `LEMPAR_SERVER=ws://127.0.0.1:8060/ws` to try
online play natively.) Other devices need HTTPS, because Godot's web build only
runs on a secure address or on `localhost`; see [deployment](docs/deployment.md).
The server's flags (`go run ./cmd/server -help`) set the address, the limits,
extra allowed origins and, behind a proxy, the header with the player's address.

## Under the hood

One set of rules, written once in Go, runs in two places:

```mermaid
flowchart LR
    R["server/game<br/>rules, physics, bots"]
    R -->|"compiled to WebAssembly"| W["Solo match<br/>in your browser"]
    R -->|"runs on the Go server"| S["Online rooms<br/>over WebSocket"]
    W --> C["Godot client<br/>draws it all"]
    S --> C
```

| Folder | What lives there |
|---|---|
| `server/game` | Rules, physics, bots; tuning values in `config.go`; the lesson in `lesson.go`; the training field in `practice.go` |
| `server/room`, `server/cmd/server` | Online rooms, lobby and queue; the WebSocket and web server |
| `client` | The Godot project |
| `scripts` | Builds the web game, the character model, the music, the sounds and the art |
| `docs` | [Rules](docs/rules.md) · [Architecture](docs/architecture.md) · [Assets](docs/assets.md) · [Testing](docs/testing.md) · [Visual plan](docs/visual-plan.md) · [Multiplayer plan](docs/multiplayer-plan.md) · [Deployment](docs/deployment.md) |

```sh
cd server && go test ./...
```

## Still to do

- [ ] Check capacity on the deployed server
- [ ] Gamepad controls

## Makasih 🙏

The children start from [MakeHuman](https://static.makehumancommunity.org/mpfb.html)
bodies and [Quaternius](https://quaternius.itch.io/universal-animation-library)
animations; the slaps and clatter come from
[Kenney](https://kenney.nl/assets/impact-sounds)'s impact sounds; the cheering
kids are a [public domain recording](https://commons.wikimedia.org/wiki/File:Douzen_kids_on_playground.ogg).
Every source and licence is listed in [docs/assets.md](docs/assets.md).

