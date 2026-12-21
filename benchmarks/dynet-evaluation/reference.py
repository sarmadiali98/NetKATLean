import copy
import json
import multiprocessing as mp
import os
from pathlib import Path
import runpy
import sys
import time

source, maude, katbv, mode, seed, *paths = sys.argv[1:]
mp.set_start_method("fork")
sys.path.insert(0, source)
from src.python.preprocess import Preprocessing
from src.python.dynetkat import DyNetKAT
from src.python.netkat_parser import NetKATComm

original_init = NetKATComm.__init__
def case_local(self, direct, binary, backend, outfile):
    original_init(self, direct, binary, backend, os.path.basename(outfile))
NetKATComm.__init__ = case_local

def span(tag, start, stop):
    print(tag, start, stop, file=sys.stderr, flush=True)

if mode == "raw":
    # Use the original raw CLI, including its normal serialization and output.
    preprocess = Preprocessing.preprocess
    decide = DyNetKAT.decide
    def observed_preprocess(self, data):
        start = time.monotonic_ns()
        answer = preprocess(self, data)
        span("prepare", start, time.monotonic_ns())
        return answer
    def observed_decide(self, data):
        start = time.monotonic_ns()
        answer = decide(self, data)
        span(seed, start, time.monotonic_ns())
        return answer
    Preprocessing.preprocess = observed_preprocess
    DyNetKAT.decide = observed_decide
    sys.argv = [str(Path(source) / "dnk.py"), maude, katbv, seed, "-t", "1", "-s"]
    runpy.run_path(sys.argv[0], run_name="__main__")
    sys.exit(0)

start = time.monotonic_ns()
data = json.loads(Path(seed).read_text())
data["file_name"] = data["module_name"] + ".maude"
groups = [(path, json.loads(Path(path).read_text())["properties"]) for path in paths]
stop = time.monotonic_ns()
span("load", start, stop)
backend = "netkat-idd"
args = (source, maude, katbv, backend, str(Path(source) / "src/maude/preprocess.maude"),
        str(Path(source) / "src/maude/dnk.maude"))
start = time.monotonic_ns()
prepared = Preprocessing(*args, False, 1).preprocess(data)
stop = time.monotonic_ns()
span("prepare", start, stop)
module = Path(source) / data["file_name"]
module_bytes = module.read_bytes()
snapshot = copy.deepcopy(prepared)
for path, properties in groups:
    request = dict(prepared, properties=properties)
    decision = DyNetKAT(*args, 1)
    start = time.monotonic_ns()
    result = decision.decide(request)
    stop = time.monotonic_ns()
    span(path, start, stop)
    assert prepared == snapshot and module.read_bytes() == module_bytes, path
    assert request["properties"] == json.loads(Path(path).read_text())["properties"], path
    print(json.dumps({"input": path, "results": [
        [str(packet), index, verdict] for (packet, index), (verdict, _) in result.items()
    ]}), flush=True)
