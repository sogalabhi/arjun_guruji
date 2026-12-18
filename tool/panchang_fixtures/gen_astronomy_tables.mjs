// Generates lib/core/panchang/astronomy/{vsop_earth,moon_terms}.dart from astronomy-engine.
//   node tool/panchang_fixtures/gen_astronomy_tables.mjs [path/to/arjun-guruji-web]
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url));
const app = path.resolve(here, "..", "..");
const web = path.resolve(process.argv[2] || process.env.ARJUN_WEB || path.join(app, "..", "arjun-guruji-web"));
const src = fs.readFileSync(path.join(web, "node_modules/astronomy-engine/astronomy.js"), "utf8");
const out = path.join(app, "lib/core/panchang/astronomy") + "/";
const header = `// GENERATED from astronomy-engine 2.1.19 (astronomy.js) by tool/panchang_fixtures/gen_astronomy_tables.mjs.
// Astronomy library (c) 2019-2023 Don Cross <cosinekitty@gmail.com>, MIT License.
// See lib/core/panchang/LICENSES.md for the full notice.
// ignore_for_file: lines_longer_than_80_chars
`;
// VSOP Earth
const m = src.match(/    Earth: \[\n([\s\S]*?)\n    \],\n    Mars: \[/);
const earth = eval("[" + m[1] + "]");
const fmt = (n) => (Number.isInteger(n) ? n.toFixed(1) : String(n));
let v = header + "\n/// VSOP87 Earth (heliocentric ecliptic L, B, R series): [coordinate][power of t][term] = [amplitude, phase, frequency].\nconst List<List<List<List<double>>>> vsopEarth = [\n";
for (const coord of earth) {
  v += "  [\n";
  for (const series of coord) {
    v += "    [\n";
    for (const t of series) v += `      [${t.map(fmt).join(", ")}],\n`;
    v += "    ],\n";
  }
  v += "  ],\n";
}
v += "];\n";
fs.writeFileSync(out + "vsop_earth.dart", v);
// Moon
const moonStart = src.indexOf("function CalcMoon");
const moonSrc = src.slice(moonStart, src.indexOf("function Libration", moonStart));
const add = [...moonSrc.matchAll(/AddSol\(([^)]*)\);/g)].map((x) => x[1].split(",").map((s) => Number(s)));
const addn = [...moonSrc.matchAll(/ADDN\(([^)]*)\);/g)].map((x) => x[1].split(",").map((s) => Number(s)));
let d = header + "\n/// Lunar solution terms (AddSol): [coeffl, coeffs, coeffg, coeffp, p, q, r, s].\nconst List<List<double>> moonSolTerms = [\n";
for (const r of add) d += `  [${r.map(fmt).join(", ")}],\n`;
d += "];\n\n/// Lunar latitude terms (ADDN): [coeffn, p, q, r, s].\nconst List<List<double>> moonLatTerms = [\n";
for (const r of addn) d += `  [${r.map(fmt).join(", ")}],\n`;
d += "];\n";
fs.writeFileSync(out + "moon_terms.dart", d);
console.log(add.length, addn.length);
