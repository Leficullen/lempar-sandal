// Many phones have three dots or more to a point. Two are plenty, and less than
// half the work, which keeps the phone cooler. The game asks for this number.
if (matchMedia("(pointer: coarse)").matches && window.devicePixelRatio > 2) {
  Object.defineProperty(window, "devicePixelRatio", { get: () => 2, configurable: true });
}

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
