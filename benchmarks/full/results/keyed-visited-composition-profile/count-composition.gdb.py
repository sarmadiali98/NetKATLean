import gdb
import json
import os

gdb.execute("set confirm off")
gdb.execute("set disable-randomization off")
gdb.execute("set exec-wrapper taskset -c 4")

class Count(gdb.Breakpoint):
    def __init__(self, event, symbol):
        super().__init__(symbol, internal=True)
        self.event = event

    def stop(self):
        frames = []
        frame = gdb.newest_frame()
        while frame is not None:
            frames.append(frame.name() or "?")
            frame = frame.older()
        records.append({"event": self.event, "frames": frames})
        return False

records = []
symbols = {
    "image": "l_DyNetKAT_NetKAT_Full_RegionSearch_image",
    "union": "l_DyNetKAT_NetKAT_Full_RegionSearch_union",
    "diagonalRegion": "l_DyNetKAT_NetKAT_SPP_diagonalRegion",
    "same": "l_DyNetKAT_NetKAT_SPP_same",
    "joinRow": "l_DyNetKAT_NetKAT_SPP_joinRow",
    "composeSparseLeft": "l_DyNetKAT_NetKAT_SPP_composeSparseLeft",
    "agreesAt": "l___private_NetKATLean_Full_Regions_0__DyNetKAT_NetKAT_Full_agreesAt",
}
breakpoints = [Count(event, symbol) for event, symbol in symbols.items()]
gdb.execute("run regions " + os.environ["DYNETKAT_PROFILE_INPUT"] + " 1")
if int(gdb.parse_and_eval("$_exitcode")) or any(b.pending for b in breakpoints):
    raise RuntimeError("Checker failed or a breakpoint symbol did not resolve")
with open(os.environ["DYNETKAT_PROFILE_CALLS"], "w") as stream:
    for record in records:
        stream.write(json.dumps(record) + "\n")
