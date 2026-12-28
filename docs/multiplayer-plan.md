# Online multiplayer and deployment plan

Status (25 December 2026): **milestones 1 to 5 are built and tried on one
computer; deployment and playtesting are not.** The design below was written on
24 December 2026; where [deployment](deployment.md) differs from it, that page is
current.

| # | State |
|---|---|
| 1 rooms, 2 server | Done, with Go tests over real connections |
| 3 client and lobby | Done between two browser tabs. Two devices need HTTPS, so that check moves to milestone 6 |
| 4 interpolation | Done; tried with about 120 ms round trip and 1% stalls. Own-child prediction added after playtests, tried with up to 800 ms simulated round trip |
| 5 rejoin and errors | Done |
| 6 deployment | Deployed behind nginx and a Cloudflare Tunnel; see [steps](deployment.md). Capacity not measured there |
| 7 playtest | Not started |

## Goal

Friends open a link, one creates a room, the others join with a code, and they
play 3v3, 5v5 or 7v7 together. Bots fill the empty places and take over for
anyone who leaves. The home server runs everything.

## What already helps

- `server/game` is the whole match, deterministic, with no web code in it.
- It accepts several humans (`game.New(cfg, ids...)`), swaps a player for a bot
  and back (`SetBot`), and rejects bad input values.
- The client only sends inputs and draws snapshots, which is what an online
  client does.

## Design

```
browser ──HTTPS──> reverse proxy or tunnel ──> one Go program
        <──wss───                              ├─ serves the web build
                                               ├─ /ws: rooms and matches
                                               └─ /healthz
```

- **One program, no database, no accounts.** A player types a nickname. Rooms
  live in memory and vanish on restart.
- **One goroutine per room** owns its `Match` and steps it 60 times a second.
  Connections pass inputs to it through a channel, so the rules need no locks.
- **The server decides everything.** The browser sends movement, aim and button
  presses; it never reports positions or hits.
- **WebSocket with JSON messages**, using
  [`github.com/coder/websocket`](https://github.com/coder/websocket) with
  compression that keeps its context between messages.

### Messages

| Direction | Message |
|---|---|
| Client | `hello` (protocol version, nickname), `create`, `join` (code), `team`, `start`, `input`, `rematch`, `leave`, `ping` |
| Server | `welcome` (your id, rejoin token), `lobby` (players, teams, size, host), `start` (config), `snapshot` (state and events), `error`, `pong` |

A version mismatch answers with "please reload", so a cached old page cannot
join. One-shot actions (throw, pass, dodge) are queued and applied on exactly
one tick, as the WebAssembly bridge does now.

### Rooms

Create → share a 5-letter code or link → lobby (size, teams, nicknames) → host
starts → match → results → rematch or lobby. If the host leaves, the next player
becomes host. A dropped player's child is played by a bot and is handed back on
rejoin with the token. Empty rooms close after two minutes.

### How it will feel

- Other children are drawn about 100 ms in the past and interpolated, so uneven
  delivery does not make them jitter.
- Your own child is predicted, for movement only, since moving felt slow in
  playtests. Throws and hits stay with the server.
- The dodge lasts 0.22 s, so it is the action most sensitive to delay. Test it
  early with added latency.
- There is no pause online; Esc only opens the menu.

### Bandwidth

Measured on recorded bot matches, per player:

| Room | Snapshot, plain | Compressed | Server upload for a full room at 30 per second |
|---|---|---|---|
| 3v3 | 1.4 KB | 0.1 KB | 0.15 Mbit/s compressed (2 plain) |
| 7v7 | 2.9 KB | 0.18 KB | 0.6 Mbit/s compressed (10 plain) |

So compression is required, and a binary format is not worth building yet.

## Client changes

- A **session** interface between `main.gd` and the simulation, with two
  versions: `LocalSession` (today's WebAssembly) and `OnlineSession`
  (WebSocket). Solo play keeps working without a server.
- Screens: create or join, lobby, connecting, connection lost, ping.
- Nicknames above teammates.

## Milestones

Each ends playable or testable, with its own commits. Size: S small, M medium.

| # | Work | Done when | Size |
|---|---|---|---|
| 1 | Protocol types, room and lobby logic in `server/room` | Go tests run a full match with several fake clients, including leave and rejoin | M |
| 2 | `server/cmd/server`: WebSocket, static files, limits | Two programs on one machine finish a match | M |
| 3 | Client session interface, create/join and lobby screens | Two browsers on the home network play a match | M |
| 4 | Interpolation and latency testing; prediction only if needed | Playable with 100 ms added delay and 1% loss | M |
| 5 | Rejoin, host handover, version check, error screens | Closing and reopening a tab mid-match returns you to your child | S |
| 6 | Deployment (below) | A friend outside your network plays over HTTPS | M |
| 7 | Playtest and tune | A 3v3 with real people, with notes | S |

### Limits for the public server

Check the page's origin; cap message size, input rate, rooms, and connections
per address; drop idle connections; generate random room codes; trim and length
limit nicknames; no free-text chat.

## Deployment

### Getting the server onto the internet

HTTPS is required: browsers only run the game from a secure address (or
`localhost`).

| Option | Needs | Good | Bad |
|---|---|---|---|
| **A. Port forward + Caddy** | A public IP address, a domain | Direct, lowest delay, automatic certificates | Does not work behind carrier-grade NAT; exposes your home address |
| **B. Cloudflare Tunnel** | A domain on Cloudflare | No open ports, works behind carrier-grade NAT, hides your address | Traffic takes a detour; delay has to be measured |
| **C. Small VPS** in Jakarta or Singapore | A monthly fee | Stable delay and upload | Not your home server |
| **D. Tailscale** | Every player installs it | Private and quick to try | Unfriendly for casual players |

**Recommendation:** A if your connection has a public IP, otherwise B. Use D for
the first private tests. Keep C in reserve if delay from home is poor. To check
for carrier-grade NAT, compare the WAN address shown by your router with what an
"my IP" website shows: if they differ, you are behind it.

### Running it

- Build on your computer: `scripts/build-web.sh`, then cross-compile the server
  for the home machine (for example `GOOS=linux GOARCH=amd64`).
- A small Docker image holding the server program and `build/web`, run with
  Docker Compose beside Caddy or `cloudflared`, set to restart on its own.
- **Compress the web files.** The first load is 39 MB plain and 13 MB
  compressed. Caddy can do it; the test server in this repository does not.
- `index.html` is never cached; other files are, under a name or query that
  changes with each release.
- Logs to standard output, `/healthz` for a check, and a short notice to
  players before a restart, because a restart ends running matches.
- Updating is building, copying and `docker compose up -d --build`. Keep the
  previous image for rolling back.

No secrets belong in the repository. A tunnel token or similar stays in a file
on the server that is not committed.

## Questions for you

| Question | Recommended if you have no preference |
|---|---|
| What is the home server (hardware, operating system, Docker)? | Linux with Docker |
| Does your connection have a public IP, and do you have a domain? | Check as above; buy a cheap domain |
| Who plays: only friends, or anyone with the link? | Anyone with a room code; no public room list |
| How many rooms at once? | Up to 10 |
| Nicknames only, or accounts and chat? | Nicknames only |

## Not in this plan

Accounts, rankings, free-text chat, gamepad controls, and more than one server.
(Matchmaking with strangers, quick phrases and touch controls were added later.)
