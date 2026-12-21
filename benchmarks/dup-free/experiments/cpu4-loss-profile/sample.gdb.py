import gdb,json,os,random,signal,threading,shlex
gdb.execute("set pagination off")
gdb.execute("set confirm off")
gdb.execute("set disable-randomization off")
gdb.execute("set exec-wrapper taskset -c 4")
gdb.execute("handle SIGINT stop print nopass")
gdb.execute("start "+shlex.quote(os.environ["INPUT"])+" "+os.environ["COUNT"]+" > "+shlex.quote(os.environ["TRIAL"]))
pid=gdb.selected_inferior().pid
rng=random.Random(42)
with open(os.environ["STACKS"],"w") as out:
    for i in range(160):
        timer=threading.Timer(rng.uniform(.006,.022),os.kill,(pid,signal.SIGINT))
        timer.start()
        try: gdb.execute("continue",to_string=True)
        finally: timer.cancel();timer.join()
        if not gdb.selected_inferior().pid: raise RuntimeError("Early exit")
        frame=gdb.newest_frame(); frames=[]
        while frame and len(frames)<60:
            frames.append(frame.name() or "?");frame=frame.older()
        out.write(json.dumps(frames)+"\n")
gdb.execute("continue",to_string=True)
if int(gdb.parse_and_eval("$_exitcode")): raise RuntimeError("Failed")
