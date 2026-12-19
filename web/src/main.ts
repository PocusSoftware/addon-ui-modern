declare const __PREVIEW__: boolean;
type Packet = { action: string; data: unknown };
let receive: ((packet: Packet) => void) | undefined;
let queue: Packet[] | undefined;

const host = (window as Window & { GetParentResourceName?: () => string }).GetParentResourceName;
function applyScale(percent: unknown) {
  if (typeof percent === "number" && percent >= 70 && percent <= 110) {
    document.documentElement.style.setProperty("--ui-scale", String(percent / 100));
  }
}

let retry: number | undefined;
let connecting = false;
async function connect() {
  if (!host || connecting) return;
  connecting = true;
  clearTimeout(retry);
  const controller = new AbortController();
  const timeout = window.setTimeout(() => controller.abort(), 2500);
  try {
    const response = await fetch("https://" + host() + "/modernReady", {
      method: "POST",
      body: "{}",
      signal: controller.signal,
      headers: { "Content-Type": "application/json" },
    });
    const state = response.ok && await response.json();
    if (!state?.ready) throw new Error("NUI not ready");
    applyScale(state.scale);
  } catch {
    retry = window.setTimeout(connect, 1000);
  } finally {
    clearTimeout(timeout);
    connecting = false;
  }
}

window.addEventListener("message", ({ data }) => {
  if (data?.pocus !== "modern") return;
  if (data.action === "probe") return void connect();
  if (data.action === "scale") return applyScale(data.data);
  if (receive) return receive(data);
  if (queue) {
    queue.push(data);
    return;
  }
  if (!data.data || (Array.isArray(data.data) && !data.data.length)) return;
  queue = [data];
  import("./hud").then((hud) => {
    receive = hud.receive;
    queue?.forEach(receive);
    queue = undefined;
  }).catch((error) => {
    queue = undefined;
    console.error("Could not load Pocus HUD", error);
  });
});
if (host) {
  void connect();
} else if (__PREVIEW__) {
  Promise.all([import("./hud"), import("./preview")]).then(([hud, demo]) => {
    receive = hud.receive;
    demo.preview(receive);
  });
}
