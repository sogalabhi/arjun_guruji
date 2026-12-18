// Writes golden fixtures from the WEBSITE's Panchang engine, for the Dart tests
// in test/core/panchang/. Reads the website repo by path; never edits it.
//
//   node tool/panchang_fixtures/generate.mjs [path/to/arjun-guruji-web]
//   (or ARJUN_WEB=/path/to/arjun-guruji-web)
//
// Output (gzipped JSON, times are milliseconds after 00:00 IST of the record's
// date so the numbers stay short):
//   test/fixtures/panchang/mysuru_2025_2027.json.gz  Mysore, every day 2025-2027
//   test/fixtures/panchang/cities.json.gz            ten other cities x 40 dates
//   test/fixtures/panchang/edge_cases.json.gz        kshaya/vriddhi, adhika, Naga
//                                                    Karana, after-midnight, Srinagar
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
import { createRequire } from "node:module";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const app = path.resolve(here, "..", "..");
const web = path.resolve(process.argv[2] || process.env.ARJUN_WEB || path.join(app, "..", "arjun-guruji-web"));
const require = createRequire(path.join(web, "package.json"));
const { createPanchangEngine } = await import(pathToFileURL(path.join(web, "src/data/panchangCalculations.js")));
const { dateMillis, DAY_MS } = await import(pathToFileURL(path.join(web, "src/data/dates.js")));
const api = {
  ...require("@ishubhamx/panchangam-js/dist/core/calculations.js"),
  ...require("@ishubhamx/panchangam-js/dist/ephemeris/ayanamsa.js"),
  ...require("@ishubhamx/panchangam-js/dist/core/constants.js"),
  ...require("astronomy-engine"),
};
const engine = createPanchangEngine(api);
const outDir = path.join(app, "test", "fixtures", "panchang");
fs.mkdirSync(outDir, { recursive: true });

const key = (ms) => new Date(ms + 19800000).toISOString().slice(0, 10);
const range = (from, to) => { const out = []; for (let ms = dateMillis(from); ms <= dateMillis(to); ms += DAY_MS) out.push(key(ms)); return out; };
const round = (x) => Math.round(x * 1000) / 1000;

function record(date, city) {
  const [y, m, d] = date.split("-").map(Number);
  const p = engine.getForDate(y, m, d, city, true);
  if (!p) return { date, city, unavailable: true };
  const base = dateMillis(date);
  const t = (v) => (v == null ? null : round(v - base));
  const win = (w) => ({ name: w.name, start: t(w.start), end: t(w.end), endsWithinDay: w.endsWithinDay });
  const x = p.details;
  return {
    date, city: p.city, tithiName: p.tithiName, paksha: p.paksha, lunarMonth: p.lunarMonth, displayName: p.displayName,
    samvatsara: p.samvatsara, ayana: p.ayana, ritu: p.ritu, isAdhika: p.isAdhika, weekday: p.weekday,
    tithiEnd: t(p.tithiEnd), sunrise: t(p.sunrise), sunset: t(p.sunset),
    rahuStart: t(p.rahuStart), rahuEnd: t(p.rahuEnd), yamagandaStart: t(p.yamagandaStart), yamagandaEnd: t(p.yamagandaEnd),
    gulikaStart: t(p.gulikaStart), gulikaEnd: t(p.gulikaEnd),
    segments: p.segments.map((s) => ({ tithiName: s.tithiName, paksha: s.paksha, start: t(s.start), end: t(s.end) })),
    details: {
      colour: x.colour, shaka: x.shaka, kali: x.kali, samvatsara: x.samvatsara, ayana: x.ayana, drikAyana: x.drikAyana,
      ritu: x.ritu, drikRitu: x.drikRitu, isAdhika: x.isAdhika, tithiEnd: t(x.tithiEnd),
      nakshatraName: x.nakshatraName, nakshatraEnd: t(x.nakshatraEnd), yogaName: x.yogaName, yogaEnd: t(x.yogaEnd),
      moonRashi: x.moonRashi, sunRashi: x.sunRashi, nextSunrise: t(x.nextSunrise),
      dayDuration: x.dayDuration, nightDuration: x.nightDuration,
      moonrise: t(x.moonrise), moonset: t(x.moonset), civilMoonrise: t(x.civilMoonrise), civilMoonset: t(x.civilMoonset),
      abhijit: x.abhijit ? { start: t(x.abhijit.start), end: t(x.abhijit.end) } : null,
      durMuhurtas: x.durMuhurtas.map((w) => ({ start: t(w.start), end: t(w.end) })),
      tithis: x.tithis.map((w) => ({ ...win(w), index: w.index })), nakshatras: x.nakshatras.map(win),
      yogas: x.yogas.map(win), karanas: x.karanas.map(win),
    },
  };
}

