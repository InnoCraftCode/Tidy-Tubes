// Usage: node build_script.js <ar|hi|zh|ja> <words.tsv from filter_script.js> <outdir>
// The game files of a language without Latin letters (see WordList): one character per tile.
//   hi: each akshara becomes a private-use character U+E000 + i, listed in tiles.txt (line i)
//   ar: words are written in tile order, left to right (the reverse of reading order)
const fs = require("fs"), path = require("path");
const [lang, tsv, out] = process.argv.slice(2);
const DESIGN = { 3: 500, 4: 2000, 5: 2000 }; // raised 2026-12-23 (before these languages were released)
const rows = fs.readFileSync(tsv, "utf8").trim().split("\n").map((l) => l.split("\t")).map((r) => [r[0], r[1].split("|"), r[2], r[3]]);
const code = {};
if (lang === "hi") { // the most frequent aksharas get the first codes
  const count = {}; rows.forEach((r) => r[1].forEach((t) => (count[t] = (count[t] || 0) + 1)));
  Object.keys(count).sort((a, b) => count[b] - count[a]).forEach((t, i) => (code[t] = String.fromCodePoint(0xE000 + i)));
}
const enc = (tiles) => { let t = tiles.map((x) => code[x] || x); if (lang === "ar") t = t.reverse(); return t.join(""); };
fs.mkdirSync(out, { recursive: true });
const wrap = (ws) => ws.join(" ").replace(/(.{1,96})( |$)/g, "$1\n");
for (const n of [3, 4, 5]) {
  const all = rows.filter((r) => r[1].length === n);
  const design = all.filter((r) => r[2] !== "adv").slice(0, DESIGN[n]).map((r) => enc(r[1]));
  fs.writeFileSync(path.join(out, `words${n}.txt`), wrap(design));
  if (n > 3) fs.writeFileSync(path.join(out, `accept${n}.txt`), wrap(all.map((r) => enc(r[1])).sort()));
  console.log(lang, "tiles", n, "design", design.length, "accept", all.length);
}
if (lang === "hi") fs.writeFileSync(path.join(out, "tiles.txt"), Object.keys(code).join("\n") + "\n");
fs.writeFileSync(path.join(out, "definitions.txt"), rows.map((r) => `${enc(r[1])}|${r[3]}`).sort().join("\n") + "\n");
const wiki = lang === "ar" || lang === "hi" ? "the English Wiktionary (https://en.wiktionary.org); definitions are in English" : `Wiktionary (https://${lang}.wiktionary.org)`;
fs.writeFileSync(path.join(out, "NOTICE.txt"), `Purlword word lists, language "${lang}" (generated ${new Date().toISOString().slice(0, 10)} by tools/words/build_script.js)

Licensed under the Creative Commons Attribution-ShareAlike 4.0 International licence (CC BY-SA 4.0),
https://creativecommons.org/licenses/by-sa/4.0/ , as the sources they are derived from:

- Words and definitions: ${wiki}, by its contributors, CC BY-SA 4.0, extracted with wiktextract
  (https://github.com/tatuylonen/wiktextract) as published on kaikki.org. Definitions were shortened and filtered.
- Word frequencies: FrequencyWords by Hermit Dave (https://github.com/hermitdave/FrequencyWords),
  content CC BY-SA 4.0, built from OpenSubtitles (http://www.opensubtitles.org).
${lang === "hi" ? "\ntiles.txt: line i is the akshara shown by the private-use character U+E000 + i used in the lists.\n" : ""}${lang === "ar" ? "\nWords are written in tile order (left to right), the reverse of reading order.\n" : ""}
The design lists are APPEND ONLY once released: the order of the words is part of every level.
`);
