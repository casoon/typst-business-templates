#import "@local/business-templates:0.7.0": dossier, dossier-cover, dossier-letter, dossier-audit, dossier-scope
#let company = (
  name: "Example Studio",
  business_owner: "Alex Beispiel",
  contact: (email: "hello@example.invalid", website: "example.invalid", phone: "+49 000 0000000"),
  branding: (font_preset: "inter", accent_color: "#244B62"),
)
#show: dossier.with(company: company, title: "Persönliches Angebot für Muster GmbH", pages: 4)

#dossier-cover(
  label: "Persönliches Angebot",
  recipient: "Muster GmbH (fiktiv)",
  title: [Eine Website, die Ihre Kunden schneller zum Ziel bringt],
  lead-text: [Wir haben Ihre Seite angesehen und zeigen, was gut läuft und wo sich der Aufwand lohnt.],
  facts: (
    (value: "9", label: [Seiten geprüft]),
    (value: "5", label: [Stärken], tone: "gut"),
    (value: "2", label: [Empfehlungen], tone: "handeln"),
  ),
  offer: (variant: "A", amount: "1.440 €", was: "1.800 €", savings: "Sie sparen 360 €", tax-note: "zzgl. 19 % USt.", valid: "bis 31.12.2026", scope: "Überarbeitung der Startseite und der Kontaktwege"),
  items: ([Persönliche Auswertung], [Konkrete Empfehlungen], [Festpreis ohne Überraschungen]),
  closing: "Wir freuen uns auf ein Gespräch.",
  signature: "Alex Beispiel",
  contact: "hello@example.invalid",
)

#dossier-letter(
  label: "Ihr Brief",
  address: ("Muster GmbH", "Frau Beispielfrau", "Musterweg 1", "00000 Musterstadt"),
  date: "26. Oktober 2026",
  subject: "Was uns an Ihrer Seite aufgefallen ist",
  salutation: "Sehr geehrte Frau Beispielfrau,",
  signer: "Alex Beispiel",
  role: "Example Studio",
)[
  Ihre Website ist klar aufgebaut, und Ihre Leistungen sind schnell zu finden. Beim Durchsehen sind uns einige Stellen aufgefallen, an denen Besucher ins Stocken geraten.

  Auf den nächsten Seiten finden Sie unsere Beobachtungen, jeweils mit der Grundlage, auf der wir sie getroffen haben, und mit einer Empfehlung, die Sie auch ohne uns umsetzen können.

  Alle Angaben in diesem Beispiel sind synthetisch.
]

#dossier-audit(
  label: "Technische Prüfung",
  title: [Was die Prüfung gezeigt hat],
  lead-text: [Neun Seiten wurden von Hand und mit Messwerkzeugen geprüft.],
  meta: (url: "example.invalid", date: "Oktober 2026", scope: "9 Seiten"),
  findings: (
    (area: "Lesbarkeit", verdict: "gut", observation: [Kontraste und Schriftgrößen sind durchgehend gut lesbar.], basis: "von Hand geprüft"),
    (area: "Ladezeit", verdict: "beobachten", value: "3,1 s", value-note: "Messwert", basis: "automatisch gemessen", observation: [Die Startseite lädt auf dem Smartphone spürbar langsam.], meaning: [Besucher springen bei Wartezeit eher ab.], recommendation: [Bilder verkleinern und nur bei Bedarf laden.]),
    (area: "Kontakt", verdict: "handeln", basis: "Einschätzung", observation: [Das Kontaktformular ist erst nach drei Klicks erreichbar.], meaning: [Anfragen gehen auf dem Weg dorthin verloren.], recommendation: [Einen Kontaktweg direkt in die Kopfzeile setzen.]),
  ),
)

#dossier-scope(
  label: "Angebot",
  title: [Was das Angebot enthält],
  lead-text: [Ein klar umrissenes Paket mit festem Preis.],
  included: (title: "Im Paket", items: ([Neue Startseite], [Kontaktweg in der Kopfzeile], [Bildoptimierung])),
  separate: (title: "Gesondert vereinbart", items: ([Neue Fotos], [Texte in weiteren Sprachen])),
  reasons-title: "Warum so",
  reasons: (
    ("Überschaubar", [Ein Paket statt vieler Einzelposten.]),
    ("Nachvollziehbar", [Jede Empfehlung nennt ihre Grundlage.]),
  ),
  steps: (("Gespräch", [Wir klären offene Fragen.]), ("Umsetzung", [Wir bauen die Änderungen.]), ("Übergabe", [Sie erhalten eine Dokumentation.])),
  invitation: [Melden Sie sich einfach bei uns.],
  contact: [hello\@example.invalid],
)
