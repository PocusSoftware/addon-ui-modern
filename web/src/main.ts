import { mount } from "svelte";
import App from "./App.svelte";
import "./style.css";

const host = (window as Window & { GetParentResourceName?: () => string }).GetParentResourceName;
const app = mount(App, { target: document.body });
window.addEventListener("message", (e) => {
  if (e.data?.pocus === "modern") app.receive(e.data);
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
} else {
  import("./preview").then(({ preview }) => preview(app.receive));
}
