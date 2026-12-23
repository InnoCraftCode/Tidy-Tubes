// Usage: node tidy_tsv.js <words.tsv> <freq_<lang>.txt> <freq_en.txt> <out.tsv>   (Latin languages, after filter_extract.js)
// Subtitles are full of English words (YOU, OKAY, CAT), and the target Wiktionary often has some
// rare entry for them (CAT "jazz musician"). Drops a word whose share of the English subtitles is
// more than FACTOR (6.5) times its share of the language's own (CAR, PLACE, TABLE stay: common in both).
// Senses that are a language, a letter or an abbreviation are skipped by filter_extract.js.
const fs = require("fs");
const FACTOR = 6.5; // LONG 6.2 stays, CAT 7.3 goes (French, 2026-12-23)
const [tsv, freqLang, freqEn, out] = process.argv.slice(2);
function load(p) {
  const lines = fs.readFileSync(p, "utf8").split("\n");
  const counts = lines.map((l) => Number(l.split(" ")[1]) || 0);
  return { lines, counts, total: counts.reduce((a, b) => a + b, 0) };
}
const own = load(freqLang), en = load(freqEn);
const enShare = new Map();
en.lines.forEach((l, i) => { const w = l.split(" ")[0]; if (w && !enShare.has(w.toUpperCase())) enShare.set(w.toUpperCase(), en.counts[i] / en.total); });
const dropped = [];
const rows = fs.readFileSync(tsv, "utf8").trim().split("\n").filter((l) => {
  const [r, w, , def] = l.split("\t");
  const share = (own.counts[Number(r) - 1] || 0) / own.total;
  const e = enShare.get(w) || 0;
  if (!def || e > share * FACTOR) { dropped.push(w); return false; }
  return true;
});
fs.writeFileSync(out, rows.join("\n") + "\n");
console.log(out, "kept", rows.length, "dropped", dropped.length, dropped.filter((w) => w.length <= 5).slice(0, 50).join(" "));
