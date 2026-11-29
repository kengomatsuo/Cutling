# Programmable cutlings strings, group H: the six keys the If form's day and clock gained on 2026-11-29, every language.
# IDs and meanings: BRIEF.md in this folder. Each row: X1 Weekdays, W1 Which Day, W2 Time of Day, D1 the day is %@,
# D2 the day is not %@, then D1 put back into English as it reads inside the If pill.
# X1 is the word for a day from Monday to Friday in the form that also completes D1 ("if today is a weekday"), so most
# languages write it in the singular beside Weekend. F11 (… on this iPad) is F8 with the device changed, written out where
# the language inflects the device's name.
_ROWS = {
    "en": ("Weekdays", "Which Day", "Time of Day", "the day is %@", "the day is not %@", "If the day is Monday"),
    "ja": ("平日", "どの日", "基準の時刻", "今日が%@", "今日が%@以外", "If today is Monday"),
    "de": ("Montag bis Freitag", "Welcher Tag", "Uhrzeit", "heute %@ ist", "heute nicht %@ ist", "If today is Monday"),
    "fr": ("En semaine", "Quel jour", "Heure de la journée", "c’est %@", "ce n’est pas %@", "If it is Monday"),
    "fr-CA": ("Jour de semaine", "Quel jour", "Heure", "c’est %@", "ce n’est pas %@", "If it is Monday"),
    "es": ("Entre semana", "Qué día", "Hora del día", "hoy es %@", "hoy no es %@", "If today is Monday"),
    "es-MX": ("Entre semana", "Qué día", "Hora del día", "hoy es %@", "hoy no es %@", "If today is Monday"),
    "it": ("Giorno infrasettimanale", "Quale giorno", "Ora del giorno", "oggi è %@", "oggi non è %@", "If today is Monday"),
    "pt": ("Dia de semana", "Qual dia", "Hora do dia", "hoje é %@", "hoje não é %@", "If today is Monday"),
    "pt-PT": ("Dia útil", "Que dia", "Hora do dia", "hoje é %@", "hoje não é %@", "If today is Monday"),
    "nl": ("Doordeweeks", "Welke dag", "Tijdstip", "het vandaag %@ is", "het vandaag niet %@ is", "If it is Monday today"),
    "ca": ("Entre setmana", "Quin dia", "Hora del dia", "avui és %@", "avui no és %@", "If today is Monday"),
    "sv": ("Vardag", "Vilken dag", "Tid på dagen", "det är %@", "det inte är %@", "If it is Monday"),
    "da": ("Hverdag", "Hvilken dag", "Tid på døgnet", "det er %@", "det ikke er %@", "If it is Monday"),
    "nb": ("Hverdag", "Hvilken dag", "Tid på døgnet", "det er %@", "det ikke er %@", "If it is Monday"),
    "fi": ("Arkipäivä", "Mikä päivä", "Kellonaika", "tänään on %@", "tänään ei ole %@", "If today is Monday"),
    "ru": ("Будни", "Какой день", "Время суток", "сегодня %@", "сегодня не %@", "If today is Monday"),
    "uk": ("Будні", "Який день", "Час доби", "сьогодні %@", "сьогодні не %@", "If today is Monday"),
    "pl": ("Dzień roboczy", "Który dzień", "Pora dnia", "dziś jest %@", "dziś nie jest %@", "If today is Monday"),
    "cs": ("Všední den", "Který den", "Denní doba", "je dnes %@", "dnes není %@", "If today is Monday"),
    "sk": ("Pracovný deň", "Ktorý deň", "Denná doba", "je dnes %@", "dnes nie je %@", "If today is Monday"),
    "hr": ("Radni dan", "Koji dan", "Doba dana", "je danas %@", "danas nije %@", "If today is Monday"),
    "sl": ("Delovni dan", "Kateri dan", "Čas dneva", "je danes %@", "danes ni %@", "If today is Monday"),
    "sr": ("Радни дан", "Који дан", "Доба дана", "је данас %@", "данас није %@", "If today is Monday"),
    "bg": ("Делничен ден", "Кой ден", "Час от деня", "днес е %@", "днес не е %@", "If today is Monday"),
    "ro": ("Zi lucrătoare", "Ce zi", "Ora din zi", "azi este %@", "azi nu este %@", "If today is Monday"),
    "hu": ("Hétköznap", "Melyik nap", "Időpont", "ma %@ van", "ma nem %@ van", "If today is Monday"),
    "el": ("Καθημερινή", "Ποια ημέρα", "Ώρα ημέρας", "σήμερα είναι %@", "σήμερα δεν είναι %@", "If today is Monday"),
    "tr": ("Hafta İçi", "Hangi Gün", "Günün Saati", "bugün %@ ise", "bugün %@ değilse", "If today is Monday"),
    "id": ("Hari Kerja", "Hari Apa", "Jam", "hari ini %@", "hari ini bukan %@", "If today is Monday"),
    "ms": ("Hari Bekerja", "Hari Apa", "Masa dalam Hari", "hari ini %@", "hari ini bukan %@", "If today is Monday"),
    "vi": ("Ngày thường", "Ngày nào", "Thời gian trong ngày", "hôm nay là %@", "hôm nay không phải là %@", "If today is Monday"),
    "th": ("วันธรรมดา", "วันไหน", "เวลาของวัน", "วันนี้เป็น%@", "วันนี้ไม่ใช่%@", "If today is Monday"),
    "zh-Hans": ("工作日", "哪一天", "时间点", "今天是%@", "今天不是%@", "If today is Monday"),
    "zh-Hant": ("平日", "哪一天", "時間點", "今天是%@", "今天不是%@", "If today is Monday"),
    "ko": ("평일", "어느 날", "특정 시간", "오늘이 %@인", "오늘이 %@이(가) 아닌", "In the case that today is Monday"),
    "fil": ("Lunes Hanggang Biyernes", "Aling Araw", "Oras ng Araw", "%@ ngayon", "hindi %@ ngayon", "If it is Monday today"),
    "ar": ("يوم عمل", "أي يوم", "الوقت خلال اليوم", "كان اليوم %@", "لم يكن اليوم %@", "If today is Monday"),
    "he": ("יום חול", "איזה יום", "שעה", "היום %@", "היום אינו %@", "If today is Monday"),
    "fa": ("روز کاری", "چه روزی", "ساعت روز", "امروز %@ باشد", "امروز %@ نباشد", "If today is Monday"),
    "ur": ("کام کا دن", "کون سا دن", "دن کا وقت", "آج %@ ہو", "آج %@ نہ ہو", "If today is Monday"),
    "hi": ("कार्य दिवस", "कौन-सा दिन", "दिन का समय", "आज %@ है", "आज %@ नहीं है", "If today is Monday"),
    "bn": ("কর্মদিবস", "কোন দিন", "দিনের সময়", "আজ %@ হয়", "আজ %@ না হয়", "If today is Monday"),
    "gu": ("કામકાજનો દિવસ", "કયો દિવસ", "દિવસનો સમય", "આજે %@ હોય", "આજે %@ ન હોય", "If today is Monday"),
    "mr": ("कामकाजाचा दिवस", "कोणता दिवस", "दिवसाची वेळ", "आज %@ असेल", "आज %@ नसेल", "If today is Monday"),
    "pa": ("ਕੰਮ ਵਾਲਾ ਦਿਨ", "ਕਿਹੜਾ ਦਿਨ", "ਦਿਨ ਦਾ ਸਮਾਂ", "ਅੱਜ %@ ਹੈ", "ਅੱਜ %@ ਨਹੀਂ ਹੈ", "If today is Monday"),
    "kn": ("ಕೆಲಸದ ದಿನ", "ಯಾವ ದಿನ", "ದಿನದ ಸಮಯ", "ಇಂದು %@ ಆಗಿದ್ದರೆ", "ಇಂದು %@ ಆಗಿರದಿದ್ದರೆ", "In case today is Monday"),
    "ml": ("പ്രവൃത്തിദിവസം", "ഏത് ദിവസം", "ദിവസത്തിലെ സമയം", "ഇന്ന് %@ ആണെങ്കിൽ", "ഇന്ന് %@ അല്ല എങ്കിൽ", "If today is Monday"),
    "or": ("କାର୍ଯ୍ୟ ଦିବସ", "କେଉଁ ଦିନ", "ଦିନର ସମୟ", "ଆଜି %@ ହୋଇଥାଏ", "ଆଜି %@ ନ ହୋଇଥାଏ", "If today is Monday"),
    "ta": ("வார நாள்", "எந்த நாள்", "நாளின் நேரம்", "இன்று %@", "இன்று %@ இல்லை", "If today is Monday"),
    "te": ("పని దినం", "ఏ రోజు", "రోజులో సమయం", "ఈరోజు %@ అయితే", "ఈరోజు %@ కాకపోతే", "In case today is Monday"),
    "et": ("Tööpäev", "Mis päev", "Kellaaeg", "täna on %@", "täna ei ole %@", "If today is Monday"),
    "lt": ("Darbo diena", "Kuri diena", "Paros laikas", "šiandien %@", "šiandien ne %@", "If today is Monday"),
    "lv": ("Darbdiena", "Kura diena", "Diennakts laiks", "šodien ir %@", "šodien nav %@", "If today is Monday"),
    "sw": ("Siku ya Kazi", "Siku Gani", "Saa ya Siku", "leo ni %@", "leo si %@", "If today is Monday"),
}
# F11 where swapping the device's name in F8 is not enough.
_IPAD = {
    "fi": "Tällä iPadilla ei ole pikakomentoa %@", "pl": "Na tym iPadzie nie ma skrótu %@",
    "cs": "Na tomto iPadu není zkratka %@", "sk": "Na tomto iPade nie je skratka %@", "hr": "Na ovom iPadu nema prečaca %@",
    "sl": "V tem iPadu ni bližnjice %@", "sr": "На овом iPad-у нема пречице %@", "hu": "Ezen az iPaden nincs %@ nevű parancs",
    "tr": "Bu iPad’de %@ adlı bir kestirme yok", "sv": "Ingen genväg heter %@ på den här iPaden",
    "nb": "Ingen snarvei med navnet %@ på denne iPaden", "et": "Selles iPadis pole otseteed nimega %@",
    "zh-Hans": "这台 iPad 上没有名为“%@”的快捷指令", "zh-Hant": "這台 iPad 上沒有名為「%@」的捷徑",
}

def build(existing):
    """The six strings per language; `existing` is the other modules' table, read for F8."""
    out = {}
    for lang, (x1, w1, w2, d1, d2, _) in _ROWS.items():
        f11 = _IPAD.get(lang) or existing[lang]["F8"].replace("iPhone", "iPad")
        out[lang] = {"X1": x1, "W1": w1, "W2": w2, "D1": d1, "D2": d2, "F11": f11}
    return out

T = {}
B = {lang: {"P1(D1)": row[5]} for lang, row in _ROWS.items() if lang not in ("en", "fr-CA", "es-MX")}
