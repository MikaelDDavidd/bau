// Demonstração: arrastar uma foto até o ícone da barra, como no app. Nada é enviado de verdade.
document.documentElement.classList.add("js");
const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const still = matchMedia("(prefers-reduced-motion: reduce)").matches;

// Nove cenas desenhadas, para cada "foto" ser diferente.
const SCENES = [
  ["#9fd0e8", '<circle cx="30" cy="10" r="5" fill="#fff6c9"/><path d="M0 24h40v16H0Z" fill="#2b7fa6"/><path d="M0 30c8-3 14 2 22 0s12-3 18 0v10H0Z" fill="#e9cf9a"/>'],
  ["#f4c48a", '<circle cx="20" cy="22" r="8" fill="#fff0d0"/><path d="M0 30 12 16l9 10 7-7 12 13v8H0Z" fill="#7a4a2b"/>'],
  ["#f3d9e4", '<rect x="9" y="22" width="22" height="12" rx="2" fill="#c65b7c"/><rect x="9" y="22" width="22" height="4" fill="#fff"/><path d="M20 13v9" stroke="#3b6ea8" stroke-width="2.5"/><path d="M20 7c3 3 2 6 0 6s-3-3 0-6Z" fill="#f59f00"/><path d="M4 34h32v6H4Z" fill="#8a5a3b"/>'],
  ["#c9d8b0", '<path d="M10 16 13 8l5 6h4l5-6 3 8c2 3 2 7 0 10-2 4-6 6-10 6s-8-2-10-6c-2-3-2-7 0-10Z" fill="#3a2b22"/><circle cx="16" cy="21" r="2" fill="#ffd60a"/><circle cx="24" cy="21" r="2" fill="#ffd60a"/><path d="M0 32h40v8H0Z" fill="#7b9a57"/>'],
  ["#232b4a", '<circle cx="31" cy="9" r="4" fill="#f4f1d8"/><path d="M3 40V20h9v20Zm11 0V13h10v27Zm12 0V23h11v17Z" fill="#0f1428"/><path d="M6 24h3v3H6Zm12-6h3v3h-3Zm0 8h3v3h-3Zm12 2h3v3h-3Z" fill="#ffd166"/>'],
  ["#d8ecf2", '<path d="M0 26h40v14H0Z" fill="#6f9e4c"/><circle cx="11" cy="23" r="5" fill="#f06292"/><circle cx="23" cy="28" r="5" fill="#ffd54f"/><circle cx="32" cy="20" r="5" fill="#ba68c8"/><circle cx="11" cy="23" r="1.6" fill="#fff"/><circle cx="23" cy="28" r="1.6" fill="#fff"/><circle cx="32" cy="20" r="1.6" fill="#fff"/>'],
  ["#8fb8c9", '<path d="M0 24h40v16H0Z" fill="#4d7a3a"/><path d="M16 24h8l8 16H8Z" fill="#4a4a52"/><path d="M20 27v3m0 3v4" stroke="#fff" stroke-width="1.5"/>'],
  ["#f0b3a0", '<ellipse cx="20" cy="15" rx="9" ry="11" fill="#c0392b"/><ellipse cx="20" cy="15" rx="3.5" ry="11" fill="#f4d35e"/><path d="m15 24 3 7m7-7-3 7" stroke="#6b4423"/><rect x="17" y="31" width="6" height="5" rx="1" fill="#6b4423"/>'],
  ["#e8ddd0", '<path d="M0 28h40v12H0Z" fill="#9c6b45"/><path d="M11 17h16v9a6 6 0 0 1-6 6h-4a6 6 0 0 1-6-6Z" fill="#fff"/><path d="M27 19h3a3.5 3.5 0 0 1 0 7h-3" fill="none" stroke="#fff" stroke-width="2.5"/><path d="M13 19h12v3H13Z" fill="#7a4a2b"/><path d="M16 12c-2-2 2-3 0-6m7 6c-2-2 2-3 0-6" fill="none" stroke="#9c6b45" stroke-width="1.5"/>']
];
const picture = (i) => {
  const [sky, scene] = SCENES[i % SCENES.length];
  return `<svg viewBox="0 0 40 40" aria-hidden="true"><rect width="40" height="40" fill="${sky}"/>${scene}</svg>`;
};
const STACK = '<rect x="3" y="8" width="18" height="12" rx="2.5" fill="none" stroke="#fff" stroke-width="1.8"/><path d="M5.5 5.2h13M8 2.6h8" stroke="#fff" stroke-width="1.8"/><path fill="#fff" d="m6 18 4.5-5 3 3 2-2 3 4Z"/>';
const RING = '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#fff" stroke-width="2.2" opacity=".35"/><path d="M12 3.5a8.5 8.5 0 0 1 8 11" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M12 16V8.5M9 11l3-3 3 3" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/>';

