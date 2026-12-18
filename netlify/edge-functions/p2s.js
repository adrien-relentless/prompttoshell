// Aiguillage des outils PromptToShell (Netlify Edge Function).
// Code genere par IA (Claude Code).
//
//   irm <hote>/<outil> | iex             -> script .ps1 (version publiee avec le site)
//   curl -fsSL <hote>/<outil> | bash     -> script .sh
//   <hote>/<outil>@1.2                   -> script fige au tag "<outil>-v1.2" du depot GitHub
//                                           (a defaut celui du site), version 1.2 de l'outil imposee
//   navigateur                           -> page de l'outil sur le site
//
// Fonctionne sur tous les domaines du site : prompttoshell.run, p2s.run, *.netlify.app.
// Toute autre adresse (pages, CSS...) est servie normalement par le site.

const REPO_RAW = "https://raw.githubusercontent.com/adrien-relentless/prompttoshell";
const SITE_DOMAIN = "prompttoshell.run";
const TOKEN = "__P2S_VERSION__";
const PATH = /^\/([a-z0-9][a-z0-9-]{0,40})(?:@(v?\d+(?:\.\d+){0,3}(?:[-.][0-9a-z]+)*))?\/?$/i;

const text = (body, status, type) =>
  new Response(body, { status, headers: { "content-type": type, "cache-control": "no-store" } });

export default async (req, context) => {
  const url = new URL(req.url);
  const ua = req.headers.get("user-agent") || "";
  const isShortHost = url.hostname === "p2s.run";

  if (url.pathname === "/" || url.pathname === "") {
    return isShortHost ? Response.redirect(`https://${SITE_DOMAIN}/`, 302) : context.next();
  }

  const m = url.pathname.match(PATH);
  if (!m) return context.next();
  const tool = m[1].toLowerCase();
  const version = m[2] ? m[2].replace(/^v/i, "") : null;

  // PowerShell met aussi "Mozilla" dans son User-Agent : il doit etre teste en premier.
  let ext, type;
  if (/PowerShell/i.test(ua)) {
    ext = "ps1"; type = "text/plain; charset=utf-8";
  } else if (/^(curl|wget)\//i.test(ua) || /Wget/.test(ua)) {
    ext = "sh"; type = "text/x-shellscript; charset=utf-8";
  } else {
    const base = isShortHost ? `https://${SITE_DOMAIN}` : url.origin;
    return Response.redirect(`${base}/outils/${tool}/`, 302);
  }

  let script = null;
  if (version) {
    const r = await fetch(`${REPO_RAW}/${tool}-v${version}/outils/${tool}/${tool}.${ext}`);
    if (r.ok) script = await r.text();
  }
  if (script === null) {
    const r = await fetch(new URL(`/s/${tool}.${ext}`, url.origin));
    if (r.ok) script = await r.text();
  }
  if (script === null) {
    const msg = ext === "ps1"
      ? `Write-Host "Outil introuvable : ${tool}. Catalogue : https://${SITE_DOMAIN}" -ForegroundColor Red\n`
      : `echo "Outil introuvable : ${tool}. Catalogue : https://${SITE_DOMAIN}" >&2; exit 1\n`;
    return text(msg, 404, type);
  }
  if (version) script = script.split(TOKEN).join(version);
  return text(script, 200, type);
};

export const config = { path: "/*", excludedPath: ["/outils/*", "/ia/*", "/s/*", "/*.css", "/*.js", "/*.json"] };
