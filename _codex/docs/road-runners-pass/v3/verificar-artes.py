"""Python 3. Executar da pasta extraída para conferir as seis URLs públicas."""
import hashlib, pathlib, urllib.request
root = pathlib.Path(__file__).resolve().parent
base = 'https://gorunners.roadrunners.run/rr-pass/v3/'
for path in sorted((root/'artes').iterdir()):
    if path.suffix not in ['.png','.svg','.jpg']: continue
    url = base + path.name
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent':'RunnerHub-Wallet-Assets/3.0'}), timeout=20) as r:
        data = r.read()
        if r.status != 200 or r.url != url or not r.headers.get_content_type().startswith('image/') or data != path.read_bytes():
            raise RuntimeError(url)
        print(hashlib.sha256(data).hexdigest(),url)
