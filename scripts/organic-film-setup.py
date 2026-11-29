#!/usr/bin/env python3
"""organic-film-setup.py <organic-words.json> <lang> <out> <film...>   writes what scripts/organic-film-takes.sh hands the simulator
for each film: web/arrival-<lang>.html for the arrival film (words.page) and web/notes-<lang>.html, the page the prompt film
copies from (words.note)."""
import html, json, os, sys

words_path, lang, out, films = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
all_words = json.load(open(words_path))
os.makedirs(os.path.join(out, "web"), exist_ok=True)


for film in films:
    w = all_words[f"cutling-{film}"][lang]
    if film == "prompt":
        # The note, an editable page that fills the screen, so the edit menu offers Select All and takes it whole.
        open(os.path.join(out, "web", f"notes-{lang}.html"), "w").write(f"""<!doctype html><html lang="{lang}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1"><title>{html.escape(w.get("note_title", "Notes"))}</title>
<style>html,body{{margin:0;height:100%;background:#fffdf7}}div{{box-sizing:border-box;min-height:100%;padding:24px 20px;white-space:pre-wrap;
font:17px/1.45 -apple-system,system-ui;color:#222;outline:none}}</style></head>
<body><div contenteditable="true" autocorrect="off" spellcheck="false">{html.escape(w["note"])}</div></body></html>""")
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
