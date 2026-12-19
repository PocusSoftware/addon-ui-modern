declare const __PREVIEW__: boolean;
type Packet = { action: string; data: unknown };
let receive: ((packet: Packet) => void) | undefined;
let queue: Packet[] | undefined;

const host = (window as Window & { GetParentResourceName?: () => string }).GetParentResourceName;
window.addEventListener("message", ({ data }) => {
  if (data?.pocus !== "modern") return;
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
  const ready = (tries: number): void => {
    fetch("https://" + host() + "/modernReady", {
      method: "POST",
      body: "{}",
      headers: { "Content-Type": "application/json" },
    }).catch(() => {
      if (tries > 0) setTimeout(() => ready(tries - 1), 500);
    });
  };
  ready(10);
} else if (__PREVIEW__) {
  Promise.all([import("./hud"), import("./preview")]).then(([hud, demo]) => {
    receive = hud.receive;
    demo.preview(receive);
  });
}