/* ---------- herói: fotos soltas, o baú que abre a tampa e o painel do app ---------- */
const table = $("#table"), photos = $("#photos"), target = $("#target");
const chests = [$("#chest"), $("#front")];
const glyph = $("#glyph"), status = $("#status"), total = $("#total"), title = $("#title"), recent = $("#recent"), prog = $("#prog");
// Posição em fração da área, fora do baú, que fica embaixo à esquerda (no meio, no celular).
const WIDE = [[0.04, 0.05, -8], [0.22, 0.13, 6], [0.4, 0.03, -3], [0.36, 0.3, 9], [0.06, 0.29, 5], [0.61, 0.46, -7], [0.8, 0.45, 8], [0.63, 0.66, -4], [0.82, 0.63, 6]];
const NARROW = [[0.03, 0.02, -8], [0.27, 0.1, 6], [0.52, 0.01, -3], [0.74, 0.11, 9], [0.02, 0.24, 5], [0.38, 0.25, -6], [0.74, 0.31, -9], [0.03, 0.43, -4], [0.75, 0.5, 6]];
const spots = () => (table.clientWidth <= 540 ? NARROW : WIDE);
let count = 4020, saved = 1284, busy, shut;
const done = [1, 4, 6];
glyph.innerHTML = STACK;

function list() {
  recent.innerHTML = done.slice(-3).reverse().map((i) => `<li>${picture(i)}<span>IMG_${4017 + i}.HEIC</span></li>`).join("");
}
function scatter() {
  photos.innerHTML = WIDE.map((_, i) => `<div class="ph" data-i="${i}">${picture(i)}</div>`).join("");
  place();
}
function place() {
  $$(".ph:not(.gone)", photos).forEach((el) => {
    const [x, y, turn] = spots()[el.dataset.i];
    el.style.left = `${Math.min(x * photos.clientWidth, photos.clientWidth - el.offsetWidth - 8)}px`;
    el.style.top = `${y * photos.clientHeight}px`;
    el.style.transform = `rotate(${turn}deg)`;
  });
}
const openLid = () => { clearTimeout(shut); table.classList.add("open"); };
function send(el) {
  if (el.classList.contains("gone")) return;
  openLid();
  const c = $("#front").getBoundingClientRect(), b = photos.getBoundingClientRect();
  el.classList.remove("drag");
  el.style.left = `${c.left + c.width / 2 - b.left - el.offsetWidth / 2}px`;
  el.style.top = `${c.top + c.height * 0.62 - b.top - el.offsetHeight / 2}px`;
  el.style.transform = "scale(.6) rotate(4deg)";
  el.classList.add("gone");
  target.classList.remove("over");
  glyph.innerHTML = RING;
  const kind = Number(el.dataset.i), name = `IMG_${++count}.HEIC`;
  status.textContent = `Guardando ${name}`;
  title.textContent = `Guardando ${name}`;
  prog.animate([{ transform: "scaleX(0)" }, { transform: "scaleX(1)" }], { duration: 650, fill: "forwards" });
  clearTimeout(busy);
  busy = setTimeout(() => {
    glyph.innerHTML = STACK;
    status.textContent = `${name} guardada`;
    title.textContent = "Tudo guardado";
    total.textContent = (++saved).toLocaleString("pt-BR");
    done.push(kind);
    list();
    chests.forEach((el) => { el.classList.remove("gulp"); void el.offsetWidth; el.classList.add("gulp"); });
    shut = setTimeout(() => table.classList.remove("open"), 250);
    if (!$(".ph:not(.gone)", photos)) setTimeout(scatter, 900);
  }, still ? 0 : 650);
}

