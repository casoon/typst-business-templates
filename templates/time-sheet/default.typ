// Time Sheet Template (Stundenzettel) - Accounting Layout
// For tracking work hours and billable time

#import "../common/styles.typ": get-font-preset
#import "../common/footers.typ": accounting-footer
#import "../common/formatting.typ": document-metadata
#import "../common/din5008-address.typ": din5008-address-block
#import "../common/accounting-header.typ": timesheet-metadata
#import "../common/accounting-i18n.typ": accounting-context, accounting-head
#import "../common/invoice-profile.typ": invoice-money

/// Renders the document. `data` is described by schema/time-sheet.schema.json,
/// `company` that of company.json. `profile` and `locale` as for the invoice (language, format
/// locale, paper size, layout); without them German, A4, DIN 5008.
#let time-sheet(data: none, company: none, profile: none, locale: none) = [
#let body-font = get-font-preset(company).body
#let ctx = accounting-context("time_sheet", profile, company, data, locale)
#let labels = ctx.labels
#set document(..document-metadata(company, data.metadata.at("timesheet_number", default: none), none))
// Hours like an amount without a currency sign: rounded to two decimals, separators of the format locale
#let format_hours(hours) = invoice-money(hours, format-locale: ctx.choice.format_locale)

#let show-footer = if "metadata" in data and "show_footer" in data.metadata { data.metadata.show_footer } else { true }

#set page(
  paper: ctx.choice.paper,
  margin: (left: 50pt, right: 45pt, top: 50pt, bottom: 80pt),

  footer: if show-footer { accounting-footer(company: company, locale: ctx.texts, format-locale: ctx.choice.format_locale) }
)

#set text(font: body-font, size: 10pt, lang: ctx.choice.language)

// Header with logo, metadata and recipient address (DIN 5008 or international)
#accounting-head(
  ctx,
  company,
  if "client" in data { data.client } else { none },
  timesheet-metadata(
    timesheet_number: data.metadata.timesheet_number,
    period_start: data.metadata.period_start,
    period_end: data.metadata.period_end,
    employee: if "employee" in data.metadata { data.metadata.employee } else { none },
    labels: labels,
    date: ctx.date,
  ),
  din-address: din5008-address-block(
    company: company,
    recipient: if "client" in data { data.client } else { none },
  ),
)

// Title
#block[
  #set text(size: 10pt)

  #text(weight: "bold", size: 12pt)[#labels.title]

  #v(5pt)

  #if "project_name" in data.metadata and data.metadata.project_name != none [
    #ctx.texts.common.project: #data.metadata.project_name
    #v(3pt)
  ]
]

// Time entries table
#block[
  #set text(size: 8pt)

  #table(
    columns: (60pt, 1fr, 50pt, 50pt, 55pt),
    align: (left, left, center, center, center),
    stroke: 0.5pt,
    inset: 6pt,

    [*#labels.date*], [*#labels.description*], [*#labels.time_start*], [*#labels.time_end*], [*#labels.hours*],

    ..data.entries.map(entry => (
      [#(ctx.date)(entry.date)],
      [#entry.description],
      [#if "time_start" in entry [#entry.time_start] else [—]],
      [#if "time_end" in entry [#entry.time_end] else [—]],
      [#text(weight: "bold")[#format_hours(entry.hours)]],
    )).flatten()
  )
]

#v(10pt)

// Summary
#align(right)[
  #set text(size: 10pt)

  #grid(
    columns: (140pt, 80pt),
    align: (right, center),
    row-gutter: 10pt,

    [#labels.total_hours:], [#text(weight: "bold", size: 11pt)[#format_hours(data.totals.total_hours) h]],

    ..if "billable_hours" in data.totals {
      (
        [#labels.billable_hours:],
        [#text(weight: "bold")[#format_hours(data.totals.billable_hours) h]]
      )
    } else { () },

    ..if "non_billable_hours" in data.totals {
      (
        [#labels.non_billable_hours:],
        [#format_hours(data.totals.non_billable_hours) h]
      )
    } else { () },
  )
]

#v(15pt)

// Signature section
#block[
  #set text(size: 9pt)

  #grid(
    columns: (1fr, 1fr),
    column-gutter: 30pt,
    row-gutter: 50pt,

    [
      #v(30pt)
      #box(
        width: 100%,
        stroke: (top: 0.5pt),
        inset: (top: 5pt),
      )[
        #align(center)[#labels.signature_employee]
      ]
    ],

    [
      #v(30pt)
      #box(
        width: 100%,
        stroke: (top: 0.5pt),
        inset: (top: 5pt),
      )[
        #align(center)[#labels.signature_client]
      ]
    ],
  )
]

#v(10pt)

// Notes
#if "notes" in data and data.notes != none [
  #block[
    #set text(size: 9pt)
    
    #text(weight: "bold")[#labels.notes:]\
    #v(0.3em)
    #data.notes
  ]
]
]
