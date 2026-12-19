export function preview(receive: (event: { action: string; data: any }) => void) {
  const sky = document.createElement("div");
  sky.style.cssText =
    "position:fixed;inset:0;z-index:-1;background:radial-gradient(circle at 69% 50%,#fff5ce 0 4%,#ffb28866 4.2%,transparent 27%),linear-gradient(#192956,#79678e 34%,#ed9086 51%,#ffc697 60%,#7b6178 69%,#242944)";
  let seed = 150;
  const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const city = (base: number, scale: number, color: string) => {
    let rects = "";
    for (let x = -10; x < 1610;) {
      const w = 12 + rand() * 55;
      const h =
        scale * (24 + rand() * 80 + Math.max(0, 1 - Math.abs(x - 790) / 255) * rand() * 165);
      const y = base - h;
      rects +=
        '<path fill="' + color + '" d="M' + x + " " + base + "v-" + h + "h" + w + "v" + h + 'Z"/>';
      if (h > 115)
        rects +=
          '<rect fill="' +
          color +
          '" x="' +
          (x + w * 0.15) +
          '" y="' +
          (y - 10) +
          '" width="' +
          w * 0.7 +
          '" height="12"/>';
      for (let j = 6; j < h - 10; j += 10)
        for (let k = 5; k < w - 5; k += 8)
          if (rand() > 0.74)
            rects +=
              '<rect width="4" height="2" fill="#ffd7a0" opacity="' +
              rand() * 0.65 +
              '" x="' +
              (x + k) +
              '" y="' +
              (y + j) +
              '"/>';
      x += w - 1;
    }
    return rects;
  };
  sky.innerHTML =
    '<svg width="100%" height="100%" viewBox="0 0 1600 900" preserveAspectRatio="none"><path fill="#9e6875" d="M0 530L250 451L470 530L620 501L890 563L1050 526L1210 539L1420 466L1600 490V730H0Z"/>' +
    city(690, 1.15, "#654e6a") +
    city(755, 1.2, "#393951") +
    city(825, 1, "#22263d") +
    city(930, 1.35, "#141a2d") +
    "</svg>";
  document.body.prepend(sky);
  const send = (action: string, data: any) => receive({ action, data });
  const names = [
    "Gun Game",
    "Free for All",
    "Zombies",
    "Car Football",
    "Prop Hunt",
    "Sumo",
    "Tron",
  ];
  const rows = names.map((label, i) => ({ label, value: [8, 14, 4, 6, 9, 3, 5][i] + " players" }));
  let selected = 1;
  const menu = () => send("menu", { title: "Game modes", rows, selected });
  const title = () => names[selected - 1];
  function scene(n: string) {
    for (const action of ["menu", "board", "bars", "keys", "rank", "notice", "progress"])
      send(action, false);
    if (n === "1") menu();
    if (n === "2" || n === "3") {
      send("bars", [
        { role: "team", title: "Blue", value: "12", color: "#749afa" },
        { role: "team", title: "Red", value: "09", color: "#f37370" },
        { role: "round", title: "Round", value: "2 / 5" },
        { role: "time", title: "Time left", value: "03:42" },
      ]);
      send("keys", [
        { label: "Change team", value: "E" },
        { label: "Boost", value: "Shift" },
      ]);
      if (n === "2") {
        send("rank", { level: 24, percent: 65, xp: 24650, nextXp: 25000, money: 1450 });
        send("board", {
          me: 2,
          data: {
            title: title(),
            total: 6,
            pages: 1,
            rows: ["Mika", "enty", "Nova", "Vega", "Ash", "Ivy"].map((name, i) => ({
              name,
              level: 31 - ((i * 7) % 25),
              serverId: i + 1,
              text: 18 - i * 2 + " KOs",
            })),
          },
        });
      } else send("progress", { title: "Capturing zone", duration: 4500 });
    }
    const show = (kind: string, title: string, sub = "", color = "#83a8ff", detail = "") =>
      send("notice", { kind, title, sub, color, detail, duration: 4500 });
    if (n === "4") show("wasted", "Wasted", "Killed by Mika", "#ff7583");
    if (n === "5")
      show("result", "Victory", "+450 XP    ·    +$250", "#98baff", title() + "   /   #1");
    if (n === "6") show("midsized", "Round 2", "Round 2 of 5");
  }
  let timer = 0;
  window.onkeydown = (e) => {
    clearInterval(timer);
    if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      selected =
        ((selected - 1 + (e.key === "ArrowDown" ? 1 : -1) + rows.length) % rows.length) + 1;
      menu();
    } else if (e.key === "Enter" || e.key === "7") {
      scene("0");
      let i = 3;
      const step = () => {
        send("notice", { kind: "count", title: i || "GO", duration: 950 });
        if (i-- === 0) clearInterval(timer);
      };
      step();
      timer = window.setInterval(step, 1000);
    } else if (/^[0-6]$/.test(e.key) || e.key === "Escape") scene(e.key);
  };
  const help = document.createElement("div");
  help.style.cssText = "position:fixed;left:3.5%;bottom:3%;font-size:1.36vh;color:#e3e9fa";
  help.textContent =
    "1  Menu     ·     2  Scores     ·     3  HUD     ·     4  Death     ·     5  Result     ·     6  Round     ·     7  Countdown     ·     Esc  Clear";
  help.style.background = "#090d1bc9";
  help.style.padding = "1vh 1.5vh";
  help.style.borderRadius = ".65vh";
  document.body.append(help);
  menu();
}
