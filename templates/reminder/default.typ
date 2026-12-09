// Reminder Template (Zahlungserinnerung/Mahnung) - CASOON Layout
// Multi-level payment reminder system

#import "../common/styles.typ": get-font-preset
#import "../common/footers.typ": accounting-footer
#import "../common/accounting-i18n.typ": accounting-context, accounting-head, sentence-with-date
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": reminder-metadata

/// Renders the document. `data` is described by schema/reminder.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice (language, format
/// locale, paper size, layout); without them German, A4, DIN 5008.
#let reminder(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#let ctx = accounting-context("reminder", profile, company, data, locale)
#let labels = ctx.labels
#set document(..document-metadata(company, data.metadata.at("reminder_number", default: none), data.metadata.at("date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),

  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(font: body-font, size: 10pt, lang: ctx.choice.language)

// Logo and Metadata
// "1", 1 or missing: first reminder
#let reminder-level = str(data.metadata.at("reminder_level", default: "1"))

#accounting-head(ctx, company, data.recipient,
  reminder-metadata(
    reminder_number: data.metadata.reminder_number,
    reminder_date: data.metadata.date,
    reminder_level: reminder-level,
    labels: labels,
    date: ctx.date,
  ),
  din-address: din5008-address-block(company: company, recipient: data.recipient),
)

// Title
#block[
  #set text(size: 10pt, font: body-font)

  #text(weight: "bold", size: 12pt)[
    #if reminder-level == "1" [
      #labels.title_first
    ] else [
      #labels.title_level.replace("{level}", reminder-level)
    ]
  ]

  #v(8pt)

  #if "salutation" in data and data.salutation != none [
    #data.salutation\
  ] else [
    #ctx.texts.accounting.greeting
  ]

  #v(8pt)

  #if "introduction" in data and data.introduction != none [
    #data.introduction
  ] else [
    #labels.introduction
  ]

  #v(8pt)
]

// Outstanding invoices table
#block[
  #set text(size: 9pt, font: body-font)

  #table(
    columns: (80pt, 80pt, 80pt, 80pt, 80pt),
    align: (left, left, left, right, right),
    stroke: 0.5pt,
    inset: 8pt,

    [*#labels.invoice*], [*#labels.invoice_date*], [*#labels.due_date*], [*#labels.amount*], [*#labels.outstanding*],

    ..data.outstanding_invoices.map(inv => (
      [#inv.invoice_number],
      [#(ctx.date)(inv.invoice_date)],
      [#(ctx.date)(inv.due_date)],
      [#(ctx.cur)(inv.amount.amount)],
      [#(ctx.cur)(inv.outstanding.amount)],
    )).flatten()
  )
]

#v(10pt)

// Total outstanding
#align(right)[
  #set text(size: 11pt, font: body-font)
  
  #grid(
    columns: (120pt, 100pt),
    align: (right, right),
    row-gutter: 8pt,

    [#text(weight: "bold")[#labels.total_outstanding:]], 
    [#text(weight: "bold")[#(ctx.cur)(data.totals.total_outstanding.amount)]],

    ..if "reminder_fee" in data.totals and float(data.totals.reminder_fee.amount) > 0 {
      (
        [#labels.reminder_fee:],
        [#(ctx.cur)(data.totals.reminder_fee.amount)],
        [#text(weight: "bold")[#labels.total_due:]],
        [#text(weight: "bold")[#(ctx.cur)(data.totals.total_due.amount)]]
      )
    } else { () }
  )
]

#v(10pt)

// Payment instructions
#block[
  #set text(size: 10pt, font: body-font)
  #set par(justify: true)

  #if "payment_deadline" in data.metadata [
    #sentence-with-date(labels.pay_by, (ctx.date)(data.metadata.payment_deadline))

    #v(8pt)
  ]

  #if "custom_text" in data and data.custom_text != none [
    #data.custom_text

    #v(8pt)
  ]

  #labels.already_paid

  #v(12pt)

  #labels.regards

  #v(20pt)

  #if "business_owner" in company and company.business_owner != none [
    #company.business_owner
  ] else [
    #company.name
  ]
]
]
