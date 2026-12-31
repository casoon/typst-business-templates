// Protocol Template (Protokoll/Meeting Notes) - Document Layout
// Based on concept/documentation structure

#import "../common/styles.typ": *
#import "../common/formatting.typ": prose-metadata
#import "../common/footers.typ": minimal-footer
#import "../common/title-page.typ": document-title-page

// Document function
#let protocol(
  title: none,
  document_number: none,
  meeting_date: none,
  meeting_time: none,
  location: none,
  participants: (),
  absent: (),
  moderator: none,
  note_taker: none,
  created_at: none,
  show_toc: false,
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
  let labels = locale.protocol
  
  let accent-color = get-accent-color(company)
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
          [#if meeting_date != none [#meeting_date]]
        )
        #v(5pt)
        #line(length: 100%, stroke: border-thin)
      ]
    ],

    footer: if show-footer { minimal-footer(
      company: company,
      locale: locale,
      document_number: document_number,
    ) } else { none }
  )

  set text(font: fonts.body, size: size-medium, lang: get-language(company))
  set par(justify: true, leading: 0.65em)
  set heading(numbering: "1.")

  show heading.where(level: 1): it => {
    v(18pt)
    text(size: size-xlarge, weight: "bold", fill: accent-color)[#it]
    v(8pt)
  }

  show heading.where(level: 2): it => {
    v(12pt)
    text(size: size-large, weight: "bold")[#it]
    v(6pt)
  }

  // ============================================================================
  // TITLE PAGE
  // ============================================================================

  // Build metadata dictionary for the title page
  let title-metadata = (:)
  if meeting_date != none {
    title-metadata.insert(locale.common.date, meeting_date)
  }
  if meeting_time != none {
    title-metadata.insert(labels.time, meeting_time)
  }
  if location != none {
    title-metadata.insert(labels.location, location)
  }
  if moderator != none {
    title-metadata.insert(labels.moderator, moderator)
  }
  if note_taker != none {
    title-metadata.insert(labels.note_taker, note_taker)
  }

  // Build custom content for participants and absent lists
  let participants-content = {
    if participants.len() > 0 [
      #v(12pt)
      #block(
        inset: (left: 1em),
      )[
        #text(weight: "bold", size: size-normal)[#labels.participants:]
        #v(0.4em)
        #for participant in participants [
          - #participant
        ]
      ]
      #v(8pt)
    ]

    if absent.len() > 0 [
      #block(
        inset: (left: 1em),
      )[
        #text(weight: "bold", size: size-normal)[#labels.absent:]
        #v(0.4em)
        #for person in absent [
          - #person
        ]
      ]
      #v(8pt)
    ]
  }

  if show-title-page {
    page(
      margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 50pt),
      header: none,
      footer: none,
    )[
      #document-title-page(
        company: company,
        logo: logo,
        title: title,
        document-type: labels.document_type,
        document-number: document_number,
        accent-color: accent-color,
        metadata: title-metadata,
        tags: (),
        custom-content: participants-content,
      )
    ]

    pagebreak()
  }

  // ============================================================================
  // TABLE OF CONTENTS (optional)
  // ============================================================================

  if show_toc {
    [
      #outline(
        title: [
          #set text(size: size-large, weight: "bold")
          #labels.agenda
        ],
        indent: 1em,
        depth: 2,
      )

      #v(15pt)
      #line(length: 100%, stroke: border-thin)
      #v(15pt)
    ]
  }

  // ============================================================================
  // MAIN CONTENT
  // ============================================================================

  body

  // ============================================================================
  // ACTION ITEMS FOOTER (if present in body via custom markup)
  // ============================================================================

  v(20pt)
  line(length: 100%, stroke: border-normal)
  v(10pt)

  text(size: size-small, fill: color-text-light)[
    #labels.created_on #if created_at != none [#created_at]
  ]
}
