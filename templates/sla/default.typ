// SLA Template (Service Level Agreement) - Document Layout
// Service level agreements and support contracts
// Based on contract structure with metrics focus

#import "../common/styles.typ": *
#import "../common/formatting.typ": prose-metadata
#import "../common/footers.typ": document-footer
#import "../common/title-page.typ": parties-title-page

// Document function
#let sla(
  title: none,
  document_number: none,
  service_provider: none,
  customer: none,
  effective_date: none,
  termination_date: none,
  review_period: none,
  version: "1.0",
  status: auto,
  created_at: none,
  show_toc: true,
  company: none,
  locale: none,
  logo: none,
  show-title-page: true,
  show-footer: true,
  body
) = {
  let company = if company != none { company } else { (:) }
  set document(..prose-metadata(company, title, document_number, created_at))
  let locale = load-locale(locale, company)
  let labels = locale.sla
  let l-customer = labels.at("customer", default: locale.common.client)
  let status = if status == auto { labels.status_active } else { status }
  
  let accent-color = get-accent-color(company)
  let primary-color = get-primary-color(company)
  let fonts = get-font-preset(company)

  set page(
    paper: "a4",
    margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),

    header: context [
      #if counter(page).get().first() > 1 [
        #set text(size: size-small)
        #grid(
          columns: (1fr, auto, 1fr),
          align: (left, center, right),
          [#document_number],
          [#title],
          [#locale.common.version #version]
        )
        #v(5pt)
        #line(length: 100%, stroke: border-thin)
      ]
    ],

    footer: if show-footer { document-footer(
      company: company,
      locale: locale,
      document_number: document_number,
      status: status,
      version: version,
      last_updated: effective_date,
      last-updated-label: labels.effective_date,
    ) } else { none }
  )

  set text(font: fonts.body, size: size-medium, lang: get-language(company))
  set par(justify: true, leading: 0.65em)
  set heading(numbering: "1.1")

  show heading.where(level: 1): it => {
    v(20pt)
    text(size: size-xxlarge, weight: "bold", fill: accent-color)[#it]
    v(10pt)
  }

  show heading.where(level: 2): it => {
    v(15pt)
    text(size: size-xlarge, weight: "bold")[#it]
    v(8pt)
  }

  show heading.where(level: 3): it => {
    v(10pt)
    text(size: size-large, weight: "bold")[#it]
    v(5pt)
  }

  // Tables for SLA metrics
  set table(
    stroke: border-thin + color-border,
    fill: (x, y) => if y == 0 { color-background }
  )

  // ============================================================================
  // TITLE PAGE
  // ============================================================================

  // Extract party names and addresses (a party is a dictionary or a plain name string)
  let party-name(party) = if type(party) == dictionary {
    if "company" in party and party.company != none { party.company } else { party.at("name", default: none) }
  } else {
    party
  }
  let party-address(party) = if type(party) == dictionary { party.at("address", default: none) } else { none }

  let party1-name = party-name(service_provider)
  let party1-address = party-address(service_provider)
  let party2-name = party-name(customer)
  let party2-address = party-address(customer)

  // Build metadata dictionary
  let metadata = (:)
  metadata.insert(locale.common.version, version)
  metadata.insert(locale.common.status, text(fill: accent-color, weight: "bold")[#upper(status)])
  if effective_date != none {
    metadata.insert(labels.effective_date, effective_date)
  }
  if termination_date != none {
    metadata.insert(labels.termination_date, termination_date)
  }
  if review_period != none {
    metadata.insert(labels.review_period, review_period)
  }
  if created_at != none {
    metadata.insert(locale.common.created, created_at)
  }

  if show-title-page {
    page(
      margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 50pt),
      header: none,
      footer: none,
    )[
      #parties-title-page(
        company: company,
        logo: logo,
        title: title,
        document-type: labels.document_type,
        document-number: document_number,
        accent-color: accent-color,
        party1-label: labels.service_provider,
        party1-name: party1-name,
        party1-address: party1-address,
        party2-label: l-customer,
        party2-name: party2-name,
        party2-address: party2-address,
        metadata: metadata,
      )
    ]

    pagebreak()
  }

  // ============================================================================
  // TABLE OF CONTENTS
  // ============================================================================

  if show_toc {
    [
      #outline(
        title: [
          #set text(size: size-xxlarge, weight: "bold")
          #locale.common.table_of_contents
        ],
        indent: 1em,
        depth: 3,
      )

      #pagebreak()
    ]
  }

  // ============================================================================
  // MAIN CONTENT
  // ============================================================================

  body

  // ============================================================================
  // SIGNATURE PAGE
  // ============================================================================

  pagebreak()

  v(1fr)

  text(size: size-large, weight: "bold")[#locale.common.signatures]

  v(30pt)

  grid(
    columns: (1fr, 1fr),
    column-gutter: 30pt,
    row-gutter: 80pt,

    box(
      width: 100%,
      stroke: (top: 0.5pt),
      inset: (top: 8pt),
    )[
      #align(left)[
        #labels.service_provider\
        #v(0.3em)
        #text(size: size-small)[#locale.common.signature_line]
      ]
    ],

    box(
      width: 100%,
      stroke: (top: 0.5pt),
      inset: (top: 8pt),
    )[
      #align(left)[
        #l-customer\
        #v(0.3em)
        #text(size: size-small)[#locale.common.signature_line]
      ]
    ],
  )

  v(1fr)
}
