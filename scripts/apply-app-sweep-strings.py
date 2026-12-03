#!/usr/bin/env python3
"""Writes the app sweep's strings (docs/plans/release-2.0/sweep/app.md) into every Cutling/*.lproj.

Counts on screen live in Localizable.stringsdict, one plural rule per key with each language's CLDR categories, so
"1 day left" and "21 день" read right; the new plain strings are appended to Localizable.strings. Hand-written in each
language from its own established terms (the .strings already there). Run again safely: it rewrites the stringsdict
and skips plain keys a table already has.

In a template, {n} is the count and {room} the capacity (the one key with a second argument).
"""
import os
import re
import sys
from xml.sax.saxutils import escape

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Cutling")

KEYS = [
    "%lld Cutlings",
    "Delete %lld Cutlings?",
    "This will permanently delete all %lld items. This action cannot be undone.",
    "%lld days left",
    "%lld cutlings saved. Room for %@.",
    "Trimmed to fit %lld characters",
    "Each text cutling can hold up to %lld characters.",
    "A cutling holds up to %lld keywords. Remove one to add another.",
]
PLAIN = ["Discard Changes", "Keep Editing", "Set Up Later", "Waiting for Approval",
         "Cutling unlocks as soon as the purchase is approved."]


def same(text):
    return {"other": text}


def P(one=None, other=None, **more):
    out = {"other": other}
    if one is not None:
        out["one"] = one
    out.update(more)
    return out


L = {}

L["en"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("Delete {n} Cutling?", "Delete {n} Cutlings?"),
       P("This will permanently delete {n} item. This action cannot be undone.",
         "This will permanently delete all {n} items. This action cannot be undone."),
       P("{n} day left", "{n} days left"),
       same("{n} saved, room for {room} cutlings"),
       P("Trimmed to fit {n} character", "Trimmed to fit {n} characters"),
       P("Each text cutling can hold up to {n} character.", "Each text cutling can hold up to {n} characters."),
       P("A cutling holds up to {n} keyword. Remove one to add another.",
         "A cutling holds up to {n} keywords. Remove one to add another.")],
    s=["Discard Changes", "Keep Editing", "Set Up Later", "Waiting for Approval",
       "Cutling unlocks as soon as the purchase is approved."])

L["de"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("{n} Cutling löschen?", "{n} Cutlings löschen?"),
       P("Damit wird {n} Objekt endgültig gelöscht. Diese Aktion kann nicht rückgängig gemacht werden.",
         "Damit werden {n} Objekte endgültig gelöscht. Diese Aktion kann nicht rückgängig gemacht werden."),
       P("Noch {n} Tag", "Noch {n} Tage"),
       same("{n} von {room} Plätzen belegt"),
       same("Auf {n} Zeichen gekürzt"),
       same("Jeder Text-Cutling kann bis zu {n} Zeichen enthalten."),
       P("Ein Cutling hat bis zu {n} Stichwort. Entferne eins, um ein neues hinzuzufügen.",
         "Ein Cutling hat bis zu {n} Stichwörter. Entferne eins, um ein neues hinzuzufügen.")],
    s=["Änderungen verwerfen", "Weiter bearbeiten", "Später einrichten", "Wartet auf Genehmigung",
       "Cutling wird freigeschaltet, sobald der Kauf genehmigt ist."])

NB = " "
L["fr"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings", many="{n} Cutlings"),
       P("Supprimer {n} cutling" + NB + "?", "Supprimer {n} cutlings" + NB + "?", many="Supprimer {n} cutlings" + NB + "?"),
       P("Cela supprimera définitivement {n} élément. Cette action est irréversible.",
         "Cela supprimera définitivement {n} éléments. Cette action est irréversible.",
         many="Cela supprimera définitivement {n} éléments. Cette action est irréversible."),
       P("{n} jour restant", "{n} jours restants", many="{n} jours restants"),
       same("Cutlings" + NB + ": {n}. De la place pour {room}."),
       P("Réduit à {n} caractère", "Réduit à {n} caractères", many="Réduit à {n} caractères"),
       P("Chaque cutling texte peut contenir jusqu’à {n} caractère.",
         "Chaque cutling texte peut contenir jusqu’à {n} caractères.",
         many="Chaque cutling texte peut contenir jusqu’à {n} caractères."),
       P("Un cutling peut avoir jusqu’à {n} mot-clé. Retire-en un pour en ajouter un autre.",
         "Un cutling peut avoir jusqu’à {n} mots-clés. Retire-en un pour en ajouter un autre.",
         many="Un cutling peut avoir jusqu’à {n} mots-clés. Retire-en un pour en ajouter un autre.")],
    s=["Ignorer les modifications", "Continuer à modifier", "Configurer plus tard", "En attente d’approbation",
       "Cutling se débloque dès que l’achat est approuvé."])


def es(add):
    return dict(
        k=[P("{n} Cutling", "{n} Cutlings", many="{n} Cutlings"),
           P("¿Eliminar {n} cutling?", "¿Eliminar {n} cutlings?", many="¿Eliminar {n} cutlings?"),
           P("Esto eliminará permanentemente {n} elemento. Esta acción no se puede deshacer.",
             "Esto eliminará permanentemente {n} elementos. Esta acción no se puede deshacer.",
             many="Esto eliminará permanentemente {n} elementos. Esta acción no se puede deshacer."),
           P("Queda {n} día", "Quedan {n} días", many="Quedan {n} días"),
           same("Ahora caben {room} cutlings y tienes {n}."),
           P("Recortado a {n} carácter", "Recortado a {n} caracteres", many="Recortado a {n} caracteres"),
           P("Cada cutling de texto puede contener hasta {n} carácter.",
             "Cada cutling de texto puede contener hasta {n} caracteres.",
             many="Cada cutling de texto puede contener hasta {n} caracteres."),
           P(f"Un cutling admite hasta {{n}} palabra clave. Quita una para {add} otra.",
             f"Un cutling admite hasta {{n}} palabras clave. Quita una para {add} otra.",
             many=f"Un cutling admite hasta {{n}} palabras clave. Quita una para {add} otra.")],
        s=["Descartar cambios", "Seguir editando", "Configurar más tarde", "Pendiente de aprobación",
           "Cutling se desbloqueará en cuanto se apruebe la compra."])


L["es"] = es("añadir")
L["es-MX"] = es("agregar")

L["it"] = dict(
    k=[same("{n} Cutling"),
       same("Eliminare {n} cutling?"),
       P("Verrà eliminato definitivamente {n} elemento. Questa azione non può essere annullata.",
         "Verranno eliminati definitivamente {n} elementi. Questa azione non può essere annullata.",
         many="Verranno eliminati definitivamente {n} elementi. Questa azione non può essere annullata."),
       P("Manca {n} giorno", "Mancano {n} giorni", many="Mancano {n} giorni"),
       same("Cutling salvati: {n}. Ora c’è spazio per {room}."),
       P("Ridotto a {n} carattere", "Ridotto a {n} caratteri", many="Ridotto a {n} caratteri"),
       P("Ogni cutling di testo può contenere fino a {n} carattere.",
         "Ogni cutling di testo può contenere fino a {n} caratteri.",
         many="Ogni cutling di testo può contenere fino a {n} caratteri."),
       P("Un cutling può avere fino a {n} parola chiave. Rimuovine una per aggiungerne un’altra.",
         "Un cutling può avere fino a {n} parole chiave. Rimuovine una per aggiungerne un’altra.",
         many="Un cutling può avere fino a {n} parole chiave. Rimuovine una per aggiungerne un’altra.")],
    s=["Annulla modifiche", "Continua a modificare", "Configura più tardi", "In attesa di approvazione",
       "Cutling si sblocca appena l’acquisto viene approvato."])

L["pt"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings", many="{n} Cutlings"),
       P("Excluir {n} cutling?", "Excluir {n} cutlings?", many="Excluir {n} cutlings?"),
       P("Isso excluirá permanentemente {n} item. Esta ação não pode ser desfeita.",
         "Isso excluirá permanentemente {n} itens. Esta ação não pode ser desfeita.",
         many="Isso excluirá permanentemente {n} itens. Esta ação não pode ser desfeita."),
       P("Resta {n} dia", "Restam {n} dias", many="Restam {n} dias"),
       same("Cutlings salvos: {n} de {room}."),
       P("Reduzido a {n} caractere", "Reduzido a {n} caracteres", many="Reduzido a {n} caracteres"),
       P("Cada cutling de texto pode conter até {n} caractere.", "Cada cutling de texto pode conter até {n} caracteres.",
         many="Cada cutling de texto pode conter até {n} caracteres."),
       P("Um cutling aceita até {n} palavra-chave. Remova uma para adicionar outra.",
         "Um cutling aceita até {n} palavras-chave. Remova uma para adicionar outra.",
         many="Um cutling aceita até {n} palavras-chave. Remova uma para adicionar outra.")],
    s=["Descartar Alterações", "Continuar Editando", "Configurar Depois", "Aguardando Aprovação",
       "O Cutling será desbloqueado assim que a compra for aprovada."])

L["pt-PT"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings", many="{n} Cutlings"),
       P("Eliminar {n} cutling?", "Eliminar {n} cutlings?", many="Eliminar {n} cutlings?"),
       P("Isto irá apagar permanentemente {n} item. Esta acção não pode ser anulada.",
         "Isto irá apagar permanentemente {n} itens. Esta acção não pode ser anulada.",
         many="Isto irá apagar permanentemente {n} itens. Esta acção não pode ser anulada."),
       P("Resta {n} dia", "Restam {n} dias", many="Restam {n} dias"),
       same("Cutlings guardados: {n} de {room}."),
       P("Reduzido a {n} carácter", "Reduzido a {n} caracteres", many="Reduzido a {n} caracteres"),
       P("Cada cutling de texto pode conter até {n} carácter.", "Cada cutling de texto pode conter até {n} caracteres.",
         many="Cada cutling de texto pode conter até {n} caracteres."),
       P("Um cutling aceita até {n} palavra-chave. Remova uma para adicionar outra.",
         "Um cutling aceita até {n} palavras-chave. Remova uma para adicionar outra.",
         many="Um cutling aceita até {n} palavras-chave. Remova uma para adicionar outra.")],
    s=["Descartar alterações", "Continuar a editar", "Configurar mais tarde", "A aguardar aprovação",
       "O Cutling fica desbloqueado assim que a compra for aprovada."])

L["ca"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("Vols eliminar {n} cutling?", "Vols eliminar {n} cutlings?"),
       P("Això eliminarà permanentment {n} element. Aquesta acció no es pot desfer.",
         "Això eliminarà permanentment {n} elements. Aquesta acció no es pot desfer."),
       P("Queda {n} dia", "Queden {n} dies"),
       same("Cutlings: {n}. Ara hi ha lloc per a {room}."),
       P("Retallat a {n} caràcter", "Retallat a {n} caràcters"),
       P("Cada cutling de text pot contenir fins a {n} caràcter.", "Cada cutling de text pot contenir fins a {n} caràcters."),
       P("Un cutling pot tenir fins a {n} paraula clau. Treu-ne una per afegir-ne una altra.",
         "Un cutling pot tenir fins a {n} paraules clau. Treu-ne una per afegir-ne una altra.")],
    s=["Descarta els canvis", "Continua editant", "Configura-ho més tard", "Pendent d’aprovació",
       "Cutling es desbloquejarà tan bon punt s’aprovi la compra."])

L["nl"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("{n} cutling verwijderen?", "{n} cutlings verwijderen?"),
       P("Hiermee wordt {n} item permanent verwijderd. Deze actie kan niet ongedaan worden gemaakt.",
         "Hiermee worden {n} items permanent verwijderd. Deze actie kan niet ongedaan worden gemaakt."),
       P("Nog {n} dag", "Nog {n} dagen"),
       same("Nu plek voor {room} Cutlings. Je hebt er {n}."),
       P("Ingekort tot {n} teken", "Ingekort tot {n} tekens"),
       P("Elke tekst-cutling kan maximaal {n} teken bevatten.", "Elke tekst-cutling kan maximaal {n} tekens bevatten."),
       P("Een cutling heeft maximaal {n} trefwoord. Verwijder er een om een ander toe te voegen.",
         "Een cutling heeft maximaal {n} trefwoorden. Verwijder er een om een ander toe te voegen.")],
    s=["Wijzigingen negeren", "Doorgaan met wijzigen", "Later instellen", "Wacht op goedkeuring",
       "Cutling wordt ontgrendeld zodra de aankoop is goedgekeurd."])

L["sv"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("Radera {n} cutling?", "Radera {n} cutlings?"),
       same("Det här raderar permanent {n} objekt. Den här åtgärden kan inte ångras."),
       P("{n} dag kvar", "{n} dagar kvar"),
       same("Antal cutlings: {n}. Nu finns det plats för {room}."),
       same("Kortad till {n} tecken"),
       same("Varje text-cutling kan innehålla upp till {n} tecken."),
       same("En cutling kan ha upp till {n} nyckelord. Ta bort ett för att lägga till ett annat.")],
    s=["Ignorera ändringar", "Fortsätt redigera", "Konfigurera senare", "Väntar på godkännande",
       "Cutling låses upp så snart köpet har godkänts."])

