# IT administrator review: Cutling fill-in screens (sf12)

I opened the nine screens one at a time in this order: sf4-card-offer-light, sf4-card-ax-light, sf3-mail-light, sf3-line-reading-light, sf3-line-nothing-light, sf3-line-access-light, sf3-line-picture-light, sf5-store-picture-light, sf3-line-off-light. Everything below comes from what those screens say. Where they are silent, I say so.

## 1. What does the app read?

The offer screen says that when a fill-in opens, Cutling "can read the window you were in and fill the names, dates and numbers it finds." It also says fields marked as passwords are never read.

The other screens name three sources:
- **Mail:** "From Mail · Re: Where is my order?", with two recipient names offered, Sari and Sari Wulandari.
- **WhatsApp:** "Reading WhatsApp..." and "From a picture of WhatsApp".
- **Notes:** "Nothing found in Notes".

The example text on these screens holds a customer's first name, an order number (A-20481) and a shipping message. The screens do not list everything it reads from those apps. They show names, order numbers and recipients only.

## 2. When does it read?

The offer says it reads "when you open a fill-in." The reading screens show the read happening while the fill-in is open. The sf5 screen says "Getting ready to read pictures, about 2 minutes." That suggests a setup step for reading pictures, but the screen does not say what it prepares or where it comes from.

## 3. Where does what it reads go?

The offer screen says: "It is read on this Mac. What it reads isn't saved or sent." That is the only statement about storage or sending on any of the nine screens.

The macOS prompt says Cutling uses its "control this computer" permission "only to read the window in front and to paste." So, per the screens, the text goes into the fields being filled in.

The screens do not say how long anything is kept, whether pictures of a window are stored, or what the "getting ready" step downloads and from where. I cannot confirm "not saved or sent" from these pictures.

## 4. How would I turn it off?

The screens show:
- "Not now" on the offer. This declines the feature at that point.
- "Suggestions are off" with a "Settings..." link.
- "Needs Accessibility access" with an "Open System Settings" link.

The screens do not show how to remove the macOS Accessibility or control permission afterwards. They do not say where "Settings..." leads in detail, or whether turning the feature off deletes anything it stored. I would have to test those myself.

## 5. What I did not understand, word by word

- **"fill-in" and "blanks":** the app's own words for a template with fields. Not explained.
- **"Fill blanks from the app in front" and "Suggestions are off":** two names that seem to be one feature. The screens do not say whether one switch controls both.
- **"the window you were in":** I cannot tell whether this means one window or everything on screen.
- **"read pictures" and "From a picture of WhatsApp":** the screens imply it takes a picture of a window, but do not say whether that picture is kept.
- **"Getting ready to read pictures, about 2 minutes":** what is being prepared, and from where.
- **"control this computer":** the wording in the macOS prompt. The app's own screen says it uses this only to read the front window and to paste.
- **"Accessibility access":** the screen names it but does not say what it grants. From general knowledge (not from these screens), macOS Accessibility access lets an app read the contents of other windows.
- **"Fields marked as passwords are never read":** the screens do not say how the app recognises a password field.
- **"Nothing found in Notes":** it means it looked in Notes. The screen does not say what it searches.
- **"Turn On":** which switch it turns on, and whether it applies to every app.
- **"1 of 2", "Next Blank", "Paste":** form navigation. I understood these.

## 6. Would I allow it on work Macs?

No, not now.

- The app asks for Accessibility access and control of the computer. On a work Mac, those permissions can expose the contents of any open window, including mail and messages.
- Our staff handle client-confidential material in Mail and WhatsApp. The screens show content being read from both. The sample names and order numbers show the kind of data it takes.
- The only assurance, "What it reads isn't saved or sent," is one sentence on one screen. I cannot verify it from pictures. A claim about not sending data has to be checked by watching network traffic and reading the vendor's written privacy statement.
- The "getting ready, about 2 minutes" step is not explained anywhere.

What would change my answer: a written vendor statement covering the picture-reading step and where its data goes; a test on a Mac with no client data, where I watch network traffic while a fill-in reads a Mail thread; and a way to deny Accessibility access by default through device management, allowing it only per app that is approved.
