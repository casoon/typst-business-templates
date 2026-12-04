#!/usr/bin/env python3
"""Render the site's Chartlet specifications for both languages, themes and viewport shapes."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

REPO = Path(__file__).resolve().parents[2]
version = json.loads((REPO / 'tool-versions.json').read_text())['chartlet']
managed = REPO / '.cache/test-tools' / ('chartlet-' + version) / 'bin/chartlet'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--chartlet', default=str(managed) if managed.exists() else 'chartlet')
args = parser.parse_args()
binary = str(Path(args.chartlet).resolve()) if '/' in args.chartlet else shutil.which(args.chartlet)
if not binary:
    parser.error('chartlet not found; pass --chartlet /path/to/chartlet')

output = REPO / 'site/public/diagrams'
output.mkdir(parents=True, exist_ok=True)


def render_document_build(temporary: str, spec_path: Path, prefix: str, narrow_compile_sublabel: str) -> None:
    spec = json.loads(spec_path.read_text())
    for layout in ['wide', 'narrow']:
        variant = json.loads(json.dumps(spec))
        if layout == 'narrow':
            variant.update(width=360, height=420)
            variant['flow']['orientation'] = 'portrait'
            variant['flow']['nodes'] = [n for n in variant['flow']['nodes'] if n['id'] != 'inputs']
            variant['flow']['edges'] = [e for e in variant['flow']['edges'] if e['from'] != 'inputs']
            for node in variant['flow']['nodes']:
                if node['id'] == 'compile':
                    node['sublabel'] = narrow_compile_sublabel
        source = Path(temporary) / f'{prefix}-{layout}.json'
        source.write_text(json.dumps(variant))
        for theme in ['light', 'dark']:
            subprocess.run(
                [binary, 'render', str(source), '--theme', theme, '--strict',
                 '-o', str(output / f'{prefix}-{layout}-{theme}.svg')],
                check=True,
            )


def render_company_stack(
    temporary: str,
    spec_path: Path,
    prefix: str,
    narrow_overrides: dict[str, dict[str, str]],
) -> None:
    spec = json.loads(spec_path.read_text())
    for layout in ['wide', 'narrow']:
        variant = json.loads(json.dumps(spec))
        if layout == 'narrow':
            variant.update(width=400, height=480)
            variant['flow']['orientation'] = 'portrait'
            for node in variant['flow']['nodes']:
                if node['id'] in narrow_overrides:
                    node.update(narrow_overrides[node['id']])
        source = Path(temporary) / f'{prefix}-{layout}.json'
        source.write_text(json.dumps(variant))
        for theme in ['light', 'dark']:
            subprocess.run(
                [binary, 'render', str(source), '--theme', theme, '--strict',
                 '-o', str(output / f'{prefix}-{layout}-{theme}.svg')],
                check=True,
            )


with tempfile.TemporaryDirectory(prefix='document-workflow-') as temporary:
    render_document_build(
        temporary,
        REPO / 'site/diagrams/document-build.json',
        'document-build',
        'pinned build inputs',
    )
    render_document_build(
        temporary,
        REPO / 'site/diagrams/document-build.de.json',
        'document-build-de',
        'feste Build-Eingaben',
    )
    render_company_stack(
        temporary,
        REPO / 'site/diagrams/company-stack.json',
        'company-stack',
        {
            'einvoice': {'sublabel': 'ZUGFeRD / XRechnung'},
            'engine': {'sublabel': 'document layer'},
        },
    )
    render_company_stack(
        temporary,
        REPO / 'site/diagrams/company-stack.de.json',
        'company-stack-de',
        {
            'einvoice': {'label': 'E-Rechnungen', 'sublabel': 'ZUGFeRD / XRechnung'},
            'clients': {'label': 'Kunden-Doku', 'sublabel': 'Angebote, Verträge'},
            'engine': {'sublabel': 'PDF-Schicht'},
        },
    )
