#!/usr/bin/env bash
# Rebuilds the showcase files in site/public/showcase/ from examples/ with typstgen: PDF plus a
# WebP preview of its first page. PDFs are written to a temporary folder, so examples/ stays
# untouched.
#
# Needs: typstgen, chartlet, pdftoppm (poppler), cwebp (libwebp).
# Run from anywhere: site/scripts/render-showcase.sh
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
out="$repo/site/public/showcase"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# slug=project/source (relative to examples/)
sources=(
  publication-guide=publication/guide.typ
  publication-intake=publication/intake.typ
  publication-brochure=publication/brochure.typ
  invoice=it-consultant/documents/invoices/2025/invoice.typ
  offer=it-consultant/documents/offers/2025/offer.typ
  credit-note=it-consultant/documents/credit-notes/2025/credit-note-001.typ
  reminder=it-consultant/documents/reminders/2025/reminder-001.typ
  letter=it-consultant/documents/letters/2025/letter-001.typ
  quotation-request=it-consultant/documents/quotation-requests/2025/quotation-request-001.typ
  credentials=it-consultant/documents/credentials/2025/credentials.typ
  proposal=it-consultant/documents/proposals/2025/proposal-001.typ
  specification=it-consultant/documents/specifications/2025/specification-001.typ
  concept=digitalagentur/documents/concepts/2025/concept.typ
  documentation=digitalagentur/documents/documentation/2025/documentation.typ
  contract=it-consultant/documents/contracts/2025/contract-001.typ
  delivery-note=it-consultant/documents/delivery-notes/2025/delivery-note-001.typ
  order-confirmation=it-consultant/documents/order-confirmations/2025/order-confirmation-001.typ
  protocol=it-consultant/documents/protocols/2025/protocol-001.typ
  sla=it-consultant/documents/slas/2025/sla-001.typ
  time-sheet=it-consultant/documents/time-sheets/2025/timesheet-001.typ
  task-list=digitalagentur/documents/task-lists/2025/task-list.typ
  handout=handout/aufgabenblatt.typ
  dossier=dossier/dossier.typ
)
pdfs=()
for entry in "${sources[@]}"; do
  slug="${entry%%=*}"
  src="${entry#*=}"
  project="${src%%/*}"
  (cd "$repo/examples/$project" && typstgen compile "${src#*/}" -o "$tmp/$slug.pdf" >/dev/null)
  pdfs+=("$slug=$slug.pdf")
done

# Hybrid ZUGFeRD / Factur-X e-invoice (PDF/A-3b with embedded EN 16931 factur-x.xml).
(cd "$repo/examples/it-consultant" && typstgen compile documents/invoices/2025/invoice.typ \
  --pdf-standard a-3b \
  --zugferd documents/invoices/2025/invoice.json \
  --company data/company.json \
  -o "$tmp/invoice-zugferd.pdf" >/dev/null)
pdfs+=("invoice-zugferd=invoice-zugferd.pdf")

# Language demos use the same pinned compiler and the shared wrapper as acceptance checks.
python3 "$repo/examples/invoice-languages/build.py" --typstgen "$(command -v typstgen)" --output-dir "$tmp/languages"
for language in de en fr es it nl pt en-US; do
  slug="invoice-$language"
  if [ "$language" = en-US ]; then slug=invoice-us; fi
  cp "$tmp/languages/$language/invoice.pdf" "$tmp/$slug.pdf"
  pdfs+=("$slug=$slug.pdf")
done

# Diagrams: chartlet specs, rendered by examples/diagrams/build.sh.
"$repo/examples/diagrams/build.sh"
for name in flow timeline swimlane quadrant roadmap; do
  cp "$repo/examples/diagrams/$name.pdf" "$tmp/diagram-$name.pdf"
  pdfs+=("diagram-$name=diagram-$name.pdf")
done

mkdir -p "$out"
for entry in "${pdfs[@]}"; do
  slug="${entry%%=*}"
  cp "$tmp/${entry#*=}" "$out/$slug.pdf"
  pdftoppm -f 1 -l 1 -singlefile -scale-to 1100 -png "$out/$slug.pdf" "$tmp/$slug"
  cwebp -quiet -q 80 "$tmp/$slug.png" -o "$out/$slug.webp"
done
echo "wrote ${#pdfs[@]} examples to $out"
