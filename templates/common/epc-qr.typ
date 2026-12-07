// SEPA credit transfer QR code ("GiroCode", EPC069-12 version 002, UTF-8, error correction level M).
// Opt-in via `payment.epc_qr: true` of the invoice data. Amount, creditor and reference come from the
// invoice, the account from `payment.bank_account` or, if absent, `company.bank_account`.
#import "qr.typ": qr-code

#let _clip(text, max) = text.clusters().slice(0, calc.min(max, text.clusters().len())).join()

#let _amount(value) = {
  let parts = str(calc.round(decimal(str(value)), digits: 2)).split(".")
  let fraction = parts.at(1, default: "")
  parts.first() + "." + fraction + "0" * (2 - fraction.len())
}

/// The EPC payload string of the invoice, or `none` if `payment.epc_qr` is not enabled.
#let epc-payload(data, company) = {
  if not data.payment.at("epc_qr", default: false) { return none }
  let account = data.payment.at("bank_account", default: none)
  if account == none and company != none { account = company.at("bank_account", default: none) }
  assert(account != none and account.at("iban", default: none) != none, message: "payment.epc_qr: needs an IBAN in payment.bank_account or company.bank_account")
  let total = data.totals.total
  assert(total.at("currency", default: "EUR") == "EUR", message: "payment.epc_qr: SEPA credit transfers are in EUR only")
  let amount = _amount(total.amount)
  assert(decimal(amount) >= decimal("0.01") and decimal(amount) <= decimal("999999999.99"), message: "payment.epc_qr: amount outside 0.01-999999999.99")
  let holder = account.at("account_holder", default: if company != none { company.at("name", default: "") } else { "" })
  assert(holder != "", message: "payment.epc_qr: needs an account holder (bank_account.account_holder or company.name)")
  (
    "BCD", "002", "1", "SCT",
    account.at("bic", default: "").replace(" ", ""),
    _clip(holder, 70),
    account.iban.replace(" ", ""),
    "EUR" + amount,
    "", "",
    _clip(data.metadata.invoice_number, 140),
  ).join("\n")
}

/// Block with the QR code and a caption, or nothing if `payment.epc_qr` is not enabled.
#let epc-block(data, company, label) = {
  let payload = epc-payload(data, company)
  if payload != none {
    block(breakable: false, above: 10pt, grid(columns: (auto, auto), column-gutter: 10pt, align: horizon,
      qr-code(payload, width: 30mm, alt: label),
      text(size: 8pt)[#label],
    ))
  }
}
