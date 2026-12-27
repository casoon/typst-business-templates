// Accounting Header Component
// Reusable header with logo and metadata box for DIN 5008 business documents

#import "formatting.typ": format_german_date
#import "styles.typ": logo-source

/// Renders a DIN 5008-compliant accounting header with logo and metadata box
///
/// Layout:
/// - Logo: Right-aligned at top (150pt width)
/// - Metadata box: Right-aligned below logo at 80pt offset (195pt width)
/// - Contact info section with "Rückfragen an:"
/// - Document-specific metadata fields
///
/// Parameters:
/// - company: Company data dictionary with name, contact (phone, email), optional logo
/// - metadata_content: Content to display in the metadata box (document-specific fields)
///
/// Example:
/// ```typst
/// #accounting-header(
///   company: company_data,
///   metadata_content: [
///     *Rechnungs-Nr.:* #invoice_number\
///     *Datum:* #date\
///   ]
/// )
/// ```
#let accounting-header(
  company: none,
  metadata_content: none,
  contact-label: "Rückfragen an:",
  logo-placeholder: [Logo hinzufügen in\ company.json],
) = {
  // Logo (right side at top)
  place(
    right + top,
    dx: 0pt,
    dy: 0pt,
    if company != none and "logo" in company and company.logo != none [
      #image(logo-source(company.logo), width: 150pt)
    ] else if logo-placeholder != none [
      #box(
        width: 150pt,
        height: 50pt,
        stroke: 1pt + luma(200),
        inset: 10pt,
        radius: 4pt,
      )[
        #align(center + horizon)[
          #text(size: 8pt, fill: luma(150))[#logo-placeholder]
        ]
      ]
    ]
  )

  // Metadata box (right side, below logo at 80pt offset)
  place(
    right + top,
    dx: 0pt,
    dy: 80pt,
    block(width: 195pt)[
      #set text(size: 8pt)
      #set par(leading: 0.5em)
      #set align(left)

      // Contact info section
      #if company != none [
        #text(weight: "bold")[#contact-label]\
        #company.name\
        #if "phone" in company.contact and company.contact.phone != none [
          #company.contact.phone\
        ]
        #if "email" in company.contact and company.contact.email != none [
          #company.contact.email
        ]
      ]

      #v(5pt)

      // Document metadata
      #set text(size: 10pt)
      #set par(leading: 0.6em)
      #metadata_content
    ]
  )
}

/// Helper function to create metadata content for invoices
///
/// Parameters:
/// - invoice_number: Invoice number (required)
/// - invoice_date: Invoice date object (required)
/// - customer_number: Optional customer number
/// - performance_period: Optional performance period string
/// - due_date: Optional due date object
///
/// Returns: Content block with formatted metadata
#let invoice-metadata(
  invoice_number: none,
  invoice_date: none,
  customer_number: none,
  performance_period: none,
  due_date: none,
) = [
  *Rechnungs-Nr.:* #invoice_number\
  #if customer_number != none [
    *Kunden-Nr.:* #customer_number\
  ]
  *Rechnungsdatum:* #format_german_date(invoice_date)\
  #if performance_period != none [
    *Leistungszeitraum:* #performance_period\
  ]
  #if due_date != none [
    *Fällig am:* #format_german_date(due_date)\
  ]
]

// The metadata helpers below take `labels` (the locale section of the document, merged with
// the invoice section) and `date` (a function that formats a date). Without them they print the
// German labels and DD.MM.YY dates, as before.

/// Helper function to create metadata content for offers
#let offer-metadata(
  offer_number: none,
  offer_date: none,
  valid_until: none,
  customer_number: none,
  project_reference: none,
  labels: (:),
  date: format_german_date,
) = [
  *#labels.at("offer_number", default: "Angebots-Nr."):* #offer_number\
  #if customer_number != none [
    *#labels.at("customer_number", default: "Kunden-Nr."):* #customer_number\
  ]
  *#labels.at("offer_date", default: "Angebotsdatum"):* #date(offer_date)\
  #if valid_until != none [
    *#labels.at("valid_until", default: "Gültig bis"):* #date(valid_until)\
  ]
  #if project_reference != none [
    *#labels.at("project", default: "Projekt"):* #project_reference\
  ]
]

