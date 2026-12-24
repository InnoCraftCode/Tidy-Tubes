// Usage: gzip -dc <lang>-extract.jsonl.gz | node accept_extract.js <lang> <freq.txt> <out.txt>
// Every word of 4 or 5 letters a player may form (2026-12-23): lemmas AND inflected forms
// (plurals, feminines, conjugations), which filter_extract.js leaves out because they have no
// definition of their own. A word must also appear in the frequency list (no rare or archaic
// spellings), and nothing derived from a vulgar, offensive or blocked word is kept.
// Output: one WORD per line, in tiles (same accent rules as filter_extract.js).
const fs = require("fs"), path = require("path"), readline = require("readline");
const [lang, freqPath, outPath] = process.argv.slice(2);
const SKIP_POS = new Set(["name", "abbrev", "symbol", "character", "prefix", "suffix", "phrase", "proverb", "punct", "romanization", "infix", "interfix", "circumfix"]);
function tiles(w) {
  let s = w.toUpperCase();
  if (lang === "de") s = s.replace(/Ä/g, "\u0001").replace(/Ö/g, "\u0002").replace(/Ü/g, "\u0003");
  if (lang === "es") s = s.replace(/Ñ/g, "\u0004");
  s = s.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
  s = s.replace(/\u0001/g, "Ä").replace(/\u0002/g, "Ö").replace(/\u0003/g, "Ü").replace(/\u0004/g, "Ñ");
  return /^[A-ZÄÖÜÑ]+$/.test(s) ? s : null;
}
const freq = new Set();
fs.readFileSync(freqPath, "utf8").split("\n").forEach((l) => { const w = l.split(" ")[0]; if (w) freq.add(w.toLowerCase()); });
const blockedFile = path.join(__dirname, `blocked_${lang}.txt`);
const blocked = new Set((fs.existsSync(blockedFile) ? fs.readFileSync(blockedFile, "utf8") : "").split(/\s+/).filter(Boolean).map((w) => tiles(w)).filter(Boolean));
const BAD_TAG = /vulgar|offensive|derogatory|pejorative|ethnic-slur/;
const BAD_GLOSS = /prostitu|sexu|sexo|sexe|vulg|obsc|p[eé]nis|pene|vagin|co[iï]t|testic|droga|drogue|Droge|narc[oó]t|injur|insult|beleidig/i;
const badLemma = new Set();           // spellings with a vulgar or offensive entry
const goodLemma = new Set();          // spellings with a clean entry too (GATO the cat and GATO the slang)
const candidates = [];                 // [tiles, lemma tiles or null]
const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
rl.on("line", (line) => {
  if (!line.includes(`"lang_code": "${lang}"`)) return;
  let j; try { j = JSON.parse(line); } catch (e) { return; }
  if (j.lang_code !== lang || SKIP_POS.has(j.pos) || !j.word) return;
  const senses = j.senses || [];
  const lemma = tiles(j.word);
  // a word is left out when its main sense, or most of its senses, are vulgar or offensive (one slang
  // sense among many, as for GATO, does not take the cat away)
  const isBad = (x) => (x.tags || []).some((t) => BAD_TAG.test(t)) || (x.glosses || []).some((g) => BAD_GLOSS.test(g));
  const nBad = senses.filter(isBad).length;
  const offensive = senses.length > 0 && !senses[0].form_of && (isBad(senses[0]) || nBad * 2 > senses.length);
  if (offensive) { if (lemma) badLemma.add(lemma); return; }
  if (lemma && !senses.some((x) => x.form_of)) goodLemma.add(lemma);
  const capitalNoun = lang === "de" && j.pos === "noun" && j.word[0] !== j.word[0].toLowerCase();
  const add = (w, of) => {
    if (!w || w.includes(" ") || w.includes("-") || w.includes("'")) return;
    if (w !== w.toLowerCase() && !capitalNoun) return;
    if (!freq.has(w.toLowerCase())) return;
    const t = tiles(w);
    if (t && t.length >= 4 && t.length <= 5) candidates.push([t, of]);
  };
  // a form-of entry points at its lemma
  let of = lemma;
  for (const x of senses) for (const f of x.form_of || []) if (f.word) { of = tiles(f.word); break; }
  add(j.word, of);
  for (const f of j.forms || []) {
    if ((f.tags || []).some((t) => /romanization|table-tags|inflection-template|auxiliary|obsolete|archaic|dialectal/.test(t))) continue;
    add(f.form, lemma);
  }
});
rl.on("close", () => {
  for (const w of goodLemma) badLemma.delete(w);
  for (const w of blocked) badLemma.add(w);
  const out = new Set();
  for (const [t, of] of candidates) if (!blocked.has(t) && !badLemma.has(t) && !(of && badLemma.has(of))) out.add(t);
  const words = [...out].sort();
  fs.writeFileSync(outPath, words.join("\n") + "\n");
  const by = {}; words.forEach((w) => (by[w.length] = (by[w.length] || 0) + 1));
  console.log(lang, "accept", JSON.stringify(by));
});