L["da"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("Slet {n} cutling?", "Slet {n} cutlings?"),
       P("Dette sletter permanent {n} objekt. Denne handling kan ikke fortrydes.",
         "Dette sletter permanent {n} objekter. Denne handling kan ikke fortrydes."),
       P("{n} dag tilbage", "{n} dage tilbage"),
       same("Du har gemt {n}, og nu er der plads til {room} Cutlings."),
       same("Forkortet til {n} tegn"),
       same("Hver tekst-cutling kan indeholde op til {n} tegn."),
       same("En cutling kan have op til {n} nøgleord. Fjern et for at tilføje et andet.")],
    s=["Kassér ændringer", "Fortsæt redigering", "Konfigurer senere", "Venter på godkendelse",
       "Cutling låses op, så snart købet er godkendt."])

L["nb"] = dict(
    k=[P("{n} Cutling", "{n} Cutlings"),
       P("Slette {n} cutling?", "Slette {n} cutlings?"),
       P("Dette sletter permanent {n} objekt. Denne handlingen kan ikke angres.",
         "Dette sletter permanent {n} objekter. Denne handlingen kan ikke angres."),
       P("{n} dag igjen", "{n} dager igjen"),
       same("{n} av {room} plasser er brukt"),
       same("Kortet ned til {n} tegn"),
       same("Hver tekst-cutling kan inneholde opptil {n} tegn."),
       same("En cutling kan ha opptil {n} nøkkelord. Fjern ett for å legge til et nytt.")],
    s=["Forkast endringer", "Fortsett redigering", "Konfigurer senere", "Venter på godkjenning",
       "Cutling låses opp så snart kjøpet er godkjent."])

L["fi"] = dict(
    k=[P("{n} Cutling", "{n} Cutlingia"),
       P("Poistetaanko {n} cutling?", "Poistetaanko {n} cutlingia?"),
       P("Tämä poistaa pysyvästi {n} kohteen. Tätä toimintoa ei voi kumota.",
         "Tämä poistaa pysyvästi {n} kohdetta. Tätä toimintoa ei voi kumota."),
       P("{n} päivä jäljellä", "{n} päivää jäljellä"),
       same("Cutlingeja {n}. Niitä mahtuu nyt {room}."),
       same("Lyhennetty {n} merkkiin"),
       P("Yksi teksti-cutling voi sisältää enintään {n} merkin.", "Yksi teksti-cutling voi sisältää enintään {n} merkkiä."),
       P("Cutlingissa voi olla enintään {n} avainsana. Poista yksi, niin voit lisätä toisen.",
         "Cutlingissa voi olla enintään {n} avainsanaa. Poista yksi, niin voit lisätä toisen.")],
    s=["Hylkää muutokset", "Jatka muokkausta", "Määritä myöhemmin", "Odottaa hyväksyntää",
       "Cutlingin lukitus avautuu heti, kun osto on hyväksytty."])

L["et"] = dict(
    k=[P("{n} Cutling", "{n} Cutlingit"),
       P("Kas kustutada {n} cutling?", "Kas kustutada {n} cutlingit?"),
       same("See kustutab jäädavalt {n} objekti. Seda toimingut ei saa tagasi võtta."),
       P("{n} päev jäänud", "{n} päeva jäänud"),
       same("Salvestatud cutlinguid: {n}. Kokku mahub {room}."),
       same("Lühendatud {n} märgini"),
       same("Iga teksti-cutling võib sisaldada kuni {n} märki."),
       same("Cutlingul võib olla kuni {n} märksõna. Uue lisamiseks eemaldage üks.")],
    s=["Loobu muudatustest", "Jätka muutmist", "Seadista hiljem", "Ootab heakskiitu",
       "Täisversioon avatakse kohe, kui ost on heaks kiidetud."])

L["hu"] = dict(
    k=[same("{n} Cutling"),
       same("Törölsz {n} cutlingot?"),
       same("Ez véglegesen töröl {n} elemet. Ez a művelet nem vonható vissza."),
       same("{n} nap van hátra"),
       same("{n} cutlingod van, összesen {room} fér el."),
       same("Lerövidítve {n} karakterre"),
       same("Minden szöveges cutling legfeljebb {n} karaktert tartalmazhat."),
       same("Egy cutlinghoz legfeljebb {n} kulcsszó tartozhat. Újhoz előbb törölj egyet.")],
    s=["Módosítások elvetése", "Szerkesztés folytatása", "Beállítás később", "Jóváhagyásra vár",
       "A Cutling a vásárlás jóváhagyása után azonnal feloldódik."])

L["tr"] = dict(
    k=[same("{n} Cutling"),
       same("{n} Cutling silinsin mi?"),
       same("Bu işlem {n} öğeyi kalıcı olarak siler. Bu işlem geri alınamaz."),
       same("{n} gün kaldı"),
       same("{n} Cutling’iniz var. Artık {room} Cutling’lik yer var."),
       same("{n} karaktere kısaltıldı"),
       same("Her metin cutling’i en fazla {n} karakter içerebilir."),
       same("Bir cutling en fazla {n} anahtar kelime içerebilir. Yenisini eklemek için birini kaldırın.")],
    s=["Değişikliklerden Vazgeç", "Düzenlemeye Devam Et", "Daha Sonra Ayarla", "Onay Bekleniyor",
       "Satın alma onaylanır onaylanmaz Cutling’in kilidi açılır."])

L["el"] = dict(
    k=[same("{n} Cutling"),
       same("Διαγραφή {n} cutling;"),
       P("Αυτό θα διαγράψει οριστικά {n} στοιχείο. Αυτή η ενέργεια δεν αναιρείται.",
         "Αυτό θα διαγράψει οριστικά {n} στοιχεία. Αυτή η ενέργεια δεν αναιρείται."),
       P("Απομένει {n} ημέρα", "Απομένουν {n} ημέρες"),
       same("Έχετε {n} cutling, με χώρο για {room}."),
       P("Περικόπηκε σε {n} χαρακτήρα", "Περικόπηκε σε {n} χαρακτήρες"),
       P("Κάθε cutling κειμένου μπορεί να περιέχει έως {n} χαρακτήρα.",
         "Κάθε cutling κειμένου μπορεί να περιέχει έως {n} χαρακτήρες."),
       P("Ένα cutling έχει έως {n} λέξη-κλειδί. Αφαιρέστε μία για να προσθέσετε άλλη.",
         "Ένα cutling έχει έως {n} λέξεις-κλειδιά. Αφαιρέστε μία για να προσθέσετε άλλη.")],
    s=["Απόρριψη αλλαγών", "Συνέχιση επεξεργασίας", "Ρύθμιση αργότερα", "Αναμονή για έγκριση",
       "Το Cutling ξεκλειδώνεται μόλις εγκριθεί η αγορά."])

L["bg"] = dict(
    k=[P("{n} кътлинг", "{n} кътлинга"),
       P("Изтриване на {n} кътлинг?", "Изтриване на {n} кътлинга?"),
       P("Това ще изтрие завинаги {n} елемент. Това действие не може да бъде отменено.",
         "Това ще изтрие завинаги {n} елемента. Това действие не може да бъде отменено."),
       P("Остава {n} ден", "Остават {n} дни"),
       same("Кътлинги: {n}. Вече има място за {room}."),
       P("Съкратено до {n} знак", "Съкратено до {n} знака"),
       P("Всеки текстов кътлинг може да съдържа до {n} знак.", "Всеки текстов кътлинг може да съдържа до {n} знака."),
       P("Един кътлинг може да има до {n} ключова дума. Премахнете една, за да добавите друга.",
         "Един кътлинг може да има до {n} ключови думи. Премахнете една, за да добавите друга.")],
    s=["Отхвърли промените", "Продължи редактирането", "Настройте по-късно", "Чака одобрение",
       "Кътлинг се отключва веднага щом покупката бъде одобрена."])


def slavic(one, few, many, other):
    """one/few/many/other forms, for ru, uk, pl, cs, sk, lt."""
    return {"one": one, "few": few, "many": many, "other": other}


L["ru"] = dict(
    k=[slavic("{n} катлинг", "{n} катлинга", "{n} катлингов", "{n} катлинга"),
       slavic("Удалить {n} катлинг?", "Удалить {n} катлинга?", "Удалить {n} катлингов?", "Удалить {n} катлинга?"),
       slavic(*["Это навсегда удалит {n} %s. Это действие нельзя отменить." % w for w in ("объект", "объекта", "объектов", "объекта")]),
       slavic("Остался {n} день", "Осталось {n} дня", "Осталось {n} дней", "Осталось {n} дня"),
       slavic(*["%s {n} %s. Теперь места хватит на {room}." % w for w in
                (("Сохранён", "катлинг"), ("Сохранено", "катлинга"), ("Сохранено", "катлингов"), ("Сохранено", "катлинга"))]),
       slavic(*["Сокращено до {n} %s" % w for w in ("символа", "символов", "символов", "символа")]),
       slavic(*["Каждый текстовый катлинг может содержать до {n} %s." % w for w in ("символа", "символов", "символов", "символа")]),
       slavic(*["У катлинга может быть до {n} %s. Удалите одно, чтобы добавить другое." % w for w in
                ("ключевого слова", "ключевых слов", "ключевых слов", "ключевого слова")])],
    s=["Отменить изменения", "Продолжить редактирование", "Настроить позже", "Ожидает одобрения",
       "Катлинг разблокируется, как только покупка будет одобрена."])

L["uk"] = dict(
    k=[slavic("{n} катлінг", "{n} катлінги", "{n} катлінгів", "{n} катлінга"),
       slavic("Видалити {n} катлінг?", "Видалити {n} катлінги?", "Видалити {n} катлінгів?", "Видалити {n} катлінга?"),
       slavic(*["Це назавжди видалить {n} %s. Цю дію не можна скасувати." % w for w in ("об’єкт", "об’єкти", "об’єктів", "об’єкта")]),
       slavic("Залишився {n} день", "Залишилося {n} дні", "Залишилося {n} днів", "Залишилося {n} дня"),
       slavic(*["Збережено {n} %s. Тепер є місце для {room}." % w for w in ("катлінг", "катлінги", "катлінгів", "катлінга")]),
       slavic(*["Скорочено до {n} %s" % w for w in ("символу", "символів", "символів", "символу")]),
       slavic(*["Кожен текстовий катлінг може містити до {n} %s." % w for w in ("символу", "символів", "символів", "символу")]),
       slavic(*["Катлінг може мати до {n} %s. Видаліть одне, щоб додати інше." % w for w in
                ("ключового слова", "ключових слів", "ключових слів", "ключового слова")])],
    s=["Скасувати зміни", "Продовжити редагування", "Налаштувати пізніше", "Очікує схвалення",
       "Катлінг розблокується, щойно покупку буде схвалено."])

L["pl"] = dict(
    k=[slavic("{n} cutling", "{n} cutlingi", "{n} cutlingów", "{n} cutlinga"),
       slavic("Usunąć {n} cutling?", "Usunąć {n} cutlingi?", "Usunąć {n} cutlingów?", "Usunąć {n} cutlinga?"),
       slavic(*["Spowoduje to trwałe usunięcie {n} %s. Tej operacji nie można cofnąć." % w for w in ("elementu", "elementów", "elementów", "elementu")]),
       slavic("Pozostał {n} dzień", "Pozostały {n} dni", "Pozostało {n} dni", "Pozostało {n} dnia"),
       slavic(*["Zapisano {n} %s. Teraz jest miejsce na {room}." % w for w in ("cutling", "cutlingi", "cutlingów", "cutlinga")]),
       slavic(*["Skrócono do {n} %s" % w for w in ("znaku", "znaków", "znaków", "znaku")]),
       slavic(*["Każdy cutling tekstowy może zawierać do {n} %s." % w for w in ("znaku", "znaków", "znaków", "znaku")]),
       slavic(*["Cutling może mieć do {n} %s. Usuń jedno, aby dodać inne." % w for w in
                ("słowa kluczowego", "słów kluczowych", "słów kluczowych", "słowa kluczowego")])],
    s=["Odrzuć zmiany", "Kontynuuj edycję", "Skonfiguruj później", "Czeka na zatwierdzenie",
       "Cutling zostanie odblokowany, gdy tylko zakup zostanie zatwierdzony."])

