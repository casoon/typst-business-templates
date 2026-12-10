// @ts-check
import { readFileSync } from 'node:fs';
import casoonPages from '@casoon/pages-theme';
import { defineConfig } from 'astro/config';
import { fileURLToPath } from 'node:url';

// Read package version directly from templates/typst.toml so the site never drifts from releases.
const typstToml = readFileSync(new URL('../templates/typst.toml', import.meta.url), 'utf8');
const packageVersion = typstToml.match(/^version\s*=\s*"([^"]+)"/m)?.[1];
if (!packageVersion) throw new Error('Could not read package version from templates/typst.toml');

// Project-owned styles for notices in the docs; the vendored theme stays untouched.
/** @type {import('astro').AstroIntegration} */
const noticeStyles = {
  name: 'notice-styles',
  hooks: {
    'astro:config:setup': ({ injectScript }) => {
      injectScript('page-ssr', `import ${JSON.stringify(fileURLToPath(new URL('./src/notice.css', import.meta.url)))};`);
    },
  },
};

// Project page: https://casoon.github.io/typst-business-templates/ — `base` is the GitHub Pages path.
export default defineConfig({
  site: 'https://casoon.github.io/typst-business-templates',
  base: '/typst-business-templates/',
  integrations: [
    noticeStyles,
    casoonPages({
      name: 'typst-business-templates',
      casoon: { path: '/tool-engineering/', label: 'Tool Engineering' },
      description:
        'Generate standardized business PDFs from JSON data and reusable Typst templates, with fixed build inputs for reproducible output.',
      tagline: 'Deterministic documents with Typst',
      repo: 'casoon/typst-business-templates',
      version: packageVersion,
      license: 'MIT',
      packages: [
        { label: 'typstgen', href: 'https://github.com/casoon/typstgen' },
        { label: 'chartlet', href: 'https://github.com/casoon/chartlet' },
      ],
      docsGroups: {
        'getting-started': 'Getting started',
        catalogue: 'Document catalogue',
        katalog: 'Dokumentenkatalog (Deutsch)',
        guides: 'Guides',
        reference: 'Reference',
      },
      showcaseLead:
        'Every example is compiled from committed JSON or Typst sources. Pick a card to inspect the input, rendered preview and full PDF.',
      demo: 'Playground',
      mdxComponents: './src/mdx-components.ts',
    }),
  ],
});
