from pathlib import Path
import csv,statistics,subprocess,sys
d=Path(sys.argv[1])
inp=Path('benchmarks/full/extended/results/cpu4-covered-partition/inputs/fuzz100k-214.postfix')
ratios=[]
with (d/'fresh.csv').open('w',newline='') as raw:
 w=csv.writer(raw,lineterminator='\n'); w.writerow(['batch','build','check','checker_ns','peak_rss_kib'])
 for batch in range(1,8):
  checks={'baseline':[],'memo':[]}
  for i in range(1,8):
   for build in (('baseline','memo') if (batch+i)%2 else ('memo','baseline')):
    p=subprocess.run(['/usr/bin/time','-f','%M','taskset','-c','4',d/build,'regions',inp,'1'],capture_output=True,text=True,check=True)
    verdict,parsed,ns=p.stdout.strip().split(',')
    assert verdict=='true'
    rss=int(p.stderr.strip()); checks[build].append(int(ns))
    w.writerow([batch,build,i,ns,rss])
  med={key:statistics.median(value) for key,value in checks.items()}
  ratios.append(med['memo']/med['baseline']);print(batch,med,ratios[-1],flush=True)
print('median paired ratio',statistics.median(ratios))