L["cs"] = dict(
    k=[slavic("{n} cutling", "{n} cutlingy", "{n} cutlingu", "{n} cutlingů"),
       slavic("Smazat {n} cutling?", "Smazat {n} cutlingy?", "Smazat {n} cutlingu?", "Smazat {n} cutlingů?"),
       slavic(*["Tímto trvale smažeš {n} %s. Tuto akci nelze vrátit zpět." % w for w in ("položku", "položky", "položky", "položek")]),
       slavic("Zbývá {n} den", "Zbývají {n} dny", "Zbývá {n} dne", "Zbývá {n} dní"),
       slavic(*["%s {n} %s. Teď se jich vejde až {room}." % w for w in
                (("Uložen", "cutling"), ("Uloženy", "cutlingy"), ("Uloženo", "cutlingu"), ("Uloženo", "cutlingů"))]),
       slavic(*["Zkráceno na {n} %s" % w for w in ("znak", "znaky", "znaku", "znaků")]),
       slavic(*["Každý textový cutling může obsahovat až {n} %s." % w for w in ("znak", "znaky", "znaku", "znaků")]),
       slavic(*["Cutling může mít až {n} %s. Pokud chcete přidat další, jedno odeberte." % w for w in
                ("klíčové slovo", "klíčová slova", "klíčového slova", "klíčových slov")])],
    s=["Zahodit změny", "Pokračovat v úpravách", "Nastavit později", "Čeká na schválení",
       "Cutling se odemkne, jakmile bude nákup schválen."])

L["sk"] = dict(
    k=[slavic("{n} cutling", "{n} cutlingy", "{n} cutlingu", "{n} cutlingov"),
       slavic("Vymazať {n} cutling?", "Vymazať {n} cutlingy?", "Vymazať {n} cutlingu?", "Vymazať {n} cutlingov?"),
       slavic(*["Týmto natrvalo vymažeš {n} %s. Túto akciu nemožno vrátiť späť." % w for w in ("položku", "položky", "položky", "položiek")]),
       slavic("Zostáva {n} deň", "Zostávajú {n} dni", "Zostáva {n} dňa", "Zostáva {n} dní"),
       slavic(*["%s {n} %s. Teraz máte miesto na {room}." % w for w in
                (("Uložený", "cutling"), ("Uložené", "cutlingy"), ("Uloženého", "cutlingu"), ("Uložených", "cutlingov"))]),
       slavic(*["Skrátené na {n} %s" % w for w in ("znak", "znaky", "znaku", "znakov")]),
       slavic(*["Každý textový cutling môže obsahovať až {n} %s." % w for w in ("znak", "znaky", "znaku", "znakov")]),
       slavic(*["Cutling môže mať až {n} %s. Ak chcete pridať ďalšie, jedno odstráňte." % w for w in
                ("kľúčové slovo", "kľúčové slová", "kľúčového slova", "kľúčových slov")])],
    s=["Zahodiť zmeny", "Pokračovať v úpravách", "Nastaviť neskôr", "Čaká na schválenie",
       "Cutling sa odomkne hneď, ako bude nákup schválený."])


def ofo(one, few, other):
    return {"one": one, "few": few, "other": other}


L["hr"] = dict(
    k=[ofo("{n} cutling", "{n} cutlinga", "{n} cutlinga"),
       ofo("Obrisati {n} cutling?", "Obrisati {n} cutlinga?", "Obrisati {n} cutlinga?"),
       ofo(*["Ovim ćeš trajno izbrisati {n} %s. Ovu radnju nije moguće poništiti." % w for w in ("stavku", "stavke", "stavki")]),
       ofo("Preostao je {n} dan", "Preostala su {n} dana", "Preostalo je {n} dana"),
       ofo("Spremljen je {n} cutling. Sada ima mjesta za {room}.", "Spremljena su {n} cutlinga. Sada ima mjesta za {room}.",
           "Spremljeno je {n} cutlinga. Sada ima mjesta za {room}."),
       ofo("Skraćeno na {n} znak", "Skraćeno na {n} znaka", "Skraćeno na {n} znakova"),
       ofo(*["Svaki tekstualni cutling može sadržavati do {n} %s." % w for w in ("znaka", "znaka", "znakova")]),
       ofo(*["Cutling može imati do {n} %s. Uklonite jednu da biste dodali drugu." % w for w in
             ("ključne riječi", "ključne riječi", "ključnih riječi")])],
    s=["Odbaci promjene", "Nastavi uređivati", "Postavi kasnije", "Čeka odobrenje",
       "Cutling se otključava čim kupnja bude odobrena."])

L["sr"] = dict(
    k=[ofo("{n} катлинг", "{n} катлинга", "{n} катлинга"),
       ofo("Обрисати {n} катлинг?", "Обрисати {n} катлинга?", "Обрисати {n} катлинга?"),
       ofo(*["Ово ће трајно обрисати {n} %s. Ову радњу није могуће опозвати." % w for w in ("ставку", "ставке", "ставки")]),
       ofo("Преостао је {n} дан", "Преостала су {n} дана", "Преостало је {n} дана"),
       ofo("Сачуван је {n} катлинг. Места има за {room}.", "Сачувана су {n} катлинга. Места има за {room}.",
           "Сачувано је {n} катлинга. Места има за {room}."),
       ofo("Скраћено на {n} знак", "Скраћено на {n} знака", "Скраћено на {n} знакова"),
       ofo(*["Сваки текстуални катлинг може да садржи до {n} %s." % w for w in ("знака", "знака", "знакова")]),
       ofo(*["Катлинг може да има до {n} %s. Уклоните једну да бисте додали другу." % w for w in
             ("кључне речи", "кључне речи", "кључних речи")])],
    s=["Одбаци измене", "Настави уређивање", "Подеси касније", "Чека одобрење",
       "Катлинг се откључава чим куповина буде одобрена."])


def sl(one, two, few, other):
    return {"one": one, "two": two, "few": few, "other": other}


L["sl"] = dict(
    k=[sl("{n} cutling", "{n} cutlinga", "{n} cutlingi", "{n} cutlingov"),
       sl("Izbrisati {n} cutling?", "Izbrisati {n} cutlinga?", "Izbrisati {n} cutlinge?", "Izbrisati {n} cutlingov?"),
       sl(*["S tem boš trajno izbrisal {n} %s. Tega dejanja ni mogoče razveljaviti." % w for w in ("predmet", "predmeta", "predmete", "predmetov")]),
       sl("Še {n} dan", "Še {n} dneva", "Še {n} dnevi", "Še {n} dni"),
       sl(*["%s {n} %s. Prostora je za {room}." % w for w in
            (("Shranjen", "cutling"), ("Shranjena", "cutlinga"), ("Shranjeni", "cutlingi"), ("Shranjenih", "cutlingov"))]),
       sl(*["Skrajšano na {n} %s" % w for w in ("znak", "znaka", "znake", "znakov")]),
       sl(*["Vsak besedilni cutling lahko vsebuje do {n} %s." % w for w in ("znaka", "znakov", "znakov", "znakov")]),
       sl(*["Cutling ima lahko do {n} %s. Odstranite eno, če želite dodati drugo." % w for w in
            ("ključne besede", "ključnih besed", "ključnih besed", "ključnih besed")])],
    s=["Zavrzi spremembe", "Nadaljuj urejanje", "Nastavi pozneje", "Čaka na odobritev",
       "Cutling se odklene takoj, ko je nakup odobren."])

L["lt"] = dict(
    k=[slavic("{n} cutlingas", "{n} cutlingai", "{n} cutlingo", "{n} cutlingų"),
       slavic("Ištrinti {n} cutlingą?", "Ištrinti {n} cutlingus?", "Ištrinti {n} cutlingo?", "Ištrinti {n} cutlingų?"),
       slavic(*["Tai visam laikui pašalins {n} %s. Šio veiksmo atšaukti negalima." % w for w in ("elementą", "elementus", "elemento", "elementų")]),
       slavic("Liko {n} diena", "Liko {n} dienos", "Liko {n} dienos", "Liko {n} dienų"),
       slavic(*["%s {n} %s. Dabar telpa iki {room}." % w for w in
                (("Išsaugotas", "cutlingas"), ("Išsaugoti", "cutlingai"), ("Išsaugota", "cutlingo"), ("Išsaugota", "cutlingų"))]),
       slavic(*["Sutrumpinta iki {n} %s" % w for w in ("simbolio", "simbolių", "simbolio", "simbolių")]),
       slavic(*["Kiekvienas teksto cutlingas gali talpinti iki {n} %s." % w for w in ("simbolio", "simbolių", "simbolio", "simbolių")]),
       slavic(*["Cutlingas gali turėti iki {n} %s. Pašalinkite vieną, kad pridėtumėte kitą." % w for w in
                ("raktažodžio", "raktažodžių", "raktažodžio", "raktažodžių")])],
    s=["Atmesti pakeitimus", "Tęsti redagavimą", "Nustatyti vėliau", "Laukiama patvirtinimo",
       "Cutling bus atrakintas, kai tik pirkinys bus patvirtintas."])

L["lv"] = dict(
    k=[{"zero": "{n} cutlingu", "one": "{n} cutlings", "other": "{n} cutlingi"},
       {"zero": "Dzēst {n} cutlingu?", "one": "Dzēst {n} cutlingu?", "other": "Dzēst {n} cutlingus?"},
       {c: "Tas pavisam izdzēsīs {n} %s. Šo darbību nevar atsaukt." % w for c, w in
        (("zero", "vienumu"), ("one", "vienumu"), ("other", "vienumus"))},
       {"zero": "Atlikušas {n} dienas", "one": "Atlikusi {n} diena", "other": "Atlikušas {n} dienas"},
       {"zero": "Saglabāti {n} cutlingu. Tagad varat saglabāt līdz {room}.",
        "one": "Saglabāts {n} cutlings. Tagad varat saglabāt līdz {room}.",
        "other": "Saglabāti {n} cutlingi. Tagad varat saglabāt līdz {room}."},
       {"zero": "Saīsināts līdz {n} rakstzīmēm", "one": "Saīsināts līdz {n} rakstzīmei", "other": "Saīsināts līdz {n} rakstzīmēm"},
       {"zero": "Katrā teksta cutlingā var būt līdz {n} rakstzīmēm.", "one": "Katrā teksta cutlingā var būt līdz {n} rakstzīmei.",
        "other": "Katrā teksta cutlingā var būt līdz {n} rakstzīmēm."},
       {"zero": "Cutlingam var būt līdz {n} atslēgvārdiem. Noņemiet vienu, lai pievienotu citu.",
        "one": "Cutlingam var būt līdz {n} atslēgvārdam. Noņemiet vienu, lai pievienotu citu.",
        "other": "Cutlingam var būt līdz {n} atslēgvārdiem. Noņemiet vienu, lai pievienotu citu."}],
    s=["Atmest izmaiņas", "Turpināt rediģēt", "Iestatīt vēlāk", "Gaida apstiprinājumu",
       "Cutling tiks atbloķēts, tiklīdz pirkums būs apstiprināts."])

L["ro"] = dict(
    k=[ofo("{n} cutling", "{n} cutling-uri", "{n} de cutling-uri"),
       ofo("Ștergi {n} cutling?", "Ștergi {n} cutling-uri?", "Ștergi {n} de cutling-uri?"),
       ofo(*["Acest lucru va șterge definitiv {n} %s. Această acțiune nu poate fi anulată." % w for w in ("element", "elemente", "de elemente")]),
       ofo("A mai rămas {n} zi", "Au mai rămas {n} zile", "Au mai rămas {n} de zile"),
       same("Cutling-uri salvate: {n}. Acum ai loc pentru {room}."),
       ofo("Scurtat la {n} caracter", "Scurtat la {n} caractere", "Scurtat la {n} de caractere"),
       ofo(*["Fiecare cutling text poate conține până la {n} %s." % w for w in ("caracter", "caractere", "de caractere")]),
       ofo(*["Un cutling poate avea până la {n} %s. Elimină unul ca să adaugi altul." % w for w in
             ("cuvânt cheie", "cuvinte cheie", "de cuvinte cheie")])],
    s=["Renunță la modificări", "Continuă editarea", "Configurează mai târziu", "Se așteaptă aprobarea",
       "Cutling se deblochează imediat ce achiziția este aprobată."])


def ar6(zero, one, two, few, many, other):
    return {"zero": zero, "one": one, "two": two, "few": few, "many": many, "other": other}


