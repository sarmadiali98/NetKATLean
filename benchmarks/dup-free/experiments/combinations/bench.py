import csv,hashlib,json,pathlib,random,subprocess,sys
d=pathlib.Path(sys.argv[1])
lock=json.load(open('benchmarks/dup-free/results/spp-frozen-384/corpus.json'))['cases']
names=sorted({r['case'] for r in csv.DictReader(open('benchmarks/dup-free/experiments/binary-zero-products/observations.csv'))})
inputs=pathlib.Path(sys.argv[2])
engines=['baseline','A','B','C','AB','AC']
rng=random.Random(104)
with (d/'observations.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['case','round','engine','sample','verdict','check_ns'])
 for rnd in range(3):
  rng.shuffle(names)
  for name in names:
   path=inputs/(name+'.postfix')
   assert hashlib.sha256(path.read_bytes()).hexdigest()==lock[name]['sha256']
   order=engines.copy();rng.shuffle(order)
   for engine in order:
    raw=subprocess.check_output(['taskset','-c','4',str(d/engine),str(path),'3'],text=True)
    for i,line in enumerate(raw.splitlines()):
     v,_,ns=line.split(','); assert v==str(lock[name]['expected']).lower(),(name,engine,v)
     w.writerow([name,rnd,engine,i,v,ns])
   f.flush()
print(len(names),'cases complete')
