import json, zipfile, hashlib, glob, sys
d = json.load(open('parts/latest.json', encoding='utf8'))['pack']; sha = lambda b: hashlib.sha256(b).hexdigest(); assert d['version'] == '2.3.3'
for k in ('zip', 'mrpack'):
    b = b''.join(open(p, 'rb').read() for p in sorted(glob.glob(f'parts/{k}.*'))); assert len(b) == d[k]['size'] and sha(b) == d[k]['sha256'], k; n = 'out/' + d[k]['url'].split('/')[-1]; open(n, 'wb').write(b); z = zipfile.ZipFile(n); assert z.testzip() is None; print(n, len(b))
for f in d['files']:
    if '/releases/download/v2.3.3/' not in f['url']: continue
    b = z.read('overrides/' + f['path']); assert len(b) == f['size'] and sha(b) == f['sha256'], f['path']; open('out/' + f['url'].split('/')[-1], 'wb').write(b); print(f['path'], len(b))
