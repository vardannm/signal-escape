// Turns generator output (@@ JSON lines) into level files in assets/levels,
// numbered after the ones already there, easiest first.
// node .tools/import_levels.cjs <count> <output files...>
const fs = require('fs');
const [count, ...inputs] = process.argv.slice(2);
const names = {
  '66,100': 'a', '180,100': 'b', '294,100': 'c',
  '66,234': 'd', '180,234': 'e', '294,234': 'f',
  '66,368': 'g', '180,368': 'h', '294,368': 'j',
};
const xs = [66, 180, 294], ys = [100, 234, 368];
const pt = ([x, y]) => names[`${x},${y}`] ?? `const Offset(${x}, ${y})`;

function crossings(nodes) {
  const out = new Set();
  for (let i = 1; i < nodes.length; i++) {
    const [ux, uy] = nodes[i - 1], [vx, vy] = nodes[i];
    for (const x of xs) for (const y of ys) {
      const on = (ux === vx && ux === x && (y - uy) * (y - vy) <= 0) ||
        (uy === vy && uy === y && (x - ux) * (x - vx) <= 0);
      if (on) out.add(`${x},${y}`);
    }
  }
  return out;
}
// Unit segments between neighbouring crossings or edges, with direction.
function steps(nodes) {
  const out = [];
  for (let i = 1; i < nodes.length; i++) {
    const [ux, uy] = nodes[i - 1], [vx, vy] = nodes[i];
    const dx = Math.sign(vx - ux), dy = Math.sign(vy - uy);
    const pts = [...crossings([nodes[i - 1], nodes[i]])].map((s) => s.split(',').map(Number))
      .sort((p, q) => (p[0] - q[0]) * dx + (p[1] - q[1]) * dy);
    for (let k = 1; k < pts.length; k++) out.push({ from: pts[k - 1].join(), to: pts[k].join(), dx, dy });
  }
  return out;
}

const existing = new Set();
const dir = 'assets/levels';
const files = fs.readdirSync(dir).filter((f) => f.endsWith('.json')).sort();
const takenNames = new Set();
for (const f of files) {
  const level = JSON.parse(fs.readFileSync(`${dir}/${f}`, 'utf8'));
  existing.add(level.route.path.map(pt).join(',').replace(/\s/g, ''));
  takenNames.add(level.name);
}

const levels = [];
const seen = new Set();
for (const f of inputs) {
  for (const line of fs.readFileSync(f, 'utf8').split(/\r?\n/)) {
    if (!line.startsWith('@@')) continue;
    const l = JSON.parse(line.slice(2));
    const sig = l.path.map(pt).join(',').replace(/\s/g, '');
    if (seen.has(sig) || existing.has(sig)) continue;
    seen.add(sig);
    const onRoute = crossings(l.path);
    const used = new Set(l.taps.map((t) => t[1]));
    const mine = steps(l.path);
    const features = {
      turning: l.patrols.some((p) => p.nodes.length > 2),
      convoy: l.patrols.some((p, i) => l.patrols.some((q, j) => j > i &&
        JSON.stringify(p.nodes) === JSON.stringify(q.nodes))),
      far: l.lights.some(([x, y], i) => !onRoute.has(`${x},${y}`) && used.has(i)),
      preset: l.taps.some((t) => t[0] === 0),
      same: l.patrols.some((p) => steps(p.nodes).some((s) =>
        mine.some((m) => m.from === s.from && m.to === s.to))),
      headOn: l.patrols.some((p) => steps(p.nodes).some((s) =>
        mine.some((m) => m.from === s.to && m.to === s.from))),
    };
    const score = l.taps.length + 1.3 * l.patrols.length + .6 * used.size +
      (features.turning ? .5 : 0) + (features.far ? .7 : 0) - (l.clock - l.best) * .05;
    levels.push({ ...l, features, score, used: used.size });
  }
}
levels.sort((p, q) => p.score - q.score);
console.error(`${levels.length} unique levels`);
// Spread the picks over the whole difficulty range.
const want = Number(count);
const picks = [];
for (let i = 0; i < want && levels.length; i++) {
  const at = Math.round(i * (levels.length - 1) / Math.max(1, want - 1));
  picks.push(levels[at]);
}
const uniq = [...new Set(picks)];
for (const l of levels) if (uniq.length < want && !uniq.includes(l)) uniq.push(l);
uniq.sort((p, q) => p.score - q.score);