L["ar"] = dict(
    k=[ar6("{n} كاتلينج", "{n} كاتلينج", "{n} كاتلينج", "{n} كاتلينجات", "{n} كاتلينج", "{n} كاتلينج"),
       ar6("حذف {n} كاتلينج؟", "حذف كاتلينج واحد؟", "حذف كاتلينجين؟", "حذف {n} كاتلينجات؟", "حذف {n} كاتلينج؟", "حذف {n} كاتلينج؟"),
       ar6(*["سيؤدي هذا إلى حذف %s نهائيًا. لا يمكن التراجع عن هذا الإجراء." % w for w in
             ("{n} عنصر", "عنصر واحد", "عنصرين", "{n} عناصر", "{n} عنصرًا", "{n} عنصر")]),
       ar6("تبقى {n} يوم", "تبقى يوم واحد", "تبقى يومان", "تبقى {n} أيام", "تبقى {n} يومًا", "تبقى {n} يوم"),
       ar6(*["لديك %s، ومساحة تتسع لـ{room}" % w for w in
             ("{n} كاتلينج", "كاتلينج واحد", "كاتلينجان", "{n} كاتلينجات", "{n} كاتلينج", "{n} كاتلينج")]),
       ar6(*["تم اقتصاصه إلى %s" % w for w in ("{n} حرف", "حرف واحد", "حرفين", "{n} أحرف", "{n} حرفًا", "{n} حرف")]),
       ar6(*["يمكن أن يحتوي كل كاتلينج نصي على ما يصل إلى %s." % w for w in
             ("{n} حرف", "حرف واحد", "حرفين", "{n} أحرف", "{n} حرفًا", "{n} حرف")]),
       ar6(*["يمكن أن يحتوي الكاتلينج على ما يصل إلى %s. أزل واحدة لإضافة أخرى." % w for w in
             ("{n} كلمة مفتاحية", "كلمة مفتاحية واحدة", "كلمتين مفتاحيتين", "{n} كلمات مفتاحية", "{n} كلمة مفتاحية", "{n} كلمة مفتاحية")])],
    s=["تجاهل التغييرات", "متابعة التحرير", "الإعداد لاحقًا", "في انتظار الموافقة",
       "ستُفتح النسخة الكاملة فور الموافقة على الشراء."])

L["he"] = dict(
    k=[P("{n} קאטלינג", "{n} קאטלינגים", two="{n} קאטלינגים", many="{n} קאטלינגים"),
       P("למחוק קאטלינג אחד?", "למחוק {n} קאטלינגים?", two="למחוק {n} קאטלינגים?", many="למחוק {n} קאטלינגים?"),
       P("פעולה זו תמחק לצמיתות פריט אחד. לא ניתן לבטל פעולה זו.",
         "פעולה זו תמחק לצמיתות {n} פריטים. לא ניתן לבטל פעולה זו.",
         two="פעולה זו תמחק לצמיתות {n} פריטים. לא ניתן לבטל פעולה זו.",
         many="פעולה זו תמחק לצמיתות {n} פריטים. לא ניתן לבטל פעולה זו."),
       P("נותר יום אחד", "נותרו {n} ימים", two="נותרו יומיים", many="נותרו {n} ימים"),
       same("יש עכשיו מקום ל־{room} קאטלינגים, ומתוכם {n} בשימוש"),
       P("קוצר לתו אחד", "קוצר ל־{n} תווים", two="קוצר ל־{n} תווים", many="קוצר ל־{n} תווים"),
       P("כל קאטלינג טקסט יכול להכיל עד תו אחד.", "כל קאטלינג טקסט יכול להכיל עד {n} תווים.",
         two="כל קאטלינג טקסט יכול להכיל עד {n} תווים.", many="כל קאטלינג טקסט יכול להכיל עד {n} תווים."),
       P("קאטלינג יכול לכלול עד מילת מפתח אחת. יש להסיר אחת כדי להוסיף אחרת.",
         "קאטלינג יכול לכלול עד {n} מילות מפתח. יש להסיר אחת כדי להוסיף אחרת.",
         two="קאטלינג יכול לכלול עד {n} מילות מפתח. יש להסיר אחת כדי להוסיף אחרת.",
         many="קאטלינג יכול לכלול עד {n} מילות מפתח. יש להסיר אחת כדי להוסיף אחרת.")],
    s=["ביטול השינויים", "המשך עריכה", "הגדרה מאוחר יותר", "ממתין לאישור",
       "הגרסה המלאה תיפתח ברגע שהרכישה תאושר."])

L["fa"] = dict(
    k=[same("{n} کاتلینگ"),
       same("{n} کاتلینگ حذف شود؟"),
       same("این عمل {n} مورد را به طور دائم حذف می‌کند. این عمل قابل برگشت نیست."),
       same("{n} روز باقی‌مانده"),
       same("{n} کاتلینگ دارید و حالا جا برای {room} کاتلینگ هست."),
       same("به {n} کاراکتر کوتاه شد"),
       same("هر کاتلینگ متنی می‌تواند تا {n} کاراکتر داشته باشد."),
       same("هر کاتلینگ حداکثر {n} کلیدواژه دارد. برای افزودن یکی دیگر، یکی را حذف کنید.")],
    s=["نادیده گرفتن تغییرات", "ادامهٔ ویرایش", "بعداً راه‌اندازی شود", "در انتظار تأیید",
       "نسخه‌ی کامل به‌محض تأیید خرید باز می‌شود."])

L["hi"] = dict(
    k=[same("{n} कटलिंग"),
       same("{n} कटलिंग हटाएँ?"),
       same("यह {n} आइटम को स्थायी रूप से हटा देगा। इस क्रिया को पूर्ववत नहीं किया जा सकता।"),
       P("{n} दिन बचा", "{n} दिन बचे"),
       same("{n} कटलिंग, अब {room} की जगह"),
       P("{n} वर्ण तक छोटा किया गया", "{n} वर्णों तक छोटा किया गया"),
       P("प्रत्येक टेक्स्ट कटलिंग में {n} वर्ण तक रखा जा सकता है।", "प्रत्येक टेक्स्ट कटलिंग में {n} वर्ण तक रखे जा सकते हैं।"),
       P("एक कटलिंग में {n} कीवर्ड तक हो सकता है। दूसरा जोड़ने के लिए एक हटाएँ।",
         "एक कटलिंग में {n} कीवर्ड तक हो सकते हैं। दूसरा जोड़ने के लिए एक हटाएँ।")],
    s=["बदलाव हटाएँ", "संपादन जारी रखें", "बाद में सेट करें", "मंज़ूरी का इंतज़ार",
       "ख़रीदारी मंज़ूर होते ही कटलिंग अनलॉक हो जाएगा।"])

L["bn"] = dict(
    k=[same("{n} কাটলিং"),
       same("{n}টি কাটলিং মুছবেন?"),
       same("এটি {n} আইটেম স্থায়ীভাবে মুছে দেবে। এই কাজটি ফিরিয়ে আনা যাবে না।"),
       same("{n} দিন বাকি"),
       same("{n}টি কাটলিং আছে, এখন জায়গা {room}টির"),
       same("{n} অক্ষরে ছোট করা হয়েছে"),
       same("প্রতিটি টেক্সট কাটলিং সর্বোচ্চ {n} অক্ষর ধারণ করতে পারে।"),
       same("একটি কাটলিংয়ে সর্বোচ্চ {n}টি কীওয়ার্ড রাখা যায়। নতুন যোগ করতে একটি সরান।")],
    s=["পরিবর্তন বাতিল করুন", "সম্পাদনা চালিয়ে যান", "পরে সেট আপ করুন", "অনুমোদনের অপেক্ষায়",
       "কেনাটি অনুমোদিত হলেই কাটলিং আনলক হয়ে যাবে।"])

L["gu"] = dict(
    k=[same("{n} કટલિંગ"),
       same("{n} કટલિંગ કાઢી નાખીએ?"),
       same("આ {n} આઇટમ કાયમ માટે કાઢી નાખશે. આ ક્રિયા પૂર્વવત કરી શકાતી નથી."),
       same("{n} દિવસ બાકી"),
       same("{n} કટલિંગ સાચવેલ છે. હવે {room} માટે જગ્યા છે."),
       P("{n} અક્ષર સુધી ટૂંકાવ્યું", "{n} અક્ષરો સુધી ટૂંકાવ્યું"),
       P("દરેક ટેક્સ્ટ કટલિંગ વધુમાં વધુ {n} અક્ષર રાખી શકે છે.", "દરેક ટેક્સ્ટ કટલિંગ વધુમાં વધુ {n} અક્ષરો રાખી શકે છે."),
       same("એક કટલિંગમાં વધુમાં વધુ {n} કીવર્ડ હોઈ શકે છે. બીજો ઉમેરવા માટે એક દૂર કરો.")],
    s=["ફેરફારો કાઢી નાખો", "ફેરફાર ચાલુ રાખો", "પછીથી સેટ કરો", "મંજૂરીની રાહ જોવાઈ રહી છે",
       "ખરીદી મંજૂર થતાં જ કટલિંગ અનલૉક થઈ જશે."])

L["kn"] = dict(
    k=[P("{n} ಕಟ್ಲಿಂಗ್", "{n} ಕಟ್ಲಿಂಗ್‌ಗಳು"),
       P("{n} ಕಟ್ಲಿಂಗ್ ಅಳಿಸಬೇಕೆ?", "{n} ಕಟ್ಲಿಂಗ್‌ಗಳನ್ನು ಅಳಿಸಬೇಕೆ?"),
       P("ಇದು {n} ಐಟಂ ಅನ್ನು ಶಾಶ್ವತವಾಗಿ ಅಳಿಸುತ್ತದೆ. ಈ ಕ್ರಿಯೆಯನ್ನು ರದ್ದುಗೊಳಿಸಲಾಗದು.",
         "ಇದು {n} ಐಟಂಗಳನ್ನು ಶಾಶ್ವತವಾಗಿ ಅಳಿಸುತ್ತದೆ. ಈ ಕ್ರಿಯೆಯನ್ನು ರದ್ದುಗೊಳಿಸಲಾಗದು."),
       P("{n} ದಿನ ಬಾಕಿ", "{n} ದಿನಗಳು ಬಾಕಿ"),
       same("{n} ಕಟ್ಲಿಂಗ್ ಉಳಿಸಿದ್ದೀರಿ. ಈಗ {room} ವರೆಗೆ ಜಾಗವಿದೆ."),
       P("{n} ಅಕ್ಷರಕ್ಕೆ ಮೊಟಕುಗೊಳಿಸಲಾಗಿದೆ", "{n} ಅಕ್ಷರಗಳಿಗೆ ಮೊಟಕುಗೊಳಿಸಲಾಗಿದೆ"),
       P("ಪ್ರತಿ ಪಠ್ಯ ಕಟ್ಲಿಂಗ್ ಗರಿಷ್ಠ {n} ಅಕ್ಷರವನ್ನು ಹೊಂದಬಲ್ಲದು.", "ಪ್ರತಿ ಪಠ್ಯ ಕಟ್ಲಿಂಗ್ ಗರಿಷ್ಠ {n} ಅಕ್ಷರಗಳನ್ನು ಹೊಂದಬಲ್ಲದು."),
       P("ಒಂದು ಕಟ್ಲಿಂಗ್ ಗರಿಷ್ಠ {n} ಕೀವರ್ಡ್ ಹೊಂದಬಹುದು. ಇನ್ನೊಂದು ಸೇರಿಸಲು ಒಂದನ್ನು ತೆಗೆದುಹಾಕಿ.",
         "ಒಂದು ಕಟ್ಲಿಂಗ್ ಗರಿಷ್ಠ {n} ಕೀವರ್ಡ್‌ಗಳನ್ನು ಹೊಂದಬಹುದು. ಇನ್ನೊಂದು ಸೇರಿಸಲು ಒಂದನ್ನು ತೆಗೆದುಹಾಕಿ.")],
    s=["ಬದಲಾವಣೆಗಳನ್ನು ತ್ಯಜಿಸಿ", "ಸಂಪಾದನೆ ಮುಂದುವರಿಸಿ", "ನಂತರ ಹೊಂದಿಸಿ", "ಅನುಮೋದನೆಗಾಗಿ ಕಾಯಲಾಗುತ್ತಿದೆ",
       "ಖರೀದಿ ಅನುಮೋದನೆಯಾದ ಕೂಡಲೇ ಕಟ್ಲಿಂಗ್ ಅನ್‌ಲಾಕ್ ಆಗುತ್ತದೆ."])

L["ml"] = dict(
    k=[P("{n} കട്ട്‌ലിംഗ്", "{n} കട്ട്‌ലിംഗുകൾ"),
       P("{n} കട്ട്‌ലിംഗ് ഇല്ലാതാക്കണോ?", "{n} കട്ട്‌ലിംഗുകൾ ഇല്ലാതാക്കണോ?"),
       P("ഇത് {n} ഇനം ശാശ്വതമായി നീക്കം ചെയ്യും. ഈ പ്രവർത്തനം പഴയപടിയാക്കാൻ കഴിയില്ല.",
         "ഇത് {n} ഇനങ്ങൾ ശാശ്വതമായി നീക്കം ചെയ്യും. ഈ പ്രവർത്തനം പഴയപടിയാക്കാൻ കഴിയില്ല."),
       P("{n} ദിവസം ബാക്കി", "{n} ദിവസങ്ങൾ ബാക്കി"),
       same("{n} കട്ട്‌ലിംഗ് സൂക്ഷിച്ചിട്ടുണ്ട്. ആകെ {room} എണ്ണത്തിന് ഇടമുണ്ട്."),
       P("{n} അക്ഷരമായി ചുരുക്കി", "{n} അക്ഷരങ്ങളായി ചുരുക്കി"),
       P("ഓരോ വാചക കട്ട്‌ലിംഗും പരമാവധി {n} അക്ഷരം ഉൾക്കൊള്ളും.", "ഓരോ വാചക കട്ട്‌ലിംഗും പരമാവധി {n} അക്ഷരങ്ങൾ ഉൾക്കൊള്ളും."),
       P("ഒരു കട്ട്‌ലിംഗിൽ പരമാവധി {n} കീവേഡ് ചേർക്കാം. മറ്റൊന്ന് ചേർക്കാൻ ഒന്ന് നീക്കം ചെയ്യുക.",
         "ഒരു കട്ട്‌ലിംഗിൽ പരമാവധി {n} കീവേഡുകൾ ചേർക്കാം. മറ്റൊന്ന് ചേർക്കാൻ ഒന്ന് നീക്കം ചെയ്യുക.")],
    s=["മാറ്റങ്ങൾ ഉപേക്ഷിക്കുക", "എഡിറ്റ് ചെയ്യുന്നത് തുടരുക", "പിന്നീട് സജ്ജീകരിക്കുക", "അംഗീകാരത്തിനായി കാത്തിരിക്കുന്നു",
       "വാങ്ങൽ അംഗീകരിച്ചാലുടൻ കട്ട്‌ലിംഗ് അൺലോക്ക് ആകും."])

