# Deploying to the home server

The game runs on an ASUS Zenbook with Ubuntu, Docker and Coolify, at
`https://lempar-sandal.leficullen.xyz` through a Cloudflare Tunnel.

```
browser ──HTTPS / wss──> Cloudflare ──tunnel──> nginx :80 ──> 127.0.0.1:8060 (game)
```

On this server nginx owns port 80 and Coolify's own proxy does not run, so the
app is published like the other apps: a port on `127.0.0.1` and an nginx site.

A tunnel connects outwards from the server, so it works with or without
carrier-grade NAT and no port has to be opened.

**State, 25 December 2026:** deployed. `/healthz` and the game's files answer
over the public address. Not measured there: capacity, and whether Cloudflare
keeps WebSocket compression (the load test shows it).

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
| Branch | `main` |
| Build pack | Dockerfile |
| Base Directory | `/` |
| Dockerfile Location | `/Dockerfile` |
| Ports Exposes | `8060` |
| Ports Mappings (under Edit Networking) | `127.0.0.1:8060:8060` |
| Healthcheck (dashboard) | Off; the image has its own |

No environment variables or secrets are needed. The first build downloads about
1.7 GB (Godot, its export templates and the base images) and took about 13
minutes on the server. Docker keeps that cached until something clears the build
cache. The log shows nothing during the large download;
`pgrep -af 'curl.*godot-builds'` on the server shows that it is still running.

## 3. Publish it through nginx

`/etc/nginx/sites-available/lempar-sandal`:

```nginx
server {
    listen 80;
    listen [::]:80;
    server_name lempar-sandal.leficullen.xyz;

    location / {
        proxy_pass http://127.0.0.1:8060;
        proxy_set_header Host $host;
    }

    # Online rooms use a WebSocket. The server refuses it without the real Host.
    location /ws {
        proxy_pass http://127.0.0.1:8060;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

```sh
sudo ln -s /etc/nginx/sites-available/lempar-sandal /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

In the Cloudflare tunnel, a published application sends
`lempar-sandal.leficullen.xyz` to `http://localhost:80`, as for the other apps.

A `404` from nginx means the site is not enabled. A `502` means nothing listens
on port 8060: check the port mapping and redeploy.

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
| `LEMPAR_MAX_MATCHES` | 2 | Matches between strangers (Cari Lawan) at once, besides the rooms |
| `LEMPAR_PER_ADDRESS` | 20 | Connections from one address |
| `LEMPAR_ROOMS_PER_ADDRESS` | 2 | Rooms one address may have created |
| `LEMPAR_CLIENT_IP_HEADER` | `CF-Connecting-IP` | Where the player's address is |

The header is only trustworthy while every visitor comes through Cloudflare, so
keep the port mapping on `127.0.0.1`.

## Capacity

Measured with the load test on an Apple M5 over `localhost`, **not** on the
Zenbook: 5 rooms of 7 vs 7 (70 players) kept all 60 snapshots a second, used
about 0.6 of one CPU core and 125 MB of memory, and sent about 6.2 Mbit/s (one
full room: 1.2 Mbit/s).
The upload line is the likelier limit; aim for at least 10 Mbit/s.

To test the real server, set `LEMPAR_PER_ADDRESS=100` and
`LEMPAR_ROOMS_PER_ADDRESS=10`, redeploy, and run this on another computer,
ideally on another network (a minute uses about 45 MB):

```sh
go run -C server ./cmd/loadtest -url wss://lempar-sandal.leficullen.xyz/ws
```

Watch `docker stats` on the server meanwhile. Good results are close to 60
snapshots a second, `99% under` not far above 17 ms, no dropped connections and
`compressed: true`. `compressed: false` means something on the way removed
compression, and the upload will be many times larger. **Remove the two variables
and redeploy afterwards.** `-rooms`, `-size` and `-duration` change the test.

## Updating

Redeploy in Coolify. Rooms live in memory, so **a restart ends every match that
is running.** To go back, redeploy the earlier commit.
