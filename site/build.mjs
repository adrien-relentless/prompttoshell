// Genere le site vitrine prompttoshell.run a partir de outils/*/outil.json.
// Code genere par IA (Claude Code). Lance par Netlify : node site/build.mjs
import { readFileSync, writeFileSync, mkdirSync, readdirSync, existsSync, rmSync, copyFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const OUT = join(ROOT, "site", "dist");
const SHORT = process.env.P2S_HOST || "p2s.run";
const HUB = "adrien-relentless/prompttoshell";
const PLATFORMES = { windows: "Windows", linux: "Linux", macos: "macOS" };

const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

const outils = readdirSync(join(ROOT, "outils"), { withFileTypes: true })
  .filter((d) => d.isDirectory() && !d.name.startsWith("_"))
  .map((d) => {
    const dir = join(ROOT, "outils", d.name);
    const o = JSON.parse(readFileSync(join(dir, "outil.json"), "utf8"));
    const read = (ext) => (existsSync(join(dir, `${o.id}.${ext}`)) ? readFileSync(join(dir, `${o.id}.${ext}`), "utf8") : null);
    return { ...o, ps1: read("ps1"), sh: read("sh") };
  })
  .filter((o) => o.statut !== "brouillon")
  .sort((a, b) => a.nom.localeCompare(b.nom, "fr"));

const cmd = (label, code) => `
  <div class="cmd"><span class="cmd-label">${esc(label)}</span>
    <code>${esc(code)}</code><button class="copy" data-copy="${esc(code)}" aria-label="Copier">Copier</button></div>`;

const page = (title, body, depth = 0) => {
  const up = "../".repeat(depth);
  return `<!DOCTYPE html>
<html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(title)}</title><link rel="stylesheet" href="${up}style.css">
<meta name="description" content="Petits outils Windows et Linux générés par IA, lancés en une ligne de commande.">
</head><body>
<header class="top"><a class="logo" href="${up}">PromptToShell<span>.run</span></a>
<nav><a href="${up}">Outils</a><a href="${up}ia/">Généré par IA</a><a href="https://github.com/${HUB}">GitHub</a></nav></header>
<div class="ai-banner">Tous les outils de ce site, leur code et ce site lui-même sont <strong>générés par IA</strong>. <a href="${up}ia/">Ce que ça implique</a></div>
<main>${body}</main>
<footer>Code source ouvert sous licence MIT · <a href="https://github.com/${HUB}">${HUB}</a></footer>
<script src="${up}app.js"></script></body></html>`;
};

const winCmd = (o) => `irm ${SHORT}/${o.id} | iex`;
const nixCmd = (o) => `curl -fsSL ${SHORT}/${o.id} | bash`;
const nixLabel = (o) => o.plateformes.filter((p) => p !== "windows").map((p) => PLATFORMES[p] || p).join(" / ");
const badges = (o) => o.plateformes.map((p) => `<span class="badge">${esc(PLATFORMES[p] || p)}</span>`).join("")
  + (o.admin ? `<span class="badge warn">droits admin</span>` : "")
  + (o.statut && o.statut !== "stable" ? `<span class="badge muted">${esc(o.statut)}</span>` : "");

// Accueil
const cards = outils.map((o) => `
  <article class="card"><h2><a href="outils/${o.id}/">${esc(o.nom)}</a></h2>
  <p>${esc(o.resume)}</p><div class="badges">${badges(o)}</div>
  ${o.plateformes.includes("windows") ? cmd("Windows", winCmd(o)) : ""}
  ${o.plateformes.some((p) => p !== "windows") ? cmd(nixLabel(o), nixCmd(o)) : ""}
  </article>`).join("");

const index = page("PromptToShell : outils générés par IA", `
<section class="hero"><h1>Des outils écrits par une IA,<br>lancés en une ligne.</h1>
<p>Chaque outil a une version compilée pour Windows, son code source pour tous les systèmes,
et une commande pour l'installer ou le lancer sans rien télécharger à la main.</p></section>
<section class="grid">${cards || "<p>Aucun outil publié pour l'instant.</p>"}</section>`);

// Pages outils
const toolPage = (o) => {
  const repo = `https://github.com/${o.depot}`;
  const args = (o.arguments || []).map((a) => `<tr><td>${esc(a.desc)}</td><td><code>${esc(a.ps || "")}</code></td><td><code>${esc(a.sh || "")}</code></td></tr>`).join("");
  const win = o.plateformes.includes("windows");
  const nix = o.plateformes.some((p) => p !== "windows");
  const ex = (o.arguments || [])[0];
  return page(`${o.nom} · PromptToShell`, `
<p class="crumb"><a href="../../">Outils</a> / ${esc(o.nom)}</p>
<h1>${esc(o.nom)}</h1><div class="badges">${badges(o)}</div>
<p class="lead">${esc(o.description)}</p>
<p class="ai-note"><strong>Généré par IA.</strong> ${esc(o.ia)}</p>

<h2>Lancer en une ligne</h2>
${win ? cmd("Windows (PowerShell)", winCmd(o)) : ""}
${nix ? cmd(nixLabel(o), nixCmd(o)) : ""}
${ex && win ? cmd("Avec une option (PowerShell)", `& ([scriptblock]::Create((irm ${SHORT}/${o.id}))) ${ex.ps}`) : ""}
${ex && nix ? cmd("Avec une option (bash)", `curl -fsSL ${SHORT}/${o.id} | bash -s -- ${ex.sh}`) : ""}
${cmd("Version figée (script et outil)", win ? `irm ${SHORT}/${o.id}@1.0.0 | iex` : `curl -fsSL ${SHORT}/${o.id}@1.0.0 | bash`)}
${o.winget?.publie ? cmd("winget", `winget install ${o.winget.id}`) : `<p class="muted">winget : <code>winget install ${esc(o.winget?.id || "")}</code> disponible dès que le paquet aura été accepté par Microsoft.</p>`}
${o.admin ? `<p class="warn-box">Cet outil a besoin des droits administrateur : Windows affiche une fenêtre de confirmation (UAC) au lancement.</p>` : ""}

${args ? `<h2>Options</h2><table><thead><tr><th></th><th>PowerShell</th><th>bash</th></tr></thead><tbody>${args}</tbody></table>` : ""}

<h2>Télécharger</h2>
<ul class="links">
<li><a href="${repo}/releases/latest">Version compilée Windows (dernière release)</a></li>
<li><a href="${repo}">Code source (${esc(o.depot)})</a></li>
</ul>

<h2>Ce que la commande exécute</h2>
<p>Lisez un script avant de le lancer : c'est exactement ce que <code>${esc(SHORT)}/${esc(o.id)}</code> renvoie.</p>
${o.ps1 ? `<details><summary>${esc(o.id)}.ps1 (Windows)</summary><pre><code>${esc(o.ps1)}</code></pre></details>` : ""}
${o.sh ? `<details><summary>${esc(o.id)}.sh (Linux / macOS)</summary><pre><code>${esc(o.sh)}</code></pre></details>` : ""}
<p><a href="https://github.com/${HUB}/tree/main/outils/${esc(o.id)}">Voir les scripts sur GitHub</a></p>`, 2);
};

const ia = page("Généré par IA · PromptToShell", `
<h1>Généré par IA, et dit clairement</h1>
<p class="lead">Les outils publiés ici sont écrits par une IA (Claude, d'Anthropic, via Claude Code), à partir des besoins et des
instructions de l'auteur, qui les utilise lui-même. Le code n'est pas écrit à la main.</p>
<h2>Ce que ça implique pour vous</h2>
<ul>
<li>Le code peut contenir des erreurs qu'un développeur expérimenté aurait évitées. Il est fourni tel quel, sans garantie (licence MIT).</li>
<li>Tout le code est public : les scripts de lancement sont affichés sur la page de chaque outil, et le code complet est sur GitHub.</li>
<li>Les versions Windows sont compilées par GitHub Actions à partir du code public, et chaque archive est accompagnée de son empreinte SHA-256, vérifiée par le script d'installation.</li>
<li>Pour ne pas dépendre des évolutions futures, utilisez une version figée : <code>${esc(SHORT)}/outil@1.2.0</code>.</li>
</ul>
<h2>Bonne pratique avec <code>irm | iex</code> et <code>curl | bash</code></h2>
<p>Ces commandes exécutent un script téléchargé. Avant de les lancer, ouvrez <code>https://${esc(SHORT)}/outil</code> dans votre navigateur (vous arrivez sur la page de l'outil, avec le script) ou téléchargez-le d'abord :</p>
${cmd("PowerShell", `irm ${SHORT}/outil > outil.ps1; notepad outil.ps1`)}
${cmd("bash", `curl -fsSL ${SHORT}/outil -o outil.sh && less outil.sh`)}
<p>Vous avez trouvé un problème ? <a href="https://github.com/${HUB}/issues">Ouvrez un ticket sur GitHub</a>.</p>`, 1);

rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, "ia"), { recursive: true });
writeFileSync(join(OUT, "index.html"), index);
writeFileSync(join(OUT, "ia", "index.html"), ia);
mkdirSync(join(OUT, "s"), { recursive: true });
for (const o of outils) {
  mkdirSync(join(OUT, "outils", o.id), { recursive: true });
  writeFileSync(join(OUT, "outils", o.id, "index.html"), toolPage(o));
  // Scripts bruts, servis par l'Edge Function netlify/edge-functions/p2s.js
  if (o.ps1) writeFileSync(join(OUT, "s", `${o.id}.ps1`), o.ps1);
  if (o.sh) writeFileSync(join(OUT, "s", `${o.id}.sh`), o.sh);
}
for (const f of ["style.css", "app.js"]) copyFileSync(join(ROOT, "site", "static", f), join(OUT, f));
writeFileSync(join(OUT, "outils.json"), JSON.stringify(outils.map(({ ps1, sh, ...o }) => o), null, 2));
console.log(`Site genere : ${outils.length} outil(s) -> ${OUT}`);
