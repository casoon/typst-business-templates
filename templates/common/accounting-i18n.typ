// Language, format, paper and layout choice for the accounting documents other than the invoice
// (offer, credit note, order confirmation, delivery note, reminder, quotation request).
// Same `profile` contract as the invoice; without a profile the documents stay German, A4, DIN 5008.
#import "styles.typ": load-locale, font-sans
#import "invoice-profile.typ": accounting-presentation, invoice-money, invoice-price, invoice-date, invoice-party, invoice-dollar
#import "accounting-header.typ": accounting-header
#import "unit-formatter.typ": format-unit

/// Resolves everything a document needs: the presentation `choice`, the `texts` catalog, `labels`
/// (the invoice labels overlaid with the section `doc`), formatters `money`, `price`, `cur`
/// (amount with currency), `date` and `unit`.
#let accounting-context(doc, profile, company, data, locale) = {
  let choice = accounting-presentation(profile, company, data)
  let texts = load-locale(locale, company, language: choice.language)
  let labels = texts.invoice + texts.at(doc)
  let money = invoice-money.with(format-locale: choice.format_locale, currency: choice.currency, currency-display: choice.currency_display)
  let price = invoice-price.with(format-locale: choice.format_locale, currency: choice.currency, currency-display: choice.currency_display)
  let symbol = invoice-dollar(choice.currency, choice.format_locale, choice.currency_display)
  let cur(amount) = if symbol { money(amount) } else { money(amount) + " " + choice.currency }
  let date = invoice-date.with(format-locale: choice.format_locale)
  let words = texts.accounting.unit_words
  let unit(code, quantity: 1) = {
    let one = str(quantity).match(regex("^1(\\.0*)?$")) != none
    if code in words {
      let entry = words.at(code)
      if one or entry.other == "" { entry.one } else { entry.other }
    } else { code }
  }
  (choice: choice, texts: texts, labels: labels, money: money, price: price, cur: cur, date: date, unit: unit)
}

/// Header, sender and recipient. DIN 5008 uses the address window of `din-address`; the
/// international layout puts sender and metadata side by side above the recipient.
#let accounting-head(ctx, company, recipient, metadata, din-address: none) = {
  let choice = ctx.choice
  if choice.layout == "din" {
    accounting-header(
      company: company,
      contact-label: ctx.labels.contact,
      logo-placeholder: if choice.language == "de" { [Logo hinzufügen in\ company.json] } else { ctx.texts.accounting.logo_placeholder },
      metadata_content: metadata,
    )
    din-address
  } else {
    import "styles.typ": logo-source
    if company.at("logo", default: none) != none [
      #image(logo-source(company.logo), width: 100pt, height: 40pt, fit: "contain")
      #v(8pt)
    ]
    grid(columns: (1fr, 1fr), column-gutter: 20pt,
      invoice-party(company, format-locale: choice.format_locale),
      metadata,
    )
    v(16pt)
    if recipient != none { invoice-party(recipient, format-locale: choice.format_locale) }
    v(16pt)
  }
}

/// A sentence from the catalog with `{date}` replaced by the date in bold.
#let sentence-with-date(sentence, date) = {
  let parts = sentence.split("{date}")
  [#parts.at(0)*#date*#parts.at(1)]
}
