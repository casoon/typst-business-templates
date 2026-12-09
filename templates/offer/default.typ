// Offer Template (Angebot) - CASOON Layout
// Based on invoice template layout

#import "../common/styles.typ": get-font-preset
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": offer-metadata
#import "../common/accounting-i18n.typ": accounting-context, accounting-head
#import "../common/footers.typ": accounting-footer
#import "../common/totals-summary.typ": invoice-totals, check-totals

/// Renders the document. `data` is described by schema/offer.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice: language, format
/// locale, paper size and layout; without them German, A4, DIN 5008.
#let offer(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#check-totals(data)
#let ctx = accounting-context("offer", profile, company, data, locale)
#let labels = ctx.labels
#set document(..document-metadata(company, data.metadata.at("offer_number", default: none), data.metadata.at("offer_date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),
  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(
  font: body-font,
  size: 10pt,
  lang: ctx.choice.language
)

// ============================================================================
// HEADER SECTION
// ============================================================================

#accounting-head(ctx, company, data.recipient,
  offer-metadata(
    offer_number: data.metadata.offer_number,
    offer_date: data.metadata.offer_date,
    valid_until: if "valid_until" in data.metadata { data.metadata.valid_until } else { none },
    customer_number: if "customer_number" in data.metadata { data.metadata.customer_number } else { none },
    project_reference: data.metadata.at("project_reference", default: none),
    labels: labels,
    date: ctx.date,
  ),
  din-address: din5008-address-block(company: company, recipient: data.recipient, company-first: true),
)

// ============================================================================
// SALUTATION SECTION
// ============================================================================

#block[
  #set text(size: 10pt, font: body-font)

  #text(weight: "bold")[#labels.title]

  #v(3pt)

  #if "salutation" in data and data.salutation != none [
    #data.salutation.greeting\
    #v(3pt)
    #if "introduction" in data.salutation and data.salutation.introduction != none [
      #data.salutation.introduction
    ]
  ]

  #v(3pt)
]

// ============================================================================
// ITEMS TABLE SECTION
// ============================================================================

// Table header
#block[
  #set text(size: 8pt, font: body-font)

  #grid(
    columns: (35pt, 1fr, 45pt, 45pt, 80pt, 90pt),
    align: (center, left, center, center, right, right),
    row-gutter: 8pt,

    text(weight: "bold")[#labels.position],
    text(weight: "bold")[#labels.description],
    text(weight: "bold")[#labels.quantity],
    text(weight: "bold")[#labels.unit],
    text(weight: "bold")[#labels.unit_price],
    text(weight: "bold")[#labels.total_price],
  )

  #v(5pt)
  #line(length: 100%, stroke: 0.5pt)
  #v(5pt)
]

// Table rows
#for item in data.items [
  #block[
    #set text(size: 8pt, font: body-font)

    #grid(
      columns: (35pt, 1fr, 45pt, 45pt, 80pt, 90pt),
      align: (center, left, center, center, right, right),
      row-gutter: 5pt,

      [#item.position],
      [
        #text(weight: "bold")[#item.title]\
        #item.description
      ],
      [#item.quantity],
      [#(ctx.unit)(item.unit, quantity: item.quantity)],
      [#(ctx.cur)(item.unit_price.amount)],
      [#text(weight: "bold")[#(ctx.cur)(item.total.amount)]],
    )

    // Sub-items as continuous text spanning all columns, aligned with description
    #if "sub_items" in item and item.sub_items.len() > 0 [
      #v(2pt)
      #pad(left: 35pt)[
        #block[
          #set text(size: 7pt, font: body-font)
          #set par(leading: 0.5em)
          #for (i, sub_item) in item.sub_items.enumerate() [
            #let cleaned = if sub_item.starts-with("- ") {
              sub_item.slice(2)
            } else {
              sub_item
            }
            #if i > 0 [ • ]
            #cleaned
          ]
        ]
      ]
    ]

    #v(5pt)
  ]
]

#v(5pt)

// Table footer line
#line(length: 100%, stroke: 0.5pt)

#v(5pt)

// Totals section (right-aligned)
#invoice-totals(
  subtotal: data.totals.subtotal,
  vat_breakdown: if "vat_breakdown" in data.totals { data.totals.vat_breakdown } else { () },
  total: data.totals.total,
  net: true,
  labels: labels,
  cur: ctx.cur,
)

#v(5pt)

// ============================================================================
// CLOSING SECTION
// ============================================================================

#block[
  #set text(size: 10pt, font: body-font)
  #set par(leading: 0.65em)

  #data.terms.validity

  #v(8pt)

  #if "payment_terms" in data.terms and data.terms.payment_terms != none [
    *#labels.payment_terms:* #data.terms.payment_terms

    #v(8pt)
  ]

  #if "delivery_terms" in data.terms and data.terms.delivery_terms != none [
    *#labels.delivery_terms:* #data.terms.delivery_terms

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

// ============================================================================
// AGB - NEW PAGE
// ============================================================================

#if "additional_terms" in data.terms and data.terms.additional_terms != none [
  #pagebreak()

  #set text(size: 10pt, font: body-font)

  #v(20pt)

  #text(size: 14pt, weight: "bold")[#labels.terms_title]

  #v(15pt)

  #set text(size: 9pt)
  #set par(leading: 0.8em, justify: true)

  #for (i, term) in data.terms.additional_terms.enumerate() [
    #grid(
      columns: (20pt, 1fr),
      column-gutter: 8pt,
      align: (left, left),
      [#(i + 1).], [#term]
    )
    #v(8pt)
  ]
]
]
