// Credit Note Template (Gutschrift) - CASOON Layout
// Based on invoice template - for refunds and corrections

#import "../common/styles.typ": get-font-preset
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": credit-note-metadata
#import "../common/footers.typ": accounting-footer
#import "../common/accounting-i18n.typ": accounting-context, accounting-head, sentence-with-date
#import "../common/totals-summary.typ": invoice-totals, discount-amount, vat-exemption-note, check-totals

/// Renders the document. `data` is described by schema/credit-note.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice (language, format
/// locale, paper size, layout); without them German, A4, DIN 5008.
#let credit-note(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#let ctx = accounting-context("credit_note", profile, company, data, locale)
#let labels = ctx.labels
#check-totals(data)
#set document(..document-metadata(company, data.metadata.at("credit_note_number", default: none), data.metadata.at("date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),

  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(font: body-font, size: 10pt, lang: ctx.choice.language)

// Logo, metadata and recipient address (DIN 5008)
#accounting-head(ctx, company, data.recipient,
  credit-note-metadata(
    credit_note_number: data.metadata.credit_note_number,
    date: data.metadata.date,
    invoice_reference: if "invoice_reference" in data.metadata { data.metadata.invoice_reference } else { none },
    labels: labels,
    format: ctx.date,
  ),
  din-address: din5008-address-block(company: company, recipient: data.recipient),
)

// Title and intro
#block[
  #set text(size: 10pt, font: body-font)

  #text(weight: "bold")[#labels.title]

  #v(3pt)

  #if "reason" in data.metadata and data.metadata.reason != none [
    #labels.reason: #data.metadata.reason
    #v(3pt)
  ]

  #if "salutation" in data and data.salutation != none [
    #data.salutation.greeting\
    #v(3pt)
    #if data.salutation.at("introduction", default: none) != none [
      #data.salutation.introduction
    ]
  ]

  #v(3pt)
]

// Items table (description fills remaining width on both A4 and US Letter)
#let item-columns = (35pt, 1fr, 45pt, 45pt, 45pt, 70pt, 70pt)
#block[
  #set text(size: 8pt)

  #grid(
    columns: item-columns,
    align: (center, left, center, center, center, right, right),
    row-gutter: 8pt,

    text(weight: "bold")[#labels.position],
    text(weight: "bold")[#labels.description],
    text(weight: "bold")[#labels.quantity],
    text(weight: "bold")[#labels.unit],
    text(weight: "bold")[#labels.vat],
    text(weight: "bold")[#labels.unit_price],
    text(weight: "bold")[#labels.total_price],
  )

  #v(5pt)
  #line(length: 100%, stroke: 0.5pt)
  #v(5pt)
]

#for item in data.items [
  #block[
    #set text(size: 8pt)

    #grid(
      columns: item-columns,
      align: (center, left, center, center, center, right, right),
      row-gutter: 5pt,

      [#item.position],
      [#item.description #if item.vat_rate.at("exemption_reason", default: none) != none [#linebreak()#item.vat_rate.exemption_reason]],
      [#item.quantity],
      [#(ctx.unit)(item.unit, quantity: item.quantity)],
      [#item.vat_rate.percentage%],
      [#(ctx.price)(item.unit_price.amount)],
      [#text(weight: "bold")[#(ctx.money)(item.total.amount)]],
    )

    #v(5pt)
  ]
]

#v(5pt)
#line(length: 100%, stroke: 0.5pt)
#v(5pt)

// Totals
#invoice-totals(
  subtotal: data.totals.subtotal,
  vat_breakdown: data.totals.vat_breakdown,
  total: data.totals.total,
  discount: discount-amount(data.totals),
  labels: labels,
  cur: ctx.cur,
)

#v(5pt)

// Closing
#block[
  #set text(size: 10pt, font: body-font)

  #let vat-note = vat-exemption-note(company)
  #if vat-note != none [
    #vat-note

    #v(8pt)
  ]

  #labels.note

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
