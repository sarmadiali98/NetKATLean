"""Count native entries in one verdict-checked region run on CPU 4."""

import gdb
import json
import os
import shlex

gdb.execute("set confirm off")
gdb.execute("set disable-randomization off")
gdb.execute("set exec-wrapper taskset -c 4")

prefix = "l_DyNetKAT_NetKAT_"
private = "l___private_NetKATLean_Full_"
symbols = {
    "prepare": prefix + "Full_prepareSilentRelations",
    "select": private + "Symbolic_0__DyNetKAT_NetKAT_Full_prefersSquaringFrom",
    "square_map": "l_List_mapTR_loop___at_DyNetKAT_NetKAT_Full_prepareSilentRelations___spec__73",
    "apply_matrix": private + "Symbolic_0__DyNetKAT_NetKAT_Full_applyClosed",
    "apply_frontier": private + "Symbolic_0__DyNetKAT_NetKAT_Full_applyFrontierMemo",
    "partition": private + "Regions_0__DyNetKAT_NetKAT_Full_partitionTransitions",
    "accept": private + "Regions_0__DyNetKAT_NetKAT_Full_agreesAt",
    "image": prefix + "Full_RegionSearch_image",
    "join_row": prefix + "SPP_joinRow",
    "memo_lookup": private + "RegionSearch_0__DyNetKAT_NetKAT_Full_RegionSearch_memoImage",
    "combine": prefix + "Full_RegionSearch_combine",
    "at_key": prefix + "Full_RegionSearch_atKey___at___private_NetKATLean_Full_Regions_0__"
    "DyNetKAT_NetKAT_Full_regionControlCheck___spec__16",
}
records = []


class Count(gdb.Breakpoint):
    def __init__(self, event, symbol):
        super().__init__(symbol, internal=True)
        self.event = event

    def stop(self):
        frames = []
        frame = gdb.newest_frame()
        while frame is not None and len(frames) < 64:
            frames.append(frame.name() or "?")
            frame = frame.older()
        records.append({"event": self.event, "frames": frames})
        return False


breakpoints = [Count(event, symbol) for event, symbol in symbols.items()]
path = shlex.quote(os.environ["DYNETKAT_PROFILE_INPUT"])
trials = shlex.quote(os.environ["DYNETKAT_PROFILE_TRIALS"])
gdb.execute(f"run regions {path} 1 > {trials}")
if int(gdb.parse_and_eval("$_exitcode")) or any(b.pending for b in breakpoints):
    raise RuntimeError("Checker failed or a breakpoint symbol did not resolve")
with open(os.environ["DYNETKAT_PROFILE_CALLS"], "w", encoding="utf-8") as stream:
    for record in records:
        stream.write(json.dumps(record) + "\n")