L["mr"] = dict(
    k=[same("{n} कटलिंग"),
       same("{n} कटलिंग हटवायचे?"),
       same("हे {n} आयटम कायमचे हटवेल. ही क्रिया पूर्ववत करता येणार नाही."),
       P("{n} दिवस उरला", "{n} दिवस उरले"),
       same("{n} कटलिंग, आता {room} साठी जागा"),
       P("{n} अक्षरापर्यंत छोटे केले", "{n} अक्षरांपर्यंत छोटे केले"),
       P("प्रत्येक मजकूर कटलिंगमध्ये जास्तीत जास्त {n} अक्षर असू शकते.", "प्रत्येक मजकूर कटलिंगमध्ये जास्तीत जास्त {n} अक्षरे असू शकतात."),
       P("एका कटलिंगमध्ये जास्तीत जास्त {n} कीवर्ड असू शकतो. दुसरा जोडण्यासाठी एक काढा.",
         "एका कटलिंगमध्ये जास्तीत जास्त {n} कीवर्ड असू शकतात. दुसरा जोडण्यासाठी एक काढा.")],
    s=["बदल टाकून द्या", "संपादन सुरू ठेवा", "नंतर सेट करा", "मंजुरीची प्रतीक्षा",
       "खरेदी मंजूर होताच कटलिंग अनलॉक होईल."])

L["or"] = dict(
    k=[same("{n} କଟ୍‌ଲିଂ"),
       same("{n} କଟ୍‌ଲିଂ ବିଲୋପ କରିବେ?"),
       same("ଏହା {n} ଆଇଟମ୍ ସ୍ଥାୟୀ ଭାବେ ବିଲୋପ କରିବ। ଏହି କାର୍ଯ୍ୟ ପୂର୍ବାବସ୍ଥାକୁ ଫେରାଇହେବ ନାହିଁ।"),
       same("{n} ଦିନ ବଳକା"),
       same("{n} କଟ୍‌ଲିଂ ସାଇତା ହୋଇଛି। ଏବେ {room} କଟ୍‌ଲିଂ ପାଇଁ ଜାଗା ଅଛି।"),
       same("{n} ଅକ୍ଷରକୁ ଛୋଟ କରାଗଲା"),
       same("ପ୍ରତ୍ୟେକ ଟେକ୍ସଟ କଟ୍‌ଲିଂ ସର୍ବାଧିକ {n} ଅକ୍ଷର ଧାରଣ କରିପାରେ।"),
       same("ଗୋଟିଏ କଟ୍‌ଲିଂରେ ସର୍ବାଧିକ {n} କୀୱାର୍ଡ ରହିପାରେ। ଆଉ ଗୋଟିଏ ଯୋଗ କରିବାକୁ ଗୋଟିଏ ହଟାନ୍ତୁ।")],
    s=["ପରିବର୍ତ୍ତନ ବାତିଲ୍ କରନ୍ତୁ", "ସମ୍ପାଦନା ଜାରି ରଖନ୍ତୁ", "ପରେ ସେଟ୍ ଅପ୍ କରନ୍ତୁ", "ଅନୁମୋଦନ ପାଇଁ ଅପେକ୍ଷା",
       "କିଣିବା ଅନୁମୋଦିତ ହେବା ମାତ୍ରେ କଟ୍‌ଲିଂ ଅନଲକ୍ ହୋଇଯିବ।"])

L["pa"] = dict(
    k=[same("{n} ਕਟਲਿੰਗ"),
       P("{n} ਕਟਲਿੰਗ ਮਿਟਾਉਣਾ ਹੈ?", "{n} ਕਟਲਿੰਗ ਮਿਟਾਉਣੇ ਹਨ?"),
       P("ਇਹ {n} ਆਈਟਮ ਨੂੰ ਪੱਕੇ ਤੌਰ 'ਤੇ ਮਿਟਾ ਦੇਵੇਗਾ। ਇਸ ਕਾਰਵਾਈ ਨੂੰ ਵਾਪਸ ਨਹੀਂ ਕੀਤਾ ਜਾ ਸਕਦਾ।",
         "ਇਹ {n} ਆਈਟਮਾਂ ਨੂੰ ਪੱਕੇ ਤੌਰ 'ਤੇ ਮਿਟਾ ਦੇਵੇਗਾ। ਇਸ ਕਾਰਵਾਈ ਨੂੰ ਵਾਪਸ ਨਹੀਂ ਕੀਤਾ ਜਾ ਸਕਦਾ।"),
       P("{n} ਦਿਨ ਬਚਿਆ", "{n} ਦਿਨ ਬਚੇ"),
       same("{n} ਕਟਲਿੰਗ, ਹੁਣ {room} ਲਈ ਥਾਂ ਹੈ।"),
       P("{n} ਅੱਖਰ ਤੱਕ ਛੋਟਾ ਕੀਤਾ", "{n} ਅੱਖਰਾਂ ਤੱਕ ਛੋਟਾ ਕੀਤਾ"),
       same("ਹਰੇਕ ਟੈਕਸਟ ਕਟਲਿੰਗ ਵੱਧ ਤੋਂ ਵੱਧ {n} ਅੱਖਰ ਰੱਖ ਸਕਦਾ ਹੈ।"),
       P("ਇੱਕ ਕਟਲਿੰਗ ਵਿੱਚ ਵੱਧ ਤੋਂ ਵੱਧ {n} ਕੀਵਰਡ ਹੋ ਸਕਦਾ ਹੈ। ਹੋਰ ਜੋੜਨ ਲਈ ਇੱਕ ਹਟਾਓ।",
         "ਇੱਕ ਕਟਲਿੰਗ ਵਿੱਚ ਵੱਧ ਤੋਂ ਵੱਧ {n} ਕੀਵਰਡ ਹੋ ਸਕਦੇ ਹਨ। ਹੋਰ ਜੋੜਨ ਲਈ ਇੱਕ ਹਟਾਓ।")],
    s=["ਤਬਦੀਲੀਆਂ ਰੱਦ ਕਰੋ", "ਸੋਧ ਜਾਰੀ ਰੱਖੋ", "ਬਾਅਦ ਵਿੱਚ ਸੈੱਟ ਕਰੋ", "ਮਨਜ਼ੂਰੀ ਦੀ ਉਡੀਕ",
       "ਖਰੀਦ ਮਨਜ਼ੂਰ ਹੁੰਦੇ ਹੀ ਕਟਲਿੰਗ ਅਣਲਾਕ ਹੋ ਜਾਵੇਗਾ।"])

L["ta"] = dict(
    k=[P("{n} கட்லிங்", "{n} கட்லிங்குகள்"),
       P("{n} கட்லிங்கை நீக்கவா?", "{n} கட்லிங்குகளை நீக்கவா?"),
       P("இது {n} உருப்படியை நிரந்தரமாக நீக்கும். இந்தச் செயலை மாற்ற முடியாது.",
         "இது {n} உருப்படிகளை நிரந்தரமாக நீக்கும். இந்தச் செயலை மாற்ற முடியாது."),
       P("{n} நாள் மீதம்", "{n} நாட்கள் மீதம்"),
       same("சேமித்தவை: {n}. இனி {room} கட்லிங்குகள் வரை இடம் உண்டு."),
       P("{n} எழுத்தாகச் சுருக்கப்பட்டது", "{n} எழுத்துகளாகச் சுருக்கப்பட்டது"),
       P("ஒவ்வொரு உரை கட்லிங்கும் அதிகபட்சம் {n} எழுத்தைக் கொண்டிருக்கும்.",
         "ஒவ்வொரு உரை கட்லிங்கும் அதிகபட்சம் {n} எழுத்துகளைக் கொண்டிருக்கும்."),
       P("ஒரு கட்லிங்கில் அதிகபட்சம் {n} முக்கியச் சொல் இருக்கலாம். வேறொன்றைச் சேர்க்க ஒன்றை நீக்கவும்.",
         "ஒரு கட்லிங்கில் அதிகபட்சம் {n} முக்கியச் சொற்கள் இருக்கலாம். வேறொன்றைச் சேர்க்க ஒன்றை நீக்கவும்.")],
    s=["மாற்றங்களை நிராகரி", "தொடர்ந்து திருத்து", "பிறகு அமை", "ஒப்புதலுக்காகக் காத்திருக்கிறது",
       "வாங்குதல் ஒப்புதல் பெற்றதும் கட்லிங் அன்லாக் ஆகும்."])

L["te"] = dict(
    k=[P("{n} కట్లింగ్", "{n} కట్లింగ్‌లు"),
       P("{n} కట్లింగ్‌ను తొలగించాలా?", "{n} కట్లింగ్‌లను తొలగించాలా?"),
       P("ఇది {n} అంశాన్ని శాశ్వతంగా తొలగిస్తుంది. ఈ చర్యను రద్దు చేయలేరు.",
         "ఇది {n} అంశాలను శాశ్వతంగా తొలగిస్తుంది. ఈ చర్యను రద్దు చేయలేరు."),
       P("{n} రోజు మిగిలింది", "{n} రోజులు మిగిలాయి"),
       same("మీ కట్లింగ్‌ల సంఖ్య {n}. ఇప్పుడు {room} వరకు చోటు ఉంది."),
       P("{n} అక్షరానికి కుదించబడింది", "{n} అక్షరాలకు కుదించబడింది"),
       P("ప్రతి వచనం కట్లింగ్ గరిష్ఠంగా {n} అక్షరాన్ని కలిగి ఉండగలదు.",
         "ప్రతి వచనం కట్లింగ్ గరిష్ఠంగా {n} అక్షరాలను కలిగి ఉండగలదు."),
       P("ఒక కట్లింగ్‌లో గరిష్ఠంగా {n} కీవర్డ్ ఉండవచ్చు. మరొకటి జోడించడానికి ఒకదాన్ని తీసివేయండి.",
         "ఒక కట్లింగ్‌లో గరిష్ఠంగా {n} కీవర్డ్‌లు ఉండవచ్చు. మరొకటి జోడించడానికి ఒకదాన్ని తీసివేయండి.")],
    s=["మార్పులను విస్మరించు", "సవరణ కొనసాగించు", "తర్వాత సెటప్ చేయి", "ఆమోదం కోసం వేచి ఉంది",
       "కొనుగోలు ఆమోదం పొందగానే కట్లింగ్ అన్‌లాక్ అవుతుంది."])

L["ur"] = dict(
    k=[same("{n} کٹلنگ"),
       same("{n} کٹلنگ حذف کریں؟"),
       P("یہ {n} آئٹم کو مستقل طور پر حذف کر دے گا۔ اس عمل کو واپس نہیں لیا جا سکتا۔",
         "یہ {n} آئٹمز کو مستقل طور پر حذف کر دے گا۔ اس عمل کو واپس نہیں لیا جا سکتا۔"),
       same("{n} دن باقی"),
       same("محفوظ کٹلنگ: {n}۔ اب {room} کی جگہ ہے۔"),
       P("{n} حرف تک مختصر کیا گیا", "{n} حروف تک مختصر کیا گیا"),
       P("ہر متن کٹلنگ زیادہ سے زیادہ {n} حرف رکھ سکتا ہے۔", "ہر متن کٹلنگ زیادہ سے زیادہ {n} حروف رکھ سکتا ہے۔"),
       P("ایک کٹلنگ میں زیادہ سے زیادہ {n} کلیدی لفظ ہو سکتا ہے۔ نیا شامل کرنے کے لیے ایک ہٹائیں۔",
         "ایک کٹلنگ میں زیادہ سے زیادہ {n} کلیدی الفاظ ہو سکتے ہیں۔ نیا شامل کرنے کے لیے ایک ہٹائیں۔")],
    s=["تبدیلیاں رد کریں", "ترمیم جاری رکھیں", "بعد میں سیٹ اپ کریں", "منظوری کا انتظار",
       "خریداری منظور ہوتے ہی کٹلنگ ان لاک ہو جائے گا۔"])

