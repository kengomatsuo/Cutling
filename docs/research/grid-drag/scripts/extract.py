import html, re, sys

path, url = sys.argv[1], sys.argv[2]
s = open(path, encoding="utf-8", errors="ignore").read()
m = re.search(r"<h1.*?(?=<footer|Helpful\?|Was this)", s, re.S) or re.search(r"<body.*", s, re.S)
b = m.group(0) if m else s
b = re.sub(r"<(script|style)[^>]*>.*?</\1>", "", b, flags=re.S)
imgs = re.findall(r"<img[^>]+src=[\"']([^\"']+)[\"']", b)
alts = re.findall(r"<img[^>]+alt=[\"']([^\"']*)[\"']", b)
txt = html.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", b))).strip()
print(f"{url} | fetched 2026-11-29 with curl")
print()
print(txt)
print()
print("IMAGES")
for i in imgs:
    print(i)
print("ALT TEXT")
for a in alts:
    print(a)
