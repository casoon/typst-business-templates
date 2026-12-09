// Swiss QR-bill: payment part with Swiss QR Code and receipt (210 x 105 mm).
// Source: SIX, "Swiss Implementation Guidelines for the QR-bill" version 2.4 (valid from 14 November 2026)
// and the "Style Guide QR-bill" (dimensions). Opt-in via the `payment.swiss_qr` object of the invoice data.
#import "qr.typ": qr-code
#import "styles.typ": font-sans

#let _mm(x) = x * 1mm

// ---------------------------------------------------------------------------------------------
// Texts of the payment part (Annex C of the Implementation Guidelines, multilingual glossary)
// ---------------------------------------------------------------------------------------------
#let _texts = (
  de: (payment: "Zahlteil", receipt: "Empfangsschein", account: "Konto / Zahlbar an", reference: "Referenz",
       info: "Zusätzliche Informationen", by: "Zahlbar durch", by-blank: "Zahlbar durch (Name/Adresse)",
       currency: "Währung", amount: "Betrag", acceptance: "Annahmestelle", separate: "Vor der Einzahlung abzutrennen"),
  fr: (payment: "Section paiement", receipt: "Récépissé", account: "Compte / Payable à", reference: "Référence",
       info: "Informations supplémentaires", by: "Payable par", by-blank: "Payable par (nom/adresse)",
       currency: "Monnaie", amount: "Montant", acceptance: "Point de dépôt", separate: "A détacher avant le versement"),
  it: (payment: "Sezione pagamento", receipt: "Ricevuta", account: "Conto / Pagabile a", reference: "Riferimento",
       info: "Informazioni supplementari", by: "Pagabile da", by-blank: "Pagabile da (nome/indirizzo)",
       currency: "Valuta", amount: "Importo", acceptance: "Punto di accettazione", separate: "Da staccare prima del versamento"),
  en: (payment: "Payment part", receipt: "Receipt", account: "Account / Payable to", reference: "Reference",
       info: "Additional information", by: "Payable by", by-blank: "Payable by (name/address)",
       currency: "Currency", amount: "Amount", acceptance: "Acceptance point", separate: "Separate before paying in"),
)

// ---------------------------------------------------------------------------------------------
// Validation helpers
// ---------------------------------------------------------------------------------------------
#let _digits-only(s) = s.clusters().all(c => c >= "0" and c <= "9")

/// Remainder modulo 97 of an alphanumeric string (letters = 10..35), as used by IBAN and ISO 11649.
#let _mod97(s) = {
  let r = 0
  for c in upper(s).clusters() {
    let code = str.to-unicode(c)
    let digits = if code >= 65 and code <= 90 { str(code - 55) } else { c }
    for d in digits.clusters() { r = calc.rem(r * 10 + int(d), 97) }
  }
  r
}

/// Check digit of a QR reference (modulo 10 recursive, annex B) for the 26 leading digits.
#let _mod10(digits) = {
  let table = (0, 9, 4, 6, 8, 2, 7, 1, 3, 5)
  let carry = 0
  for c in digits.clusters() { carry = table.at(calc.rem(carry + int(c), 10)) }
  calc.rem(10 - carry, 10)
}

/// Whether `value` only has characters of the Swiss QR Code character set (chapter 4.1.1).
#let _allowed(value) = value.codepoints().all(c => {
  let u = str.to-unicode(c)
  (u >= 0x20 and u <= 0x7E) or (u >= 0xA0 and u <= 0x17F) or (u >= 0x218 and u <= 0x21B) or u == 0x20AC
})

#let _text(value, max, name) = {
  let s = if value == none { "" } else { str(value).trim() }
  assert(s.clusters().len() <= max, message: "payment.swiss_qr: " + name + " is longer than " + str(max) + " characters")
  assert(_allowed(s), message: "payment.swiss_qr: " + name + " has characters outside the Swiss QR Code character set (Latin, chapter 4.1.1)")
  s
}

#let _amount(value) = {
  let parts = str(calc.round(decimal(str(value)), digits: 2)).split(".")
  let fraction = parts.at(1, default: "")
  parts.first() + "." + fraction + "0" * (2 - fraction.len())
}