const titles = [
  'Cobblestone', 'Bell Tower', 'Lantern Row', 'Crooked Lane', 'Market Square',
  'Switchback', 'Freight Line', 'Signal Box', 'Coal Run', 'Night Train',
  'Greenway', 'Fountain Loop', 'Bandstand', 'Willow Bend', 'Park Gates',
  'Runway Lights', 'Departure Gate', 'Baggage Claim', 'Taxiway', 'Red-Eye',
  'Rush Line', 'Theater Row', 'Gridlock', 'Overpass', 'Side Street',
  'Lockdown', 'Dragnet', 'Roadblock', 'Manhunt', 'Code Red',
  'Zero Hour', 'Blind Spot', 'Ghost Run', 'Last Light', 'Getaway',
];
const tipText = {
  far: 'One signal is off your route. Use it to hold a patrol far away.',
  convoy: 'Two patrols share one road. Count both before you go.',
  same: 'A patrol drives part of your route the same way. Keep your distance.',
  headOn: 'A patrol comes along your street the other way. Let it clear first.',
  turning: 'Watch the red arrows: a patrol turns at a crossing.',
  preset: 'Set a signal before you start the run.',
};
const usedTips = {};
const freeTitles = titles.filter((t) => !takenNames.has(t));
const num = (v) => Number(Number(v).toFixed(2));
uniq.forEach((l, i) => {
  const number = files.length + i + 1;
  const name = freeTitles[i] ?? `Run ${number}`;
  const position = i / Math.max(1, uniq.length - 1);
  const diff = position < .2 ? 'Medium' : position < .5 ? 'Hard' : position < .8 ? 'Expert' : 'Master';
  const options = Object.keys(tipText).filter((k) => l.features[k]);
  options.sort((p, q) => (usedTips[p] ?? 0) - (usedTips[q] ?? 0));
  const tip = options.length
    ? tipText[options[0]]
    : ['', '', 'Two patrols cross your route. Time each crossing.',
      'Three patrols, one route. Switch early and keep rolling.',
      'Four patrols on the map. Plan every switch before you start.'][l.patrols.length];
  if (options.length) usedTips[options[0]] = (usedTips[options[0]] ?? 0) + 1;
  const xy = (p) => `[${p[0]}, ${p[1]}]`;
  const text = [
    '{',
    `  "name": ${JSON.stringify(name)},`,
    `  "difficulty": "${diff}",`,
    `  "clock": ${l.clock},`,
    `  "par": ${num(l.par)},`,
    `  "tip": ${JSON.stringify(tip)},`,
    `  "route": {"speed": ${Math.round(l.speed)}, "path": [${l.path.map(xy).join(', ')}]},`,
    '  "signals": [',
    l.lights.map(([x, y, v]) => `    {"at": [${x}, ${y}], "vertical": ${v}}`).join(',\n'),
    '  ],',
    '  "patrols": [',
    l.patrols.map((p) => `    {"speed": ${Math.round(p.speed)}, "start": ${p.start}, "path": [${p.nodes.map(xy).join(', ')}]}`).join(',\n'),
    '  ],',
    `  "solution": [${l.taps.map(([t, k]) => `[${num(t)}, ${k}]`).join(', ')}]`,
    '}',
  ].join('\n') + '\n';
  const slug = name.toLowerCase().replace(/[^a-z0-9]+/g, '-');
  fs.writeFileSync(`${dir}/${String(number).padStart(2, '0')}-${slug}.json`, text);
});
console.error(uniq.map((l, i) => `${files.length + i + 1} ${l.score.toFixed(1)} taps ${l.taps.length} cops ${l.patrols.length} ${Object.keys(l.features).filter((k) => l.features[k]).join(',')}`).join('\n'));
