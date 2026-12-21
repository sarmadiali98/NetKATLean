// Run the unmodified decision functions from the pinned StacKAT artifact.
const fs = require("fs");
const vm = require("vm");
const html = fs.readFileSync(process.argv[2], "utf8");
const source = html.split("<script>")[1].split("// unit tests")[0];
const cases = JSON.parse(fs.readFileSync(0, "utf8"));
const context = { cases, console: { log() {}, assert() {} } };
vm.runInNewContext(source + `
  result = cases.map(([a,b]) => decideLGE(parse(a), parse(b)) === "=");
`, context);
process.stdout.write(JSON.stringify(context.result));