L["sw"] = dict(
    k=[same("Cutling {n}"),
       same("Ungependa kufuta cutling {n}?"),
       P("Hii itafuta kabisa kitu {n}. Kitendo hiki hakiwezi kutenduliwa.",
         "Hii itafuta kabisa vitu {n}. Kitendo hiki hakiwezi kutenduliwa."),
       P("Siku {n} imebaki", "Siku {n} zimebaki"),
       same("Una cutling {n}. Sasa kuna nafasi ya cutling {room}."),
       same("Imefupishwa hadi herufi {n}"),
       same("Kila Cutling ya maandishi inaweza kushikilia hadi herufi {n}."),
       P("Cutling inaweza kuwa na hadi neno muhimu {n}. Ondoa moja ili kuongeza jingine.",
         "Cutling inaweza kuwa na hadi maneno muhimu {n}. Ondoa moja ili kuongeza jingine.")],
    s=["Tupa Mabadiliko", "Endelea Kuhariri", "Weka Baadaye", "Inasubiri Idhini",
       "Cutling kamili itafunguka mara tu ununuzi utakapoidhinishwa."])

L["fil"] = dict(
    k=[same("{n} Cutling"),
       same("I-delete ang {n} cutling?"),
       same("Permanenteng tatanggalin nito ang {n} item. Hindi maaaring bawiin ang aksyon na ito."),
       same("{n} araw na lang"),
       same("May {n} cutling ka, at may puwang na para sa {room}."),
       same("Pinaikli sa {n} karakter"),
       same("Bawat tekstong cutling ay puwedeng maglaman ng hanggang {n} karakter."),
       same("Hanggang {n} keyword lang ang puwede sa isang cutling. Mag-alis ng isa para makapagdagdag ng iba.")],
    s=["Itapon ang Mga Pagbabago", "Ituloy ang Pag-edit", "I-set Up Mamaya", "Naghihintay ng Pag-apruba",
       "Mabubuksan ang Cutling sa sandaling maaprubahan ang pagbili."])

L["id"] = dict(
    k=[same("{n} Cutling"),
       same("Hapus {n} cutling?"),
       same("Ini akan menghapus {n} item secara permanen. Tindakan ini tidak dapat dibatalkan."),
       same("Sisa {n} hari"),
       same("{n} cutling tersimpan. Kini ada ruang untuk {room}."),
       same("Dipangkas menjadi {n} karakter"),
       same("Setiap cutling teks dapat memuat hingga {n} karakter."),
       same("Satu cutling bisa memuat hingga {n} kata kunci. Hapus satu untuk menambah yang lain.")],
    s=["Buang Perubahan", "Lanjutkan Mengedit", "Atur Nanti", "Menunggu Persetujuan",
       "Versi lengkap terbuka begitu pembelian disetujui."])

L["ms"] = dict(
    k=[same("{n} Cutling"),
       same("Padam {n} cutling?"),
       same("Ini akan memadam {n} item secara kekal. Tindakan ini tidak boleh dibuat asal."),
       same("Tinggal {n} hari"),
       same("Anda ada {n} cutling, dengan ruang untuk {room}."),
       same("Dipendekkan kepada {n} aksara"),
       same("Setiap cutling teks boleh memuatkan sehingga {n} aksara."),
       same("Satu cutling boleh ada sehingga {n} kata kunci. Buang satu untuk menambah yang lain.")],
    s=["Buang Perubahan", "Terus Mengedit", "Sediakan Kemudian", "Menunggu Kelulusan",
       "Cutling akan dibuka kuncinya sebaik sahaja pembelian diluluskan."])

L["vi"] = dict(
    k=[same("{n} Cutling"),
       same("Xóa {n} cutling?"),
       same("Việc này sẽ xoá vĩnh viễn {n} mục. Không thể hoàn tác thao tác này."),
       same("Còn {n} ngày"),
       same("Bạn có {n} cutling. Giờ có chỗ cho {room} cutling."),
       same("Đã cắt bớt còn {n} ký tự"),
       same("Mỗi cutling văn bản có thể chứa tối đa {n} ký tự."),
       same("Mỗi cutling có tối đa {n} từ khóa. Hãy xóa một từ khóa để thêm từ khóa khác.")],
    s=["Hủy thay đổi", "Tiếp tục sửa", "Thiết lập sau", "Đang chờ phê duyệt",
       "Cutling sẽ được mở khóa ngay khi giao dịch mua được phê duyệt."])

L["th"] = dict(
    k=[same("คัตลิง {n} รายการ"),
       same("ลบคัตลิง {n} รายการไหม"),
       same("การกระทำนี้จะลบ {n} รายการอย่างถาวร ไม่สามารถเลิกทำได้"),
       same("เหลือ {n} วัน"),
       same("มีคัตลิง {n} รายการ และตอนนี้เก็บได้ถึง {room} รายการ"),
       same("ตัดให้เหลือ {n} อักขระ"),
       same("คัตลิงข้อความแต่ละรายการมีอักขระได้สูงสุด {n} ตัว"),
       same("คัตลิงหนึ่งรายการมีคำสำคัญได้สูงสุด {n} คำ ลบออกหนึ่งคำเพื่อเพิ่มคำอื่น")],
    s=["ละทิ้งการเปลี่ยนแปลง", "แก้ไขต่อ", "ตั้งค่าภายหลัง", "กำลังรอการอนุมัติ",
       "คัตลิงจะปลดล็อกทันทีที่การซื้อได้รับการอนุมัติ"])

L["ja"] = dict(
    k=[same("{n} 個のカットリング"),
       same("{n} 個のカットリングを削除しますか？"),
       same("{n} 件の項目を完全に削除します。この操作は取り消せません。"),
       same("残り {n} 日"),
       same("保存したカットリングは {n} 個。{room} 個まで保存できます。"),
       same("{n} 文字に切り詰めました"),
       same("テキストカットリングは最大 {n} 文字まで含められます。"),
       same("キーワードは 1 つのカットリングにつき最大 {n} 個です。追加するには 1 つ削除してください。")],
    s=["変更内容を破棄", "編集を続ける", "あとで設定", "承認待ち",
       "購入が承認されると、すぐにカットリングがアンロックされます。"])

L["ko"] = dict(
    k=[same("컷링 {n}개"),
       same("컷링 {n}개를 삭제하시겠습니까?"),
       same("{n}개 항목을 영구적으로 삭제합니다. 이 작업은 취소할 수 없습니다."),
       same("{n}일 남음"),
       same("컷링 {n}개. 이제 {room}개까지 저장할 수 있습니다."),
       same("{n}자로 잘림"),
       same("각 텍스트 컷링은 최대 {n}자를 포함할 수 있습니다."),
       same("컷링 하나에 키워드를 최대 {n}개까지 넣을 수 있습니다. 다른 키워드를 추가하려면 하나를 삭제하십시오.")],
    s=["변경 사항 폐기", "계속 편집", "나중에 설정", "승인 대기 중",
       "구입이 승인되는 즉시 컷링 잠금이 해제됩니다."])

L["zh-Hans"] = dict(
    k=[same("{n} 个剪切片段"),
       same("删除 {n} 个剪切片段？"),
       same("这将永久删除 {n} 个项目。此操作无法撤销。"),
       same("剩余 {n} 天"),
       same("已有 {n} 个剪切片段，现在可存 {room} 个"),
       same("已截断为 {n} 个字符"),
       same("每个文本剪切片段最多可包含 {n} 个字符。"),
       same("每个剪切片段最多可有 {n} 个关键词。请移除一个后再添加。")],
    s=["放弃更改", "继续编辑", "稍后设置", "等待批准",
       "购买获批后，“剪切片段”会立即解锁。"])

L["zh-Hant"] = dict(
    k=[same("{n} 個剪切片段"),
       same("刪除 {n} 個剪切片段？"),
       same("這將永久刪除 {n} 個項目。此操作無法復原。"),
       same("剩餘 {n} 天"),
       same("你有 {n} 個剪切片段，最多可存 {room} 個。"),
       same("已截斷為 {n} 個字元"),
       same("每個文字剪切片段最多可包含 {n} 個字元。"),
       same("每個剪切片段最多可有 {n} 個關鍵字。請移除一個後再加入。")],
    s=["放棄變更", "繼續編輯", "稍後設定", "等待核准",
       "購買獲得核准後，就會立即解鎖完整版。"])

