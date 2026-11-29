# Russian (ru) label words: back-check

Russian puts the head noun first and its modifier in the genitive (`дата заказа` is an order date), while the matcher lets the word nearest the end win. So order, name and address words appear in the nominative only (`заказ`, never `заказа`), and genitive forms appear only inside a phrase (`номер заказа`) or under phone and email, which always win.

## name

- `имя`: name
- `ваше имя`: your name
- `имя клиента`: customer's name
- `фио`: full name (surname, first name, patronymic)
- `ф.и.о.`: full name, dotted abbreviation
- `имя и фамилия`: first and last name
- `фамилия`: surname
- `клиент`: customer, client
- `покупатель`: buyer
- `получатель`: recipient
- `заказчик`: customer who placed the order
- `контакт`: contact
- `контактное лицо`: contact person
- `кому`: to whom ("to")

## phone

- `телефон`: phone
- `телефона`: phone (genitive: "номер телефона")
- `телефону`: phone (dative: "по телефону")
- `тел`: tel. abbreviation
- `номер телефона`: phone number
- `контактный номер`: contact number
- `моб`: mob. abbreviation
- `мобильный`: mobile
- `мобильного`: mobile (genitive)
- `сотовый`: cell phone
- `whatsapp`: WhatsApp
- `ватсап`: WhatsApp, colloquial spelling
- `вотсап`: WhatsApp, colloquial spelling
- `вацап`: WhatsApp, colloquial spelling

## email

- `email`: email
- `e-mail`: e-mail
- `эл. почта`: e-mail, abbreviated
- `эл.почта`: e-mail, abbreviated without space
- `электронная почта`: electronic mail
- `электронной почты`: electronic mail (genitive: "адрес электронной почты")
- `почта`: mail; on forms usually e-mail **(unsure: also Почта России, the postal service; genitive почты left out so "отделение почты" does not match)**
- `имейл`: email, transliterated
- `емейл`: email, transliterated
- `мейл`: mail, transliterated

## address

- `адрес`: address
- `адреса`: address (genitive: "изменение адреса")
- `адресу`: address (dative: "по адресу")
- `адрес доставки`: delivery address
- `адрес получателя`: recipient's address
- `место доставки`: place of delivery
- `улица`: street
- `ул`: st. abbreviation
- `куда`: where to ("deliver to")
- `пункт выдачи`: pickup point
- `пвз`: pickup point abbreviation

## date

- `дата`: date
- `дату`: date (accusative)
- `дата доставки`: delivery date
- `дата записи`: appointment date
- `срок`: deadline, term
- `срок доставки`: delivery time
- `срок оплаты`: payment due date
- `дедлайн`: deadline
- `день`: day
- `день недели`: day of the week
- `когда`: when

## order

- `заказ`: order
- `номер заказа`: order number
- `№ заказа`: order no.
- `трек`: tracking (short)
- `трек-номер`: tracking number
- `номер отслеживания`: tracking number
- `накладная`: waybill
- `номер накладной`: waybill number
- `бронь`: booking
- `номер брони`: booking number
- `бронирование`: reservation
- `номер бронирования`: reservation number
- `заявка`: request, ticket
- `номер заявки`: request number
- `тикет`: support ticket
- `номер тикета`: ticket number
- `номер обращения`: support case number
- `чек`: receipt
- `квитанция`: receipt, slip
- `инвойс`: invoice

## amount

- `сумма`: amount, sum
- `сумму`: amount (accusative)
- `сумма возврата`: refund amount
- `итого`: total
- `цена`: price
- `стоимость`: cost
- `баланс`: balance
- `остаток`: remaining balance **(unsure: also means remaining stock)**
- `возврат`: refund **(unsure: also a product return as a status)**
- `комиссия`: fee, commission
- `оплата`: payment **(unsure: can name a payment method rather than a sum)**
- `к оплате`: amount due
- `предоплата`: prepayment
- `доплата`: surcharge, extra payment
- `долг`: debt
- `задолженность`: amount owed
- `руб`: rubles abbreviation
