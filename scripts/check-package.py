#!/usr/bin/env python3
"""Package contracts: locale merging, identity, masking and tagged publications.

Uses the same typstgen binary as check.sh; pypdf inspects the generated PDFs.
Only synthetic values are generated here. Artifacts live in a temporary directory.
"""
import argparse
import json
import shutil
from pathlib import Path
import subprocess
import tempfile

from pypdf import PdfReader

REPO = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--artifacts-dir", type=Path)
artifacts_dir = parser.parse_args().artifacts_dir
if artifacts_dir:
    artifacts_dir.mkdir(parents=True, exist_ok=True)


def check(condition, message):
    if not condition:
        raise AssertionError(message)


with tempfile.TemporaryDirectory(prefix="business-templates-check-") as directory:
    root = Path(directory)
    config = root / "typstgen.toml"
    config.write_text(
        f'template_paths = ["."]\npackage_path = {json.dumps(str(REPO / "packages"))}\n'
        f'font_paths = [{json.dumps(str(REPO / "fonts"))}]\n'
    )

    def compile_source(name, source, error=None, standard=None):
        path = root / f"{name}.typ"
        path.write_text(source)
        output = path.with_suffix(".pdf")
        args = ["typstgen", "compile", str(path), "-c", str(config), "-o", str(output),
                "--creation-timestamp", "1792972800"]
        if standard:
            args += ["--pdf-standard", standard]
        result = subprocess.run(args, cwd=root, capture_output=True, text=True)
        if error:
            check(result.returncode != 0 and error in result.stderr,
                  f"{name}: expected {error!r}, got {result.stderr}")
            return
        check(result.returncode == 0, f"{name}: {result.stderr}")
        if artifacts_dir:
            shutil.copyfile(output, artifacts_dir / output.name)
        return PdfReader(output)

    def text(reader):
        return "\n".join(page.extract_text() for page in reader.pages)

    locale_import = '#import "@local/business-templates:0.6.0" as pkg\n'
    prefix = locale_import + "#let load-locale = pkg.load-locale\n"
    compile_source("locale-contract", prefix + '''
#let base = load-locale(none, (language: "en"))
#let merged = load-locale((common: (page: "Sheet", date: none), custom: (project: "Private label")), (language: "en"))
#assert(merged.common.page == "Sheet")
#assert(merged.common.date == base.common.date)
#assert(merged.invoice == base.invoice)
#assert(merged.custom.project == "Private label")
#assert(load-locale((common: (page: "",)), (:)).common.page == "")
#assert(load-locale(base, (language: "en")) == base)
#assert(load-locale((:), (language: "de"), language: "en") == base)
Locale contract
''')
    for name, override, message in [
        ("branch", '(common: "wrong")', "locale.common: expected dictionary"),
        ("leaf", '(common: (page: 1))', "locale.common.page: expected string"),
        ("root", '"wrong"', "locale: expected dictionary"),
    ]:
        compile_source("locale-" + name, prefix + f'#load-locale({override}, (:))', error=message)
    compile_source("locale-language", prefix + '#load-locale(none, (language: "xx"))',
                   error="locale: unsupported language")

    for template in ["concept", "documentation", "contract", "proposal", "protocol", "sla", "specification"]:
        author = ', authors: ("Synthetic Author",)' if template in ["concept", "documentation", "proposal", "specification"] else ""
        reader = compile_source("identity-" + template, locale_import + f'''
#show: pkg.{template}.with(title: "Synthetic title", document_number: "DOC-2026-001", created_at: "2026-10-26", company: (name: "Example Studio",), show_toc: false{author})
= Body
Synthetic document content.
''')
        check(reader.metadata.title == "Synthetic title", template + ": title lost")
        check("DOC-2026-001" in reader.metadata.get("/Keywords", ""), template + ": identifier lost")
        check(reader.metadata.creation_date.year == 2026, template + ": wrong date")
        check(reader.metadata.author == ("Synthetic Author" if author else "Example Studio"), template + ": author lost")
        check("DOC-2026-001" in text(reader), template + ": visible identity lost")
    reader = compile_source("no-date", locale_import + '#show: pkg.concept.with(title: "Undated", show_toc: false)\nBody')
    check(reader.metadata.creation_date is None, "Missing document date must stay absent")
    reader = compile_source("year-only", locale_import + '#show: pkg.concept.with(title: "Year only", created_at: "2025", show_toc: false)\nBody')
    check(reader.metadata.creation_date is None, "Year-only label must not invent a PDF date")
    check("2025" in text(reader), "Year-only label must remain visible")

    sentinel = "SYNTHETIC-PASSWORD-ONLY-12345"
    data = {
        "metadata": {"title": "Synthetic credentials", "document_number": "CRED-2026-001",
                     "client_name": "Example Client", "project_name": "Test", "created_at": {"date": "2026-10-26"}},
        "services": [{"name": f"Example service {i}", "url": "https://example.invalid",
                      "credentials": [{"username": "example", "password": sentinel},
                                      {"username": "empty", "password": ""},
                                      {"username": "null", "password": None}, {"username": "missing"}],
                      "notes": "Synthetic note remains visible."} for i in range(18)],
    }
    (root / "credentials.json").write_text(json.dumps(data))
    for masked in [False, True]:
        reader = compile_source("masked" if masked else "plain", locale_import + f'''
#pkg.credentials(data: json("credentials.json"), company: (name: "Example Studio", language: "en"), mask: {str(masked).lower()})
''')
        output = text(reader)
        check((sentinel not in output) if masked else (sentinel in output), "Credential masking failed")
        check("Synthetic note remains visible." in output, "Masking removed unrelated notes")
        check(len(reader.pages) > 2, "Credentials did not exercise continuation pages")
        check(not reader.attachments, "Credentials unexpectedly contain attachments")
        check(sentinel not in str(reader.metadata), "Password leaked into metadata")
        if masked:
            check("********" in output, "Mask is missing")

    for source in sorted((REPO / "examples/publication").glob("*.typ")):
        result = subprocess.run(["typstgen", "compile", source.name, "-o", str(root / source.with_suffix('.pdf').name),
                                 "--pdf-standard", "ua-1"], cwd=source.parent, capture_output=True, text=True)
        check(result.returncode == 0, source.name + ": " + result.stderr)
        if artifacts_dir:
            shutil.copyfile(root / source.with_suffix('.pdf').name, artifacts_dir / source.with_suffix('.pdf').name)
        reader = PdfReader(root / source.with_suffix('.pdf').name)
        check(len(reader.pages) >= 2, source.name + ": expected continuation pages")
        check("/StructTreeRoot" in reader.trailer["/Root"], source.name + ": missing PDF tags")
        if source.stem == "guide":
            def roles(node):
                if isinstance(node, list):
                    return [role for child in node for role in roles(child)]
                node = node.get_object() if hasattr(node, "get_object") else node
                if isinstance(node, dict):
                    return [node.get("/S")] + roles(node.get("/K", []))
                return []
            check("/TH" in roles(reader.trailer["/Root"]["/StructTreeRoot"]), "Table header semantics missing")
            content = text(reader)
            check(content.index("Preparation") < content.index("Discovery") < content.index("Review gate"), "Publication reading order changed")
        if source.stem == "brochure":
            check(reader.pages[0].mediabox.width > reader.pages[0].mediabox.height, "Brochure is not landscape")

    reader = compile_source("empty-task-options", locale_import + '#pkg.task-list(title: "Minimal", company: (language: "en"), created: none, show-title-page: false, tasks: ((title: "One task", phase: "", assignee: none),))[]')
    check("Responsible:" not in text(reader) and "Phase:" not in text(reader), "Empty task metadata produced labels")

    compile_source("minimal-publication", locale_import + '#show: pkg.publication.with(title: "A long title " * 15)\nBody', standard="ua-1")
    compile_source("custom-brochure", locale_import + '#show: pkg.brochure.with(title: "Custom", width: 240mm, height: 180mm)\nBody', standard="ua-1")
    logo = '<svg xmlns="http://www.w3.org/2000/svg" width="120" height="30"><rect width="120" height="30" fill="#244B62"/></svg>'
    (root / "logo.svg").write_text(logo)
    compile_source("publication-logo", locale_import + '#show: pkg.publication.with(title: "With logo", logo: image("logo.svg", height: 9mm, alt: "Example Studio"))\nBody', standard="ua-1")
    compile_source("dark-brochure", locale_import + '#show: pkg.brochure.with(title: "Dark page", foreground: white, background: rgb("#182C39"), accent: rgb("#C4E6FC"))\nBody', standard="ua-1")

    # Accounting documents other than the invoice follow language, format, paper and layout of the profile.
    examples = REPO / "examples/it-consultant"
    shutil.copyfile(examples / "data/company.json", root / "company.json")
    documents = {
        "offer": ("offers/2025/offer", "offer", "title"),
        "credit-note": ("credit-notes/2025/credit-note-001", "credit_note", "title"),
        "order-confirmation": ("order-confirmations/2025/order-confirmation-001", "order_confirmation", "title"),
        "delivery-note": ("delivery-notes/2025/delivery-note-001", "delivery_note", "title"),
        "reminder": ("reminders/2025/reminder-001", "reminder", "title_first"),
        "quotation-request": ("quotation-requests/2025/quotation-request-001", "quotation_request", "title"),
    }
    catalogs = {lang: json.loads((REPO / f"templates/locale/{lang}.json").read_text())
                for lang in ("de", "en", "fr", "es", "it", "nl", "pt")}
    for function, (path, section, title_key) in documents.items():
        shutil.copyfile(examples / f"documents/{path}.json", root / f"{function}.json")
        for language, format_locale, layout, paper in (
            ("de", "de-DE", "din", "a4"), ("en", "en-GB", "din", "a4"), ("fr", "fr-FR", "din", "a4"),
            ("es", "es-ES", "din", "a4"), ("it", "it-IT", "din", "a4"), ("nl", "nl-NL", "din", "a4"),
            ("pt", "pt-PT", "din", "a4"), ("en", "en-US", "international", "us-letter"),
        ):
            reader = compile_source(f"accounting-{function}-{format_locale}", locale_import + f'''
#pkg.{function}(data: json("{function}.json"), company: json("company.json"),
  profile: (language: "{language}", format_locale: "{format_locale}", layout: "{layout}", paper: "{paper}"))
''')
            title = catalogs[language][section][title_key]
            check(title in text(reader), f"{function} {format_locale}: translated title {title!r} missing")
            width = float(reader.pages[0].mediabox.width)
            check(abs(width - (612 if paper == "us-letter" else 595.3)) < 1, f"{function} {format_locale}: wrong paper width {width}")
        compile_source(f"accounting-{function}-currency", locale_import + f'''
#pkg.{function}(data: json("{function}.json"), company: json("company.json"), profile: (currency: "USD"))
''', error="currency differs from profile.currency") if function not in ("delivery-note", "quotation-request") else None

    # Optional SEPA QR code (GiroCode): opt-in via payment.epc_qr, absent from the default output.
    invoice = json.loads((examples / "documents/invoices/2025/invoice.json").read_text())
    (root / "invoice-plain.json").write_text(json.dumps(invoice))
    invoice["payment"]["epc_qr"] = True
    (root / "invoice-qr.json").write_text(json.dumps(invoice))
    del invoice["payment"]["bank_account"]
    company = json.loads((root / "company.json").read_text())
    del company["bank_account"]
    (root / "company-no-bank.json").write_text(json.dumps(company))
    (root / "invoice-qr-no-iban.json").write_text(json.dumps(invoice))
    qr_label = catalogs["de"]["invoice"]["pay_by_qr"]
    plain = compile_source("epc-plain", locale_import + '#pkg.invoice(data: json("invoice-plain.json"), company: json("company.json"))')
    check(qr_label not in text(plain), "Default invoice must not contain the SEPA QR block")
    qr = compile_source("epc-qr", locale_import + '#pkg.invoice(data: json("invoice-qr.json"), company: json("company.json"))')
    check(qr_label in text(qr), "payment.epc_qr: QR caption missing")
    compile_source("epc-qr-no-iban", locale_import + '#pkg.invoice(data: json("invoice-qr-no-iban.json"), company: json("company-no-bank.json"))', error="payment.epc_qr: needs an IBAN")

    # Optional Swiss QR-bill: opt-in via payment.swiss_qr, CHF invoice with a Swiss creditor.
    chf = json.loads((examples / "documents/invoices/2025/invoice.json").read_text().replace("EUR", "CHF"))
    swiss_company = json.loads((examples / "data/company.json").read_text())
    swiss_company["address"].update(street="Musterstrasse", house_number="123", postal_code="8000", city="Seldwyla", country_code="CH")
    swiss_company["bank_account"] = {"account_holder": "Max Muster & Söhne", "iban": "CH44 3199 9123 0008 8901 2"}
    chf["recipient"]["address"]["country_code"] = "DE"
    def swiss_case(name, swiss_qr, mutate=None, profile='currency: "CHF"', company_data=swiss_company, error=None, standard=None):
        case = json.loads(json.dumps(chf))
        case["payment"].pop("bank_account", None)
        if swiss_qr is not None:
            case["payment"]["swiss_qr"] = swiss_qr
        if mutate:
            mutate(case)
        (root / f"{name}.json").write_text(json.dumps(case))
        (root / f"{name}-company.json").write_text(json.dumps(company_data))
        return compile_source(name, locale_import + f'#pkg.invoice(data: json("{name}.json"), company: json("{name}-company.json"), profile: ({profile}))', error=error, standard=standard)
    swiss_plain = swiss_case("swiss-plain", None)
    check("Empfangsschein" not in text(swiss_plain), "Default invoice must not contain the Swiss QR-bill")
    swiss = swiss_case("swiss-qrr", {"reference": "21000000000313947143000901", "message": "Payment of travel"}, standard="a-3b")
    for expected in ("Zahlteil", "Empfangsschein", "Annahmestelle", "CH44 3199 9123 0008 8901 2", "21 00000 00003 13947 14300 09017", "Payment of travel", "CHF", "47 481.00", "Kontoinhaber"):
        check(expected in text(swiss), f"Swiss QR-bill: {expected!r} missing")
    check(abs(float(swiss.pages[-1].mediabox.height) - 841.89) < 1, "Swiss QR-bill: expected an A4 page")
    check("Payment part" in text(swiss_case("swiss-en", {}, lambda d: d["payment"].update(bank_account={"iban": "CH93 0076 2011 6238 5295 7"}), profile='language: "en", currency: "CHF"')), "Swiss QR-bill: English headings missing")
    check("Section paiement" in text(swiss_case("swiss-fr", {"reference": "RF18 5390 0754 7034"}, lambda d: d["payment"].update(bank_account={"iban": "CH93 0076 2011 6238 5295 7"}), profile='language: "fr", currency: "CHF"')), "Swiss QR-bill: French headings and SCOR reference expected")
    scor_account = lambda d: d["payment"].update(bank_account={"iban": "CH93 0076 2011 6238 5295 7"})
    to_eur = lambda d: d.update(json.loads(json.dumps(d).replace("CHF", "EUR")))
    check("RF18 5390 0754 7034" in text(swiss_case("swiss-scor", {"reference": "RF18539007547034"}, scor_account)), "Swiss QR-bill: SCOR reference missing")
    check("EUR" in text(swiss_case("swiss-eur", {"reference": "RF18539007547034"}, lambda d: (scor_account(d), to_eur(d)), profile='currency: "EUR"')), "Swiss QR-bill: EUR slip missing")
    swiss_case("swiss-eur-qrr", {"reference": "21000000000313947143000901"}, to_eur, profile='currency: "EUR"', error="for CHF only")
    swiss_case("swiss-bad-check-digit", {"reference": "210000000003139471430009016"}, error="check digit of the QR reference is wrong")
    swiss_case("swiss-qrr-needs-qr-iban", {"reference": "21000000000313947143000901"}, lambda d: d["payment"].update(bank_account={"iban": "CH93 0076 2011 6238 5295 7"}), error="needs a QR-IBAN")
    swiss_case("swiss-qr-iban-needs-reference", {}, error="a QR-IBAN needs a QR reference")
    swiss_case("swiss-bad-iban", {}, lambda d: d["payment"].update(bank_account={"iban": "CH93 0076 2011 6238 5295 8"}), error="valid 21-character IBAN")
    swiss_case("swiss-letter", {"reference": "21000000000313947143000901"}, profile='currency: "CHF", paper: "us-letter"', error="needs profile.paper a4")
    swiss_case("swiss-usd", {"reference": "21000000000313947143000901"}, lambda d: d.update(json.loads(json.dumps(d).replace("CHF", "USD"))), profile='currency: "USD"', error="only CHF and EUR")
    no_country = json.loads(json.dumps(swiss_company)); del no_country["address"]["country_code"]
    swiss_case("swiss-no-country", {"reference": "21000000000313947143000901"}, company_data=no_country, error="the creditor")

