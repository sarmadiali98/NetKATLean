// Measure the pinned native functions without changing their algorithms.
const fs = require("fs");
const vm = require("vm");
const html = fs.readFileSync(process.argv[2], "utf8");
const source = html.split("<script>")[1].split("// unit tests")[0];
const request = JSON.parse(fs.readFileSync(0, "utf8"));
const context = {
  console: { log() {}, assert() {} },
  now: () => process.hrtime.bigint(),
  spans: { automata: 0n, witness: 0n }
};
vm.runInNewContext(source + `
  const originalMinaut = minaut;
  minaut = (...args) => {
    const start = now();
    try { return originalMinaut(...args); }
    finally { spans.automata += now() - start; }
  };
  const originalPath = shortestDifferingPath;
  shortestDifferingPath = (...args) => {
    const start = now();
    try { return originalPath(...args); }
    finally { spans.witness += now() - start; }
  };
  parsePair = ([a,b]) => [parse(a), parse(b)];
  checkPair = ([a,b]) => decideLGE(a,b) === "=";
`, context);
const rows = [];
for (const [name, a, b] of request.cases) {
  for (let i = 0; i < request.warmup + request.samples; i++) {
    let start = process.hrtime.bigint();
    const pair = context.parsePair([a,b]);
    const parseNs = Number(process.hrtime.bigint() - start);
    context.spans.automata = 0n;
    context.spans.witness = 0n;
    start = process.hrtime.bigint();
    const verdict = context.checkPair(pair);
    const checkNs = Number(process.hrtime.bigint() - start);
    const automataNs = Number(context.spans.automata);
    const witnessNs = Number(context.spans.witness);
    if (i >= request.warmup)
      rows.push({case: name, sample: i-request.warmup, verdict, parse_ns: parseNs,
                 check_ns: checkNs, automata_ns: automataNs, witness_ns: witnessNs,
                 other_ns: checkNs - automataNs - witnessNs});
  }
}
process.stdout.write(JSON.stringify(rows));
