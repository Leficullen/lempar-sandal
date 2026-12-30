// The opening film and the title that goes round after it, over the game while that loads
// behind them. They are ordinary web videos: Godot can only decode an old format, and that
// on the processor. The copies are made by docs/intro/film/web.py; new ones get a new
// number there and here.
//
//   first visit    film -> title -> menu        `Lewati` goes to the title
//   later          title -> menu
//   by invitation  straight to the room         `?film=1` and `?film=0` choose for once
//
// The game reads lsFilm.part ("film", "title", "leaving" or "") and calls lsFilm.play().
(() => {
  const FROM = "https://film.leficullen.xyz/";
  const NUMBER = "-v1-";
  const SEEN = "lempar.film"; // in localStorage: stays in this browser, never sent anywhere
  const ENOUGH = 10; // seconds watched that count as having seen it
  const PATIENCE = 6000; // ms without a new picture before a smaller copy is tried
  const recall = () => { try { return localStorage.getItem(SEEN); } catch { return null; } };
  const remember = () => { try { localStorage.setItem(SEEN, "1"); } catch { /* private window */ } };
  const film = window.lsFilm = { part: "", copy: "", play: () => open("film") };
  const coarse = matchMedia("(pointer: coarse)").matches;
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;

  // The game's sound waits for a tap on the game, but the first taps land here.
  const sounds = [];
  if (window.AudioContext) {
    window.AudioContext = class extends window.AudioContext {
      constructor(...how) { super(...how); sounds.push(this); }
    };
  }
  const wake = () => sounds.forEach((one) => one.resume().catch(() => {}));

  let page, video, round, note, call, sizes = [], moved = 0, reached = 0, looked = 0, since = 0, watch = 0;

  // Biggest first. The sharp copy is for big screens whose chip decodes AV1.
  async function choose() {
    const net = navigator.connection;
    // A browser's guess at the speed can be far too low, so only the worst counts here.
    if (net && (net.saveData || /2g/.test(net.effectiveType))) return ["540"];
    const big = Math.min(screen.width, screen.height) >= 700 && Math.max(innerWidth, innerHeight) * devicePixelRatio > 1400;
    // Not by touch: the game loads behind, and a phone or tablet has little memory for both.
    if (big && !coarse && navigator.mediaCapabilities) {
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
    // The game's own look (scripts/art/ui_style.gd, signs.gd): its font, warm paper, wood,
    // thick ink lines and hard shadows. The picture always fills the screen, cut to fit.
    style.textContent = `
@font-face{font-family:"Lempar";src:url(font.woff2) format("woff2");font-display:swap}
#film{--ink:#2a1a12;--paper:#fbf0d4;--cream:#fff3d6;--red:#d8432f;--green:#3d9a52;--wood:#a8713f;--cork:#c99b66;position:fixed;inset:0;z-index:10;overflow:hidden;background:#1c100a;font-family:"Lempar",system-ui,sans-serif;font-weight:800;color:var(--cream);touch-action:none;cursor:pointer;-webkit-user-select:none;user-select:none}
#film>*{transition:opacity .4s}
#film video,#film .still{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;pointer-events:none}
#film .still{background:url(title.jpg) 50% 10%/cover no-repeat}
#film .round{object-position:50% 10%} /* the logo is near the top: cut from the bottom first */
#film .card{position:absolute;inset:0;display:none;flex-direction:column;align-items:center;justify-content:center;gap:min(3vh,24px);text-align:center;padding:16px;background:linear-gradient(#1c100a99,#1c100a99),url(film.jpg) center/cover}
#film .card img{width:min(92vw,110vh);aspect-ratio:2.35;object-fit:cover;margin:-2vh 0}
#film button{font:inherit;color:var(--ink);background:var(--paper);border:3px solid var(--ink);border-radius:16px;box-shadow:0 5px 0 #0000004d;cursor:pointer;touch-action:manipulation}
#film button:hover{filter:brightness(1.06)}
#film button:active{translate:0 5px;box-shadow:none}
#film .start{white-space:nowrap;font-size:min(clamp(18px,3.4vh + .6vw,34px),6.2vw);padding:.55em 1.3em;background:var(--red);color:var(--cream);animation:film-beat 1.4s ease-in-out infinite}
#film .skip,#film .loud{position:absolute;right:calc(16px + env(safe-area-inset-right))}
#film .skip{bottom:calc(16px + env(safe-area-inset-bottom));font-size:18px;min-height:48px;padding:0 20px}
#film .loud{top:calc(16px + env(safe-area-inset-top));width:62px;height:62px;padding:11px;border-width:4px;border-radius:50%;background:var(--cork);display:none;animation:film-beat 1.4s ease-in-out infinite}
#film .loud svg{display:block;width:100%;height:100%}
#film small{font-size:14px;font-weight:600;opacity:.85}
#film .turn{display:none}
#film .note{position:absolute;left:0;right:0;bottom:calc(84px + env(safe-area-inset-bottom));text-align:center;font-size:17px;text-shadow:0 2px 4px #000;pointer-events:none}
#film .call{position:absolute;left:0;right:0;bottom:calc(4vh + env(safe-area-inset-bottom));display:flex;justify-content:center;pointer-events:none;opacity:0}
#film .sign{position:relative;white-space:nowrap;text-align:center;border:4px solid var(--ink);box-shadow:5px 9px 0 #14070366}
#film .sign b{display:block;font-weight:800}
#film .call.ready .sign{font-size:min(clamp(19px,3.4vh + .5vw,38px),5.6vw);padding:.5em 1.7em;border-radius:6px;background:repeating-linear-gradient(178deg,transparent 0 11px,#0000001f 11px 13px,transparent 13px 29px,#ffffff1a 29px 31px),var(--wood);-webkit-text-stroke:.2em var(--ink);paint-order:stroke fill;letter-spacing:.04em;animation:film-beat 1.4s ease-in-out infinite}
#film .call.ready .sign::before,#film .call.ready .sign::after{content:"";position:absolute;top:50%;left:.45em;width:8px;height:8px;margin-top:-6px;border:2px solid var(--ink);border-radius:50%;background:#b9bcc4;box-shadow:1px 2px 0 #00000059}
#film .call.ready .sign::after{left:auto;right:.45em}
#film .call.ready i{display:none}
#film .call.busy .sign{min-width:min(78vw,320px);font-size:17px;padding:12px 20px 14px;border-radius:16px;background:var(--paper);color:var(--ink)}
#film .call i{display:block;height:14px;margin-top:8px;overflow:hidden;border:3px solid var(--ink);border-radius:99px;background:#ecd9ab}
#film .call u{display:block;height:100%;background:var(--green)}
#film .call.waiting u{background:repeating-linear-gradient(115deg,var(--green) 0 10px,#57b36b 10px 20px);width:200%;animation:film-stripes .8s linear infinite}
#film[data-part=film] .round,#film[data-part=film] .still{opacity:0}
#film.asking .card{display:flex}
#film.silent:not(.asking)[data-part=film] .loud{display:block}
#film:not([data-part=film]) :is(.main,.skip,.note){opacity:0;pointer-events:none}
#film[data-part=title] .call{opacity:1}
#film.gone{background:none;pointer-events:none}
#film.gone>:not(.thrown,.plak){opacity:0;transition-duration:.18s}
#film .thrown,#film .plak{position:absolute;left:50%;top:50%;display:none;transition:none;pointer-events:none}
#film::after{content:"";position:absolute;inset:0;background:#fff3d6;opacity:0;pointer-events:none}
#film.gone::after{animation:film-flash .2s ease-out both}
#film .thrown{height:80vmax;margin:-40vmax 0 0 -16.3vmax}
#film .plak{width:min(94vw,130vh);transform:translate(-50%,-50%) scale(0)}
#film[data-part=leaving] .thrown{display:block;animation:film-throw .46s cubic-bezier(.45,0,.9,.6) both}
#film.gone .thrown{animation:film-past .22s linear both}
#film.gone .plak{display:block;animation:film-plak .62s both}
@media (orientation:portrait) and (pointer:coarse){#film .turn{display:block}}
@media (prefers-reduced-motion:reduce){#film :is(.start,.loud,.sign,u){animation:none!important}#film :is(.thrown,.plak){display:none!important}#film.gone::after{animation:none}}
@keyframes film-stripes{from{translate:-28px 0}}
@keyframes film-flash{from{opacity:.7}}
@keyframes film-beat{50%{transform:scale(1.05)}}
@keyframes film-throw{from{transform:translate(70vw,60vh) rotate(-500deg) scale(.10)}to{transform:none}}
@keyframes film-past{from{transform:none}to{transform:translate(-30vw,-20vh) rotate(60deg) scale(1.9);opacity:0}}
@keyframes film-plak{0%{transform:translate(-50%,-50%) rotate(-8deg) scale(.4)}18%{transform:translate(-50%,-50%) rotate(-8deg) scale(1.12)}30%,70%{transform:translate(-50%,-50%) rotate(-8deg);opacity:1}100%{transform:translate(-50%,-50%) rotate(-8deg) scale(1.06);opacity:0}}`;
    page = document.createElement("div");
    page.id = "film";
    const tag = "playsinline webkit-playsinline disablepictureinpicture disableremoteplayback";
    page.innerHTML = `<div class="still"></div><video class="round" loop muted ${tag}></video><video class="main" ${tag}></video>
<div class="card"><img src="index.png" alt="Lempar Sandal"><button class="start">KETUK UNTUK MULAI</button>
<small class="turn">Putar HP-mu biar filmnya lebih besar</small><small>Film pembuka 1 menit, bersuara, ada kilatan cahaya</small></div>
<div class="call"><span class="sign"><b></b><i><u></u></i></span></div><div class="note" hidden></div>
<button class="loud" aria-label="Ketuk untuk suara" title="Ketuk untuk suara"><svg viewBox="0 0 40 40" fill="#fff3d6" stroke="#2a1a12" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"><path d="M5 15h7l10-9v28l-10-9H5z"/><path fill="none" stroke-width="4" d="M27 15l10 10M37 15L27 25"/></svg></button><button class="skip">Lewati ›</button>
<img class="thrown" src="sandal.webp" alt=""><img class="plak" src="plak.webp" alt="">`;
    document.head.append(style);
    video = page.querySelector(".main");
    round = page.querySelector(".round");
    note = page.querySelector(".note");
    call = page.querySelector(".call");
    page.querySelector(".skip").onclick = (e) => { e.stopPropagation(); wake(); title(); };
    page.onclick = tap;
    video.onplaying = () => say("");
    video.ontimeupdate = () => {
      if (!video.src || film.part !== "film") return;
      say("");
      if (video.currentTime > ENOUGH) remember();
      if (video.currentTime > 25) ready(); // in good time for the end
    };
    video.onwaiting = () => { if (video.currentTime && !video.ended) say("Memuat film…"); };
    video.onerror = smaller;
    video.onended = title;
    round.onerror = () => { // without it the still picture does
      if (round.dataset.copy !== "540") ready("540");
    };
  }

  function show(part) {
    film.part = part;
    page.dataset.part = part;
    since = performance.now();
  }

  function say(text) {
    note.textContent = text;
    note.hidden = !text;
  }

  function tap() {
    wake();
    if (film.part === "title") enter();
    else if (film.part !== "film") return;
    else if (page.classList.contains("asking")) start(true);
    else if (video.muted) loud();
  }

  // Nothing of this reaches the game, which listens to the whole window.
  function key(e) {
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    e.stopImmediatePropagation();
    if (e.type !== "keydown" || e.repeat || /^(Shift|CapsLock|Audio|Tab)/.test(e.key)) return;
    e.preventDefault();
    if (e.key === "Escape" && film.part === "film") { wake(); title(); }
    else tap();
  }

  async function open(part) {
    if (film.part) return;
    if (!page) build();
    page.classList.remove("gone", "asking", "silent");
    say("");
    show(part);
    document.body.append(page);
    for (const kind of ["keydown", "keyup"]) window.addEventListener(kind, key, true);
    document.addEventListener("visibilitychange", away);
    watch = setInterval(look, 200);
    look();
    if (part === "film") say("Memuat film…");
    sizes = await choose();
    film.copy = sizes[0];
    if (film.part === "title") { ready(); round.play().catch(() => {}); }
    if (film.part !== "film") return;
    load(0);
    start(false);
  }

  function load(at) {
    film.copy = sizes.shift();
    moved = performance.now();
    video.volume = 1;
    video.preload = "auto";
    video.src = FROM + "intro" + NUMBER + film.copy + ".mp4";
    if (at) video.currentTime = at;
  }

  // With sound if the browser lets a page do that by itself, else without; and if not
  // even that (a phone saving its battery), a card asks for a tap.
  async function start(tapped) {
    page.classList.remove("asking", "silent");
    moved = performance.now();
    for (const muted of tapped ? [false] : [false, true]) {
      video.muted = muted;
      try {
        await video.play();
        page.classList.toggle("silent", muted);
        return;
      } catch (e) {
        if (e.name !== "NotAllowedError") return; // a broken copy: see smaller()
      }
    }
    if (film.part !== "film") return;
    say("");
    page.classList.add("asking");
  }

  function loud() {
    video.muted = false;
    page.classList.remove("silent");
    if (video.currentTime < 6) video.currentTime = 0;
    video.play().catch(() => {});
  }

  // Broken or too slow: the next copy, from the same moment. Without one, the title.
  function smaller() {
    if (film.part !== "film" || !video.getAttribute("src")) return;
    if (!sizes.length) { title(); return; }
    load(video.currentTime);
    if (page.classList.contains("asking")) return;
    say("Memuat film…");
    video.play().catch(() => {});
  }

  function ready(copy = film.copy) {
    // By touch the round waits for the game: decoding it while the maps are drawn is too much.
    if (coarse && !window.lsWarm) return;
    if (!copy || round.dataset.copy && copy !== "540" || round.dataset.copy === copy) return;
    round.dataset.copy = copy;
    round.preload = "auto";
    round.src = FROM + "title" + NUMBER + copy + ".mp4";
    if (film.part === "title") round.play().catch(() => {});
  }

  function title() {
    if (film.part !== "film") return;
    remember();
    page.classList.remove("asking");
    ready();
    round.play().catch(() => {});
    // The film's last picture stays until the round, which goes on from it, is moving.
    const went = () => {
      if (film.part !== "film") return;
      show("title");
      look();
      quieter();
    };
    if (!video.ended || round.readyState > 2) went();
    else { round.onplaying = went; setTimeout(went, 1500); }
  }

  // The film's sound fades under the title's music; then its memory is given back.
  function quieter() {
    if (film.part === "film") return;
    if (video.paused || video.volume < 0.1) { empty(video); return; }
    video.volume -= 0.08;
    setTimeout(quieter, 40);
  }

  function empty(one) {
    one.pause();
    one.removeAttribute("src");
    one.load();
  }

  // Looked at a few times a second: is the film moving, is the game ready?
  function look() {
    if (film.part === "film") {
      const waits = document.hidden || video.paused || page.classList.contains("asking");
      // The game starting up can hold this script for seconds while the film plays on.
      const now = performance.now();
      if (waits || video.currentTime !== reached || now - looked > 1000) moved = now;
      reached = video.currentTime;
      looked = now;
      if (now - moved > PATIENCE) smaller();
      return;
    }
    const trouble = document.getElementById("status-notice");
    if (trouble && trouble.style.display === "block") { close(); return; }
    const bar = document.getElementById("status-progress");
    const share = bar && bar.max > 1 ? Math.round(bar.value / bar.max * 100) : 100;
    const text = window.lsWarm ? (coarse ? "KETUK DI MANA SAJA" : "KLIK DI MANA SAJA")
      : share < 100 ? `Memuat permainan… ${share}%` : "Menyiapkan lapangan…";
    const words = call.querySelector("b");
    if (words.textContent !== text) words.textContent = text;
    // Downloading has a share to show; drawing the maps afterwards does not.
    const waiting = !window.lsWarm && share >= 100;
    call.querySelector("u").style.width = waiting ? "" : share + "%";
    call.className = "call " + (window.lsWarm ? "ready" : waiting ? "busy waiting" : "busy");
    if (window.lsWarm && !round.dataset.copy) ready();
  }

  // A phone call or another tab: the film waits.
  function away() {
    const one = film.part === "film" ? video : round;
    if (document.hidden) { one.pause(); return; }
    moved = performance.now();
    if (film.part === "film" && !page.classList.contains("asking")) video.play().catch(() => page.classList.add("asking"));
    else if (film.part === "title") round.play().catch(() => {});
  }

  // A sandal is thrown at the screen, and where it lands is the menu.
  function enter() {
    if (!window.lsWarm || performance.now() - since < 600) return; // still loading, or tapped twice
    show("leaving");
    setTimeout(close, calm ? 60 : 440);
  }

  function close() {
    film.part = "";
    film.copy = "";
    clearInterval(watch);
    for (const kind of ["keydown", "keyup"]) window.removeEventListener(kind, key, true);
    document.removeEventListener("visibilitychange", away);
    page.classList.add("gone");
    setTimeout(() => {
      if (film.part) return;
      page.remove();
      empty(video);
      empty(round);
      delete round.dataset.copy;
      document.getElementById("canvas")?.focus();
    }, 650);
  }

  const asked = new URLSearchParams(location.search);
  const part = asked.get("film") === "1" ? "film" : asked.has("room") || asked.get("film") === "0" || window.lsLight ? "" : recall() ? "title" : "film";
  if (part) {
    if (document.body) open(part);
    else addEventListener("DOMContentLoaded", () => open(part));
  }
})();