# The English and German catalogue pages are mirrors: each pair must show the same examples.
import re
for english, german in (("documents", "dokumente"), ("accounting", "buchhaltung"), ("handouts-and-diagrams", "handouts-und-diagramme"), ("index", "index")):
    slugs = lambda path: re.findall(r'<Sample slug="([^"]+)"', (REPO / path).read_text())
    check(slugs(f"docs/catalogue/{english}.mdx") == slugs(f"docs/katalog/{german}.mdx"),
          f"catalogue/{english} and katalog/{german} show different examples")

# README, guide and start page must list every selectable invoice case and carry the review notice.
catalog = json.loads((REPO / "profiles/catalog.json").read_text())
selectable = [p["id"] for p in catalog["profiles"] if p["status"] in ("released", "draft")]
start_page = (REPO / "site/src/pages/index.astro").read_text()
guide = (REPO / "docs/guides/invoice-profiles.md").read_text()
for profile_id in selectable:
    check(f"'{profile_id}'" in start_page, f"Start page does not label the invoice case {profile_id}")
    check(f"`{profile_id}@" in guide, f"Invoice profile guide does not describe {profile_id}")
readme = (REPO / "README.md").read_text()
listed = sum(1 for line in readme.splitlines() if line.endswith(("| Released |", "| Draft |")))
check(listed == len(selectable), f"README lists {listed} invoice cases, the catalog has {len(selectable)}")
for name, text in [("README", readme), ("start page", start_page), ("invoice profile guide", guide)]:
    check("Templates, not tax advice" in text, f"{name} lacks the notice that the cases are not reviewed by a tax adviser")

print("ok   package contracts (locales, masking, metadata, publications, accounting documents in seven languages, PDF structure, case documentation)")
