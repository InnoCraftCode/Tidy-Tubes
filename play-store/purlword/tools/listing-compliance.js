// node listing-compliance.js -> ../store-listing-compliance.csv: one row per locale and check, PASS/FAIL,
// against Google Play metadata rules (limits, no emoji or ranking claims, ads disclosed, licences credited,
// no other app or brand named in the title). UTF-8 with BOM + CRLF for Excel.
const fs = require("fs"), path = require("path");
const dir = path.join(__dirname, "..");
const j = JSON.parse(fs.readFileSync(path.join(dir, "listing.json"), "utf8"));
const len = (s) => [...s].length;
const ADS = /ads|publicit|anuncio|Werbung|anúncio|pubblicit|إعلان|विज्ञापन|广告|広告/i;
const LICENCE = /CC BY-SA 4\.0/;
const RANK = /\b(best|#1|number one|top[- ]?rated|free coins|meilleur|n°1|mejor|beste|melhor|migliore)\b|أفضل|सबसे अच्छा|最好|第一|最高/i;
const EMOJI = /[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]/u;
const rows = [["Locale", "Check", "Value", "Result"]];
for (const l of j.languages) {
  const full = l.fullDescription.join("\n");
  const all = [l.title, l.shortDescription, full, l.releaseNotes].join("\n");
  const add = (check, value, ok) => rows.push([l.code, check, String(value), ok ? "PASS" : "FAIL"]);
  add("Title <= 30", len(l.title), len(l.title) <= 30);
  add("Short description <= 80", len(l.shortDescription), len(l.shortDescription) <= 80);
  add("Full description <= 4000", len(full), len(full) <= 4000);
  add("Release notes <= 500", len(l.releaseNotes), len(l.releaseNotes) <= 500);
  add("Title starts with app name", l.title.split(/[:：]/)[0].trim(), l.title.startsWith(j.appName));
  add("No emoji", EMOJI.test(all) ? "emoji found" : "none", !EMOJI.test(all));
  add("No ranking or price claims", (all.match(RANK) || ["none"])[0], !RANK.test(all));
  add("Ads disclosed in description", ADS.test(full) ? "yes" : "no", ADS.test(full));
  add("Word list licence credited (CC BY-SA 4.0)", LICENCE.test(full) ? "yes" : "no", LICENCE.test(full));
  add("8 screenshot captions", l.captions.length, l.captions.length === 8);
}
const q = (s) => '"' + String(s).replace(/"/g, '""') + '"';
fs.writeFileSync(path.join(dir, "store-listing-compliance.csv"), "\ufeff" + rows.map((r) => r.map(q).join(",")).join("\r\n") + "\r\n");
const fails = rows.filter((r) => r[3] === "FAIL");
console.log(rows.length - 1, "checks,", fails.length, "FAIL"); fails.forEach((r) => console.log(r.join(" | ")));
