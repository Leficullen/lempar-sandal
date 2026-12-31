# The whole game in one image: the web build, and the server that serves it and
# runs the online rooms.

FROM --platform=$BUILDPLATFORM golang:1.27-bookworm AS build
RUN apt-get update \
    && apt-get install -y --no-install-recommends unzip libfontconfig1 brotli \
    && rm -rf /var/lib/apt/lists/*

# Godot and its web template, checked against the release's SHA512-SUMS.txt. The
# templates are a 1.35 GB download from which one file is kept.
ARG BUILDARCH
RUN set -eu; \
    version=4.8-stable; \
    base=https://github.com/godotengine/godot-builds/releases/download/$version; \
    case "$BUILDARCH" in \
      amd64) arch=x86_64; sum=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b ;; \
      arm64) arch=arm64; sum=c137be7214ece88592209cb92d9b6e23c841941a2ddd919469232cff6acd284d9122cdec958bc791277da62b0520d828c370894601cbffc087054bcfa90a289c ;; \
      *) echo "no Godot for $BUILDARCH" >&2; exit 1 ;; \
    esac; \
    cd /tmp; \
    curl -fsSL --retry 3 -o godot.zip "$base/Godot_v${version}_linux.$arch.zip"; \
    echo "$sum  godot.zip" | sha512sum -c -; \
    unzip -q godot.zip; \
    mv "Godot_v${version}_linux.$arch" /usr/local/bin/godot; \
    curl -fsSL --retry 3 -o templates.tpz "$base/Godot_v${version}_export_templates.tpz"; \
    echo "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307  templates.tpz" | sha512sum -c -; \
    templates=/root/.local/share/godot/export_templates/4.8.stable; \
    mkdir -p "$templates"; \
    unzip -q -j templates.tpz templates/web_nothreads_release.zip -d "$templates"; \
    rm godot.zip templates.tpz

WORKDIR /src
COPY server/go.mod server/go.sum server/
RUN cd server && go mod download
COPY . .
RUN ./scripts/build-web.sh
# The server sends these copies to browsers that accept them: Brotli where it
# can, which is smaller, else gzip.
RUN cd build/web && gzip -9 -k *.wasm *.pck *.js && brotli -q 11 -k *.wasm *.pck *.js
ARG TARGETOS
ARG TARGETARCH
RUN cd server && CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH \
    go build -ldflags="-s -w" -o /out/lempar ./cmd/server

FROM alpine:3.23
COPY --from=build /out/lempar /usr/local/bin/lempar
COPY --from=build /src/build/web /web
# Every server flag can be set this way. The header is the one Cloudflare sets;
# without it, everyone behind the proxy counts as a single address.
ENV LEMPAR_ADDR=0.0.0.0:8060 \
    LEMPAR_DIR=/web \
    LEMPAR_MAX_ROOMS=5 \
    LEMPAR_CLIENT_IP_HEADER=CF-Connecting-IP
USER nobody
EXPOSE 8060
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO /dev/null http://127.0.0.1:8060/healthz || exit 1
ENTRYPOINT ["/usr/local/bin/lempar"]
