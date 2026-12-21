// Time the unmodified PLDI decision function after parsing and warmup.
const fs = require("fs");
const vm = require("vm");
const html = fs.readFileSync(process.argv[2], "utf8");
const source = html.split("<script>")[1].split("// unit tests")[0];
const request = JSON.parse(fs.readFileSync(0, "utf8"));
const context = { console: { log() {}, assert() {} } };
vm.runInNewContext(source + `
  parsePair = ([a,b]) => [parse(a), parse(b)];
  checkPair = ([a,b]) => decideLGE(a,b) === "=";
`, context);
const results = [];
for (const [name, a, b] of request.cases) {
  let start = process.hrtime.bigint();
  const pair = context.parsePair([a, b]);
  const parseNs = Number(process.hrtime.bigint() - start);
  for (let i = 0; i < request.warmup; i++) context.checkPair(pair);
  for (let i = 0; i < request.samples; i++) {
    start = process.hrtime.bigint();
    const verdict = context.checkPair(pair);
    const checkNs = Number(process.hrtime.bigint() - start);
    results.push({case: name, sample: i, verdict, parse_ns: parseNs, checker_ns: checkNs});
  }
}
process.stdout.write(JSON.stringify(results));
