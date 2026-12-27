// Demonstração: arrastar uma foto até o ícone da barra, como no app. Nada é enviado de verdade.
document.documentElement.classList.add("js");
const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const still = matchMedia("(prefers-reduced-motion: reduce)").matches;

const picture = (i) => {
  const sky = ["#9fd0e8", "#f4c48a", "#c9d8b0", "#d8c1e0", "#8fb8c9", "#f0b3a0"][i % 6];
  const land = ["#2f6f63", "#7a4a2b", "#4d7a3a", "#5a4b7a", "#27506b", "#8a3f35"][i % 6];
  return `<svg viewBox="0 0 40 40" aria-hidden="true"><rect width="40" height="40" fill="${sky}"/><circle cx="${10 + (i % 4) * 7}" cy="11" r="4" fill="#fff"/><path d="M0 ${30 - (i % 3) * 3} L${12 + (i % 5) * 2} ${18 + (i % 4)} L24 ${28 - (i % 2) * 4} L32 ${21 + (i % 3)} L40 28 V40 H0Z" fill="${land}"/></svg>`;
};
const STACK = '<rect x="3" y="8" width="18" height="12" rx="2.5" fill="none" stroke="#fff" stroke-width="1.8"/><path d="M5.5 5.2h13M8 2.6h8" stroke="#fff" stroke-width="1.8"/><path fill="#fff" d="m6 18 4.5-5 3 3 2-2 3 4Z"/>';
const RING = '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#fff" stroke-width="2.2" opacity=".35"/><path d="M12 3.5a8.5 8.5 0 0 1 8 11" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M12 16V8.5M9 11l3-3 3 3" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/>';

/* ---------- herói: fotos soltas e o ícone que as recebe ---------- */
const table = $("#table"), photos = $("#photos"), target = $("#target"), chest = $("#chest");
const glyph = $("#glyph"), status = $("#status"), total = $("#total");
// Posição em fração da área, para servir em qualquer largura. O meio de baixo é do baú.
const SPOTS = [[0.03, 0.06, -8], [0.24, 0.14, 5], [0.45, 0.04, -3], [0.66, 0.15, 9], [0.8, 0.02, -6], [0.04, 0.42, 7], [0.76, 0.44, -9], [0.08, 0.7, -4], [0.76, 0.7, 6]];
let count = 4020, saved = 1284, busy;
glyph.innerHTML = STACK;
total.textContent = saved.toLocaleString("pt-BR");

function scatter() {
  photos.innerHTML = SPOTS.map((_, i) => `<div class="ph" data-i="${i}">${picture(i)}</div>`).join("");
  place();
}
function place() {
  $$(".ph:not(.gone)", photos).forEach((el) => {
    const [x, y, turn] = SPOTS[el.dataset.i];
    el.style.left = `${x * (photos.clientWidth - el.offsetWidth * 0.1)}px`;
    el.style.left = `${Math.min(x * photos.clientWidth, photos.clientWidth - el.offsetWidth - 6)}px`;
    el.style.top = `${y * photos.clientHeight}px`;
    el.style.transform = `rotate(${turn}deg)`;
  });
}
function send(el) {
  if (el.classList.contains("gone")) return;
  const a = target.getBoundingClientRect(), b = photos.getBoundingClientRect();
  el.classList.remove("drag");
  el.style.left = `${a.left + a.width / 2 - b.left - el.offsetWidth / 2}px`;
  el.style.top = `${a.top + a.height / 2 - b.top - el.offsetHeight / 2}px`;
  el.style.transform = "scale(.1)";
  el.classList.add("gone");
  target.classList.remove("over");
  glyph.innerHTML = RING;
  const name = `IMG_${++count}.HEIC`;
  status.textContent = `Guardando ${name}`;
  clearTimeout(busy);
  busy = setTimeout(() => {
    glyph.innerHTML = STACK;
    status.textContent = `${name} guardada`;
    total.textContent = (++saved).toLocaleString("pt-BR");
    chest.classList.add("gulp");
    setTimeout(() => chest.classList.remove("gulp"), 200);
    if (!$(".ph:not(.gone)", photos)) setTimeout(scatter, 900);
  }, still ? 0 : 500);
}

let touched = false, held, grab;
const over = (x, y) => {
  // A barra inteira perto do ícone aceita, para funcionar bem no dedo.
  const r = target.getBoundingClientRect();
  return Math.abs(x - (r.left + r.width / 2)) < 60 && y < r.bottom + 30;
};
photos.addEventListener("pointerdown", (e) => {
  held = e.target.closest(".ph");
  if (!held) return;
  touched = true;
  const r = held.getBoundingClientRect();
  grab = [e.clientX - r.left, e.clientY - r.top];
  held.classList.add("drag");
  held.setPointerCapture(e.pointerId);
});
photos.addEventListener("pointermove", (e) => {
  if (!held) return;
  const b = photos.getBoundingClientRect();
  held.style.left = `${e.clientX - b.left - grab[0]}px`;
  held.style.top = `${e.clientY - b.top - grab[1]}px`;
  target.classList.toggle("over", over(e.clientX, e.clientY));
});
photos.addEventListener("pointerup", (e) => {
  if (!held) return;
  const el = held;
  held = undefined;
  el.classList.remove("drag");
  const [x, y] = SPOTS[el.dataset.i];
  const b = photos.getBoundingClientRect();
  const moved = Math.hypot(e.clientX - b.left - grab[0] - x * b.width, e.clientY - b.top - grab[1] - y * b.height);
  // Soltar no ícone envia; um clique sem arrastar também.
  if (over(e.clientX, e.clientY) || moved < 24) return send(el);
  target.classList.remove("over");
  place();
});
photos.addEventListener("pointercancel", () => { held?.classList.remove("drag"); held = undefined; place(); });
scatter();
addEventListener("resize", place);
if (!still) {
  setInterval(() => {
    if (touched) return;
    const left = $$(".ph:not(.gone)", photos);
    if (left.length) send(left[Math.floor(Math.random() * left.length)]);
  }, 2100);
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
