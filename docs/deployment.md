# Deploying to the home server

Chosen setup: an ASUS Zenbook with Ubuntu, Docker and Coolify, published at
`https://lempar-sandal.leficullen.xyz` through a Cloudflare Tunnel.

```
browser ──HTTPS / wss──> Cloudflare ──tunnel──> Coolify proxy :80 ──> game :8060
```

A tunnel connects outwards from the server, so it works with or without
carrier-grade NAT and no port has to be opened.

**Tried:** on 25 December 2026 the image was built for `linux/amd64` on an Apple
M5 and run there under emulation: it reported healthy, served the compressed
files, and solo play and an online room worked in a browser.

**Not tried:** Coolify, Cloudflare and the Zenbook itself. Those steps follow the
Coolify documentation as read the same day.

## 1. Look at the server

```sh
lscpu | grep -E 'Model name|^CPU\(s\)'; free -h; df -h /
docker ps --format '{{.Names}}  {{.Image}}' | grep -i cloudflared
systemctl status cloudflared --no-pager
```

The last two show whether a tunnel is already running. Also run a speed test and
note the **upload** speed; see [capacity](#capacity). On a laptop used as a
server, check that closing the lid does not suspend it.

## 2. Create the app in Coolify

The code has to be on GitHub first. The repository is public, so no key is
needed.

| Setting | Value |
|---|---|
| Source | Public repository, `https://github.com/Leficullen/lempar-sandal` |
| Branch | `feat/vertical-slice`, or `main` once it is merged |
| Build pack | Dockerfile |
| Base Directory | `/` |
| Dockerfile Location | `/Dockerfile` |
| Ports Exposes | `8060` |
| Domain | `https://lempar-sandal.leficullen.xyz` |
| Redirect HTTP to HTTPS | **Disabled**, or the page loops with `TOO_MANY_REDIRECTS` |
| Healthcheck (dashboard) | Off; the image has its own |

No environment variables or secrets are needed. The first build downloads about
1.7 GB (Godot, its export templates and the base images), which took about ten
minutes on the connection it was tried on. Docker keeps that cached until
something clears the build cache. The finished image is small.

## 3. Point the tunnel at Coolify

In the Cloudflare dashboard, on the tunnel's routes, add a **published
application**: subdomain `lempar-sandal`, domain `leficullen.xyz`, service
`http://localhost:80`. That is Coolify's proxy, not port 8060. Nothing is needed
if the tunnel already sends `*.leficullen.xyz` there. If your other services are
published some other way, copy how one of them is set up.

- No tunnel yet: create one in Cloudflare, then add Coolify's **Cloudflared**
  service and give it the tunnel token. The token stays in Coolify, never in the
  repository.
- If a DNS record for `lempar-sandal` already exists, Cloudflare will not replace
  it. Remove it first, or point it at the tunnel yourself.

See Coolify's [tunnel guide](https://coolify.io/docs/integrations/networking/cloudflare/tunnels/all-resource).

## 4. Check it

1. `https://lempar-sandal.leficullen.xyz/healthz` answers `ok, 0 rooms`.
2. The game loads, and solo play starts.
3. Create a room. In Coolify's logs, `room opened by …` must show your public
   address, **not** `10.x` or `172.x`. A private one means everybody counts as
   the same visitor, and the whole world shares two rooms.
4. Join from a phone's hotspot or a friend's computer, and play a match.

## Settings

Each server flag can be set as an environment variable in Coolify.

| Variable | Image default | Meaning |
|---|---|---|
| `LEMPAR_MAX_ROOMS` | 5 | Rooms open at once, lobbies included |
| `LEMPAR_PER_ADDRESS` | 20 | Connections from one address |
| `LEMPAR_ROOMS_PER_ADDRESS` | 2 | Rooms one address may have created |
| `LEMPAR_CLIENT_IP_HEADER` | `CF-Connecting-IP` | Where the player's address is |

The header is only trustworthy while every visitor comes through Cloudflare, so
do not also publish the container's port on the server.

## Capacity

Measured with the load test on an Apple M5 over `localhost`, **not** on the
Zenbook: 5 rooms of 7 vs 7 (70 players) kept all 30 snapshots a second, used
about a third of one CPU core and 120 MB of memory, and sent about 5.8 Mbit/s.
The upload line is the likelier limit; aim for at least 10 Mbit/s.

To test the real server, set `LEMPAR_PER_ADDRESS=100` and
`LEMPAR_ROOMS_PER_ADDRESS=10`, redeploy, and run this on another computer,
ideally on another network (a minute uses about 45 MB):

```sh
go run -C server ./cmd/loadtest -url wss://lempar-sandal.leficullen.xyz/ws
```

Watch `docker stats` on the server meanwhile. Good results are close to 30
snapshots a second, `99% under` not far above 33 ms, no dropped connections and
`compressed: true`. `compressed: false` means something on the way removed
compression, and the upload will be many times larger. **Remove the two variables
and redeploy afterwards.** `-rooms`, `-size` and `-duration` change the test.

## Updating

Redeploy in Coolify. Rooms live in memory, so **a restart ends every match that
is running.** To go back, redeploy the earlier commit.
