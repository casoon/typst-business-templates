// Handout Template (Handreichung für Lehrkräfte)
// Educational handouts for the Upscale learning platform
// Types: Aufgabenblatt, Methodenguide, Bewertungsraster
//
// Structure:
//   Page 1: Lehrerblatt (teacher notes) — remove before copying
//   Page 2+: Schülerblatt (student material) — visually engaging
//
// USAGE (Package Import):
//   #import "@local/business-templates:0.8.0": handout
//   #show: handout.with(
//     title: "Argumentationsanalyse im KI-Zeitalter",
//     handout-type: "Aufgabenblatt",
//     category: "Sprache & Kommunikation",
//     target-group: "Oberstufe",
//   )

#import "../common/styles.typ": *

// ============================================================================
// HANDOUT TEMPLATE
// ============================================================================

#let handout(
  title: none,
  handout-type: "Aufgabenblatt",
  category: none,
  subject: none,
  target-group: "Oberstufe",
  ai-context: none,
  competencies: (),
  duration: none,
  materials: (),
  version: "1.0",
  company: none,
  locale: none,
  logo: none,
  body
) = {
  let company = if company != none { company } else { (:) }
  let accent-color = get-accent-color(company)
  let primary-color = get-primary-color(company)
  let fonts = get-font-preset(company)

  // Category colors mapping
  let category-colors = (
    "Sprache & Kommunikation": rgb("#b45309"),
    "Mathematik & Logik": rgb("#0369a1"),
    "Natur & Technik": rgb("#047857"),
    "Mensch & Gesellschaft": rgb("#b42318"),
    "Denken & Wissen": rgb("#4338ca"),
    "Raum, Umwelt & Welt": rgb("#0f766e"),
  )

  let cat-color = if category != none and category in category-colors {
    category-colors.at(category)
  } else {
    accent-color
  }

  let cat-light = cat-color.lighten(92%)
  let cat-mid = cat-color.lighten(80%)

  set text(font: fonts.body, size: size-medium, lang: get-language(company))
  set par(justify: true, leading: 0.65em)

  // Links
  show link: it => text(fill: rgb("#3b6df2"), it)

  // ========================================================================
  // PAGE 1: LEHRERBLATT (teacher notes)
  // ========================================================================

  set page(
    paper: "a4",
    margin: (left: 45pt, right: 45pt, top: 55pt, bottom: 60pt),
    header: none,
    footer: none,
  )

  // Diagonal "LEHRERBLATT" watermark
  place(center + horizon,
    rotate(-35deg,
      text(size: 72pt, fill: cat-color.lighten(85%), weight: "bold", tracking: 8pt)[LEHRERBLATT]
    )
  )

  // Teacher page header bar
  block(
    width: 100%,
    inset: (x: 20pt, y: 14pt),
    radius: (top-left: 6pt, top-right: 6pt),
    fill: cat-color,
  )[
    #text(size: size-small, fill: white, weight: "bold")[LEHRERBLATT — Nicht an Schüler ausgeben]
  ]

  block(
    width: 100%,
    inset: (x: 20pt, y: 16pt),
    radius: (bottom-left: 6pt, bottom-right: 6pt),
    fill: cat-light,
    stroke: (left: 2pt + cat-color, right: 0.5pt + cat-mid, bottom: 0.5pt + cat-mid),
  )[
    #text(size: size-xs, fill: cat-color, weight: "bold", tracking: 2pt)[#upper(handout-type)]
    #v(4pt)
    #text(size: size-title, weight: "bold")[#title]
    #v(6pt)
    #set text(size: size-normal)
    #grid(
      columns: (auto, auto, auto),
      column-gutter: 20pt,
      row-gutter: 4pt,
      [*Fachbereich:* #category],
      [*Zielgruppe:* #target-group],
      if duration != none [*Dauer:* #duration] else [],
    )
  ]

  v(14pt)

  // AI context box
  if ai-context != none {
    block(
      width: 100%,
      inset: (x: 16pt, y: 14pt),
      radius: 6pt,
      fill: rgb("#f0f4ff"),
      stroke: (left: 3pt + rgb("#3b6df2"), rest: 0.5pt + rgb("#c7d7ff")),
    )[
      #text(size: size-normal, weight: "bold", fill: rgb("#3b6df2"))[KI-Kontext]
      #v(6pt)
      #text(size: size-normal)[#ai-context]
    ]
    v(10pt)
  }

  // Two-column layout: Competencies + Materials
  {
    let has-comps = competencies.len() > 0
    let has-mats = materials.len() > 0

    if has-comps and has-mats {
      grid(
        columns: (1fr, 1fr),
        column-gutter: 12pt,
        block(
          width: 100%,
          inset: (x: 14pt, y: 12pt),
          radius: 6pt,
          fill: color-background,
          stroke: 0.5pt + color-border,
        )[
          #text(size: size-small, weight: "bold", fill: cat-color)[Geförderte Kompetenzen]
          #v(6pt)
          #for comp in competencies [
            #grid(
              columns: (14pt, 1fr),
              column-gutter: 4pt,
              text(size: size-small, fill: cat-color)[✓],
              text(size: size-small)[#comp],
            )
            #v(2pt)
          ]
        ],
        block(
          width: 100%,
          inset: (x: 14pt, y: 12pt),
          radius: 6pt,
          fill: color-background,
          stroke: 0.5pt + color-border,
        )[
          #text(size: size-small, weight: "bold", fill: cat-color)[Benötigte Materialien]
          #v(6pt)
          #for mat in materials [
            #grid(
              columns: (14pt, 1fr),
              column-gutter: 4pt,
              text(size: size-small, fill: color-text-light)[•],
              text(size: size-small)[#mat],
            )
            #v(2pt)
          ]
        ],
      )
    } else if has-comps {
      block(
        width: 100%,
        inset: (x: 14pt, y: 12pt),
        radius: 6pt,
        fill: color-background,
        stroke: 0.5pt + color-border,
      )[
        #text(size: size-small, weight: "bold", fill: cat-color)[Geförderte Kompetenzen]
        #v(6pt)
        #for comp in competencies [
          #grid(
            columns: (14pt, 1fr),
            column-gutter: 4pt,
            text(size: size-small, fill: cat-color)[✓],
            text(size: size-small)[#comp],
          )
          #v(2pt)
        ]
      ]
    } else if has-mats {
      block(
        width: 100%,
        inset: (x: 14pt, y: 12pt),
        radius: 6pt,
        fill: color-background,
        stroke: 0.5pt + color-border,
      )[
        #text(size: size-small, weight: "bold", fill: cat-color)[Benötigte Materialien]
        #v(6pt)
        #for mat in materials [
          #grid(
            columns: (14pt, 1fr),
            column-gutter: 4pt,
            text(size: size-small, fill: color-text-light)[•],
            text(size: size-small)[#mat],
          )
          #v(2pt)
        ]
      ]
    }
  }

  v(14pt)

  // Quick reference for teacher
  block(
    width: 100%,
    inset: (x: 16pt, y: 14pt),
    radius: 6pt,
    fill: rgb("#fff8e1"),
    stroke: (left: 3pt + rgb("#f59e0b"), rest: 0.5pt + rgb("#fde68a")),
  )[
    #text(size: size-normal, weight: "bold", fill: rgb("#92400e"))[Einsatzhinweise]
    #v(6pt)
    #set text(size: size-small)
    #grid(
      columns: (14pt, 1fr),
      column-gutter: 4pt,
      row-gutter: 4pt,
      text(fill: rgb("#92400e"))[→],
      [Ab Seite 2 beginnt das Schülermaterial — diese Seite vor dem Kopieren entfernen.],
      text(fill: rgb("#92400e"))[→],
      [Version #version — bei inhaltlichen Änderungen bitte Versionsnummer erhöhen.],
    )
  ]

  pagebreak()

  // ========================================================================
  // PAGE 2+: SCHÜLERBLATT (student material)
  // ========================================================================

  // Switch to student page layout
  set page(
    paper: "a4",
    margin: (left: 40pt, right: 40pt, top: 70pt, bottom: 55pt),

    header: context {
      let pg = counter(page).get().first()
      if pg > 1 [
        // Colored top bar
        #place(top + left, dx: -40pt, dy: -70pt,
          block(width: 100% + 80pt, height: 8pt, fill: cat-color)
        )
        #v(2pt)
        #grid(
          columns: (1fr, auto),
          align: (left, right),
          text(size: size-normal, fill: cat-color, weight: "bold")[#title],
          text(size: size-small, fill: color-text-light)[#handout-type],
        )
        #v(2pt)
        #line(length: 100%, stroke: 0.5pt + cat-mid)
      ]
    },

    footer: context {
      let pg = counter(page).get().first()
      if pg > 1 [
        #line(length: 100%, stroke: 0.25pt + color-border)
        #v(4pt)
        #set text(size: size-xs, fill: color-text-light)
        #grid(
          columns: (1fr, auto, 1fr),
          align: (left, center, right),
          [#category #if subject != none [· #subject]],
          [Seite #counter(page).display()],
          [#company.at("name", default: "")],
        )
      ]
    },

    background: context {
      let pg = counter(page).get().first()
      if pg > 1 {
        // Subtle decorative corner element
        place(bottom + right, dx: 10pt, dy: 10pt,
          circle(radius: 40pt, fill: cat-color.lighten(95%))
        )
      }
    },
  )

  // Student title block
  block(
    width: 100%,
    inset: 0pt,
    above: 0pt,
  )[
    // Big category-colored title area
    #block(
      width: 100%,
      inset: (x: 24pt, y: 20pt),
      radius: 8pt,
      fill: cat-light,
      stroke: (left: 4pt + cat-color, rest: none),
    )[
      #text(size: size-xs, fill: cat-color, weight: "bold", tracking: 3pt)[#upper(handout-type)]
      #v(6pt)
      #text(size: 20pt, weight: "bold")[#title]
      #v(8pt)
      #grid(
        columns: (auto, auto, auto),
        column-gutter: 16pt,
        if category != none [
          #grid(
            columns: (auto, auto),
            column-gutter: 4pt,
            align: horizon,
            circle(radius: 4pt, fill: cat-color),
            text(size: size-normal)[#category],
          )
        ],
        if duration != none [
          #text(size: size-normal)[⏱ #duration]
        ],
        text(size: size-normal, fill: color-text-light)[#target-group],
      )
    ]
  ]

  v(14pt)

  // Student-facing AI hint (friendly, non-threatening)
  if ai-context != none {
    block(
      width: 100%,
      inset: (x: 18pt, y: 14pt),
      radius: 8pt,
      fill: rgb("#f0f4ff"),
      stroke: 0.75pt + rgb("#c7d7ff"),
    )[
      #grid(
        columns: (28pt, 1fr),
        column-gutter: 8pt,
        align: (center + horizon, left),
        block(
          width: 28pt,
          height: 28pt,
          radius: 14pt,
          fill: rgb("#3b6df2"),
          inset: 0pt,
        )[
          #set align(center + horizon)
          #text(size: 14pt, fill: white)[💡]
        ],
        [
          #text(size: size-normal, weight: "bold", fill: rgb("#1e40af"))[Hinweis zur KI-Nutzung]
          #v(3pt)
          #text(size: size-small)[#ai-context]
        ],
      )
    ]
    v(12pt)
  }

  // Heading styles for student content — more visual
  show heading.where(level: 1): it => {
    v(18pt)
    block(
      width: 100%,
      below: 12pt,
    )[
      #block(
        width: 100%,
        inset: (left: 14pt, y: 8pt),
        radius: 4pt,
        stroke: (left: 3pt + cat-color, rest: none),
        fill: cat-color.lighten(95%),
      )[
        #text(size: size-xxlarge, weight: "bold", fill: cat-color)[#it.body]
      ]
    ]
  }

  show heading.where(level: 2): it => {
    v(14pt)
    block(
      below: 8pt,
    )[
      #grid(
        columns: (auto, 1fr),
        column-gutter: 8pt,
        align: horizon,
        block(width: 3pt, height: 16pt, radius: 1.5pt, fill: cat-color),
        text(size: size-xlarge, weight: "bold")[#it.body],
      )
    ]
  }

  show heading.where(level: 3): it => {
    v(10pt)
    block(
      below: 6pt,
      text(size: size-large, weight: "bold", fill: cat-color.darken(10%))[#it.body]
    )
  }

  // Tables with rounded feel and category color
  set table(
    stroke: 0.5pt + color-border,
    inset: (x: 10pt, y: 8pt),
    fill: (x, y) => if y == 0 { cat-color.lighten(88%) }
  )
  show table: it => block(radius: 4pt, clip: true, it)

  // ========================================================================
  // STUDENT CONTENT
  // ========================================================================

  body
}

// ============================================================================
// UTILITY COMPONENTS (re-exported from components.typ)
// ============================================================================

#import "components.typ": aufgabe, hinweis, wichtig, kriterium, antwortfeld, textblock
