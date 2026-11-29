# Greek (el) label words: back-check

Greek puts the head noun first and its modifier in the genitive (`ημερομηνία παραγγελίας` is an order date), while the matcher lets the word nearest the end win. So order, name and address words appear in the nominative (`παραγγελία`, never `παραγγελίας`), and genitive forms only inside phrases or under phone and email, which always win. The most common words also appear without the accent mark, as people often skip it when typing. `προς` ("to") is left out: in `ποσό προς πληρωμή` it would turn an amount into a name.

Cutling lower-cases with `lowercased()`, which turns a final capital Σ into σ, not ς. So an all-caps label such as `ΠΕΛΑΤΗΣ` will not match `πελάτης`, and its accents are gone as well. Mixed-case labels are unaffected.

## name

- `όνομα`: name
- `ονομα`: name, without accent
- `ονοματεπώνυμο`: full name
- `ονοματεπωνυμο`: full name, without accent
- `επώνυμο`: surname
- `πελάτης`: customer
- `παραλήπτης`: recipient
- `αγοραστής`: buyer
- `επαφή`: contact **(unsure: could mean a phone or email)**
- `υπεύθυνος επικοινωνίας`: contact person

## phone

- `τηλέφωνο`: phone
- `τηλεφωνο`: phone, without accent
- `τηλεφώνου`: phone (genitive: "αριθμός τηλεφώνου")
- `τηλ`: tel. abbreviation
- `αριθμός τηλεφώνου`: phone number
- `τηλέφωνο επικοινωνίας`: contact phone
- `κινητό`: mobile
- `κινητο`: mobile, without accent
- `κινητού`: mobile (genitive)
- `viber`: Viber
- `whatsapp`: WhatsApp

## email

- `email`: email
- `e-mail`: e-mail
- `mail`: mail
- `μέιλ`: mail, in Greek letters
- `μειλ`: mail, without accent
- `ηλεκτρονικό ταχυδρομείο`: electronic mail
- `ηλεκτρονικού ταχυδρομείου`: electronic mail (genitive)
- `ηλ. ταχυδρομείο`: e-mail, abbreviated

## address

- `διεύθυνση`: address
- `διευθυνση`: address, without accent
- `διεύθυνσης`: address (genitive: "αλλαγή διεύθυνσης")
- `διεύθυνση αποστολής`: shipping address
- `διεύθυνση παράδοσης`: delivery address
- `οδός`: street
- `οδος`: street, without accent
- `σημείο παραλαβής`: pickup point

## date

- `ημερομηνία`: date
- `ημερομηνια`: date, without accent
- `ημερομηνίας`: date (genitive)
- `ημ/νία`: date abbreviation
- `ημ/νια`: date abbreviation, without accent
- `ημερομηνία παράδοσης`: delivery date
- `ημερομηνία αποστολής`: dispatch date
- `προθεσμία`: deadline
- `ημέρα`: day
- `μέρα`: day, everyday form
- `πότε`: when
- `ραντεβού`: appointment **(unsure: could also want a time rather than a day)**

## order

- `παραγγελία`: order
- `παραγγελια`: order, without accent
- `αριθμός παραγγελίας`: order number
- `αρ. παραγγελίας`: order no.
- `κωδικός παραγγελίας`: order code
- `τιμολόγιο`: invoice
- `αριθμός τιμολογίου`: invoice number
- `απόδειξη`: receipt **(unsure: also means "proof")**
- `κράτηση`: booking
- `αριθμός κράτησης`: booking number
- `κωδικός κράτησης`: booking code
- `voucher`: courier voucher, the Greek tracking number
- `αριθμός αποστολής`: shipment number
- `tracking`: tracking
- `αριθμός αιτήματος`: request (ticket) number
- `ticket`: support ticket

## amount

- `ποσό`: amount
- `ποσο`: amount, without accent
- `συνολικό ποσό`: total amount
- `σύνολο`: total
- `συνολο`: total, without accent
- `τιμή`: price
- `τιμη`: price, without accent
- `κόστος`: cost
- `υπόλοιπο`: balance, remainder
- `επιστροφή χρημάτων`: money refund
- `επιστροφή ποσού`: refund of an amount
- `χρέωση`: charge
- `πληρωμή`: payment **(unsure: can name a payment method)**
- `αντικαταβολή`: cash on delivery (the amount)
- `μεταφορικά`: shipping costs
- `έκπτωση`: discount
- `οφειλή`: amount owed
