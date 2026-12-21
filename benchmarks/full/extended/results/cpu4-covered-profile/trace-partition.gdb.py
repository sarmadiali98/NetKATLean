"""Capture exact structural operand IDs in snapshot partitioning."""
import gdb
import json
import os
import shlex

gdb.execute("set pagination off")
gdb.execute("set confirm off")
gdb.execute("set disable-randomization off")
gdb.execute("set exec-wrapper taskset -c 4")
source = shlex.quote(os.environ["DYNETKAT_PROFILE_INPUT"])
gdb.execute(f"start regions {source} 1")

partition = "l___private_NetKATLean_Full_Regions_0__DyNetKAT_NetKAT_Full_partitionTransitions"
combine = "l_DyNetKAT_NetKAT_Full_RegionSearch_combine"
equals = "l_DyNetKAT_NetKAT_SPP_deq"
for symbol in (partition, combine):
    gdb.Breakpoint("*" + symbol, internal=True)
entries = {int(gdb.parse_and_eval("&" + name)): name for name in (partition, combine)}
inferior = gdb.selected_inferior()
representatives = {}
identity_by_pointer = {}
query = 0
events = []

def retain(address):
    """Mirror lean_inc with every thread stopped at a breakpoint."""
    if address & 1:
        return
    count = int.from_bytes(inferior.read_memory(address, 4), "little", signed=True)
    if count:
        incremented = count + (1 if count > 0 else -1)
        inferior.write_memory(address, incremented.to_bytes(4, "little", signed=True))

def operand_id(fields, values, address):
    pointer_key = (fields, values, address)
    if pointer_key in identity_by_pointer:
        return identity_by_pointer[pointer_key]
    # Keep a ref even for equal objects so recorded pointer IDs cannot be reused.
    retain(address)
    bucket = representatives.setdefault((fields, values), [])
    for index, representative in enumerate(bucket, 1):
        # Lean's generated equality consumes its diagram arguments.
        retain(address)
        retain(representative)
        call = (f"((unsigned char (*)(void*,void*,void*,void*)) &{equals})"
                f"((void*){values},(void*){fields},(void*){address},(void*){representative})")
        if int(gdb.parse_and_eval(call)):
            identity_by_pointer[pointer_key] = index
            return index
    bucket.append(address)
    index = len(bucket)
    identity_by_pointer[pointer_key] = index
    return index

while True:
    gdb.execute("continue", to_string=True)
    if not inferior.pid:
        break
    frame = gdb.newest_frame()
    symbol = entries.get(frame.pc())
    if symbol == partition:
        query += 1
        continue
    if symbol != combine:
        raise RuntimeError(f"Unexpected debugger stop in {frame.name()}")
    parents = []
    while frame is not None:
        parents.append(frame.name() or "?")
        frame = frame.older()
    if not any("_Full_regions" in f for f in parents):
        continue
    fields, values, subtract, left, right = [
        int(gdb.parse_and_eval("$" + register))
        for register in ("rdi", "rsi", "dl", "rcx", "r8")
    ]
    assert fields & values & 1 and subtract in (0, 1)
    events.append(dict(query=query, subtract=bool(subtract),
                       left=operand_id(fields, values, left),
                       right=operand_id(fields, values, right)))
if int(gdb.parse_and_eval("$_exitcode")):
    raise RuntimeError("Checker failed")
with open(os.environ["DYNETKAT_PROFILE_OPERANDS"], "w") as stream:
    json.dump({"partitions": query, "events": events}, stream, indent=2)
