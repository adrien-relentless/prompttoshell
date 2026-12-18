// p2s.run : aiguillage des outils PromptToShell (Cloudflare Worker).
// Code genere par IA (Claude Code).
//
//   irm p2s.run/<outil> | iex                -> outils/<outil>/<outil>.ps1 (branche main)
//   curl -fsSL p2s.run/<outil> | bash        -> outils/<outil>/<outil>.sh
//   p2s.run/<outil>@1.2                      -> script fige au tag "<outil>-v1.2" du depot,
//                                               avec la version 1.2 de l'outil imposee
//   navigateur                               -> page de l'outil sur le site vitrine

const REPO_RAW = "https://raw.githubusercontent.com/adrien-relentless/prompttoshell";
const SITE = "https://prompttoshell.run";
const TOKEN = "__P2S_VERSION__";

const TOOL = /^[a-z0-9][a-z0-9-]{0,40}$/;
const VERSION = /^v?\d+(\.\d+){0,3}([-.][0-9a-z]+)*$/i;

function text(body, status = 200, type = "text/plain; charset=utf-8") {
  return new Response(body, { status, headers: { "content-type": type, "cache-control": "no-store" } });
}

async function fetchScript(ref, tool, ext) {
  const r = await fetch(`${REPO_RAW}/${ref}/outils/${tool}/${tool}.${ext}`, {
    cf: { cacheTtl: 60, cacheEverything: true },
  });
  return r.ok ? r.text() : null;
}

export default {
  async fetch(req) {
    const url = new URL(req.url);
    const ua = req.headers.get("user-agent") || "";
    const path = decodeURIComponent(url.pathname.slice(1)).replace(/\/+$/, "").toLowerCase();

    if (!path) return Response.redirect(`${SITE}/`, 302);

    const [tool, version = null] = path.split("@");
    if (!TOOL.test(tool) || (version !== null && !VERSION.test(version))) {
      return text("Adresse invalide. Catalogue : " + SITE + "\n", 400);
    }

    // PowerShell envoie aussi "Mozilla" dans son User-Agent : il doit etre teste en premier.
    let ext, type;
    if (/PowerShell/i.test(ua)) {
      ext = "ps1"; type = "text/plain; charset=utf-8";
    } else if (/^(curl|wget)\//i.test(ua) || /Wget/.test(ua)) {
      ext = "sh"; type = "text/x-shellscript; charset=utf-8";
    } else {
      return Response.redirect(`${SITE}/outils/${tool}/`, 302);
    }

    let script = null;
    if (version) {
      const v = version.replace(/^v/i, "");
      script = (await fetchScript(`${tool}-v${v}`, tool, ext)) ?? (await fetchScript("main", tool, ext));
      if (script) script = script.split(TOKEN).join(v);
    } else {
      script = await fetchScript("main", tool, ext);
    }

    if (!script) {
      const msg = ext === "ps1"
        ? `Write-Host "Outil introuvable : ${tool}. Catalogue : ${SITE}" -ForegroundColor Red\n`
        : `echo "Outil introuvable : ${tool}. Catalogue : ${SITE}" >&2; exit 1\n`;
      return text(msg, 404, type);
    }
    return text(script, 200, type);
  },
};
