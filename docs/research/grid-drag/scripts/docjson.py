import json, sys
def txt(n):
    if isinstance(n, dict):
        out = ""
        t = n.get("type")
        if t == "text": out += n.get("text", "")
        if t == "codeVoice": out += "`" + n.get("code", "") + "`"
        if t == "codeListing": out += "\n```\n" + "\n".join(n.get("code", [])) + "\n```\n"
        if t == "heading": out += "\n## " + n.get("text", "") + "\n"
        if t == "reference": out += "[" + n.get("identifier", "").split("/")[-1] + "]"
        for k in ("inlineContent", "content", "items"):
            if k in n: out += " ".join(txt(c) for c in n[k]) + " "
        if t == "paragraph": out += "\n"
        return out
    if isinstance(n, list): return " ".join(txt(c) for c in n)
    return ""
d = json.load(open(sys.argv[1]))
print(sys.argv[2] + " | fetched 2026-11-29 with curl (JSON behind the doc page)")
m = d.get("metadata", {})
print("TITLE", m.get("title"), "PLATFORMS", [(p.get("name"), p.get("introducedAt")) for p in m.get("platforms", [])])
print(txt(d.get("abstract", [])))
print(txt(d.get("primaryContentSections", [])))
