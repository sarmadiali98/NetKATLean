import csv,hashlib,json,pathlib,subprocess,sys,statistics
d=pathlib.Path(sys.argv[1]); lock=json.load(open('benchmarks/dup-free/results/spp-frozen-384/corpus.json'))['cases']
names=[k for k,v in sorted(lock.items()) if (d/'inputs'/f'{k}.postfix').exists() and hashlib.sha256((d/'inputs'/f'{k}.postfix').read_bytes()).hexdigest()==v['sha256']]
selected=[k for k in names if lock[k]['group']=='custom']
for prefix in ['flip-','inc-']:
 group=[k for k in names if k.startswith(prefix)]
 selected+=group[::max(1,len(group)//12)][:12]
with (d/'observations.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['case','round','engine','sample','verdict','check_ns'])
 for rnd in range(3):
  for name in selected:
   for engine in (['baseline','candidate'] if rnd%2==0 else ['candidate','baseline']):
    raw=subprocess.check_output(['taskset','-c','4',str(d/('spp-'+engine)),str(d/'inputs'/f'{name}.postfix'),'3'],text=True)
    for i,line in enumerate(raw.splitlines()):
     v,_,ns=line.split(','); assert v==str(lock[name]['expected']).lower(),(name,v)
     w.writerow([name,rnd,engine,i,v,ns])
   f.flush()
print('cases',len(selected))