/// Helper function to create metadata content for credit notes
#let credit-note-metadata(
  credit_note_number: none,
  date: none,
  invoice_reference: none,
  labels: (:),
  format: format_german_date,
) = [
  *#labels.at("credit_note_number", default: "Gutschrift-Nr."):* #credit_note_number\
  #if invoice_reference != none [
    *#labels.at("invoice_reference", default: "Bezug Rechnung"):* #invoice_reference\
  ]
  *#labels.at("date", default: "Datum"):* #format(date)\
]

/// Helper function to create metadata content for delivery notes
#let delivery-note-metadata(
  delivery_note_number: none,
  delivery_date: none,
  order_reference: none,
  delivery_time: none,
  labels: (:),
  date: format_german_date,
) = [
  *#labels.at("delivery_note_number", default: "Lieferschein-Nr."):* #delivery_note_number\
  #if order_reference != none [
    *#labels.at("order_reference", default: "Bestell-Nr."):* #order_reference\
  ]
  *#labels.at("delivery_date", default: "Lieferdatum"):* #date(delivery_date)\
  #if delivery_time != none [
    *#labels.at("delivery_time", default: "Lieferzeit"):* #delivery_time\
  ]
]

/// Helper function to create metadata content for order confirmations
#let order-confirmation-metadata(
  confirmation_number: none,
  confirmation_date: none,
  order_number: none,
  expected_delivery: none,
  labels: (:),
  date: format_german_date,
) = [
  *#labels.at("confirmation_number", default: "Bestätigungs-Nr."):* #confirmation_number\
  #if order_number != none [
    *#labels.at("order_number", default: "Bestellnummer"):* #order_number\
  ]
  *#labels.at("date", default: "Datum"):* #date(confirmation_date)\
  #if expected_delivery != none [
    *#labels.at("expected_delivery", default: "Voraussichtl. Lieferung"):* #date(expected_delivery)\
  ]
]

/// Helper function to create metadata content for quotation requests
#let quotation-request-metadata(
  request_number: none,
  request_date: none,
  response_deadline: none,
  labels: (:),
  date: format_german_date,
) = [
  *#labels.at("request_number", default: "Anfrage-Nr."):* #request_number\
  *#labels.at("date", default: "Datum"):* #date(request_date)\
  #if response_deadline != none [
    *#labels.at("response_deadline", default: "Antwort erbeten bis"):* #date(response_deadline)\
  ]
]

/// Helper function to create metadata content for reminders
/// `reminder_level` is the number or a ready-made label.
#let reminder-metadata(
  reminder_number: none,
  reminder_date: none,
  reminder_level: none,
  labels: (:),
  date: format_german_date,
) = [
  *#labels.at("reminder_number", default: "Mahnungs-Nr."):* #reminder_number\
  #if reminder_level != none [
    *#labels.at("reminder_level", default: "Mahnstufe"):* #reminder_level\
  ]
  *#labels.at("date", default: "Datum"):* #date(reminder_date)\
]

/// Helper function to create metadata content for time sheets
///
/// Parameters:
/// - timesheet_number: Time sheet number (required)
/// - period_start: Period start date object (required)
/// - period_end: Period end date object (required)
/// - employee: Optional employee name
///
/// Returns: Content block with formatted metadata
#let timesheet-metadata(
  timesheet_number: none,
  period_start: none,
  period_end: none,
  employee: none,
  labels: (:),
  date: format_german_date,
) = [
  *#labels.at("timesheet_number", default: "Stundenzettel-Nr."):* #timesheet_number\
  #if employee != none [
    *#labels.at("employee", default: "Mitarbeiter"):* #employee\
  ]
  *#labels.at("period", default: "Zeitraum"):* #date(period_start) - #date(period_end)\
]
