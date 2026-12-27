// Dossier Template — a personal, freely structured letter set
//
// For a prepared approach to a prospective client: a few pages, each with one job
// (attention, trust, competence, perspective), editorial rather than commercial.
// Not a DIN letter and not an offer: no reference numbers, no page numbers, no
// form-letter markers. Internal IDs stay in the source file name and nowhere else.
//
// The page set is free. The page builders below cover the usual sequence (cover,
// letter, scope, audit; perspective with website sketches is optional);
// `dossier-page` builds any other page with the same header and footer.
//
//   #import "@local/business-templates:0.7.2": dossier, dossier-cover, dossier-letter,
//     dossier-audit, dossier-perspective
//   #show: dossier.with(company: company, title: "…", max-pages: 4)
//   #dossier-cover(…)
//   #dossier-letter(…)
//
// `max-pages` turns an overflow into a build error instead of a silently longer document.

#import "../common/styles.typ": get-accent-color, get-font-preset, logo-source
#import "components.typ": ink, body-ink, mute, hairline, paper, verdict-colors, verdict-labels, _group-titles, _accent, _heading-font, _soft, kicker, headline, lead, note, price-panel, check-list, fact-strip, points-grid, steps-row, qr-panel, contact-block, browser-frame, phone-frame, site-sketch

// ============================================================================
// PAGE SHELL
// ============================================================================

/// Starts a new dossier page; `label` appears in the header next to the logo.
#let dossier-page(label: none, body) = {
  pagebreak(weak: true)
  [#metadata(label) <dossier-label>]
  body
}

