// Dossier Tokens, Building Blocks and Website Sketches
// Used and re-exported by default.typ.

// ============================================================================
// TOKENS
// ============================================================================

#let ink = rgb("#14181f")
#let body-ink = rgb("#2b3442")
#let mute = rgb("#5c6b80")
#let hairline = rgb("#dde1ea")
#let paper = rgb("#f4f7f9")

// Finding groups of the audit page. Deliberately no alarm red: the page shows existing
// strengths first, then what could be developed, then concrete technical advice.
#let verdict-colors = (
  gut: rgb("#2f7d4f"),
  beobachten: rgb("#1f6f86"),
  handeln: rgb("#8a5a12"),
)
#let verdict-labels = (gut: "Stärke", beobachten: "Weiterentwicklung", handeln: "Empfehlung")
#let _group-titles = (
  gut: "Bestehende Stärken",
  beobachten: "Möglichkeiten zur Weiterentwicklung",
  handeln: "Konkrete technische Empfehlungen",
)

// Accent and font are set once by `dossier` and read by every component.
#let _accent = state("dossier-accent", rgb("#028baa"))
#let _heading-font = state("dossier-heading-font", none)

#let _soft(c) = c.lighten(88%)

// ============================================================================
// SMALL BUILDING BLOCKS
// ============================================================================

/// Small caps label in the accent colour above a headline.
#let kicker(body) = context {
  text(size: 9pt, weight: "bold", tracking: 0.08em, fill: _accent.get(), upper(body))
}

/// Page headline. `size` defaults to the main heading size of the spec (24 pt).
#let headline(body, size: 24pt) = block(above: 2mm, below: if size > 28pt { 7mm } else { 5mm }, context {
  set par(leading: 0.32em)
  let f = _heading-font.get()
  if f != none { set text(font: f) }
  text(size: size, weight: "bold", fill: ink, tracking: -0.01em, body)
})

/// Lead paragraph under a headline.
#let lead(body) = block(below: 1.2em, text(size: 13pt, fill: body-ink, body))

/// Secondary note text (9–10 pt).
#let note(body) = text(size: 9.5pt, fill: mute, body)

/// A labelled price, large: `price-panel(amount: "1.440 €", was: "1.800 €", …)`.
/// `was` is the regular price and is struck through; every other field is optional.
/// `savings` (e.g. "Sie sparen 360 €") and `scope` (what the price covers) are optional.
#let price-panel(label: none, amount: none, was: none, savings: none, tax-note: none, valid: none, scope: none, aside: none) = context {
  let accent = _accent.get()
  block(width: 100%, fill: _soft(accent), inset: (x: 7mm, y: 6mm), breakable: false, {
    grid(columns: if aside == none { (1fr,) } else { (1fr, auto) }, column-gutter: 8mm, align: (left + horizon, right + horizon),
      {
        if label != none { kicker(label); v(1mm) }
        if was != none or savings != none {
          if was != none { text(size: 12pt, fill: mute, [statt #strike(stroke: 0.8pt + mute, was)]) }
          if was != none and savings != none { h(3mm) }
          if savings != none { text(size: 12pt, weight: "semibold", fill: accent, savings) }
          linebreak()
        }
        text(size: 40pt, weight: "bold", fill: ink, tracking: -0.02em, amount)
        let meta = (tax-note, valid).filter(x => x != none)
        if meta.len() > 0 {
          v(1.5mm)
          text(size: 10pt, fill: mute, meta.join([ #h(0.4em)·#h(0.4em) ]))
        }
        if scope != none { v(2.5mm); text(size: 10pt, fill: body-ink, scope) }
      },
      if aside != none { aside },
    )
  })
}

/// Checklist with accent markers.
#let check-list(items, size: 11pt) = context {
  let accent = _accent.get()
  set text(size: size)
  for item in items {
    grid(columns: (6mm, 1fr), column-gutter: 1mm,
      box(baseline: 0.25em, circle(radius: 1.6mm, fill: accent, stroke: none)),
      item)
    v(2.2mm)
  }
}

/// A row of key figures: `fact-strip(((value: "9", label: [Seiten geprüft]), …))`.
/// `tone` per fact is optional: "gut", "beobachten" or "handeln" colour the value.
#let fact-strip(facts) = context {
  let accent = _accent.get()
  grid(columns: (1fr,) * facts.len(), column-gutter: 6mm,
    ..facts.map(f => {
      let col = if "tone" in f { verdict-colors.at(f.tone) } else { accent }
      block(width: 100%, stroke: (top: 1.2pt + col), inset: (top: 3mm), {
        text(size: 26pt, weight: "bold", fill: col, tracking: -0.02em, f.value)
        v(0.5mm)
        text(size: 10pt, fill: body-ink, f.label)
      })
    }))
}

/// Short arguments side by side: an array of (title, text).
#let points-grid(points, columns: 3) = context {
  let accent = _accent.get()
  grid(columns: (1fr,) * calc.min(points.len(), columns), column-gutter: 6mm, row-gutter: 6mm,
    ..points.map(p => {
      box(width: 8mm, height: 0.9mm, fill: accent)
      v(1mm)
      text(size: 12.5pt, weight: "bold", fill: ink, p.at(0))
      v(0.5mm)
      text(size: 10.5pt, p.at(1))
    }))
}

/// Numbered steps of the collaboration in one compact row: an array of (title, text).
#let steps-row(steps) = context {
  let accent = _accent.get()
  // Cell fill instead of boxes, so every step has the height of the longest one.
  block(breakable: false, grid(columns: (1fr,) * steps.len(), column-gutter: 3mm, fill: _soft(accent), inset: 3.5mm,
    ..steps.enumerate().map(((i, st)) => {
      text(size: 9pt, weight: "bold", fill: accent, str(i + 1) + " · " + upper(st.at(0)))
      v(1mm)
      text(size: 10pt, st.at(1))
    })))
}

/// QR code with caption. `code` is an SVG as bytes or a string (e.g. from chartlet's qr).
#let qr-panel(code: none, caption: none, link: none, footnote: none, size: 30mm) = {
  let img = image(if type(code) == str { bytes(code) } else { code }, width: size, format: "svg")
  grid(columns: (size, 1fr), column-gutter: 5mm, align: horizon,
    img,
    {
      if caption != none { text(size: 11pt, weight: "semibold", fill: ink, caption) }
      if link != none { linebreak(); text(size: 9.5pt, fill: mute, link) }
      if footnote != none { v(2mm); text(size: 9pt, fill: mute, footnote) }
    },
  )
}

