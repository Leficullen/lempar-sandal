// The opening film, over the game while that loads behind it. It is an ordinary web
// video: Godot can only decode an old format, and that on the processor. The copies are
// made by docs/intro/film/web.py; a new film gets a new number there and here.
//
// The game looks at lsFilm.showing, and calls lsFilm.play() from the menu.
(() => {
  const FROM = "https://film.leficullen.xyz/intro-v1-";
  const SEEN = "lempar.film";
  const PATIENCE = 6000; // ms without a new picture before a smaller copy is tried
  const recall = () => { try { return localStorage.getItem(SEEN); } catch { return null; } };
  const remember = () => { try { localStorage.setItem(SEEN, "1"); } catch { /* private window */ } };
  const film = window.lsFilm = { showing: false, copy: "", play: () => open(true) };

  let page, video, note, sizes = [], replay = false, started = false, over = false, moved = 0, watch = 0;

  // Biggest first. The sharp copy is for big screens whose chip decodes AV1.
  async function choose() {
    const net = navigator.connection;
    // A browser's guess at the speed can be far too low, so only the worst counts here.
    if (net && (net.saveData || /2g/.test(net.effectiveType))) return ["540"];
    const big = Math.min(screen.width, screen.height) >= 700 && Math.max(innerWidth, innerHeight) * devicePixelRatio > 1400;
    if (big && navigator.mediaCapabilities) {
      try {
        const can = await navigator.mediaCapabilities.decodingInfo({ type: "file",
          video: { contentType: 'video/mp4; codecs="av01.0.09M.08"', width: 1920, height: 1080, bitrate: 4e6, framerate: 60 } });
        if (can.supported && can.smooth && can.powerEfficient) return ["1080", "720", "540"];
      } catch { /* an old browser: the usual copy */ }
    }
    return ["720", "540"];
  }

  function build() {
    const style = document.createElement("style");
    style.textContent = `
#film{position:fixed;inset:0;z-index:10;background:#1c100a;transition:opacity .35s;font-family:system-ui,sans-serif;font-weight:800;color:#fff3d6;touch-action:none;cursor:pointer}
#film.gone{opacity:0;pointer-events:none}
#film video,#film .still{position:absolute;inset:0;width:100%;height:100%;object-fit:contain}
#film .still{object-fit:cover;filter:brightness(.55);transition:opacity .3s}
#film .card{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:min(3vh,24px);text-align:center;padding:16px}
#film .card img{width:min(92vw,110vh);aspect-ratio:2.35;object-fit:cover;margin:-2vh 0}
#film button{font:inherit;color:#fff3d6;border:4px solid #2a180e;border-radius:12px;cursor:pointer;touch-action:manipulation}
#film .start{white-space:nowrap;font-size:min(clamp(18px,3.4vh + .6vw,34px),6.2vw);padding:.55em 1.3em;background:#c8402f;box-shadow:0 6px 0 #2a180e;animation:film-beat 1.4s ease-in-out infinite}
#film .skip{position:absolute;right:calc(16px + env(safe-area-inset-right));bottom:calc(16px + env(safe-area-inset-bottom));font-size:17px;min-height:48px;padding:0 20px;background:#2a180ecc}
#film small{font-size:14px;font-weight:600;opacity:.85}
#film .turn{display:none}
#film .note{position:absolute;left:0;right:0;bottom:calc(28px + env(safe-area-inset-bottom));text-align:center;font-size:17px;text-shadow:0 2px 4px #000;pointer-events:none}
#film.playing .card,#film.playing .still{opacity:0;pointer-events:none}
#film [hidden]{display:none}
@media (orientation:portrait) and (pointer:coarse){#film .turn{display:block}}
@media (prefers-reduced-motion:reduce){#film .start{animation:none}}
@keyframes film-beat{50%{transform:scale(1.05)}}`;
    page = document.createElement("div");
    page.id = "film";
    page.innerHTML = `<video playsinline webkit-playsinline disablepictureinpicture disableremoteplayback></video>
<img class="still" src="film.jpg" alt=""><div class="card"><img src="index.png" alt="Lempar Sandal">
<button class="start">KETUK UNTUK MULAI</button><small class="turn">Putar HP-mu biar filmnya lebih besar</small>
<small>Film pembuka 1 menit, bersuara, ada kilatan cahaya</small></div>
<div class="note" hidden></div><button class="skip">Lewati ›</button>`;
    document.head.append(style);
    video = page.querySelector("video");
    note = page.querySelector(".note");
    page.querySelector(".skip").onclick = (e) => { e.stopPropagation(); close(); };
    page.onclick = () => { if (!page.classList.contains("playing")) start(); };
    video.onplaying = () => { started = true; page.classList.add("playing"); say(""); };
    video.ontimeupdate = () => { moved = performance.now(); say(""); };
    video.onwaiting = () => { if (started && !video.ended) say("Memuat film…"); };
    video.onerror = smaller;
    video.onended = finish;
  }

  function say(text) {
    note.textContent = text;
    note.hidden = !text;
  }

  // Nothing of this reaches the game, which listens to the whole window.
  function key(e) {
    e.stopImmediatePropagation();
    if (e.type !== "keydown" || e.repeat) return;
    if (e.key === "Escape") close();
    else if ((e.key === "Enter" || e.key === " ") && !page.classList.contains("playing")) {
      e.preventDefault();
      start();
    }
  }

  function look() {
    if (over) finish();
    else if (page.classList.contains("trying") && !document.hidden && !video.paused && performance.now() - moved > PATIENCE) smaller();
  }

  // Another phone call or tab: the film waits.
  function away() {
    if (!page.classList.contains("trying") || over) return;
    if (document.hidden) video.pause();
    else { moved = performance.now(); video.play().catch(ask); }
  }

  function ask() {
    page.classList.remove("playing", "trying");
    say("");
  }

  async function open(again) {
    if (film.showing) return;
    film.showing = true;
    replay = again;
    started = over = false;
    if (!page) build();
    page.classList.remove("playing", "trying", "gone");
    say("");
    document.body.append(page);
    for (const kind of ["keydown", "keyup"]) window.addEventListener(kind, key, true);
    document.addEventListener("visibilitychange", away);
    watch = setInterval(look, 250);
    sizes = await choose();
    if (!film.showing) return;
    load(0);
    if (again) start();
  }

  function load(at) {
    film.copy = sizes.shift();
    moved = performance.now();
    video.preload = "auto";
    video.src = FROM + film.copy + ".mp4";
    if (at) video.currentTime = at;
  }

  function start() {
    if (!film.copy) return; // tapped before a copy was chosen
    if (!page.classList.contains("trying")) say("Memuat film…");
    page.classList.add("trying");
    moved = performance.now();
    if (!replay) remember();
    // Refused when the browser wants its own tap first; the card is still there for it.
    video.play().catch((e) => { if (e.name === "NotAllowedError") ask(); });
  }

  // Broken or too slow: the next copy, from the same moment. Without one, the game.
  function smaller() {
    if (!film.showing || over || !video.getAttribute("src")) return;
    if (!sizes.length) { close(); return; }
    const at = video.currentTime;
    load(at);
    if (page.classList.contains("trying")) { say("Memuat film…"); video.play().catch(() => {}); }
  }

  // The last picture stays up until the game is ready, or has something to say.
  function finish() {
    over = true;
    const trouble = document.getElementById("status-notice");
    if (window.lsWarm || (trouble && trouble.style.display === "block")) close();
    else say("Menyiapkan lapangan…");
  }

  function close() {
    if (!film.showing) return;
    film.showing = false;
    film.copy = "";
    if (!replay) remember();
    clearInterval(watch);
    for (const kind of ["keydown", "keyup"]) window.removeEventListener(kind, key, true);
    document.removeEventListener("visibilitychange", away);
    page.classList.add("gone");
    video.pause();
    setTimeout(() => {
      if (film.showing) return;
      video.removeAttribute("src"); // gives the phone its memory back
      video.load();
      page.remove();
      document.getElementById("canvas")?.focus();
    }, 400);
  }

  // Once for everybody, but not in the way of a friend's invitation. `?film=1` shows it again.
  const asked = new URLSearchParams(location.search);
  if (asked.get("film") === "1" || (!recall() && !asked.has("room") && asked.get("film") !== "0")) {
    if (document.body) open(false);
    else addEventListener("DOMContentLoaded", () => open(false));
  }
})();
