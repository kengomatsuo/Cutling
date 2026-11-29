# Group C smart fill-in strings: pl cs sk sl hr sr bg uk ro.
# 57 strings each, in the order of keys.json. Written from the screen, not from the English.
# Feature names and Apple's macOS names are variables so every card names one thing one way.

def _pl():
    FO = "Uzupełnianie z innych okien"; FS = "Uzupełnianie ze zrzutu ekranu okna"
    SET = "Ustawienia Cutlinga"; NEV = "Nigdy nie czytaj"
    REC = "Nagrywanie ekranu i dźwięku systemu"; ACC = "Prywatność i ochrona › Dostępność"
    OFF = f"Wyłączysz to w dowolnej chwili: {SET} › "
    return [
        "Brak", "Sugeruj", "Automatycznie", "Następne pole",
        "Źródło: %@", "Odczytano ze zrzutu ekranu: %@", "%@: nic nie znaleziono", "Odczytuję %@…",
        "Skopiowany tekst", "Uzupełnianie z innych okien jest wyłączone", "Otwórz Ustawienia systemowe",
        "Wymaga zgody na odczyt okien", "Wymaga zgody na podgląd okna", "Włączy się po ponownym otwarciu Cutlinga",
        "Otwórz ponownie", "Przygotowuję czytnik tekstu Apple, około 2 minut",
        "Uzupełnij ze skopiowanego tekstu", "Numer zamówienia", "Kwota",
        "Uzupełnić tę odpowiedź z innego okna?",
        f"Gdy otworzysz odpowiedź z polami do uzupełnienia, Cutling odczyta słowa z okna, w którym wpisywano tekst, **na tym Macu**, i wstawi znalezione imiona, daty i numery. Nic, co odczyta, nie jest zapisywane ani wysyłane. {OFF}{FO}.",
        "Pola oznaczone jako hasła nigdy nie są odczytywane.",
        "Włącz", "Dalej macOS o coś zapyta",
        f"macOS napisze, że Cutling chce „sterować tym komputerem”. To jego określenie każdej aplikacji, która czyta inne okna. Cutling używa tego tylko do odczytu okna, w którym wpisywano tekst, i do wklejania. Włącz Cutling tutaj: {ACC}.",
        FO,
        "Odczytuje okno, w którym wpisywano tekst, gdy otwierasz odpowiedź z polami do uzupełnienia. Odczyt odbywa się na tym Macu, bez zapisu i wysyłania.",
        f"Dostępność pozwala Cutlingowi wklejać do aplikacji, której używano, a przy włączonym ustawieniu {FO} także odczytywać jej okno.",
        "Odczytać %@ ze zrzutu ekranu?",
        f"%@ nie pozwala innym aplikacjom czytać swojego tekstu, więc Cutling może zamiast tego użyć jednego zrzutu jego okna, odczytanego **na tym Macu**, by wypisać znalezione dane. Zrzut nie jest zapisywany ani wysyłany. {OFF}{FO}.",
        f"Cutling nie widzi pól haseł na zrzucie ekranu. Menedżery haseł i inne aplikacje z listy „{NEV}” nigdy nie są przechwytywane.",
        f"Gdy otworzysz odpowiedź z polami do uzupełnienia, Cutling zrobi jeden zrzut okna, w którym wpisywano tekst, odczyta jego słowa **na tym Macu** i wypisze znalezione imiona, daty i numery. Zrzut nie jest zapisywany ani wysyłany. {OFF}{FS}.",
        f"macOS ostrzega o całym ekranie. Cutling robi jeden zrzut okna, w którym wpisywano tekst, i nie nagrywa dźwięku. Włącz Cutling tutaj: Prywatność i ochrona › {REC}. macOS poprosi o ponowne otwarcie Cutlinga i może pytać znowu co miesiąc. Pierwszy odczyt trwa około 2 minut, gdy przygotowuje się czytnik tekstu Apple działający na urządzeniu.",
        "Użyj zrzutu ekranu, gdy aplikacja nie udostępnia tekstu",
        f"Robi jeden zrzut tego okna, gdy otwierasz odpowiedź z polami do uzupełnienia, i odczytuje go na tym Macu. Zrzut nie jest zapisywany. Wymaga: {REC}.",
        FS,
        f"Robi jeden zrzut okna, w którym wpisywano tekst, gdy otwierasz odpowiedź z polami do uzupełnienia, i odczytuje go na tym Macu. Zrzut nie jest zapisywany ani wysyłany. Wymaga: {REC}.",
        NEV, "Dodaj aplikację…", "Usuń %@",
        "Szukam imienia…", "Imię z tekstu", "Nadawca",
        "Znajdowanie imion przez Apple Intelligence",
        "Działa na tym Macu. Nic nie jest wysyłane do Apple ani używane do trenowania modelu.",
        "Do", "Szukaj w skopiowanym tekście", "Nic nie znaleziono w skopiowanym tekście", "Znaleziono",
        "Nic tu nie pasuje do pola", "Pokaż na klawiaturze przez 10 minut", "Uzupełnij Cutling",
        f"Gdy Cutling widzi, że kursor jest w polu hasła, nie robi zrzutu. Aplikacje z listy „{NEV}” nigdy nie są przechwytywane.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _cs():
    FO = "Vyplňování z jiných oken"; FS = "Vyplňování ze snímku okna"
    SET = "Nastavení Cutlingu"; NEV = "Nikdy nečíst"
    REC = "Nahrávání obrazovky a zvuku systému"; ACC = "Soukromí a zabezpečení › Zpřístupnění"
    OFF = f"Kdykoli to vypnete: {SET} › "
    return [
        "Nic", "Navrhovat", "Automaticky", "Další pole",
        "Zdroj: %@", "Přečteno ze snímku obrazovky: %@", "%@: nic nenalezeno", "Čtu %@…",
        "Zkopírovaný text", "Vyplňování z jiných oken je vypnuté", "Otevřít Nastavení systému",
        "Vyžaduje oprávnění číst okna", "Vyžaduje oprávnění vidět okno", "Zapne se po opětovném otevření Cutlingu",
        "Otevřít znovu", "Připravuje se čtečka textu Apple, asi 2 minuty",
        "Vyplnit ze zkopírovaného textu", "Číslo objednávky", "Částka",
        "Vyplnit tuto odpověď z jiného okna?",
        f"Když otevřete odpověď s poli k vyplnění, Cutling přečte slova v okně, ve kterém jste psali, **na tomto Macu**, a doplní nalezená jména, data a čísla. Nic, co přečte, se neukládá ani neodesílá. {OFF}{FO}.",
        "Pole označená jako hesla se nikdy nečtou.",
        "Zapnout", "Dále se vás zeptá macOS",
        f"macOS řekne, že Cutling chce „ovládat tento počítač“. Tak macOS říká každé aplikaci, která čte jiná okna. Cutling to používá jen ke čtení okna, ve kterém jste psali, a k vkládání. Zapněte Cutling v části {ACC}.",
        FO,
        "Čte okno, ve kterém jste psali, když otevřete odpověď s poli k vyplnění. Čtení probíhá na tomto Macu, nic se neukládá ani neodesílá.",
        f"Zpřístupnění umožňuje Cutlingu vkládat do aplikace, kterou jste používali, a při zapnutém Vyplňování z jiných oken číst její okno.",
        "Přečíst %@ ze snímku obrazovky?",
        f"%@ nedovoluje jiným aplikacím číst svůj text, proto může Cutling místo toho použít jeden snímek jeho okna, přečtený **na tomto Macu**, a vypsat, co najde. Snímek se neukládá ani neodesílá. {OFF}{FO}.",
        f"Cutling na snímku obrazovky nevidí pole s hesly. Správci hesel a další aplikace ze seznamu „{NEV}“ se nikdy nezachytávají.",
        f"Když otevřete odpověď s poli k vyplnění, Cutling pořídí jeden snímek okna, ve kterém jste psali, přečte v něm slova **na tomto Macu** a vypíše nalezená jména, data a čísla. Snímek se neukládá ani neodesílá. {OFF}{FS}.",
        f"macOS upozorní na celou obrazovku. Cutling pořídí jeden snímek okna, ve kterém jste psali, a nenahrává žádný zvuk. Zapněte Cutling v části Soukromí a zabezpečení › {REC}. macOS požádá o opětovné otevření Cutlingu a může se ptát znovu každý měsíc. První čtení trvá asi 2 minuty, než se připraví čtečka textu Apple přímo v zařízení.",
        "Použít snímek, když aplikace nesdílí text",
        f"Při otevření odpovědi s poli k vyplnění pořídí jeden snímek toho okna a přečte ho na tomto Macu. Snímek se neukládá. Vyžaduje: {REC}.",
        FS,
        f"Při otevření odpovědi s poli k vyplnění pořídí jeden snímek okna, ve kterém jste psali, a přečte ho na tomto Macu. Snímek se neukládá ani neodesílá. Vyžaduje: {REC}.",
        NEV, "Přidat aplikaci…", "Odebrat %@",
        "Hledám jméno…", "Jméno z textu", "Odesílatel",
        "Hledat jména pomocí Apple Intelligence",
        "Běží na tomto Macu. Nic se neposílá Applu ani nepoužívá k trénování modelu.",
        "Komu", "Hledat ve zkopírovaném textu", "Ve zkopírovaném textu nic nenalezeno", "Nalezeno",
        "Nic tu nepasuje do pole", "Nabízet na klávesnici 10 minut", "Vyplnit Cutling",
        f"Když Cutling vidí, že kurzor je v poli pro heslo, snímek nepořizuje. Aplikace ze seznamu „{NEV}“ se nikdy nezachytávají.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _sk():
    FO = "Vypĺňanie z iných okien"; FS = "Vypĺňanie zo snímky okna"
    SET = "Nastavenia Cutlingu"; NEV = "Nikdy nečítať"
    REC = "Nahrávanie obrazovky a systémového zvuku"; ACC = "Súkromie a bezpečnosť › Prístupnosť"
    OFF = f"Kedykoľvek to vypnete: {SET} › "
    return [
        "Nič", "Navrhovať", "Automaticky", "Ďalšie pole",
        "Zdroj: %@", "Prečítané zo snímky obrazovky: %@", "%@: nič sa nenašlo", "Číta sa %@…",
        "Skopírovaný text", "Vypĺňanie z iných okien je vypnuté", "Otvoriť Nastavenia systému",
        "Vyžaduje povolenie čítať okná", "Vyžaduje povolenie vidieť okno", "Zapne sa po opätovnom otvorení Cutlingu",
        "Otvoriť znova", "Pripravuje sa čítačka textu Apple, približne 2 minúty",
        "Vyplniť zo skopírovaného textu", "Číslo objednávky", "Suma",
        "Vyplniť túto odpoveď z iného okna?",
        f"Keď otvoríte odpoveď s poliami na vyplnenie, Cutling prečíta slová v okne, v ktorom ste písali, **na tomto Macu**, a doplní nájdené mená, dátumy a čísla. Nič, čo prečíta, sa neukladá ani neodosiela. {OFF}{FO}.",
        "Polia označené ako heslá sa nikdy nečítajú.",
        "Zapnúť", "Potom sa vás opýta macOS",
        f"macOS povie, že Cutling chce „ovládať tento počítač“. Tak macOS označuje každú aplikáciu, ktorá číta iné okná. Cutling to používa len na čítanie okna, v ktorom ste písali, a na vkladanie. Cutling zapnete tu: {ACC}.",
        FO,
        "Číta okno, v ktorom ste písali, keď otvoríte odpoveď s poliami na vyplnenie. Čítanie prebieha na tomto Macu, nič sa neukladá ani neodosiela.",
        "Prístupnosť umožňuje Cutlingu vkladať do aplikácie, ktorú ste používali, a pri zapnutom Vypĺňaní z iných okien čítať jej okno.",
        "Prečítať %@ zo snímky obrazovky?",
        f"%@ nedovoľuje iným aplikáciám čítať svoj text, preto môže Cutling namiesto toho použiť jednu snímku jeho okna, prečítanú **na tomto Macu**, a vypísať, čo nájde. Snímka sa neukladá ani neodosiela. {OFF}{FO}.",
        f"Cutling na snímke obrazovky nevidí polia s heslami. Správcovia hesiel a ďalšie aplikácie zo zoznamu „{NEV}“ sa nikdy nezachytávajú.",
        f"Keď otvoríte odpoveď s poliami na vyplnenie, Cutling urobí jednu snímku okna, v ktorom ste písali, prečíta na nej slová **na tomto Macu** a vypíše nájdené mená, dátumy a čísla. Snímka sa neukladá ani neodosiela. {OFF}{FS}.",
        f"macOS upozorní na celú obrazovku. Cutling urobí jednu snímku okna, v ktorom ste písali, a nenahráva žiadny zvuk. Cutling zapnete tu: Súkromie a bezpečnosť › {REC}. macOS požiada o opätovné otvorenie Cutlingu a môže sa pýtať znova každý mesiac. Prvé čítanie trvá približne 2 minúty, kým sa pripraví čítačka textu Apple priamo v zariadení.",
        "Použiť snímku, keď aplikácia nezdieľa text",
        f"Pri otvorení odpovede s poliami na vyplnenie urobí jednu snímku toho okna a prečíta ju na tomto Macu. Snímka sa neukladá. Vyžaduje: {REC}.",
        FS,
        f"Pri otvorení odpovede s poliami na vyplnenie urobí jednu snímku okna, v ktorom ste písali, a prečíta ju na tomto Macu. Snímka sa neukladá ani neodosiela. Vyžaduje: {REC}.",
        NEV, "Pridať aplikáciu…", "Odstrániť %@",
        "Hľadám meno…", "Meno z textu", "Odosielateľ",
        "Hľadať mená pomocou Apple Intelligence",
        "Beží na tomto Macu. Nič sa neposiela Applu ani nepoužíva na trénovanie modelu.",
        "Komu", "Hľadať v skopírovanom texte", "V skopírovanom texte sa nič nenašlo", "Nájdené",
        "Nič tu nepasuje do poľa", "Ponúkať na klávesnici 10 minút", "Vyplniť Cutling",
        f"Keď Cutling vidí, že kurzor je v poli na heslo, snímku nerobí. Aplikácie zo zoznamu „{NEV}“ sa nikdy nezachytávajú.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _sl():
    FO = "Izpolnjevanje iz drugih oken"; FS = "Izpolnjevanje iz posnetka okna"
    SET = "Nastavitve Cutlinga"; NEV = "Nikoli ne beri"
    REC = "Snemanje zaslona in zvoka sistema"; ACC = "Zasebnost in varnost › Dostopnost"
    OFF = f"Izklopite lahko kadar koli: {SET} › "
    return [
        "Nič", "Predlagaj", "Samodejno", "Naslednje polje",
        "Vir: %@", "Prebrano iz posnetka zaslona: %@", "%@: nič ni najdeno", "Branje: %@…",
        "Kopirano besedilo", "Izpolnjevanje iz drugih oken je izklopljeno", "Odpri Sistemske nastavitve",
        "Potrebno je dovoljenje za branje oken", "Potrebno je dovoljenje za ogled okna", "Vklopljeno po ponovnem odprtju Cutlinga",
        "Znova odpri", "Priprava Applovega bralnika besedila, približno 2 minuti",
        "Izpolni iz kopiranega besedila", "Številka naročila", "Znesek",
        "Izpolni ta odgovor iz drugega okna?",
        f"Ko odprete odgovor s polji za izpolnitev, Cutling prebere besede v oknu, v katerem ste tipkali, **na tem Macu**, in vstavi najdena imena, datume in številke. Nič, kar prebere, se ne shrani ali pošlje. {OFF}{FO}.",
        "Polja, označena kot gesla, se nikoli ne preberejo.",
        "Vklopi", "Nato vas bo vprašal macOS",
        f"macOS bo rekel, da Cutling želi „upravljati ta računalnik“. Tako macOS imenuje vsako aplikacijo, ki bere druga okna. Cutling to uporablja samo za branje okna, v katerem ste tipkali, in za lepljenje. Vklopite Cutling tukaj: {ACC}.",
        FO,
        "Prebere okno, v katerem ste tipkali, ko odprete odgovor s polji za izpolnitev. Bere se na tem Macu, nič se ne shrani ali pošlje.",
        "Dostopnost omogoča Cutlingu lepljenje v aplikacijo, ki ste jo uporabljali, in ob vklopljenem Izpolnjevanju iz drugih oken branje njenega okna.",
        "Prebrati %@ iz posnetka zaslona?",
        f"%@ drugim aplikacijam ne dovoli brati svojega besedila, zato lahko Cutling namesto tega uporabi en posnetek njegovega okna, prebran **na tem Macu**, in našteje, kaj najde. Posnetek se ne shrani ali pošlje. {OFF}{FO}.",
        f"Cutling na posnetku zaslona ne vidi polj za gesla. Upravljalniki gesel in druge aplikacije s seznama „{NEV}“ se nikoli ne zajamejo.",
        f"Ko odprete odgovor s polji za izpolnitev, Cutling naredi en posnetek okna, v katerem ste tipkali, prebere besede na njem **na tem Macu** in našteje najdena imena, datume in številke. Posnetek se ne shrani ali pošlje. {OFF}{FS}.",
        f"macOS opozori na ves zaslon. Cutling naredi en posnetek okna, v katerem ste tipkali, in ne snema zvoka. Vklopite Cutling tukaj: Zasebnost in varnost › {REC}. macOS bo zaprosil za ponovno odprtje Cutlinga in vas lahko vpraša znova vsak mesec. Prvo branje traja približno 2 minuti, medtem ko se pripravlja Applov bralnik besedila v napravi.",
        "Uporabi posnetek, ko aplikacija ne deli besedila",
        f"Ko odprete odgovor s polji za izpolnitev, naredi en posnetek tega okna in ga prebere na tem Macu. Posnetek se ne shrani. Potrebno: {REC}.",
        FS,
        f"Ko odprete odgovor s polji za izpolnitev, naredi en posnetek okna, v katerem ste tipkali, in ga prebere na tem Macu. Posnetek se ne shrani ali pošlje. Potrebno: {REC}.",
        NEV, "Dodaj aplikacijo…", "Odstrani %@",
        "Iskanje imena…", "Ime iz besedila", "Pošiljatelj",
        "Iskanje imen z Apple Intelligence",
        "Deluje na tem Macu. Nič se ne pošlje Applu in ne uporabi za učenje modela.",
        "Prejemnik", "Poišči v kopiranem besedilu", "V kopiranem besedilu ni nič najdeno", "Najdeno",
        "Nič se ne ujema s poljem", "Ponudi na tipkovnici za 10 minut", "Izpolni Cutling",
        f"Ko Cutling vidi, da je kazalec v polju za geslo, ne naredi posnetka. Aplikacije s seznama „{NEV}“ se nikoli ne zajamejo.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _hr():
    FO = "Popunjavanje iz drugih prozora"; FS = "Popunjavanje iz snimke prozora"
    SET = "Postavke Cutlinga"; NEV = "Nikad ne čitaj"
    REC = "Snimanje zaslona i zvuka sustava"; ACC = "Privatnost i sigurnost › Pristupačnost"
    OFF = f"Isključiti možete bilo kada: {SET} › "
    return [
        "Ništa", "Predloži", "Automatski", "Sljedeće polje",
        "Izvor: %@", "Pročitano sa snimke zaslona: %@", "%@: ništa nije pronađeno", "Čitam %@…",
        "Kopirani tekst", "Popunjavanje iz drugih prozora je isključeno", "Otvori Postavke sustava",
        "Potrebno je dopuštenje za čitanje prozora", "Potrebno je dopuštenje za pregled prozora", "Uključuje se nakon ponovnog otvaranja Cutlinga",
        "Otvori ponovno", "Priprema se Appleov čitač teksta, oko 2 minute",
        "Popuni iz kopiranog teksta", "Broj narudžbe", "Iznos",
        "Popuniti ovaj odgovor iz drugog prozora?",
        f"Kad otvorite odgovor s poljima za popunjavanje, Cutling pročita riječi u prozoru u kojem ste tipkali, **na ovom Macu**, i upiše pronađena imena, datume i brojeve. Ništa što pročita ne sprema se niti šalje. {OFF}{FO}.",
        "Polja označena kao zaporke nikad se ne čitaju.",
        "Uključi", "Zatim će vas macOS pitati",
        f"macOS će reći da Cutling želi „upravljati ovim računalom”. Tako macOS opisuje svaku aplikaciju koja čita druge prozore. Cutling to koristi samo za čitanje prozora u kojem ste tipkali i za lijepljenje. Uključite Cutling ovdje: {ACC}.",
        FO,
        "Čita prozor u kojem ste tipkali kad otvorite odgovor s poljima za popunjavanje. Čita se na ovom Macu, ništa se ne sprema niti šalje.",
        "Pristupačnost omogućuje Cutlingu lijepljenje u aplikaciju koju ste koristili i, uz uključeno Popunjavanje iz drugih prozora, čitanje njezina prozora.",
        "Pročitati %@ sa snimke zaslona?",
        f"%@ ne dopušta drugim aplikacijama čitanje svojeg teksta pa Cutling umjesto toga može upotrijebiti jednu snimku njegova prozora, pročitanu **na ovom Macu**, da navede što pronađe. Snimka se ne sprema niti šalje. {OFF}{FO}.",
        f"Cutling na snimci zaslona ne vidi polja za zaporke. Upravitelji zaporki i druge aplikacije s popisa „{NEV}” nikad se ne snimaju.",
        f"Kad otvorite odgovor s poljima za popunjavanje, Cutling napravi jednu snimku prozora u kojem ste tipkali, pročita riječi na njoj **na ovom Macu** i navede pronađena imena, datume i brojeve. Snimka se ne sprema niti šalje. {OFF}{FS}.",
        f"macOS upozorava na cijeli zaslon. Cutling radi jednu snimku prozora u kojem ste tipkali i ne snima zvuk. Uključite Cutling ovdje: Privatnost i sigurnost › {REC}. macOS će tražiti ponovno otvaranje Cutlinga i može pitati opet svakog mjeseca. Prvo čitanje traje oko 2 minute dok se priprema Appleov čitač teksta na uređaju.",
        "Upotrijebi snimku kad aplikacija ne dijeli tekst",
        f"Kad otvorite odgovor s poljima za popunjavanje, napravi jednu snimku tog prozora i pročita je na ovom Macu. Snimka se ne sprema. Potrebno: {REC}.",
        FS,
        f"Kad otvorite odgovor s poljima za popunjavanje, napravi jednu snimku prozora u kojem ste tipkali i pročita je na ovom Macu. Snimka se ne sprema niti šalje. Potrebno: {REC}.",
        NEV, "Dodaj aplikaciju…", "Ukloni %@",
        "Traženje imena…", "Ime iz teksta", "Pošiljatelj",
        "Traženje imena uz Apple Intelligence",
        "Radi na ovom Macu. Ništa se ne šalje Appleu niti koristi za treniranje modela.",
        "Primatelj", "Potraži u kopiranom tekstu", "Ništa nije pronađeno u kopiranom tekstu", "Pronađeno",
        "Ništa ovdje ne odgovara polju", "Ponudi na tipkovnici 10 minuta", "Popuni Cutling",
        f"Kad Cutling vidi da je kursor u polju za zaporku, ne radi snimku. Aplikacije s popisa „{NEV}” nikad se ne snimaju.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _sr():
    FO = "Попуњавање из других прозора"; FS = "Попуњавање из снимка прозора"
    SET = "Подешавања Катлинга"; NEV = "Никада не читај"
    REC = "Снимање екрана и системског звука"; ACC = "Приватност и безбедност › Приступачност"
    OFF = f"Искључити можете у сваком тренутку: {SET} › "
    return [
        "Ништа", "Предложи", "Аутоматски", "Следеће поље",
        "Извор: %@", "Прочитано са снимка екрана: %@", "%@: ништа није пронађено", "Читам %@…",
        "Копирани текст", "Попуњавање из других прозора је искључено", "Отвори Системска подешавања",
        "Потребна је дозвола за читање прозора", "Потребна је дозвола за преглед прозора", "Укључује се након поновног отварања Катлинга",
        "Отвори поново", "Припрема се читач текста компаније Apple, око 2 минута",
        "Попуни из копираног текста", "Број поруџбине", "Износ",
        "Попунити овај одговор из другог прозора?",
        f"Када отворите одговор са пољима за попуњавање, Катлинг прочита речи у прозору у којем сте куцали, **на овом Mac рачунару**, и унесе пронађена имена, датуме и бројеве. Ништа што прочита не чува се нити шаље. {OFF}{FO}.",
        "Поља означена као лозинке никада се не читају.",
        "Укључи", "Затим ће вас macOS питати",
        f"macOS ће рећи да Катлинг жели да „контролише овај рачунар”. Тако macOS описује сваку апликацију која чита друге прозоре. Катлинг то користи само за читање прозора у којем сте куцали и за лепљење. Укључите Катлинг овде: {ACC}.",
        FO,
        "Чита прозор у којем сте куцали када отворите одговор са пољима за попуњавање. Чита се на овом Mac рачунару, ништа се не чува нити шаље.",
        "Приступачност омогућава Катлингу да лепи у апликацију коју сте користили и, уз укључено Попуњавање из других прозора, чита њен прозор.",
        "Прочитати %@ са снимка екрана?",
        f"%@ не дозвољава другим апликацијама да читају његов текст, па Катлинг уместо тога може да употреби један снимак његовог прозора, прочитан **на овом Mac рачунару**, да наведе шта пронађе. Снимак се не чува нити шаље. {OFF}{FO}.",
        f"Катлинг на снимку екрана не види поља за лозинке. Менаџери лозинки и друге апликације са листе „{NEV}” никада се не снимају.",
        f"Када отворите одговор са пољима за попуњавање, Катлинг направи један снимак прозора у којем сте куцали, прочита речи на њему **на овом Mac рачунару** и наведе пронађена имена, датуме и бројеве. Снимак се не чува нити шаље. {OFF}{FS}.",
        f"macOS упозорава на цео екран. Катлинг прави један снимак прозора у којем сте куцали и не снима звук. Укључите Катлинг овде: Приватност и безбедност › {REC}. macOS ће затражити поновно отварање Катлинга и може питати опет сваког месеца. Прво читање траје око 2 минута док се припрема читач текста компаније Apple на уређају.",
        "Користи снимак када апликација не дели текст",
        f"Када отворите одговор са пољима за попуњавање, прави један снимак тог прозора и чита га на овом Mac рачунару. Снимак се не чува. Потребно: {REC}.",
        FS,
        f"Када отворите одговор са пољима за попуњавање, прави један снимак прозора у којем сте куцали и чита га на овом Mac рачунару. Снимак се не чува нити шаље. Потребно: {REC}.",
        NEV, "Додај апликацију…", "Уклони %@",
        "Тражим име…", "Име из текста", "Пошиљалац",
        "Тражи имена уз Apple Intelligence",
        "Ради на овом Mac рачунару. Ништа се не шаље компанији Apple нити користи за обуку модела.",
        "Прималац", "Потражи у копираном тексту", "Ништа није пронађено у копираном тексту", "Пронађено",
        "Ништа овде не одговара пољу", "Понуди на тастатури 10 минута", "Попуни Катлинг",
        f"Када Катлинг види да је курсор у пољу за лозинку, не прави снимак. Апликације са листе „{NEV}” никада се не снимају.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _bg():
    FO = "Попълване от други прозорци"; FS = "Попълване от снимка на прозореца"
    SET = "Настройки на Кътлинг"; NEV = "Никога не чети"
    REC = "Запис на екрана и системното аудио"; ACC = "Поверителност и сигурност › Достъпност"
    OFF = f"Можете да изключите това по всяко време: {SET} › "
    return [
        "Нищо", "Предлагай", "Автоматично", "Следващо поле",
        "Източник: %@", "Прочетено от снимка на екрана: %@", "%@: нищо не е намерено", "Чета %@…",
        "Копиран текст", "Попълването от други прозорци е изключено", "Отвори Системни настройки",
        "Нужно е разрешение за четене на прозорци", "Нужно е разрешение за преглед на прозореца", "Включва се след повторно отваряне на Кътлинг",
        "Отвори отново", "Подготвя се четецът на текст на Apple, около 2 минути",
        "Попълни от копиран текст", "Номер на поръчка", "Сума",
        "Да се попълни ли този отговор от друг прозорец?",
        f"Когато отворите отговор с полета за попълване, Кътлинг чете думите в прозореца, в който сте писали, **на този Mac**, и вмъква намерените имена, дати и номера. Нищо от прочетеното не се запазва и не се изпраща. {OFF}{FO}.",
        "Полетата, отбелязани като пароли, никога не се четат.",
        "Включи", "След това macOS ще ви попита",
        f"macOS ще каже, че Кътлинг иска да „управлява този компютър“. Така macOS нарича всяко приложение, което чете други прозорци. Кътлинг го използва само за четене на прозореца, в който сте писали, и за поставяне. Включете Кътлинг в {ACC}.",
        FO,
        "Чете прозореца, в който сте писали, когато отворите отговор с полета за попълване. Четенето е на този Mac, без запазване и изпращане.",
        "Достъпността позволява на Кътлинг да поставя в приложението, което сте ползвали, и при включено Попълване от други прозорци да чете неговия прозорец.",
        "Да се прочете ли %@ от снимка на екрана?",
        f"%@ не позволява на други приложения да четат текста му, затова Кътлинг може вместо това да използва една снимка на неговия прозорец, прочетена **на този Mac**, за да изброи намереното. Снимката не се запазва и не се изпраща. {OFF}{FO}.",
        f"Кътлинг не вижда полетата за пароли на снимка на екрана. Мениджърите на пароли и другите приложения от списъка „{NEV}“ никога не се заснемат.",
        f"Когато отворите отговор с полета за попълване, Кътлинг прави една снимка на прозореца, в който сте писали, чете думите в нея **на този Mac** и изброява намерените имена, дати и номера. Снимката не се запазва и не се изпраща. {OFF}{FS}.",
        f"macOS предупреждава за целия екран. Кътлинг прави една снимка на прозореца, в който сте писали, и не записва звук. Включете Кътлинг в Поверителност и сигурност › {REC}. macOS ще поиска Кътлинг да се отвори отново и може да пита пак всеки месец. Първото четене отнема около 2 минути, докато се подготвя четецът на текст на Apple на устройството.",
        "Използвай снимка, когато приложение не споделя текст",
        f"Когато отворите отговор с полета за попълване, прави една снимка на този прозорец и я чете на този Mac. Снимката не се запазва. Изисква: {REC}.",
        FS,
        f"Когато отворите отговор с полета за попълване, прави една снимка на прозореца, в който сте писали, и я чете на този Mac. Снимката не се запазва и не се изпраща. Изисква: {REC}.",
        NEV, "Добави приложение…", "Премахни %@",
        "Търся името…", "Име от текста", "Подател",
        "Търсене на имена с Apple Intelligence",
        "Работи на този Mac. Нищо не се изпраща на Apple и не се използва за обучение на модел.",
        "До", "Потърси в копирания текст", "Нищо не е намерено в копирания текст", "Намерено",
        "Нищо тук не пасва на поле", "Предлагай в клавиатурата 10 минути", "Попълни Кътлинг",
        f"Когато Кътлинг види, че курсорът е в поле за парола, не прави снимка. Приложенията от списъка „{NEV}“ никога не се заснемат.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _uk():
    FO = "Заповнення з інших вікон"; FS = "Заповнення зі знімка вікна"
    SET = "Налаштування Катлінга"; NEV = "Ніколи не читати"
    REC = "Запис екрана та системного звуку"; ACC = "Конфіденційність і безпека › Універсальний доступ"
    OFF = f"Вимкнути це можна будь-коли: {SET} › "
    return [
        "Нічого", "Пропонувати", "Автоматично", "Наступне поле",
        "Джерело: %@", "Прочитано зі знімка екрана: %@", "%@: нічого не знайдено", "Читаю %@…",
        "Скопійований текст", "Заповнення з інших вікон вимкнено", "Відкрити Системні налаштування",
        "Потрібен дозвіл на читання вікон", "Потрібен дозвіл на перегляд вікна", "Увімкнеться після повторного відкриття Катлінга",
        "Відкрити знову", "Готується зчитувач тексту від Apple, приблизно 2 хвилини",
        "Заповнити зі скопійованого тексту", "Номер замовлення", "Сума",
        "Заповнити цю відповідь з іншого вікна?",
        f"Коли ви відкриєте відповідь із полями для заповнення, Катлінг прочитає слова у вікні, де ви друкували, **на цьому Mac**, і підставить знайдені імена, дати й номери. Нічого з прочитаного не зберігається й не надсилається. {OFF}{FO}.",
        "Поля, позначені як паролі, ніколи не читаються.",
        "Увімкнути", "Далі macOS запитає вас",
        f"macOS скаже, що Катлінг хоче «керувати цим комп’ютером». Так macOS називає будь-яку програму, що читає інші вікна. Катлінг використовує це лише щоб прочитати вікно, де ви друкували, і щоб вставити текст. Увімкніть Катлінг тут: {ACC}.",
        FO,
        "Читає вікно, де ви друкували, коли ви відкриваєте відповідь із полями для заповнення. Читається на цьому Mac, нічого не зберігається й не надсилається.",
        "Універсальний доступ дає Катлінгу змогу вставляти текст у програму, якою ви користувалися, а коли ввімкнено Заповнення з інших вікон, ще й читати її вікно.",
        "Прочитати %@ зі знімка екрана?",
        f"%@ не дає іншим програмам читати свій текст, тож Катлінг може натомість зробити один знімок його вікна, прочитаний **на цьому Mac**, і перелічити знайдене. Знімок не зберігається й не надсилається. {OFF}{FO}.",
        f"Катлінг не бачить полів паролів на знімку екрана. Менеджери паролів та інші програми зі списку «{NEV}» ніколи не знімаються.",
        f"Коли ви відкриєте відповідь із полями для заповнення, Катлінг зробить один знімок вікна, де ви друкували, прочитає слова на ньому **на цьому Mac** і перелічить знайдені імена, дати й номери. Знімок не зберігається й не надсилається. {OFF}{FS}.",
        f"macOS попереджає про весь екран. Катлінг робить один знімок вікна, де ви друкували, і не записує звук. Увімкніть Катлінг тут: Конфіденційність і безпека › {REC}. macOS попросить відкрити Катлінг знову й може питати щомісяця. Перше читання триває близько 2 хвилин, поки готується зчитувач тексту Apple на пристрої.",
        "Використовувати знімок, коли програма не ділиться текстом",
        f"Коли ви відкриваєте відповідь із полями для заповнення, робить один знімок цього вікна й читає його на цьому Mac. Знімок не зберігається. Потрібно: {REC}.",
        FS,
        f"Коли ви відкриваєте відповідь із полями для заповнення, робить один знімок вікна, де ви друкували, і читає його на цьому Mac. Знімок не зберігається й не надсилається. Потрібно: {REC}.",
        NEV, "Додати програму…", "Видалити %@",
        "Шукаю ім’я…", "Ім’я з тексту", "Відправник",
        "Пошук імен з Apple Intelligence",
        "Працює на цьому Mac. Нічого не надсилається в Apple і не використовується для навчання моделі.",
        "Кому", "Шукати у скопійованому тексті", "У скопійованому тексті нічого не знайдено", "Знайдено",
        "Тут нічого не пасує до поля", "Пропонувати на клавіатурі 10 хвилин", "Заповнити Катлінг",
        f"Коли Катлінг бачить, що курсор у полі пароля, знімок не робиться. Програми зі списку «{NEV}» ніколи не знімаються.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

def _ro():
    FO = "Completare din alte ferestre"; FS = "Completare din captura ferestrei"
    SET = "Setări Cutling"; NEV = "Nu citi niciodată"
    REC = "Înregistrare ecran și audio sistem"; ACC = "Confidențialitate și securitate › Accesibilitate"
    OFF = f"Poți opri oricând: {SET} › "
    return [
        "Nimic", "Sugerează", "Automat", "Câmpul următor",
        "Sursă: %@", "Citit dintr-o captură de ecran: %@", "%@: nu s-a găsit nimic", "Se citește %@…",
        "Text copiat", "Completarea din alte ferestre este dezactivată", "Deschide Setări de sistem",
        "Necesită permisiunea de a citi ferestrele", "Necesită permisiunea de a vedea fereastra", "Se activează după redeschiderea Cutling",
        "Redeschide", "Se pregătește cititorul de text Apple, circa 2 minute",
        "Completează din textul copiat", "Număr de comandă", "Sumă",
        "Completezi acest răspuns din altă fereastră?",
        f"Când deschizi un răspuns cu câmpuri de completat, Cutling citește cuvintele din fereastra în care scriai, **pe acest Mac**, și introduce numele, datele și numerele găsite. Nimic din ce citește nu se salvează și nu se trimite. {OFF}{FO}.",
        "Câmpurile marcate ca parole nu sunt citite niciodată.",
        "Activează", "Apoi, macOS te va întreba",
        f"macOS va spune că Cutling vrea să „controleze acest computer”. Așa descrie macOS orice aplicație care citește alte ferestre. Cutling folosește asta doar ca să citească fereastra în care scriai și ca să lipească. Activează Cutling în {ACC}.",
        FO,
        "Citește fereastra în care scriai când deschizi un răspuns cu câmpuri de completat. Citirea are loc pe acest Mac, fără salvare sau trimitere.",
        "Accesibilitatea permite Cutling să lipească în aplicația folosită și, cu Completare din alte ferestre activată, să citească fereastra ei.",
        "Folosești o captură de ecran pentru %@?",
        f"%@ nu permite altor aplicații să-i citească textul, așa că Cutling poate folosi în schimb o captură a ferestrei lui, citită **pe acest Mac**, ca să listeze ce găsește. Captura nu se salvează și nu se trimite. {OFF}{FO}.",
        f"Cutling nu vede câmpurile de parolă într-o captură de ecran. Managerele de parole și alte aplicații din lista „{NEV}” nu sunt capturate niciodată.",
        f"Când deschizi un răspuns cu câmpuri de completat, Cutling face o captură a ferestrei în care scriai, citește cuvintele din ea **pe acest Mac** și listează numele, datele și numerele găsite. Captura nu se salvează și nu se trimite. {OFF}{FS}.",
        f"macOS avertizează despre tot ecranul. Cutling face o singură captură, a ferestrei în care scriai, și nu înregistrează sunet. Activează Cutling în Confidențialitate și securitate › {REC}. macOS va cere redeschiderea Cutling și poate întreba din nou în fiecare lună. Prima citire durează circa 2 minute, cât se pregătește cititorul de text Apple de pe dispozitiv.",
        "Folosește o captură când o aplicație nu oferă text",
        f"Când deschizi un răspuns cu câmpuri de completat, face o captură a acelei ferestre și o citește pe acest Mac. Captura nu se salvează. Necesită: {REC}.",
        FS,
        f"Când deschizi un răspuns cu câmpuri de completat, face o captură a ferestrei în care scriai și o citește pe acest Mac. Captura nu se salvează și nu se trimite. Necesită: {REC}.",
        NEV, "Adaugă aplicație…", "Elimină %@",
        "Caut numele…", "Nume din text", "Expeditor",
        "Găsește nume cu Apple Intelligence",
        "Rulează pe acest Mac. Nimic nu se trimite la Apple și nu se folosește la antrenarea unui model.",
        "Către", "Caută în textul copiat", "Nimic găsit în textul copiat", "Găsit",
        "Nimic de aici nu se potrivește cu un câmp", "Oferă în tastatură timp de 10 minute", "Completează Cutling",
        f"Când Cutling vede că cursorul e într-un câmp de parolă, nu face nicio captură. Aplicațiile din lista „{NEV}” nu sunt capturate niciodată.",
        NEV + "…", FO + "…", FS + "…", SET + "…",
    ]

T = {"pl": _pl(), "cs": _cs(), "sk": _sk(), "sl": _sl(), "hr": _hr(), "sr": _sr(), "bg": _bg(), "uk": _uk(), "ro": _ro()}