let touched = false, held, grab, start;
/** O ícone da barra e o baú recebem a foto. */
const over = (x, y) => {
  const i = target.getBoundingClientRect(), c = $("#front").getBoundingClientRect();
  const icon = Math.abs(x - (i.left + i.width / 2)) < 60 && y < i.bottom + 30;
  return icon || (x > c.left && x < c.right && y > c.top && y < c.bottom);
};
photos.addEventListener("pointerdown", (e) => {
  held = e.target.closest(".ph");
  if (!held) return;
  touched = true;
  const r = held.getBoundingClientRect();
  grab = [e.clientX - r.left, e.clientY - r.top];
  start = [e.clientX, e.clientY];
  held.classList.add("drag");
  held.setPointerCapture(e.pointerId);
});
photos.addEventListener("pointermove", (e) => {
  if (!held) return;
  const b = photos.getBoundingClientRect();
  held.style.left = `${e.clientX - b.left - grab[0]}px`;
  held.style.top = `${e.clientY - b.top - grab[1]}px`;
  const hit = over(e.clientX, e.clientY);
  target.classList.toggle("over", hit);
  hit ? openLid() : table.classList.remove("open");
});
photos.addEventListener("pointerup", (e) => {
  if (!held) return;
  const el = held;
  held = undefined;
  el.classList.remove("drag");
  // Soltar no ícone ou no baú envia; um clique sem arrastar também.
  if (over(e.clientX, e.clientY) || Math.hypot(e.clientX - start[0], e.clientY - start[1]) < 8) return send(el);
  target.classList.remove("over");
  table.classList.remove("open");
  place();
});
photos.addEventListener("pointercancel", () => { held?.classList.remove("drag"); held = undefined; place(); });
scatter();
list();
addEventListener("resize", place);
if (!still) {
  setInterval(() => {
    if (touched) return;
    const left = $$(".ph:not(.gone)", photos);
    if (left.length) send(left[Math.floor(Math.random() * left.length)]);
  }, 2300);
}

/* ---------- a fila de envio ---------- */
const QUEUE = [["IMG_4018.HEIC", "já está no servidor"], ["IMG_4019.MOV", "enviada"], ["IMG_4020.HEIC", "já está no servidor"], ["Viagem/praia.jpg", "enviada"], ["IMG_4021.HEIC", "enviada"]];
const queue = $("#queue");
queue.innerHTML = QUEUE.map(([n], i) => `<li>${picture(i + 2)}<span>${n}</span><em>na fila</em><u><i></i></u></li>`).join("");
const rows = $$("li", queue);
function step(k) {
  rows.forEach((li, i) => {
    const done = i < k, now = i === k, known = QUEUE[i][1].startsWith("já");
    $("em", li).textContent = done ? QUEUE[i][1] : now ? "conferindo" : "na fila";
    $("i", li).style.transform = `scaleX(${done && !known ? 1 : now && !known ? 0.5 : 0})`;
  });
}

/* ---------- limpeza, com os mesmos passos do app ---------- */
const PLANS = { all: [1284, "9,4 GB"], month: [1102, "7,8 GB"], year: [640, "4,1 GB"] };
const age = $("#age"), fav = $("#fav"), result = $("#result"), go = $("#go"), cancel = $("#cancel");
let phase = "ready";
const items = () => PLANS[age.value][0] - (fav.checked ? 36 : 0);
function clean(next) {
  phase = next;
  const n = items().toLocaleString("pt-BR"), size = PLANS[age.value][1];
  result.innerHTML = {
    ready: `<b>Já guardado no servidor</b><p>App Fotos: ${n} itens, ${size}</p>`,
    ask: `<b>Limpar ${n} itens do Mac?</b><p>O servidor passa a ter a única cópia. Fotos ficam 30 dias em Apagados Recentemente; arquivos vão para o Lixo.</p>`,
    done: `<b>${size} liberados</b><p>${n} itens confirmados no servidor e movidos para Apagados Recentemente.</p>`
  }[next];
  go.textContent = next === "ask" ? "Limpar" : next === "done" ? "Ver de novo" : "Limpar…";
  go.classList.toggle("red", next !== "done");
  cancel.hidden = next !== "ask";
}
go.addEventListener("click", () => clean({ ready: "ask", ask: "done", done: "ready" }[phase]));
cancel.addEventListener("click", () => clean("ready"));
age.addEventListener("change", () => clean("ready"));
fav.addEventListener("change", () => clean("ready"));
clean("ready");

/* ---------- entrada por rolagem ---------- */
const visible = new Set();
const watch = new IntersectionObserver((entries) => entries.forEach((e) => {
  if (e.isIntersecting) e.target.classList.add("in");
  e.isIntersecting ? visible.add(e.target) : visible.delete(e.target);
}), { threshold: 0.2 });
$$(".reveal").forEach((el) => watch.observe(el));
if (still) {
  step(QUEUE.length);
} else {
  let k = 0;
  step(0);
  setInterval(() => {
    if (!visible.has($(".queue"))) return;
    k = (k + 1) % (QUEUE.length + 3);
    step(k);
  }, 900);
}
addEventListener("scroll", () => $(".top").classList.toggle("scrolled", scrollY > 8), { passive: true });