/// A party (creditor or debtor) as structured address: dictionary or `none` if the data is incomplete.
#let _party(name, address, role, required) = {
  let get(key) = if address == none { none } else { address.at(key, default: none) }
  let complete = name != none and name != "" and get("postal_code") != none and get("city") != none and get("country_code") != none
  if not complete {
    assert(not required, message: "payment.swiss_qr: the " + role + " needs a name and an address with postal_code, city and country_code")
    return none
  }
  let country = _text(upper(get("country_code")), 2, role + " country_code")
  assert(country.len() == 2, message: "payment.swiss_qr: " + role + " country_code must be a two-letter ISO 3166-1 code")
  (
    name: _text(name, 70, role + " name"),
    street: _text(get("street"), 70, role + " street"),
    building: _text(get("house_number"), 16, role + " house_number"),
    postal: _text(get("postal_code"), 16, role + " postal_code"),
    town: _text(get("city"), 35, role + " city"),
    country: country,
  )
}

#let _party-lines(p) = (
  (p.name,)
    + (if p.street + p.building != "" { ((p.street + " " + p.building).trim(),) } else { () })
    + ((if p.country != "CH" { p.country + "-" } else { "" } + p.postal + " " + p.town,))
)

#let _party-fields(p) = if p == none { ("",) * 7 } else { ("S", p.name, p.street, p.building, p.postal, p.town, p.country) }

#let _group(s, size, first: none) = {
  let chars = s.clusters()
  let head = if first == none { () } else { (chars.slice(0, first).join(),) }
  let rest = if first == none { chars } else { chars.slice(first) }
  (head + range(0, rest.len(), step: size).map(i => rest.slice(i, calc.min(i + size, rest.len())).join())).join(" ")
}

