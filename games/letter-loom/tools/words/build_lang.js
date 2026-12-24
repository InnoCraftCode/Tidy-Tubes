// Usage: node build_lang.js <lang> <words.tsv> <outdir> [accept.txt from accept_extract.js]
// Writes the game's files for one language, as the English ones in data/words:
//   words3/4/5.txt   design words levels are built from (common nouns, adjectives, verbs), by frequency
//   accept4/5.txt    every filtered word of that length (players may form them)
//   definitions.txt  WORD|definition
//   NOTICE.txt       sources and licences (CC BY-SA 4.0)
const fs = require("fs"), path = require("path");
const [lang, tsv, out, extra] = process.argv.slice(2);
const DESIGN = { 3: 500, 4: 2000, 5: 2000 }; // raised 2026-12-23 (before these languages were released)
const rows = fs.readFileSync(tsv, "utf8").trim().split("\n").map((l) => l.split("\t"));
const blocked = new Set((fs.existsSync(path.join(__dirname, `blocked_${lang}.txt`)) ? fs.readFileSync(path.join(__dirname, `blocked_${lang}.txt`), "utf8") : "").split(/\s+/).filter(Boolean).map((w) => w.toUpperCase().replace(/Ä/g,"\u0001").replace(/Ö/g,"\u0002").replace(/Ü/g,"\u0003").replace(/Ñ/g,"\u0004").normalize("NFD").replace(/[\u0300-\u036f]/g,"").replace(/\u0001/g,"Ä").replace(/\u0002/g,"Ö").replace(/\u0003/g,"Ü").replace(/\u0004/g,"Ñ")));
const ok = rows.filter((r) => !blocked.has(r[1]));
const more = extra ? fs.readFileSync(extra, "utf8").split(/\s+/).filter((w) => w && !blocked.has(w)) : [];
fs.mkdirSync(out, { recursive: true });
const wrap = (ws) => ws.join(" ").replace(/(.{1,96})( |$)/g, "$1\n");
for (const n of [3, 4, 5]) {
  const design = ok.filter((r) => r[1].length === n && r[2] !== "adv").slice(0, DESIGN[n]).map((r) => r[1]);
  fs.writeFileSync(path.join(out, `words${n}.txt`), wrap(design));
  // accepted: every defined word, plus the inflected forms (plurals, conjugations) of accept_extract.js
  const accept = new Set(ok.filter((r) => r[1].length === n).map((r) => r[1]));
  for (const w of more) if (w.length === n) accept.add(w);
  if (n > 3) fs.writeFileSync(path.join(out, `accept${n}.txt`), wrap([...accept].sort()));
  console.log(lang, "length", n, "design", design.length, "accept", accept.size);
}
fs.writeFileSync(path.join(out, "definitions.txt"), ok.filter((r) => r[1].length <= 6).map((r) => `${r[1]}|${r[3]}`).sort().join("\n") + "\n");
fs.writeFileSync(path.join(out, "NOTICE.txt"), `Purlword word lists, language "${lang}" (generated ${new Date().toISOString().slice(0, 10)} by tools/words/build_lang.js)

Licensed under the Creative Commons Attribution-ShareAlike 4.0 International licence (CC BY-SA 4.0),
https://creativecommons.org/licenses/by-sa/4.0/ , as the sources they are derived from:

- Words and definitions: Wiktionary (https://${lang}.wiktionary.org), by its contributors, CC BY-SA 4.0,
  extracted with wiktextract (https://github.com/tatuylonen/wiktextract) as published on kaikki.org.
  Definitions were shortened and filtered.
- Word frequencies: FrequencyWords by Hermit Dave (https://github.com/hermitdave/FrequencyWords),
  content CC BY-SA 4.0, built from OpenSubtitles (http://www.opensubtitles.org).

The design lists are APPEND ONLY once released: the order of the words is part of every level.
`);
