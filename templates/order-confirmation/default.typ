// Order Confirmation Template (Auftragsbestätigung) - CASOON Layout
// Confirmation of received orders

#import "../common/styles.typ": get-font-preset
#import "../common/footers.typ": accounting-footer
#import "../common/accounting-i18n.typ": accounting-context, accounting-head, sentence-with-date
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": order-confirmation-metadata
#import "../common/totals-summary.typ": invoice-totals, check-totals

/// Renders the document. `data` is described by schema/order-confirmation.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice (language, format
/// locale, paper size, layout); without them German, A4, DIN 5008.
#let order-confirmation(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#let ctx = accounting-context("order_confirmation", profile, company, data, locale)
#let labels = ctx.labels
#check-totals(data)
#set document(..document-metadata(company, data.metadata.at("confirmation_number", default: none), data.metadata.at("confirmation_date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),

  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(font: body-font, size: 10pt, lang: ctx.choice.language)

// Logo, metadata and recipient address (DIN 5008)
#accounting-head(ctx, company, data.recipient,
  order-confirmation-metadata(
    confirmation_number: data.metadata.confirmation_number,
    confirmation_date: data.metadata.confirmation_date,
    order_number: data.metadata.at("order_number", default: none),
    expected_delivery: data.metadata.at("expected_delivery", default: none),
    labels: labels,
    date: ctx.date,
  ),
  din-address: din5008-address-block(company: company, recipient: data.recipient),
)

// Title and intro
#block[
  #set text(size: 10pt, font: body-font)

  #text(weight: "bold", size: 12pt)[#labels.title]

  #v(8pt)

  #if "salutation" in data and data.salutation != none [
    #data.salutation.greeting\
    #v(3pt)
    #if "introduction" in data.salutation [
      #data.salutation.introduction
    ]
  ] else [
    #ctx.texts.accounting.greeting\
    #v(3pt)
    #labels.introduction
  ]

  #v(8pt)
]

// Items table
#block[
  #set text(size: 8pt, font: body-font)

  #grid(
    columns: (35pt, 1fr, 50pt, 50pt, 80pt, 90pt),
    align: (center, left, center, center, right, right),
    row-gutter: 8pt,

    text(weight: "bold")[#labels.position],
    text(weight: "bold")[#labels.article_description],
    text(weight: "bold")[#labels.quantity],
    text(weight: "bold")[#labels.unit],
    text(weight: "bold")[#labels.unit_price],
    text(weight: "bold")[#labels.total_price],
  )

  #v(5pt)
  #line(length: 100%, stroke: 0.5pt)
  #v(5pt)
]

#for item in data.items [
  #block[
    #set text(size: 8pt, font: body-font)

    #grid(
      columns: (35pt, 1fr, 50pt, 50pt, 80pt, 90pt),
      align: (center, left, center, center, right, right),
      row-gutter: 5pt,

      [#item.position],
      [
        #if "article_number" in item and item.article_number != none [
          #text(weight: "bold")[#labels.article_number: #item.article_number]\
        ]
        #if "title" in item and item.title != none [
          #text(weight: "bold")[#item.title]\
        ]
        #item.description
      ],
      [#item.quantity],
      [#(ctx.unit)(item.unit, quantity: item.quantity)],
      [#(ctx.cur)(item.unit_price.amount)],
      [#text(weight: "bold")[#(ctx.cur)(item.total.amount)]],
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
  labels: labels,
  cur: ctx.cur,
)

#v(10pt)

// Terms and closing
#let terms = { let t = data.at("terms", default: none); if t == none { (:) } else { t } }

#block[
  #set text(size: 10pt, font: body-font)
  #set par(justify: true)

  #if "payment_terms" in terms and terms.payment_terms != none [
    *#labels.payment_terms:* #terms.payment_terms

    #v(8pt)
  ]

  #if "delivery_terms" in terms and terms.delivery_terms != none [
    *#labels.delivery_terms:* #terms.delivery_terms

    #v(8pt)
  ]

  #if "custom_text" in data and data.custom_text != none [
    #data.custom_text

    #v(8pt)
  ]

  #labels.regards

  #v(20pt)

  #if "business_owner" in company and company.business_owner != none [
    #company.business_owner
  ] else [
    #company.name
  ]
]
]
