"""Runs the benchmark app once and samples GPU use, CPU time and memory.

Usage: bench.py APP OUT.json [REVERSE=1] [ONLY=scenario:kind,...] [MS=1900]
"""
import json, os, re, subprocess, sys, threading, time
app, out = sys.argv[1:3]
extra = dict(a.split('=', 1) for a in sys.argv[3:])
gpu, stop = [], False
def sample():
    while not stop:
        t = time.time() * 1000
        o = subprocess.run(['ioreg', '-r', '-d', '1', '-c', 'IOAccelerator'], capture_output=True, text=True).stdout
        m = re.search(r'"Device Utilization %"=(\d+)', o)
        if m: gpu.append((t, int(m[1])))
        time.sleep(.15)
def usage(pid):
    o = subprocess.run(['ps', '-o', 'time=,rss=', '-p', str(pid)], capture_output=True, text=True).stdout.split()
    if len(o) != 2 or o[1] == '0': return None
    p = o[0].split(':'); return float(p[-1]) + 60 * float(p[-2]), int(o[1]) // 1024
# App Nap slows down an app that was idle for a while. The flag lasts for this run only.
p = subprocess.Popen([app, '-NSAppSleepDisabled', 'YES'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env={**os.environ, **extra})
threading.Thread(target=sample, daemon=True).start()
killer = threading.Timer(float(extra.get('LIMIT', 110)), p.kill); killer.start()
rows, env, log = {}, '', []
for line in p.stdout:
    f = line.split()
    if not f: continue
    if f[0] == 'ENV': env = line.strip()
    elif f[0] in ('BEGIN', 'END'): rows.setdefault((f[1], f[2]), {})[f[0]] = (float(f[3]), usage(p.pid))
    elif f[0] == 'RESULT': rows[(f[1], f[2])]['r'] = f[3:]
    else: log.append(line.strip())
stop = True; killer.cancel(); p.wait()
res = []
for (sc, k), v in rows.items():
    if 'r' not in v: continue
    (a, ua), (b, ub) = v['BEGIN'], v['END']
    g = sorted(x for t, x in gpu if a + 500 < t < b)
    ok = ua and ub
    res.append(dict(sc=sc, kind=k, cpu=round((ub[0] - ua[0]) / (b - a) * 1e5, 1) if ok else None,
                    rss=[ua[1], ub[1]] if ok else None, gpu=g[len(g)//2] if g else None, r=v['r']))
# Far fewer frames than the display shows means that the window was throttled,
# for example because it was covered. Those numbers mean nothing.
hz = float(re.search(r'hz=([\d.]+)', env)[1])
ms = float(extra.get('MS', 1900))
idle = ('offscreen', 'hidden_tab')
for r in res: r['valid'] = r['sc'] in idle or int(r['r'][0][2:]) > hz * ms / 1000 * .85
json.dump(dict(env=env, log=log[:10], res=res), open(out, 'w'), indent=1)
print(env, '| exit', p.returncode, '| cases', len(res), '|', [l for l in log if 'mpeller' in l or 'rror' in l][:3])
for r in res: print(f"{r['sc']:14}{r['kind']:13} cpu%={str(r['cpu']):<6} gpu%={str(r['gpu']):<4} mb={r['rss']}  {' '.join(r['r'])}{'' if r['valid'] else '  INVALID: throttled'}")
