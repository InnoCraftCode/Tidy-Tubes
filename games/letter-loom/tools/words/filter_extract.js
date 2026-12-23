// Usage: gzip -dc <lang>-extract.jsonl.gz | node filter_extract.js <lang> <freq.txt> <out.tsv>
// Keeps common words of 3 to 6 letters of the target language, with one short definition
// (a clean gloss, else the sense of its translation table). Output: rank \t WORD \t pos \t definition
const fs = require("fs"), readline = require("readline");
const [lang, freqPath, outPath] = process.argv.slice(2);
const KEEP_POS = new Set(["noun", "adj", "verb", "adv"]);
// tiles: uppercase letters; accents are dropped except Spanish Ñ and German umlauts
function tiles(w) {
  let s = w.toUpperCase();
  if (lang === "de") s = s.replace(/Ä/g, "\u0001").replace(/Ö/g, "\u0002").replace(/Ü/g, "\u0003");
  if (lang === "es") s = s.replace(/Ñ/g, "\u0004");
  s = s.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
  s = s.replace(/\u0001/g, "Ä").replace(/\u0002/g, "Ö").replace(/\u0003/g, "Ü").replace(/\u0004/g, "Ñ");
  return /^[A-ZÄÖÜÑ]+$/.test(s) ? s : null;
}
const rank = new Map();
fs.readFileSync(freqPath, "utf8").split("\n").forEach((l, i) => { const w = l.split(" ")[0]; if (w && !rank.has(w)) rank.set(w, i + 1); });
function clean(g) {
  if (!g) return null;
  g = g.replace(/\s+/g, " ").replace(/^\([^)]*\)\s*/, "").replace(/\s*\(\s*(tassonomia|approfondimento|citazioni)\s*\)/g, "").trim();
  if (g.length > 110) { // a long definition is cut after a whole clause
    const cut = Math.max(g.lastIndexOf("; ", 110), g.lastIndexOf(", ", 110));
    g = cut >= 30 ? g.slice(0, cut) : "";
  }
  if (g.length < 6) return null;
  if (/\(\s*(approfondimento|citazioni)|^\(|\bpl\.:|^[a-z]+ \(/i.test(g)) return null;
  if (/^(plural|feminine|masculine|forma|variante|plurale|femminile|pluriel|féminin|Plural|Femininum)\b/i.test(g)) return null;
  if (/definizione mancante|définition manquante|definición|aggiungila|\b(pers|persona|personne|Person)\b.*\b(sing|plur|singolare|plurale|singulier|pluriel|Singular|Plural)|^(vedi|voir|véase|siehe|ver|vide|veja) /i.test(g)) return null;
  if (/prostitu|sexu|sexo|sexe|vulg|obsc|p[eé]nis|pene|vagin|co[iï]t|testic|droga|drogue|Droge|narc[oó]t/i.test(g)) return null; // family friendly
  // a language, a letter, a symbol or an abbreviation is never the sense to show (SUR "a Nigerian language")
  if (/^(langue|lengua|lingua|língua|sprache)\b|\b(lettre|letra|lettera|Buchstabe)\b.*\b(alphabet|alfabeto|Alphabet)|^(abréviation|abreviatura|abbreviazione|Abkürzung|sigle|sigla|symbole|símbolo|simbolo|Symbol)\b|nom vernaculaire|^\[/i.test(g)) return null;
  return g.replace(/[.;:,]+$/, "");
}
const best = new Map();
const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
rl.on("line", (line) => {
  if (!line.includes(`"lang_code": "${lang}"`)) return;
  let j; try { j = JSON.parse(line); } catch (e) { return; }
  if (j.lang_code !== lang || !KEEP_POS.has(j.pos)) return;
  const w = j.word;
  // lower case only (no names), except German nouns, which are written with a capital
  const capitalNoun = lang === "de" && j.pos === "noun" && w && w[0] !== w[0].toLowerCase() && w.slice(1) === w.slice(1).toLowerCase();
  if (!w || (w !== w.toLowerCase() && !capitalNoun) || !rank.has(w.toLowerCase())) return;
  const t = tiles(w); if (!t || t.length < 3 || t.length > 6) return;
  if ((j.tags || []).some((x) => /form-of|vulgar|offensive|derogatory|slang/.test(x))) return;
  // the main sense: its first gloss, else the sense of the translation table (often the cleanest
  // main definition), else another plain sense, else any decent one
  const bad = (x) => (x.tags || []).some((t) => /form-of|vulgar|offensive|derogatory|obsolete|archaic|slang|colloquial|pejorative/.test(t)) || x.form_of || x.alt_of;
  const plain = (x) => !(x.tags || []).length && !(x.raw_tags || []).length; // a field (zoology) is fine
  const senses = (j.senses || []).filter((x) => !bad(x));
  let def = senses.length && plain(senses[0]) ? clean((senses[0].glosses || [])[0]) : null;
  if (!def) for (const tr of j.translations || []) { def = clean(tr.sense); if (def) break; }
  if (!def) for (const x of senses) { if (plain(x)) { def = clean((x.glosses || [])[0]); if (def) break; } }
  if (!def) for (const x of senses) { def = clean((x.glosses || [])[0]); if (def) break; }
  if (!def) return;
  const r = rank.get(w.toLowerCase()), prev = best.get(t);
  const POS = { noun: 0, adj: 1, verb: 2, adv: 3 }; // one spelling, several entries: the noun first
  if (!prev || r < prev[0] || (r === prev[0] && POS[j.pos] < POS[prev[2]])) best.set(t, [r, t, j.pos, def]);
});
rl.on("close", () => {
  const rows = [...best.values()].sort((a, b) => a[0] - b[0]);
  fs.writeFileSync(outPath, rows.map((r) => r.join("\t")).join("\n") + "\n");
  const by = {}; rows.forEach((r) => (by[r[1].length] = (by[r[1].length] || 0) + 1));
  console.log(lang, rows.length, "words by length", JSON.stringify(by));
});
