# Persian (fa) label words: back-check

Persian puts the head noun first and leaves the ezafe unwritten (`تاریخ سفارش` is an order date, `آدرس مشتری` a customer's address), while the matcher lets the word nearest the end win. So nouns that often come second (سفارش, فاکتور, مشتری, گیرنده, ارسال, پرداخت) appear only inside phrases that start with their head noun (`شماره سفارش`, `نام مشتری`).

Words use Persian ی and ک. Compounds are written with the zero-width non-joiner (U+200C) and, where people often type it, also with a space (`ای‌میل`/`ای میل`). Labels typed on an Arabic keyboard (ي, ك) will not match.

## name

- `نام`: name
- `اسم`: name
- `نام شما`: your name
- `اسم شما`: your name
- `نام و نام خانوادگی`: first and last name
- `نام خانوادگی`: surname
- `نام کامل`: full name
- `نام مشتری`: customer's name
- `نام گیرنده`: recipient's name
- `نام تحویل گیرنده`: name of the person receiving delivery

## phone

- `تلفن`: phone
- `شماره تلفن`: phone number
- `تلفن همراه`: mobile phone
- `تلفن تماس`: contact phone
- `شماره تماس`: contact number
- `شماره همراه`: mobile number
- `موبایل`: mobile
- `شماره موبایل`: mobile number
- `واتساپ`: WhatsApp
- `واتس‌اپ`: WhatsApp, with ZWNJ
- `واتس اپ`: WhatsApp, with space
- `شماره واتساپ`: WhatsApp number
- `whatsapp`: WhatsApp

## email

- `ایمیل`: email
- `ای‌میل`: email, with ZWNJ
- `ای میل`: email, with space
- `پست الکترونیک`: electronic mail
- `پست الکترونیکی`: electronic mail (adjectival form)
- `رایانامه`: e-mail (official Persian coinage)
- `email`: email
- `e-mail`: e-mail

## address

- `آدرس`: address
- `نشانی`: address (formal)
- `آدرس تحویل`: delivery address
- `نشانی تحویل`: delivery address (formal)
- `آدرس ارسال`: shipping address
- `آدرس پستی`: postal address
- `آدرس گیرنده`: recipient's address
- `محل تحویل`: place of delivery
- `خیابان`: street
- `کوچه`: alley, side street (part of most Iranian addresses)

## date

- `تاریخ`: date
- `تاریخ تحویل`: delivery date
- `تاریخ ارسال`: shipping date
- `زمان تحویل`: delivery time
- `مهلت`: deadline
- `مهلت پرداخت`: payment deadline
- `موعد`: due time
- `سررسید`: due date
- `تاریخ سررسید`: due date
- `روز`: day

## order

- `شماره سفارش`: order number
- `کد سفارش`: order code
- `شماره فاکتور`: invoice number
- `شماره صورتحساب`: bill number
- `شماره صورت‌حساب`: bill number, with ZWNJ
- `کد رهگیری`: tracking code
- `شماره رهگیری`: tracking number
- `کد پیگیری`: follow-up (reference) code
- `شماره پیگیری`: follow-up (reference) number
- `شماره رزرو`: reservation number
- `کد رزرو`: reservation code
- `شماره بلیت`: ticket number
- `شماره بلیط`: ticket number, other spelling
- `شماره تیکت`: support ticket number
- `شماره مرسوله`: parcel number
- `شماره بارنامه`: waybill number
- `شماره رسید`: receipt number
- `شماره درخواست`: request number

## amount

- `مبلغ`: amount
- `مبلغ کل`: total amount
- `مبلغ قابل پرداخت`: amount payable
- `قابل پرداخت`: payable
- `جمع کل`: grand total
- `جمع`: sum, total **(unsure: also "collect" or "plural", unlikely as a label)**
- `مجموع`: total
- `قیمت`: price
- `قیمت کل`: total price
- `هزینه`: cost, fee
- `کارمزد`: fee, commission
- `مانده`: balance, remainder
- `مانده حساب`: account balance
- `بیعانه`: deposit
- `بدهی`: debt
- `تخفیف`: discount
