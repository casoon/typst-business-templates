// Delivery Note Template (Lieferschein) - CASOON Layout
// Document for tracking goods delivery

#import "../common/styles.typ": get-font-preset
#import "../common/footers.typ": accounting-footer
#import "../common/accounting-i18n.typ": accounting-context, accounting-head, sentence-with-date
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block-with-delivery
#import "../common/accounting-header.typ": delivery-note-metadata

/// Renders the document. `data` is described by schema/delivery-note.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice (language, format
/// locale, paper size, layout); without them German, A4, DIN 5008.
#let delivery-note(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#let ctx = accounting-context("delivery_note", profile, company, data, locale)
#let labels = ctx.labels
#set document(..document-metadata(company, data.metadata.at("delivery_note_number", default: none), data.metadata.at("delivery_date", default: none)))
#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),

  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(font: body-font, size: 10pt, lang: ctx.choice.language)

// Logo, metadata and address (DIN 5008, with delivery address support)
#let delivery-recipient = if "delivery_address" in data and data.delivery_address != none { data.delivery_address } else { data.recipient }
#accounting-head(ctx, company, delivery-recipient,
  delivery-note-metadata(
    delivery_note_number: data.metadata.delivery_note_number,
    delivery_date: data.metadata.delivery_date,
    order_reference: if "order_reference" in data.metadata { data.metadata.order_reference } else { none },
    delivery_time: if "delivery_time" in data.metadata { data.metadata.delivery_time } else { none },
    labels: labels,
    date: ctx.date,
  ),
  din-address: din5008-address-block-with-delivery(
    company: company,
    recipient: data.recipient,
    delivery_address: if "delivery_address" in data { data.delivery_address } else { none },
  ),
)

// Title
#block[
  #set text(size: 10pt, font: body-font)

  #text(weight: "bold", size: 12pt)[#labels.title]

  #v(8pt)
]

// Items table (description fills remaining width on both A4 and US Letter)
#let item-columns = (35pt, 1fr, 60pt, 60pt, 80pt)
#block[
  #set text(size: 8pt)

  #grid(
    columns: item-columns,
    align: (center, left, center, center, left),
    row-gutter: 8pt,

    text(weight: "bold")[#labels.position],
    text(weight: "bold")[#labels.article_description],
    text(weight: "bold")[#labels.quantity],
    text(weight: "bold")[#labels.unit_header],
    text(weight: "bold")[#labels.remark],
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
      align: (center, left, center, center, left),
      row-gutter: 5pt,

      [#item.position],
      [
        #if "article_number" in item and item.article_number != none [
          #labels.article_number: #item.article_number\
        ]
        #item.description
      ],
      [#item.quantity],
      [#(ctx.unit)(item.unit, quantity: item.quantity)],
      [#if "notes" in item and item.notes != none [#item.notes]],
    )

    #v(5pt)
  ]
]

#v(5pt)
#line(length: 100%, stroke: 0.5pt)
#v(10pt)

// Signature section
#block[
  #set text(size: 9pt, font: body-font)

  #grid(
    columns: (1fr, 1fr),
    column-gutter: 20pt,
    row-gutter: 50pt,

    [
      #box(
        width: 100%,
        stroke: (top: 0.5pt),
        inset: (top: 5pt),
      )[
        #align(center)[#labels.signature_supplier]
      ]
    ],

    [
      #box(
        width: 100%,
        stroke: (top: 0.5pt),
        inset: (top: 5pt),
      )[
        #align(center)[#labels.signature_recipient]
      ]
    ],
  )
]

#v(10pt)

// Special notes
#if "special_notes" in data and data.special_notes != none [
  #block[
    #set text(size: 9pt, font: body-font)
    
    #text(weight: "bold")[#labels.notes_title:]\
    #data.special_notes
  ]
]

// Shipping info
#if "shipping_method" in data.metadata and data.metadata.shipping_method != none [
  #v(8pt)
  #block[
    #set text(size: 9pt, font: body-font)
    
    *#labels.shipping_method:* #data.metadata.shipping_method
    
    #if "tracking_number" in data.metadata and data.metadata.tracking_number != none [
      \ *#labels.tracking_number:* #data.metadata.tracking_number
    ]
  ]
]
]
