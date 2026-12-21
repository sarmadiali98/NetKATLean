import csv,hashlib,json,pathlib,random,subprocess,sys
d=pathlib.Path(sys.argv[1]);lock=json.load(open('benchmarks/dup-free/results/spp-frozen-384/corpus.json'))['cases']
rng=random.Random(741);names=sorted(lock)
with (d/'all.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['case','round','engine','sample','verdict','check_ns'])
 for rnd in range(2):
  rng.shuffle(names)
  for n in names:
   for e in (['baseline','candidate'] if rnd==0 else ['candidate','baseline']):
    raw=subprocess.check_output(['taskset','-c','4',str(d/('spp-'+e)),str(d/'all-inputs'/(n+'.postfix')),'3'],text=True)
    for i,line in enumerate(raw.splitlines()):
     v,_,ns=line.split(','); assert v==str(lock[n]['expected']).lower(),(n,e,v)
     w.writerow([n,rnd,e,i,v,ns])
   f.flush()
print('384 cases complete')
