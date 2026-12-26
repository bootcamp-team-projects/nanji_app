"""Port of original NanjiPredictionEngine ridge training, using original pinned datasets.
No dependencies outside Python standard library; data remains in build temp directory.
"""
import csv, json, math, statistics, sys
from collections import defaultdict
from datetime import datetime
from pathlib import Path
root=Path(sys.argv[1]); output=Path(sys.argv[2])
def rows(p):
    with open(p,encoding='utf-8-sig',newline='') as f: yield from csv.DictReader(f)
def truth(v): return int(str(v).lower() in ('true','1','1.0'))
def date(v):return datetime.fromisoformat(v)
def finite(v):
    try:
        x=float(v);return x if math.isfinite(x) else None
    except (ValueError,TypeError):return None
weights=defaultdict(dict)
for r in rows(root/'weights.csv'): weights[r['weight_type']][int(r['key'])]=float(r['value'])
data=[r for r in rows(root/'dataset.csv') if 2022<=int(r['year'])<=2025]
assert len(data)>30000, 'Training dataset incomplete'
base=defaultdict(list); weather={}; mdh=defaultdict(list); hour=defaultdict(list)
for r in data:
    if int(r['year'])<=2023:base[(truth(r['is_holiday_or_weekend']),int(r['hour']))].append(float(r['estimated_active_cars_change']))
base={k:statistics.mean(v) for k,v in base.items()}
for y in range(2022,2027):
    for r in rows(root/f'weather{y}.csv'):
        d=date(r['datetime']);w=finite(r['wind_gusts_10m'])
        if w is not None and d not in weather:
            weather[d]=w;mdh[f'{d.month}-{d.day}-{d.hour}'].append(w);hour[d.hour].append(w)
wm={k:statistics.median(v) for k,v in mdh.items()}
wh={str(k):statistics.median(v) for k,v in hour.items()}
wind_median=statistics.median([weather[d] for r in data if (d:=date(r['datetime'])) in weather])
def features(r):
    d=date(r['datetime']);h=d.hour;m=d.month;off=truth(r['is_holiday_or_weekend'])
    mw=weights['month_weight'].get(m,1.);hw=weights['hour_weight'].get(h,1.)
    return [base.get((off,h),0.)*mw*hw,mw,hw,off,math.sin(2*math.pi*h/24),math.cos(2*math.pi*h/24),math.sin(2*math.pi*m/12),math.cos(2*math.pi*m/12),truth(r['is_holiday']),weather.get(d,wind_median)]
x=[features(r) for r in data];y=[float(r['estimated_active_cars_change']) for r in data]
n=len(x);p=10;means=[statistics.mean(c) for c in zip(*x)];scales=[statistics.pstdev(c) or 1 for c in zip(*x)];ym=statistics.mean(y)
# Ridge alpha=100, same population scaling and intercept as sklearn Pipeline.
a=[[0.0]*p for _ in range(p)];b=[0.0]*p
for row,target in zip(x,y):
    z=[(v-means[i])/scales[i] for i,v in enumerate(row)]
    for i in range(p):
        b[i]+=z[i]*(target-ym)
        for j in range(i,p):a[i][j]+=z[i]*z[j]
for i in range(p):
    a[i][i]+=100
    for j in range(i):a[i][j]=a[j][i]
for i in range(p):
    pivot=max(range(i,p),key=lambda k:abs(a[k][i]));a[i],a[pivot]=a[pivot],a[i];b[i],b[pivot]=b[pivot],b[i]
    k=a[i][i];a[i]=[v/k for v in a[i]];b[i]/=k
    for j in range(p):
        if i==j:continue
        k=a[j][i];a[j]=[v-k*w for v,w in zip(a[j],a[i])];b[j]-=k*b[i]
assert all(math.isfinite(v) for v in b)
out={'available':True,'version':'weather_only_extended_final_live_port','trainingRows':n,'period':'2022–2025','alpha':100,'means':means,'scales':scales,'coef':b,'intercept':ym,'monthWeight':weights['month_weight'],'hourWeight':weights['hour_weight'],'base':{f'{k[0]}-{k[1]}':v for k,v in base.items()},'windMonthDayHour':wm,'windHour':wh,'windMedian':wind_median,'windExact':{d.isoformat():v for d,v in weather.items() if d.year==2026}}
output.write_text(json.dumps(out,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
print(f'Original Ridge model port trained: {n} hourly rows, {p} features, alpha=100')