/// Contact line: name, phone, e-mail, web from company data.
#let contact-block(company, name: none, role: none) = {
  let c = company.at("contact", default: (:))
  set text(size: 10.5pt)
  if name != none { text(weight: "bold", fill: ink, name); linebreak() }
  if role != none { text(fill: mute, role); linebreak() }
  let lines = (c.at("mobile", default: none), c.at("phone", default: none), c.at("email", default: none), c.at("website", default: none)).filter(x => x != none)
  lines.join(linebreak())
}

// ============================================================================
// SKETCHES OF A POSSIBLE WEBSITE (schematic, deliberately not a real design)
// ============================================================================

/// Desktop browser frame around content.
#let browser-frame(address: none, width: 100%, body) = block(width: width, breakable: false,
  stroke: 0.8pt + hairline, radius: 2.5mm, clip: true, {
    block(width: 100%, fill: paper, inset: (x: 3mm, y: 2mm), below: 0pt, {
      grid(columns: (auto, auto, auto, 1fr), column-gutter: 1.2mm, align: horizon,
        circle(radius: 0.9mm, fill: hairline), circle(radius: 0.9mm, fill: hairline), circle(radius: 0.9mm, fill: hairline),
        if address != none { align(center, box(fill: white, radius: 1mm, inset: (x: 3mm, y: 1mm), text(size: 6.5pt, fill: mute, address))) })
    })
    body
  })

/// Smartphone frame around content.
#let phone-frame(width: 42mm, body) = block(width: width, breakable: false,
  stroke: 2.2mm + ink, radius: 5mm, clip: true, inset: 0pt, {
    block(width: 100%, fill: white, inset: (top: 2.5mm), below: 0pt,
      align(center, box(width: 10mm, height: 1.2mm, radius: 0.6mm, fill: hairline)))
    body
  })

/// One schematic website, drawn for desktop or mobile.
/// `hero` is optional content (e.g. an image) used as hero background; without it the
/// hero is a colour field. `tiles` are short labels of the main paths.
#let site-sketch(
  brand: none, nav: (), headline: none, sub: none, cta: none, tiles: (),
  primary: rgb("#0e3f4f"), secondary: none, hero: none, variant: "desktop", hero-height: none,
) = {
  let mobile = variant == "mobile"
  let s = if mobile { 0.78 } else { 1.0 }
  let soft = if secondary != none { secondary } else { _soft(primary) }
  set text(fill: ink)
  // navigation bar
  block(width: 100%, inset: (x: 4mm * s, y: 3mm * s), below: 0pt,
    grid(columns: (1fr, auto), align: horizon,
      text(size: 8.5pt * s, weight: "bold", tracking: 0.04em, upper(brand)),
      if mobile { stack(spacing: 0.9mm, ..range(3).map(_ => box(width: 4mm, height: 0.5mm, fill: ink))) }
      else { text(size: 6.8pt, fill: mute, nav.join(h(3.5mm))) }))
  // hero
  let hh = if hero-height != none { hero-height } else if mobile { 40mm } else { 48mm }
  block(width: 100%, height: hh, fill: primary, below: 0pt, clip: true, {
    if hero != none { place(top + left, hero) ; place(top + left, rect(width: 100%, height: 100%, fill: primary.transparentize(35%), stroke: none)) }
    place(bottom + left, dx: 4mm * s, dy: -4mm * s, block(width: if mobile { 85% } else { 70% }, {
      set text(fill: white)
      text(size: if mobile { 12pt } else { 17pt }, weight: "bold", tracking: -0.01em, headline)
      if sub != none { v(1mm); text(size: 7pt * s + 0.6pt, sub) }
      if cta != none { v(2.5mm * s); box(fill: white, radius: 1mm, inset: (x: 2.5mm, y: 1.4mm), text(size: 6.5pt, weight: "bold", fill: primary, cta)) }
    }))
  })
  // main paths
  block(width: 100%, inset: 3mm * s, below: 0pt, {
    if mobile {
      stack(spacing: 1.6mm, ..tiles.map(t => block(width: 100%, fill: soft, radius: 1mm, inset: (x: 2.5mm, y: 2.2mm),
        grid(columns: (1fr, auto), text(size: 7pt, weight: "semibold", t), text(size: 7pt, fill: primary, sym.arrow.r)))))
    } else {
      grid(columns: (1fr,) * calc.max(tiles.len(), 1), column-gutter: 2.5mm,
        ..tiles.map(t => block(width: 100%, height: 15mm, fill: soft, radius: 1mm, inset: (x: 3mm, y: 3.5mm),
          stack(spacing: 2mm, box(width: 6mm, height: 0.8mm, fill: primary), text(size: 7.5pt, weight: "semibold", t)))))
    }
  })
}
