// Quotation Request Template (Angebotsanfrage) - Accounting Layout
// Request for quotations from suppliers/vendors

#import "../common/styles.typ": get-font-preset
#import "../common/footers.typ": accounting-footer
#import "../common/accounting-i18n.typ": accounting-context, accounting-head, sentence-with-date
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": quotation-request-metadata

/// Renders the document. `data` is described by schema/quotation-request.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice (language, format
/// locale, paper size, layout); without them German, A4, DIN 5008.
#let quotation-request(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#let ctx = accounting-context("quotation_request", profile, company, data, locale)
#let labels = ctx.labels
#set document(..document-metadata(company, data.metadata.at("request_number", default: none), data.metadata.at("date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),
  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(font: body-font, size: 10pt, lang: ctx.choice.language)

// Header with logo, metadata and supplier address (DIN 5008)
#let supplier = if "supplier" in data { data.supplier } else { none }
#accounting-head(ctx, company, supplier, {
    quotation-request-metadata(
      request_number: data.metadata.request_number,
      request_date: data.metadata.date,
      response_deadline: if "response_deadline" in data.metadata { data.metadata.response_deadline } else { none },
      labels: labels,
      date: ctx.date,
    )

    // Add project reference if present
    if "project_reference" in data.metadata and data.metadata.project_reference != none [
      *#labels.project:* #data.metadata.project_reference\
    ]
  },
  din-address: din5008-address-block(company: company, recipient: supplier),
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
    columns: (35pt, 1fr, 60pt, 60pt, 100pt),
    align: (center, left, center, center, left),
    row-gutter: 8pt,

    text(weight: "bold")[#labels.position],
    text(weight: "bold")[#labels.description_header],
    text(weight: "bold")[#labels.quantity],
    text(weight: "bold")[#labels.unit_header],
    text(weight: "bold")[#labels.specification],
  )

  #v(5pt)
  #line(length: 100%, stroke: 0.5pt)
  #v(5pt)
]

#for item in data.items [
  #block[
    #set text(size: 8pt, font: body-font)

    #grid(
      columns: (35pt, 1fr, 60pt, 60pt, 100pt),
      align: (center, left, center, center, left),
      row-gutter: 5pt,

      [#item.position],
      [
        #text(weight: "bold")[#item.title]\
        #if "description" in item and item.description != none [
          #item.description
        ]
      ],
      [#item.quantity],
      [#(ctx.unit)(item.unit, quantity: item.quantity)],
      [#if "specification" in item and item.specification != none [#item.specification]],
    )

    // Sub-items or detailed requirements
    #if "requirements" in item and item.requirements.len() > 0 [
      #v(2pt)
      #pad(left: 35pt)[
        #block[
          #set text(size: 7pt, font: body-font)
          #set par(leading: 0.5em)
          #text(weight: "bold")[#labels.requirements:]\
          #for req in item.requirements [
            - #req
          ]
        ]
      ]
    ]

    #v(5pt)
  ]
]

#v(5pt)
#line(length: 100%, stroke: 0.5pt)
#v(10pt)

// Requirements and conditions
#block[
  #set text(size: 10pt, font: body-font)
  #set par(justify: true)

  #if "delivery_terms" in data.terms and data.terms.delivery_terms != none [
    *#labels.delivery_terms:* #data.terms.delivery_terms

    #v(8pt)
  ]

  #if "delivery_deadline" in data.terms and data.terms.delivery_deadline != none [
    *#labels.delivery_deadline:* #(ctx.date)(data.terms.delivery_deadline)

    #v(8pt)
  ]

  #if "payment_terms" in data.terms and data.terms.payment_terms != none [
    *#labels.payment_terms:* #data.terms.payment_terms

    #v(8pt)
  ]

  #if "quality_requirements" in data.terms and data.terms.quality_requirements != none [
    *#labels.quality_requirements:* #data.terms.quality_requirements

    #v(8pt)
  ]

  #if "additional_notes" in data and data.additional_notes != none [
    *#labels.further_notes:*\
    #data.additional_notes

    #v(8pt)
  ]
]

#v(8pt)

// Response requirements
#block[
  #set text(size: 10pt, font: body-font)
  
  #text(weight: "bold")[#labels.should_contain:]
  
  #v(5pt)
  
  #if "response_requirements" in data and data.response_requirements.len() > 0 [
    #for req in data.response_requirements [
      - #req
    ]
  ] else [
    #for key in ("requirement_1", "requirement_2", "requirement_3", "requirement_4", "requirement_5") [
      - #labels.at(key)
    ]
  ]

  #v(8pt)

  #if "response_deadline" in data.metadata and data.metadata.response_deadline != none [
    #sentence-with-date(labels.respond_by, (ctx.date)(data.metadata.response_deadline))
  ]
]

#v(12pt)

// Closing
#block[
  #set text(size: 10pt, font: body-font)

  #if "custom_closing" in data and data.custom_closing != none [
    #data.custom_closing
  ] else [
    #labels.closing
  ]

  #v(8pt)

  #labels.regards

  #v(20pt)

  #if "business_owner" in company and company.business_owner != none [
    #company.business_owner
  ] else [
    #company.name
  ]
]

// Attachments
#if "attachments" in data and data.attachments.len() > 0 [
  #v(15pt)
  #text(weight: "bold")[#labels.attachments:]
  #v(3pt)
  #for attachment in data.attachments [
    - #attachment
  ]
]
]