/// The Swiss QR Code data (payload and printed values) of the invoice, or `none` if `payment.swiss_qr` is absent.
#let swiss-data(data, company, currency, language) = {
  let options = data.payment.at("swiss_qr", default: none)
  if options == none or options == false { return none }
  if options == true { options = (:) }

  let account = data.payment.at("bank_account", default: none)
  if account == none and company != none { account = company.at("bank_account", default: none) }
  assert(account != none and account.at("iban", default: none) != none, message: "payment.swiss_qr: needs an IBAN in payment.bank_account or company.bank_account")
  let iban = account.iban.replace(" ", "").trim()
  assert(iban.len() == 21 and iban.slice(0, 2) in ("CH", "LI") and _mod97(iban.slice(4) + iban.slice(0, 4)) == 1,
    message: "payment.swiss_qr: the IBAN must be a valid 21-character IBAN with country code CH or LI")
  let iid = iban.slice(4, 9)
  let qr-iban = _digits-only(iid) and int(iid) >= 30000 and int(iid) <= 31999

  let total = data.totals.total
  let ccy = total.at("currency", default: currency)
  assert(ccy in ("CHF", "EUR"), message: "payment.swiss_qr: only CHF and EUR are permitted (got " + ccy + ")")
  let amount = _amount(total.amount)
  assert(decimal(amount) >= decimal("0.01") and decimal(amount) <= decimal("999999999.99"), message: "payment.swiss_qr: amount outside 0.01-999999999.99")

  // Reference: QRR (QR-IBAN, CHF) / SCOR (IBAN) / NON (IBAN, no reference)
  let reference = options.at("reference", default: none)
  let ref-type = "NON"
  let ref = ""
  if reference != none {
    ref = reference.replace(" ", "").trim()
    if upper(ref).starts-with("RF") {
      ref = upper(ref)
      ref-type = "SCOR"
      assert(ref.len() >= 5 and ref.len() <= 25 and _digits-only(ref.slice(2, 4)) and ref.clusters().all(c => c.match(regex("^[0-9A-Z]$")) != none) and _mod97(ref.slice(4) + ref.slice(0, 4)) == 1,
        message: "payment.swiss_qr: reference is not a valid ISO 11649 creditor reference (RF, 5-25 characters, check digits modulo 97-10)")
    } else {
      ref-type = "QRR"
      assert(_digits-only(ref) and (ref.len() == 26 or ref.len() == 27), message: "payment.swiss_qr: a QR reference has 26 digits plus a check digit (27 digits); the check digit may be omitted")
      if ref.len() == 26 { ref += str(_mod10(ref)) }
      assert(str(_mod10(ref.slice(0, 26))) == ref.slice(26), message: "payment.swiss_qr: the check digit of the QR reference is wrong (modulo 10 recursive)")
      assert(ref.clusters().any(c => c != "0"), message: "payment.swiss_qr: the QR reference must not consist of zeros only")
    }
  }
  if ref-type == "QRR" {
    assert(qr-iban, message: "payment.swiss_qr: a QR reference needs a QR-IBAN (institution identification 30000-31999)")
    assert(ccy == "CHF", message: "payment.swiss_qr: the QR reference and the QR-IBAN are for CHF only")
  } else {
    assert(not qr-iban, message: "payment.swiss_qr: a QR-IBAN needs a QR reference; use an IBAN for SCOR or no reference")
  }

  let holder = account.at("account_holder", default: if company != none { company.at("name", default: "") } else { "" })
  let creditor = _party(holder, if company != none { company.at("address", default: none) } else { none }, "creditor (account holder, company.address)", true)

  let recipient = data.recipient
  let debtor-name = if recipient.at("company", default: none) != none { recipient.company } else { recipient.at("name", default: none) }
  let debtor = _party(debtor-name, recipient.at("address", default: none), "debtor", false)

  // Unstructured message; the invoice number identifies the payment where there is no structured reference
  let message = options.at("message", default: if ref-type == "NON" { data.metadata.at("invoice_number", default: "") } else { "" })
  let billing = options.at("billing_information", default: "")
  let message = _text(message, 140, "message")
  let billing = _text(billing, 140, "billing_information")
  assert(message.clusters().len() + billing.clusters().len() <= 140, message: "payment.swiss_qr: message and billing_information together may have 140 characters")

  let c = creditor
  let lines = (
    ("SPC", "0200", "1", iban) + _party-fields(c) + _party-fields(none) + (amount, ccy)
      + _party-fields(debtor) + (ref-type, ref, message, "EPD")
  )
  if billing != "" { lines.push(billing) }
  let payload = lines.join("\n")
  assert(payload.len() <= 997, message: "payment.swiss_qr: payload longer than 997 characters")

  (
    payload: payload,
    language: language,
    iban: _group(iban, 4),
    creditor: _party-lines(creditor),
    reference: if ref-type == "QRR" { _group(ref, 5, first: 2) } else if ref-type == "SCOR" { _group(ref, 4) } else { none },
    message: message,
    debtor: if debtor == none { none } else { _party-lines(debtor) },
    currency: ccy,
    amount: {
      let parts = amount.split(".")
      let int-part = parts.first().clusters()
      let grouped = int-part.rev().enumerate().map(((i, ch)) => if i > 0 and calc.rem(i, 3) == 0 { ch + " " } else { ch }).rev().join()
      grouped + "." + parts.at(1)
    },
  )
}

// ---------------------------------------------------------------------------------------------
// Layout (Style Guide QR-bill, "Precise dimensions"; all positions relative to the 210 x 105 mm slip)
// ---------------------------------------------------------------------------------------------
#let _cross = {
  // Recognition symbol 7 x 7 mm: black square with a white cross (proportions of the Swiss flag)
  box(width: _mm(7), height: _mm(7), {
    place(top + left, rect(width: _mm(7), height: _mm(7), fill: black, stroke: none))
    place(center + horizon, rect(width: _mm(1.3), height: _mm(4.4), fill: white, stroke: none))
    place(center + horizon, rect(width: _mm(4.4), height: _mm(1.3), fill: white, stroke: none))
  })
}

#let _blank-box(width, height) = box(width: _mm(width), height: _mm(height), stroke: 0.75pt + black)

