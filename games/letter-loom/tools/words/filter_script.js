// Words of the languages without Latin letters (2026-12-23): Arabic and Hindi from the English
// Wiktionary (definitions in English, user's choice), Chinese and Japanese from their own Wiktionaries.
// Usage: node filter_script.js <ar|hi|zh|ja> <freq.txt> <extract.jsonl or .jsonl.gz> <out.tsv>
// Output: rank \t tiles joined with "|" (reading order) \t pos \t definition
const fs = require("fs"), zlib = require("zlib"), readline = require("readline");
const [lang, freqPath, input, outPath] = process.argv.slice(2);
const KEEP_POS = new Set(["noun", "adj", "verb", "adv"].concat(lang === "zh" ? ["phrase"] : []));
// unvowelled Arabic and Hindi words often have a particle reading too (على "on", अगर "if"): such a
// spelling is dropped, or a rare homograph's gloss ("to climb") would stand for a common word
const FUNCTION_POS = new Set(["prep", "pron", "conj", "particle", "det", "intj", "postp", "num", "article", "contraction", "prep_phrase"]);
const functionWords = new Set();
const seg = new Intl.Segmenter("hi", { granularity: "grapheme" });
const kata2hira = (s) => s.replace(/[\u30A1-\u30F6]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0x60));
function norm(w) {
  if (lang === "ar") return w.replace(/[\u064B-\u065F\u0670\u0640]/g, "").replace(/[أإآٱ]/g, "ا");
  return w;
}
function tilesOf(w) { // the tiles of a word in reading order, or null when it is not a playable word
  if (lang === "ar") { const t = Array.from(norm(w)); return t.every((c) => /[\u0621-\u064A]/.test(c)) ? t : null; }
  if (lang === "hi") { if (!/^[\u0900-\u097F]+$/.test(w)) return null; return Array.from(seg.segment(w), (s) => s.segment); }
  if (lang === "zh") { const t = Array.from(w); return t.every((c) => /[\u4E00-\u9FFF]/.test(c)) ? t : null; }
  if (lang === "ja") { const t = Array.from(kata2hira(w)); return t.every((c) => /[\u3041-\u3096ー]/.test(c)) ? t : null; }
}
const BAD_GLOSS = /Used other than figuratively|^see |verbal noun of|plural of|form of|inflection of|alternative (form|spelling)|feminine of|masculine of|singulative|collective of|abbreviation|clipping of|misspelling|obsolete|archaic|romanization|的簡體|的简体|的繁體|的繁体|異體|异体|^見|^见|^同「|の旧字体|の異体字|prostitut|sexual|penis|vagina|intercourse|drug|性交|妓|淫|阴茎|陰茎|卖淫|毒品|麻薬|セックス|性器/i;
function clean(g) {
  if (!g) return null;
  g = g.replace(/\s+/g, " ").trim().replace(/^\([^)]*\)\s*/, "");
  if (BAD_GLOSS.test(g)) return null;
  if (g.length > 110) { const cut = Math.max(g.lastIndexOf("; ", 110), g.lastIndexOf(", ", 110), g.lastIndexOf("，", 110), g.lastIndexOf("、", 110), g.lastIndexOf("。", 110)); g = cut >= 20 ? g.slice(0, cut) : ""; }
  if (g.length < (lang === "zh" || lang === "ja" ? 2 : 3)) return null;
  return g.replace(/[.;:,。，、]+$/, "");
}
const rank = new Map();
fs.readFileSync(freqPath, "utf8").split("\n").forEach((l, i) => { const w = norm(l.split(" ")[0] || ""); if (w && !rank.has(w)) rank.set(w, i + 1); });
// Chinese: the frequency list has few words of 3+ characters, so a word ranks as its rarest character
function zhRank(w) {
  if (rank.has(w)) return rank.get(w);
  let worst = 0;
  for (const c of Array.from(w)) { const r = rank.get(c); if (!r) return 0; worst = Math.max(worst, r); }
  return worst * 4; // behind the words the list knows
}
// one spelling, several entries: the noun first; in unvowelled Arabic the adverb (هنا "here") and the noun
// come before the verb, whose bare root is usually a rarer reading
const POS = lang === "ar" ? { adv: 0, noun: 1, adj: 2, verb: 3 } : { noun: 0, adj: 1, verb: 2, adv: 3 };
const best = new Map();
const stream = input.endsWith(".gz") ? fs.createReadStream(input).pipe(zlib.createGunzip()) : fs.createReadStream(input);
const rl = readline.createInterface({ input: stream, crlfDelay: Infinity });
rl.on("line", (line) => {
  if (!line.includes(`"lang_code": "${lang}"`)) return;
  let j; try { j = JSON.parse(line); } catch (e) { return; }
  if (j.lang_code !== lang || !j.word) return;
  if (FUNCTION_POS.has(j.pos) && (lang === "ar" || lang === "hi")) { const t = tilesOf(j.word); if (t) functionWords.add(t.join("|")); return; }
  if (!KEEP_POS.has(j.pos)) return;
  let spelled = j.word;
  if (lang === "zh") { const f = (j.forms || []).find((x) => (x.tags || []).includes("Simplified-Chinese")); if (f) spelled = f.form; }
  const r = lang === "zh" ? zhRank(spelled) : rank.get(norm(j.word)); if (!r) return;
  if (lang === "ja" && !tilesOf(j.word)) { // a kanji word: its reading in kana
    const f = (j.forms || []).find((x) => (x.tags || []).includes("transliteration") && tilesOf(x.form));
    if (!f || Array.from(j.word).length < 2) return; // one kanji has many readings: skip
    spelled = f.form;
  }
  const t = tilesOf(spelled); if (!t || t.length < 3 || t.length > 5) return;
  const senses = (j.senses || []).filter((s) => !(s.tags || []).some((x) => /form-of|vulgar|offensive|derogatory|obsolete|archaic|slang/.test(x)) && !s.form_of && !s.alt_of);
  let def = null;
  for (const s of senses) { def = clean((s.glosses || [])[0]); if (def) break; }
  if (!def) return;
  if (lang === "ja" && spelled !== j.word) def = `${j.word}：${def}`;
  const key = t.join("|"), prev = best.get(key);
  if (!prev || r < prev[0] || (r === prev[0] && (POS[j.pos] ?? 4) < (POS[prev[2]] ?? 4))) best.set(key, [r, key, j.pos, def]);
});
rl.on("close", () => {
  const rows = [...best.values()].filter((x) => !functionWords.has(x[1])).sort((a, b) => a[0] - b[0]);
  fs.writeFileSync(outPath, rows.map((x) => x.join("\t")).join("\n") + "\n");
  const by = {}; rows.forEach((x) => { const n = x[1].split("|").length; by[n] = (by[n] || 0) + 1; });
  console.log(lang, rows.length, "words by tiles", JSON.stringify(by));
});
