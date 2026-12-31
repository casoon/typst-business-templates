# Changelog

All notable changes to the `business-templates` Typst package are documented here.
Package versions follow Semantic Versioning independently of the discontinued docgen crate.
The unchanged [docgen release history](https://casoon.github.io/typst-business-templates/docs/reference/docgen-changelog/)
is archived separately.

## [Unreleased]

## [0.9.0] - 2026-12-31

### Changed

- **Contract, SLA, proposal, minutes, specification:** All labels follow `company.language` in the seven languages, including the default contract type and status. Before, most of them were German in every language. German documents keep their wording. Details: [Languages](https://casoon.github.io/typst-business-templates/docs/guides/branding/#languages).
- **Handout:** The footer shows the company name instead of a fixed "Language Toolbox", and nothing without a company.

### Fixed

- **SLA:** The footer labels the effective date as such, no longer as the date of the last update.

## [0.8.0] - 2026-12-30

### Added

- **Letter, time sheet:** `profile:` and `locale:` as on the other accounting documents: labels in all seven languages, DIN or international layout, A4 or US Letter. Details: [Languages](https://casoon.github.io/typst-business-templates/docs/guides/branding/#languages).
- **Credit note:** An item's `vat_rate.exemption_reason` is printed below its description.

### Changed

- **Letter, time sheet:** Labels follow `company.language`, as on the other accounting documents. A company with a language other than `de` no longer gets German labels.
- **Letter, time sheet:** The footer shows the tax number, as on the invoice.
- **Invoice, credit note, delivery note, time sheet:** The description column fills the remaining text width on A4 and US Letter, so tables are wider and lines can break differently.
- **Playground:** Runs the Wasm build of typstgen 0.6.5.
- **Contributors:** GitHub Actions validates the invoice profiles with Mustang as well.

### Fixed

- **Accounting:** `totals.discount_total` appears as a deduction below the subtotal on invoices, offers, credit notes and order confirmations. Before, it only entered the total. It may also be a plain number, as the schema allows. Details: [Totals check](https://casoon.github.io/typst-business-templates/docs/guides/json-documents/#totals-check).
- **Accounting:** The totals check no longer skips negative amounts given as JSON numbers.
- **Accounting:** Negative amounts of 1,000 or more no longer stop the build with `format_locale: "en-US"`.
- **Accounting:** The DIN 5008 address prints the country in capitals when it differs from the sender's country.
- **Delivery note, letter:** An address without the optional `house_number` no longer stops the build in the DIN layout.
- **Contract, SLA:** A party address without `house_number` no longer stops the build.
- **Branding:** The `company-footer()` helper keeps the address line of a company without `house_number`. Before, it left out the whole line.
- **Time sheet:** Hours are rounded to two decimals instead of cut off.

## [0.7.2] - 2026-12-21

### Changed

- **Pages:** the project site uses the current shared theme (0.30.4).
- **Pages:** the footer links the matching CASOON service page.

### Fixed

- **Invoice:** the closing text ("Zahlbar ohne Abzug bis zum …") keeps clear space below the totals instead of sitting directly under them.

## [0.7.1] - 2026-12-10

### Added

- **Invoices:** Opt-in draft profile `ch-standard` for Swiss domestic B2B invoices in CHF (8.1 %, 2.6 %, 3.8 %; UID with MWST suffix; effective or Saldosteuersatz settlement as a recorded fact), with example and checks. Sources are the ESTV pages retrieved 2026-12-10; not reviewed by a tax adviser, PDF preview only. Details: [Switzerland](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#switzerland-domestic-draft).
- **Invoices:** Three opt-in draft profiles for Dutch domestic B2B invoices: `nl-standard` (21 %, 9 %), `nl-small-business` (kleineondernemersregeling) and `nl-domestic-reverse-charge` ("btw verlegd"), with examples and checks. Sources are the Belastingdienst pages retrieved 2026-12-10; not reviewed by a tax adviser, PDF preview only. Details: [Netherlands](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#netherlands-domestic-drafts).
- **Invoices:** Three opt-in draft profiles for Austrian domestic B2B invoices: `at-standard` (20 %, 10 %, 13 %), `at-small-business` (Kleinunternehmer, § 6 Abs. 1 Z 27 UStG 1994) and `at-domestic-reverse-charge` (§ 19 Abs. 1a, 1b, 1d, 1e), with examples and checks. Sources from the RIS (version of 2026-12-10), review window from 2026-07-01; not reviewed by a tax adviser, PDF preview only. Details: [Austria](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#austria-domestic-drafts).

## [0.7.0] - 2026-12-09

### Added

- **Pages:** a [Playground](https://casoon.github.io/typst-business-templates/demo/) renders the invoice template in the browser with the Wasm build of typstgen: edit company, line items, language, paper size, currency and tax rates (or the invoice JSON) and the PDF updates live. Nothing is uploaded; the engine loads once (about 16 MB).
- **Invoice:** optional SEPA QR code (GiroCode, EPC069-12) with `payment.epc_qr: true`, generated by a QR encoder in plain Typst inside the package; off by default, the e-invoice is unchanged. Details: [Invoice profiles](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#payment-qr-code-sepa-girocode).
- **Invoice:** optional Swiss QR-bill (payment part and receipt, 210 x 105 mm) with `payment.swiss_qr`, following the SIX Implementation Guidelines 2.4; off by default, the e-invoice is unchanged. Details: [Invoice profiles](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#payment-slip-swiss-qr-bill).
- **Docs:** the installation guide describes a Rust-free setup with the prebuilt typstgen binary (checksum and provenance verification, `cargo binstall`). Details: [Installation](https://casoon.github.io/typst-business-templates/docs/getting-started/installation/#without-rust-prebuilt-typstgen).

- **Credit note:** ZUGFeRD/Factur-X, XRechnung 3.0 and Peppol BIS 3.0 output (type code 381, reference to the credited invoice) with typstgen 0.6.5; `metadata.buyer_reference` and `order_reference` in the schema. Details: [Invoice profiles](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#credit-notes-type-code-381).

### Changed

- **Tooling:** the pinned typstgen is 0.6.5.
- **Accounting:** invoice, offer, order confirmation, delivery note, credit note, reminder, quotation request, time sheet and letter take their font from `branding.font_preset` in `company.json`; without a preset they stay in Helvetica, byte for byte. The Swiss QR-bill stays in Helvetica. Details: [Branding](https://casoon.github.io/typst-business-templates/docs/guides/branding/#colours-and-fonts).
- **Pages:** the project site uses the current shared theme (0.23.2).

## [0.6.0] - 2026-12-04

### Added

- **Accounting:** `offer`, `order-confirmation`, `delivery-note`, `reminder`, `credit-note` and `quotation-request` accept the invoice's `profile:` and `locale:` and are translated into all seven languages, with DIN/international layout and A4/US Letter; without a profile the output stays German. Details: [Migration](https://casoon.github.io/typst-business-templates/docs/guides/migration/#accounting-documents-in-other-languages).

### Changed

- **Accounting:** The footer of these documents shows the tax number like the invoice. The `offer` locale section drops the unused table labels that clashed with the invoice labels.

## [0.5.1] - 2026-12-04

### Added

- **Examples:** A synthetic four-page `dossier` example (cover, letter, technical check, scope) with showcase PDF and preview, checked by `scripts/check.sh`. Details: [Documents](https://casoon.github.io/typst-business-templates/docs/catalogue/documents/#dossier).

### Fixed

- **Fonts:** Documents set in Helvetica take →, ✓, ☐/☑ and ⸻ from Source Sans 3 instead of Libertinus Serif, a system font or an emoji font; text Helvetica can set looks the same. Details: [Installation](https://casoon.github.io/typst-business-templates/docs/getting-started/installation/).

## [0.5.0] - 2026-12-03

### Breaking

- **Invoices:** The invoice returns to the original CASOON layout: header with `Rechnungs-Nr.`, `Kunden-Nr.`, invoice date and service period, item table with fixed column widths (`Pos.`, `Bezeichnung`, `Einh.`, `Summe`), net amount, VAT and a bold total, then the "payable by" sentence, retention of title and regards without dividing lines. The payment information block is gone; bank details stay in the footer. The locale keys `invoice.payment_info` and `invoice.payment_request` are removed, and `invoice.customer_number` is new; custom locales that set the removed keys must drop them.

### Added

- **Dossier:** New template `dossier` for a personal, freely structured offer to a prospective client: page builders for cover, personal letter, services (`dossier-scope` with offered services, extensions and items needing agreement, reasons and steps) and a technical check with findings in two or three groups, each with its basis (`basis`), plus a QR code. The cover shows an offer in variant A (package price), B (advantage without project price) or C (no price) and stops the build on contradicting fields; `pages` requires an exact page count, `max-pages` a maximum.

### Changed

- **Accounting footer:** The bank column labels the BIC as `BIC/SWIFT-Code` again.
- **Pages:** the project site uses the current shared theme (0.22.1).

### Fixed

- **Offers, order confirmations, quotation requests:** The item table stays within the page margins; the amount columns no longer run past the dividing lines.
- **Title pages:** Long titles keep a margin to the page edge and break between words, without justified spacing or hyphenation; hyphenated words and domains stay on one line.


## [0.4.1] - 2026-11-13

### Changed
- **Invoices:** Bank details appear in a separate "Payment information" block below the total, with a transfer request and the account holder; hairlines divide it from the retention-of-title note and the regards. With bank details and a due date in the header, the "payable by" sentence is omitted.

## [0.4.0] - 2026-11-12

### Breaking
- **Invoices:** The eight released DE tax-case profiles are selected as version `1`; requests that name `1-draft` for them are rejected and must switch to `1`.

### Added
- **Branding:** `branding.signal_color` sets the colour of confidentiality marks and security notices on the credentials sheet independently of `accent_color`; the default stays red, and `warning-box` uses it.
  Details: [Colours and fonts](https://casoon.github.io/typst-business-templates/docs/guides/branding/#colours-and-fonts).

### Changed
- **Invoices:** Eight DE tax-case profiles (EU services and goods, export, 0% PV, § 4 exemption, § 13b, OSS, § 19a) are released as version 1 and no longer need `allow_draft`. They are PDF previews and have not been reviewed by a tax adviser; the French case stays a draft.
  Details: [Supported combinations](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#supported-combinations).

## [0.3.0] - 2026-11-01

### Added
- **Invoices:** XRechnung 3.0 and Peppol BIS Billing 3.0 files (UBL 2.1) from the same invoice data via
  `typstgen e-invoice`, checked against the canonical values and validated with Mustang 2.26.0.
  Details: [E-invoice files](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#e-invoice-files-xrechnung-and-peppol).
- **Testing:** `scripts/validate-einvoice.py` validates XRechnung and Peppol files on demand with the pinned KoSIT validator, the official XRechnung configuration and the Peppol BIS Billing 3.0.21 Schematron, including a control that must be rejected.
  Details: [Official rule sets](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#official-rule-sets-on-demand).
- **Invoices:** `xrechnung-3.0` and `peppol-bis-3.0` are selectable outputs of the released DE profiles; `validate-document` reports the fields each format needs before the file is written (typstgen 0.6.1).
  Details: [E-invoice files](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#e-invoice-files-xrechnung-and-peppol).
- **Invoices:** Draft profiles for the 0% rate on photovoltaic systems (`de-zero-rate-section-12-3`), § 4 exemptions (`de-exempt-section-4`), domestic reverse charge (`de-domestic-reverse-charge`), EU B2C under the Union scheme (`de-eu-b2c-oss`) and EU small businesses (`de-eu-small-business`), with examples and CII/UBL validation where the structured file is supported.
  Details: [Further drafts](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#further-drafts-0-rate-exemptions-13b-oss-eu-small-business).
- **Invoices:** Draft profiles `de-eu-goods-b2b` (intra-Community supply, category K) and `de-third-country-export` (export, category G) with prerequisites, statutory notes, examples and CII/UBL validation; `IntraCommunity` and `Export` VAT codes, `delivery_country_code`, `delivery_city` and `delivery_postal_code` in the invoice schema (typstgen 0.6.2).
  Details: [EU goods and export](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#eu-goods-and-export-drafts).
- **Invoices:** Draft profile `de-eu-services-b2b` for German services to business customers in other EU member states (reverse charge, category AE), with prerequisites, statutory note check, CII/UBL validation and an example.
  Details: [EU service profile](https://casoon.github.io/typst-business-templates/docs/guides/invoice-profiles/#eu-service-to-a-business-customer-draft).

### Changed
- **Documentation:** README, start page, FAQ and the invoice guides state that the invoice and tax-case profiles are templates not reviewed by a tax adviser, describe the use cases, and list every invoice case with its state (released or draft); the start page table is generated from the profile catalog and a check keeps README, guide and start page in step.
- **Invoices:** Reverse-charge and intra-Community invoices print the recipient's VAT ID, as § 14a UStG requires. Other invoices are unchanged.
- **Tooling:** typstgen 0.6.2 is the single pinned compiler version. It is the published crate, so
  the separate source build for invoice configuration and profile tools is gone: install it with
  `cargo install typstgen --version 0.6.2 --locked`. CI, `scripts/test.sh` and the demo builder use it.
- **Installation:** `scripts/install-package.sh` copies the package into Typst's local package
  directory; README and installation guide describe setup in three steps.
- **Metadata:** Year-only prose `created_at` labels remain visible and no longer imply a fabricated PDF calendar date. Details: [migration](https://casoon.github.io/typst-business-templates/docs/guides/migration/#document-identity).
- **Documentation:** Useful questions from the retired landing page are consolidated into an
  updated FAQ, with the historical practice article linked from the migration guide.
- **Pages:** GitHub Pages is the single project homepage; the redundant custom-domain link
  is removed from the header and metadata.
- **Pages:** theme 0.11.1; the start page now carries a release teaser and an FAQ.

## [0.2.0] - 2026-10-26

### Breaking
- **docgen and the Rust crate are discontinued.** The repository is now the Typst package
  `business-templates` 0.2.0 in `templates/`, compiled with
  [typstgen](https://github.com/casoon/typstgen). `cli/`, `src/`, the install script, the release
  binaries and the `sys.inputs` adapters for docgen are removed. Client and project management,
  numbering and `--encrypt` are not carried over.
- **Diagrams** come from [chartlet](https://github.com/casoon/chartlet) instead of docgen's layout
  code: the examples in `examples/diagrams/` are chartlet specs, rendered as SVG. The `diagram`
  template is removed; the mind map uses chartlet's radial tree and the quadrant a scatter plot with
  named quadrants (chartlet 0.21).
- `locale/` moved into the package (`templates/locale/`).

### Added
- **Examples:** All eight invoice language demos include a shared fictional SVG logo.
- **Invoices:** Configurable US Letter, US dollar/date formatting and separately calculated
  sales-tax components, with eight committed language and US demos plus editable inputs.
- **Invoices:** A reusable `invoice-config.json` controls named taxes, required fields, notes,
  currency and presentation through typstgen's shared invoice preparation API.
- **Testing:** `scripts/test.sh` builds the coordinated tools in an isolated cache and retains
  synthetic package/invoice PDFs, canonical inputs and external validation reports for manual review.
- **Invoices:** Shared DE/international rendering with independent language and number formatting,
  versioned DE standard/§ 19 preview profiles, a French B2B draft and coordinated typstgen contracts.
- **Validation:** Canonical PDF/CII integration checks with optional pinned Mustang and veraPDF
  validation; unsupported national cases and structured adapters have explicit capability states.
- **Publications:** Compact A4 `publication` and landscape `brochure` frames, with printable fields,
  choices, notices, phases, tables, priorities, cards and numbered steps; synthetic multipage examples.
- **Credentials:** `mask: true` replaces nonempty password fields before rendering and adds a
  translated notice; PDF extraction checks verify that synthetic passwords are absent.
- **Task lists:** Optional phases and caller-defined role legends supplement the existing `assignee`
  field with visible responsibility labels.
- **Typst package:** `typst.toml` and `lib.typ`; accounting templates are functions
  (`invoice(data:, company:)` …), running-text documents take named parameters and a body
- Language from `company.json`: the running-text templates and credentials load the labels for
  `company.language` when no `locale` is passed (before, they fell back to English labels)
- **Totals check:** invoice, offer, credit note and order confirmation stop the build when an item
  total, the subtotal, the VAT or the total does not add up, to the cent
- **§ 19 UStG note:** invoice and credit note print `default_terms.vat_note` from `company.json`
  when `vat_exempt` is set; the old README promised this, but no template did it
- **PDF metadata:** accounting documents set the document number as title, the company as author
  and the document date, which PDF/A-3 needs for ZUGFeRD e-invoices
- **JSON schemas** for every accounting document and `company.json` in `schema/`; the example files
  reference them with `$schema`
- **Examples** for every template, compiled with typstgen, including a ZUGFeRD invoice, a task list,
  a handout and an architecture diagram in the documentation
- **From casoon-data:** the letter takes its text as Typst content (headings, lists, tables), free
  address `lines`, a `final` paragraph kept with the closing and a page header from page 2; a
  recipient's company is not printed twice when it repeats the name; the offer prints the company
  above the contact person, its project reference, and "Gesamtbetrag (netto)" without VAT; units
  `tag`, `monat`, `jahr` take the plural for quantities other than 1
- **Task list tags** are shown again below each task (removed in 0.6.10)
- `scripts/check.sh` and a CI workflow on pull requests: compiles all examples and diagrams,
  builds the e-invoices, validates the JSON and compares the locale keys

### Changed
- **Package:** Version 0.2.0 aligns the manifest, local imports, example package path and website;
  the first standalone template release uses the `templates-v0.2.0` tag.
- **Pages:** A practical MCP workflow and setup guide explain AI-assisted checking, previews
  and PDF generation; the entry path covers other documents and clarifies invoice language scope.
- **Pages:** The homepage, README and documentation explain typstgen as the separate
  compiler project, with links to its repository and compatible installation instructions.
- **Pages:** The hero explains deterministic JSON/Typst document generation with a responsive
  Chartlet workflow; multilingual invoices remain a concrete application below.
- **Pages:** English audience-focused copy, direct PDF/setup links and a shorter example workflow
  make the document templates easier to explore before installing the tooling.
- **Documentation:** README, installation and capability reference distinguish published tooling
  from coordinated development features; Pages includes language/US invoices and publications.
- **Diagrams:** rendered with chartlet 0.21 instead of 0.19. The checked-in SVGs of the
  architecture, flow and swimlane examples gained a fuller description for screen readers, naming
  the most connected node, loops and bottlenecks; the drawings themselves are unchanged.
- **Tooling:** the pinned versions of typstgen and chartlet live in `tool-versions.json`, read by
  the check workflow and by the start page, instead of being written out in each place.

- **Locales:** Partial dictionaries recursively overlay the selected language catalog; null inherits,
  empty strings suppress labels, and incompatible known types fail with a field path.
- **Metadata:** Running-text documents keep the human title, author, assigned number and explicit
  date in PDF metadata without inventing missing creation dates.
- **Releases:** Documented independent Typst package tags, pinned installation, legacy migration and
  family-by-family integration; historical crate tags retain their meaning.
- **Contributors:** The existing check command also verifies locale contracts, password masking,
  document identity, PDF/UA compilation and tagged publication tables with synthetic data.

### Fixed
- **Invoices:** Unit prices retain their canonical decimal precision in the PDF, matching the CII
  unit price instead of silently rounding it to EUR cents.
- **Invoices:** Optional null logos and omitted house numbers work in the profile examples and
  both address layouts, matching the existing data schema.
- **Templates checked against casoon-data**, the production user of the old template copy: the
  title pages of concept, documentation and protocol look as before the refactoring of January
  2026 again (own page without header and footer, bold labels with colon, outlined tags, 24 pt
  title); accounting documents no longer fail without `language` in `company.json` (default `de`);
  the totals check accepts `totals.discount_total`
- **Logo with the package:** `company.logo` may be image bytes; a path pointed into the package
- **Task list** ignored a `company` passed to it (colours, logo, language)
- **Reminder** failed on a numeric or missing `reminder_level` and on a fee given as string;
  **credit note** failed on a salutation without introduction
- **Example documents that did not compile:** the it-consultant order confirmation, time sheet
  and SLA used wrong field names or unescaped `#`/`@`; the contract template referenced an
  undefined `status`; the SLA template built party names as content; the title page failed on
  `tags: none`
- **Delivery note printed Typst code:** the address block call was missing its `#`
- **Optional fields:** the order confirmation no longer requires `order_number` or `terms`, and
  document footers leave out the status line when no status is set
- **Letter example:** the subject was outside `metadata`, where the template does not read it
- **Project page:** the caption under the hero invoice made the page wider than a phone screen;
  it now names the example folder and takes the typstgen version from `tool-versions.json`
