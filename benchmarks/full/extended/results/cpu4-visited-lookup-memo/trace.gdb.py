import gdb
import json
import os
import shlex

gdb.execute("set pagination off")
gdb.execute("set confirm off")
gdb.execute("set disable-randomization off")
gdb.execute("set exec-wrapper taskset -c 4")
gdb.execute("start regions " + shlex.quote(os.environ["INPUT"]) + " 1 > " + shlex.quote(os.environ["TRIAL"]))
inf = gdb.selected_inferior()
symbols = {
    "union": "l_DyNetKAT_NetKAT_Full_RegionSearch_union",
    "insert_union": "l___private_NetKATLean_Full_Symbolic_0__DyNetKAT_NetKAT_Full_unionDiagram",
}
addresses = {}
for kind, symbol in symbols.items():
    gdb.Breakpoint("*" + symbol, internal=True)
    addresses[int(gdb.parse_and_eval("&" + symbol))] = kind
equals = "l_DyNetKAT_NetKAT_SPP_deq"
buckets, ids, events = {}, {}, []


def retain(address):
    if address & 1:
        return
    count = int.from_bytes(inf.read_memory(address, 4), "little", signed=True)
    if count:
        inf.write_memory(address, (count + (1 if count > 0 else -1)).to_bytes(4, "little", signed=True))


def operand_id(n, k, address):
    key = (n, k, address)
    if key in ids:
        return ids[key]
    retain(address)
    bucket = buckets.setdefault((n, k), [])
    for i, representative in enumerate(bucket, 1):
        retain(address)
        retain(representative)
        call = (f"((unsigned char (*)(void*,void*,void*,void*)) &{equals})"
                f"((void*){n},(void*){k},(void*){address},(void*){representative})")
        if int(gdb.parse_and_eval(call)):
            ids[key] = i
            return i
    bucket.append(address)
    ids[key] = len(bucket)
    return len(bucket)


def word(address):
    return int.from_bytes(inf.read_memory(address, 8), "little")


while True:
    gdb.execute("continue", to_string=True)
    if not inf.pid:
        break
    frame = gdb.newest_frame()
    kind = addresses.get(frame.pc())
    if not kind:
        raise RuntimeError("Unexpected stop")
    n, k, a, b = [int(gdb.parse_and_eval("$" + reg)) for reg in ("rdi", "rsi", "rdx", "rcx")]
    parents = []
    while frame:
        parents.append(frame.name() or "?")
        frame = frame.older()
    context = ("silent" if any("_Full_applyFrontierMemo" in f for f in parents) else
               "outer" if any("_RegionSearch_checkCached" in f for f in parents) else "other")
    if kind == "union":
        operands = []
        while not a & 1:
            operands.append(operand_id(n, k, word(a + 8)))
            a = word(a + 16)
        events.append(dict(kind=kind, context=context, operands=operands))
    else:
        events.append(dict(kind=kind, context=context, operands=[operand_id(n,k,a), operand_id(n,k,b)]))
if int(gdb.parse_and_eval("$_exitcode")):
    raise RuntimeError("Checker failed")
with open(os.environ["TRACE"], "w") as stream:
    json.dump(events, stream, indent=2)
