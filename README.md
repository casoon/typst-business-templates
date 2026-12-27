# Typst Business Templates

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**Deterministic business PDFs from JSON data and reusable Typst templates.**

Keep structured content and company data in JSON, and define the document layout in Typst.
With the same data, templates, fonts, assets, compiler and timestamp,
[typstgen](https://github.com/casoon/typstgen) reproduces the document build. The sources can
be versioned and reviewed alongside your project.

`business-templates` provides 22 templates for invoices, offers, letters, contracts,
dossiers, credentials, compact publications, printable forms and landscape brochures.
[chartlet](https://github.com/casoon/chartlet) supplies diagrams when needed.

**Templates here, compiler separately:** this repository contains the Typst package, JSON
schemas and examples. [typstgen](https://casoon.github.io/typstgen/) is a separate project
providing the CLI, Rust library and MCP server, with the Typst compiler embedded.
Install it with one `cargo install` command or, without Rust, as a prebuilt binary; the [setup guide](docs/getting-started/installation.md)
has the three steps.

> **Templates, not tax advice.** The invoice and tax-case profiles are templates. No tax adviser or
> accountant has reviewed them, and they may need adjusting to your situation and country. Have them
> checked before you issue real invoices. All examples use fictional companies, accounts and rates.

**Working with an AI assistant?** Connect typstgen through MCP to check Typst sources,
inspect page previews and compile PDFs while you edit the template inputs.
The [MCP guide](docs/guides/ai-agents.md) walks through an existing letter example.

**[Documentation](https://casoon.github.io/typst-business-templates/)** ·
**[Capabilities and limits](docs/reference/project-status.md)** ·
**[Demo gallery](examples/invoice-languages/README.md)**

## See what you can make

Eight committed PDFs cover German, English, French, Spanish, Italian, Dutch and
Portuguese, plus an English US variant. Each has editable invoice data and configuration;
all use one shared template and a fictional SVG logo.

- [German invoice](examples/invoice-languages/de/invoice.pdf): A4, EUR, German labels.
- [US invoice](examples/invoice-languages/en-US/invoice.pdf): Letter, USD, US dates and separate
  state/local tax components.
- [ZUGFeRD / Factur-X e-invoice](https://casoon.github.io/typst-business-templates/showcase/invoice-zugferd/):
  hybrid PDF/A-3b with embedded EN 16931 `factur-x.xml`.
- [All 28 live examples on GitHub Pages](https://casoon.github.io/typst-business-templates/showcase/)
  and [all eight language demos with rebuild instructions](examples/invoice-languages/README.md).

The businesses, accounts and tax rates in these examples are fictional. A language demo is
not a reviewed national tax preset.

## What you can use it for

- **Invoices & e-invoices:** VAT or sales-tax invoices with calculated totals in seven languages,
  A4 or US Letter; the same VAT data produces hybrid ZUGFeRD / Factur-X (PDF/A-3b) as well as
  XRechnung 3.0 and Peppol BIS 3.0 (UBL) files.
- **Offers and accounting documents:** offers, credit notes, reminders, delivery notes, order
  confirmations, quotation requests, time sheets and letters from JSON data.
- **Contracts and project documents:** concepts, contracts, documentation, proposals, protocols, SLAs,
  specifications and task lists, written in Typst.
- **Guides, forms and brochures:** compact A4 guides, printable intake forms and landscape brochures.
- **Access credentials** with optional masking of passwords, and **diagrams** from chartlet.

### Regions, languages and open-source adaptability

The package is designed for **European, US and international use** and is MIT-licensed so teams can
adapt or extend it for additional countries and languages:

- **Languages & paper:** All accounting documents (`invoice`, `offer`, `credit-note`, `reminder`,
  `delivery-note`, `order-confirmation`, `quotation-request`, `time-sheet`, `letter`) ship with
  seven languages (`de`, `en`, `fr`, `es`, `it`, `nl`, `pt`), A4 and US Letter, DIN 5008 or
  international layouts, and independent currency/number/date formatting. Any label can be
  overridden or translated via partial locale overrides.
- **Tax models:** Supports **VAT** (Europe, including ZUGFeRD / Factur-X, XRechnung 3.0 and Peppol
  BIS 3.0) as well as **additive sales tax** (e.g. US state and local tax components).
- **National profiles vs. custom configs:** Ready-made tax-case profiles currently cover **Germany**
  (10 bounded UStG cases), **Austria** and the **Netherlands** (3 domestic drafts each), **Switzerland** (1 domestic draft) and **France** (1 domestic B2B draft). For other EU countries, the UK,
  Switzerland, the US or other regions, configure your own rates, required fields and legal notes in
  `invoice-config.json` — or contribute new profiles and locales as open source.

### Which invoice cases are covered

Each case is a profile with its own prerequisites, notes and checks. You confirm the facts; the
package does not decide which case applies to you. *Released* means a bounded case, not a tax
opinion; a *draft* is a preview you opt into and have checked.

> **Templates, not tax advice.** The released cases have **not been reviewed by a tax adviser or
> accountant**. Have them checked before you issue real invoices.

| Case | Basis | State |
| --- | --- | --- |
| Domestic sale, standard or reduced rate | § 12 UStG | Released |
| Small business (Kleinunternehmer) | § 19 UStG | Released |
| 0 % rate for photovoltaic systems | § 12 Abs. 3 UStG | Released |
| Tax-exempt supply | § 4 UStG | Released |
| Domestic reverse charge | § 13b UStG | Released |
| Goods to a business in another EU state | § 4 Nr. 1b, § 6a UStG | Released |
| Service to a business in another EU state (reverse charge) | § 3a, § 14a UStG | Released |
| Export to a non-EU country | § 4 Nr. 1a, § 6 UStG | Released |
| Consumer in another EU state (OSS) | § 18j UStG | Released |
| Small business selling in another EU state | § 19a UStG | Released |
| Austria: domestic sale, 20 % / 13 % / 10 % | § 10, § 11 UStG 1994 | Draft |
| Austria: small business (Kleinunternehmer) | § 6 Abs. 1 Z 27 UStG 1994 | Draft |
| Austria: domestic reverse charge | § 19 Abs. 1a ff. UStG 1994 | Draft |
| Netherlands: domestic sale, 21 % / 9 % | Belastingdienst invoice rules | Draft |
| Netherlands: small-business scheme (KOR) | Belastingdienst KOR rules | Draft |
| Netherlands: domestic reverse charge | Belastingdienst verleggingsregeling | Draft |
| Switzerland: domestic sale, 8.1 % / 2.6 % / 3.8 %, CHF | Art. 26 MWSTG, ESTV MWST-Info 16 | Draft |
| France: domestic sale between businesses | French VAT rules | Draft |

Chain and triangular transactions, new vehicles and other schemes are not supported. The
[prerequisites for each case](docs/guides/invoice-profiles.md) and the
[capabilities and limits](docs/reference/project-status.md) list what is checked and what is not.

## Configure an invoice

Copy [`invoice-config.json`](invoice-config.json) into your project. It declares named tax
rates or sales-tax components, required input fields, notes, language, number/date format,
currency, paper and layout. Each item selects a tax key; omitted totals are calculated by
`typstgen prepare-invoice`. Supplied totals are checked against the same decimal model.

The returned data drives the PDF and, for VAT invoices, the existing CII/Factur-X adapter.
Sales-tax invoices produce PDF and component data. Selecting a country or language does not
infer applicable tax rules or transmission requirements.

[Configuration guide](docs/guides/invoice-configuration.md) ·
[Optional tax-case profiles](docs/guides/invoice-profiles.md)

## Installation and version

```sh
cargo install typstgen --version 0.6.5 --locked
git clone --branch templates-v0.7.2 https://github.com/casoon/typst-business-templates
cd typst-business-templates && ./scripts/install-package.sh
cd examples/it-consultant && typstgen compile documents/invoices/2025/invoice.typ
```

To compile the same invoice as a hybrid **ZUGFeRD / Factur-X (PDF/A-3b)** e-invoice with embedded
EN 16931 `factur-x.xml`:

```sh
cd examples/it-consultant
typstgen compile documents/invoices/2025/invoice.typ \
  --pdf-standard a-3b \
  --zugferd documents/invoices/2025/invoice.json \
  --company data/company.json \
  -o invoice-zugferd.pdf
```

The Typst package is **0.7.2**, distributed as the source release `templates-v0.7.2`; it is not
published on Typst Universe. `install-package.sh` copies it to Typst's local package directory,
so documents import `@local/business-templates:0.7.2`. Tool versions are pinned in
[`tool-versions.json`](tool-versions.json): typstgen 0.6.5 for invoice configuration, profiles,
ZUGFeRD and XRechnung/Peppol files. The [installation guide](docs/getting-started/installation.md)
covers custom package folders and fonts.

## Beyond invoices

- [Accounting documents](docs/guides/json-documents.md): offers, credit notes, reminders,
  delivery notes, order confirmations, requests, time sheets and letters.
- [Documents in Typst](docs/guides/typst-documents.md): concepts, contracts, documentation,
  proposals, protocols, specifications and tasks.
- [Publications](docs/guides/publications.md): compact A4 guides, intake forms, printable
  components and landscape brochures.
- [Branding and languages](docs/guides/branding.md): company data, logo, fonts and partial
  translation overrides. Credentials can mask password fields.
- [Diagrams](docs/guides/diagrams.md): chartlet SVGs embedded in documents.
- [Package reference](docs/reference/package.md): exports, JSON schemas and configuration.

The full [example projects](examples/README.md) demonstrate both JSON-driven and Typst-authored
documents. [Migration](docs/guides/migration.md) describes existing consumers; a real consumer
migration remains a separate integration step.

## Checks and site builds

```sh
./scripts/test.sh
```

The script builds pinned tools in a project-local cache, runs package/profile checks and
external VAT invoice validation, rebuilds all eight language demos and retains PDFs/reports
under `output/test/`. It needs Cargo, Python 3, Java and veraPDF. See the
[acceptance workflow](docs/guides/invoice-profiles.md#local-acceptance-test) for prerequisites.
`./scripts/check.sh` is the compatibility check for an already installed compiler; GitHub Actions
also runs Mustang validation on the profile suite.

### Rebuilding the GitHub Pages site and showcase assets

The project site under [`site/`](site/) is built with Astro and `@casoon/pages-theme`, and deploys
from `main` via [`.github/workflows/pages.yml`](.github/workflows/pages.yml):

| Command | Purpose | Prerequisites |
| --- | --- | --- |
| `./site/scripts/render-showcase.sh` | Rebuilds all showcase PDFs (including the hybrid ZUGFeRD PDF/A-3b example) and WebP previews in `site/public/showcase/` | `typstgen`, `chartlet`, `pdftoppm`, `cwebp` |
| `python3 site/scripts/render-workflow.py` | Regenerates light/dark and wide/narrow workflow SVGs from `site/diagrams/document-build.json` | Python 3, `chartlet` |
| `cd site && pnpm install --frozen-lockfile && pnpm type-check && pnpm build` | Type-checks and builds the static site into `site/dist/` | Node 22+, pnpm 10+ |

## Earlier docgen versions

The old `docgen` CLI and Rust crate are discontinued. Client/project management, numbering
and encryption are not part of this Typst package. Historical tags retain their meaning;
see [versions and release preparation](docs/reference/releases.md).

Created by [casoon.de](https://www.casoon.de). MIT: [LICENSE](LICENSE).
Fonts in [`fonts/`](fonts/) have their own open licenses.
