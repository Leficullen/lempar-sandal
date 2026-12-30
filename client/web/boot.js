// Many phones have three dots or more to a point. Two are plenty, and less than
// half the work, which keeps the phone cooler. The game asks for this number.
if (matchMedia("(pointer: coarse)").matches && window.devicePixelRatio > 2) {
  Object.defineProperty(window, "devicePixelRatio", { get: () => 2, configurable: true });
}

// An iPhone or iPad short of graphics memory takes the game's picture away, and the engine
// cannot get it back. The page then loads again, once, the light way: no film, nothing drawn
// ahead, the lowest graphics. A second loss gets the engine's own message.
window.lsLight = false;
try { window.lsLight = sessionStorage.getItem("lempar.light") === "1"; } catch { /* no storage */ }
window.addEventListener("webglcontextlost", (e) => {
  if (window.lsLight) return;
  try { sessionStorage.setItem("lempar.light", "1"); } catch { return; } // or it would loop
  e.stopImmediatePropagation();
  location.reload();
}, true); // before the engine's listener

// Loads the Go match simulation used for solo play.
window.lsReady = false;
window.lsError = "";
(async () => {
  try {
    const go = new Go();
    const res = await fetch("lempar.wasm");
    if (!res.ok) throw new Error("lempar.wasm: HTTP " + res.status);
    const { instance } = await WebAssembly.instantiate(await res.arrayBuffer(), go.importObject);
    go.run(instance);
    window.lsReady = true;
  } catch (e) {
    window.lsError = String(e);
    console.error(e);
  }
})();