/// Document shell. `company` in the shape of company.json (logo as bytes).
/// `title` and `author` go into the PDF metadata only.
#let dossier(
  company: none,
  title: none,
  author: none,
  font: none,
  heading-font: none,
  page-labels: false,
  max-pages: none,
  pages: none,
  body,
) = {
  let company = if company != none { company } else { (:) }
  let accent = get-accent-color(company)
  let fonts = get-font-preset(company)
  let body-font = if font != none { font } else { fonts.body }
  let logo = company.at("logo", default: none)
  let c = company.at("contact", default: (:))

  set document(title: title, author: if author != none { author } else { company.at("business_owner", default: "") })
  set page(
    paper: "a4",
    margin: (x: 20mm, top: 30mm, bottom: 22mm),
    header: context {
      set text(size: 9pt, fill: mute)
      grid(columns: (1fr, auto), align: (left + bottom, right + bottom),
        if logo != none { image(logo-source(logo), height: 8mm) } else { text(weight: "bold", fill: ink, company.at("name", default: "")) },
        {
          let pg = here().page()
          let labels = query(<dossier-label>).filter(m => m.location().page() <= pg)
          let k = if labels.len() > 0 { labels.last().value } else { none }
          if page-labels and k != none { text(weight: "bold", tracking: 0.08em, fill: mute, upper(k)) }
        },
      )
    },
    header-ascent: 35%,
    // Quiet footer: web address and e-mail only, no rule, no page number.
    footer: {
      set text(size: 8.5pt, fill: mute)
      let parts = (c.at("website", default: none), c.at("email", default: none)).filter(x => x != none)
      parts.join([#h(0.5em)·#h(0.5em)])
    },
  )
  set text(font: body-font, size: 11pt, fill: body-ink, lang: "de", hyphenate: false)
  set par(leading: 0.78em, spacing: 1.25em, justify: false)
  show heading: set text(font: if heading-font != none { heading-font } else { body-font })
  set list(marker: text(fill: accent, sym.bullet))
  show strong: set text(fill: ink)
  _accent.update(accent)
  _heading-font.update(heading-font)

  body

  if max-pages != none {
    context {
      let n = counter(page).final().first()
      if n > max-pages {
        panic("dossier: " + str(n) + " Seiten, erlaubt sind " + str(max-pages) + ". Inhalt kürzen.")
      }
    }
  }
  if pages != none {
    context {
      let n = counter(page).final().first()
      if n != pages {
        panic("dossier: " + str(n) + " Seiten, verlangt sind genau " + str(pages) + ".")
      }
    }
  }
}

// ============================================================================
// THE FOUR PAGES
// ============================================================================

/// The offer on the cover, in one of three variants:
/// - "A" standard package with price: `amount`, `tax-note` and `scope` are required;
///   `was`, `savings`, `valid` and `label` as in `price-panel`.
/// - "B" individual project with a current advantage: no `amount`; `advantage` and
///   `applies-to` (which services it covers) are required.
/// - "C" individual offer without price: no price fields at all; nothing is shown.
/// Contradictions stop the build, so a cover never shows half a price.
#let _price-keys = ("amount", "was", "savings", "valid", "tax-note")
#let offer-block(offer) = context {
  let v = offer.at("variant", default: none)
  let has(k) = offer.at(k, default: none) != none
  if v == "A" {
    for k in ("amount", "tax-note", "scope") {
      if not has(k) { panic("dossier offer A: `" + k + "` fehlt.") }
    }
    let fields = offer
    let _ = fields.remove("variant")
    price-panel(..fields)
  } else if v == "B" {
    for k in _price-keys { if has(k) { panic("dossier offer B: kein Projektpreis, `" + k + "` entfernen.") } }
    for k in ("advantage", "applies-to") {
      if not has(k) { panic("dossier offer B: `" + k + "` fehlt.") }
    }
    let accent = _accent.get()
    block(width: 100%, fill: _soft(accent), inset: (x: 7mm, y: 5mm), breakable: false, {
      if has("label") { kicker(offer.label); v(1.5mm) }
      text(size: 15pt, weight: "bold", fill: ink, offer.advantage)
      v(1.5mm)
      text(size: 10pt, fill: body-ink, offer.at("applies-to"))
      if has("valid") { [ ]; text(size: 10pt, fill: mute, offer.valid) }
    })
  } else if v == "C" {
    for k in _price-keys + ("advantage",) { if has(k) { panic("dossier offer C: ohne Preis, `" + k + "` entfernen.") } }
  } else {
    panic("dossier offer: `variant` muss \"A\", \"B\" oder \"C\" sein.")
  }
}

/// 01 Attention: who it is for, the headline, the offer at a glance.
#let dossier-cover(
  label: none,
  recipient: none,
  title: none,
  lead-text: none,
  facts: (),
  visual: none,
  price: none,
  offer: none,
  items: (),
  closing: none,
  signature: none,
  contact: none,
) = dossier-page(label: label, {
  // Without price, facts or visual the cover would leave a hole in the middle:
  // the text block then sits lower, and the list gets a rule above it.
  let shows-offer = offer != none and offer.at("variant", default: none) in ("A", "B")
  let airy = price == none and not shows-offer and visual == none and facts.len() == 0
  if airy { v(0.7fr) }
  if label != none { kicker(label); v(1.5mm) }
  if recipient != none { text(size: 11pt, fill: mute, [Persönlich erstellt für #recipient]); v(5mm) }
  headline(title, size: 34pt)
  if lead-text != none { lead(lead-text) }
  if facts.len() > 0 { v(2mm); fact-strip(facts); v(7mm) }
  if visual != none { v(2mm); visual; v(4mm) }
  if price != none { price-panel(..price); v(5mm) }
  if offer != none { offer-block(offer); if shows-offer { v(5mm) } }
  if items.len() > 0 {
    if airy { v(6mm); line(length: 100%, stroke: 0.5pt + hairline); v(7mm) } else { v(2mm) }
    check-list(items, size: 12pt)
  }
  if closing != none or signature != none {
    v(1fr)
    if closing != none { text(size: 12pt, fill: ink, closing) }
    if signature != none { v(1.5mm); text(size: 10.5pt, fill: mute, signature) }
    if contact != none { v(0.8mm); text(size: 10.5pt, fill: ink, contact) }
  }
})

/// 02 Trust: a personal letter. `address` is an array of lines (optional).
#let dossier-letter(
  label: none,
  address: (),
  date: none,
  subject: none,
  salutation: none,
  closing: "Mit freundlichen Grüßen",
  signer: none,
  role: none,
  signature-space: 20mm,
  aside: none,
  body,
) = dossier-page(label: label, {
  grid(columns: (1fr, auto), align: (left + bottom, right + bottom),
    if address.len() > 0 { set text(size: 10.5pt); address.join(linebreak()) },
    if date != none { text(size: 10.5pt, fill: mute, date) })
  v(9mm)
  if subject != none { headline(subject, size: 20pt); v(2mm) }
  if salutation != none { par(salutation) }
  body
  v(4mm)
  block(breakable: false, {
    closing
    v(signature-space)
    if signer != none { text(weight: "bold", fill: ink, signer) }
    if role != none { linebreak(); text(fill: mute, role) }
  })
  if aside != none { v(1fr); aside }
})

/// One audit finding. `verdict` is "gut", "beobachten" or "handeln".
/// `value-note` labels the value (e.g. "Laborwert"); `badge: false` hides the verdict label,
/// as in the grouped audit page where the group heading already says it.
/// `basis` says how the point is backed, e.g. "von Hand geprüft", "automatisch gemessen"
/// or "Einschätzung"; it is shown small at the right, like `value-note`.
#let finding(area: none, verdict: "beobachten", value: none, value-note: none, basis: none, observation: none, meaning: none, recommendation: none, badge: true) = {
  let col = verdict-colors.at(verdict)
  block(width: 100%, breakable: false, above: 0pt, below: 0pt, inset: (y: 3.2mm),
    stroke: (top: 0.5pt + hairline), {
    grid(columns: (1fr, auto), align: (left + bottom, right + bottom),
      text(size: 13pt, weight: "bold", fill: ink, area),
      {
        if basis != none { text(size: 9pt, fill: mute, basis); if value != none or badge { h(2mm) } }
        if value-note != none { text(size: 9pt, fill: mute, value-note); h(1.5mm) }
        if value != none { text(size: 13pt, weight: "bold", fill: col, value); if badge { h(2mm) } }
        if badge { box(stroke: 0.7pt + col, radius: 1mm, inset: (x: 1.6mm, y: 0.9mm), text(size: 8.5pt, weight: "bold", fill: col, verdict-labels.at(verdict))) }
      })
    v(1.2mm)
    set text(size: 10.5pt)
    if observation != none { observation }
    if meaning != none { [ ]; meaning }
    if recommendation != none { linebreak(); text(fill: ink, [*Vorschlag:* #recommendation]) }
  })
}

/// 03 Competence: what a technical check of the site showed.
/// `meta` is (url:, date:, tool:, scope:); `findings` an array of `finding` arguments.
/// `group-titles` overrides the group headings per verdict, e.g. (gut: "Was gelungen ist").
#let dossier-audit(
  label: none,
  title: none,
  lead-text: none,
  meta: (:),
  visual: none,
  findings: (),
  grouped: true,
  group-titles: (:),
  qr: none,
  footnote: none,
) = dossier-page(label: label, {
  let titles = _group-titles + group-titles
  let parts = (meta.at("url", default: none), meta.at("scope", default: none), meta.at("date", default: none), meta.at("tool", default: none)).filter(x => x != none)
  if parts.len() > 0 { text(size: 10pt, fill: mute, parts.join([ #h(0.3em)·#h(0.3em) ])); v(1mm) }
  headline(title)
  if lead-text != none { lead(lead-text) }
  if visual != none { visual; v(3mm) }
  if grouped {
    // Strengths first, then what could be developed, then technical advice.
    for key in ("gut", "beobachten", "handeln") {
      let group = findings.filter(f => f.at("verdict", default: "beobachten") == key)
      if group.len() > 0 {
        block(above: 4mm, below: 1mm, text(size: 9pt, weight: "bold", tracking: 0.08em, fill: verdict-colors.at(key), upper(titles.at(key))))
        for f in group { finding(..f, badge: false) }
      }
    }
  } else {
    for f in findings { finding(..f) }
  }
  line(length: 100%, stroke: 0.5pt + hairline)
  if qr != none or footnote != none {
    v(1fr)
    if qr != none { qr-panel(..qr, footnote: footnote) } else { note(footnote) }
  }
})

/// 04 Perspective: a non-binding sketch plus what would change.
/// `desktop` and `mobile` are content (e.g. `site-sketch(…)` calls); `points` an array of (title, text).
#let dossier-perspective(
  label: none,
  title: none,
  lead-text: none,
  desktop: none,
  mobile: none,
  caption: "Unverbindliche Skizze – kein fertiger Entwurf",
  points: (),
  steps: (),
  invitation: none,
  contact: none,
) = dossier-page(label: label, {
  headline(title)
  if lead-text != none { lead(lead-text) }
  if desktop != none or mobile != none {
    grid(columns: if mobile != none and desktop != none { (1fr, 44mm) } else { (1fr,) }, column-gutter: 6mm, align: bottom,
      ..(desktop, mobile).filter(x => x != none))
    v(1.5mm)
    note(caption)
    v(5mm)
  }
  if points.len() > 0 { points-grid(points) }
  if steps.len() > 0 { v(8mm); steps-row(steps) }
  if invitation != none or contact != none {
    v(1fr)
    grid(columns: (1fr, auto), column-gutter: 10mm, align: (left + bottom, left + bottom),
      if invitation != none { text(size: 12pt, fill: ink, invitation) },
      if contact != none { contact })
  }
})

/// What the offer contains: the base scope, what is agreed separately, reasons, steps.
/// `included` and `separate` are (title:, items:); `reasons` and `steps` arrays of (title, text).
#let dossier-scope(
  label: none,
  title: none,
  lead-text: none,
  included: none,
  extensions: none,
  separate: none,
  reasons: (),
  reasons-title: none,
  steps: (),
  invitation: none,
  contact: none,
) = dossier-page(label: label, {
  headline(title)
  if lead-text != none { lead(lead-text) }
  let col(part) = {
    text(size: 12.5pt, weight: "bold", fill: ink, part.title)
    v(2.5mm)
    check-list(part.items, size: 10.5pt)
  }
  // Up to three groups in two columns: what is offered on the left, extensions and
  // what needs agreement stacked on the right.
  let right = (extensions, separate).filter(x => x != none)
  if included != none or right.len() > 0 {
    v(1mm)
    let cols = ()
    if included != none { cols.push(col(included)) }
    if right.len() > 0 { cols.push(right.map(col).join(v(4mm))) }
    grid(columns: (1fr,) * cols.len(), column-gutter: 8mm, ..cols)
  }
  if reasons.len() > 0 {
    v(5mm)
    if reasons-title != none { kicker(reasons-title); v(3mm) }
    points-grid(reasons, columns: 2)
  }
  if steps.len() > 0 { v(7mm); steps-row(steps) }
  if invitation != none or contact != none {
    v(1fr)
    grid(columns: (1fr, auto), column-gutter: 10mm, align: (left + bottom, left + bottom),
      if invitation != none { text(size: 12pt, fill: ink, invitation) },
      if contact != none { contact })
  }
})
