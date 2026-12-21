// Invoice Template (Rechnung) - CASOON Layout
// Based on casoon-documents simple.typ template

#import "../common/styles.typ": load-locale, logo-source, get-font-preset
#import "../common/invoice-profile.typ": invoice-presentation, invoice-money, invoice-price, invoice-date, invoice-party, invoice-reference, invoice-sums, invoice-unit, invoice-dollar
#import "../common/footers.typ": accounting-footer
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": accounting-header
#import "../common/epc-qr.typ": epc-block
#import "../common/swiss-qr.typ": swiss-data, swiss-block
#import "../common/totals-summary.typ": vat-exemption-note, check-totals

/// Renders the document. `data` is described by schema/invoice.schema.json,
/// `company` that of company.json.
#let invoice(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#check-totals(data)
#let choice = invoice-presentation(profile, company, data)
#let texts = load-locale(locale, company, language: choice.language)
#let labels = texts.invoice
#let sales-tax = data.at("tax_model", default: "vat") == "sales-tax"
#if sales-tax { labels.vat = labels.sales_tax }
#if choice.at("tax_label", default: none) != none { labels.vat = choice.tax_label }
#let money = invoice-money.with(format-locale: choice.format_locale, currency: choice.currency, currency-display: choice.currency_display)
#let price = invoice-price.with(format-locale: choice.format_locale, currency: choice.currency, currency-display: choice.currency_display)
#let date = invoice-date.with(format-locale: choice.format_locale)
#set document(..document-metadata(company, data.metadata.at("invoice_number", default: none), data.metadata.at("invoice_date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#let page-margin = (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt)
#let swiss = swiss-data(data, company, choice.currency, if choice.language in ("de", "fr", "it", "en") { choice.language } else { "en" })
#assert(swiss == none or choice.paper == "a4", message: "payment.swiss_qr: the QR-bill (210 x 105 mm) needs profile.paper a4")
#let page-footer = if show-footer { accounting-footer(company: company, locale: texts, tax-model: data.at("tax_model", default: "vat"), format-locale: choice.format_locale) }

#set page(
  paper: choice.paper,
  margin: page-margin,

  header: context {
    if counter(page).get().first() > 1 [
      #set text(size: 8pt)
      #grid(columns: (1fr, auto), [#data.metadata.invoice_number], [#texts.common.page #counter(page).display("1 / 1", both: true)])
    ]
  },
  // With a QR-bill the last page shows the footer above the payment part instead (swiss-block).
  footer: if swiss == none { page-footer } else { context if counter(page).get().first() < counter(page).final().first() { page-footer } }
)

#set text(
  font: body-font,
  size: 10pt,
  lang: choice.language
)

// ============================================================================
// HEADER SECTION
// ============================================================================

#if choice.layout == "din" {
  accounting-header(company: company, contact-label: labels.contact, logo-placeholder: none,
    metadata_content: invoice-reference(data, labels, date, due-date: false))
  din5008-address-block(company: company, recipient: data.recipient, address-width: 250pt)
} else [
  #if company.at("logo", default: none) != none [
    #image(logo-source(company.logo), width: 100pt, height: 40pt, fit: "contain")
    #v(8pt)
  ]
  #grid(columns: (1fr, 1fr), column-gutter: 20pt,
    [#invoice-party(company, format-locale: choice.format_locale)],
    [#invoice-reference(data, labels, date)],
  )
  #v(16pt)
  #invoice-party(data.recipient, format-locale: choice.format_locale)
  #v(16pt)
]

// ============================================================================
// SALUTATION SECTION
// ============================================================================

#block[
  #set text(size: 10pt, font: body-font)

  #text(weight: "bold")[#labels.title]

  #v(3pt)

  // Reverse charge and intra-Community supply invoices name the recipient's VAT ID (§ 14a UStG, Art. 226 Directive 2006/112/EC).
  #let reverse-charge = data.totals.at("vat_breakdown", default: ()).any(group => type(group.rate) == dictionary and (group.rate.at("code", default: "") == "ReverseCharge" or group.rate.at("category", default: "") in ("AE", "K")))
  #if reverse-charge and data.recipient.at("vat_id", default: none) != none [
    #labels.vat_id: #data.recipient.vat_id
    #v(3pt)
  ]

  #if "project_reference" in data.metadata and data.metadata.project_reference != none [
    #texts.common.project: #data.metadata.project_reference
    #v(3pt)
  ]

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
// ITEMS TABLE SECTION (7-column layout)
// ============================================================================

// Fixed column widths of the CASOON layout (480pt of the 500pt text width)
#let item-columns = (35pt, 170pt, 45pt, 45pt, 45pt, 70pt, 70pt)

// Table header
#block[
  #set text(size: 8pt, font: body-font)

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

// Table rows
#for item in data.items [
  #block[
    #set text(size: 8pt, font: body-font)

    #grid(
      columns: item-columns,
      align: (center, left, center, center, center, right, right),
      row-gutter: 5pt,

      [#item.position],
      [#item.description #if not sales-tax and item.vat_rate.at("exemption_reason", default: none) != none [#linebreak()#item.vat_rate.exemption_reason]],
      [#item.quantity],
      invoice-unit(item, labels),
      [#if sales-tax [#item.tax_rate%] else [#item.vat_rate.percentage%]],
      [#price(item.unit_price.amount)],
      [#text(weight: "bold")[#money(item.total.amount)]],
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
#invoice-sums(data, labels, money, if invoice-dollar(choice.currency, choice.format_locale, choice.currency_display) { "" } else { choice.currency })

#v(16pt)

// ============================================================================
// CLOSING SECTION
// ============================================================================

#block[
  #set text(size: 10pt, font: body-font)
  #set par(leading: 0.65em)

  #let vat-note = if choice.at("profile_id", default: "") == "configured-invoice" { none } else { vat-exemption-note(company) }
  #if vat-note != none [
    #vat-note

    #v(8pt)
  ]

  #for note in data.at("notes", default: ()) [#block(above: 4pt, below: 4pt)[#note]]

  #if data.payment.at("due_date", default: none) != none [
    #labels.payable_by #date(data.payment.due_date).
  ] else if data.payment.at("payment_terms", default: none) != none [
    #data.payment.payment_terms
  ]

  #for field in data.at("profile_fields", default: ()) [
    #block(above: 4pt, below: 4pt)[*#field.label:* #field.value]
  ]

  #epc-block(data, company, labels.pay_by_qr)

  #v(8pt)

  #if not sales-tax [
    #labels.retention_of_title

    #v(12pt)
  ]

  #labels.regards

  #v(20pt)

  #if "business_owner" in company and company.business_owner != none [
    #company.business_owner
  ] else [
    #company.name
  ]
]

#swiss-block(swiss, texts.invoice.swiss_qr_alt, footer: page-footer, margin: page-margin)
]