function write(name, records) {
  const file = path.join(outDir, name);
  fs.writeFileSync(file, zlib.gzipSync(Buffer.from(JSON.stringify(records)), { level: 9 }));
  console.log(name, records.length, "records", (fs.statSync(file).size / 1024).toFixed(0), "KB");
}

// 1. Mysuru, every day 2025-2027.
const mysuru = range("2025-01-01", "2027-12-31").map((d) => record(d, "Mysore"));
write("mysuru_2025_2027.json.gz", mysuru);

// 2. Ten other cities on 40 spread dates: 30 across 2025-2027, 10 across 1900-2100.
const all = range("2025-01-01", "2027-12-31");
const dates = Array.from({ length: 30 }, (_, i) => all[Math.floor(i * (all.length - 1) / 29)]);
dates.push("1900-01-01", "1947-08-15", "1969-07-20", "1987-04-07", "2000-01-01", "2012-12-21", "2050-06-15", "2075-03-21", "2099-09-09", "2100-12-31");
const cities = ["Delhi", "Mumbai", "Kolkata", "Chennai", "Bangalore", "Hyderabad", "Srinagar", "Ahmedabad", "Guwahati", "Thiruvananthapuram"];
const missing = cities.filter((c) => !engine.cities().includes(c));
if (missing.length) throw new Error("Unknown cities: " + missing);
write("cities.json.gz", cities.flatMap((c) => dates.map((d) => record(d, c))));

// 3. Edge cases found by scanning Mysore, plus other years and cities.
const edge = new Map();
const add = (date, city, why) => { const k = date + city; if (!edge.has(k)) edge.set(k, { ...record(date, city), why: [why] }); else edge.get(k).why.push(why); };
const pick = (list, n) => list.filter((_, i) => i % Math.max(1, Math.floor(list.length / n)) === 0).slice(0, n);
const hasKshaya = mysuru.filter((r) => r.details.tithis.length >= 3);
const vriddhi = mysuru.filter((r, i) => i && r.tithiName === mysuru[i - 1].tithiName && r.paksha === mysuru[i - 1].paksha);
const adhika = mysuru.filter((r) => r.isAdhika);
const naga = mysuru.filter((r) => r.details.karanas.some((k) => k.name === "Naga"));
const midnight = mysuru.filter((r) => r.tithiEnd > 86400000);
const longNight = mysuru.filter((r) => r.details.moonrise > 2 * 86400000 - 86400000 + 6 * 3600000 * 4);
for (const [list, why, n] of [[hasKshaya, "tithi kshaya (three tithis between sunrises)", 8], [vriddhi, "tithi vriddhi (same tithi at two sunrises)", 8], [adhika, "adhika masa", 6], [naga, "Naga Karana (360 to 0)", 8], [midnight, "tithi ends after midnight", 8], [longNight, "moonrise after the next sunrise window", 4]]) {
  for (const r of pick(list, n)) add(r.date, "Mysore", why);
}
// Adhika masa in other years (the site's 1900-2100 range) and March/April year changes.
for (const d of ["1980-06-12", "1982-08-01", "2004-08-10", "2010-09-15", "2023-07-25", "2031-06-10", "2039-05-05", "2054-06-15"]) add(d, "Mysore", "other years");
for (const d of ["2026-03-18", "2026-03-19", "2026-03-20", "2027-04-06", "2027-04-07", "2028-03-28"]) add(d, "Mysore", "Ugadi / year change");
// Srinagar (34.1 N): solstices, equinoxes, new/full moon days.
for (const d of ["2025-03-20", "2025-06-21", "2025-09-22", "2025-12-21", "2026-06-21", "2026-12-21", "2027-06-21", "2027-12-22", "2026-10-10", "2026-02-17", "2026-05-31", "2026-11-24"]) add(d, "Srinagar", "high latitude");
for (const d of ["2025-06-21", "2026-12-21"]) { add(d, "Delhi", "solstice"); add(d, "Thiruvananthapuram", "solstice"); }
write("edge_cases.json.gz", [...edge.values()]);