/// The payment part and receipt as a block of 210 x 105 mm.
#let swiss-slip(swiss, alt) = {
  let t = _texts.at(swiss.language)
  // heading + value stacks: (heading size, value size)
  let info(head-size, value-size, with-message, box-size) = {
    set text(size: value-size, font: font-sans, fill: black)
    set par(leading: 0.4em, spacing: 0pt)
    let heading(s) = block(above: 0pt, below: 2pt, text(size: head-size, weight: "bold")[#s])
    let gap = block(height: 2.2mm, above: 0pt, below: 0pt)
    heading(t.account)
    swiss.iban + linebreak() + swiss.creditor.join(linebreak())
    if swiss.reference != none {
      gap
      heading(t.reference)
      swiss.reference
    }
    if with-message and swiss.message != "" {
      gap
      heading(t.info)
      swiss.message
    }
    gap
    if swiss.debtor != none {
      heading(t.by)
      swiss.debtor.join(linebreak())
    } else {
      heading(t.by-blank)
      v(1mm)
      _blank-box(box-size.at(0), box-size.at(1))
    }
  }
  let amount-row(head-size, value-size, first-column) = {
    set text(size: value-size, font: font-sans, fill: black)
    grid(columns: (_mm(first-column), 1fr), row-gutter: 1mm,
      text(size: head-size, weight: "bold")[#t.currency], text(size: head-size, weight: "bold")[#t.amount],
      swiss.currency, swiss.amount)
  }
  let title(s) = text(size: 11pt, weight: "bold", font: font-sans, fill: black)[#s]

  block(width: _mm(210), height: _mm(105), {
    // Receipt (62 x 105 mm)
    place(top + left, dx: _mm(5), dy: _mm(5), title(t.receipt))
    place(top + left, dx: _mm(5), dy: _mm(12), block(width: _mm(52), height: _mm(56), info(6pt, 8pt, false, (52, 20))))
    place(top + left, dx: _mm(5), dy: _mm(68), block(width: _mm(52), height: _mm(14), amount-row(6pt, 8pt, 14)))
    place(top + left, dx: _mm(5), dy: _mm(82), block(width: _mm(52), height: _mm(18), align(right, text(size: 6pt, weight: "bold", font: font-sans, fill: black)[#t.acceptance])))
    // Payment part (148 x 105 mm)
    place(top + left, dx: _mm(67), dy: _mm(5), title(t.payment))
    place(top + left, dx: _mm(67), dy: _mm(17), box(width: _mm(46), height: _mm(46), {
      qr-code(swiss.payload, width: _mm(46), alt: alt, quiet: 0)
      place(center + horizon, _cross)
    }))
    place(top + left, dx: _mm(67), dy: _mm(68), block(width: _mm(46), height: _mm(22), amount-row(8pt, 10pt, 14)))
    place(top + left, dx: _mm(118), dy: _mm(5), block(width: _mm(87), height: _mm(85), info(8pt, 10pt, true, (65, 25))))
    // Separation lines with scissors (chapter 3.7)
    place(top + left, line(length: _mm(210), stroke: (thickness: 0.5pt, dash: "dashed")))
    place(top + left, dx: _mm(62), line(angle: 90deg, length: _mm(105), stroke: (thickness: 0.5pt, dash: "dashed")))
    place(top + left, dx: _mm(62) - 3pt, dy: _mm(8), rotate(90deg, text(size: 9pt, font: ("DejaVu Sans Mono",) + font-sans)[✂]))
    place(top + left, dx: _mm(8), dy: -3.3pt, text(size: 9pt, font: ("DejaVu Sans Mono",) + font-sans)[✂])
    place(top + left, dx: _mm(19), dy: -7.5pt, text(size: 6pt, font: font-sans, fill: black)[#t.separate])
  })
}

/// Float at the bottom of the last page: footer above, payment part and receipt reaching the page edge.
/// A4 portrait only; `margin` is the page margin dictionary of the invoice.
#let swiss-block(swiss, alt, footer: none, margin: (:)) = {
  if swiss == none { return }
  let footer-height = if footer == none { 0pt } else { 45pt }
  let hint = 6mm
  place(bottom + left, float: true, clearance: 0pt,
    block(width: 100%, height: footer-height + hint + _mm(105) - margin.bottom, {
      if footer != none { place(top + left, block(width: 100%, height: footer-height, footer)) }
      place(top + left, dx: -margin.left, dy: footer-height + hint, swiss-slip(swiss, alt))
    }))
}