# Settings' iCloud row when iCloud refuses changes because the account's storage is full (SyncProblem.iCloudFull).
PLAIN += ["iCloud Storage Full", "Your changes are kept on this device and sync once there’s room in iCloud."]
ICLOUD = {
    "en": ("iCloud Storage Full", "Your changes are kept on this device and sync once there’s room in iCloud."),
    "de": ("iCloud-Speicher voll", "Deine Änderungen bleiben auf diesem Gerät und werden synchronisiert, sobald in iCloud wieder Platz ist."),
    "fr": ("Stockage iCloud saturé", "Tes modifications restent sur cet appareil et se synchroniseront dès qu’il y aura de la place dans iCloud."),
    "es": ("Almacenamiento de iCloud lleno", "Tus cambios se guardan en este dispositivo y se sincronizarán cuando haya espacio en iCloud."),
    "es-MX": ("Almacenamiento de iCloud lleno", "Tus cambios se guardan en este dispositivo y se sincronizarán cuando haya espacio en iCloud."),
    "it": ("Spazio iCloud esaurito", "Le modifiche restano su questo dispositivo e verranno sincronizzate appena ci sarà spazio su iCloud."),
    "pt": ("Armazenamento do iCloud cheio", "Suas alterações ficam neste dispositivo e serão sincronizadas quando houver espaço no iCloud."),
    "pt-PT": ("Armazenamento do iCloud cheio", "As alterações ficam neste dispositivo e serão sincronizadas quando houver espaço em iCloud."),
    "ca": ("Emmagatzematge d’iCloud ple", "Els canvis es conserven en aquest dispositiu i se sincronitzaran quan hi hagi espai a iCloud."),
    "nl": ("iCloud-opslag vol", "Je wijzigingen blijven op dit apparaat en worden gesynchroniseerd zodra er weer ruimte is in iCloud."),
    "sv": ("iCloud-lagringen är full", "Dina ändringar sparas på den här enheten och synkas när det finns plats i iCloud."),
    "da": ("iCloud-lagringen er fuld", "Dine ændringer gemmes på denne enhed og synkroniseres, når der er plads i iCloud."),
    "nb": ("iCloud-lagringen er full", "Endringene dine lagres på denne enheten og synkroniseres når det er plass i iCloud."),
    "fi": ("iCloud-tallennustila täynnä", "Muutokset säilyvät tällä laitteella ja synkronoidaan, kun iCloudissa on taas tilaa."),
    "et": ("iCloudi salvestusruum on täis", "Muudatused jäävad sellesse seadmesse ja sünkroonitakse, kui iCloudis on jälle ruumi."),
    "hu": ("Megtelt az iCloud-tárhely", "A módosításaid ezen az eszközön maradnak, és szinkronizálódnak, amint lesz hely az iCloudban."),
    "tr": ("iCloud Saklama Alanı Dolu", "Değişiklikleriniz bu aygıtta tutulur ve iCloud’da yer açıldığında eşzamanlanır."),
    "el": ("Ο αποθηκευτικός χώρος iCloud είναι πλήρης", "Οι αλλαγές σας μένουν σε αυτή τη συσκευή και θα συγχρονιστούν μόλις υπάρξει χώρος στο iCloud."),
    "bg": ("Хранилището в iCloud е пълно", "Промените ви остават на това устройство и ще се синхронизират, щом в iCloud има място."),
    "ru": ("Хранилище iCloud заполнено", "Изменения сохраняются на этом устройстве и синхронизируются, как только в iCloud появится место."),
    "uk": ("Сховище iCloud заповнене", "Зміни зберігаються на цьому пристрої й синхронізуються, щойно в iCloud з’явиться місце."),
    "pl": ("Brak miejsca w iCloud", "Zmiany zostają na tym urządzeniu i zsynchronizują się, gdy w iCloud zwolni się miejsce."),
    "cs": ("Úložiště iCloud je plné", "Změny zůstanou v tomto zařízení a synchronizují se, jakmile bude na iCloudu místo."),
    "sk": ("Úložisko iCloud je plné", "Zmeny zostanú v tomto zariadení a zosynchronizujú sa, keď bude na iCloude miesto."),
    "hr": ("iCloud spremište je puno", "Promjene ostaju na ovom uređaju i sinkronizirat će se čim u iCloudu bude mjesta."),
    "sr": ("iCloud складиште је пуно", "Измене остају на овом уређају и синхронизоваће се чим у iCloud-у буде места."),
    "sl": ("Shramba iCloud je polna", "Spremembe ostanejo v tej napravi in se sinhronizirajo, ko bo v iCloudu spet prostor."),
    "lt": ("„iCloud“ saugykla pilna", "Pakeitimai lieka šiame įrenginyje ir bus sinchronizuoti, kai „iCloud“ atsiras vietos."),
    "lv": ("iCloud krātuve ir pilna", "Izmaiņas paliek šajā ierīcē un tiks sinhronizētas, tiklīdz iCloud būs vieta."),
    "ro": ("Spațiul iCloud este plin", "Modificările rămân pe acest dispozitiv și se sincronizează imediat ce există spațiu în iCloud."),
    "ar": ("مساحة iCloud ممتلئة", "تبقى تغييراتك على هذا الجهاز وستتم مزامنتها عند توفر مساحة في iCloud."),
    "he": ("האחסון ב‑iCloud מלא", "השינויים נשמרים במכשיר זה ויסונכרנו כשיתפנה מקום ב‑iCloud."),
    "fa": ("فضای iCloud پر است", "تغییرات شما روی این دستگاه می‌ماند و وقتی در iCloud جا باشد همگام می‌شود."),
    "hi": ("iCloud स्टोरेज भर गया", "आपके बदलाव इस डिवाइस पर रखे गए हैं और iCloud में जगह होते ही सिंक हो जाएँगे।"),
    "bn": ("iCloud স্টোরেজ পূর্ণ", "আপনার পরিবর্তনগুলো এই ডিভাইসে রাখা আছে, iCloud-এ জায়গা হলেই সিঙ্ক হবে।"),
    "gu": ("iCloud સ્ટોરેજ ભરાઈ ગયું", "તમારા ફેરફારો આ ડિવાઇસ પર રાખેલા છે અને iCloudમાં જગ્યા થતાં જ સિંક થશે."),
    "kn": ("iCloud ಸಂಗ್ರಹಣೆ ತುಂಬಿದೆ", "ನಿಮ್ಮ ಬದಲಾವಣೆಗಳು ಈ ಸಾಧನದಲ್ಲಿವೆ, iCloud ನಲ್ಲಿ ಜಾಗವಾದ ಕೂಡಲೇ ಸಿಂಕ್ ಆಗುತ್ತವೆ."),
    "ml": ("iCloud സ്റ്റോറേജ് നിറഞ്ഞു", "നിങ്ങളുടെ മാറ്റങ്ങൾ ഈ ഉപകരണത്തിൽ സൂക്ഷിച്ചിട്ടുണ്ട്, iCloud-ൽ ഇടമായാൽ ഉടൻ സമന്വയിപ്പിക്കും."),
    "mr": ("iCloud स्टोरेज भरले", "तुमचे बदल या डिव्हाइसवर ठेवले आहेत आणि iCloud मध्ये जागा होताच सिंक होतील."),
    "or": ("iCloud ଷ୍ଟୋରେଜ୍ ଭରିଯାଇଛି", "ଆପଣଙ୍କ ପରିବର୍ତ୍ତନ ଏହି ଡିଭାଇସରେ ରହିଛି, iCloudରେ ଜାଗା ହେଲେ ସିଙ୍କ୍ ହେବ।"),
    "pa": ("iCloud ਸਟੋਰੇਜ ਭਰ ਗਈ", "ਤੁਹਾਡੀਆਂ ਤਬਦੀਲੀਆਂ ਇਸ ਡਿਵਾਈਸ 'ਤੇ ਰੱਖੀਆਂ ਗਈਆਂ ਹਨ ਅਤੇ iCloud ਵਿੱਚ ਥਾਂ ਹੁੰਦੇ ਹੀ ਸਿੰਕ ਹੋ ਜਾਣਗੀਆਂ।"),
    "ta": ("iCloud சேமிப்பகம் நிரம்பியது", "உங்கள் மாற்றங்கள் இந்தச் சாதனத்தில் உள்ளன, iCloud இல் இடம் கிடைத்ததும் ஒத்திசைக்கப்படும்."),
    "te": ("iCloud నిల్వ నిండింది", "మీ మార్పులు ఈ పరికరంలోనే ఉన్నాయి, iCloud లో చోటు దొరకగానే సింక్ అవుతాయి."),
    "ur": ("iCloud اسٹوریج بھر گئی", "آپ کی تبدیلیاں اس ڈیوائس پر محفوظ ہیں اور iCloud میں جگہ ہوتے ہی سنک ہو جائیں گی۔"),
    "sw": ("Hifadhi ya iCloud Imejaa", "Mabadiliko yako yamehifadhiwa kwenye kifaa hiki na yatasawazishwa nafasi ikipatikana kwenye iCloud."),
    "fil": ("Puno na ang iCloud Storage", "Nasa device na ito ang mga pagbabago mo at magsi-sync kapag may puwang na sa iCloud."),
    "id": ("Penyimpanan iCloud Penuh", "Perubahan Anda disimpan di perangkat ini dan akan disinkronkan begitu ada ruang di iCloud."),
    "ms": ("Storan iCloud Penuh", "Perubahan anda disimpan pada peranti ini dan akan disegerakkan sebaik sahaja ada ruang dalam iCloud."),
    "vi": ("Dung lượng iCloud đã đầy", "Thay đổi của bạn được giữ trên thiết bị này và sẽ đồng bộ khi iCloud còn chỗ."),
    "th": ("พื้นที่จัดเก็บ iCloud เต็ม", "การเปลี่ยนแปลงของคุณเก็บไว้ในอุปกรณ์นี้ และจะซิงค์เมื่อ iCloud มีพื้นที่ว่าง"),
    "ja": ("iCloudストレージがいっぱいです", "変更はこのデバイスに保存され、iCloudに空きができしだい同期されます。"),
    "ko": ("iCloud 저장 공간 부족", "변경 사항은 이 기기에 보관되며 iCloud에 공간이 생기면 동기화됩니다."),
    "zh-Hans": ("iCloud 储存空间已满", "你的更改保留在此设备上，iCloud 有空间后就会同步。"),
    "zh-Hant": ("iCloud 儲存空間已滿", "你的變更會保留在此裝置上，iCloud 有空間後就會同步。"),
}
for lang, pair in ICLOUD.items():
    L[lang]["s"] = L[lang]["s"][:5] + list(pair)

# The setup guide's last page when the keyboard is not on (Set Up Later): it says so instead of "ready". %@ is the
# keyboard symbol of Cutling's toolbar button; the row named is Settings' Keyboard Setup Guide, as each language has it.
PLAIN += ["Ready to Save",
          "Save what you type over and over now. To type it in any app, tap %@ in Cutling, then Keyboard Setup Guide."]
