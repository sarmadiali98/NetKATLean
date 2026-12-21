import csv,collections,statistics,pathlib,subprocess,sys,random,json
d=pathlib.Path(sys.argv[1]);v=collections.defaultdict(list)
for r in csv.DictReader((d/'all.csv').open()):v[r['case'],r['engine']].append(int(r['check_ns']))
names={n for n,e in v}
ratio=lambda n:statistics.median(v[n,'candidate'])/statistics.median(v[n,'baseline'])
gap=lambda n:statistics.median(v[n,'candidate'])-statistics.median(v[n,'baseline'])
selected=set(sorted(names,key=ratio,reverse=True)[:8]+sorted(names,key=gap,reverse=True)[:8]+['flip-36','flip-38','flip-43'])
lock=json.load(open('benchmarks/dup-free/results/spp-frozen-384/corpus.json'))['cases']
rng=random.Random(44)
with (d/'target.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['case','round','engine','sample','verdict','check_ns'])
 for rnd in range(5):
  names=sorted(selected);rng.shuffle(names)
  for n in names:
   for e in (['baseline','candidate'] if rnd%2==0 else ['candidate','baseline']):
    raw=subprocess.check_output(['taskset','-c','4',str(d/('spp-'+e)),str(d/'all-inputs'/(n+'.postfix')),'5'],text=True)
    for i,line in enumerate(raw.splitlines()):
     b,_,ns=line.split(','); assert b==str(lock[n]['expected']).lower();w.writerow([n,rnd,e,i,b,ns])
print(len(selected),'target cases complete')
