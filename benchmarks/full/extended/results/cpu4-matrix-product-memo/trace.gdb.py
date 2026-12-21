import gdb
import json
import os
import shlex

gdb.execute("set pagination off")
gdb.execute("set confirm off")
gdb.execute("set disable-randomization off")
gdb.execute("set exec-wrapper taskset -c 4")
gdb.execute("start regions " + shlex.quote(os.environ["INPUT"]) + " 1 > " + shlex.quote(os.environ["TRIAL"]))
image = "l_DyNetKAT_NetKAT_Full_RegionSearch_image"
equals = "l_DyNetKAT_NetKAT_SPP_deq"
gdb.Breakpoint("*" + image, internal=True)
addr = int(gdb.parse_and_eval("&" + image))
inf = gdb.selected_inferior()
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


while True:
    gdb.execute("continue", to_string=True)
    if not inf.pid:
        break
    frame = gdb.newest_frame()
    if frame.pc() != addr:
        raise RuntimeError("Unexpected stop")
    frames = []
    while frame:
        frames.append(frame.name() or "?")
        frame = frame.older()
    if not any("_SilentSquare_power" in f for f in frames):
        continue
    k, n, a, b = [int(gdb.parse_and_eval("$" + reg)) for reg in ("rdi", "rsi", "rdx", "rcx")]
    assert k & n & 1
    events.append({"left": operand_id(n, k, a), "right": operand_id(n, k, b),
                   "fields": k, "values": n})
if int(gdb.parse_and_eval("$_exitcode")):
    raise RuntimeError("Checker failed")
with open(os.environ["TRACE"], "w") as stream:
    json.dump(events, stream, indent=2)