DONE_LATER = {
    "en": ("Ready to Save", "Save what you type over and over now. To type it in any app, tap %@ in Cutling, then Keyboard Setup Guide."),
    "de": ("Bereit zum Sichern", "Sichere jetzt, was du immer wieder tippst. Um es in jeder App zu tippen, tippe in Cutling auf %@ und dann auf „Anleitung zur Tastatureinrichtung“."),
    "fr": ("Prêt à enregistrer", "Enregistre dès maintenant ce que tu tapes sans cesse. Pour le taper dans n’importe quelle app, touche %@ dans Cutling, puis « Guide de configuration du clavier »."),
    "es": ("Listo para guardar", "Guarda ya lo que escribes una y otra vez. Para escribirlo en cualquier app, toca %@ en Cutling y luego «Guía de configuración del teclado»."),
    "es-MX": ("Listo para guardar", "Guarda ya lo que escribes una y otra vez. Para escribirlo en cualquier app, toca %@ en Cutling y luego “Guía de configuración del teclado”."),
    "it": ("Pronto per salvare", "Salva ora ciò che scrivi di continuo. Per scriverlo in qualsiasi app, tocca %@ in Cutling e poi «Guida alla configurazione della tastiera»."),
    "pt": ("Pronto para Salvar", "Salve agora o que você digita sempre. Para digitar em qualquer app, toque em %@ no Cutling e depois em “Guia de configuração do teclado”."),
    "pt-PT": ("Pronto para guardar", "Guarde já o que escreve vezes sem conta. Para o escrever em qualquer app, toque em %@ no Cutling e depois em “Guia de configuração do teclado”."),
    "ca": ("A punt per desar", "Desa ara el que escrius una vegada i una altra. Per escriure-ho a qualsevol app, toca %@ a Cutling i després «Guia de configuració del teclat»."),
    "nl": ("Klaar om te bewaren", "Bewaar nu wat je steeds opnieuw typt. Om het in elke app te typen, tik je in Cutling op %@ en daarna op ‘Handleiding toetsenbord instellen’."),
    "sv": ("Redo att spara", "Spara det du skriver om och om igen redan nu. För att skriva det i valfri app trycker du på %@ i Cutling och sedan på ”Guide för tangentbordsinställning”."),
    "da": ("Klar til at gemme", "Gem det, du skriver igen og igen, nu. For at skrive det i alle apps skal du trykke på %@ i Cutling og derefter på “Vejledning til tastaturopsætning”."),
    "nb": ("Klar til å lagre", "Lagre det du skriver om og om igjen nå. For å skrive det i alle apper trykker du på %@ i Cutling og deretter på «Veiledning for tastaturoppsett»."),
    "fi": ("Valmis tallentamaan", "Tallenna nyt se, mitä kirjoitat yhä uudelleen. Jos haluat kirjoittaa sen missä tahansa apissa, napauta Cutlingissa %@ ja sitten ”Näppäimistön käyttöönotto-opas”."),
    "et": ("Valmis salvestama", "Salvestage kohe see, mida ikka ja jälle kirjutate. Et seda igas rakenduses kirjutada, puudutage Cutlingis %@ ja siis „Klaviatuuri seadistamise juhend”."),
    "hu": ("Mentésre kész", "Mentsd el most, amit újra és újra beírsz. Hogy bármelyik appban beírhasd, koppints a Cutlingban a %@ gombra, majd az „Útmutató a billentyűzet beállításához” sorra."),
    "tr": ("Kaydetmeye Hazır", "Tekrar tekrar yazdıklarınızı şimdi kaydedin. Herhangi bir uygulamada yazmak için Cutling’de %@ simgesine, ardından “Klavye kurulum kılavuzu”na dokunun."),
    "el": ("Έτοιμο για αποθήκευση", "Αποθηκεύστε τώρα ό,τι πληκτρολογείτε ξανά και ξανά. Για να το πληκτρολογείτε σε κάθε εφαρμογή, πατήστε %@ στο Cutling και μετά «Οδηγός διαμόρφωσης πληκτρολογίου»."),
    "bg": ("Готово за запазване", "Запазете сега това, което пишете отново и отново. За да го пишете във всяко приложение, докоснете %@ в Кътлинг, после „Ръководство за настройка на клавиатурата“."),
    "ru": ("Можно сохранять", "Сохраните то, что печатаете снова и снова, уже сейчас. Чтобы вводить это в любом приложении, нажмите %@ в Катлинге, затем «Руководство по настройке клавиатуры»."),
    "uk": ("Можна зберігати", "Збережіть уже зараз те, що вводите знову й знову. Щоб вводити це в будь-якій програмі, торкніться %@ у Катлінгу, а тоді «Посібник із налаштування клавіатури»."),
    "pl": ("Gotowe do zapisywania", "Zapisuj już teraz to, co wpisujesz wciąż od nowa. Aby wpisywać to w każdej aplikacji, stuknij %@ w Cutlingu, a potem „Przewodnik konfiguracji klawiatury”."),
    "cs": ("Připraveno k ukládání", "Uložte si už teď, co píšete pořád dokola. Abyste to mohli psát v každé aplikaci, klepněte v Cutlingu na %@ a pak na „Průvodce nastavením klávesnice“."),
    "sk": ("Pripravené na ukladanie", "Uložte si už teraz, čo píšete stále dookola. Ak to chcete písať v každej aplikácii, klepnite v Cutlingu na %@ a potom na „Sprievodca nastavením klávesnice“."),
    "hr": ("Spremno za spremanje", "Spremite već sada ono što stalno upisujete. Da biste to upisivali u svakoj aplikaciji, dodirnite %@ u Cutlingu, a zatim „Vodič za postavljanje tipkovnice”."),
    "sr": ("Спремно за чување", "Сачувајте већ сада оно што стално куцате. Да бисте то куцали у свакој апликацији, додирните %@ у Катлингу, па „Водич за подешавање тастатуре”."),
    "sl": ("Pripravljeno za shranjevanje", "Že zdaj shranite, kar vedno znova tipkate. Če želite to tipkati v vsaki aplikaciji, v Cutlingu tapnite %@ in nato »Vodnik za nastavitev tipkovnice«."),
    "lt": ("Galite išsaugoti", "Jau dabar išsaugokite tai, ką rašote vis iš naujo. Kad galėtumėte tai rašyti bet kurioje programėlėje, „Cutling“ bakstelėkite %@, tada „Klaviatūros sąrankos vadovas“."),
    "lv": ("Gatavs saglabāt", "Saglabājiet jau tagad to, ko rakstāt atkal un atkal. Lai to rakstītu jebkurā lietotnē, lietotnē Cutling pieskarieties %@ un pēc tam “Tastatūras iestatīšanas ceļvedis”."),
    "ro": ("Gata de salvat", "Salvează de acum ce scrii iar și iar. Ca să le scrii în orice aplicație, atinge %@ în Cutling, apoi „Ghid de configurare a tastaturii”."),
    "ar": ("جاهز للحفظ", "احفظ الآن ما تكتبه مرارًا وتكرارًا. لكتابته في أي تطبيق، اضغط على %@ في كاتلينج ثم «دليل إعداد لوحة المفاتيح»."),
    "he": ("מוכן לשמירה", "אפשר כבר עכשיו לשמור את מה שמקלידים שוב ושוב. כדי להקליד אותו בכל אפליקציה, יש להקיש על %@ בקאטלינג ואז על ”מדריך הגדרת המקלדת“."),
    "fa": ("آماده‌ی ذخیره", "همین حالا چیزهایی را که بارها تایپ می‌کنید ذخیره کنید. برای تایپ آن‌ها در هر برنامه، در کاتلینگ روی %@ و سپس «راهنمای راه‌اندازی صفحه‌کلید» بزنید."),
    "hi": ("सहेजने के लिए तैयार", "जो आप बार-बार टाइप करते हैं, उसे अभी सहेजें। उसे किसी भी ऐप में टाइप करने के लिए कटलिंग में %@ पर टैप करें, फिर \"कीबोर्ड सेटअप गाइड\" पर।"),
    "bn": ("সেভ করার জন্য প্রস্তুত", "যা বারবার টাইপ করেন, এখনই সেভ করুন। যেকোনো অ্যাপে টাইপ করতে কাটলিংয়ে %@ ট্যাপ করুন, তারপর \"কীবোর্ড সেটআপ গাইড\"।"),
    "gu": ("સાચવવા માટે તૈયાર", "તમે વારંવાર જે ટાઇપ કરો છો તે હમણાં જ સાચવો. તેને કોઈપણ ઍપમાં ટાઇપ કરવા માટે કટલિંગમાં %@ પર ટૅપ કરો, પછી \"કીબોર્ડ સેટઅપ માર્ગદર્શિકા\" પર."),
    "kn": ("ಉಳಿಸಲು ಸಿದ್ಧ", "ನೀವು ಮತ್ತೆ ಮತ್ತೆ ಟೈಪ್ ಮಾಡುವುದನ್ನು ಈಗಲೇ ಉಳಿಸಿ. ಅದನ್ನು ಯಾವುದೇ ಆ್ಯಪ್‌ನಲ್ಲಿ ಟೈಪ್ ಮಾಡಲು ಕಟ್ಲಿಂಗ್‌ನಲ್ಲಿ %@ ಟ್ಯಾಪ್ ಮಾಡಿ, ನಂತರ \"ಕೀಬೋರ್ಡ್ ಸೆಟಪ್ ಮಾರ್ಗದರ್ಶಿ\"."),
    "ml": ("സൂക്ഷിക്കാൻ തയ്യാർ", "വീണ്ടും വീണ്ടും ടൈപ്പ് ചെയ്യുന്നത് ഇപ്പോൾ തന്നെ സൂക്ഷിക്കൂ. ഏത് ആപ്പിലും ടൈപ്പ് ചെയ്യാൻ കട്ട്‌ലിംഗിൽ %@ ടാപ്പ് ചെയ്യുക, തുടർന്ന് \"കീബോർഡ് സജ്ജീകരണ വഴികാട്ടി\"."),
    "mr": ("जतन करण्यासाठी तयार", "तुम्ही वारंवार टाइप करता ते आत्ताच जतन करा. ते कोणत्याही ॲपमध्ये टाइप करण्यासाठी कटलिंगमध्ये %@ वर टॅप करा, नंतर \"कीबोर्ड सेटअप मार्गदर्शक\" वर."),
    "or": ("ସାଇତିବାକୁ ପ୍ରସ୍ତୁତ", "ଆପଣ ବାରମ୍ବାର ଯାହା ଟାଇପ୍ କରନ୍ତି, ଏବେ ହିଁ ସାଇତନ୍ତୁ। ଯେକୌଣସି ଆପରେ ଟାଇପ୍ କରିବାକୁ କଟ୍‌ଲିଂରେ %@ ଟାପ୍ କରନ୍ତୁ, ତା’ପରେ \"କୀବୋର୍ଡ ସେଟଅପ୍ ଗାଇଡ୍\"।"),
    "pa": ("ਸਾਂਭਣ ਲਈ ਤਿਆਰ", "ਜੋ ਤੁਸੀਂ ਵਾਰ-ਵਾਰ ਟਾਈਪ ਕਰਦੇ ਹੋ, ਉਸਨੂੰ ਹੁਣੇ ਸਾਂਭੋ। ਕਿਸੇ ਵੀ ਐਪ ਵਿੱਚ ਟਾਈਪ ਕਰਨ ਲਈ ਕਟਲਿੰਗ ਵਿੱਚ %@ 'ਤੇ ਟੈਪ ਕਰੋ, ਫਿਰ \"ਕੀਬੋਰਡ ਸੈਟਅੱਪ ਗਾਈਡ\" 'ਤੇ।"),
    "ta": ("சேமிக்கத் தயார்", "நீங்கள் மீண்டும் மீண்டும் தட்டச்சு செய்வதை இப்போதே சேமியுங்கள். எந்த ஆப்பிலும் தட்டச்சு செய்ய, கட்லிங்கில் %@ ஐத் தட்டி, பிறகு \"விசைப்பலகை அமைப்பு வழிகாட்டி\" ஐத் தட்டவும்."),
    "te": ("సేవ్ చేయడానికి సిద్ధం", "మీరు మళ్లీ మళ్లీ టైప్ చేసేదాన్ని ఇప్పుడే సేవ్ చేయండి. ఏ యాప్‌లోనైనా టైప్ చేయడానికి కట్లింగ్‌లో %@ నొక్కి, ఆపై \"కీబోర్డ్ సెటప్ గైడ్\" నొక్కండి."),
    "ur": ("محفوظ کرنے کے لیے تیار", "جو آپ بار بار ٹائپ کرتے ہیں، ابھی محفوظ کریں۔ اسے کسی بھی ایپ میں ٹائپ کرنے کے لیے کٹلنگ میں %@ پر ٹیپ کریں، پھر \"کیبورڈ سیٹ اپ گائیڈ\" پر۔"),
    "sw": ("Tayari Kuhifadhi", "Hifadhi sasa unachoandika tena na tena. Ili ukiandike kwenye programu yoyote, gusa %@ ndani ya Cutling, kisha “Mwongozo wa kuweka kibodi”."),
    "fil": ("Handa Nang Mag-save", "I-save na ngayon ang paulit-ulit mong tina-type. Para ma-type ito sa kahit anong app, i-tap ang %@ sa Cutling, tapos ang “Gabay sa pag-setup ng keyboard”."),
    "id": ("Siap Menyimpan", "Simpan sekarang apa yang Anda ketik berulang kali. Untuk mengetiknya di app mana pun, ketuk %@ di Cutling, lalu “Panduan penyiapan keyboard”."),
    "ms": ("Sedia Menyimpan", "Simpan sekarang apa yang anda taip berulang kali. Untuk menaipnya dalam mana-mana apl, ketik %@ dalam Cutling, kemudian “Panduan persediaan papan kekunci”."),
    "vi": ("Sẵn sàng lưu", "Lưu ngay những gì bạn gõ đi gõ lại. Để gõ chúng trong mọi ứng dụng, chạm vào %@ trong Cutling, rồi chạm “Hướng dẫn cài đặt bàn phím”."),
    "th": ("พร้อมบันทึก", "บันทึกสิ่งที่คุณพิมพ์ซ้ำๆ ได้เลย หากต้องการพิมพ์ในทุกแอป ให้แตะ %@ ในคัตลิง แล้วแตะ “คู่มือการตั้งค่าคีย์บอร์ด”"),
    "ja": ("保存の準備ができました", "何度も入力する言葉を今すぐ保存できます。どのアプリでも入力するには、カットリングで %@ をタップし、「キーボード設定ガイド」をタップしてください。"),
    "ko": ("저장할 준비 완료", "반복해서 입력하는 내용을 지금 저장하세요. 모든 앱에서 입력하려면 컷링에서 %@을(를) 탭한 다음 '키보드 설정 가이드'를 탭하십시오."),
    "zh-Hans": ("可以开始存了", "现在就把常打的内容存起来。要在任何 App 中输入，请在“剪切片段”中轻点 %@，然后轻点“键盘设置指南”。"),
    "zh-Hant": ("可以開始存了", "現在就把常打的內容存起來。要在任何 App 中輸入，請在 App 中點一下 %@，然後點一下「鍵盤設定指南」。"),
}
for lang, pair in DONE_LATER.items():
    L[lang]["s"] = L[lang]["s"][:7] + list(pair)

# Each folder and the language it is written in.
FOLDER = {
    "en": "en", "en-AU": "en", "en-CA": "en", "en-GB": "en", "en-IN": "en",
    "de": "de", "de-DE": "de", "fr": "fr", "fr-FR": "fr", "fr-CA": "fr",
    "es": "es", "es-ES": "es", "es-MX": "es-MX", "it": "it", "pt": "pt", "pt-BR": "pt", "pt-PT": "pt-PT",
    "nl": "nl", "nl-NL": "nl", "ar": "ar", "ar-SA": "ar", "bn": "bn", "bn-BD": "bn",
    "gu": "gu", "gu-IN": "gu", "kn": "kn", "kn-IN": "kn", "ml": "ml", "ml-IN": "ml", "mr": "mr", "mr-IN": "mr",
    "or": "or", "or-IN": "or", "pa": "pa", "pa-IN": "pa", "ta": "ta", "ta-IN": "ta", "te": "te", "te-IN": "te",
    "ur": "ur", "ur-PK": "ur", "sl": "sl", "sl-SI": "sl",
}
for code in ("bg", "ca", "cs", "da", "el", "et", "fa", "fi", "fil", "he", "hi", "hr", "hu", "id", "ja", "ko", "lt", "lv",
             "ms", "nb", "pl", "ro", "ru", "sk", "sr", "sv", "sw", "th", "tr", "uk", "vi", "zh-Hans", "zh-Hant"):
    FOLDER[code] = code


def fill(template, positional):
    if positional:
        return template.replace("{n}", "%1$lld").replace("{room}", "%2$@")
    return template.replace("{n}", "%lld")


ORDER = ["zero", "one", "two", "few", "many", "other"]


def stringsdict(lang):
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">',
           '<!-- Counts on screen, by each language\'s plural rules. Written by scripts/apply-app-sweep-strings.py. -->',
           '<plist version="1.0">', '<dict>']
    for key, forms in zip(KEYS, L[lang]["k"]):
        positional = "%@" in key
        assert forms.get("other"), (lang, key)
        out += [f"\t<key>{escape(key)}</key>", "\t<dict>",
                "\t\t<key>NSStringLocalizedFormatKey</key>",
                f"\t\t<string>{'%1$#@count@' if positional else '%#@count@'}</string>",
                "\t\t<key>count</key>", "\t\t<dict>",
                "\t\t\t<key>NSStringFormatSpecTypeKey</key>", "\t\t\t<string>NSStringPluralRuleType</string>",
                "\t\t\t<key>NSStringFormatValueTypeKey</key>", "\t\t\t<string>lld</string>"]
        for cat in ORDER:
            if cat in forms:
                out += [f"\t\t\t<key>{cat}</key>", f"\t\t\t<string>{escape(fill(forms[cat], positional))}</string>"]
        out += ["\t\t</dict>", "\t</dict>"]
    out += ["</dict>", "</plist>", ""]
    return "\n".join(out)


def strings_escape(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def main():
    folders = sorted(d[:-6] for d in os.listdir(ROOT) if d.endswith(".lproj"))
    assert set(ICLOUD) == set(L) == set(DONE_LATER), set(L) ^ set(ICLOUD) ^ set(DONE_LATER)
    missing = [f for f in folders if f not in FOLDER]
    if missing:
        sys.exit(f"no language for {missing}")
    for folder in folders:
        lang = FOLDER[folder]
        base = os.path.join(ROOT, folder + ".lproj")
        with open(os.path.join(base, "Localizable.stringsdict"), "w", encoding="utf-8") as f:
            f.write(stringsdict(lang))
        path = os.path.join(base, "Localizable.strings")
        text = open(path, encoding="utf-8").read()
        have = set(re.findall(r'^"((?:[^"\\]|\\.)*)"\s*=', text, re.M))
        add = [(k, v) for k, v in zip(PLAIN, L[lang]["s"]) if k not in have]
        if add:
            block = "\n/* App sweep (release 2.0): the new cutling sheet, setup, purchases, a full iCloud. */\n"
            block += "".join(f'"{strings_escape(k)}" = "{strings_escape(v)}";\n' for k, v in add)
            with open(path, "a", encoding="utf-8") as f:
                f.write(("" if text.endswith("\n") else "\n") + block)
    print(f"{len(folders)} folders")


if __name__ == "__main__":
    main()
