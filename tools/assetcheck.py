#!/usr/bin/env python3
"""部署後檢查：逐頁確認引用的腳本與樣式真的載得到。用法：assetcheck.py <網站網址>

頁面回 200 不代表工具能用。路徑寫錯時，伺服器常回一頁 HTML，瀏覽器拒絕執行，
整個工具就默默壞掉。網址有無結尾斜線都測，相對路徑的錯誤才抓得到。
"""
import base64, hashlib, pathlib, re, sys, urllib.request
from html.parser import HTMLParser
from urllib.parse import urljoin

ROOT = pathlib.Path(__file__).resolve().parents[1]


class Assets(HTMLParser):
    def __init__(self):
        super().__init__()
        self.found = []

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == 'script' and a.get('src'):
            self.found.append((a['src'], a.get('integrity')))
        elif tag == 'link' and 'stylesheet' in (a.get('rel') or '') and a.get('href'):
            self.found.append((a['href'], a.get('integrity')))


def fetch(url, cache={}):
    if url not in cache:
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 (deploy-check)'})
            with urllib.request.urlopen(req, timeout=15) as r:
                cache[url] = (r.status, r.headers.get_content_type(), r.read(), r.url)
        except Exception as e:
            cache[url] = (getattr(e, 'code', 0), '', b'', url)
    return cache[url]


def problem(url, integrity):
    status, ctype, body, _ = fetch(url)
    if status != 200:
        return f'回應 {status or "連不上"}'
    if ctype == 'text/html':
        return '回傳的是網頁，不是腳本或樣式'
    if integrity:
        algo, _, want = integrity.split()[0].partition('-')
        if base64.b64encode(hashlib.new(algo, body).digest()).decode() != want:
            return '完整性驗證不符，瀏覽器會拒絕載入'
    return None


def main(base):
    base = base.rstrip('/')
    apps = re.findall(r'path\s*=\s*apps/(\S+)', (ROOT / '.gitmodules').read_text())
    bad = []
    for page in [base + '/'] + [f'{base}/{a}{s}' for a in apps for s in ('', '/')]:
        status, _, body, final = fetch(page)
        if status != 200:
            bad.append(f'{page}  回應 {status}')
            continue
        parser = Assets()
        parser.feed(body.decode('utf-8', 'replace'))
        for ref, integrity in parser.found:
            url = urljoin(final, ref)
            why = problem(url, integrity) if url.startswith('http') else None
            if why:
                bad.append(f'{page}  {ref}  {why}')

    # 各工具的無障礙樣式應與母專案那份一致
    master = ROOT / 'assets' / 'a11y.css'
    for copy in sorted(ROOT.glob('apps/*/*/a11y.css')):
        if copy.read_bytes() != master.read_bytes() and b'Tocas UI' in copy.read_bytes():
            bad.append(f'{copy.relative_to(ROOT)}  與 assets/a11y.css 內容不同')

    # 焦點框的顏色只在 a11y.css 定義，工具自己的規則只調整位置
    for app in apps:
        if not (ROOT / 'apps' / app).is_dir() or not list(ROOT.glob(f'apps/{app}/*/a11y.css')):
            continue
        for f in sorted((ROOT / 'apps' / app).rglob('*')):
            if f.suffix not in ('.css', '.php') or f.name == 'a11y.css' or 'vendor' in f.parts:
                continue
            text = f.read_text('utf-8', 'replace')
            if 'Tocas' in (ROOT / 'apps' / app / 'view.php').read_text('utf-8', 'replace') and \
                    re.search(r':focus-visible[^{}]*\{[^}]*outline[^;}]*(?:#1d4ed8|--ts-primary)', text):
                bad.append(f'{f.relative_to(ROOT)}  焦點樣式另外指定了顏色')

    print('\n'.join(bad) if bad else f'{len(apps)} 個工具的腳本與樣式都載得到')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
