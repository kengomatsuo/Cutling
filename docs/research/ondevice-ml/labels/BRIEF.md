# Label words for blank kinds

Cutling saves replies with blanks, written as `{Name}`, `{Order number}`, `{Fecha de entrega}`. A blank's label is
whatever the person typed, in their own language. Cutling reads the label to know what the blank asks for, so it can
offer a value found on screen (a customer's name, an order number from the email being answered). This works today in
English, Indonesian and Japanese only (`Cutling/FillInValueKind.swift`, `labelWords`); every other language gets no help.

## The kinds

| kind | what the blank asks for |
|---|---|
| name | a person's name: customer, client, recipient, contact, first name, full name, "to" |
| phone | a phone or mobile number, WhatsApp number |
| email | an email address |
| address | a postal or delivery address, street, shipping destination |
| date | a date or day: delivery date, deadline, due date, appointment day |
| order | any reference number: order, invoice, ticket, booking, reservation, tracking, case, receipt |
| amount | money: amount, total, price, balance, refund, fee, cost, payment |

The English, Indonesian and Japanese lists in `Cutling/FillInValueKind.swift` show the range expected.

## How the words are matched

- The label is lower-cased (the language's own rules) and each word is matched as a whole word, so write every form a
  label really uses: inflected forms (Polish, Russian, Finnish, Hungarian, Baltic cases; Arabic with and without
  "ال"), plural where labels use it, common abbreviations (e.g. German "Tel.", "Nr." written as `tel`, `nr`), and
  multi-word phrases where one word alone is ambiguous.
- In scripts written without spaces (Thai, Chinese) a word matches anywhere in the label, so avoid short pieces that
  appear inside unrelated words.
- If two kinds' words appear, the one nearest the end of the label wins ("order date" is a date); email and phone win
  over the rest ("email address" is an email).
- A word that in labels often means something else is worse than a missing word: leave it out.

## What to write

For each language, write `docs/research/ondevice-ml/labels/<code>.json` as it is finished (codes as given: `zh-Hans`,
`zh-Hant`, `nb`, `fil`, …):

```json
{"name": ["…"], "phone": ["…"], "email": ["…"], "address": ["…"], "date": ["…"], "order": ["…"], "amount": ["…"]}
```

6 to 20 lower-case entries per kind, as a native speaker who answers customers would label a blank in a saved reply
(shop, delivery, booking, support). Then a back-check, `<code>.check.md`: each entry with its English meaning, and any
entry you were unsure of marked so.
