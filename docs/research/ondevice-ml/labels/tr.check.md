# Turkish (tr) label words: back-check

Turkish puts the modifier first and the head noun last, like English (`sipariş tarihi` is an order date), so the nearest-end rule works as is. Possessive forms (`adı`, `tarihi`, `adresi`, `tutarı`) are listed beside the bare nouns.

Cutling lower-cases labels with `lowercased()`, which uses no locale, so a capital İ becomes i plus a combining dot (U+0307), not a plain i. Labels starting with İ (`İsim`, `İletişim numarası`, `İrtibat numarası`) therefore also appear in that form, written here as `i̇`. A capital I becomes i rather than ı, so all-caps labels such as `ADI` will not match.

## name

- `ad`: name
- `adı`: name (possessive: "müşteri adı")
- `ad soyad`: name and surname
- `adı soyadı`: name and surname (possessive)
- `isim`: name
- `ismi`: name (possessive)
- `i̇sim`: İsim lower-cased by Cutling (capital İ)
- `i̇smi`: İsmi lower-cased by Cutling
- `soyad`: surname
- `soyadı`: surname (possessive)
- `müşteri`: customer **(unsure: "müşteri numarası" (customer number) would read as a name)**
- `alıcı`: recipient
- `yetkili`: person in charge, contact
- `ilgili kişi`: contact person
- `i̇lgili kişi`: İlgili kişi lower-cased by Cutling

## phone

- `telefon`: phone
- `telefonu`: phone (possessive)
- `telefon numarası`: phone number
- `tel`: tel. abbreviation
- `tel no`: tel. no.
- `cep`: mobile (cep telefonu)
- `cep telefonu`: mobile phone
- `cep no`: mobile no.
- `gsm`: mobile (GSM)
- `gsm no`: mobile no.
- `whatsapp`: WhatsApp
- `irtibat numarası`: contact number
- `i̇rtibat numarası`: İrtibat numarası lower-cased by Cutling
- `iletişim numarası`: contact number
- `i̇letişim numarası`: İletişim numarası lower-cased by Cutling

## email

- `e-posta`: e-mail
- `eposta`: e-mail, unhyphenated
- `e-posta adresi`: e-mail address
- `elektronik posta`: electronic mail
- `e-mail`: e-mail
- `email`: email
- `mail`: mail
- `mail adresi`: mail address

## address

- `adres`: address
- `adresi`: address (possessive: "teslimat adresi")
- `adresiniz`: your address
- `açık adres`: full address
- `teslimat adresi`: delivery address
- `teslim yeri`: place of delivery
- `sokak`: street
- `sok`: st. abbreviation
- `cadde`: avenue
- `cad`: ave. abbreviation
- `mahalle`: neighbourhood (part of every Turkish address)
- `mah`: neighbourhood abbreviation

## date

- `tarih`: date
- `tarihi`: date (possessive: "sipariş tarihi")
- `teslim tarihi`: delivery date
- `teslimat tarihi`: delivery date
- `son tarih`: deadline
- `son ödeme tarihi`: payment due date
- `vade`: due date
- `vade tarihi`: due date
- `termin`: agreed delivery date
- `randevu`: appointment **(unsure: could also want a time rather than a day)**
- `randevu tarihi`: appointment date
- `gün`: day
- `günü`: day (possessive)
- `ne zaman`: when

## order

- `sipariş`: order
- `sipariş no`: order no.
- `sipariş numarası`: order number
- `sipariş kodu`: order code
- `fatura`: invoice
- `fatura no`: invoice no.
- `fatura numarası`: invoice number
- `takip no`: tracking no.
- `takip numarası`: tracking number
- `kargo takip`: cargo tracking
- `gönderi kodu`: shipment code
- `rezervasyon`: reservation
- `rezervasyon no`: reservation no.
- `rezervasyon kodu`: reservation code
- `pnr`: booking reference (PNR)
- `talep no`: request (ticket) no.
- `talep numarası`: request number
- `fiş no`: receipt no.
- `dekont`: bank transfer receipt
- `bilet no`: ticket no.

## amount

- `tutar`: amount
- `tutarı`: amount (possessive: "sipariş tutarı")
- `toplam`: total
- `toplam tutar`: total amount
- `fiyat`: price
- `fiyatı`: price (possessive)
- `ücret`: fee, charge
- `ücreti`: fee (possessive: "kargo ücreti")
- `bakiye`: balance
- `borç`: debt
- `ödeme`: payment **(unsure: can name a payment method)**
- `ödenecek`: amount to be paid
- `indirim`: discount
- `kapora`: deposit
- `komisyon`: commission
- `masraf`: expense, cost
- `tl`: Turkish lira
