#!/usr/bin/env python3
"""Adds "Finding keywords…" (the line under Keywords while Apple's model writes a cutling's keywords, REL-20) to every
Cutling/<lang>.lproj/Localizable.strings, each built on that language's own word for Keywords; regional folders take
their base language, pt-PT its own. Usage: python3 scripts/apply-finding-keywords.py"""
import os, glob
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = "Finding keywords…"
T = {
 "en": "Finding keywords…", "ar": "جارٍ البحث عن الكلمات الرئيسية…", "bg": "Търсят се ключови думи…",
 "bn": "কীওয়ার্ড খোঁজা হচ্ছে…", "ca": "S’estan cercant paraules clau…", "cs": "Hledají se klíčová slova…",
 "da": "Finder nøgleord…", "de": "Stichwörter werden gesucht …", "el": "Εύρεση λέξεων-κλειδιών…",
 "es": "Buscando palabras clave…", "et": "Märksõnade otsimine…", "fa": "در حال یافتن کلیدواژه‌ها…",
 "fi": "Etsitään avainsanoja…", "fil": "Naghahanap ng mga keyword…", "fr": "Recherche de mots-clés…",
 "gu": "કીવર્ડ શોધી રહ્યાં છીએ…", "he": "מחפש מילות מפתח…", "hi": "कीवर्ड ढूँढे जा रहे हैं…",
 "hr": "Traženje ključnih riječi…", "hu": "Kulcsszavak keresése…", "id": "Mencari kata kunci…",
 "it": "Ricerca di parole chiave…", "ja": "キーワードを検索中…", "kn": "ಕೀವರ್ಡ್‌ಗಳನ್ನು ಹುಡುಕಲಾಗುತ್ತಿದೆ…",
 "ko": "키워드를 찾는 중…", "lt": "Ieškoma raktažodžių…", "lv": "Meklē atslēgvārdus…",
 "ml": "കീവേഡുകൾ കണ്ടെത്തുന്നു…", "mr": "कीवर्ड शोधत आहे…", "ms": "Mencari kata kunci…",
 "nb": "Finner nøkkelord …", "nl": "Trefwoorden zoeken…", "or": "କୀୱାର୍ଡ ଖୋଜାଯାଉଛି…",
 "pa": "ਕੀਵਰਡ ਲੱਭੇ ਜਾ ਰਹੇ ਹਨ…", "pl": "Wyszukiwanie słów kluczowych…", "pt": "Buscando palavras-chave…",
 "pt-PT": "A procurar palavras-chave…", "ro": "Se caută cuvinte cheie…", "ru": "Поиск ключевых слов…",
 "sk": "Hľadajú sa kľúčové slová…", "sl": "Iskanje ključnih besed…", "sr": "Тражење кључних речи…",
 "sv": "Söker efter nyckelord …", "sw": "Inatafuta maneno muhimu…", "ta": "முக்கிய சொற்களைத் தேடுகிறது…",
 "te": "కీవర్డ్‌ల కోసం వెతుకుతోంది…", "th": "กำลังค้นหาคำสำคัญ…", "tr": "Anahtar kelimeler bulunuyor…",
 "uk": "Пошук ключових слів…", "ur": "کلیدی الفاظ تلاش کیے جا رہے ہیں…", "vi": "Đang tìm từ khóa…",
 "zh-Hans": "正在查找关键词…", "zh-Hant": "正在尋找關鍵字…",
}
missing = []
for folder in sorted(glob.glob(os.path.join(root, "Cutling/*.lproj"))):
    code = os.path.basename(folder)[:-6]
    if code == "Base": continue
    lang = "en" if code.startswith("en") else code if code in T else code.split("-")[0]
    if lang not in T: missing.append(code); continue
    p = os.path.join(folder, "Localizable.strings")
    text = open(p, encoding="utf8").read()
    if f'"{KEY}" =' in text: continue
    text = text.rstrip("\n") + f'\n\n/* MARK: - Apple Intelligence keywords (REL-20) */\n"{KEY}" = "{T[lang]}";\n'
    open(p, "w", encoding="utf8").write(text)
print("missing:", missing or "none")
