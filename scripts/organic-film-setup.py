#!/usr/bin/env python3
"""organic-film-setup.py <organic-words.json> <lang> <out> <film...>   writes what scripts/organic-film-takes.sh hands the simulator
for each film: contacts-<lang>-<film>.vcf and sms-<lang>-<film>.json for a Messages film (driver: words.contact; shop:
words.customers), web/arrival-<lang>.html for the arrival film (words.page). Each person gets a 202-555-01xx number, set aside for
fiction: <l><n>, l = 9 en, 8 id, 7 ja; n = 0 the driver's customer, 1.. the shop's."""
import html, json, os, sys

words_path, lang, out, films = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
all_words = json.load(open(words_path))
digit = {"en": 9, "id": 8, "ja": 7}[lang]
os.makedirs(os.path.join(out, "web"), exist_ok=True)


def vcard(name, number):
    # Japanese threads are named by family name, the others by first name alone.
    n = f"{name};;;;" if lang == "ja" else f";{name};;;"
    return f"BEGIN:VCARD\nVERSION:3.0\nN:{n}\nFN:{name}\nTEL;TYPE=CELL:{number}\nEND:VCARD\n"


for film in films:
    w = all_words[f"cutling-{film}"][lang]
    people = []
    if film == "prompt":
        people = [(w["contact"], [w["note"]])]
    elif film == "driver":
        incoming = w.get("incoming") or w.get("customers", [{}])[0].get("incoming", [])
        people = [(w["contact"], incoming)]
    elif film == "shop":
        people = [(c["name"], c.get("incoming", [])) for c in w["customers"]]
    if people:
        start = {"driver": 0, "prompt": 5}.get(film, 1)
        nums = [f"+120255501{digit}{start + i}" for i in range(len(people))]
        open(os.path.join(out, f"contacts-{lang}-{film}.vcf"), "w").write("".join(vcard(n, num) for (n, _), num in zip(people, nums)))
        json.dump([{"number": num, "incoming": inc} for (_, inc), num in zip(people, nums)],
                  open(os.path.join(out, f"sms-{lang}-{film}.json"), "w"), ensure_ascii=False)
    if film == "arrival":
        p = w["page"]
        fields = "".join(
            f'<label><span>{html.escape(f["label"])}</span><input type="text" autocomplete="off" autocorrect="off" spellcheck="false"></label>'
            for f in p["fields"])
        page = f"""<!doctype html><html lang="{lang}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<title>{html.escape(p["title"])}</title>
<style>
  body {{ margin: 0; font: 17px/1.35 -apple-system, system-ui, sans-serif; background: #f2f2f6; color: #111; }}
  header {{ padding: 28px 22px 10px; }}
  h1 {{ font-size: 28px; line-height: 1.15; margin: 0 0 6px; letter-spacing: -.4px; }}
  p.sub {{ margin: 0; color: #6b6b72; font-size: 15px; }}
  form {{ margin: 14px 16px; background: #fff; border-radius: 14px; padding: 6px 16px 16px; }}
  label {{ display: block; padding-top: 14px; }}
  label span {{ display: block; font-size: 13px; color: #6b6b72; margin-bottom: 6px; text-transform: uppercase; letter-spacing: .4px; }}
  input {{ width: 100%; box-sizing: border-box; font: 17px -apple-system, system-ui; padding: 12px; border: 1px solid #d6d6dc; border-radius: 10px; background: #fafafc; }}
  input:focus {{ outline: none; border-color: #2a6df4; background: #fff; }}
  button {{ margin-top: 20px; width: 100%; font: 600 17px -apple-system, system-ui; padding: 14px; border: 0; border-radius: 12px; background: #2a6df4; color: #fff; }}
</style></head><body>
<header><h1>{html.escape(p["title"])}</h1>{f'<p class="sub">{html.escape(p["subtitle"])}</p>' if p.get("subtitle") else ""}</header>
<form onsubmit="return false">{fields}<button type="button">{html.escape(p.get("button", "Submit"))}</button></form>
</body></html>"""
        open(os.path.join(out, "web", f"arrival-{lang}.html"), "w").write(page)
print("set up", lang, " ".join(films))
